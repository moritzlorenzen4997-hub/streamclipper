"""Held: überträgt aufgenommene Schwerthiebe aus menschen/anim.gltf auf sein Skelett (gespiegelt, er führt die Klinge links)
und gibt dem Umhang drei eigene Knochen, damit er hängt und nachschwingt, statt als Brett am Rücken zu kleben. Mehrfach aufrufbar."""
import sys, os, json, numpy as np
from scipy.spatial.transform import Rotation as R
sys.path.insert(0, os.path.dirname(__file__))
from ragdoll import Datei
H, Q = Datei('assets/alt/held.gltf'), Datei('assets/menschen/anim.gltf'); W = Datei('assets/dinge/w_schwert.gltf')
KL = {'hieb': 'arm1', 'hieb2': 'arm2', 'hieb3': 'zwei3', 'slam': 'zwei'}
def sp(q): return R.from_quat(np.asarray(q.as_quat()) * [1, -1, -1, 1])      # Spiegelung an der Körpermitte
def spv(v): return np.asarray(v) * [-1, 1, 1]
def zu(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); c = np.cross(a, b); d = a @ b
    return R.identity() if np.linalg.norm(c) < 1e-6 else R.from_rotvec(c / np.linalg.norm(c) * np.arctan2(np.linalg.norm(c), d))
PAAR = [('b0', 'hip', None), ('b1', 'spine1', None), ('b2', 'chest', None), ('b3', 'neck', None), ('b4', 'head', None)]
for l, s in ((('b5', 'b6', 'b7'), 'R'), (('b8', 'b9', 'b10'), 'L')): PAAR += [(l[0], 'arm_' + s, 'forearm_' + s), (l[1], 'forearm_' + s, 'hand_' + s), (l[2], 'hand_' + s, 'finger_' + s)]
for l, s in ((('b11', 'b12', 'b13'), 'R'), (('b14', 'b15', 'b16'), 'L')): PAAR += [(l[0], 'thigh_' + s, 'leg_' + s), (l[1], 'leg_' + s, 'foot_' + s), (l[2], 'foot_' + s, None)]
hr = H.welt({i: (np.array(n.get('translation', [0, 0, 0]), float), np.array(n.get('rotation', [0, 0, 0, 1]), float)) for i, n in enumerate(H.N)})
qr = Q.welt({i: (np.array(n.get('translation', [0, 0, 0]), float), np.array(n.get('rotation', [0, 0, 0, 1]), float)) for i, n in enumerate(Q.N)})
def punkte(D, m): p = D.j['meshes'][m]['primitives'][0]['attributes']; return D.acc(p['POSITION']).astype(float)
k = punkte(H, H.N[H.id['Klinge']]['mesh']) - hr[H.id['b7']][0]; kd = k[np.linalg.norm(k, axis=1).argmax()]            # Klingenspitze vom Griff aus
w = punkte(W, 0); wd = w[np.linalg.norm(w, axis=1).argmax()]; print('Klinge Held', kd.round(2), 'Schwert', wd.round(2))
A = {}
for b, s, z in PAAR: A[b] = zu([0, -1, 0], spv(qr[Q.id[z]][0] - qr[Q.id[s]][0])) if z and b not in ('b7', 'b10') else A[{'b7': 'b6', 'b10': 'b9'}[b]] if b in ('b7', 'b10') else R.identity()
par = {'b1': 'b0', 'b2': 'b1', 'b3': 'b2', 'b4': 'b3', 'b5': 'b2', 'b6': 'b5', 'b7': 'b6', 'b8': 'b2', 'b9': 'b8', 'b10': 'b9', 'b11': 'b0', 'b12': 'b11', 'b13': 'b12', 'b14': 'b0', 'b15': 'b14', 'b16': 'b15'}
for neu, alt in KL.items():
    L = max(Q.acc(s['input']).max() for a in Q.j['animations'] if a['name'] == alt for s in a['samplers']); n = int(round(L * 30)) + 1; rot = {b: [] for b, _, _ in PAAR}; hp = []
    for f in range(n):
        X = Q.welt(Q.pose(alt, f / 30)); G = {}
        for b, s, _ in PAAR: G[b] = sp(X[Q.id[s]][1] * qr[Q.id[s]][1].inv()) * A[b]
        ziel = spv(X[Q.id['weapon_R']][1].apply(wd)); G['b7'] = zu(G['b7'].apply(kd), ziel) * G['b7']
        p = spv(X[Q.id['hip']][0] - qr[Q.id['hip']][0]) * .95; pos = {'b0': hr[H.id['b0']][0] + p}
        for b, e in par.items(): pos[b] = pos[e] + G[e].apply(hr[H.id[b]][0] - hr[H.id[e]][0])
        p[1] += .09 - min(pos['b13'][1], pos['b16'][1]); hp.append(np.array(H.N[H.id['b0']]['translation']) + p)
        for b in rot: rot[b].append((G[par[b]].inv() * G[b] if b in par else G[b]).as_quat())
    H.raus([neu]); an = dict(name=neu, channels=[], samplers=[]); ti = H.neu(np.arange(n) / 30, 'SCALAR', True)
    def spur(node, pfad, v): an['samplers'].append(dict(input=ti, output=H.neu(np.array(v), 'VEC4' if pfad == 'rotation' else 'VEC3'), interpolation='LINEAR')); an['channels'].append(dict(sampler=len(an['samplers']) - 1, target=dict(node=node, path=pfad)))
    for b, q in rot.items():
        q = np.array(q)
        for i in range(1, n): q[i] *= 1 if q[i] @ q[i - 1] >= 0 else -1
        spur(H.id[b], 'rotation', q)
    spur(H.id['b0'], 'translation', hp); H.j['animations'].append(an); print(neu, alt, round(L, 2), 's')
