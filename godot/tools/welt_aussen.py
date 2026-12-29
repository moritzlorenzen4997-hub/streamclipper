"""Dritter Ring: vergrößert die fertige Welt von 2304 m auf 3072 m.
Aufruf (in godot/): python3 tools/welt_aussen.py <Ordner der alten Welt> [Zwischenspeicher]   ->  assets/welt/*
Der alte Ordner ist assets/welt aus dem Stand ef6f068 (tools/welt.py + tools/fussabdruck.py). Alles darin behält Platz,
Reihenfolge und Kennung; außen kommen Nebelrohr, Terrassen, Schlünde, Basaltküste und Gletscher dazu.
Werkzeuge (Rauschen, Aufstellen, Wegsuche, Bühnen) stammen aus welt.py und welt_kern.py und werden dort herausgelesen."""
import sys, json, os, math, ast, tempfile
import numpy as np
from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt, map_coordinates
from scipy.spatial import cKDTree; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import dijkstra
HIER = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HIER)
A = 'assets'; O = A + '/welt'; ALT = sys.argv[1]; ZW = sys.argv[2] if len(sys.argv) > 2 else tempfile.mkdtemp(); os.makedirs(ZW, exist_ok=True)
N = 2049; CELL = 1.5; HALF = 1536.; NK = 1537; HK = 1152.; IK = (N - NK) // 2; KERN = np.s_[IK:IK + NK, IK:IK + NK]; FROST = -768.
ZELLE = 64.; NZ = int(2 * HALF / ZELLE); RAND = 1469., 1524.
ax = np.arange(N) * CELL - HALF; X, Z = np.meshgrid(ax, ax); MAXI = np.maximum(np.abs(X), np.abs(Z))
info = {}
for g in ('orte', 'dinge', 'baeume'):
    for k, v in json.load(open(f'{A}/{g}/info.json')).items(): info[k] = (g, v)
def hole(datei, namen, tausch=()):
    """Funktionen und Tabellen aus den älteren Generatoren übernehmen; sie rechnen dann mit den Maßen von hier"""
    s = open(f'{HIER}/{datei}').read()
    for a, b in tausch: assert a in s, a; s = s.replace(a, b)
    fehlt = set(namen)
    for k in ast.parse(s).body:
        n = {k.name} if isinstance(k, ast.FunctionDef) else {t.id for t in k.targets if isinstance(t, ast.Name)} if isinstance(k, ast.Assign) else set()
        if n & fehlt: exec(compile(ast.Module([k], []), datei, 'exec'), globals()); fehlt -= n
    assert not fehlt, fehlt
hole('welt.py', ['ss', 'lerp', 'noise', 'fbm', 'seg', 'sample', 'zug', 'kurve', 'flach', 'setz', 'frei', 'tuer', 'groesse', 'bebauen', 'kram', 'wegpunkte', 'bauplatz', 'poi', 'H_', 'KRW', 'STATUE', 'BAUMART', 'BLN', 'PASSN', 'karten_graph', 'pfad_zu', 'netz_abstand'], [('> 1062', '> 1438')])
netzd_punkt = lambda c: map_coordinates(netzd, [(c[:, 1] + HALF) / G, (c[:, 0] + HALF) / G], order=1, mode='nearest')
hole('welt_kern.py', ['OBJ']); K = {'OBJ': OBJ}; hole('welt.py', ['ring', 'buehne', 'fleck', 'pflanz', 'wahl']); rein = lambda a, sonst=0.: (lambda o: (o.__setitem__(KERN, a), o)[1])(np.full((N, N), sonst, float))
# ── Alte Welt ──
w0 = json.load(open(ALT + '/welt.json')); H0 = np.fromfile(ALT + '/hoehe.bin', '<f4').reshape(NK, NK).astype(float); M0 = np.fromfile(ALT + '/maske.bin', 'u1').reshape(NK, NK, 4) / 255.; N0 = np.fromfile(ALT + '/normal.bin', 'u1').reshape(NK, NK, 4) / 255.
gebiet = lambda x, z: 'F' if z < FROST else 'EBDS'[(x > 0) + 2 * (z < 0)]
ed = MAXI + fbm(90, 140, 4) * 45; seew = ss(1085., 1140., ed)         # so fiel die alte Küste ab
edn = np.maximum((np.abs(X / 1536) ** 7 + np.abs(Z / 1536) ** 7) ** (1 / 7) * 1536 + fbm(230, 143, 3) * 95 + fbm(70, 146, 4) * 30, MAXI - 25); edn = lerp(MAXI, edn, ss(1300, 1420, np.maximum(MAXI, edn)))      # neue Küste: runde Ecken, Buchten, Landzungen
altw = [np.array(c, float) for c in w0['wege']]; altp = [np.array(c, float) for c in w0['pfade'] if len(c) > 1]; STR = np.array(w0['strasse'], float); flaeche = np.c_[X.ravel(), Z.ravel()]
abst = lambda ls, weit=np.inf: cKDTree(wegpunkte(ls)).query(flaeche, distance_upper_bound=weit)[0].reshape(N, N)
if not os.path.exists(ZW + '/ab.npy'): np.save(ZW + '/ab.npy', np.stack([abst(altw), abst(altp), abst([STR])]).astype('f4'))
dr0, dp0, ds = np.load(ZW + '/ab.npy').astype(float)
# ── Gelände: Täler und Pässe des Außenrings ──
BLA = [(-1300, 180, 105), (-1300, 430, 130), (-1290, 690, 125), (-1280, 930, 120), (-1290, 1220, 135), (-1040, 1310, 110), (-790, 1310, 115), (-540, 1300, 125), (-290, 1300, 115), (-50, 1310, 110),
    (190, 1310, 115), (430, 1310, 125), (690, 1310, 125), (950, 1300, 115), (1270, 1260, 145), (1300, 960, 130), (1300, 710, 125), (1290, 450, 125), (1300, 200, 110),
    (1300, -70, 115), (1300, -320, 125), (1300, -560, 125), (1290, -800, 110), (-1300, -80, 115), (-1300, -330, 125), (-1300, -590, 125), (-1290, -840, 110),
    (-1270, -1240, 140), (-960, -1290, 125), (-700, -1300, 115), (-430, -1300, 130), (-170, -1300, 115), (90, -1300, 115), (340, -1300, 135), (620, -1300, 120), (900, -1290, 130), (1240, -1240, 140), (1290, -1020, 105)]
LINIEN = [[(a, b) for a, b, _ in BLA[:10]] + [(a, b) for a, b, _ in BLA[10:19]], [(1300, 200), (1300, -70), (1300, -320), (1300, -560), (1290, -800), (1290, -1020), (1240, -1240), (900, -1290), (620, -1300), (340, -1300), (90, -1300), (-170, -1300), (-430, -1300), (-700, -1300), (-960, -1290), (-1270, -1240), (-1290, -840), (-1300, -590), (-1300, -330), (-1300, -80), (-1300, 180)]]
TORE = [[(-930, 420), (-1080, 440), (-1300, 430)], [(-900, 830), (-1090, 860), (-1280, 930)], [(-380, 930), (-440, 1100), (-540, 1300)], [(130, 925), (170, 1100), (190, 1310)], [(380, 930), (430, 1110), (430, 1310)], [(920, 560), (1100, 640), (1300, 710)], [(930, 300), (1100, 270), (1300, 200)], [(890, 830), (1080, 1040), (1270, 1260)],
    [(935, -130), (1110, -110), (1300, -70)], [(935, -470), (1110, -500), (1300, -560)], [(-930, -130), (-1110, -100), (-1300, -80)], [(-935, -390), (-1110, -360), (-1300, -330)], [(-930, -770), (-1100, -800), (-1290, -840)], [(-450, -930), (-470, -1110), (-430, -1300)], [(90, -930), (60, -1110), (90, -1300)], [(600, -950), (640, -1120), (620, -1300)], [(-930, -920), (-1010, -1100), (-960, -1290)]]
