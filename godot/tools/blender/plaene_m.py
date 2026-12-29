"""Mauern, Tore, Türme und Burgen. mauer… = grauer Quader mit Zinnen und Wehrgang, imauer… = dunkler Stein mit Eisenbeschlag.
Mauerstücke laufen an den Enden als flache Kerbe zusammen: überlappende Nachbarn durchdringen sich, statt zu flackern"""
import math, numpy as np
from bauplaene import plan, CREME, KALK, OCKER, DUNKEL, WARM, GRAU
from bauteile import *
SAND = (1.12, 1.08, 1.0); ROT = (.36, .085, .075); SCHIEFER = (.62, .70, .84); BASALT = (.56, .59, .68); STAHL = (.21, .225, .26); BLAU = (.10, .16, .32)
def mauerzug(s, x0, x1, prof, gang, brust, ton=None, enden='lr', seg=2.2, tf=None, bild=QUADER):
    """Mauer längs x. prof = [(y, halbe Dicke), ...]; gang = Höhe des Wehrgangs"""
    seg *= 2.1 if s.grob else 1; K = KACHEL[bild]; n = max(2, round((x1 - x0) / seg)); xs = np.unique(np.r_[np.linspace(x0, x1, n + 1), [x0 + .28] if 'l' in enden else [], [x1 - .28] if 'r' in enden else []]); ys = np.array([p[0] for p in prof]); zs = np.array([p[1] for p in prof]); l = np.r_[0, np.cumsum(np.hypot(np.diff(ys), np.diff(zs)))]; tf = tf or dreck(s, moos=.1); m = len(ys)
    ein = np.array([.09 if ('l' in enden and x <= x0 + 1e-6) or ('r' in enden and x >= x1 - 1e-6) else 0 for x in xs])
    for sg in (-1, 1):
        P = np.array([[x, y, sg * (z - e)] for y, z in zip(ys, zs) for x, e in zip(xs, ein)]); N = np.array([einheit([0, -(zs[min(i + 1, m - 1)] - zs[max(i - 1, 0)]) / max(.1, ys[min(i + 1, m - 1)] - ys[max(i - 1, 0)]), sg]) for i in range(m) for _ in xs]); k = len(xs); i = (np.arange(m - 1)[:, None] * k + np.arange(k - 1)[None]).ravel(); F = np.concatenate([np.c_[i, i + 1, i + k + 1], np.c_[i, i + k + 1, i + k]]); U = np.c_[P[:, 0] / K * sg + .2, -np.repeat(l, k) / K]; s.dazu(P, N, U, s.richt(P, N, F), bild, tf(None, None, P) * (1 if ton is None else np.asarray(ton)))
    P = np.array([[x, gang - e, z] for z in (-zs[-1], zs[-1]) for x, e in zip(xs, ein)]); k = len(xs); i = np.arange(k - 1); F = np.concatenate([np.c_[i, i + 1, i + k + 1], np.c_[i, i + k + 1, i + k]]); N = np.tile(O, (len(P), 1)); s.dazu(P, N, P[:, [0, 2]] / K, s.richt(P, N, F), bild, np.asarray(ton if ton is not None else (1, 1, 1)) * .9)
    for x, sg, w in ((x0, -1, 'l'), (x1, 1, 'r')):          # Stirnseiten
        for i in range(m - 1): d = .09 if w in enden else 0; s.feld([v3(x, ys[i], -zs[i] + d), v3(x, ys[i], zs[i] - d), v3(x, ys[i + 1], zs[i + 1] - d), v3(x, ys[i + 1], -zs[i + 1] + d)], bild, 9, ton, (sg, 0, 0), dreck(s), uv=lambda u, v, P: np.c_[P[:, 2] / K, -P[:, 1] / K])
def sims(s, x0, x1, y, z, hoch=.12, vor=.10, ton=None, bild=QUADER, stueck=1.6):
    """Gesims auf beiden Seiten"""
    k = 1 if s.grob else max(1, round((x1 - x0) / stueck)); g = (x1 - x0) / k; ton = np.asarray(ton if ton is not None else (1, 1, 1), float) * 1.1
    for sg in (-1, 1):
        for i in range(k): s.quader((x0 + g * (i + .5), y, sg * (z + vor - .16)), X, O, (g / 2 - .004, hoch, .16), bild, ton * s.zufall(.06), .03, .004, '-z' if sg > 0 else '+z')
def lisene(s, x, prof, b=.5, vor=.22, ton=None, bild=QUADER, oben=None):
    """Mauerpfeiler, folgt dem Anlauf"""
    ton = np.asarray(ton if ton is not None else (1, 1, 1), float); K = KACHEL[bild]
    if s.grob: prof = [prof[0], prof[-3], prof[-1]]
    for sg in (-1, 1):
        for (ya, za), (yb, zb) in zip(prof[:-1], prof[1:]):
            a, c = v3(x - b, ya, sg * (za + vor)), v3(x + b, ya, sg * (za + vor)); d, e = v3(x + b, yb, sg * (zb + vor)), v3(x - b, yb, sg * (zb + vor)); s.feld([a, c, d, e], bild, 1.4, ton, (0, 0, sg), dreck(s), uv=lambda u, v, P: np.c_[P[:, 0] / K, -P[:, 1] / K])
            for k, (p, q) in ((-1, (a, e)), (1, (c, d))): s.feld([p - Z * sg * vor * 1.1, p, q, q - Z * sg * vor * 1.1], bild, 1.4, ton * .95, (k, 0, 0), dreck(s), uv=lambda u, v, P: np.c_[P[:, 2] / K, -P[:, 1] / K])
        y, z = prof[-1]; s.quader((x, y + .02, sg * (z + vor * .45)), X, O, (b + .06, .10, vor * .75), bild, ton * 1.1, .03)
