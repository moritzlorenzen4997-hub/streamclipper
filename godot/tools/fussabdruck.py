#!/usr/bin/env python3
"""Kollisionsformen aus den sichtbaren Modellen: Schnitt des Netzes in Körperhöhe -> wenige gedrehte Kästen.
   Ersetzt in assets/welt/welt.json die groben Kästen (koll) und ergänzt begehbare Stufen (tritte).
   Nach jedem Lauf von tools/welt.py aufrufen."""
import glob, json, math, sys
import numpy as np
from scipy import ndimage as nd
SCHEIBE = np.hypot(*np.mgrid[-5:6, -5:6]) <= 5.2      # Lücken unter 80 cm schließen: da passt die Figur nicht durch
R = .08                                   # Raster in m
def netz(f):
    j = json.load(open(f)); d = f.rsplit('/', 1)[0]; b = open(d + '/' + j['buffers'][0]['uri'], 'rb').read(); T = []
    def a(i):
        q = j['accessors'][i]; v = j['bufferViews'][q['bufferView']]; n = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4)[q['type']]; t = {5126: '<f4', 5125: '<u4', 5123: '<u2', 5121: 'u1'}[q['componentType']]
        st = v.get('byteStride', 0); w = n * np.dtype(t).itemsize; o = v.get('byteOffset', 0) + q.get('byteOffset', 0)
        if st and st != w: return np.stack([np.frombuffer(b, t, n, o + k * st) for k in range(q['count'])])
        return np.frombuffer(b, t, q['count'] * n, o).reshape(-1, n)
    for p in j['meshes'][0]['primitives']:
        P = a(p['attributes']['POSITION']); T.append(P[a(p['indices']).ravel()].reshape(-1, 3, 3))
    return np.concatenate(T).astype(float)
def schnitt(T, y0, y1, lo, n):
    """Raster aller Netzteile zwischen den Höhen y0 und y1 (Abtasten der Dreiecke)"""
    m = (T[:, :, 1].min(1) < y1) & (T[:, :, 1].max(1) > y0); B = np.zeros(n, bool); T = T[m]
    if not len(T): return B
    e = np.maximum(np.linalg.norm(T[:, 1] - T[:, 0], axis=1), np.linalg.norm(T[:, 2] - T[:, 0], axis=1)); k = np.clip(np.ceil(e / (R * .6)), 1, 220).astype(int)
    for s in np.unique(k):
        u, v = np.meshgrid(np.arange(s + 1) / s, np.arange(s + 1) / s); g = u + v <= 1.0001; u, v = u[g], v[g]; X = T[k == s]
        for c in range(0, len(X), 200):
            Y = X[c:c + 200]; P = (Y[:, None, 0] + u[None, :, None] * (Y[:, None, 1] - Y[:, None, 0]) + v[None, :, None] * (Y[:, None, 2] - Y[:, None, 0])).reshape(-1, 3); P = P[(P[:, 1] > y0) & (P[:, 1] < y1)]
            i = np.clip(((P[:, [0, 2]] - lo) / R).astype(int), 0, np.array(n) - 1); B[i[:, 0], i[:, 1]] = True
    return B
def kasten(pts):
    """kleinster gedrehter Kasten"""
    best = None
    for w in np.radians(np.arange(0, 90, 3)):
        c, s = math.cos(w), math.sin(w); u = pts[:, 0] * c - pts[:, 1] * s; v = pts[:, 0] * s + pts[:, 1] * c; a = (u.max() - u.min() + R) * (v.max() - v.min() + R)
        if best is None or a < best[0] * .985: best = (a, w, u.min() - R / 2, u.max() + R / 2, v.min() - R / 2, v.max() + R / 2)
    a, w, u0, u1, v0, v1 = best; c, s = math.cos(w), math.sin(w); mu, mv = (u0 + u1) / 2, (v0 + v1) / 2
    return a, [mu * c + mv * s, -mu * s + mv * c, (u1 - u0) / 2, (v1 - v0) / 2, w]
def teile(M, tiefe=0):
    """Fläche in Kästen zerlegen, solange das den Leerraum merklich verkleinert"""
    pts = np.argwhere(M).astype(float) * R; f = len(pts) * R * R
    if f < .02: return []
    a, k = kasten(pts)
    if tiefe >= 4 or f / a > .80 or a - f < .35: return [k]
    best = None
    c, s = math.cos(k[4]), math.sin(k[4]); I = np.argwhere(M); p = I * R; u = p[:, 0] * c - p[:, 1] * s; v = p[:, 0] * s + p[:, 1] * c
    for q in (u, v):
        lo, hi = q.min(), q.max()
        for t in np.linspace(lo, hi, 14)[1:-1]:
            A = q < t
            if A.sum() < 6 or (~A).sum() < 6: continue
            g = kasten(pts[A])[0] + kasten(pts[~A])[0]
            if best is None or g < best[0]: best = (g, A)
    if best is None or best[0] > a * .90: return [k]
    o = []
    for A in (best[1], ~best[1]): N = np.zeros_like(M); N[tuple(I[A].T)] = True; o += teile(N, tiefe + 1)
    return o
