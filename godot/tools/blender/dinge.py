"""Baut Kleinzeug des Spiels (Kisten, Fässer, Zäune, Brunnen, Karren ...) mit denselben Bauteilen und Stoffen wie die Häuser.
Aufruf: python dinge.py <assets/dinge> [name ...]   Maße und Nullpunkt entsprechen den alten Modellen, damit Hindernisse weiter passen."""
import sys, json, math, numpy as np
from haeuser import Bau, HOLZ, PUTZ, REET, STEIN, BRETT, SCHINDEL, GLAS, LEINEN, KACHEL, v3, einheit
D = {}
def ding(f): D[f.__name__] = f; return f
X = v3(1, 0, 0); Y = v3(0, 1, 0); Z = v3(0, 0, 1); EISEN = (.13, .125, .13); GRAU = (.92, .92, .90)
class Ding(Bau):
    def quader(s, m, ax, ay, hm, bild=HOLZ, ton=None, *a, **k):
        # einzelne Bretter: Balkenmaserung läuft der Länge nach, das Dielenbild hätte Querfugen
        if bild == BRETT: bild = HOLZ; ton = np.asarray(ton if ton is not None else s.zufall(), float) * (1.18, 1.16, 1.12)
        super().quader(m, ax, ay, hm, bild, ton, *a, **k)
    def stein(s, m, g, ton=None, w=None, wack=.16):
        """behauener Feldstein: Quader mit stark gebrochenen, verzogenen Kanten"""
        w = s.r.uniform(0, 6.3) if w is None else w; g = np.asarray(g, float); t = s.zufall(.16) * (ton if ton is not None else (1, 1, 1)); s.quader(np.asarray(m, float), (math.cos(w), s.r.uniform(-.06, .06), math.sin(w)), Y, g, PUTZ, t * (.42, .435, .44), g.min() * .42, g.min() * wack)
    def reif(s, m, r, b, d, achse=Y, ton=EISEN, bild=LEINEN, n=18):
        """Ring um die Achse"""
        achse = einheit(achse); p = einheit(np.cross(achse, (1, 0, 0) if abs(achse[0]) < .9 else (0, 1, 0))); q = np.cross(achse, p); m = np.asarray(m, float)
        for k, (r0, h0, r1, h1) in enumerate(((r + d, -b, r + d, b), (r, b, r, -b), (r + d, b, r, b), (r, -b, r + d, -b))):
            f = lambda u, v: m + (p * np.cos(u * math.tau)[:, None] + q * np.sin(u * math.tau)[:, None]) * (r0 + (r1 - r0) * v)[:, None] + achse * (h0 + (h1 - h0) * v)[:, None]
            u, v = np.meshgrid(np.linspace(0, 1, n + 1), [0., 1.]); u = u.ravel(); v = v.ravel(); P = f(u, v); ra = p * np.cos(u * math.tau)[:, None] + q * np.sin(u * math.tau)[:, None]; N = ra if k == 0 else -ra if k == 1 else np.broadcast_to(achse if k == 2 else -achse, ra.shape)
            i = np.arange(n); F = np.concatenate([np.c_[i, i + 1, i + n + 2], np.c_[i, i + n + 2, i + n + 1]]); s.dazu(P, N, np.c_[u * r * math.tau / KACHEL[bild], v * .1], s.richt(P, N, F), bild, ton)
    def rad(s, m, r, achse=Z, sp=8):
        m = np.asarray(m, float); achse = einheit(achse); p = einheit(np.cross(achse, (1, 0, 0) if abs(achse[0]) < .9 else (0, 1, 0))); q = np.cross(achse, p); t = s.zufall(.08) * .95
        s.reif(m, r - .075, .032, .06, achse, t, HOLZ); s.reif(m, r - .015, .034, .016, achse); s.rund(m - achse * .09, m + achse * .09, .075, n=10, ton=t * .8)
        for i in range(sp): w = i / sp * math.tau + .2; d = p * math.cos(w) + q * math.sin(w); s.balken(m + d * .06, m + d * (r - .06), .045, .035, achse, ton=t, fase=.008)
    def tonne(s, h, r, offen=False, x=0., z=0.):
        s.fass(x, z, h, r)
        for v0 in (.10, .30, .70, .90): pass
        if offen: s.reif((x, h - .02, z), r * .80, .02, r * .06, ton=(.8, .7, .6), bild=HOLZ)
    def pfahl(s, x, z, u, h, r, neig=(0, 0), ton=None):
        """angespitzter Stamm"""
        a = v3(x, u, z); b = a + v3(neig[0], h - u, neig[1]); d = einheit(b - a); t = s.zufall(.13) * (.74, .76, .76) if ton is None else ton; s.rund(a, b - d * .34, r, r * .93, 9, ton=t, deckel=False); s.rund(b - d * .34, b, r * .93, .012, 9, ton=t * 1.6, deckel=False)
