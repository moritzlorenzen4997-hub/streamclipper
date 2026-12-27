# Eigene Modelle als hochaufgelöste Flächen: Schlundwurm, Bohrbot, Bombenballon, Spitzhacke.
import math
import numpy as np
METAL, STEEL, GOLD = (0.38, 0.8, 0.2, 0), (0.28, 0.85, 0.15, 0), (0.3, 0.3, 0.1, 0.16)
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
        elif isinstance(col, np.ndarray) and col.ndim == 2: C = col[L]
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
    def box(self, s, c, col, rm, bone, team=0, rad=0.05, m=None, k=None, bend=None, back=True):
        """Quader mit runden Kanten."""
        k = k or (3 if self.lod == 0 else 1); s = np.array(s, float) / 2; rad = min(rad, *(s * 0.98)); inn = s - rad; P = []; Q = []
        ang = np.linspace(-PI / 4, PI / 4, 2 * k + 1); g = np.r_[[-1.0], np.tan(ang) * 0, [1.0]]
        tt = [(-1, a) for a in np.linspace(-1, 0, k + 1)] + [(1, a) for a in np.linspace(0, 1, k + 1)]
        for ax in range(3):
            for sg in (-1, 1):
                if not back and ax == 2 and sg < 0: continue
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
        die = 0
        if c == 'win': bx = [0.2 * math.sin(s - i * 0.6) for i in range(NB)]; open_ = 0.5 + 0.3 * math.sin(s * 3)
        if c == 'die': die = ease((u - 0.3) / 0.45); lean = 0.09 - 0.3 * math.sin(min(1, u / 0.34) * PI) * 0.6 + 0.24 * die; bx = [0.16 * math.sin(u * 26 - i) * (1 - die) + 0.13 * die for i in range(NB)]; open_ = 1.0 - 0.9 * ease((u - 0.6) / 0.3)
        M = np.eye(4); out = []
        for i in range(NB): y = base + i * seg; M = M @ about(rot('x', lean * (i > 1) + ang[i]) @ rot('z', bx[i]), (0, y, 0)); out.append(M.copy())
        out.append(out[-1])
        for p, ax in piv:
            x = np.array(ax); th = open_ - 0.32; c_, s_ = math.cos(th), math.sin(th); X_ = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]]); r = np.eye(3) + s_ * X_ + (1 - c_) * X_ @ X_; out.append(out[NB] @ about(r, p))
        return out
    return dict(chunks=K.c, bones=list(range(NB + 5)), clips=dict(idle=2.0, run=0.9, atk=1.0, die=1.5, win=1.4), pose=pose)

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
        s = 2 * PI * u; turns = {'idle': 1, 'run': 3, 'atk': 4, 'die': 2, 'win': 4}[cl]; b = 0.012 * math.sin(s * 2) if cl == 'idle' else 0.022 * abs(math.sin(s * 2)); kick = 0
        if cl == 'die':   # Schütteln, Kopf klappt ab, Bohrer fällt heraus
            q = ease((u - 0.45) / 0.3); sh = 0.05 * math.sin(u * 90) * (1 - q); bd = about(rot('z', 0.2 * q + sh) @ rot('x', 0.16 * q), (0, 0.2, 0)); hd = bd @ mat(t=(0.1 * q, 0.5 * math.sin(q * PI) + 0.05 * q, -0.45 * q)) @ about(rot('x', -1.1 * q), (0, 0.95, 0.06)); return [mat(t=(sh, 0, 0)), bd, mat(t=(0.1 * q, -0.26 * q, 0.42 * q)) @ about(rot('x', 0.4 * q), c) @ bd @ about(rot('z', 9 * u * (1 - q * 0.5)), c), hd, bd]
        if cl == 'win': b = 0.14 * abs(math.sin(s * 2))
        if cl == 'atk': kick = 0.16 * math.sin(min(1, u * 1.6) * PI) + 0.012 * math.sin(s * 14)
        bd = mat(rot('x', -0.03 * math.sin(s) if cl != 'atk' else 0.12 * kick / 0.16 * 0.6), (0, b, kick)); hd = bd @ about(rot('y', 0.28 * math.sin(s) if cl == 'idle' else 0), (0, 0.95, 0.06)); return [mat(t=(0, 0, kick * 0.6)), bd, bd @ about(rot('z', s * turns), c), hd, bd]
    return dict(chunks=K.c, bones=list(range(5)), clips=dict(idle=2.4, run=0.8, atk=0.7, die=1.1, win=1.2), pose=pose)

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
        s = 2 * PI * u; k = math.sin(min(1, u * 1.4) * PI) if c == 'atk' else 0; tilt = 0.05 if c == 'run' else 0; b = about(rot('x', tilt + 0.025 * math.sin(s) + 0.1 * k) @ rot('z', 0.035 * math.sin(s)), (0, 1.0, 0)); a = b @ about(rot('x', -0.03 * math.sin(s)), (0, 1.1, 0)); f = mat(np.diag([1, 1 + 0.25 * math.sin(s * 4), 1]), (0, -1.06 * 0.25 * math.sin(s * 4), 0))
        if c == 'die':   # Hülle verliert Luft und flattert
            q = ease(u / 0.9); wb = 0.16 * math.sin(u * 40) * (1 - q * 0.4); z = np.diag([1 - 0.55 * q + wb * 0.6, 1 - 0.62 * q, 1 - 0.62 * q - wb * 0.4]); b = about(rot('z', 0.35 * q + wb * 0.5), (0, 0.5, 0)); a = b @ about(rot('z', 0.9 * q + wb) @ z, (0, 1.1, 0)); f = mat(np.diag([1, 1 + 1.6 * abs(math.sin(u * 30)), 1]), (0, -1.06 * 1.6 * abs(math.sin(u * 30)), 0))
        return [a, b, b @ f]
    return dict(chunks=K.c, bones=[0, 1, 2], pose=pose)

