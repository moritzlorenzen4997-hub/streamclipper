# Besetzung: jede Truppe ein eigenes Comic-Design (Körper: human.py, Proportionen: toon.py).
import math
import numpy as np
from human import Man, Body, BI, PI, axr, ease
from toon import METAL as _M, CLOTH as _C, LEATHER as _L, WOOD as _W, HAIR as _H, STONE as _S, BONE as _B, BARK as _R
STEEL, IRON, BRASS, GOLD = (0.30, 0.45, _M, 0), (0.42, 0.40, _M, 0), (0.30, 0.45, _M, 0), (0.24, 0.5, _M, 0)
WOOL, LINEN, LEATHER, HIDE, FUR = (0.78, 0, _C, 0), (0.75, 0, _C, 0), (0.48, 0, _L, 0), (0.6, 0, _L, 0), (0.85, 0, _H, 0)
WOOD, BARK, ROCK, BONE, HAIR = (0.6, 0, _W, 0), (0.8, 0, _R, 0), (0.75, 0, _S, 0), (0.45, 0, _B, 0), (0.5, 0, _H, 0)
OBS = (0.12, 0.2, 0, 0)
def GLOW(k): return (0.3, 0, 0, k)
T1 = (176, 176, 176)   # Grundton für Teamfarbe
def cl(c, k): return tuple(min(255, x * k) for x in c)
def worn(c, sp=26, k=0.22, dirt=(60, 46, 34), y=None):
    """gemalter Farbverlauf: unten satter, oben heller"""
    c = np.array(c, float); return lambda p: c * (0.90 + 0.16 * max(0, min(1, p[1] / 1.6)) + 0.05 * math.sin(p[0] * 7 + math.sin(p[1] * 6) * 1.5))
def torso(m, y0=None, y1=None): P = m.b.P[:13380]; q = m.m('hips', 'spine', 'chest'); return q & (P[:, 1] > (y0 or 0)) & (P[:, 1] < (y1 or 9))
def limb(m, bone, a, b):
    """Abschnitt eines Glieds von Anteil a bis b der Knochenlänge"""
    H = m.b.H; nx = dict(upperarm='lowerarm', lowerarm='hand', upperleg='lowerleg', lowerleg='foot'); k, x = bone.split('.'); p0 = H[bone]; p1 = H[f'{nx[k]}.{x}']; d = p1 - p0; t = (m.b.P[:13380] - p0) @ d / (d @ d); return m.m(bone) & (t >= a) & (t <= b)
def belt(m, y, col, rm=LEATHER, h=0.05, pad=0.035, team=0, buckle=None, tilt=0.0):
    R = m.b.ring(y, pad=pad); n = 40; prof = [(-h / 2, 0), (-h / 2, 1), (h / 2, 1), (h / 2, 0)]
    m.K.grid(lambda u, v: (lambda a, q: (math.sin(a) * (R(a) - 0.02 + 0.02 * q[1]), y + q[0] + tilt * math.sin(a) * 0.1, math.cos(a) * (R(a) - 0.02 + 0.02 * q[1])))(u * 2 * PI, prof[round(v * 3)]), m.K.n(n), 3, col, rm, 0 if y < m.b.H['spine'][1] + 0.05 else 1, team, sharp=0.6)
    if buckle: m.K.box((h * 1.5, h * 1.3, 0.02), (0, y, R(0) + 0.01), buckle, BRASS, 0, rad=0.008)
def boots(m, col, rm=LEATHER, top=0.45, off=0.014, sole=(38, 30, 26)):
    for x in 'lr': m.shell(limb(m, 'lowerleg.' + x, 1 - top, 1.2), off + 0.008, worn(col), rm, smooth=5, rim=0.014, share=0.6); shoe(m, x, worn(col), rm, sole)
def shoe(m, x, col, rm, sole=(38, 30, 26), k=1.0):
    P = m.b.P[:13380]; q = m.m('foot.' + x); p = P[q]; a = m.b.H['foot.' + x]; t = p[p[:, 2].argmax()]; w = np.ptp(p[:, 0]) / 2 * 1.12 * k; h0 = p[:, 2].min() - 0.012; L = t[2] + 0.02 - h0; cx = lambda v: a[0] + (t[0] - a[0]) * v * 0.8; m.gone |= q | limb(m, 'lowerleg.' + x, 0.88, 1.2)
    def f(u, v):
        A = u * 2 * PI; z = h0 + L * (0.5 - 0.5 * math.cos(v * PI)); s = math.sin(v * PI) ** 0.45; ww = w * (0.72 + 0.28 * ease((v - 0.25) / 0.4)) * s; hh = (0.135 - 0.085 * ease((v - 0.28) / 0.4)) * k * s + 0.004; y = math.sin(A); return (cx(v) + math.cos(A) * ww * (1 if y > 0 else 1.06), max(0.0, 0.03 + (hh if y > 0 else 0.05) * y), z)
    m.K.grid(f, m.K.n(18), m.K.n(14), (lambda p: sole if p[1] < 0.014 else col(p)), rm, BI['foot.' + x])
def trousers(m, col, rm=LINEN, off=0.016, team=0): m.shell(m.m('upperleg.l', 'upperleg.r', 'lowerleg.l', 'lowerleg.r') | torso(m, 0, m.b.H['hips'][1] + 0.1), off, worn(col), rm, team, smooth=4, rim=0, share=0.55)
def shirt(m, col, rm=LINEN, off=0.012, team=0, sleeve=1.0, noise=0.0):
    q = torso(m, m.b.H['hips'][1] - 0.02, m.b.H['head'][1] + 0.02)
    for x in 'lr': q |= m.m('upperarm.' + x) if sleeve > 0.3 else limb(m, 'upperarm.' + x, -1, sleeve * 2); q |= limb(m, 'lowerarm.' + x, -1, sleeve) if sleeve > 0.5 else q
    m.shell(q, off, worn(col), rm, team, smooth=4, rim=0.01, share=0.7, noise=noise)
def gloves(m, col, rm=LEATHER, off=0.007, cuff=0.72):
    for x in 'lr':
        m.shell(limb(m, 'lowerarm.' + x, cuff, 1.2) | m.m('hand.' + x) & (np.linalg.norm(m.b.P[:13380] - m.b.H['hand.' + x], axis=1) < 0.03), off + 0.006, col, rm, smooth=6, rim=0.012, share=0.7); m.fist(x, col, rm)
        a, b = m.b.H['lowerarm.' + x], m.b.H['hand.' + x]; d = (b - a) / np.linalg.norm(b - a); e = np.cross(d, [0, 0, 1.]); e /= np.linalg.norm(e); f = np.cross(d, e); q = limb(m, 'lowerarm.' + x, cuff - 0.08, cuff + 0.08); c = m.b.P[:13380][q].mean(0) if q.any() else a + (b - a) * cuff; R = (np.linalg.norm(np.cross(m.b.P[:13380][q] - c, d), axis=1).max() if q.any() else 0.04) + off + 0.008; m.K.tube([c + (e * math.cos(t) + f * math.sin(t)) * R for t in np.linspace(0, 2 * PI, 19)], lambda v: 0.012, cl(col, 0.82), rm, BI['lowerarm.' + x], n=8)
def pauldron(m, x, col, rm=STEEL, r=0.105, n=3, trim=None, team=0, up=0.0, spike=None):
    s = 1 if x == 'l' else -1; c = m.b.H['upperarm.' + x] + [s * 0.012, 0.012 + up, 0]
    for i in range(n):   # überlappende Lamellen
        q = r * (1 - 0.07 * i); M = np.eye(4); M[:3, :3] = axr(np.array([0, 0, 1.]), -s * (0.35 + 0.36 * i)) ; M[:3, 3] = c + np.array([s * 0.018 * i, -0.036 * i, 0]); pr = [(q * math.sin(t), q * 0.72 * math.cos(t)) for t in np.linspace(0.02, 1.45, 7)]; pr += [(pr[-1][0] + 0.006, pr[-1][1] - 0.004), (pr[-1][0] - 0.008, pr[-1][1] - 0.012)]
        m.K.lathe([(a, b) for a, b in pr], 26, col, rm, BI['upperarm.' + x], team, m=M, sharp=0.7)
        if trim: z = pr[6]; m.K.lathe([(z[0] - 0.002, z[1] + 0.012), (z[0] + 0.012, z[1] + 0.006), (z[0] + 0.010, z[1] - 0.012), (z[0] - 0.004, z[1] - 0.010)], 26, trim, BRASS, BI['upperarm.' + x], m=M)
    return c
