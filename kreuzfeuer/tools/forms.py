# Eigene Modelle als hochaufgelöste Flächen: Schlundwurm, Bohrbot, Bombenballon, Spitzhacke.
import math
import numpy as np
METAL, STEEL, GOLD = (0.38, 0.85, 0.2, 0), (0.28, 0.92, 0.15, 0), (0.28, 1, 0.1, 0)
WOOD, HIDE, WET, BONE, CLOTH, RUB = (0.7, 0, 0.9, 0), (0.42, 0, 0.7, 0), (0.18, 0, 0.3, 0), (0.35, 0, 0.3, 0), (0.6, 0, 0.35, 0), (0.75, 0.1, 0.6, 0)
PAINT = (0.34, 0.25, 0.2, 0); PI = math.pi
def rot(ax, a):
    c, s = math.cos(a), math.sin(a); m = np.eye(3); i, j = {'x': (1, 2), 'y': (2, 0), 'z': (0, 1)}[ax]; m[i, i] = m[j, j] = c; m[i, j] = -s; m[j, i] = s; return m
def mat(r=np.eye(3), t=(0, 0, 0)): m = np.eye(4); m[:3, :3] = r; m[:3, 3] = t; return m
def about(r, p): p = np.asarray(p, float); return mat(r, p - r @ p)