# ---- Ausrüstung, die an Knochen der KayKit-Figuren hängt (Bindungsraum: y oben, z vorn) ----
def _own(K): return dict(chunks=K.c, bones=[], own=True, pose=None)
def crown(K, b, y, r, h=0.3, n=8):
    K.lathe([(r * 0.93, y), (r, y - 0.01), (r * 1.05, y + 0.03), (r * 1.05, y + 0.1), (r, y + 0.13), (r * 0.94, y + 0.1)], 36, (255, 184, 36), GOLD, b)
    for i in range(n):
        a = i / n * 2 * PI; d = np.array((math.sin(a), 0, math.cos(a))); K.cone(r * 0.24, h, d * r * 1.0 + (0, y + 0.08, 0), d * 0.16 + (0, 1, 0), (255, 184, 36), GOLD, b, n=10, k=4); K.ball(0.05, d * r * 1.05 + (0, y + 0.08 + h, 0), (255, 226, 120), GOLD, b, n=10); K.ball(0.055, d * r * 1.07 + (0, y + 0.065, 0), (255, 60, 90) if i % 2 else (70, 200, 255), (0.12, 0, 0, 0.7), b, n=10, sc=(1, 1, 0.7))
def pads(K, names, r=0.27, trim=(255, 184, 36), team=1):
    for s, b in ((-1, 'upperarm.r'), (1, 'upperarm.l')):
        k = names.index(b); c = np.array((s * 0.36, 1.13, 0.0)); m = mat(rot('z', -s * 0.5), c)
        for i, (q, w) in enumerate(((1, 0), (0.86, -0.1))): K.lathe([(r * q * math.sin(a), w + r * 0.72 * q * math.cos(a)) for a in np.linspace(0.0, 1.75, 9)], 26, (222, 222, 222), PAINT, k, team, m=m); K.lathe([(r * q * 0.98, w - 0.03 - r * 0.1), (r * q * 1.08, w - r * 0.12), (r * q * 1.08, w + 0.03 - r * 0.1), (r * q * 0.98, w + 0.05 - r * 0.1)], 26, trim, GOLD, k, m=m)
def plume(K, b, c, L=0.75, n=7, col=(225, 225, 225)):
    c = np.array(c)
    for i in range(n):
        f = i / (n - 1); p = [c + (0.05 * math.sin(i * 2.1), 0.5 * math.sin(q * 2.5) * (1.15 - 0.6 * f), 0.12 - f * 0.2 - L * q ** 1.15 * (0.75 + 0.35 * f)) for q in np.linspace(0, 1, 9)]; K.tube(p, lambda q: 0.02 + 0.13 * math.sin(min(1, q * 1.08) * PI) ** 0.7, col, CLOTH, b, 1, n=9)
def g_knight(lod, names, g):
    K = Kit(len(names), lod); h = names.index('head'); plume(K, h, (0, 2.3, -0.1), L=1.0); K.lathe([(0.0, 0.1), (0.09, 0.08), (0.11, 0)], 18, (255, 184, 36), GOLD, h, m=mat(t=(0, 2.33, 0.05))); pads(K, names); return _own(K)
def g_archer(lod, names, g):
    K = Kit(len(names), lod); h = names.index('head'); K.lathe([(0.575, 0), (0.62, 0.02), (0.62, 0.09), (0.575, 0.11)], 40, (255, 184, 36), GOLD, h, m=mat(rot('x', -0.32), (0, 1.86, 0.0))); K.ball(0.08, (0, 2.03, 0.62), (90, 235, 255), (0.1, 0, 0, 1.6), h, n=14, sc=(0.8, 1.3, 0.6))
    return _own(K)
def g_witch(lod, names, g):
    K = Kit(len(names), lod); c = names.index('chest'); pads(K, names, 0.23)
    for i in range(12): a = i / 12 * 2 * PI; K.ball(0.055, (math.sin(a) * 0.37, 1.22 - 0.05 * math.cos(a), math.cos(a) * 0.34), (90, 235, 255) if i % 3 == 0 else (255, 184, 36), GOLD if i % 3 else (0.1, 0, 0, 1.6), c, n=9)
    return _own(K)
def g_imp(lod, names, g):
    K = Kit(len(names), lod); h = names.index('head'); K.lathe([(0.58 * math.sin(a), 0.5 * math.cos(a)) for a in np.linspace(0, 1.62, 10)], 26, (120, 128, 146), METAL, h, m=mat(rot('x', -0.16), (0, 1.78, -0.03))); K.lathe([(0.55, 0), (0.62, 0.0), (0.63, 0.1), (0.56, 0.12)], 28, (215, 215, 215), PAINT, h, 1, m=mat(rot('x', -0.16), (0, 1.76, -0.03))); K.box((0.12, 0.12, 0.9), (0, 2.22, -0.02), (255, 184, 36), GOLD, h, rad=0.05)
    for s in (-1, 1): K.cone(0.11, 0.42, (s * 0.52, 2.0, -0.02), (s, 0.65, 0), (255, 240, 205), BONE, h, n=10, curve=-0.12 * s)
    return _own(K)
def g_ranger(lod, names, g):
    K = Kit(len(names), lod); h = names.index('head'); pads(K, names, 0.24); m = mat(rot('x', 0.1) @ rot('z', 0.1), (0, 2.0, -0.02))   # breiter Hut mit Feder
    K.lathe([(0.0, 0.42), (0.28, 0.40), (0.42, 0.3), (0.47, 0.08), (0.52, 0.02), (0.8, 0.05), (0.88, 0.1), (0.86, 0.06), (0.6, -0.05), (0.46, -0.06)], 40, (222, 222, 222), CLOTH, h, 1, m=m); K.lathe([(0.47, 0.06), (0.51, 0.07), (0.49, 0.17), (0.45, 0.18)], 34, (110, 66, 38), WOOD, h, m=m); K.ball(0.09, (0.05, 2.12, 0.49), (255, 184, 36), GOLD, h, n=14, sc=(1, 1, 0.4))
    K.tube([(-0.45, 2.1 + 0.5 * math.sin(q * 1.9), 0.1 - 0.75 * q) for q in np.linspace(0, 1, 9)], lambda q: 0.012 + 0.09 * math.sin(q * PI) ** 0.7, (255, 252, 240), CLOTH, h, n=8); return _own(K)
