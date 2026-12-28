#!/usr/bin/env python3
"""Kollisionsformen aus den sichtbaren Modellen: Schnitt des Netzes in Körperhöhe -> wenige gedrehte Kästen.
   -> assets/welt/kollision.json  {modell: [[mx, mz, hx, hz, dreh, hoch], ...]}   (Modellkoordinaten, vor Drehung und Maßstab)"""
import glob, json, math, sys
import numpy as np
from scipy import ndimage as nd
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
if __name__ == '__main__':
    welt = json.load(open('assets/welt/welt.json')); aus = {}; z = 0
    for name in sorted({o[0] for o in welt['obj']}):
        f = f'assets/{name}.gltf'
        try: T = netz(f)
        except FileNotFoundError: continue
        lo = T.reshape(-1, 3).min(0); hi = T.reshape(-1, 3).max(0); h = hi[1]; l2 = lo[[0, 2]] - R * 4; n = tuple(np.ceil((hi[[0, 2]] - l2) / R).astype(int) + 5)
        if h < .25: aus[name] = []; continue
        # Vom Knie bis zum Kopf: Dachüberstände und Sockelkanten stören nicht
        B = schnitt(T, min(.35, h * .4), min(1.75, h), l2, n); B = nd.binary_closing(np.pad(B, 6), iterations=4)[6:-6, 6:-6]; F = nd.binary_fill_holes(B)
        F = nd.binary_opening(F, iterations=1) | (B & ~nd.binary_dilation(nd.binary_opening(F, iterations=1), iterations=3))
        L, m = nd.label(F, np.ones((3, 3))); o = []
        for i in range(1, m + 1):
            for k in teile(L == i): o.append([round(k[0] + l2[0] + R / 2, 2), round(k[1] + l2[1] + R / 2, 2), round(k[2], 2), round(k[3], 2), round(k[4], 3), round(float(h), 1)])
        o = [k for k in o if max(k[2], k[3]) > .09]; o.sort(key=lambda k: -k[2] * k[3]); aus[name] = o[:24]; z += len(aus[name])
    json.dump(aus, open('assets/welt/kollision.json', 'w'), separators=(',', ':')); print(len(aus), 'Modelle', z, 'Kästen')
    for n in ['orte/halle', 'orte/taverne', 'dinge/barrel_a', 'dinge/well_1_a']: print(n, len(aus.get(n, [])), aus.get(n, [])[:3])
