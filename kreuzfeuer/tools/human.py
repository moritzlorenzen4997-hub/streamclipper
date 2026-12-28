# Comicmenschen (Proportionen und Farben: toon.py): Körper, Haut und Haare aus MakeHuman-Daten (CC0), Rüstung und Kleidung eigene Formen,
# Bewegungen von den CC0-Animationen der KayKit-Skelette auf menschliche Proportionen übertragen.
import gzip, json, math, os, struct
import numpy as np
from PIL import Image, ImageFilter
import toon
from forms import Kit, PI, ease
BONES = ['hips', 'spine', 'chest', 'head', 'upperarm.l', 'lowerarm.l', 'hand.l', 'upperarm.r', 'lowerarm.r', 'hand.r', 'upperleg.l', 'lowerleg.l', 'foot.l', 'upperleg.r', 'lowerleg.r', 'foot.r', 'slot.l', 'slot.r', 'cape1', 'cape2']
BI = {b: i for i, b in enumerate(BONES)}; NB = len(BONES); PAR = {1: 0, 2: 1, 3: 2, 4: 2, 5: 4, 6: 5, 7: 2, 8: 7, 9: 8, 10: 0, 11: 10, 12: 11, 13: 0, 14: 13, 15: 14}
SRC = None; glb = None; refine = None
_c = {}
def load(f):
    if f not in _c:
        b = gzip.open(os.path.join(SRC, 'mh', f)).read(); n = struct.unpack('<I', b[4:8])[0]; j = json.loads(b[8:8 + n]); o = 8 + n; T = dict(Uint32Array='<u4', Uint8Array='u1', Float32Array='<f4', Uint16Array='<u2')
        _c[f] = j['meta'], {a['name']: np.frombuffer(b, T[a['type']], a['length'], o + a['offset']) for a in j['arrays']}
    return _c[f]
def tex(f):
    if f not in _c: _c[f] = np.asarray(Image.open(os.path.join(SRC, 'mh', 'textures', f)).convert('RGBA')).astype(float)
    return _c[f]
def smoothskin(f):
    k = 'glatt' + f
    if k not in _c:
        im = Image.open(os.path.join(SRC, 'mh', 'textures', f)).convert('RGB').resize((1024, 1024)).filter(ImageFilter.GaussianBlur(16)); a = np.asarray(im).astype(float); a = a.mean((0, 1)) * 0.6 + a * 0.4; _c[k] = np.clip(a * np.array([1.08, 0.94, 0.86]), 0, 255)
    return _c[k]
def target(name):
    m, a = load('targets.pack'); s, n, k = m['targets'][name]; idx = np.cumsum(a['idx'][s:s + n].astype(np.int64)) & 65535; D = np.zeros((19158, 3))
    for x, c in enumerate('xyz'): D[idx, x] = ((np.cumsum(a[c + 'lo'][s:s + n].astype(np.int64) | a[c + 'hi'][s:s + n].astype(np.int64) << 8) + 32768 & 65535) - 32768) * k
    return D
def rotv(a, b):
    """kleinste Drehung von a nach b"""
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b); v = np.cross(a, b); c = float(a @ b); K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c + 1e-9)
def axr(a, t): a = a / np.linalg.norm(a); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K
def group(n):
    s = '.l' if n.endswith('.L') else '.r' if n.endswith('.R') else ''; b = n.split('.')[0]
    for k, v in (('upperarm', 'upperarm'), ('lowerarm', 'lowerarm'), ('wrist', 'hand'), ('metacarpal', 'hand'), ('finger', 'hand'), ('upperleg', 'upperleg'), ('lowerleg', 'lowerleg'), ('foot', 'foot'), ('toe', 'foot')):
        if b.startswith(k): return BI[v + s]
    if b in ('root', 'pelvis', 'spine05'): return 0
    if b in ('spine04', 'spine03'): return 1
    if b in ('spine02', 'spine01', 'breast', 'clavicle', 'shoulder01', 'neck01'): return 2
    return 3
def lerp3(v, lo, mid, hi): return [(lo, max(0, 1 - 2 * v)), (mid, 1 - abs(2 * v - 1)), (hi, max(0, 2 * v - 1))]