class Kit:
    """Sammelt Teile; jedes hängt an einem Knochen (Zahl) oder bekommt Gewichte je Punkt (Funktion)."""
    def __init__(self, B, lod): self.B = B; self.lod = lod; self.c = []
    def n(self, k, lo=3): return max(lo, round(k * (1 if self.lod == 0 else 0.55)))
    def add(self, P, Q, col, rm, bone, team=0, m=None, sharp=None, keep=False):
        P = np.asarray(P, float)
        if m is not None: P = P @ m[:3, :3].T + m[:3, 3]
        Q = np.asarray(Q); L = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]) if Q.shape[1] == 4 else Q
        ar = np.linalg.norm(np.cross(P[L[:, 1]] - P[L[:, 0]], P[L[:, 2]] - P[L[:, 0]]), axis=1); L = L[ar > 1e-10]
        if not keep:   # Flächen nach außen drehen
            a, b, c = P[L[:, 0]], P[L[:, 1]], P[L[:, 2]]; ce = P.mean(0) if not isinstance(keep, tuple) else 0
            if ((a + b + c) / 3 - ce)[:, :].ravel() @ np.cross(b - a, c - a).ravel() < 0: L = L[:, ::-1]
        fn = np.cross(P[L[:, 1]] - P[L[:, 0]], P[L[:, 2]] - P[L[:, 0]]); key = np.round(P * 5e4).astype(np.int64); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel()
        ln = np.linalg.norm(fn, axis=1)[:, None] + 1e-12; fu = fn / ln; vn = np.zeros((inv.max() + 1, 3))
        for a in range(3): np.add.at(vn, inv[L[:, a]], fn)
        vn /= np.linalg.norm(vn, axis=1)[:, None] + 1e-12; N = vn[inv[L]]
        if sharp: hard = (N * fu[:, None]).sum(2) < sharp; N[hard] = np.repeat(fu[:, None], 3, 1)[hard]
        if callable(col): C = np.array([col(p) for p in P])[L]
        elif isinstance(col, np.ndarray): C = col[L]
        else: C = np.tile(np.array(col, float), (len(L), 3, 1))
        tm = team[L] if isinstance(team, np.ndarray) else np.full((len(L), 3), float(team)); R = rm[L] if isinstance(rm, np.ndarray) else np.tile(np.array(rm, float), (len(L), 3, 1))
        W = np.zeros((len(P), self.B))
        if callable(bone):
            for i, p in enumerate(P):
                for b, w in bone(p): W[i, b] += w
        else: W[:, bone] = 1
        self.c.append(dict(P=P, L=L, N=N, C=C.astype(float), tm=tm, rm=R, W=W)); return P
    def grid(self, f, nu, nv, col, rm, bone, team=0, m=None, sharp=None, attr=None, keep=False):
        """f(u, v) mit u rundum (geschlossen) und v längs."""
        u = np.linspace(0, 1, nu + 1); v = np.linspace(0, 1, nv + 1); P = np.array([f(a % 1, b) for b in v for a in u]); i = np.arange(nu)[None] + np.arange(nv)[:, None] * (nu + 1); i = i.ravel(); Q = np.stack([i, i + nu + 1, i + nu + 2, i + 1], 1)
        if attr:
            X = [attr(a % 1, b) for b in v for a in u]; col = np.array([x[0] for x in X], float); team = np.array([x[1] for x in X], float); rm = np.array([x[2] if len(x) > 2 else rm for x in X], float)
        return self.add(P, Q, col, rm, bone, team, m, sharp, keep)
    def lathe(self, prof, n, col, rm, bone, team=0, m=None, sharp=0.6, mod=None):
        prof = np.array(prof, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(prof, axis=0), axis=1))]; s /= s[-1]; nv = len(prof) - 1
        def f(u, v): k = min(nv, round(v * nv)); r, y = prof[k]; a = -u * 2 * PI; r *= mod(u, k / nv) if mod else 1; return (r * math.sin(a), y, r * math.cos(a))
        return self.grid(f, self.n(n, 6), nv, col, rm, bone, team, m, sharp)
    def ball(self, r, c, col, rm, bone, team=0, sc=(1, 1, 1), n=20, m=None):
        c = np.array(c); nn = self.n(n, 6); return self.grid(lambda u, v: c + r * np.array(sc) * (math.sin(v * PI) * math.sin(-u * 2 * PI), -math.cos(v * PI), math.sin(v * PI) * math.cos(u * 2 * PI)), nn, max(4, nn // 2), col, rm, bone, team, m)
    def tube(self, path, r, col, rm, bone, team=0, n=10, m=None, mod=None):
        p = np.array(path, float); t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; a = np.zeros_like(t); up = np.array([0.31, 0.2, 0.93]); x = np.cross(t, up); x /= np.linalg.norm(x, axis=1)[:, None]; y = np.cross(t, x); k = len(p) - 1; R = r if callable(r) else lambda v: r
        return self.grid(lambda u, v: p[round(v * k)] + R(v) * (mod(u, v) if mod else 1) * (x[round(v * k)] * math.cos(u * 2 * PI) + y[round(v * k)] * math.sin(u * 2 * PI)), self.n(n, 5), k, col, rm, bone, team, m)
    def box(self, s, c, col, rm, bone, team=0, rad=0.05, m=None, k=None, bend=None):
        """Quader mit runden Kanten."""
        k = k or (3 if self.lod == 0 else 1); s = np.array(s, float) / 2; rad = min(rad, *(s * 0.98)); inn = s - rad; P = []; Q = []
        ang = np.linspace(-PI / 4, PI / 4, 2 * k + 1); g = np.r_[[-1.0], np.tan(ang) * 0, [1.0]]
        tt = [(-1, a) for a in np.linspace(-1, 0, k + 1)] + [(1, a) for a in np.linspace(0, 1, k + 1)]
        for ax in range(3):
            for sg in (-1, 1):
                o = len(P); n = len(tt)
                for (sa, a) in tt:
                    for (sb, b) in tt:
                        d = np.zeros(3); d[ax] = sg; d[(ax + 1) % 3] = math.tan(a * PI / 4); d[(ax + 2) % 3] = math.tan(b * PI / 4); d /= np.linalg.norm(d); e = np.zeros(3); e[ax] = sg; e[(ax + 1) % 3] = sa; e[(ax + 2) % 3] = sb; P.append(e * inn + d * rad)
                for i in range(n - 1):
                    for j in range(n - 1): q = [o + i * n + j, o + (i + 1) * n + j, o + (i + 1) * n + j + 1, o + i * n + j + 1]; Q.append(q if sg > 0 else q[::-1])
        P = np.array(P)
        if bend: P = np.array([bend(p) for p in P])
        return self.add(P if m is None else P @ m[:3, :3].T + m[:3, 3], Q, col, rm, bone, team, mat(t=c))
    def cone(self, r, h, c, dirv, col, rm, bone, team=0, n=12, curve=0.0, k=6):
        d = np.array(dirv, float); d /= np.linalg.norm(d); s = np.cross(d, [0.12, 0.9, 0.3]); s /= np.linalg.norm(s); v = np.arange(k + 1) / k; path = np.array(c) + d * (v * h)[:, None] + s * (curve * v ** 2)[:, None]
        return self.tube(path, lambda q: max(0.0015, r * (1 - q) ** 0.8), col, rm, bone, team, n)

def ease(x): x = min(1, max(0, x)); return x * x * (3 - 2 * x)

# ---- Spitzhacke für den Grabemeister (hängt in der rechten Hand) ----
def pickaxe(lod, names, g):
    k = names.index('handslot.r'); K = Kit(len(names), lod); B = np.linalg.inv(g.ibm[k]); y = np.linspace(-0.75, 1.15, 14)
    K.tube(np.c_[y * 0, y, y * 0], lambda v: 0.062 + 0.012 * math.sin(v * 9), (138, 84, 44), WOOD, k, m=B, n=12); K.lathe([(0.0, -0.86), (0.08, -0.84), (0.09, -0.74), (0.06, -0.7)], 14, (120, 126, 142), METAL, k, m=B)
    a = np.linspace(-1, 1, 25); path = np.c_[a * 0.78, 1.08 - 0.34 * a ** 2, a * 0]; K.tube(path, lambda v: 0.012 + 0.105 * (1 - abs(v * 2 - 1) ** 1.6), (205, 214, 226), STEEL, k, m=B, n=8); K.box((0.26, 0.24, 0.26), (0, 1.07, 0), (245, 190, 50), GOLD, k, rad=0.05, m=None)
    K.c[-1]['P'] = K.c[-1]['P'] @ B[:3, :3].T + B[:3, 3]; K.c[-1]['N'] = K.c[-1]['N'] @ (B[:3, :3] / np.cbrt(np.linalg.det(B[:3, :3]))).T
    return dict(chunks=K.c, bones=[], own=True, pose=None)

# ---- Schlundwurm: gepanzerter Rücken, vierteiliges Maul mit Zahnkränzen ----
def worm(lod, names, g):
    NB = 9; H = 1.9; K = Kit(NB + 1 + 4, lod); base = -0.5; seg = (H - base) / NB; NR = 13
    def bone(p): x = (p[1] - base) / seg - 0.5; i = int(np.clip(math.floor(x), 0, NB - 2)); f = float(np.clip(x - i, 0, 1)); return ((i, 1 - f), (i + 1, f))
    def rad(v): return 0.55 - 0.13 * v + 0.05 * math.sin(v * PI)
    def body(u, v):
        s = (v * NR) % 1; ridge = 1 + 0.09 * math.sin(s * PI) ** 0.55 - 0.05 * (s < 0.06); a = u * 2 * PI; back = max(0, -math.cos(a)); r = rad(v) * ridge * (1 + 0.05 * math.sin(a * 9 + v * 40) * back) * (1 + 0.07 * back)
        return (r * math.sin(-a), base + v * (H - base), r * math.cos(a))
    def bc(u, v):
        s = (v * NR) % 1; a = u * 2 * PI; f = math.cos(a); d = 0.55 + 0.45 * math.sin(s * PI) ** 0.6
        if f > 0.35: return np.array((255, 214, 168)) * d, 0, WET[:1] + (0, 0.3, 0)
        return np.array((206, 62, 116) if f > -0.25 else (150, 34, 92)) * (d + 0.08 * math.sin(u * 60) * math.sin(v * 90)), 0, HIDE
    K.grid(body, K.n(44), K.n(NR * 7, NR * 4), None, HIDE, bone, attr=bc)
    for i in range(1, NR):   # Rückenpanzer und Stacheln
        v = (i + 0.5) / NR; y = base + v * (H - base); r = rad(v) * 1.1
        for j in (-1, 0, 1):
            a = PI + j * 0.62; d = np.array((math.sin(a), 0.42, math.cos(a))); c = np.array((math.sin(a) * r * 0.95, y, math.cos(a) * r * 0.95)); K.cone(0.1 if j else 0.14, 0.24 if j else 0.42, c, d, (255, 238, 200), BONE, bone, n=9, curve=0.03, k=4)
        K.grid(lambda u, w, y=y, r=r: ((r * 1.13 + 0.03 * math.sin(w * PI)) * math.sin(PI + (u if u else 0) * 2.4 - 1.2) if u < 0.999 else 0, y + (w - 0.5) * 0.19, (r * 1.13 + 0.03 * math.sin(w * PI)) * math.cos(PI + u * 2.4 - 1.2)), 1, 1, (200, 200, 200), PAINT, bone, 1) if False else None
    for y, r in ((0.55, 0.545), (0.62, 0.55)): pass
    # Teamring mit Nieten
    v0 = 0.62; y0 = base + v0 * (H - base); r0 = rad(v0) * 1.12; K.lathe([(r0 - .04, y0 - 0.13), (r0 + 0.045, y0 - 0.12), (r0 + 0.06, y0), (r0 + 0.045, y0 + 0.12), (r0 - .04, y0 + 0.13)], 40, (215, 215, 215), PAINT, bone, 1)
    for e in (-0.13, 0.13): K.lathe([(r0, y0 + e - 0.03), (r0 + 0.075, y0 + e - 0.02), (r0 + 0.075, y0 + e + 0.02), (r0, y0 + e + 0.03)], 40, (250, 196, 60), GOLD, bone)
    for i in range(10): a = i / 10 * 2 * PI; K.ball(0.045, (math.sin(a) * (r0 + 0.06), y0, math.cos(a) * (r0 + 0.06)), (250, 200, 70), GOLD, bone, n=8)
    # Schlund
    hb = NB; ry = rad(1) * 1.05
    K.grid(lambda u, v: ((ry * (1 - v) ** 0.5 * 0.98 + 0.02) * math.sin(-u * 2 * PI), H + 0.03 - v * 0.62, (ry * (1 - v) ** 0.5 * 0.98 + 0.02) * math.cos(u * 2 * PI)), K.n(36), K.n(10), None, WET, hb, attr=lambda u, v: (np.array((210, 40, 60)) * (1 - v) ** 1.2 + (40, 4, 18), 0, WET), keep=True)
    for row, (rr, yy, n, h) in enumerate(((0.36, 0.02, 14, 0.2), (0.27, -0.1, 11, 0.17), (0.17, -0.22, 8, 0.14))):
        for i in range(n): a = (i + row * 0.5) / n * 2 * PI; K.cone(0.042, h, (math.sin(a) * rr, H + yy, math.cos(a) * rr), (-math.sin(a) * 0.8, 0.75, -math.cos(a) * 0.8), (255, 246, 222), BONE, hb, n=7, k=4)
    # vier Kieferlappen
    piv = []
    for q in range(4):
        a0 = PI / 4 + q * PI / 2; b = NB + 1 + q; ca, sa = math.cos(a0), math.sin(a0); piv.append(((sa * ry, H - 0.02, ca * ry), (ca, 0, -sa))); L = 0.74
        def lap(u, v, side):
            w = (u - 0.5) * 2; half = 0.80 * (1 - v ** 2.6) ** 0.62 + 0.02; ang = w * half; r = ry * (1.02 + 0.52 * math.sin(v * 1.9)) + side * (0.075 * (1 - v * 0.6) * (1 - abs(w) ** 4)); return (math.sin(a0 + ang * (1 - 0.25 * v)) * r, H - 0.04 + v * L, math.cos(a0 + ang * (1 - 0.25 * v)) * r)
        nu, nv = K.n(12), K.n(14); P = []; C = []; Rm = []; Q = []
        for side in (1, -0.1):
            o = len(P)
            for j in range(nv + 1):
                for i in range(nu + 1):
                    u, v = i / nu, j / nv; P.append(lap(u, v, side)); st = 0.82 + 0.18 * math.sin(v * 26)
                    C.append(np.array((188, 48, 104)) * st if side > 0 else np.array((238, 74, 92)) * (0.75 + 0.25 * math.sin(v * 20))); Rm.append(HIDE if side > 0 else WET)
            for j in range(nv):
                for i in range(nu): s = [o + j * (nu + 1) + i, o + j * (nu + 1) + i + 1, o + (j + 1) * (nu + 1) + i + 1, o + (j + 1) * (nu + 1) + i]; Q.append(s if side > 0 else s[::-1])
        K.add(P, Q, np.array(C, float), np.array(Rm, float), b, keep=True)
        for v in (0.18, 0.4, 0.62, 0.82):
            for u in (0.04, 0.96): p = np.array(lap(u, v, 0)); K.cone(0.05, 0.2 * (1.1 - v * 0.4), p, (-p[0], 0.28, -p[2]), (255, 246, 222), BONE, b, n=7, k=4, curve=0.02)
        p = np.array(lap(0.5, 0.97, 0)); K.cone(0.085, 0.4, p, (-p[0] * 0.75, 0.75, -p[2] * 0.75), (255, 240, 205), BONE, b, n=9, curve=0.02)
        for v, s in ((0.3, 0.075), (0.52, 0.055)):
            for u in (0.33, 0.67): p = np.array(lap(u, v, 0.85)); K.ball(s, p, (255, 196, 40), (0.2, 0, 0, 2.4), b, n=12)
    def pose(c, u, t):
        s = 2 * PI * u; lean = 0.09; open_ = 0.30 + 0.1 * math.sin(s); tw = 0
        ang = [0.07 * math.sin(s - i * 0.55) for i in range(NB)]; bx = [0.06 * math.sin(s - i * 0.7 + 1) for i in range(NB)]
        if c == 'run': bx = [0.13 * math.sin(s - i * 0.8) for i in range(NB)]; lean = 0.13; open_ = 0.12
        if c == 'atk':
            a = ease(u / 0.22) * -0.5 if u < 0.22 else -0.5 + 1.5 * ease((u - 0.22) / 0.16) if u < 0.38 else 1.0 * (1 - ease((u - 0.45) / 0.55)); lean = 0.09 + a * 0.2; bx = [x * 0.3 for x in bx]; open_ = 0.95 * ease(u / 0.2) if u < 0.33 else 0.95 * (1 - ease((u - 0.33) / 0.08)) if u < 0.45 else 0.3 * ease((u - 0.5) / 0.4)
        M = np.eye(4); out = []
        for i in range(NB): y = base + i * seg; M = M @ about(rot('x', lean * (i > 1) + ang[i]) @ rot('z', bx[i]), (0, y, 0)); out.append(M.copy())
        out.append(out[-1])
        for p, ax in piv:
            x = np.array(ax); th = open_ - 0.32; c_, s_ = math.cos(th), math.sin(th); X_ = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]]); r = np.eye(3) + s_ * X_ + (1 - c_) * X_ @ X_; out.append(out[NB] @ about(r, p))
        return out
    return dict(chunks=K.c, bones=list(range(NB + 5)), clips=dict(idle=2.0, run=0.9, atk=1.0), pose=pose)