@ding
def crate_a(s):
    g = .31; t = s.zufall(.08)
    for a, b in ((X, Z), (Z, X)):
        for sg in (-1, 1):
            for i in range(4): s.quader(b * sg * (g - .035) + Y * (.085 + i * .148), a, Y, (g - .03, .070, .016), BRETT, t * (1 + s.r.uniform(-.14, .14)), .008, .004)
            s.balken(b * sg * (g - .012) - a * .22 + Y * .08, b * sg * (g - .012) + a * .22 + Y * .55, .075, .022, b, ton=t * .8, fase=.006)
    for i in range(4): s.quader(v3(0, .608, -g + .08 + i * .154), X, Y, (g - .01, .016, .073), BRETT, t * (1 + s.r.uniform(-.14, .14)), .008, .003)
    for p in (-1, 1):
        for q in (-1, 1): s.quader(v3(p * (g - .03), .31, q * (g - .03)), Y, X, (.31, .036, .036), HOLZ, t * .78, .008)
        for y in (.035, .575): s.quader(v3(p * (g - .012), y, 0), Z, Y, (g - .05, .035, .016), HOLZ, t * .74, .006); s.quader(v3(0, y, p * (g - .012)), X, Y, (g - .05, .035, .016), HOLZ, t * .74, .006)
@ding
def box(s): crate_a(s)
@ding
def barrel_a(s): s.tonne(1.06, .42); s.rund((.0, .99, .30), (.0, 1.03, .30), .03, n=7, ton=(.5, .4, .3))
@ding
def bench_1(s):
    t = s.zufall(.08)
    for x in (-.135, .135): s.quader((x, .49, 0), Z, Y, (.92, .035, .128), BRETT, t * (1 + s.r.uniform(-.08, .08)), .014, .006)
    for z in (-.66, .66):
        for x in (-1, 1): s.balken((x * .24, -.02, z + .03 * x), (x * .14, .46, z), .075, .075, ton=t * .82)
        s.balken((-.24, .44, z), (.24, .44, z), .08, .05, ton=t * .82)
    s.balken((0, .2, -.66), (0, .2, .66), .07, .045, ton=t * .8)
def _tisch(s, lx, lz, h):
    t = s.zufall(.08); k = max(3, round(lz * 2 / .24))
    for i in range(k): s.quader((0, h - .03, -lz + lz * 2 * (i + .5) / k), X, Y, (lx, .03, lz / k - .003), BRETT, t * (1 + s.r.uniform(-.12, .12)), .010, .004)
    for x in (-1, 1):
        s.balken((x * (lx - .22), h - .09, -lz + .06), (x * (lx - .22), h - .09, lz - .06), .10, .07, ton=t * .8)
        for z in (-1, 1): s.balken((x * (lx - .16), -.02, z * (lz - .08)), (x * (lx - .22), h - .08, z * (lz - .16)), .095, .095, Z, ton=t * .8)
    s.balken((-lx + .2, .22, 0), (lx - .2, .22, 0), .09, .05, ton=t * .75); [s.balken((x * (lx - .18), .22, -lz + .12), (x * (lx - .18), .22, lz - .12), .08, .06, ton=t * .75) for x in (-1, 1)]
