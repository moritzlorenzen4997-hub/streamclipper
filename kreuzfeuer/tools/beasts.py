# Bestien und Maschinen im selben glatten Comic-Stil wie die Menschen: Aschewyvern, Nachtschwärmer, Kriegsballon, Sandschlund, Bohrpanzer.
import math
import numpy as np
from forms import Kit, PI, ease, rot, mat, about, worm as _worm, driller as _driller
import toon
HIDE, SKIN, FURR, BONE, IRON, STEEL, BRASS, WOOD, CLOTH, LEATHER = (0.42, 0, toon.LEATHER, 0), (0.5, 0, 0, 0), (0.8, 0, toon.HAIR, 0), (0.4, 0, toon.BONE, 0), (0.42, 0.4, toon.METAL, 0), (0.3, 0.45, toon.METAL, 0), (0.3, 0.45, toon.METAL, 0), (0.6, 0, toon.WOOD, 0), (0.75, 0, toon.CLOTH, 0), (0.5, 0, toon.LEATHER, 0)
def glow(k): return (0.3, 0, 0, k)
def fbm(p, s=1.0): return math.sin(p[0] * 7 * s + math.sin(p[1] * 5 * s) * 2) * math.sin(p[1] * 9 * s + math.sin(p[2] * 6 * s) * 2) * 0.6 + math.sin(p[0] * 23 * s + p[2] * 19 * s) * math.sin(p[1] * 27 * s) * 0.4
def tint(c, k=0.25, s=1.0): c = np.array(c, float); return lambda p: c * (1 + 0.3 * k * fbm(p, s * 0.5))
def sheet(K, P, Q, col, rm, bone, team=0, th=0.012, dark=0.6):
    P = np.asarray(P, float); Q = np.asarray(Q); n = np.cross(P[Q[:, 1]] - P[Q[:, 0]], P[Q[:, 2]] - P[Q[:, 0]]).sum(0); n /= np.linalg.norm(n) + 1e-9
    K.add(P, Q, col, rm, bone, team, keep=True); K.add(P - n * th, Q[:, ::-1], np.asarray(col) * dark if isinstance(col, np.ndarray) else col, rm, bone, team, keep=True)
def wing(K, s, pts, b, col, bonecol, r=0.04, fine=7, claw=True):
    """Flughaut zwischen Arm und Fingern; b = drei Knochen (Oberarm, Unterarm, Hand)"""
    S, E, W, F, R = pts; m = np.array([s, 1, 1.0]); xe, xw = E[0], W[0]
    def bone(p):
        x = abs(p[0]); a = ease((x - xe + 0.10) / 0.20); c = ease((x - xw + 0.10) / 0.20); return ((0, 1 - ease((x - S[0] + 0.12) / 0.16)), (b[0], ease((x - S[0] + 0.12) / 0.16) * (1 - a)), (b[1], a * (1 - c)), (b[2], a * c))
    ribs = [(W, F[0]), (W, F[1]), (W, F[2]), (E, F[3]), (S, R)]; n = K.n(fine, 4); q = K.n(8, 4)
    for (a0, a1), (b0, b1) in zip(ribs, ribs[1:]):
        a0, a1, b0, b1 = map(np.array, (a0, a1, b0, b1)); P = []; C = []
        for j in range(q + 1):
            for i in range(n + 1):
                u, v = i / n, j / q; bow = math.sin(u * PI); x = (a0 + (a1 - a0) * v) * (1 - u) + (b0 + (b1 - b0) * v) * u; mid = (a0 + b0) / 2; x = x + (mid - x) * 0.24 * bow * v ** 2 + np.array([0, -0.05 * bow * v + 0.0, 0]); P.append(x * m); k = 0.62 + 0.38 * (1 - bow) * 0.5 + 0.16 * fbm(x, 1.6) - 0.22 * v ** 3; C.append(np.array(col) * k)
        Q = np.array([[j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1] for j in range(q) for i in range(n)]); Q = Q if s > 0 else Q[:, ::-1]; sheet(K, P, Q[:, ::-1], np.array(C), SKIN, bone, 1)
    for p, rr in (((S, E), 1.7), ((E, W), 1.25)): p0, p1 = np.array(p[0]) * m, np.array(p[1]) * m; K.tube([p0 + (p1 - p0) * t + np.array([0, 0.02 * math.sin(t * PI), 0]) for t in np.linspace(0, 1, 7)], lambda v: r * rr * (1.15 - 0.55 * math.sin(v * PI) * 0.5 - 0.25 * v), bonecol, HIDE, bone, n=9)
    for (a, c), k in zip(ribs[:4], (0.85, 0.7, 0.65, 0.6)): a, c = np.array(a) * m, np.array(c) * m; K.tube([a + (c - a) * t + np.array([0, 0.05 * math.sin(t * PI), 0]) for t in np.linspace(0, 1, 8)], lambda v: r * k * (1.05 - 0.85 * v), bonecol, HIDE, bone, n=7)
    for j in (E, W): K.ball(r * 1.55, np.array(j) * m, bonecol, HIDE, bone, n=9)
    if claw: K.cone(r * 0.8, r * 5, np.array(W) * m, (s * 0.2, 0.7, 0.8), (206, 194, 168), BONE, bone, n=7, curve=0.04)
