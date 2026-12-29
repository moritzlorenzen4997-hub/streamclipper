#!/usr/bin/env python3
"""Dörfer grün machen: statt eines kahlen Platzes ausgetretene Wege von Tür zu Tür, dazwischen Wiese.
   Ändert nur Weg und Pflaster in assets/welt/maske.bin innerhalb der Dörfer. Beliebig oft aufrufbar."""
import heapq, json, math
import numpy as np
from scipy import ndimage as nd
P = 'assets/welt/'; w = json.load(open(P + 'welt.json')); N, Z, HB = w['n'], w['zelle'], w['halb']; M = np.fromfile(P + 'maske.bin', 'u1').reshape(N, N, 4).copy()
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); g = np.random.default_rng(5); T = 4      # vierfach feiner rechnen
def rausch(n, s): r = nd.gaussian_filter(g.normal(size=(n, n)), s, mode='wrap'); return r / r.std()
def dorf(v, r, haus):
    n = int(2 * r / Z) + 8; ix = int(round((v[0] + HB) / Z)) - n // 2; iz = int(round((v[1] + HB) / Z)) - n // 2; x = (ix + np.arange(n)) * Z - HB; z = (iz + np.arange(n)) * Z - HB; X, Y = np.meshgrid(x, z); ort = lambda p: (int(np.clip(round((p[1] + HB) / Z) - iz, 0, n - 1)), int(np.clip(round((p[0] + HB) / Z) - ix, 0, n - 1)))
    K = np.zeros((n, n), bool)
    for k in w['koll']:
        if abs(k[0] - v[0]) > r + 9 or abs(k[1] - v[1]) > r + 9: continue
        if not k[3]: K |= np.hypot(X - k[0], Y - k[1]) < k[2] + .4; continue
        c, s = math.cos(k[4]), math.sin(k[4]); a, b = X - k[0], Y - k[1]; K |= (np.abs(a * c - b * s) < k[2] + .5) & (np.abs(a * s + b * c) < k[3] + .5)
    wob = rausch(n, 2.2); kost = 1 + .45 * np.clip(wob, -1, 1) + 40 * K; netz = np.hypot(X - v[0], Y - v[1]) < 4.5; stark = np.full((n, n), 99.); stark[netz] = 0
    fx, fz = np.meshgrid(ix + np.arange(n * T) / T, iz + np.arange(n * T) / T); fx = fx * Z - HB; fz = fz * Z - HB; W = np.full(fx.shape, 99.)
    def strecke(ps, br):
        nonlocal W
        for a, b in zip(ps[:-1], ps[1:]): d = np.subtract(b, a); L = max(1e-6, d @ d); t = np.clip(((fx - a[0]) * d[0] + (fz - a[1]) * d[1]) / L, 0, 1); W = np.minimum(W, np.hypot(fx - a[0] - t * d[0], fz - a[1] - t * d[1]) - br)
    for l in w['wege']:
        q = [p for p in l if math.hypot(p[0] - v[0], p[1] - v[1]) < r + 14]
        if len(q) > 1:
            strecke(q, 1.75)
            for a, b in zip(q[:-1], q[1:]):
                for t in np.linspace(0, 1, 8): netz[ort((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))] = True
    for h in sorted(haus, key=lambda h: math.hypot(h['tx'] - v[0], h['tz'] - v[1])):      # jede Tür an das nächste Wegstück
        if math.hypot(h['x'] - v[0], h['z'] - v[1]) > r + 6: continue
        st = ort((h['tx'], h['tz'])); D = {st: 0}; V = {}; q = [(0, st)]; e = None
        while q:
            d, p = heapq.heappop(q)
            if d > D[p]: continue
            if netz[p]: e = p; break
            for a, b, l in ((1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (1, 1, 1.42), (1, -1, 1.42), (-1, 1, 1.42), (-1, -1, 1.42)):
                o = (p[0] + a, p[1] + b)
                if 0 <= o[0] < n and 0 <= o[1] < n and d + l * kost[o] < D.get(o, 1e9): D[o] = d + l * kost[o]; V[o] = p; heapq.heappush(q, (D[o], o))
        if e is None: continue
        l = [e]
        while l[-1] in V: l.append(V[l[-1]])
        for p in l: netz[p] = True
        ps = np.array([(x[p[1]], z[p[0]]) for p in l], float); ps = nd.gaussian_filter1d(ps, 1.2, axis=0, mode='nearest') if len(ps) > 3 else ps; gross = h['n'].split('_')[0] not in ('ghaus', 'bhaus', 'chaus', 'ihaus', 'fhaus', 'langhaus'); strecke([tuple(p) for p in ps] + [(h['tx'], h['tz'])], 1.25 if gross else .85); W = np.minimum(W, np.hypot(fx - h['tx'], fz - h['tz']) - (2.6 if gross else 1.5))
    W = np.minimum(W, np.hypot(fx - v[0], fz - v[1]) - (7.5 if r > 40 else 4.5)); W = W + rausch(n * T, 6) * .28 + rausch(n * T, 2) * .10; f = ss(.55, -.45, W).reshape(n, T, n, T).mean((1, 3)) * .97; q = np.hypot(X - v[0], Y - v[1]); pf = ss(6.5, 4., q + wob * .8) * (r > 40) * .9; i = ss(r + 6, r - 4, q)
    s = M[iz:iz + n, ix:ix + n].astype(float); s[..., 0] = s[..., 0] * (1 - i) + 255 * f * i; s[..., 1] = s[..., 1] * (1 - i) + 255 * pf * i; M[iz:iz + n, ix:ix + n] = s.round().astype('u1')
for z in w['zonen']: dorf(z['v'], z['r'], z['haus'])
for z in w['weiler']: dorf(z['v'], z['r'], z['haus'])
M.tofile(P + 'maske.bin'); print('fertig')