class Body:
    """Ruhehaltung mit hängenden Armen; Einheit: Mensch = 1,8."""
    def __init__(s, sex='male', age=0.0, muscle=0.7, weight=0.5, skin='young_caucasian_male', extra=(), fist=1.0, wide=1.0, big=()):
        m, a = load('base.pack'); P = a['positions'].reshape(-1, 3).astype(float).copy()
        for ag, wa in (('young', 1 - age), ('old', age)):
            if wa <= 0: continue
            P += wa * target(f'macrodetails/caucasian-{sex}-{ag}')
            for mu, wm in lerp3(muscle, 'minmuscle', 'averagemuscle', 'maxmuscle'):
                for we, ww in lerp3(weight, 'minweight', 'averageweight', 'maxweight'):
                    if wm * ww > 0: P += wa * wm * ww * target(f'macrodetails/universal-{sex}-{ag}-{mu}-{we}')
        fm = sex == 'female'
        for n, w in tuple(extra) + (('eyes/l-eye-scale-incr', 1.6), ('eyes/r-eye-scale-incr', 1.6), ('head/head-round', 0.7), ('head/head-age-decr', 0.8 if fm else 0.4), ('eyes/l-eye-bag-decr', 1), ('eyes/r-eye-bag-decr', 1), ('mouth/mouth-angles-up', 0.8), ('mouth/mouth-laugh-lines-out', 0.6)) + ((('nose/nose-scale-depth-decr', 1.3), ('nose/nose-scale-vert-decr', 0.8), ('nose/nose-point-up', 0.6), ('chin/chin-width-decr', 0.8), ('mouth/mouth-scale-horiz-decr', 0.4)) if fm else (('nose/nose-volume-incr', 1.3), ('nose/nose-point-width-incr', 1.0), ('chin/chin-prominent-incr', 0.8), ('chin/chin-width-incr', 0.8))): P += w * target(n)
        P[:, 0] *= wide; J = {k: P[v].mean(0) for k, v in m['joints'].items()}; bo = m['bones']; bi = {b['name']: i for i, b in enumerate(bo)}
        n = len(P); W0 = np.zeros((n, len(bo))); off = a['wOff']; row = np.repeat(np.arange(n), np.diff(off)); W0[row, a['wBone']] = a['wVal']
        M = {}   # Finger zur Faust krümmen
        for sd in ('L', 'R'):
            c = lambda k: J[f'{k}.{sd}____head']; d = c('finger3-1') - c('wrist'); nrm = np.cross(d, c('finger5-1') - c('finger2-1')); nrm *= np.sign(nrm @ np.array([-1 if sd == 'L' else 1, -0.4, 0])); nrm /= np.linalg.norm(nrm)
            for f in range(1, 6):
                X = np.eye(4)
                for q in range(1, 4):
                    k = f'finger{f}-{q}'; h = c(k); dr = J[f'{k}.{sd}____tail'] - h; ax = np.cross(dr, nrm); th = fist * ((1.15, 1.45, 0.9)[q - 1] if f > 1 else (0.35, 0.45, 0.5)[q - 1]); R = np.eye(4); r = axr(ax, th); R[:3, :3] = r; R[:3, 3] = h - r @ h; X = X @ R; M[bi[k + '.' + sd]] = X.copy()
            J['grip.' + sd] = (c('finger2-1') + c('finger4-1')) / 2 + nrm * 0.33 - d / np.linalg.norm(d) * 0.05
        S = np.tile(np.eye(4), (len(bo), 1, 1))
        for k, x in M.items(): S[k] = x
        P = np.einsum('vb,bij,vj->vi', W0, S[:, :3], np.c_[P, np.ones(n)])
        g = np.array([group(b['name']) for b in bo]); W = np.zeros((n, NB)); np.add.at(W.T, g, W0.T); W /= W.sum(1, keepdims=True) + 1e-9
        y0 = P[:13380, 1].min(); k = 1.8 / np.ptp(P[:13380, 1]); f = lambda p: (p - [0, y0, 0]) * k; s.P = f(P); s.W = W; s.k = k; s.raw = P; s.J = {q: f(v) for q, v in J.items()}
        s.F = a['faceVerts'].reshape(-1, 4).astype(int); s.U = a['uvs'].reshape(-1, 2)[a['faceUVs']].reshape(-1, 4, 2); s.skin = f'skin_{skin}.jpg'; s.reg = a['regions']
        s.N = s.normals(s.P[:13380], s.F); s.dom = W[:13380].argmax(1); h = s.J
        L = {'hips': h['root____head'] + [0, 0.0, 0], 'spine': h['spine04____head'], 'chest': h['spine02____head'], 'head': h['neck02____head']}
        for x, X in (('l', 'L'), ('r', 'R')):
            for b, q in (('upperarm', 'upperarm01'), ('lowerarm', 'lowerarm01'), ('hand', 'wrist'), ('upperleg', 'upperleg01'), ('lowerleg', 'lowerleg01'), ('foot', 'foot')): L[f'{b}.{x}'] = h[f'{q}.{X}____head']
        s.H = L; s.grip = {'l': s.J['grip.L'], 'r': s.J['grip.R']}; s.hc = (h['head____head'] + h['head____tail']) / 2; s.top = 1.8
        for b, sc in big:   # einzelne Glieder verdicken
            i = BI[b]; w = W[:, i:i + 1]; c = L[b]; s.P[:] = s.P + w * (s.P - c) * (np.array(sc) - 1)
    @staticmethod
    def normals(P, F):
        N = np.zeros_like(P); n = np.cross(P[F[:, 2]] - P[F[:, 0]], P[F[:, 3 if F.shape[1] > 3 else 1]] - P[F[:, 1 if F.shape[1] > 3 else 0]]); n = n if F.shape[1] > 3 else -n * -1
        for i in range(F.shape[1]): np.add.at(N, F[:, i], n)
        return N / (np.linalg.norm(N, axis=1)[:, None] + 1e-12)
    def ring(s, y, bones=(0, 1, 2), n=48, pad=0.0):
        """Umriss des Rumpfs in Höhe y als Radius je Winkel (0 = vorn, zur linken Seite)."""
        q = np.isin(s.dom, bones) & (abs(s.P[:13380, 1] - y) < 0.035); p = s.P[:13380][q]; a = np.arctan2(p[:, 0], p[:, 2]); r = np.hypot(p[:, 0], p[:, 2]); R = np.zeros(n)
        for i in range(n): d = abs((a - i / n * 2 * PI + PI) % (2 * PI) - PI); w = d < 0.22; R[i] = r[w].max() if w.any() else 0
        R[R == 0] = np.median(R[R > 0]); R = (np.roll(R, 1) + R * 2 + np.roll(R, -1)) / 4 + pad; return lambda ang: float(np.interp((ang / (2 * PI)) % 1 * n, np.arange(n + 1), np.r_[R, R[0]]))

