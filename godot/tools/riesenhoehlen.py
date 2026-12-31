"""Baut die drei Riesenhöhlen (lange Gewölbe mit Lichtschächten): Boden, Hülle, eingerechnetes Licht, Laufkarte, Bewuchs.
Aufruf: python3 tools/riesenhoehlen.py assets [name]   (braucht numpy, scipy, scikit-image)
Je Höhle: assets/hoehlen/<name>.glb (Kacheln), <name>.bin (Höhe, Abstand zur Kante, Licht) und <name>.json (Orte)"""
import sys, json, struct, zlib, numpy as np
from scipy import ndimage as nd
from scipy.interpolate import PchipInterpolator as P
from skimage.measure import marching_cubes
Z = sys.argv[1]; W, L = 150, 660; TIEF = -34.0; OBEN = 92.0
H = {
 'moosdom': dict(seed=3, decke=[(0, 20), (28, 34), (90, 58), (180, 62), (330, 66), (440, 40), (510, 24), (560, 40), (600, 56), (645, 30), (660, 24)], breit=[(0, 13), (30, 26), (90, 46), (170, 50), (330, 56), (430, 40), (510, 20), (560, 34), (605, 44), (650, 20), (660, 16)],
    boden=[(0, 38), (12, 38), (50, 26), (95, 6), (205, 7), (232, 8), (330, 4), (430, 8), (456, 8), (505, 6), (545, 9), (572, 8), (600, 5), (660, 8)], kurve=[(0, 0), (110, 10), (230, -12), (330, 4), (450, 14), (520, -4), (600, 0), (660, 0)], loch=[(6, 146, 15, 20), (2, 330, 24, 32), (0, 604, 15, 18)], kluft=[(168, 194, 'steg'), (205, 232, 'saeulen'), (368, 393, 'steg'), (546, 572, 'bruecke')], grat=[(15, 47, 1.7, 'r'), (112, 131, 1.6, 'b'), (308, 321, 1.7, 'l'), (329, 350, 1.6, 'b'), (407, 427, 1.7, 'l'), (513, 530, 1.6, 'b')], fluss=1, geheim=[(68, 1, 'kammer'), (258, 1, 'gang'), (440, 1, 'kammer'), (482, 1, 'kammer')],
    himmel=(1.55, 1.78, 2.0), sonne=(3.6, 3.3, 2.7), fels=(.30, .29, .26), moos=(.13, .20, .05), gruen=1.0, tiefe=(.25, 1.0, .95), grund=.34, lampe=(1.0, .64, .28), bogen=[(176, 34, 4.0), (286, 44, 5.0), (380, 34, 3.6)], pfeiler=[(-34, 262, 4.5), (33, 366, 4.0)]),
 # unter dem Moosdom: wer mit der Brücke abstürzt, sucht sich hier durch Spalten und niedrige Tunnel den Weg nach oben
 'moosgrund': dict(seed=8, ende=304, rau=.42, decke=[(0, 34), (34, 30), (52, 7.5), (74, 7.5), (90, 22), (112, 24), (128, 7.5), (150, 7.5), (168, 24), (206, 24), (222, 7.5), (242, 7.5), (252, 20), (280, 18), (304, 12), (660, 12)], breit=[(0, 14), (24, 17), (50, 5.8), (76, 5.8), (94, 18), (112, 19), (128, 5.8), (150, 5.8), (170, 19), (206, 19), (222, 5.8), (242, 5.8), (254, 16), (280, 13), (304, 9), (660, 9)],
    boden=[(0, 3), (40, 2), (90, 2), (125, 4), (200, 8), (250, 16), (285, 24), (304, 26), (660, 26)], kurve=[(0, 0), (30, 0), (64, -24), (98, -12), (140, 20), (164, 14), (214, 14), (250, -14), (270, -8), (304, 0), (660, 0)], schl=0.0, loch=[(0, 18, 8, 10)], kluft=[(182, 202, 'saeulen')], grat=[(97, 110, 1.5, 'b')], fluss=0, geheim=[(86, 1, 'kammer'), (162, -1, 'kammer')],
    himmel=(1.3, 1.7, 1.8), sonne=(2.6, 2.6, 2.2), fels=(.28, .28, .27), moos=(.11, .18, .06), gruen=.07, tiefe=(.25, 1.0, .95), grund=.36, lampe=(1.0, .58, .24)),
 # enge, hohe Schlucht in Schlangenlinien, dazwischen runde Kammern
 'nebelgrund': dict(seed=9, decke=[(0, 20), (30, 44), (80, 60), (125, 50), (188, 58), (235, 66), (285, 62), (330, 46), (405, 66), (450, 58), (505, 50), (605, 50), (645, 36), (660, 30)], breit=[(0, 14), (30, 20), (80, 15), (112, 27), (150, 25), (188, 25), (235, 15), (262, 23), (285, 20), (330, 27), (356, 27), (405, 16), (428, 29), (450, 16), (505, 27), (545, 29), (605, 40), (650, 20), (660, 18)],
    boden=[(0, 40), (12, 40), (40, 30), (100, 10), (150, 11), (188, 12), (260, 6), (330, 12), (356, 12), (430, 5), (505, 9), (545, 10), (620, 6), (660, 8)], kurve=[(0, 0), (30, 0), (80, -34), (125, 0), (145, 6), (192, 6), (235, 36), (285, -30), (325, -4), (361, -4), (398, 24), (412, 24), (444, 22), (474, -18), (498, 0), (550, 0), (600, 0), (660, 0)], schl=2.0, loch=[(0, 116, 10, 13), (0, 262, 9, 12), (0, 428, 13, 15), (0, 606, 13, 13)], kluft=[(150, 186, 'saeulen'), (301, 317, 'steg'), (330, 356, 'bruecke'), (416, 440, 'steg'), (505, 543, 'sinkend')], grat=[(13, 38, 1.6, 'r'), (70, 84, 1.6, 'l'), (108, 124, 1.5, 'b'), (260, 270, 1.6, 'r'), (281, 291, 1.5, 'b'), (390, 406, 1.5, 'b'), (485, 500, 1.6, 'l')], fluss=0, geheim=[(60, 1, 'kammer'), (206, -1, 'gang'), (382, -1, 'kammer'), (476, 1, 'kammer'), (584, -1, 'kammer')],
    pfeiler=[(-11, 112, 2.6), (13, 268, 2.4), (17, 420, 2.4), (-19, 438, 2.2), (-24, 590, 3.6), (25, 612, 3.2), (-20, 624, 2.6)], bogen=[(96, 24, 2.6), (222, 30, 3.0), (300, 26, 2.4), (392, 28, 3.2), (464, 24, 2.6)],
    himmel=(1.35, 1.75, 1.70), sonne=(3.4, 3.7, 3.0), fels=(.30, .28, .24), moos=(.17, .18, .06), gruen=.55, tiefe=(.35, .95, .75), grund=.38, lampe=(1.0, .50, .18)),
 # niedriger Stollen, dann ein zugefrorener See unter einem langen Riss, danach steil bergan ins Licht
 'himmelsbruch': dict(seed=21, decke=[(0, 18), (30, 25), (100, 28), (172, 44), (206, 50), (275, 64), (340, 54), (392, 44), (470, 32), (560, 38), (612, 40), (645, 28), (660, 24)], breit=[(0, 13), (30, 21), (100, 24), (172, 30), (206, 36), (275, 60), (340, 46), (366, 34), (392, 30), (470, 25), (520, 33), (560, 34), (612, 42), (650, 20), (660, 18)],
    boden=[(0, 26), (12, 26), (70, 8), (100, 3), (172, 8), (206, 9), (228, 8), (338, 8), (362, 11), (396, 14), (470, 30), (516, 34), (564, 35), (612, 37), (660, 39)], kurve=[(0, 0), (30, 0), (100, -26), (168, -20), (210, -20), (275, 0), (362, 22), (396, 22), (470, -12), (516, -6), (564, -6), (610, 0), (660, 0)], schl=5.0, loch=[(0, 278, 10, 60), (0, 614, 15, 15)], kluft=[(172, 206, 'saeulen'), (366, 392, 'steg'), (474, 488, 'steg'), (520, 560, 'sinkend')], grat=[(14, 34, 1.7, 'l'), (90, 107, 1.6, 'r'), (144, 167, 1.5, 'b'), (411, 427, 1.6, 'b')], fluss=0, see=(222, 342, 8.0), geheim=[(60, 1, 'kammer'), (134, -1, 'kammer'), (464, -1, 'gang'), (498, 1, 'kammer'), (586, 1, 'kammer')],
    pfeiler=[(-32, 246, 4.6), (30, 258, 3.4), (-26, 292, 3.2), (38, 306, 5.2), (-34, 322, 4.0), (20, 326, 2.8), (-22, 600, 3.4), (24, 622, 3.8)], bogen=[(430, 20, 2.4)],
    himmel=(1.35, 1.75, 2.3), sonne=(3.3, 3.5, 3.6), fels=(.27, .32, .38), moos=(.55, .62, .70), gruen=.7, tiefe=(.25, .75, 1.25), grund=.30, lampe=(1.0, .68, .36))}