def g_mole(lod, names, g): p = pickaxe(lod, names, g); K = Kit(len(names), lod); K.c = p['chunks']; pads(K, names, 0.26); return _own(K)
def g_king(lod, names, g):
    K = Kit(len(names), lod); h = names.index('head'); c = names.index('chest'); crown(K, h, 2.03, 0.56, 0.32); K.lathe([(0.0, 0.44), (0.22, 0.42), (0.42, 0.26), (0.53, 0.05), (0.52, -0.02)], 30, (215, 215, 215), CLOTH, h, 1, m=mat(t=(0, 2.05, 0)))
    for i in range(18): a = i / 18 * 2 * PI; K.ball(0.13, (math.sin(a) * 0.46, 1.2 - 0.05 * math.cos(a), math.cos(a) * 0.38), (255, 252, 245), (0.9, 0, 0.6, 0), c, n=12)
    pads(K, names, 0.25)
    K.grid(lambda u, v: ((0.5 + 0.28 * v) * math.sin(-u * 2 * PI) * (1 if math.cos(u * 2 * PI) < 0.35 else 0.8), 1.2 - v * 1.02, (-0.1 + (0.36 + 0.26 * v) * min(0.15, math.cos(u * 2 * PI))) + 0.03 * math.sin(u * 50) * v), K.n(60), 10, None, CLOTH, c, attr=lambda u, v: ((255, 252, 245) if v > 0.9 else (215, 215, 215), 0 if v > 0.9 else 1, CLOTH), keep=True) if False else None
    return _own(K)
def g_guard(lod, names, g):
    K = Kit(len(names), lod); h = names.index('head'); crown(K, h, 1.98, 0.545, 0.17, 7); pads(K, names, 0.22); return _own(K)

def crystal(K, b, c, d, h, r, col=(80, 225, 255), glow=1.5):
    c = np.array(c, float); d = np.array(d, float); d /= np.linalg.norm(d); K.cone(r, h * 0.72, c + d * h * 0.28, d, col, (0.12, 0, 0.1, glow), b, n=6, k=2); K.cone(r, h * 0.3, c + d * h * 0.28, -d, col, (0.12, 0, 0.1, glow * 0.5), b, n=6, k=2)
def g_golem(lod, names, g):   # Seelenkristalle wachsen aus Rücken und Schultern
    K = Kit(len(names), lod); c = names.index('chest')
    for x, y, z, dx, dy, dz, h, r in ((0, 3.45, -0.78, 0, 0.9, -0.55, 1.5, 0.26), (-0.42, 3.4, -0.66, -0.4, 0.9, -0.5, 1.05, 0.2), (0.44, 3.35, -0.7, 0.45, 0.8, -0.5, 1.2, 0.22), (-0.2, 2.9, -0.88, -0.25, 0.35, -1, 0.8, 0.17), (0.28, 2.8, -0.86, 0.35, 0.3, -1, 0.7, 0.16), (0.75, 3.3, -0.35, 0.75, 0.8, -0.2, 0.6, 0.13), (-0.75, 3.3, -0.35, -0.75, 0.8, -0.2, 0.7, 0.14)): crystal(K, c, (x, y, z), (dx, dy, dz), h, r)
    for s, n in ((1, 'upperarm.l'), (-1, 'upperarm.r')): b = names.index(n); crystal(K, b, (s * 1.12, 3.2, -0.05), (s * 0.35, 1, -0.1), 0.62, 0.15); crystal(K, b, (s * 1.36, 3.12, 0.1), (s * 0.7, 0.9, 0.1), 0.42, 0.11); K.lathe([(0.44, -0.07), (0.5, -0.06), (0.5, 0.06), (0.44, 0.07)], 26, (255, 184, 36), GOLD, b, m=mat(rot('z', PI / 2), (s * 1.5, 2.7, 0)))
    return _own(K)
def g_stomper(lod, names, g):   # Pelzkragen, Dornenschultern und Kriegsbanner in Teamfarbe
    K = Kit(len(names), lod); c = names.index('chest'); FUR = (0.95, 0, 0.8, 0)
    for i in range(26): a = i / 26 * 2 * PI; K.ball(0.25 + 0.05 * math.sin(i * 2.4), (math.sin(a) * 0.92, 3.18 + 0.16 * math.cos(i * 1.7) - 0.2 * math.cos(a), math.cos(a) * 0.62 - 0.05), (122, 84, 58) if i % 3 else (164, 122, 86), FUR, c, n=9, sc=(1, 0.8, 1))
    K.tube([(0.0, 1.9, -0.8), (0.0, 5.0, -1.0)], 0.07, (120, 74, 38), WOOD, c, n=8); K.tube([(-0.62, 4.86, -1.0), (0.62, 4.86, -1.0)], 0.06, (120, 74, 38), WOOD, c, n=8); K.ball(0.15, (0, 5.08, -1.0), (255, 184, 36), GOLD, c, n=12)
    for s in (-1, 1): K.ball(0.09, (s * 0.66, 4.86, -1.0), (255, 184, 36), GOLD, c, n=10)
    for back in (0, 1): K.grid(lambda u, v: ((u - 0.5) * 1.12, 4.84 - v * 1.5 * (1 - 0.25 * abs(u - 0.5) * 2 * (v > 0.9)), -1.0 + (0.012 if back else 0.03) + 0.07 * math.sin(v * 4 + u * 2) - 0.12 * v), 12, 10, None, CLOTH, c, attr=lambda u, v: ((255, 214, 110), 0, CLOTH) if v > 0.9 or u < 0.07 or u > 0.93 else ((225, 225, 225), 1, CLOTH), keep=True) if not back else K.grid(lambda u, v: ((0.5 - u) * 1.12, 4.84 - v * 1.5, -1.012 + 0.07 * math.sin(v * 4 + (1 - u) * 2) - 0.12 * v), 12, 10, (205, 205, 205), CLOTH, c, 1, keep=True)
    for s, n in ((1, 'upperarm.l'), (-1, 'upperarm.r')):
        b = names.index(n)
        for j, (x, z) in enumerate(((0.95, 0), (1.2, 0.2), (1.2, -0.2))): K.cone(0.12, 0.42 - 0.06 * j, (s * x, 3.0, z), (s * (0.25 + j * 0.2), 1, z), (255, 240, 205), BONE, b, n=9, curve=0.05)
    for s, n in ((1, 'lowerarm.l'), (-1, 'lowerarm.r')): K.lathe([(0.40, -0.09), (0.47, -0.07), (0.47, 0.07), (0.40, 0.09)], 26, (225, 225, 225), PAINT, names.index(n), 1, m=mat(rot('z', PI / 2), (s * 1.62, 2.72, 0)))
    return _own(K)
