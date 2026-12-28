# Die Besetzung: 15 eigene Tierhelden und Kreaturen, Form für Form modelliert (sculpt.py). y oben, z vorn, .l = +x.
import math
import numpy as np
from sculpt import *
import beasts, forms
from forms import mat as M4, rot, about, ease
W = (222, 222, 222)      # Teamfarbe: wird im Spiel eingefärbt
GOLD, STEEL, DARK = (255, 184, 36), (164, 184, 220), (60, 62, 82)
def start(lod, rig, tris, **k): f = Fig(lod, tris=tris, **k); f.b = rig; return f
def u3(v): v = V3(v); return v / np.linalg.norm(v)
def eye(p, c, r, d=(0.12, 0.0, 1), iris=(60, 140, 255), bone='head', lid=None, ang=0.30, cover=0.35, white=(255, 253, 246), pr=0.36, ir=0.66, mirror=True, low=False):
    """großes Comicauge: Iris, Pupille und Glanzlicht gemalt, Lid als eigene Form"""
    c = V3(c); d = u3(d); n = V3((1, 1.12, 0.92)) * r; p.add(E(c, n), white, 'eye', bone, 0.006, mirror=mirror); q = c + d * n
    for f, col in ((E(q, r * ir), tuple(np.array(iris) * 0.45)), (E(q, r * (ir - 0.09)), iris), (E(q - V3((0, r * 0.16, 0)), r * (ir - 0.24)), tuple(np.minimum(255, np.array(iris) * 1.25 + 45))), (E(q, r * pr), (18, 14, 26))): p.paint(f, col, 'eye', soft=0.002, mirror=mirror)
    h = c + u3(d + V3((-0.30, 0.42, 0))) * n; p.paint(E(h, r * 0.20), (255, 255, 255), 'eye', soft=0.002, mirror=mirror); p.paint(E(c + u3(d + V3((0.28, -0.38, 0))) * n, r * 0.10), (255, 255, 255), 'eye', soft=0.002, mirror=mirror)
    if lid is not None: nn = u3((math.sin(ang), -math.cos(ang), 0.0)); p.add(And(E(c, n * 1.14 + 0.002), Half(nn, float(nn @ c) - r * (1 - cover * 2)), 0.008), lid, 'skin', bone, 0.008, mirror=mirror)
    if low: p.add(And(E(c, n * 1.12), Half((0, 1, 0), float(c[1]) - r * 0.62), 0.006), lid, 'skin', bone, 0.008, mirror=mirror)
def fist(p, b, col, mat, r=0.085, pad=None):
    """runde Hand mit drei dicken Fingern und Daumen"""
    for x, S in (('l', 1), ('r', -1)):
        g = V3(b.grip[x]); h = V3(b.H['hand.' + x]); d = u3(g - h); o = 'hand.' + x; p.add(E(g + d * r * 0.05, (r * 0.92, r, r * 1.02)), col, mat, o, 0.03); fw = V3((0, 0, 1)); sd = u3(np.cross(d, fw))
        for i in (-1, 0, 1): a = g + d * r * (0.50 + i * 0.52) + fw * r * 0.62; p.add(C(a + sd * r * 0.62, a - sd * r * 0.55, r * 0.33), col if pad is None else pad, mat, o, 0.010)
        a = g - d * r * 0.45 + fw * r * 0.45; p.add(C(a - sd * r * 0.9 * S, a + fw * r * 0.62 - sd * r * 0.4 * S, r * 0.32), col if pad is None else pad, mat, o, 0.012)
def arms(p, b, col, mat, r=(0.10, 0.085, 0.075), k=0.05):
    for x in 'lr': H = b.H; p.add(C(H['upperarm.' + x], H['lowerarm.' + x], r[0], r[1]), col, mat, 'upperarm.' + x, k); p.add(C(H['lowerarm.' + x], H['hand.' + x], r[1], r[2]), col, mat, 'lowerarm.' + x, k)
def legs(p, b, col, mat, r=(0.12, 0.10, 0.085), k=0.05, foot=None, fr=(0.105, 0.085, 0.16), fm=None, toes=0, tc=None):
    for x in 'lr':
        H = b.H; p.add(C(H['upperleg.' + x], H['lowerleg.' + x], r[0], r[1]), col, mat, 'upperleg.' + x, k); p.add(C(H['lowerleg.' + x], H['foot.' + x], r[1], r[2]), col, mat, 'lowerleg.' + x, k); f = V3(H['foot.' + x]); q = V3((f[0], fr[1] * 0.92, f[2] + fr[2] * 0.42)); fc = foot or col; fm_ = fm or mat
        p.add(And(E(q, fr), Half((0, -1, 0), 0.0), 0.02), fc, fm_, 'foot.' + x, 0.03)
        for i in range(toes): a = (i - (toes - 1) / 2) * 0.5; p.add(E(q + V3((math.sin(a) * fr[0] * 0.95, -fr[1] * 0.35, math.cos(a) * fr[2] * 0.88)), (0.036, 0.034, 0.042)), tc or fc, 'horn' if tc else fm_, 'foot.' + x, 0.012)
def ring(p, c, R0, r, col, mat, bone, R=None, sc=(1, 1), k=0.004, team=0, mirror=False): p.add(Tor(c, R0, r, R, sc), col, mat, bone, k, team, mirror)
def cloth(f, H, y0, y1, r0, r1, col=W, team=1, z=0.0, folds=9, amp=0.022, gap=None, mat='cloth', trim=GOLD, bones=None, h=0.013):
    """Rock oder Mantel: Kegelschale mit Falten, unten von den Beinen bewegt"""
    p = f.part(h, 1.0); L = y0 - y1
    def d(q):
        t = np.clip((y0 - q[:, 1]) / L, 0, 1); a = np.arctan2(q[:, 0], q[:, 2] - z); R = r0 + (r1 - r0) * t ** 0.8 + amp * t * np.sin(a * folds) ; rr = np.hypot(q[:, 0], (q[:, 2] - z) * 1.06); e = np.maximum(np.abs(rr - R) * 0.85 - 0.014, np.abs(q[:, 1] - (y0 + y1) / 2) - L / 2 + 0.012 * np.sin(a * folds + 1) * t)
        if gap: e = np.maximum(e, (gap * t ** 0.3 - np.abs(a)) * rr)
        return e - 0.006
    def w(q):
        o = np.zeros((len(q), f.nb)); t = np.clip((y0 - q[:, 1]) / L, 0, 1) ** 1.2 * 0.62; s = np.clip(q[:, 0] / 0.16 * 0.5 + 0.5, 0, 1); o[:, 0] = 1 - t; o[:, BI['upperleg.l']] = t * s; o[:, BI['upperleg.r']] = t * (1 - s); return o
    p.add(d, col, mat, bones or w, 0, team)
    if trim: p.paint(lambda q: np.abs(q[:, 1] - y1 - 0.035) - 0.016, trim, 'steel', 0)
    return p
def belt(p, y, R0, r=0.034, col=(110, 62, 34), sc=(1, 0.95), bone='hips', buckle=GOLD, z=0.0):
    p.add(lambda q: np.maximum(np.abs(np.hypot(q[:, 0] / sc[0], (q[:, 2] - z) / sc[1]) - R0) - 0.018, np.abs(q[:, 1] - y) - r) - 0.008, col, 'leather', bone, 0.004)
    if buckle: c = (0, y, z + R0 * sc[1] + 0.022); p.add(B(c, (0.12, 0.10, 0.04), 0.018), buckle, 'gold', bone, 0.003); p.cut(B((0, y, z + R0 * sc[1] + 0.05), (0.06, 0.045, 0.05), 0.01), 0.004)
def pauldron(p, b, col=STEEL, mat='steel', r=0.135, trim=GOLD, team=0, n=2):
    for x, S in (('l', 1), ('r', -1)):
        c = V3(b.H['upperarm.' + x]) + V3((S * 0.03, 0.03, 0)); o = 'upperarm.' + x
        for i in range(n): q = c + V3((S * 0.045 * i, -0.055 * i, 0)); rr = r * (1 - 0.10 * i); nn = u3((S * -0.45, -1, 0)); g = E(q, (rr, rr * 0.92, rr * 1.05)); hf = Half(nn, float(nn @ q) + rr * 0.12); p.add(And(Shell(g, 0.012), hf, 0.006), col, mat, o, 0.003, team); p.paint(lambda z_, g=g, hf=hf: np.maximum(np.abs(hf(z_) + 0.012) - 0.016, np.abs(g(z_)) - 0.03), trim, 'gold', 0)
def sword(f, L=0.80, w=0.075, col=(206, 220, 240), g=GOLD):
    p = f.part(0.010, 1.3, slot=True); b = 'slot.r'
    p.add(lambda q: (np.abs(q[:, 0]) / 0.020 + np.maximum(np.abs(q[:, 2]) - (w * (1 + 0.25 * np.clip((q[:, 1] - 0.3) / L, 0, 1)) * np.clip((L + 0.16 - q[:, 1]) / 0.20, 0, 1) ** 0.7), -0.02) / 0.022) * 0.013 - 0.012 + np.maximum(0, 0.10 - q[:, 1]) + np.maximum(0, q[:, 1] - L - 0.16), col, 'steel', b, 0)
    p.paint(lambda q: np.maximum(np.abs(q[:, 2]) - 0.014, np.abs(q[:, 1] - 0.42) - 0.26), tuple(np.array(col) * 0.72), None)
    p.add(B((0, 0.10, 0), (0.07, 0.06, 0.30), 0.028), g, 'gold', b, 0.004); p.add(E((0, 0.10, 0), 0.052), (90, 210, 255), 'gem', b, 0.004); p.add(C((0, 0.08, 0), (0, -0.12, 0), 0.026), (96, 54, 34), 'leather', b, 0.004); p.add(E((0, -0.14, 0), 0.042), g, 'gold', b, 0.004); return p
def bow(f, col=(132, 78, 40), L=0.62, tip=GOLD, gem=None):
    p = f.part(0.011, 1.1, slot=True); b = 'slot.l'; a = np.linspace(-1, 1, 15); P = np.c_[0.09 - 0.30 * a ** 2 + 0.16 * np.maximum(0, abs(a) - 0.72) * 4, a * 0, a * L]
    p.add(Chain(P, 0.014 + 0.021 * (1 - np.abs(a) ** 2), 0.01), col, 'wood', b, 0); p.add(C((0.09, 0, -0.07), (0.09, 0, 0.07), 0.042), (92, 48, 34), 'leather', b, 0.006)
    for s in (1, -1): p.add(E(P[-1 if s > 0 else 0], (0.032, 0.028, 0.045)), tip, 'gold', b, 0.006); p.add(Tor((0.045, 0, s * 0.20), 0.034, 0.011, Rx(PI / 2)), tip, 'gold', b, 0.004)
    f.K.tube([(P[1][0], 0, P[1][2]), (P[1][0], 0, 0), (P[-2][0], 0, P[-2][2])], 0.0045, (250, 244, 224), rm('horn'), BI[b], n=5); return p
def quiver(f, b, y, z, side=-1, col=(122, 66, 38)):
    p = f.part(0.012); d = u3((side * 0.40, 1, -0.05)); c = V3((0, y, z)); p.add(C(c - d * 0.17, c + d * 0.16, 0.066, 0.078), col, 'leather', 'chest', 0); p.add(E(c + d * 0.25, 0.078), col, 'leather', 'chest', 0.01); p.cut(E(c + d * 0.31, 0.075), 0.006, (40, 22, 18))
    for i in range(4): a = i * 1.7; q = c + V3((math.cos(a) * 0.035, 0, math.sin(a) * 0.035)); p.add(C(q + d * 0.1, q + d * 0.40, 0.010), (220, 184, 120), 'wood', 'chest', 0.002); p.add(E(q + d * 0.41, (0.026, 0.062, 0.026)), W, 'feather', 'chest', 0.004, 1)
def scarf(p, y, r, col=W, team=1, z=0.0, th=0.05, bone='chest', tails=True):
    p.add(Tor((0, y, z), r, th, Rx(0.12), (1, 0.95)), col, 'cloth', bone, 0.01, team)
    if tails: p.add(Chain([(0.06, y - 0.01, z + r + 0.03), (0.10, y - 0.12, z + r + 0.06), (0.07, y - 0.24, z + r + 0.05)], (0.045, 0.05, 0.03), 0.02), col, 'cloth', bone, 0.02, team)