MP = [(-5., 3.05), (0, 2.95), (1.6, 2.62), (3.6, 2.25), (6.1, 2.05)]
@plan
def mauer(B):         # Stadt- und Burgmauer, 27 m
    s = B(200, stein=SAND); L = 13.5; mauerzug(s, -L, L, MP, 6.1, 0); sims(s, -L + .3, L - .3, 6.12, 2.05, .13, .14)
    for sg in (-1, 1): n = v3(0, 0, sg); zinnen(s, (-L + .3, sg * 2.12), (L - .3, sg * 2.12), n, 6.24, .85, .95, .45, 1.35, .9, rand=.05); [scharte(s, (x, 3.4, sg * 2.31), n, 1.2) for x in (-6.7, 0, 6.7)]
    for x in (-L + .75, -4.5, 4.5, L - .75): lisene(s, x, MP, .55, .24)
    if not s.grob:
        for sg in (-1, 1):
            n = v3(0, 0, sg)
            for x in np.arange(-L + .6, L - .3, .9): stein_(s, (x, 5.86, sg * 2.16), n, (.16, .12, .12), QUADER, s.zufall(.1))
            for y0, z in ((.4, 2.88), (2.0, 2.56), (3.6, 2.27), (4.8, 2.17)): bossen(s, (-L + 1.5, sg * z), (L - 1.5, sg * z), n, y0, y0 + .5, 5)
            for x in s.g.uniform(-L + 1, L - 1, 9): s.quader((x, .06, sg * 3.05), (1, 0, s.r.uniform(-.4, .4)), O, (s.r.uniform(.18, .4), s.r.uniform(.12, .22), .2), QUADER, s.zufall(.2), .06, .03)
    return s
def hipdach(s, m, bx, bz, y, h, ue=.5, first=.0, bild=SCHINDEL, ton=(1, 1, 1)):
    """Walmdach über dem Rechteck bx x bz (halbe Maße), First längs x mit halber Länge first"""
    c = v3(m[0], y, m[1]); a, b = bx + ue, bz + ue; u0 = -ue * h / bz * .55; K = KACHEL[bild]; f = first; E = [v3(-a, u0, b), v3(a, u0, b), v3(a, u0, -b), v3(-a, u0, -b)]; G = [v3(-f, h, 0), v3(f, h, 0)]
    for p0, p1, g0, g1, n in ((E[0], E[1], G[0], G[1], Z), (E[1], E[2], G[1], G[1], X), (E[2], E[3], G[1], G[0], NZ), (E[3], E[0], G[0], G[0], NX)):
        q = quer(n); g = lambda u, v: c + (p0 * ((1 - u) * (1 - v))[:, None] + p1 * (u * (1 - v))[:, None] + g0 * ((1 - u) * v)[:, None] + g1 * (u * v)[:, None]) - O * (.30 * np.sin(v * math.pi) * (1 - v * .4))[:, None]; l = np.linalg.norm((g0 + g1 - p0 - p1) / 2); s.gitter(g, max(6, round(a * 2 / .7)), 8, bild, None, ton, lambda u, v, P: np.c_[P @ q / K, -v * l / K], 0, n + O, lambda u, v, P: (1 + fleck(s, P, .8) * .10 - .15 * (v < .02))[:, None])
        s.balken(c + p0, c + p1, .16, .10, O, ton=(.7, .65, .6))
        for r0, r1 in ((p0, g0),):
            P = [c + r0 + (r1 - r0) * t - O * (.30 * math.sin(t * math.pi) * (1 - t * .4)) + O * .03 for t in (0, .33, .66, 1)]
            for i in range(3): s.balken(P[i], P[i + 1], .18, .07, O, bild, np.asarray(ton) * .85)
    if f > .1: s.balken(c + G[0] - X * .1 + O * .03, c + G[1] + X * .1 + O * .03, .26, .10, O, bild, np.asarray(ton) * .85)
    s.feld([c + E[0] + O * .01, c + E[1] + O * .01, c + E[2] + O * .01, c + E[3] + O * .01], BRETT, 9, (.42, .38, .35), -O)
    for x in ({-f, f} if f > .1 else {0}): s.rund(c + v3(x, h - .1, 0), c + v3(x, h + .65, 0), .05, .012, 6, LEINEN, EISEN)
def wehrgeschoss(s, m, bx, bz, y, h, ton=(1, 1, 1), fach=PUTZ, fenster=1):
    """hölzerner Aufbau aus Fachwerk mit Luken"""
    x0, x1, z0, z1 = m[0] - bx, m[0] + bx, m[1] - bz, m[1] + bz; F = lambda t: (t, 'f', dict(w=.5, h=.62, laden=0, y=.58))
    for a, b, n, L in (((x0, z1), (x1, z1), Z, bx), ((x1, z0), (x0, z0), NZ, bx), ((x0, z0), (x0, z1), NX, bz), ((x1, z1), (x1, z0), X, bz)): k = max(1, round(L * 2 / 2.6)); s.fachwerk(a, b, n, y, h, None, [F((i + .5) / k) for i in range(k)] if fenster else (), (.34,), bild=fach)