def g_drake(lod, names, g):   # Goldhalsband mit Glutstein, Rückenstacheln, Teamschärpe (Bindungsraum: z oben, -y vorn)
    K = Kit(len(names), lod); n = names.index('Neck'); m = mat(rot('x', PI / 2 - 0.25), (0.0, 0.0, 0.12)); K.lathe([(0.165, -0.03), (0.2, -0.03), (0.21, 0.0), (0.2, 0.03), (0.165, 0.03)], 32, (255, 184, 36), GOLD, n, m=m); K.ball(0.045, (0.0, -0.2, 0.07), (255, 120, 30), (0.1, 0, 0, 2.6), n, n=12)
    for i, (b, y, z, h) in enumerate((('Torso', 0.18, 0.05, 0.13), ('Torso', 0.19, -0.05, 0.13), ('Body1', 0.17, -0.17, 0.12), ('Body2', 0.14, -0.28, 0.10), ('Body3', 0.11, -0.37, 0.08))): K.cone(0.04, h, (0, y - 0.02, z), (0, 1, -0.45), (255, 206, 120), BONE, names.index(b), n=8, curve=-0.02)
    return _own(K)
def g_bats(lod, names, g):   # Halstuch in Teamfarbe und goldene Ohrringe
    K = Kit(len(names), lod); f = names.index('Face'); K.lathe([(0.22, -0.05), (0.29, -0.04), (0.30, 0.03), (0.23, 0.06)], 20, (225, 225, 225), CLOTH, names.index('Body'), 1, m=mat(rot('x', PI / 2 - 0.9), (-0.035, -0.42, -0.12)))
    for s in (-1, 1): K.tube([(-0.035 + s * 0.42 + 0.07 * math.cos(a), -0.7, 0.62 + 0.07 * math.sin(a)) for a in np.linspace(0, 2 * PI, 13)], 0.018, (255, 184, 36), GOLD, f, n=6)
    return _own(K)

# ---- Mauerwerk: jeder Stein ist ein eigener Quader mit runden Kanten ----
STONE = (0.86, 0, 1.2, 0)
def masonry(K, w, y0, y1, rows, per, b, taper=0.0, top=None, seed=1, tint=(188, 182, 180), gap=None):
    rng = np.random.default_rng(seed); h = (y1 - y0) / rows; hw = lambda y: w / 2 * (1 - taper * (y - y0) / (y1 - y0)); yt = y1 if top is None else y0 + (y1 - y0) * 0.22; K.box((2 * hw(y0) - 0.1, yt - y0, 2 * hw(y0) - 0.1), (0, (y0 + yt) / 2, 0), (92, 84, 86), STONE, b, rad=0.02, k=1, bend=lambda p: p * (1 - taper * (p[1] / (yt - y0) + 0.5), 1, 1 - taper * (p[1] / (yt - y0) + 0.5)))
    for r in range(rows):
        y = y0 + (r + 0.5) * h; W = hw(y); n = per + (r % 2)
        for f in range(4):
            R_ = rot('y', f * PI / 2); e = np.linspace(-1, 1, n + 1)
            if n > per: e = np.r_[-1, (np.arange(1, n) - 0.5 * n) / (0.5 * per), 1]
            for i in range(n):
                a, c = e[i] * W, e[i + 1] * W; x = (a + c) / 2
                if top is not None and y > top(f, x / W): continue
                if gap and gap(f, x, y): continue
                corner = i in (0, n - 1); k = rng.uniform(0.86, 1.08) * (1.07 if corner else 0.97); warm = rng.uniform(-7, 7); d = 0.2 + rng.uniform(0, 0.045) + 0.035 * corner
                p = R_ @ np.array((x, y, W - 0.07 + d * 0.12)); K.box((c - a - 0.018, h - 0.02, d), (0, 0, 0), np.clip(np.array(tint) * k + (warm, 0, -warm), 0, 255), STONE, b, rad=0.045, m=mat(R_ @ rot('z', rng.uniform(-0.012, 0.012)), p), k=1, back=top is not None)
