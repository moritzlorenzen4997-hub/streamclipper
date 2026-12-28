# Bildhauer für Comicfiguren: weiche Formen aus verschmelzenden Körpern (Abstandsfunktionen), daraus ein glattes Netz,
# automatische Hautgewichte und gemalte Texturen (Farbe, Fellstriche, Kantenlicht, Verschattung, Glanz, Teamfarbe).
import math
import numpy as np
import human
from human import BONES, BI, NB, PAR, Mover, axr, ease
from forms import Kit, PI
F32 = np.float32
# Material -> (Rauheit, Metall, Leuchten, Muster)
MAT = dict(fur=(0.72, 0, 0, 'fur'), skin=(0.45, 0, 0, 'skin'), hide=(0.5, 0, 0, 'hide'), scale=(0.36, 0, 0, 'scale'), steel=(0.27, 0.5, 0, 'steel'), gold=(0.25, 0.5, 0, 'steel'), cloth=(0.78, 0, 0, 'cloth'), leather=(0.46, 0, 0, 'leather'), wood=(0.58, 0, 0, 'wood'),
           stone=(0.72, 0, 0, 'stone'), horn=(0.32, 0, 0, 'horn'), eye=(0.10, 0, 0, ''), wet=(0.14, 0, 0, ''), glow=(0.3, 0, 0.55, ''), hot=(0.3, 0, 1.0, ''), feather=(0.66, 0, 0, 'feather'), moss=(0.85, 0, 0, 'moss'), gem=(0.06, 0.1, 0.25, 'gem'))
CODE = {k: i for i, k in enumerate(MAT)}
def rm(m): return (CODE[m] / 32, 0, 0, 0)     # Kennung für Teile aus dem Kit
def V3(a): return np.asarray(a, F32)
def _loc(p, c, R): q = p - V3(c); return q if R is None else q @ V3(R)
def Rx(a): return axr(np.array([1., 0, 0]), a)
def Ry(a): return axr(np.array([0, 1., 0]), a)
def Rz(a): return axr(np.array([0, 0, 1.]), a)
# ---- Formen: jede liefert eine Funktion Punkte -> Abstand ----
def E(c, r, R=None):
    r = V3((r, r, r) if np.isscalar(r) else r)
    def f(p): q = _loc(p, c, R); a = np.linalg.norm(q / r, axis=1); b = np.linalg.norm(q / (r * r), axis=1); return np.where(a < 1e-3, -r.min(), a * (a - 1) / np.maximum(b, 1e-6))
    return f
def C(a, b, ra, rb=None):
    a, b = V3(a), V3(b); rb = ra if rb is None else rb; d = b - a; L = float(d @ d)
    def f(p): q = p - a; t = np.clip(q @ d / L, 0, 1); return np.linalg.norm(q - t[:, None] * d, axis=1) - (ra + (rb - ra) * t)
    return f
def B(c, s, rad=0.03, R=None):
    s = V3(s) / 2 - rad
    def f(p): q = np.abs(_loc(p, c, R)) - s; return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - rad
    return f
def Tor(c, R0, r, R=None, sc=(1, 1)):
    def f(p): q = _loc(p, c, R); return np.hypot(np.hypot(q[:, 0] / sc[0], q[:, 2] / sc[1]) - R0, q[:, 1]) * 1.0 - r
    return f
def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * 0.25
def U(k, *fs):
    def f(p):
        d = fs[0](p)
        for g in fs[1:]: d = smin(d, g(p), k)
        return d
    return f
def Chain(pts, rs, k=0.03):
    if len(pts) > 2:   # weich geschwungen (Catmull-Rom)
        A = np.c_[np.array(pts, float), np.array(rs, float)]; Q = [A[0]]
        for i in range(len(A) - 1):
            p0, p1, p2, p3 = A[max(0, i - 1)], A[i], A[i + 1], A[min(len(A) - 1, i + 2)]
            for t in (0.25, 0.5, 0.75, 1.0) if len(A) < 9 else (0.5, 1.0): Q.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
        Q = np.array(Q); pts, rs, k = Q[:, :3], np.maximum(Q[:, 3], 0.002), min(k, 0.014)
    return U(k, *[C(a, b, r0, r1) for a, b, r0, r1 in zip(pts, pts[1:], rs, rs[1:])])