# ---------------------------------------------------------------- Nashornritter
def knight(lod):
    b = Rig(hip=0.44, chest=0.74, neck=1.02, sh=(0.33, 0.96), el=(0.47, 0.73), wr=(0.55, 0.50), foot=0.17, top=1.72); f = start(lod, b, (13500, 4600)); H = b.H; g = (122, 112, 156); g2 = (178, 164, 196)
    p = f.part(0.015); p.add(E((0, 0.62, 0.02), (0.31, 0.30, 0.28)), g, 'hide', 'spine', 0.08); p.add(E((0, 0.88, 0), (0.30, 0.20, 0.23)), g, 'hide', 'chest', 0.08); p.add(E((0, 0.46, 0), (0.25, 0.15, 0.23)), g, 'hide', 'hips', 0.08); arms(p, b, g, 'hide', (0.125, 0.115, 0.105)); legs(p, b, g, 'hide', (0.14, 0.125, 0.115), fr=(0.13, 0.10, 0.165), toes=3, tc=(236, 224, 196)); fist(p, b, g, 'hide', 0.10)
    h = f.part(0.013, 1.7); y = 1.24; h.add(E((0, y, -0.01), (0.235, 0.22, 0.235)), g, 'hide', 'head', 0.05); h.add(E((0, y - 0.07, 0.22), (0.155, 0.135, 0.20)), g, 'hide', 'head', 0.10); h.add(E((0, y - 0.13, 0.30), (0.155, 0.095, 0.12)), g2, 'hide', 'head', 0.05); h.add(E((0, y - 0.19, 0.20), (0.135, 0.075, 0.17)), g2, 'hide', 'head', 0.04)
    h.cut(C((-0.10, y - 0.165, 0.40), (0.10, y - 0.165, 0.40), 0.010), 0.01, (90, 60, 84)); h.cut(E((0.062, y - 0.085, 0.415), (0.022, 0.026, 0.03)), 0.012, (70, 56, 84), mirror=True)
    h.add(Chain([(0, y - 0.02, 0.33), (0, y + 0.09, 0.42), (0, y + 0.25, 0.45), (0, y + 0.40, 0.40)], (0.085, 0.068, 0.043, 0.012), 0.03), (255, 240, 208), 'horn', 'head', 0.012); h.add(Chain([(0, y + 0.08, 0.20), (0, y + 0.18, 0.25), (0, y + 0.25, 0.25)], (0.05, 0.035, 0.012), 0.02), (255, 240, 208), 'horn', 'head', 0.012)
    h.add(Chain([(0.17, y + 0.16, -0.08), (0.24, y + 0.28, -0.09), (0.25, y + 0.35, -0.08)], (0.045, 0.062, 0.018), 0.03), g, 'hide', 'head', 0.03, mirror=True); h.paint(E((0.245, y + 0.27, -0.03), (0.035, 0.075, 0.03)), (236, 170, 178), mirror=True, soft=0.01); eye(h, (0.135, y + 0.035, 0.165), 0.058, (0.35, -0.05, 1), (70, 170, 255), lid=(98, 90, 132), ang=0.55, cover=0.42)
    h.add(C((0.075, y + 0.085, 0.235), (0.20, y + 0.125, 0.16), 0.024, 0.018), (96, 104, 140), 'hide', 'head', 0.02, mirror=True)
    a = f.part(0.013, 1.1); bd = U(0.08, E((0, 0.64, 0.02), (0.325, 0.31, 0.295)), E((0, 0.88, 0), (0.315, 0.215, 0.245))); a.add(Shell(bd, 0.022, Half((0, 1, 0), 0.99), Half((0, -1, 0), -0.56)), STEEL, 'steel', 'chest', 0); a.paint(lambda q: np.abs(q[:, 1] - 0.58) - 0.02, GOLD, 'gold'); a.paint(lambda q: np.maximum(np.abs(q[:, 1] - 0.97) - 0.022, 0.0 * q[:, 0] - 1), GOLD, 'gold'); a.add(E((0, 0.82, 0.272), (0.085, 0.085, 0.035)), GOLD, 'gold', 'chest', 0.006); a.add(E((0, 0.82, 0.292), (0.055, 0.055, 0.035)), (80, 200, 255), 'gem', 'chest', 0.004)
    pauldron(a, b, r=0.175, n=2)
    for x in 'lr': e, w = V3(H['lowerarm.' + x]), V3(H['hand.' + x]); a.add(C(e + (w - e) * 0.42, e + (w - e) * 0.92, 0.122, 0.135), STEEL, 'steel', 'lowerarm.' + x, 0.004); a.paint(E(e + (w - e) * 1.0, 0.142), GOLD, 'gold')
    cloth(f, H, 0.56, 0.24, 0.27, 0.33); c = f.part(0.012); belt(c, 0.555, 0.295, 0.036)
    t = f.part(0.013, 1.1); t.add(Tor((0, 1.02, 0), 0.20, 0.05, None, (1.15, 1)), STEEL, 'steel', 'chest', 0.01); cp = f.part(0.013, 1.1); b.cy = (0.96, 0.62, -0.22)
    cp.add(lambda q: np.maximum(np.abs(q[:, 2] + 0.27 + 0.08 * (0.96 - q[:, 1]) + 0.025 * np.sin(q[:, 0] * 26)) - 0.013, np.maximum(np.abs(q[:, 0]) - 0.20 - 0.14 * np.clip(0.96 - q[:, 1], 0, 1), np.abs(q[:, 1] - 0.60) - 0.36)) * 0.9 - 0.006, W, 'cloth', capew(f, 0.62), 0, 1); cp.paint(lambda q: np.abs(q[:, 1] - 0.28) - 0.017, GOLD, 'steel', 0)
    sword(f, 0.74, 0.085); s = f.part(0.013, 1.1, slot=True); o = 'slot.l'; sh = lambda k: (lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - 0.27 * k - 0.0, np.abs(q[:, 1]) - 0.36 * k) + np.maximum(0, np.abs(q[:, 0]) * 0.75 - q[:, 1] - 0.36 * k + 0.16 * 0 - 0.02) * 0.8, np.abs(q[:, 2] + 0.09 - 0.45 * q[:, 0] ** 2) - 0.020) * 0.85 - 0.010)
    s.add(sh(1.0), STEEL, 'steel', o, 0); s.add(lambda q: sh(0.84)(q + V3((0, 0, 0.018))), W, 'steel', o, 0.002, 1); s.add(E((0, 0.02, -0.125), (0.10, 0.10, 0.05)), GOLD, 'gold', o, 0.004); s.add(Chain([(0, 0.0, -0.15), (0, 0.05, -0.21), (0, 0.13, -0.24)], (0.05, 0.034, 0.010), 0.02), (255, 240, 208), 'horn', o, 0.006)
    for x_, y_ in ((0.225, 0.30), (-0.225, 0.30), (0.225, -0.05), (-0.225, -0.05)): s.add(E((x_, y_, -0.09), 0.026), GOLD, 'gold', o, 0.004)
    return f
def capew(f, ym):
    def w(q): o = np.zeros((len(q), f.nb)); t = np.clip((ym + 0.10 - q[:, 1]) / 0.20, 0, 1); o[:, 18] = 1 - t; o[:, 19] = t; return o
    return w
def tail(f, b, pts, rs, col, tip, mat='fur', at=0.6, split=None, k=0.04):
    """buschiger Schwanz an den Umhangknochen; Teile je Hälfte"""
    p = f.part(0.015); pts = [V3(x) for x in pts]; n = len(pts); m = split or n // 2; b.tail = (pts[0], pts[m])
    def w(q): o = np.zeros((len(q), f.nb)); d = np.stack([np.linalg.norm(q - x, axis=1) for x in pts]); i = d.argmin(0); a = np.clip((i - m + 1) / 2, 0, 1); o[:, 18] = 1 - a; o[:, 19] = a; return o
    p.add(Chain(pts, rs, k), col, mat, w, 0)
    if tip: p.paint(U(0.02, *[E(x, r * 1.5) for x, r in zip(pts[int(n * at):], rs[int(n * at):])]), tip, soft=0.012)
    return p
# ---------------------------------------------------------------- Fuchsschützen
def archers(lod):
    b = Rig(hip=0.46, chest=0.70, neck=0.94, sh=(0.19, 0.88), el=(0.32, 0.70), wr=(0.40, 0.52), foot=0.11, top=1.62); f = start(lod, b, (11500, 4000)); H = b.H; o = (255, 132, 44); w = (255, 244, 226); dk = (74, 42, 46)
    p = f.part(0.013); p.add(E((0, 0.58, 0), (0.185, 0.20, 0.165)), o, 'fur', 'spine', 0.06); p.add(E((0, 0.80, 0), (0.18, 0.15, 0.15)), o, 'fur', 'chest', 0.06); arms(p, b, o, 'fur', (0.068, 0.062, 0.058)); legs(p, b, (92, 62, 56), 'leather', (0.092, 0.078, 0.07), foot=(120, 70, 42), fr=(0.088, 0.085, 0.145), fm='leather'); fist(p, b, dk, 'fur', 0.066)
    tu = f.part(0.012, 1.1); tb = U(0.06, E((0, 0.58, 0), (0.20, 0.215, 0.18)), E((0, 0.80, 0), (0.195, 0.155, 0.165))); tu.add(Shell(tb, 0.014, Half((0, 1, 0), 0.90), Half((0, -1, 0), -0.50)), (150, 90, 52), 'leather', 'chest', 0); tu.paint(lambda q: np.maximum(np.abs(q[:, 0] + (q[:, 1] - 0.72) * 0.9) - 0.026, 0 * q[:, 0] - 1), (96, 52, 34)); belt(tu, 0.50, 0.198, 0.030, sc=(1, 0.92))
    for x in 'lr': e, q = V3(H['lowerarm.' + x]), V3(H['hand.' + x]); tu.add(C(e + (q - e) * 0.30, e + (q - e) * 0.85, 0.070, 0.074), (118, 66, 38), 'leather', 'lowerarm.' + x, 0.004); tu.add(C(V3(H['lowerleg.' + x]) + (0, -0.05, 0), V3(H['lowerleg.' + x]) + (0, -0.015, 0), 0.093), (150, 90, 52), 'leather', 'lowerleg.' + x, 0.004)
    cloth(f, H, 0.52, 0.33, 0.185, 0.245, folds=8, amp=0.014)
    h = f.part(0.012, 1.9); y = 1.16; h.add(E((0, y, 0), (0.225, 0.195, 0.20)), o, 'fur', 'head', 0.05); h.add(E((0.12, y - 0.075, 0.06), (0.125, 0.09, 0.12)), w, 'fur', 'head', 0.05, mirror=True); h.add(E((0, y - 0.075, 0.18), (0.085, 0.062, 0.13)), w, 'fur', 'head', 0.06); h.add(E((0, y - 0.045, 0.19), (0.062, 0.045, 0.13)), o, 'fur', 'head', 0.03); h.add(E((0, y - 0.045, 0.315), (0.036, 0.028, 0.026)), (40, 26, 36), 'wet', 'head', 0.006)
    h.add(Chain([(0.215, y - 0.08, 0.02), (0.29, y - 0.105, 0.0)], (0.055, 0.008), 0.03), w, 'fur', 'head', 0.04, mirror=True); h.cut(Chain([(0, y - 0.095, 0.29), (0.035, y - 0.112, 0.265), (0.085, y - 0.092, 0.225)], (0.007, 0.008, 0.006), 0.01), 0.008, (110, 40, 44), mirror=True)
    h.add(Chain([(0.115, y + 0.14, -0.01), (0.165, y + 0.27, -0.015), (0.195, y + 0.40, -0.02)], (0.085, 0.062, 0.012), 0.02), o, 'fur', 'head', 0.03, mirror=True); h.paint(E((0.20, y + 0.40, -0.02), (0.07, 0.10, 0.09)), dk, mirror=True, soft=0.012); h.cut(Chain([(0.125, y + 0.17, 0.085), (0.165, y + 0.27, 0.055), (0.185, y + 0.33, 0.03)], (0.045, 0.034, 0.012), 0.02), 0.02, (255, 214, 190), 'fur', mirror=True)
    eye(h, (0.092, y + 0.022, 0.150), 0.060, (0.18, -0.02, 1), (60, 200, 110), lid=(214, 98, 30), ang=0.30, cover=0.30, ir=0.74, pr=0.40); h.add(C((0.045, y + 0.105, 0.178), (0.135, y + 0.125, 0.145), 0.016, 0.010), (170, 66, 24), 'fur', 'head', 0.012, mirror=True); h.add(Chain([(0, y + 0.18, 0.06), (0.03, y + 0.25, 0.10), (0.0, y + 0.29, 0.15)], (0.05, 0.034, 0.008), 0.02), o, 'fur', 'head', 0.03); h.add(Chain([(-0.04, y + 0.18, 0.05), (-0.06, y + 0.24, 0.09), (-0.05, y + 0.26, 0.14)], (0.04, 0.026, 0.006), 0.02), o, 'fur', 'head', 0.03)
    s = f.part(0.012); scarf(s, 0.945, 0.135, z=0.0, th=0.058)
    tail(f, b, [(0, 0.50, -0.14), (0, 0.44, -0.26), (0, 0.46, -0.40), (0, 0.58, -0.51), (0, 0.75, -0.55), (0, 0.90, -0.51), (0, 1.0, -0.44)], (0.04, 0.075, 0.115, 0.135, 0.125, 0.085, 0.012), o, w, at=0.62)
    quiver(f, b, 0.74, -0.235); bow(f); return f