def rechtecke(F, hoechst=24):
    """für rechtwinklige Bauten: der Reihe nach das größte volle Rechteck herausnehmen"""
    F = F.copy(); aus = []
    while len(aus) < hoechst:
        best = (0,); H = np.zeros(F.shape[1], int)
        for i in range(F.shape[0]):
            H = np.where(F[i], H + 1, 0); st = []
            for j in range(len(H) + 1):
                h = H[j] if j < len(H) else 0; a = j
                while st and st[-1][1] >= h:
                    a, g = st.pop()
                    if g * (j - a) > best[0]: best = (g * (j - a), i - g + 1, i + 1, a, j)
                st.append((a, h))
        if best[0] * R * R < .045: break
        _, a, b, c, d = best; F[a:b, c:d] = False
        if max(b - a, d - c) * R > .3: aus.append([(a + b - 1) * R / 2, (c + d - 1) * R / 2, (b - a) * R / 2, (d - c) * R / 2, 0])
    def leiste(i):          # schmaler Vorsprung (Laden, Balken) längs an einer größeren Form
        a = aus[i]; q = 0 if a[2] < a[3] else 1
        if a[2 + q] > .17: return False
        return any(abs(b[q] - a[q]) < b[2 + q] + a[2 + q] + .1 and min(a[1 - q] + a[3 - q], b[1 - q] + b[3 - q]) - max(a[1 - q] - a[3 - q], b[1 - q] - b[3 - q]) > a[3 - q] * 1.2 for b in aus[:i] if b[2 + q] > .3)
    return [a for i, a in enumerate(aus) if not leiste(i)]
def runde(M, k):
    f = M.sum() * R * R / (4 * k[2] * k[3]); return abs(k[2] - k[3]) < .16 * max(k[2], k[3]) and .68 < f < .90
def stufen(T, h, l2, n, F):
    """waagrechte Flächen in Tritthöhe neben den Wänden: Sockel, Schwellen, Treppenstufen"""
    N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); g = np.linalg.norm(N, axis=1); eben = np.abs(N[:, 1]) > .85 * np.maximum(g, 1e-9); y = T[:, :, 1].mean(1); o = []
    for a in np.arange(.08, min(.56, h - .02), .12):
        m = eben & (y >= a) & (y < a + .12)
        if not m.any(): continue
        B = nd.binary_opening(nd.binary_closing(schnitt(T[m], a - .1, a + .22, l2, n), iterations=2), iterations=3) & ~nd.binary_erosion(F, iterations=3); L, z = nd.label(B)
        for i in range(1, z + 1):
            if (L == i).sum() * R * R > .35: o += [[*k, float(y[m].mean())] for k in teile(L == i) if min(k[2], k[3]) > .2]
    return o