def Off(f, o): return lambda p: f(p) - o
def Cut(f, g, k=0.0): return lambda p: -smin(-f(p), g(p), k)
def And(f, g, k=0.0): return lambda p: -smin(-f(p), -g(p), k)
def Half(n, d): n = V3(n) / np.linalg.norm(n); return lambda p: p @ n - d     # innen: p·n < d
def Tri(a, b, c, t):
    a, b, c = V3(a), V3(b), V3(c); n = np.cross(b - a, c - a); n = n / np.linalg.norm(n); E3 = ((a, b), (b, c), (c, a))
    def f(p):
        ins = np.ones(len(p), bool); d = np.full(len(p), 9.0, F32)
        for u, v in E3: e = v - u; w = p - u; k = np.clip(w @ e / (e @ e), 0, 1); d = np.minimum(d, np.linalg.norm(w - k[:, None] * e, axis=1)); ins &= (np.cross(n, e) @ w.T) >= 0
        return np.where(ins, np.abs((p - a) @ n), d) - t
    return f
def Shell(f, t, *cuts, k=0.02):
    """Schale der Dicke t auf einer Form, begrenzt durch weitere Formen"""
    g = lambda p: np.maximum(f(p) - t, -(f(p) + 0.02))
    for c in cuts: g = And(g, c, k)
    return g
def mir(f): return lambda p: f(p * V3((-1, 1, 1)))
# ---- Rauschen ----
def noise(p, s=0):
    i = np.floor(p).astype(np.int64); f = p - i; f = f * f * (3 - 2 * f); r = 0
    for k in range(8):
        o = np.array([k & 1, k >> 1 & 1, k >> 2]); q = i + o; h = (q[:, 0] * 374761393 + q[:, 1] * 668265263 + q[:, 2] * 1274126177 + s * 982451653) & 0xffffffff; h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff; h = (h ^ (h >> 16)) & 0xffff; w = np.prod(np.where(o, f, 1 - f), axis=1); r = r + w * h / 65535
    return r
def fbm(p, s=0): return noise(p, s) * 0.6 + noise(p * 2.1, s + 1) * 0.28 + noise(p * 4.3, s + 2) * 0.12
def pattern(kind, p, n):
    """gemaltes Muster: Helligkeitsfaktor um 1"""
    x, y, z = p.T; b = (fbm(p * 5, 9) - 0.5)
    if kind == 'fur': q = np.c_[x * 30, y * 7 + noise(p * 9, 3) * 1.6, z * 30]; s = noise(q, 1) * 0.65 + noise(q * 2.2, 2) * 0.35; return 1 + b * 0.16 + np.clip((s - 0.56) * 4, 0, 1) * 0.15 - np.clip((0.40 - s) * 4, 0, 1) * 0.13
    if kind == 'feather':
        u = np.arctan2(x, z) * 9; v = y * 17; r = np.floor(v); a = (u + (r % 2) * 0.5) % 1 - 0.5; w = v - r; e = w - 1.7 * a * a; return 1 + b * 0.12 + np.where((e > 0) & (e < 0.16), 0.20, 0) - np.where((e <= 0) & (e > -0.22), 0.16, 0)
    if kind == 'scale':
        u = np.arctan2(x, np.abs(y) + 0.3) * 13; v = z * 17 + y * 6; r = np.floor(v); a = (u + (r % 2) * 0.5) % 1 - 0.5; e = v - r - 2.0 * a * a; return 1 + b * 0.14 + np.clip(0.18 - np.abs(e - 0.12), 0, 1) * 1.0 - np.where((e <= 0) & (e > -0.2), 0.15, 0)
    if kind == 'cloth': return 1 + b * 0.20 + (noise(np.c_[x * 60, y * 60, z * 60], 4) - 0.5) * 0.07
    if kind == 'leather': return 1 + b * 0.24 + np.clip((noise(p * 26, 5) - 0.62) * 4, 0, 1) * 0.12 - np.clip((0.3 - noise(p * 15, 6)) * 5, 0, 1) * 0.14
    if kind == 'steel': s = noise(np.c_[x * 5, y * 40, z * 5], 7); return 1 + b * 0.14 + (s - 0.5) * 0.12 + np.clip((noise(p * np.array([34, 9, 34]) + 7, 8) - 0.83) * 9, 0, 1) * 0.22
    if kind == 'wood': s = noise(np.c_[x * 34, y * 4, z * 34], 10); l = np.abs((s * 4) % 1 - 0.5); return 1 + b * 0.18 - np.clip(0.16 - l, 0, 1) * 1.9 + (s - 0.5) * 0.16
    if kind == 'stone': c = np.abs(fbm(p * 6.5, 12) - 0.5); return 1 + (np.round(noise(p * 9, 13) * 4) / 4 - 0.5) * 0.24 - np.clip((0.022 - c) * 45, 0, 1) * 0.42 + np.clip((0.045 - np.abs(c - 0.045)) * 20, 0, 1) * 0.07
    if kind == 'horn': return 1 + b * 0.2 + np.sin(y * 95 + z * 40) * 0.05
    if kind == 'hide': return 1 + b * 0.22 - np.clip((0.35 - noise(p * 20, 14)) * 4, 0, 1) * 0.12
    if kind == 'moss': return 1 + b * 0.3 + (noise(p * 34, 15) - 0.5) * 0.5
    if kind == 'gem': return 1 + (np.round(noise(p * 11, 16) * 3) / 3 - 0.4) * 0.8
    return 1 + b * 0.08