# ---------------------------------------------------------------- Pilzbande
def imps(lod):
    b = Rig(hip=0.32, chest=0.50, neck=0.66, sh=(0.21, 0.60), el=(0.33, 0.45), wr=(0.38, 0.30), foot=0.12, top=1.28); f = start(lod, b, (6500, 2600), size=(768, 512)); H = b.H; c = (255, 232, 196); sk = (236, 190, 140)
    p = f.part(0.014); p.add(E((0, 0.46, 0), (0.225, 0.235, 0.205)), c, 'skin', 'spine', 0.05); p.add(E((0, 0.32, 0), (0.215, 0.12, 0.195)), c, 'skin', 'hips', 0.05); p.add(E((0, 0.72, 0), (0.205, 0.17, 0.185)), c, 'skin', 'head', 0.09); arms(p, b, c, 'skin', (0.055, 0.052, 0.05)); fist(p, b, sk, 'skin', 0.070); legs(p, b, c, 'skin', (0.075, 0.07, 0.065), foot=(120, 74, 46), fr=(0.095, 0.075, 0.13), fm='leather')
    eye(p, (0.082, 0.735, 0.150), 0.060, (0.10, 0, 1), (120, 76, 40), lid=(226, 178, 128), ang=0.5, cover=0.36, pr=0.44, ir=0.70); p.cut(E((0, 0.605, 0.205), (0.095, 0.042, 0.06)), 0.012, (120, 34, 44), 'wet')
    for x in (-0.05, 0.045): p.add(B((x, 0.628, 0.183), (0.036, 0.034, 0.02), 0.008), (255, 252, 240), 'horn', 'head', 0.002)
    p.paint(E((0.15, 0.655, 0.14), 0.035), (255, 160, 130), mirror=True, soft=0.018); p.add(E((0, 0.675, 0.20), (0.030, 0.026, 0.035)), sk, 'skin', 'head', 0.012)
    k = f.part(0.015, 1.2); dome = lambda q: np.maximum(E((0, 0.95, 0), (0.44, 0.36, 0.42))(q), 0.90 - q[:, 1] + 0.35 * np.hypot(q[:, 0], q[:, 2]) * 0.0) - 0.02; k.add(dome, W, 'skin', 'head', 0, 1); k.add(E((0, 0.905, 0), (0.40, 0.045, 0.38)), (255, 226, 190), 'skin', 'head', 0.01)
    k.paint(lambda q: np.maximum(q[:, 1] - 0.915, 0 * q[:, 0] - 1), (255, 226, 190), team=0, soft=0.006); k.paint(lambda q: np.maximum(np.abs(np.sin(np.arctan2(q[:, 0], q[:, 2]) * 13)) * 0.05 - 0.012, q[:, 1] - 0.905), (214, 160, 118), team=0)
    for a, e, r in ((0.5, 0.55, 0.075), (-0.45, 0.85, 0.09), (-1.35, 0.45, 0.07), (1.6, 0.8, 0.08), (2.5, 0.5, 0.075), (-2.4, 0.75, 0.085), (0.4, 1.32, 0.06), (3.1, 1.1, 0.055), (-0.1, 0.32, 0.045), (1.05, 0.28, 0.05)):
        q = V3((math.sin(a) * math.cos(e) * 0.455, 0.95 + math.sin(e) * 0.375, math.cos(a) * math.cos(e) * 0.435)); k.add(And(E(q, r), E((0, 0.95, 0), (0.478, 0.398, 0.458)), 0.01), (255, 250, 236), 'skin', 'head', 0.006)
    k.tf = (Rx(-0.34), V3((0, 0.90, -0.05)), V3((0, -0.085, -0.02)))
    d = f.part(0.012); belt(d, 0.33, 0.218, 0.028, sc=(1, 0.92)); d.add(Chain([(-0.19, 0.60, 0.05), (-0.04, 0.50, 0.215), (0.13, 0.36, 0.20)], (0.02, 0.022, 0.02), 0.01), (120, 70, 42), 'leather', 'spine', 0.01)
    g = f.part(0.012, 1.1, slot=True); g.add(Chain([(0, -0.10, 0), (0, 0.14, 0), (0.015, 0.36, 0), (0, 0.52, 0)], (0.026, 0.032, 0.066, 0.085), 0.03), (158, 98, 54), 'wood', 'slot.r', 0); ring(g, (0, 0.30, 0), 0.062, 0.016, STEEL, 'steel', 'slot.r')
    for a in range(5): t = a * 1.26; g.add(C((math.cos(t) * 0.06, 0.45 + 0.03 * (a % 2), math.sin(t) * 0.06), (math.cos(t) * 0.14, 0.47 + 0.03 * (a % 2), math.sin(t) * 0.14), 0.022, 0.004), STEEL, 'steel', 'slot.r', 0.004)
    return f
# ---------------------------------------------------------------- Eulenmagierin
def witch(lod):
    b = Rig(hip=0.44, chest=0.72, neck=0.98, sh=(0.23, 0.92), el=(0.38, 0.74), wr=(0.48, 0.56), foot=0.12, top=1.95); f = start(lod, b, (12500, 4300)); H = b.H; v = (134, 98, 214); v2 = (92, 64, 168); c = (255, 238, 210)
    p = f.part(0.015); p.add(E((0, 0.62, 0), (0.25, 0.30, 0.225)), c, 'feather', 'spine', 0.06); p.add(E((0, 0.86, 0), (0.235, 0.17, 0.20)), c, 'feather', 'chest', 0.06); legs(p, b, (255, 176, 60), 'scale', (0.09, 0.06, 0.05), foot=(255, 176, 60), fr=(0.085, 0.05, 0.13), toes=3, tc=(70, 56, 80)); fist(p, b, (255, 176, 60), 'scale', 0.066); arms(p, b, v, 'feather', (0.085, 0.085, 0.062))
    sl = f.part(0.014, 1.1)
    for x, S in (('l', 1), ('r', -1)):   # weite Ärmel mit Federsaum
        e, w = V3(H['lowerarm.' + x]), V3(H['hand.' + x]); a = V3(H['upperarm.' + x]); sl.add(C(a, e, 0.095, 0.105), W, 'cloth', 'upperarm.' + x, 0.03, 1); sl.add(C(e, e + (w - e) * 0.80, 0.105, 0.150), W, 'cloth', 'lowerarm.' + x, 0.03, 1); sl.cut(C(e + (w - e) * 0.9, e + (w - e) * 1.6, 0.128, 0.17), 0.01, (70, 50, 120)); d = u3(w - e); sl.paint(lambda q, d=d, z=float(d @ (e + (w - e) * 1.02)): np.abs(q @ d - z) - 0.022, GOLD, 'steel', 0)
        for i in range(4): t = -0.9 + i * 0.6; sd = V3((0, math.cos(t) * -0.6, math.sin(t))); q = e + (w - e) * 0.75 + sd * 0.11; sl.add(E(q + V3((S * 0.02, -0.06, 0)), (0.026, 0.11, 0.045)), v if i % 2 else v2, 'feather', 'lowerarm.' + x, 0.012)
    cloth(f, H, 0.80, 0.14, 0.235, 0.36, folds=10, amp=0.024, gap=0.42); t = f.part(0.013); t.add(Tor((0, 0.98, 0), 0.19, 0.070, Rx(0.1), (1.12, 1)), W, 'cloth', 'chest', 0.01, 1); t.add(E((0, 0.93, 0.225), 0.052), (90, 230, 255), 'gem', 'chest', 0.004); t.add(Tor((0, 0.93, 0.22), 0.055, 0.015, Rx(PI / 2)), GOLD, 'gold', 'chest', 0.004); belt(t, 0.66, 0.258, 0.03, (112, 66, 160), sc=(1, 0.92))
    h = f.part(0.013, 1.8); y = 1.22; h.add(E((0, y, 0), (0.265, 0.235, 0.225)), v, 'feather', 'head', 0.05); h.add(E((0.105, y - 0.01, 0.135), (0.135, 0.145, 0.085)), c, 'feather', 'head', 0.02, mirror=True); h.add(E((0, y - 0.13, 0.10), (0.15, 0.09, 0.12)), c, 'feather', 'head', 0.04)
    eye(h, (0.105, y + 0.005, 0.165), 0.098, (0.08, -0.02, 1), (255, 176, 20), lid=v, ang=0.42, cover=0.24, ir=0.80, pr=0.42, white=(255, 246, 214)); h.add(Chain([(0, y - 0.01, 0.235), (0, y - 0.045, 0.29), (0, y - 0.10, 0.275)], (0.036, 0.034, 0.008), 0.02), (255, 160, 40), 'horn', 'head', 0.01)
    h.add(Chain([(0.05, y + 0.10, 0.20), (0.17, y + 0.155, 0.15), (0.31, y + 0.25, 0.04)], (0.030, 0.046, 0.010), 0.02), v2, 'feather', 'head', 0.02, mirror=True)
    k = f.part(0.014, 1.1); k.add(lambda q: np.maximum(np.abs(q[:, 1] - (y + 0.165) - 0.9 * (q[:, 0] ** 2 + q[:, 2] ** 2) * 0.35 + q[:, 2] * 0.10) - 0.012, np.hypot(q[:, 0], q[:, 2]) - 0.36) - 0.010, W, 'cloth', 'head', 0, 1); k.add(Chain([(0, y + 0.17, 0), (0, y + 0.33, -0.02), (0.03, y + 0.48, -0.06), (0.10, y + 0.60, -0.12), (0.19, y + 0.62, -0.17)], (0.205, 0.145, 0.088, 0.055, 0.014), 0.05), W, 'cloth', 'head', 0.03, 1); k.paint(lambda q: np.maximum(np.abs(np.hypot(q[:, 0], q[:, 2]) - 0.355) - 0.018, q[:, 1] - y - 0.27), GOLD, 'steel', 0); k.add(Tor((0, y + 0.215, -0.005), 0.196, 0.026, None), (110, 60, 160), 'cloth', 'head', 0.006); k.add(E((0, y + 0.215, 0.205), 0.042), (90, 230, 255), 'gem', 'head', 0.004); k.add(E((0.205, y + 0.60, -0.175), 0.038), GOLD, 'gold', 'head', 0.006)
    s = f.part(0.011, 1.1, slot=True); o = 'slot.r'; s.add(Chain([(0, -0.62, 0), (0.01, -0.2, 0), (-0.01, 0.25, 0), (0, 0.62, 0)], (0.020, 0.024, 0.024, 0.034), 0.01), (140, 84, 52), 'wood', o, 0); s.add(Chain([(0, 0.60, 0), (0.10, 0.70, 0), (0.13, 0.84, 0), (0.06, 0.97, 0), (-0.03, 0.98, 0)], (0.034, 0.030, 0.026, 0.020, 0.008), 0.02), GOLD, 'gold', o, 0.01); s.add(Chain([(0, 0.60, 0), (-0.08, 0.68, 0), (-0.10, 0.78, 0)], (0.032, 0.024, 0.008), 0.02), GOLD, 'gold', o, 0.01); s.add(E((0.01, 0.82, 0), 0.080), (90, 226, 255), 'glow', o, 0); ring(s, (0, 0.42, 0), 0.032, 0.012, GOLD, 'gold', o)
    return f
# ---------------------------------------------------------------- Moosgolem
def golem(lod):
    b = Rig(hip=0.42, chest=0.80, neck=1.10, sh=(0.46, 1.06), el=(0.64, 0.72), wr=(0.70, 0.40), foot=0.23, top=1.75); f = start(lod, b, (12500, 4400)); H = b.H; s1, s2, s3 = (154, 162, 182), (122, 130, 156), (184, 188, 200); ms = (126, 190, 58); am = (255, 168, 40)
    def rock(p, c, s, col, bone, R=None, rad=0.075, moss=0.45):
        c = V3(c); n = lambda q: B(c, s, rad, R)(q) + (fbm(q * 7, 3) - 0.5) * 0.045; p.add(n, col, 'stone', bone, 0.012)
        if moss: p.paint(lambda q: (c[1] + s[1] * (0.5 - moss * 0.5) + 0.07 * np.sin(q[:, 0] * 17 + q[:, 2] * 11) - q[:, 1]) * 0.5, ms, 'moss', soft=0.006, last=1)
    p = f.part(0.017); rock(p, (0, 0.92, -0.02), (0.72, 0.50, 0.50), s1, 'chest', Rx(0.10), 0.13, 0.30); rock(p, (0, 0.60, 0.0), (0.50, 0.30, 0.40), s2, 'spine', None, 0.10, 0); rock(p, (0, 0.42, 0), (0.44, 0.22, 0.36), s1, 'hips', None, 0.08, 0)
    p.cut(E((0, 0.88, 0.27), (0.16, 0.15, 0.10)), 0.02, (90, 60, 50), 'stone'); p.add(E((0, 0.88, 0.215), (0.125, 0.120, 0.06)), am, 'glow', 'chest', 0.004)
    for a in range(5): t = a * 1.257 + 0.3; p.paint(Chain([(math.sin(t) * 0.13, 0.88 + math.cos(t) * 0.13, 0.28), (math.sin(t + 0.2) * 0.22, 0.88 + math.cos(t + 0.2) * 0.19, 0.25), (math.sin(t) * 0.30, 0.88 + math.cos(t) * 0.24, 0.24)], (0.012, 0.009, 0.004), 0), am, 'glow')
    for x, S in (('l', 1), ('r', -1)):
        u, e, w = (V3(H[k + x]) for k in ('upperarm.', 'lowerarm.', 'hand.')); rock(p, u + (S * 0.05, 0.05, 0), (0.36, 0.34, 0.38), s3, 'upperarm.' + x, Rz(S * -0.3), 0.12, 0.62); rock(p, (u + e) / 2 + (S * 0.02, -0.06, 0), (0.17, 0.22, 0.19), s2, 'upperarm.' + x, Rz(S * 0.4), 0.06, 0); rock(p, (e + w) / 2 + (0, 0.01, 0.01), (0.29, 0.36, 0.30), s1, 'lowerarm.' + x, Rz(S * 0.12), 0.10, 0.25); ring(p, (e + w) / 2 + (S * 0.01, -0.13, 0.01), 0.150, 0.024, am, 'glow', 'lowerarm.' + x)
        g = w + (S * 0.01, -0.07, 0.03); rock(p, g, (0.28, 0.23, 0.29), s3, 'hand.' + x, None, 0.09, 0)
        for i in range(3): rock(p, g + ((i - 1) * 0.088, -0.07, 0.115), (0.085, 0.13, 0.12), s2, 'hand.' + x, None, 0.035, 0)
        rock(p, g + (-S * 0.15, 0.0, 0.07), (0.09, 0.14, 0.11), s2, 'hand.' + x, Rz(S * 0.3), 0.035, 0); l, k, o = (V3(H[z + x]) for z in ('upperleg.', 'lowerleg.', 'foot.')); rock(p, (l + k) / 2, (0.23, 0.24, 0.25), s2, 'upperleg.' + x, None, 0.07, 0); rock(p, (k[0], 0.15, 0.02), (0.29, 0.20, 0.30), s1, 'lowerleg.' + x, None, 0.07, 0.2); rock(p, (o[0], 0.065, 0.07), (0.32, 0.13, 0.42), s3, 'foot.' + x, None, 0.055, 0)
    h = f.part(0.014, 1.7); y = 1.28; rock(h, (0, y, 0.12), (0.42, 0.33, 0.36), s3, 'head', None, 0.11, 0.42); rock(h, (0, y - 0.12, 0.20), (0.36, 0.15, 0.28), s1, 'head', None, 0.055, 0); rock(h, (0, y + 0.055, 0.30), (0.40, 0.085, 0.10), s2, 'head', None, 0.035, 0.5); h.cut(E((0.095, y - 0.02, 0.32), (0.066, 0.055, 0.06)), 0.01, (50, 40, 50), 'stone', mirror=True); h.add(E((0.095, y - 0.018, 0.275), (0.050, 0.044, 0.035)), am, 'glow', 'head', 0.003, mirror=True); h.cut(C((-0.11, y - 0.085, 0.35), (0.11, y - 0.085, 0.35), 0.012), 0.006, (60, 50, 60), 'stone')
    for x in (-0.07, 0.07): h.add(B((x, y - 0.065, 0.335), (0.045, 0.06, 0.035), 0.012), (240, 232, 210), 'stone', 'head', 0.003)
    g = f.part(0.012); g.add(Chain([(0.03, y + 0.12, 0.08), (0.02, y + 0.24, 0.07), (0.05, y + 0.32, 0.07)], (0.026, 0.018, 0.014), 0.01), (140, 92, 54), 'wood', 'head', 0)
    for q, r, a in (((0.13, y + 0.36, 0.09), (0.10, 0.018, 0.05), 0.35), ((-0.04, y + 0.38, 0.05), (0.10, 0.018, 0.05), -0.5), ((0.06, y + 0.43, 0.09), (0.05, 0.018, 0.09), 0.1)): g.add(E(q, r, Rz(-a)), (128, 214, 62), 'skin', 'head', 0.01)
    for q, r in (((-0.50, 1.33, 0.06), 0.095), ((-0.40, 1.33, -0.10), 0.065), ((0.52, 1.31, -0.08), 0.08), ((0.25, 1.20, -0.16), 0.07)):   # Pilze
        q = V3(q); bn = 'upperarm.r' if q[0] < -0.3 else 'upperarm.l' if q[0] > 0.3 else 'chest'; g.add(C(q - (0, 0.14, 0), q, r * 0.36), (255, 238, 208), 'skin', bn, 0); g.add(And(E(q, (r, r * 0.8, r)), Half((0, -1, 0), -q[1] + 0.005), 0.01), W, 'skin', bn, 0.004, 1)
        for i in range(4): t = i * 1.7 + r * 40; g.paint(E(q + V3((math.cos(t) * 0.62, 0.55, math.sin(t) * 0.62)) * r, r * 0.22), (255, 250, 236), team=0)
    t = f.part(0.013); belt(t, 0.50, 0.235, 0.045, (132, 88, 48), sc=(1.05, 0.90), buckle=None); t.add(lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - 0.15 + 0.03 * np.sin(q[:, 1] * 30), np.abs(q[:, 1] - 0.36) - 0.17 - 0.018 * np.sin(q[:, 0] * 40)), np.abs(q[:, 2] - 0.235 - 0.012 * np.sin(q[:, 0] * 30)) - 0.010) - 0.008, W, 'cloth', 'hips', 0.004, 1); t.paint(E((0, 0.36, 0.25), 0.062), (255, 240, 200), team=0); t.paint(E((0, 0.36, 0.25), 0.036), W, team=1); return f
