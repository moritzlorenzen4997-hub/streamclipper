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
    boden=[(0, 21), (26, 21), (95, 5), (205, 7), (232, 8), (330, 4), (430, 8), (456, 8), (520, 3), (600, 5), (660, 8)], kurve=[(0, 0), (110, 10), (230, -12), (330, 4), (450, 14), (520, -4), (600, 0), (660, 0)], loch=[(6, 146, 15, 20), (2, 330, 24, 32), (0, 604, 15, 18)], kluft=[(205, 232, 'saeulen'), (430, 454, 'bruecke')], fluss=1, geheim=[(68, 1, 'kammer'), (258, 1, 'gang'), (482, 1, 'kammer'), (556, 1, 'kammer')],
    himmel=(1.55, 1.78, 2.0), sonne=(3.6, 3.3, 2.7), fels=(.30, .29, .26), moos=(.13, .20, .05), gruen=1.0),
 'nebelgrund': dict(seed=8, decke=[(0, 22), (30, 40), (100, 52), (170, 60), (260, 44), (330, 58), (420, 66), (505, 54), (545, 60), (600, 52), (645, 44), (660, 42)], breit=[(0, 15), (30, 30), (100, 40), (170, 48), (260, 30), (330, 44), (420, 54), (505, 40), (600, 42), (645, 24), (660, 22)],
    boden=[(0, 24), (28, 24), (100, 10), (150, 11), (188, 12), (260, 6), (330, 12), (356, 12), (430, 5), (505, 9), (545, 10), (620, 6), (660, 8)], kurve=[(0, 0), (90, -14), (190, 8), (300, -10), (420, 12), (540, -8), (610, 0), (660, 0)], loch=[(-8, 118, 13, 17), (4, 420, 22, 28)], kluft=[(150, 186, 'saeulen'), (330, 356, 'bruecke'), (505, 543, 'sinkend')], fluss=0, geheim=[(62, -1, 'kammer'), (208, 1, 'gang'), (380, -1, 'kammer'), (478, 1, 'kammer'), (585, -1, 'kammer')],
    himmel=(1.75, 1.72, 1.7), sonne=(4.6, 3.6, 2.3), fels=(.36, .28, .20), moos=(.17, .18, .06), gruen=.55),
 'himmelsbruch': dict(seed=21, decke=[(0, 20), (30, 38), (120, 60), (220, 56), (300, 70), (400, 48), (470, 60), (560, 50), (600, 60), (645, 36), (660, 32)], breit=[(0, 14), (30, 30), (120, 48), (220, 38), (300, 58), (400, 34), (470, 44), (560, 36), (605, 46), (650, 22), (660, 18)],
    boden=[(0, 26), (28, 26), (110, 9), (172, 10), (206, 11), (300, 4), (366, 11), (392, 11), (470, 6), (520, 10), (560, 11), (610, 7), (660, 9)], kurve=[(0, 0), (100, 13), (200, -9), (300, 0), (390, -12), (480, 10), (560, -6), (610, 0), (660, 0)], loch=[(4, 96, 12, 16), (0, 300, 27, 34), (-4, 470, 13, 16), (0, 612, 14, 16)], kluft=[(172, 206, 'saeulen'), (366, 392, 'bruecke'), (520, 560, 'sinkend')], fluss=1, geheim=[(60, 1, 'kammer'), (134, -1, 'kammer'), (222, 1, 'gang'), (416, -1, 'kammer'), (498, 1, 'kammer')],
    himmel=(1.35, 1.75, 2.3), sonne=(3.3, 3.5, 3.6), fels=(.27, .32, .38), moos=(.55, .62, .70), gruen=.7)}
def rauschen(form, zelle, r, okt=1):
    o = np.zeros(form, np.float32); g = 0
    for k in range(okt):
        c = zelle / 2 ** k; k_ = r.random([int(n / c) + 4 for n in form]).astype(np.float32) * 2 - 1
        ko = np.meshgrid(*[np.arange(n, dtype=np.float32) / c + 1 for n in form], indexing='ij'); o += nd.map_coordinates(k_, ko, order=2, mode='nearest') * .55 ** k; g += .55 ** k
    return o / g * 1.6