class Part:
    def __init__(s, h, dens, slot=False, bb=None): s.slot = slot; s.bb = bb or (((-1.5, 1.5),) * 3 if slot else ((-1.5, 1.5), (-0.3, 2.6), (-1.9, 1.9))); s.h = h; s.dens = dens; s.pr = []; s.pa = []
    def add(s, f, col, mat, bone, k=0.035, team=0, mirror=False):
        """verschmilzt eine Form mit dem Teil; mirror = zusätzlich gespiegelt (Knochen .l -> .r)"""
        s.pr.append((f, V3(col), CODE[mat], bone, k, float(team), 0))
        if mirror: s.pr.append((mir(f), V3(col), CODE[mat], bone[:-2] + '.r' if isinstance(bone, str) and bone.endswith('.l') else bone, k, float(team), 0))
    def cut(s, f, k=0.02, col=None, mat='skin', mirror=False):
        s.pr.append((f, None if col is None else V3(col), CODE[mat], None, k, 0.0, 1))
        if mirror: s.pr.append((mir(f), None if col is None else V3(col), CODE[mat], None, k, 0.0, 1))
    def paint(s, f, col, mat=None, team=None, soft=0.003, mirror=False, a=1.0, last=0):
        """malt auf alle bisher angesetzten Formen (last = nur auf die letzten n)"""
        for g in ((f, mir(f)) if mirror else (f,)): s.pa.append((g, None if col is None else V3(col), None if mat is None else CODE[mat], team, soft, a, len(s.pr) - last if last else 0, len(s.pr)))
    tf = None
    def tr(s, p): return p if s.tf is None else (p - s.tf[1] - s.tf[2]) @ s.tf[0] + s.tf[1]
    def d(s, p):
        p = s.tr(p)
        d = np.full(len(p), 9.0, F32)
        for f, _, _, _, k, _, c in s.pr: d = -smin(-d, f(p), k) if c else smin(d, f(p), k)
        return d
    def chunks(s, fn, p, n=200000):
        return np.concatenate([fn(p[i:i + n]) for i in range(0, len(p), n)]) if len(p) else fn(p)
    def grad(s, p, e=0.003):
        g = np.stack([s.chunks(s.d, p + V3(o)) - s.chunks(s.d, p - V3(o)) for o in ((e, 0, 0), (0, e, 0), (0, 0, e))], 1); return g / (np.linalg.norm(g, axis=1)[:, None] + 1e-9)
    def look(s, p):
        """Farbe, Material (Rauheit, Metall, Leuchten, Team) und Muster an der Oberfläche"""
        p = s.tr(p); P = [q for q in s.pr if not q[6] or q[1] is not None]; D = np.stack([np.abs(q[0](p)) + (0.002 if q[6] else 0) for q in P]); w = np.exp(-np.clip((D - D.min(0)) / 0.0035, 0, 30)); w /= w.sum(0); col = w.T @ np.stack([q[1] for q in P]); M = np.array([MAT[list(MAT)[q[2]]][:3] for q in P], F32); m = w.T @ M; tm = w.T @ np.array([q[5] for q in P], F32); wi = w.argmax(0); ki = np.array([q[2] for q in P])[wi]; pi = np.array([i for i, q in enumerate(s.pr) if not q[6] or q[1] is not None])[wi]; soft_ = np.array([i for i, q in enumerate(s.pr) if not q[6] or q[1] is not None])
        for f, c, mt, t, so, a, i0, i1 in s.pa:
            k = np.clip(0.5 - f(p) / (2 * so), 0, 1) * a * w[(soft_ >= i0) & (soft_ < i1)].sum(0); kk = k[:, None]
            if c is not None: col = col * (1 - kk) + c * kk
            if mt is not None: m = m * (1 - kk) + np.array(MAT[list(MAT)[mt]][:3], F32) * kk; ki = np.where(k > 0.5, mt, ki)
            if t is not None: tm = tm * (1 - k) + t * k
        return col, np.c_[m, tm], ki
    def weights(s, p, nb, idx, sig=0.045):
        p = s.tr(p); W = np.zeros((len(p), nb)); L = [(q[0](p), q[3]) for q in s.pr if not q[6]]; D = np.stack([x[0] for x in L]); w = np.exp(-np.clip((D - D.min(0)) / sig, 0, 12))
        for (d, b), a in zip(L, w):
            if callable(b): W += b(p) * a[:, None]
            else: W[:, idx(b)] += a
        W[W < W.max(1, keepdims=True) * 0.04] = 0; return W / W.sum(1, keepdims=True)