# Umhang: k1 bis zur Hüfte, k2 und k3 frei hängend
if 'k1' not in H.id:
    KN = [('k1', 'b2', [0, 1.30, -.04]), ('k2', 'k1', [0, .98, -.08]), ('k3', 'k2', [0, .62, -.10])]; wo = {b: hr[H.id[b]][0] for b in H.id}; sk = H.j['skins'][0]
    ib = H.acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).copy()
    for a, e, p in KN:
        p = np.array(p); wo[a] = p; H.N.append(dict(name=a, translation=(p - wo[e]).tolist(), rotation=[0., 0., 0., 1.])); H.id[a] = len(H.N) - 1; H.N[H.id[e]].setdefault('children', []).append(H.id[a]); sk['joints'].append(H.id[a]); m = np.eye(4); m[3, :3] = -p; ib = np.concatenate([ib, m[None]])
    v = H.neu(ib.reshape(-1, 16), 'MAT4'); sk['inverseBindMatrices'] = v; k0 = len(sk['joints']) - 3
    pr = H.j['meshes'][H.N[H.id['Umhang']]['mesh']]['primitives'][0]; P = H.acc(pr['attributes']['POSITION']); J = H.acc(pr['attributes']['JOINTS_0']).astype(int); G = H.acc(pr['attributes']['WEIGHTS_0']).astype(float); G /= G.sum(1, keepdims=True); st = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
    y = P[:, 1]; print('Umhang Höhe', y.min(), y.max()); t1, t2, t3 = st(1.36, 1.14, y), st(1.10, .86, y), st(.74, .50, y); JJ = np.zeros((len(P), 4), 'u2'); WW = np.zeros((len(P), 4), 'f4')
    for i in range(len(P)):
        g = {}
        for a, b in zip(J[i], G[i]): g[a] = g.get(a, 0) + b * (1 - t1[i])
        g[k0] = t1[i] * (1 - t2[i]); g[k0 + 1] = t1[i] * t2[i] * (1 - t3[i]); g[k0 + 2] = t1[i] * t2[i] * t3[i]; o = sorted(g.items(), key=lambda e: -e[1])[:4]; s = sum(e[1] for e in o)
        for z, (a, b) in enumerate(o): JJ[i, z] = a if b > 0 else 0; WW[i, z] = b / s
    while len(H.b) % 4: H.b.append(0)
    H.j['bufferViews'].append(dict(buffer=0, byteOffset=len(H.b), byteLength=JJ.nbytes)); H.b += JJ.tobytes(); H.j['accessors'].append(dict(bufferView=len(H.j['bufferViews']) - 1, componentType=5123, count=len(JJ), type='VEC4')); pr['attributes']['JOINTS_0'] = len(H.j['accessors']) - 1
    pr['attributes']['WEIGHTS_0'] = H.neu(WW, 'VEC4'); pr['attributes']['TEXCOORD_1'] = H.neu(np.stack([np.arctan2(-P[:, 0], -P[:, 2]), y], 1), 'VEC2')    # Winkel und Höhe in Ruhe: daran hängen die Falten
H.sichern()
