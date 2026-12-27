"""Erzeugt Landschaft, Orte und Bewuchs. Aufruf: welt.py <assets-Ordner>  ->  assets/welt/*"""
import sys, json, os, math
import numpy as np
from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt, map_coordinates
A = sys.argv[1]; O = A + '/welt'; os.makedirs(O, exist_ok=True); R = np.random.default_rng(7)
N = 1025; CELL = 1.5; HALF = 768.; ax = np.arange(N) * CELL - HALF; X, Z = np.meshgrid(ax, ax)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); lerp = lambda a, b, t: a + (b - a) * t
def noise(sc, seed, ox=0, oz=0):
    r = np.random.default_rng(seed); g = r.random((256, 256)); u = (X + ox) / sc + 1000; v = (Z + oz) / sc + 1000; i = np.floor(u).astype(int); j = np.floor(v).astype(int); f = u - i; h = v - j; f = f * f * f * (f * (f * 6 - 15) + 10); h = h * h * h * (h * (h * 6 - 15) + 10); G = lambda a, b: g[b % 256, a % 256]
    return ((G(i, j) * (1 - f) + G(i + 1, j) * f) * (1 - h) + (G(i, j + 1) * (1 - f) + G(i + 1, j + 1) * f) * h) * 2 - 1
def fbm(sc, seed, o=5, g=.5, ox=0, oz=0):
    s = 0; a = 1; t = 0
    for k in range(o): s = s + noise(sc / 2 ** k, seed + k, ox, oz) * a; t += a; a *= g
    return s / t
ZONEN = [dict(id='E', name='Eichental', c=(-365, 370), v=(-380, 385), dorf='Eichenbrück', r=62), dict(id='B', name='Das Blumenmeer', c=(370, 380), v=(392, 392), dorf='Honighag', r=56), dict(id='D', name='Dunkeltal', c=(-370, -370), v=(-400, -392), dorf='Grauenfurt', r=60), dict(id='S', name='Tal der Naturgewalten', c=(360, -350), v=(300, -322), dorf='Sturmwacht', r=54)]
BL = [(-365, 370, 215), (-520, 470, 120), (-250, 500, 120), (-420, 250, 130), (370, 380, 220), (520, 500, 120), (500, 280, 120), (240, 480, 110), (-370, -370, 215), (-520, -480, 120), (-250, -500, 110), (-480, -260, 120), (330, -330, 195), (420, -200, 120), (210, -430, 110), (300, -520, 130), (0, 0, 95)]
PASS = [((-330, 330), (0, 0), 30), ((330, 330), (0, 0), 30), ((-330, -330), (0, 0), 28), ((320, -320), (0, 0), 30), ((-300, 400), (300, 410), 34)]
def seg(px, pz, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]; t = np.clip(((px - a[0]) * dx + (pz - a[1]) * dz) / (dx * dx + dz * dz), 0, 1); return np.hypot(px - a[0] - dx * t, pz - a[1] - dz * t)
wx = fbm(150, 11, 4) * 60; wz = fbm(150, 31, 4) * 60; px, pz = X + wx, Z + wz
d = np.min([np.hypot(px - a, pz - b) - r for a, b, r in BL] + [seg(px, pz, a, b) - w for a, b, w in PASS], 0)
m = ss(-6, 150, d)
ridg = lambda sc, sd, o=6: (lambda q: q)(sum((1 - np.abs(noise(sc / 2 ** k, sd + k))) ** 2 * .5 ** k for k in range(o)) / 1.97)
boden = 9 + fbm(230, 50, 3) * 7 + fbm(60, 60, 4) * 2.6; berg = 26 + 150 * ridg(330, 70) ** 1.6 + 26 * fbm(90, 90, 4)
h = boden + np.maximum(0, berg) * m * (.35 + .65 * ss(20, 170, d))
# Sturmtal: karger, stufig, Vulkan und Bucht
sz = ss(-60, 60, X) * ss(60, -60, Z); h = lerp(h, h + np.round(boden / 3) * 1.4 - 6, sz * (1 - m) * .55)
VUL = (560, -545); vd = np.hypot(X - VUL[0], Z - VUL[1]); an = np.arctan2(Z - VUL[1], X - VUL[0]); vk = 128 * np.maximum(0, 1 - vd / 215) ** 1.45 + 10 + (np.abs(np.sin(an * 11 + fbm(50, 120, 3) * 4)) - .5) * 9 * ss(20, 80, vd) * ss(215, 120, vd); h = lerp(h, np.maximum(h * .3, vk), ss(215, 150, vd)); 
h = lerp(h, lerp(-14, 9, ss(-565, -505, Z + wx * .4)), sz * ss(130, 60, np.abs(X - 290 + wz * .5)) * ss(-490, -520, Z))
# Tropfen-Erosion
def erosion(h, n, st):
    h = h.copy(); h0 = h.copy()
    for run in range(n):
        q = 90000; p = R.random((q, 2)) * (N - 3) + 1; v = np.zeros((q, 2)); w = np.ones(q); s = np.zeros(q); sp = np.ones(q)
        for t in range(st):
            i = p.astype(int); f = p - i; a, b, c, e = h[i[:, 1], i[:, 0]], h[i[:, 1], i[:, 0] + 1], h[i[:, 1] + 1, i[:, 0]], h[i[:, 1] + 1, i[:, 0] + 1]; H0 = (a * (1 - f[:, 0]) + b * f[:, 0]) * (1 - f[:, 1]) + (c * (1 - f[:, 0]) + e * f[:, 0]) * f[:, 1]
            g = np.stack([(b - a) * (1 - f[:, 1]) + (e - c) * f[:, 1], (c - a) * (1 - f[:, 0]) + (e - b) * f[:, 0]], 1); v = v * .1 - g * .9; l = np.linalg.norm(v, axis=1) + 1e-6; v /= l[:, None]; p2 = np.clip(p + v, 1, N - 3); i2 = p2.astype(int); H1 = h[i2[:, 1], i2[:, 0]]; dh = H1 - H0
            cap = np.maximum(-dh, .01) * sp * w * 5; dep = np.where((s > cap) | (dh > 0), np.where(dh > 0, np.minimum(dh, s), (s - cap) * .3), -np.minimum((cap - s) * .3, np.maximum(-dh, 0) * .9)) ; s -= dep; dep *= .42; F = np.zeros_like(h)
            for ox, oz, k in ((0, 0, (1 - f[:, 0]) * (1 - f[:, 1])), (1, 0, f[:, 0] * (1 - f[:, 1])), (0, 1, (1 - f[:, 0]) * f[:, 1]), (1, 1, f[:, 0] * f[:, 1])): np.add.at(F, (i[:, 1] + oz, i[:, 0] + ox), dep * k)
            h += np.clip(F, -.3, .3); sp = np.sqrt(np.maximum(sp * sp - dh * 3, .05)); sp = np.minimum(sp, 4); w *= .985; p = p2
        h = np.clip(lerp(h, gf(h, .8), .3), h0 - 16, h0 + 9)
    return h