class Fig:
    def __init__(s, lod, nb=NB, idx=None, tris=(12000, 4200), size=(1024, 512)): s.lod = lod; s.nb = nb; s.idx = idx or (lambda b: BI[b] if isinstance(b, str) else b); s.parts = []; s.K = Kit(nb, lod); s.tris = tris[lod]; s.size = size[lod]
    def part(s, h=0.014, dens=1.0, slot=False, bb=None): p = Part(h * (1 if s.lod == 0 else 1.5), dens, slot, bb); s.parts.append(p); return p
    def mesh(s):
        from skimage.measure import marching_cubes
        import fast_simplification
        out = []
        for q in s.parts:   # Netz je Teil
            g = np.stack(np.meshgrid(*[np.arange(a, b, 0.06) for a, b in q.bb], indexing='ij'), -1).reshape(-1, 3).astype(F32); d = q.chunks(q.d, g); k = g[d < 0.07]; lo, hi = k.min(0) - 0.05, k.max(0) + 0.05; n = np.ceil((hi - lo) / q.h).astype(int) + 1
            ax = [lo[i] + np.arange(n[i]) * q.h for i in range(3)]; G = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3).astype(F32); D = q.chunks(q.d, G).reshape(n); P, Fa, _, _ = marching_cubes(D, 0.0, spacing=(q.h,) * 3); P = (P + lo).astype(F32); a, b, c = P[Fa[:, 0]], P[Fa[:, 1]], P[Fa[:, 2]]; q.area = np.linalg.norm(np.cross(b - a, c - a), axis=1).sum() * q.dens; gr = q.grad(a[:200] / 3 + b[:200] / 3 + c[:200] / 3); 
            if (np.cross(b - a, c - a)[:200] * gr).sum() < 0: Fa = Fa[:, ::-1]
            out.append((P, Fa.astype(np.int64)))
        have = sum(len(c['L']) for c in s.K.c); left = max(1500, s.tris - have); tot = sum(q.area for q in s.parts) or 1; A = []
        for (P, Fa), q in zip(out, s.parts):
            t = max(80, int(left * q.area / tot))
            if t < len(Fa): P, Fa = fast_simplification.simplify(P, Fa.astype(np.int32), target_count=t, agg=3)[:2]; P = np.asarray(P, F32); Fa = np.asarray(Fa).astype(np.int64)
            for _ in range(2): P = P - q.grad(P) * np.clip(q.chunks(q.d, P), -0.02, 0.02)[:, None]
            A.append(dict(P=P, L=Fa, N=q.grad(P)[Fa], W=q.weights(P, s.nb, s.idx), q=q))
        for c in s.K.c: A.append(dict(P=c['P'].astype(F32), L=c['L'], N=c['N'], W=c['W'], q=None, C=c['C'], tm=c['tm'], kd=np.round(c['rm'][..., 0] * 32).astype(int)))
        return A
    def bake(s):
        """fügt alles zusammen, wickelt ab und malt die Texturen"""
        import xatlas
        from scipy.ndimage import distance_transform_edt, zoom
        A = s.mesh(); P = []; T = []; N = []; W = []; pid = []; C = []; TM = []; KD = []; sc = []; o = 0
        for i, a in enumerate(A): n = len(a['L']); P.append(a['P']); T.append(a['L'] + o); o += len(a['P']); N.append(a['N'].reshape(-1, 3)); W.append(a['W']); pid += [i] * n; C.append(a.get('C', np.zeros((n, 3, 3)))); TM.append(a.get('tm', np.zeros((n, 3)))); KD.append(a.get('kd', np.zeros((n, 3), int))[:, 0]); sc += [math.sqrt(a['q'].dens) if a['q'] else 0.8] * len(a['P'])
        P, T, N, W, C, TM, KD, pid, sc = np.concatenate(P), np.concatenate(T), np.concatenate(N), np.concatenate(W), np.concatenate(C), np.concatenate(TM), np.concatenate(KD), np.array(pid), np.array(sc)
        # Ecken mit gleicher Lage und Normale zusammenfassen
        key = np.c_[T.ravel(), np.round(N * 40)].astype(np.int64); u, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); vp = P[T.ravel()[first]]; vn = N[first]; vw = W[T.ravel()[first]]; f = inv.reshape(-1, 3); S = s.size
        at = xatlas.Atlas(); at.add_mesh((vp * sc[T.ravel()[first]][:, None]).astype(F32), f.astype(np.uint32), vn.astype(F32)); po = xatlas.PackOptions(); po.resolution = S; po.padding = 5 if S > 600 else 3; po.bilinear = True; co = xatlas.ChartOptions(); co.max_iterations = 2; at.generate(co, po); vm, ix, uv = at[0]; aw, ah = at.width, at.height; uv = uv * [aw / max(aw, ah), ah / max(aw, ah)]
        tid = np.full((S, S), -1); BA = np.zeros((S, S, 3), F32); UV = uv[ix] * S
        for t in range(len(ix)):   # Dreiecke ins Bild zeichnen
            a, b, c = UV[t]; x0, y0 = np.floor(UV[t].min(0) - 0.5).astype(int); x1, y1 = np.ceil(UV[t].max(0) + 0.5).astype(int); x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, S), min(y1, S); de = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(de) < 1e-9 or x1 <= x0 or y1 <= y0: continue
            X, Y = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5); v = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / de; w = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / de; m = (v > -0.02) & (w > -0.02) & (v + w < 1.02)
            if m.any(): yy, xx = np.nonzero(m); tid[yy + y0, xx + x0] = t; BA[yy + y0, xx + x0] = np.c_[1 - v[m] - w[m], v[m], w[m]]
        J = np.nonzero(tid >= 0); t = tid[J]; ba = BA[J]; vm = vm.astype(int); tri = vm[ix]; p = (vp[tri[t]] * ba[..., None]).sum(1).astype(F32); n = (vn[tri[t]] * ba[..., None]).sum(1); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9; n = n.astype(F32)
        col = np.zeros((len(p), 3), F32); mt = np.zeros((len(p), 4), F32); ki = np.zeros(len(p), int); tp = pid[t]; cu = np.zeros(len(p), F32); ao = np.zeros(len(p), F32); names = list(MAT)
        for i, a in enumerate(A):
            q = tp == i
            if not q.any(): continue
            if a['q']:
                x = p[q]; x = x - n[q] * np.clip(a['q'].chunks(a['q'].d, x), -0.02, 0.02)[:, None]; p[q] = x; R = [a['q'].look(x[j:j + 150000]) for j in range(0, len(x), 150000)]; col[q] = np.concatenate([r[0] for r in R]); mt[q] = np.concatenate([r[1] for r in R]); ki[q] = np.concatenate([r[2] for r in R])
            else:
                tt = t[q]; b = ba[q]; col[q] = (C[tt] * b[..., None]).sum(1); k = KD[tt]; ki[q] = k; M = np.array([MAT[z][:3] for z in names], F32); mt[q, :3] = M[np.clip(k, 0, len(M) - 1)]; mt[q, 3] = (TM[tt] * b).sum(1)
        # Verschattung und Krümmung aus den Abstandsfunktionen, halb aufgelöst
        step = 3 if S > 600 else 2; sub = np.zeros((S, S), bool); sub[::step, ::step] = 1; g = distance_transform_edt(tid < 0, return_distances=False, return_indices=True); gy, gx = g[0][::step, ::step], g[1][::step, ::step]; lin = np.full((S, S), -1); lin[J] = np.arange(len(p)); li = lin[gy, gx].ravel(); q0, n0, i0 = p[li], n[li], tp[li]; oc = np.zeros(len(li), F32); cv = np.zeros(len(li), F32)
        rr = np.random.default_rng(1); dirs = rr.normal(size=(7, 3)).astype(F32); dirs /= np.linalg.norm(dirs, axis=1)[:, None]
        for h, dl, wt in ((0.03, 0.0, 0.30), (0.07, 0.5, 0.35), (0.13, 0.5, 0.35)):
            for d in (dirs[:4] if dl else dirs[:1]):
                y = q0 + (n0 + d * dl) * h; e = np.full(len(y), 9, F32)
                sl = np.array([bool(a['q'] and a['q'].slot) for a in A] )[i0]
                for a in s.parts:
                    if not a.slot: e = np.where(sl, e, np.minimum(e, a.chunks(a.d, y)))
                    else: z = i0 == s.parts.index(a); e[z] = np.minimum(e[z], a.chunks(a.d, y[z])) if z.any() else e[z]
                oc += np.clip(1 - e / (h * 0.92), 0, 1) * wt / (4 if dl else 1)
        for i, a in enumerate(A):
            q = i0 == i
            if a['q'] and q.any(): e = 0.016; x = q0[q]; L = sum(a['q'].chunks(a['q'].d, x + V3(o)) for o in ((e, 0, 0), (-e, 0, 0), (0, e, 0), (0, -e, 0), (0, 0, e), (0, 0, -e))) - 6 * a['q'].chunks(a['q'].d, x); cv[q] = np.clip(L / e, -1.2, 1.2)
        sh = gy.shape; up = lambda v: np.clip(zoom(v.reshape(sh), S / sh[0], order=1), -2, 2)[:S, :S]; ao = np.clip(up(oc)[J], 0, 1); cu = up(cv)[J]
        pt = np.ones(len(p))
        for k in np.unique(ki): q = ki == k; pt[q] = pattern(MAT[names[k]][3], p[q], n[q])
        yy = np.concatenate([a['P'][:, 1] for a in A if a['q'] and not a['q'].slot]); y0, y1 = yy.min(), yy.max(); gd = np.interp(p[:, 1], (y0, y0 + (y1 - y0) * 0.6, y1), (0.80, 1.0, 1.07)) * (0.95 + 0.09 * n[:, 1]); glow = mt[:, 2] > 0.2; base = col / 255; ed = np.clip(cu - 0.16, 0, 0.6) * 0.65; cr = np.clip(-cu - 0.05, 0, 0.8) * 0.70
        l = pt * gd * (1 - cr); c = base * l[:, None]; c = c + (1 - c) * (ed * (0.25 + 0.55 * base.max(1)))[:, None] * 0.6; dk = c ** 1.45 * np.array([0.92, 0.84, 1.02]) * 0.86; k = (ao * 0.95)[:, None]; c = c * (1 - k) + dk * 0.62 * k; c = np.where(glow[:, None], base, c)
        A1 = np.zeros((S, S, 3), F32); A2 = np.zeros((S, S, 3), F32); A1[J] = np.clip(c, 0, 1); A2[J] = np.c_[mt[:, 0] * (1 - ed * 0.4), np.clip(mt[:, 3], 0, 1), np.where(glow, 0.55 + mt[:, 2] * 0.45, mt[:, 1] * 0.8)]; A1 = A1[g[0], g[1]]; A2 = A2[g[0], g[1]]
        vao = np.ones(len(vm)); return dict(P=vp[vm], N=vn[vm], W=vw[vm], UV=uv, L=ix.astype(np.int64), col=(A1 * 255).round().astype(np.uint8), mat=(A2 * 255).round().astype(np.uint8))