PASSA = sum([zug(l, 25) for l in LINIEN] + [zug(l, 23) for l in TORE], [])
if not os.path.exists(ZW + '/land.npy'):
    R = np.random.default_rng(303); wx = fbm(150, 11, 4) * 60; wz = fbm(150, 31, 4) * 60; px, pz = X + wx, Z + wz; warm = ss(-745, -850, Z + wz * .3)
    d = np.full((N, N), 9e9); u, v, u5, v5 = X + wx * .6, Z + wz * .6, X + wx * .5, Z + wz * .5      # einzeln, nicht gestapelt: sonst braucht das über 10 GB
    for a, b, r in BLN + [(a, b, r * .74) for a, b, r in BLA]: np.minimum(d, np.hypot(u - a, v - b) - r, out=d)
    for a, b, w in PASSN + PASSA: np.minimum(d, seg(u5, v5, a, b) - w, out=d)
    del u, v, u5, v5
    m = ss(-6, 150 - 55 * ss(1080, 1200, MAXI), d)
    ridg = lambda sc, sd, o=6: sum((1 - np.abs(noise(sc / 2 ** k, sd + k))) ** 2 * .5 ** k for k in range(o)) / 1.97
    E_, S_ = ss(-60, 60, X), ss(60, -60, Z) * (1 - warm); aus = ss(1090, 1210, MAXI); ze, zb, zd, zs = [q * aus for q in ((1 - E_) * (1 - S_) * (1 - warm), E_ * (1 - S_) * (1 - warm), (1 - E_) * S_, E_ * S_)]; zf = warm * aus
    boden = 9 + fbm(230, 50, 3) * 7 + fbm(60, 60, 4) * 2.6; berg = 26 + 150 * ridg(330, 70) ** 1.6 + 26 * fbm(90, 90, 4)
    # Nebelrohr: flach und nass. Terrassen: weiche Stufen. Schlünde: geschichtete Tafeln. Basaltküste: harte Stufen. Gletscher: hoch und glatt
    rohr = ze * ss(800, 660, Z) * ss(-1080, -1180, X); boden = lerp(boden, 1.5 + fbm(38, 501, 4) * 4.4, rohr); boden += ze * (1 - rohr) * 7 + zb * (12 + 11 * fbm(170, 502, 2)) + zd * 5 + zs * 6 + zf * (10 + 12 * fbm(190, 503, 2))
    q = (boden + 6 * fbm(120, 505, 3)) / 3.8; stufig = (np.floor(q) + ss(.7, 1., q - np.floor(q))) * 3.8 - 6 * fbm(120, 505, 3); boden = lerp(boden, stufig, zb * ss(.05, .3, fbm(160, 507, 2) + .25) * .9)
    h = boden + np.maximum(0, berg) * m * (.35 + .65 * ss(20, 170, d)) * (1 - .25 * ze) + 13 * warm
    q = h / 15 + fbm(110, 511, 3) * .5; tafel = (np.floor(q) + ss(.55, .95, q - np.floor(q)) - fbm(110, 511, 3) * .5) * 15; h = lerp(h, tafel, zd * ss(.12, .5, m) * .85)
    q = h / 9; h = lerp(h, (np.floor(q) + ss(.7, .95, q - np.floor(q))) * 9, zs * ss(.1, .4, m) * .8)
    # Schlünde und Basaltplatten halten Abstand zu Talmitten und Pässen
    abseits = ss(-52, -24, d); q = np.abs(noise(190, 521) + .35 * noise(70, 522)); h = np.where(h > 3, np.maximum(h - 26 * ss(.13, .045, q) * zd * abseits, 3), h); h += zs * abseits * 13 * ss(.02, .1, fbm(95, 531, 4)) + zs * abseits * 9 * ss(.2, .27, fbm(95, 531, 4))
    he = h.copy(); h0 = h.copy(); q = 230000     # Tropfen-Erosion, nur draußen
    for run in range(7):
        p = R.random((q * 2, 2)) * (N - 3) + 1; p = p[np.abs(p * CELL - HALF).max(1) > 1010][:q]; n_ = len(p); v = np.zeros((n_, 2)); w = np.ones(n_); s = np.zeros(n_); sp = np.ones(n_)
        for t in range(46):
            i = p.astype(int); f = p - i; ix, iz = i[:, 0], i[:, 1]; fx, fz = f[:, 0], f[:, 1]; a, b, c, e = he[iz, ix], he[iz, ix + 1], he[iz + 1, ix], he[iz + 1, ix + 1]; H_0 = (a * (1 - fx) + b * fx) * (1 - fz) + (c * (1 - fx) + e * fx) * fz
            g = np.stack([(b - a) * (1 - fz) + (e - c) * fz, (c - a) * (1 - fx) + (e - b) * fx], 1); v = v * .1 - g * .9; v /= (np.linalg.norm(v, axis=1) + 1e-6)[:, None]; p2 = np.clip(p + v, 1, N - 3); i2 = p2.astype(int); dh = he[i2[:, 1], i2[:, 0]] - H_0
            cap = np.maximum(-dh, .01) * sp * w * 5; dep = np.where((s > cap) | (dh > 0), np.where(dh > 0, np.minimum(dh, s), (s - cap) * .3), -np.minimum((cap - s) * .3, np.maximum(-dh, 0) * .9)); s -= dep; dep *= .42
            he += np.clip(sum(np.bincount((iz + oz) * N + ix + ox, dep * k, N * N) for ox, oz, k in ((0, 0, (1 - fx) * (1 - fz)), (1, 0, fx * (1 - fz)), (0, 1, (1 - fx) * fz), (1, 1, fx * fz))).reshape(N, N), -.3, .3); sp = np.minimum(np.sqrt(np.maximum(sp * sp - dh * 3, .05)), 4); w *= .985; p = p2
        he = np.clip(lerp(he, gf(he, .8), .3), h0 - 16, h0 + 9)
    h = lerp(h, he, .35 + .65 * ss(.05, .4, m)); np.save(ZW + '/land.npy', np.stack([h, m, rohr]).astype('f4'))
h, m, rohr = np.load(ZW + '/land.npy').astype(float); wx = fbm(150, 11, 4) * 60; R = np.random.default_rng(404)
# Seen und Flüsse des Rings; die beiden alten Ströme laufen weiter bis zur neuen Küste
SEEN = [(-1390, 480, 46), (1385, 1000, 62), (1210, 960, 26), (-1385, -230, 30), (640, 1395, 34)]
for a, b, r in SEEN: q = np.hypot(X - a, Z - b) + fbm(40, 160, 3) * 18; h = lerp(h, np.minimum(h, 2.2), ss(r + 110, r + 5, q)); h = lerp(h, -4, ss(r + 4, r * .35, q))
FL = [[(-1010, 990), (-1130, 1090), (-1190, 1110), (-1400, 1090), (-1550, 1130)], [(1040, 370), (1170, 345), (1300, 330), (1420, 350), (1550, 330)], [(-1170, -470), (-1290, -460), (-1420, -480), (-1550, -460)], [(1130, -690), (1260, -680), (1400, -690), (1550, -680)], [(-250, -1230), (-290, -1340), (-270, -1440), (-290, -1550)], [(300, 1230), (310, 1340), (290, 1440), (310, 1550)]]
aussen_ = ss(1085, 1120, ed)
for f in FL: q = np.min([seg(X + wx * .5, Z + wx * .3, a, b) for a, b in zip(f, f[1:])], 0); h = lerp(h, np.minimum(h, 2 + q * .55), ss(75, 20, q)); h = lerp(h, -2.6, ss(9, 3, q))
# Gletscherfelder: ebenes, begehbares Eis
eis = rein(np.where(Z[KERN] < FROST - 10, N0[..., 3], 0)); EISF = [(-560, -1375, 60), (760, -1370, 66), (-1110, -1330, 48)]
for a, b, r in EISF:
    q = np.hypot(X - a, (Z - b) * 1.35) + fbm(50, 165, 3) * 26; y = float(sample(gf(h, 16), a, b)) - 2; h = lerp(h, np.minimum(h, y + 2 + np.maximum(0, q - r) * .14), ss(r + 55, r + 8, q)); h = lerp(h, y, ss(r + 6, r - 6, q)); eis = np.maximum(eis, ss(r + .5, r - 3, q))
h = lerp(h, -20, ss(*RAND, edn))
# Alte Welt einsetzen: wo sie schon ins Meer abfiel, wird das zurückgenommen, um alte Orte und Wege bleibt sie
neu = rein(ss(1040, 1084, ed[KERN]), 1.); schutz = np.zeros((N, N)); hv = rein(np.where(seew[KERN] < .9, (H0 + 20 * seew[KERN]) / np.maximum(1 - seew[KERN], .1), h[KERN]))
for p in [(p['x'], p['z'], p['r']) for p in w0['poi']] + [(z['v'][0], z['v'][1], z['r']) for z in w0['zonen']]:
    if max(abs(p[0]), abs(p[1])) > 940: schutz = np.maximum(schutz, ss(p[2] + 30, p[2] + 8, np.hypot(X - p[0], Z - p[1])))
