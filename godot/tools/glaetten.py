"""Rundet grobe Modelle ab: gekrümmte Kanten werden dort geteilt, wo die Form sichtbar eckig ist (PN-Dreiecke).
python3 tools/glaetten.py tiere|menschen|felsen|staemme|gegner   Vorlagen: tools ist mehrfach aufrufbar, schon Gerundetes trägt asset.extras.rund"""
import sys, json, zlib, glob, os, numpy as np
TYP = {5126: '<f4', 5125: '<u4', 5123: '<u2', 5121: 'u1'}; ZAHL = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)
def ein(a): return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-12)
def gruppen(P, fein): _, g = np.unique(np.round(P / fein).astype(np.int64), axis=0, return_inverse=True); return g.ravel()
def flaechen(P, F): return np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
def ecknormalen(P, F, g, n): c = flaechen(P, F); N = np.zeros((n, 3)); [np.add.at(N, g[F[:, i]], c) for i in range(3)]; return ein(N)
def stuecke(F, g):
    """zusammenhängende Teile je Dreieck"""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as cc
    a = g[F]; n = g.max() + 1; m = coo_matrix((np.ones(len(a) * 2), (np.r_[a[:, 0], a[:, 1]], np.r_[a[:, 1], a[:, 2]])), (n, n)); return cc(m, False)[1][a[:, 0]]