@plan
def mauertor_auf(B):  # Torhaus mit weitem Rundbogen, Flügel offen, Fallgitter hochgezogen
    s = B(201, CREME, DUNKEL, stein=SAND); L = 13.5; a = 4.25; W = 7.3; T = 3.25; kf, st = 3.3, 3.5; H = 9.4
    for sg in (-1, 1): x0, x1 = sorted((sg * (W - .2), sg * L)); mauerzug(s, x0, x1, MP, 6.1, 0, enden='l' if sg < 0 else 'r'); e0, e1 = (x0 + .3, x1) if sg < 0 else (x0, x1 - .3); sims(s, e0, e1, 6.12, 2.05, .13, .14); [zinnen(s, (e0, k * 2.12), (e1, k * 2.12), (0, 0, k), 6.24, .85, .95, .45, 1.35, .9, rand=.05) for k in (-1, 1)]; lisene(s, sg * (L - .75), MP, .55, .24); [scharte(s, (sg * 10.2, 3.4, k * 2.31), (0, 0, k), 1.2) for k in (-1, 1)]
    for sg in (-1, 1):
        n = v3(0, 0, sg); bogenwand(s, (0, sg * T), n, W, -5, H, a, kf, st); tunnel(s, (0, sg * T), n, T, -5, a, kf, st); wand(s, (sg * W, sg * T), (sg * W, -sg * T), -5, H, (sg, 0, 0)); kragsteine(s, (-W, sg * T), (W, sg * T), n, H, .42, 1.0)
        for x in (-1, 1): ecksteine(s, (x * W, sg * T), (x, 0, 0), n, -.2, H - .4); scharte(s, (x * 5.75, 4.4, sg * (T + .02)), n, 1.2); bossen(s, (x * W, sg * T), (x * (a + .3), sg * T), n, .8, 8, 7); s.banner((x * 5.75, 8.6, sg * (T + .05)), n, ROT, 1.0, 2.9); s.laterne((x * 5.0, 2.9, sg * (T + .1)), n)
        s.quader((0, H + .12, sg * (T + .12)), X, O, (W + .35, .14, .34), QUADER, (1.1, 1.1, 1.1), .03, 0, ''); zinnen(s, (-W - .3, sg * (T + .4)), (W + .3, sg * (T + .4)), n, H + .24, .6, .8, .4, 1.2, .85); zinnen(s, (sg * (W + .3), sg * T), (sg * (W + .3), -sg * T), (sg, 0, 0), H + .24, .6, .8, .4, 1.2, .85); s.quader((sg * (W + .1), H + .12, 0), Z, O, (T, .14, .25), QUADER, (1.1, 1.1, 1.1), .03)
        for x in (-1, 1):                                # offene Torflügel an der Leibung
            if sg > 0:
                b = 6 if not s.grob else 1
                for i in range(b): s.quader((x * (a - .10), 2.3, 2.95 - (i + .5) * 3.7 / b), O, Z, (2.3, 1.85 / b - .006, .05), BRETT, s.zufall(.1) * .75, .012, .004)
                for y in (.8, 2.3, 3.8): band(s, (x * (a - .15), y, 2.9), (x * (a - .15), y, -.65), (-x, 0, 0), .17, .018, .4)
    s.feld([(-W, H + .1, T), (W, H + .1, T), (W, H + .1, -T), (-W, H + .1, -T)], QUADER, 2, None, O)
    for x in np.arange(-3.6, 3.7, .6): y = kf + st * math.sqrt(1 - (x / a) ** 2); s.quader((x, y + .15 - .5, 1.7), O, X, (.65, .045, .035), LEINEN, EISEN, .01); s.rund((x, y - .95, 1.7), (x, y - 1.2, 1.7), .055, .004, 5, LEINEN, EISEN, False)      # Spitzen des Fallgitters
    for y in (5.75, 6.3): w = a * math.sqrt(max(0, 1 - ((y - kf) / st) ** 2)); s.quader((0, y, 1.7), X, O, (w, .05, .045), LEINEN, EISEN, .01)
    wehrgeschoss(s, (0, 0), 4.6, 2.05, H + .1, 2.1); hipdach(s, (0, 0), 4.6, 2.05, H + 2.15, 1.95, .75, 2.9, ton=SCHIEFER); return s
def viereckturm(s, m, prof, ton=None, bild=QUADER, ecken=True, zu=None):
    """Mantel eines viereckigen Turms, prof = [(y, halbe Breite), ...]"""
    for n in RINGS:
        q = quer(n); c = v3(m[0], 0, m[1])
        for (ya, ra), (yb, rb) in zip(prof[:-1], prof[1:]): K = KACHEL[bild]; s.feld([c - q * ra + n * ra + O * ya, c + q * ra + n * ra + O * ya, c + q * rb + n * rb + O * yb, c - q * rb + n * rb + O * yb], bild, .95, ton, n, dreck(s, moos=.1), uv=lambda u, v, P: np.c_[P @ q / K + .1, -P[:, 1] / K])
        if ecken:
            for (ya, ra), (yb, rb) in zip(prof[:-1], prof[1:]):
                if yb > .5: y0 = max(ya, -.2); r0 = ra + (rb - ra) * (y0 - ya) / (yb - ya); p = c + (n + q) * r0; ecksteine(s, (p[0], p[2]), n, q, y0, yb, bild, ton, r0 - rb)