def sword(m, L=0.95, blade=(196, 202, 212), grip=(52, 34, 24), guard=(150, 116, 60), w=0.026, slot='slot.r', glow=None):
    K = m.K; b = BI[slot]; y0 = 0.075; K.tube([(0, y, 0) for y in np.linspace(-0.1, y0, 6)], lambda v: 0.014 + 0.002 * math.sin(v * 40), grip, LEATHER, b, n=8); K.ball(0.024, (0, -0.115, 0), guard, BRASS, b, n=10); K.box((0.2, 0.022, 0.03), (0, y0, 0), guard, BRASS, b, rad=0.009)
    def f(u, v): a = u * 2 * PI; k = w * (1 - 0.35 * v) * min(1, (1 - v) * 9 + 0.02); return (math.copysign(abs(math.cos(a)) ** 0.8, math.cos(a)) * k, y0 + v * L, math.sin(a) * 0.0075 * (0.45 + 0.55 * abs(math.sin(a))) * min(1, (1 - v) * 9 + 0.05))
    K.grid(f, 8, 12, blade, (0.2, 0.55, _M, 0), b, sharp=0.75)
def bow(m, L=0.78, col=(70, 44, 28), slot='slot.l', rm=WOOD, tip=None, string=(210, 200, 180)):
    K = m.K; b = BI[slot]; a = np.linspace(-1, 1, 25); pts = np.c_[0.06 - 0.26 * a ** 2 + 0.10 * np.maximum(0, abs(a) - 0.8) * 5, a * 0, a * L]; K.tube(pts, lambda v: 0.007 + 0.012 * (1 - abs(2 * v - 1) ** 1.5), col, rm, b, n=8); K.tube([(pts[2][0], 0, pts[2][2]), (pts[-3][0], 0, pts[-3][2])], lambda v: 0.0022, string, LINEN, b, n=4)
    if tip: 
        for q in (0, -1): K.cone(0.02, 0.12, pts[q], (0.4, 0, a[q]), tip, OBS, b, n=6)
def quiver(m, col, arrows=(200, 200, 200), team=1, side=-1):
    K = m.K; bk = -m.b.ring(m.b.H['chest'][1], pad=0.05)(PI); M = np.eye(4); M[:3, :3] = axr(np.array([0, 0, 1.]), side * 0.45); M[:3, 3] = (0, m.b.H['chest'][1] + 0.02, bk - 0.045); K.lathe([(0, -0.27), (0.045, -0.27), (0.055, -0.2), (0.062, 0.24), (0.068, 0.25), (0.05, 0.25), (0.045, 0.1), (0, 0.1)], 14, col, LEATHER, 2, m=M)
    for i in range(7): a = i * 2.4; p = np.array([math.cos(a) * 0.03, 0.12, math.sin(a) * 0.03]); q = p + [math.cos(a) * 0.02, 0.27 + 0.02 * (i % 3), 0]; K.tube([M[:3, :3] @ x + M[:3, 3] for x in (p, (p + q) / 2, q)], lambda v: 0.004, (150, 120, 80), WOOD, 2, n=5); K.cone(0.016, 0.1, M[:3, :3] @ (q - [0, 0.09, 0]) + M[:3, 3], M[:3, :3] @ np.array([0, 1., 0]), arrows, WOOL, 2, team, n=4)
def eyes(m, col=(96, 64, 38), glow=None, **k): m.face(col, glow=glow, **k)
def hood(m, col, rm=WOOL, team=1, off=0.026, open_=0.62, drape=True, deep=0.0): # Kapuze
    b = m.b; c = b.hc; P = b.P[:13380]; a = np.arctan2(P[:, 0], P[:, 2] - (c[2] - 0.02)); face = (abs(a) < open_) & (P[:, 1] < c[1] + 0.05) & (P[:, 1] > b.H['head'][1] + 0.0); q = m.m('head') & ~face
    m.shell(q | (torso(m, b.H['upperarm.l'][1] + 0.02)), lambda p: off + 0.012 * (p[2] < c[2]) + deep * (p[2] > c[2]), col, rm, team, smooth=9, rim=0.02, share=2.2, rigid=None, warp=lambda p: p + np.array([0, 0.02, -0.035]) * max(0, p[1] - c[1]) / 0.12 * (1 if p[2] < c[2] + 0.05 else 0.0))
    if drape:
        y = b.H['upperarm.l'][1] + 0.09; m.K.grid(lambda u, v: (lambda A: (math.sin(A) * (0.085 + 0.135 * v ** 0.8 + 0.05 * abs(math.sin(A)) * v + 0.008 * math.sin(A * 9) * v), y - 0.13 * v ** 1.5 - 0.02 * math.cos(A) * v, math.cos(A) * (0.085 + 0.10 * v ** 0.8) - 0.012))(u * 2 * PI), m.K.n(44), m.K.n(7), col, rm, 2, team, keep=False)
def plume(m, base, d, n, L, col, team=1, w=0.022):
    r = np.random.default_rng(3)
    for i in range(n): q = np.array(d, float) + r.normal(size=3) * 0.16; p = [np.array(base) + q * L * t + np.array([0, -0.55 * L * t * t, 0]) for t in np.linspace(0, 1, 7)]; m.K.tube(p, lambda v: w * (0.35 + math.sin(min(1, v * 1.1) * PI) * 0.8) * (1 - v * 0.55), cl(col, 0.85 + 0.3 * r.random()), WOOL, 3, team, n=5)
def crystal(m, c, d, r, h, col, rm, bone, n=6):
    d = np.array(d, float); d /= np.linalg.norm(d); x = np.cross(d, [0.3, 0.2, 0.9]); x /= np.linalg.norm(x); y = np.cross(d, x); P = []; Q = []
    for k, (t, q) in enumerate(((0, 0.75), (0.68, 1.0), (1, 0.04))): P += [np.array(c) + d * h * t + (x * math.cos(i / n * 2 * PI) + y * math.sin(i / n * 2 * PI)) * r * q for i in range(n)]
    for k in range(2): Q += [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for i in range(n)]
    m.K.add(P, Q, col, rm, bone, sharp=0.97)