def glatt(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def bau(name, c):
    r = np.random.default_rng(c['seed']); K = {k: P(*zip(*c[k])) for k in ('decke', 'breit', 'boden', 'kurve')}; mitte = lambda z: W / 2 + K['kurve'](np.clip(z, 0, L))
    zz = np.arange(L + 1, dtype=np.float32); weg = mitte(zz) + 9 * np.sin(zz * .031 + c['seed']) * glatt(24, 70, zz) * glatt(650, 590, zz)
    for a, b, _ in c['kluft']: weg += (np.interp((a + b) / 2, zz, weg) - weg) * glatt(26, 10, np.abs(zz - (a + b) / 2) - (b - a) / 2)
    # ── Boden, 1-m-Raster ──
    x, z = np.meshgrid(np.arange(W + 1, dtype=np.float32), zz, indexing='ij'); mz = mitte(z); wz = K['breit'](z); u = np.abs(x - mz) / wz; dw = np.abs(x - weg[None, :]); pfad = np.exp(-(dw / 6.5) ** 4)
    n1 = rauschen(x.shape, 26, r, 4); n2 = rauschen(x.shape, 9, r, 3); f = K['boden'](z) + (np.clip(u, 0, 1.5) ** 2.6 * 11 + n1 * 3.8 + n2 * .9) * (1 - pfad) + n2 * .14
    for hx, hz, rx, rz in c['loch']:       # bemooster Hügel im Licht, seitlich vom Weg
        sx = mitte(hz) + hx; s = 1 if np.interp(hz, zz, weg) < sx else -1; f += 11 * np.exp(-(((x - sx - s * rx * .62) / (rx * .62)) ** 2 + ((z - hz) / (rz * .75)) ** 2)) * (1 - pfad)
    st = 1.55; q = f / st + rauschen(x.shape, 34, r) * .5; t = np.floor(q); tr = (t + glatt(.62, .98, q - t)) * st - (q - f / st) * st; f = f + (tr - f) * .85 * (1 - pfad) * glatt(.5, 1.6, n1 * 1.4 + 1.4)
    fl = None
    if c['fluss']:
        fx = mitte(z) + K['breit'](z) * .52 * np.sin(z * .0125 + 1.2 + c['seed']); fd = np.abs(x - fx); y_fl = K['boden'](z) - 1.9; aus = glatt(60, 90, z) * glatt(640, 600, z)
        for a, b, _ in c['kluft']: aus *= glatt(4, 16, np.abs(z - (a + b) / 2) - (b - a) / 2)
        f += (np.minimum(f, y_fl - .9 + .11 * np.maximum(fd - 2.2, 0) ** 2) - f) * aus * glatt(13, 7, fd); fl = [[float(mitte(q) + K['breit'](q) * .52 * np.sin(q * .0125 + 1.2 + c['seed'])), float(K['boden'](q) - 1.9), float(q)] for q in range(70, 632, 4)]
    kl = np.zeros_like(f)
    for a, b, _ in c['kluft']:
        ra = 2.6 * rauschen(x.shape, 7, r, 2) * (1 - pfad); kl = np.maximum(kl, glatt(-1.0, .2, (b - a) / 2 - np.abs(z - (a + b) / 2) + ra))
    f = f + (TIEF + 3 * n2 - f) * kl
    # ── Hülle als Abstandsfeld, 2-m-Raster ──
    V = 2.0; nx, ny, nz = int(W / V) + 1, int((OBEN - TIEF) / V) + 1, int(L / V) + 6; X, Y, ZZ = np.meshgrid(np.arange(nx) * V, TIEF + np.arange(ny) * V, np.arange(nz) * V - 4, indexing='ij'); X = X.astype(np.float32); Y = Y.astype(np.float32); ZZ = ZZ.astype(np.float32)
    zc = np.clip(ZZ, 0, L); b0 = K['breit'](zc); yb = K['boden'](zc); hc = K['decke'](zc) * .98; g3 = rauschen(X.shape, 11, r, 3); g4 = rauschen(X.shape, 4.5, r, 2)
    uu = np.abs(X - mitte(zc)) / b0; vv = np.maximum(Y - yb, 0) / hc; d = ((uu ** 1.75 + vv ** 1.55) ** .6 - 1) * np.minimum(b0, hc) * .85
    d += g3 * 3.4 + np.abs(g4) * 1.5; rip = np.sin((X * .5 + ZZ * .33) * .9 + g3 * 5) * glatt(.25, .9, vv); d += rip * .9     # Rippen und Zapfen unter der Decke
    d = np.maximum(d, -ZZ)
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
    geht = (nb[..., 1] > .70) & (f > -6) & (dk > 1.0) & (z > 3) & (z < L - 2); geht = nd.binary_closing(nd.binary_opening(geht), iterations=1) & (f > -6) & (dk > .8); la, _ = nd.label(geht); gut = np.unique([la[int(round(weg[q])), q] for q in range(6, L - 4) if geht[int(round(weg[q])), q]]); geht = np.isin(la, gut)
    sdf = nd.distance_transform_edt(geht) - nd.distance_transform_edt(~geht); sdf = np.where(sdf > 0, sdf - .5, sdf + .5)
    fehlt = [q for q in range(6, L - 4) if not geht[int(round(weg[q])), q] and not any(a - 2 <= q <= b + 2 for a, b, _ in c['kluft'])]
    # ── Ausgabe: Netze ──
    meshes = []
    # Echte Höhlen haben tausendfache Helligkeitsunterschiede, ein Handybild nicht: Schatten anheben, Reihenfolge behalten
    def ton(e):
        l = np.maximum(e @ np.array([.3, .5, .2]), 1e-5)[..., None]; h = np.array(c['himmel']); h = h / h.mean(); b = c.get('grund', .21); return np.clip(e / l, .5, 1.6) * .92 * l ** .42 + b * h
    def farbe(e, moos): return np.concatenate([np.sqrt(np.clip(ton(e) / 4, 0, 1)), moos[:, None]], 1)
    B = 33
    for i0 in range(0, W, B):
        for j0 in range(0, L, B):
            i1, j1 = min(W, i0 + B), min(L, j0 + B); ii = fi[i0:i1 + 1, j0:j1 + 1]; dr = drin[i0:i1 + 1, j0:j1 + 1]; a, b, e_, g = ii[:-1, :-1], ii[1:, :-1], ii[:-1, 1:], ii[1:, 1:]; m = (dr[:-1, :-1] | dr[1:, 1:]).ravel()
            t = np.concatenate([np.stack([a, e_, b], -1).reshape(-1, 3)[m], np.stack([b, e_, g], -1).reshape(-1, 3)[m]])
            if len(t) == 0: continue
            u_, t = np.unique(t, return_inverse=True); t = t.reshape(-1, 3); mo = np.clip(.5 + .5 * n1.ravel()[u_] + .6 * (np.sqrt(eB.reshape(-1, 3)[u_].mean(1)) - .35), 0, 1) * (1 - .55 * pfad.ravel()[u_]); meshes.append((f'boden_{i0}_{j0}', pb[u_], nbf[u_], farbe(eB.reshape(-1, 3)[u_], mo), t))
    ka = np.floor(v[tri].mean(1)[:, 2] / 60).astype(int); sei = v[tri].mean(1)[:, 0] > mitte(v[tri].mean(1)[:, 2])
    for q in np.unique(ka):
        for s in (0, 1):
            t = tri[(ka == q) & (sei == s)]
            if len(t): u_, t = np.unique(t, return_inverse=True); t = t.reshape(-1, 3); meshes.append((f'wand_{q}_{s}', v[u_], nh[u_], farbe(eh[u_], np.clip(.35 * glatt(8, 0, v[u_][:, 1] - fb(v[u_][:, 0], v[u_][:, 2])), 0, 1)), t))
    lig = lambda p: np.stack([nd.map_coordinates(li[..., k], [p[:, 0] / 2, p[:, 2] / 2], order=1, mode='nearest') for k in range(3)], -1)
    for i, s in enumerate(sae):
        vs, t = saeule(*s[:4], i); t = aussen(vs, t, np.array([s[0], 0, s[2]]) * [1, 0, 1] + np.array([0, 0, 0]) if 0 else np.array([s[0], s[1] - 14, s[2]])); n = normalen(vs, t); e2 = lig(vs) * (np.clip(.75 + .5 * n[:, 1:2], .25, 1.3)) * np.exp(np.minimum(vs[:, 1:2] - s[1], 0) * .055); vs = vs - np.array([s[0], s[1], s[2]], np.float32) if s[4] == 1 else vs; meshes.append((f'saeule_{i}', vs, n, farbe(e2, np.clip(n[:, 1] * .9, 0, 1)), t))
    for i, s in enumerate(seg):
        vs, t = platte(*s[:5], i); t = aussen(vs, t, np.array([0, -.5, 0])); n = normalen(vs, t); w_ = vs + np.array(s[:3]); meshes.append((f'bruecke_{i}', vs, n, farbe(lig(w_) * np.clip(.8 + .45 * n[:, 1:2], .3, 1.3), np.clip(n[:, 1] * .35, 0, 1)), t))
    for gi_, g_1 in enumerate(geh):
        for ti, tu in enumerate(g_1['tuer']):
            n, m = 26, 14; rq = np.random.default_rng(gi_ * 7 + ti); ph = rq.uniform(0, 6, 6); vs = []
            for j in range(m + 1):
                for i in range(n): a_, b2 = i / n * 2 * np.pi, j / m * np.pi; k = 1 + .07 * np.sin(3 * a_ + ph[0]) * np.sin(b2) + .06 * np.sin(4 * b2 + ph[1]) + .04 * np.sin(7 * a_ + 5 * b2 + ph[2]); vs.append([np.sign(np.cos(a_) * np.sin(b2)) * abs(np.cos(a_) * np.sin(b2)) ** .7 * 1.25 * k, np.cos(b2) * 4.0 * k + 1.9, np.sin(a_) * np.sin(b2) * 3.9 * k])
            t = []
            for j in range(m):
                for i in range(n): p, q = j * n + i, j * n + (i + 1) % n; t += [[p, q, p + n], [q, q + n, p + n]]
            vs = np.array(vs, np.float32); t = aussen(vs, np.array(t), np.array([0, 1.9, 0])); n_ = normalen(vs, t); vor_ = np.repeat(np.array([[tu[0] - g_1['s'] * 5, tu[1], tu[2]]]), len(vs), 0); meshes.append((f'geheim_{gi_}_{ti}', vs, n_, farbe(np.maximum(lig(vor_) * 1.5, .10) * np.array([1.1, 1.0, .86]), np.zeros(len(vs))), t))
    schreib_glb(f'{Z}/hoehlen/{name}.glb', meshes)
    # ── Bewuchs: Dichte nach Licht, Platz und Entfernung vom Weg ──
    hell = np.sqrt(np.stack([nd.map_coordinates(li[..., k], [x / 2, z / 2], order=1) for k in range(3)], -1).mean(-1)); pf = {}
    def streu(art, n, dichte, gr, rand=.4):
        w = (dichte * (sdf > rand) if rand > -5 else dichte) * (f > -6) * drin; w = np.clip(w, 0, None).ravel(); i = r.choice(len(w), size=n, p=w / w.sum()); px = i // (L + 1) + r.uniform(-.5, .5, n); pz = i % (L + 1) + r.uniform(-.5, .5, n); py = fb(px, pz); e = np.sqrt(np.clip(ton(lig(np.stack([px, py, pz], -1))) / 4, 0, 1)); pf[art] = [[round(float(q), 2) for q in (px[k], py[k], pz[k], r.uniform(0, 6.28), r.uniform(*gr), e[k][0], e[k][1], e[k][2])] for k in range(n)]
    g_ = c['gruen']; frei = 1 - .85 * np.exp(-(dw / 2.6) ** 4); fl_ab = 1.0 if fl is None else glatt(2.5, 5, np.abs(x - (mitte(z) + K['breit'](z) * .52 * np.sin(z * .0125 + 1.2 + c['seed']))))
    streu('gras', int(9500 * g_), hell ** 2 * frei * fl_ab * (n2 + 1.2) * (nb[..., 1] > .72), (.35, .85), -9); streu('farn', int(1300 * g_), (hell ** 1.2 + .05) * frei * fl_ab * (n1 + 1.1) * (nb[..., 1] > .7), (.5, 1.2), -9); streu('blume', int(1500 * g_ + 200), hell ** 2.5 * frei * fl_ab * (n1 > .1), (.4, .85)); streu('pilz', 420, glatt(.45, .15, hell) * frei * (n2 > .2) + 1e-6, (.7, 2.0)); streu('stein', 700, (1.2 - frei * .6) * frei * (n2 > 0) + 1e-6, (.12, .7), -9)
    baum = np.zeros_like(f)
    for hx, hz, rx, rz in c['loch']: baum += np.exp(-(((x - mitte(hz) - hx) / (rx * 1.05)) ** 2 + ((z - hz) / (rz * 1.05)) ** 2) ** 2)
    streu('baum', int(46 * max(.6, g_)), baum * (dw > 6) * fl_ab * (nb[..., 1] > .75) + 1e-9, (.55, 1.05), .8)
    ran = np.nonzero((np.abs(nh[:, 1]) < .55) & (v[:, 1] < 60) & (np.sqrt(eh.mean(1)) > .5) | (nh[:, 1] < -.5) & (np.sqrt(eh.mean(1)) > .42))[0]; ran = r.choice(ran, size=min(240, len(ran)), replace=False)
    pf['ranke'] = [[round(float(q), 2) for q in (*(v[i] + nh[i] * .3), np.arctan2(nh[i][0], nh[i][2]), r.uniform(3, 11), *np.sqrt(np.clip(ton(eh[i]) / 4, 0, 1)))] for i in ran]
    json.dump({'name': name, 'w': W, 'l': L, 'weg': [[round(float(weg[q]), 2), round(float(f[int(round(weg[q])), q]), 2), q] for q in range(4, L + 1, 4)], 'saeulen': [[round(float(q), 2) for q in s] for s in sae], 'bruecke': [[round(float(q), 2) for q in s] for s in seg], 'kluft': c['kluft'], 'geheim': geh, 'loch': [[round(float(mitte(b) + a), 1), b, d_, e_, round(float(fb(np.array([mitte(b) + a]), np.array([b]))[0]), 1)] for a, b, d_, e_ in c['loch']], 'fluss': fl, 'pflanzen': pf, 'himmel': c['himmel']}, open(f'{Z}/hoehlen/{name}.json', 'w'), separators=(',', ':'))
    open(f'{Z}/hoehlen/{name}.bin', 'wb').write(np.array([W + 1, L + 1, W // 2 + 1, L // 2 + 1], np.int32).tobytes() + f.T.astype(np.float32).tobytes() + np.clip(sdf.T, -8, 8).astype(np.float32).tobytes() + np.clip(dk.T, -8, 8).astype(np.float32).tobytes() + (np.sqrt(np.clip(ton(li) / 4, 0, 1)) * 255).astype(np.uint8).transpose(1, 0, 2).tobytes())
    print(name, 'Dreiecke', sum(len(m[4]) for m in meshes), 'Netze', len(meshes), 'Säulen', len(sae), 'Geheim', [bool(geht[int(round(g_['raum'][0])), int(round(g_['raum'][2]))]) for g_ in geh], 'Lücken im Weg', len(fehlt), fehlt[:12], 'Licht', [round(float(np.sqrt(eB[int(weg[q]), q].mean())), 2) for q in range(10, L, 50)], flush=True)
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