def kranz(s, m, r, y, brust=.6, hoch=.8, dick=.4, breit=1.1, luecke=.75, ton=None, aus=.42, platte=True, krag=True, bild=QUADER, tond=None, spitze=False):
    """auskragender Zinnenkranz eines viereckigen Turms, r = halbe Breite des Schafts"""
    R = r + aus; tt = np.asarray(ton if ton is not None else (1, 1, 1), float); c = v3(m[0], 0, m[1])
    for i, n in enumerate(RINGS):
        q = quer(n); e = lambda a, b: (m[0] + n[0] * a + q[0] * b, m[1] + n[2] * a + q[2] * b)
        if krag: kragsteine(s, e(r, -r), e(r, r), n, y, aus, .85, bild, ton)
        k = R if i % 2 == 0 else R - dick; s.quader(c + n * (R - .3) + O * (y + .11), q, O, (R if i % 2 == 0 else R - .6, .12, .30), bild, tt * 1.08, .03); zinnen(s, e(R, -k), e(R, k), n, y + .22, brust, hoch, dick, breit, luecke, bild, ton, tond=tond, spitze=spitze)
    if platte: s.feld([c + v3(-R + .3, y + .18, R - .3), c + v3(R - .3, y + .18, R - .3), c + v3(R - .3, y + .18, -R + .3), c + v3(-R + .3, y + .18, -R + .3)], bild, 9, tt * .9, O)
@plan
def mauerturm(B):     # Eckturm mit Anlauf, Zinnenkranz und Schieferhelm
    s = B(202, CREME, DUNKEL, stein=SAND); viereckturm(s, (0, 0), [(-4.3, 4.0), (0, 3.9), (3.2, 3.35), (8.9, 3.1)]); kranz(s, (0, 0), 3.1, 8.9)
    for n in RINGS: q = quer(n); scharte(s, n * 3.27 + O * 5.0, n, 1.2); scharte(s, n * 3.16 + O * 7.6, n, .8); bossen(s, *[(p[0], p[2]) for p in (n * 3.27 - q * 3, n * 3.27 + q * 3)], n, 3.3, 8, 7); s.quader(n * 3.33 + O * 3.25, q, O, (3.45, .12, .16), QUADER, (1.1, 1.1, 1.1), .03)
    s.banner((1.5, 8.2, 3.16), Z, ROT, .9, 2.8); s.banner((-1.5, 8.2, -3.16), NZ, ROT, .9, 2.8); wehrgeschoss(s, (0, 0), 2.25, 2.25, 9.05, 2.35); hipdach(s, (0, 0), 2.25, 2.25, 11.45, 2.9, .65, 0, ton=SCHIEFER); return s
IP = [(-9., 2.95), (0, 2.75), (1.3, 2.45), (6.0, 2.2)]
def eisenmauer(s, x0, x1, enden, seg=2.4):
    mauerzug(s, x0, x1, IP, 6.0, 0, BASALT, enden, seg); a = x0 + (.3 if 'l' in enden else 0); b = x1 - (.3 if 'r' in enden else 0); sims(s, a, b, 6.05, 2.2, .15, .16, BASALT)
    for sg in (-1, 1):
        n = v3(0, 0, sg); zinnen(s, (a, sg * 2.28), (b, sg * 2.28), n, 6.2, .85, .95, .5, 1.7, .8, ton=BASALT, tond=STAHL, rand=.05, spitze=True)
        for y, z in ((1.42, 2.45), (4.6, 2.29)): band(s, (a, y, sg * (z - .005)), (b, y, sg * (z - .005)), n, .26, .03, 1.7, STAHL)
def eisenpfeiler(s, x):
    """Strebepfeiler mit Eisenschuh und Dorn"""
    lisene(s, x, [(-9, 2.95), (0, 2.75), (1.3, 2.45), (5.3, 2.23)], .48, .42, BASALT)
    for sg in (-1, 1):
        n = v3(0, 0, sg); t = (np.array(STAHL)); s.quader((x, .75, sg * 3.02), X, O + n * -.22, (.56, .80, .05), LEINEN, t, .015); s.quader((x, 5.0, sg * 2.67), X, O, (.55, .22, .05), LEINEN, t, .015); s.quader((x, 5.42, sg * 2.45), X, O, (.55, .16, .30), LEINEN, t, .04)
        if not s.grob: s.rund((x, 5.5, sg * 2.5), (x, 6.0, sg * 2.62), .10, .01, 6, LEINEN, t); [s.rund((x + a * .42, y, sg * z), (x + a * .42, y, sg * (z + .05)), .045, .02, 5, LEINEN, t * 1.6) for a in (-1, 1) for y, z in ((.25, 3.14), (1.3, 2.92))]
@plan
def imauer(B):        # Eisenmauer, 26 m
    s = B(203); L = 13.0; eisenmauer(s, -L, L, 'lr')
    for x in (-L + .85, -4.2, 4.2, L - .85): eisenpfeiler(s, x)
    for sg in (-1, 1):
        n = v3(0, 0, sg); [scharte(s, (x, 3.1, sg * 2.36), n, 1.3, .15, ton=np.array(BASALT)) for x in (-8.2, 0, 8.2)]
        for y0, z in ((1.7, 2.43), (3.4, 2.34)): bossen(s, (-L + 1.5, sg * z), (L - 1.5, sg * z), n, y0, y0 + .5, 4, ton=BASALT)
    return s
