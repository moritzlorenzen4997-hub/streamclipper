#!/usr/bin/env python3
"""Sucht sichtbare Dinge, durch die man hindurchlaufen könnte, und schließt die Lücken in koll.
   Aufruf: luecken.py [--schreib]; nach fussabdruck.py und dorfschmuck.py. Mehrfach ausführbar."""
import sys, json, math, collections, os
sys.path.insert(0, os.path.dirname(__file__)); import numpy as np, fussabdruck as F
WEICH = ('baeume/beere', 'baeume/gras', 'baeume/lavendel', 'baeume/mohn', 'orte/steg', 'orte/fboot')
P = 'assets/welt/welt.json'; d = json.load(open(P)); N = d['n']; Z = d['zelle']; H = np.fromfile('assets/welt/hoehe.bin', '<f4').reshape(N, N); HB = d['halb']
def hoehe(x, z):
    a, b = np.clip((x + HB) / Z, 0, N - 1.001), np.clip((z + HB) / Z, 0, N - 1.001); i, j = a.astype(int), b.astype(int); u, v = a - i, b - j
    return (H[j, i] * (1 - u) + H[j, i + 1] * u) * (1 - v) + (H[j + 1, i] * (1 - u) + H[j + 1, i + 1] * u) * v
g = collections.defaultdict(list); tr = collections.defaultdict(list)
def ein(k):
    r = k[2] if k[3] == 0 else math.hypot(k[2], k[3])
    for a in range(int((k[0] - r - .5) // 8), int((k[0] + r + .5) // 8) + 1):
        for b in range(int((k[1] - r - .5) // 8), int((k[1] + r + .5) // 8) + 1): g[a, b].append(k)
for k in d['koll']: ein(k)
for k in d['tritte']:
    r = math.hypot(k[2], k[3]) + .3
    for a in range(int((k[0] - r) // 8), int((k[0] + r) // 8) + 1):
        for b in range(int((k[1] - r) // 8), int((k[1] + r) // 8) + 1): tr[a, b].append(k)
b = open('assets/welt/stamm.bin', 'rb').read(); NF = 0
def in_(k, X, Z_, rand):
    dx, dz = X - k[0], Z_ - k[1]
    if k[3] == 0: return np.hypot(dx, dz) < k[2] + rand
    c, s = math.cos(k[4]), math.sin(k[4]); return (abs(dx * c - dz * s) < k[2] + rand) & (abs(dx * s + dz * c) < k[3] + rand)
netze = {}
def dicht(n, s):
    """Netzpunkte (dicht abgetastet) des Modells"""
    if (n, s) not in netze:
        T = F.netz('assets/' + n + '.gltf') * s
        if len(T) > 9000: T = T[np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) > .004]
        e = np.maximum(np.linalg.norm(T[:, 1] - T[:, 0], axis=1), np.linalg.norm(T[:, 2] - T[:, 0], axis=1)); k = np.clip(np.ceil(e / .12), 1, 90).astype(int); o = []
        for q in np.unique(k):
            u, v = np.meshgrid(np.arange(q + 1) / q, np.arange(q + 1) / q); m = u + v <= 1.0001; u, v = u[m], v[m]; Y = T[k == q]
            o.append((Y[:, None, 0] + u[None, :, None] * (Y[:, None, 1] - Y[:, None, 0]) + v[None, :, None] * (Y[:, None, 2] - Y[:, None, 0])).reshape(-1, 3))
        o = np.concatenate(o); netze[n, s] = o[np.unique((o / .1).round().astype(int), axis=0, return_index=True)[1]]
    return netze[n, s]
def pruefe(nr):
    o = d['obj'][nr]; neu = []
    if o[0].startswith(WEICH) or o[0].startswith('baeume/') and not o[0].startswith(('baeume/fels', 'baeume/tot_', 'baeume/pilz')) or not os.path.exists('assets/' + o[0] + '.gltf'): return None
    p = dicht(o[0], round(o[5], 2)); c, s = math.cos(o[4]), math.sin(o[4]); X = o[1] + p[:, 0] * c + p[:, 2] * s; Zz = o[3] - p[:, 0] * s + p[:, 2] * c; Y = o[2] + p[:, 1]; bo = hoehe(X, Zz)
    m = (Y - bo > -.5) & (Y - bo < 3.2); X, Zz, Y, bo, L = X[m], Zz[m], Y[m], bo[m], p[m]
    if not len(X): return None
    for q in set(zip((X // 8).astype(int).tolist(), (Zz // 8).astype(int).tolist())):     # Stufen heben den Boden
        for k in tr[q]: i = in_(k, X, Zz, .05); bo[i] = np.maximum(bo[i], k[5])
    m = (Y - bo > .42) & (Y - bo < 1.55); X, Zz, L = X[m], Zz[m], L[m]
    if len(X) < 5: return None
    ok = np.zeros(len(X), bool)
    for q in set(zip((X // 8).astype(int).tolist(), (Zz // 8).astype(int).tolist())):
        for k in g[q]: ok |= in_(k, X, Zz, .22)
    off = 1 - ok.mean(); X, Zz, L = X[~ok], Zz[~ok], L[~ok]
    if len(X) < 5: return o[0], off, neu
    lo = L[:, [0, 2]].min(0) - F.R; I = ((L[:, [0, 2]] - lo) / F.R).astype(int); M = np.zeros(I.max(0) + 2, bool); M[tuple(I.T)] = True; M = F.nd.binary_closing(np.pad(M, 6), F.SCHEIBE)[6:-6, 6:-6]; la, zl = F.nd.label(M)
    for t in range(1, zl + 1):
        for k in F.teile(la == t):
            hb, ht = k[2], k[3]
            if max(hb, ht) < .10 or hb * ht < .008: continue
            mx, mz = k[0] + lo[0] + F.R / 2, k[1] + lo[1] + F.R / 2; neu.append([round(o[1] + mx * c + mz * s, 2), round(o[3] - mx * s + mz * c, 2), round(max(.06, hb), 2), round(max(.06, ht), 2), round(k[4] + o[4], 3), round(float(min(4, p[:, 1].max())), 2), nr])
    return o[0], off, neu
if __name__ == '__main__':
    from multiprocessing import Pool
    neu = []; erg = collections.defaultdict(list); za = collections.Counter(); ord_ = sorted(range(len(d['obj'])), key=lambda i: d['obj'][i][0])
    with Pool(4) as po:
        for e in po.imap_unordered(pruefe, ord_, 40):
            if e: erg[e[0]].append(e[1]); neu += e[2]; za[e[0]] += len(e[2])
    for n, l in sorted(erg.items(), key=lambda x: -sum(np.array(x[1]) > .3)):
        if max(l) > .3: print(n, len(l), 'offen', sum(x > .3 for x in l), 'm', round(float(np.mean(l)), 2), 'K', za[n], end='; ')
    print('\nneu', len(neu), 'alt', len(d['koll']))
    if '--schreib' in sys.argv: d['koll'] += sorted(neu, key=lambda k: k[6]); json.dump(d, open(P, 'w'), separators=(',', ':'), ensure_ascii=False)