def drape(K, w, h, c, r, b, emblem=True, n=10):
    """Teambanner mit Goldsaum und Wappen."""
    f = lambda x, y: (x * w / 2 * (1 - 0.06 * y), -y * h + (0.16 * h * abs(x) if y > 0.95 else 0), 0.035 * math.sin(x * 5 + y * 2) * y + 0.02); nx, ny = K.n(n), K.n(10); P = []; C = []; tm = []; Q = []
    for side in (0.02, -0.02):
        o = len(P)
        for j in range(ny + 1):
            for i in range(nx + 1): x, y = i / nx * 2 - 1, j / ny; p = np.array(f(x, y)); P.append(p + (0, 0, side)); ed = abs(x) > 0.84 or y > 0.9; C.append((255, 190, 50) if ed else (220, 220, 220)); tm.append(0 if ed else 1)
        for j in range(ny):
            for i in range(nx): q = [o + j * (nx + 1) + i, o + (j + 1) * (nx + 1) + i, o + (j + 1) * (nx + 1) + i + 1, o + j * (nx + 1) + i + 1]; Q.append(q if side > 0 else q[::-1])
    m = mat(r, c); K.add(P, Q, np.array(C, float), CLOTH, b, np.array(tm, float), m=m, keep=True); K.tube([m[:3, :3] @ np.array((x * (w / 2 + 0.07), 0.02, 0.04)) + m[:3, 3] for x in (-1, 0, 1)], 0.032, (255, 184, 36), GOLD, b, n=8)
    if emblem:   # Krone
        s = w * 0.24; cy = -h * 0.42
        K.box((s * 2, s * 0.5, 0.05), (0, 0, 0), (255, 188, 44), GOLD, b, rad=0.02, m=m @ mat(t=(0, cy - s * 0.4, 0.07)), k=1)
        for x in (-1, 0, 1): K.cone(s * 0.42, s * 1.15, m[:3, :3] @ np.array((x * s * 0.72, cy - s * 0.25, 0.07)) + m[:3, 3], m[:3, :3] @ np.array((x * 0.25, 1, 0)), (255, 188, 44), GOLD, b, n=8, k=3); K.ball(s * 0.17, m[:3, :3] @ np.array((x * s * 0.98, cy + s * 0.95, 0.07)) + m[:3, 3], (255, 226, 120), GOLD, b, n=8)
def planks(K, w, d, y, n, b, m=None, col=(158, 98, 54), rad=0.03, seed=5):
    rng = np.random.default_rng(seed)
    for i in range(n): K.box((w / n - 0.015, 0.1 + rng.uniform(0, 0.02), d + rng.uniform(-0.03, 0.03)), ((i + 0.5) / n * w - w / 2, y, 0), np.array(col) * rng.uniform(0.82, 1.14), WOOD, b, rad=rad, m=None, k=1); 
def arch_door(K, w, h, z, b, wood=(142, 84, 44)):
    for i in range(5): x = (i - 2) / 5 * w; t = h * (0.72 + 0.28 * math.sqrt(max(0, 1 - (2 * abs(x) / w) ** 2))); K.box((w / 5 - 0.012, t, 0.1), (x, t / 2, z), np.array(wood) * (0.88 + 0.1 * (i % 3)), WOOD, b, rad=0.025, k=1)
    for y in (0.24, 0.6): K.box((w * 0.98, 0.06, 0.05), (0, h * y, z + 0.06), (70, 74, 92), METAL, b, rad=0.02, k=1)
    for i in range(9): a = i / 8 * PI; K.box((0.17, 0.15, 0.24), (0, 0, 0), np.array((228, 220, 206)) * (0.92 + 0.12 * (i % 2)), STONE, b, rad=0.04, m=mat(rot('z', a - PI / 2), (math.cos(a) * w * 0.6, h * 0.66 + math.sin(a) * w * 0.56, z + 0.02)), k=1)
    for s in (-1, 1): K.box((0.2, h * 0.66, 0.24), (s * w * 0.6, h * 0.33, z + 0.02), (224, 214, 200), STONE, b, rad=0.05, k=1)
    K.ball(0.05, (w * 0.28, h * 0.42, z + 0.1), (255, 184, 36), GOLD, b, n=10)
def slit(K, x, y, z, r, b):
    m = mat(r, r @ np.array((x, y, z))); K.box((0.2, 0.4, 0.06), (0, 0, 0), (255, 190, 90), (0.4, 0, 0, 1.5), b, rad=0.03, m=m, k=1); K.box((0.38, 0.09, 0.16), (0, 0, 0), (232, 224, 210), STONE, b, rad=0.03, m=m @ mat(t=(0, -0.24, 0.03)), k=1); K.box((0.38, 0.11, 0.16), (0, 0, 0), (232, 224, 210), STONE, b, rad=0.04, m=m @ mat(t=(0, 0.25, 0.03)), k=1)
    for s in (-1, 0, 1): K.box((0.03, 0.4, 0.04), (0, 0, 0), (60, 58, 70), METAL, b, rad=0.012, m=m @ mat(t=(s * 0.065, 0, 0.04)), k=1)
def lantern(K, p, b):
    p = np.array(p, float); K.box((0.13, 0.17, 0.13), p, (255, 200, 90), (0.3, 0, 0, 3.0), b, rad=0.03, k=1); K.cone(0.13, 0.12, p + (0, 0.08, 0), (0, 1, 0), (62, 62, 78), METAL, b, n=8, k=2); K.box((0.17, 0.04, 0.17), p - (0, 0.1, 0), (62, 62, 78), METAL, b, rad=0.015, k=1)
FB = 4
def flagpole(K, p, h, b0, b, L=0.78):
    """Fahne an b0..b0+3, weht über die Pose."""
    p = np.array(p, float); K.tube([p, p + (0, h * 0.5, 0), p + (0, h, 0)], 0.035, (142, 90, 50), WOOD, b, n=9); K.ball(0.075, p + (0, h + 0.04, 0), (255, 184, 36), GOLD, b, n=12); y1 = p[1] + h - 0.05; nx, ny = 14, 5; P = []; Q = []; C = []; tm = []
    for side in (0.012, -0.012):
        o = len(P)
        for j in range(ny + 1):
            for i in range(nx + 1): x, y = i / nx, j / ny; P.append((p[0] + x * L, y1 - 0.42 * y * (1 - 0.0 * x) - (0.0 if x < 0.99 else 0) , p[2] + side)); e = y < 0.12 or y > 0.88; C.append((255, 190, 50) if e else (225, 225, 225)); tm.append(0 if e else 1)
        for j in range(ny):
            for i in range(nx): q = [o + j * (nx + 1) + i, o + (j + 1) * (nx + 1) + i, o + (j + 1) * (nx + 1) + i + 1, o + j * (nx + 1) + i + 1]; Q.append(q if side > 0 else q[::-1])
    def w(v): x = (v[0] - p[0]) / L * FB - 0.5; i = int(np.clip(math.floor(x), 0, FB - 2)); f = float(np.clip(x - i, 0, 1)); return ((b0 + i, 1 - f), (b0 + i + 1, f))
    K.add(P, Q, np.array(C, float), CLOTH, w, np.array(tm, float), keep=True); return p, L