# ---- Bohrbot: Kettenfahrwerk, genieteter Rumpf, Wendelbohrer, leuchtendes Auge ----
def driller(lod, names, g):
    K = Kit(5, lod); BODY, DRILL, HEAD, WHL = 1, 2, 3, 4; dark, grey, lite = (52, 58, 76), (128, 138, 158), (206, 214, 226)
    # Rumpf
    def wedge(p): p = p.copy(); k = (p[2] + 0.5); p[1] -= 0.16 * max(0, k) * (p[1] > 0); p[0] *= 1 - 0.12 * max(0, k); return p
    K.box((0.78, 0.5, 1.0), (0, 0.62, -0.08), (205, 205, 205), PAINT, BODY, 1, rad=0.12, bend=wedge); K.box((0.84, 0.1, 1.06), (0, 0.45, -0.06), dark, METAL, BODY, rad=0.04)
    K.box((0.5, 0.2, 0.42), (0, 0.9, -0.34), (170, 170, 170), PAINT, BODY, 1, rad=0.07)
    for s in (-1, 1):
        for z in (-0.45, -0.2, 0.05, 0.3): K.ball(0.032, (s * (0.4 - 0.05 * max(0, z)), 0.72 - 0.1 * max(0, z), z), (250, 200, 70), GOLD, BODY, n=8)
        K.box((0.05, 0.2, 0.5), (s * 0.4, 0.62, -0.1), (250, 196, 60), GOLD, BODY, rad=0.02)
        # Auspuff
        K.tube([(s * 0.2, 0.9, -0.5), (s * 0.24, 1.0, -0.6), (s * 0.26, 1.12, -0.64), (s * 0.26, 1.3, -0.65), (s * 0.26, 1.36, -0.65)], lambda v: 0.06 + 0.015 * (v > 0.9), grey, METAL, BODY, n=14); K.ball(0.045, (s * 0.26, 1.36, -0.65), (255, 120, 30), (0.4, 0, 0, 2.2), BODY, n=8, sc=(1, 0.4, 1))
        # Kette
        L, r, x = 0.36, 0.2, s * 0.5; N = 22; per = 4 * L + 2 * PI * r
        def loop(d):
            d %= per
            if d < 2 * L: return -L + d, 0.0, 0
            d -= 2 * L
            if d < PI * r: a = d / r; return L + math.sin(a) * r, r - math.cos(a) * r, a
            d -= PI * r
            if d < 2 * L: return L - d, 2 * r, PI
            a = (d - 2 * L) / r; return -L - math.sin(a) * r, r + math.cos(a) * r, PI + a
        P = np.array([(loop(i / 60 * per)[0], loop(i / 60 * per)[1]) for i in range(61)]); K.grid(lambda u, v: (x + (0.105 if 0.2 < u < 0.7 else -0.105), 0.045 + P[round(v * 60) % 60][1] * (0.93 if 0.45 < (u + 0.2) % 1 < 2 else 0.93) + 0.02, P[round(v * 60) % 60][0] * 0.97), 4, 60, dark, RUB, 0, sharp=0.7)
        for i in range(N): z, y, a = loop(i / N * per); K.box((0.25, 0.055, 0.085), (0, 0, 0), (70, 76, 94), METAL, 0, rad=0.018, m=mat(rot('x', -a), (x, y + 0.035, z)), k=1)
        for z, rr in ((-0.34, 0.15), (0, 0.13), (0.34, 0.15)):
            m = mat(rot('z', -s * PI / 2), (x + s * 0.075, 0.235, z)); K.lathe([(0, 0.075), (0.045, 0.075), (0.055, 0.05), (rr * 0.72, 0.035), (rr * 0.8, 0.06), (rr, 0.05), (rr, -0.02)], 22, grey, METAL, 0, m=m); K.ball(0.04, (x + s * 0.145, 0.235, z), (250, 200, 70), GOLD, 0, n=10)
        K.box((0.3, 0.07, 0.98), (x, 0.51, 0), (195, 195, 195), PAINT, BODY, 1, rad=0.03)
    # Kopf mit Auge
    K.ball(0.27, (0, 0.98, 0.06), lite, STEEL, HEAD, sc=(1.12, 0.92, 1), n=30); K.lathe([(0.3, 0), (0.325, 0.03), (0.3, 0.06)], 30, dark, METAL, HEAD, m=mat(t=(0, 0.9, 0.06)))
    m = mat(rot('x', PI / 2 - 0.12), (0, 1.0, 0.24)); K.lathe([(0.0, 0.0), (0.17, 0.0), (0.18, 0.1), (0.155, 0.14), (0.14, 0.1)], 30, dark, METAL, HEAD, m=m); K.ball(0.14, (0, 1.012, 0.31), (70, 235, 255), (0.1, 0, 0, 2.8), HEAD, sc=(1, 1, 0.55), n=22); K.ball(0.055, (0.015, 1.03, 0.385), (255, 255, 255), (0.1, 0, 0, 3), HEAD, sc=(1, 1, 0.4), n=12)
    K.box((0.4, 0.07, 0.16), (0, 1.17, 0.24), (225, 225, 225), PAINT, HEAD, 1, rad=0.03, m=mat(rot('x', 0.35)))
    K.tube([(0.16, 1.18, -0.02), (0.18, 1.32, -0.05), (0.2, 1.46, -0.1)], 0.014, grey, METAL, HEAD, n=8); K.ball(0.045, (0.2, 1.48, -0.1), (255, 70, 60), (0.2, 0, 0, 2.6), HEAD, n=12)
    # Bohrer mit Wendelnut (Achse z)
    c = np.array((0, 0.56, 0.52)); K.lathe([(0.0, -0.1), (0.3, -0.1), (0.33, -0.05), (0.33, 0.04), (0.29, 0.08)], 36, dark, METAL, DRILL, m=mat(rot('x', PI / 2), c)); 
    for i in range(8): a = i / 8 * 2 * PI; K.ball(0.03, c + (math.sin(a) * 0.315, math.cos(a) * 0.315, 0.0), (250, 200, 70), GOLD, DRILL, n=8, sc=(1, 1, 1.4))
    def groove(u, v): x = (u * 3 - v * 2.3) % 1; return min(1, max(0, (math.sin(x * PI) - 0.25) * 2.2)), x
    def dr(u, v): k, x = groove(u, v); r = 0.3 * (1 - v) ** 0.85 * (0.70 + 0.30 * k ** 0.6) + 0.004; a = u * 2 * PI; return (c[0] + math.sin(-a) * r, c[1] + math.cos(a) * r, c[2] + 0.07 + v * 0.95)
    K.grid(dr, K.n(72), K.n(60), None, STEEL, DRILL, attr=lambda u, v: ((np.array((244, 176, 48)) if groove(u, v)[0] > 0.97 and False else np.array((214, 222, 234)) * (0.42 + 0.58 * groove(u, v)[0])), 0, STEEL))
    e = [dr((0.5 + v * 2.3) / 3 % 1, v) for v in np.linspace(0.01, 0.96, 40)]
    for j in range(3):   # goldene Schneiden
        p = [np.array(dr(((0.5 + v * 2.3) / 3 + j / 3) % 1, v)) for v in np.linspace(0.005, 0.95, 34 if lod == 0 else 18)]; K.tube(p, lambda v: 0.026 * (1 - v * 0.75), (250, 190, 55), GOLD, DRILL, n=7)
    def pose(cl, u, t):
        s = 2 * PI * u; turns = {'idle': 1, 'run': 3, 'atk': 4}[cl]; b = 0.012 * math.sin(s * 2) if cl == 'idle' else 0.022 * abs(math.sin(s * 2)); kick = 0
        if cl == 'atk': kick = 0.16 * math.sin(min(1, u * 1.6) * PI) + 0.012 * math.sin(s * 14)
        bd = mat(rot('x', -0.03 * math.sin(s) if cl != 'atk' else 0.12 * kick / 0.16 * 0.6), (0, b, kick)); hd = bd @ about(rot('y', 0.28 * math.sin(s) if cl == 'idle' else 0), (0, 0.95, 0.06)); return [mat(t=(0, 0, kick * 0.6)), bd, bd @ about(rot('z', s * turns), c), hd, bd]
    return dict(chunks=K.c, bones=list(range(5)), clips=dict(idle=2.4, run=0.8, atk=0.7), pose=pose)