@plan
def imauertor_auf(B): # zwei Rundtürme, weiter Bogen, Eisengitter hochgezogen
    s = B(204, CREME, DUNKEL); a = 6.45; R = 3.05; cx = 9.75; kf, st = 2.6, 3.7; T = 2.15; H = 8.0
    for sg in (-1, 1):
        n = v3(0, 0, sg); bogenwand(s, (0, sg * T), n, cx - .4, -1, H, a, kf, st, ton=BASALT); tunnel(s, (0, sg * T), n, T, -3, a, kf, st, ton=BASALT); s.quader((0, H + .1, sg * (T + .02)), X, O, (cx - R + .5, .13, .24), QUADER, np.array(BASALT) * 1.1, .03); kragsteine(s, (-6.6, sg * T), (6.6, sg * T), n, H, .3, .95, ton=BASALT); zinnen(s, (-7.0, sg * (T + .26)), (7.0, sg * (T + .26)), n, H + .2, .75, .9, .45, 1.6, .8, ton=BASALT, tond=STAHL, spitze=True); band(s, (-6.8, 7.3, sg * T), (6.8, 7.3, sg * T), n, .28, .035, .6, STAHL); s.banner((0, 7.2, sg * (T + .1)), n, (.20, .20, .23), 1.3, 1.5)
        m = (sg * cx, 0); rohr(s, m, R + .35, R, -3, 1.5, n=24, nv=3, ton=BASALT); rohr(s, m, R, R - .12, 1.5, 10.8, n=24, nv=7, ton=BASALT); rohr(s, m, R - .1, R + .22, 10.6, 11.2, n=24, nv=1, ton=np.array(BASALT) * 1.05); scheibe(s, m, R + .1, 11.25, ton=BASALT); ringzinnen(s, m, R + .22, 11.2, 9, .85, 1.0, .45, ton=BASALT, tond=STAHL, spitze=True)
        for y, r in ((1.55, R + .03), (5.2, R - .03), (9.6, R - .09)): rohr(s, m, r + .045, r + .045, y - .15, y + .15, LEINEN, 24, 1, STAHL, lambda u, v, P: np.ones((len(P), 1))); [s.rund(v3(m[0], y, m[1]) + v3(math.sin(w), 0, math.cos(w)) * (r + .03), v3(m[0], y, m[1]) + v3(math.sin(w), 0, math.cos(w)) * (r + .085), .05, .02, 6, LEINEN, np.array(STAHL) * 1.6) for w in np.arange(0, 6.28, .42) if not s.grob]
        for k in (-1, 1): scharte(s, (sg * cx, 3.6, k * (R - .01)), (0, 0, k), 1.3, ton=np.array(BASALT)); scharte(s, (sg * cx, 7.6, k * (R - .07)), (0, 0, k), 1.3, ton=np.array(BASALT)); feuerschale(s, (sg * 7.35, 0, k * 3.05) if 0 else (sg * (cx + .0), 0, k * (R + .75)), .34, 1.0, ton=BASALT) if 0 else None; s.laterne((sg * (cx - 1.55), 3.1, k * (R - .42)), (0, 0, k))
    s.feld([(-7, H + .12, T), (7, H + .12, T), (7, H + .12, -T), (-7, H + .12, -T)], QUADER, 3, np.array(BASALT) * .9, O)
    for x in np.arange(-5.6, 5.7, .8): y = kf + st * math.sqrt(1 - (x / a) ** 2); s.quader((x, y - .35, .5), O, X, (.75, .06, .05), LEINEN, STAHL, .012); s.rund((x, y - 1.05, .5), (x, y - 1.4, .5), .075, .005, 5, LEINEN, STAHL, False)
    for y in (4.6, 5.4): w = a * math.sqrt(1 - ((y - kf) / st) ** 2); s.quader((0, y, .5), X, O, (w, .07, .06), LEINEN, STAHL, .012)
    return s