he = erosion(h, 7, 46); rinne = gf(he - h, 1.2); h = lerp(h, he, .35 + .65 * ss(.05, .4, m + ss(215, 60, vd)))
kr = ss(24, 14, vd); h = np.where(vd < 30, lerp(h, 88, kr), h)
# Rand: Meer
ed = np.maximum(np.abs(X), np.abs(Z)) + fbm(90, 140, 4) * 70; h = lerp(h, -20, ss(690, 755, ed)); 
SEEN = [(-565, 500, 58), (505, 285, 36), (-290, -560, 40), (415, -190, 20)]; 
for a, b, r in SEEN: q = np.hypot(X - a, Z - b) + fbm(40, 160, 3) * 22; h = lerp(h, np.minimum(h, 2.2), ss(r + 40, r + 6, q)); h = lerp(h, -5.5, ss(r + 4, r * .35, q))
FL = [[(-565, 500), (-640, 560), (-700, 640), (-760, 700)], [(505, 285), (590, 270), (680, 300), (765, 300)], [(-290, -560), (-300, -650), (-330, -765)]]
for f in FL: q = np.min([seg(X + wx * .5 * ss(0, 60, np.hypot(X - f[0][0], Z - f[0][1])), Z, a, b) for a, b in zip(f, f[1:])], 0); h = lerp(h, np.minimum(h, 2 + q * .55), ss(75, 20, q)); h = lerp(h, -2.6, ss(9, 3, q))
# Wege
E, B, D, S = [z['v'] for z in ZONEN]
ROADS = [[E, (-300, 330), (-200, 215), (-90, 95), (0, 0)], [B, (320, 320), (205, 210), (95, 100), (0, 0)], [D, (-310, -315), (-205, -200), (-95, -92), (0, 0)], [S, (230, -250), (120, -130), (0, 0)], [E, (-230, 410), (-80, 425), (90, 400), (250, 420), B],
    [E, (-470, 430), (-505, 455)], [E, (-430, 290), (-470, 215)], [E, (-345, 460), (-250, 540)], [B, (470, 460), (560, 540)], [B, (455, 330), (470, 318)], [B, (330, 480), (230, 520)], [D, (-470, -450), (-560, -520)], [D, (-330, -470), (-255, -520)], [D, (-460, -300), (-525, -225)], [S, (310, -420), (300, -478)], [S, (390, -250), (450, -170)], [S, (230, -400), (170, -470)], [S, (400, -420), (455, -470), (505, -470)], [(-430, 290), (-560, 330), (-600, 300)], [B, (420, 520), (380, 580)]]
def kurve(p):
    p = np.array(p, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); o = []
    for i in range(1, len(q) - 2):
        n = int(np.hypot(*(q[i + 1] - q[i]))); t = np.linspace(0, 1, n, endpoint=False)[:, None]; o.append(.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t * t + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t ** 3))
    return np.vstack(o + [p[-1:]])
def sample(F, x, z):
    q = map_coordinates(F, [(np.atleast_1d(z) + HALF) / CELL, (np.atleast_1d(x) + HALF) / CELL], order=1, mode='nearest'); return q if np.ndim(x) else float(q[0])