class Rig:
    """Zweibeiner: Gelenke für die Bewegungen; w = Schulterbreite, leg = Beinhöhe ..."""
    def __init__(s, hip=0.50, chest=0.80, neck=1.08, sh=(0.27, 1.02), el=(0.43, 0.80), wr=(0.52, 0.58), foot=0.15, top=1.75, z=0.0):
        H = {'hips': (0, hip, z), 'spine': (0, hip + 0.10, z), 'chest': (0, chest, z), 'head': (0, neck, z)}; kn = hip * 0.54
        for x, S in (('l', 1), ('r', -1)): H.update({'upperarm.' + x: (S * sh[0], sh[1], z), 'lowerarm.' + x: (S * el[0], el[1], z), 'hand.' + x: (S * wr[0], wr[1], z + 0.02), 'upperleg.' + x: (S * foot, hip - 0.03, z), 'lowerleg.' + x: (S * foot * 1.05, kn, z + 0.015), 'foot.' + x: (S * foot * 1.08, 0.10, z)})
        s.H = {k: np.array(v, float) for k, v in H.items()}; d = s.H['hand.l'] - s.H['lowerarm.l']; d /= np.linalg.norm(d); s.grip = {'l': s.H['hand.l'] + d * 0.075, 'r': s.H['hand.r'] + d * [-1, 1, 1] * 0.075}; s.tall = top; s.tail = None; s.cy = None