def flap(S, E, W, s, a, e, w, sweep=0.0, fold=0.0):
    """Drehungen von Schulter, Ellbogen und Handgelenk"""
    m = np.array([s, 1, 1.0]); A = about(rot('z', s * a) @ rot('y', s * (sweep + fold)), np.array(S) * m); B = A @ about(rot('z', s * e) @ rot('y', -s * fold * 1.9), np.array(E) * m); return [A, B, B @ about(rot('z', s * w) @ rot('y', s * fold * 1.6), np.array(W) * m)]

# ---- Aschewyvern: Schuppenleib, Glutrisse, zerfetzte Flughaut in Teamfarbe ----
def drake(lod, names, g):
    K = Kit(16, lod); sc = 0.88; NP = 64
    kp = np.array([(-2.0, 0.62, 0.012), (-1.55, 0.66, 0.05), (-1.05, 0.76, 0.095), (-0.62, 0.84, 0.17), (-0.25, 0.86, 0.255), (0.12, 0.90, 0.30), (0.42, 0.97, 0.24), (0.66, 1.10, 0.155), (0.88, 1.27, 0.125), (1.08, 1.37, 0.115), (1.22, 1.40, 0.10)])
    t = np.linspace(0, len(kp) - 1, NP); ix = np.minimum(t.astype(int), len(kp) - 2); f = (t - ix)[:, None]; pp = kp[np.clip(ix - 1, 0, 99)]; p0, p1 = kp[ix], kp[ix + 1]; p2 = kp[np.minimum(ix + 2, len(kp) - 1)]; Z = 0.5 * (2 * p0 + (p1 - pp) * f + (2 * pp - 5 * p0 + 4 * p1 - p2) * f ** 2 + (-pp + 3 * p0 - 3 * p1 + p2) * f ** 3)
    J = dict(n1=(0, 1.0, 0.48), n2=(0, 1.2, 0.80), hd=(0, 1.38, 1.14), jw=(0, 1.35, 1.20), t1=(0, 0.83, -0.55), t2=(0, 0.75, -1.02), t3=(0, 0.66, -1.5))
    def bw(p):
        z = p[2]; L = [(-1.5, 7), (-1.02, 6), (-0.55, 5), (0.48, 0), (0.80, 1), (1.14, 2), (9, 3)]; 
        for i, (e, b) in enumerate(L):
            if z < e + 0.10:
                k = ease((z - e + 0.10) / 0.20) if i < len(L) - 1 else 0; return ((b, 1 - k), (L[min(i + 1, 6)][1], k))
    nu, nv = K.n(30), NP - 1 if lod == 0 else 34
    def body(u, v): x = Z[min(NP - 1, round(v * (NP - 1)))]; a = u * 2 * PI; s = math.sin(a * 11) * math.sin(v * 210) * 0.012 if lod == 0 else 0; r = x[2] * (1 + s + 0.10 * max(0, math.cos(a)) ** 6); return (math.sin(a) * r * 0.94, x[1] + math.cos(a) * r, x[0])
    def bc(u, v):
        a = math.cos(u * 2 * PI); p = body(u, v); n = fbm(p, 1.5); sca = 0.82 + 0.30 * abs(math.sin(u * PI * 13 + (round(v * 63) % 2) * PI / 2)); c = np.array((86, 40, 32)) * (1 + 0.35 * n) * sca if a > -0.45 else np.array((148, 118, 92)) * (0.80 + 0.2 * math.sin(v * 200)); cr = max(0, 1 - abs(math.sin(p[2] * 6 + math.sin(u * 19) * 1.3)) * 9) * (a > -0.2) * (abs(p[2]) < 0.9)
        return (c, 0, HIDE) if cr < 0.35 else (np.array((255, 110, 30)), 0, glow(1.6 * cr))
    K.grid(body, nu, nv, None, HIDE, bw, attr=bc)
    for i in range(4, NP - 5, 2 if lod == 0 else 4): x = Z[i]; h = 0.05 + 0.17 * math.sin(i / NP * PI) ** 1.5; K.cone(0.028 + h * 0.12, h * 1.3, (0, x[1] + x[2] * 0.98, x[0]), (0, 1, -0.75), tint((58, 34, 32)), BONE, bw, n=6, k=3)
    # Kopf
    c = np.array((0, 1.40, 1.30)); hc = tint((92, 42, 33), 0.35, 1.6)
    def skull(u, v): a = u * 2 * PI; w = 0.125 * (1 - 0.62 * v ** 1.3) * math.sin(min(1, v * 5 + 0.25) * PI / 2) * (1 - max(0, v - 0.93) * 8); h = (0.125 * (1 - 0.60 * v) + 0.03 * math.exp(-((v - 0.25) / 0.1) ** 2) + 0.018 * math.exp(-((v - 0.88) / 0.06) ** 2)) * (1 - max(0, v - 0.93) * 9); y = math.cos(a); return (math.sin(a) * w, c[1] + (y * h if y > 0 else y * 0.035), c[2] - 0.17 + v * 0.52)
    K.grid(skull, K.n(22), K.n(20), hc, HIDE, 3)
    def jaw(u, v): a = u * 2 * PI; w = 0.105 * (1 - 0.6 * v ** 1.2) * (1 - max(0, v - 0.92) * 9); y = math.cos(a); return (math.sin(a) * w, c[1] - 0.055 + (y * 0.012 if y > 0 else y * 0.055 * (1 - 0.5 * v)), c[2] - 0.12 + v * 0.43)
    K.grid(jaw, K.n(18), K.n(12), hc, HIDE, 4); K.ball(0.05, c + [0, -0.03, 0.06], (255, 120, 30), glow(2.2), 3, sc=(1.2, 0.5, 2.6), n=10)
    for s in (-1, 1):
        for i in range(6): z = c[2] + 0.04 + i * 0.048; x = 0.088 - 0.007 * i; K.cone(0.011, 0.055 if i % 3 else 0.085, (s * x, c[1] - 0.02, z), (0, -1, 0.1), (232, 220, 192), BONE, 3, n=5, k=3); K.cone(0.010, 0.045, (s * x * 0.86, c[1] - 0.05, z), (0, 1, 0.1), (232, 220, 192), BONE, 4, n=5, k=3)
        K.tube([c + [s * 0.07, 0.10, -0.12], c + [s * 0.12, 0.19, -0.25], c + [s * 0.15, 0.24, -0.42], c + [s * 0.13, 0.30, -0.60]], lambda v: 0.036 * (1.05 - v), tint((70, 58, 50), 0.4, 3), BONE, 3, n=9); K.cone(0.022, 0.16, c + [s * 0.11, 0.0, -0.13], (s * 0.8, -0.1, -1), (70, 58, 50), BONE, 3, n=6); K.cone(0.018, 0.12, c + [s * 0.10, -0.05, -0.10], (s * 0.7, -0.5, -1), (70, 58, 50), BONE, 3, n=6)
        K.ball(0.043, c + [s * 0.074, 0.070, 0.02], (255, 206, 60), (0.2, 0, 0, 0.7), 3, sc=(0.8, 1, 1), n=14); K.ball(0.03, c + [s * 0.094, 0.072, 0.040], (24, 12, 16), (0.2, 0, 0, 0), 3, sc=(0.5, 1.0, 0.45), n=10); K.ball(0.009, c + [s * 0.108, 0.086, 0.046], (255, 255, 255), glow(1), 3, n=6); K.cone(0.028, 0.12, c + [s * 0.066, 0.092, 0.05], (s * 0.25, 0.25, -1), hc, HIDE, 3, n=6)
        l = 14 if s > 0 else 15; K.tube([(s * 0.17, 0.80, -0.30), (s * 0.24, 0.62, -0.20), (s * 0.22, 0.46, -0.36), (s * 0.21, 0.30, -0.30)], lambda v: 0.10 * (1 - v * 0.68), tint((86, 40, 32), 0.35, 1.5), HIDE, l, n=10)
        for q in (-0.5, 0, 0.5): K.cone(0.026, 0.17, (s * 0.21 + q * 0.05, 0.30, -0.28), (q * 0.7, -0.75, 0.65), (44, 34, 32), BONE, l, n=6, curve=0.03)
    WP = ((0.18, 1.02, 0.22), (0.78, 1.26, 0.06), (1.32, 1.20, 0.40), [(2.30, 1.10, 0.05), (2.10, 1.02, -0.62), (1.55, 0.95, -1.02), (0.92, 0.92, -1.08)], (0.17, 0.92, -0.62))
    for s, b in ((1, (8, 9, 10)), (-1, (11, 12, 13))): wing(K, s, WP, b, (196, 188, 182), tint((74, 36, 30), 0.3), r=0.044, fine=8)
    toon.paint(K.c); toon.grow(K.c, [3, 4], J['hd'], 1.85); toon.grow(K.c, [14, 15], (0, 0.80, -0.30), (1.25, 1, 1.25))
    for q in K.c: q['P'] = q['P'] * sc
    Sk = np.diag([sc, sc, sc, 1.0]); Si = np.diag([1 / sc] * 3 + [1.0])
    def pose(cl, u, t):
        w = 2 * PI * u; amp, base, sw, fold = 0.62, 0.10, 0.0, 0.0; body = mat(rot('x', -0.10), (0, 0.10 * math.sin(w + 1.3), 0)); nk = 0.06 * math.sin(w); jw = 0.10; tl = [0.10 * math.sin(w - 1 - i) for i in range(3)]; ty = [0.10 * math.sin(w * 1 - i) for i in range(3)]; lg = 0.25; k = 0
        if cl == 'run': body = mat(rot('x', 0.10), (0, 0.09 * math.sin(w + 1.3), 0)); amp = 0.72; lg = 0.9
        if cl == 'atk': k = -ease(u / 0.35) if u < 0.35 else -1 + 2 * ease((u - 0.35) / 0.14) if u < 0.49 else 1 - ease((u - 0.72) / 0.28); body = mat(rot('x', -0.35 + 0.3 * k - (0.0)), (0, 0.10 - 0.05 * k, 0.16 * k)); nk = -0.30 * k * -1; jw = 0.75 * ease((u - 0.30) / 0.12) * (1 - ease((u - 0.8) / 0.15)); amp = 0.4; base = 0.45
        if cl == 'atk2': k = math.sin(min(1, u * 1.25) * PI); body = mat(rot('x', -0.7 * k), (0, -0.15 * k, 0.45 * k)); lg = -0.9 * k; amp = 0.35; base = 0.7 * k; jw = 0.5 * k; nk = 0.35 * k
        if cl == 'hit': body = mat(rot('x', -0.35 * math.sin(u * PI)) @ rot('z', 0.25 * math.sin(u * PI)), (0, 0, -0.15 * math.sin(u * PI))); jw = 0.5
        if cl == 'win': body = mat(rot('x', -0.5), (0, 0.12 * math.sin(w), 0)); jw = 0.6; nk = -0.3; base = 0.4
        if cl == 'spawn': q = 1 - ease(u / 0.6); body = mat(rot('x', 0.9 * q - 0.5 * math.sin(u * PI) * (1 - q)), (0, 0, 0)); fold = 1.15 * q; amp = 0.8 * (1 - q); base = 0.5 * (1 - q); w = 2 * PI * u * 2; jw = 0.7 * ease((u - 0.5) / 0.15) * (1 - ease((u - 0.85) / 0.15)); nk = 0.2 * q
        if cl == 'die': q = ease(u / 0.5); body = mat(rot('z', 1.2 * q) @ rot('x', 0.25 * q), (0, -0.42 * q, 0)); fold = 0.5 * q; amp = 0.5 * (1 - q); base = -0.35 * q + 0.35 * (1 - q); jw = 0.6; nk = 0.4 * q; tl = [0.25 * q] * 3
        T = lambda r, j, p: p @ about(r, J[j]); B = body; n1 = T(rot('x', nk + 0.05), 'n1', B); n2 = T(rot('x', nk), 'n2', n1); hd = T(rot('x', -nk * 1.2 + 0.05 * math.sin(w)), 'hd', n2); j = T(rot('x', jw), 'jw', hd); a = T(rot('x', tl[0]) @ rot('y', ty[0]), 't1', B); b = T(rot('x', tl[1]) @ rot('y', ty[1]), 't2', a); c_ = T(rot('x', tl[2]) @ rot('y', ty[2]), 't3', b); M = [B, n1, n2, hd, j, a, b, c_]
        fl = math.sin(w); f2 = math.sin(w - 0.9)
        for s in (1, -1): M += [B @ x for x in flap(WP[0], WP[1], WP[2], s, base + amp * fl, 0.38 * f2 - 0.05, 0.40 * math.sin(w - 1.5), 0, fold)]
        M += [B @ about(rot('x', lg + 0.08 * math.sin(w + s)), (0.17 * s, 0.80, -0.30)) for s in (1, -1)]; return [Sk @ x @ Si for x in M]
    return dict(chunks=K.c, bones=list(range(16)), clips=dict(idle=1.15, run=0.85, atk=0.95, atk2=0.9, die=1.0, hit=0.5, win=1.2, spawn=1.1), pose=pose)