@plan
def holzturm(B):      # hölzerner Wachturm auf Steinfuß, Tür vorn
    s = B(205, CREME, DUNKEL, stein=(1.0, .98, .94)); a = 2.15; o = O; h = 6.7; b = 2.3
    for n in RINGS:
        q = quer(n); e = lambda x, z: (n[0] * z + q[0] * x, n[2] * z + q[2] * x); s.sockel(e(-a, a), e(a, a), n, 1.1, -7.3)
        wand(s, e(-a + .1, a - .12), e(a - .1, a - .12), 1.0, h, n, BRETT, 1.2, (.80, .74, .68), lambda u, v, P: (1 + fleck(s, P, 1.2) * .12)[:, None], .25)
        for x in (-1, 1): s.balken(q * x * (a - .02) + n * (a - .02) + o * .9, q * x * (a - .28) + n * (a - .28) + o * (h + .1), .30, .30, n) if x > 0 else None
        for y in (1.2, 3.1, 4.9, h - .1): r = a - .02 - .26 * (y - .9) / (h - .8); s.balken(-q * r + n * r + o * y, q * r + n * r + o * y, .22, .2, n)
        for (y0, y1) in ((3.1, 4.9), (4.9, h - .1)) + (((1.2, 3.1),) if n is not Z else ()):
            r0, r1 = (a - .02 - .26 * (y - .9) / (h - .8) for y in (y0, y1)); s.balken(-q * r0 + n * (r0 + .03) + o * y0, q * r1 + n * (r1 + .03) + o * y1, .15, .10, n); s.balken(q * r0 + n * (r0 + .06) + o * y0, -q * r1 + n * (r1 + .06) + o * y1, .15, .08, n)
        for x in (-1.6, -.55, .55, 1.6): s.balken(q * x + n * (a - .5) + o * (h - .55), q * x + n * (b + .1) + o * (h + .1), .15, .15, q)
        k = 1 if s.grob else 11                                             # Brüstung aus Bohlen
        for i in range(k): s.quader(q * (-b + (i + .5) * 2 * b / k) + n * b + o * (h + .75), o, q, (.55 + s.r.uniform(-.05, .05), b / k - .008, .035), BRETT, s.zufall(.14) * .9, .01, .004)
        s.balken(-q * b + n * (b + .02) + o * (h + 1.32), q * b + n * (b + .02) + o * (h + 1.32), .14, .16, o); s.balken((q + n) * (b - .05) + o * h, (q + n) * (b - .05) + o * (h + 2.55), .2, .2, n); s.balken((q + n) * (b - .05) + o * (h + 1.9), q * (b - .75) + n * (b - .05) + o * (h + 2.5), .12, .12, n); s.balken(-q * (b + .1) + n * (b - .05) + o * (h + 2.55), q * (b + .1) + n * (b - .05) + o * (h + 2.55), .2, .2, n)
    s.quader((0, h + .12, 0), X, O, (b + .05, .08, b + .05), BRETT, (.9, .85, .8), .02); s.tuer((0, .25, a + .10), Z, .9, 1.9, 1); hipdach(s, (0, 0), b, b, h + 2.65, 1.7, .32, 0); s.laterne((.0, h + 2.4, b - .1), Z); s.banner((1.3, h - .35, b - .2), Z, ROT, .7, 1.7); s.fenster((0, 4.1, -a + .2), NZ, .5, .6, 0); return s
