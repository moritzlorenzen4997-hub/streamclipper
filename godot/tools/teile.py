"""Zerlegt Skelett und Golem in ihre geschlossenen Einzelteile. Je Teil ein eigener Knochen, also bleibt es bei einem
Zeichenaufruf je Material, egal wie viele Knochen fliegen. Aufruf: teile.py <assets/alt>
Ergebnis: <name>_teile.gltf und teile.json: je Teil [Gelenk, Mitte xyz, halbe Maße xyz]"""
import sys, json, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from ad_model import Gltf
from ragdoll import Datei
ord_ = sys.argv[1]; info = {}; rg = np.random.default_rng(5)
for n in ('skelett', 'skelett2', 'skelett3', 'golem'):
    D = Datei(f'{ord_}/{n}.gltf'); T = []  # (Material, Punkte, Normalen, UV, Farbe, Dreiecke, Gelenk, Schlüssel)
    for m in D.j['meshes']:
        for p in m['primitives']:
            a = p['attributes']; P, N, U, C, J, W = (D.acc(a[k]).astype(float) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'COLOR_0', 'JOINTS_0', 'WEIGHTS_0')); I = D.acc(p['indices']).reshape(-1, 3).astype(int); mat = D.j['materials'][p['material']]['name']
            dom = J[np.arange(len(J)), W.argmax(1)].astype(int); u, inv = np.unique(P.round(3), axis=0, return_inverse=True); inv = inv.ravel(); Q = inv[I]; k, l = connected_components(coo_matrix((np.ones(len(Q) * 2), (np.r_[Q[:, 0], Q[:, 1]], np.r_[Q[:, 1], Q[:, 2]])), shape=(len(u),) * 2)); l = l[inv]
            for c in range(k):
                s = np.where(l == c)[0]; mp = np.full(len(P), -1); mp[s] = np.arange(len(s)); t = mp[I[(l[I[:, 0]] == c)]]; b = int(np.bincount(dom[s]).argmax()); d = np.ptp(P[s], 0); mi = (P[s].max(0) + P[s].min(0)) / 2; key = f'g{b}'
                if n != 'golem':
                    if mat in ('M_hair', 'M_metal') and mi[0] < -.1: key = 'waffe'
                    elif mat == 'M_cloth': key = f'tuch{b}'
                    elif b == 4 and mat == 'M_bone' and mi[1] < 1.605 and d[0] > .05: key = 'kiefer'
                    elif b in (1, 2) and d[0] > .2: key = f'rippe{int((mi[1] - 1.1) / .13)}'
                    elif b in (0, 1, 2) and d[0] < .06: key = f'wirbel{int((mi[1] - .98) / .2)}' if mi[2] < 0 else 'rippe1'
                    elif b == 9 or b == 6: key = f'g{b}'
                elif mat == 'M_rock': key = f'fels{c}'
                T.append([p['material'], P[s], N[s], U[s], C[s], t, b, key, mi])
    if n == 'golem':  # Glut an den nächsten Brocken heften, dazu kleine Splitter im Leib verstecken
        fels = [t for t in T if t[7][:4] == 'fels']
        for t in T:
            if t[7][:4] != 'fels': f = min((f for f in fels if f[6] == t[6]), key=lambda f: np.linalg.norm(f[8] - t[8])); t[7] = f[7]
        for i in range(12):
            f = fels[rg.integers(len(fels))]; g = fels[rg.integers(len(fels))]; k = rg.uniform(.22, .4); m = g[8] + rg.uniform(-.05, .05, 3); s = np.arange(len(f[1])); T.append([f[0], (f[1] - f[8]) * k + m, f[2], f[3], f[4], f[5], g[6], f'split{i}', m])
    keys = sorted({t[7] for t in T}); g = Gltf(); g.j['materials'] = D.j['materials']; g.j['textures'] = D.j['textures']; g.j['images'] = D.j['images']; g.j['samplers'] = D.j['samplers']; mitte = {}; info[n] = []
    for k in keys:
        A = np.concatenate([t[1] for t in T if t[7] == k]); lo, hi = A.min(0), A.max(0); mitte[k] = (lo + hi) / 2; b = np.bincount([t[6] for t in T if t[7] == k for _ in t[1]]).argmax(); info[n].append([int(b)] + [round(float(x), 3) for x in (*mitte[k], *((hi - lo) / 2))])
    nd = g.j['nodes']; nd.append(dict(name='Figur', children=list(range(1, len(keys) + 2)))); nd += [dict(name=f't{i}', translation=[float(x) for x in mitte[k]]) for i, k in enumerate(keys)]
    ib = np.tile(np.eye(4), (len(keys), 1, 1)); ib[:, 3, :3] = [-mitte[k] for k in keys]; g.j['skins'] = [dict(joints=list(range(1, len(keys) + 1)), inverseBindMatrices=g.acc(ib.reshape(-1, 16).astype('f4'), 'MAT4', 5126))]; pr = []
    for m in sorted({t[0] for t in T}):
        l = [t for t in T if t[0] == m]; o = np.cumsum([0] + [len(t[1]) for t in l]); c = lambda i: np.concatenate([t[i] for t in l]).astype('f4'); j = np.zeros((o[-1], 4), 'u2'); j[:, 0] = np.concatenate([np.full(len(t[1]), keys.index(t[7])) for t in l]); w = np.zeros((o[-1], 4), 'f4'); w[:, 0] = 1
        pr.append(dict(attributes=dict(POSITION=g.acc(c(1), 'VEC3', 5126, 34962, True), NORMAL=g.acc(c(2), 'VEC3', 5126, 34962), TEXCOORD_0=g.acc(c(3), 'VEC2', 5126, 34962), COLOR_0=g.acc(c(4), 'VEC3', 5126, 34962), JOINTS_0=g.acc(j, 'VEC4', 5123, 34962), WEIGHTS_0=g.acc(w, 'VEC4', 5126, 34962)), indices=g.acc(np.concatenate([t[5] + o[i] for i, t in enumerate(l)]).astype('u4').ravel(), 'SCALAR', 5125, 34963), material=m))
    g.j['meshes'].append(dict(name='Teile', primitives=pr)); nd.append(dict(name='Teile', mesh=0, skin=0)); g.save(f'{ord_}/{n}_teile.gltf'); print(n, len(keys), 'Teile', keys)
json.dump(info, open(f'{ord_}/teile.json', 'w'))