schutz = np.maximum(schutz, ss(20, 9, np.minimum(dr0, dp0))) * rein(np.ones((NK, NK))) * ss(.9, .5, seew)
for f in FL[:2]: schutz *= ss(8, 30, np.min([seg(X + wx * .5, Z + wx * .3, a, b) for a, b in zip(f[1:], f[2:])], 0))
neu = np.maximum(gf(neu * (1 - schutz), 3), ss(1118, 1150, MAXI)); neu[ss(1040, 1084, ed) + (MAXI > 1118) <= 0] = 0; h = np.where(neu > 0, lerp(hv, h, neu), hv); hk = h.copy()
altda = (neu < .06) & (seew < .005) & (MAXI < HK)
# ── Aufstellen ──
obj = []; n_obj = len(w0['obj']); koll = []; tritte = []; felder = []; KREUZ = []; belegt = []; POI = []; WEILER = []; zF = None; lava = rein(M0[..., 3]); lavad = np.full((N, N), 500.)
for i, o in enumerate(w0['obj']): n = o[0].split('/')[1]; belegt.append((o[1], o[3], max(1.2, groesse(n) * o[5] * .56))) if max(abs(o[1]), abs(o[3])) > 700 else 0
belegt_alt = len(belegt); plaetze = [(p['x'], p['z'], p['r']) for p in w0['poi']] + [(z['v'][0], z['v'][1], z['r']) for z in w0['zonen'] + w0['weiler']]
exec(compile(open(HIER + '/welt_staedte.py').read(), 'welt_staedte.py', 'exec')); staedte_gelaende()
STRASSEN = STADTWEGE + [[(-925, 590), (-1010, 480), (-1080, 440), (-1180, 455), (-1270, 560), (-1290, 780)], [(-360, 960), (-420, 1070), (-440, 1130), (-500, 1230), (-560, 1290)], [(925, 590), (1010, 600), (1100, 640), (1190, 670), (1290, 560), (1290, 460)], [(365, 960), (400, 1040), (430, 1110), (430, 1200), (400, 1300)],
    [(-960, -385), (-1040, -375), (-1110, -360), (-1220, -300), (-1290, -160), (-1300, -90)], [(960, -345), (1010, -430), (1110, -500), (1220, -430), (1290, -300), (1300, -190)], [(-450, -975), (-465, -1040), (-470, -1110), (-455, -1200), (-420, -1290)], [(600, -1015), (620, -1060), (640, -1120), (720, -1230), (900, -1290)]]
wege = []; rh = np.full((N, N), np.nan); w1, w2 = fbm(45, 170, 2), fbm(45, 180, 2); hs = gf(h, 5)
for r in STRASSEN:
    c = kurve(r); c = c + np.c_[sample(w1, c[:, 0], c[:, 1]), sample(w2, c[:, 0], c[:, 1])] * 8 * (np.sin(np.linspace(0, 1, len(c)) * math.pi) ** .5)[:, None]; wege.append(c); y = np.maximum(gf(sample(hs, c[:, 0], c[:, 1]), 18, mode='nearest'), 1.7); rh[((c[:, 1] + HALF) / CELL).round().astype(int), ((c[:, 0] + HALF) / CELL).round().astype(int)] = y
dn, ix = edt(np.isnan(rh), return_indices=True); dn *= CELL; near = gf(rh[ix[0], ix[1]], 2); h = lerp(h, near, ss(16, 3.6, dn) * ss(4, 12, np.minimum(dr0, dp0))); dr = np.minimum(dr0, dn)
WT = cKDTree(np.vstack([wegpunkte(altw), wegpunkte(wege)])); wegd = lambda x, z: (lambda q: (q[0], tuple(WT.data[q[1]])))(WT.query((x, z))); PK = cKDTree(np.vstack([wegpunkte(altp), WT.data]))
WN = [dict(id='wE5', tal='E', name='Rohrdommel', wunsch=(-1290, 790), r=28, h=['ghaus_3', 'chaus_1', 'ghaus_8', 'langhaus', 'ghaus_10']), dict(id='wE6', tal='E', name='Bärenklamm', wunsch=(-560, 1305), r=28, h=['langhaus', 'ghaus_5', 'ghaus_9', 'hof', 'ghaus_1']),
    dict(id='wB5', tal='B', name='Stufenau', wunsch=(400, 1315), r=29, h=['bhaus_4', 'bhaus_7', 'bhof', 'bhaus_9', 'bhaus_2']), dict(id='wB6', tal='B', name='Seerosenruh', wunsch=(1290, 440), r=28, h=['bhaus_1', 'bhaus_6', 'taverne', 'bhaus_3', 'bhaus_5']),
    dict(id='wD4', tal='D', name='Schlundrand', wunsch=(-1300, -75), r=28, h=['chaus_1', 'chaus_3', 'langhaus', 'destruct_wood_3x3', 'chaus_0']), dict(id='wS4', tal='S', name='Klippenhalt', wunsch=(1300, -165), r=28, h=['ihaus_1', 'ihaus_4', 'ihaus_7', 'ihof', 'ihaus_6']),
    dict(id='wF3', tal='F', name='Firnheim', wunsch=(-410, -1310), r=28, h=['langhaus', 'ghaus_7', 'bhaus_0', 'langhaus', 'ghaus_2']), dict(id='wF4', tal='F', name='Nordschein', wunsch=(915, -1295), r=28, h=['ghaus_6', 'langhaus', 'bhaus_3', 'taverne', 'ghaus_4'])]
for w in WN: x, z = bauplatz(*w['wunsch'], w['r'] + 3); w['v'] = (x, z); w['y'] = flach(x, z, w['r'], 30, max(3.0, float(sample(gf(h, 10), x, z))), .10); w['dorf'] = w['name']
DUNGEON = [('suhle', 'Die Suhle', -1300, 330), ('baerenhoehle', 'Die Bärenhöhle', -130, 1330), ('pilz', 'Die Pilzgrotte', 700, 1300), ('bad', 'Das Versunkene Bad', 1300, 830), ('bibliothek', 'Die Verbotene Bibliothek', -1290, -330), ('verlies', 'Das Verlies', -1275, -215), ('kristall', 'Die Kristallhöhle', 1370, -400), ('kathedrale', 'Die Eiskathedrale', 330, -1330)]
for id_, na, x, z in DUNGEON: x, z = bauplatz(x, z, 13); poi(id_, na, x, z, 10, dungeon=id_)
# Kennung, Name, Wunschort, Radius, Bauart, Mini-Aufgabe?, Zusätze
ORTE = [('ae_steg', 'Steg im Nebelrohr', -1310, 520, 9, 'angelsteg', 1), ('ae_haus', 'Haus auf Stelzen', -1220, 520, 10, 'moorhaus', 0), ('ae_raub', 'Lager der Moorräuber', -1290, 150, 13, 'lager', 0, 'gauner', 4), ('ae_ritter', 'Der versunkene Ritter', -1370, 240, 8, 'statue', 1), ('ae_blick', 'Moorkanzel', -1395, 860, 9, 'aussicht', 1), ('ae_koehler', 'Der kalte Meiler', -1160, 940, 11, 'koehler', 0), ('ae_wagen', 'Karren im Schlamm', -1200, 650, 7, 'wagen', 0), ('ae_wolf', 'Der Wolfsacker', -960, 1230, 13, 'jaeger', 0, 'wolf', 4), ('ae_biene', 'Der Bärenköder', -800, 1300, 8, 'bienenstock', 1), ('ae_grab', 'Grab des Bärenjägers', -680, 1340, 8, 'grab', 1), ('ae_huette', 'Hütte mit Kratzspuren', -330, 1290, 11, 'huette', 0, 'baer', 2), ('ae_kreis', 'Die Krötensteine', -1060, 1300, 11, 'steinkreis', 1),
    ('ab_tor', 'Das Tor der Fragen', 200, 1290, 9, 'raetseltor', 1), ('ab_schuss', 'Schießstand der Winzer', 540, 1330, 15, 'schiessbahn', 1), ('ab_kapelle', 'Kapelle der Bienen', 860, 1300, 13, 'kapelle', 0), ('ab_ranke', 'Der zugewachsene Hof', 980, 1290, 16, 'ranken', 0, 'ranke', 4), ('ab_steg', 'Steg am Seerosensee', 1290, 1000, 9, 'angelsteg', 1), ('ab_floss', 'Floß der Seerosenkönigin', 1300, 1080, 9, 'floss', 1), ('ab_hexe', 'Hexe im Ruhestand', 1090, 1190, 10, 'hexe', 0), ('ab_brunnen', 'Der ehrliche Brunnen', 1330, 690, 8, 'brunnen', 1), ('ab_ring', 'Der doppelte Hexenring', 600, 1240, 9, 'pilzring', 0), ('ab_raub', 'Lager der Honigdiebe', 1240, 560, 13, 'lager', 0, 'gauner', 4), ('ab_blick', 'Terrassenkanzel', 1395, 1110, 9, 'aussicht', 1), ('ab_pfahl', 'Der Traubenpfahl', 1290, 250, 8, 'pfahl', 1),
    ('ad_altar', 'Altar am Schlund', -1370, -300, 9, 'altar', 1), ('ad_feld', 'Schlacht der Namenlosen', -1150, -590, 18, 'schlacht', 0, 'skelett', 5), ('ad_galgen', 'Der letzte Galgen', -1210, -190, 8, 'galgen', 0), ('ad_wrack', 'Der Leichenwagen', -1370, -130, 10, 'wrack', 1), ('ad_tor', 'Das Tor ohne Dahinter', -1370, -410, 9, 'raetseltor', 1), ('ad_grab', 'Doppelgrab', -1240, -790, 8, 'grab', 1), ('ad_turm', 'Turm der Schläfer', -1160, -700, 10, 'wturm', 0, 'skelett', 4), ('ad_huegel', 'Hügel der Sieben', -1280, 40, 11, 'huegel', 0), ('ad_statue', 'Die Kopflose', -1310, -900, 8, 'statue', 1),
    ('as_wrack', 'Schiff auf der Klippe', 1390, -60, 12, 'wrack', 1), ('as_pfahl', 'Der Sturmpfahl', 1230, -60, 8, 'pfahl', 1), ('as_mammut', 'Knochen im Basalt', 1220, -330, 12, 'mammut', 0), ('as_schurf', 'Der tiefe Schurf', 1380, -330, 11, 'schurf', 0, 'golem', 2), ('as_blick', 'Brandungskanzel', 1410, -230, 9, 'aussicht', 1), ('as_altar', 'Donneraltar', 1250, -780, 9, 'altar', 1), ('as_brand', 'Lager der Glutleute', 1150, -620, 13, 'lager', 0, 'brand', 4), ('as_grab', 'Grab des Leuchtturmwärters', 1370, 60, 8, 'grab', 1), ('as_boot', 'Noch ein Bergboot', 1180, -400, 9, 'bergboot', 0),
    ('af_loch', 'Das tiefste Eisloch', -560, -1370, 8, 'eisloch', 2), ('af_mann', 'Schneefamilie', -290, -1250, 10, 'schneemann', 1), ('af_kreis', 'Kreis unter dem Nordlicht', -690, -1290, 11, 'steinkreis', 1), ('af_wolf', 'Lager der Weißwölfe', -930, -1270, 13, 'jaeger', 0, 'wolf', 5), ('af_huette', 'Verlassene Forscherhütte', 110, -1280, 11, 'huette', 0, 'baer', 2), ('af_blick', 'Nordkanzel', 1080, -1370, 9, 'aussicht', 1), ('af_statue', 'Der Eiskönig (Entwurf)', 520, -1340, 8, 'statue', 1), ('af_wrack', 'Schlitten im Gletscher', 760, -1370, 11, 'wrack', 2), ('af_tor', 'Das Tor im Wind', -80, -1310, 9, 'raetseltor', 1), ('af_feld', 'Das gefrorene Heer', 1080, -1130, 18, 'schlacht', 0, 'skelett', 5), ('af_glut', 'Das letzte Feuer', -1260, -1220, 8, 'glut', 0)]