# ---- Nachtschwärmer: struppige Blutfledermaus ----
def bats(lod, names, g):
    K = Kit(8, lod); fu = tint((66, 50, 46), 0.45, 3.0); sk = tint((92, 66, 60), 0.3, 3); r = np.random.default_rng(8)
    K.ball(0.15, (0, 0.52, 0), fu, FURR, 0, sc=(0.95, 1.25, 1.0), n=18); K.ball(0.115, (0, 0.72, 0.09), fu, FURR, 1, sc=(1, 0.95, 1.05), n=16); K.ball(0.055, (0, 0.695, 0.20), sk, SKIN, 1, sc=(1.1, 0.8, 1.0), n=12); K.ball(0.026, (0, 0.715, 0.25), (40, 26, 26), (0.3, 0, 0.3, 0), 1, sc=(1.3, 0.8, 0.7), n=8); K.ball(0.036, (0, 0.665, 0.215), (110, 24, 24), (0.25, 0, 0, 0), 1, sc=(1.1, 0.55, 0.8), n=8)
    for i in range(K.n(60, 22)):   # Fellbüschel
        d = r.normal(size=3); d /= np.linalg.norm(d); hd = i % 3 == 0; c = np.array((0, 0.72, 0.09) if hd else (0, 0.52, 0)); q = np.array((0.105, 0.1, 0.105) if hd else (0.13, 0.17, 0.135))
        if hd and d[2] > 0.35: continue
        K.cone(0.030, 0.085, c + d * q, d + [0, -0.7, -0.3], tuple(np.array((70, 54, 48)) * (0.7 + 0.7 * r.random())), FURR, 1 if hd else 0, n=4, k=3)
    for s in (-1, 1):
        n = K.n(6, 4); P = []; q = K.n(8, 5)   # Ohren
        for j in range(q + 1):
            v = j / q
            for i in range(n + 1): u = (i / n - 0.5) * 2; w = 0.062 * math.sin((v * 0.86 + 0.14) * PI) ** 0.7 * (1 - v * 0.5); P.append((s * (0.065 + v * 0.075 + u * w * 0.9), 0.79 + v * 0.21, 0.075 - 0.03 * (1 - u * u) - 0.02 * v))
        Q = np.array([[j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i] for j in range(q) for i in range(n)]); sheet(K, P, Q if s > 0 else Q[:, ::-1], np.tile(np.array((128, 84, 78), float), (len(P), 1)), SKIN, 1, th=0.014, dark=0.5)
        K.ball(0.042, (s * 0.048, 0.755, 0.165), (255, 216, 70), (0.2, 0, 0, 0.7), 1, sc=(1, 1.1, 0.8), n=14); K.ball(0.018, (s * 0.046, 0.755, 0.194), (30, 12, 18), (0.2, 0, 0, 0), 1, sc=(0.8, 1.3, 0.5), n=9); K.ball(0.008, (s * 0.046 + 0.01, 0.772, 0.203), (255, 255, 255), glow(1), 1, n=6); K.cone(0.010, 0.055, (s * 0.022, 0.67, 0.232), (0, -1, 0.05), (236, 226, 204), BONE, 1, n=5, k=3)
        K.tube([(s * 0.06, 0.38, 0), (s * 0.07, 0.31, 0.03), (s * 0.065, 0.25, 0.0)], lambda v: 0.022 * (1 - 0.5 * v), sk, SKIN, 0, n=6)
        for q in (-1, 0, 1): K.cone(0.009, 0.05, (s * 0.065 + q * 0.014, 0.25, 0), (q * 0.4, -1, 0.5), (36, 28, 28), BONE, 0, n=4, k=3)
    WP = ((0.11, 0.62, 0.02), (0.36, 0.74, -0.02), (0.60, 0.70, 0.10), [(1.02, 0.66, -0.06), (0.92, 0.55, -0.24), (0.66, 0.50, -0.34), (0.38, 0.47, -0.30)], (0.10, 0.44, -0.10))
    for s, b in ((1, (2, 3, 4)), (-1, (5, 6, 7))): wing(K, s, WP, b, (178, 168, 166), (62, 44, 42), r=0.019, fine=5)
    toon.paint(K.c); toon.grow(K.c, [1], (0, 0.65, 0.04), 1.5)
    def pose(cl, u, t):
        w = 2 * PI * u; amp, base, fold = 0.85, 0.15, 0; B = mat(rot('x', 0.15), (0, 0.07 * math.sin(w + 1.4), 0)); h = 0
        if cl == 'run': B = mat(rot('x', 0.5), (0, 0.06 * math.sin(w + 1.4), 0)); h = -0.4
        if cl in ('atk', 'atk2'): k = math.sin(min(1, u * 1.3) * PI); B = mat((rot('x', -0.7 * k) if cl == 'atk' else rot('y', 6.283 * ease(u)) @ rot('x', 0.5 * k)), (0, 0.1 * k, 0.28 * k)); base = 0.5 * k; w = 2 * PI * u * 2; amp = 0.6; h = 0.5 * k
        if cl == 'hit': B = mat(rot('z', 0.7 * math.sin(u * PI)), (0, 0, -0.1 * math.sin(u * PI)))
        if cl == 'spawn': q = 1 - ease(u / 0.6); fold = 1.2 * q; amp = 0.9 * (1 - q); w = 2 * PI * u * 3; B = mat(rot('x', PI * q), (0, 0.3 * q, 0))
        if cl == 'die': q = ease(u / 0.5); B = mat(rot('z', 1.3 * q) @ rot('x', -0.7 * q), (0, -0.40 * q, 0)); fold = 0.9 * q; amp = 0.8 * (1 - q); w = 2 * PI * u * 3; h = 0.4 * q
        M = [B, B @ about(rot('x', h), (0, 0.65, 0.04))]
        for s in (1, -1): M += [B @ x for x in flap(WP[0], WP[1], WP[2], s, base + amp * math.sin(w), 0.55 * math.sin(w - 0.9), 0.5 * math.sin(w - 1.5), 0, fold)]
        return M
    return dict(chunks=K.c, bones=list(range(8)), clips=dict(idle=0.5, run=0.4, atk=0.55, atk2=0.6, die=0.7, hit=0.4, spawn=0.9), pose=pose)