def flagpose(p, L, u, n=2):
    M = np.eye(4); out = []
    for i in range(FB): M = M @ about(rot('y', 0.34 * math.sin(2 * PI * (u * n - i * 0.23)) * (0.6 + 0.3 * i)), (p[0] + i * L / FB, 0, p[2])); out.append(M.copy())
    return out
def merlon(K, x, z, y, s, b, ry=0.0, h=0.42, cap=True):
    m = mat(rot('y', ry), (x, y, z)); K.box((s, h, s * 0.8), (0, 0, 0), (222, 214, 202), STONE, b, rad=0.06, m=m @ mat(t=(0, h / 2, 0)))
    if cap: K.box((s * 1.14, 0.1, s * 0.96), (0, 0, 0), (215, 215, 215), PAINT, b, 1, rad=0.035, m=m @ mat(t=(0, h + 0.03, 0)), k=1); K.box((s * 0.75, 0.09, s * 0.6), (0, 0, 0), (225, 225, 225), PAINT, b, 1, rad=0.04, m=m @ mat(t=(0, h + 0.11, 0)), k=1)
def corbels(K, w, y, n, b):
    for f in range(4):
        R_ = rot('y', f * PI / 2)
        for i in range(n): x = ((i + 0.5) / n - 0.5) * w; K.box((w / n * 0.56, 0.26, 0.3), (0, 0, 0), (200, 192, 182), STONE, b, rad=0.05, m=mat(R_ @ rot('x', 0.42), R_ @ np.array((x, y, w / 2 - 0.03))), k=1)
def static(names, K, p=None, L=None, clip=2.4): return dict(chunks=K.c, bones=list(range(1 + FB)), clips=dict(idle=clip), pose=lambda c, u, t: [np.eye(4)] + (flagpose(p, L, u) if p is not None else [np.eye(4)] * FB))

def tower_side(lod, names, g):
    K = Kit(1 + FB, lod); q = lod == 0
    K.box((2.3, 0.26, 2.3), (0, 0.1, 0), (150, 142, 138), STONE, 0, rad=0.1); masonry(K, 2.1, 0.2, 0.62, 1, 5 if q else 4, 0, seed=4, tint=(182, 174, 168))
    gap = lambda f, x, y: (f in (0, 2) and abs(x) < 0.42 and y < 1.25) or (f in (1, 3) and abs(x) < 0.17 and 1.2 < y < 1.75); masonry(K, 1.86, 0.6, 2.2, 7 if q else 5, 4 if q else 3, 0, taper=0.1, seed=2, gap=gap)
    for f in (0, 2):   # Türen vorn und hinten
        k0 = len(K.c); arch_door(K, 0.7, 1.0, 0.95, 0)
        for c in K.c[k0:]: c['P'] = c['P'] + (0, 0.42, 0)
        if f: 
            for c in K.c[k0:]: c['P'] = c['P'] * (-1, 1, -1); c['N'] = c['N'] * (-1, 1, -1)
    for f in (1, 3): slit(K, 0, 1.46, 0.86, rot('y', f * PI / 2), 0)
    corbels(K, 1.95, 2.18, 6 if q else 4, 0); K.box((2.22, 0.2, 2.22), (0, 2.38, 0), (206, 198, 188), STONE, 0, rad=0.07); K.box((2.32, 0.07, 2.32), (0, 2.5, 0), (255, 184, 36), GOLD, 0, rad=0.03); planks(K, 1.9, 1.9, 2.53, 9 if q else 6, 0)
    for f in range(4): drape(K, 0.62, 0.86, rot('y', f * PI / 2) @ np.array((0, 2.42, 1.15)), rot('y', f * PI / 2), 0)
    for sx in (-1, 1):
        for sz in (-1, 1): merlon(K, sx * 0.93, sz * 0.93, 2.5, 0.46, 0, h=0.5)
        for z in (-0.32, 0.32): merlon(K, sx * 1.0, z, 2.5, 0.34, 0, ry=PI / 2, h=0.3, cap=False); merlon(K, z, sx * 1.0, 2.5, 0.34, 0, h=0.3, cap=False)
    for sx in (-1, 1):
        for sz in (-1, 1): K.tube([(sx * 1.0, 0.2, sz * 1.0), (sx * 0.95, 1.2, sz * 0.95), (sx * 0.95, 2.4, sz * 0.95)], 0.09, (150, 92, 50), WOOD, 0, n=9); [K.lathe([(0.09, 0), (0.12, 0.01), (0.12, 0.08), (0.09, 0.09)], 12, (72, 76, 94), METAL, 0, m=mat(t=(sx * 0.955, y, sz * 0.955))) for y in (0.8, 1.7)]
        lantern(K, (sx * 0.5, 0.98, 1.06), 0); lantern(K, (sx * 0.5, 0.98, -1.06), 0)
    p, L = flagpole(K, (-0.93, 3.02, -0.93), 1.05, 1, 0); return static(names, K, p, L)