for id_, na, x, z, r, art, mini, *fe in ORTE:
    if mini < 2: x, z = bauplatz(x, z, r); flach(x, z, r, 12, max(2.6, float(sample(gf(h, 5), x, z))), .15)
    else: plaetze.append((x, z, r))
    zus = {}
    if art == 'angelsteg':     # der Steg zeigt ins Wasser; das muss feststehen, bevor die Pfade kommen
        hl = gf(h, 1); best = None
        for a in np.linspace(0, 6.283, 49)[:-1]:
            for q in np.arange(3, 70, 1.5):
                if sample(hl, x + math.cos(a) * q, z + math.sin(a) * q) < .25:
                    if best is None or q < best[0]: best = (q, a)
                    break
        if best: q, a = best; u, v = x + math.cos(a) * (q - 1), z + math.sin(a) * (q - 1); zus = dict(steg=[round(u, 1), round(v, 1)], _steg=(u, v, math.atan2(math.cos(a), math.sin(a)))); x, z = round(x + math.cos(a) * (q - 13), 1), round(z + math.sin(a) * (q - 13), 1); plaetze.append((x, z, r))
        else: print('kein Wasser am Steg', id_)
    POI.append({**dict(id=id_, name=na, x=x, z=z, r=r, klein=1), **({'mini': art} if mini else {}), **(dict(feind=fe[0], n=fe[1]) if fe else {}), **zus})
# ── Wegnetz ──
G = 3.; GN = N // 2 + 1; gxz = np.arange(GN) * G - HALF; GX, GZ = np.meshgrid(gxz, gxz); GP = np.c_[GX.ravel(), GZ.ravel()]; hg = gf(h, 1.2)[::2, ::2]; sl = np.hypot(np.gradient(hg, G, axis=1), np.gradient(hg, G, axis=0)); hauptd = WT.query(GP)[0].reshape(GN, GN); netzd = np.minimum(hauptd, cKDTree(wegpunkte(altp)).query(GP)[0].reshape(GN, GN))
kost = 1 + (sl / .30) ** 2 * 3 + 40 * (sl > .75) + 60 * ss(1.6, .7, hg) + 1.1 * np.clip(fbm(28, 410, 2)[::2, ::2] + .35, 0, 1) + 9 * ss(1440, 1465, edn[::2, ::2]) + 6 * eis[::2, ::2]
for a, b, r in belegt + [(p['x'], p['z'] - 2.5, 7.) for p in POI + w0['poi'] if p.get('dungeon')]:
    i0, i1, j0, j1 = [int(np.clip((v + HALF) / G, 0, GN)) for v in (a - r - 3, a + r + 6, b - r - 3, b + r + 6)]; s = np.s_[j0:j1, i0:i1]; kost[s] += 45 * (np.hypot(GX[s] - a, GZ[s] - b) < r + 1.8)
kost += 60 * STADTINNEN[::2, ::2]
altnah = [p for p in w0['poi'] if max(abs(p['x']), abs(p['z'])) > 720 and not p.get('burg') and not p.get('weiler') and p['id'] not in ('thron', 'mf_loch', 'mf_loch2', 'mf_wrack')]
ALLE = [dict(id=w['id'], x=w['v'][0], z=w['v'][1], r=11) for w in WN + [w for w in w0['weiler'] if max(map(abs, w['v'])) > 720]] + [{**p, 'z': p['z'] + (9 if p.get('dungeon') else 0)} for p in POI + altnah] + [dict(id=i, x=p[0], z=p[1], r=6, klein=1) for i, p in STUMPF]; pfade = []; ALTID = {p['id'] for p in w0['poi']} | {w['id'] for w in w0['weiler']}; aufeis = {q[0] for q in ORTE if q[6] == 2}
innen_id = np.full((GN, GN), -1)
for i, p in enumerate(ALLE): innen_id[np.hypot(GX - p['x'], GZ - p['z']) < p['r'] * (1. if p.get('klein') else .75)] = i
for b in w0['poi']:
    if b.get('burg'): innen_id[np.hypot(GX - b['x'], GZ - b['z']) < b['r'] * .8] = 999
nid = np.arange(GN * GN).reshape(GN, GN); offen_ = [i for i, p in enumerate(ALLE) if p['id'] not in ALTID]
while offen_:
    dd = netzd_punkt(np.array([[ALLE[i]['x'], ALLE[i]['z']] for i in offen_])); k = int(np.argmin(dd)); i = offen_.pop(k)
    if dd[k] > ALLE[i]['r'] * .5 + 1: pfad_zu(i)
gut_ = [i for i in range(len(ALLE)) if ALLE[i]['id'] not in aufeis]; tabu = set()
for runde in range(40):     # Querverbindungen, wo der Umweg groß ist
    D_ = netz_abstand(gut_); best = None
    for a, i in enumerate(gut_):
        for b, j in enumerate(gut_[:a]):
            if (i, j) in tabu or (ALLE[i]['id'] in ALTID and ALLE[j]['id'] in ALTID): continue
            e = math.hypot(ALLE[i]['x'] - ALLE[j]['x'], ALLE[i]['z'] - ALLE[j]['z'])
            if 60 < e < 420 and D_[a, b] > e * 1.55:
                t = np.linspace(0, 1, 40); berg_ = float(np.mean(map_coordinates(kost, [(ALLE[i]['z'] + (ALLE[j]['z'] - ALLE[i]['z']) * t + HALF) / G, (ALLE[i]['x'] + (ALLE[j]['x'] - ALLE[i]['x']) * t + HALF) / G], order=1)))
                if berg_ > 9: continue
                w = (min(D_[a, b], 1400) - e) / e ** .5
                if best is None or w > best[0]: best = (w, i, j)
    if best is None: break
    tabu.add((best[1], best[2])); pfad_zu(best[1], best[2])
