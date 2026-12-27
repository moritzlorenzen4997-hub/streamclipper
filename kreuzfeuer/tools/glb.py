# Kleiner GLB-Leser: Netze im Bindungsraum, Skelett und Animationen als numpy-Felder.
import io, json, struct
import numpy as np
from PIL import Image
CT = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

def quat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])

def trs(t, r, s):
    m = np.eye(4); m[:3, :3] = quat(r) * np.asarray(s); m[:3, 3] = t
    return m

class Glb:
    def __init__(self, path):
        b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
        self.j = json.loads(b[20:20 + n]); self.bin = b[28 + n:]; self.nodes = self.j['nodes']; self.par = {}
        for i, nd in enumerate(self.nodes):
            for c in nd.get('children', []): self.par[c] = i
        self.name = {nd.get('name', ''): i for i, nd in enumerate(self.nodes)}
        self.tex = [np.asarray(Image.open(io.BytesIO(self.view(im['bufferView']))).convert('RGB')) for im in self.j.get('images', [])]
        self.anims = {a['name'].split('|')[-1]: a for a in self.j.get('animations', [])}
        self.skin = self.j['skins'][0] if self.j.get('skins') else None
        if self.skin:
            self.joints = self.skin['joints']; self.ibm = self.acc(self.skin['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)

    def view(self, i):
        v = self.j['bufferViews'][i]; o = v.get('byteOffset', 0); return self.bin[o:o + v['byteLength']]

    def acc(self, i):
        a = self.j['accessors'][i]; dt = np.dtype(CT[a['componentType']]); k = NC[a['type']]; v = self.j['bufferViews'][a['bufferView']]
        o = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride') or dt.itemsize * k
        r = np.ndarray((a['count'], k), dt, self.bin, o, (st, dt.itemsize)).copy()
        return r.astype(float) / np.iinfo(dt).max if a.get('normalized') else r

    def local(self, i, pose=None):
        n = self.nodes[i]
        if 'matrix' in n: return np.array(n['matrix']).reshape(4, 4).T
        p = (pose or {}).get(i, {})
        return trs(p.get('translation', n.get('translation', [0, 0, 0])), p.get('rotation', n.get('rotation', [0, 0, 0, 1])), p.get('scale', n.get('scale', [1, 1, 1])))

    def world(self, i, pose=None):
        m = self.local(i, pose)
        while i in self.par: i = self.par[i]; m = self.local(i, pose) @ m
        return m

    def sample(self, lib, clip, t):
        """Pose dieser Figur aus einer Animation der Datei lib (Knochen werden über den Namen zugeordnet)."""
        a = lib.anims[clip]; pose = {}
        for c in a['channels']:
            nm = lib.nodes[c['target']['node']].get('name'); i = self.name.get(nm)
            if i is None: continue
            s = a['samplers'][c['sampler']]; key = (clip, c['sampler']); ca = lib.__dict__.setdefault('cache', {})
            if key not in ca: ca[key] = (lib.acc(s['input'])[:, 0], lib.acc(s['output']))
            T, V = ca[key]; path = c['target']['path']; k = int(np.searchsorted(T, t, 'right'))
            if s.get('interpolation') == 'CUBICSPLINE': V = V.reshape(len(T), 3, -1)[:, 1]
            if k <= 0: v = V[0]
            elif k >= len(T): v = V[-1]
            else:
                f = 0 if s.get('interpolation') == 'STEP' else (t - T[k - 1]) / (T[k] - T[k - 1]); a0, b0 = V[k - 1], V[k]
                if path == 'rotation' and np.dot(a0, b0) < 0: b0 = -b0
                v = a0 * (1 - f) + b0 * f
            pose.setdefault(i, {})[path] = v / np.linalg.norm(v) if path == 'rotation' else v
        return pose

    def dur(self, clip): return max(float(self.acc(s['input'])[-1, 0]) for s in self.anims[clip]['samplers'])

    def parts(self):
        """(Name, Material, Punkte, Dreiecke, UV, Gelenke, Gewichte); ohne Haut werden Gelenke None."""
        for i, n in enumerate(self.nodes):
            if 'mesh' not in n: continue
            for p in self.j['meshes'][n['mesh']]['primitives']:
                at = p['attributes']; V = self.acc(at['POSITION']).astype(float); F = self.acc(p['indices'])[:, 0].reshape(-1, 3).astype(int)
                uv = self.acc(at['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in at else np.zeros((len(V), 2)); m = self.j['materials'][p['material']] if 'material' in p else {}
                sk = 'skin' in n and 'JOINTS_0' in at
                yield i, n['name'], m, V, F, uv, (self.acc(at['JOINTS_0']).astype(int) if sk else None), (self.acc(at['WEIGHTS_0']).astype(float) if sk else None)