def turret(K, x, z, y0, y1, r, b, seed):
    rng = np.random.default_rng(seed); q = K.lod == 0; rows = 9 if q else 5; n = 9 if q else 6; h = (y1 - y0) / rows; K.lathe([(0, y0), (r * 0.93, y0), (r * 0.93, y1), (0, y1)], 16, (96, 88, 88), STONE, b, m=mat(t=(x, 0, z)))
    for i in range(rows):
        for j in range(n): a = (j + 0.5 * (i % 2)) / n * 2 * PI; k = rng.uniform(0.86, 1.1); K.box((2 * PI * r / n * 0.97, h - 0.02, 0.16), (0, 0, 0), np.array((188, 182, 180)) * k, STONE, b, rad=0.045, m=mat(rot('y', a), (x + math.sin(a) * r * 0.94, y0 + (i + 0.5) * h, z + math.cos(a) * r * 0.94)), k=1, back=False)
    K.lathe([(r * 0.95, y1 - 0.1), (r * 1.22, y1 + 0.08), (r * 1.26, y1 + 0.22), (r * 1.0, y1 + 0.24)], 26, (224, 214, 200), STONE, b, m=mat(t=(x, 0, z))); K.lathe([(r * 1.24, 0), (r * 1.32, 0.02), (r * 1.32, 0.07), (r * 1.2, 0.09)], 26, (255, 184, 36), GOLD, b, m=mat(t=(x, y1 + 0.22, z)))
    # Dach aus Schindelreihen
    R0, H = r * 1.42, r * 2.7; rw = 7
    prof = []; 
    for i in range(rw): f0, f1 = i / rw, (i + 1) / rw; prof += [(R0 * (1 - f0) ** 1.15 + 0.045, y1 + 0.3 + f0 * H - 0.03), (R0 * (1 - f1) ** 1.15 + 0.02, y1 + 0.3 + f1 * H)]
    prof = [(R0 * 0.8, y1 + 0.24)] + prof; ns = 48; K.lathe(prof, ns, None, PAINT, b, 1, m=mat(t=(x, 0, z)), sharp=0.75) if False else K.grid(lambda u, v: (x + prof[round(v * (len(prof) - 1))][0] * (1 + 0.025 * abs(math.sin(u * 12 * PI))) * math.sin(-u * 2 * PI), prof[round(v * (len(prof) - 1))][1], z + prof[round(v * (len(prof) - 1))][0] * (1 + 0.025 * abs(math.sin(u * 12 * PI))) * math.cos(u * 2 * PI)), K.n(ns), len(prof) - 1, None, PAINT, b, sharp=0.75, attr=lambda u, v: (np.array((225, 225, 225)) * (0.86 + 0.14 * (round(v * (len(prof) - 1)) % 2)) * (0.9 + 0.1 * abs(math.sin(u * 12 * PI))), 1, PAINT))
    K.cone(0.05, 0.3, (x, y1 + 0.28 + H, z), (0, 1, 0), (255, 184, 36), GOLD, b, n=8, k=3); K.ball(0.09, (x, y1 + 0.3 + H, z), (255, 184, 36), GOLD, b, n=12)
def tower_king(lod, names, g):
    K = Kit(1 + FB, lod); q = lod == 0; K.box((3.3, 0.28, 3.3), (0, 0.1, 0), (150, 142, 138), STONE, 0, rad=0.11)
    gap = lambda f, x, y: (f in (0, 2) and abs(x) < 0.62 and y < 1.6); masonry(K, 2.72, 0.22, 2.35, 8 if q else 5, 5 if q else 4, 0, taper=0.03, seed=9, gap=gap)
    for f in (0, 2):
        k0 = len(K.c); arch_door(K, 1.0, 1.4, 1.36, 0, (128, 74, 40))
        for s in (-1, 1): lantern(K, (s * 0.8, 1.35, 1.52), 0)
        if f:
            for c in K.c[k0:]: c['P'] = c['P'] * (-1, 1, -1); c['N'] = c['N'] * (-1, 1, -1)
    for f in (1, 3): drape(K, 0.95, 1.5, rot('y', f * PI / 2) @ np.array((0, 2.4, 1.52)), rot('y', f * PI / 2), 0)
    corbels(K, 2.76, 2.3, 7 if q else 5, 0); K.box((3.0, 0.22, 3.0), (0, 2.52, 0), (206, 198, 188), STONE, 0, rad=0.07); K.box((3.08, 0.07, 3.08), (0, 2.65, 0), (255, 184, 36), GOLD, 0, rad=0.03); planks(K, 2.6, 2.6, 2.68, 10 if q else 6, 0)
    K.box((1.5, 0.045, 2.5), (0, 2.75, 0), (205, 205, 205), CLOTH, 0, 1, rad=0.02, k=1); [K.box((0.09, 0.055, 2.5), (s * 0.68, 2.755, 0), (255, 190, 50), GOLD, 0, rad=0.02, k=1) for s in (-1, 1)]
    for s in (-1, 1):
        for z in (-0.62, 0, 0.62): merlon(K, s * 1.4, z, 2.65, 0.42, 0, ry=PI / 2, h=0.36, cap=False)
        for x in (-0.75, 0.75): merlon(K, x, s * 1.4, 2.65, 0.4, 0, h=0.36, cap=False)
        for z in (-1, 1): turret(K, s * 1.42, z * 1.42, 0.15, 2.75, 0.44, 0, 20 + s + z * 3)
    # Kronenwappen über dem Tor
    for f in (0, 2):
        k0 = len(K.c); K.ball(0.36, (0, 2.2, 1.45), (215, 215, 215), PAINT, 0, 1, sc=(1, 1.05, 0.28), n=26); K.lathe([(0.35, 0), (0.41, 0.02), (0.41, 0.07), (0.35, 0.08)], 30, (255, 184, 36), GOLD, 0, m=mat(rot('x', PI / 2), (0, 2.2, 1.45)))
        K.box((0.34, 0.1, 0.07), (0, 2.1, 1.57), (255, 188, 44), GOLD, 0, rad=0.02, k=1); [K.cone(0.075, 0.24, (x * 0.13, 2.12, 1.57), (x * 0.3, 1, 0), (255, 188, 44), GOLD, 0, n=8, k=3) for x in (-1, 0, 1)]
        if f:
            for c in K.c[k0:]: c['P'] = c['P'] * (-1, 1, -1); c['N'] = c['N'] * (-1, 1, -1)
    p, L = flagpole(K, (0, 2.7, -1.25), 2.0, 1, 0, 1.0); return static(names, K, p, L)