@plan
def burg(B):          # Ritterburg: Ringmauer, vier Ecktürme, Doppelturmtor, Palas und Bergfried
    s = B(206, KALK, DUNKEL, stein=SAND); s.fasemin = .13; r = 9.0; h = 6.2; R = 2.15; t = 1.1; o = O
    for n in RINGS:
        q = quer(n); e = lambda x, z: (n[0] * z + q[0] * x, n[2] * z + q[2] * x)
        if n is Z:
            for g in (-1, 1): p0, p1 = sorted((g * 4.6, g * (r - 1))); wand(s, e(p0, r), e(p1, r), -5.9, h, n); s.grob or wand(s, e(p1, r - t), e(p0, r - t), 0, h, -n, ton=(.9, .9, .9)); zinnen(s, e(p0, r + .12), e(p1, r + .12), n, h, .75, .85, .42, 1.1, .75); kragsteine(s, e(p0, r), e(p1, r), n, h, .2, .8)
        else: wand(s, e(-r + 1, r), e(r - 1, r), -5.9, h, n); s.grob or wand(s, e(r - 1, r - t), e(-r + 1, r - t), 0, h, -n, ton=(.9, .9, .9)); zinnen(s, e(-r + 1.6, r + .12), e(r - 1.6, r + .12), n, h, .75, .85, .42, 1.1, .75); kragsteine(s, e(-r + 1.6, r), e(r - 1.6, r), n, h, .2, .8); [scharte(s, n * r + q * x + o * 3.6, n, 1.2) for x in (-4.5, 0, 4.5)]; bossen(s, e(-r + 2, r), e(r - 2, r), n, .5, 5.5, 12)
        s.feld([n * r - q * r + o * h, n * r + q * r + o * h, n * (r - t) + q * r + o * h, n * (r - t) - q * r + o * h], QUADER, 3, (.9, .9, .9), O)
    for i, (x, z) in enumerate(((-1, 1), (1, 1), (1, -1), (-1, -1))):
        m = (x * r, z * r); hh = 8.6 if z > 0 else 9.8; nr = 14 if s.grob else 18; rohr(s, m, R + .35, R, -5.9, 1.6, n=nr, nv=4); rohr(s, m, R, R - .1, 1.6, hh, n=nr, nv=5); rohr(s, m, R - .1, R + .15, hh - .45, hh, n=nr, nv=1); d = einheit((x, 0, z))
        if z > 0: scheibe(s, m, R, hh + .02, n=12); ringzinnen(s, m, R + .15, hh, 8)
        else: rohr(s, m, R + .15, R + .15, hh, hh + .12, n=nr, nv=1); rohr(s, m, R - .15, R - .15, hh, hh + 1.3, PUTZ, nr, 1); [s.fenster(v3(m[0], hh + .7, m[1]) + v3(math.sin(w), 0, math.cos(w)) * (R - .13), (math.sin(w), 0, math.cos(w)), .4, .55, 0) for w in (math.atan2(x, z) - 1.0, math.atan2(x, z), math.atan2(x, z) + 1.0)]; kegel(s, m, R + .5, hh + 1.15, hh + 4.7, ton=SCHIEFER)
        for y in (3.2, 6.6): scharte(s, v3(m[0], y, m[1]) + d * (R - .04), d, 1.1)
    a = 1.75; zt = r + 1.3; kf, st = 2.4, 1.75                                    # Torhaus
    bogenwand(s, (0, zt), Z, 2.4, -5.9, 7.2, a, kf, st); tunnel(s, (0, zt), Z, .9, -5.9, a, kf, st); s.tor((0, .02, zt - .85), Z, a * 2 - .44, 3.2); s.feld([(-a, 3.2, zt - .87), (a, 3.2, zt - .87), (a, 4.2, zt - .87), (-a, 4.2, zt - .87)], BRETT, 9, (.6, .55, .5), Z); zinnen(s, (-2.4, zt + .12), (2.4, zt + .12), Z, 7.2, .6, .75, .4, 1.0, .7); kragsteine(s, (-2.4, zt), (2.4, zt), Z, 7.2, .2, .7); s.feld([(-2.4, 7.2, zt), (2.4, 7.2, zt), (2.4, 7.2, r - 1.6), (-2.4, 7.2, r - 1.6)], QUADER, 9, None, O); wand(s, (2.4, r - 1.6), (-2.4, r - 1.6), 0, 7.8, NZ); s.fenster((0, 5.6, zt + .02), Z, .7, 1.0, 0)
    for g in (-1, 1): m = (g * 3.35, zt - .55); rohr(s, m, 1.75, 1.5, -5.9, 1.6, n=16, nv=4); rohr(s, m, 1.5, 1.42, 1.6, 8.8, n=16, nv=5); rohr(s, m, 1.42, 1.62, 8.4, 8.8, n=16, nv=1); scheibe(s, m, 1.5, 8.82, n=10); ringzinnen(s, m, 1.62, 8.8, 7, .55, .75, .32); scharte(s, (m[0], 3.4, m[1] + 1.48), Z, 1.1); scharte(s, (m[0], 6.6, m[1] + 1.44), Z, .9); s.banner((m[0], 6.0, m[1] + 1.45), Z, BLAU, .75, 2.0) if 0 else None; s.laterne((g * 2.05, 2.7, zt + .08), Z)
    viereckturm(s, (-1.6, -2.6), [(0, 3.3), (13.2, 3.1)]); kranz(s, (-1.6, -2.6), 3.1, 13.2, .6, .85); [s.fenster(v3(-1.6, y, -2.6) + n * (3.2 - .015 * y + .06), n, .6, 1.0, 0) for n in RINGS for y in (8.4, 11.2)]; m = (-3.2, -4.2); rohr(s, m, 1.35, 1.35, 13.2, 15.4, n=14, nv=2); s.fenster((m[0], 14.7, m[1] + 1.36), Z, .4, .6, 0); kegel(s, m, 1.7, 15.3, 17.9, ton=SCHIEFER); fahne(s, (.6, 13.3, -.5), ROT, 1.8, .9, .3, 3.6); [s.banner(v3(-1.6, 12.6, -2.6) + n * 3.2, n, ROT, 1.1, 3.4) for n in (Z, X)]
    steinsockel(s, 3.0, 7.6, -7.4, 5.2, 5.0); steinsockel(s, -7.7, -3.2, 2.2, 6.6, 4.4)
    s.haus(3.0, 7.6, -7.4, 5.2, 4.6, 3.9, 'z', 5.0, vorn=(F(.27, y=.4), F(.73, y=.4), F(.27, y=.8), F(.73, y=.8)), hinten=(F(.5, y=.6),), links=(F(.25, y=.7), F(.5, y=.7), F(.75, y=.7)), rechts=(F(.2, y=.62), F(.4, y=.62), F(.6, y=.62), F(.8, y=.62)), dach='schindel', sock=False, riegel=(.25,), laden=1, ue=.35, ug=.35); s.schlot(6.5, -4.5, 10, 14.6, .42); s.haus(-7.7, -3.2, 2.2, 6.6, 3.2, 2.3, 'x', 4.4, vorn=(F(.3, y=.6), F(.7, y=.6)), links=(F(.5, y=.6),), rechts=(F(.5, y=.6),), hinten=(), dach='schindel', sock=False, riegel=(.3,), ue=.3, ug=.3); s.T[0] and [t.__setitem__(4, t[4] * np.array(SCHIEFER)) for t in s.T[0] if t[5][0] == SCHINDEL and t[4].max() > .72]
    return s
