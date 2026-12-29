"""Schmuck für alle Orte der Karte, nach hochland.py aufrufen:  python3 dorfschmuck.py <assets>
1. Wave Function Collapse füllt freie Plätze zwischen den Häusern (Gärten mit Zaun, Holz, Kisten, Fässer, Bänke, Heu) nach Nachbarschaftsregeln
2. Fahnenleinen von Haus zu Haus in Städten und Dörfern   3. Fernrohre auf den Aussichtskanzeln"""
import sys, json, math, random, numpy as np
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
# ── Fahnenleinen ──
F = []
for o in ORTE:
    hs = [q for q in o['haus'] if 'tx' in q]; m = o.get('markt') if isinstance(o.get('markt'), list) else o['v']; hs.sort(key=lambda q: math.hypot(q['x'] - m[0], q['z'] - m[1])); viel = 16 if 'laeden' in o else 5; paare = []; n_ = {}
    for i, a in enumerate(hs[:30]):
        for b in hs[i + 1:30]:
            d = math.hypot(a['tx'] - b['tx'], a['tz'] - b['tz'])
            if 9 < d < 26: paare.append((d + math.hypot((a['tx'] + b['tx']) / 2 - m[0], (a['tz'] + b['tz']) / 2 - m[1]), a, b))
    paare.sort(key=lambda q: q[0])
    for _, a, b in paare:
        if viel <= 0: break
        if n_.get(id(a), 0) > 1 or n_.get(id(b), 0) > 1: continue
        e = []
        for q in (a, b): dx, dz = q['x'] - q['tx'], q['z'] - q['tz']; l = math.hypot(dx, dz) or 1; e += [q['tx'] + dx / l * 1.3, HL(q['tx'], q['tz']) + 4.6, q['tz'] + dz / l * 1.3]; n_[id(q)] = n_.get(id(q), 0) + 1
        F.append([round(v, 2) for v in e] + [tal(o)]); viel -= 1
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