PP = wegpunkte(pfade); pw, pix = cKDTree(PP).query(flaeche); drn = pw.reshape(N, N); drp = np.minimum(dp0, drn); hp_ = gf(h, 2.2); py = []
for c in pfade: q = wegpunkte([c]); py.append(np.maximum(gf(sample(hp_, q[:, 0], q[:, 1]), 9, mode='nearest'), 1.3))
near2 = gf(np.concatenate(py)[pix].reshape(N, N), 1.2); schutz = np.zeros((N, N))
for a, b, r in belegt: fleck(schutz, a, b, r, 4)
h = lerp(h, near2, ss(7, 1.8, drn) * ss(3, 8, np.minimum(dr, dp0)) * (1 - schutz) * (1 - eis)); dr = np.minimum(dr, np.maximum(STADTD, 0) + 1.6); drw = np.minimum(drp, dr); frei_ = lambda x, z, r: frei(x, z, r) and sample(drp, x, z) > 1.7 and sample(dr, x, z) > 3.6; ak = [tuple(k) for k in w0['kreuz']]
for c in [c[k] for c in pfade for k in (0, -1)] + [c[0] for c in wege]:
    if any(math.hypot(c[0] - p['x'], c[1] - p['z']) < p['r'] + 12 for p in ALLE) or any(math.hypot(c[0] - k[0], c[1] - k[1]) < 42 for k in ak + KREUZ): continue
    for i in range(24):
        a = i * 2.4; q = 2.8 + i * .12; x, z = c[0] + math.cos(a) * q, c[1] + math.sin(a) * q
        if frei_(x, z, .4): KREUZ.append((round(x, 2), round(z, 2))); koll.append([round(x, 2), round(z, 2), .14, 0, 0, 2.6]); belegt.append((x, z, .4)); break
# Steintreppen, wo ein Pfad steil ansteigt
TREPPEN = 0
for c in pfade:
    q = wegpunkte([c], 1.15); y = sample(h, q[:, 0], q[:, 1]); st = np.abs(gf(np.gradient(y, 1.15), 2)); i = 0
    while i < len(q):
        j = i
        while j < len(q) and st[j] > .26: j += 1
        if j - i >= 7 and TREPPEN < 26:
            TREPPEN += 1
            for k in range(i, j):
                a = q[min(k + 2, len(q) - 1)] - q[max(k - 2, 0)]; rot = math.atan2(a[0], a[1]); x, z = q[k]
                if not frei(x, z, 1.2) or sample(dp0, x, z) < 3: continue
                top = float(y[k]) + .1; obj.append(['dinge/block_granite', x, z, rot, 6., 0., top - 1.56, None]); cx, cz = x - math.sin(rot) * .48, z - math.cos(rot) * .48; tritte.append([round(cx, 3), round(cz, 3), 1.2, .72, round(rot, 3), round(top, 3), n_obj + len(obj) - 1])
        i = max(j, i + 1)
print('neue Pfade', len(pfade), 'Länge', round(len(PP) * .6), 'm, Wegweiser', len(KREUZ), 'Treppen', TREPPEN)
# ── Bebauen ──
WT = cKDTree(np.vstack([PP, wegpunkte(wege), WT.data, wegpunkte(altp)])); KRW['E'] = KRW['E'] + ['basket_celt_a']
staedte_bauen()
for w in WN: dorf_plan(w)
FEST = json.load(open(HIER + '/alte_stellen.json')); innen_ = [(o[1], o[3], max(.8, groesse(o[0].split('/')[1]) * o[5] * .56)) for o in w0['obj'] if max(abs(o[1]), abs(o[3])) <= 700] + [(*p, 1.6) for p in FEST['dorf']] + [(f_[0], f_[1], 13 * (f_[3] if len(f_) > 3 else 1.)) for f_ in w0['felder']]; belegt[:0] = innen_; belegt_alt += len(innen_)
DZ = [{**z, 'tal_': z['id'] if len(z['id']) == 1 else z['id'][1]} for z in w0['zonen'] + w0['weiler']]; ZHAUS = {}
for z in DZ: k = dorf_zusatz(z); ZHAUS[z['id']] = z['haus']; print('  Dorf', z['id'], z['dorf'], '+', k)
if os.environ.get('PLAN'): plan_bild(os.environ['PLAN']); sys.exit()
# Rund um jeden Eingang: Fels wie bei den alten Höhlen, dazu ein eigenes Vorfeld. Die Öffnung zeigt nach Süden und bleibt frei
FELSEN = [('fels3', -4.7, .2, .5, .95, -.3, 2), ('fels3', 4.8, -.3, 2.3, 1., -.3, 2), ('fels3', 0, -5., 1.2, 1.45, -.4, 2), ('fels4', -.2, .5, 1.5, .78, 2.45, 0), ('fels3', -.6, -2.6, 2.9, .8, 2.3, 0)]
BAU = [('column_doric', -6.4, 3.6, 0, .9, -.6, 2), ('column_doric', 6.4, 3.6, 0, .9, -1.6, 2), ('column_doric_fallen', -8.4, 7.6, .8, .8, -.2, 1)]
VORFELD = {'suhle': FELSEN + [('palisade_tall_spikes', -8.4, 3.6, 1.1, .8, -.1, 1), ('palisade_tall_spikes', 8.4, 3.2, -1.1, .8, -.1, 1), ('dead_bull_head', -4.2, 5.4, .4, 1.4, 0, 0), ('skeleton', 4.6, 6.2, 1, 1, 0, 0), ('trocken', -7, -2, 0, .6, 0, 0)],
    'baerenhoehle': FELSEN + [('fels3', 0, -9, .4, 2.1, -.6, 2), ('fels3', -8.6, -4, 2, 1.5, -.5, 2), ('fels3', 8.4, -4.4, 1, 1.6, -.5, 2), ('tanne_1', -10, 3, 0, 1.1, -.2, 3), ('tanne_2', 10.4, 2.4, 0, 1., -.2, 3), ('skeleton', 4.4, 5.6, 2, 1, 0, 0), ('basket_celt_a', -4, 5, 0, 1.4, 0, 0)],
    'pilz': FELSEN + [('pilz', -5.4, 4.6, 0, .8, 0, 0), ('pilz', 5.6, 4.2, 1, .7, 0, 0), ('pilz', 7.4, 1.4, 3, .9, 0, 0), ('fels6', -7.6, -3, 1, 1.4, -.2, 2)],
    'bad': FELSEN[:3] + BAU + [('column_doric', -6.4, 9.4, 0, .9, -2.4, 2), ('column_doric', 6.4, 9.4, 0, .9, 0, 2), ('amphorae', 5, 6.6, .3, .9, 0, 2), ('statue_aphrodite_huge', -4.6, 3, .4, .55, -.4, 2)],
    'bibliothek': [('ruine_0', 0, -10.5, 0, .7, -.2, 1), ('statues_ptol', -5.4, 3.8, .3, 1.5, 0, 2), ('statues_ptol', 5.4, 3.8, -.3, 1.5, 0, 2), ('obelisk', -7.8, 8.4, 0, .7, 0, 2), ('obelisk', 7.8, 8.4, 0, .7, 0, 2), ('table1_short', 4.4, 7.4, .5, 1, 0, 2)],
    'verlies': [('destruct_stone_4x4', 0, -10, 0, .8, 0, 1), ('mauerturm', -9.4, -3, 0, .62, -.2, 1), ('palisade_rocks_short', 6.6, 2.6, .2, 1.2, 0, 1), ('palisade_rocks_short', -5.6, 4.4, .9, 1.1, 0, 1), ('skeleton_propped', 4.8, 4.4, 2.6, 1, 0, 0), ('box_pile', -5, 6.6, 0, 1, 0, 0), ('gravestone', 7.8, 7.4, -.2, 1.3, 0, 0)],
    'kristall': FELSEN + [('fels6', -7.6, 2.4, 1., 1.2, -.2, 2), ('erz2', -9.4, -3.4, .4, .75, -.3, 2), ('erz2', 9.6, -2.6, 2.4, .85, -.3, 2), ('zeug_pick', 4.2, 5, 0, 1, 0, 0), ('handcart_1_broken', 6.4, 5.8, .8, 1, 0, 2)],
    'kathedrale': [('fels3', 0, -7., 1.2, 1.6, -.4, 2), ('mausoleum', 0, -17, 0, .62, -.2, 1), ('statues_roman', -5.6, 3.6, 0, 1.6, 0, 2), ('statues_roman', 5.6, 3.6, 0, 1.6, 0, 2), ('column_doric', -5.6, 9, 0, 1.05, 0, 2), ('column_doric', 5.6, 9, 0, 1.05, -1.2, 2)]}
for p in POI:
    if p.get('dungeon'):
        for n, dx, dz, rot, s, dy, k in VORFELD[p['id']]: setz(n, p['x'] + dx, p['z'] + dz, rot, s, dy=dy, k=k)
