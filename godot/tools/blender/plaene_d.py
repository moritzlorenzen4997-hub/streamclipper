"""Dunkeltal: verfallene Häuser, Ruinen, Grabmal, Schwurpfahl und Trümmerfelder"""
import math, types, numpy as np
from bauplaene import plan, PLAENE
from bauteile import *
from plaene_m import viereckturm, steinsockel, lisene_an
F, T = (lambda t, **k: (t, 'f', k)), (lambda t, **k: (t, 't', k))
ASCHE = (.62, .60, .58); MORSCH = (.72, .69, .67); GRAB = (1.02, 1.02, 1.02); KOHLE = (.42, .39, .38)
def morsch(s, faul=.35):
    """alles Holz wird moderig, der Putz fällt vom Lehm"""
    ur, urf = s.dazu, s.feld; s.um = {HOLZ: MODER, BRETT: MODER}; s.faul = faul
    def dazu(P, N, U, F_, bild, *a, **k): return ur(P, N, U, F_, s.um.get(bild, bild), *a, **k)
    def feld(p, bild, nmax=.45, *a, **k): return urf(p, bild, (.21 if bild == PUTZ and not s.grob else nmax), *a, **k)
    s.dazu, s.feld = dazu, feld; return s
def putzfall(s, y0=.4, y1=3.0):
    """nach dem Bauen: Flecken ohne Putz liegen tiefer und zeigen Lehm"""
    for t in s.T[0]:
        if t[5][0] != PUTZ or t[4].max() > 1.18: continue
        P = t[0]; d = fleck(s, P, 1.15) + .35 * fleck(s, P * [1, 1, 1] + 7.3, 3.1) + s.faul * 2 - .55 - .55 * np.clip((P[:, 1] - y0) / (y1 - y0), 0, 1.4); m = np.clip(d * (6 if not s.grob else 2.5), 0, 1); g = np.clip(fleck(s, P + 3.1, .7) * .5 + .15, 0, .6)
        c = t[4] * np.array([.66, .66, .62]) * (1 - .35 * g[:, None] * np.array([.7, .35, 1])); t[4] = c * (1 - m[:, None]) + np.array([.34, .27, .20]) * (1 + fleck(s, P, 4)[:, None] * .18) * m[:, None]; t[0] = P - t[1] * (m * .035)[:, None]
def bretterfenster(s, m, n, w=.72, h=.84, licht=0.0, k=3, laden=True):
    """zugenageltes Fenster: finsteres Loch, Rahmen, schiefe Bretter"""
    m = np.asarray(m, float); n = np.asarray(n, float); q = quer(n); g = m + n * .03; e = [g - q * w / 2 - O * h / 2, g + q * w / 2 - O * h / 2, g + q * w / 2 + O * h / 2, g - q * w / 2 + O * h / 2]
    if licht: s.feld(e, GLAS, 9, aussen=n, leucht=licht, uv=lambda u, v, P: np.c_[u * .5, 1 - v * .8])
    else: s.feld(e, LEINEN, 9, (.022, .02, .02), n)
    for sg in (-1, 1): s.balken(m + n * .05 + q * sg * (w / 2 + .05) - O * (h / 2 + .1), m + n * .05 + q * sg * (w / 2 + .05) + O * (h / 2 + .1), .11, .14, n)
    s.balken(m + n * .06 - q * (w / 2 + .15) + O * (h / 2 + .06), m + n * .06 + q * (w / 2 + .15) + O * (h / 2 + .06), .15, .13, n); s.balken(m + n * .08 - q * (w / 2 + .17) - O * (h / 2 + .06), m + n * .08 + q * (w / 2 + .17) - O * (h / 2 + .06), .20, .08, n)
    for i in range(k):
        y = h * ((i + .5) / k - .5) + s.r.uniform(-.05, .05); a = s.r.uniform(-.28, .28); b = s.r.uniform(.42, .62) * (w + .2); d = q * math.cos(a) + O * math.sin(a); c = m + n * (.135 + .012 * i) + O * y + q * s.r.uniform(-.06, .06); s.quader(c, d, np.cross(n, d), (b, s.r.uniform(.065, .095), .014 if not s.grob else .02), MODER, s.zufall(.2) * .95, .005, .006) if not s.grob else s.leiste(c, d, np.cross(n, d), (b, .09, .02), MODER, s.zufall(.2), 'hinten')
        if not s.grob: [s.rund(c + d * b * x * .85 + n * .014, c + d * b * x * .85 + n * .03, .016, n=5, bild=LEINEN, ton=(.2, .15, .12)) for x in (-1, 1)]
    if laden and not s.grob:                            # ein Laden hängt noch an einer Angel
        sg = s.r.choice((-1, 1)); a = s.r.uniform(.10, .22) * sg; d = O * math.cos(a) + q * math.sin(a); s.quader(m + q * sg * (w * .76 + .10) + n * .14 - O * .10, d, n, (h / 2, .02, w * .24), MODER, s.zufall(.15) * .9, .008)
def brettergiebel(s, a, b, n, y, first, fehl=.10, luke=True):
    """Giebel aus senkrechten Brettern, einige fehlen; dahinter Finsternis"""
    a = v3(a[0], y, a[1]); b = v3(b[0], y, b[1]); n = np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); c = (a + b) / 2; f = lambda x: first * (1 - abs(x) / (L / 2))
    hin = s.um; s.um = {HOLZ: MODER}
    if s.grob: s.feld([a + n * .03, b + n * .03, c + O * first + n * .03, c + O * first + n * .03], BRETT, 9, (.62, .60, .58), n, uv=lambda u, v, P: np.c_[P @ q / 1.6, P[:, 1] / 1.6])
    else:
        s.feld([a - n * .05, b - n * .05, c + O * first - n * .05, c + O * first - n * .05], LEINEN, 9, (.03, .028, .026), n); x = -L / 2 + .02
        while x < L / 2 - .1:
            br = min(s.r.uniform(.16, .25), L / 2 - x); x0, x1 = x + .006, x + br - .006; x += br
            if s.r.random() < fehl or (luke and abs((x0 + x1) / 2) < .28): continue
            ab = s.r.uniform(.3, .8) * f((x0 + x1) / 2) if s.r.random() < fehl * 1.4 else 0; yy = lambda x_: max(.02, f(x_) - .02 - ab); pts = [(x0, s.r.uniform(-.10, .02)), (x1, s.r.uniform(-.10, .02)), (x1, yy(x1))] + ([(0, yy(0))] if x0 < 0 < x1 else []) + [(x0, yy(x0))]
            ton = s.zufall(.22) * 1.05; k = len(s.T[0]); profil(s, pts, c + n * s.r.uniform(.0, .02), q, O, .03, MODER, ton); [t.__setitem__(2, t[2][:, ::-1]) for t in s.T[0][k:]]
    for sg in (-1, 1): s.balken(c + q * sg * L / 2, c + O * first, .17, .15, n)
    s.balken(a + n * .03, b + n * .03, .18, .18, n)
    if luke: s.feld([c + q * x - O * 0 + O * (first * .12 + yy_ * .62) + n * .045 for x, yy_ in ((-.27, 0), (.27, 0), (.27, 1), (-.27, 1))], LEINEN, 9, (.02, .02, .02), n); s.balken(c - q * .4 + O * (first * .12 + .66) + n * .06, c + q * .4 + O * (first * .12 + .66) + n * .06, .1, .1, n)
    s.um = hin
