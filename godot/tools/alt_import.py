"""Wandelt die Ausgabe von alt_export.js in glTF. Aufruf: alt_import.py <json-Ordner> <ziel>"""
import sys, json, base64, io, os
import numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation as Ro
from scipy.ndimage import gaussian_filter as gf
from ad_model import Gltf
src, out = sys.argv[1:3]; os.makedirs(out + '/tex', exist_ok=True)
for n in ('held', 'skelett', 'skelett2', 'skelett3', 'gloeckner', 'golem', 'ranke', 'rankenmutter'):
    d = json.load(open(f'{src}/{n}.json')); g = Gltf(); J = len(d['par']); inv = np.array(d['inv']).reshape(-1, 4, 4)  # spaltenweise
    mats = {}
    for k, t in d['tex'].items():
        im = Image.open(io.BytesIO(base64.b64decode(t['d'].split(',')[1]))).convert('RGBA'); a = np.asarray(im); al = a[..., 3]; mask = al.min() < 128; nm = f'tex/{n if n[:3] != "ske" else "skelett"}_{k}'; rgb = a[..., :3].astype(float)
        if mask:
            w = (al > 127).astype(float); q = rgb.copy(); q[al < 128] = 0
            for r in (3, 12, 40):
                b = gf(q * w[..., None], (r, r, 0)); s = gf(w, r); f = b / np.maximum(s, 1e-3)[..., None]; rgb = np.where((al < 128)[..., None] & (s > .02)[..., None] & (rgb.sum(-1, keepdims=True) < 3), f, rgb)
            Image.fromarray(np.dstack([rgb.clip(0, 255), al]).astype('uint8')).save(out + '/' + nm + '.png'); u = nm + '.png'
        else: Image.fromarray(rgb.astype('uint8')).save(out + '/' + nm + '.jpg', quality=90); u = nm + '.jpg'
        L = gf(rgb.mean(-1), .8); L = L / max(20, L.mean()) * 3.; dx = np.roll(L, 1, 1) - np.roll(L, -1, 1); dy = np.roll(L, 1, 0) - np.roll(L, -1, 0); v = np.stack([dx, dy, np.ones_like(dx)], -1); v /= np.linalg.norm(v, axis=-1, keepdims=True); Image.fromarray(((v * .5 + .5) * 255).astype('uint8')).resize((512, 512)).save(out + '/' + nm + '_n.jpg', quality=90)
        m = dict(name='M_' + k, pbrMetallicRoughness=dict(metallicFactor=min(t['metal'], .7), roughnessFactor=t['rough'], baseColorTexture=dict(index=g.tex(u))), normalTexture=dict(index=g.tex(nm + '_n.jpg')))
        if k in ('cloth', 'leather') or k[0] == 'h' and k not in ('hFace',): m['doubleSided'] = True
        if mask: m.update(alphaMode='MASK', alphaCutoff=.5)
        if k == 'glow': m['emissiveFactor'] = [1, .35, .08]; m['name'] = 'M_glut'
        mats[k] = len(g.j['materials']); g.j['materials'].append(m)
    par = d['par']; W0 = np.linalg.inv(inv.transpose(0, 2, 1))
    def lok(G): return np.array([G[i] if par[i] < 0 else np.linalg.inv(G[par[i]]) @ G[i] for i in range(J)])
    def trs(M):
        s = np.linalg.norm(M[:3, :3], axis=0); s = np.maximum(s, 1e-4); return M[:3, 3], Ro.from_matrix(M[:3, :3] / s).as_quat(), s
    g.j['nodes'].append(dict(name='Figur', children=[])); L0 = lok(W0); jn = []
    for i in range(J):
        t, r, s = trs(L0[i]); jn.append(len(g.j['nodes'])); g.j['nodes'].append(dict(name=f'b{i}', translation=t.tolist(), rotation=r.tolist(), scale=s.tolist()))
    for i in range(J): g.j['nodes'][0 if par[i] < 0 else jn[par[i]]].setdefault('children', []).append(jn[i])
    g.j['skins'] = [dict(joints=jn, inverseBindMatrices=g.acc(inv.reshape(-1, 16).astype('f4'), 'MAT4', 5126))]
    gr = {}
    for m in d['meshes']: gr.setdefault('Umhang' if m['cap'] else 'Klinge' if n == 'held' and m['mat'] == 'x0' else 'Koerper', {}).setdefault(m['mat'], []).append(m)
    tri = 0
    for mn, by in gr.items():
        pr = []
        for k, ms in by.items():
            V = []; I = []; o = 0
            for m in ms:
                p = np.array(m['pos']).reshape(-1, 3); c = np.array(m['col']).reshape(-1, 3) if m['col'] else np.ones_like(p); r = d['tex'][k]['r']; u = np.array(m['uv']).reshape(-1, 2); u = (u - [r[0], r[1]]) / [r[2] - r[0], r[3] - r[1]]; u[:, 1] = 1 - u[:, 1]
                V.append(np.hstack([p, np.array(m['nor']).reshape(-1, 3), u, c.clip(0, 1), np.array(m['ji']).reshape(-1, 4), np.array(m['jw']).reshape(-1, 4)])); I += [np.array(m['idx']) + o]; o += len(p)
            V = np.vstack(V); I = np.concatenate(I); V, ix = np.unique(V.round(4), axis=0, return_inverse=True); I = ix.ravel()[I].reshape(-1, 3); I = I[(I[:, 0] != I[:, 1]) & (I[:, 1] != I[:, 2]) & (I[:, 0] != I[:, 2])]; tri += len(I)
            w = V[:, 15:19]; w = w / np.maximum(w.sum(1, keepdims=True), 1e-6); nr = V[:, 3:6]; nr = nr / np.maximum(np.linalg.norm(nr, axis=1, keepdims=True), 1e-6); f = lambda a, ty, ct=5126, dt='f4', mm=False: g.acc(a.astype(dt), ty, ct, 34962, mm)
            pr.append(dict(attributes=dict(POSITION=f(V[:, :3], 'VEC3', mm=True), NORMAL=f(nr, 'VEC3'), TEXCOORD_0=f(V[:, 6:8], 'VEC2'), COLOR_0=f(V[:, 8:11], 'VEC3'), JOINTS_0=f(V[:, 11:15], 'VEC4', 5123, 'u2'), WEIGHTS_0=f(w, 'VEC4')), indices=g.acc(I.astype('u4').ravel(), 'SCALAR', 5125, 34963), material=mats[k]))
        g.j['meshes'].append(dict(name=mn, primitives=pr)); g.j['nodes'][0]['children'].append(len(g.j['nodes'])); g.j['nodes'].append(dict(name=mn, mesh=len(g.j['meshes']) - 1, skin=0))
    g.j['animations'] = []; info = {}
    for cn, c in d['clips'].items():
        F = np.array(c['f']).reshape(len(c['f']), J, 4, 4).transpose(0, 1, 3, 2)
        if c['loop']:  # besten Schleifenpunkt suchen, Ende in den Anfang blenden
            X = F[:, :, :3, :].reshape(len(F), -1); lo = 9 if cn not in ('steh', 'rede') else len(F) * 3 // 5; hi = len(F) - 6; e = [np.abs(X[q:q + 5] - X[:5]).sum() for q in range(lo, hi)]; e = np.array(e); q = lo + (int(np.argmax(e < e.min() * 1.6 + .01)) if lo == 9 else int(e.argmin())); 
            while q + 1 < hi and e[q + 1 - lo] < e[q - lo]: q += 1
            K = F[:q + 1].copy(); b = 5
            for z in range(b + 1):
                t = z / b; K[q - b + z] = K[q - b + z] * (1 - t) + (F[0] if z == b else F[0] + (F[q - b + z] - F[q])) * t
            F = K
        T = [];  Q = []; Sc = []
        for fr in F:
            q = [trs(m) for m in lok(fr)]; T.append([x[0] for x in q]); Q.append([x[1] for x in q]); Sc.append([x[2] for x in q])
        T, Q, Sc = np.array(T), np.array(Q), np.array(Sc)
        for z in range(1, len(Q)): Q[z] *= np.where((Q[z] * Q[z - 1]).sum(-1) < 0, -1, 1)[:, None]
        ti = g.acc((np.arange(len(F)) / c['fps']).astype('f4'), 'SCALAR', 5126, None, True); an = dict(name=cn, channels=[], samplers=[])
        for i in range(J):
            for path, A in (('translation', T), ('rotation', Q), ('scale', Sc)):
                a = A[:, i]
                if np.ptp(a, axis=0).max() < 2e-4 and np.abs(a[0] - trs(L0[i])[dict(translation=0, rotation=1, scale=2)[path]]).max() < 2e-3: continue
                if np.ptp(a, axis=0).max() < 2e-4: a = a[:1]; tq = g.acc(np.zeros(1, 'f4'), 'SCALAR', 5126, None, True)
                else: tq = ti
                an['channels'].append(dict(sampler=len(an['samplers']), target=dict(node=jn[i], path=path))); an['samplers'].append(dict(input=tq, output=g.acc(a.astype('f4'), 'VEC4' if path == 'rotation' else 'VEC3', 5126)))
        g.j['animations'].append(an); info[cn] = round((len(F) - 1) / c['fps'], 2)
    g.save(f'{out}/{n}.gltf'); print(n, tri, info)