@ding
def table1_long(s): _tisch(s, 1.45, .68, .82)
@ding
def table1_short(s): _tisch(s, .70, .50, .63)
@ding
def table_square(s): _tisch(s, .92, .92, .84)
def _mauer(s, L, roh=False):
    """Bruchsteinmauer mit einzeln gesetzten Decksteinen; ragt unten in den Boden"""
    h = .98; b = .185; k = max(2, round(L / .8)); y0 = -.44
    for sg in (-1, 1):
        f = lambda u, v, sg=sg: np.stack([(u * 2 - 1) * L, y0 + (h - y0) * v, sg * (b + .055 * (1 - v) + (.022 * np.sin(u * L * 9 + v * 11 + sg) * np.sin(v * 13 + u * L * 4)) * (u * (1 - u) > 0))], -1)
        s.gitter(f, k * 2, 5, STEIN, aussen=(0, 0, sg), tonf=lambda u, v, P: (1 - .34 * np.exp(-np.clip(P[:, 1], 0, 9) * 5))[:, None] * np.array([1., 1.01, .95]))
        s.feld([v3(sg * L, y0, -b - .05), v3(sg * L, y0, b + .05), v3(sg * L, h, b), v3(sg * L, h, -b)], STEIN, .6, aussen=(sg, 0, 0))
    x = -L
    while x < L - .06:
        w = min(s.r.uniform(.11, .17) if roh else s.r.uniform(.19, .32), (L - x) / 2); hh = s.r.uniform(.12, .17) if roh else s.r.uniform(.075, .11)
        s.stein((x + w, h + hh * .8, s.r.uniform(-.015, .015)), (w - .006, hh, .215), (1.04, 1.04, .98) if s.r.random() < .8 else (.86, .94, .74), s.r.uniform(-.03, .03), .22); x += w * 2
    for i in range(round(L * 1.3)):      # herausstehende Steine
        w = s.r.uniform(.11, .2); s.stein((s.r.uniform(-L + .25, L - .25), s.r.uniform(.08, .8), s.r.choice((-1, 1)) * .155), (w, s.r.uniform(.07, .11), .07), None, s.r.uniform(-.05, .05))
@ding
def fence_stone_long(s): _mauer(s, 4.95)
@ding
def fence_stone_short(s): _mauer(s, 1.27)
@ding
def fence_rock_long(s): _mauer(s, 4.95, True)
@ding
def fence_stone_stub(s):
    for a, n in ((X, Z), (Z, X), (X, -Z), (Z, -X)): s.feld([n * .43 - a * .43 - Y * .45, n * .43 + a * .43 - Y * .45, n * .41 + a * .41 + Y * 1.12, n * .41 - a * .41 + Y * 1.12], STEIN, .4, aussen=n, tonf=lambda u, v, P: (1 - .3 * np.exp(-np.clip(P[:, 1], 0, 9) * 5))[:, None] * np.ones(3))
    s.stein((0, 1.19, 0), (.50, .09, .50), GRAU, 0, .1); s.stein((0, 1.34, 0), (.33, .10, .33), GRAU, 0, .12)
    for i in range(10): w = i % 4 * math.pi / 2; s.stein((math.sin(w) * .40 + math.cos(w) * s.r.uniform(-.25, .25), .05 + i * .10, math.cos(w) * .40 - math.sin(w) * s.r.uniform(-.25, .25)), (.15, .07, .06), None, -w)
@ding
def woodcord(s): s.holzstoss(v3(-.86, 0, -.23), X, Z, 1.72, .74)
@ding
def wood_pile(s):
    for y, k in ((0, 6), (1, 5), (2, 3)):
        for i in range(k): x = -.1 + (i - (k - 1) / 2) * .31; r = s.r.uniform(.13, .155); w = s.r.uniform(-.05, .05); s.rund((x - w, .14 + y * .23, -1.6 - s.r.uniform(0, .15)), (x + w, .14 + y * .23, 1.5 + s.r.uniform(0, .15)), r, r * .9, 9, ton=s.zufall(.15) * (.76, .77, .76))
def _brunnen(s, dach):
    k = 11
    for y in range(4):
        for i in range(k): w = (i + y * .5) / k * math.tau; r = .80; s.stein((math.cos(w) * r, .10 + y * .20, math.sin(w) * r), (.205, .098, .135), None, w + math.pi / 2, .14)
    for i in range(9): w = i / 9 * math.tau + .2; s.quader(v3(math.cos(w) * .80, .865, math.sin(w) * .80), (-math.sin(w), 0, math.cos(w)), Y, (.265, .05, .17), PUTZ, s.zufall(.06) * (.47, .48, .48), .025, .008)
    s.dreh(lambda u, v: np.stack([np.cos(u * math.tau) * .66, .84 * v, np.sin(u * math.tau) * .66], -1), 16, 2, STEIN, (.32, .32, .32), (0, 0), None); T = s.T[0][-1]; T[1] = -T[1]; T[3] = T[3][:, ::-1]
    s.quader((0, .30, 0), X, Y, (.6, .01, .6), GLAS, (.18, .24, .30), .002)