# ---------------------------------------------------------------- Gorillabrecher
def stomper(lod):
    b = Rig(hip=0.42, chest=0.78, neck=1.06, sh=(0.40, 1.02), el=(0.60, 0.70), wr=(0.68, 0.40), foot=0.18, top=1.62); f = start(lod, b, (13000, 4500)); H = b.H; u = (92, 84, 128); s = (206, 146, 128); s2 = (232, 182, 156)
    p = f.part(0.016); p.add(E((0, 0.62, 0.02), (0.31, 0.28, 0.26)), u, 'fur', 'spine', 0.09); p.add(E((0, 0.92, -0.03), (0.40, 0.25, 0.28)), u, 'fur', 'chest', 0.09); arms(p, b, u, 'fur', (0.18, 0.145, 0.135), 0.07); legs(p, b, u, 'fur', (0.15, 0.125, 0.11), foot=s, fm='skin', fr=(0.12, 0.085, 0.17), toes=4); fist(p, b, s, 'skin', 0.125)
    p.add(E((0.115, 0.90, 0.175), (0.150, 0.125, 0.085)), s, 'skin', 'chest', 0.03, mirror=True); p.add(E((0, 0.66, 0.19), (0.17, 0.16, 0.10)), s, 'skin', 'spine', 0.04)
    h = f.part(0.013, 1.8); y = 1.24; h.add(E((0, y, 0.02), (0.225, 0.215, 0.215)), u, 'fur', 'head', 0.04); h.add(E((0, y + 0.13, -0.05), (0.14, 0.14, 0.16)), u, 'fur', 'head', 0.07); h.add(E((0.075, y + 0.01, 0.165), (0.095, 0.095, 0.075)), s, 'skin', 'head', 0.02, mirror=True); h.add(E((0, y - 0.10, 0.19), (0.165, 0.105, 0.115)), s2, 'skin', 'head', 0.03); h.add(E((0, y - 0.035, 0.27), (0.075, 0.042, 0.045)), s, 'skin', 'head', 0.02); h.cut(E((0.033, y - 0.038, 0.312), (0.017, 0.014, 0.02)), 0.008, (84, 44, 60), mirror=True)
    h.add(C((-0.16, y + 0.090, 0.195), (0.16, y + 0.090, 0.195), 0.043), u, 'fur', 'head', 0.03); h.cut(Chain([(0, y - 0.135, 0.31), (0.07, y - 0.13, 0.295), (0.125, y - 0.10, 0.25)], (0.016, 0.014, 0.008), 0.01), 0.008, (110, 40, 56), 'wet', mirror=True); h.add(Chain([(0.075, y - 0.145, 0.285), (0.078, y - 0.085, 0.305)], (0.020, 0.005), 0.0), (255, 248, 226), 'horn', 'head', 0.003, mirror=True)
    eye(h, (0.080, y + 0.030, 0.200), 0.048, (0.08, -0.05, 1), (255, 120, 30), lid=(150, 112, 124), ang=0.55, cover=0.38, ir=0.72); h.add(E((0.225, y + 0.01, 0.0), (0.035, 0.062, 0.05)), s, 'skin', 'head', 0.015, mirror=True); h.add(Tor((0.255, y - 0.05, 0.0), 0.034, 0.010, Rx(PI / 2)), GOLD, 'gold', 'head', 0.003, mirror=True)
    for i in range(6): t = -0.35 + i * 0.30; q = V3((0, y + 0.02 + math.cos(t) * 0.235, 0.0 - math.sin(t) * 0.22)); d = V3((0, math.cos(t), -math.sin(t) * 0.9 - 0.25)); h.add(Chain([q, q + d * 0.10, q + d * 0.19 + (0, 0, -0.04)], (0.062, 0.050, 0.010), 0.02), (255, 128, 40), 'fur', 'head', 0.02)
    a = f.part(0.013); a.add(Chain([(-0.30, 1.13, 0.06), (-0.12, 1.0, 0.255), (0.10, 0.82, 0.29), (0.29, 0.62, 0.18)], (0.036,) * 4, 0.01), (120, 66, 40), 'leather', 'chest', 0.01); a.add(E((-0.02, 0.92, 0.29), (0.07, 0.07, 0.03)), GOLD, 'gold', 'chest', 0.004)
    for x, S in (('l', 1), ('r', -1)):
        e, w = V3(H['lowerarm.' + x]), V3(H['hand.' + x]); a.add(C(e + (w - e) * 0.35, e + (w - e) * 0.90, 0.150, 0.150), GOLD, 'gold', 'lowerarm.' + x, 0.004); a.paint(lambda q, e=e, w=w: np.abs((q - e) @ u3(w - e) - np.linalg.norm(w - e) * 0.62) - 0.050, (130, 74, 46), 'leather')
        for i in range(3): z = e + (w - e) * 0.62; t = -0.7 + i * 0.7; a.add(C(z + V3((S * math.cos(t) * 0.14, 0, math.sin(t) * 0.14)), z + V3((S * math.cos(t) * 0.225, 0.02, math.sin(t) * 0.225)), 0.030, 0.004), STEEL, 'steel', 'lowerarm.' + x, 0.004)
    q = V3(H['upperarm.l']); a.add(And(Shell(E(q + (0.03, 0.03, 0), (0.215, 0.20, 0.215)), 0.014), Half((-0.4, -1, 0), float(V3((-0.4, -1, 0)) @ q / 1.077) + 0.0), 0.006), W, 'steel', 'upperarm.l', 0.003, 1); a.paint(lambda z_, n=u3((-0.4, -1, 0)), q=q: np.abs(z_ @ n - float(q @ n) + 0.012) - 0.018, GOLD, 'gold', 0) if False else None
    for i in range(3): t = -0.6 + i * 0.6; a.add(Chain([q + (0.07, 0.17, math.sin(t) * 0.14), q + (0.13, 0.28, math.sin(t) * 0.20)], (0.038, 0.006), 0), (255, 240, 208), 'horn', 'upperarm.l', 0.005)
    cloth(f, H, 0.52, 0.22, 0.285, 0.34, folds=8); c = f.part(0.012); belt(c, 0.52, 0.305, 0.045, sc=(1, 0.93))
    k = f.part(0.014, 1.1, slot=True); o = 'slot.r'; k.add(C((0, -0.48, 0), (0, 0.70, 0), 0.036), (140, 84, 48), 'wood', o, 0); k.add(E((0, -0.50, 0), 0.058), GOLD, 'gold', o, 0.006); ring(k, (0, 0.40, 0), 0.040, 0.016, GOLD, 'gold', o)
    k.add(lambda q: B((0, 0.72, 0), (0.32, 0.30, 0.52), 0.06)(q) + (fbm(q * 8, 4) - 0.5) * 0.03, (160, 168, 190), 'stone', o, 0.006)
    for z in (-0.20, 0.20): k.add(B((0, 0.72, z), (0.37, 0.35, 0.10), 0.03), GOLD, 'gold', o, 0.004)
    for S in (1, -1): k.add(E((S * 0.165, 0.72, 0), (0.035, 0.085, 0.085)), (255, 140, 40), 'glow', o, 0.004)
    return f
# ---------------------------------------------------------------- Walrossharpunier
def harpoon(lod):
    b = Rig(hip=0.38, chest=0.68, neck=0.98, sh=(0.31, 0.90), el=(0.44, 0.69), wr=(0.52, 0.48), foot=0.16, top=1.68); f = start(lod, b, (12500, 4300)); H = b.H; s = (190, 124, 100); s2 = (236, 184, 156)
    p = f.part(0.015); p.add(E((0, 0.60, 0.04), (0.33, 0.33, 0.315)), (246, 246, 250), 'cloth', 'spine', 0.07); p.add(E((0, 0.88, 0), (0.28, 0.18, 0.22)), (246, 246, 250), 'cloth', 'chest', 0.08); p.paint(lambda q: np.where(q[:, 1] > 0.36, (np.abs((q[:, 1] * 9.5) % 1 - 0.5) - 0.25) * 0.10, 1), W, team=1); legs(p, b, (72, 78, 116), 'cloth', (0.135, 0.115, 0.105), foot=(84, 50, 38), fr=(0.12, 0.095, 0.165), fm='leather')
    ct = f.part(0.014, 1.1); bd = U(0.08, E((0, 0.60, 0.03), (0.355, 0.36, 0.33)), E((0, 0.88, 0), (0.305, 0.20, 0.24))); ct.add(Shell(bd, 0.018, Half((0, 1, 0), 1.0), Half((0, -1, 0), -0.30), lambda q: (0.15 + 0.10 * np.clip(0.95 - q[:, 1], 0, 1) - np.where(q[:, 2] > 0, np.abs(q[:, 0]), 9)), k=0.01), (54, 74, 140), 'cloth', 'spine', 0); ct.paint(lambda q: np.where(q[:, 2] > 0.05, np.abs(np.abs(q[:, 0]) - 0.17 - 0.10 * np.clip(0.95 - q[:, 1], 0, 1)) - 0.020, 1), GOLD, 'steel'); arms(ct, b, (54, 74, 140), 'cloth', (0.125, 0.115, 0.110)); 
    for x in 'lr': e, w = V3(H['lowerarm.' + x]), V3(H['hand.' + x]); ct.add(C(e + (w - e) * 0.70, e + (w - e) * 0.80, 0.120), W, 'cloth', 'lowerarm.' + x, 0.004, 1); ct.add(E(V3(H['upperarm.' + x]) + (0, 0.115, 0), (0.12, 0.030, 0.10)), GOLD, 'gold', 'upperarm.' + x, 0.006)
    for y_ in (0.72, 0.54): ct.add(E((0.245, y_, 0.265), 0.026), GOLD, 'gold', 'spine', 0.003, mirror=True)
    fist(p, b, s, 'hide', 0.088); c = f.part(0.012); belt(c, 0.44, 0.330, 0.038, sc=(1, 0.97), z=0.03)
    h = f.part(0.013, 1.9); y = 1.20; h.add(E((0, y, 0), (0.235, 0.225, 0.22)), s, 'hide', 'head', 0.05); h.add(E((0, y - 0.15, 0.0), (0.225, 0.13, 0.19)), s, 'hide', 'head', 0.07); h.add(E((0.075, y - 0.075, 0.205), (0.105, 0.085, 0.095)), s2, 'skin', 'head', 0.02, mirror=True); h.add(E((0, y - 0.005, 0.255), (0.052, 0.036, 0.036)), (70, 44, 58), 'wet', 'head', 0.008)
    h.add(Chain([(0.075, y - 0.12, 0.225), (0.090, y - 0.23, 0.265), (0.085, y - 0.35, 0.255)], (0.040, 0.034, 0.010), 0.02), (255, 248, 224), 'horn', 'head', 0.004, mirror=True); h.add(E((0, y - 0.155, 0.175), (0.085, 0.045, 0.06)), (216, 120, 120), 'skin', 'head', 0.01)
    for i in range(3): h.add(Chain([(0.12 + 0.02 * i, y - 0.055 - i * 0.030, 0.265 - 0.02 * i), (0.22, y - 0.065 - i * 0.045, 0.27 - 0.02 * i), (0.29, y - 0.02 - i * 0.055, 0.22)], (0.020, 0.018, 0.006), 0.01), (255, 220, 160), 'fur', 'head', 0.006, mirror=True)
    eye(h, (0.105, y + 0.065, 0.165), 0.050, (0.18, 0, 1), (40, 130, 190), lid=s, ang=0.20, cover=0.32, ir=0.74); h.add(C((0.06, y + 0.135, 0.195), (0.165, y + 0.130, 0.155), 0.026, 0.018), (255, 220, 160), 'fur', 'head', 0.01, mirror=True)
    k = f.part(0.013, 1.1); k.add(And(E((0, y + 0.16, -0.01), (0.245, 0.10, 0.235)), Half((0, -1, 0), -y - 0.12), 0.01), (54, 74, 140), 'cloth', 'head', 0); k.add(E((0, y + 0.275, -0.01), (0.315, 0.075, 0.300)), (54, 74, 140), 'cloth', 'head', 0.05); k.add(Tor((0, y + 0.18, -0.01), 0.232, 0.030, None, (1, 0.97)), W, 'cloth', 'head', 0.006, 1); k.add(E((0, y + 0.215, 0.235), (0.050, 0.055, 0.030)), GOLD, 'gold', 'head', 0.005); k.add(And(E((0, y + 0.14, 0.17), (0.18, 0.030, 0.17)), Half((0, 0, -1), -0.12), 0.01), (44, 40, 60), 'leather', 'head', 0.004)
    g = f.part(0.012, 1.2, slot=True); o = 'slot.r'; g.add(B((0, -0.02, -0.18), (0.095, 0.17, 0.30), 0.04), (150, 90, 50), 'wood', o, 0.02); g.add(C((0, 0.05, -0.08), (0, 0.05, 0.50), 0.066, 0.060), (96, 112, 150), 'steel', o, 0.01); g.add(C((0, 0.05, 0.44), (0, 0.05, 0.56), 0.075, 0.098), GOLD, 'gold', o, 0.006); g.cut(C((0, 0.05, 0.56), (0, 0.05, 0.70), 0.062), 0.006, (30, 26, 36))
    for z in (0.06, 0.28): ring(g, (0, 0.05, z), 0.066, 0.018, GOLD, 'gold', o, Rx(PI / 2))
    g.add(C((0, 0.05, 0.40), (0, 0.05, 0.80), 0.018), (170, 180, 200), 'steel', o, 0); g.add(lambda q: np.maximum((np.abs(q[:, 0]) + np.abs(q[:, 1] - 0.05) - (0.98 - q[:, 2]) * 0.42) * 0.7, 0.78 - q[:, 2]) - 0.006, (226, 236, 250), 'steel', o, 0.004); g.add(E((0, 0.145, 0.08), (0.045, 0.045, 0.075)), (90, 226, 255), 'glow', o, 0.004); g.add(Tor((0.09, -0.01, 0.04), 0.055, 0.020, Rz(PI / 2)), (236, 208, 150), 'cloth', o, 0.006); return f