# ---- Kriegsballon: geflickte Lederhülle im Seilnetz, Kesselfeuer, Bombenschacht ----
def balloon(lod, names, g):
    K = Kit(6, lod); HULL, GON, PROP, BOMB, FIN = 1, 2, 3, 4, 5; cy = 2.02; rx, ry, rz = 0.60, 0.58, 1.02; r = np.random.default_rng(4); hue = r.random((12, 9))
    def hull(u, v, k=1.0): a = u * 2 * PI; b = v * PI; q = math.sin(b) ** 0.82; g_ = 1 + 0.022 * abs(math.sin(a * 6)) - 0.018; return (math.sin(a) * rx * q * g_ * k, cy + math.cos(a) * ry * q * g_ * k, -math.cos(b) * rz * k * (1 + 0.08 * math.cos(b)))
    def hc(u, v):
        i, j = int(u * 12) % 12, min(8, int(v * 9)); p = hull(u, v); base = np.array((150, 118, 84) if hue[i, j] > 0.25 else (106, 78, 58)) * (0.78 + 0.4 * hue[i, j]) * (1 + 0.22 * fbm(p, 1.4)); seam = min(abs((u * 12) % 1 - 0.5) * 2, 1); seam = max(0, seam - 0.86) * 5; s2 = max(0, abs((v * 9) % 1 - 0.5) * 2 - 0.88) * 5; base = base * (1 - 0.5 * min(1, seam + s2)); tm = 0.36 < v < 0.47 or 0.70 < v < 0.77
        return (np.array((190, 188, 186)) * (0.85 + 0.2 * fbm(p, 1.6)), 1, CLOTH) if tm else (base, 0, LEATHER)
    K.grid(hull, K.n(48), K.n(54), None, LEATHER, HULL, attr=hc)
    for i in range(12): K.tube([hull(i / 12 + 1 / 24, v, 1.015) for v in np.linspace(0.05, 0.95, 20)], 0.010, (74, 56, 40), WOOD, HULL, n=5)
    for v in (0.2, 0.36, 0.53, 0.70, 0.84): K.tube([hull(u, v, 1.02) for u in np.linspace(0, 1, 30)], 0.013, (74, 56, 40), WOOD, HULL, n=5)
    M = mat(rot('x', PI / 2), (0, cy, 0)); K.lathe([(0.0, 1.30), (0.05, 1.18), (0.16, 1.05), (0.20, 0.99), (0.17, 0.97)], 18, tint((96, 92, 92), 0.4, 3), IRON, HULL, m=M)   # Rammsporn
    for a in (0, PI / 2, PI, 3 * PI / 2):   # Leitwerk
        d = np.array((math.sin(a), math.cos(a))); P = [(d[0] * x, cy + d[1] * x, z) for x, z in ((0.22, -0.72), (0.42, -0.62), (0.74, -0.96), (0.70, -1.28), (0.20, -1.12))]; Q = np.array([[0, 1, 2, 3], [0, 3, 4, 4]]); 
        for sg in (0.012, -0.012): n = np.array((d[1], -d[0], 0)) * sg; K.add(np.array(P) + n, Q if sg > 0 else Q[:, ::-1], (190, 186, 184), CLOTH, FIN, 1, keep=True)
        K.tube([P[1], P[2], P[3], P[4]], 0.014, (92, 66, 44), WOOD, FIN, n=5)
    # Gondel wie ein kleines Boot
    wd = tint((116, 80, 52), 0.4, 3.0); gy = 0.86
    def boat(u, v): a = u * 2 * PI; b = v; z = -0.52 + 1.10 * b; w = 0.27 * math.sin(min(1, b * 1.0 + 0.10) * PI) ** 0.55 * (1 if b < 0.98 else 0.1) + 0.012; y = math.cos(a); return (math.sin(a) * w, gy + (0.16 if y > 0 else 0.24 * y) + 0.10 * max(0, b - 0.7) * 3, z)
    K.grid(boat, K.n(26), K.n(22), lambda p: wd(p) * (0.72 + 0.28 * abs(math.sin(p[1] * 52))), WOOD, GON)
    for z in (-0.34, 0.0, 0.34): K.tube([(math.sin(a) * (boat(0.25, (z + 0.52) / 1.10)[0] + 0.012), gy + math.cos(a) * 0.255 + 0.30 * max(0, (z + 0.52) / 1.10 - 0.7), z) for a in np.linspace(PI / 2, 3 * PI / 2, 14)], 0.018, (84, 82, 86), IRON, GON, n=6)
    for s in (-1, 1):
        K.tube([(s * boat(0.25, (z + 0.52) / 1.10)[0], gy + 0.17 + 0.30 * max(0, (z + 0.52) / 1.10 - 0.7), z) for z in np.linspace(-0.45, 0.50, 9)], 0.022, (92, 64, 42), WOOD, GON, n=7)
        for z in (-0.42, -0.14, 0.16, 0.42): K.tube([(s * 0.25, gy + 0.17, z), (s * 0.34, 1.25, z * 1.15), (s * 0.42, 1.62, z * 1.3)], 0.009, (104, 82, 58), WOOD, HULL, n=5)
        n = K.n(6); P = [(s * 0.295, gy + 0.12 - 0.36 * j / 5, -0.12 + 0.30 * i / n + 0.01 * math.sin(i + j)) for j in range(6) for i in range(n + 1)]; Q = np.array([[j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i] for j in range(5) for i in range(n)]); K.add(P, Q if s < 0 else Q[:, ::-1], (185, 182, 180), CLOTH, GON, 1, keep=True)
    K.lathe([(0, 0), (0.12, 0), (0.14, 0.05), (0.14, 0.18), (0.09, 0.24), (0.06, 0.32), (0.08, 0.36), (0.05, 0.36)], 18, tint((88, 84, 86), 0.4, 3), IRON, GON, m=mat(t=(0, gy + 0.14, -0.12))); K.ball(0.06, (0, gy + 0.50, -0.12), (255, 140, 40), glow(3), GON, sc=(1, 0.8, 1), n=10)
    for i in range(6): a = i / 6 * 2 * PI; K.box((0.02, 0.09, 0.02), (math.sin(a) * 0.141, gy + 0.25, -0.12 + math.cos(a) * 0.141), (255, 130, 40), glow(2), GON, rad=0.006)
    for i in range(3):   # Luftschraube
        a = i / 3 * 2 * PI; m = mat(rot('z', a) , (0, gy + 0.05, -0.60)); K.box((0.07, 0.30, 0.014), (0, 0, 0), tint((120, 92, 60)), WOOD, PROP, rad=0.006, m=m @ mat(rot('y', 0.5), (0, 0.17, 0)))
    K.ball(0.045, (0, gy + 0.05, -0.62), (150, 116, 60), BRASS, PROP, n=10)
    for x, z, b in ((0, 0.10, BOMB), (0.15, -0.14, GON), (-0.15, -0.14, GON), (0.14, 0.32, GON), (-0.14, 0.32, GON)):
        q = np.array((x, gy - 0.34, z)); K.ball(0.115 if b == BOMB else 0.09, q, tint((52, 50, 54), 0.4, 4), IRON, b, sc=(1, 1.1, 1), n=16); K.lathe([(0.03, 0.08), (0.045, 0.1), (0.045, 0.15), (0.02, 0.16)], 10, (150, 116, 60), BRASS, b, m=mat(t=q)); K.tube([q + [0, 0.12, 0], q + [0, 0.30, 0]], 0.008, (104, 82, 58), WOOD, b, n=5); K.ball(0.018, q + [0.035, 0.16, 0.02], (255, 170, 50), glow(3), b, n=7)
    toon.paint(K.c)
    def pose(c, u, t):
        w = 2 * PI * u; sway = 0.05 * math.sin(w); H = mat(rot('z', sway * 0.6) @ rot('x', 0.03 * math.sin(w + 1)), (0, 0.03 * math.sin(w), 0)); G = H @ about(rot('z', -sway * 1.5) @ rot('x', 0.06 * math.sin(w + 0.6)), (0, 1.6, 0)); bomb = np.eye(4); sp = 3
        if c == 'run': H = mat(rot('x', 0.07) @ rot('z', sway * 0.6), (0, 0.03 * math.sin(w), 0)); G = H @ about(rot('x', -0.12 + 0.05 * math.sin(w)), (0, 1.6, 0)); sp = 6
        if c == 'atk': k = math.sin(min(1, u * 1.4) * PI); H = mat(rot('x', -0.10 * k), (0, 0.22 * k, 0)); G = H; d = ease((u - 0.1) / 0.5); bomb = mat(t=(0, -2.2 * d * d if u < 0.75 else 0, 0)) @ (about(np.eye(3) * (0.01 if u >= 0.62 and u < 0.85 else 1), (0, gy - 0.34, 0.1)))
        if c == 'spawn': q = ease(u / 0.75); H = about(np.diag([0.25 + 0.75 * q, 0.15 + 0.85 * q, 0.5 + 0.5 * q]), (0, 1.45, 0)) @ mat(rot('z', 0.12 * math.sin(u * 20) * (1 - q))); G = mat(rot('z', 0.1 * math.sin(u * 14) * (1 - q))); 
        if c == 'die': q = ease(u / 0.8); H = about(np.diag([1 + 0.12 * q, 1 - 0.72 * q, 1 + 0.08 * q]) @ rot('z', 0.5 * q), (0, 1.35, 0)) @ mat(rot('z', 0.05 * math.sin(u * 60) * (1 - q)), (0, -0.55 * q, 0)); G = mat(rot('z', -0.35 * q) @ rot('x', 0.25 * q), (0, -0.30 * q, 0))
        return [np.eye(4), H, G, G @ about(rot('z', w * sp), (0, gy + 0.05, 0)), G @ bomb, H]
    return dict(chunks=K.c, bones=list(range(6)), clips=dict(idle=2.4, run=1.2, atk=1.4, die=1.1, spawn=1.1), pose=pose)