OBJ['lager'] = [('tent_big', -5, -4, .7, .6, 1), ('tent_arab', 5.4, -4.4, -.7, .65, 1), ('campfire', 0, 0, 0, .6, 2), ('crate_a', 3.4, 2.6, .3, 1, 2), ('barrel_a', -3.8, 2.8, 0, 1, 2), ('sword_rack', -7.4, 1.4, 1.2, 1, 1), ('palisade_tall_spikes', 0, -10.6, 0, .9, 1), ('palisade_tall_spikes', -9.6, -7, 1.1, .8, 1), ('palisade_tall_spikes', 9.6, -7, -1.1, .8, 1), ('food_sack', 4.4, 3.6, 1, 1, 0), ('table1_short', 5.8, .4, .3, 1, 2)]
OBJ['ranken'] = [('ruine_1', 0, -7, .1, .75, 1), ('weide_0', -10, 3, 0, .7, 3), ('hay_cart', 8, 2, .7, 1, 1), ('produce_bins', -6, 4.6, .3, 1, 1), ('fence_stone_short', 9, 8, .4, 1, 1), ('fence_stone_short', -9.4, 9, -.4, 1, 1), ('amphorae', 4.6, 4, 0, 1, 2)]
for (id_, na, _, _, r, art, mini, *fe), p in zip(ORTE, POI[len(DUNGEON):]):
    x, z = p['x'], p['z']; dreh = 0.
    if p.get('steg'): u, v, rot = p.pop('_steg'); setz('steg', u, v, rot, .8, k=0, y=.4)
    elif art in ('schneemann', 'statue', 'raetseltor', 'altar', 'grab', 'schiessbahn') and mini < 2: _, wp = wegd(x, z); dreh = math.atan2(wp[0] - x, wp[1] - z)
    c, s_ = math.cos(dreh), math.sin(dreh)
    if mini: p['rot'] = round(dreh, 3)
    zahl_ = [0]; teile = OBJ[art] if art in OBJ and not mini or art == 'aussicht' else buehne(art, gebiet(x, z))
    if art == 'pilzring': teile = teile + [('pilz', math.cos(a) * 7.6, math.sin(a) * 7.6, a * 2, .4, 0) for a in np.linspace(.3, 6, 14)]
    for n, dx, dz, rot, s, k in teile:
        if s < .02: continue
        u, v = x + dx * c + dz * s_, z - dx * s_ + dz * c; n_ = groesse(n) * s * (.5 if k != 3 else .1)
        if k and sample(drw, u, v) < min(n_, 4) * .7 + 1.:
            u, v = x + (u - x) * 1.45, z + (v - z) * 1.45
            if sample(drw, u, v) < min(n_, 4) * .7 + .6: continue
        setz(n, u, v, rot + dreh, s, k=k)
    if art == 'eisloch': eis = lerp(eis, .45, ss(3.4, 1.9, np.hypot(X - x, Z - z)))
# ── Masken: innen bleiben die alten Werte ──
acker = rein(np.where(Z[KERN] < FROST - 10, 0, N0[..., 3]))
for x, z, a, g_ in felder: c, s = math.cos(a), math.sin(a); i0, i1, j0, j1 = [int((v + HALF) / CELL) for v in (x - 20, x + 20, z - 20, z + 20)]; T_ = np.s_[j0:j1, i0:i1]; u, v = (X[T_] - x) * c + (Z[T_] - z) * s, -(X[T_] - x) * s + (Z[T_] - z) * c; acker[T_] = np.maximum(acker[T_], ss(12.5, 11, np.maximum(np.abs(u), np.abs(v) * 1.25) / g_))
gx = np.gradient(h, CELL, axis=1); gz = np.gradient(h, CELL, axis=0); nl = 1 / np.sqrt(1 + gx * gx + gz * gz); steil = 1 - nl; wz = fbm(150, 31, 4) * 60
wF = 1 - ss(-830, -745, Z + wz * .25); zE_, zN = ss(-60, 60, X + wx * .4), ss(60, -60, Z + wz * .4); wE, wB, wD, wS = [(1 - wF) * q for q in ((1 - zE_) * (1 - zN), zE_ * (1 - zN), (1 - zE_) * zN, zE_ * zN)]
weg = np.maximum(rein(M0[..., 0]) * ss(1100, 1060, ed), ss(3.1, 1.6, dn + noise(5, 200) * .7)); pflaster = rein(M0[..., 1])
for p in POI: weg = np.maximum(weg, ss(p['r'] * .9, p['r'] * .4, np.hypot(X - p['x'], Z - p['z']) + noise(7, 240) * 5) * .7) if p['id'] not in aufeis and not p.get('stadt') else weg
for w in WN: q = np.hypot(X - w['v'][0], Z - w['v'][1]) + noise(8, 245) * 7; weg = np.maximum(weg, ss(w['r'] * .7, w['r'] * .3, q) * .55); pflaster = np.maximum(pflaster, ss(7, 4, q) * .7 * (w['tal'] in 'BSF'))
weg = np.maximum(weg * (1 - STADTPF), STADTWEG); pflaster = np.maximum(pflaster, STADTPF)
weg = np.maximum(weg, ss(1.75, .75, drn + noise(4, 246) * .45) * (.62 + .3 * noise(13, 247))) * np.where(altda, 1, 1 - eis)
offen = 1 - .07 * (STADTINNEN > .1)      # in Städten nur Gras, keine Felsen und Büsche
for a, b, r in belegt[belegt_alt:]: fleck(offen, a, b, r - .5, 2.5, np.minimum, 1)
dicht = ss(-.25, .35, fbm(46, 261, 3)); licht = ss(.16, .27, fbm(62, 262, 4)); aussen = ss(1150, 1230, MAXI); wneu_ = ss(-.12, .28, fbm(75, 260, 3) + .1 * wB - .05 * wS + .1 * wD + .06 * wF + aussen * (.22 * wE * (1 - rohr) - .12 * wB - .1 * wS - .22 * rohr)) * ss(9, 17, dr) * (1 - .97 * licht) * (1 - eis); wald = np.where(altda, rein(M0[..., 2]), wneu_ * offen * (1 - acker)) * ss(6, 11, dn)
wald *= 1 - STADTINNEN
for x, z, r in [(p['x'], p['z'], p['r']) for p in POI] + [(w['v'][0], w['v'][1], w['r'] - 6) for w in WN]: fleck(wald, x, z, r, 10, np.minimum, 1)
b8 = lambda a: np.clip(np.round(a * 255), 0, 255).astype('u1'); nrm = np.stack([-gx * nl, nl, -gz * nl], -1); ao = np.clip(.5 + (h - gf(h, 7)) * .05, 0, 1)
# ── Bewuchs: alter bleibt, der Ring wird neu gesät (Kleinzeug etwas dünner als innen, das spart Speicher) ──
V = {}; dh = np.where(MAXI < HK, h - rein(H0), 0); nn = lambda F_, x, z: F_[np.clip(((z + HALF) / CELL).round().astype(int), 0, N - 1), np.clip(((x + HALF) / CELL).round().astype(int), 0, N - 1)]; roh = open(ALT + '/bewuchs.bin', 'rb').read()
for gr in w0['bewuchs'].values():
    for n, e in gr.items():
        a = np.frombuffer(roh, '<f4', e['n'] * 12, e['off']).reshape(-1, 12); x, z = a[:, 3], a[:, 11]; g, v = info[n]; hoch_ = v['hi'][1] > 6 or n.startswith('fels')
        k = nn(altda, x, z) & (nn(offen, x, z) > (.9 if hoch_ else .6)) & (sample(dn, x, z) > (5.5 if hoch_ else 3.4)) & (sample(drn, x, z) > (2.7 if hoch_ else 1.4)); a = a[k].copy(); a[:, 7] += sample(dh, a[:, 3], a[:, 11]).astype('f4'); V[n] = [a]