F = lambda t, **k: (t, 'f', k)
@plan
def gburg(B):         # Feste: wuchtiger Unterbau, Fachwerkhalle, zwei Tortürme
    s = B(207, KALK, DUNKEL, stein=SAND); s.fasemin = .13; r = 8.7; h = 6.2; o = O; prof = [(-6.7, r + .75), (0, r + .6), (2.2, r + .15), (h, r)]; viereckturm(s, (0, -.35), prof)
    for i, n in enumerate(RINGS):
        q = quer(n); c = v3(0, 0, -.35); e = lambda x, z: (n[0] * z + q[0] * x, n[2] * z + q[2] * x - .35); k = r + .15 if i % 2 == 0 else r - .3
        if n is not Z: kragsteine(s, e(-r, r), e(r, r), n, h, .25, .9); zinnen(s, e(-k, r + .15), e(k, r + .15), n, h, .75, .85, .42, 1.2, .8); [scharte(s, c + n * (r + .09) + q * x + o * 4.0, n, 1.2) for x in (-5.4, -1.8, 1.8, 5.4)]; bossen(s, e(-r + 1, r + .12), e(r - 1, r + .12), n, 2.4, 5.6, 12); [lisene_an(s, c + n * r + q * x, n, 5.4) for x in (-3.6, 0, 3.6)]
    s.feld([(-r, h, r - .35), (r, h, r - .35), (r, h, -r - .35), (-r, h, -r - .35)], QUADER, 2.5, (.9, .9, .9), O)
    for g in (-1, 1):                                    # Tortürme
        m = (g * 6.0, 6.3); viereckturm(s, m, [(-6.7, 3.5), (0, 3.4), (2.4, 3.0), (8.4, 2.85)]); kragsteine(s, (m[0] - 2.85, m[1] + 2.85), (m[0] + 2.85, m[1] + 2.85), Z, 8.4, .35, .8); s.quader((m[0], 8.5, m[1]), X, O, (3.15, .10, 3.15), BRETT, (.8, .75, .7), .02); wehrgeschoss(s, m, 2.95, 2.95, 8.55, 2.2); hipdach(s, m, 2.95, 2.95, 10.7, 3.7, .5, 0, ton=SCHIEFER); scharte(s, (m[0], 4.0, m[1] + 2.98), Z, 1.2); scharte(s, (m[0] + g * 2.98, 4.0, m[1]), (g, 0, 0), 1.2); s.banner((m[0], 7.9, m[1] + 2.9), Z, ROT, 1.2, 3.0); bossen(s, (m[0] - 2.6, m[1] + 2.97), (m[0] + 2.6, m[1] + 2.97), Z, 2.5, 7.4, 7)
    s.feld([(-3.1, 6.4, 9.3), (3.1, 6.4, 9.3), (3.1, 6.3, 8), (-3.1, 6.3, 8)], QUADER, 9, None, O); a, kf, st, zt = 1.7, 2.3, 1.7, 9.3; bogenwand(s, (0, zt), Z, 3.1, -6.7, 6.4, a, kf, st, spitz=True); tunnel(s, (0, zt), Z, .45, -6.7, a, kf, st, spitz=True); s.tor((0, .02, zt - .30), Z, a * 2 - .44, 3.0); s.feld([(-a, 3.0, zt - .33), (a, 3.0, zt - .33), (a, 4.1, zt - .33), (-a, 4.1, zt - .33)], BRETT, 9, (.6, .55, .5), Z); zinnen(s, (-3.1, zt + .14), (3.1, zt + .14), Z, 6.4, .7, .8, .4, 1.1, .75); kragsteine(s, (-3.1, zt), (3.1, zt), Z, 6.4, .2, .7); [s.laterne((g * 2.35, 2.7, zt + .08), Z) for g in (-1, 1)]; s.fenster((0, 5.35, zt + .02), Z, .7, .8, 0)
    steinsockel(s, -5.9, 5.9, -8.0, 1.6, h + .5, h - .1); s.haus(-5.9, 5.9, -8.0, 1.6, 4.4, 7.2, 'z', .5, vorn=(F(.14, y=.42), F(.38, y=.42), F(.62, y=.42), F(.86, y=.42), F(.26, y=.83), F(.5, y=.83), F(.74, y=.83)), hinten=(F(.25, y=.42), F(.75, y=.42), F(.5, y=.83)), links=(F(.2, y=.6), F(.5, y=.6), F(.8, y=.6)), rechts=(F(.2, y=.6), F(.5, y=.6), F(.8, y=.6)), dach=None, riegel=(.20, .64), sock=False, y=h); s.schindeldach((0, -3.2), 9.6, 11.8, h + 4.9, 6.7, 'z', .55, .5, ton=SCHIEFER); s.schlot(3.6, -5.6, 13, 17.4, .5); s.schlot(-3.4, -1.6, 13, 16.6, .45); fahne(s, (0, 17.4, 1.9), ROT, 1.8, .9, .2, .7) if 0 else None; return s
def steinsockel(s, x0, x1, z0, z1, h, y0=0.0):
    """glatter Quadersockel unter einem Fachwerkbau"""
    d = .10
    for a, b, n in (((x0, z1), (x1, z1), Z), ((x1, z0), (x0, z0), NZ), ((x0, z0), (x0, z1), NX), ((x1, z1), (x1, z0), X)): o = n * d + quer(n) * d; p = n * d - quer(n) * d; wand(s, (a[0] + p[0], a[1] + p[2]), (b[0] + o[0], b[1] + o[2]), y0, h, n, nmax=1.4)
    s.feld([(x0 - d, h, z1 + d), (x1 + d, h, z1 + d), (x1 + d, h, z0 - d), (x0 - d, h, z0 - d)], QUADER, 9, None, O)
def lisene_an(s, p, n, h, b=.55, vor=.42, ton=None):
    """Strebepfeiler an einer beliebigen Wand"""
    p = np.asarray(p, float); q = quer(n); ton = np.asarray(ton if ton is not None else (1, 1, 1), float); K = KACHEL[QUADER]; f = p + n * (vor + .15); g = p + n * .12
    s.feld([f + n * .75 - q * b - O * 6.5, f + n * .75 + q * b - O * 6.5, f + q * b + O * (h - .8), f - q * b + O * (h - .8)], QUADER, 1.4, ton, n, dreck(s), uv=lambda u, v, P: np.c_[P @ q / K, -P[:, 1] / K]); s.feld([f - q * b + O * (h - .8), f + q * b + O * (h - .8), g + q * b + O * h, g - q * b + O * h], QUADER, 9, ton * 1.1, n + O)
    for k in (-1, 1): s.feld([p + q * k * b - O * 6.5, f + n * .75 + q * k * b - O * 6.5, f + q * k * b + O * (h - .8), p + q * k * b + O * h], QUADER, 1.4, ton * .95, q * k, dreck(s), uv=lambda u, v, P: np.c_[P @ n / K, -P[:, 1] / K])