def recolor(ch, f, drop=None):
    out = []
    for c in ch:
        if drop is not None and c['W'][:, drop].min() > 0.99: continue
        L = c['L']; n = np.array([fbm(p, 1.7) for p in c['P']])[L][..., None]; C = f(c['C'], c['rm']); team = c['tm'][..., None] > 0.5; c['C'] = np.clip(np.where(team, c['C'] * 0.86, C) * (1 + 0.05 * n), 0, 255); rm = c['rm'].copy(); g_ = rm[..., 3] > 0; rm[..., 2] = np.where(g_, 0, np.where(rm[..., 1] > 0.3, toon.METAL, np.where(team[..., 0], 0, toon.LEATHER))); rm[..., 1] = np.minimum(rm[..., 1], 0.45); c['rm'] = rm; out.append(c)
    return out
# ---- Sandschlund: Chitin in Wüstenfarben ----
def worm(lod, names, g):
    d = _worm(lod, names, g)
    def f(C, rm):
        r, g_, b = C[..., 0:1], C[..., 1:2], C[..., 2:3]; l = (r * 0.3 + g_ * 0.59 + b * 0.11) / 255; pink = (b > g_ * 1.05) & (r > g_ * 1.5); belly = (r > 170) & (g_ > 150) & (rm[..., 0:1] < 0.52) & ~pink; o = np.where(pink, np.array((214, 156, 108.0)) * (0.10 + l * 1.05), C); o = np.where(belly, np.array((206, 172, 134.0)) * (0.2 + l * 0.75), o); mouth = (r > 150) & (g_ < 100) & (b < 110) & (rm[..., 0:1] < 0.35); return np.where(mouth, np.array((168, 46, 40.0)) * (0.3 + l * 1.6), np.where(rm[..., 1:2] > 0.8, np.array((118, 104, 92.0)) * (0.4 + l * 0.8), o))
    d['chunks'] = toon.paint(recolor(d['chunks'], f)); p0 = d['pose']; d['clips'] = dict(d['clips'], atk2=1.1, hit=0.5, spawn=1.15)
    def pose(c, u, t):
        if c == 'spawn': q = ease(u / 0.45); return [mat(rot('y', 5 * (1 - ease(u / 0.8))), (0, -2.9 * (1 - q), 0)) @ x for x in p0('win' if u > 0.45 else 'idle', u * 0.8, t)]
        if c == 'hit': return [mat(rot('z', 0.18 * math.sin(u * PI))) @ x for x in p0('idle', u * 0.3, t)]
        if c == 'atk2': return [mat(rot('y', 2.4 * (ease(u / 0.7) - ease((u - 0.7) / 0.3)))) @ x for x in p0('atk', 0.25 + 0.2 * math.sin(u * PI), t)]
        return p0(c, u, t)
    d['pose'] = pose; return d