# ---------------------------------------------------------------- Kesselmaulwurf
def mole(lod):
    b = Rig(hip=0.32, chest=0.60, neck=0.84, sh=(0.28, 0.78), el=(0.42, 0.58), wr=(0.49, 0.38), foot=0.15, top=1.48); f = start(lod, b, (12000, 4200)); H = b.H; u = (112, 84, 98); s = (255, 164, 158)
    p = f.part(0.015); p.add(E((0, 0.52, 0.02), (0.30, 0.30, 0.27)), u, 'fur', 'spine', 0.07); p.add(E((0, 0.76, 0), (0.25, 0.16, 0.21)), u, 'fur', 'chest', 0.08); arms(p, b, u, 'fur', (0.105, 0.10, 0.095)); legs(p, b, W, 'cloth', (0.135, 0.12, 0.11), foot=(112, 64, 40), fr=(0.12, 0.09, 0.16), fm='leather'); fist(p, b, s, 'skin', 0.105)
    for x, S in (('l', 1), ('r', -1)):
        g = V3(b.grip[x]); p.paint(C(H['upperleg.' + x], H['foot.' + x], 0.0) if False else (lambda q: np.maximum(np.maximum(q[:, 1] - 0.40, 0.17 - q[:, 1]), np.abs(q[:, 0]) - 0.34)), None, team=1)
        for i in range(3): p.add(Chain([g + (S * (0.05 - 0.05 * i), -0.05 - 0.02 * i, 0.10), g + (S * (0.05 - 0.055 * i), -0.13, 0.15)], (0.026, 0.006), 0), (255, 246, 222), 'horn', 'hand.' + x, 0.006)
    d = f.part(0.013, 1.1); bd = U(0.07, E((0, 0.52, 0.02), (0.32, 0.32, 0.29)), E((0, 0.76, 0), (0.265, 0.17, 0.225))); d.add(Shell(bd, 0.018, Half((0, -1, 0), -0.26), lambda q: np.where((q[:, 2] > 0.0) & (np.abs(q[:, 0]) < 0.165), q[:, 1] - 0.70, q[:, 1] - 0.50) * 0.6, k=0.006), W, 'cloth', 'spine', 0, 1); d.add(Shell(bd, 0.024, lambda q: np.abs(np.abs(q[:, 0]) - 0.135) - 0.026, Half((0, -1, 0), -0.50), Half((0, 1, 0), 0.93), k=0.004), (132, 78, 46), 'leather', 'chest', 0.003); d.add(B((0, 0.56, 0.305), (0.17, 0.12, 0.05), 0.02, Rx(-0.08)), W, 'cloth', 'spine', 0.004, 1); d.add(E((0.135, 0.675, 0.262), 0.030), GOLD, 'gold', 'chest', 0.003, mirror=True); belt(d, 0.37, 0.305, 0.036, sc=(1, 0.93), z=0.02)
    h = f.part(0.013, 1.9); y = 1.04; h.add(E((0, y, 0.0), (0.245, 0.225, 0.225)), u, 'fur', 'head', 0.05); h.add(E((0, y - 0.05, 0.19), (0.13, 0.095, 0.15)), (150, 116, 124), 'fur', 'head', 0.07); h.add(E((0, y - 0.025, 0.335), (0.058, 0.050, 0.048)), (255, 120, 140), 'wet', 'head', 0.01)
    for i in range(3): h.add(Chain([(0.05, y - 0.055 - 0.02 * i, 0.27), (0.20 + 0.02 * i, y - 0.03 - 0.045 * i, 0.27)], (0.006, 0.004), 0), (60, 44, 60), 'fur', 'head', 0.003, mirror=True)
    h.cut(E((0, y - 0.125, 0.23), (0.075, 0.022, 0.07)), 0.01, (120, 40, 60), 'wet'); h.add(B((0, y - 0.125, 0.285), (0.062, 0.050, 0.022), 0.009), (255, 252, 238), 'horn', 'head', 0.003); h.cut(B((0, y - 0.13, 0.30), (0.006, 0.06, 0.03), 0.002), 0.002)
    eye(h, (0.098, y + 0.040, 0.172), 0.052, (0.12, 0, 1), (90, 60, 40), lid=(140, 104, 116), ang=0.35, cover=0.30, pr=0.46, ir=0.74); h.add(E((0.225, y + 0.045, -0.02), (0.035, 0.050, 0.04)), s, 'skin', 'head', 0.012, mirror=True)
    k = f.part(0.013, 1.2); hf = lambda q: y + 0.095 - 0.05 * np.clip(-q[:, 2] / 0.2, 0, 1) - q[:, 1]; k.add(And(E((0, y + 0.06, -0.01), (0.272, 0.250, 0.258)), hf, 0.01), GOLD, 'steel', 'head', 0); k.add(And(E((0, y + 0.10, 0.02), (0.305, 0.028, 0.315)), Half((0, 0, 1), 0.4), 0.01), (240, 160, 30), 'steel', 'head', 0.01); k.add(Chain([(0, y + 0.20, 0.215), (0, y + 0.315, 0.05), (0, y + 0.29, -0.13)], (0.028,) * 3, 0.03), (240, 160, 30), 'steel', 'head', 0.01)
    k.add(C((0, y + 0.195, 0.20), (0, y + 0.20, 0.29), 0.062, 0.072), STEEL, 'steel', 'head', 0.004); k.add(E((0, y + 0.20, 0.342), (0.060, 0.060, 0.032)), (255, 226, 110), 'hot', 'head', 0.003)
    j = f.part(0.013); j.add(B((0, 0.66, -0.29), (0.30, 0.34, 0.17), 0.07), (200, 104, 62), 'steel', 'chest', 0); j.add(C((0, 0.80, -0.30), (0, 0.80, -0.301), 0.10), (200, 104, 62), 'steel', 'chest', 0.04)
    for y_ in (0.55, 0.76): j.add(B((0, y_, -0.29), (0.325, 0.045, 0.195), 0.018), GOLD, 'gold', 'chest', 0.003)
    j.add(Chain([(0.10, 0.80, -0.32), (0.12, 0.95, -0.34), (0.12, 1.12, -0.34)], (0.036, 0.034, 0.046), 0.01), STEEL, 'steel', 'chest', 0.006); j.cut(E((0.12, 1.17, -0.34), 0.036), 0.004, (40, 30, 34)); j.add(E((-0.07, 0.655, -0.378), (0.062, 0.062, 0.02)), (255, 150, 40), 'glow', 'chest', 0.004)
    g = f.part(0.012, 1.1, slot=True); o = 'slot.r'; g.add(C((0, -0.30, 0), (0, 0.56, 0), 0.028, 0.032), (156, 94, 50), 'wood', o, 0); t = np.linspace(-1, 1, 11); g.add(Chain(np.c_[t * 0.37, 0.55 - 0.16 * t ** 2, t * 0], 0.012 + 0.048 * (1 - np.abs(t) ** 1.5), 0.02), (190, 204, 226), 'steel', o, 0.004); g.add(B((0, 0.545, 0), (0.15, 0.135, 0.13), 0.03), GOLD, 'gold', o, 0.004); ring(g, (0, -0.22, 0), 0.030, 0.014, GOLD, 'gold', o); return f
# ---------------------------------------------------------------- Löwenkönig
def king(lod):
    b = Rig(hip=0.40, chest=0.72, neck=0.98, sh=(0.30, 0.92), el=(0.44, 0.71), wr=(0.52, 0.50), foot=0.15, top=1.86); f = start(lod, b, (13500, 4700)); H = b.H; o = (255, 190, 92); w = (255, 238, 208); m = (206, 86, 34); m2 = (150, 52, 30)
    p = f.part(0.015); p.add(E((0, 0.60, 0.03), (0.30, 0.31, 0.27)), W, 'cloth', 'spine', 0.07, 1); p.add(E((0, 0.86, 0), (0.27, 0.18, 0.21)), W, 'cloth', 'chest', 0.08, 1); p.paint(lambda q: np.where(q[:, 2] > 0, np.abs(q[:, 0]) - 0.050, 1), w, 'cloth', 0); 
    for i in range(4): p.add(E((0, 0.86 - i * 0.12, 0.225 + 0.075 * math.sin(i * 0.95 + 0.35)), 0.026), GOLD, 'gold', 'spine', 0.004)
    arms(p, b, W, 'cloth', (0.115, 0.105, 0.10)); 
    for x in 'lr': e, v = V3(H['lowerarm.' + x]), V3(H['hand.' + x]); p.add(C(e + (v - e) * 0.72, e + (v - e) * 0.90, 0.115), GOLD, 'gold', 'lowerarm.' + x, 0.004)
    fist(p, b, o, 'fur', 0.088); legs(p, b, (110, 60, 70), 'cloth', (0.12, 0.105, 0.095), foot=(140, 70, 44), fr=(0.11, 0.09, 0.16), fm='leather'); cloth(f, H, 0.50, 0.26, 0.27, 0.32, gap=0.35); c = f.part(0.012); belt(c, 0.47, 0.298, 0.042, sc=(1, 0.95), z=0.02)
    t = f.part(0.014); t.add(Tor((0, 0.965, -0.01), 0.24, 0.085, Rx(0.12), (1.1, 1)), (255, 252, 244), 'fur', 'chest', 0); [t.paint(E((math.sin(a) * 0.30, 0.99 + 0.03 * (i % 2), math.cos(a) * 0.28), (0.018, 0.034, 0.03)), (60, 44, 56), soft=0.004) for i, a in enumerate(np.linspace(0.4, 5.9, 13))]
    b.cy = (0.92, 0.55, -0.24); cp = f.part(0.013, 1.0); cp.add(lambda q: np.maximum(np.abs(q[:, 2] + 0.29 + 0.10 * (0.92 - q[:, 1]) + 0.03 * np.sin(q[:, 0] * 22)) - 0.014, np.maximum(np.abs(q[:, 0]) - 0.24 - 0.20 * np.clip(0.92 - q[:, 1], 0, 1), np.abs(q[:, 1] - 0.53) - 0.42)) * 0.9 - 0.007, W, 'cloth', capew(f, 0.55), 0, 1); cp.paint(lambda q: q[:, 1] - 0.19, (255, 252, 244), 'fur', 0)
    h = f.part(0.013, 1.9); y = 1.26; h.add(E((0, y, 0.05), (0.205, 0.20, 0.19)), o, 'fur', 'head', 0.04); h.add(E((0.062, y - 0.085, 0.20), (0.085, 0.066, 0.080)), w, 'fur', 'head', 0.025, mirror=True); h.add(E((0, y - 0.01, 0.20), (0.055, 0.065, 0.075)), o, 'fur', 'head', 0.04); h.add(E((0, y - 0.035, 0.275), (0.048, 0.032, 0.026)), (150, 60, 66), 'wet', 'head', 0.008); h.add(E((0, y - 0.155, 0.17), (0.075, 0.055, 0.065)), w, 'fur', 'head', 0.02); h.add(Chain([(0, y - 0.17, 0.20), (0, y - 0.26, 0.23), (0.01, y - 0.35, 0.21)], (0.055, 0.045, 0.008), 0.02), m, 'fur', 'head', 0.02)
    eye(h, (0.082, y + 0.045, 0.190), 0.050, (0.12, 0, 1), (50, 170, 90), lid=(226, 150, 60), ang=0.35, cover=0.32, ir=0.74); h.add(C((0.040, y + 0.112, 0.225), (0.135, y + 0.135, 0.180), 0.022, 0.012), m, 'fur', 'head', 0.012, mirror=True)
    n = f.part(0.015, 1.3); n.add(E((0, y - 0.01, -0.06), (0.29, 0.285, 0.20)), m, 'fur', 'head', 0)
    for R0, z, cnt, r, L, cl in ((0.245, 0.055, 15, 0.062, 0.15, m), (0.27, -0.05, 14, 0.075, 0.20, m2)):
        for i in range(cnt): a = 2 * PI * (i + 0.5 * (cl is m2)) / cnt; d = V3((math.sin(a), math.cos(a), 0)); L_ = L * (1.0 + 0.45 * max(0, -math.cos(a))); q = V3((0, y - 0.015, z)) + d * R0 * 0.88; n.add(Chain([q, q + d * L_ * 0.6 + (0, 0, 0.02), q + d * L_ + (0.03 * math.cos(a), -0.02, -0.03)], (r, r * 0.80, 0.010), 0.02), cl, 'fur', 'head', 0.020)
    n.cut(E((0, y - 0.01, 0.16), (0.20, 0.20, 0.13)), 0.02)
    n.add(E((0.175, y + 0.215, 0.02), (0.060, 0.062, 0.035)), o, 'fur', 'head', 0.01, mirror=True); n.paint(E((0.175, y + 0.215, 0.06), (0.036, 0.038, 0.03)), (255, 190, 170), mirror=True, soft=0.006)
    k = f.part(0.011, 1.3); k.add(lambda q: np.maximum(np.abs(np.hypot(q[:, 0], q[:, 2] - 0.02) - 0.150 - 0.10 * (q[:, 1] - y - 0.26)) - 0.014, np.maximum(y + 0.25 - q[:, 1], q[:, 1] - y - 0.36 - 0.10 * np.abs(((np.arctan2(q[:, 0], q[:, 2] - 0.02) / (2 * PI) * 6) % 1) - 0.5) * 2 * 0.9 + 0.02)) * 0.7 - 0.007, GOLD, 'gold', 'head', 0); k.add(Tor((0, y + 0.265, 0.02), 0.152, 0.021), GOLD, 'gold', 'head', 0.004)
    for i in range(6): a = 2 * PI * (i + 0.5) / 6; q = (math.sin(a) * 0.170, y + 0.432, 0.02 + math.cos(a) * 0.170); k.add(E(q, 0.027), (255, 70, 90) if i % 2 else (90, 220, 255), 'gem', 'head', 0.003); a = 2 * PI * i / 6; k.add(E((math.sin(a) * 0.166, y + 0.305, 0.02 + math.cos(a) * 0.166), 0.022), (255, 70, 90) if i % 2 == 0 else (90, 220, 255), 'gem', 'head', 0.003)
    return f