def make(build, h, rig, libs, mo):
    def extra(lod, names, g_):
        m = build(lod); b = m.b; M = m.bake(); k = h / b.tall; q = np.isin(M['W'].argmax(1), range(16)); b.P = M['P'][q].astype(float); b.W = M['W'][q]
        if len(b.P) < 13380: b.P = np.resize(b.P, (13380, 3)); b.W = np.resize(b.W, (13380, NB))
        M['P'] = M['P'] * k; mv = Mover(b, rig, libs, b.cy); cl = {}; rg = {}
        for c, v in mo.items():
            if isinstance(v, list): cl[c] = sum(x[3] for x in v); rg[c] = v; continue
            nm, a, e = v; lib = next(l for l in mv.libs if nm in l.anims); du = lib.dur(nm); e = e or du
            if a == 'schlag': g = mv.g; ts = np.arange(0, du, 0.05); hw = np.array([[(g.world(g.name[z], g.sample(lib, nm, t)))[1, 3] for z in ('hand.r', 'hand.l')] for t in ts]); tp = ts[int(np.diff(hw, axis=0).min(1).argmin())]; a = float(max(0, tp - 0.5)); e = float(min(du, tp + 0.45))
            cl[c] = e - a; rg[c] = (nm, a)
        Sk = np.diag([k, k, k, 1.0]); Si = np.diag([1 / k, 1 / k, 1 / k, 1.0])
        def seq(L, t):
            s0 = 0
            for i, (nm, a, e, d) in enumerate(L):
                if t <= s0 + d or i == len(L) - 1:
                    X = mv.at(nm, a + (e - a) * min(1, (t - s0) / d))
                    if i and t - s0 < 0.14: z = ease((t - s0) / 0.14); q = L[i - 1]; X = X * z + mv.at(q[0], q[2]) * (1 - z)
                    return X
                s0 += d
        def tail(X, c, u):
            p0, p1 = (np.array(v, float) for v in b.tail); w = 2 * PI * u; H = X[0]; n = 1 if c in ('idle', 'win') else 2; a = 0.30 * math.sin(w * n) if c in ('idle', 'run', 'win') else 0.45 * math.sin(PI * min(1, u * 1.3)); r1 = H[:3, :3] @ Ry(a) @ Rx(0.12 * math.sin(w * n + 1)); r2 = r1 @ Ry(0.9 * a * math.cos(0.8) + 0.18 * math.sin(w * n - 1)) @ Rx(0.12 * math.sin(w * n))
            o = H[:3, :3] @ p0 + H[:3, 3]; X[18, :3, :3] = r1; X[18, :3, 3] = o - r1 @ p0; o2 = r1 @ p1 + X[18, :3, 3]; X[19, :3, :3] = r2; X[19, :3, 3] = o2 - r2 @ p1; return X
        def pose(c, u, t):
            X = seq(rg[c], t) if isinstance(rg[c], list) else mv.at(rg[c][0], rg[c][1] + t); X = tail(X, c, u) if b.tail else mv.cape(X, c == 'run', u, c); return [Sk @ q @ Si for q in X]
        return dict(mesh=M, bones=list(range(NB)), clips=cl, pose=pose)
    return extra