def blob(m, c, r, col, rm, bone, amp=0.18, seed=1, sc=(1, 1, 1), sharp=0.9, n=12):
    """gebrochener Stein"""
    g = np.random.default_rng(seed); D = g.normal(size=(9, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; H = 0.62 + 0.38 * g.random(9); nn = m.K.n(n, 7)
    def f(u, v): d = np.array((math.sin(v * PI) * math.sin(-u * 2 * PI), -math.cos(v * PI), math.sin(v * PI) * math.cos(u * 2 * PI))); q = 1.0; k = D @ d; q = min([1.0] + [h / x for h, x in zip(H, k) if x > 0.3]); return np.array(c) + d * r * q * np.array(sc)
    m.K.grid(f, nn, max(5, nn // 2 + 1), col, rm, bone, sharp=sharp)

# ---- Bastionswächter: Turmschild mit Leuchtkern, Eisenblau und Bernstein ----
def knight(lod, tris):
    m = Man(lod, tris, muscle=0.95, weight=0.55, skin='middleage_caucasian_male', wide=1.06); H = m.b.H; K = m.K; ir = worn((158, 168, 186), 30, 0.3); dk = worn((104, 112, 130), 30, 0.3); am = (255, 176, 70)
    shirt(m, (70, 72, 80), (0.45, 0.35, _M, 0), 0.014); trousers(m, (58, 60, 68), (0.45, 0.35, _M, 0))
    m.shell(torso(m, H['spine'][1] + 0.03, H['upperarm.l'][1] + 0.05) & (abs(m.b.P[:13380, 0]) < 0.175), 0.032, ir, STEEL, smooth=14, rim=0.03, share=1.2)
    for x in 'lr':
        pauldron(m, x, ir, r=0.128, n=4, trim=(168, 128, 62)); m.shell(limb(m, 'upperarm.' + x, 0.45, 0.86), 0.022, dk, STEEL, smooth=5); m.shell(limb(m, 'lowerarm.' + x, 0.08, 0.95), lambda p: 0.022, ir, STEEL, smooth=6); m.shell(limb(m, 'upperleg.' + x, 0.28, 0.88), 0.024, ir, STEEL, smooth=7); m.shell(limb(m, 'lowerleg.' + x, 0.1, 0.96), 0.024, ir, STEEL, smooth=6)
        shoe(m, x, dk, STEEL, (50, 52, 60), 1.06); m.fist(x, dk, STEEL, 1.08)
        kn = H['lowerleg.' + x]; K.ball(0.062, kn + [0, 0.01, 0.035], ir, STEEL, BI['lowerleg.' + x], sc=(1, 1.1, 0.75), n=14); el = H['lowerarm.' + x]; K.ball(0.05, el + [0, 0, -0.012], ir, STEEL, BI['lowerarm.' + x], n=12)
    m.skirt(H['spine'][1] - 0.0, H['lowerleg.l'][1] + 0.16, 0.27, worn(T1), WOOL, 1, folds=8, amp=0.016, pad=0.034, ragged=0.03); belt(m, H['spine'][1] - 0.01, (66, 44, 30), h=0.06, pad=0.045, buckle=(190, 146, 70))
    m.head([(0.06, -0.20), (0.10, -0.185), (0.108, -0.12), (0.112, 0.0), (0.108, 0.07), (0.085, 0.12), (0.045, 0.15), (0.0, 0.158)], ir, STEEL, 34, z=1.2)      # Topfhelm
    c = m.b.hc; f = 0.134
    for s in (-1, 1): K.box((0.07, 0.014, 0.02), c + [s * 0.045, 0.012, f - 0.012], am, GLOW(1.8), 3, rad=0.004)
    K.box((0.018, 0.30, 0.02), c + [0, -0.03, f - 0.002], (176, 134, 62), BRASS, 3, rad=0.006); K.box((0.19, 0.02, 0.016), c + [0, 0.032, f - 0.008], (176, 134, 62), BRASS, 3, rad=0.006); plume(m, c + [0, 0.14, -0.02], (0, 0.75, -0.8), 14 if lod == 0 else 7, 0.30, T1)
    m.head([(0.145, -0.235), (0.15, -0.2), (0.118, -0.17), (0.1, -0.175)], dk, STEEL, 28, z=1.05)
    m.cape(worn(T1), WOOL, 1, w1=0.33, ragged=0.10); sword(m, 0.86, w=0.031)
    b = BI['slot.l']   # Turmschild (Ebene x-y im Handraum, Blick nach -z)
    def sh(u, v, k): w = 0.31 * (1 - 0.10 * v * v); x = (u - 0.5) * 2; y = -0.52 + 1.14 * v; return (y, x * w, -0.075 + 0.11 * x * x + (0.02 if k else 0.0))
    n, q = K.n(16), K.n(18); P = [sh(i / n, j / q, k) for k in (0, 1) for j in range(q + 1) for i in range(n + 1)]; o = (n + 1) * (q + 1); Q = [[j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i] for j in range(q) for i in range(n)]; K.add(P, Q + [[a + o for a in z[::-1]] for z in Q], worn((112, 126, 154), 22, 0.35, y=1), IRON, b, keep=True)
    for i in range(2): K.tube([sh(i, v, 0) for v in np.linspace(0, 1, 9)], lambda v: 0.017, (150, 156, 168), STEEL, b, n=7)
    for v in (0, 0.5, 1): K.tube([np.array(sh(u, v, 0)) - [0, 0, 0.004] for u in np.linspace(0, 1, 11)], lambda t: 0.018 if v != 0.5 else 0.03, (150, 156, 168) if v != 0.5 else (176, 134, 62), STEEL if v != 0.5 else BRASS, b, n=7)
    K.ball(0.085, (0.05, 0, -0.09), (150, 156, 168), STEEL, b, sc=(1, 1, 0.5), n=18); K.ball(0.058, (0.05, 0, -0.115), am, GLOW(2.4), b, sc=(1, 1, 0.55), n=16)
    for x in (-0.24, 0.24):
        for v in (0.1, 0.3, 0.7, 0.9): K.ball(0.014, np.array(sh(0.5 + x / 0.6, v, 0)) - [0, 0, 0.005], (150, 156, 168), STEEL, b, n=6)
    m.gone |= m.m('head'); m.out = m.done(); return m

# ---- Obsidianschützin: schwarzer Umhang, Schulter und Bogenspitzen aus Vulkanglas ----
def archers(lod, tris):
    m = Man(lod, tris, sex='female', muscle=0.62, weight=0.42, skin='young_caucasian_female'); H = m.b.H; K = m.K; le = worn((44, 38, 40), 30, 0.3); ob = (26, 24, 36)
    trousers(m, (48, 44, 50)); shirt(m, (74, 66, 66), off=0.011); boots(m, (40, 32, 30), top=0.8); gloves(m, (50, 36, 30), cuff=0.35)
    m.shell(torso(m, H['spine'][1] - 0.04, H['upperarm.l'][1] + 0.0) & (abs(m.b.P[:13380, 0]) < 0.15), 0.022, le, LEATHER, smooth=5, rim=0.018); m.skirt(H['spine'][1] - 0.02, H['upperleg.l'][1] - 0.2, 0.22, worn(T1), LEATHER, 1, folds=6, amp=0.012, pad=0.024, ragged=0.05)
    belt(m, H['spine'][1] - 0.01, (70, 46, 32), h=0.045, buckle=(150, 120, 70)); K.tube([m.b.H['chest'] + np.array(p) for p in ((-0.15, 0.17, 0.10), (-0.05, 0.05, 0.155), (0.06, -0.07, 0.15), (0.15, -0.17, 0.09))], lambda v: 0.013, (86, 58, 40), LEATHER, 2, n=6)
    c = pauldron(m, 'l', worn((40, 38, 50)), OBS, r=0.085, n=2)
    for d, h, r in (((0.7, 1, 0.1), 0.17, 0.028), ((1, 0.55, -0.25), 0.15, 0.025), ((0.35, 1, -0.4), 0.13, 0.022), ((0.95, 0.35, 0.35), 0.11, 0.02)): crystal(m, c + [0.02, 0.02, 0], d, r, h, ob, OBS, BI['upperarm.l'])
    hood(m, worn(T1, y=1), off=0.024, deep=0.012); m.cape(worn(T1), WOOL, 1, w0=0.14, w1=0.27, y1=0.42, ragged=0.22); eyes(m, (110, 84, 190), brow=(44, 30, 40), lash=True, angry=0.7, size=1.1)
    hc = m.b.hc; m.shell(m.m('head') & (m.b.P[:13380, 1] < hc[1] - 0.05) & (m.b.P[:13380, 2] > hc[2] - 0.02), 0.012, worn((36, 32, 38), y=1), LINEN, smooth=5, share=0.4, rigid='head')
    bow(m, 0.74, (34, 28, 32), tip=ob); quiver(m, le); m.out = m.done(); return m

# ---- Dombrecher: Riese mit Kathedralhammer, zerbrochene Sakralplatten, Ketten ----
def stomper(lod, tris):
    m = Man(lod, tris, muscle=1.0, weight=0.78, age=0.15, skin='middleage_caucasian_male', wide=1.16, extra=(('torso/torso-vshape-incr', 0.7), ('torso/torso-muscle-pectoral-incr', 0.8), ('torso/torso-muscle-dorsi-incr', 0.8)), big=(('upperarm.l', 1.08), ('upperarm.r', 1.08))); H = m.b.H; K = m.K; st = worn((186, 176, 158), 24, 0.35, (90, 80, 70)); ir = worn((74, 72, 74), 26, 0.4)
    trousers(m, (52, 44, 40), LEATHER); boots(m, (58, 42, 32), top=0.6, off=0.022); gloves(m, (64, 44, 32), cuff=0.3, off=0.012)
    belt(m, H['spine'][1] - 0.02, (70, 46, 30), h=0.11, pad=0.02, buckle=(196, 150, 70)); m.skirt(H['spine'][1] - 0.05, H['lowerleg.l'][1] + 0.03, 0.26, worn(T1), WOOL, 1, folds=5, amp=0.014, pad=0.02, open_=(-0.09, 0.09), ragged=0.12); m.skirt(H['spine'][1] - 0.05, H['lowerleg.l'][1] + 0.05, 0.27, worn(T1), WOOL, 1, folds=5, amp=0.014, pad=0.02, open_=(0.40, 0.60), ragged=0.12)
    m.skirt(H['spine'][1] - 0.05, H['upperleg.l'][1] - 0.18, 0.29, worn((92, 66, 44)), FUR, 0, folds=17, amp=0.016, pad=0.026, ragged=0.09)
    c = pauldron(m, 'l', st, ROCK, r=0.155, n=3, trim=(190, 146, 66), up=0.02); K.ball(0.05, c + [0.10, 0.07, 0.06], (196, 150, 66), GOLD, BI['upperarm.l'], sc=(1, 1, 1), n=12)
    for i, d in enumerate(((0.5, 1, 0.1), (0.95, 0.7, 0), (0.2, 1, -0.4))): K.cone(0.026, 0.15, c + np.array(d) * 0.10, d, (190, 180, 160), ROCK, BI['upperarm.l'], n=7)
    m.shell(limb(m, 'lowerarm.r', 0.1, 0.8), 0.024, ir, IRON, smooth=6)
    for k, (dx, y0) in enumerate(((0.0, 0.0), (0.03, -0.05))):   # Kette quer über die Brust
        R = m.b.ring(H['chest'][1] + 0.02, pad=0.02)
        for i in range(K.n(22)):
            t = i / 21; a = -1.15 + 2.3 * t; y = H['chest'][1] + 0.16 - 0.30 * t + y0; r = m.b.ring(y, pad=0.022)(a) if lod == 0 and i % 2 == 0 or 'r' not in dir() else r; K.ball(0.02, (math.sin(a) * r, y, math.cos(a) * r), (92, 92, 98), IRON, 2, sc=(1.3, 0.75, 0.6), n=7)
    m.face((110, 70, 30), (98, 50, 26), angry=1.0, size=0.95); m.beard(0.19, (84, 46, 28)); hc = m.b.hc
    m.shell(m.m('head') & (abs(m.b.P[:13380, 0]) < 0.026) & (m.b.P[:13380, 1] > hc[1] + 0.03) , 0.035, (98, 50, 26), HAIR, smooth=2, hide=False, share=0.5, rigid='head', noise=0.006)
    b = BI['slot.r']; K.tube([(0, y, 0) for y in np.linspace(-0.55, 0.92, 12)], lambda v: 0.026 + 0.003 * math.sin(v * 30), (74, 48, 32), WOOD, b, n=10)   # Hammer aus einem Kirchturmstück
    blob(m, (0, 0.98, 0), 0.30, st, ROCK, b, seed=5, sc=(1.25, 0.72, 0.78), sharp=0.93, n=18)
    for x in (-0.19, 0.19): K.box((0.05, 0.40, 0.42), (x, 0.98, 0), ir, IRON, b, rad=0.012)
    K.box((0.12, 0.10, 0.46), (0, 0.98, 0), (186, 142, 64), BRASS, b, rad=0.015); K.cone(0.05, 0.17, (0, 1.16, 0), (0, 1, 0), (186, 142, 64), BRASS, b, n=8)
    for z in (-1, 1): K.ball(0.055, (0, 0.98, z * 0.225), (255, 190, 90), GLOW(1.2), b, sc=(1, 1, 0.4), n=12)
    m.out = m.done(rmskin=(0.46, 0, 0.35, 0)); return m

# ---- Himmelslanzer: Federmantel, Flügelhelm, Harpunenbüchse ----
def harpoon(lod, tris):
    m = Man(lod, tris, muscle=0.75, weight=0.45, skin='young_caucasian_male'); H = m.b.H; K = m.K; iv = worn((214, 208, 194), 26, 0.22); sb = worn((112, 134, 158), 30, 0.28); cy = (90, 235, 255)
    trousers(m, (82, 84, 92)); shirt(m, (122, 120, 122), off=0.012); boots(m, (92, 74, 56), top=0.85); gloves(m, (92, 72, 52), cuff=0.3); m.shell(torso(m, H['spine'][1] - 0.02, H['upperarm.l'][1] + 0.03) & (abs(m.b.P[:13380, 0]) < 0.165), 0.030, sb, STEEL, smooth=12, rim=0.022)
    m.skirt(H['spine'][1] - 0.02, H['lowerleg.l'][1] + 0.05, 0.25, worn(T1), WOOL, 1, folds=7, amp=0.014, pad=0.028, open_=(0.10, 0.90), ragged=0.05); belt(m, H['spine'][1] - 0.01, (96, 70, 46), buckle=(196, 170, 110)); K.ball(0.035, (0, H['chest'][1] + 0.07, m.b.ring(H['chest'][1] + 0.07, pad=0.02)(0)), cy, GLOW(1.8), 2, sc=(1, 1, 0.5), n=12)
    r = np.random.default_rng(7)   # Federmantel in drei Reihen
    for row, (rad, y, L, n) in enumerate(((0.20, 0.03, 0.30, 26), (0.17, 0.06, 0.24, 22), (0.13, 0.09, 0.18, 18))):
        for i in range(K.n(n)):
            a = 0.55 + (2 * PI - 1.1) * i / (K.n(n) - 1); ca, sa = math.cos(a), math.sin(a); p0 = np.array([sa * rad * 1.15, H['upperarm.l'][1] + y, ca * rad * 0.8 - 0.01]); d = np.array([sa * 0.35, -1, ca * 0.35]); w = np.array([ca, 0, -sa]); LL = L * (0.85 + 0.3 * r.random()); P = []; 
            for t, q in ((0, 0.014), (0.35, 0.034), (0.75, 0.032), (1, 0.004)): c = p0 + d * LL * t + np.array([sa, 0, ca]) * 0.03 * math.sin(t * PI); P += [c - w * q, c + np.array([sa, 0, ca]) * 0.008, c + w * q]
            tm = row == 0; K.add(P, [[3 * k + j, 3 * k + j + 1, 3 * k + j + 4, 3 * k + j + 3] for k in range(3) for j in range(2)] , cl((232, 226, 212) if not tm else T1, 0.8 + 0.25 * r.random()), LINEN, 2, int(tm), keep=True); q = K.c[-1]; K.c.append({**q, 'P': q['P'] - np.array([sa, 0, ca]) * 0.004, 'L': q['L'][:, ::-1], 'N': -q['N'][:, ::-1]})
    m.head([(0.112, 0.045), (0.116, 0.06), (0.108, 0.085), (0.088, 0.122), (0.045, 0.145), (0.0, 0.15)], sb, STEEL, 30, z=1.17, dz=-0.008); m.head([(0.114, 0.038), (0.125, 0.044), (0.125, 0.070), (0.114, 0.076)], (190, 158, 86), BRASS, 30, z=1.17, dz=-0.008); hc = m.b.hc
    for s in (-1, 1):   # Flügel
        for i in range(5): K.cone(0.022, 0.26 - 0.035 * i, hc + [s * 0.112, 0.075 - 0.018 * i, 0.02 - 0.02 * i], (s * 0.28, 0.95 - 0.12 * i, -0.75 - 0.12 * i), iv, LINEN, 3, n=6, curve=0.02 * s)
        m.shell(m.m('head') & (m.b.P[:13380, 0] * s > 0.062) & (m.b.P[:13380, 2] < hc[2] + 0.04) & (m.b.P[:13380, 1] < hc[1]) & (m.b.P[:13380, 1] > hc[1] - 0.1), 0.014, sb, STEEL, smooth=4, share=0.3, rigid='head')
    K.ball(0.02, hc + [0, 0.062, 0.140], cy, GLOW(1.6), 3, sc=(1, 1, 0.6), n=12); m.proxy('hair_short02', col=(120, 86, 48), rm=HAIR, cut=lambda p: p[1] > hc[1] + 0.0); eyes(m, (60, 150, 190), brow=(120, 80, 40), angry=0.5)
    b = BI['slot.r']; K.box((0.06, 0.09, 0.42), (0, 0.03, 0.02), (92, 62, 40), WOOD, b, rad=0.02); K.box((0.05, 0.13, 0.16), (0, -0.0, -0.24), (92, 62, 40), WOOD, b, rad=0.02)    # Harpunenbüchse
    Mz = np.eye(4); Mz[:3, :3] = axr(np.array([1., 0, 0]), PI / 2); Mz[:3, 3] = (0, 0.085, 0.1); K.lathe([(0.0, -0.22), (0.05, -0.22), (0.052, 0.1), (0.04, 0.12), (0.04, 0.42), (0.055, 0.44), (0.055, 0.5), (0.03, 0.5), (0.03, 0.3), (0, 0.3)], 18, sb, STEEL, b, m=Mz)
    for z in (-0.02, 0.14, 0.3): K.lathe([(0.04, z - 0.015), (0.06, z - 0.012), (0.06, z + 0.012), (0.04, z + 0.015)], 18, (190, 158, 86), BRASS, b, m=Mz)
    K.tube([(0, 0.085, z) for z in (0.3, 0.6, 0.85)], lambda v: 0.012, (170, 176, 188), STEEL, b, n=7); K.cone(0.035, 0.16, (0, 0.085, 0.84), (0, 0, 1), (210, 216, 226), STEEL, b, n=4)
    for s in (-1, 1): K.cone(0.014, 0.12, (0, 0.085, 0.9), (s, 0, -0.9), (210, 216, 226), STEEL, b, n=5); K.ball(0.028, (s * 0.05, 0.085, 0.02), cy, GLOW(2.2), b, n=10)
    m.out = m.done(); return m

# ---- Sturmheroldin: hohe Haube, langes Gewand, Stab mit schwebenden Ringen ----
def witch(lod, tris):
    m = Man(lod, tris, sex='female', muscle=0.45, weight=0.45, age=0.25, skin='middleage_caucasian_female'); H = m.b.H; K = m.K; cr = worn((198, 188, 168), 22, 0.18); cy = (90, 235, 255); go = (206, 160, 76); hc = m.b.hc
    trousers(m, T1, WOOL, 0.004, 1); shirt(m, (70, 74, 96), off=0.014); m.skirt(H['spine'][1], 0.02, 0.33, worn(T1), WOOL, 1, folds=11, amp=0.022, pad=0.022, z1=0.30, nv=18, legs=0.8); m.skirt(H['spine'][1] + 0.01, 0.10, 0.20, cr, LINEN, 0, folds=3, amp=0.006, pad=0.036, open_=(-0.075, 0.075), z1=0.335, legs=0.8)
    m.shell(torso(m, H['spine'][1] - 0.02, H['upperarm.l'][1] + 0.02) & (abs(m.b.P[:13380, 0]) < 0.14), 0.02, worn((84, 88, 116), 24), LINEN, smooth=6); belt(m, H['spine'][1], go, BRASS, h=0.05, pad=0.034); boots(m, (60, 48, 44))
    for x in 'lr':   # weite Ärmel
        a, b = H['lowerarm.' + x], H['hand.' + x]; d = (b - a) / np.linalg.norm(b - a); e = np.cross(d, [0, 0, 1.]); e /= np.linalg.norm(e); f = np.cross(d, e); n = K.n(24); P = []; q = K.n(7)
        for j in range(q + 1):
            v = j / q; c = a + d * v * 0.22; r = 0.05 + 0.055 * v ** 1.5; P += [c + e * math.cos(i / n * 2 * PI) * r + f * math.sin(i / n * 2 * PI) * r + np.array([0, -0.09 * v * v * max(0, -(e[1] * math.cos(i / n * 2 * PI) + f[1] * math.sin(i / n * 2 * PI))), 0]) for i in range(n + 1)]
        m.two(P, [[j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i] for j in range(q) for i in range(n)], worn(T1, y=1), WOOL, BI['lowerarm.' + x], 1)
    m.cape(worn(cl(T1, 0.8)), WOOL, 1, w0=0.16, w1=0.40, y1=0.05, folds=7); eyes(m, glow=cy, brow=(170, 172, 186), lash=True, angry=0.7, size=1.1); m.proxy('hair_bob02', col=(206, 210, 224), rm=HAIR, cut=lambda p: p[1] > hc[1] + 0.12 or (p[2] > hc[2] + 0.035 and p[1] < hc[1] + 0.055 and abs(p[0]) < 0.078))
    c0 = H['chest'] + [0, 0.17, 0]; M = np.eye(4); M[:3, 3] = c0; K.lathe([(0.10, 0.045), (0.16, 0.0), (0.195, -0.03), (0.19, -0.045), (0.15, -0.02)], 32, go, GOLD, 2, m=M, mod=lambda u, t: 1 + 0.05 * math.sin(u * 2 * PI * 14))
    # Haube: Stirnreif, Strahlenkranz, Sturmkristall
    m.head([(0.112, 0.035), (0.121, 0.04), (0.121, 0.075), (0.112, 0.08)], go, GOLD, 32, z=1.17)
    for i in range(9):
        a = (i - 4) / 4 * 1.75 + PI; L = 0.20 + 0.13 * math.cos((i - 4) / 4 * 1.4); d = np.array([math.sin(a) * 0.9, 1.0 + 0.25 * math.cos((i - 4) * 0.4), math.cos(a) * 0.35]); K.cone(0.017, L, hc + [math.sin(a) * 0.112, 0.06, math.cos(a) * 0.125], d, go, GOLD, 3, n=6); 
    crystal(m, hc + [0, 0.05, 0.135], (0, 1, 0.12), 0.02, 0.075, cy, GLOW(2.4), 3)
    b = BI['slot.r']; K.tube([(0.004 * math.sin(y * 9), y, 0.004 * math.cos(y * 7)) for y in np.linspace(-0.85, 0.95, 20)], lambda v: 0.014 + 0.002 * math.sin(v * 50), (96, 82, 76), WOOD, b, n=8); K.lathe([(0.0, 0.90), (0.03, 0.91), (0.036, 0.96), (0.02, 0.99), (0, 0.99)], 14, go, GOLD, b); K.ball(0.052, (0, 1.10, 0), cy, GLOW(3.2), b, n=16)
    for i, (r, ax, t) in enumerate(((0.115, (1, 0, 0), 1.2), (0.145, (0.4, 0, 1), 0.7), (0.17, (1, 0, 0.6), 1.9))): R = axr(np.array(ax, float), t); n = K.n(30); K.tube([R @ np.array([math.cos(a) * r, 0, math.sin(a) * r]) + [0, 1.10, 0] for a in np.linspace(0, 2 * PI, n)], lambda v: 0.0075, go, GOLD, b, n=6)
    for i in range(3): a = i / 3 * 2 * PI; K.tube([(math.cos(a) * 0.02, 0.97, math.sin(a) * 0.02), (math.cos(a) * 0.075, 1.02, math.sin(a) * 0.075), (math.cos(a) * 0.085, 1.10, math.sin(a) * 0.085)], lambda v: 0.007 * (1.1 - v), go, GOLD, b, n=5)
    m.out = m.done(); return m

# ---- Knochen: vollständiges Skelett auf menschlichem Körperbau ----
def skeleton(m, col=(214, 200, 168), glow=(110, 235, 255), dark=(26, 20, 18)):
    K = m.K; H = m.b.H; J = m.b.J; bo = worn(col, 34, 0.35, (92, 74, 52), y=1); hc = m.b.hc
    def bone(a, b, r, k, n=8): a, b = np.array(a), np.array(b); K.tube([a + (b - a) * t for t in np.linspace(0, 1, 9)], lambda v: r * (1.75 - 0.95 * min(1, math.sin(v * PI) * 2.3)), bo, BONE, k, n=n)
    for s, x in ((1, 'l'), (-1, 'r')):
        bone(H['upperarm.' + x], H['lowerarm.' + x], 0.021, BI['upperarm.' + x]); a, b = H['lowerarm.' + x], H['hand.' + x]; o = np.array([0.014 * s, 0, 0.012])
        for q in (o, -o): bone(a + q * 0.8, b + q, 0.0125, BI['lowerarm.' + x], 6)
        bone(H['upperleg.' + x], H['lowerleg.' + x], 0.027, BI['upperleg.' + x]); a, b = H['lowerleg.' + x], H['foot.' + x]; bone(a + [0, 0, 0.006], b, 0.021, BI['lowerleg.' + x]); bone(a + [s * 0.022, -0.02, -0.01], b + [s * 0.02, 0, -0.005], 0.010, BI['lowerleg.' + x], 5); K.ball(0.026, a + [0, 0.012, 0.035], bo, BONE, BI['lowerleg.' + x], sc=(1, 1.1, 0.6), n=9)
        bone([s * 0.02, H['upperarm.l'][1] + 0.01, 0.075], H['upperarm.' + x] + [0, 0.012, 0.01], 0.011, 2, 6); K.ball(0.055, H['upperarm.' + x] + [-s * 0.055, -0.06, -0.065], bo, BONE, 2, sc=(0.85, 1.25, 0.25), n=10)
        K.ball(0.062, H['hips'] + [s * 0.052, 0.035, 0.0], bo, BONE, 0, sc=(0.95, 0.95, 0.30), n=12); K.tube([H['hips'] + np.array([s * 0.09, -0.03, 0.0]), H['hips'] + np.array([s * 0.05, -0.075, 0.03]), H['hips'] + np.array([0, -0.06, 0.05])], lambda v: 0.015, bo, BONE, 0, n=6)
    y0, y1 = H['hips'][1], H['head'][1] + 0.05; sp = lambda y: -0.045 - 0.03 * math.sin((y - y0) / (y1 - y0) * PI) + 0.03 * ((y - y0) / (y1 - y0)) ** 3
    for i in range(K.n(17, 9)): y = y0 + (y1 - y0) * i / (K.n(17, 9) - 1); k = 0 if y < H['spine'][1] else 1 if y < H['chest'][1] else 2 if y < H['head'][1] else 3; K.ball(0.021, (0, y, sp(y)), bo, BONE, k, sc=(1.1, 0.72, 1), n=8); K.cone(0.009, 0.035, (0, y, sp(y) - 0.012), (0, -0.4, -1), bo, BONE, k, n=5, k=3)
    top = H['upperarm.l'][1] + 0.0; ribs = 9 if m.lod == 0 else 6
    for i in range(ribs):
        t = i / (ribs - 1); y = top - 0.265 * t; w = 0.075 + 0.062 * math.sin(min(1, t * 1.25 + 0.18) * PI * 0.62); dp = 0.085 + 0.02 * math.sin(t * PI); end = 2.75 if t < 0.72 else 2.75 - (t - 0.72) * 4
        for s in (-1, 1): K.tube([(s * math.sin(a) * w, y - 0.052 * math.sin(a * 0.55) + (0.03 * max(0, a - 2) if t > 0.4 else 0), -math.cos(a) * dp - 0.0 + sp(y) * (1 - a / PI) * 0.5) for a in np.linspace(0.12, end, 11)], lambda v: 0.0095, bo, BONE, 2, n=5)
    K.box((0.03, 0.17, 0.014), (0, top - 0.105, 0.088), bo, BONE, 2, rad=0.006)
    # Schädel: aus dem echten Kopf geformt
    P = m.b.P[:13380]; hm = m.m('head') & (P[:, 1] > H['head'][1] + 0.055); eL, eR = J['eye.L____head'], J['eye.R____head']; nose = np.array([0, eL[1] - 0.045, 0])
    def shape(p):
        q = p.copy(); 
        for e in (eL, eR): d = np.hypot(p[0] - e[0], p[1] - e[1]); q[2] -= 0.030 * math.exp(-(d / 0.028) ** 4) * (p[2] > hc[2])
        d = np.hypot(p[0] * 1.5, p[1] - nose[1]); q[2] -= 0.030 * math.exp(-(d / 0.020) ** 2) * (p[2] > hc[2]); ch = math.exp(-((abs(p[0]) - 0.055) / 0.018) ** 2 - ((p[1] - eL[1] + 0.065) / 0.026) ** 2); q[0] -= np.sign(p[0]) * 0.018 * ch; q[2] -= 0.012 * ch; q[0] *= 1 - 0.06 * (abs(p[0]) > 0.07); return q
    def sk(p):
        k = 0
        for e in (eL, eR): k = max(k, math.exp(-(np.hypot(p[0] - e[0], p[1] - e[1]) / 0.029) ** 6))
        k = max(k, math.exp(-(np.hypot(p[0] * 1.6, p[1] - nose[1] - 0.004) / 0.019) ** 6)); mo = J['oris05____head'][1] + 0.008; te = abs(p[1] - mo) < 0.017 and abs(p[0]) < 0.034; k = max(k, 0.85 * (abs(math.sin(p[0] * 330)) < 0.35 or abs(p[1] - mo) < 0.0028) if te else 0) if p[2] > hc[2] else 0; return bo(p) * (1 - k) + np.array(dark) * k
    m.shell(hm, 0.0, sk, BONE, smooth=1, rim=0.01, warp=shape, share=2.2, hide=False)
    for e in (eL, eR): K.ball(0.017, e + [0, 0, -0.006], glow, GLOW(3), 3, n=10)
    return bo
def imps(lod, tris):
    m = Man(lod, tris, muscle=0.6, weight=0.4); H = m.b.H; K = m.K; skeleton(m); ru = worn((104, 82, 70), 30, 0.45); r = 0
    P = m.b.P[:13380]; m.gone[:] = True   # nur Hände und Füße aus Haut, knochig
    for x in 'lr': m.fist(x, worn((206, 190, 158)), BONE, 0.85); m.shell(m.m('foot.' + x), -0.006, worn((206, 190, 158), 60, 0.4, y=1), BONE, smooth=0, rim=0, hide=False)
    m.skirt(H['hips'][1] + 0.07, H['lowerleg.l'][1] + 0.09, 0.19, worn(T1), WOOL, 1, folds=6, amp=0.02, pad=-0.03, ragged=0.22); belt(m, H['hips'][1] + 0.07, (72, 50, 36), h=0.045, pad=-0.02, buckle=(140, 104, 62)); pauldron(m, 'l', ru, IRON, r=0.10, n=3); pauldron(m, 'r', worn(T1), LEATHER, r=0.08, n=1, team=1)
    m.head([(0.100, 0.030), (0.110, 0.034), (0.106, 0.065), (0.086, 0.115), (0.046, 0.142), (0.012, 0.150), (0.0, 0.19)], ru, IRON, 26, z=1.17, dz=-0.012, mod=lambda u, t: 1 - 0.12 * (0.60 < u < 0.68 and t < 0.6)); K.box((0.02, 0.03, 0.02), m.b.hc + [0, 0.045, 0.118], ru, IRON, 3, rad=0.005)
    sword(m, 0.62, (150, 128, 108), (60, 44, 34), (120, 90, 60), w=0.034); m.out = m.done(noskin=True); return m

# ---- Wurzelkoloss: Borke, Moos, Basalt, Wurzelfaust, Geweih ----
def golem(lod, tris):
    m = Man(lod, tris, muscle=1.0, weight=0.9, skin='middleage_caucasian_male', wide=1.34, big=(('upperarm.l', 1.3), ('upperarm.r', 1.3), ('lowerarm.l', 1.4), ('lowerarm.r', 1.55), ('hand.l', 1.55), ('hand.r', 1.75), ('foot.l', 1.35), ('foot.r', 1.35), ('head', 0.9)), extra=(('torso/torso-vshape-incr', 1.0), ('torso/torso-muscle-dorsi-incr', 1.0))); H = m.b.H; K = m.K; hc = m.b.hc; am = (255, 170, 50)
    def bark(p): n = math.sin(p[0] * 47 + math.sin(p[1] * 13) * 2.4) + 0.5 * math.sin(p[0] * 110 + p[2] * 60 + math.sin(p[1] * 30)); mo = max(0, math.sin(p[0] * 9 + 1) * math.sin(p[2] * 11 + p[1] * 7)) * (0.35 + 0.65 * ease((p[1] - 0.7) / 0.9)); return np.array((112, 82, 56)) * (0.94 + 0.09 * n) * (1 - mo) + np.array((66, 80, 38)) * mo
    ro = worn((126, 122, 118), 22, 0.35, (70, 60, 48))
    m.shell(np.ones(13380, bool), lambda p: 0.014 + 0.007 * math.sin(p[0] * 34 + math.sin(p[1] * 13) * 2.4), bark, BARK, smooth=12, rim=0, noise=0, share=1.0)
    for s, x in ((1, 'l'), (-1, 'r')):
        c = H['upperarm.' + x]; blob(m, c + [s * 0.05, 0.075, -0.01], 0.20, ro, ROCK, BI['upperarm.' + x], seed=3 + s, sc=(1.1, 0.8, 1.0), n=16); blob(m, c + [s * 0.13, -0.03, 0.03], 0.12, ro, ROCK, BI['upperarm.' + x], seed=7 + s); K.ball(0.16, c + [s * 0.03, 0.14, -0.02], (70, 84, 40), FUR, BI['upperarm.' + x], sc=(1, 0.42, 0.9), n=14); blob(m, H['lowerleg.' + x] + [0, 0.02, 0.05], 0.09, ro, ROCK, BI['lowerleg.' + x], seed=9 + s)
        for i in range(K.n(5)):   # Wurzeln um Unterarme und Beine
            for a, b, k, r in ((H['lowerarm.' + x], H['hand.' + x], 'lowerarm.' + x, 0.082), (H['lowerleg.' + x], H['foot.' + x], 'lowerleg.' + x, 0.088)):
                d = (b - a) / np.linalg.norm(b - a); e = np.cross(d, [0, 0.3, 1.]); e /= np.linalg.norm(e); f = np.cross(d, e); L = np.linalg.norm(b - a) * 1.12; K.tube([a + d * L * v + (e * math.cos(i * 1.26 + v * 2.6) + f * math.sin(i * 1.26 + v * 2.6)) * r * (1.12 - 0.12 * v) for v in np.linspace(0, 1, 11)], lambda v: 0.020 * (1.15 - 0.6 * v), bark, BARK, BI[k], n=6)
        for i, (d, L) in enumerate((((s * 0.55, 1, -0.1), 0.34), ((s * 1.0, 0.75, -0.25), 0.26), ((s * 0.3, 1, -0.6), 0.22))):   # Geweih
            d = np.array(d, float); d /= np.linalg.norm(d); p0 = hc + [s * 0.075, 0.075, -0.01]; pts = [p0 + d * L * v + np.array([-s * 0.10 * v * v, 0.03 * v, 0]) for v in np.linspace(0, 1, 8)]; K.tube(pts, lambda v: 0.019 * (1.1 - v), (138, 106, 74), BARK, 3, n=6)
            if i == 0:
                for q, (dx, dz) in ((3, (s * 0.7, 0.35)), (5, (-s * 0.5, 0.4))): K.cone(0.011, 0.12, pts[q], (dx, 0.9, dz), (138, 106, 74), BARK, 3, n=5)
    for i in range(5): blob(m, (0.0 + (i - 2) * 0.075, H['chest'][1] + 0.14 - 0.02 * abs(i - 2), -m.b.ring(H['chest'][1] + 0.12)(PI) + 0.0), 0.095, ro, ROCK, 2, seed=20 + i, n=9)
    for i in range(K.n(7)): a = -1.0 + i * 0.33; y = H['chest'][1] + 0.02; r = m.b.ring(y, pad=0.01)(a); K.cone(0.016, 0.16, (math.sin(a) * r, y - 0.05, math.cos(a) * r), (math.sin(a) * 0.4, -1, 0.2), bark, BARK, 1, n=5, curve=0.03)
    K.ball(0.075, (0, H['chest'][1] + 0.04, m.b.ring(H['chest'][1] + 0.04)(0) - 0.012), am, GLOW(2.6), 2, sc=(0.8, 1.15, 0.5), n=14)
    for x in 'LR': K.ball(0.027, m.b.J[f'eye.{x}____head'] * 1 + [0, 0, 0.012], am, GLOW(3), 3, n=12)
    m.beard(0.24, (74, 88, 44)); m.skirt(H['hips'][1] + 0.05, H['lowerleg.l'][1] + 0.06, 0.29, worn(T1), WOOL, 1, folds=8, amp=0.02, pad=0.035, ragged=0.2); belt(m, H['hips'][1] + 0.06, (104, 74, 48), BARK, h=0.07, pad=0.05)
    m.out = m.done(noskin=True); return m

# ---- Grubeningenieur: übergroßer Maschinenarm, Schutzbrille, Kesselrucksack ----
def mole(lod, tris):
    m = Man(lod, tris, muscle=0.9, weight=0.72, age=0.3, skin='middleage_caucasian_male', wide=1.16, big=(('head', 1.08),)); H = m.b.H; K = m.K; hc = m.b.hc; br = worn((190, 140, 70), 26, 0.3); st = worn((132, 136, 146), 30, 0.35); ye = (255, 196, 90)
    trousers(m, (66, 58, 52)); shirt(m, (92, 98, 104), off=0.013, sleeve=0.6); boots(m, (64, 46, 34), top=0.6, off=0.02); gloves(m, (78, 54, 36), cuff=0.45, off=0.012)
    m.shell(torso(m, H['spine'][1] - 0.06, H['chest'][1] + 0.13) & (m.b.P[:13380, 2] > -0.02), 0.026, worn(T1), LEATHER, 1, smooth=8, rim=0.02); m.skirt(H['spine'][1] - 0.05, H['lowerleg.l'][1] + 0.0, 0.25, worn(T1), LEATHER, 1, folds=3, amp=0.008, pad=0.03, open_=(-0.2, 0.2), ragged=0.03); belt(m, H['spine'][1] - 0.03, (70, 48, 32), h=0.06, pad=0.045, buckle=(200, 156, 76))
    for s in (-1, 1): K.tube([(s * 0.10, H['chest'][1] + 0.12, m.b.ring(H['chest'][1] + 0.12, pad=0.03)(0) * 0.92), (s * 0.115, H['upperarm.l'][1] + 0.075, 0.02), (s * 0.10, H['chest'][1] + 0.12, -m.b.ring(H['chest'][1] + 0.12, pad=0.03)(PI) * 0.95)], lambda v: 0.016, (74, 50, 34), LEATHER, 2, n=6)
    bk = -m.b.ring(H['chest'][1], pad=0.03)(PI); M = np.eye(4); M[:3, 3] = (0, H['chest'][1] + 0.02, bk - 0.09); K.lathe([(0, -0.20), (0.07, -0.19), (0.105, -0.13), (0.11, 0.1), (0.08, 0.17), (0, 0.2)], 24, br, BRASS, 2, m=M)   # Kessel
    for y in (-0.12, 0.0, 0.11): K.lathe([(0.105, y - 0.014), (0.118, y - 0.01), (0.118, y + 0.01), (0.105, y + 0.014)], 24, st, STEEL, 2, m=M)
    K.tube([(0.075, H['chest'][1] + 0.12, bk - 0.1), (0.095, H['chest'][1] + 0.32, bk - 0.12), (0.11, H['chest'][1] + 0.42, bk - 0.15)], lambda v: 0.022, st, IRON, 2, n=9); K.ball(0.034, (0, H['chest'][1] + 0.02, bk - 0.2), ye, GLOW(1.6), 2, sc=(1, 1, 0.5), n=12)
    a, b = H['lowerarm.r'], H['hand.r']; d = (b - a) / np.linalg.norm(b - a); M = np.eye(4); y = -d; x = np.cross(y, [0, 0, 1.]); x /= np.linalg.norm(x); M[:3, :3] = np.c_[x, y, np.cross(x, y)]; M[:3, 3] = a   # Maschinenarm
    K.lathe([(0.0, 0.05), (0.075, 0.04), (0.085, 0.0), (0.075, -0.05), (0.09, -0.07), (0.098, -0.2), (0.085, -0.23), (0.06, -0.24), (0, -0.24)], 22, st, STEEL, BI['lowerarm.r'], m=M)
    for yy in (-0.02, -0.21): K.lathe([(0.08, yy - 0.016), (0.102, yy - 0.012), (0.102, yy + 0.012), (0.08, yy + 0.016)], 22, br, BRASS, BI['lowerarm.r'], m=M)
    for i in range(3): an = i * 2.1; K.tube([M[:3, :3] @ np.array([math.cos(an) * q, t, math.sin(an) * q]) + M[:3, 3] for t, q in ((0.03, 0.085), (-0.07, 0.115), (-0.18, 0.11))], lambda v: 0.012, br, BRASS, BI['lowerarm.r'], n=6)
    pauldron(m, 'r', st, STEEL, r=0.125, n=3, trim=(190, 140, 70)); m.K.c = [c for c in m.K.c if c['W'][:, BI['hand.r']].min() < 0.99]; m.fist('r', st, STEEL, 1.15)
    m.head([(0.108, 0.02), (0.122, 0.024), (0.122, 0.038), (0.110, 0.045), (0.104, 0.085), (0.076, 0.13), (0.0, 0.15)], worn((112, 80, 52)), LEATHER, 28, z=1.16)
    for s in (-1, 1):
        G = np.eye(4); G[:3, :3] = axr(np.array([1., 0, 0]), PI / 2) ; G[:3, 3] = hc + [s * 0.042, 0.066, 0.118]; K.lathe([(0.0, 0.026), (0.028, 0.026), (0.030, 0.034), (0.038, 0.030), (0.038, -0.01), (0.03, -0.012)], 18, br, BRASS, 3, m=G); K.ball(0.028, hc + [s * 0.042, 0.066, 0.148], (70, 190, 170), (0.06, 0.1, 0, 0.6), 3, sc=(1, 1, 0.3), n=12)
    m.face((80, 130, 70), (128, 66, 34), angry=0.2); m.beard(0.24, (128, 66, 34))
    b = BI['slot.r']; K.tube([(0, y, 0) for y in np.linspace(-0.42, 0.72, 10)], lambda v: 0.02 + 0.002 * math.sin(v * 30), (92, 62, 40), WOOD, b, n=9); q = np.linspace(-1, 1, 21); K.tube(np.c_[q * 0.36, 0.70 - 0.15 * q ** 2, q * 0], lambda v: 0.006 + 0.034 * (1 - abs(v * 2 - 1) ** 1.6), st, STEEL, b, n=8); K.box((0.11, 0.10, 0.09), (0, 0.69, 0), br, BRASS, b, rad=0.015); K.ball(0.02, (0, 0.69, 0.05), ye, GLOW(2), b, n=8)
    m.out = m.done(); return m

# ---- König und Turmwache ----
def king(lod, tris):
    m = Man(lod, tris, muscle=0.8, weight=0.8, age=0.75, skin='old_caucasian_male', wide=1.12); H = m.b.H; K = m.K; go = (214, 158, 66); hc = m.b.hc; er = lambda p: np.array((236, 230, 218)) if math.sin(p[0] * 40 + math.sin(p[1] * 30) * 2) * math.sin(p[1] * 44 + p[2] * 38) < 0.72 else np.array((40, 34, 32)); vis = max(tris[0], 1)
    trousers(m, (60, 52, 56)); shirt(m, (108, 34, 40), off=0.014); boots(m, (64, 44, 34), top=0.7); gloves(m, (92, 62, 40), cuff=0.5); m.shell(torso(m, H['spine'][1] - 0.02, H['upperarm.l'][1] + 0.02) & (abs(m.b.P[:13380, 0]) < 0.17), 0.032, worn((168, 172, 184)), STEEL, smooth=12, rim=0.02)
    m.skirt(H['spine'][1], 0.12, 0.31, worn(T1), WOOL, 1, folds=9, amp=0.018, pad=0.034, open_=(0.09, 0.91)); belt(m, H['spine'][1], go, GOLD, h=0.06, pad=0.036); m.cape(worn(T1), WOOL, 1, w0=0.19, w1=0.44, y1=0.06, folds=6)
    y = H['upperarm.l'][1] + 0.07; K.grid(lambda u, v: (lambda A, B: (math.sin(A) * (0.155 + 0.075 * math.cos(B) + 0.04 * abs(math.sin(A))), y - 0.02 - 0.055 * math.cos(A) + 0.052 * math.sin(B) - 0.03 * abs(math.sin(A)), math.cos(A) * (0.125 + 0.055 * math.cos(B)) - 0.012))(u * 2 * PI, v * 2 * PI), K.n(48), K.n(14), er, FUR, 2)
    m.head([(0.100, 0.055), (0.110, 0.057), (0.110, 0.097), (0.102, 0.101)], go, GOLD, 36, z=1.16)
    for i in range(8): a = i / 8 * 2 * PI; p = hc + [math.sin(a) * 0.105, 0.09, math.cos(a) * 0.122]; K.cone(0.024, 0.10, p, (math.sin(a) * 0.22, 1, math.cos(a) * 0.22), go, GOLD, 3, n=6); K.ball(0.013, p + [math.sin(a) * 0.02, 0.10, math.cos(a) * 0.02], (220, 60, 60) if i % 2 else (90, 170, 240), (0.1, 0, 0, 0.5), 3, n=8)
    m.face((60, 130, 200), (226, 222, 214), angry=0.4); m.proxy('hair_short04', col=(222, 220, 214), rm=HAIR, cut=lambda p: p[1] > hc[1] + 0.07); m.beard(0.27, (206, 202, 196)); m.out = m.done(); return m
def guard(lod, tris):
    m = Man(lod, tris, sex='female', muscle=0.7, weight=0.45, skin='young_caucasian_female'); H = m.b.H; K = m.K; hc = m.b.hc; st = worn((172, 178, 192))
    trousers(m, (70, 66, 70)); shirt(m, (112, 116, 126), (0.45, 0.35, _M, 0), off=0.014); boots(m, (70, 50, 38), top=0.8); gloves(m, (84, 60, 42), cuff=0.4); m.shell(torso(m, H['spine'][1] - 0.03, H['upperarm.l'][1] + 0.03) & (abs(m.b.P[:13380, 0]) < 0.15), 0.024, worn(T1), LEATHER, 1, smooth=8, rim=0.02); m.skirt(H['spine'][1], H['lowerleg.l'][1] + 0.12, 0.23, worn(T1), WOOL, 1, folds=8, amp=0.014, pad=0.026); belt(m, H['spine'][1], (80, 54, 36), buckle=(196, 150, 70))
    for x in 'lr': pauldron(m, x, st, r=0.095, n=3, trim=(180, 136, 64))
    m.head([(0.112, 0.045), (0.119, 0.05), (0.112, 0.082), (0.09, 0.122), (0.045, 0.145), (0.012, 0.155), (0.0, 0.2)], st, STEEL, 30, z=1.17, dz=-0.01); m.face((60, 150, 200), (150, 96, 44), lash=True, size=1.1, angry=0.3); m.proxy('hair_bob01', col=(176, 122, 62), rm=HAIR, cut=lambda p: p[1] > hc[1] + 0.10 or (p[2] > hc[2] + 0.035 and p[1] < hc[1] + 0.055 and abs(p[0]) < 0.078))
    m.cape(worn(T1), WOOL, 1, w1=0.28, y1=0.45); bow(m, 0.72, (112, 74, 42)); quiver(m, (92, 62, 42)); m.out = m.done(); return m
MORE = (('witch', 1.8, (16000, 6500)), ('imps', 1.5, (9500, 4200)), ('golem', 2.6, (18000, 7000)), ('mole', 1.62, (16000, 6500)), ('king', 1.75, (18000, 6500)), ('guard', 1.62, (17000, 6000)))

# ---- Bewegungen: eigener Auftritt, mehrere Angriffe und passender Tod je Figur. Folge = (Bewegung, von, bis, Dauer) ----
CLIPS = dict(
    knight=dict(atk2=('Melee_Block_Attack', 0, None), atk3=('Melee_1H_Attack_Jump_Chop', 0.1, None), spawn=[('Jump_Idle', 0, 0.45, 0.45), ('Jump_Land', 0, 0.5, 0.35), ('Melee_Blocking', 0, 0.6, 0.5)]),
    archers=dict(atk=[('Ranged_Bow_Draw', 0.45, 1.3, 0.35), ('Ranged_Bow_Release', 0, 0.9, 0.6)], atk2=[('Ranged_Bow_Draw_Up', 0.45, 1.3, 0.35), ('Ranged_Bow_Release_Up', 0, 0.9, 0.6)], spawn=[('Crouching', 0, 0.5, 0.45), ('Ranged_Bow_Draw', 0, 1.3, 0.75)]),
    imps=dict(atk3=('Melee_1H_Attack_Jump_Chop', 0.1, None), win=('Skeletons_Taunt', 0, None), spawn=[('Skeletons_Spawn_Ground', 0.4, 3.3, 1.15)]),
    witch=dict(run=('Walking_A', 0, None), atk2=[('Ranged_Magic_Raise', 0.1, 1.0, 0.5), ('Ranged_Magic_Shoot', 0.25, 0.9, 0.5)], spawn=[('Ranged_Magic_Summon', 0.2, 1.7, 0.8), ('Ranged_Magic_Raise', 0.6, 1.4, 0.5)]),
    golem=dict(atk3=('Melee_Unarmed_Kick', 0.2, 1.4), spawn=[('Flexing', 0.1, 1.5, 1.2)]),
    stomper=dict(atk3=('Melee_1H_Slash', 0.2, 1.4), spawn=[('Melee_2H_Slam', 0.75, 1.95, 1.0), ('Melee_2H_Idle', 0, 0.3, 0.3)]),
    harpoon=dict(atk2=('Ranged_2H_Shooting', 0, None), spawn=[('Jump_Idle', 0, 0.55, 0.55), ('Jump_Land', 0, 0.6, 0.35), ('Ranged_2H_Aiming', 0, 0.4, 0.4)]),
    mole=dict(atk3=('Melee_2H_Attack_Spinning', 0, None), spawn=[('Jump_Full_Short', 0.1, 1.1, 0.75), ('Idle_B', 0, 0.4, 0.4)]),
    guard=dict(atk2=('Ranged_Bow_Release_Up', 0, None)), king=dict(atk2=('Throw', 0.1, 1.2)))

# ---- Comic-Proportionen je Figur, siehe toon.warp ----
TOON = dict(knight=dict(head=1.62, torso=(1.22, 0.9, 1.25)), archers=dict(head=1.72, thick=1.18, torso=(1.08, 0.88, 1.12)), stomper=dict(head=1.45, torso=(1.25, 0.95, 1.25), thick=1.35, leg=0.6), harpoon=dict(head=1.68), witch=dict(head=1.7, thick=1.15, torso=(1.06, 0.88, 1.1)), imps=dict(head=1.9, thick=1.45, torso=(1.1, 0.86, 1.15)), golem=dict(head=1.35, thick=1.15, hand=1.25, foot=1.2, torso=(1.18, 0.95, 1.18), leg=0.62), mole=dict(head=1.6, leg=0.58, torso=(1.2, 0.86, 1.25)), king=dict(head=1.68, leg=0.6, torso=(1.25, 0.88, 1.3)), guard=dict(head=1.75, thick=1.18, torso=(1.08, 0.88, 1.12)))