@ding
def well_1_a(s): _brunnen(s, 0)
@ding
def well_1_b(s): _brunnen(s, 1)
def _wagen(s, x0, x1, b, y, bord):
    t = s.zufall(.08); k = 5
    for i in range(k): s.quader(((x0 + x1) / 2, y, -b + 2 * b * (i + .5) / k), X, Y, ((x1 - x0) / 2, .018, b / k - .003), BRETT, t * (1 + s.r.uniform(-.12, .12)), .006, .003)
    for z in (-1, 1):
        for i in range(2): s.quader(((x0 + x1) / 2, y + .09 + i * bord / 2, z * b), X, Y, ((x1 - x0) / 2, bord / 4 - .004, .015), BRETT, t * (1 + s.r.uniform(-.12, .12)), .006, .004)
        for x in (x0 + .06, (x0 + x1) / 2, x1 - .06): s.balken((x, y - .05, z * (b + .025)), (x, y + bord + .06, z * (b + .025)), .05, .04, Z, ton=t * .75)
    for x in (x0, x1):
        for i in range(2): s.quader((x, y + .09 + i * bord / 2, 0), Z, Y, (b, bord / 4 - .004, .015), BRETT, t * (1 + s.r.uniform(-.12, .12)), .006, .004)
    return t
@ding
def handcart_1(s):
    t = _wagen(s, -.72, .38, .33, .47, .30); s.rad((-.18, .40, .47), .40); s.rad((-.18, .40, -.47), .40); s.balken((-.18, .40, -.52), (-.18, .40, .52), .07, .07, ton=t * .7)
    for z in (-1, 1): s.balken((-.75, .43, z * .24), (1.08, .52, z * .27), .065, .055, ton=t * .8); s.balken((.36, .44, z * .24), (.42, .0, z * .24), .055, .055, ton=t * .75)
    s.balken((1.0, .52, -.30), (1.0, .52, .30), .05, .05, ton=t * .85)
@ding
def handcart_1_broken(s):
    t = _wagen(s, -.72, .38, .33, .35, .30); s.rad((-.18, .40, .47), .40); s.rad((.62, .06, .52), .40, Y); s.balken((-.18, .33, -.42), (-.18, .40, .52), .07, .07, ton=t * .7); [s.balken((-.75, .31, z * .24), (1.05, .10, z * .27), .065, .055, ton=t * .8) for z in (-1, 1)]; s.stein((-.4, .13, -.3), (.18, .13, .14))
@ding
def wheel_laying(s): s.rad((0, 0, 0), .40, Y)
@ding
def produce_bin_a(s):
    t = s.zufall(.08)
    for z in (-1, 1): [s.balken((x * .42, .02, z * .62), (x * .42, .62 if x > 0 else .90, z * .62), .07, .07, ton=t * .75) for x in (-1, 1)]
    for x, y1 in ((-.43, .84), (.43, .58)): [s.quader((x, y, 0), Z, Y, (.64, .062, .014), BRETT, t * (1 + s.r.uniform(-.12, .12)), .006, .003) for y in np.arange(.34, y1, .13)]
    for z in (-1, 1): [s.quader((0, y, z * .63), X, Y, (.42, .062, .014), BRETT, t * (1 + s.r.uniform(-.12, .12)), .006, .003) for y in (.34, .47, .60)]
    s.quader((0, .50, 0), X, v3(-.22, 1, 0), (.42, .02, .61), BRETT, t * .5, .004)
    for i in range(46): f = s.r.choice(((1.0, .30, .16), (.95, .72, .20), (.50, .72, .22))) if i % 23 else (.9, .4, .2); x = s.r.uniform(-.34, .34); z = s.r.uniform(-.54, .54); s.quader((x, .575 - x * .21, z), (math.cos(i), 0, math.sin(i)), Y, (.058, .055, .056), LEINEN, np.array((1.0, .34, .18) if z < -.18 else (.98, .76, .24) if z < .18 else (.52, .74, .24)) * s.r.uniform(.8, 1.05), .025)