# ---------------------------------------------------------------- Hasenwache
def guard(lod):
    b = Rig(hip=0.42, chest=0.66, neck=0.90, sh=(0.19, 0.84), el=(0.32, 0.66), wr=(0.40, 0.48), foot=0.11, top=1.80); f = start(lod, b, (11500, 4000)); H = b.H; o = (250, 240, 230); s = (255, 176, 180); g = (222, 206, 204)
    p = f.part(0.013); p.add(E((0, 0.55, 0), (0.195, 0.20, 0.175)), W, 'cloth', 'spine', 0.06, 1); p.add(E((0, 0.77, 0), (0.185, 0.15, 0.155)), W, 'cloth', 'chest', 0.06, 1); arms(p, b, W, 'cloth', (0.074, 0.066, 0.060)); p.paint(lambda q: np.maximum(np.minimum(0.19 - np.abs(q[:, 0]), 1), 0.40 - q[:, 1]), None, team=1); legs(p, b, (106, 78, 84), 'cloth', (0.094, 0.08, 0.072), foot=o, fr=(0.095, 0.08, 0.175), fm='fur'); fist(p, b, o, 'fur', 0.066); p.add(E((0, 0.45, -0.19), 0.075), o, 'fur', 'hips', 0.01)
    a = f.part(0.012); bd = U(0.06, E((0, 0.57, 0), (0.205, 0.20, 0.185)), E((0, 0.77, 0), (0.197, 0.157, 0.167))); a.add(Shell(bd, 0.016, Half((0, 1, 0), 0.86), Half((0, -1, 0), -0.56), k=0.006), STEEL, 'steel', 'chest', 0); a.paint(lambda q: np.abs(q[:, 1] - 0.575) - 0.017, GOLD, 'gold'); a.add(E((0, 0.72, 0.182), (0.045, 0.05, 0.025)), GOLD, 'gold', 'chest', 0.004); pauldron(a, b, r=0.108, n=2)
    for x in 'lr': e, q = V3(H['lowerarm.' + x]), V3(H['hand.' + x]); a.add(C(e + (q - e) * 0.30, e + (q - e) * 0.85, 0.070, 0.076), (126, 72, 44), 'leather', 'lowerarm.' + x, 0.004)
    cloth(f, H, 0.52, 0.32, 0.19, 0.25, folds=8, amp=0.014); belt(a, 0.505, 0.205, 0.030, sc=(1, 0.92))
    h = f.part(0.012, 1.9); y = 1.12; h.add(E((0, y, 0), (0.225, 0.20, 0.20)), o, 'fur', 'head', 0.05); h.add(E((0.055, y - 0.075, 0.165), (0.075, 0.058, 0.062)), (255, 252, 246), 'fur', 'head', 0.025, mirror=True); h.add(E((0, y - 0.035, 0.22), (0.030, 0.022, 0.022)), (255, 120, 140), 'wet', 'head', 0.008); h.add(B((0, y - 0.128, 0.200), (0.058, 0.060, 0.022), 0.010), (255, 253, 240), 'horn', 'head', 0.003); h.cut(B((0, y - 0.13, 0.215), (0.006, 0.07, 0.03), 0.002), 0.002); h.paint(E((0.155, y - 0.055, 0.14), 0.040), (255, 178, 176), soft=0.02, mirror=True)
    eye(h, (0.094, y + 0.020, 0.150), 0.062, (0.16, 0, 1), (70, 120, 240), lid=g, ang=0.25, cover=0.26, ir=0.76, pr=0.42)
    h.add(Chain([(0.085, y + 0.15, -0.02), (0.115, y + 0.34, -0.03), (0.150, y + 0.52, -0.06), (0.175, y + 0.63, -0.10)], (0.052, 0.068, 0.058, 0.014), 0.02), o, 'fur', 'head', 0.02, mirror=True); h.cut(Chain([(0.10, y + 0.24, 0.045), (0.125, y + 0.38, 0.030), (0.150, y + 0.52, 0.0)], (0.030, 0.040, 0.018), 0.02), 0.012, s, 'skin', mirror=True)
    k = f.part(0.012, 1.1); k.add(And(E((0, y + 0.02, -0.015), (0.250, 0.232, 0.232)), lambda q: y + 0.085 - 0.10 * np.clip(-q[:, 2] / 0.1, 0, 1.4) - q[:, 1], 0.008), STEEL, 'steel', 'head', 0); k.add(Tor((0, y + 0.095, 0.0), 0.232, 0.020, Rx(0.02)), GOLD, 'gold', 'head', 0.004); k.add(Chain([(0, y + 0.20, 0.155), (0, y + 0.275, 0.0), (0, y + 0.18, -0.18)], (0.024,) * 3, 0.03), GOLD, 'gold', 'head', 0.006); k.add(E((0, y + 0.115, 0.225), 0.032), W, 'gem', 'head', 0.004, 1); ring(k, (0.090, y + 0.205, -0.02), 0.058, 0.014, GOLD, 'gold', 'head', Rz(-0.35), mirror=True)
    s_ = f.part(0.012); scarf(s_, 0.905, 0.13, th=0.05); quiver(f, b, 0.72, -0.235); bow(f, (150, 92, 48)); return f

# ================================================================ Wesen mit eigenem Skelett
def weigh(nb, f):
    """f(p) -> Liste (Knochen, Gewichtsfeld)"""
    def w(q):
        o = np.zeros((len(q), nb))
        for b, v in f(q): o[:, b] += np.clip(v, 0, 1)
        return o / (o.sum(1, keepdims=True) + 1e-9)
    return w