# ---- Bohrpanzer: genietetes Eisen, Sehschlitz, Kesselglut ----
def driller(lod, names, g):
    d = _driller(lod, names, g)
    def f(C, rm):
        l = (C @ np.array((0.3, 0.59, 0.11)))[..., None] / 255; gold = (C[..., 0:1] > 200) & (C[..., 2:3] < 110) & (rm[..., 3:4] == 0); o = np.where(gold, np.array((158, 118, 62.0)), np.array((164, 156, 148.0)) * (0.12 + l * 0.95)); return np.where(rm[..., 3:4] > 0, np.array((255, 130, 40.0)), o)
    ch = recolor(d['chunks'], f, 3); K = Kit(5, lod); ir = tint((104, 98, 94), 0.4, 3); H = 3
    K.lathe([(0, 0.34), (0.12, 0.33), (0.22, 0.27), (0.26, 0.16), (0.27, 0.0), (0.24, -0.02)], 26, ir, IRON, H, m=mat(t=(0, 0.88, 0.04)))
    K.lathe([(0.262, 0.0), (0.295, 0.01), (0.295, 0.05), (0.265, 0.06)], 26, tint((150, 116, 66), 0.3, 3), BRASS, H, m=mat(t=(0, 0.89, 0.04))); K.box((0.30, 0.045, 0.06), (0, 1.05, 0.275), (255, 150, 50), glow(2.6), H, rad=0.012)
    for y in (1.10, 1.0): K.box((0.36, 0.045, 0.07), (0, y, 0.275), ir, IRON, H, rad=0.012)
    for i in range(12): a = i / 12 * 2 * PI; K.ball(0.016, (math.sin(a) * 0.298, 0.92, 0.04 + math.cos(a) * 0.298), (150, 146, 142), STEEL, H, n=6)
    K.lathe([(0, 0.05), (0.09, 0.045), (0.11, 0.02), (0.11, 0)], 16, ir, STEEL, H, m=mat(t=(0, 1.19, 0.02)))
    for s in (-1, 1):   # Rammdornen und Ketten an den Seiten
        for z in (-0.35, -0.05, 0.25): K.cone(0.035, 0.20, (s * 0.62, 0.52, z), (s, 0.15, 0.2), (170, 166, 160), STEEL, 1, n=7, k=3)
    d['chunks'] = toon.paint(ch + K.c); p0 = d['pose']; d['clips'] = dict(d['clips'], hit=0.4, spawn=1.1)
    def pose(c, u, t):
        if c == 'spawn': q = ease(u / 0.42); f_ = ease((u - 0.42) / 0.25); return [about(rot('x', -1.45 * (1 - f_)), (0, 0.3, -0.4)) @ mat(t=(0, 0, -2.2 * (1 - q))) @ x for x in p0('atk' if u < 0.6 else 'run', u, t)]
        if c == 'hit': return [mat(rot('z', 0.10 * math.sin(u * PI * 2))) @ x for x in p0('idle', u * 0.2, t)]
        return p0(c, u, t)
    d['pose'] = pose; return d