@ding
def waterbin_a(s):
    t = s.zufall(.08); s.quader((0, .06, 0), X, Y, (.72, .03, .19), BRETT, t * .7, .008)
    for z in (-1, 1): [s.quader((0, y, z * .195), X, Y, (.76, .088, .022), BRETT, t * (1 + s.r.uniform(-.1, .1)), .008, .004) for y in (.13, .315, .46)]
    for x in (-1, 1): s.quader((x * .68, .28, 0), Z, Y, (.18, .25, .022), BRETT, t * .9, .008); s.balken((x * .5, -.1, -.2), (x * .5, .0, .2), .09, .09, ton=t * .7); s.reif((x * .5, .3, 0), .0, .0, .0, n=3) if 0 else None
    s.quader((0, .43, 0), X, Y, (.66, .008, .175), GLAS, (.30, .42, .50), .002)
@ding
def stone_pile(s):
    for i in range(34): w = i * 2.4; r = 1.0 * math.sqrt((i + .5) / 34); g = s.r.uniform(.13, .24); s.stein((math.cos(w) * r, max(.05, .48 * (1 - r ** 1.4)) + s.r.uniform(-.02, .05), math.sin(w) * r), (g, g * s.r.uniform(.55, .85), g * s.r.uniform(.7, 1)), wack=.3)
@ding
def food_sack(s): s.sack(0, 0, 0, .66)
@ding
def sack_1(s): t = s.zufall(.06) * (.80, .68, .50); s.quader((0, .115, 0), Z, Y, (.50, .11, .33), LEINEN, t, .09, .03); [s.balken((-.2, .11, z * .5), (.2, .11, z * .5), .06, .05, ton=t * .8, bild=LEINEN) for z in (-1, 1)]
def _heu(s, r, h):
    s.dreh(lambda u, v: np.stack([np.cos(u * math.tau) * r * np.interp(v, [0, .12, .45, .8, 1], [.98, 1.0, .80, .42, .02]) * (1 + .06 * np.sin(u * 25.1 + 3 * v) + .05 * np.sin(u * 12.6 + 1)), v * h * (1 + .04 * np.sin(u * 18.8)), np.sin(u * math.tau) * r * np.interp(v, [0, .12, .45, .8, 1], [.98, 1.0, .80, .42, .02]) * (1 + .06 * np.sin(u * 25.1) + .05 * np.sin(u * 12.6))], -1), 22, 7, REET, (1.18, 1.06, .74), (0, 0), lambda u, v, P: np.c_[u * r * 6.3 / 1.4, -v * 1.2 * r / 1.4])
    for i in range(26): w = s.r.uniform(0, 6.3); d = v3(math.cos(w), 0, math.sin(w)); a = d * r * s.r.uniform(.5, .98); a[1] = h * (1 - np.linalg.norm(a) / r) * .85 + .02; s.quader(a, d + v3(0, s.r.uniform(-.9, -.2), 0), Y, (s.r.uniform(.12, .22), .035, .05), REET, s.zufall(.12) * (1.2, 1.08, .74), .012, .01)
@ding
def hay_small(s): _heu(s, .84, .66)
@ding
def hay_large(s): _heu(s, 1.2, .94)
@ding
def hay_cart(s):
    t = _wagen(s, -1.05, .30, .36, .50, .26); s.rad((-.4, .42, .49), .42); s.rad((-.4, .42, -.49), .42); s.balken((-.4, .42, -.54), (-.4, .42, .54), .07, .07, ton=t * .7); [s.balken((.3, .47, z * .26), (-1.52, .47, z * .26), .065, .055, ton=t * .8) for z in (-1, 1)]
    s.dreh(lambda u, v: np.stack([-.37 + np.cos(u * math.tau) * .66 * np.interp(v, [0, .5, 1], [1, .85, .03]) * (1 + .06 * np.sin(u * 25.1)), .60 + v * .58, np.sin(u * math.tau) * .40 * np.interp(v, [0, .5, 1], [1, .9, .03]) * (1 + .07 * np.sin(u * 18.8 + 2))], -1), 20, 5, REET, (1.18, 1.06, .74), (-.37, 0), lambda u, v, P: np.c_[u * 2.4, -v * .7])