def modell(name, gerade=False):
    T = netz(f'assets/{name}.gltf'); lo = T.reshape(-1, 3).min(0); hi = T.reshape(-1, 3).max(0); h = hi[1]; l2 = lo[[0, 2]] - R * 4; n = tuple(np.ceil((hi[[0, 2]] - l2) / R).astype(int) + 5)
    mitte = [(lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2]; aus = []; leer = np.zeros(n, bool)
    if h >= .25:
        # Vom Knie bis zum Kopf: Dachüberstände und Sockelkanten stören nicht
        B = schnitt(T, min(.35, h * .4), min(1.75, h), l2, n); B = nd.binary_closing(np.pad(B, 8), SCHEIBE)[8:-8, 8:-8]; F = nd.binary_fill_holes(B); Q = nd.binary_opening(F, iterations=1); F = Q | (B & ~nd.binary_dilation(Q, iterations=3)); leer = F
        if gerade:          # nur enge Lücken schließen, nur ganz umbaute Räume füllen
            B = schnitt(T, .35, 1.75, l2, n); B = nd.binary_closing(np.pad(B, 8), SCHEIBE[2:-2, 2:-2])[8:-8, 8:-8]; F = nd.binary_fill_holes(B)
            aus = [[a[0] + l2[0] + R / 2, a[1] + l2[1] + R / 2, *a[2:], h] for a in rechtecke(F)]; leer = F; F = np.zeros_like(F)
        L, m = nd.label(F, np.ones((3, 3)))
        for i in range(1, m + 1):
            M = L == i
            if not M.any(): continue
            pts = np.argwhere(M) * R; k = kasten(pts)[1]; l = [[k[0], k[1], (k[2] + k[3]) / 2, 0, 0]] if runde(M, k) else teile(M)
            aus += [[a[0] + l2[0] + R / 2, a[1] + l2[1] + R / 2, a[2], a[3], a[4], h] for a in l if max(a[2], a[3]) > .09]
    aus.sort(key=lambda k: -k[2] * max(k[3], k[2] if k[3] == 0 else 0)); return mitte, aus[:24], [[a[0] + l2[0] + R / 2, a[1] + l2[1] + R / 2, *a[2:]] for a in stufen(T, h, l2, n, leer)][:12]
def nur(namen):
    """Formen einzelner Modelle austauschen: tools/fussabdruck.py nur halle ghaus_0 ..."""
    P = 'assets/welt/welt.json'; w = json.load(open(P)); r2 = lambda *a: [round(float(x), 3) for x in a]; M = {'orte/' + n: modell('orte/' + n, True) for n in namen}; Q = 'assets/orte/info.json'; info = json.load(open(Q))
    for n in namen: T = netz(f'assets/orte/{n}.gltf'); v = T.reshape(-1, 3); info[n] = {'hi': v.max(0).round(2).tolist(), 'lo': v.min(0).round(2).tolist(), 'tri': len(T)}
    json.dump(info, open(Q, 'w'), separators=(',', ':')); nr = {i for i, o in enumerate(w['obj']) if o[0] in M}; vor = len(w['koll']); K = [k for k in w['koll'] if not (len(k) > 6 and k[6] in nr)]; S = [t for t in w['tritte'] if t[-1] not in nr]
    for i in sorted(nr):
        name, x, y, z, rot, s = w['obj'][i][:6]; mi, ka, st = M[name]; c, q = math.cos(rot), math.sin(rot); ort = lambda a, b: (x + (a * c + b * q) * s, z + (-a * q + b * c) * s)
        for a in st: S.append(r2(*ort(a[0], a[1]), a[2] * s, a[3] * s, a[4] + rot, y + a[5] * s) + [i])
        for a in ka: K.append(r2(*ort(a[0], a[1]), a[2] * s, a[3] * s, a[4] + rot, a[5] * s) + [i])
    w['koll'] = K; w['tritte'] = S; json.dump(w, open(P, 'w'), separators=(',', ':'), ensure_ascii=False); print(len(nr), 'Objekte;', vor, '->', len(K), 'Formen;', len(S), 'Stufen')
if __name__ == '__main__':
    if sys.argv[1:2] == ['nur']: nur(sys.argv[2:]); sys.exit()
    P = 'assets/welt/welt.json'; w = json.load(open(P))
    if 'tritte' in w: sys.exit('schon angepasst; erst tools/welt.py laufen lassen')
    M = {}; frei = {i: k for i, k in enumerate(w['koll'])}; neu = []; tr = []; r2 = lambda *a: [round(float(x), 3) for x in a]; ers = 0
    for nr, (name, x, y, z, rot, s) in enumerate([o[:6] for o in w['obj']]):
        if name not in M:
            try: M[name] = modell(name)
            except FileNotFoundError: M[name] = None
        if M[name] is None: continue
        mi, ka, st = M[name]; c, q = math.cos(rot), math.sin(rot); ort = lambda a, b: (x + (a * c + b * q) * s, z + (-a * q + b * c) * s); cx, cz = ort(*mi)
        for a in st: X, Z = ort(a[0], a[1]); tr.append(r2(X, Z, a[2] * s, a[3] * s, a[4] + rot, y + a[5] * s) + [nr])
        i = next((i for i, k in frei.items() if min(math.hypot(k[0] - cx, k[1] - cz), math.hypot(k[0] - x, k[1] - z)) < .06), None)
        if i is None or not ka: continue
        del frei[i]; ers += 1
        for a in ka: X, Z = ort(a[0], a[1]); neu.append(r2(X, Z, a[2] * s, a[3] * s, a[4] + rot, a[5] * s) + [nr])   # letzte Zahl: zu welchem Objekt
    print(len(M), 'Modelle;', ers, 'von', len(w['koll']), 'groben Formen ersetzt durch', len(neu), '; übrig', len(frei), '; Stufen', len(tr))
    w['koll'] = list(frei.values()) + neu; w['tritte'] = tr; json.dump(w, open(P, 'w'), separators=(',', ':'), ensure_ascii=False)