def loecher(s, *l):
    """(Seite, x, w, halbe Länge, halbe Breite), ausgefranst"""
    def f(sg, x, w):
        x = np.asarray(x, float); w = np.asarray(w, float); a = np.zeros(np.broadcast(x, w).shape, bool)
        for g, cx, cw, rx, rw in l:
            if g == sg: a = a | (np.hypot((x - cx) / rx, (w - cw) / rw) + .22 * np.sin(x * 5.3 + s.ph[1]) * np.sin(w * 6.1 + s.ph[2]) + .12 * np.sin(x * 13 + w * 9) < 1)
        return a
    return f
def brocken(s, x, z, r, k, gross=.22, bild=STEIN, y=0.0, ton=(.95, .95, .92)):
    """verstreute Steine"""
    for i in range(k if not s.grob else k // 3): a = s.r.random() * 6.28; d = r * math.sqrt(s.r.random()); g = gross * s.r.uniform(.45, 1.2) * (1.3 if s.grob else 1); s.quader((x + math.cos(a) * d, y + g * .3, z + math.sin(a) * d), (math.cos(a * 3), s.r.uniform(-.2, .2), math.sin(a * 3)), O, (g, g * .55, g * .75), bild, np.array(ton) * s.zufall(.25), g * .22, g * .12)
def truemmerholz(s, x, z, r, k, l=1.6, y=.15, ton=MORSCH, dick=.13):
    """umgestürzte Balken"""
    for _ in range(k if not s.grob else (k + 1) // 2): a = s.r.random() * 6.28; w = s.r.random() * 6.28; d = r * math.sqrt(s.r.random()); L = l * s.r.uniform(.5, 1.1); h = s.r.uniform(0, .45) * L; p = v3(x + math.cos(a) * d, y + s.r.uniform(0, .1), z + math.sin(a) * d); s.balken(p - v3(math.cos(w) * L / 2, .1, math.sin(w) * L / 2), p + v3(math.cos(w) * L / 2, h, math.sin(w) * L / 2), dick * s.r.uniform(.8, 1.3), dick * s.r.uniform(.7, 1.1), O, MODER, np.array(ton) * s.zufall(.2), .02)
def altbau(s, x0, x1, z0, z1, h, first, achse, so=.38, vorn=(), hinten=(), links=(), rechts=(), loch=(), schief=(.03, .0), sack=.30, ue=.42, ug=.34, delle=None, fern=(.72, .70, .66), moos=.6):
    """verfallenes Fachwerkhaus; danach wird alles windschief gezogen. Öffnungen: ('f'|'b'|'t'), b = zugenagelt"""
    ab = len(s.T[0]); ec = {'v': ((x0, z1), (x1, z1), Z, vorn), 'h': ((x1, z0), (x0, z0), NZ, hinten), 'l': ((x0, z0), (x0, z1), NX, links), 'r': ((x1, z1), (x1, z0), X, rechts)}; alt = s.fenster
    def fenster(m, n, w=.72, h=.84, laden=1, licht=0.0, brett=3, **k): bretterfenster(s, m, n, w, h, licht, brett, laden)
    s.fenster = fenster
    for a, b, n, oe in ec.values(): s.sockel(a, b, n, so, -1.6); s.fachwerk(a, b, n, so, h, None, oe)
    s.fenster = alt; m = ((x0 + x1) / 2, (z0 + z1) / 2); yy = so + h; gi = (ec['l'], ec['r']) if achse == 'x' else (ec['v'], ec['h']); b_, t_ = (x1 - x0, z1 - z0) if achse == 'x' else (z1 - z0, x1 - x0)
    for a, b, n, _ in gi: brettergiebel(s, a, b, n, yy - .02, first)
    altdach(s, m, b_, t_, yy, first, achse, ue, ug, loecher(s, *loch), tonfern=fern, moos=moos, ton=(1.12, 1.08, 1.04)); putzfall(s, so, so + h)
    def biege(P):
        P = P.copy(); y = np.clip(P[:, 1], 0, None); hoch = np.clip((P[:, 1] - so) / (h + first - so), 0, 1.2); L = (P[:, 0] - m[0]) / (b_ / 2) if achse == 'x' else (P[:, 2] - m[1]) / (b_ / 2); P[:, 1] -= sack * np.clip(1 - L * L, 0, 1) * np.clip((P[:, 1] - yy) / first, 0, 1.15) + .05 * np.sin(P[:, 0] * .9 + s.ph[4]) * np.sin(P[:, 2] * .8 + s.ph[5]) * hoch
        if delle: dx, dz, r, d = delle; P[:, 1] -= d * np.exp(-((P[:, 0] - dx) ** 2 + (P[:, 2] - dz) ** 2) / r ** 2) * hoch
        P[:, 0] += schief[0] * y + .012 * y * np.sin(P[:, 2] * 1.1); P[:, 2] += schief[1] * y; return P
    verbiege(s, biege, ab); return yy
B1 = lambda t, **k: F(t, **k)
def rand(x0, x1, z0, z1, k, r):
    """Punkte rund ums Haus, Eingang frei"""
    P = []
    while len(P) < k:
        t = r.random(); a = r.uniform(.12, .45); P0 = [(x0 + (x1 - x0) * t, z1 + a), (x0 + (x1 - x0) * t, z0 - a), (x0 - a, z0 + (z1 - z0) * t), (x1 + a, z0 + (z1 - z0) * t)][r.randrange(4)]
        if not (abs(P0[0]) < 1.0 and P0[1] > z1): P.append(P0)
    return P
@plan
def chaus_0(B):       # Giebel vorn, rechts klafft das Dach
    s = morsch(B(300, (.98, .95, .88), MORSCH), .36); altbau(s, -2.95, 2.95, -3.3, 3.05, 2.05, 2.95, 'z', vorn=(F(.18), T(.5, licht=False, stufen=2), F(.82, licht=1.0, brett=2)), hinten=(F(.5),), links=(F(.3), F(.72)), rechts=(F(.35),), loch=((-1, .9, 1.35, 1.25, 1.0), (1, -1.9, 2.2, .7, .75)), schief=(.045, -.012), sack=.42)
    s.schlot(1.5, -1.7, 2.4, 4.9, .38); s.laterne((-.95, 2.05, 3.12), Z); brocken(s, 2.9, 2.9, .8, 9); truemmerholz(s, 3.0, .6, .5, 4, 1.7); s.fass(-2.5, 3.45, .8, .29); kraut(s, rand(-2.95, 2.95, -3.3, 3.05, 34, s.r)); return s
@plan
def chaus_1(B):       # Traufe vorn, eine Ecke sackt ein
    s = morsch(B(301, (.90, .90, .84), (.66, .64, .63)), .42); altbau(s, -3.15, 3.15, -2.95, 2.85, 2.1, 2.9, 'x', vorn=(F(.17), T(.5, licht=False), F(.83)), hinten=(F(.3), F(.72)), links=(F(.5, licht=1.0, brett=2),), rechts=(F(.5),), loch=((1, 1.9, 1.7, 1.15, 1.05), (-1, -1.2, 1.0, .95, .8), (1, -2.6, 2.9, .6, .6)), schief=(-.025, .03), sack=.36, delle=(3.0, 2.8, 2.0, .55))
    s.schlot(-1.7, -.9, 2.4, 5.2, .4); truemmerholz(s, 2.6, 3.4, .7, 5, 1.8); brocken(s, 2.7, 3.3, .8, 12); s.zaun((-3.45, 3.2), (-1.5, 3.75), .8); kraut(s, rand(-3.15, 3.15, -2.95, 2.85, 34, s.r)); return s
@plan
def chaus_2(B):       # Giebel vorn mit abgesacktem Vordach
    s = morsch(B(302, (1.0, .93, .80), (.62, .59, .56)), .32); altbau(s, -3.1, 3.1, -3.1, 2.55, 2.1, 2.95, 'z', vorn=(F(.16, licht=1.0, brett=2), T(.5, licht=False), F(.84)), hinten=(F(.3), F(.7)), links=(F(.5),), rechts=(F(.28), F(.72)), loch=((1, .4, 1.6, 1.5, 1.0), (-1, -1.5, .8, .7, .7)), schief=(-.04, .015), sack=.45)
    ab = len(s.T[0]); s.vordach((-1.35, 2.55), (1.35, 2.55), Z, 2.62, .95, .30, bild=BRETT); verbiege(s, lambda P: P - O * (np.clip((P[:, 0] + .4) * .16, 0, .4) * (P[:, 1] > 1.5) + 0)[:, None] + X * (P[:, 1:2] * -.03), ab); s.schlot(-1.6, -1.5, 2.4, 5.1, .4); brocken(s, -3.0, -2.4, .8, 9); s.holzstoss((3.2, 0, -.6), NZ, X, 1.5, .55); kraut(s, rand(-3.1, 3.1, -3.1, 2.55, 34, s.r)); return s
@plan
def chaus_3(B):       # breit und niedrig, First eingebrochen
    s = morsch(B(303, (.92, .88, .78), (.76, .73, .70)), .46); altbau(s, -3.3, 3.3, -2.85, 2.55, 1.95, 3.0, 'x', vorn=(F(.16), T(.5, licht=False), F(.85)), hinten=(F(.5),), links=(F(.5),), rechts=(F(.5, licht=1.0, brett=2),), loch=((1, -.7, .75, 1.3, .95), (-1, -.8, .7, 1.1, .85), (1, 2.5, 2.6, .8, .7)), schief=(.02, -.03), sack=.72)
    s.schlot(2.2, -.8, 2.3, 5.4, .4); truemmerholz(s, -2.8, 3.0, .5, 4, 1.4); brocken(s, -2.6, 3.1, .6, 10); s.fass(2.9, 3.15, .75, .28); s.kiste(2.3, 3.2, .26, .5); kraut(s, rand(-3.3, 3.3, -2.85, 2.55, 36, s.r)); return s
@plan
def chaus_4(B):       # schmal, hoch, krumm: das Hexenhaus
    s = morsch(B(304, (.86, .84, .76), (.60, .59, .60)), .34); altbau(s, -2.55, 2.55, -3.0, 2.6, 2.25, 3.1, 'z', vorn=(F(.17, licht=1.0, brett=2, w=.6), T(.5, licht=False), F(.83, w=.6)), hinten=(F(.5, licht=1.0, brett=1),), links=(F(.3), F(.72)), rechts=(F(.5),), loch=((-1, 1.4, 2.0, .9, .8), (1, -1.3, 1.1, .8, .8)), schief=(.075, .01), sack=.30, moos=.75)
    s.vordach((-2.55, -2.4), (-2.55, .9), NX, 1.95, 1.0, .35, 3, BRETT); s.schlot(1.2, -1.3, 2.5, 5.3, .36); s.laterne((-.85, 2.1, 2.7), Z); s.holzstoss((-2.75, 0, -2.2), Z, NX, 1.4, .8); [s.balken((x, 0, 3.3), (x + s.r.uniform(-.1, .1), 1.25, 3.3), .07, .07) or s.quader((x, 1.3, 3.3), X, O, (.10, .13, .11), LEINEN, (.62, .58, .48), .05, .02) for x in (-1.5, 1.5)]; brocken(s, 2.9, 2.6, .5, 7); kraut(s, rand(-2.55, 2.55, -3.0, 2.6, 36, s.r)); return s
# ── Gemäuer ──
def zackwand(s, a, b, dick, hoehe, bild=STEIN, ton=(.92, .92, .90), y0=-1.6, seg=.42, moos=.25, luecken=(), lose=True):
    """Mauerrest von a nach b, Mittellinie; hoehe(t) = Oberkante. luecken: (t0, t1, y0, y1) Fensterlöcher"""
    a = v3(a[0], 0, a[1]); b = v3(b[0], 0, b[1]); q = einheit(b - a); n = np.cross(q, O); L = np.linalg.norm(b - a); K = KACHEL[bild]; k = max(2, round(L / (seg * (2.4 if s.grob else 1)))); ts = np.unique(np.r_[np.linspace(0, 1, k + 1), [t for l in luecken for t in l[:2]]]); H = np.array([hoehe(t) for t in ts]); m = 4 if s.grob else 9; tf = dreck(s, .38, moos=moos); ton = np.asarray(ton, float)
    for i in range(len(ts) - 1):
        t0, t1 = ts[i], ts[i + 1]; h0, h1 = H[i], H[i + 1]; tm = (t0 + t1) / 2; g = next((l for l in luecken if l[0] <= tm <= l[1]), None); bl = [(0, 1)] if not g else [(0, (g[2] - y0) / (min(h0, h1) - y0)), ((g[3] - y0) / (min(h0, h1) - y0), 1)]
        for sg in (-1, 1):
            for f0, f1 in bl:
                if f1 - f0 < .02 or f0 >= 1: continue
                p = [a + q * L * t + n * sg * dick / 2 for t in (t0, t1)]; e = [p[0] + O * (y0 + (h0 - y0) * f0), p[1] + O * (y0 + (h1 - y0) * f0), p[1] + O * (y0 + (h1 - y0) * f1), p[0] + O * (y0 + (h0 - y0) * f1)]; r = max(1, round(m * (f1 - f0) * (h0 - y0) / 4.5)); s.gitter(lambda u, v: (e[0] * ((1 - u) * (1 - v))[:, None] + e[1] * (u * (1 - v))[:, None] + e[2] * (u * v)[:, None] + e[3] * ((1 - u) * v)[:, None]), 1, r * (3 if s.grob else 1), bild, None, ton, lambda u, v, P: np.c_[P @ q * sg / K, -P[:, 1] / K], 0, n * sg, tf)
        s.feld([a + q * L * t0 - n * dick / 2 + O * h0, a + q * L * t1 - n * dick / 2 + O * h1, a + q * L * t1 + n * dick / 2 + O * h1, a + q * L * t0 + n * dick / 2 + O * h0], bild, 9, ton * .95, O)
        if g:
            for y, o in ((g[2], O), (g[3], -O)): s.feld([a + q * L * t0 - n * dick / 2 + O * y, a + q * L * t1 - n * dick / 2 + O * y, a + q * L * t1 + n * dick / 2 + O * y, a + q * L * t0 + n * dick / 2 + O * y], bild, 9, ton * .8, o)
        if lose and not s.grob:
            for _ in range(2): t = s.r.uniform(t0, t1); h = h0 + (h1 - h0) * (t - t0) / max(1e-6, t1 - t0); s.quader(a + q * L * t + n * s.r.uniform(-.25, .25) * dick + O * (h + .04), q + O * s.r.uniform(-.25, .25), O, (s.r.uniform(.13, .24), s.r.uniform(.08, .13), dick * s.r.uniform(.2, .36)), bild, ton * s.zufall(.2) * 1.05, .035, .018)
    for t, sg in ((0, -1), (1, 1)): p = a + q * L * t; h = hoehe(t); s.feld([p - n * dick / 2 + O * y0, p + n * dick / 2 + O * y0, p + n * dick / 2 + O * h, p - n * dick / 2 + O * h], bild, .6, ton * .95, q * sg, tf, uv=lambda u, v, P: np.c_[P @ n / K, -P[:, 1] / K])
    for l in luecken:
        for t, sg in ((l[0], 1), (l[1], -1)): p = a + q * L * t; s.feld([p - n * dick / 2 + O * l[2], p + n * dick / 2 + O * l[2], p + n * dick / 2 + O * l[3], p - n * dick / 2 + O * l[3]], bild, 9, ton * .85, q * sg)
        c = a + q * L * (l[0] + l[1]) / 2; w = L * (l[1] - l[0]) / 2; [s.quader(c + O * y, q, O, (w + .22, .10, dick / 2 + .05), bild, ton * 1.1, .03, .01) for y in (l[2] - .06, l[3] + .06)]
def zacken(s, hoch, tief, k=3.0, stufe=.28):
    p = s.r.random() * 9; return lambda t: round((tief + (hoch - tief) * np.clip(.5 + .42 * math.sin(t * k * 3.1 + p) + .22 * math.sin(t * k * 8.3 + p * 2) + .12 * math.sin(t * k * 19 + p), 0, 1)) / stufe) * stufe
def haufen(s, x, z, rx, rz, h, bild=STEIN, ton=(.60, .57, .52), n=14, seed=0):
    """Schutthügel"""
    g = lambda u, v: np.stack([x + np.cos(u * math.tau) * v * rx * (1 + .16 * np.sin(u * 19 + seed) + .10 * np.sin(u * 31 + seed * 2)), h * (1 - v ** 1.7) * (1 + .22 * np.sin(u * 25 + v * 9 + seed) * v + .12 * np.sin(v * 17 + u * 12)) - .25 * v ** 6 - .02, z + np.sin(u * math.tau) * v * rz * (1 + .16 * np.sin(u * 19 + seed) + .10 * np.sin(u * 31 + seed * 2))], -1); s.gitter(g, n * 2, max(4, n // 2), bild, None, ton, lambda u, v, P: P[:, [0, 2]] / KACHEL[bild], 0, O, lambda u, v, P: (1 + fleck(s, P, 1.6) * .22)[:, None] * [1, 1, .97])
@plan
def ruine_0(B):       # Herrenhaus ohne Dach: Giebel, Kamin und Türbogen stehen noch, innen frei
    s = morsch(B(310, holz=MORSCH), .5); g = lambda t: round((3.2 + 1.95 * (1 - abs(t - .5) * 2) * (1 if t < .72 else .35)) / .2) * .2; zackwand(s, (7.0, -7.0), (-7.0, -7.0), .7, g, luecken=((.22, .32, 1.1, 2.5), (.45, .55, 2.9, 4.2), (.68, .78, 1.1, 2.4)))
    zackwand(s, (-7.0, -6.9), (-7.0, 5.6), .65, lambda t: max(.7, round((3.1 * (1 - t) ** .8 + .5 * math.sin(t * 17)) / .25) * .25 + .5), luecken=((.16, .28, 1.1, 2.2),)); zackwand(s, (7.0, 5.6), (7.0, -6.9), .65, lambda t: round((1.0 + 2.3 * t + .5 * math.sin(t * 13)) / .25) * .25, luecken=((.72, .84, 1.1, 2.2),))
    zackwand(s, (-7.0, 5.6), (-1.35, 5.6), .65, lambda t: round((.7 + 2.5 * t * t + .3 * math.sin(t * 21)) / .25) * .25); zackwand(s, (1.35, 5.6), (7.0, 5.6), .65, lambda t: round((3.1 - 2.3 * t + .4 * math.sin(t * 15)) / .25) * .25)
    ringstein(s, (0, 5.95), Z, 1.15, 2.3, 1.0, bild=STEIN, ton=(1, 1, .97), d=.36); ringstein(s, (0, 5.25), NZ, 1.15, 2.3, 1.0, bild=STEIN, ton=(1, 1, .97), d=.36); [s.quader((x * 1.32, 1.15, 5.6), O, X, (1.2, .2, .40), STEIN, s.zufall(.1), .04, .01) for x in (-1, 1)]
    for x in np.linspace(-1, 1, 9)[:-1]: x += .125; y = 2.3 + 1.0 * math.sqrt(1 - x * x) + .22; s.quader((x * 1.2, y + .02, 5.6), (1, -x * .8, 0), O, (.20, .20, .34), STEIN, s.zufall(.15), .04, .015)
    s.schlot(4.6, -6.1, -.5, 5.1, .75); s.quader((4.6, .9, -5.32), X, O, (.55, .75, .06), LEINEN, (.02, .018, .016), .01); s.quader((4.6, 1.8, -5.25), X, O, (.95, .14, .2), STEIN, (1.05, 1.05, 1), .03)
    for i, x in enumerate((-5.6, -4.2, -2.8)): s.balken((x, 3.9 - i * .5, -6.7), (x + .3, .1 + .9 * (i == 0), -1.6 - i * .5), .2, .2, X, MODER, s.zufall(.15))
    s.balken((-6.6, 2.7, -3.6), (-1.2, .15, -2.3), .24, .24, O, MODER); s.balken((6.6, 2.3, -2.4), (2.2, .1, -1.0), .22, .22, O, MODER); s.balken((6.5, 1.7, .6), (3.4, .1, 1.9), .2, .2, O, MODER)
    haufen(s, -4.4, -4.2, 2.1, 2.0, .8, seed=1); haufen(s, 5.4, 3.6, 1.4, 1.6, .55, seed=2); brocken(s, -4.4, -3.4, 2.4, 26, .26); brocken(s, 5.2, 3.2, 1.8, 18, .24); brocken(s, -5.5, 7.2, 1.6, 12, .26); brocken(s, 5.6, 7.4, 1.6, 10, .24); truemmerholz(s, -4.0, -3.6, 1.6, 6, 2.4, .5); truemmerholz(s, 4.8, 3.2, 1.0, 4, 1.8, .4)
    for x, z, w, k in ((-3.4, 8.4, .3, .1), (3.5, 8.6, -.2, -.12), (7.9, 7.0, .7, .2), (-7.8, 1.0, 1.2, .1)): d = v3(math.cos(w), 0, math.sin(w)); zz = np.cross(d, O); profil(s, [(-.34, -.4), (.34, -.4), (.34, .75), (.2, 1.0), (0, 1.1), (-.2, 1.0), (-.34, .75)], (x, 0, z), d, einheit(O + zz * k + d * k * .5), .16, QUADER, np.array((.85, .88, .86)) * s.zufall(.1), .45)
    s.balken((-2.0, -.4, 7.6), (-1.95, 2.7, 7.6), .15, .15, Z, MODER); s.balken((-2.1, 2.5, 7.6), (-1.1, 2.55, 7.6), .10, .10, O, MODER); s.laterne((-1.2, 2.45, 7.45), Z); kraut(s, [(s.r.uniform(-6.3, 6.3), s.r.uniform(-6.3, 5)) for _ in range(40)] + rand(-7.3, 7.3, -7.3, 5.9, 60, s.r), .5); return s
def zackring(s, r, dick, hoehe, w0, w1, bild=QUADER, ton=(.88, .90, .92), y0=-3.0, lose=True, zu=.35):
    """Stück einer runden Ruinenmauer, Winkel ab vorn (+z) nach rechts"""
    L = (w1 - w0) * r; k = max(3, round(L / (.55 * (2.6 if s.grob else 1)))); m = 3 if s.grob else 9; W = np.linspace(w0, w1, k + 1); H = np.array([hoehe((w - w0) / (w1 - w0)) for w in W]); K = KACHEL[bild]; ton = np.asarray(ton, float); tf = dreck(s, .38, moos=.25)
    for ra, sg in ((r, 1), (r - dick, -1)):
        P = np.array([[math.sin(w) * (ra + zu * (1 - v) * (sg > 0) * .7), y0 + (h - y0) * v, math.cos(w) * (ra + zu * (1 - v) * (sg > 0) * .7)] for v in np.linspace(0, 1, m + 1) for w, h in zip(W, H)]); N = np.tile(np.c_[np.sin(W), 0 * W, np.cos(W)] * sg, (m + 1, 1)); i = (np.arange(m)[:, None] * (k + 1) + np.arange(k)[None]).ravel(); Q = np.concatenate([np.c_[i, i + 1, i + k + 2], np.c_[i, i + k + 2, i + k + 1]]); s.dazu(P, N, np.c_[np.tile(W * r / K * sg, m + 1), -P[:, 1] / K], s.richt(P, N, Q), bild, tf(None, None, P) * ton)
    for i in range(k): o = lambda w, h, ra: v3(math.sin(w) * ra, h, math.cos(w) * ra); s.feld([o(W[i], H[i], r), o(W[i + 1], H[i + 1], r), o(W[i + 1], H[i + 1], r - dick), o(W[i], H[i], r - dick)], bild, 9, ton * .95, O)
    for w, h, sg in ((W[0], H[0], -1), (W[-1], H[-1], 1)): q = v3(math.cos(w), 0, -math.sin(w)); e = v3(math.sin(w), 0, math.cos(w)); s.feld([e * (r - dick) + O * y0, e * (r + zu * .7) + O * y0, e * r + O * h, e * (r - dick) + O * h], bild, .8, ton * .92, q * sg, tf, uv=lambda u, v, P: np.c_[P @ e / K, -P[:, 1] / K])
    if lose and not s.grob:
        for i in range(int(L * 2.2)): t = s.r.random(); w = w0 + (w1 - w0) * t; h = np.interp(w, W, H); e = v3(math.sin(w), 0, math.cos(w)); s.quader(e * (r - s.r.uniform(.2, dick - .15)) + O * (h + .06), quer(e) + O * s.r.uniform(-.2, .2), O, (s.r.uniform(.2, .36), s.r.uniform(.12, .2), s.r.uniform(.16, .28)), bild, ton * s.zufall(.18) * 1.05, .04, .02)
@plan
def ruine_1(B):       # Stumpf eines großen Rundturms mit Torbogen und Bresche, innen begehbar
    s = morsch(B(311, holz=MORSCH), .5); r = 9.6; d = 1.3; a = 1.5; w = math.asin((a + 1.0) / r); st = lambda x: round(x / .4) * .4
    zackring(s, r, d, lambda t: st(6.2 + 2.6 * math.sin(t * 3.1) + .5 * math.sin(t * 23) - 3.2 * t ** 6), w, 2.25); zackring(s, r, d, lambda t: st(2.2 + 4.6 * t + .6 * math.sin(t * 19)), 2.85, math.tau - w); brocken(s, math.sin(2.55) * r, math.cos(2.55) * r, 1.7, 30, .42, QUADER, ton=(.9, .92, .94))
    zt = r - .12; bogenwand(s, (0, zt), Z, a + 1.05, -3, 5.6, a, 2.5, 1.5, ton=(.92, .94, .96)); bogenwand(s, (0, zt - d - .2), NZ, a + 1.05, -3, 5.6, a, 2.5, 1.5, ton=(.92, .94, .96)); tunnel(s, (0, zt), Z, d + .2, -3, a, 2.5, 1.5, ton=(.85, .87, .9)); s.feld([(-a - 1.05, 5.6, zt), (a + 1.05, 5.6, zt), (a + 1.05, 5.6, zt - d - .2), (-a - 1.05, 5.6, zt - d - .2)], QUADER, 9, (.9, .9, .9), O); [s.feld([(x * (a + 1.05), -3, zt), (x * (a + 1.05), -3, zt - d - .2), (x * (a + 1.05), 5.6, zt - d - .2), (x * (a + 1.05), 5.6, zt)], QUADER, 1.2, (.9, .92, .94), (x, 0, 0)) for x in (-1, 1)]
    for i in range(7): s.quader((-2.2 + i * .72, 5.6 + .2 * (i % 3 != 1), zt - .6), X, O, (.34, .22, .5), QUADER, s.zufall(.15), .04, .02)
    [scharte(s, v3(math.sin(x), 0, math.cos(x)) * (r + .06) + O * 3.6, (math.sin(x), 0, math.cos(x)), 1.3, .2) for x in (.75, 1.45, 4.5, 5.4)]
    for i in range(15): w_ = .62 + i * .085; e = v3(math.sin(w_), 0, math.cos(w_)); s.quader(e * (r - d - .55) + O * (.22 + i * .30), quer(e), O, (.42, .15, .75), QUADER, s.zufall(.1) * .95, .03, .01)       # Treppenrest an der Innenwand
    for w_ in (3.6, 4.2, 4.8): e = v3(math.sin(w_), 0, math.cos(w_)); s.balken(e * (r - d + .3) + O * 3.7, e * (r - d - 2.4) + O * (3.5 - (w_ == 4.2) * 1.9), .26, .26, O, MODER)
    haufen(s, -3.6, -3.4, 3.2, 2.7, 1.5, QUADER, (.55, .56, .55), 16, 3); brocken(s, -3.4, -3.2, 3.2, 34, .42, QUADER, .25, (.88, .9, .92)); truemmerholz(s, -3.0, -2.6, 2.0, 8, 3.2, .7, dick=.2); truemmerholz(s, 5.4, -4.6, 1.2, 4, 2.6, .2, dick=.18)
    rohr(s, (2.6, 1.2), .95, .95, -.4, .8, STEIN, 14, 1); rohr(s, (2.6, 1.2), .68, .68, -.4, .8, STEIN, 14, 1, (.4, .4, .4), innen=True); scheibe(s, (2.6, 1.2), .95, .8, STEIN, 14, None, .68); scheibe(s, (2.6, 1.2), .7, .15, LEINEN, 10, (.02, .02, .03)); s.balken((2.6, 0, .1), (2.55, 2.4, .1), .14, .14, Z, MODER); s.balken((2.55, 2.3, 0), (2.7, 1.9, 2.0), .13, .13, O, MODER)
    [s.laterne((x * 2.0, 2.7, zt + .06), Z) for x in (-1,)]; kraut(s, [(math.sin(x) * y, math.cos(x) * y) for x, y in [(s.r.random() * 6.28, s.r.choice((s.r.uniform(1, 7.8), s.r.uniform(10.0, 10.5)))) for _ in range(90)] if not (abs(math.sin(x) * y) < 1.6 and math.cos(x) > 0)], .5); return s
def saeule(s, x, z, y0, y1, r=.42, ton=GRAB):
    ton = np.array(ton, float); s.quader((x, y0 + .14, z), X, O, (r * 1.35, .14, r * 1.35), QUADER, ton * 1.05, .03); rohr(s, (x, z), r * 1.12, r, y0 + .28, y0 + .5, QUADER, 12, 1, ton); rohr(s, (x, z), r, r * .86, y0 + .5, y1 - .55, QUADER, 12, 3, ton, dreck(s, .1, y0=y0)); rohr(s, (x, z), r * .86, r * 1.25, y1 - .55, y1 - .24, QUADER, 12, 1, ton); s.quader((x, y1 - .12, z), X, O, (r * 1.4, .13, r * 1.4), QUADER, ton * 1.05, .03)
@plan
def mausoleum(B):     # Grabmal: Stufensockel, wuchtiger Unterbau mit Spitzbogentor, Säulenhalle, Stufenpyramide
    s = B(320); s.fasemin = .1; g = np.array(GRAB); o = O; bx, bz = 8.7, 10.0
    for i, (x, z, y) in enumerate(((13.1, 16.0, .22), (12.5, 15.4, .44))):
        for n, hx, hz in ((Z, x, z), (NZ, x, z), (NX, z, x), (X, z, x)): q = quer(n); wand(s, tuple((n * hz - q * hx)[[0, 2]]), tuple((n * hz + q * hx)[[0, 2]]), -5.8 if i == 0 else 0, y, n, nmax=3.2, ton=g)
        s.feld([(-x, y, z), (x, y, z), (x, y, -z), (-x, y, -z)], QUADER, 2.4, g * .92, O, dreck(s, 0, moos=.3))
    c = (0, 0); K = KACHEL[QUADER]
    def koerper(hx, hz, y0, y1, zu=0.0, ohne=''):
        for k, (n, a, b) in dict(v=(Z, hx, hz), h=(NZ, hx, hz), l=(NX, hz, hx), r=(X, hz, hx)).items():
            if k in ohne: continue
            q = quer(n); s.feld([n * b - q * a + o * y0, n * b + q * a + o * y0, n * (b - zu) + q * (a - zu) + o * y1, n * (b - zu) - q * (a - zu) + o * y1], QUADER, 1.3, g, n, dreck(s, .35, y0=y0, moos=.12), uv=lambda u, v, P: np.c_[P @ q / K, -P[:, 1] / K])
    def platte(hx, hz, y, h, ton=1.06):
        for n, a, b in ((Z, hx, hz), (NZ, hx, hz), (NX, hz, hx), (X, hz, hx)): q = quer(n); s.quader(n * (b - .35) + o * (y + h / 2), q, o, (a, h / 2, .35), QUADER, g * ton, .04)
        s.feld([(-hx + .5, y + h - .01, hz - .5), (hx - .5, y + h - .01, hz - .5), (hx - .5, y + h - .01, -hz + .5), (-hx + .5, y + h - .01, -hz + .5)], QUADER, 3, g * .9, O)
    koerper(bx + .5, bz + .5, .4, 1.5); platte(bx + .62, bz + .62, 1.5, .24); koerper(bx, bz, 1.7, 9.2, .35, 'v')
    for sg in (-1, 1): s.feld([(sg * 3.0, 1.7, bz), (sg * bx, 1.7, bz), (sg * (bx - .35), 9.2, bz - .35), (sg * 3.0, 9.2, bz - .35)], QUADER, 1.3, g, Z, dreck(s, .35, y0=1.7, moos=.12), uv=lambda u, v, P: np.c_[P[:, 0] / K, -P[:, 1] / K])
    a, zt = 1.55, bz + 1.5; bogenwand(s, (0, zt), Z, 3.0, 0, 7.4, a, 2.9, 2.5, ton=g, spitz=True); tunnel(s, (0, zt), Z, .7, 0, a, 2.9, 2.5, ton=g * .9, spitz=True); [wand(s, *(((3.0, zt), (3.0, bz - .4)) if x > 0 else ((-3.0, bz - .4), (-3.0, zt))), 0, 7.4, (x, 0, 0), ton=g) for x in (-1, 1)]       # Portal
    profil(s, [(-3.25, 0), (3.25, 0), (3.25, .25), (0, 2.3), (-3.25, .25)], (0, 7.4, zt - .55), X, O, 1.3, QUADER, g * 1.02); s.feld([(-3.1, 7.6, zt), (3.1, 7.6, zt), (3.1, 7.6, bz - .4), (-3.1, 7.6, bz - .4)], QUADER, 9, g, O)
    for sg in (-1, 1): s.quader((sg * a / 2, 2.55, zt - .62), O, X, (2.3, a / 2 - .015, .06), LEINEN, (.13, .15, .15), .02); s.quader((sg * a / 2, 5.0, zt - .64), O, X, (.4, a / 4, .05), LEINEN, (.13, .15, .15), .02); [s.quader((sg * a / 2, y, zt - .55), X, O, (a / 2 - .14, .07, .03), LEINEN, (.30, .26, .18), .01) for y in (1.0, 2.3, 3.6)]; s.rund((sg * .22, 2.3, zt - .55), (sg * .22, 2.3, zt - .42), .10, .10, 8, LEINEN, (.42, .34, .18)); feuerschale(s, (sg * 4.4, .42, zt + 1.6), .55, 1.7, ton=g); s.laterne((sg * 2.3, 3.3, zt + .05), Z)
    s.feld([(-a, .5, zt - .68), (a, .5, zt - .68), (a, 5.4, zt - .68), (-a, 5.4, zt - .68)], LEINEN, 9, (.05, .055, .055), Z)
    for n, hw, hd, xs in ((X, bz, bx, (-7.4, -3.7, 0, 3.7, 7.4)), (NX, bz, bx, (-7.4, -3.7, 0, 3.7, 7.4)), (NZ, bx, bz, (-6.3, -2.1, 2.1, 6.3)), (Z, bx, bz, (-6.3, 6.3))):
        q = quer(n); [lisene_an(s, n * (hd - .1) + q * x + o * 0, n, 8.6, .5, .35, g) for x in xs]
        for x, y in zip(xs[:-1], xs[1:]):
            if n is Z: continue
            m = n * (hd - .12) + q * (x + y) / 2; s.feld([m - q * .35 + o * 4.2, m + q * .35 + o * 4.2, m + q * .35 + o * 6.9, m - q * .35 + o * 6.9], GLAS, 9, (.8, .9, 1), n, leucht=1.0, uv=lambda u, v, P: np.c_[u * .5, 1 - v]); ringstein(s, m, n, .42, 6.4, .8, True, ton=g, d=.2, vor=.1); [s.quader(m + q * sg * .44 + o * 5.3, o, q, (1.15, .10, .12), QUADER, g, .02) for sg in (-1, 1)]; s.quader(m + o * 4.1, q, o, (.65, .11, .18), QUADER, g * 1.05, .03)
    platte(bx + .1, bz + .1, 9.2, .35); platte(bx + .4, bz + .4, 9.55, .3); y0, y1 = 9.85, 17.2                                  # Säulenhalle
    koerper(5.3, 6.6, y0, y1); [saeule(s, x, z, y0, y1, .46) for z in (-8.6, 8.6) for x in np.linspace(-7.2, 7.2, 6)]; [saeule(s, x, z, y0, y1, .46) for x in (-7.2, 7.2) for z in np.linspace(-8.6, 8.6, 7)[1:-1]]
    for n, hd, hw in ((Z, 6.6, 5.3), (NZ, 6.6, 5.3), (X, 5.3, 6.6), (NX, 5.3, 6.6)):
        q = quer(n)
        for x in (-2.6, 0, 2.6): m = n * (hd + .03) + q * x; s.feld([m - q * .4 + o * 11.2, m + q * .4 + o * 11.2, m + q * .4 + o * 15, m - q * .4 + o * 15], GLAS, 9, (.8, .9, 1), n, leucht=1.0, uv=lambda u, v, P: np.c_[u * .5, 1 - v]); [s.quader(m + q * sg * .48 + o * 13.1, o, q, (2.0, .1, .1), QUADER, g, .02) for sg in (-1, 1)]; s.quader(m + o * 15.15, q, o, (.62, .16, .13), QUADER, g, .02)
    platte(8.0, 9.4, y1, .55, 1.0); platte(8.35, 9.75, y1 + .55, .28); s.feld([(-7.9, y1, 9.3), (7.9, y1, 9.3), (7.9, y1, -9.3), (-7.9, y1, -9.3)], QUADER, 2.6, g * .75, -O)
    for i in range(9): t = i / 9; hx, hz = 7.6 - 6.2 * t, 9.0 - 7.4 * t; y = y1 + .83 + i * .78; koerper(hx, hz, y, y + .78); s.feld([(-hx, y + .78, hz), (hx, y + .78, hz), (hx, y + .78, -hz), (-hx, y + .78, -hz)], QUADER, 9, g * 1.02, O)
    yt = y1 + .83 + 7.02; s.quader((0, yt + .35, 0), X, O, (1.0, .4, 1.1), QUADER, g, .05); rohr(s, (0, 0), .45, .3, yt + .7, yt + 1.4, QUADER, 10, 1, g); s.rund((0, yt + 1.3, 0), (0, yt + 1.75, 0), .35, 1.05, 12, LEINEN, (.20, .20, .21), False); s.rund((0, yt + 1.6, 0), (0, yt + 1.7, 0), .9, .8, 10, GLAS, (.9, .8, .6)); s.T[0][-1][6][:] = 2.4; s.T[0][-1][2][:] = .13
    [(s.quader((x * 7.75, y1 + 1.2, z * 9.15), X, O, (.4, .4, .4), QUADER, g, .04), rohr(s, (x * 7.75, z * 9.15), .3, .04, y1 + 1.6, y1 + 3.6, QUADER, 6, 1, g)) for x in (-1, 1) for z in (-1, 1)]; [(s.quader((x * 11.6, 1.0, z * 14.4), X, O, (.7, .6, .7), QUADER, g, .05), rohr(s, (x * 11.6, z * 14.4), .52, .30, 1.6, 5.4, QUADER, 4, 3, g, w0=math.pi / 4, w1=math.tau + math.pi / 4), rohr(s, (x * 11.6, z * 14.4), .30, .0, 5.4, 6.0, QUADER, 4, 1, g, w0=math.pi / 4, w1=math.tau + math.pi / 4)) for x in (-1, 1) for z in (-1, 1)]; return s
@plan
def kult(B):          # Schwurpfahl: verwachsener Stamm mit drei Gesichtern, Hörnern, Glocken und Gaben; steht in allen Tälern
    s = B(330, holz=(1, 1, 1)); t0 = np.array((.98, .92, .86)); prof = [(-.35, .46), (.0, .42), (.6, .33), (1.5, .30), (2.6, .33), (3.5, .28), (4.5, .32), (5.4, .26), (6.1, .22), (6.45, .05)]
    r_ = lambda y: float(np.interp(y, *zip(*prof)))
    def stamm(u, v): y = -.35 + v * 6.8; w = u * math.tau + .5 * math.sin(1.0) + y * .25; r = np.interp(y, *zip(*prof)) * (1 + .10 * np.sin(u * math.tau * 3 + y * 1.3) + .05 * np.sin(u * math.tau * 7 + y * 2)); return np.stack([np.sin(w) * r + .05 * np.sin(y * 1.1), y, np.cos(w) * r + .04 * np.cos(y * .9)], -1)
    s.gitter(stamm, 20, 34, MODER, None, t0, lambda u, v, P: np.c_[P[:, 1] / 1.25, u * 1.6], 0, None, lambda u, v, P: (1 - .35 * np.exp(-np.clip(P[:, 1], 0, 9) * 1.6) + fleck(s, P, 2.2) * .12)[:, None]); P, N = s.T[0][-1][:2]; m_ = np.c_[P[:, 0], 0 * P[:, 0], P[:, 2]]; s.T[0][-1][1] = N * np.where((N * m_).sum(1) < 0, -1, 1)[:, None]; s.T[0][-1][3] = s.richt(P, s.T[0][-1][1], s.T[0][-1][3])
    for y, g, auge in ((1.35, 1.0, 1.0), (3.05, 1.08, 1.0), (4.75, .98, 1.0)):          # Fratzen
        z = r_(y) + .02; c = v3(.05 * math.sin(y * 1.1), y, .04 * math.cos(y * .9) + z); s.quader(c + v3(0, .34 * g, .05), X, v3(0, 1, -.35), (.34 * g, .075, .12), MODER, t0 * 1.1, .03, .01)
        for x in (-1, 1): s.quader(c + v3(x * .145 * g, .19 * g, -.02), X, O, (.085, .06, .07), LEINEN, (.02, .018, .016), .02); e = c + v3(x * .145 * g, .185 * g, .035); s.quader(e, X, v3(-x * .3, 1, 0), (.045, .026, .02), GLAS, (1.1, .6, .25), .01); s.T[0][-1][6][:] = 2.4; s.T[0][-1][2][:] = .13; s.quader(c + v3(x * .26 * g, .0, -.03), O, v3(x, 0, .5), (.22, .06, .09), MODER, t0 * .95, .03, .01)
        s.quader(c + v3(0, .05, .07), v3(0, 1, -.35), X, (.17, .055, .075), MODER, t0 * 1.05, .025, .01); s.quader(c + v3(0, -.24, .0), X, O, (.21 * g, .10, .07), LEINEN, (.02, .018, .016), .03)
        s.quader(c + v3(0, -.38, .02), X, O, (.26 * g, .06, .09), MODER, t0 * 1.05, .025, .01)
    for x in (-1, 1):                                                                # Hörner
        p = [v3(x * .16, 5.75, .02), v3(x * .5, 5.98, .03), v3(x * .68, 6.35, .02), v3(x * .66, 6.78, -.03), v3(x * .5, 7.12, -.06)]; [s.rund(p[i], p[i + 1], .10 - i * .022, .10 - (i + 1) * .022, 8, LEINEN, (.62, .56, .46)) for i in range(4)]
        s.balken((x * .28, 3.95, .1), (x * .74, 4.25, .22), .09, .08, O, MODER, t0 * .9); s.rund((x * .70, 4.2, .21), (x * .70, 3.72, .21), .012, n=5, bild=LEINEN, ton=(.5, .4, .28)); s.rund((x * .70, 3.72, .21), (x * .70, 3.50, .21), .035, .095, 9, LEINEN, (.55, .40, .18)); s.rund((x * .70, 3.50, .21), (x * .70, 3.44, .21), .03, .03, 6, LEINEN, (.40, .30, .16))
    for y in (.75, 2.35, 4.05): rohr(s, (.05 * math.sin(y * 1.1), .04 * math.cos(y * .9)), r_(y) + .055, r_(y) + .055, y - .06, y + .06, REET, 14, 1, (.8, .66, .5), lambda u, v, P: np.ones((len(P), 1)))
    for i in range(9): w = i / 9 * 6.28 + .2; d = s.r.uniform(.52, .62); s.quader((math.sin(w) * d, .08, math.cos(w) * d * .9), (math.cos(w), s.r.uniform(-.1, .1), -math.sin(w)), O, (.17, .13, .12), STEIN, s.zufall(.2) * .9, .05, .02)
    for x, z, h in ((.42, .56, .22), (.30, .64, .14), (-.36, .60, .18), (-.46, .50, .11)): s.rund((x, .12, z), (x, .16 + h, z), .035, .03, 7, LEINEN, (.8, .74, .6)); s.rund((x, .16 + h, z), (x, .24 + h, z), .014, .003, 5, GLAS, (1.2, .8, .3), False); s.T[0][-1][6][:] = 2.4; s.T[0][-1][2][:] = .13
    s.quader((0, .17, .60), X, O, (.16, .05, .11), BRETT, None, .02); s.korb(0, .60, .22, (.62, .12, .08), .13); kraut(s, [(math.sin(i) * .7, math.cos(i) * .6) for i in range(12) if math.cos(i) < .4], .4); return s
# ── Trümmerfelder ──
def truemmer(s, R, h, holz, wand_=(), bild=STEIN, brand=False, berge=3, gasse=False):
    """Schutt eines eingestürzten Hauses auf der halben Breite R"""
    kt = KOHLE if brand else MORSCH; st = (.72, .70, .68) if brand else (.92, .92, .90); P = [(0, 0)] + [(math.cos(i * 2.4 + .6) * R * .52, math.sin(i * 2.4 + .6) * R * .5) for i in range(berge)]
    if gasse: P = [(0, -.42 * R)] + [q for q in P[1:] if abs(q[0]) > .3 * R]       # vorn bleibt der Weg zur Tür frei
    for i, (x, z) in enumerate(P): g = (.52 if i == 0 else .36) * R; hh = h * (.42 if i == 0 else .26); haufen(s, x, z, g, g * .9, hh, bild, np.array(st) * .62, 13, i + R); brocken(s, x, z, g, 20 if i == 0 else 13, .30, bild, hh * .45, st); truemmerholz(s, x, z, g * .7, holz, R * .42, hh * .6, kt, .18)
    brocken(s, 0, 0, R * .88, 22, .28, bild, 0, st); kraut(s, [(s.r.uniform(-R, R) * .85, s.r.uniform(-R, R) * .85) for _ in range(34)], .5)
    for a, b, oben, unten in wand_: zackwand(s, a, b, .6, zacken(s, oben, unten, 1.0), bild, st)
    return s
@plan
def destruct_brit_cc(B):
    s = truemmer(morsch(B(344, holz=MORSCH), .5), 10.2, 3.0, 7, (((-9.0, -7.8), (-2.6, -9.4), 4.6, 1.4), ((-9.3, -1.0), (-9.0, -7.8), 3.4, .7), ((9.0, -8.0), (4.2, -9.4), 3.2, .9), ((9.4, 5.0), (9.2, 1.0), 2.0, .6)), berge=5); dachrest(s, (3.4, 0, 2.0), -.7, 6.0, 3.6, 2.6, .38); s.schlot(-6.6, -7.2, -.5, 4.7, .65); return s
@plan
def destruct_iber_pieces(B): return truemmer(morsch(B(345, holz=MORSCH), .5), 8.6, 2.8, 4, (((-7.8, -7.4), (-1.0, -8.0), 3.6, 1.2), ((7.8, -4.0), (7.4, -7.6), 2.8, .8), ((-8.0, 1.0), (-7.8, -7.4), 2.6, .7)), QUADER, berge=4, gasse=True)
@plan
def destruct_gaul_civic_center(B):  # ausgebrannte Kapelle: Giebelwand mit Spitzbogenfenster, Schutt im Schiff, Mittelgang frei
    s = morsch(B(346, holz=KOHLE), .5); st = (.74, .72, .70); zackwand(s, (6.2, -7.2), (-6.2, -7.2), .75, lambda t: round((2.9 + 2.3 * (1 - abs(t - .5) * 2.2)) / .2) * .2, ton=st, luecken=((.43, .57, 1.5, 3.6),)); zackwand(s, (-6.2, -7.0), (-6.2, 6.4), .7, zacken(s, 3.4, 1.0, 1.6), ton=st); zackwand(s, (6.2, 6.4), (6.2, -7.0), .7, zacken(s, 3.8, .8, 1.4), ton=st); zackwand(s, (-6.2, 6.4), (-1.5, 6.4), .7, lambda t: round((1.0 + 2.4 * t) / .25) * .25, ton=st); zackwand(s, (1.5, 6.4), (6.2, 6.4), .7, lambda t: round((3.2 - 2.0 * t) / .25) * .25, ton=st)
    for z in (6.76, 6.04): ringstein(s, (0, z), Z if z > 6.4 else NZ, 1.3, 2.4, 1.4, True, STEIN, st, .34)
    for x, z in ((-3.4, -3.6), (3.4, -3.4), (-3.4, 1.0), (3.5, 1.4)): haufen(s, x, z, 1.9, 1.8, .9, STEIN, (.42, .40, .38), 11, x + z); brocken(s, x, z, 1.9, 12, .28, STEIN, .3, st); truemmerholz(s, x, z, 1.1, 4, 2.6, .5, KOHLE, .18)
    for i, z in enumerate((-5.2, -2.6, .2, 2.8)): s.balken((-5.9, 2.4, z), (-1.6 - i * .3, .2, z + .6), .22, .22, O, MODER, KOHLE); i % 2 or s.balken((5.9, 2.8, z), (1.9, .15, z - .4), .22, .22, O, MODER, KOHLE)
    [s.rund((x, -.3, 8.3), (x + .1, 1.6, 8.3), .3, .22, 9, STEIN, (.85, .86, .84)) for x in (-3.4, 3.4)]; s.rund((-6.4, .3, 8.4), (-4.4, .25, 9.0), .27, .24, 9, STEIN, (.85, .86, .84)); kraut(s, rand(-6.5, 6.5, -7.6, 6.7, 60, s.r), .5); return s
def dachrest(s, m, w, b, t, first, kipp):
    """abgerutschtes Dachstück, liegt schräg im Schutt"""
    ab = len(s.T[0]); altdach(s, (0, 0), b, t * 1.6, 0, first, 'x', .3, .25, loecher(s, (1, -1.2, 1.4, 1.2, .9), (-1, .9, 1.2, 1.1, .8)), moos=.7, boden=False); c, q = math.cos(w), math.sin(w); ck, sk = math.cos(kipp), math.sin(kipp)
    R1 = np.array([[1, 0, 0], [0, ck, -sk], [0, sk, ck]]); R2 = np.array([[c, 0, q], [0, 1, 0], [-q, 0, c]]); R3 = np.array([[math.cos(.16), -math.sin(.16), 0], [math.sin(.16), math.cos(.16), 0], [0, 0, 1]]); M = R2 @ R1 @ R3
    for t_ in s.T[0][ab:]: t_[0] = t_[0] @ M.T + np.asarray(m, float) + O * .7; t_[1] = t_[1] @ M.T