wege = []; rh = np.full((N, N), np.nan); hs = gf(h, 5)
for r in ROADS:
    c = kurve(r); t = np.linspace(0, 1, len(c)); w = np.sin(t * math.pi) ** .5; c[:, 0] += sample(fbm(45, 170, 2), c[:, 0], c[:, 1]) * 9 * w; c[:, 1] += sample(fbm(45, 180, 2), c[:, 0], c[:, 1]) * 9 * w; wege.append(c); y = np.maximum(gf(sample(hs, c[:, 0], c[:, 1]), 14, mode='nearest'), 1.6); rh[((c[:, 1] + HALF) / CELL).round().astype(int), ((c[:, 0] + HALF) / CELL).round().astype(int)] = y
dr, ix = edt(np.isnan(rh), return_indices=True); dr = dr * CELL; near = gf(rh[ix[0], ix[1]], 2)
PLATZ = {}
def flach(x, z, r, rand=22, y=None, weich=.0):
    global h
    q = np.hypot(X - x, Z - z); y = float(h[(q < r)].mean()) if y is None else y; h = lerp(h, y + (h - y) * weich, ss(r + rand, r, q)); return y
for z in ZONEN: z['y'] = flach(*z['v'], z['r'], 40, max(3.5, float(sample(gf(h, 15), *z['v']))), .06)
hub = flach(0, 0, 34, 36, weich=.05)
h = lerp(h, near, ss(13, 3.2, dr) * (1 - np.max([ss(z['r'] + 10, z['r'] - 14, np.hypot(X - z['v'][0], Z - z['v'][1])) for z in ZONEN] + [ss(44, 26, np.hypot(X, Z))], 0)) * ss(150, 215, vd + 60))
weg = ss(3.1, 1.6, dr + noise(5, 200) * .7)
info = {}
for g in ('orte', 'dinge', 'baeume'):
    for k, v in json.load(open(f'{A}/{g}/info.json')).items(): info[k] = (g, v)
