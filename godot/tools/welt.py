"""Erzeugt Landschaft, Orte und Bewuchs. Aufruf: welt.py <assets-Ordner> [Zwischenspeicher-Ordner]  ->  assets/welt/*
Die alten 1536 m kommen unverändert aus welt_kern.py; hier entsteht der Ring darum (2304 m), die Frostkrone,
die Königsstraße, Burgen, Weiler, Bühnen für Mini-Aufgaben, das Stufenraster und die fertigen Dateien."""
import sys, json, os, math, runpy, pickle, tempfile, shutil
import numpy as np
from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt, map_coordinates
from scipy.spatial import cKDTree; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import dijkstra
A = sys.argv[1]; O = A + '/welt'; os.makedirs(O, exist_ok=True); ZW = sys.argv[2] if len(sys.argv) > 2 else tempfile.mkdtemp(); HIER = os.path.dirname(os.path.abspath(__file__))
N = 1537; CELL = 1.5; HALF = 1152.; NK = 1025; HK = 768.; IK = (N - NK) // 2; KERN = np.s_[IK:IK + NK, IK:IK + NK]
ZELLE = 64.; NZ = int(2 * HALF / ZELLE)     # Bewuchszellen
RAND = 1085., 1140.                         # hier beginnt und endet der Abfall ins Meer
ax = np.arange(N) * CELL - HALF; X, Z = np.meshgrid(ax, ax); MAXI = np.maximum(np.abs(X), np.abs(Z))
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); lerp = lambda a, b, t: a + (b - a) * t
# ── Alter Kern ──
KN = ('h', 'h_vor', 'h_see', 'meer', 'm', 'dr', 'drp', 'weg', 'pflaster', 'wald', 'lava', 'acker', 'offen', 'V', 'obj', 'koll', 'belegt', 'ZONEN', 'WEILER', 'POI', 'wege', 'pfade', 'kreuz', 'felder', 'VUL', 'LAVA', 'SEEN', 'FL', 'BL', 'PASS', 'OBJ', 'info')
if not os.path.exists(ZW + '/kern.pkl'):
    t = ZW + '/kern'; os.makedirs(t + '/welt', exist_ok=True)
    for g in ('orte', 'dinge', 'baeume'): os.makedirs(f'{t}/{g}', exist_ok=True); shutil.copy(f'{A}/{g}/info.json', f'{t}/{g}/info.json')
    alt = sys.argv; sys.argv = ['welt_kern.py', t]; K = runpy.run_path(HIER + '/welt_kern.py'); sys.argv = alt; pickle.dump({k: K[k] for k in KN}, open(ZW + '/kern.pkl', 'wb'))
K = pickle.load(open(ZW + '/kern.pkl', 'rb')); info = K['info']
for g in ('orte', 'dinge', 'baeume'):
    for k, v in json.load(open(f'{A}/{g}/info.json')).items(): info[k] = (g, v)
def rein(a, sonst=0.): o = np.full((N, N), sonst, float); o[KERN] = a; return o
def noise(sc, seed, ox=0, oz=0, X=X, Z=Z):
    r = np.random.default_rng(seed); g = r.random((256, 256)); u = (X + ox) / sc + 1000; v = (Z + oz) / sc + 1000; i = np.floor(u).astype(int); j = np.floor(v).astype(int); f = u - i; h = v - j; f = f * f * f * (f * (f * 6 - 15) + 10); h = h * h * h * (h * (h * 6 - 15) + 10); G = lambda a, b: g[b % 256, a % 256]
    return ((G(i, j) * (1 - f) + G(i + 1, j) * f) * (1 - h) + (G(i, j + 1) * (1 - f) + G(i + 1, j + 1) * f) * h) * 2 - 1
def fbm(sc, seed, o=5, g=.5):
    s = 0; a = 1; t = 0
    for k in range(o): s = s + noise(sc / 2 ** k, seed + k) * a; t += a; a *= g
    return s / t
def seg(px, pz, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]; t = np.clip(((px - a[0]) * dx + (pz - a[1]) * dz) / (dx * dx + dz * dz), 0, 1); return np.hypot(px - a[0] - dx * t, pz - a[1] - dz * t)
def sample(F, x, z):
    q = map_coordinates(F, [(np.atleast_1d(z) + HALF) / CELL, (np.atleast_1d(x) + HALF) / CELL], order=1, mode='nearest'); return q if np.ndim(x) else float(q[0])
def zug(p, br): return [(a, b, br) for a, b in zip(p, p[1:])]
# ── Gelände des Rings: dieselben Formeln, mehr Täler ──
F = (95., -905.); BURGF = (850., -940.); SEEF = (330., -895., 82.)
NORDPASS = [(-325, -458), (-285, -453), (-235, -444), (-180, -434), (-135, -402), (-80, -362), (-10, -340), (80, -322), (165, -298), (230, -250)]
NORDSTR = [(230, -400), (178, -428), (128, -480), (100, -550), (84, -640), (80, -720), (84, -800), (92, -860), F]
KRONSTR = [F, (190, -966), (330, -1000), (450, -972), (560, -935), (690, -890), (780, -858), (838, -862), (850, -884), (850, -915)]
WESTSTR = [F, (0, -925), (-150, -935), (-300, -915), (-430, -925)]
BLN = [(-930, 300, 105), (-920, 560, 120), (-900, 830, 120), (-650, 925, 120), (-380, 930, 120), (-130, 925, 95), (930, 300, 105), (920, 560, 120), (900, 830, 120), (640, 925, 120), (380, 930, 120), (130, 925, 95),
    (-930, -130, 105), (-935, -390, 125), (-930, -640, 110), (935, -130, 105), (935, -370, 125), (930, -620, 105), (95, -905, 135), (330, -900, 130), (-180, -930, 120), (-450, -925, 130), (-720, -930, 120), (-930, -920, 105), (600, -935, 125), (850, -930, 135)]
PASSN = zug([(-930, 250), (-920, 560), (-900, 830), (-640, 925), (-130, 925), (130, 925), (640, 925), (900, 830), (920, 560), (930, 250), (935, -130), (935, -370), (930, -620), (900, -900)], 36) + zug([(-930, 250), (-930, -130), (-935, -390), (-930, -640), (-930, -920), (95, -920), (850, -930)], 36) + \
    zug([(-600, 395), (-930, 420)], 26) + zug([(-330, 620), (-370, 930)], 26) + zug([(-590, 180), (-930, 250)], 22) + zug([(600, 470), (930, 540)], 26) + zug([(480, 630), (440, 930)], 24) + zug([(-560, -390), (-930, -400)], 24) + zug([(560, -170), (935, -140)], 24) + zug([(230, 620), (180, 930)], 20)
PASSG = zug(NORDPASS, 30) + zug(NORDSTR[2:], 34)
if not os.path.exists(ZW + '/land.npy'):
    R = np.random.default_rng(77); wx = fbm(150, 11, 4) * 60; wz = fbm(150, 31, 4) * 60; px, pz = X + wx, Z + wz; warm = ss(-745, -850, Z + wz * .3)
    dalt = np.min([np.hypot(px - a, pz - b) - r for a, b, r in K['BL']] + [seg(px, pz, a, b) - w for a, b, w in K['PASS']], 0)
    d = np.min([dalt] + [np.hypot(X + wx * .6 - a, Z + wz * .6 - b) - r for a, b, r in BLN] + [seg(X + wx * .5, Z + wz * .5, a, b) - w for a, b, w in PASSN] + [seg(X + wx * .2, Z + wz * .2, a, b) - w for a, b, w in PASSG], 0); m = ss(-6, 150, d)
    ridg = lambda sc, sd, o=6: sum((1 - np.abs(noise(sc / 2 ** k, sd + k))) ** 2 * .5 ** k for k in range(o)) / 1.97
    boden = 9 + fbm(230, 50, 3) * 7 + fbm(60, 60, 4) * 2.6; berg = 26 + 150 * ridg(330, 70) ** 1.6 + 26 * fbm(90, 90, 4); h = boden + np.maximum(0, berg) * m * (.35 + .65 * ss(20, 170, d)) + 13 * warm
    sz = ss(-60, 60, X) * ss(60, -60, Z) * (1 - warm); h = lerp(h, h + np.round(boden / 3) * 1.4 - 6, sz * (1 - m) * .55)
    VUL = K['VUL']; vd = np.hypot(X - VUL[0], Z - VUL[1]); an = np.arctan2(Z - VUL[1], X - VUL[0]); vk = 128 * np.maximum(0, 1 - vd / 215) ** 1.45 + 10 + (np.abs(np.sin(an * 11 + fbm(50, 120, 3) * 4)) - .5) * 9 * ss(20, 80, vd) * ss(215, 120, vd); h = lerp(h, np.maximum(h * .3, vk), ss(215, 150, vd))
    # Fjord: Kreise wechselnder Größe längs einer Mittellinie, Ufer verrauscht
    fj_ = [(290, -505, 100), (296, -555, 102), (286, -605, 92), (300, -650, 78), (278, -690, 56), (252, -722, 34), (236, -746, 16)]; FJORD = np.min([np.hypot(X - lerp(a[0], b[0], t), Z - lerp(a[1], b[1], t)) - lerp(a[2], b[2], t) for a, b in zip(fj_, fj_[1:]) for t in (0, .25, .5, .75, 1)], 0) + fbm(70, 125, 3) * 34 + fbm(18, 126, 2) * 9
    h = lerp(h, lerp(-14, 9, ss(-565, -505, Z + wx * .4)), ss(-60, 60, X) * ss(60, -60, Z) * ss(6, -34, FJORD))
    he = h.copy(); h0 = h.copy()     # Tropfen-Erosion wie im Kern
    for run in range(7):
        q = 200000; p = R.random((q, 2)) * (N - 3) + 1; v = np.zeros((q, 2)); w = np.ones(q); s = np.zeros(q); sp = np.ones(q)
        for t in range(46):
            i = p.astype(int); f = p - i; ix, iz = i[:, 0], i[:, 1]; fx, fz = f[:, 0], f[:, 1]; a, b, c, e = he[iz, ix], he[iz, ix + 1], he[iz + 1, ix], he[iz + 1, ix + 1]; H0 = (a * (1 - fx) + b * fx) * (1 - fz) + (c * (1 - fx) + e * fx) * fz
            g = np.stack([(b - a) * (1 - fz) + (e - c) * fz, (c - a) * (1 - fx) + (e - b) * fx], 1); v = v * .1 - g * .9; v /= (np.linalg.norm(v, axis=1) + 1e-6)[:, None]; p2 = np.clip(p + v, 1, N - 3); i2 = p2.astype(int); dh = he[i2[:, 1], i2[:, 0]] - H0
            cap = np.maximum(-dh, .01) * sp * w * 5; dep = np.where((s > cap) | (dh > 0), np.where(dh > 0, np.minimum(dh, s), (s - cap) * .3), -np.minimum((cap - s) * .3, np.maximum(-dh, 0) * .9)); s -= dep; dep *= .42
            E_ = sum(np.bincount((iz + oz) * N + ix + ox, dep * k, N * N) for ox, oz, k in ((0, 0, (1 - fx) * (1 - fz)), (1, 0, fx * (1 - fz)), (0, 1, (1 - fx) * fz), (1, 1, fx * fz))).reshape(N, N); he += np.clip(E_, -.3, .3); sp = np.minimum(np.sqrt(np.maximum(sp * sp - dh * 3, .05)), 4); w *= .985; p = p2
        he = np.clip(lerp(he, gf(he, .8), .3), h0 - 16, h0 + 9)
    h = lerp(h, he, .35 + .65 * ss(.05, .4, m + ss(215, 60, vd))); h = np.where(vd < 30, lerp(h, 88, ss(24, 14, vd)), h)
    # Kern einsetzen: der alte Meeresrand wird zurückgenommen, alles später Geformte bleibt
    land = h.copy(); kl = K['h_vor'] + (K['h'] - K['h_see']) * (1 - K['meer']); neu = np.maximum(ss(668, 738, MAXI), ss(2, 34, dalt - d)); schutz = np.zeros((N, N))
    for a, b, r in [(p['x'], p['z'], p['r']) for p in K['POI']] + [(z['v'][0], z['v'][1], z['r']) for z in K['ZONEN'] + K['WEILER']] + [(a, b, r) for a, b, r in K['belegt'] if r > 3]: schutz = np.maximum(schutz, ss(r + 34, r + 8, np.hypot(X - a, Z - b)))
    bucht_ = ss(-552, -605, Z) * ss(205, 165, np.abs(X - 290)) * ss(20, 45, np.min([seg(X, Z, a, b) for l in K['LAVA'] for a, b in zip(l, l[1:])], 0)); schutz = np.maximum(schutz, rein(ss(20, 9, np.minimum(K['dr'], K['drp'])))); neu = gf(np.maximum(neu * (1 - schutz * (MAXI < 700)), bucht_), 3); neu[MAXI >= HK] = 1; land = rein(kl); h = lerp(land, h, neu)
    ed = MAXI + fbm(90, 140, 4) * 45; h = lerp(h, -20, ss(*RAND, ed)); np.save(ZW + '/land.npy', np.stack([h, m, ed, neu, vd]).astype('f4'))