def ruin(lod, names, g):
    K = Kit(1 + FB, lod); rng = np.random.default_rng(8); K.box((2.3, 0.26, 2.3), (0, 0.08, 0), (128, 120, 116), STONE, 0, rad=0.1); hs = [0.95, 0.5, 1.25, 0.7]; masonry(K, 1.9, 0.2, 2.2, 8, 4, 0, seed=3, top=lambda f, x: 0.35 + hs[f] * (0.55 + 0.45 * math.sin(x * 2.3 + f)), tint=(168, 160, 154))
    for i in range(34 if lod == 0 else 16): a = rng.uniform(0, 2 * PI); r = rng.uniform(0.1, 1.45); s = rng.uniform(0.14, 0.4); K.box((s, s * 0.7, s * 0.85), (0, 0, 0), np.array((190, 180, 172)) * rng.uniform(0.7, 1.05), STONE, 0, rad=s * 0.16, m=mat(rot('y', rng.uniform(0, 6)) @ rot('x', rng.uniform(-0.6, 0.6)), (math.sin(a) * r, s * 0.3 + max(0, 0.55 - r * 0.5), math.cos(a) * r)), k=1)
    for i in range(6): a = i * 1.1; K.box((0.12, 0.1, 1.1), (0, 0, 0), (112, 68, 38), WOOD, 0, rad=0.03, m=mat(rot('y', a) @ rot('x', -0.5), (math.sin(a) * 0.5, 0.6, math.cos(a) * 0.5)), k=1)
    drape(K, 0.6, 0.8, (0.35, 0.72, 0.75), rot('x', -1.1) @ rot('z', 0.4), 0, emblem=False); return static(names, K, clip=0.5)
def cannon(lod, names, g):
    K = Kit(4, lod); wood = (150, 92, 50)
    for s in (-1, 1):
        K.box((0.1, 0.34, 0.95), (s * 0.27, 0.34, -0.05), wood, WOOD, 0, rad=0.04)
        for z, r in ((0.22, 0.25), (-0.36, 0.2)): m = mat(rot('z', -s * PI / 2), (s * 0.34, r, z)); K.lathe([(0, 0.1), (r * 0.25, 0.1), (r * 0.3, 0.04), (r * 0.75, 0.03), (r * 0.8, 0.08), (r, 0.07), (r, -0.02), (0, -0.02)], 22, wood, WOOD, 0, m=m); K.lathe([(r * 0.99, -0.03), (r * 1.06, -0.02), (r * 1.06, 0.07), (r * 0.99, 0.08)], 24, (78, 82, 100), METAL, 0, m=m); K.ball(0.05, (s * 0.44, r, z), (255, 184, 36), GOLD, 0, n=10)
    m = mat(rot('x', PI / 2 - 0.16), (0, 0.56, -0.42)); K.lathe([(0.0, -0.16), (0.07, -0.15), (0.09, -0.08), (0.05, -0.03), (0.2, 0.0), (0.27, 0.08), (0.27, 0.4), (0.23, 0.75), (0.21, 1.02), (0.28, 1.06), (0.29, 1.18), (0.2, 1.2), (0.17, 1.14), (0.16, 0.7), (0.0, 0.7)], 34, (66, 72, 92), (0.32, 0.9, 0.2, 0), 1, m=m)
    for y, r in ((0.14, 0.285), (0.44, 0.28), (0.8, 0.245)): K.lathe([(r - 0.02, y - 0.045), (r + 0.025, y - 0.035), (r + 0.025, y + 0.035), (r - 0.02, y + 0.045)], 34, (255, 184, 36), GOLD, 1, m=m)
    def pose(c, u, t): k = 0 if c == 'idle' else math.exp(-u * 5) * min(1, u * 14); return [mat(t=(0, 0.05 * k, -0.12 * k)), mat(rot('x', -0.13 * k), (0, 0.03 * k, -0.3 * k)), np.eye(4), np.eye(4)]
    return dict(chunks=K.c, bones=[0, 1, 2, 3], clips=dict(idle=0.5, atk=0.7), pose=pose)
def bridge(lod, names, g):
    """Holzbrücke auf Steinbögen, Länge entlang z."""
    K = Kit(1 + FB, lod); rng = np.random.default_rng(6); L = 2.5; arc = lambda z: 0.05 + 0.13 * math.cos(z / L * PI)
    n = 13 if lod == 0 else 9
    for i in range(n): z = ((i + 0.5) / n - 0.5) * L; K.box((2.72 + rng.uniform(-0.1, 0.1), 0.11, L / n - 0.022), (0, 0, 0), np.array((172, 108, 60)) * rng.uniform(0.78, 1.15), WOOD, 0, rad=0.03, m=mat(rot('x', 0.13 * PI / L * math.sin(z / L * PI)) @ rot('y', rng.uniform(-0.02, 0.02)), (0, arc(z) - 0.04, z)), k=1)
    for s in (-1, 1):
        K.box((0.2, 0.2, L), (s * 1.18, -0.14, 0), (120, 74, 40), WOOD, 0, rad=0.04)
        for z in (-1.12, 0, 1.12): K.box((0.2, 0.62, 0.2), (s * 1.38, 0.24, z), (146, 90, 50), WOOD, 0, rad=0.045); K.box((0.27, 0.08, 0.27), (s * 1.38, 0.57, z), (215, 215, 215), PAINT, 0, 0, rad=0.03, k=1); K.ball(0.09, (s * 1.38, 0.68, z), (255, 184, 36), GOLD, 0, n=12)
        for a, b in ((-1.12, 0), (0, 1.12)): K.tube([(s * 1.38, 0.47 - 0.13 * math.sin(q * PI), a + (b - a) * q) for q in np.linspace(0, 1, 9)], 0.035, (206, 172, 116), WOOD, 0, n=7)
    for z in (-0.95, 0.95):
        for x in (-0.95, 0, 0.95): K.box((0.8, 1.5, 0.42), (x, -0.95, z), np.array((168, 160, 154)) * rng.uniform(0.88, 1.08), STONE, 0, rad=0.08)
    return static(names, K, clip=0.5)
