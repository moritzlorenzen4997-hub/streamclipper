"""Schmuck für alle Orte der Karte, nach hochland.py aufrufen:  python3 dorfschmuck.py <assets>
1. Wave Function Collapse füllt freie Plätze zwischen den Häusern (Gärten mit Zaun, Holz, Kisten, Fässer, Bänke, Heu) nach Nachbarschaftsregeln
2. Fahnenleinen von Haus zu Haus in Städten und Dörfern   3. Fernrohre auf den Aussichtskanzeln"""
import sys, os, json, math, random, numpy as np; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
O = sys.argv[1]; W = json.load(open(O + '/welt/welt.json')); N = W['n']; ho = np.fromfile(O + '/welt/hoehe.bin', '<f4').reshape(N, N); ma = np.fromfile(O + '/welt/maske.bin', 'u1').reshape(N, N, 4)
q_ = lambda v: min(N - 1, max(0, round((v + W['halb']) / W['zelle']))); HL = lambda x, z: float(ho[q_(z), q_(x)]); W['obj'] = [o for o in W['obj'] if len(o) < 7]; W['koll'] = [k for k in W['koll'] if len(k) < 7 or k[6] < len(W['obj'])]
tal = lambda o: o.get('tal') or o['id']; ORTE = W['staedte'] + W['zonen'] + [w for w in W['weiler'] if w['id'] != 'wHS']; HS = W.get('himmelstieg'); M = 3.0
# Baustein: Gewicht, erlaubte Nachbarn (h Haus, w Weg, alles andere Bausteine), Modelle je Tal
BAU = dict(leer=(5.5, 'h w leer garten beet holz kiste fass bank heu'), garten=(4.0, 'h w leer garten beet bank'), beet=(1.6, 'h garten beet'), holz=(1.3, 'h leer holz kiste'), kiste=(1.2, 'h w leer kiste fass holz'), fass=(1.0, 'h w leer kiste'), bank=(.8, 'h w leer garten'), heu=(.8, 'h leer heu'))
BAU = {k: (g, set(n.split())) for k, (g, n) in BAU.items()}; darf = lambda a, b: (b in BAU[a][1]) and (b in 'hw' or a in BAU[b][1])
MUSS = dict(holz='h', kiste='h', fass='h', beet='garten', bank='w')      # braucht mindestens einen solchen Nachbarn
DING = dict(holz=['woodcord', 'wood_pile', 'wood_sm_pile_a'], kiste=['crate_a', 'crate_pile', 'box', 'produce_bin_a'], fass=['barrel_a', 'waterbin_a', 'barrel_a_empty_01'], bank=['bench_1'], heu=['hay_small', 'hay_large'], beet=['basket_celt_a', 'zeug_hoe', 'food_sack', 'hay_small'])
EIGEN = dict(S=dict(heu=['stone_pile', 'brick_pile_01'], beet=['stone_pile', 'basket_celt_a']), D=dict(kiste=['crate_a', 'handcart_1_broken'], heu=['wheel_laying', 'handcart_1_broken'], beet=['block_granite', 'vase']), F=dict(heu=['wood_pile', 'plank_pile_big_01'], beet=['wood_sm_pile_a', 'basket_celt_a']), B=dict(fass=['barrel_a', 'vase', 'amphorae'], beet=['vase', 'basket_celt_a', 'produce_bin_a']))
ZAUN = dict(E='fence_stone_short', B='fence_stone_short', D='fence_rock_short', S='fence_rock_short', F='fence_rock_short')
mass = {}
def groesse(n):
    if n not in mass: g = json.load(open(f'{O}/dinge/{n}.gltf')); a = [g['accessors'][p['attributes']['POSITION']] for m in g['meshes'] for p in m['primitives']]; mass[n] = (np.min([q['min'] for q in a], 0), np.max([q['max'] for q in a], 0))
    return mass[n]
def setz(n, x, z, rot, s=1.0):
    y = HL(x, z); nr = len(W['obj']); W['obj'].append(['dinge/' + n, round(x, 2), round(y - .04, 2), round(z, 2), round(rot, 3), round(s, 2), 1]); lo, hi = groesse(n); c = (lo + hi) / 2 * s; e = (hi - lo) / 2 * s; cx = x + c[0] * math.cos(rot) + c[2] * math.sin(rot); cz = z - c[0] * math.sin(rot) + c[2] * math.cos(rot)
    if e[1] > .2 and max(e[0], e[2]) > .22: W['koll'].append([round(cx, 2), round(cz, 2), round(e[0] * .95, 2), round(e[2] * .95, 2), round(rot, 3), round(float(hi[1] * s), 2), nr])