class Man:
    """Sammelt Haut, Rüstungsschalen und freie Teile."""
    def __init__(s, lod, tris, **kw): s.b = Body(**kw); s.lod = lod; s.tris = tris; s.K = Kit(NB, lod); s.sh = []; s.gone = np.zeros(13380, bool); s.B = BI
    def m(s, *bones): return np.isin(s.b.dom, [BI[x] for x in bones])
    def shell(s, mask, off, col, rm, team=0, smooth=3, rim=0.012, hide=True, share=1.0, warp=None, rigid=None, noise=0):
        b = s.b; F = b.F[mask[b.F].all(1)]
        if not len(F): return
        P = b.P[:13380].copy(); used = np.unique(F); o = np.array([off(p) for p in P[used]]) if callable(off) else np.full(len(used), off); nb = [[] for _ in range(13380)]
        E = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 3]], F[:, [3, 0]]]); Q = P.copy(); cn = np.zeros(13380); np.add.at(cn, E[:, 0], 1); np.add.at(cn, E[:, 1], 1)
        for _ in range(smooth): A = np.zeros_like(Q); np.add.at(A, E[:, 0], Q[E[:, 1]]); np.add.at(A, E[:, 1], Q[E[:, 0]]); Q[used] = 0.4 * Q[used] + 0.6 * A[used] / cn[used][:, None]
        N = b.normals(Q, F); base = P[used] + b.N[used] * o[:, None]; Q[used] = Q[used] + N[used] * o[:, None]; d = ((Q[used] - P[used]) * b.N[used]).sum(1); low = np.maximum(0, o * 0.7 - d); Q[used] += b.N[used] * low[:, None]
        if noise: r = np.random.default_rng(4); Q[used] += N[used] * (r.normal(size=(len(used), 1)) * noise)
        if smooth:   # gezackte Ränder glätten
            cnt = {}
            for f in F:
                for i in range(4): e = (int(f[i]), int(f[(i + 1) % 4])); cnt[e] = 1
            B = np.array([e for e in cnt if (e[1], e[0]) not in cnt]).reshape(-1, 2)
            if len(B):
                bv = np.unique(B); dg = np.zeros(13380); np.add.at(dg, B.ravel(), 1); bv = bv[dg[bv] == 2]
                for _ in range(14): A = np.zeros_like(Q); np.add.at(A, B[:, 0], Q[B[:, 1]]); np.add.at(A, B[:, 1], Q[B[:, 0]]); Q[bv] = 0.4 * Q[bv] + 0.3 * A[bv]
        if warp: Q[used] = np.array([warp(p) for p in Q[used]])
        W = b.W[:13380].copy()
        if rigid is not None: W[:] = 0; W[:, BI[rigid]] = 1
        if rim:   # Rand nach innen ziehen: gibt der Platte sichtbare Dicke
            e = {}; 
            for f in F:
                for i in range(4): x, y = int(f[i]), int(f[(i + 1) % 4]); e[(x, y)] = 1
            bd = [(x, y) for (x, y) in e if (y, x) not in e]; vs = sorted({v for x in bd for v in x}); mp = {v: 13380 + i for i, v in enumerate(vs)}; Q = np.concatenate([Q, np.array([Q[v] - (N[v] * (rim + 0.004)) for v in vs]).reshape(-1, 3)]); W = np.concatenate([W, W[vs]]); F = np.concatenate([F, np.array([[y, x, mp[x], mp[y]] for x, y in bd]).reshape(-1, 4)])
        s.sh.append(dict(P=Q, F=F, W=W, col=col, rm=rm, team=team, share=share)); 
        if hide:
            q = mask.copy(); nm = ~mask
            for i in range(4):   # Randpunkte sichtbar lassen
                for j in range(4): q[b.F[nm[b.F[:, i]], j]] = False
            s.gone |= q
    def proxy(s, f, col=None, rm=(0.5, 0, toon.HAIR, 0), team=0, grow=0.0, cut=None, bones=None, image=None, amin=60):
        """Haare, Augen, Kleidung aus MakeHuman, an den Körper gebunden."""
        m, a = load(f'proxies/{f}.pack'); r = a['refs'].reshape(-1, 3); w = a['weights'].reshape(-1, 3); o = a['offsets'].reshape(-1, 3); R = s.b.raw; sc = []
        for ax, (i, j, d) in enumerate(m['scale']): sc.append(abs(R[i, ax] - R[j, ax]) / d)
        q = (R[r] * w[..., None]).sum(1) + o * sc; y0 = R[:13380, 1].min(); P = (q - [0, y0, 0]) * s.b.k; W = (s.b.W[r] * w[..., None]).sum(1); W /= W.sum(1, keepdims=True)
        if f.startswith('hair'):   # Haare nur an Kopf und Brust binden, sonst ziehen die Arme sie hoch
            t = np.clip((P[:, 1] - s.b.H['head'][1] - 0.0) / 0.10, 0, 1); W[:] = 0; W[:, 3] = t; W[:, 2] = 1 - t
        if bones is not None: W[:] = 0; W[:, BI[bones]] = 1
        n = a['faceSizes'].astype(int); F = a['faceVerts'].astype(int); U = a['uvs'].reshape(-1, 2)[a['faceUVs']]
        if (n == 4).all() or n.min() == 4: F = F.reshape(-1, 4); U = U.reshape(-1, 4, 2)
        else: st = np.r_[0, np.cumsum(n)[:-1]]; F = np.array([[F[k], F[k + 1], F[k + 2], F[k + (3 if c > 3 else 2)]] for k, c in zip(st, n)]); U = np.array([[U[k], U[k + 1], U[k + 2], U[k + (3 if c > 3 else 2)]] for k, c in zip(st, n)])
        im = image or (m.get('material') or {}).get('diffuse'); C = None
        if im:
            t = tex(im); h, ww = t.shape[:2]; C = t[np.clip(((1 - U[..., 1]) * h).astype(int), 0, h - 1), np.clip((U[..., 0] * ww).astype(int), 0, ww - 1)]
            if t[..., 3].min() < 200:
                mu = U.mean(1); al = t[np.clip(((1 - mu[:, 1]) * h).astype(int), 0, h - 1), np.clip((mu[:, 0] * ww).astype(int), 0, ww - 1), 3]; k = al > amin; F, C = F[k], C[k]
            C = C[..., :3]
        if cut: k = np.array([not cut(p) for p in P[F].mean(1)]); F = F[k]; C = C[k] if C is not None else None
        N = s.b.normals(P, F); P = P + N * grow; tri = np.concatenate([F[:, [0, 1, 2]], F[:, [0, 2, 3]]]); ok = (tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])
        CC = np.concatenate([C[:, [0, 1, 2]], C[:, [0, 2, 3]]]) if C is not None else np.zeros((len(tri), 3, 3))
        if col is not None:
            lu = CC @ [0.3, 0.59, 0.11]; CC = (lu / max(1, lu.mean()))[..., None].clip(0.8, 1.25) * np.array(col, float) if C is not None else np.tile(np.array(col, float), (len(tri), 3, 1))
        tri, CC = tri[ok], CC[ok]; s.K.c.append(dict(P=P, L=tri, N=N[tri], C=CC, tm=np.full((len(tri), 3), float(team)), rm=np.tile(np.array(rm, float), (len(tri), 3, 1)), W=W))
    def skirt(s, y0, y1, r1, col, rm, team=0, folds=9, amp=0.02, pad=0.02, open_=None, z1=None, nv=14, flare=0.8, back=0.0, legs=0.97, ragged=0.0):
        pad = pad + 0.012; r1 = tuple(v * 1.14 for v in r1) if isinstance(r1, tuple) else r1 * 1.14; z1 = z1 and z1 * 1.14; R0 = s.b.ring(y0, pad=pad); lh = s.b.H['upperleg.l'][1]; kn = s.b.H['lowerleg.l'][1]; rr = r1 if isinstance(r1, tuple) else (r1, z1 or r1 * 0.85); rg = np.random.default_rng(2).random(64)
        def f(u, v):
            u0, u1 = open_ or (0, 1); a = (u0 + (u1 - u0) * u) * 2 * PI; e = 1 / math.sqrt((math.sin(a) / rr[0]) ** 2 + (math.cos(a) / rr[1]) ** 2); r = R0(a) * (1 - v ** flare) + e * v ** flare + amp * v * math.sin(a * folds + math.sin(a * 3)) ; y = y0 + (y1 - y0) * v - (ragged * 0.45 * rg[int(a / (2 * PI) * 47) % 64] * v * v); return (math.sin(a) * r, y, math.cos(a) * r - back * v)
        def w(p):
            t = max(0, min(1, (lh + 0.03 - p[1]) / 0.42)) * legs; k = max(0, min(1, (kn + 0.05 - p[1]) / 0.25)) * 0.7; l = min(1, max(0, 0.5 + p[0] / 0.16)); return [(0, 1 - t), (10, t * l * (1 - k)), (13, t * (1 - l) * (1 - k)), (11, t * l * k), (14, t * (1 - l) * k)]
        n = s.K.n(folds * 7); 
        if open_:
            P = [f(i / n, j / nv) for j in range(nv + 1) for i in range(n + 1)]; Q = [[j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1] for j in range(nv) for i in range(n)]
        else: P = [f(i / n % 1, j / nv) for j in range(nv + 1) for i in range(n + 1)]; Q = [[j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1] for j in range(nv) for i in range(n)]
        s.two(P, Q, col, rm, w, team)
    def two(s, P, Q, col, rm, w, team=0, th=0.012):
        """dünner Stoff mit Vorder- und Rückseite"""
        P = np.asarray(P, float); Q = np.asarray(Q); N = s.b.normals(P, Q); c = col if callable(col) else None; dark = (lambda p: np.array(col(p)) * 0.55) if c else np.array(col, float) * 0.55
        s.K.add(P, Q, col, rm, w, team, keep=True); s.K.add(P - N * th, Q[:, ::-1], dark, rm, w, team, keep=True)
    def cape(s, col, rm, team=1, w0=0.17, w1=0.36, y0=None, y1=0.28, z=None, folds=5, amp=0.028, ragged=0.0, nv=16):
        H = s.b.H; y0 = y0 or H['upperarm.l'][1] + 0.045; bk = -s.b.ring(H['chest'][1] + 0.12, pad=0.03)(PI) if z is None else z; s.cy = (y0, (y0 + y1) / 2 + 0.12, bk); n = s.K.n(folds * 6); rg = np.random.default_rng(5).random(80)
        def f(u, v): x = (u - 0.5) * 2; wd = w0 + (w1 - w0) * v ** 0.7; sh = (1 - v) ** 6; return (x * wd, y0 + (y1 - y0) * v - ragged * 0.45 * rg[int(u * 31)] * v ** 3 - 0.02 * x * x * sh, bk * (1 - 0.55 * x * x * sh) - 0.07 * v + amp * (0.25 + v) * math.sin(u * folds * 2 * PI) * min(1, v * 4) + 0.05 * x * x * (1 - v))
        ym = s.cy[1]
        def w(p): k = ease((y0 - p[1]) / 0.14); q = ease((ym + 0.12 - p[1]) / 0.24); return [(2, 1 - k), (18, k * (1 - q)), (19, k * q)]
        P = [f(i / n, j / nv) for j in range(nv + 1) for i in range(n + 1)]; Q = [[j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i] for j in range(nv) for i in range(n)]; s.two(P, Q, col, rm, w, team)
    def head(s, prof, col, rm, n=32, team=0, z=1.14, dz=0.0, sharp=0.6, mod=None, bone='head', tilt=0.0, c=None):
        """Drehkörper um den Kopf; Höhen relativ zur Kopfmitte"""
        
        if len(prof) > 4:   # Profil abrunden
            q = [prof[0]]
            for a, b in zip(prof, prof[1:]): a, b = np.array(a), np.array(b); q += [a * 0.78 + b * 0.22, a * 0.22 + b * 0.78]
            prof = q + [prof[-1]]
        c = s.b.hc if c is None else np.array(c); M = np.eye(4); M[:3, :3] = axr(np.array([1., 0, 0]), tilt) @ np.diag([1, 1, z]); M[:3, 3] = c + [0, 0, dz]; s.K.lathe(prof, n, col, rm, BI[bone], team, m=M, sharp=sharp, mod=mod)
    def beard(s, l, col, y=None):
        """Bart aus einzelnen Strähnen rund um Kinn und Oberlippe"""
        b = s.b; P = b.P[:13380]; mo = b.J['oris05____head']; q = (b.dom == 3) & (P[:, 1] < mo[1] + 0.012) & (P[:, 1] > mo[1] - 0.075) & (P[:, 2] > b.hc[2] + 0.0) & (abs(P[:, 0]) < 0.075) & (b.N[:, 1] < 0.75); q &= ~((abs(P[:, 0]) < 0.026) & (abs(P[:, 1] - mo[1]) < 0.012)); ix = np.nonzero(q)[0]; r = np.random.default_rng(6); n = 40 if s.lod == 0 else 20
        pick = [ix[r.integers(len(ix))]]; d = np.linalg.norm(P[ix] - P[pick[0]], axis=1)
        for _ in range(n - 1): k = ix[d.argmax()]; pick.append(k); d = np.minimum(d, np.linalg.norm(P[ix] - P[k], axis=1))
        for i in pick:
            p, N = P[i], b.N[i]; f = max(0.25, 1 - abs(p[0]) / 0.085); L = l * f * (0.75 + 0.4 * r.random()) * (0.45 if p[1] > mo[1] else 1); d1 = np.array([-p[0] * 0.8, -1, 0.35]); d1 /= np.linalg.norm(d1); w = r.normal(size=3) * 0.012
            pts = [p - N * 0.004 + (N * 0.020 * math.sin(min(1, t * 2.2) * PI / 2)) + d1 * L * t + w * math.sin(t * 5) + np.array([0, 0, -0.35 * L * t * t]) for t in np.linspace(0, 1, 6)]; s.K.tube(pts, lambda v: 0.0165 * (0.75 + 0.5 * v) * (1.02 - v ** 2.5), tuple(np.clip(np.array(col) * (0.88 + 0.24 * r.random()), 0, 255)), (0.6, 0, toon.HAIR, 0), 3, n=7)
        s.shell(q, 0.006, col, (0.7, 0, toon.HAIR, 0), smooth=1, hide=False, share=0.25, rigid='head')
    def fist(s, x, col, rm, k=1.0):
        """runde Comic-Faust um den Griff statt anatomischer Finger"""
        b = s.b; X = x.upper(); J = b.J; h = b.H['hand.' + x]; kn = [J[f'finger{f}-1.{X}____head'] for f in (2, 3, 4, 5)]; mk = sum(kn) / 4; d = mk - h; L = np.linalg.norm(d); d /= L; g = b.grip[x]; n = g - mk; n -= d * (n @ d); n /= np.linalg.norm(n) + 1e-9; a = kn[0] - kn[3]; a -= d * (a @ d) + n * (a @ n); a /= np.linalg.norm(a); B = BI['hand.' + x]; K = s.K; r = 0.0165 * k
        M = np.eye(4); M[:3, :3] = np.c_[a, d, np.cross(a, d)]; M[:3, 3] = h + d * L * 0.52; K.ball(1.0, (0, 0, 0), col, rm, B, sc=(0.043 * k, 0.056 * k, 0.029 * k), n=18, m=M)
        for i in range(4): c = mk + a * (1.5 - i) * 0.0235 * k; K.tube([c + d * u + n * v for u, v in ((-0.022, -0.004), (0.004, -0.004), (0.022, 0.006), (0.030, 0.024), (0.022, 0.044), (0.002, 0.052), (-0.010, 0.046))], lambda v: r * (0.55 + 0.55 * math.sin(min(1, 0.22 + v * 0.75) * PI) ** 0.6), col, rm, B, n=10)
        c = h + d * L * 0.35 + a * 0.036 * k; K.tube([c, c + d * 0.024 + a * 0.012 + n * 0.012, c + d * 0.046 + a * 0.006 + n * 0.034, c + d * 0.052 - a * 0.014 + n * 0.052, c + d * 0.050 - a * 0.030 + n * 0.058], lambda v: r * (0.75 + 0.45 * math.sin(min(1, 0.25 + v * 0.75) * PI)), col, rm, B, n=10); s.gone |= s.m('hand.' + x); s.hd = getattr(s, 'hd', '') + x
    def face(s, iris=(90, 60, 36), brow=(70, 44, 28), glow=None, angry=0.5, size=1.0, lash=False):
        """große gemalte Augen mit Glanzpunkt, dazu dicke Brauen"""
        K = s.K; hc = s.b.hc
        for x, S in ((1, 'L'), (-1, 'R')):
            e = s.b.J[f'eye.{S}____head']; r = 0.0275 * size; c = e + [x * 0.001, 0, -0.002]; W = (0.22, 0, 0, 0)
            K.ball(r, c, (250, 250, 250) if not glow else (226, 250, 255), W, 3, sc=(1.0, 1.12, 0.92), n=22); f = np.array([-x * 0.10, 0.0, 1.0]); f /= np.linalg.norm(f)
            def disc(k, d, col, rm, off=(0, 0)): q = c + f * r * d + np.array([off[0], off[1], 0]); K.ball(k, q, col, rm, 3, sc=(1, 1.12, 0.30), n=16)
            disc(r * 0.60, 0.80, tuple(v * 0.55 for v in iris) if not glow else glow, W if not glow else (0.3, 0, 0, 1.6)); disc(r * 0.52, 0.84, iris if not glow else glow, W if not glow else (0.3, 0, 0, 2.4)); disc(r * 0.31, 0.93, (18, 14, 20), W); disc(r * 0.15, 1.0, (255, 255, 255), (0.3, 0, 0, 1.0), (r * 0.17, r * 0.24))
            pts = [e + [x * dx, dy + 0.034 * size + (0.012 * angry) * (dx / 0.026), dz + 0.027] for dx, dy, dz in ((-0.026, -0.004, 0.001), (-0.010, 0.004, 0.004), (0.010, 0.007, 0.002), (0.030, 0.001, -0.011))]
            if brow: K.tube(pts, lambda v: 0.0085 * (0.65 + 0.6 * math.sin(min(1, v * 0.9 + 0.25) * PI)), brow, (0.7, 0, toon.HAIR, 0), 3, n=8)
            if lash: K.tube([c + np.array([x * math.sin(a) * r * 1.05, math.cos(a) * r * 1.14, r * 0.5 * math.cos(a * 0.7)]) for a in np.linspace(-1.1, 1.35, 9)], lambda v: 0.0034 * (0.5 + v), (30, 20, 24), (0.6, 0, 0, 0), 3, n=6)
    def done(s, colskin=None, rmskin=(0.42, 0, 0, 0), eyes='brown', noskin=False):
        b = s.b
        if not noskin:
            sc = tuple(np.clip(smoothskin(b.skin).mean((0, 1)) * [1.04, 0.98, 0.96], 0, 255))
            for x in 'lr':
                if x not in getattr(s, 'hd', ''): s.fist(x, sc, rmskin)
        out = list(s.K.c); A = []
        if not noskin:
            F = b.F[~s.gone[b.F].any(1)]; U = b.U[~s.gone[b.F].any(1)]; tri = np.concatenate([F[:, [0, 1, 2]], F[:, [0, 2, 3]]]); uv = np.concatenate([U[:, [0, 1, 2]], U[:, [0, 2, 3]]]); hq = (b.dom[tri] == 3).all(1)
            for k in (hq, ~hq):
                if k.any(): A.append((b.P[:13380], tri[k], uv[k], b.W[:13380], None))
        for q in s.sh: F = q['F']; tri = np.concatenate([F[:, [0, 1, 2]], F[:, [0, 2, 3]]]); A.append((q['P'], tri, None, q['W'], q))
        have = sum(len(c['L']) for c in out); area = [np.linalg.norm(np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]]), axis=1).sum() * ((3.2 if (W[t[0, 0]].argmax() == 3) else 0.7) if q is None else q['share']) for P, t, uv, W, q in A]; left = max(1500, s.tris[s.lod] - have)
        for (P, t, uv, W, q), ar in zip(A, area):
            us, inv = np.unique(t, return_inverse=True); t2 = inv.reshape(-1, 3); vu = np.zeros((len(us), 2))
            if uv is not None: vu[t2.ravel()] = uv.reshape(-1, 2)
            P2, L, N, U, _, WW = refine(P[us], t2, vu, np.zeros(len(t2), int), W[us], max(50, int(left * ar / sum(area))), 0); n = len(L)
            if q is None:
                if colskin is None: 
                    tx = smoothskin(b.skin); h, w = tx.shape[:2]; C = tx[np.clip(((1 - U[..., 1]) * h).astype(int), 0, h - 1), np.clip((U[..., 0] * w).astype(int), 0, w - 1), :3]; mo, ey = b.J['oris05____head'], b.J['eye.L____head']; fr = (P2[:, 2] > b.hc[2]) & (P2[:, 1] > b.H['head'][1])
                    li = np.exp(-(P2[:, 0] / 0.027) ** 4 - ((P2[:, 1] - mo[1] - 0.004) / 0.0085) ** 4) * fr * (0.75 if 'female' in b.skin else 0.35); bl = np.exp(-((abs(P2[:, 0]) - 0.050) / 0.020) ** 2 - ((P2[:, 1] - ey[1] + 0.045) / 0.018) ** 2) * fr * 0.45 + np.exp(-(P2[:, 0] / 0.016) ** 2 - ((P2[:, 1] - ey[1] + 0.042) / 0.016) ** 2) * fr * 0.35; k = li[L][..., None]; C = C * (1 - k) + np.array([196, 74, 70.]) * k; k = bl[L][..., None]; C = C * (1 - k) + np.array([238, 118, 92.]) * k
                else: C = np.array([colskin(p) for p in P2])[L] if callable(colskin) else np.tile(np.array(colskin, float), (n, 3, 1))
                rm, tm = rmskin, 0
            else: C = np.array([q['col'](p) for p in P2], float)[L] if callable(q['col']) else np.tile(np.array(q['col'], float), (n, 3, 1)); rm, tm = q['rm'], q['team']
            out.append(dict(P=P2, L=L, N=N, C=C.astype(float), tm=np.full((n, 3), float(tm)), rm=np.tile(np.array(rm, float), (n, 3, 1)), W=WW))
        for c in out:
            if c['W'].shape[1] < NB: c['W'] = np.pad(c['W'], ((0, 0), (0, NB - c['W'].shape[1])))
        return out