def runde(P, A, F, eps, gmax, laeufe=3, kante=0.0, nur=None, falte=-.2):
    """P Punkte, A übrige Werte je Ecke (werden gemittelt), F Dreiecke -> verfeinert; nur = Maske der Dreiecke"""
    gr = np.ptp(P, axis=0).max(); g = gruppen(P, gr * 1e-5); G = np.zeros((g.max() + 1, 3)); G[g] = P; F = F[(g[F[:, 0]] != g[F[:, 1]]) & (g[F[:, 1]] != g[F[:, 2]]) & (g[F[:, 0]] != g[F[:, 2]])] if nur is None else F
    N = ecknormalen(P, F if nur is None else F[nur], g, len(G))
    for lauf in range(laeufe):
        E = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); GE = np.sort(g[E], 1); K, inv = np.unique(GE, axis=0, return_inverse=True); inv = inv.ravel(); p0, p1, n0, n1 = G[K[:, 0]], G[K[:, 1]], N[K[:, 0]], N[K[:, 1]]; d = p1 - p0; L = np.linalg.norm(d, axis=1)
        b = (-(d * n0).sum(1)[:, None] * n0 + (d * n1).sum(1)[:, None] * n1) / 8.0; h = np.linalg.norm(b, axis=1); b *= np.minimum(1, .22 * L / np.maximum(h, 1e-9))[:, None]; h = np.linalg.norm(b, axis=1); gut = (n0 * n1).sum(1) > falte; b[~gut] = 0
        t = ((h > eps * gr) & gut) | ((L > kante * gr) if kante else False)
        if nur is not None: m = np.zeros(len(K), bool); m[inv[np.tile(nur, 3)]] = True; o = np.zeros(len(K), bool); o[inv[np.tile(~nur, 3)]] = True; t &= m & ~o
        platz = gmax - len(F)
        if platz <= 0 or not t.any(): break
        if t.sum() * 2 > platz: s = np.where(t, h + (L * .02 if kante else 0), -1); q = np.argsort(-s)[:max(1, platz // 2)]; u = np.zeros(len(K), bool); u[q] = True; t &= u
        gi = np.full(len(K), -1); gi[t] = len(G) + np.arange(t.sum()); G = np.concatenate([G, ((p0 + p1) / 2 + b)[t]]); N = np.concatenate([N, ein((n0 + n1)[t])])
        ZE = np.sort(E, 1); Q, i2 = np.unique(ZE, axis=0, return_inverse=True); i2 = i2.ravel(); kq = np.zeros(len(Q), int); kq[i2] = inv; tq = t[kq]; vi = np.full(len(Q), -1); vi[tq] = len(P) + np.arange(tq.sum()); neu = gi[kq[tq]]
        P = np.concatenate([P, G[neu]]); A = np.concatenate([A, (A[Q[tq, 0]] + A[Q[tq, 1]]) / 2]); g = np.concatenate([g, neu]); M = vi[i2].reshape(3, -1).T
        c = (M >= 0).sum(1); r = [F[c == 0]]; rn = [nur[c == 0]] if nur is not None else None
        def dazu(T, w):
            r.append(T)
            if nur is not None: rn.append(np.tile(nur[w], len(T) // max(1, w.sum())))
        w = c == 3; f, m = F[w], M[w]
        if len(f): dazu(np.concatenate([np.c_[f[:, 0], m[:, 0], m[:, 2]], np.c_[m[:, 0], f[:, 1], m[:, 1]], np.c_[m[:, 2], m[:, 1], f[:, 2]], m]), w)
        for k in range(3):
            i, j, l = k, (k + 1) % 3, (k + 2) % 3
            w = (c == 1) & (M[:, i] >= 0); f, m = F[w], M[w]
            if len(f): dazu(np.concatenate([np.c_[f[:, i], m[:, i], f[:, l]], np.c_[m[:, i], f[:, j], f[:, l]]]), w)
            w = (c == 2) & (M[:, i] < 0); f, m = F[w], M[w]     # Kanten j und l geteilt
            if len(f): dazu(np.concatenate([np.c_[m[:, j], f[:, l], m[:, l]], np.c_[f[:, i], f[:, j], m[:, j]], np.c_[f[:, i], m[:, j], m[:, l]]]), w)
        F = np.concatenate(r); nur = np.concatenate(rn) if nur is not None else None
    return P, A, F, g, nur
class Datei:
    def __init__(s, f): s.f = f; s.j = json.load(open(f)); s.d = os.path.dirname(f); s.b = open(s.d + '/' + s.j['buffers'][0]['uri'], 'rb').read(); s.ac = [s.lies(i) for i in range(len(s.j['accessors']))]
    def lies(s, i): a = s.j['accessors'][i]; v = s.j['bufferViews'][a['bufferView']]; n = ZAHL[a['type']]; return np.frombuffer(s.b, TYP[a['componentType']], a['count'] * n, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, n).copy()
    def neu(s, a, typ, ziel): s.ac.append(a); s.j['accessors'].append(dict(type=typ, _ziel=ziel)); return len(s.ac) - 1
    def flaeche(s, p): q = p['attributes']; return {k: s.ac[i].astype(float) / ({'u1': 255, '<u2': 65535}.get(TYP[s.j['accessors'][i]['componentType']], 1) if s.j['accessors'][i].get('normalized') else 1) for k, i in q.items()}, s.ac[p['indices']].reshape(-1, 3).astype(int)
    def setze(s, p, W, F):
        for k, a in W.items(): typ = {1: 'SCALAR', 2: 'VEC2', 3: 'VEC3', 4: 'VEC4'}[a.shape[1]]; p['attributes'][k] = s.neu(a.astype('<u2' if k == 'JOINTS_0' else '<f4'), typ, 34962)
        p['indices'] = s.neu(F.ravel()[:, None].astype('<u4' if len(W['POSITION']) > 65535 else '<u2'), 'SCALAR', 34963)
    def speichere(s, was):
        j = s.j; benutzt = set()
        for m in j['meshes']:
            for p in m['primitives']: benutzt |= set(p['attributes'].values()) | {p['indices']}; [benutzt.update(t.values()) for t in p.get('targets', [])]
        for k in j.get('skins', []): benutzt.add(k.get('inverseBindMatrices'))
        for an in j.get('animations', []): [benutzt.update((q['input'], q['output'])) for q in an['samplers']]
        benutzt.discard(None); nr = {a: i for i, a in enumerate(sorted(benutzt))}; bu = bytearray(); bv = []; ac = []
        for a in sorted(benutzt):
            x = s.ac[a]; alt = j['accessors'][a]; ct = {v: k for k, v in TYP.items()}[{'<f4': '<f4', '<u4': '<u4', '<u2': '<u2', '|u1': 'u1'}[x.dtype.str]]; v = dict(buffer=0, byteOffset=len(bu), byteLength=x.nbytes); z = alt.get('_ziel') or (j['bufferViews'][alt['bufferView']].get('target') if 'bufferView' in alt else None)
            if z: v['target'] = z
            q = {k: w for k, w in alt.items() if k not in ('_ziel', 'byteOffset', 'min', 'max')}; q.update(bufferView=len(bv), componentType=ct, count=len(x)); q.update(min=x.min(0).tolist(), max=x.max(0).tolist()) if ct == 5126 and q['type'] != 'MAT4' else None; bv.append(v); ac.append(q); bu += x.tobytes(); bu += b'\0' * (-len(bu) % 4)
        for m in j['meshes']:
            for p in m['primitives']:
                p['attributes'] = {k: nr[i] for k, i in p['attributes'].items()}; p['indices'] = nr[p['indices']]
                if 'targets' in p: p['targets'] = [{k: nr[i] for k, i in t.items()} for t in p['targets']]
        for k in j.get('skins', []): k['inverseBindMatrices'] = nr[k['inverseBindMatrices']]
        for an in j.get('animations', []):
            for q in an['samplers']: q['input'] = nr[q['input']]; q['output'] = nr[q['output']]
        j['accessors'] = ac; j['bufferViews'] = bv; j['buffers'] = [dict(uri=j['buffers'][0]['uri'], byteLength=len(bu))]; j['asset'].setdefault('extras', {}).update(rund=was, stand=zlib.crc32(bytes(bu))); open(s.d + '/' + j['buffers'][0]['uri'], 'wb').write(bytes(bu)); json.dump(j, open(s.f, 'w'))
def verfeinere(W, F, form=None, **o):
    """W = Werte je Ecke wie im glTF; Gelenke werden über alle Knochen gemittelt"""
    P = W['POSITION']; n = len(P); teile = []; namen = []
    for k in W:
        if k.startswith('TEXCOORD') or k == 'COLOR_0': teile.append(W[k]); namen.append((k, W[k].shape[1]))
    if 'JOINTS_0' in W: J = int(W['JOINTS_0'].max()) + 1; D = np.zeros((n, J)); [np.add.at(D, (np.arange(n), W['JOINTS_0'][:, i].astype(int)), W['WEIGHTS_0'][:, i]) for i in range(4)]; teile.append(D); namen.append(('_', J))
    A = np.concatenate(teile, 1) if teile else np.zeros((n, 0)); alt = W['NORMAL']; A = np.concatenate([A, alt], 1); P, A, F, g, nur = runde(P, A, F, **o)
    if form: G = np.zeros((g.max() + 1, 3)); G[g] = P; G = form(G, ecknormalen(P, F, g, len(G))); P = G[g]
    N = ecknormalen(P, F, g, g.max() + 1)[g]; an = ein(A[:, -3:])
    if nur is not None: v = np.zeros(len(P), bool); v[F[nur].ravel()] = True; N = np.where(v[:, None], N, an)
    r = dict(POSITION=P, NORMAL=N); c = 0
    for k, b in namen:
        if k == '_': D = A[:, c:c + b]; i = np.argsort(-D, 1)[:, :4]; w = np.take_along_axis(D, i, 1); i = np.c_[i, np.zeros((len(i), 4 - i.shape[1]), int)]; w = np.c_[w, np.zeros((len(w), 4 - w.shape[1]))]; w /= np.maximum(w.sum(1, keepdims=True), 1e-9); r['JOINTS_0'] = np.where(w > 0, i, 0); r['WEIGHTS_0'] = w
        else: r[k] = A[:, c:c + b]
        c += b
    return r, F
def rauschen(P, saat, f):
    """weiches Rauschen im Raum"""
    g = np.random.default_rng(saat); T = g.uniform(-1, 1, (16, 16, 16)); x = P * f + 40.0; i = np.floor(x).astype(int); t = x - i; t = t * t * (3 - 2 * t); s = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): s = s + T[(i[:, 0] + a) % 16, (i[:, 1] + b) % 16, (i[:, 2] + c) % 16] * (t[:, 0] if a else 1 - t[:, 0]) * (t[:, 1] if b else 1 - t[:, 1]) * (t[:, 2] if c else 1 - t[:, 2])
    return s
def lauf(f, art):
    d = Datei(f)
    if d.j['asset'].get('extras', {}).get('rund'): return print('schon rund', f)
    vor = nach = 0; name = os.path.basename(f)[:-5]
    for m in d.j['meshes']:
        for p in m['primitives']:
            W, F = d.flaeche(p); vor += len(F); nach += len(F); o = dict(eps=.0016, gmax=len(F) * 4)
            if p.get('targets') or len(F) < 12: continue         # Gesichter mit Mimik sind schon fein
            nur = None; form = None
            if art == 'tiere': o = dict(eps=.0011, gmax=1500 if name in ('hase', 'huhn', 'kraehe') else 3200, laeufe=3)
            if art == 'menschen': o = dict(eps=.0009, gmax=min(2600, len(F) + 1300), laeufe=2, falte=.1)
            if art == 'gegner': o = dict(eps=.0009, gmax=int(len(F) * 1.7), laeufe=0 if 'teile' in name else 2, falte=-.9)
            if art == 'felsen':
                gr = np.ptp(W['POSITION'], axis=0).max(); o = dict(eps=.0020, gmax=1500, laeufe=5, kante=.075); sa = zlib.crc32(name.encode())
                form = lambda G, N, gr=gr, sa=sa: G + N * (rauschen(G, sa, 4.5 / gr) * .030 + (.5 - np.abs(rauschen(G, sa + 1, 9 / gr))) * .022 + rauschen(G, sa + 2, 19 / gr) * .007)[:, None] * gr
            if art == 'staemme':       # Laub sind kleine flache Karten, nur Röhren mit vielen Flächen runden
                gr = np.ptp(W['POSITION'], axis=0).max(); st = stuecke(F, gruppen(W['POSITION'], gr * 1e-5)); c = np.bincount(st); nur = c[st] > 10; g0 = gruppen(W['POSITION'], gr * 1e-5); E = np.sort(np.concatenate([g0[F[:, [0, 1]]], g0[F[:, [1, 2]]], g0[F[:, [2, 0]]]]), 1); _, inv, za = np.unique(E, axis=0, return_inverse=True, return_counts=True); rand = (za[inv.ravel()] == 1).reshape(3, -1).sum(0); r = np.bincount(st, rand) / np.maximum(c, 1); nur &= r[st] < .75
                if not nur.any(): continue
                o = dict(eps=.0009, gmax=len(F) + 900, laeufe=2, nur=nur)
            W2, F2 = verfeinere(W, F, form, **o); nach += len(F2) - len(F); d.setze(p, W2, F2)
    d.speichere(art); print(name, vor, '->', nach)
LISTE = dict(tiere='assets/tiere/*.gltf', menschen='assets/menschen/[fkm]_*.gltf', felsen='assets/baeume/fels*.gltf assets/baeume/kueste.gltf assets/baeume/steinbruch.gltf assets/baeume/erz2.gltf', staemme=' '.join('assets/baeume/%s*.gltf' % n for n in 'ahorn apfel birke buche eiche herbst kiefer kirsche pappel tanne weide totzeder tot_2'.split()), gegner='assets/alt/golem.gltf assets/alt/golem_teile.gltf')
if __name__ == '__main__':
    for art in sys.argv[1:]:
        for m in LISTE[art].split():
            for f in sorted(glob.glob(m)): lauf(f, art)