def se(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def wings(f, WP, b3, t, col=W, bone=(120, 60, 60), r=0.04, h=0.013, team=1, mat='cloth'):
    S, E_, Wr, F, R0 = WP; p = f.part(h, 0.8)
    def wt(s, bb):
        def g(q): x = q[:, 0] * s; u = se((x - S[0] + 0.12) / 0.16); a = se((x - E_[0] + 0.10) / 0.20); c = se((x - Wr[0] + 0.10) / 0.20); return [(0, 1 - u), (bb[0], u * (1 - a)), (bb[1], a * (1 - c)), (bb[2], a * c)]
        return weigh(f.nb, g)
    for s, bb in ((1, b3[0]), (-1, b3[1])):
        m = V3((s, 1, 1)); w = wt(s, bb); T_ = [Tri(V3(a) * m, V3(b) * m, V3(c) * m, t) for a, b, c in ((Wr, F[0], F[1]), (Wr, F[1], F[2]), (Wr, F[2], F[3]), (E_, Wr, F[3]), (S, E_, F[3]), (S, F[3], R0))]; g = U(0.02, *T_)
        for a, b in ((F[0], F[1]), (F[1], F[2]), (F[2], F[3]), (F[3], R0)):   # geschwungener Saum
            a, b = V3(a) * m, V3(b) * m; mid = (a + b) / 2; ctr = V3(E_) * m; o = u3(mid - ctr); L = np.linalg.norm(b - a); g = Cut(g, E(mid + o * L * 0.30, L * 0.45), 0.01)
        p.add(g, col, mat, w, 0, team)
        for a, b, ra, rb in ((S, E_, r * 1.7, r * 1.25), (E_, Wr, r * 1.25, r), (Wr, F[0], r * 0.9, r * 0.25), (Wr, F[1], r * 0.75, r * 0.2), (Wr, F[2], r * 0.7, r * 0.2), (E_, F[3], r * 0.7, r * 0.2)): p.add(C(V3(a) * m, V3(b) * m, ra, rb), bone, 'hide', w, 0.02)
        p.add(Chain([V3(Wr) * m, V3(Wr) * m + V3((s * 0.02, r * 3, r * 2.4))], (r * 1.1, r * 0.15), 0), (255, 240, 208), 'horn', w, 0.01)
    return p
def beast(f, d, k=1.0): return dict(mesh=f.bake(), bones=d['bones'], clips=d['clips'], pose=d['pose'])
# ---------------------------------------------------------------- Glutdrache
def drake(lod, names, g):
    d = beasts.drake(1, names, g); sc = 0.88; f = Fig(lod, 16, lambda b: b, (12500, 4400)); r = (255, 96, 52); r2 = (206, 50, 48); c = (255, 220, 140); hn = (255, 240, 208)
    sp = [(-1.75, 0.70, 0.030), (-1.40, 0.68, 0.062), (-1.05, 0.72, 0.10), (-0.70, 0.78, 0.155), (-0.35, 0.82, 0.24), (0.02, 0.84, 0.315), (0.34, 0.92, 0.27), (0.60, 1.08, 0.175), (0.86, 1.26, 0.145), (1.08, 1.36, 0.14)]
    def ax(q): z = q[:, 2]; e = [(-1.5, 7), (-1.02, 6), (-0.55, 5), (0.48, 0), (0.80, 1), (1.14, 2)]; out = []; lo = np.ones(len(z)); 
    def spine(q):
        z = q[:, 2]; E_ = [(-1.5, 7), (-1.02, 6), (-0.55, 5), (0.48, 0), (0.80, 1), (99, 2)]; out = []; prev = np.ones(len(z))
        for e, b in E_: k = se((z - e + 0.10) / 0.20); out.append((b, prev * (1 - k))); prev = prev * k
        return out
    w = weigh(16, spine); p = f.part(0.017, bb=((-0.6, 0.6), (0.1, 1.9), (-2.0, 1.6))); p.add(Chain([(0, y, z) for z, y, _ in sp], [x[2] for x in sp], 0.05), r, 'scale', w, 0); p.paint(lambda q: (q[:, 1] - np.interp(q[:, 2], [x[0] for x in sp], [x[1] - x[2] * 0.42 for x in sp])) * 0.7, c, 'horn', soft=0.008); p.paint(lambda q: np.where(np.interp(q[:, 2], [x[0] for x in sp], [x[1] - x[2] * 0.42 for x in sp]) > q[:, 1], (np.abs((q[:, 2] * 9) % 1 - 0.5) * -1 + 0.43) * 0.1, 1), (232, 164, 90))
    for i, z in enumerate(np.linspace(-1.45, 0.92, 13)):
        y = np.interp(z, [x[0] for x in sp], [x[1] + x[2] for x in sp]); s = 0.055 + 0.05 * math.exp(-((z - 0.0) / 0.5) ** 2); p.add(Chain([(0, y - 0.03, z), (0, y + s * 1.5, z - s * 0.8)], (s * 0.8, 0.008), 0), c, 'horn', w, 0.012)
    p.add(Chain([(0, 0.70, -1.70), (0, 0.78, -1.85), (0, 0.74, -1.98)], (0.05, 0.10, 0.012), 0.03), (255, 170, 40), 'glow', 7, 0.02)
    for S, L in ((1, 14), (-1, 15)):
        p.add(Chain([(S * 0.17, 0.80, -0.26), (S * 0.25, 0.60, -0.16), (S * 0.24, 0.46, -0.30), (S * 0.23, 0.34, -0.26)], (0.15, 0.125, 0.075, 0.06), 0.05), r, 'scale', L, 0.05); p.add(E((S * 0.23, 0.31, -0.20), (0.085, 0.055, 0.12)), r, 'scale', L, 0.03); [p.add(Chain([(S * 0.23 + q * 0.055, 0.30, -0.11), (S * 0.23 + q * 0.065, 0.26, -0.03)], (0.028, 0.006), 0), hn, 'horn', L, 0.006) for q in (-1, 0, 1)]
        p.add(Chain([(S * 0.20, 0.80, 0.34), (S * 0.28, 0.66, 0.44), (S * 0.24, 0.60, 0.56)], (0.075, 0.055, 0.045), 0.03), r, 'scale', 0, 0.04); [p.add(Chain([(S * 0.24 + q * 0.035, 0.59, 0.59), (S * 0.24 + q * 0.045, 0.55, 0.65)], (0.020, 0.005), 0), hn, 'horn', 0, 0.005) for q in (-1, 0, 1)]
    h = f.part(0.013, 2.0, bb=((-0.6, 0.6), (0.9, 2.2), (0.7, 2.0))); y, z = 1.47, 1.22; h.add(E((0, y, z), (0.225, 0.205, 0.225)), r, 'scale', 3, 0.05); h.add(E((0, y - 0.045, z + 0.24), (0.150, 0.088, 0.19)), r, 'scale', 3, 0.06); h.add(E((0.062, y + 0.015, z + 0.385), (0.048, 0.042, 0.05)), r, 'scale', 3, 0.03, mirror=True); h.cut(E((0.072, y + 0.028, z + 0.425), (0.019, 0.016, 0.03)), 0.01, (110, 24, 40), mirror=True)
    eye(h, (0.135, y + 0.075, z + 0.135), 0.074, (0.35, 0.0, 1), (255, 200, 30), 3, lid=r2, ang=0.50, cover=0.34, ir=0.76, pr=0.34)
    h.add(Chain([(0.13, y + 0.15, z - 0.05), (0.19, y + 0.27, z - 0.16), (0.20, y + 0.36, z - 0.32), (0.18, y + 0.46, z - 0.42)], (0.062, 0.052, 0.038, 0.008), 0.02), hn, 'horn', 3, 0.012, mirror=True); h.add(Chain([(0.19, y - 0.02, z - 0.04), (0.32, y + 0.04, z - 0.13), (0.40, y + 0.08, z - 0.22)], (0.075, 0.058, 0.010), 0.02), W, 'cloth', 3, 0.03, 1, mirror=True); h.add(C((0.055, y + 0.135, z + 0.215), (0.20, y + 0.185, z + 0.09), 0.030, 0.016), r2, 'scale', 3, 0.015, mirror=True)
    for x, q in ((0.115, 0.30), (0.075, 0.385), (0.13, 0.20)): h.add(Chain([(x, y - 0.09, z + q), (x, y - 0.165, z + q + 0.01)], (0.022, 0.004), 0), (255, 252, 238), 'horn', 3, 0.003, mirror=True)
    j = f.part(0.013, 1.4, bb=((-0.6, 0.6), (0.9, 2.2), (0.7, 2.0))); j.add(E((0, y - 0.155, z + 0.17), (0.130, 0.055, 0.215)), r, 'scale', 4, 0.03); j.add(E((0, y - 0.145, z + 0.02), (0.150, 0.07, 0.12)), r, 'scale', 4, 0.04); j.paint(lambda q: q[:, 1] - y + 0.165, c, 'horn'); j.cut(E((0, y - 0.075, z + 0.19), (0.100, 0.062, 0.19)), 0.01, (170, 30, 50), 'wet'); j.add(E((0, y - 0.115, z + 0.19), (0.055, 0.022, 0.13)), (255, 130, 60), 'glow', 4, 0.004)
    for x, q in ((0.10, 0.27), (0.065, 0.345)): j.add(Chain([(x, y - 0.125, z + q), (x, y - 0.055, z + q + 0.01)], (0.018, 0.004), 0), (255, 252, 238), 'horn', 4, 0.003, mirror=True)
    t = f.part(0.013); t.add(Tor((0, 1.08, 0.60), 0.185, 0.038, Rx(0.75)), GOLD, 'gold', weigh(16, lambda q: [(1, np.ones(len(q)))]), 0); t.add(E((0, 0.945, 0.735), 0.058), W, 'gem', 1, 0.004, 1)
    wings(f, ((0.18, 1.02, 0.22), (0.78, 1.26, 0.06), (1.32, 1.20, 0.40), [(2.30, 1.10, 0.05), (2.10, 1.02, -0.62), (1.55, 0.95, -1.02), (0.92, 0.92, -1.08)], (0.17, 0.92, -0.62)), ((8, 9, 10), (11, 12, 13)), 0.012, bone=r2, r=0.046, h=0.018).bb = ((-2.4, 2.4), (0.6, 1.6), (-1.3, 0.8))
    o = beast(f, d); o['mesh']['P'] = o['mesh']['P'] * sc; return o
# ---------------------------------------------------------------- Flauschflatterer
def bats(lod, names, g):
    d = beasts.bats(1, names, g); f = Fig(lod, 8, lambda b: b, (6000, 2400), (768, 512)); u = (132, 88, 206); u2 = (92, 56, 158); c = (255, 214, 236)
    p = f.part(0.012, 1.6); y = 0.62; p.add(E((0, y, 0.02), (0.235, 0.215, 0.215)), u, 'fur', 1, 0.03); p.add(E((0, y - 0.10, 0.05), (0.165, 0.125, 0.165)), c, 'fur', 1, 0.03); p.add(Chain([(0.115, y + 0.14, 0), (0.18, y + 0.29, 0), (0.215, y + 0.43, -0.02)], (0.085, 0.075, 0.010), 0.02), u, 'fur', 1, 0.03, mirror=True); p.cut(Chain([(0.13, y + 0.18, 0.08), (0.175, y + 0.28, 0.065), (0.20, y + 0.35, 0.04)], (0.040, 0.044, 0.012), 0.02), 0.015, (255, 170, 200), 'skin', mirror=True)
    eye(p, (0.090, y + 0.035, 0.170), 0.076, (0.10, 0, 1), (255, 206, 30), 1, lid=u2, ang=0.50, cover=0.30, ir=0.78, pr=0.30); p.add(E((0, y - 0.025, 0.235), (0.030, 0.022, 0.026)), (255, 130, 160), 'wet', 1, 0.008); p.cut(E((0, y - 0.100, 0.215), (0.090, 0.045, 0.06)), 0.01, (130, 26, 60), 'wet'); p.add(Chain([(0.050, y - 0.065, 0.215), (0.050, y - 0.140, 0.225)], (0.020, 0.004), 0), (255, 252, 240), 'horn', 1, 0.003, mirror=True); p.paint(E((0.17, y - 0.045, 0.16), 0.038), (255, 150, 190), soft=0.02, mirror=True)
    for x in (-0.05, 0.0, 0.05): p.add(Chain([(x, y + 0.19, 0.06), (x * 1.8, y + 0.29, 0.10)], (0.045, 0.008), 0), u, 'fur', 1, 0.02)
    p.add(E((0.075, y - 0.225, 0.04), (0.042, 0.035, 0.055)), (255, 170, 90), 'skin', 0, 0.02, mirror=True)
    wings(f, ((0.17, 0.62, 0.0), (0.40, 0.76, -0.04), (0.64, 0.70, 0.08), [(1.06, 0.66, -0.06), (0.96, 0.50, -0.20), (0.70, 0.44, -0.28), (0.42, 0.44, -0.24)], (0.16, 0.50, -0.08)), ((2, 3, 4), (5, 6, 7)), 0.010, bone=u2, r=0.022, h=0.012); return beast(f, d)
# ---------------------------------------------------------------- Kugelfischballon
def balloon(lod, names, g):
    d = beasts.balloon(1, names, g); f = Fig(lod, 6, lambda b: b, (12000, 4200)); y = 1.72; o = (255, 196, 56); c = (255, 246, 222); hn = (255, 236, 190); BB = ((-1.1, 1.1), (-0.2, 2.8), (-1.5, 1.5))
    p = f.part(0.018, bb=BB); p.add(E((0, y, 0), (0.70, 0.62, 0.74)), o, 'hide', 1, 0); p.paint(lambda q: (q[:, 1] - y + 0.14 + 0.05 * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 7)) * 0.7, c, 'skin', soft=0.012)
    for a, e, r in ((2.3, 0.9, 0.12), (-2.0, 0.7, 0.14), (3.0, 0.45, 0.13), (1.5, 0.75, 0.11), (-1.3, 0.95, 0.10), (0.3, 1.15, 0.10), (-0.5, 0.95, 0.08)): p.paint(E((math.sin(a) * math.cos(e) * 0.70, y + math.sin(e) * 0.62, math.cos(a) * math.cos(e) * 0.74), r), (224, 128, 36), soft=0.02)
    i = 0
    for e, n in ((0.95, 6), (0.45, 9), (-0.10, 10), (-0.60, 8)):
        for k in range(n):
            a = 2 * PI * (k + 0.5 * (i % 2)) / n + 0.18; a_ = (a + PI) % (2 * PI) - PI
            if abs(a_) < 0.62 and -0.35 < e < 0.7: continue
            u = V3((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))); q = V3((0, y, 0)) + u * V3((0.70, 0.62, 0.74)); p.add(C(q - u * 0.03, q + u * 0.13, 0.055, 0.008), hn, 'horn', 1, 0.03)
        i += 1
    eye(p, (0.255, y + 0.13, 0.60), 0.150, (0.22, 0.0, 1), (40, 190, 210), 1, lid=(224, 140, 36), ang=0.28, cover=0.28, ir=0.74, pr=0.36); p.add(Tor((0, y - 0.10, 0.725), 0.090, 0.048, Rx(PI / 2 - 0.1), (1.25, 0.85)), (255, 130, 120), 'skin', 1, 0.03); p.cut(E((0, y - 0.10, 0.76), (0.095, 0.060, 0.10)), 0.01, (130, 30, 50), 'wet'); p.paint(E((0.40, y - 0.05, 0.58), 0.075), (255, 160, 120), soft=0.04, mirror=True)
    q = f.part(0.016, 0.9, bb=BB)
    def fin(P, th=0.016, k=0.04, wv=0.0): q.add(U(k, *[Tri(a, b, c_, th) for a, b, c_ in P]), W, 'cloth', 1, 0, 1)
    fin((((0, y + 0.50, -0.35), (0, y + 1.0, -0.62), (0, y + 0.56, 0.12)), ((0, y + 0.95, -0.35), (0, y + 0.50, -0.45), (0, y + 0.52, 0.18)))); fin((((0, y, -0.68), (0, y + 0.44, -1.18), (0, y + 0.02, -1.0)), ((0, y, -0.68), (0, y - 0.38, -1.16), (0, y + 0.02, -1.0))))
    for S in (1, -1): fin((((S * 0.64, y + 0.04, 0.02), (S * 1.0, y + 0.24, -0.26), (S * 0.98, y - 0.10, -0.30)), ((S * 0.64, y - 0.10, 0.06), (S * 0.98, y - 0.10, -0.30), (S * 0.66, y + 0.05, 0.02))))
    gy = 0.42; b_ = f.part(0.014, 1.0, bb=BB); b_.add(Cut(lambda q: B((0, gy + 0.02, 0), (0.62, 0.40, 0.74), 0.10)(q), B((0, gy + 0.16, 0), (0.52, 0.46, 0.64), 0.08), 0.01), (196, 124, 62), 'wood', 2, 0); b_.paint(lambda q: (0.018 - np.abs((q[:, 1] * 11) % 1 - 0.5) * 0.09), (132, 76, 40)); b_.add(lambda q: np.abs(np.maximum(np.abs(q[:, 0]) - 0.30, np.abs(q[:, 2]) - 0.36)) * 0.9 + np.maximum(0, np.abs(q[:, 1] - gy - 0.21) - 0.01) * 1.0 - 0.034, (120, 66, 38), 'leather', 2, 0.004)
    for S in (1, -1):
        for z in (0.33, -0.33): b_.add(C((S * 0.29, gy + 0.18, z), (S * 0.40, y - 0.40, z * 1.2), 0.020), (236, 208, 150), 'cloth', 2, 0.004); b_.add(E((S * 0.29, gy + 0.22, z), 0.050), GOLD, 'gold', 2, 0.004)
    b_.add(lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - 0.13, np.abs(q[:, 1] - gy + 0.02) - 0.15 + np.abs(q[:, 0]) * 0.5), np.abs(q[:, 2] - 0.385) - 0.010) - 0.006, W, 'cloth', 2, 0.003, 1); b_.paint(E((0, gy, 0.40), 0.045), (255, 250, 236), team=0)
    s = f.part(0.013, 0.9, bb=BB); s.add(lambda q: np.maximum(np.abs(q[:, 2]) - 0.055, np.abs(E((0, y, 0), (0.70, 0.62, 0.74))(q) - 0.004) - 0.014), (132, 74, 44), 'leather', 1, 0); [s.add(E((math.sin(a) * 0.715, y + math.cos(a) * 0.635, 0), 0.035), GOLD, 'gold', 1, 0.003) for a in np.linspace(0, 2 * PI, 11)[:-1]]
    bm = f.part(0.013, 1.2, bb=BB); bm.add(E((0, gy - 0.34 + 0.0, 0.0), 0.165), (62, 60, 84), 'steel', 4, 0); bm.add(C((0, gy - 0.20, 0), (0, gy - 0.15, 0), 0.05), GOLD, 'gold', 4, 0.004); bm.add(Tor((0, gy - 0.34, 0), 0.163, 0.018), W, 'steel', 4, 0.004, 1); bm.paint(E((0.055, gy - 0.30, 0.155), 0.034), (255, 255, 255), mirror=True); bm.paint(E((0.050, gy - 0.305, 0.17), 0.018), (20, 16, 26), mirror=True); bm.paint(C((-0.04, gy - 0.385, 0.16), (0.04, gy - 0.385, 0.16), 0.010), (255, 255, 255))
    pr = f.part(0.012, bb=BB); c0 = V3((0, gy + 0.05, -0.47)); pr.add(E(c0, (0.05, 0.05, 0.075)), GOLD, 'gold', 3, 0)
    for i in range(4): a = i * PI / 2; pr.add(E(c0 + V3((math.sin(a) * 0.15, math.cos(a) * 0.15, 0)), (0.050, 0.125, 0.018), Rz(-a) @ Ry(0.0)), (210, 140, 74), 'wood', 3, 0.01)
    b_.add(C((0, gy + 0.05, -0.30), (0, gy + 0.05, -0.46), 0.035), STEEL, 'steel', 2, 0.01); return beast(f, d)