class Mover:
    """Überträgt die KayKit-Bewegung: Drehungen gegenüber der Ruhehaltung, eigene Knochenlängen, Füße auf dem Boden."""
    def __init__(s, b, rig, libs, cy=None, stance=0.0):
        g = s.g = glb(rig); s.libs = [glb(x) for x in libs]; s.b = b; s.cy = cy; nm = lambda k: g.name[k]; s.st = stance
        rest = {k: g.world(nm(k)) for k in BONES[:16]}; rot = lambda m: m[:3, :3] / np.cbrt(np.linalg.det(m[:3, :3])); s.rr = {k: rot(v) for k, v in rest.items()}; s.rot = rot; s.kh = rest['hips'][:3, 3]; s.A = {k: np.eye(3) for k in BONES[:16]}; H = b.H
        for x in 'lr':
            for k, q in (('upperarm', 'lowerarm'), ('lowerarm', 'hand'), ('upperleg', 'lowerleg'), ('lowerleg', 'foot')): s.A[f'{k}.{x}'] = rotv(H[f'{q}.{x}'] - H[f'{k}.{x}'], np.array([1.0 if x == 'l' else -1.0, 0, 0]) if 'arm' in k else np.array([0, -1.0, 0]))
            s.A['hand.' + x] = s.A['lowerarm.' + x]
        s.ratio = H['upperleg.l'][1] / rest['upperleg.l'][1, 3]; s.foot0 = min(rest['foot.l'][1, 3], rest['foot.r'][1, 3]); r = np.random.default_rng(1).choice(13380, 700, replace=False); s.V = np.c_[b.P[r], np.ones(700)]; s.VW = b.W[r]
    def at(s, clip, t):
        g = s.g; lib = next(l for l in s.libs if clip in l.anims); p = g.sample(lib, clip, t); H = s.b.H
        for d in [i for i in g.joints if g.nodes[i].get('name') == 'root']: p.pop(d, None)
        w = {k: g.world(g.name[k], p) for k in BONES[:16]}; X = {}; M = np.tile(np.eye(4), (NB, 1, 1)); pos = {}
        for i, k in enumerate(BONES[:16]):
            D = s.rot(w[k]) @ s.rr[k].T @ s.A[k]; X[k] = D
            if i == 0: pos[k] = H[k] + (w[k][:3, 3] - s.kh) * [s.ratio, s.ratio, s.ratio]
            else: q = BONES[PAR[i]]; pos[k] = pos[q] + X[q] @ (H[k] - H[q])
            M[i, :3, :3] = D; M[i, :3, 3] = pos[k] - D @ H[k]
        lo = np.einsum('vb,bij,vj->vi', s.VW, M[:, :3], s.V)[:, 1].min(); fy = min(w['foot.l'][1, 3], w['foot.r'][1, 3]) - s.foot0; up = max(0, fy) * s.ratio if pos['hips'][1] > 0.45 * H['hips'][1] else 0; M[:16, 1, 3] += up * 0.8 - lo
        for x, k in (('l', 16), ('r', 17)):
            sl = g.world(g.name['handslot.' + x], p); R = s.rot(sl); h = M[BI['hand.' + x]]; gp = h[:3, :3] @ s.b.grip[x] + h[:3, 3]; M[k, :3, :3] = R; M[k, :3, 3] = gp
        return M
    def cape(s, M, run, u, c):
        if not s.cy: return M
        y0, ym, bk = s.cy; q = M[2]; yaw = math.atan2(q[0, 2], q[2, 2]); up = q[1, 1]; R = axr(np.array([0, 1., 0]), yaw); w = 2 * PI * u
        if up < 0.55 or c in ('die', 'die2'): R = q[:3, :3]; a1 = a2 = 0.02
        else: a1, a2 = (0.62 + 0.07 * math.sin(w * 2), 0.28 + 0.12 * math.sin(w * 2 - 1)) if run else (0.10 + 0.03 * math.sin(w), 0.03 + 0.03 * math.sin(w - 1)) if c in ('idle', 'win') else (0.30 * math.sin(PI * min(1, u * 1.2)) + 0.08, 0.2 * math.sin(PI * u)) if c != 'fall' else (1.7, 0.4)
        p0 = np.array([0, y0, bk]); p1 = np.array([0, ym, bk - 0.03]); r1 = R @ axr(np.array([1., 0, 0]), a1); o = q[:3, :3] @ p0 + q[:3, 3]; r2 = r1 @ axr(np.array([1., 0, 0]), a2); M[18, :3, :3] = r1; M[18, :3, 3] = o - r1 @ p0; o2 = r1 @ p1 + M[18, :3, 3]; M[19, :3, :3] = r2; M[19, :3, 3] = o2 - r2 @ p1; return M