n_altpfl = sum(len(v[0]) for v in V.values())
def streu(gitter, jit=.9): n = int(2990 / gitter); a = (np.arange(n) + .5) * gitter - 1495; x, z = np.meshgrid(a, a); x = (x + (R.random(x.shape) - .5) * gitter * jit).ravel(); z = (z + (R.random(z.shape) - .5) * gitter * jit).ravel(); k = ~nn(altda, x, z) & (nn(edn, x, z) < 1506); return x[k], z[k]
f = lambda F_: sample(F_, x, z)
def felder_(): return f(h), f(steil), f(wald), f(wE), f(wB), f(wD), f(wS), f(wF)
def T(ls, w, s0=.75, s1=1.25, **kw): wahl(ls, x, z, P * w, s0, s1, sink=.25, sy=.25, **kw)
x, z = streu(5.2); hh, st, wd, e, b, dd, s, w5 = felder_(); nm = f(m); ro = f(rohr); gut = (hh > 1.6) * (st < .22) * (f(offen) > .9) * (f(acker) < .1) * (f(eis) < .02) * (f(dr) > 5.5) * (f(drp) > 2.7) * ss(118, 70, hh); P = gut * np.clip(wd * (.20 + .55 * f(dicht)) + ss(.05, .3, nm) * .24 * (f(fbm(60, 300, 3)) > -.05), 0, 1); hoch = ss(35, 70, hh); kk = f(noise(38, 310)); su = ss(1120, 1200, z) * e
T(['weide_0', 'birke_1', 'totulme_0', 'weide_0', 'birke_2'], e * ro); T(['tanne_0', 'tanne_1', 'tanne_2', 'kiefer_1', 'tanne_1'], su, .85, 1.5)      # Nebelrohr und Bärenwald
T(['eiche3_0', 'eiche3_1', 'birke_0', 'eiche2_1'], e * (1 - ro) * (1 - su) * (1 - hoch)); T(['tanne_0', 'tanne_1', 'kiefer_0', 'kiefer_1'], (e * (1 - su) + b * .8) * hoch, .8, 1.4)
T(['herbst_0', 'kirsche_0', 'eiche2_0', 'herbst_0'], b * (1 - hoch) * (kk > .1), .7, 1.2); T(['apfelbl_0', 'birke_0', 'eiche3_2'], b * (1 - hoch) * (kk <= .1) * .8, .7, 1.1)
T(['totulme_0', 'totzeder_0', 'tot2_0', 'tot3_0', 'toteiche_1'], dd * .62, .7, 1.35); T(['kiefer_0', 'totkiefer_0', 'tot_1'], s * .5, .6, 1.05); T(['tanne_1', 'tanne_2', 'tanne_0', 'totkiefer_0'], w5 * .8, .7, 1.3)
x, z = streu(7.); hh, st, wd, e, b, dd, s, w5 = felder_(); ro = f(rohr); gut = (hh > 1.5) * (st < .25) * (f(offen) > .95) * (f(acker) < .1) * (f(eis) < .02) * (f(dr) > 4) * (f(drp) > 1.9) * (hh < 90)
wahl(['busch', 'busch2', 'beere', 'farn', 'farn'], x, z, gut * e * (.05 + .24 * wd), .35, .75); wahl(['farn', 'busch', 'beere'], x, z, gut * b * (.04 + .2 * wd), .35, .7); wahl(['trocken', 'busch3'], x, z, gut * (dd * .14 + s * .1 + w5 * .09), .35, .7); wahl(['pilz'], x, z, gut * b * wd * .08 * ss(1150, 1220, z), .3, .9)
wahl(['fels', 'fels2', 'fels3', 'fels5', 'fels6'], x, z, (st < .5) * (hh > -1) * (f(offen) > .95) * (f(eis) < .02) * (f(dr) > 6) * (f(drp) > 5.2) * (.02 + .08 * ss(.05, .25, st) + .07 * s + .03 * dd + .02 * w5) * (1 - .7 * ro), .6, 1.9, sink=.35)
x, z = streu(3.6); hh, st, wd, e, b, dd, s, w5 = felder_(); gut = (hh > 1.2) * (st < .2) * (f(offen) > .9) * (f(acker) < .1) * (f(eis) < .02) * (f(weg) < .25) * (f(pflaster) < .2) * (hh < 60); bf = ss(-.3, .15, f(fbm(55, 330, 3))); fa = np.sin(hh * 1.9 + f(noise(60, 340)) * 2)      # Blumen in Bändern längs der Terrassen
wahl(['mohn_0'], x, z, gut * b * bf * (fa > .25) * .75, .3, .5, sink=.05); wahl(['lavendel_0'], x, z, gut * b * bf * (fa < -.25) * .75, .3, .5, sink=.05); wahl(['gras3', 'mohn_0'], x, z, gut * (b * bf * (np.abs(fa) <= .25) * .5 + e * .04), .3, .45, sink=.05)
x, z = streu(2.5); hh, st, wd, e, b, dd, s, w5 = felder_(); gut = (hh > 1.1) * (st < .2) * (f(offen) > .85) * (f(acker) < .1) * (f(eis) < .02) * (1 - ss(.15, .5, f(weg))) * (f(pflaster) < .2) * (hh < 45); kl_ = .35 + .65 * ss(-.4, .2, f(noise(11, 350)))
wahl(['gras', 'gras', 'gras7', 'gras6'], x, z, gut * e * kl_, .3, .65, sink=.03); wahl(['gras', 'gras6', 'gras7', 'gras8'], x, z, gut * b * kl_ * .8, .3, .55, sink=.03); wahl(['gras4', 'gras5', 'gras4'], x, z, gut * dd * kl_ * .6, .3, .55, sink=.03); wahl(['gras4', 'gras6'], x, z, gut * s * kl_ * .5, .27, .48, sink=.03); wahl(['gras4', 'gras5'], x, z, gut * w5 * kl_ * .04, .25, .42, sink=.03)
wahl(['schilf', 'schilf2'], x, z, (hh > -.7) * (hh < .9 + .9 * f(rohr)) * (st < .1) * (.28 + .3 * f(rohr)) * (f(edn) < 1400 + 40 * f(rohr)) * (w5 < .5) * (f(drp) > 1.6) * (f(dr) > 3) * (f(offen) > .9), .4, .8, sink=.1)
x, z = streu(4.); wahl(['seerose'], x, z, (f(h) < -.8) * (f(h) > -4.2) * (f(edn) < 1420) * (f(wB) > .5) * .22, .8, 1.6, sink=0)
for i in range(len(V['seerose'])): V['seerose'][i][:, 7] = np.where(V['seerose'][i][:, 7] < -.3, .05, V['seerose'][i][:, 7])
x, z = streu(1.4, .3); wahl(['weizen'], x, z, (f(acker) > .8) * .85, .42, .55, sink=.03)
idx = {'baum': {}, 'klein': {}}; buf = bytearray(); stamm = []; fernb = json.load(open(O + '/fernbild.json')); FERN = []; BAUM = {n for n in V if info[n][0] == 'baeume' and info[n][1]['hi'][1] > 6 or n in ('tot_2',)}
for n, a in V.items():
    a = np.vstack(a)
    if not len(a): continue
    zx, zz = [np.clip((a[:, q] + HALF) // ZELLE, 0, NZ - 1).astype(int) for q in (3, 11)]; c = zz * NZ + zx; o = np.argsort(c, kind='stable'); a = a[o]; c = c[o]; u, i0, cnt = np.unique(c, return_index=True, return_counts=True); idx['baum' if n in BAUM else 'klein'][n] = dict(off=len(buf), n=len(a), z=[[int(p), int(q), int(r)] for p, q, r in zip(u, i0, cnt)]); buf += a.astype('<f4').tobytes()
    if n in BAUM:
        w = .45 if n not in ('eiche2_0', 'eiche2_1', 'eiche2_2', 'toteiche_0', 'toteiche_1', 'toteiche_2', 'herbst_0') else .7; stamm.append(np.stack([a[:, 3], a[:, 11], a[:, 5] * w], 1))
        if n in fernb: FERN.append(np.c_[a, np.tile(np.array(fernb[n], 'f4'), (len(a), 1))])
        else: print('kein Fernbild', n)
    elif n in ('fels3', 'fels', 'fels5', 'fels6'): stamm.append(np.stack([a[:, 3], a[:, 11], a[:, 5] * {'fels3': 2.9, 'fels': 1., 'fels5': 1., 'fels6': 1.25}[n]], 1))
open(O + '/bewuchs.bin', 'wb').write(buf); h.astype('<f4').tofile(O + '/hoehe.bin'); np.dstack([b8(weg), b8(pflaster), b8(wald), b8(lava)]).tofile(O + '/maske.bin'); np.dstack([b8(nrm[..., 0] * .5 + .5), b8(nrm[..., 2] * .5 + .5), b8(ao), b8(np.where(Z < FROST - 10, eis, acker))]).tofile(O + '/normal.bin')
FERN = np.vstack(FERN); NG = int(2 * HALF // 256); gz_ = ((FERN[:, 11] + HALF) // 256).clip(0, NG - 1).astype(int) * NG + ((FERN[:, 3] + HALF) // 256).clip(0, NG - 1).astype(int); o = np.argsort(gz_, kind='stable'); FERN[o].astype('<f4').tofile(O + '/fern.bin'); u, i0, cnt = np.unique(gz_[o], return_index=True, return_counts=True); fern = [[int(p), int(q), int(r)] for p, q, r in zip(u, i0, cnt)]
st = np.vstack(stamm); M8 = int(2 * HALF / 8); lo_, hi_ = [np.floor((st[:, :2] + HALF + q * st[:, 2:3]) / 8).astype(int).clip(0, M8 - 1) for q in (-1, 1)]; fe, wer = [], []
for dx in range(3):
    for dz in range(3): k = (lo_[:, 0] + dx <= hi_[:, 0]) & (lo_[:, 1] + dz <= hi_[:, 1]); fe.append(((lo_[:, 1] + dz) * M8 + lo_[:, 0] + dx)[k]); wer.append(np.flatnonzero(k))
fe, wer = np.concatenate(fe), np.concatenate(wer); o = np.argsort(fe, kind='stable'); anf = np.r_[0, np.cumsum(np.bincount(fe, minlength=M8 * M8))].astype('<i4'); open(O + '/stamm.bin', 'wb').write(anf.tobytes() + st[wer[o]].astype('<f4').tobytes())
# ── Gegnerstufe: innen wie bisher, außen steigt sie weiter ──
RS = 24.; A0 = int(2 * HK / RS) + 1; S0 = np.fromfile(ALT + '/stufe.bin', 'u1').reshape(A0, A0) / 5.; NS_ = int(2 * HALF / RS) + 1; sx = np.arange(NS_) * RS - HALF; SX, SZ = np.meshgrid(sx, sx); SM = np.maximum(np.abs(SX), np.abs(SZ)); kn = SM <= 1080; i_ = cKDTree(np.c_[SX[kn], SZ[kn]]).query(np.c_[SX.ravel(), SZ.ravel()])[1]; r0 = (NS_ - A0) // 2; gross = np.zeros((NS_, NS_)); gross[r0:r0 + A0, r0:r0 + A0] = S0
AUS = {'E': (10, 15), 'B': (18, 24), 'D': (27, 33), 'S': (36, 42), 'F': (46, 55)}; ziel = np.zeros((NS_, NS_)); gw = np.vectorize(gebiet)(SX, SZ)
for g, (lo, hi) in AUS.items(): ziel = np.where(gw == g, lo + (hi - lo) * ss(1130, 1420, SM), ziel)
stf = lerp(gross[kn][i_].reshape(NS_, NS_), ziel, ss(1060, 1190, SM))
for s_ in STADT: stf = stf - (6 if s_['tal'] == 'E' else 4) * ss(s_['r'] + 90, s_['r'], np.hypot(SX - s_['v'][0], SZ - s_['v'][1]))
for w in WN: stf = stf - 3 * ss(w['r'] + 80, w['r'] + 10, np.hypot(SX - w['v'][0], SZ - w['v'][1]))
stf = np.where(SM > 1060, gf(stf, .8, mode='nearest'), gross); (stf * 5).round().clip(5, 250 + 5).astype('u1').tofile(O + '/stufe.bin')
# ── Ausgeben; neue Kollisionsformen gleich passend zu den Modellen (fussabdruck.py), die alten bleiben ──
import fussabdruck as FA
for o in obj: o[6] = round((float(sample(h, o[1], o[2])) if o[6] is None else o[6]) + o[5], 2)
frisch = dict(enumerate(koll)); passend = []; MO = {}; r2 = lambda *a: [round(float(x), 3) for x in a]
for nr, (name, x, z, rot, s, _, y, _) in enumerate(obj):
    if name == 'dinge/block_granite': continue
    if name not in MO:
        try: MO[name] = FA.modell(name)
        except FileNotFoundError: MO[name] = None
    if MO[name] is None: continue
    mi, ka, st_ = MO[name]; c, q = math.cos(rot), math.sin(rot); ort = lambda a, b: (x + (a * c + b * q) * s, z + (-a * q + b * c) * s); cx, cz = ort(*mi)
    for a in st_: u, v = ort(a[0], a[1]); tritte.append(r2(u, v, a[2] * s, a[3] * s, a[4] + rot, y + a[5] * s) + [n_obj + nr])
    i = next((i for i, k in frisch.items() if min(math.hypot(k[0] - cx, k[1] - cz), math.hypot(k[0] - x, k[1] - z)) < .06), None)
    if i is None or not ka: continue
    del frisch[i]
    for a in ka: u, v = ort(a[0], a[1]); passend.append(r2(u, v, a[2] * s, a[3] * s, a[4] + rot, a[5] * s) + [n_obj + nr])
rund2 = lambda w: {k: (round(float(v), 2) if k == 'y' else v) for k, v in w.items() if k not in ('wunsch', 'h')}; hier = lambda p: round(float(sample(h, p['x'], p['z'])), 2)
def anpassen(o): d = float(sample(dh, o[1], o[3])); return o if abs(d) < .02 or sample(rein(H0), o[1], o[3]) < .3 else [o[0], o[1], round(o[2] + d, 2), *o[3:]]
w1 = dict(w0); bew = [anpassen(o) for o in w0['obj']]; vers = {i: b[2] - a[2] for i, (a, b) in enumerate(zip(w0['obj'], bew)) if a[2] != b[2]}; print('alte Objekte in der Höhe nachgeführt:', len(vers), 'größte Änderung', round(max(map(abs, vers.values()), default=0), 2))
w1.update(n=N, halb=HALF, staedte=STAEDTE, zonen=[{**z, 'haus': ZHAUS[z['id']]} for z in w0['zonen']], weiler=[{**z, 'haus': ZHAUS[z['id']]} for z in w0['weiler']] + [rund2(w) for w in WN], poi=w0['poi'] + [{**p, 'y': hier(p)} for p in POI] + [dict(id=w['id'], name=w['name'], x=w['v'][0], z=w['v'][1], r=w['r'], weiler=1, y=round(float(sample(h, *w['v'])), 2)) for w in WN], obj=bew + [[o[0], round(o[1], 2), o[6], round(o[2], 2), round(o[3], 3), round(o[4], 3)] for o in obj],
    koll=w0['koll'] + list(frisch.values()) + passend, tritte=[t if t[6] not in vers else [*t[:5], round(t[5] + vers[t[6]], 3), t[6]] for t in w0['tritte']] + tritte, felder=w0['felder'] + [[round(q, 2) for q in f_] for f_ in felder], wege=w0['wege'] + [np.round(c[::6], 1).tolist() for c in wege], pfade=w0['pfade'] + [np.round(np.vstack([c[:-1:3], c[-1:]]), 1).tolist() for c in pfade], kreuz=w0['kreuz'] + KREUZ, bewuchs=idx, fern=fern, seen=w0['seen'] + SEEN, innen=dict(halb=HK, obj=n_obj, wege=len(w0['wege']), poi=len(w0['poi']), **{k: v for k, v in FEST.items() if k != 'dorf'}))
json.dump(w1, open(O + '/welt.json', 'w'), separators=(',', ':'), ensure_ascii=False)
print('Höhe', h.min().round(1), h.max().round(1), 'Orte neu', len(POI), 'Objekte neu', len(obj), 'Bewuchs', len(buf) // 48, 'davon alt', n_altpfl, 'Bäume', len(FERN), 'Stämme', len(st)); q = np.abs(dh[altda]); print('Höhe im alten Gebiet geändert auf', round(100 * float((q > .02).mean()), 2), '%, größte', round(float(q.max()), 2), 'm; altes Gebiet', round(float(altda.sum()) / NK ** 2 * 100, 1), '%')
# ── Karte: der alte Teil im selben Ton ──
from PIL import Image
hs_ = gf(h, .8); gx_, gz_ = np.gradient(hs_, CELL, axis=1), np.gradient(hs_, CELL, axis=0); nl_ = 1 / np.sqrt(1 + 2.2 * (gx_ ** 2 + gz_ ** 2)); L_ = np.clip(.38 + .92 * (np.stack([-gx_ * nl_ * 1.48, nl_, -gz_ * nl_ * 1.48], -1) @ np.array([-.5, .62, -.6])), .1, 1.5)[..., None]
k = wE[..., None] * [.46, .55, .24] + wB[..., None] * [.52, .58, .27] + wD[..., None] * [.37, .34, .36] + wS[..., None] * [.48, .42, .37] + wF[..., None] * [.80, .84, .90]; k = lerp(k, np.array([.38, .46, .33]), rohr[..., None] * .7); k = lerp(k, np.array([.74, .71, .68]) + wF[..., None] * [-.18, -.12, -.03], ss(.16, .36, 1 - nl_)[..., None] * .9); k = lerp(k, k * ([.62, .66, .62] + wF[..., None] * [-.02, 0, .08]), gf(wald, 1.2)[..., None] * .8)
k = lerp(k, np.array([.56, .72, .84]), eis[..., None]); k = lerp(k, np.array([.78, .68, .36]), (acker * .55)[..., None]); k = lerp(k, np.array([.74, .62, .46]), np.maximum(ss(4.2, 2.2, dr), gf(weg, 1) * (drp > 4) * .75)[..., None]); k = k * L_; alle = cKDTree(np.vstack([wegpunkte(altp), PP])); strich = ss(2.4, 1.2, drp) * ((alle.query(flaeche)[1].reshape(N, N) * .6) % 13 < 8.5); k = lerp(k, np.array([.86, .74, .54]), (strich * .9)[..., None])
k = lerp(k, np.array([1., .42, .16]), lava[..., None]); k = lerp(k, np.array([.25, .31, .33]) + np.clip(h, -12, 0)[..., None] * .006, ss(.4, -.3, h)[..., None]); k = lerp(k, np.array([.24, .15, .09]), ss(8.4, 7.0, ds)[..., None] * .8); k = lerp(k, np.array([.95, .80, .47]), ss(6.0, 4.6, ds)[..., None]); Image.fromarray(b8(k)).save(O + '/karte.webp', quality=84, method=6)