K = np.array([[k[0], k[1], math.hypot(k[2], k[3]), k[2], k[3], k[4]] for k in W['koll']]); POI = [(p['x'], p['z'], 7) for p in W['poi'] if not p.get('weiler')]; ST = np.array([[p[0], p[1]] for l in W['wege'] + W['pfade'] for p in l]); summe = {}
def ort(o, r):
    cx, cz = o['v']; R = min(o['r'], 62); n = int(R / M); kn = K[np.hypot(K[:, 0] - cx, K[:, 1] - cz) < R + 20]; hs = o['haus']; Z = {}; fest = {}; lat = [q[:2] if isinstance(q, list) else [q.get('x', 0), q.get('z', 0)] for k in ('laternen', 'staende') for q in o.get(k, [])]
    for j in range(-n, n + 1):
        for i in range(-n, n + 1):
            x, z = cx + i * M, cz + j * M
            if math.hypot(x - cx, z - cz) > R: continue
            y = HL(x, z); m = ma[q_(z) - 1:q_(z) + 2, q_(x) - 1:q_(x) + 2]
            if len(kn): dx, dz = x - kn[:, 0], z - kn[:, 1]; c, s = np.cos(kn[:, 5]), np.sin(kn[:, 5]); a = np.abs(dx * c - dz * s) - kn[:, 3]; b = np.abs(dx * s + dz * c) - np.where(kn[:, 4] > 0, kn[:, 4], kn[:, 3]); d = np.hypot(np.maximum(a, 0), np.maximum(b, 0)).min()
            else: d = 99
            if d < 1.75: fest[i, j] = 'h' if min((math.hypot(x - h['x'], z - h['z']) for h in hs), default=99) < 12 else '-'; continue
            if m[..., 0].max() > 70 or m[..., 1].max() > 60 or min((math.hypot(x - h['tx'], z - h['tz']) for h in hs if 'tx' in h), default=99) < 4.2 or np.hypot(ST[:, 0] - x, ST[:, 1] - z).min() < 3: fest[i, j] = 'w'; continue
            if y < .8 or max(abs(HL(x + a, z + b) - y) for a in (-2, 2) for b in (-2, 2)) > .75 or any(math.hypot(x - p[0], z - p[1]) < p[2] for p in POI) or any(math.hypot(x - p[0], z - p[1]) < 2.5 for p in lat) or min((math.hypot(x - h['x'], z - h['z']) for h in hs), default=99) > 15: continue
            Z[i, j] = set(BAU)
    ring = ((1, 0), (-1, 0), (0, 1), (0, -1)); nb = lambda c: [(c[0] + a, c[1] + b) for a, b in ring]
    for versuch in range(40):
        F = {c: set(s) for c, s in Z.items()}
        def prop(l):
            while l:
                c = l.pop()
                for e in nb(c):
                    if e not in F: continue
                    ok = {t for t in F[e] if any(darf(t, s) for s in F[c])}
                    if ok != F[e]:
                        if not ok: return False
                        F[e] = ok; l.append(e)
            return True
        for c in F:
            for e in nb(c):
                if fest.get(e) in ('h', 'w'): F[c] = {t for t in F[c] if fest[e] in BAU[t][1]}
            F[c] = {t for t in F[c] if t not in MUSS or any(fest.get(e) == MUSS[t] or e in F and MUSS[t] in F[e] for e in nb(c))}
        gut = prop(list(F))
        while gut:
            offen = [c for c in F if len(F[c]) > 1]
            if not offen: break
            c = min(offen, key=lambda c: len(F[c]) + r.random() * .5); l = sorted(F[c]); l2 = [t for t in l if t not in MUSS or any(fest.get(e) == MUSS[t] or F.get(e) == {MUSS[t]} for e in nb(c))] or l
            F[c] = {r.choices(l2, [BAU[t][0] * (2.2 if t in 'garten beet' and any(F.get(e) == {'garten'} for e in nb(c)) else 1) for t in l2])[0]}; gut = prop([c])
        if gut: break
    else: return 0
    F = {c: next(iter(s)) for c, s in F.items()}; T = tal(o); D = DING | EIGEN.get(T, {}); frei = 0; menge = {'dinge': 90 if 'laeden' in o else 46}; vor = len(W['obj']); gar = {c for c, t in F.items() if t in ('garten', 'beet')}; weg = set()
    # zusammenhängende Gärten; jeder behält zur offenen Seite ein Tor
    for c0 in sorted(gar):
        if c0 in weg: continue
        teil = [c0]; weg.add(c0)
        for c in teil:
            for e in nb(c):
                if e in gar and e not in weg: weg.add(e); teil.append(e)
        if len(teil) < 2 or len(teil) > 14: [F.__setitem__(c, 'leer') for c in teil]; continue
        kan = [(c, e) for c in teil for e in nb(c) if fest.get(e) != 'h' and e not in gar]; kan.sort(key=lambda q: (fest.get(q[1]) != 'w', F.get(q[1]) != 'leer', r.random())); tor = kan[:max(1, len(kan) // 7)]
        lo, hi = groesse(ZAUN[T]); lang = max(hi[0] - lo[0], hi[2] - lo[2]); quer = hi[2] - lo[2] > hi[0] - lo[0]
        for c, e in kan:
            if (c, e) in tor or len(W['obj']) - vor > menge['dinge'] * .6: continue
            x, z = cx + (c[0] + e[0]) / 2 * M, cz + (c[1] + e[1]) / 2 * M; setz(ZAUN[T], x, z, (0 if c[0] == e[0] else math.pi / 2) + (math.pi / 2 if quer else 0), M / lang * 1.02)
    for c, t in F.items():
        if t not in D or len(W['obj']) - vor > menge['dinge']: continue
        x, z = cx + c[0] * M, cz + c[1] * M; zu = next((e for e in nb(c) if fest.get(e) == MUSS.get(t, 'h')), None); rot = math.atan2(zu[0] - c[0], zu[1] - c[1]) + (0 if t != 'bank' else math.pi) if zu else r.uniform(0, 6.28); n = r.choice(D[t]); lo, hi = groesse(n); br = max(hi[0] - lo[0], hi[2] - lo[2])
        setz(n, x + r.uniform(-.25, .25), z + r.uniform(-.25, .25), rot + r.uniform(-.12, .12), min(1.0, 2.7 / br) * r.uniform(.92, 1.04))
        if t in ('fass', 'kiste') and r.random() < .5: a = r.uniform(0, 6.28); setz(r.choice(['barrel_a', 'sack_1', 'basket_celt_a']), x + math.cos(a) * 1.15, z + math.sin(a) * 1.15, a, .95)
    for t in F.values(): summe[t] = summe.get(t, 0) + 1
    return len(W['obj']) - vor
print('WFC:', ' '.join(f"{o['name']} {ort(o, random.Random(1000 + i))}" for i, o in enumerate(ORTE))); print(summe)
# ── Fahnenleinen ──  beide Enden sitzen auf wirklichen Wand- oder Dachflächen, die Leine bleibt überall hoch über Kopf und Kamera
from fussabdruck import netz as _dreiecke
F = []; OB = [o for o in W['obj'] if len(o) < 7 and o[0].startswith('orte/')]; OX = np.array([[o[1], o[3]] for o in OB]); drei = {}
def flaechen(n):
    if n not in drei: drei[n] = _dreiecke(f'{O}/{n}.gltf')
    return drei[n]
def strahl(o, p, r, weit):      # nächster Treffer eines Strahls auf das Haus o, in Weltmaßen
    c, s_ = math.cos(o[4]), math.sin(o[4]); d = (np.array(p) - [o[1], o[2], o[3]]) / o[5]; lo = lambda q: np.array([q[0] * c - q[2] * s_, q[1], q[0] * s_ + q[2] * c]); a = lo(d); b = lo(np.array(r)); T_ = flaechen(o[0])
    e1 = T_[:, 1] - T_[:, 0]; e2 = T_[:, 2] - T_[:, 0]; h = np.cross(b, e2); det = (e1 * h).sum(1); ok = np.abs(det) > 1e-9; inv = np.where(ok, 1 / np.where(ok, det, 1), 0); w = a - T_[:, 0]; u = (w * h).sum(1) * inv; q = np.cross(w, e1); v = (q * b).sum(1) * inv; t = (e2 * q).sum(1) * inv; t = t[ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0)] * o[5]
    return float(t.min()) if len(t) and t.min() < weit else None
def anker(q, nach):      # Stelle an der Hausfront, hoch über dem Boden, die von nach aus frei zu sehen ist
    k = int(np.hypot(OX[:, 0] - q['x'], OX[:, 1] - q['z']).argmin()); o = OB[k]; dx, dz = o[1] - nach[0], o[3] - nach[2]; l = math.hypot(dx, dz) or 1; r = [dx / l, 0, dz / l]; st = max(0, l - 11)
    for h in (6.4, 6.0, 5.6, 5.2, 4.9, 4.6):
        y = max(HL(q['tx'], q['tz']), HL(*nach[::2])) + h; p = [nach[0] + r[0] * st, y, nach[2] + r[2] * st]; t = strahl(o, p, r, 11)
        if t is not None and strahl(o, [p[0], y - .35, p[2]], r, 11) is not None: return [p[0] + r[0] * (t + .06), y, p[2] + r[2] * (t + .06)]
def frei(a, b, haeuser):      # kein Haus, Baum oder Hang in der Leine, überall mindestens 2,9 m Luft bis zu den Fahnenspitzen
    a, b = np.array(a), np.array(b); d = b - a; l = float(np.linalg.norm(d)); r = (d / l).tolist()
    for i in range(1, 24):
        p = a + d * i / 24; y = p[1] - math.sin(i / 24 * math.pi) * l * .035 - .62
        if y - HL(p[0], p[2]) < 2.9: return False
    kurve = lambda t, tief: a + d * t - np.array([0, math.sin(t * math.pi) * l * .035 + tief, 0]); m_ = lambda i, v: min(1 - v / l, max(v / l, i / 5))
    for o in haeuser:
        if abs((o[1] - a[0]) * r[2] - (o[3] - a[2]) * r[0]) > 14 or not -14 < (o[1] - a[0]) * r[0] + (o[3] - a[2]) * r[2] < l + 14: continue
        for tief in (0, .55):
            for i in range(5):
                p, q = kurve(m_(i, .5 + tief * 1.6), tief), kurve(m_(i + 1, .5 + tief * 1.6), tief); w = float(np.linalg.norm(q - p)) or 1.0
                if strahl(o, p, ((q - p) / w).tolist(), w) is not None: return False
    return all(not (min(a[0], b[0]) - 3 < t[0] < max(a[0], b[0]) + 3 and min(a[2], b[2]) - 3 < t[1] < max(a[2], b[2]) + 3 and abs((t[0] - a[0]) * d[2] - (t[1] - a[2]) * d[0]) / l < 1.1) for t in HOCH)
# hohe schmale Hindernisse (Bäume, Masten, Statuen)
HOCH = [(k[0], k[1]) for k in W['koll'] if k[5] > 4 and max(k[2], k[3]) < 1.6 and not (len(k) > 6 and W['obj'][k[6]][0].startswith('orte/'))]
for o in ORTE:
    hs = [q for q in o['haus'] if 'tx' in q]; m = o.get('markt') if isinstance(o.get('markt'), list) else o['v']; hs.sort(key=lambda q: math.hypot(q['x'] - m[0], q['z'] - m[1])); viel = 9 if 'laeden' in o else 3; paare = []; n_ = {}
    nahe = [q for q in OB if math.hypot(q[1] - m[0], q[3] - m[1]) < 90]
    for i, a in enumerate(hs[:26]):
        for b in hs[i + 1:26]:
            d = math.hypot(a['tx'] - b['tx'], a['tz'] - b['tz'])
            if 6 < d < 26: paare.append((d + math.hypot((a['tx'] + b['tx']) / 2 - m[0], (a['tz'] + b['tz']) / 2 - m[1]), a, b))
    paare.sort(key=lambda q: q[0])
    for _, a, b in paare:
        if viel <= 0: break
        if n_.get(id(a), 0) > 1 or n_.get(id(b), 0) > 1: continue
        ea = anker(a, [b['tx'], 0, b['tz']]); eb = anker(b, [a['tx'], 0, a['tz']])
        if not ea or not eb or abs(ea[1] - eb[1]) > 2.5 or not 6 < math.dist(ea, eb) < 28 or not frei(ea, eb, nahe): continue
        # keine zwei Leinen kreuzen oder berühren sich
        mi = [(ea[0] + eb[0]) / 2, (ea[2] + eb[2]) / 2]
        if any(math.hypot((f[0] + f[3]) / 2 - mi[0], (f[2] + f[5]) / 2 - mi[1]) < 5 for f in F): continue
        for q in (a, b): n_[id(q)] = n_.get(id(q), 0) + 1
        F.append([round(v, 2) for v in ea + eb] + [tal(o)]); viel -= 1
print('Leinen je Ort:', len(F))
if HS and 'daecher' in HS:      # Himmelstieg: von der Burgspitze zu den Dächern, von Dächern zu Masten am Straßenrand
    D_ = HS['daecher']; W['maste'] = []
    for w in range(9): a = w / 9 * math.tau; k = min((d for d in D_ if 2.3 < d[3] < 3.3), key=lambda d: abs((math.atan2(d[1] - HS['z'], d[0] - HS['x']) - a + math.pi) % math.tau - math.pi)); F.append([HS['x'], HS['spitze'], HS['z'], k[0], k[2], k[1], 'F'])
    for i in range(3, len(D_) - 4, 5): a, b = D_[i], HS['rand'][i + 3]; F.append([a[0], min(a[2], b[2] + 4), a[1], b[0], b[2], b[1], 'F']); W['maste'].append([b[0], round(b[2] - 3.9, 2), b[1]])
W['fahnen'] = F; print('Leinen', len(F))
HB = lambda x, z: HL(x, z) + (10 if ma[q_(z), q_(x), 2] > 90 else 0)      # mit Baumkronen
# ── Fernrohre: von jeder Kanzel zum schönsten sichtbaren Ziel ──
W['fernrohr'] = []; ziele = [(o['v'][0], o['v'][1], HL(*o['v']) + 9, o['name']) for o in ORTE]; js, is_ = np.nonzero(ho > 88); w_ = np.random.default_rng(1).permutation(len(js))[:500]; ziele += [(is_[k] * 1.5 - 1536, js[k] * 1.5 - 1536, float(ho[js[k], is_[k]]) - 12, '') for k in w_]
KANZEL = [p for p in W['poi'] if p.get('mini') == 'aussicht'] + ([dict(x=-572.2, z=-1289.7, name='Himmelsblick', fest=1)] if HS else [])
for p in KANZEL:
    y = HL(p['x'], p['z']) + 1.8; best = (-1e9,); ziele_ = [(HS['x'], HS['z'], HS['spitze'] - 34, 'Himmelstieg')] if 'fest' in p else ziele; T = np.linspace(.03, .93, 90)
    for x, z, yz, n in ziele_:
        d = math.hypot(x - p['x'], z - p['z'])
        if not 130 < d < 1000: continue
        f = min(y * (1 - t) + yz * t - (HB if t * d > 75 and 'fest' not in p else HL)(p['x'] + (x - p['x']) * t, p['z'] + (z - p['z']) * t) for t in T); best = max(best, (min(f, 3) * 40 + (60 if n else 0) - abs(d - 380) * .12, x, z, yz, n, round(d), round(f, 1)))
    dx, dz = best[1] - p['x'], best[2] - p['z']; l = math.hypot(dx, dz); W['fernrohr'].append(dict(x=round(p['x'] + dx / l * 3.4 , 1), z=round(p['z'] + dz / l * 3.4, 1), zx=float(best[1]), zy=round(best[3], 1), zz=float(best[2]), name=p['name'])); print('Fernrohr', p['name'], best[4:], round(best[0]))
# Schneise vor jedem Fernrohr
def imweg(x, z):
    o = np.zeros(len(x), bool)
    for q in W['fernrohr']: lx, lz = q['zx'] - q['x'], q['zz'] - q['z']; l = math.hypot(lx, lz); lx /= l; lz /= l; a, b = x - q['x'], z - q['z']; v = a * lx + b * lz; o |= (np.hypot(a, b) < 7) | (v > 0) & (v < (170 if q['name'] == 'Himmelsblick' else 75)) & (np.abs(a * lz - b * lx) < 3 + v * .20)
    return o
for n_, k in (('bewuchs', 12), ('fern', 16)): a = np.fromfile(f'{O}/welt/{n_}.bin', '<f4').reshape(-1, k); a[imweg(a[:, 3], a[:, 11]), 7] = -400; a.tofile(f'{O}/welt/{n_}.bin')
roh = open(O + '/welt/stamm.bin', 'rb').read(); kopf = (384 * 384 + 1) * 4; a = np.frombuffer(roh[kopf:], '<f4').reshape(-1, 3).copy(); a[imweg(a[:, 0], a[:, 1]), 2] = 0; open(O + '/welt/stamm.bin', 'wb').write(roh[:kopf] + a.tobytes())
json.dump(W, open(O + '/welt/welt.json', 'w'), separators=(',', ':'), ensure_ascii=False)