# ---------------------------------------------------------------- Sandschlund
def worm(lod, names, g):
    d = beasts.worm(1, names, g); nb = len(d['bones']); f = Fig(lod, nb, lambda b: b, (12500, 4300)); N = 9; H, bs = 1.9, -0.5; sg = (H - bs) / N; o = (255, 160, 76); c = (255, 230, 184); pl = (150, 82, 120); hn = (255, 240, 208); BB = ((-1.0, 1.0), (-0.75, 2.7), (-1.1, 1.1))
    def bn(q):
        x = np.clip((q[:, 1] - bs) / sg - 0.5, 0, N - 1.001); i = np.floor(x).astype(int); t = x - i; out = np.zeros((len(q), nb)); out[np.arange(len(q)), i] = 1 - t; out[np.arange(len(q)), i + 1] += t; return out
    R = lambda y: 0.50 - 0.10 * (y - bs) / (H - bs) + 0.05 * np.sin((y - bs) / (H - bs) * PI)
    p = f.part(0.019, bb=BB)
    for i in range(9): y = bs + 0.10 + i * 0.235; p.add(E((0, y, 0), (float(R(y)), 0.185, float(R(y)))), o, 'hide', bn, 0.035)
    p.paint(lambda q: np.where(q[:, 2] > 0, np.abs(q[:, 0]) - 0.27, 1) * 0.8, c, 'skin', soft=0.012)
    p.add(E((0, 1.72, 0.03), (0.47, 0.36, 0.46)), o, 'hide', 9, 0.07); p.add(E((0, 1.60, 0.33), (0.35, 0.20, 0.22)), c, 'skin', 9, 0.05)
    p.cut(E((0, 1.70, 0.50), (0.30, 0.185, 0.36)), 0.03, (170, 30, 66), 'wet'); p.add(E((0, 1.585, 0.36), (0.15, 0.05, 0.22)), (255, 110, 140), 'wet', 9, 0.01)
    for k in range(9): a = -1.35 + k * 0.3375; q = V3((math.sin(a) * 0.29, 1.865, 0.12 + math.cos(a) * 0.32)); p.add(C(q + (0, 0.035, 0), q + (0, -0.115, 0.02), 0.043, 0.006), (255, 252, 236), 'horn', 9, 0.005)
    for k in range(7): a = -1.2 + k * 0.40; q = V3((math.sin(a) * 0.28, 1.545, 0.12 + math.cos(a) * 0.33)); p.add(C(q + (0, -0.02, 0), q + (0, 0.11, 0.02), 0.038, 0.006), (255, 252, 236), 'horn', 9, 0.005)
    eye(p, (0.215, 2.00, 0.265), 0.115, (0.18, 0.0, 1), (120, 230, 60), 9, lid=(214, 112, 52), ang=0.55, cover=0.36, ir=0.76, pr=0.30); p.add(C((0.09, 2.10, 0.36), (0.34, 2.17, 0.25), 0.045, 0.028), pl, 'horn', 9, 0.015, mirror=True)
    a = f.part(0.017, bb=BB)
    for i in range(8): y = 0.0 + i * 0.235; r = float(R(y)) + 0.03; a.add(And(Shell(E((0, y, -0.02), (r, 0.19, r)), 0.02), Half(u3((0, 0.12, 1)), -0.10), 0.02), pl, 'steel', bn if i < 7 else 9, 0.004); a.add(Chain([(0, y + 0.06, -r - 0.0), (0, y + 0.17, -r - 0.13), (0, y + 0.26, -r - 0.17)], (0.085, 0.05, 0.008), 0.02), hn, 'horn', bn if i < 7 else 9, 0.01)
    a.add(And(Shell(E((0, 1.80, 0.0), (0.49, 0.40, 0.48)), 0.02), Half(u3((0, -0.75, 1)), -1.42), 0.02), pl, 'steel', 9, 0.004)
    for S in (1, -1): a.add(Chain([(S * 0.26, 2.05, -0.10), (S * 0.42, 2.25, -0.16), (S * 0.46, 2.45, -0.06)], (0.095, 0.065, 0.010), 0.03), hn, 'horn', 9, 0.02); a.add(Chain([(S * 0.36, 1.62, 0.26), (S * 0.52, 1.56, 0.44), (S * 0.40, 1.52, 0.66)], (0.085, 0.06, 0.010), 0.03), pl, 'horn', 10 + (S < 0), 0.02)
    t = f.part(0.016, bb=BB); y = 1.05; r = float(R(y)) + 0.035; t.add(lambda q: np.maximum(np.abs(np.hypot(q[:, 0], q[:, 2]) - r) - 0.03, np.abs(q[:, 1] - y) - 0.105) - 0.012, W, 'cloth', bn, 0, 1)
    for e in (-0.11, 0.11): t.add(Tor((0, y + e, 0), r + 0.012, 0.030), GOLD, 'gold', bn, 0.004)
    t.add(E((0, y, r + 0.05), (0.10, 0.10, 0.04)), GOLD, 'gold', bn, 0.004); t.add(E((0, y, r + 0.078), (0.062, 0.062, 0.035)), (110, 230, 90), 'gem', bn, 0.004)
    p0 = d['pose']; d['pose'] = lambda c_, u, t_: jaws(p0(c_, u, t_), c_, u); return beast(f, d)
def jaws(M, c, u):
    H = M[9]; a = 0.55 * math.sin(min(1, u * 1.6) * PI) if c.startswith('atk') else 0.12 * math.sin(u * 2 * PI)
    for i, S in ((10, 1), (11, -1)): M[i] = H @ about(rot('y', S * a), (S * 0.36, 1.62, 0.26))
    return M
# ---------------------------------------------------------------- Bohrkäfer
def driller(lod, names, g):
    d = beasts.driller(1, names, g); f = Fig(lod, 11, lambda b: b, (12500, 4300)); k = (76, 66, 118); k2 = (112, 96, 160); BB = ((-1.1, 1.1), (-0.2, 1.7), (-1.1, 1.7))
    p = f.part(0.016, bb=BB); p.add(E((0, 0.56, -0.12), (0.38, 0.27, 0.50)), k, 'steel', 1, 0.04); p.add(E((0, 0.60, 0.26), (0.32, 0.25, 0.22)), k2, 'steel', 1, 0.03); p.paint(lambda q: np.where(q[:, 1] < 0.50, (0.02 - np.abs((q[:, 2] * 8) % 1 - 0.5) * 0.12), 1), (46, 40, 76))
    s = f.part(0.016, 1.2, bb=BB); sh = E((0, 0.62, -0.18), (0.47, 0.42, 0.58)); s.add(And(And(Shell(sh, 0.02), Half((0, -1, 0), -0.50), 0.02), Half((0, 0, 1), 0.15), 0.02), W, 'steel', 1, 0, 1); s.cut(C((0, 1.06, 0.4), (0, 0.72, -0.95), 0.018), 0.01, (40, 34, 60)); s.paint(lambda q: np.abs(q[:, 1] - 0.525) - 0.026, GOLD, 'gold', 0); s.paint(lambda q: np.abs(q[:, 2] - 0.125) - 0.026, GOLD, 'gold', 0)
    for x, z, r in ((0.20, -0.10, 0.10), (0.27, -0.42, 0.085), (0.12, -0.52, 0.06)): s.paint(E((x, 0.62 + 0.42 * math.sqrt(max(0, 1 - (x / 0.47) ** 2 - ((z + 0.18) / 0.58) ** 2)), z), r), (255, 246, 226), team=0, mirror=True)
    for x, z in ((0.36, -0.55), (0.42, -0.2)): s.add(Chain([(x, 0.70, z), (x + 0.10, 0.80, z - 0.05), (x + 0.15, 0.90, z - 0.04)], (0.055, 0.038, 0.008), 0.01), (255, 240, 208), 'horn', 1, 0.01, mirror=True)
    s.add(Chain([(0.22, 0.88, -0.48), (0.24, 1.08, -0.58), (0.25, 1.25, -0.60)], (0.055, 0.052, 0.068), 0.01), GOLD, 'gold', 1, 0.006, mirror=True); s.cut(E((0.25, 1.32, -0.60), 0.055), 0.004, (40, 30, 34), mirror=True)
    h = f.part(0.013, 1.9, bb=BB); y, z = 0.92, 0.30; h.add(E((0, y, z), (0.265, 0.215, 0.235)), k2, 'steel', 3, 0.03); eye(h, (0.135, y + 0.045, z + 0.165), 0.088, (0.22, 0, 1), (255, 150, 30), 3, lid=k, ang=0.45, cover=0.32, ir=0.76, pr=0.34); h.add(And(E((0, y + 0.04, z - 0.01), (0.285, 0.235, 0.245)), Half((0, -1, 0.25), -y - 0.075 + 0.25 * z * 0.97), 0.01), GOLD, 'gold', 3, 0.004); h.add(E((0, y + 0.235, z + 0.09), (0.05, 0.05, 0.05)), W, 'gem', 3, 0.006, 1)
    h.cut(Chain([(0, y - 0.105, z + 0.225), (0.07, y - 0.10, z + 0.215), (0.12, y - 0.07, z + 0.18)], (0.013, 0.013, 0.006), 0.01), 0.008, (90, 24, 60), 'wet', mirror=True); h.add(Chain([(0.06, y - 0.095, z + 0.23), (0.06, y - 0.045, z + 0.245)], (0.018, 0.004), 0), (255, 250, 236), 'horn', 3, 0.003, mirror=True); h.add(Chain([(0.13, y + 0.20, z + 0.03), (0.22, y + 0.38, z + 0.10), (0.30, y + 0.46, z + 0.22)], (0.022, 0.017, 0.015), 0.01), k, 'steel', 3, 0.01, mirror=True); h.add(E((0.30, y + 0.46, z + 0.23), 0.040), (255, 200, 60), 'glow', 3, 0.006, mirror=True)
    r = f.part(0.013, 1.5, bb=BB); c = V3((0, 0.56, 0.52)); r.add(C(c - (0, 0, 0.12), c + (0, 0, 0.02), 0.245), GOLD, 'gold', 2, 0)
    def dr(q): t = np.clip((q[:, 2] - 0.54) / 0.72, 0, 1); a = np.arctan2(q[:, 0], q[:, 1] - 0.56); rr = np.hypot(q[:, 0], q[:, 1] - 0.56); w = np.abs(((a / (2 * PI) + t * 3.2) * 2) % 1 - 0.5) * 2; return np.maximum((rr - (0.235 * (1 - t) ** 0.85 + 0.004) * (0.80 + 0.30 * w)) * 0.62, np.maximum(0.54 - q[:, 2], q[:, 2] - 1.27))
    r.add(dr, (204, 218, 240), 'steel', 2, 0.004); r.paint(lambda q: np.where(q[:, 2] > 0.56, (np.abs(((np.arctan2(q[:, 0], q[:, 1] - 0.56) / (2 * PI) + np.clip((q[:, 2] - 0.54) / 0.72, 0, 1) * 3.2) * 2) % 1 - 0.5) - 0.10) * 0.12, 1), (120, 134, 176), soft=0.004)
    l = f.part(0.013, bb=BB); LG = []
    for S in (1, -1):
        for i, z_ in enumerate((0.22, -0.12, -0.46)): b = 5 + i + (3 if S < 0 else 0); sw = (0.14, 0.0, -0.16)[i]; l.add(Chain([(S * 0.30, 0.46, z_), (S * 0.56, 0.54, z_ + sw * 0.6), (S * 0.66, 0.24, z_ + sw), (S * 0.72, 0.045, z_ + sw * 1.3)], (0.085, 0.080, 0.062, 0.05), 0.02), k, 'steel', b, 0); l.add(E((S * 0.56, 0.54, z_ + sw * 0.6), 0.095), GOLD, 'gold', b, 0.006); l.add(E((S * 0.73, 0.04, z_ + sw * 1.3 + 0.03), (0.07, 0.042, 0.095)), GOLD, 'gold', b, 0.006); LG.append((S, i, z_))
    p0 = d['pose']; d['bones'] = list(range(11))
    def pose(cl, u, t):
        M = p0(cl, u, t); bd = M[1]; w = 2 * PI * u
        for S, i, z_ in LG:
            ph = w * 2 + PI * ((i + (S < 0)) % 2); mv = cl in ('run', 'atk', 'win'); X = about(rot('y', 0.30 * math.sin(ph) * mv) @ rot('z', S * (0.22 * max(0, math.cos(ph)) if mv else 0.02 * math.sin(w + i)) + (S * 0.6 * ease((u - 0.45) / 0.3) if cl == 'die' else 0)), (S * 0.30, 0.46, z_)); M.append((bd if cl in ('die', 'spawn') else M[0]) @ X)
        return M
    d['pose'] = pose; return beast(f, d)