h, m, ed, neu, vd = np.load(ZW + '/land.npy').astype(float); wx = fbm(150, 11, 4) * 60; hk = h.copy(); R = np.random.default_rng(91)
# Flüsse bis ans neue Meer, die Dunkelach endet in einem Eisweiher
SEEN = list(K['SEEN']) + [(-345, -812, 26)]
for a, b, r in SEEN[4:]: q = np.hypot(X - a, Z - b) + fbm(40, 160, 3) * 18; h = lerp(h, np.minimum(h, 2.2), ss(r + 34, r + 5, q)); h = lerp(h, -4, ss(r + 4, r * .35, q))
FL = [[(-690, 620), (-760, 700), (-830, 770), (-930, 860), (-1010, 990), (-1160, 1120)], [(680, 300), (765, 300), (860, 345), (960, 330), (1040, 370), (1160, 380)], [(-318, -715), (-332, -765), (-345, -812)]]
fluss = np.full((N, N), 999.)
for f in FL: q = np.min([seg(X + wx * .5, Z, a, b) for a, b in zip(f, f[1:])], 0); fluss = np.minimum(fluss, q); w = ss(655, 700, MAXI); h = lerp(h, np.minimum(h, 2 + q * .55), ss(75, 20, q) * w); h = lerp(h, -2.6, ss(9, 3, q) * w)
# Gefrorener See: ebene Eisfläche in der Höhe des Hochlands, begehbar
qs = np.hypot(X - SEEF[0], (Z - SEEF[1]) * 1.25) + fbm(60, 165, 3) * 30; YS = float(sample(gf(h, 20), SEEF[0], SEEF[1])) - 3; h = lerp(h, np.minimum(h, YS + 2.5 + np.maximum(0, qs - SEEF[2]) * .12), ss(SEEF[2] + 60, SEEF[2] + 8, qs)); h = lerp(h, YS, ss(SEEF[2] + 6, SEEF[2] - 6, qs)); eis = ss(SEEF[2] + .5, SEEF[2] - 3, qs)
# ── Straßen ──
def kurve(p):
    p = np.array(p, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); o = []
    for i in range(1, len(q) - 2):
        n = int(np.hypot(*(q[i + 1] - q[i]))); t = np.linspace(0, 1, n, endpoint=False)[:, None]; o.append(.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t * t + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t ** 3))
    return np.vstack(o + [p[-1:]])
wege = [np.asarray(c, float) for c in K['wege']]; n_alt = len(wege); rh = np.full((N, N), np.nan); hs = gf(h, 5); w1, w2 = fbm(45, 170, 2), fbm(45, 180, 2)
def anlegen(c): wege.append(c); y = np.maximum(gf(sample(hs, c[:, 0], c[:, 1]), 16, mode='nearest'), 1.6); rh[((c[:, 1] + HALF) / CELL).round().astype(int), ((c[:, 0] + HALF) / CELL).round().astype(int)] = y
for r, st in ((NORDPASS, 3), (NORDSTR, 6), (KRONSTR, 9), (WESTSTR, 9)): c = kurve(r); w = np.sin(np.linspace(0, 1, len(c)) * math.pi) ** .5; c = c + np.c_[sample(w1, c[:, 0], c[:, 1]), sample(w2, c[:, 0], c[:, 1])] * st * w[:, None]; anlegen(c)
nah = lambda c, p: int(np.argmin(np.hypot(c[:, 0] - p[0], c[:, 1] - p[1])))
E, B, D, S = [z['v'] for z in K['ZONEN']]; NP, NS, KR = wege[n_alt:n_alt + 3]; w2_, w3_, w16 = wege[2], wege[3][::-1], wege[16]
STR = np.vstack([wege[4], wege[1], w2_[::-1][:nah(w2_[::-1], D) + 1], wege[12][:nah(wege[12], NP[0]) + 1], NP, w3_[nah(w3_, NP[-1]):], w16[:nah(w16, NS[0]) + 1], NS, KR])
l = np.r_[0, np.cumsum(np.hypot(*np.diff(STR, axis=0).T))]; k = np.r_[True, np.diff(l) > 1e-6]; t = np.arange(0, l[-1], 2.); STR = np.c_[np.interp(t, l[k], STR[k, 0]), np.interp(t, l[k], STR[k, 1])]; SL = t; stree = cKDTree(STR); ds, ist = stree.query(np.c_[X.ravel(), Z.ravel()]); ds = ds.reshape(N, N); ist = ist.reshape(N, N)
dn, ix = edt(np.isnan(rh), return_indices=True); dn *= CELL; near = gf(rh[ix[0], ix[1]], 2); dr = np.minimum(rein(K['dr'], 999.), dn)
def flach(x, z, r, rand=22, y=None, weich=.0):
    global h
    i0, i1, j0, j1 = [int(np.clip(v, 0, N)) for v in ((x - r - rand + HALF) / CELL, (x + r + rand + HALF) / CELL + 2, (z - r - rand + HALF) / CELL, (z + r + rand + HALF) / CELL + 2)]; s = np.s_[j0:j1, i0:i1]; q = np.hypot(X[s] - x, Z[s] - z); y = float(h[s][q < r].mean()) if y is None else y; h[s] = lerp(h[s], y + (h[s] - y) * weich, ss(r + rand, r, q)); return y