def make(build, h, rig, libs, mo, tris=(15000, 6000), stance=0, par={}):
    """liefert die Baufunktion für figures.py: Körper + Kleidung (build) und Bewegungen (mo)"""
    def extra(lod, names, g_):
        m = build(lod, tris); toon.paint(m.out); toon.warp(m, BONES, PAR, **par); ch = m.out; k = h / m.tall; mv = Mover(m.b, rig, libs, getattr(m, 'cy', None)); cl = {}; rg = {}
        for c, v in mo.items():
            if isinstance(v, list): cl[c] = sum(x[3] for x in v); rg[c] = v; continue   # Folge: (Bewegung, von, bis, Dauer)
            nm, a, b = v
            lib = next(l for l in mv.libs if nm in l.anims); du = lib.dur(nm); b = b or du
            if a == 'schlag':
                g = mv.g; ts = np.arange(0, du, 0.05); hw = np.array([[(g.world(g.name[q], g.sample(lib, nm, t)))[1, 3] for q in ('hand.r', 'hand.l')] for t in ts]); tp = ts[int(np.diff(hw, axis=0).min(1).argmin())]; a = max(0, tp - 0.5); b = min(du, tp + 0.45)
            cl[c] = b - a; rg[c] = (nm, a)
        for c in ch: c['P'] = c['P'] * k
        Sk = np.diag([k, k, k, 1.0]); Si = np.diag([1 / k, 1 / k, 1 / k, 1.0])
        def seq(L, t):
            s0 = 0; X = 0.14
            for i, (nm, a, b, d) in enumerate(L):
                if t <= s0 + d or i == len(L) - 1:
                    M = mv.at(nm, a + (b - a) * min(1, (t - s0) / d))
                    if i and t - s0 < X: q = ease((t - s0) / X); p = L[i - 1]; M = M * q + mv.at(p[0], p[2]) * (1 - q)
                    return M
                s0 += d
        def pose(c, u, t):
            if isinstance(rg[c], list): M = seq(rg[c], t)
            else: nm, a = rg[c]; M = mv.at(nm, a + t)
            M = mv.cape(M, c == 'run', u, c); return [Sk @ q @ Si for q in M]
        return dict(chunks=ch, bones=list(range(NB)), clips=cl, pose=pose)
    return extra