@ding
def plank_pile_big_01(s):
    for i in range(15): w = s.r.uniform(-.35, .35) + (math.pi / 2 if i % 4 == 0 else 0); s.quader((s.r.uniform(-.7, .5), .025 + (i % 3) * .035, s.r.uniform(-.7, .8)), (math.cos(w), s.r.uniform(-.02, .02), math.sin(w)), Y, (s.r.uniform(.5, .85), .018, s.r.uniform(.06, .10)), BRETT, s.zufall(.2), .006, .008)
def _palisade(s, x0, x1):
    x = x0
    while x < x1: r = s.r.uniform(.135, .165); h = s.r.uniform(3.35, 3.8); s.pfahl(x, s.r.uniform(-.05, .05), -1.7, h, r, (s.r.uniform(-.05, .05), s.r.uniform(-.05, .05))); x += r * 1.93
    for y in (1.0, 2.7): s.balken((x0, y, -.20), (x1, y, -.20), .13, .10); s.balken((x0, y, .20), (x1, y, .20), .13, .10) if 0 else None
    for i in range(round((x1 - x0) * 3)): g = s.r.uniform(.14, .27); s.stein((s.r.uniform(x0, x1), g * .35, s.r.choice((-1, 1)) * s.r.uniform(.28, .55)), (g, g * .7, g * .8), wack=.3)
@ding
def palisade_rocks_short(s): _palisade(s, -1.68, 1.72)
@ding
def palisade_rocks_long(s): _palisade(s, -4.45, 4.55)
def _spiesse(s, L, h, r, abst):
    z = -L
    while z < L: s.pfahl(-.55 * h / 1.1 + s.r.uniform(-.05, .05), z, -.4, h * s.r.uniform(.88, 1.05), r, (h * .85, s.r.uniform(-.15, .15))); z += abst
    s.rund((0 - .02 * h, h * .36, -L), (0 - .02 * h, h * .36, L), r * .75, n=8, ton=s.zufall(.1) * (.9, .82, .72))
    for q in np.arange(-L + .5, L, 1.6): s.balken((.42 * h / 1.1, -.3, q), (-.12, h * .42, q), .10, .09)
@ding
def palisade_small_spikes(s): _spiesse(s, 3.2, 1.12, .062, .42)
@ding
def palisade_tall_spikes(s): _spiesse(s, 3.7, 2.55, .10, .62)
@ding
def basket_celt_a(s):
    r = .27; s.dreh(lambda u, v: np.stack([np.cos(u * math.tau) * r * (.80 + .2 * np.sin(v * 2.2)) * (1 + .012 * np.sin(v * 60)), v * .50, np.sin(u * math.tau) * r * (.80 + .2 * np.sin(v * 2.2)) * (1 + .012 * np.sin(v * 60))], -1), 16, 7, REET, (.80, .62, .42), (0, 0), lambda u, v, P: np.c_[v * 1.1, u * 1.6]); s.reif((0, .50, 0), r * .93, .022, .03, ton=(.62, .47, .32), bild=REET); s.quader((0, .44, 0), X, Y, (.18, .01, .18), REET, (.30, .24, .18), .003)
    for i in range(3): s.reif((0, .12 + i * .13, 0), r * (.86 + .05 * i), .016, .016, ton=(.62, .47, .32), bild=REET, n=14)
@ding
def block_granite(s): s.stein((0, .13, -.08), (.2, .13, .12), GRAU, 0, .12)
if __name__ == '__main__':
    o = sys.argv[1]; import zlib
    for n in sys.argv[2:] or D: s = Ding(zlib.crc32(n.encode()) % 9999, (1, .97, .92), (.90, .88, .84), (1, 1, 1), (1, .98, .94)); D[n](s); print(n, sum(len(t[3]) for t in s.T[0])); s.fertig(o, n, 48, 1.4); p = f'{o}/{n}.gltf'; g = json.load(open(p)); g['asset']['extras'] = dict(stand=zlib.crc32(open(f'{o}/{n}.bin', 'rb').read())); json.dump(g, open(p, 'w'))   # sonst merkt Godot nicht, dass sich nur die .bin geändert hat