ZONEN = K['ZONEN'] + [dict(id='F', name='Frostkrone', c=(0, -930), v=F, dorf='Winterwacht', r=58)]; zF = ZONEN[4]; zF['y'] = flach(*F, zF['r'], 40, float(sample(gf(h, 15), *F)), .06)
h = lerp(h, near, ss(15, 3.6, dn) * (1 - ss(zF['r'] + 10, zF['r'] - 14, np.hypot(X - F[0], Z - F[1]))) * (1 - np.max([ss(z['r'] - 2, z['r'] - 16, np.hypot(X - z['v'][0], Z - z['v'][1])) for z in K['ZONEN']], 0)))
# ── Aufstellen ──
obj = [list(o) for o in K['obj']]; n_obj = len(obj); koll = [list(k) for k in K['koll']]; belegt = list(K['belegt']); POI = [dict(p) for p in K['POI']]; WEILER = [dict(w) for w in K['WEILER']]; felder = list(K['felder']); offen_neu = []
def setz(n, x, z, rot=0., s=1., y=None, k=1, dy=0., flachen=0, art=None):
    """Objekt aufstellen; k: 0 frei, 1 Kasten, 2 Kreis, 3 Baum"""
    g, v = info[n]; lo, hi = np.array(v['lo']) * s, np.array(v['hi']) * s; w, t = hi[0] - lo[0], hi[2] - lo[2]
    if flachen: flach(x, z, max(w, t) * .55, 7, y)
    obj.append([g + '/' + n, x, z, rot, s, dy, y, art]); c, q = math.cos(rot), math.sin(rot); mx, mz = (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2; cx, cz = x + mx * c + mz * q, z - mx * q + mz * c
    if n.endswith('tor_auf'):
        for u in (-1, 1): e = 8.9 * s * u; koll.append([round(x + e * c, 2), round(z - e * q, 2), round(4.4 * s, 2), round(2.6 * s, 2), round(rot, 3), round(hi[1], 1)]); belegt.append((x + e * c, z - e * q, 5 * s))
        return cx, cz, hi[2]
    if k == 1: koll.append([round(cx, 2), round(cz, 2), round(w / 2 * .84, 2), round(t / 2 * .84, 2), round(rot, 3), round(hi[1], 1)])
    elif k == 2: koll.append([round(x, 2), round(z, 2), round(min(w, t) * .42, 2), 0, 0, round(hi[1], 1)])
    elif k == 3: koll.append([round(x, 2), round(z, 2), .8, 0, 0, 12])
    belegt.append((cx, cz, 2.5 if k == 3 else max(w, t) * .56)); return cx, cz, hi[2]
def frei(x, z, r): return all((x - a) ** 2 + (z - b) ** 2 > (r + c) ** 2 for a, b, c in belegt)
def tuer(n, x, z, rot, s=1.): q = info[n][1]['hi'][2] * s + 1.; return dict(n=n, x=round(x, 2), z=round(z, 2), rot=round(rot, 3), tx=round(x + math.sin(rot) * q, 2), tz=round(z + math.cos(rot) * q, 2))
groesse = lambda n: max(info[n][1]['hi'][0] - info[n][1]['lo'][0], info[n][1]['hi'][2] - info[n][1]['lo'][2])
def bebauen(vx, vz, r, namen, kern, weit, wegd, zufall):
    """Häuser um einen Platz, Türen zum Weg oder zur Mitte"""
    aus = []
    for n in namen:
        g = groesse(n) * .56; best = None
        for t in range(900):
            a = R.random() * 6.283; q = kern + g + R.random() ** 1.3 * weit; x, z = vx + math.cos(a) * q, vz + math.sin(a) * q
            if not frei(x, z, g + 1.5): continue
            wd, wp = wegd(x, z)
            if wd < g * .8 + 3.4: continue
            sc = q + abs(wd - g - 4) * .6 + R.random() * zufall
            if best is None or sc < best[0]: best = (sc, x, z, wd, wp)
        if best is None: print('kein Platz', n, vx, vz); continue
        _, x, z, wd, wp = best; tx, tz = wp if wd < 17 and math.hypot(x - vx, z - vz) > kern + g + 5 else (vx, vz); rot = math.atan2(tx - x, tz - z) + (R.random() - .5) * .25; setz(n, x, z, rot, flachen=1)
        if not n.startswith(('destruct', 'ruine')): aus.append(tuer(n, x, z, rot))
    return aus
def kram(vx, vz, namen, n, r0, r1, wegd, haus):
    for i in range(n):
        for t in range(60):
            a = R.random() * 6.28; q = r0 + R.random() * (r1 - r0); x, z = vx + math.cos(a) * q, vz + math.sin(a) * q; w = namen[R.integers(len(namen))]; r = groesse(w) * .5
            if frei(x, z, r + .5) and wegd(x, z)[0] > r + 2.2 and all(math.hypot(x - u['tx'], z - u['tz']) > r + 1.8 for u in haus): setz(w, x, z, R.random() * 6.28, k=2 if info[w][1]['hi'][1] > .7 else 0); break
def wegpunkte(ls, d_=.6):
    o = []
    for c in ls: c = np.asarray(c, float); l = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; t = np.arange(0, l[-1], d_); o.append(np.stack([np.interp(t, l, c[:, 0]), np.interp(t, l, c[:, 1])], 1))
    return np.vstack(o)
WT = cKDTree(wegpunkte(wege)); wegd = lambda x, z: (lambda q: (q[0], tuple(WT.data[q[1]])))(WT.query((x, z)))
for a, b, r in [q for q in K['belegt'] if min(np.hypot(NP[:, 0] - q[0], NP[:, 1] - q[1]).min(), np.hypot(NS[:, 0] - q[0], NS[:, 1] - q[1]).min()) < q[2] + 2.6]: print('  Straße streift', round(a), round(b), round(r, 1)) if min(math.hypot(a - z['v'][0], b - z['v'][1]) for z in ZONEN) > 60 else 0
# Winterwacht
KRAM = ['barrel_a', 'crate_a', 'sack_1', 'food_sack', 'wood_pile', 'woodcord', 'woodcord', 'bench_1', 'handcart_1', 'stone_pile', 'wheel_laying', 'waterbin_a']
setz('campfire', *F, 0, 1.2, k=2); zF['haus'] = bebauen(*F, 58, ['halle', 'taverne', 'schmiede', 'markt', 'tempel', 'ghaus_1', 'ghaus_5', 'bhaus_0', 'langhaus', 'ghaus_2', 'bhaus_3', 'ghaus_6', 'lager', 'stall', 'langhaus', 'turm', 'bhaus_5'], 15, 46, wegd, 0); kram(*F, KRAM, 44, 10, 56, wegd, zF['haus'])
# ── Burgen: Mauergeviert, Bergfried, Hofgebäude; die Haupttür gehört dem Bergfried ──
def burg(id, name, x, z, rot, turm, mauer, tor, frd, hof, fs=1., feind=None, nf=0, luecken=0., r=47, **k):
    y = flach(x, z, r + 3, 34, float(sample(gf(h, 12), x, z))); c, s = math.cos(rot), math.sin(rot); w = lambda u, v: (x + u * c + v * s, z - u * s + v * c); L = 27.; a = L + 4.2 if r < 60 else L * 1.5 + 4.2; reihe = [-L / 2, L / 2] if r < 60 else [-L, 0, L]; haus = []
    for u, v in ((-a, -a), (a, -a), (-a, a), (a, a)): setz(turm, *w(u, v), rot)
    for seite in range(4):
        for t in reihe:
            u, v, dr_ = [(t, -a, 0), (a, t, math.pi / 2), (t, a, 0), (-a, t, math.pi / 2)][seite]
            if seite == 2 and (r < 60 and t < 0 or t == 0): u = 0; setz(tor, *w(u, v), rot); continue
            if seite == 2 and r < 60:
                for q in (-1, 1): setz('palisade_rocks_short', *w(q * 16.4, v), rot, 1.7); setz('palisade_rocks_short', *w(q * 22.4, v), rot, 1.7); setz('palisade_rocks_short', *w(q * 27.4, v), rot, 1.7)
                continue
            if luecken and R.random() < luecken: setz('destruct_stone_4x4', *w(u, v), dr_ + rot, k=0); continue
            setz(mauer, *w(u, v), rot + dr_)
    v = -a + 7 + (info[frd][1]['hi'][2] * fs + 5); setz(frd, *w(0, v), rot, fs); haus.append(dict(tuer(frd, *w(0, v), rot, fs), burg=1))
    for n, u, v, dq, *kk in hof: q = rot + dq; setz(n, *w(u, v), q, *(kk[:1] or [1.]), k=0 if n.startswith('destruct') else 1 if groesse(n) > 4 else 2); haus += [tuer(n, *w(u, v), q)] if n in ('kaserne', 'stall', 'schmiede', 'bschmiede', 'ischmiede', 'taverne', 'lager', 'ilager', 'blager') else []
    POI.append(dict(id=id, name=name, x=x, z=z, r=r, burg=1, haus=haus, **({'feind': feind, 'n': nf} if feind else {}), **k)); return POI[-1], w
H_ = math.pi / 2
burg('eulenfels', 'Burg Eulenfels', -650., 925., 2.6, 'mauerturm', 'mauer', 'mauertor_auf', 'burg', [('schmiede', -21, 2, H_), ('stall', 20, 4, -H_), ('well_1_a', 4, 12, 0), ('woodcord', -9, 22, 0), ('hay_cart', 12, 20, 1.2), ('barrel_a', -14, 14, 0), ('sword_rack', 9, 2, 0)])
burg('schwanen', 'Schloss Schwanenflug', 640., 925., -2.6, 'mauerturm', 'mauer', 'mauertor_auf', 'gburg', [('bhaus_8', -21, 4, H_), ('blager', 21, 3, -H_), ('statue_aphrodite_huge', 0, 9, 0, .7), ('amphorae', -10, 18, 0), ('amphorae', 10, 18, 1), ('bench_1', 6, 10, 0), ('bench_1', -6, 10, 0)])
burg('rabenhorst', 'Festung Rabenhorst', -930., -640., .5, 'mauerturm', 'mauer', 'mauertor_auf', 'gburg', [('destruct_stone_3x3', -20, 2, 0), ('ruine_1', 18, 3, -H_, .8), ('statue_aphrodite_huge', 0, 9, .2, .7), ('gravestone', -8, 18, .1), ('gravestone', -5, 19, -.1), ('gravestone', 6, 17, .2), ('skeleton_propped', 9, 12, 2.)], feind='skelett', nf=6, luecken=.34)
burg('donnerfels', 'Festung Donnerfels', 935., -610., -.6, 'iturm', 'imauer', 'imauertor_auf', 'kaserne', [('ischmiede', -19, 4, H_), ('ilager', 21, 4, -H_), ('obelisk', 0, 10, 0, .8), ('sword_rack', 9, 16, 0), ('palisade_tall_spikes', -12, 20, H_), ('wood_pile', 14, 18, .4)], fs=1.15, feind='brand', nf=5)
T_, tw = burg('kronburg', 'Die Frostkronenburg', *BURGF, 0., 'mauerturm', 'mauer', 'mauertor_auf', 'burg', [('kaserne', -33, 8, H_), ('schmiede', 33, 22, -H_), ('stall', 32, -4, -H_), ('taverne', -33, 30, H_), ('mauerturm', -16, -20, 0, 1.15), ('mauerturm', 16, -20, 0, 1.15), ('statues_roman', -7, 14, 0, 1.2), ('statues_roman', 7, 14, 0, 1.2), ('statues_roman', -7, 30, 0, 1.2), ('statues_roman', 7, 30, 0, 1.2), ('campfire', -14, 24, 0), ('campfire', 14, 24, 0), ('sword_rack', -20, 20, 0)], fs=1.35, feind='skelett', nf=7, r=66, boss='frostkoenig')
# ── Weiler ──
plaetze = [(p['x'], p['z'], p['r']) for p in POI] + [(z['v'][0], z['v'][1], z['r']) for z in ZONEN + WEILER]; LAVA = K['LAVA']; lavad = np.min([seg(X, Z, a, b) for l in LAVA for a, b in zip(l, l[1:])], 0); PK = cKDTree(np.vstack([wegpunkte(K['pfade']), WT.data]))
def bauplatz(x, z, r, nahe=0, weit=900):
    best = None; gl = gf(h, 2)
    for i in range(weit):
        a = i * 2.39996; q = 2.6 * math.sqrt(i); u, v = x + math.cos(a) * q, z + math.sin(a) * q
        if max(abs(u), abs(v)) > 1062 or not frei(u, v, r + 1) or any(math.hypot(u - a_, v - b_) < r + c_ + (14 if c_ < 40 else 6) for a_, b_, c_ in plaetze): continue
        wd = PK.query((u, v))[0]
        if wd < (5.5 if nahe else r * .8 + 3) or sample(lavad, u, v) < r + 22: continue
        t = np.linspace(0, 6.283, 13)[:-1]; ys = sample(gl, u + np.cos(t) * r, v + np.sin(t) * r); y0 = float(sample(gl, u, v))
        if min(ys.min(), y0) < 2.0 or y0 > 70 or (sample(eis, u, v) > .02 and not nahe == 2): continue
        sc = q + 16 * float(np.abs(ys - y0).max()) / max(r, 8) * 8 + 60 * float(sample(m, u, v)) + (3 * abs(wd - 10) if nahe else 0)
        if best is None or sc < best[0]: best = (sc, u, v)
    if best is None: print('kein Bauplatz', x, z, r); plaetze.append((x, z, r)); return x, z
    if best[0] > 95: print('  Bauplatz mäßig', x, z, '->', [round(q) for q in best])
    plaetze.append((best[1], best[2], r)); return round(best[1], 1), round(best[2], 1)
WN = [dict(id='wE3', tal='E', name='Hinterholz', wunsch=(-925, 560), r=28, h=['ghaus_1', 'ghaus_5', 'langhaus', 'ghaus_9', 'hof']), dict(id='wE4', tal='E', name='Moosbrück', wunsch=(-360, 935), r=27, h=['ghaus_2', 'ghaus_6', 'ghaus_0', 'ghaus_3']),
    dict(id='wB3', tal='B', name='Wachsfeld', wunsch=(925, 560), r=28, h=['bhaus_0', 'bhof', 'bhaus_1', 'bhaus_3', 'bhaus_9']), dict(id='wB4', tal='B', name='Distelhain', wunsch=(365, 935), r=27, h=['bhaus_5', 'bhaus_2', 'bhaus_8', 'bhaus_6']),
    dict(id='wD3', tal='D', name='Aschgrund', wunsch=(-935, -385), r=29, h=['chaus_0', 'langhaus', 'chaus_2', 'destruct_wood_3x3', 'chaus_4']), dict(id='wS3', tal='S', name='Trotzdem', wunsch=(935, -365), r=28, h=['ihaus_0', 'ihaus_5', 'ihaus_2', 'ihof', 'ihaus_8']),
    dict(id='wF1', tal='F', name='Eisfurt', wunsch=(-460, -950), r=28, h=['ghaus_5', 'langhaus', 'bhaus_0', 'ghaus_2', 'langhaus']), dict(id='wF2', tal='F', name='Rauhreif', wunsch=(600, -990), r=27, h=['langhaus', 'bhaus_3', 'ghaus_6', 'ghaus_1'])]
for w in WN: x, z = bauplatz(*w['wunsch'], w['r'] + 3); w['v'] = (x, z); w['y'] = flach(x, z, w['r'], 30, max(3.0, float(sample(gf(h, 10), x, z))), .10); w['dorf'] = w['name']
# ── Dungeons, Grenztore, Bühnen für Mini-Aufgaben ──
def poi(id, name, x, z, r, **k): flach(x, z, r, 24, max(2.5, float(sample(gf(h, 8), x, z)))); POI.append(dict(id=id, name=name, x=x, z=z, r=r, **k)); return POI[-1]
for id_, na, x, z in (('wolfsbau', 'Der Wolfsbau', -985, 330), ('glashaus', 'Das Glashaus', 985, 850), ('eisgruft', 'Die Eisgruft', -780, -960)): x, z = bauplatz(x, z, 12); poi(id_, na, x, z, 9, dungeon=id_)
x, z = tw(0, -84); flach(x, z, 22, 16, float(sample(h, *BURGF))); setz('mausoleum', x, z - 6, 0, .8); POI.append(dict(id='thron', name='Tor zum Frostthron', x=x, z=round(z + 17, 1), r=9, dungeon='thron')); plaetze.append((x, z, 26))
TEXT = {'E': 'Eichental', 'B': 'Das Blumenmeer', 'D': 'Dunkeltal', 'S': 'Tal der Naturgewalten', 'F': 'Frostkrone'}; STU = {'E': (1, 9), 'B': (10, 18), 'D': (19, 27), 'S': (28, 36), 'F': (37, 48)}
def gebiet(x, z): return 'F' if z < -HK else 'EBDS'[(x > 0) + 2 * (z < 0)]
grenzen = []; gb = [gebiet(*p) for p in STR]
for i in range(1, len(STR)):
    if gb[i] != gb[i - 1] and gb[i - 1] + gb[i] in ('EB', 'BD', 'DS', 'SF') and not any(g[2] == gb[i] for g in grenzen): grenzen.append((i, gb[i - 1], gb[i]))
TAFEL = []
for (i, von, nach), id_, na in zip(grenzen, ('torEB', 'torBD', 'torDS', 'torSF'), ('Südpasstor', 'Dämmertor', 'Nordpasstor', 'Frosttor')):
    i += 34 if nach == 'D' else 0; x, z = STR[i]; q = STR[min(i + 4, len(STR) - 1)] - STR[i - 4]; rot = math.atan2(q[0], q[1]); flach(x, z, 13, 12, float(sample(gf(h, 2), x, z))); tor = 'imauertor_auf' if nach == 'S' else 'mauertor_auf'; setz(tor, x, z, rot, .86)
    c, s = math.cos(rot), math.sin(rot); w = lambda u, v: (round(x + u * c + v * s, 2), round(z - u * s + v * c, 2)); setz('campfire', *w(-11, -9), 0, .5, k=2); setz('tent_arab', *w(14, -12), rot + 2.6, .55); setz('sword_rack', *w(10, -6), rot, k=0); setz('barrel_a', *w(-8, -7), k=2)
    POI.append(dict(id=id_, name=na, x=round(float(x), 1), z=round(float(z), 1), r=12, klein=1, grenze=nach)); plaetze.append((x, z, 16)); lo, hi = STU[nach]
    for u, v, zu in ((-5.4, -5.6, nach), (5.4, 5.6, von)): TAFEL.append([*w(u, v), round(rot + (math.pi if v < 0 else 0), 3), zu])
for (x, z), zu in (((-52, 44), 'E'), ((52, -44), 'S')): TAFEL.append([x, z, round(math.atan2(-x, -z), 3), zu])
for a in TAFEL: koll.append([a[0], a[1], .2, 0, 0, 2.6]); belegt.append((a[0], a[1], 1.2))
# id, Name, Wunschort, Radius, Art, am Weg (2: auf dem Eis)
BUEHNE = [('me_schuss', 'Schießbahn Hinterholz', -860, 480, 15, 'schiessbahn', 0), ('me_pfahl', 'Der Prügelpfahl', -1000, 610, 8, 'pfahl', 0), ('me_steg', 'Steg am Westfluss', -815, 735, 9, 'angelsteg', 0), ('me_kreis', 'Die Murmelsteine', -925, 180, 11, 'steinkreis', 0), ('me_tor', 'Das Tor ohne Mauer', -520, 940, 9, 'raetseltor', 0), ('me_statue', 'Statue des unbekannten Zweiten', -370, 800, 8, 'statue', 0), ('me_floss', 'Das gestrandete Floß', -1000, 860, 9, 'floss', 0), ('me_biene', 'Der wilde Stock', -215, 940, 8, 'bienenstock', 0), ('me_brunnen', 'Wunschbrunnen (gebraucht)', -80, 925, 8, 'brunnen', 0), ('me_blick', 'Westkanzel', -1010, 430, 9, 'aussicht', 0), ('me_altar', 'Moosaltar', -775, 890, 9, 'altar', 0), ('me_grab', 'Grab des Meilenzählers', -930, 30, 8, 'grab', 0),
    ('mb_schuss', 'Schießstand der Festwiese', 850, 470, 15, 'schiessbahn', 0), ('mb_pfahl', 'Der Maibaum danach', 1005, 610, 8, 'pfahl', 0), ('mb_steg', 'Steg am Ostfluss', 930, 385, 9, 'angelsteg', 0), ('mb_kreis', 'Der Blütenkreis', 480, 945, 11, 'steinkreis', 0), ('mb_tor', 'Gartentor ins Nirgendwo', 770, 890, 9, 'raetseltor', 0), ('mb_statue', 'Die Honigkönigin', 930, 235, 8, 'statue', 0), ('mb_floss', 'Lustfloß ohne Lust', 880, 290, 9, 'floss', 0), ('mb_biene', 'Das große Summen', 1000, 700, 8, 'bienenstock', 0), ('mb_brunnen', 'Der Schwatzbrunnen', 240, 940, 8, 'brunnen', 0), ('mb_blick', 'Südostkanzel', 890, 930, 9, 'aussicht', 0), ('mb_grab', 'Grab der letzten Hummel', 900, 690, 8, 'grab', 0), ('mb_altar', 'Altar der Kleinen Göttin', 110, 930, 9, 'altar', 0),
    ('md_tor', 'Das Tor, das wartet', -1010, -310, 9, 'raetseltor', 0), ('md_altar', 'Knochenaltar', -930, -500, 9, 'altar', 0), ('md_grab', 'Das offene Grab', -850, -400, 8, 'grab', 0), ('md_statue', 'Die Weinende', -930, -220, 8, 'statue', 0), ('md_brunnen', 'Brunnen ohne Boden', -1020, -470, 8, 'brunnen', 0), ('md_wrack', 'Kutsche ohne Kutscher', -930, -770, 10, 'wrack', 0), ('md_kreis', 'Kreis der Schweiger', -1020, -720, 11, 'steinkreis', 0), ('md_pfahl', 'Der Richtpfahl', -930, -100, 8, 'pfahl', 0), ('md_blick', 'Rabenkanzel', -1010, -180, 9, 'aussicht', 0),
    ('ms_schuss', 'Schießbahn im Gegenwind', 930, -90, 15, 'schiessbahn', 0), ('ms_blick', 'Ostkanzel', 1010, -200, 9, 'aussicht', 0), ('ms_wrack', 'Schiff, falsch geparkt', 1010, -450, 12, 'wrack', 0), ('ms_pfahl', 'Der Blitzpfahl', 930, -235, 8, 'pfahl', 0), ('ms_altar', 'Sturmaltar', 850, -340, 9, 'altar', 0), ('ms_tor', 'Windtor', 935, -500, 9, 'raetseltor', 0), ('ms_statue', 'Der schiefe König', 935, 40, 8, 'statue', 0), ('ms_grab', 'Grab des Wetterpropheten', 860, -560, 8, 'grab', 0),
    ('mf_mann', 'Schneemannparade', 165, -850, 10, 'schneemann', 0), ('mf_loch', 'Eisloch der Geduldigen', 318, -905, 8, 'eisloch', 2), ('mf_loch2', 'Das zweite Loch', 372, -868, 7, 'eisloch', 2), ('mf_wrack', 'Die Festgefrorene', 300, -855, 11, 'wrack', 2), ('mf_statue', 'Der Eiskönig (Vorgänger)', -20, -975, 8, 'statue', 0), ('mf_kreis', 'Frostkreis', -190, -1000, 11, 'steinkreis', 0), ('mf_altar', 'Altar des langen Winters', -590, -1000, 9, 'altar', 0), ('mf_grab', 'Grab ohne Frühling', -920, -850, 8, 'grab', 0), ('mf_blick', 'Himmelskanzel', 985, -830, 9, 'aussicht', 0), ('mf_brunnen', 'Der zugefrorene Brunnen', -290, -870, 8, 'brunnen', 0), ('mf_schuss', 'Schneeballstand', 5, -860, 15, 'schiessbahn', 0),
    ('mf_tor', 'Tor in den Norden', -680, -900, 9, 'raetseltor', 0), ('mf_pfahl', 'Der Leckpfahl', 690, -955, 8, 'pfahl', 0), ('mf_mann2', 'Der andere Schneemann', 480, -1005, 8, 'schneemann', 0), ('mf_biene', 'Bienenstock im Winterschlaf', -960, -970, 8, 'bienenstock', 0), ('mf_floss', 'Floß mit Kufen', 420, -930, 9, 'floss', 0)]
MINI = []
for id_, na, x, z, r, art, nahe in BUEHNE: x, z = bauplatz(x, z, r, nahe) if nahe < 2 else (x, z); y = flach(x, z, r, 12, max(2.6, float(sample(gf(h, 5), x, z))), .15) if nahe < 2 else 0; POI.append(dict(id=id_, name=na, x=x, z=z, r=r, klein=1, mini=art)); MINI.append((POI[-1], art)); plaetze.append((x, z, r)) if nahe == 2 else 0

# ── Königsstraße ausstatten: Meilensteine, Rastplätze und alle 60 m etwas zu sehen ──
def seite(i, ab, u): q = STR[min(i + 3, len(STR) - 1)] - STR[max(i - 3, 0)]; q = q / (np.hypot(*q) + 1e-9); return STR[i][0] - q[1] * ab * u, STR[i][1] + q[0] * ab * u, math.atan2(q[1] * u, -q[0] * u)
ORTE_STR = [('Eichenbrück', *E), ('Honighag', *B), ('Kreuzweg', 0, 0), ('Grauenfurt', *D), ('Sturmwacht', *S), ('Winterwacht', *F), ('Frostkronenburg', *BURGF)]; os_ = [int(np.argmin(np.hypot(STR[:, 0] - x, STR[:, 1] - z))) for _, x, z in ORTE_STR]; MEILEN = []; RAST = 0; AN = {}
ortnah = lambda x, z, r=0: any(math.hypot(x - a, z - b) < c + r for a, b, c in [(z_['v'][0], z_['v'][1], z_['r']) for z_ in ZONEN] + [(0, 0, 34), (*BURGF, 60)])
def platz(i, ab, r):
    for d_ in (0, 1, -1, 2, -2, 4, -4, 6, -6, 9, -9):
        j = int(np.clip(i + d_, 0, len(STR) - 1))
        for u in (1, -1):
            x, z, rot = seite(j, ab, u if RAST % 2 else -u)
            if frei(x, z, r) and wegd(x, z)[0] > min(ab, r + 2.6) - .5 and sample(h, x, z) > 1.5 and abs(sample(h, x, z) - sample(h, *STR[j])) < 2.5: return x, z, rot
for i in range(75, len(STR) - 20, 75):
    x, z = STR[i]
    if ortnah(x, z): continue
    q = platz(i, 5.0, .7)
    if q: k = next((k for k in range(len(os_)) if os_[k] > i), len(os_) - 1); setz('standing_stones', q[0], q[1], q[2], 1.15, k=2); MEILEN.append([round(q[0], 2), round(q[1], 2), round(q[2], 3), ORTE_STR[k][0], int(round((os_[k] - i) * 2 / 10.) * 10)])
RASTN = ['Rast zum halben Weg', 'Rast an der Wegscheide', 'Fuhrmannsruh', 'Rast ohne Wirt', 'Die letzte Bank', 'Rast der müden Füße', 'Windschatten', 'Rast am kalten Herd', 'Schneefang', 'Rast vor dem Ende']
for i in range(120, len(STR) - 40, 128):
    x, z = STR[i]
    if ortnah(x, z, 14) or any(math.hypot(x - p['x'], z - p['z']) < p['r'] + 18 for p in POI if 'grenze' in p or 'rast' in p['id']): continue
    q = platz(i, 12.5, 7.5)
    if not q: continue
    flach(q[0], q[1], 7, 6, None, .1); RAST += 1; POI.append(dict(id=f'rast{RAST}', name=RASTN[(RAST - 1) % 10], x=round(q[0], 1), z=round(q[1], 1), r=8, klein=1)); MINI.append((POI[-1], 'rastplatz')); AN[f'rast{RAST}'] = q[2]; plaetze.append((q[0], q[1], 8)); belegt.append((q[0], q[1], 7.))
DING = {'E': [('hay_cart', 1), ('wagon_two_wheel_empty', .85), ('kult', .55), ('woodcord', 1.2), ('column_doric_fallen_b', 1.1)], 'B': [('statue_aphrodite_small', .8), ('produce_bins', 1), ('kult', .55), ('handcart_1', 1.2), ('amphorae', 1.1)], 'D': [('gravestone', 1.6), ('handcart_1_broken', 1.2), ('column_doric', .9), ('kult', .6), ('megalith_b1', 1)], 'S': [('obelisk_b', .45), ('stone_pile', 1.5), ('palisade_tall_spikes', .8), ('megalith_a', 1), ('plank_pile_big_01', 1.3)], 'F': [('snowman', .75), ('woodcord', 1.3), ('statues_roman', .8), ('handcart_1_broken', 1.2), ('megalith_a', 1.1)]}
def luecke():
    sicht = np.array([(p['x'], p['z'], p['r'] + 26) for p in POI] + [(w['v'][0], w['v'][1], 55) for w in WEILER + WN] + [(z['v'][0], z['v'][1], z['r'] + 10) for z in ZONEN] + [(o[1], o[2], 9 + groesse(o[0].split('/')[1]) * 1.2 * o[4]) for o in obj if groesse(o[0].split('/')[1]) * o[4] > 1.05] + [(a[0], a[1], 9) for a in TAFEL]); D_ = np.hypot(STR[:, None, 0] - sicht[None, :, 0], STR[:, None, 1] - sicht[None, :, 1]); return (D_ < sicht[None, :, 2]).any(1)
zahl = 0
for runde in range(4):
    da = luecke(); i = 0
    while i < len(STR):
        if da[i]: i += 1; continue
        j = i
        while j < len(STR) and not da[j]: j += 1
        if (j - i) * 2 > 48:
            for k in range(i + 20, j - 8, 26):
                g = gebiet(*STR[k]); n, s = DING[g][zahl % 5]; q = platz(k, 5.4 + groesse(n) * s * .3, groesse(n) * s * .5)
                if q: setz(n, q[0], q[1], q[2] + (R.random() - .5) * .5, s, k=2 if groesse(n) < 4 else 1); zahl += 1
        i = j
da = luecke(); mx = c_ = 0
for q in da: c_ = 0 if q else c_ + 2; mx = max(mx, c_)
print('Königsstraße', len(STR) * 2, 'm, Meilensteine', len(MEILEN), 'Rastplätze', RAST, 'Kleinkram', zahl, 'größte Lücke', mx, 'm')
# ── Wegnetz des Rings ──
G = 3.; GN = 769; gxz = np.arange(GN) * G - HALF; GX, GZ = np.meshgrid(gxz, gxz); GP = np.c_[GX.ravel(), GZ.ravel()]; hg = gf(h, 1.2)[::2, ::2]; sl = np.hypot(np.gradient(hg, G, axis=1), np.gradient(hg, G, axis=0)); hauptd = WT.query(GP)[0].reshape(GN, GN); netzd = np.minimum(hauptd, cKDTree(wegpunkte(K['pfade'])).query(GP)[0].reshape(GN, GN))
kost = 1 + (sl / .30) ** 2 * 3 + 40 * (sl > .75) + 60 * ss(1.6, .7, hg) + 1.1 * np.clip(fbm(28, 410, 2)[::2, ::2] + .35, 0, 1) + 50 * (lavad[::2, ::2] < 11) + 9 * ss(1070, 1090, ed[::2, ::2]) + 6 * eis[::2, ::2]
for a, b, r in belegt + [(p['x'], p['z'] - 2.5, 7.) for p in POI if p.get('dungeon') and p['id'] not in ('krypta', 'thron')]:
    i0, i1, j0, j1 = [int(np.clip((v + HALF) / G, 0, GN)) for v in (a - r - 3, a + r + 6, b - r - 3, b + r + 6)]; s = np.s_[j0:j1, i0:i1]; kost[s] += 45 * (np.hypot(GX[s] - a, GZ[s] - b) < r + 1.8)
AW = WEILER + WN; ALLE = [dict(id=z['id'], x=z['v'][0], z=z['v'][1], r=16) for z in ZONEN] + [dict(id=w['id'], x=w['v'][0], z=w['v'][1], r=11) for w in AW] + [{**p, 'z': p['z'] + (9 if p.get('dungeon') else 0)} for p in POI]; ix_ = {p['id']: i for i, p in enumerate(ALLE)}; pfade = []; ALTID = {p['id'] for p in K['POI']} | {w['id'] for w in WEILER} | set('EBDS')
for p in ALLE:
    if p.get('burg'): q = [b for b in POI if b['id'] == p['id']][0]; b = q['haus'][0]; t = 62 if p['r'] > 60 else 42; p['x'], p['z'], p['r'] = p['x'] + math.sin(b['rot']) * t, p['z'] + math.cos(b['rot']) * t, 6
innen_id = np.full((GN, GN), -1)
for i, p in enumerate(ALLE): innen_id[np.hypot(GX - p['x'], GZ - p['z']) < p['r'] * (1. if p.get('klein') else .75)] = i
for b in [q for q in POI if q.get('burg')]: innen_id[np.hypot(GX - b['x'], GZ - b['z']) < b['r'] * .8] = 999
nid = np.arange(GN * GN).reshape(GN, GN); zelle = lambda p: int(round((p['z'] + HALF) / G)) * GN + int(round((p['x'] + HALF) / G)); netzd_punkt = lambda c: map_coordinates(netzd, [(c[:, 1] + HALF) / G, (c[:, 0] + HALF) / G], order=1, mode='nearest')
def karten_graph(ziel, kasten):
    j0, j1, i0, i1 = kasten; T = np.s_[j0:j1, i0:i1]; kk = np.where(netzd[T] < 2.2, np.minimum(kost[T], 1.) * .55, kost[T]) + np.where((innen_id[T] >= 0) & ~np.isin(innen_id[T], ziel) & (hauptd[T] > 4), 9., 0); hh_, bb = kk.shape; ni = np.arange(hh_ * bb).reshape(hh_, bb); I, J, W_ = [], [], []
    for dx, dz in ((1, 0), (0, 1), (1, 1), (1, -1)): a = np.s_[max(0, -dz):hh_ - max(0, dz), 0:bb - dx]; b = np.s_[max(0, dz):hh_ - max(0, -dz), dx:bb]; I.append(ni[a].ravel()); J.append(ni[b].ravel()); W_.append(((kk[a] + kk[b]) * .5 * G * math.hypot(dx, dz)).ravel())
    return coo_matrix((np.concatenate(W_), (np.concatenate(I), np.concatenate(J))), (hh_ * bb, hh_ * bb)).tocsr(), ni
def pfad_zu(i, j=None):
    """Pfad vom Ort i zum Ort j, ohne j zum nächsten Punkt des Netzes; legt nur neue Stücke an"""
    global netzd
    a = ALLE[i]; ps = [a] + ([ALLE[j]] if j is not None else []); w = 420 if j is None else 260; kasten = [int(np.clip(v, 0, GN)) for v in ((min(p['z'] for p in ps) - w + HALF) / G, (max(p['z'] for p in ps) + w + HALF) / G, (min(p['x'] for p in ps) - w + HALF) / G, (max(p['x'] for p in ps) + w + HALF) / G)]; j0, j1, i0, i1 = kasten
    g, ni = karten_graph([i] + ([j] if j is not None else []), kasten); T = np.s_[j0:j1, i0:i1]; zl = lambda p: int(ni[int(round((p['z'] + HALF) / G)) - j0, int(round((p['x'] + HALF) / G)) - i0]); di, vor = dijkstra(g, directed=False, indices=zl(a), return_predecessors=True)
    if j is None:
        q = np.where((netzd[T] < 2.2) & (np.hypot(GX[T] - a['x'], GZ[T] - a['z']) > a['r']), di.reshape(j1 - j0, i1 - i0), np.inf); e = int(np.argmin(q))
        if not np.isfinite(q.ravel()[e]): print('kein Netz in Reichweite', a['id']); return
    else: e = zl(ALLE[j])
    l = [e]
    while vor[l[-1]] >= 0: l.append(int(vor[l[-1]]))
    c = np.stack([GX[T].ravel()[l], GZ[T].ravel()[l]], 1)
    if len(c) < 4: return
    k = c.copy(); k[:, 0], k[:, 1] = gf(c[:, 0], 1.6, mode='nearest'), gf(c[:, 1], 1.6, mode='nearest'); k[0], k[-1] = c[0], c[-1]; c = wegpunkte([k], 1.5); neu = netzd_punkt(c) > 2.4
    for p in ps: neu &= np.hypot(c[:, 0] - p['x'], c[:, 1] - p['z']) > (4.5 if p['id'][0] == 'w' and p['id'][1:2] in 'EBDSF' and len(p['id']) == 3 else p['r'] * (.8 if p.get('klein') else .3 if p.get('dungeon') else .5))
    s = 0
    for t in range(1, len(neu) + 1):
        if t == len(neu) or neu[t] != neu[s]:
            if neu[s] and t - s > 5: st = c[max(0, s - 2):min(len(c), t + 2)]; pfade.append(st); netzd = np.minimum(netzd, cKDTree(wegpunkte([st])).query(GP, distance_upper_bound=60)[0].reshape(GN, GN))
            s = t
aufeis = {q[0] for q in BUEHNE if q[6] == 2}; neue = [i for i, p in enumerate(ALLE) if p['id'] not in ALTID and p['id'] not in aufeis and not p.get('grenze') and p['id'] not in ('F', 'kronburg')]
offen_ = list(neue)
while offen_:   # immer den nächsten Ort anschließen, so wächst das Netz von innen nach außen
    dd = netzd_punkt(np.array([[ALLE[i]['x'], ALLE[i]['z']] for i in offen_])); k = int(np.argmin(dd)); i = offen_.pop(k)
    if dd[k] > ALLE[i]['r'] * .5 + 1: pfad_zu(i)
def netz_abstand(idx):
    an = netzd < 2.6; nr = np.full(GN * GN, -1); q = np.flatnonzero(an.ravel()); nr[q] = np.arange(len(q)); I, J, W_ = [], [], []
    for dx, dz in ((1, 0), (0, 1), (1, 1), (1, -1)): a = nid[max(0, -dz):GN - max(0, dz), 0:GN - dx].ravel(); b = nid[max(0, dz):GN - max(0, -dz), dx:GN].ravel(); k = (nr[a] >= 0) & (nr[b] >= 0); I.append(nr[a[k]]); J.append(nr[b[k]]); W_.append(np.full(k.sum(), G * math.hypot(dx, dz)))
    I, J, W_ = np.concatenate(I), np.concatenate(J), np.concatenate(W_); ab, na = cKDTree(GP[q]).query([(ALLE[i]['x'], ALLE[i]['z']) for i in idx]); D = dijkstra(coo_matrix((W_, (I, J)), (len(q), len(q))).tocsr(), directed=False, indices=na)[:, na]; return np.where(np.isfinite(D), D, 900) + ab[:, None] + ab[None, :]
gut_ = [i for i in range(len(ALLE)) if ALLE[i]['id'] not in ('see', 'teich', 'moor', 'schnee', 'hub', 'thron') and ALLE[i]['id'] not in aufeis]; tabu = set()
for runde in range(46):
    D_ = netz_abstand(gut_); best = None
    for a, i in enumerate(gut_):
        for b, j in enumerate(gut_[:a]):
            if (i, j) in tabu or (ALLE[i]['id'] in ALTID and ALLE[j]['id'] in ALTID): continue
            e = math.hypot(ALLE[i]['x'] - ALLE[j]['x'], ALLE[i]['z'] - ALLE[j]['z'])
            if 60 < e < 380 and D_[a, b] > e * 1.55:
                t = np.linspace(0, 1, 40); berg_ = float(np.mean(map_coordinates(kost, [(ALLE[i]['z'] + (ALLE[j]['z'] - ALLE[i]['z']) * t + HALF) / G, (ALLE[i]['x'] + (ALLE[j]['x'] - ALLE[i]['x']) * t + HALF) / G], order=1)))
                if berg_ > 9: continue
                w = (min(D_[a, b], 900) - e) / e ** .5
                if best is None or w > best[0]: best = (w, i, j)
    if best is None: break
    tabu.add((best[1], best[2])); pfad_zu(best[1], best[2])
# Pfade ins Gelände legen
PP = wegpunkte(pfade); pw, pix = cKDTree(PP).query(np.c_[X.ravel(), Z.ravel()]); drn = pw.reshape(N, N); drp = np.minimum(rein(K['drp'], 999.), drn); hp_ = gf(h, 2.2); py = []
for c in pfade: q = wegpunkte([c]); py.append(np.maximum(gf(sample(hp_, q[:, 0], q[:, 1]), 9, mode='nearest'), 1.3))
near2 = gf(np.concatenate(py)[pix].reshape(N, N), 1.2); schutz = np.zeros((N, N))
def fleck(F_, x, z, r, rand, op=np.maximum, inv=0):
    i0, i1, j0, j1 = [int(np.clip(v, 0, N)) for v in ((x - r - rand + HALF) / CELL, (x + r + rand + HALF) / CELL + 2, (z - r - rand + HALF) / CELL, (z + r + rand + HALF) / CELL + 2)]; s = np.s_[j0:j1, i0:i1]; w = ss(r + rand, r, np.hypot(X[s] - x, Z[s] - z)); F_[s] = op(F_[s], 1 - w if inv else w)
for a, b, r in belegt: fleck(schutz, a, b, r, 4)
h = lerp(h, near2, ss(7, 1.8, drn) * ss(3, 8, np.minimum(dr, rein(K['drp'], 999.))) * (1 - schutz) * (1 - eis))
ends = [c[k] for c in pfade for k in (0, -1)]; kreuz = [tuple(k) for k in K['kreuz']]; frei_ = lambda x, z, r: frei(x, z, r) and sample(drp, x, z) > 1.7 and sample(dr, x, z) > 3.6
for c in ends:
    if any(math.hypot(c[0] - p['x'], c[1] - p['z']) < p['r'] + 12 for p in ALLE) or any(math.hypot(c[0] - k[0], c[1] - k[1]) < 42 for k in kreuz): continue
    for i in range(24):
        a = i * 2.4; q = 2.8 + i * .12; x, z = c[0] + math.cos(a) * q, c[1] + math.sin(a) * q
        if frei_(x, z, .4): kreuz.append((round(x, 2), round(z, 2))); koll.append([round(x, 2), round(z, 2), .14, 0, 0, 2.6]); belegt.append((x, z, .4)); break
print('neue Pfade', len(pfade), 'Länge', round(len(PP) * .6), 'm, Kreuzungen', len(kreuz))
# ── Weiler und Bühnen bebauen ──
WT = cKDTree(np.vstack([PP, wegpunkte(wege), wegpunkte(K['pfade'])])); drw = np.minimum(drp, dr)
KRW = {'E': ['wood_pile', 'woodcord', 'barrel_a', 'hay_small', 'handcart_1', 'crate_a', 'bench_1', 'waterbin_a'], 'B': ['basket_celt_a', 'produce_bin_a', 'vase', 'barrel_a', 'bench_1', 'hay_small', 'handcart_1'], 'D': ['handcart_1_broken', 'gravestone', 'barrel_a_empty_01', 'crate_a', 'stone_pile', 'wheel_laying'], 'S': ['stone_pile', 'crate_a', 'barrel_a', 'plank_pile_big_01', 'woodcord', 'food_sack'], 'F': ['woodcord', 'wood_pile', 'barrel_a', 'crate_a', 'stone_pile', 'food_sack', 'bench_1']}
for w in WN:
    vx, vz = w['v']; setz({'B': 'well_1_b', 'D': 'campfire', 'F': 'campfire'}.get(w['tal'], 'well_1_a'), vx, vz, .4, k=2); w['haus'] = bebauen(vx, vz, w['r'], w['h'], 7.5, w['r'] - 9, wegd, 3); kram(vx, vz, KRW[w['tal']], 12, 5, w['r'], wegd, w['haus']); k = 0
    for t in range(1500):
        a = R.random() * 6.28; q = w['r'] + 7 + R.random() * 16; x, z = vx + math.cos(a) * q, vz + math.sin(a) * q
        if w['tal'] not in 'DF' and k < 3 and frei(x, z, 9.5) and sample(drw, x, z) > 11 and sample(m, x, z) < .1 and sample(h, x, z) > 2.6: felder.append((x, z, a, .62)); flach(x, z, 9, 9, weich=.3); belegt.append((x, z, 8.5)); k += 1; setz('fence_stone_long', x + math.cos(a) * 9.6, z + math.sin(a) * 9.6, -a + math.pi / 2)
    zaun = 'fence_stone_long' if w['tal'] in 'EB' else 'fence_rock_long'; nz = int(6.283 * (w['r'] + 2) / 10.6)
    for i in range(nz):
        a = i * 6.2832 / nz + .3; x, z = vx + math.cos(a) * (w['r'] + 2), vz + math.sin(a) * (w['r'] + 2)
        if R.random() < .66 and sample(drw, x, z) > 7 and frei(x - math.sin(a) * 2.7, z + math.cos(a) * 2.7, 1.6) and frei(x + math.sin(a) * 2.7, z - math.cos(a) * 2.7, 1.6): setz(zaun, x, z, -a + math.pi / 2)
for p in POI:
    if p.get('dungeon') in ('wolfsbau', 'glashaus', 'eisgruft'):
        for n, dx, dz, rot, s, dy, k in (('fels3', -4.7, .2, .5, .95, -.3, 2), ('fels3', 4.8, -.3, 2.3, 1., -.3, 2), ('fels3', 0, -5., 1.2, 1.45, -.4, 2), ('fels4', -.2, .5, 1.5, .78, 2.45, 0), ('fels3', -.6, -2.6, 2.9, .8, 2.3, 0), ('fels6', -7.6, 2.4, 1., 1.2, -.2, 2), ('fels5', 7.2, 2.6, .4, 1.3, -.1, 2), ('fels', 8.2, -3.4, 0, 1.3, -.2, 2), ('fels6', -7.2, -4.6, 2., 1.4, -.2, 2)): setz(n, p['x'] + dx, p['z'] + dz, rot, s, dy=dy, k=k)
ring = lambda n, k, rad, s=1., kk=2, a0=0.: [(n if isinstance(n, str) else n[i % len(n)], math.cos(a0 + i * 6.2832 / k) * rad, math.sin(a0 + i * 6.2832 / k) * rad, math.atan2(-math.cos(a0 + i * 6.2832 / k), -math.sin(a0 + i * 6.2832 / k)), s, kk) for i in range(k)]
STATUE = {'E': ('statues_roman', 1.1), 'B': ('statue_aphrodite_huge', .7), 'D': ('statue_aphrodite_small', 1.3), 'S': ('statues_ptol', 1.3), 'F': ('statues_roman', 1.5)}
BAUMART = {'E': 'eiche2_2', 'B': 'weide_0', 'D': 'toteiche_1', 'S': 'totkiefer_0', 'F': 'tanne_2'}
def buehne(art, g):
    st, ss_ = STATUE[g]; bk = 'handcart_1_broken'
    return dict(
        schiessbahn=[('hay_large', -6, -11.5, .2, 1.1, 2), ('hay_large', 0, -12.5, 1, 1.1, 2), ('hay_large', 6, -11.5, 2, 1.1, 2), ('fence_stone_short', -3.4, 6.5, 0, 1, 1), ('fence_stone_short', 3.4, 6.5, 0, 1, 1), ('sword_rack', 7.5, 8, -.5, 1, 1), ('bench_1', -7.4, 8.4, .8, 1, 0), ('barrel_a', 8.8, 5.6, 0, 1, 2), ('palisade_rocks_short', -10.6, -9.6, 1.2, .9, 1), ('palisade_rocks_short', 10.6, -9.6, -1.2, .9, 1)],
        pfahl=[('kult', 0, 0, .2, .95, 2), ('bench_1', -4.6, 2.4, .5, 1, 0), ('stone_pile', 4.6, -2.8, 0, .8, 2), ('crate_a', 4.8, 2.4, .3, 1, 2), ('sack_1', 3.8, 3.4, 1, 1, 0)],
        angelsteg=[('bench_1', 3.4, 2.6, .6, 1, 0), ('basket_celt_a', -3, 2.8, 0, 1.3, 0), ('barrel_a', -4.4, 1.4, 0, 1, 2)],
        steinkreis=ring(['megalith_a', 'megalith_b1'], 9, 8.4, 1.05, 2, .2) + [('standing_stones', 0, 0, .3, 1.4, 2)],
        raetseltor=[('megalith_b1', -2.9, 0, 0, 1.75, 2), ('megalith_b1', 2.9, 0, 3.1, 1.75, 2), ('column_doric_fallen', 0, -4.6, 1.5, .8, 1), ('standing_stones', -5.6, 3, .8, 1.1, 2), ('standing_stones', 5.6, 3, -.8, 1.1, 2)] if g in 'DF' else [('palisade_rocks_gate', 0, 0, 0, .82, 1), ('standing_stones', -6, 2.4, .8, 1.2, 2), ('standing_stones', 6, 2.4, -.8, 1.2, 2), ('bench_1', 0, 5.6, 1.57, 1, 0)],
        statue=[(st, 0, -1.4, 0, ss_, 2), ('bench_1', -4, 3, .9, 1, 0), ('vase', -1.8, 1, 0, 1.1, 0), ('vase', 1.9, .8, 1, 1, 0), ('fence_stone_stub', -4.4, -3, 0, 1, 2), ('fence_stone_stub', 4.4, -3, 0, 1, 2)],
        floss=[('plank_pile_big_01', -1.2, 0, .1, 1.35, 0), ('plank_pile_big_01', 1.6, .4, .1, 1.35, 0), ('barrel_a', -2.8, 1.6, 0, 1, 2), ('crate_a', 2.6, -1, .4, 1, 2), ('boot', 5.6, -4, .7, .8, 1), ('waterbin_a', -4.6, -2.8, 1, 1, 1)],
        bienenstock=[(BAUMART[g], -2.4, -3.6, 0, .9, 3), ('table1_long', 1.4, -1, .1, 1, 1), ('basket_celt_a', .6, 1.4, 0, 1.6, 0), ('basket_celt_a', 2.2, 1.7, 1, 1.6, 0), ('basket_celt_a', 3.6, .6, 2, 1.5, 0), ('bench_1', 5.2, 2.6, .6, 1, 0), ('amphorae', -4.8, 2, 0, .8, 2)],
        schneemann=[('snowman', 0, -4, 0, 1.05, 2), ('snowman', -4, -2, .7, .75, 2), ('snowman', 4, -2, -.7, .85, 2), ('snowman', -4.4, 2.4, 1.5, .5, 2), ('snowman', 4.6, 2.2, -1.5, .6, 2), ('bench_1', 0, 5.6, 1.57, 1, 0)],
        eisloch=[('box', 2.7, 1.2, .4, 1, 0), ('basket_celt_a', -2.6, 1.4, 0, 1.2, 0), ('zeug_axe', 2.2, -2, .4, 1, 0), ('tent_arab', -4.6, -3.6, .9, .55, 1), ('bench_1', 3.4, -.4, 0, .8, 0)],
        brunnen=[('well_1_b', 0, 0, .3, 1.1, 2), ('bench_1', -3.8, 1.8, .4, 1, 0), ('bench_1', 3.8, 1.6, -.4, 1, 0), ('vase', 1.8, -1.6, 0, 1, 0), ('fence_stone_stub', -3.4, -3.4, 0, 1, 2), ('fence_stone_stub', 3.4, -3.4, 0, 1, 2)],
        altar=[('ptol_statues_dog_base' if g in 'SF' else 'megalith_b1', 0, -1.6, H_, 1.25, 2), ('vase', -1.8, -.6, 0, 1.2, 0), ('vase', 1.8, -.6, 1, 1.2, 0)] + [('column_doric', math.cos(a) * 5.6, math.sin(a) * 5.6 - 1.4, 0, .75, 2) for a in (3.6, 4.4, 5.0, 5.8)] + ([('skeleton', 3.4, 2.6, 1, 1, 0), ('skeleton_propped', -4, 1.6, 1, 1, 0)] if g == 'D' else []),
        aussicht=K['OBJ']['aussicht'],
        grab=[('gravestone', 0, -2, .05, 1.5, 2), ('vase', -1, -1, 0, 1, 0), ('fence_stone_short', -2.6, -1.4, H_, 1, 1), ('fence_stone_short', 2.6, -1.4, H_, 1, 1), ('fence_stone_short', 0, -3.2, 0, 1, 1), ('bench_1', 0, 4, H_, 1, 0)],
        wrack=[('shipwreck_hull', 0, -2, .5, 1, 1), ('plank_pile_big_01', 6.4, 3, .3, 1, 0), ('barrel_a', 5.6, .2, 0, 1, 2), ('crate_a', -7, 4, .4, 1, 2), ('skeleton_propped', 4, 4.6, 2.6, 1, 0)] if g == 'S' else [('shipwreck_sail_boat', 0, -1, .4, .95, 1), ('plank_pile_big_01', 7, 3, .3, 1, 0), ('crate_a', 6.4, -2, .4, 1, 2)] if g == 'F' else [('wagon_four_wheel_empty', 0, -1, .7, 1, 1), ('wheel_laying', 4, 2, 0, 1, 0), ('wheel_laying', -4.6, 2.6, 0, 1, 0), ('skeleton', 3, -4.4, 1, 1, 0), ('crate_a', -4, -3, .5, 1, 2)],
        rastplatz=[('campfire', 0, -.6, 0, .55, 2), ('bench_1', -2.8, -.4, 0, 1, 0), ('bench_1', 2.8, -.8, 0, 1, 0), ('table1_short', 4.4, -3.2, .3, 1, 2), ('woodcord', -4.6, -3.6, .2, .9, 1), ('tent_big' if zahl_[0] % 2 else 'wagon_two_wheel_empty', 0, -5.6, 0 if zahl_[0] % 2 else H_, .55 if zahl_[0] % 2 else .8, 1), ('barrel_a', 5.4, -1.2, 0, 1, 2)])[art]
zahl_ = [0]; hl = gf(h, 1); rastb = {(p['x'], p['z']) for p, art in MINI if art == 'rastplatz'}; belegt = [b for b in belegt if not (b[2] == 7. and any(abs(b[0] - x) < .1 and abs(b[1] - z) < .1 for x, z in rastb))]
for p, art in MINI:
    x, z = p['x'], p['z']; zahl_[0] += 1; dreh = 0.
    if art == 'angelsteg':     # Steg zeigt ins Wasser
        best = None
        for a in np.linspace(0, 6.283, 49)[:-1]:
            for q in np.arange(3, 60, 1.5):
                if sample(hl, x + math.cos(a) * q, z + math.sin(a) * q) < .25:
                    if best is None or q < best[0]: best = (q, a)
                    break
        if best: q, a = best; u, v = x + math.cos(a) * (q - 1), z + math.sin(a) * (q - 1); setz('steg', u, v, math.atan2(math.cos(a), math.sin(a)), .8, k=0, y=.4); p['x'], p['z'] = x, z = round(x + math.cos(a) * (q - 13), 1), round(z + math.sin(a) * (q - 13), 1); p['steg'] = [round(u, 1), round(v, 1)]
        else: print('kein Wasser am Steg', p['id'])
    if art == 'rastplatz': dreh = AN[p['id']]
    elif art in ('schneemann', 'statue', 'raetseltor', 'altar', 'grab', 'schiessbahn') and p['id'] not in aufeis: _, wp = wegd(x, z); dreh = math.atan2(wp[0] - x, wp[1] - z)
    c, s_ = math.cos(dreh), math.sin(dreh); p['rot'] = round(dreh, 3)
    for n, dx, dz, rot, s, k in buehne(art, gebiet(x, z)):
        u, v = x + dx * c + dz * s_, z - dx * s_ + dz * c; n_ = groesse(n) * s * (.5 if k != 3 else .1)
        if k and sample(drw, u, v) < min(n_, 4) * .7 + 1.:
            u, v = x + (u - x) * 1.45, z + (v - z) * 1.45
            if sample(drw, u, v) < min(n_, 4) * .7 + .6: continue
        setz(n, u, v, rot + dreh, s, k=k)
    if art == 'eisloch': eis = lerp(eis, .45, ss(3.4, 1.9, np.hypot(X - x, Z - z))); pass
# ── Masken ──
acker = np.zeros((N, N))
for x, z, a, *g_ in felder: g_ = g_[0] if g_ else 1.; c, s = math.cos(a), math.sin(a); i0, i1, j0, j1 = [int((v + HALF) / CELL) for v in (x - 20, x + 20, z - 20, z + 20)]; T_ = np.s_[j0:j1, i0:i1]; u, v = (X[T_] - x) * c + (Z[T_] - z) * s, -(X[T_] - x) * s + (Z[T_] - z) * c; acker[T_] = np.maximum(acker[T_], ss(12.5, 11, np.maximum(np.abs(u), np.abs(v) * 1.25) / g_))
gx = np.gradient(h, CELL, axis=1); gz = np.gradient(h, CELL, axis=0); nl = 1 / np.sqrt(1 + gx * gx + gz * gz); steil = 1 - nl; wz = fbm(150, 31, 4) * 60
wF = 1 - ss(-830, -745, Z + wz * .25); zE_, zN = ss(-60, 60, X + wx * .4), ss(60, -60, Z + wz * .4); wE, wB, wD, wS = [(1 - wF) * q for q in ((1 - zE_) * (1 - zN), zE_ * (1 - zN), (1 - zE_) * zN, zE_ * zN)]
weg, pflaster, lava = rein(K['weg']), rein(K['pflaster']), rein(K['lava']); q = np.hypot(X - F[0], Z - F[1]) + fbm(12, 210, 3) * 7; pflaster = np.maximum(pflaster, ss(20, 15, q)); weg = np.maximum(weg, ss(zF['r'] * .75, zF['r'] * .35, q + noise(9, 220) * 9) * .62)
weg = np.maximum(weg, ss(3.1, 1.6, dn + noise(5, 200) * .7)); weg = np.maximum(weg, ss(5.0, 3.5, ds + noise(5, 200) * .8)); pflaster = np.maximum(pflaster, ss(3.5, 2.3, ds + noise(6, 201) * .8 + noise(2.6, 202) * .5) * (.80 + .22 * noise(17, 203)))
for b in [q for q in POI if q.get('burg')]:
    a_ = b['haus'][0]['rot']; c, s = math.cos(a_), math.sin(a_); u, v = (X - b['x']) * c - (Z - b['z']) * s, (X - b['x']) * s + (Z - b['z']) * c; e = 41 if b['r'] > 60 else 28; weg = np.maximum(weg, ss(e + 3, e - 5, np.maximum(np.abs(u), np.abs(v)) + noise(6, 241) * 4) * .7); pflaster = np.maximum(pflaster, ss(4.4, 2.8, np.abs(u) + noise(4, 242)) * ss(e + 12, e + 4, v) * ss(-9, -4, v) * .9)
for p in POI[len(K['POI']):]:
    if not p.get('burg') and p['id'] not in aufeis: weg = np.maximum(weg, ss(p['r'] * .9, p['r'] * .4, np.hypot(X - p['x'], Z - p['z']) + noise(7, 240) * 5) * (.7 if p['id'] != 'thron' else .9))
for w in WN: weg = np.maximum(weg, ss(w['r'] * .7, w['r'] * .3, np.hypot(X - w['v'][0], Z - w['v'][1]) + noise(8, 245) * 7) * .55)
weg = np.maximum(weg, ss(1.75, .75, drn + noise(4, 246) * .45) * (.62 + .3 * noise(13, 247))); weg *= (1 - lava) * (1 - eis); pflaster *= 1 - eis
altda = rein((1 - K['meer']) > .995, 0) * (neu < .06) > .5; offen = rein(K['offen'], 1.)
for a, b, r in belegt[len(K['belegt']):]: fleck(offen, a, b, r - .5, 2.5, np.minimum, 1)
dicht = ss(-.25, .35, fbm(46, 261, 3)); licht = ss(.16, .27, fbm(62, 262, 4)); wneu_ = ss(-.12, .28, fbm(75, 260, 3) + .1 * wB - .05 * wS + .1 * wD + .06 * wF) * ss(9, 17, dr) * (1 - .97 * licht) * (1 - eis); wald = np.where(altda, rein(K['wald']), wneu_ * offen * (1 - acker)) * ss(6, 11, dn)
for x, z, r in [(p['x'], p['z'], p['r']) for p in POI[len(K['POI']):]] + [(w['v'][0], w['v'][1], w['r'] - 6) for w in WN + [zF]]: fleck(wald, x, z, r, 10, np.minimum, 1)
b8 = lambda a: np.clip(a * 255, 0, 255).astype('u1'); nrm = np.stack([-gx * nl, nl, -gz * nl], -1); ao = np.clip(.5 + (h - gf(h, 7)) * .05, 0, 1); hf = h.astype('<f4'); hf.tofile(O + '/hoehe.bin'); np.dstack([b8(weg), b8(pflaster), b8(wald), b8(lava)]).tofile(O + '/maske.bin')
np.dstack([b8(nrm[..., 0] * .5 + .5), b8(nrm[..., 2] * .5 + .5), b8(ao), b8(np.where(Z < -HK - 10, eis, acker))]).tofile(O + '/normal.bin')     # vierter Kanal: Acker, in der Frostkrone Eis
# ── Bewuchs: alter bleibt, wo das Gelände alt ist, der Ring wird neu gesät ──
V = {}; kh = rein(K['h'], 0.); dh = np.where(altda | (rein(np.ones((NK, NK))) > 0), h - kh, 0); drk = drn; nn = lambda F_, x, z: F_[np.clip(((z + HALF) / CELL).round().astype(int), 0, N - 1), np.clip(((x + HALF) / CELL).round().astype(int), 0, N - 1)]; NEUB = belegt[len(K['belegt']):]; stw = 0
offn = np.ones((N, N)); [fleck(offn, a, b, r - .5, 2.5, np.minimum, 1) for a, b, r in NEUB]
for n, l_ in K['V'].items():
    a = np.vstack(l_); x, z = a[:, 3], a[:, 11]; g, v = info[n]; hoch_ = v['hi'][1] > 6 or n.startswith('fels'); sm = min(sample(ds, 0, 0), 0)
    k = nn(altda, x, z) & (nn(offn, x, z) > (.9 if hoch_ else .6)) & (sample(dn, x, z) > (5.5 if hoch_ else 3.4)) & (sample(ds, x, z) > (6. if hoch_ else 4.4)) & (sample(drn, x, z) > (2.7 if hoch_ else 1.4)); a = a[k].copy(); a[:, 7] += sample(dh, a[:, 3], a[:, 11]).astype('f4'); V[n] = [a]
def streu(gitter, jit=.9): n = int(2230 / gitter); a = (np.arange(n) + .5) * gitter - 1115; x, z = np.meshgrid(a, a); x = (x + (R.random(x.shape) - .5) * gitter * jit).ravel(); z = (z + (R.random(z.shape) - .5) * gitter * jit).ravel(); k = ~nn(altda, x, z) & (nn(ed, x, z) < 1122); return x[k], z[k]
def pflanz(liste, x, z, s, sy=.0, sink=.1):
    y = sample(h, x, z) - sink * s; r = R.random(len(x)) * 6.2832; c, q = np.cos(r) * s, np.sin(r) * s; k = R.integers(len(liste), size=len(x)); o = np.zeros_like(x); sy_ = s * (1 + (R.random(len(x)) - .5) * sy); T = np.stack([c, o, q, x, o, sy_, o, y, -q, o, c, z], 1).astype('f4')
    for i, n in enumerate(liste): V.setdefault(n, []).append(T[k == i])
def wahl(liste, x, z, p, s0, s1, **k): w = R.random(len(x)) < p; x, z = x[w], z[w]; pflanz(liste, x, z, s0 + R.random(len(x)) * (s1 - s0), **k)
x, z = streu(5.2); f = lambda F_: sample(F_, x, z); hh, st, wd, nm = f(h), f(steil), f(wald), f(m); gut = (hh > 1.6) * (st < .22) * (f(offen) > .9) * (f(acker) < .1) * (f(eis) < .02) * (f(lava) < .05) * (f(ds) > 6.5) * (f(dr) > 5.5) * (f(drp) > 2.7) * ss(118, 70, hh); hang = ss(.05, .3, nm); e, b, dd, s, w5 = f(wE), f(wB), f(wD), f(wS), f(wF); P = gut * np.clip(wd * (.20 + .55 * f(dicht)) + hang * .24 * (f(fbm(60, 300, 3)) > -.05), 0, 1); hoch = ss(35, 70, hh); kk = f(noise(38, 310))
def T(ls, w, s0=.75, s1=1.25, **kw): wahl(ls, x, z, P * w, s0, s1, sink=.25, sy=.25, **kw)
T(['eiche2_0', 'eiche2_1', 'eiche2_2', 'birke_0', 'birke_1'], e * (1 - hoch) * (kk > -.2)); T(['birke_0', 'birke_2', 'eiche3_0', 'eiche3_1'], e * (1 - hoch) * (kk <= -.2)); T(['tanne_0', 'tanne_1', 'tanne_2', 'kiefer_0', 'kiefer_1'], (e + b * .8) * hoch, .8, 1.4)
T(['apfelbl_0', 'kirsche_0', 'eiche2_0'], b * (1 - hoch) * (kk > .1), .7, 1.15); T(['weide_0', 'birke_0', 'eiche3_2', 'herbst_0'], b * (1 - hoch) * (kk <= .1) * .85)
T(['toteiche_0', 'toteiche_1', 'toteiche_2', 'totulme_0', 'tot2_0', 'tot3_0', 'tot_0', 'tot_1'], dd * .8, .75, 1.4); T(['totkiefer_0', 'totzeder_0', 'tanne_1'], dd * hoch * .6, .8, 1.3); T(['totkiefer_0', 'toteiche_0', 'tot_0', 'kiefer_1', 'tot_2'], s * .5, .7, 1.2)
T(['tanne_0', 'tanne_1', 'tanne_2', 'tanne_1', 'kiefer_1', 'kiefer_2'], w5 * .92, .75, 1.45); T(['totkiefer_0', 'birke_1'], w5 * .07, .7, 1.1)
x, z = streu(7.); hh, st, wd = f(h), f(steil), f(wald); gut = (hh > 1.5) * (st < .25) * (f(offen) > .95) * (f(acker) < .1) * (f(eis) < .02) * (f(lava) < .05) * (f(ds) > 5) * (f(dr) > 4) * (f(drp) > 1.9) * (hh < 90); e, b, dd, s, w5 = f(wE), f(wB), f(wD), f(wS), f(wF)
wahl(['busch', 'busch2', 'beere', 'farn', 'farn'], x, z, gut * e * (.05 + .22 * wd), .35, .7); wahl(['farn', 'busch', 'beere'], x, z, gut * b * (.04 + .2 * wd), .35, .7); wahl(['trocken', 'busch3'], x, z, gut * (dd * .14 + s * .1 + w5 * .09), .35, .7)
burgfrei = np.ones(len(x))
for p_ in POI:
    if p_.get('burg'): burgfrei *= np.hypot(x - p_['x'], z - p_['z']) > p_['r'] + 4
wahl(['fels', 'fels2', 'fels3', 'fels5', 'fels6'], x, z, burgfrei * (st < .5) * (hh > -1) * (f(offen) > .95) * (f(eis) < .02) * (f(ds) > 6) * (f(dr) > 6) * (f(drp) > 5.2) * (.02 + .08 * ss(.05, .25, st) + .05 * s + .02 * w5), .6, 1.7, sink=.35)
x, z = streu(3.3); hh, st, wd = f(h), f(steil), f(wald); gut = (hh > 1.2) * (st < .2) * (f(offen) > .9) * (f(acker) < .1) * (f(eis) < .02) * (f(lava) < .02) * (f(weg) < .25) * (f(pflaster) < .2) * (hh < 60); b, e = f(wB), f(wE); bf = ss(-.3, .15, f(fbm(55, 330, 3))); fa = f(noise(26, 340))
wahl(['mohn_0'], x, z, gut * b * bf * (fa > .18) * .75, .3, .5, sink=.05); wahl(['lavendel_0'], x, z, gut * b * bf * (fa < -.18) * .75, .3, .5, sink=.05); wahl(['gras3', 'mohn_0', 'lavendel_0'], x, z, gut * b * bf * (np.abs(fa) <= .18) * .7, .3, .5, sink=.05); wahl(['gras3', 'mohn_0'], x, z, gut * e * .05, .3, .45, sink=.05)
x, z = streu(2.1); hh, st = f(h), f(steil); gut = (hh > 1.1) * (st < .2) * (f(offen) > .85) * (f(acker) < .1) * (f(eis) < .02) * (f(lava) < .02) * (1 - ss(.15, .5, f(weg))) * (f(pflaster) < .2) * (hh < 45); e, b, dd, s, w5 = f(wE), f(wB), f(wD), f(wS), f(wF); kl_ = .35 + .65 * ss(-.4, .2, f(noise(11, 350)))
wahl(['gras', 'gras', 'gras7', 'gras6'], x, z, gut * e * kl_, .3, .6, sink=.03); wahl(['gras', 'gras6', 'gras7', 'gras8'], x, z, gut * b * kl_ * .8, .3, .55, sink=.03); wahl(['gras4', 'gras5', 'gras4'], x, z, gut * dd * kl_ * .7, .3, .55, sink=.03); wahl(['gras4', 'gras6'], x, z, gut * s * kl_ * .5, .27, .48, sink=.03); wahl(['gras4', 'gras5'], x, z, gut * w5 * kl_ * .05, .25, .42, sink=.03)
wahl(['schilf', 'schilf2'], x, z, (hh > -.7) * (hh < .9) * (st < .1) * .28 * (f(ed) < 1040) * (w5 < .5), .4, .7, sink=.1)
x, z = streu(1.25, .3); wahl(['weizen'], x, z, (f(acker) > .8) * (f(noise(80, 360)) > -.4) * .9, .42, .55, sink=.03)
BAUM = {n for n in V if info[n][0] == 'baeume' and info[n][1]['hi'][1] > 6 or n in ('tot_2',)}; idx = {'baum': {}, 'klein': {}}; buf = bytearray(); stamm = []; fernb = json.load(open(O + '/fernbild.json')); FERN = []
for n, a in V.items():
    a = np.vstack(a); zx, zz = [np.clip((a[:, q] + HALF) // ZELLE, 0, NZ - 1).astype(int) for q in (3, 11)]; c = zz * NZ + zx; o = np.argsort(c, kind='stable'); a = a[o]; c = c[o]; u, i0, cnt = np.unique(c, return_index=True, return_counts=True); idx['baum' if n in BAUM else 'klein'][n] = dict(off=len(buf), n=len(a), z=[[int(p), int(q), int(r)] for p, q, r in zip(u, i0, cnt)]); buf += a.astype('<f4').tobytes()
    if n in BAUM:
        w = .45 if n not in ('eiche2_0', 'eiche2_1', 'eiche2_2', 'toteiche_0', 'toteiche_1', 'toteiche_2', 'herbst_0') else .7; stamm.append(np.stack([a[:, 3], a[:, 11], a[:, 5] * w], 1))
        if n in fernb: FERN.append(np.c_[a, np.tile(np.array(fernb[n], 'f4'), (len(a), 1))])
    elif n in ('fels3', 'fels', 'fels5', 'fels6'): stamm.append(np.stack([a[:, 3], a[:, 11], a[:, 5] * {'fels3': 2.9, 'fels': 1., 'fels5': 1., 'fels6': 1.25}[n]], 1))
open(O + '/bewuchs.bin', 'wb').write(buf)
FERN = np.vstack(FERN); gz_ = ((FERN[:, 11] + HALF) // 256).clip(0, 8).astype(int) * 9 + ((FERN[:, 3] + HALF) // 256).clip(0, 8).astype(int); o = np.argsort(gz_, kind='stable'); FERN[o].astype('<f4').tofile(O + '/fern.bin'); u, i0, cnt = np.unique(gz_[o], return_index=True, return_counts=True); fern = [[int(p), int(q), int(r)] for p, q, r in zip(u, i0, cnt)]
# Stämme nach 8-m-Feldern: erst der Anfang je Feld (int32), dann x, z, Radius; ein Stamm steht in jedem Feld, das er berührt
st = np.vstack(stamm); M8 = int(2 * HALF / 8); lo_, hi_ = [np.floor((st[:, :2] + HALF + q * st[:, 2:3]) / 8).astype(int).clip(0, M8 - 1) for q in (-1, 1)]; fe, wer = [], []
for dx in range(3):
    for dz in range(3): k = (lo_[:, 0] + dx <= hi_[:, 0]) & (lo_[:, 1] + dz <= hi_[:, 1]); fe.append(((lo_[:, 1] + dz) * M8 + lo_[:, 0] + dx)[k]); wer.append(np.flatnonzero(k))
fe, wer = np.concatenate(fe), np.concatenate(wer); o = np.argsort(fe, kind='stable'); anf = np.r_[0, np.cumsum(np.bincount(fe, minlength=M8 * M8))].astype('<i4'); open(O + '/stamm.bin', 'wb').write(anf.tobytes() + st[wer[o]].astype('<f4').tobytes())
# ── Gegnerstufe: steigt entlang der Königsstraße, abseits etwas höher, um die Dörfer herum ruhiger ──
RS = 24.; NS_ = int(2 * HALF / RS) + 1; sx = np.arange(NS_) * RS - HALF; SX, SZ = np.meshgrid(sx, sx); stf = np.zeros((NS_, NS_)); gbs = np.array(gb); gw = np.vectorize(gebiet)(SX, SZ)
for g, (lo, hi) in STU.items():
    q = np.flatnonzero(gbs == g); d_, i_ = cKDTree(STR[q]).query(np.c_[SX.ravel(), SZ.ravel()]); t = (SL[q][i_] - SL[q[0]]) / (SL[q[-1]] - SL[q[0]]); d_ = np.maximum(0, d_ - 40)
    if g == 'E': t = np.maximum(0, t * 1.05)
    y = lo + (hi - lo - 1.5) * t.clip(0, 1) + 3.2 * (1 - np.exp(-d_ / 260)); y = np.clip(y, lo, hi); stf = np.where(gw == g, y.reshape(NS_, NS_), stf)
stf = gf(stf, .8, mode='nearest')
for z in ZONEN: lo = STU[z['id']][0]; w = ss(z['r'] + 90, z['r'] + 10, np.hypot(SX - z['v'][0], SZ - z['v'][1])); stf = lerp(stf, np.maximum(lo, stf - 3), w)
(stf * 5).round().clip(5, 240).astype('u1').tofile(O + '/stufe.bin')
# ── Ausgeben ──
for i, o in enumerate(obj):
    if i < n_obj: o[6] = round(o[6] + (float(sample(dh, o[1], o[2])) if abs(o[1]) < HK and abs(o[2]) < HK and sample(kh, o[1], o[2]) > .5 else 0), 2)
    else: o[6] = round((float(sample(h, o[1], o[2])) if o[6] is None else o[6]) + o[5], 2)
rund2 = lambda w: {k: (round(float(v), 2) if k == 'y' else v) for k, v in w.items() if k not in ('wunsch', 'h')}
json.dump(dict(n=N, zelle=CELL, halb=HALF, zonen=[rund2(z) for z in ZONEN], weiler=[rund2(w) for w in WEILER + WN], poi=[{**p, 'y': round(float(sample(h, p['x'], p['z'])), 2)} for p in POI if not p.get('weiler')] + [dict(id=w['id'], name=w['name'], x=w['v'][0], z=w['v'][1], r=w['r'], weiler=1, y=round(float(sample(h, *w['v'])), 2)) for w in WEILER + WN], obj=[[o[0], round(o[1], 2), o[6], round(o[2], 2), round(o[3], 3), round(o[4], 3)] for o in obj], koll=koll, felder=[[round(q, 2) for q in f_] for f_ in felder],
    wege=[np.round(c[::6], 1).tolist() for c in wege], pfade=[np.round(np.vstack([c[:-1:3], c[-1:]]), 1).tolist() for c in list(K['pfade']) + pfade], kreuz=kreuz, bewuchs=idx, fern=fern, vulkan=K['VUL'], seen=SEEN, eissee=[*SEEF, round(YS, 2)], strasse=np.round(STR[::6], 1).tolist(), meilen=MEILEN, tafeln=TAFEL, stufen=STU), open(O + '/welt.json', 'w'), separators=(',', ':'), ensure_ascii=False)
print('Höhe', h.min().round(1), h.max().round(1), 'Orte', len(POI), 'davon neu', len(POI) - len(K['POI']), 'Bühnen', sum('mini' in p for p in POI), 'Objekte', len(obj), 'Bewuchs', len(buf) // 48, 'Bäume', len(FERN), 'Stämme', len(st))
# ── Karte ──
from PIL import Image
hs_ = gf(h, .8); gx_, gz_ = np.gradient(hs_, CELL, axis=1), np.gradient(hs_, CELL, axis=0); nl_ = 1 / np.sqrt(1 + 2.2 * (gx_ ** 2 + gz_ ** 2)); L_ = np.clip(.38 + .92 * (np.stack([-gx_ * nl_ * 1.48, nl_, -gz_ * nl_ * 1.48], -1) @ np.array([-.5, .62, -.6])), .1, 1.5)[..., None]
k = wE[..., None] * [.46, .55, .24] + wB[..., None] * [.52, .58, .27] + wD[..., None] * [.37, .34, .36] + wS[..., None] * [.48, .42, .37] + wF[..., None] * [.80, .84, .90]; k = lerp(k, np.array([.74, .71, .68]) + wF[..., None] * [-.18, -.12, -.03], ss(.16, .36, 1 - nl_)[..., None] * .9); k = lerp(k, k * ([.62, .66, .62] + wF[..., None] * [-.02, 0, .08]), gf(wald, 1.2)[..., None] * .8)
k = lerp(k, np.array([.56, .72, .84]), eis[..., None]); k = lerp(k, np.array([.78, .68, .36]), (acker * .55)[..., None]); k = lerp(k, np.array([.74, .62, .46]), np.maximum(ss(4.2, 2.2, dr), gf(weg, 1) * (drp > 4) * .75)[..., None]); k = k * L_; alle = cKDTree(np.vstack([wegpunkte(K['pfade']), PP])); strich = ss(2.4, 1.2, drp) * ((alle.query(np.c_[X.ravel(), Z.ravel()])[1].reshape(N, N) * .6) % 13 < 8.5); k = lerp(k, np.array([.86, .74, .54]), (strich * .9)[..., None])
k = lerp(k, np.array([1., .42, .16]), lava[..., None]); k = lerp(k, np.array([.25, .31, .33]) + np.clip(h, -12, 0)[..., None] * .006, ss(.4, -.3, h)[..., None]); k = lerp(k, np.array([.24, .15, .09]), ss(8.4, 7.0, ds)[..., None] * .8); k = lerp(k, np.array([.95, .80, .47]), ss(6.0, 4.6, ds)[..., None]); Image.fromarray(b8(k)).save(O + '/karte.webp', quality=86, method=6)
