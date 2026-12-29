"""Schädel, Kiefer und Füße der Skelette als weiche Formen (Abstandsfeld -> Netz), ersetzt die alten Kugeln und Kästen in assets/alt.
bl/bin/python tools/blender/knochen.py   (aus godot/, einmalig: asset.extras.knochen)"""
import sys, numpy as np, bpy; sys.path.insert(0, 'tools'); from glaetten import *
from skimage.measure import marching_cubes
def ell(p, m, r): q = (p - m) / r; k = np.linalg.norm(q, axis=-1); return (k - 1) * min(r)
def kap(p, a, b, ra, rb=None): a = np.array(a, float); b = np.array(b, float); d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (((rb or ra) - ra) * t))
def dazu(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def weg(a, b, k): return -dazu(-a, b, k)
def V(*a): return np.array(a, float)
def schaedel(p):
    d = ell(p, V(0, 1.738, -.018), (.074, .080, .098)); d = dazu(d, ell(p, V(0, 1.672, .038), (.050, .056, .050)), .03); d = dazu(d, ell(p, V(0, 1.632, .056), (.035, .020, .036)), .016)
    for s in (-1, 1): d = dazu(d, kap(p, (s * .062, 1.676, .018), (s * .036, 1.664, .076), .009, .012), .012); d = dazu(d, kap(p, (s * .050, 1.722, .066), (s * .012, 1.716, .088), .010), .012)
    d = dazu(d, kap(p, (0, 1.706, .086), (0, 1.688, .096), .007), .008); v = d
    for s in (-1, 1): d = weg(d, ell(p, V(s * .034, 1.695, .092), (.021, .018, .036)), .006); d = weg(d, ell(p, V(s * .092, 1.692, .034), (.024, .032, .030)), .02)
    d = weg(d, ell(p, V(0, 1.660, .098), (.010, .017, .022)), .004); return d, v
def kiefer(p):
    d = kap(p, (0, 1.588, .078), (0, 1.588, .072), .014)
    for s in (-1, 1): d = dazu(d, kap(p, (s * .014, 1.588, .078), (s * .040, 1.598, .030), .012, .010), .01); d = dazu(d, kap(p, (s * .042, 1.598, .028), (s * .054, 1.655, -.002), .009, .007), .01)
    return d, d
def fuss(p):          # Kasten -1..1 in x, y, z der alten Füße: 6 cm breit, 4 cm hoch, 20 cm lang
    d = dazu(ell(p, V(0, -.004, -.075), (.019, .017, .026)), ell(p, V(0, .008, -.035), (.022, .018, .030)), .012)
    for i in range(5): x = (i - 2) * .0125; l = .060 - abs(i - 1.2) * .006; d = dazu(d, kap(p, (x * .6, .006, -.012), (x * 1.15, -.010, l - .012), .0075, .0062), .006); d = np.minimum(d, dazu(kap(p, (x * 1.15, -.010, l), (x * 1.2, -.013, l + .032), .0062, .0056), d, .003))
    return d, d
def netz(f, lo, hi, h, ziel):
    n = np.ceil((np.array(hi) - lo) / h).astype(int) + 1; ax = [lo[i] + np.arange(n[i]) * h for i in range(3)]; p = np.stack(np.meshgrid(*ax, indexing='ij'), -1); d, _ = f(p); v, t, _, _ = marching_cubes(d, 0); v = v * h + lo
    me = bpy.data.meshes.new('k'); me.from_pydata(v.tolist(), [], t[:, ::-1].tolist()); o = bpy.data.objects.new('k', me); bpy.context.collection.objects.link(o); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, ziel / len(t)); m.use_symmetry = False
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); v = np.array([x.co for x in e.vertices]); t = np.array([x.vertices for x in e.loop_triangles])
    if (np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]) * (v[t].mean(1) - v.mean(0))).sum() < 0: t = t[:, ::-1]
    e_ = 1e-3; q = lambda a: f(v + a)[0]; N = ein(np.stack([q(V(e_, 0, 0)) - q(V(-e_, 0, 0)), q(V(0, e_, 0)) - q(V(0, -e_, 0)), q(V(0, 0, e_)) - q(V(0, 0, -e_))], -1)); a, b = f(v); return v, t, N, np.clip(1 + b * 30, .22, 1)     # tiefe Höhlen dunkler
KN = dict(schaedel=netz(schaedel, V(-.1, 1.59, -.14), V(.1, 1.84, .13), .0045, 1300), kiefer=netz(kiefer, V(-.08, 1.55, -.03), V(.08, 1.68, .11), .0045, 300), fuss=netz(fuss, V(-.04, -.04, -.12), V(.04, .045, .12), .003, 520))
def lauf(name):
    d = Datei(f'assets/alt/{name}.gltf')
    if d.j['asset'].get('extras', {}).get('knochen'): return print('schon', name)
    for m in d.j['meshes']:
        for p in m['primitives']:
            if d.j['materials'][p['material']].get('name') != 'M_bone': continue
            W, F = d.flaeche(p); P = W['POSITION']; g = gruppen(P, np.ptp(P, 0).max() * 1e-5); st = stuecke(F, g); bleibt = np.ones(len(F), bool); neu = []; sch = None
            for s in np.unique(st):
                f = F[st == s]; v = np.unique(f); lo, hi = P[v].min(0), P[v].max(0); c = (lo + hi) / 2; n8 = len(np.unique(g[v])); art = None
                if len(f) == 600 and n8 == 302 and c[1] > 1.5: art = 'schaedel'; sch = v[0]
                elif len(f) == 60 and c[1] > 1.5: art = 'kiefer'
                elif len(f) == 12 and hi[1] < .12 and hi[2] - lo[2] > .12: art = 'fuss'
                if art is None: continue
                bleibt &= st != s; v0, t, N, dunkel = KN[art]; ort = v0 + (V(c[0], .031, .055) if art == 'fuss' else 0); o = v[0]; k = len(v0); w = {a: np.repeat(b[o:o + 1], k, 0) for a, b in W.items()}; w.update(POSITION=ort, NORMAL=N)
                if 'COLOR_0' in W: w['COLOR_0'] = w['COLOR_0'].copy(); w['COLOR_0'][:, :3] *= dunkel[:, None]
                neu.append((w, t)); print(name, art, lo.round(2), hi.round(2), len(t))
            F = F[bleibt]; nr = np.unique(F); um = np.full(len(P), -1); um[nr] = np.arange(len(nr)); F = um[F]; W = {a: b[nr] for a, b in W.items()}
            for w, t in neu: F = np.concatenate([F, t + len(W['POSITION'])]); W = {a: np.concatenate([W[a], w[a]]) for a in W}
            d.setze(p, W, F)
    d.j['asset'].setdefault('extras', {})['knochen'] = 1; d.speichere('knochen')
for n in 'skelett skelett2 skelett3 skelett_teile skelett2_teile skelett3_teile gloeckner'.split(): lauf(n)