def rauschen(form, zelle, r, okt=1):
    o = np.zeros(form, np.float32); g = 0
    for k in range(okt):
        c = zelle / 2 ** k; k_ = r.random([int(n / c) + 4 for n in form]).astype(np.float32) * 2 - 1
        ko = np.meshgrid(*[np.arange(n, dtype=np.float32) / c + 1 for n in form], indexing='ij'); o += nd.map_coordinates(k_, ko, order=2, mode='nearest') * .55 ** k; g += .55 ** k
    return o / g * 1.6
def glatt(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def bau(name, c):
    r = np.random.default_rng(c['seed']); K = {k: P(*zip(*c[k])) for k in ('decke', 'breit', 'boden', 'kurve')}; mitte = lambda z: W / 2 + K['kurve'](np.clip(z, 0, L))
    zz = np.arange(L + 1, dtype=np.float32); weg = mitte(zz) + c.get('schl', 9) * np.sin(zz * .031 + c['seed']) * glatt(24, 70, zz) * glatt(650, 590, zz)
    for a, b, _ in c['kluft']: weg += (np.interp((a + b) / 2, zz, weg) - weg) * glatt(26, 10, np.abs(zz - (a + b) / 2) - (b - a) / 2)
    for a, b, art in c['kluft']:       # ein Steg läuft schnurgerade
        if art == 'steg': i_ = np.arange(a - 5, b + 6); weg[i_] = np.interp(i_, [a - 5, b + 5], [weg[a - 5], weg[b + 5]])
    # ── Boden, 1-m-Raster ──
    x, z = np.meshgrid(np.arange(W + 1, dtype=np.float32), zz, indexing='ij'); mz = mitte(z); wz = K['breit'](z); u = np.abs(x - mz) / wz; dw = np.abs(x - weg[None, :]) / np.sqrt(1 + np.gradient(weg)[None, :] ** 2); pfad = np.exp(-(dw / 6.5) ** 4)
    n1 = rauschen(x.shape, 26, r, 4); n2 = rauschen(x.shape, 9, r, 3); f = K['boden'](z) + (np.clip(u, 0, 1.5) ** 2.6 * 11 + n1 * 3.8 + n2 * .9) * (1 - pfad) + n2 * .14
    for hx, hz, rx, rz in c['loch']:       # bemooster Hügel im Licht, seitlich vom Weg
        sx = mitte(hz) + hx; s = 1 if np.interp(hz, zz, weg) < sx else -1; f += 11 * np.exp(-(((x - sx - s * rx * .62) / (rx * .62)) ** 2 + ((z - hz) / (rz * .75)) ** 2)) * (1 - pfad)
    st = 1.55; q = f / st + rauschen(x.shape, 34, r) * .5; t = np.floor(q); tr = (t + glatt(.62, .98, q - t)) * st - (q - f / st) * st; f = f + (tr - f) * .85 * (1 - pfad) * glatt(.5, 1.6, n1 * 1.4 + 1.4)
    fl = None
    if c['fluss']:
        fx = mitte(z) + K['breit'](z) * .52 * np.sin(z * .0125 + 1.2 + c['seed']); fd = np.abs(x - fx); y_fl = K['boden'](z) - 1.9; aus = glatt(60, 90, z) * glatt(640, 600, z)
        for a, b, _ in c['kluft']: aus *= glatt(4, 16, np.abs(z - (a + b) / 2) - (b - a) / 2)
        f += (np.minimum(f, y_fl - .9 + .11 * np.maximum(fd - 2.2, 0) ** 2) - f) * aus * glatt(13, 7, fd); fl = [[float(mitte(q) + K['breit'](q) * .52 * np.sin(q * .0125 + 1.2 + c['seed'])), float(K['boden'](q) - 1.9), float(q)] for q in range(70, 632, 4)]
    if c.get('see'):      # glatte Eisfläche, an den Ufern steigt der Boden an
        z0, z1, ys = c['see']; f += (ys - f) * glatt(.86, .66, u) * glatt(z0, z0 + 14, z) * glatt(z1, z1 - 14, z)
    kl = np.zeros_like(f)
    for a, b, _ in c['kluft']:
        ra = 2.6 * rauschen(x.shape, 7, r, 2) * (1 - pfad); kl = np.maximum(kl, glatt(-1.0, .2, (b - a) / 2 - np.abs(z - (a + b) / 2) + ra))
    f = f + (TIEF + 3 * n2 - f) * kl
    # ── Schmale Stellen: Grate und Simse, daneben geht es hinab; auf der anderen Seite des Simses steht die Wand ──
    quer = (x - weg[None, :]) / np.sqrt(1 + np.gradient(weg)[None, :] ** 2); wb = K['boden'](z) + .0
    for a, b, hw, wo in c.get('grat', []):
        lae = glatt(-1.2, 1.4, (b - a) / 2 - np.abs(z - (a + b) / 2) + .8 * n2); ab = np.abs(quer); ra = hw + .35 + .35 * np.maximum(rauschen(x.shape, 5, r, 2), -.6)
        f += (wb + n2 * .10 - f) * glatt(ra + 1.2, ra + .3, ab) * lae
        for s_, k_ in ((-1, 'l'), (1, 'r')):
            hin = glatt(ra + .1, ra + 1.1, quer * s_) * lae
            f = f + (TIEF + 3 * n2 - f) * hin if wo in (k_, 'b') else f + np.minimum(7.5, 3.2 * np.maximum(quer * s_ - ra, 0)) * glatt(ra + .1, ra + 1.2, quer * s_) * lae * (1 + .3 * n1)
    # ── Hülle als Abstandsfeld, 2-m-Raster ──
    V = 2.0; nx, ny, nz = int(W / V) + 1, int((OBEN - TIEF) / V) + 1, int(L / V) + 6; X, Y, ZZ = np.meshgrid(np.arange(nx) * V, TIEF + np.arange(ny) * V, np.arange(nz) * V - 4, indexing='ij'); X = X.astype(np.float32); Y = Y.astype(np.float32); ZZ = ZZ.astype(np.float32)
    zc = np.clip(ZZ, 0, L); b0 = K['breit'](zc); yb = K['boden'](zc); hc = K['decke'](zc) * .98; g3 = rauschen(X.shape, 11, r, 3); g4 = rauschen(X.shape, 4.5, r, 2)
    uu = np.abs(X - mitte(zc)) / b0; vv = np.maximum(Y - yb, 0) / hc; d = ((uu ** 1.75 + vv ** 1.55) ** .6 - 1) * np.minimum(b0, hc) * .85
    d += (g3 * 3.4 + np.abs(g4) * 1.5) * c.get('rau', 1.0); rip = np.sin((X * .5 + ZZ * .33) * .9 + g3 * 5) * glatt(.25, .9, vv); d += rip * .9 * c.get('rau', 1.0)     # Rippen und Zapfen unter der Decke
    # Felspfeiler vom Boden bis zur Decke und Bögen hoch über dem Weg
    for px, pz, ra_ in c.get('pfeiler', []): px = float(mitte(pz)) + px; d = np.maximum(d, ra_ * (.8 + 1.1 * np.clip(2 * vv - 1, -1, 1) ** 2) + g4 * 1.1 - np.hypot(X - px, ZZ - pz))
    for bz, bh_, ra_ in c.get('bogen', []): d = np.maximum(d, ra_ * (.8 + .7 * np.clip(uu, 0, 1.3) ** 2) + g4 * 1.3 + g3 * .8 - np.hypot(Y - yb - bh_ * (1 - .55 * np.clip(uu, 0, 1.4) ** 2), (ZZ - bz - 3 * np.sin(uu * 2)) * 1.1))
    d = np.maximum(d, -ZZ)
    if 'ende' in c: d = np.maximum(d, ZZ - c['ende'])
    for hx, hz, rx, rz in c['loch']:
        e = (np.sqrt(((X - mitte(hz) - hx) / rx) ** 2 + ((ZZ - hz) / rz) ** 2) - 1) * min(rx, rz) + g3 * 2.6 + np.abs(g4) * 1.2 - (Y - 60) * .05; e = np.maximum(e, (yb + 14) - Y); d = np.minimum(d, e)
    # ── Geheimgänge: abseits durch den Fels, vorn mit einem Pfropfen verschlossen, der eine Spur zu hell ist ──
    geh = []; dm = d.copy()
    def in_d(px, py, pz): return float(nd.map_coordinates(dm, [[px / V], [(py - TIEF) / V], [(pz + 4) / V]], order=1, mode='nearest')[0])
    def anschluss(q, s):
        x0 = float(np.interp(q, zz, weg)); y0 = float(f[int(round(x0)), int(q)]); px = x0
        while 4 < px < W - 4 and in_d(px, y0 + 3.2, q) < 1.0: px += s * .5
        return x0, y0, px
    def strecke(P0, P1):
        a, b = np.array(P0, float), np.array(P1, float); ab = b - a; t = np.clip(((x - a[0]) * ab[0] + (z - a[2]) * ab[2]) / max(1e-6, ab[0] ** 2 + ab[2] ** 2), 0, 1); return np.hypot(x - a[0] - t * ab[0], z - a[2] - t * ab[2]), a[1] + t * ab[1]
    def rohr(P0, P1, ra_):
        a, b = np.array(P0, float) + [0, 1.9, 0], np.array(P1, float) + [0, 1.9, 0]; ab = b - a; t = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1] + (ZZ - a[2]) * ab[2]) / (ab ** 2).sum(), 0, 1); return np.sqrt((X - a[0] - t * ab[0]) ** 2 + (Y - a[1] - t * ab[1]) ** 2 + (ZZ - a[2] - t * ab[2]) ** 2) - ra_
    def graben(P0, P1, br):
        nonlocal f
        q_, h_ = strecke(P0, P1); f = f + (h_ + n2 * .1 - f) * glatt(br + 2.6, br, q_)
    nah_ = lambda q, m: any(a - m < q < b + m for a, b, _ in c['kluft']); plan = c['geheim']
    for q, s, art in plan:
        assert not nah_(q, 9), q
        x0, y0, xw = anschluss(q, s); y1 = y0 + 1.2; innen = xw + s * 9.0; assert 9 < innen < W - 9, (name, q, s, innen)
        ends = [(q, x0, y0, xw)]; graben((x0 + s * 5, y0, q), (xw, y1, q), 2.6)
        if art == 'gang':
            q2 = q + 44; assert not nah_(q2, 9), q2
            x2, y2, xv = anschluss(q2, s); y3 = y2 + 1.2; aussen_ = max(innen * s, (xv + s * 9) * s) * s; aussen_ = float(np.clip(aussen_, 7, W - 7)); ends.append((q2, x2, y2, xv)); graben((x2 + s * 5, y2, q2), (xv, y3, q2), 2.6)
            pkt = [(xw - s * 3, y1, q), (aussen_, y1 + .3, q + 5), (aussen_, y3 + .3, q2 - 5), (xv - s * 3, y3, q2)]; mitte_ = [aussen_, (y1 + y3) / 2 + .3, q + 22]
        else: pkt = [(xw - s * 3, y1, q), (innen, y1 + .2, q)]; mitte_ = [innen + s * 1.0, y1 + .2, q]
        for a_, b2 in zip(pkt[:-1], pkt[1:]): graben(a_, b2, 2.8); d = np.minimum(d, rohr(a_, b2, 3.1) + g4 * .5)
        q_ = np.hypot(x - mitte_[0], z - mitte_[2]); f = f + (mitte_[1] + n2 * .1 - f) * glatt(9.5, 6.5, q_); d = np.minimum(d, (np.sqrt(((X - mitte_[0]) / 7.5) ** 2 + ((Y - mitte_[1] - 1.5) / 6) ** 2 + ((ZZ - mitte_[2]) / 7.5) ** 2) - 1) * 6 + g4 * .8)
        geh.append({'art': art, 'raum': mitte_, 'tuer': [[e_[3] + s * .4, e_[2] + 1.2, e_[0]] for e_ in ends], 's': s})
    # ── Wasserfälle: brechen hoch oben aus der Wand und stürzen in die Abgründe ──
    fal = []
    for a, b, art in c['kluft'] + [(a, b, wo) for a, b, _, wo in c.get('grat', [])]:
        for s_ in (-1, 1):
            if (art == 'l' and s_ > 0) or (art == 'r' and s_ < 0): continue
            for q in np.linspace(a + 3, b - 3, 2 if b - a < 24 else 3)[int(r.integers(0, 2)):]:
                q = float(q + r.uniform(-1.5, 1.5)); x0 = float(mitte(q) + s_ * K['breit'](q) * r.uniform(.70, .86)); y0 = float(K['boden'](q))
                if abs(x0 - np.interp(q, zz, weg)) < 7 or in_d(x0, y0, q) > -.5: continue
                y1 = y0
                while y1 < 80 and in_d(x0, y1, q) < 0: y1 += .7
                if y1 < 78 and y1 - y0 > 4: fal.append([round(x0, 2), round(y1 + .6, 2), round(q, 2), TIEF + 6, round(float(r.choice([1.2, 2.0, 3.4, 5.0])), 1), s_])
    v, tri, _, _ = marching_cubes(d, 0.0, spacing=(V, V, V)); v += np.array([0, TIEF, -4]); G = np.stack(np.gradient(d, V), -1)
    def lies(a, p, o=1): return nd.map_coordinates(a, [p[:, 0] / V, (p[:, 1] - TIEF) / V, (p[:, 2] + 4) / V], order=o, mode='nearest')
    nh = -np.stack([lies(G[..., i], v) for i in range(3)], -1); nh /= np.linalg.norm(nh, axis=1, keepdims=True) + 1e-9
    fb = lambda px, pz: nd.map_coordinates(f, [np.clip(px, 0, W), np.clip(pz, 0, L)], order=1, mode='nearest')
    k_ = v[tri].mean(1); tri = tri[(k_[:, 1] > fb(k_[:, 0], k_[:, 2]) - 5) & (k_[:, 1] < OBEN - 3) & (k_[:, 2] < L + 3)]
    a, b_, e_ = v[tri[:, 0]], v[tri[:, 1]], v[tri[:, 2]]; um = (np.cross(b_ - a, e_ - a) * nh[tri[:, 0]]).sum(1) < 0; tri[um] = tri[um][:, ::-1]
    be, tri = np.unique(tri, return_inverse=True); tri = tri.reshape(-1, 3); v, nh = v[be].astype(np.float32), nh[be].astype(np.float32)
    # ── Trittsäulen und Brücke ──
    sae, seg = [], []; wx = lambda q: float(np.interp(q, zz, weg)); hoe = lambda q: float(fb(np.array([wx(q)]), np.array([q]))[0])
    for ki, (a, b, art) in enumerate(c['kluft']):
        ha, hb = hoe(a - 4), hoe(b + 4); x0 = wx((a + b) / 2)
        if art == 'bruecke':
            n = 9; l = (b - a + 3.0) / n
            for i in range(n): q = (i + .5) / n; seg.append([x0, ha + (hb - ha) * q + 1.1 * np.sin(np.pi * q), a - 1.5 + (i + .5) * l, 2.3, l / 2, ki])
        if art == 'steg':      # schmaler Hängesteg aus Planken, hängt in der Mitte durch
            n = int((b - a + 3) / .62); l = (b - a + 3.0) / n
            for i in range(n): q = (i + .5) / n; zq = a - 1.5 + (i + .5) * l; seg.append([wx(zq), ha + (hb - ha) * q - 1.0 * np.sin(np.pi * q) + .05, zq, 1.05, l / 2, ki])
            continue
        off = 0.0 if art != 'bruecke' else 11.0; zp = a - .2; i = 0; s = 1
        while True:       # Säulen im Zickzack; neben der Brücke liegt der Weg für danach
            ra_ = float(r.uniform(2.0, 2.6)); luecke = float(r.uniform(2.5, 3.2)); q = zp + luecke + ra_
            if q + ra_ + 1.6 > b: break
            sae.append([x0 + off + s * float(r.uniform(.4, 1.5)), ha + (hb - ha) * (q - a) / (b - a) + float(r.uniform(-.3, .5)), q, ra_, 1 if art == 'sinkend' and i % 2 == 1 else 0]); zp = q + ra_; s = -s; i += 1
        # die letzte Lücke darf nicht zu weit sein
        if b - zp > 3.6: sae.append([x0 + off, hb + .1, (zp + b) / 2 , max(1.1, (b - zp) / 2 - 1.2), 0])
        # abseits: zwei Säulen zu einer versteckten Truhe
        if art != 'bruecke' and len(sae) > 2: m = sae[-3]; sx = -1 if m[0] > x0 else 1; sae.append([m[0] + sx * (m[3] + 5.0), m[1] + .3, m[2] + .5, 2.1, 0]); sae.append([m[0] + sx * (m[3] + 12.3), m[1] + .8, m[2] + 1.0, 2.8, 2])
    def saeule(px, py, pz, ra_, sd):
        rr = np.random.default_rng(int(px * 97 + pz * 13) + sd); n, m = 28, 16; w = np.arange(n) / n * 2 * np.pi; hoch = py - TIEF + 2; vs = [[px, py + .06, pz]]; ph = rr.uniform(0, 6, 3)
        ringe = [(0, .45), (0, .85), (-.12, 1.0), (-.6, 1.08), (-1.5, 1.0)] + [(-1.5 - (hoch - 1.5) * (j / (m - 5)) ** 1.25, 1.0 + .75 * (j / (m - 5)) + .10 * np.sin(j * 2.3)) for j in range(1, m - 4)]
        for y, s_ in ringe:
            au = 1 + (.07 * np.sin(3 * w + ph[0]) + .05 * np.sin(5 * w + ph[1] + y * .3) + .03 * np.sin(9 * w + ph[2] + y)) * min(1, abs(y) * .5 + .4)
            for i in range(n): vs.append([px + np.cos(w[i]) * ra_ * s_ * au[i], py + y, pz + np.sin(w[i]) * ra_ * s_ * au[i]])
        t = [[0, 1 + (i + 1) % n, 1 + i] for i in range(n)]
        for j in range(len(ringe) - 1):
            for i in range(n): p, q = 1 + j * n + i, 1 + j * n + (i + 1) % n; t += [[p, q, p + n], [q, q + n, p + n]]
        return np.array(vs, np.float32), np.array(t)
    def platte(px, py, pz, hb, hl, sd):
        rr = np.random.default_rng(sd + 5); n = 9; gx, gy = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, 5), indexing='ij'); vs = []; ph = rr.uniform(0, 6, 4)
        for y in (0, -1.0): vs += [[a_ * hb * (1 + .05 * np.sin(b_ * 4 + ph[0])), y - (.10 * abs(a_) ** 6 if y == 0 else -.25 * abs(a_) ** 2 + .15 * np.sin(b_ * 5 + ph[1])), b_ * hl * 1.0] for a_, b_ in zip(gx.ravel(), gy.ravel())]
        t = []; o = n * 5
        for i in range(n - 1):
            for j in range(4): p = i * 5 + j; t += [[p, p + 1, p + 5], [p + 1, p + 6, p + 5], [o + p, o + p + 5, o + p + 1], [o + p + 1, o + p + 5, o + p + 6]]
        rand = [i * 5 for i in range(n)] + [(n - 1) * 5 + j for j in range(1, 5)] + [i * 5 + 4 for i in range(n - 2, -1, -1)] + [j for j in range(3, 0, -1)]
        for i in range(len(rand)): p, q = rand[i], rand[(i + 1) % len(rand)]; t += [[p, q, o + p], [q, o + q, o + p]]
        vs = np.array(vs, np.float32); t = np.array(t); return vs[t].reshape(-1, 3), np.arange(len(t) * 3).reshape(-1, 3)      # harte Kanten
    def normalen(v, t):
        n = np.zeros_like(v); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); [np.add.at(n, t[:, i], fn) for i in range(3)]; return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)
    def aussen(v, t, m):    # Dreiecke nach außen drehen
        fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); k = (fn * (v[t].mean(1) - m)).sum(1) < 0; t[k] = t[k][:, ::-1]; return t
    # ── Bodennetz ──
    gz, gx = np.gradient(f, axis=1), np.gradient(f, axis=0); nb = np.stack([-gx, np.ones_like(f), -gz], -1); nb /= np.linalg.norm(nb, axis=-1, keepdims=True)
    # ── Licht: Strahlen vom Punkt aus durchs Raster, Himmel durch die Schächte, zwei Abpraller ──
    fv = fb(X[:, 0, :].ravel(), np.clip(ZZ[:, 0, :].ravel(), 0, L)).reshape(nx, 1, nz); fest = (d > 0) | (Y < fv - .5)
    for s in sae: fest |= ((X - s[0]) ** 2 + (ZZ - s[2]) ** 2 < s[3] ** 2) & (Y < s[1] - 1)
    leer = np.zeros(fest.shape + (3,), np.float32); sonr = np.array([.16, 1.0, -.22]); sonr /= np.linalg.norm(sonr)
    def strahlen(p, richt, glut):
        o = np.zeros((len(p), 3), np.float32); q = p.copy(); idx = np.arange(len(p)); aus_ = np.zeros(len(p), bool)
        for i in range(90):
            q = q + richt * (1.6 if i < 8 else 2.4); ix = (q[:, 0] / V + .5).astype(int); iy = ((q[:, 1] - TIEF) / V + .5).astype(int); iz = ((q[:, 2] + 4) / V + .5).astype(int)
            hi = iy >= ny - 2; ende = (iz >= nz - 2) & ~hi; weg_ = hi | ende | (ix < 0) | (ix >= nx) | (iz < 0) | (iy < 0)
            if hi.any(): o[idx[hi]] = np.array(c['himmel']) * 1.0; aus_[idx[hi]] = True
            if ende.any(): o[idx[ende]] = np.array(c['himmel']) * .9
            b = ~weg_; tr_ = np.zeros(len(q), bool); tr_[b] = fest[ix[b], iy[b], iz[b]]
            if glut is not None and tr_.any(): o[idx[tr_]] = glut[ix[tr_], iy[tr_], iz[tr_]]
            k = b & ~tr_; q, richt, idx = q[k], richt[k], idx[k]
            if len(q) == 0: break
        return o, aus_
    def licht(p, n, nst, glut, rr, kugel=False):
        o = np.zeros_like(p); pp = p + n * 2.4
        for i in range(nst):
            w = rr.normal(size=p.shape); w /= np.linalg.norm(w, axis=1, keepdims=True) + 1e-9; ri = w if kugel else n * 1.02 + w; ri /= np.linalg.norm(ri, axis=1, keepdims=True) + 1e-9; o += strahlen(pp, ri.astype(np.float32), glut)[0]
        return o / nst
    def sonne(p, n, rr, kugel=False):
        o = np.zeros(len(p))
        for i in range(10): ri = sonr + rr.normal(size=3) * .035; ri /= np.linalg.norm(ri); o += strahlen(p + n * 2.4, np.repeat(ri[None].astype(np.float32), len(p), 0), None)[1]
        return (o / 10 * (.6 if kugel else np.clip((n * sonr).sum(1), 0, 1)))[:, None] * np.array(c['sonne'])
    fi = np.arange((W + 1) * (L + 1)).reshape(W + 1, L + 1); drin = lies(d, np.stack([x.ravel(), np.maximum(f.ravel() + 1.5, TIEF), z.ravel()], -1)).reshape(f.shape) < 6
    pb = np.stack([x, f, z], -1).reshape(-1, 3).astype(np.float32); nbf = nb.reshape(-1, 3).astype(np.float32); an = np.nonzero(drin.ravel())[0]; grob = an[((an // (L + 1)) % 2 == 0) & ((an % (L + 1)) % 2 == 0)]
    rr = np.random.default_rng(1); pg, ng = np.concatenate([pb[grob], v]), np.concatenate([nbf[grob], nh]); alb = np.concatenate([np.repeat([c['moos']], len(grob), 0), np.repeat([c['fels']], len(v), 0)]) * 1.15
    e0 = licht(pg, ng, 20, None, rr) + sonne(pg, ng, rr); e = e0
    def ablage(e):
        g = np.zeros(fest.shape + (3,), np.float32); w = np.zeros(fest.shape, np.float32); i = [(pg[:, 0] / V + .5).astype(int).clip(0, nx - 1), ((pg[:, 1] - TIEF) / V + .5).astype(int).clip(0, ny - 1), ((pg[:, 2] + 4) / V + .5).astype(int).clip(0, nz - 1)]
        np.add.at(g, tuple(i), (e * alb).astype(np.float32)); np.add.at(w, tuple(i), 1); s = nd.uniform_filter(w, 3); return np.stack([nd.uniform_filter(g[..., k], 3) / (s + 1e-6) * (s > 1e-6) for k in range(3)], -1)
    for _ in range(2): glut = ablage(e); e = e0 + licht(pg, ng, 14, glut, rr)
    # Licht glätten: Boden auf dem Raster, Hülle über die Nachbarn
    eb = np.zeros((W // 2 + 1, L // 2 + 1, 3)); we = np.zeros(eb.shape[:2]); gi = (grob // (L + 1) // 2, grob % (L + 1) // 2); eb[gi] = e[:len(grob)]; we[gi] = 1
    eb = np.stack([nd.gaussian_filter(eb[..., k], .8) / (nd.gaussian_filter(we, .8) + 1e-3) for k in range(3)], -1); eB = np.stack([nd.map_coordinates(eb[..., k], [x / 2, z / 2], order=1, mode='nearest') for k in range(3)], -1)
    eh = e[len(grob):]
    for _ in range(3):
        s, w = np.zeros_like(eh), np.zeros(len(eh))
        for i, j in ((0, 1), (1, 2), (2, 0)):
            for p_, q_ in ((i, j), (j, i)): np.add.at(s, tri[:, p_], eh[tri[:, q_]]); np.add.at(w, tri[:, p_], 1)
        eh = eh * .4 + s / np.maximum(w, 1)[:, None] * .6
    # Luftlicht für Figuren und Pflanzen
    pl = np.stack([x[::2, ::2], np.maximum(f[::2, ::2], -8) + 1.4, z[::2, ::2]], -1).reshape(-1, 3).astype(np.float32); hoch_ = np.repeat(np.array([[0, .001, 0]], np.float32), len(pl), 0); li = licht(pl, hoch_, 18, glut, rr, True) * .9 + sonne(pl, hoch_, rr, True) * .55
    li = np.stack([nd.gaussian_filter(li[:, k].reshape(W // 2 + 1, L // 2 + 1), 1.0) for k in range(3)], -1)
    # ── Laufkarte ──
    dk = np.full(f.shape, 99.0)
    for y in (1.2, 2.6): dk = np.minimum(dk, -lies(d, np.stack([x.ravel(), np.maximum(f.ravel() + y, TIEF), z.ravel()], -1)).reshape(f.shape))
    geht = (nb[..., 1] > .70) & (f > -6) & (dk > 1.0) & (z > 3) & (z < L - 2); geht = nd.binary_closing(nd.binary_opening(geht), iterations=1) & (f > -6) & (dk > .8)
    for a, b, hw, _ in c.get('grat', []): geht |= (np.abs(quer) < hw + .15) & (z >= a - 1) & (z <= b + 1) & (f > -6) & (dk > .6)
    la, _ = nd.label(geht); gut = np.unique([la[int(round(weg[q])), q] for q in range(6, L - 4) if geht[int(round(weg[q])), q]]); geht = np.isin(la, gut)
    sdf = nd.distance_transform_edt(geht) - nd.distance_transform_edt(~geht); sdf = np.where(sdf > 0, sdf - .5, sdf + .5)
    fehlt = [q for q in range(6, c.get('ende', L) - 4) if not geht[int(round(weg[q])), q] and not any(a - 2 <= q <= b + 2 for a, b, _ in c['kluft'])]
    # ── Laternen am Weg: abwechselnd links und rechts, immer auch vor und hinter einem Abgrund; ihr Schein wird eingerechnet ──
    lat = []; qs = sorted([q for q in range(14, c.get('ende', L) - 10, 19) if not any(a - 8 < q < b + 8 for a, b, _ in c['kluft']) and not any(a - 4 < q < b + 4 for a, b, _, _ in c.get('grat', []))] + [q for a, b, _, _ in c.get('grat', []) for q in (a - 3, b + 3)] + [q for a, b, _ in c['kluft'] for q in (a - 4, b + 4)]); qs = [q for i_, q in enumerate(qs) if i_ == 0 or q - qs[i_ - 1] > 3]; s_ = 1
    for q in qs:
        for ab in (3.0 * s_, -3.0 * s_, 2.3 * s_, -2.3 * s_, 1.8 * s_):
            lx = float(weg[q]) + ab
            if sdf[int(round(lx)), q] > .9: lat.append([lx, float(fb(np.array([lx]), np.array([q]))[0]), q, 1 if ab > 0 else -1]); break
        s_ = -s_
    lf = np.array(c['lampe'])
    def warm(p, n=None):
        o = np.zeros((len(p), 3), np.float32)
        for lx, ly, lz, ls in lat:
            k = np.nonzero(np.abs(p[:, 2] - lz) < 13)[0]; v_ = np.array([lx - ls * .35, ly + 2.0, lz]) - p[k]; e_ = np.linalg.norm(v_, axis=1); m = .7 if n is None else np.clip(.3 + .7 * (n[k] * v_).sum(1) / (e_ + 1e-6), 0, 1)
            o[k] += (2.3 * m / (1 + (e_ / 2.6) ** 2) * glatt(13, 7, e_))[:, None] * lf
        return o + (np.exp(-np.maximum(p[:, 1] + 26, 0) / 11) * 1.15)[:, None] * np.array(c['tiefe'])       # das Wasser unten leuchtet
    # ── Ausgabe: Netze ──
    meshes = []
    # Echte Höhlen haben tausendfache Helligkeitsunterschiede, ein Handybild nicht: Schatten anheben, Reihenfolge behalten
    def ton(e):
        l = np.maximum(e @ np.array([.3, .5, .2]), 1e-5)[..., None]; h = np.array(c['himmel']); h = h / h.mean(); b = c.get('grund', .33); return np.clip(e / l, .5, 1.6) * .92 * l ** .42 + b * h
    def farbe(e, moos, p=None, n=None): return np.concatenate([np.sqrt(np.clip((ton(e) + (0 if p is None else warm(p, n))) / 4, 0, 1)), moos[:, None]], 1)
    B = 33
    for i0 in range(0, W, B):
        for j0 in range(0, L, B):
            i1, j1 = min(W, i0 + B), min(L, j0 + B); ii = fi[i0:i1 + 1, j0:j1 + 1]; dr = drin[i0:i1 + 1, j0:j1 + 1]; a, b, e_, g = ii[:-1, :-1], ii[1:, :-1], ii[:-1, 1:], ii[1:, 1:]; m = (dr[:-1, :-1] | dr[1:, 1:]).ravel()
            t = np.concatenate([np.stack([a, e_, b], -1).reshape(-1, 3)[m], np.stack([b, e_, g], -1).reshape(-1, 3)[m]])
            if len(t) == 0: continue
            u_, t = np.unique(t, return_inverse=True); t = t.reshape(-1, 3); mo = np.clip(.5 + .5 * n1.ravel()[u_] + .6 * (np.sqrt(eB.reshape(-1, 3)[u_].mean(1)) - .35), 0, 1) * (1 - .55 * pfad.ravel()[u_]); meshes.append((f'boden_{i0}_{j0}', pb[u_], nbf[u_], farbe(eB.reshape(-1, 3)[u_], mo, pb[u_], nbf[u_]), t))
    ka = np.floor(v[tri].mean(1)[:, 2] / 60).astype(int); sei = v[tri].mean(1)[:, 0] > mitte(v[tri].mean(1)[:, 2])
    for q in np.unique(ka):
        for s in (0, 1):
            t = tri[(ka == q) & (sei == s)]
            if len(t): u_, t = np.unique(t, return_inverse=True); t = t.reshape(-1, 3); meshes.append((f'wand_{q}_{s}', v[u_], nh[u_], farbe(eh[u_], np.clip(.35 * glatt(8, 0, v[u_][:, 1] - fb(v[u_][:, 0], v[u_][:, 2])), 0, 1), v[u_], nh[u_]), t))
    lig = lambda p: np.stack([nd.map_coordinates(li[..., k], [p[:, 0] / 2, p[:, 2] / 2], order=1, mode='nearest') for k in range(3)], -1)
    for i, s in enumerate(sae):
        vs, t = saeule(*s[:4], i); t = aussen(vs, t, np.array([s[0], 0, s[2]]) * [1, 0, 1] + np.array([0, 0, 0]) if 0 else np.array([s[0], s[1] - 14, s[2]])); n = normalen(vs, t); w3 = vs.copy(); e2 = lig(vs) * (np.clip(.75 + .5 * n[:, 1:2], .25, 1.3)) * np.exp(np.minimum(vs[:, 1:2] - s[1], 0) * .055); vs = vs - np.array([s[0], s[1], s[2]], np.float32) if s[4] == 1 else vs; meshes.append((f'saeule_{i}', vs, n, farbe(e2, np.clip(n[:, 1] * .9, 0, 1), w3, n), t))
    for i, s in enumerate(seg):
        if c['kluft'][s[5]][2] == 'steg': continue
        vs, t = platte(*s[:5], i); t = aussen(vs, t, np.array([0, -.5, 0])); n = normalen(vs, t); w_ = vs + np.array(s[:3]); meshes.append((f'bruecke_{i}', vs, n, farbe(lig(w_) * np.clip(.8 + .45 * n[:, 1:2], .3, 1.3), np.clip(n[:, 1] * .35, 0, 1), w_, n), t))
    for gi_, g_1 in enumerate(geh):
        for ti, tu in enumerate(g_1['tuer']):
            n, m = 26, 14; rq = np.random.default_rng(gi_ * 7 + ti); ph = rq.uniform(0, 6, 6); vs = []
            for j in range(m + 1):
                for i in range(n): a_, b2 = i / n * 2 * np.pi, j / m * np.pi; k = 1 + .07 * np.sin(3 * a_ + ph[0]) * np.sin(b2) + .06 * np.sin(4 * b2 + ph[1]) + .04 * np.sin(7 * a_ + 5 * b2 + ph[2]); vs.append([np.sign(np.cos(a_) * np.sin(b2)) * abs(np.cos(a_) * np.sin(b2)) ** .7 * 1.25 * k, np.cos(b2) * 4.0 * k + 1.9, np.sin(a_) * np.sin(b2) * 3.9 * k])
            t = []
            for j in range(m):
                for i in range(n): p, q = j * n + i, j * n + (i + 1) % n; t += [[p, q, p + n], [q, q + n, p + n]]
            vs = np.array(vs, np.float32); t = aussen(vs, np.array(t), np.array([0, 1.9, 0])); n_ = normalen(vs, t); vor_ = np.repeat(np.array([[tu[0] - g_1['s'] * 5, tu[1], tu[2]]]), len(vs), 0); meshes.append((f'geheim_{gi_}_{ti}', vs, n_, farbe(np.maximum(lig(vor_) * 1.5, .10) * np.array([1.1, 1.0, .86]), np.zeros(len(vs))), t))
    if c.get('see'):
        m = (np.abs(f - c['see'][2]) < .28) & drin & (z > c['see'][0] - 4) & (z < c['see'][1] + 4); m = nd.binary_dilation(m, iterations=1); ii = fi; a, b, e_, g = ii[:-1, :-1], ii[1:, :-1], ii[:-1, 1:], ii[1:, 1:]; m = (m[:-1, :-1] & m[1:, 1:] & m[1:, :-1] & m[:-1, 1:]).ravel()
        t = np.concatenate([np.stack([a, e_, b], -1).reshape(-1, 3)[m], np.stack([b, e_, g], -1).reshape(-1, 3)[m]]); u_, t = np.unique(t, return_inverse=True); t = t.reshape(-1, 3); vs = pb[u_].copy(); vs[:, 1] = c['see'][2] + .04; n = np.repeat(np.array([[0, 1, 0]], np.float32), len(vs), 0); meshes.append(('eis_0', vs, n, farbe(eB.reshape(-1, 3)[u_], np.zeros(len(vs)), vs, n), t))
    schreib_glb(f'{Z}/hoehlen/{name}.glb', meshes)
    # ── Bewuchs: Dichte nach Licht, Platz und Entfernung vom Weg ──
    hell = np.sqrt(np.stack([nd.map_coordinates(li[..., k], [x / 2, z / 2], order=1) for k in range(3)], -1).mean(-1)); pf = {}
    def streu(art, n, dichte, gr, rand=.4):
        w = (dichte * (sdf > rand) if rand > -5 else dichte) * (f > -6) * drin; w = np.clip(w, 0, None).ravel(); i = r.choice(len(w), size=n, p=w / w.sum()); px = i // (L + 1) + r.uniform(-.5, .5, n); pz = i % (L + 1) + r.uniform(-.5, .5, n); py = fb(px, pz); po = np.stack([px, py, pz], -1); e = np.sqrt(np.clip((ton(lig(po)) + warm(po)) / 4, 0, 1)); pf[art] = [[round(float(q), 2) for q in (px[k], py[k], pz[k], r.uniform(0, 6.28), r.uniform(*gr), e[k][0], e[k][1], e[k][2])] for k in range(n)]
    g_ = c['gruen']; frei = 1 - .85 * np.exp(-(dw / 2.6) ** 4)
    if name == 'moosgrund': frei = frei * glatt(5.0, 8.5, np.hypot(x - np.interp(13, zz, weg), z - 12))
    if c.get('see'): frei = frei * ~((np.abs(f - c['see'][2]) < .4) & (z > c['see'][0] - 4) & (z < c['see'][1] + 4))
    fl_ab = 1.0 if fl is None else glatt(2.5, 5, np.abs(x - (mitte(z) + K['breit'](z) * .52 * np.sin(z * .0125 + 1.2 + c['seed']))))
    streu('gras', int(9500 * g_), hell ** 2 * frei * fl_ab * (n2 + 1.2) * (nb[..., 1] > .72), (.35, .85), -9); streu('farn', int(1300 * g_), (hell ** 1.2 + .05) * frei * fl_ab * (n1 + 1.1) * (nb[..., 1] > .7), (.5, 1.2), -9); streu('blume', int(1500 * g_ + 200), hell ** 2.5 * frei * fl_ab * (n1 > .1), (.4, .85)); streu('pilz', 420, glatt(.45, .15, hell) * frei * (n2 > .2) + 1e-6, (.7, 2.0)); streu('stein', 700, (1.2 - frei * .6) * frei * (n2 > 0) + 1e-6, (.12, .7), -9)
    baum = np.zeros_like(f)
    for hx, hz, rx, rz in c['loch']: baum += np.exp(-(((x - mitte(hz) - hx) / (rx * 1.05)) ** 2 + ((z - hz) / (rz * 1.05)) ** 2) ** 2)
    streu('baum', int(46 * max(.6, g_)), baum * (frei > 0) * (dw > 6) * fl_ab * (nb[..., 1] > .75) + 1e-9, (.55, 1.05), .8)
    ran = np.nonzero((np.abs(nh[:, 1]) < .55) & (v[:, 1] < 60) & (np.sqrt(eh.mean(1)) > .5) | (nh[:, 1] < -.5) & (np.sqrt(eh.mean(1)) > .42))[0]; ran = r.choice(ran, size=min(240, len(ran)), replace=False)
    pf['ranke'] = [[round(float(q), 2) for q in (*(v[i] + nh[i] * .3), np.arctan2(nh[i][0], nh[i][2]), r.uniform(3, 11), *np.sqrt(np.clip(ton(eh[i]) / 4, 0, 1)))] for i in ran]
    json.dump({'name': name, 'w': W, 'l': L, 'weg': [[round(float(weg[q]), 2), round(float(f[int(round(weg[q])), q]), 2), q] for q in range(4, L + 1, 4)], 'saeulen': [[round(float(q), 2) for q in s] for s in sae], 'bruecke': [[round(float(q), 2) for q in s] for s in seg], 'kluft': c['kluft'], 'grat': c.get('grat', []), 'faelle': fal, 'breit': [round(float(K['breit'](q)), 1) for q in range(0, L + 1, 10)], 'mitte': [round(float(mitte(q)), 1) for q in range(0, L + 1, 10)], 'geheim': geh, 'loch': [[round(float(mitte(b) + a), 1), b, d_, e_, round(float(fb(np.array([mitte(b) + a]), np.array([b]))[0]), 1)] for a, b, d_, e_ in c['loch']], 'fluss': fl, 'laternen': [[round(float(q), 2) for q in l_] for l_ in lat], 'pflanzen': pf, 'himmel': c['himmel']}, open(f'{Z}/hoehlen/{name}.json', 'w'), separators=(',', ':'))
    open(f'{Z}/hoehlen/{name}.bin', 'wb').write(np.array([W + 1, L + 1, W // 2 + 1, L // 2 + 1], np.int32).tobytes() + f.T.astype(np.float32).tobytes() + np.clip(sdf.T, -8, 8).astype(np.float32).tobytes() + np.clip(dk.T, -8, 8).astype(np.float32).tobytes() + (np.sqrt(np.clip((ton(li) + warm(pl).reshape(li.shape)) / 4, 0, 1)) * 255).astype(np.uint8).transpose(1, 0, 2).tobytes())
    print(name, 'Dreiecke', sum(len(m[4]) for m in meshes), 'Netze', len(meshes), 'Säulen', len(sae), 'Laternen', len(lat), 'Fälle', len(fal), 'Geheim', [bool(geht[int(round(g_['raum'][0])), int(round(g_['raum'][2]))]) for g_ in geh], 'Lücken im Weg', len(fehlt), [(q, round(float(nb[int(round(weg[q])), q, 1]), 2), round(float(dk[int(round(weg[q])), q]), 1), round(float(f[int(round(weg[q])), q]), 1)) for q in fehlt[:6]], 'Licht', [round(float(np.sqrt(eB[int(weg[q]), q].mean())), 2) for q in range(10, L, 50)], flush=True)
def schreib_glb(pfad, ms):
    js = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(ms)))}], 'nodes': [], 'meshes': [], 'accessors': [], 'bufferViews': [], 'buffers': []}; buf = bytearray()
    def puff(a, ct, ty, ziel, norm=False, mm=False):
        while len(buf) % 4: buf.append(0)
        js['bufferViews'].append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes, 'target': ziel}); buf.extend(a.tobytes()); acc = {'bufferView': len(js['bufferViews']) - 1, 'componentType': ct, 'count': len(a) if ty != 'SCALAR' else a.size, 'type': ty}
        if norm: acc['normalized'] = True
        if mm: acc['min'] = [float(q) for q in a.min(0)]; acc['max'] = [float(q) for q in a.max(0)]
        js['accessors'].append(acc); return len(js['accessors']) - 1
    for n, v, nn, fa, t in ms:
        p = {'attributes': {'POSITION': puff(v.astype(np.float32), 5126, 'VEC3', 34962, mm=True), 'NORMAL': puff(nn.astype(np.float32), 5126, 'VEC3', 34962), 'COLOR_0': puff((np.clip(fa, 0, 1) * 255 + .5).astype(np.uint8), 5121, 'VEC4', 34962, True)}, 'indices': puff(t.astype(np.uint32).ravel(), 5125, 'SCALAR', 34963)}
        js['nodes'].append({'name': n, 'mesh': len(js['meshes'])}); js['meshes'].append({'name': n, 'primitives': [p]})
    while len(buf) % 4: buf.append(0)
    js['buffers'] = [{'byteLength': len(buf)}]; j = json.dumps(js).encode(); j += b' ' * (-len(j) % 4); open(pfad, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(j) + len(buf)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(buf), b'BIN\0') + bytes(buf))
import os; os.makedirs(f'{Z}/hoehlen', exist_ok=True)
for n in sys.argv[2:] or H: bau(n, H[n])