obj = []; koll = []; belegt = []; haus = []; pflaster = np.zeros((N, N))
def setz(n, x, z, rot=0., s=1., y=None, k=1, dy=0., flachen=0, art=None):
    """Objekt aufstellen; k: 0 frei, 1 Kasten, 2 Kreis"""
    g, v = info[n]; lo, hi = np.array(v['lo']) * s, np.array(v['hi']) * s; w, t = hi[0] - lo[0], hi[2] - lo[2]
    if flachen: flach(x, z, max(w, t) * .55, 7, y)
    obj.append([g + '/' + n, x, z, rot, s, dy, y, art]); c, q = math.cos(rot), math.sin(rot); mx, mz = (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2; cx, cz = x + mx * c + mz * q, z - mx * q + mz * c
    if k == 1: koll.append([round(cx, 2), round(cz, 2), round(w / 2 * .84, 2), round(t / 2 * .84, 2), round(rot, 3), round(hi[1], 1)])
    elif k == 2: koll.append([round(x, 2), round(z, 2), round(min(w, t) * .42, 2), 0, 0, round(hi[1], 1)])
    belegt.append((cx, cz, max(w, t) * .56)); return cx, cz, hi[2]
def frei(x, z, r): return all(math.hypot(x - a, z - b) > r + c for a, b, c in belegt)
def dorf(z, zentrum, namen, kern=17, wegab=4.2):
    vx, vz = zentrum; o = []
    for n in namen:
        g, v = info[n]; r = max(v['hi'][0] - v['lo'][0], v['hi'][2] - v['lo'][2]) * .56; best = None
        for t in range(700):
            a = R.random() * 6.283; q = kern + r + R.random() ** 1.3 * (z['r'] - kern + 6); x, y = vx + math.cos(a) * q, vz + math.sin(a) * q
            if not frei(x, y, r + 1.4): continue
            i, j = int((x + HALF) / CELL), int((y + HALF) / CELL); wd = dr[j, i]
            if wd < r * .8 + wegab: continue
            sc = q + abs(wd - r - 5) * .7
            if best is None or sc < best[0]: best = (sc, x, y, wd, ix[1][j, i] * CELL - HALF, ix[0][j, i] * CELL - HALF)
        if not best: print('kein Platz', n); continue
        _, x, y, wd, wx_, wz_ = best; tx, tz = (wx_, wz_) if wd < 18 and math.hypot(x - vx, y - vz) > kern + r + 5 else (vx, vz); rot = math.atan2(tx - x, tz - y); rot += (R.random() - .5) * .25; setz(n, x, y, rot, flachen=1); hz = v['hi'][2] + 1.0; o.append(dict(n=n, x=round(x, 2), z=round(y, 2), rot=round(rot, 3), tx=round(x + math.sin(rot) * hz, 2), tz=round(y + math.cos(rot) * hz, 2)))
    return o
def rund(n, x, z, rad, k, s=1., koll_=2, a0=0., zu=1):
    for i in range(k): a = a0 + i * 6.2832 / k; setz(n, x + math.cos(a) * rad, z + math.sin(a) * rad, math.atan2(-math.cos(a), -math.sin(a)) if zu else R.random() * 6.28, s, k=koll_)
def deko(z, namen, n, r0=10, r1=None):
    for i in range(n):
        for t in range(60):
            a = R.random() * 6.28; q = r0 + R.random() * ((r1 or z['r']) - r0); x, y = z['v'][0] + math.cos(a) * q, z['v'][1] + math.sin(a) * q; m_ = namen[R.integers(len(namen))]; v = info[m_][1]; r = max(v['hi'][0] - v['lo'][0], v['hi'][2] - v['lo'][2]) * .5
            if frei(x, y, r + .4) and sample(dr, x, y) > r + 2.6: setz(m_, x, y, R.random() * 6.28, k=2 if v['hi'][1] > .7 else 0); break
KRAM = ['barrel_a', 'crate_a', 'sack_1', 'food_sack', 'hay_small', 'hay_large', 'handcart_1', 'hay_cart', 'wood_pile', 'woodcord', 'bench_1', 'basket_celt_a', 'waterbin_a', 'produce_bin_a', 'wheel_laying', 'vase', 'stone_pile', 'plank_pile_big_01']
zE, zB, zD, zS = ZONEN
setz('well_1_a', *E, .4, k=2); zE['haus'] = dorf(zE, E, ['halle', 'taverne', 'schmiede', 'markt', 'ghaus_1', 'ghaus_5', 'ghaus_0', 'ghaus_9', 'ghaus_2', 'ghaus_6', 'ghaus_3', 'hof', 'lager', 'stall', 'turm', 'ghaus_7', 'ghaus_4', 'ghaus_8']); 
setz('well_1_b', *B, 0, k=2); zB['haus'] = dorf(zB, B, ['tempel', 'bhof', 'bschmiede', 'bmarkt', 'bhaus_0', 'bhaus_1', 'bhaus_5', 'bhaus_3', 'bhaus_9', 'bhaus_2', 'bhaus_6', 'blager', 'bturm', 'bhaus_7', 'bhaus_4'])
setz('statue_aphrodite_huge', *D, .3, .8, k=2); zD['haus'] = dorf(zD, D, ['chaus_0', 'destruct_gaul_civic_center', 'destruct_brit_cc', 'chaus_2', 'destruct_stone_4x4', 'destruct_celt_pieces', 'langhaus', 'chaus_1', 'destruct_stone_3x3', 'chaus_3', 'ruine_0', 'destruct_wood_3x3', 'chaus_4', 'destruct_stone_3x3'])
setz('obelisk', *S, .2, k=2); zS['haus'] = dorf(zS, S, ['bhalle', 'ischmiede', 'ihof', 'imarkt', 'ihaus_0', 'ihaus_2', 'ihaus_3', 'ihaus_6', 'ihaus_8', 'ihaus_1', 'ihaus_4', 'ilager', 'iturm', 'ihaus_5'])
deko(zE, KRAM, 46); deko(zB, KRAM + ['amphorae', 'produce_bins', 'vase'], 40); deko(zD, ['barrel_a_empty_01', 'handcart_1_broken', 'gravestone', 'gravestone', 'skeleton', 'skeleton_propped', 'crate_a', 'wheel_laying', 'stone_pile', 'column_doric_fallen_b', 'dead_bull_head'], 44); deko(zS, KRAM + ['anvil', 'block_granite'], 34)
# Orte in der Landschaft
POI = []
def poi(id, name, x, z, r, **k): y = flach(x, z, r, 24, max(2.5, float(sample(gf(h, 8), x, z)))); POI.append(dict(id=id, name=name, x=x, z=z, r=r, **k)); return x, z
HUBH = [('taverne', -22, 15), ('schmiede', 24, 17), ('stall', -20, -21), ('kaserne', 24, -20)]; h0 = []
for n, x, z in HUBH: rot = math.atan2(-x, -z); setz(n, x, z, rot, flachen=1); v = info[n][1]; q = v['hi'][2] + 1; h0.append(dict(n=n, x=x, z=z, rot=round(rot, 3), tx=round(x + math.sin(rot) * q, 2), tz=round(z + math.cos(rot) * q, 2)))
setz('kult', 0, 0, .2, 1.5, k=2); POI.append(dict(id='hub', name='Kreuzweg', x=0, z=0, r=34, haus=h0))
for a, b in ((9, -9), (-9, 8)): setz('wagon_four_wheel_empty', a * 1.3, b * .5, .8)
def lager_(x, z, n=3): setz('campfire', x, z, 0, .6, k=2); [setz(['tent_big', 'tent_arab'][i % 2], x + math.cos(a) * 9, z + math.sin(a) * 9, math.atan2(-math.cos(a), -math.sin(a)), .62) for i, a in enumerate(np.linspace(.4, 5.2, n))]; [setz(k, x + math.cos(a) * 5, z + math.sin(a) * 5, a, k=2) for k, a in (('crate_a', 1.2), ('barrel_a', 1.6), ('sword_rack', 4.4), ('table1_short', 3.9))]
x, z = poi('rolf', 'Räuberlager', -475, 205, 30, feind='gauner', n=6, boss='einauge'); lager_(x, z, 4); rund('palisade_rocks_long', x, z, 27, 15, koll_=1, a0=.75); setz('holzturm', x - 14, z - 12, .5)
x, z = poi('hoehle', 'Räuberhöhle', -612, 296, 10, dungeon='hoehle'); 
x, z = poi('kreis', 'Steinkreis der Alten', -245, 548, 26, geheim=1); setz('steinkreis', x, z, .3, k=0); rund('megalith_a', x, z, 15, 9)
poi('see', 'Spiegelsee', -512, 452, 9, angeln=1); setz('steg', -519, 462, -.95, k=0, y=0.4); setz('fboot', -535, 470, .6, k=0, y=0.)
x, z = poi('hof', 'Alter Brunnenhof', -250, 420, 20); setz('hof', x - 6, z + 9, 2.8, flachen=0); setz('gehege', x + 12, z + 4, 0, k=1); setz('hay_cart', x, z - 4, 1, k=2); setz('hay_large', x + 3, z - 8, 0, k=2)
x, z = poi('muehle', 'Werkhof', -330, 520, 18); setz('werkstatt', x, z, .4)
x, z = poi('gal', 'Galgenhügel', -150, 300, 12, feind='gauner', n=3); lager_(x, z, 1)
x, z = poi('mutter', 'Der Riesenbaum', 572, 552, 32, boss='rankenmutter'); setz('eiche2_1', x, z, 0, 3.2, k=0); koll.append([x, z, 3.2, 0, 0, 30]); rund('mohn_0', x, z, 14, 12, koll_=0); rund('lavendel_0', x, z, 20, 18, koll_=0)
x, z = poi('grab', 'Wurzelgrab', 385, 590, 10, dungeon='grab')
x, z = poi('wunder', 'Rat der Steine', 230, 530, 34, geheim=1); setz('wunder', x, z, 0, .9, k=0); koll += [[x + math.cos(a) * 15.5, z + math.sin(a) * 15.5, 1.4, 0, 0, 9] for a in np.linspace(0, 6.28, 14)[:-1]]
poi('teich', 'Rosenteich', 465, 312, 9, angeln=1); setz('steg', 473, 300, 2.2, k=0, y=.4)
x, z = poi('imker', 'Imkerei', 300, 340, 14); setz('bhaus_8', x, z, 2.3); rund('beere', x, z, 11, 7, .7, koll_=0)
x, z = poi('theater', 'Freilichtbühne', 330, 450, 18); setz('theater', x, z, 1.2)
x, z = poi('friedhof', 'Friedhof der Vergessenen', -545, -505, 32, boss='gloeckner'); setz('btempel', x - 14, z - 14, .8); [setz('gravestone', x + a * 4.2 + R.normal() * .5, z + b * 5 + R.normal() * .4, R.normal() * .2, .8 + R.random() * .5, k=2) for a in range(-3, 6) for b in range(-1, 5) if not (a < 0 and b < 1) and R.random() > .16]; rund('fence_stone_long', x, z, 31, 18, koll_=1, a0=.8)
x, z = poi('krypta', 'Krypta', -525, -222, 12, dungeon='krypta'); setz('mausoleum', x - 2, z - 24, 0, .75)
x, z = poi('moor', 'Totenmoor', -262, -512, 9, angeln=1); setz('shipwreck_hull', -276, -528, 1.1, k=1); setz('skeleton_propped', -268, -508, 2, k=0)
x, z = poi('hain', 'Galgenhain', -330, -270, 16, geist=1); rund('column_doric', x, z, 12, 8); setz('destruct_iber_pieces', x, z, 0, .7, k=0); setz('column_doric_fallen', x + 5, z + 6, 1, k=2)
x, z = poi('gehoeft', 'Niedergebranntes Gehöft', -470, -330, 20, geist=1); setz('destruct_wood_3x3', x, z + 7, 0, k=0); setz('ruine_1', x - 6, z - 9, .5, .7)
x, z = poi('gburg', 'Verlassene Feste', -255, -400, 26, feind='skelett', n=5, geist=1); setz('gburg', x, z, .8)
x, z = poi('koloss', 'Glutplateau', 508, -470, 26, boss='koloss'); rund('fels4', x, z, 25, 10, 1.6)
x, z = poi('mine', 'Aufgegebene Mine', 452, -165, 12, dungeon='mine'); setz('steinbruch', x + 13, z - 10, 2.2); setz('erz', x - 14, z + 8, 0, .6, k=2)
x, z = poi('bucht', 'Wrackbucht', 300, -485, 14); setz('shipwreck_sail_boat', x + 22, z - 24, .7, y=-.6); setz('shipwreck_ram_bow', x - 28, z - 20, 2.1, y=-.4); setz('boot', x + 3, z - 14, .2, k=1)
x, z = poi('blitz', 'Blitzaltar', 165, -478, 18, geheim=1); rund('obelisk_b', x, z, 11, 5); setz('statues_ptol', x, z, 0, 1.4, k=2)
x, z = poi('burg', 'Sturmfeste', 415, -262, 26, feind='brand', n=4); setz('burg', x, z, -.6)
x, z = poi('schnee', 'Der einsame Schneemann', -30, -210, 6, geheim=1); setz('snowman', x, z, 0, k=2)
for i in range(3): pass
for (a, b), c in (((-205, 215), 'E'), ((205, 210), 'B'), ((-200, -205), 'D'), ((165, -178), 'S')):
    q = math.atan2(-a, -b); [setz('mauerturm', a + math.cos(q) * s, b - math.sin(q) * s, q, .8, flachen=0) for s in (-14, 14)]
# Felder um die Bauerndörfer
felder = []
for zz, n in ((zE, 7), (zB, 5), (zS, 2)):
    k = 0
    for t in range(4000):
        a = R.random() * 6.28; q = zz['r'] + 16 + R.random() * 70; x, z = zz['v'][0] + math.cos(a) * q, zz['v'][1] + math.sin(a) * q
        if frei(x, z, 15) and sample(dr, x, z) > 17 and sample(m, x, z) < .02 and sample(h, x, z) > 3 and all(math.hypot(x - f[0], z - f[1]) > 30 for f in felder): felder.append((x, z, a)); flach(x, z, 14, 14, weich=.3); belegt.append((x, z, 14)); k += 1
        if k == n: break
acker = np.zeros((N, N))
for x, z, a in felder: c, s = math.cos(a), math.sin(a); u, v = (X - x) * c + (Z - z) * s, -(X - x) * s + (Z - z) * c; acker = np.maximum(acker, ss(12.5, 11, np.maximum(np.abs(u), np.abs(v) * 1.25)))
# Masken
gx = np.gradient(h, CELL, axis=1); gz = np.gradient(h, CELL, axis=0); nl = 1 / np.sqrt(1 + gx * gx + gz * gz); steil = 1 - nl
zE_, zN = ss(-60, 60, X + wx * .4), ss(60, -60, Z + wz * .4); wE, wB, wD, wS = (1 - zE_) * (1 - zN), zE_ * (1 - zN), (1 - zE_) * zN, zE_ * zN
for z in ZONEN: q = np.hypot(X - z['v'][0], Z - z['v'][1]) + fbm(12, 210, 3) * 7; pflaster = np.maximum(pflaster, ss(20, 15, q) * (1 if z['id'] != 'D' else .75)); weg = np.maximum(weg, ss(z['r'] * .75, z['r'] * .35, q + noise(9, 220) * 9) * .62)
q = np.hypot(X, Z) + fbm(12, 230, 3) * 8; pflaster = np.maximum(pflaster, ss(17, 12, q)); weg = np.maximum(weg, ss(38, 22, q) * .7)
for x, z, r in [(p['x'], p['z'], p['r']) for p in POI if p['id'] != 'hub']: weg = np.maximum(weg, ss(r * .9, r * .4, np.hypot(X - x, Z - z) + noise(7, 240) * 5) * .7)
LAVA = [[VUL, (520, -500), (478, -512), (452, -540), (415, -590), (400, -640)], [VUL, (600, -500), (620, -430), (668, -395)]]; lava = np.zeros((N, N))
for l in LAVA:
    c = kurve(l); f = np.ones((N, N)); f[((c[:, 1] + HALF) / CELL).round().astype(int), ((c[:, 0] + HALF) / CELL).round().astype(int)] = 0; q = edt(f) * CELL + noise(9, 250) * 2; lava = np.maximum(lava, ss(5.5, 3, q) * (vd > 18)); h -= 1.3 * ss(8, 3.5, q) * (vd > 24)
lava = np.maximum(lava, ss(19, 15, vd)); weg *= 1 - lava
wald = ss(-.12, .28, fbm(75, 260, 3) + .1 * wB - .05 * wS + .1 * wD) * ss(9, 17, dr); offen = np.ones((N, N))
for a, b, r in belegt: 
    i0, i1, j0, j1 = [int(np.clip(v, 0, N)) for v in ((a - r - 9 + HALF) / CELL, (a + r + 9 + HALF) / CELL, (b - r - 9 + HALF) / CELL, (b + r + 9 + HALF) / CELL)]; s = np.s_[j0:j1, i0:i1]; offen[s] = np.minimum(offen[s], ss(r - .5, r + 2, np.hypot(X[s] - a, Z[s] - b)))
for p in POI + [dict(x=z['v'][0], z=z['v'][1], r=z['r'] - 6) for z in ZONEN]: offen_ = ss(p['r'], p['r'] + 10, np.hypot(X - p['x'], Z - p['z'])); wald *= offen_
wald *= offen * (1 - acker)
def b8(a): return np.clip(a * 255, 0, 255).astype('u1')
nrm = np.stack([-gx * nl, nl, -gz * nl], -1); ao = np.clip(.5 + (h - gf(h, 7)) * .05, 0, 1)
h.astype('<f4').tofile(O + '/hoehe.bin'); np.dstack([b8(weg), b8(pflaster), b8(np.maximum(wald, acker * 0)), b8(lava)]).tofile(O + '/maske.bin'); np.dstack([b8(nrm[..., 0] * .5 + .5), b8(nrm[..., 2] * .5 + .5), b8(ao), b8(acker)]).tofile(O + '/normal.bin')
# Bewuchs
V = {}
def streu(gitter, jit=.9): n = int(1500 / gitter); a = (np.arange(n) + .5) * gitter - 750; x, z = np.meshgrid(a, a); x = x + (R.random(x.shape) - .5) * gitter * jit; z = z + (R.random(x.shape) - .5) * gitter * jit; return x.ravel(), z.ravel()
def pflanz(liste, x, z, s, sy=.0, sink=.1, neig=0.):
    y = sample(h, x, z) - sink * s; r = R.random(len(x)) * 6.2832; c, q = np.cos(r) * s, np.sin(r) * s; k = R.integers(len(liste), size=len(x)); o = np.zeros_like(x); sy_ = s * (1 + (R.random(len(x)) - .5) * sy); T = np.stack([c, o, q, x, o, sy_, o, y, -q, o, c, z], 1).astype('f4')
    for i, n in enumerate(liste): V.setdefault(n, []).append(T[k == i])
def wahl(liste, x, z, p, s0, s1, **k): w = R.random(len(x)) < p; x, z = x[w], z[w]; pflanz(liste, x, z, s0 + R.random(len(x)) * (s1 - s0), **k)
x, z = streu(5.2); f = lambda F: sample(F, x, z); hh, st, wd, nm = f(h), f(steil), f(wald), f(m); gut = (hh > 1.6) * (st < .22) * (f(offen) > .9) * (f(acker) < .1) * (f(lava) < .05) * (f(dr) > 5.5) * ss(118, 70, hh); hang = ss(.05, .3, nm); e, b, dd, s = f(wE), f(wB), f(wD), f(wS); P = gut * np.clip(wd * .42 + hang * .30 * (f(fbm(60, 300, 3)) > -.05), 0, 1)
hoch = ss(35, 70, hh); lz = R.random(len(x)); k = noise(38, 310); kk = f(k); r1 = R.random(len(x))
def T(ls, w, s0=.75, s1=1.25, **kw): wahl(ls, x, z, P * w, s0, s1, sink=.25, sy=.25, **kw)
T(['eiche2_0', 'eiche2_1', 'eiche2_2', 'birke_0', 'birke_1'], e * (1 - hoch) * (kk > -.2)); T(['birke_0', 'birke_2', 'eiche3_0', 'eiche3_1'], e * (1 - hoch) * (kk <= -.2)); T(['tanne_0', 'tanne_1', 'tanne_2', 'kiefer_0', 'kiefer_1'], (e + b * .8) * hoch, .8, 1.4)
T(['apfelbl_0', 'kirsche_0', 'eiche2_0'], b * (1 - hoch) * (kk > .1), .7, 1.15); T(['weide_0', 'birke_0', 'eiche3_2', 'herbst_0'], b * (1 - hoch) * (kk <= .1) * .85)
T(['toteiche_0', 'toteiche_1', 'toteiche_2', 'totulme_0', 'tot2_0', 'tot3_0', 'tot_0', 'tot_1'], dd * .8, .75, 1.4); T(['totkiefer_0', 'totzeder_0', 'tanne_1'], dd * hoch * .6, .8, 1.3); T(['totkiefer_0', 'toteiche_0', 'tot_0', 'kiefer_1', 'tot_2'], s * .5 * (vd[0, 0] > 0), .7, 1.2)
x, z = streu(7.); hh, st, wd = f(h), f(steil), f(wald); gut = (hh > 1.5) * (st < .25) * (f(offen) > .95) * (f(acker) < .1) * (f(lava) < .05) * (f(dr) > 4) * (hh < 90); e, b, dd, s = f(wE), f(wB), f(wD), f(wS); bl = f(noise(30, 320)); bf = ss(-.35, .1, f(fbm(55, 330, 3)))
wahl(['busch', 'busch2', 'beere', 'farn', 'farn'], x, z, gut * e * (.05 + .22 * wd), .35, .7); wahl(['farn', 'busch', 'beere'], x, z, gut * b * (.04 + .2 * wd), .35, .7); wahl(['trocken', 'busch3'], x, z, gut * (dd * .14 + s * .1), .35, .7)
wahl(['fels', 'fels2', 'fels3', 'fels5', 'fels6'], x, z, (st < .5) * (hh > -1) * (f(offen) > .95) * (f(dr) > 4) * (.02 + .10 * ss(.05, .25, st) + .05 * s), .6, 1.7, sink=.35)
x, z = streu(3.1); hh, st, wd = f(h), f(steil), f(wald); gut = (hh > 1.2) * (st < .2) * (f(offen) > .9) * (f(acker) < .1) * (f(lava) < .02) * (f(weg) < .25) * (f(pflaster) < .2) * (hh < 80); b, e = f(wB), f(wE); bf = ss(-.3, .15, f(fbm(55, 330, 3))); fa = f(noise(26, 340))
wahl(['mohn_0'], x, z, gut * b * bf * (fa > .18) * .75, .3, .5, sink=.05); wahl(['lavendel_0'], x, z, gut * b * bf * (fa < -.18) * .75, .3, .5, sink=.05); wahl(['gras3', 'mohn_0', 'lavendel_0'], x, z, gut * b * bf * (np.abs(fa) <= .18) * .7, .3, .5, sink=.05); wahl(['gras3', 'mohn_0'], x, z, gut * e * .045, .3, .45, sink=.05)
x, z = streu(1.75); hh, st, wd = f(h), f(steil), f(wald); gut = (hh > 1.1) * (st < .2) * (f(offen) > .85) * (f(acker) < .1) * (f(lava) < .02) * (1 - ss(.15, .5, f(weg))) * (f(pflaster) < .2) * (hh < 80); e, b, dd, s = f(wE), f(wB), f(wD), f(wS); kl = .35 + .65 * ss(-.4, .2, f(noise(11, 350)))
wahl(['gras', 'gras', 'gras7', 'gras6'], x, z, gut * e * kl, .28, .55, sink=.03); wahl(['gras', 'gras6', 'gras7', 'gras8'], x, z, gut * b * kl * .8, .28, .5, sink=.03); wahl(['gras4', 'gras5', 'gras4'], x, z, gut * dd * kl * .75, .28, .5, sink=.03); wahl(['gras4', 'gras6'], x, z, gut * s * kl * .5, .25, .45, sink=.03)
wahl(['schilf', 'schilf2'], x, z, (hh > -.7) * (hh < .9) * (st < .1) * .28 * (f(ed) < 660), .4, .7, sink=.1); wahl(['seerose'], x, z, (hh > -3.2) * (hh < -1) * .03 * (f(ed) < 640) * (e + b > .5), .7, 1.2, sink=0)
for n in ('seerose',): V[n] = [np.concatenate([a[:, :7], np.full((len(a), 1), .04, 'f4'), a[:, 8:]], 1) for a in V[n]]
x, z = streu(1.25, .3); wahl(['weizen'], x, z, (f(acker) > .8) * (f(noise(80, 360)) > -.4) * .9, .42, .55, sink=.03)
BAUM = {n for n in V if info[n][0] == 'baeume' and info[n][1]['hi'][1] > 6 or n in ('tot_2',)}; idx = {'baum': {}, 'klein': {}}; buf = bytearray(); C = 64.; stamm = []
for n, a in V.items():
    a = np.vstack(a); c = np.clip(((a[:, 11] + HALF) // C), 0, 23) * 24 + np.clip((a[:, 3] + HALF) // C, 0, 23); o = np.argsort(c, kind='stable'); a = a[o]; c = c[o].astype(int); u, i0, cnt = np.unique(c, return_index=True, return_counts=True); idx['baum' if n in BAUM else 'klein'][n] = dict(off=len(buf), n=len(a), z=[[int(p), int(q), int(r)] for p, q, r in zip(u, i0, cnt)]); buf += a.astype('<f4').tobytes()
    if n in BAUM: sc = a[:, 5]; w = .45 if n not in ('eiche2_0', 'eiche2_1', 'eiche2_2', 'toteiche_0', 'toteiche_1', 'toteiche_2', 'herbst_0') else .7; stamm.append(np.stack([a[:, 3], a[:, 11], sc * w], 1))
    elif n in ('fels3', 'fels', 'fels5', 'fels6'): stamm.append(np.stack([a[:, 3], a[:, 11], a[:, 5] * {'fels3': 2.9, 'fels': 1., 'fels5': 1., 'fels6': 1.25}[n]], 1))
open(O + '/bewuchs.bin', 'wb').write(buf); np.vstack(stamm).astype('<f4').tofile(O + '/stamm.bin')
for o in obj: o[6] = round((float(sample(h, o[1], o[2])) if o[6] is None else o[6]) + o[5], 2)
json.dump(dict(zonen=[{**z, 'y': round(z['y'], 2)} for z in ZONEN], poi=[{**p, 'y': round(float(sample(h, p['x'], p['z'])), 2)} for p in POI], obj=[[o[0], round(o[1], 2), o[6], round(o[2], 2), round(o[3], 3), o[4]] for o in obj], koll=koll, felder=[[round(q, 2) for q in f_] for f_ in felder], wege=[np.round(c[::6], 1).tolist() for c in wege], bewuchs=idx, vulkan=VUL, seen=SEEN), open(O + '/welt.json', 'w'), separators=(',', ':'))
print('Höhe', h.min().round(1), h.max().round(1), 'Objekte', len(obj), 'Bewuchs', len(buf) // 48, {n: v['n'] for n, v in idx['baum'].items()}, 'stämme', sum(map(len, stamm)))
if len(sys.argv) > 2:
    from PIL import Image
    L = np.clip(.35 + .65 * (nrm @ np.array([-.5, .7, -.5])), 0, 1)[..., None]; col = np.zeros((N, N, 3)) + (wE[..., None] * [.4, .6, .25] + wB[..., None] * [.6, .5, .5] + wD[..., None] * [.35, .35, .32] + wS[..., None] * [.45, .4, .35]); col = lerp(col, np.array([.5, .48, .45]), ss(.12, .3, steil)[..., None]); col = lerp(col, col * .5, wald[..., None] * .7); col = lerp(col, np.array([.8, .65, .45]), weg[..., None]); col = lerp(col, np.array([.9, .8, .3]), acker[..., None]); col = np.where((h < 0)[..., None], [.1, .3, .5], col * L * 1.3); col = lerp(col, np.array([1, .3, 0]), lava[..., None])
    for k in koll: i, j = int((k[0] + HALF) / CELL), int((k[1] + HALF) / CELL); r = max(1, int(k[2] / CELL)); col[max(0, j - r):j + r, max(0, i - r):i + r] = [.7, 0, 0]
    Image.fromarray(b8(col)).save(sys.argv[2])