# ---- Bombenballon: Haifisch-Hülle, Korb mit Flechtwerk, Bomben, Knochenpilot ----
def balloon(lod, names, g):
    n0 = len(names); K = Kit(n0 + 3, lod); BAL, BAS, FIRE = n0, n0 + 1, n0 + 2; cy, RR = 2.12, 0.92; G = 14
    prof = lambda v: (RR * math.sin(min(1, v * 1.06) * PI * 0.5 / 0.56) if v < 0.56 else RR * math.cos((v - 0.56) / 0.44 * PI / 2) ** 0.92)
    def env(u, v): r = max(0.0, prof(v)) * (0.945 + 0.055 * abs(math.sin(u * G * PI)) ** 0.6) if v < 0.995 else 0; r = max(r, 0.24 if v < 0.12 else 0); a = u * 2 * PI; return (r * math.sin(-a), cy - 1.02 + v * 2.0, r * math.cos(a))
    X_ = lambda u: ((u + 0.5) % 1 - 0.5) * 14.0
    def lips(u): x = max(-3.1, min(3.1, X_(u))); m = 0.45 - 0.0143 * x * x; w = 0.012 + 0.088 * (1 - (x / 3.1) ** 2); return m - w, m + w
    wu = lambda u: ((u + 0.5) % 1 - 0.5) * (0.36 + 2.56 * ((u + 0.5) % 1 - 0.5) ** 2) % 1
    def wv(u, v): a, b = lips(u); return float(np.interp(v, (0, 0.27, 0.73, 1), (0, a, b, 1)))   # Netzlinien folgen den Lippen
    def col(u, r, v):
        x = X_(u); q = (r - 0.5) / 0.23
        if abs(x) < 3.05 and abs(q) <= 1.0: z = abs((x * 1.3 + (0.5 if q > 0 else 0)) % 1 - 0.5) * 2; return ((255, 250, 235), 0, BONE) if abs(q) > 0.95 - 0.75 * z else ((86, 10, 28), 0, CLOTH)
        if v < 0.13 or v > 0.93: return (150, 150, 150), 1, CLOTH
        return ((228, 228, 228), 1, CLOTH) if int(u * G) % 2 else ((255, 240, 212), 0, CLOTH)
    K.grid(lambda u, v: env(wu(u), wv(wu(u), v)), 140 if lod == 0 else 84, 60 if lod == 0 else 37, None, CLOTH, BAL, attr=lambda u, v: col(wu(u), v, wv(wu(u), v)))
    for s in (-1, 1):   # Augen
        a = s * 0.42; v = 0.70; r = prof(v) * 0.97; p = np.array((math.sin(a) * r, cy - 1.02 + v * 2, math.cos(a) * r)); K.ball(0.19, p, (255, 255, 250), (0.2, 0, 0, 0.12), BAL, n=20, sc=(1, 1.1, 0.75)); K.ball(0.085, p + (math.sin(a) * 0.115 - s * 0.03, -0.02, math.cos(a) * 0.115), (22, 16, 26), (0.1, 0, 0, 0), BAL, n=14); K.tube([p + (s * (-0.2 + 0.1 * i), 0.10 + 0.045 * i, 0.10 - 0.012 * i) for i in range(5)], lambda q: 0.012 + 0.05 * math.sin(q * PI) ** 0.5, (165, 165, 165), CLOTH, BAL, 1, n=8)
    K.lathe([(0.0, 0.1), (0.1, 0.09), (0.16, 0.03), (0.2, -0.03)], 20, (250, 196, 60), GOLD, BAL, m=mat(t=(0, cy + 0.96, 0))); K.lathe([(0.25, -0.04), (0.285, -0.02), (0.285, 0.03), (0.25, 0.05)], 30, (250, 196, 60), GOLD, BAL, m=mat(t=(0, cy - 1.0, 0)))
    for i in range(8): a = i / 8 * 2 * PI + 0.39; K.tube([(math.sin(a) * (0.27 + 0.09 * q), cy - 1.0 - 0.52 * q, math.cos(a) * (0.27 + 0.09 * q)) for q in (0, 0.5, 1)], 0.014, (196, 158, 104), WOOD, BAS, n=6)
    # Korb: Flechtwerk als echte Oberfläche
    nw = 30
    def bas(u, v): w = math.sin(u * nw * 2 * PI) * (1 if int(v * 7) % 2 else -1) * 0.016 * math.sin((v * 7 % 1) * PI); r = 0.32 + 0.06 * v + w; a = u * 2 * PI; return (r * math.sin(-a), 0.05 + v * 0.44, r * math.cos(a))
    K.grid(bas, 120 if lod == 0 else 60, 21 if lod == 0 else 14, None, WOOD, BAS, attr=lambda u, v: (np.array((190, 128, 66)) * (0.72 + 0.28 * math.sin((v * 7 % 1) * PI)) * (1 + 0.14 * math.sin(u * nw * 2 * PI) * (1 if int(v * 7) % 2 else -1)), 0, WOOD)); K.lathe([(0.0, 0.0), (0.3, 0.0), (0.34, 0.03), (0.32, 0.08)], 30, (120, 74, 38), WOOD, BAS); K.lathe([(0.0, 0.16), (0.33, 0.16)], 20, (90, 56, 30), WOOD, BAS)
    K.tube([(math.sin(a) * 0.385, 0.5, math.cos(a) * 0.385) for a in np.linspace(0, 2 * PI, 41)], 0.04, (210, 210, 210), CLOTH, BAS, 1, n=9)
    for i in range(5):   # Bomben am Korb
        a = i / 5 * 2 * PI + PI; p = np.array((math.sin(a) * 0.52, 0.2, math.cos(a) * 0.52)); K.ball(0.135, p, (48, 52, 68), (0.3, 0.75, 0.1, 0), BAS, n=20); K.lathe([(0.0, 0.05), (0.05, 0.05), (0.055, 0)], 12, (120, 126, 142), METAL, BAS, m=mat(t=p + (0, 0.115, 0))); K.tube([p + (0, 0.16, 0), p + (0.02, 0.2, 0.0), p + (0.05, 0.225, 0.01)], 0.012, (214, 190, 140), WOOD, BAS, n=6); K.ball(0.03, p + (0.055, 0.235, 0.01), (255, 170, 40), (0.3, 0, 0, 3.4), BAS, n=8)
    K.lathe([(0.09, 0), (0.1, 0.05), (0.07, 0.09)], 16, (120, 126, 142), METAL, BAS, m=mat(t=(0, 1.0 - 0.02, 0))) ; K.grid(lambda u, v: (0.075 * math.sin(v * PI) ** 0.7 * (1 - v * 0.5) * math.sin(-u * 2 * PI), 1.06 + v * 0.34, 0.075 * math.sin(v * PI) ** 0.7 * (1 - v * 0.5) * math.cos(u * 2 * PI)), 12, 10, (255, 150, 40), (0.5, 0, 0, 3.6), FIRE)
    def pose(c, u, t):
        s = 2 * PI * u; k = math.sin(min(1, u * 1.4) * PI) if c == 'atk' else 0; tilt = 0.05 if c == 'run' else 0; b = about(rot('x', tilt + 0.025 * math.sin(s) + 0.1 * k) @ rot('z', 0.035 * math.sin(s)), (0, 1.0, 0)); a = b @ about(rot('x', -0.03 * math.sin(s)), (0, 1.1, 0)); f = mat(np.diag([1, 1 + 0.25 * math.sin(s * 4), 1]), (0, -1.06 * 0.25 * math.sin(s * 4), 0)); return [a, b, b @ f]
    return dict(chunks=K.c, bones=[0, 1, 2], pose=pose)
