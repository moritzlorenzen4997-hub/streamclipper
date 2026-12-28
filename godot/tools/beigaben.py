"""Beigaben für die große Welt: offene Tore (ohne Torflügel) und die Eisfläche der Frostkrone.
Aufruf: beigaben.py <assets-Ordner> [0ad-Ordner für das Eis]"""
import json, sys, numpy as np
A = sys.argv[1] + '/orte/'; info = json.load(open(A + 'info.json')); zeig = 0
CT = {5123: '<u2', 5125: '<u4', 5126: '<f4', 5121: 'u1'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
for n, (bx, by, z0, z1) in {'mauertor': (4.25, 6.3, -.5, .5), 'imauertor': (6.3, 6.3, -2.15, -1.2)}.items():
    g = json.load(open(A + n + '.gltf')); b = bytearray(open(A + n + '.bin', 'rb').read())
    def acc(i): a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); return np.frombuffer(bytes(b), CT[a['componentType']], a['count'] * NC[a['type']], o).reshape(a['count'], -1), o
    for p in g['meshes'][0]['primitives']:
        P, _ = acc(p['attributes']['POSITION']); I, o = acc(p['indices']); T = I.reshape(-1, 3); q = P[T]
        weg = (np.abs(q[..., 0]).max(1) < bx) & (q[..., 1].max(1) < by) & (q[..., 2].min(1) > z0) & (q[..., 2].max(1) < z1)
        if zeig:
            w = np.abs(q[..., 0]).max(1) < 7
            for t in q[w][:: max(1, w.sum() // 60)]: print(n, len(T), weg.sum(), t.min(0).round(1), t.max(0).round(1))
        T2 = np.where(weg[:, None], 0, T).astype(I.dtype); b[o:o + T2.nbytes] = T2.tobytes(); print(n, 'Dreiecke', len(T), 'entfernt', int(weg.sum()))
    g['buffers'][0]['uri'] = n + '_auf.bin'; g['meshes'][0]['name'] = g['nodes'][0]['name'] = n + '_auf'
    if not zeig: open(A + n + '_auf.bin', 'wb').write(b); json.dump(g, open(A + n + '_auf.gltf', 'w')); info[n + '_auf'] = info[n]
if not zeig: json.dump(info, open(A + 'info.json', 'w'), indent=0, sort_keys=True)

if len(sys.argv) > 2:
    from PIL import Image
    T = sys.argv[2] + '/binaries/data/mods/public/art/textures/terrain/types/alpine_arctic/'; f = Image.open(T + 'ice_01.png').convert('RGB').resize((1024, 1024), Image.LANCZOS); a = np.asarray(f, float) / 255; a = np.clip(a * [1.25, 1.42, 1.55] + [.02, .05, .08], 0, 1); hoch = np.clip(a.mean(-1, keepdims=True) * 1.1, 0, 1)
    Image.fromarray((np.dstack([a, hoch]) * 255).astype('u1')).save(sys.argv[1] + '/boden/eis.webp', quality=88, method=6); Image.open(T + 'ice_01_norm.png').convert('RGB').resize((1024, 1024), Image.LANCZOS).save(sys.argv[1] + '/boden/eis_n.webp', quality=88, method=6)
