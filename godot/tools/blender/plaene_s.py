"""Schlösser der fünf Städte: Haupthaus mit Torbau, zwei Flügel, vier Rundtürme und ein großer Bergfried. Eingang vorn (+z)."""
import math, numpy as np
from bauplaene import plan
from bauteile import *
from teile_bi import bogenfenster, walmdach, satteldach, ranke, busch, ZIEGEL, SCHIEFER, rein
FERN = dict(
    e=dict(stein=(1.12, 1.06, .96), dach=(.92, .50, .38), bild=ZIEGEL, spitz=1.0, fahne=(.75, .16, .14), licht=1.0),
    b=dict(stein=(1.26, 1.14, 1.08), dach=(.62, .72, 1.05), bild=SCHIEFER, spitz=1.45, fahne=(1.05, .55, .70), licht=1.1, rosen=1),
    d=dict(stein=(.60, .61, .68), dach=(.34, .33, .42), bild=SCHIEFER, spitz=1.75, fahne=(.26, .10, .30), licht=.55, truemmer=1),
    s=dict(stein=(.80, .72, .66), dach=(.42, .38, .38), bild=SCHIEFER, spitz=0, fahne=(1.05, .42, .10), licht=1.2, wehr=1),
    f=dict(stein=(1.02, 1.12, 1.28), dach=(.95, 1.10, 1.30), bild=SCHIEFER, spitz=1.6, fahne=(.35, .55, .95), licht=1.0, schnee=1),
    k=dict(stein=(.52, .60, .78), dach=(.40, .48, .74), bild=SCHIEFER, spitz=2.1, fahne=(.12, .16, .40), licht=.8, schnee=1),
    r=dict(stein=(.46, .43, .44), dach=(.30, .16, .16), bild=SCHIEFER, spitz=1.9, fahne=(.45, .06, .06), licht=.7, truemmer=1))
def schloss(B, k, saat):
    c = FERN[k]; s = B(saat, stein=(1, 1, 1)); s.fasemin = .3; grob = s.grob; T = np.array(c['stein']); D = c['dach']; hell = tuple(T * 1.14)
    def dach(m, b, t, y, h, achse='x'):
        if c.get('wehr'):
            x0, x1, z0, z1 = (m[0] - b / 2, m[0] + b / 2, m[1] - t / 2, m[1] + t / 2) if achse == 'x' else (m[0] - t / 2, m[0] + t / 2, m[1] - b / 2, m[1] + b / 2)
            s.quader(((x0 + x1) / 2, y, (z0 + z1) / 2), X, O, ((x1 - x0) / 2, .12, (z1 - z0) / 2), QUADER, T * .9, .02)
            for a, b_, n in (((x0, z1), (x1, z1), Z), ((x1, z0), (x0, z0), NZ), ((x1, z1), (x1, z0), X), ((x0, z0), (x0, z1), NX)): zinnen(s, np.array(a) + n[[0, 2]] * .35, np.array(b_) + n[[0, 2]] * .35, n, y - .1, ton=T); kragsteine(s, a, b_, n, y - .1, .35, 1.1, ton=T)
        else: walmdach(s, m, b, t, y, h, achse, .5, c['bild'], D, 0, .14)
    def fensterreihe(a, b, n, ys, zahl, w, h, luecke=()):
        a, b = np.array(a, float), np.array(b, float)
        for j, y in enumerate(ys):
            for i in range(zahl):
                if (j, i) in luecke: continue
                p = a + (b - a) * (i + .5) / zahl; l = c['licht'] * (1 if (i * 7 + j * 3 + saat) % 4 else .45); s.grob = grob or y > 4; bogenfenster(s, (p[0], y, p[1]), n, w, h, None, w * .85, hell, 0, l, True); s.grob = grob
    def block(x0, x1, z0, z1, h, dh, achse='x', vorn=0, seit=0, hint=0, ys=(3.2, 7.4), w=1.05, fh=2.3, lue=()):
        for a, b, n in (((x0, z1), (x1, z1), Z), ((x1, z0), (x0, z0), NZ), ((x1, z1), (x1, z0), X), ((x0, z0), (x0, z1), NX)):
            wand(s, a, b, -3, h, n, QUADER, 1.6, T); q = einheit(v3(b[0] - a[0], 0, b[1] - a[1])); L = math.hypot(b[0] - a[0], b[1] - a[1]); m = v3((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2)
            for y, hh, v in ((.45, .5, .16), (h * .5, .13, .10), (h - .2, .22, .18)): stein_(s, m + O * y + n * v * .5, q, (L / 2 + v, hh, v / 2 + .05), QUADER, T * 1.08)
            z = vorn if n is Z else hint if n is NZ else seit
            if z: fensterreihe(a, b, n, ys, z, w, fh, lue if n is Z else ())
        for p, n1, n2 in (((x0, z1), NX, Z), ((x1, z1), X, Z), ((x0, z0), NX, NZ), ((x1, z0), X, NZ)): ecksteine(s, p, n1, n2, .9, h - .4, ton=T)
        dach(((x0 + x1) / 2, (z0 + z1) / 2), *((x1 - x0, z1 - z0) if achse == 'x' else (z1 - z0, x1 - x0)), h, dh, achse)
    def rundturm(x, z, r, h, nf=5, ab=1.0, stumpf=False):
        s.grob = grob or r < 2
        n_ = 24; rohr(s, (x, z), r * 1.12, r, -3, 1.2, QUADER, n_, 2, T * .95); rohr(s, (x, z), r, r * .97, 1.2, h, QUADER, n_, 8, T)
        for y in (h * .36, h * .70): rohr(s, (x, z), r + .10, r + .10, y, y + .28, QUADER, n_, 1, T * 1.1); scheibe(s, (x, z), r + .10, y + .28, QUADER, n_, T * 1.1, r - .1)
        for i in range(nf): w = i * 2.4 + x * .3; y = 2.6 + (h - 5.6) * i / max(1, nf - 1); n = v3(math.sin(w), 0, math.cos(w)); bogenfenster(s, (x + n[0] * r * .985, y, z + n[2] * r * .985), n, .62, 1.5, None, .55, hell, 0, c['licht'] * (1 if i % 3 else .5), True)
        if stumpf:
            for i in range(9): w = i / 9 * math.tau; kasten(s, (x + math.sin(w) * r * .82, h + s.r.uniform(-.1, .9), z + math.cos(w) * r * .82), (math.cos(w), 0, -math.sin(w)), (r * .32, s.r.uniform(.4, 1.1), .35), QUADER, T * s.zufall(.12), .06)
            scheibe(s, (x, z), r * .9, h - .3, QUADER, n_, T * .5); s.grob = grob; return
        rohr(s, (x, z), r, r + .55, h - .1, h + .75, QUADER, n_, 1, T); 
        if c['spitz']: rohr(s, (x, z), r + .55, r + .55, h + .75, h + 1.9, QUADER, n_, 1, T * 1.05); kegel(s, (x, z), r + 1.05, h + 1.75, h + 1.75 + r * 2.1 * c['spitz'] * ab, c['bild'] if c['bild'] != ZIEGEL else ZIEGEL, n_, D); fahne(s, (x, h + 2.0 + r * 2.1 * c['spitz'] * ab, z), c['fahne'], 1.9, .8, .5 + x * .02, 2.0)
        else: scheibe(s, (x, z), r + .5, h + .75, QUADER, n_, T * .8); ringzinnen(s, (x, z), r + .55, h + .7, 10, ton=T); fahne(s, (x, h + .8, z), c['fahne'], 2.2, 1.0, .5, 4.0)
        s.grob = grob
    # Haupthaus und Flügel
    block(-9.5, 9.5, -9, 6, 11.5, 6.0, vorn=6, seit=4, hint=6, lue=((0, 2), (0, 3), (1, 2), (1, 3)))
    for g in (-1, 1): x = sorted((g * 9.3, g * 19)); block(x[0], x[1], -7, 4, 8.2, 4.6, vorn=3, seit=3, hint=3, ys=(2.7, 6.0), w=.95, fh=1.9)
    # Torbau: tiefes Portal zwischen zwei schlanken Türmen
    a, kf, st = 1.75, 3.1, 1.75; y1 = 13.5; bogenwand(s, (0, 9.6), Z, 4.2, -3, y1, a, kf, st, ton=T, spitz=c['spitz'] > 1.2)
    for g, n in ((-1, NX), (1, X)): wand(s, (g * 4.2, 9.6 if g > 0 else 5.8), (g * 4.2, 5.8 if g > 0 else 9.6), -3, y1, n, QUADER, 1.6, T); rundturm(g * 4.6, 9.4, 1.35, 15.5, 3, 1.15)
    tunnel(s, (0, 9.6), Z, 1.5, -.4, a, kf, st, ton=T * .8, spitz=c['spitz'] > 1.2); profil(s, [(-a, 0), (a, 0)] + [(a * math.sin(w), kf + st * float(bogenhoehe(math.sin(w), c['spitz'] > 1.2))) for w in np.linspace(math.pi / 2, -math.pi / 2, 13)], (0, 0, 8.15), X, O, .12, BRETT, (.62, .48, .40))
    for y in (.8, 2.0, 3.2): band(s, (-a, y, 8.21), (a, y, 8.21), Z, .16, .02)
    s.quader((0, .06, 11.0), X, O, (2.6, .18, 1.5), QUADER, T * 1.05, .04); s.quader((0, -.06, 12.0), X, O, (3.2, .16, 1.6), QUADER, T, .04)
    bogenfenster(s, (0, 9.0, 9.6), Z, 2.3, 3.8, None, 2.0, hell, 0, c['licht'] * 1.15, True); dach((0, 7.2), 8.4, 5.2, y1, 4.2)
    for g in (-1, 1): s.laterne((g * 2.6, 3.0, 9.65), Z); s.tuch(lambda u, v, g=g: np.c_[g * 3.25 + (u - .5) * .9 + 0 * v, 8.6 - v * 4.2 * (1 - .12 * np.abs(u * 2 - 1)), 9.75 + .06 * np.sin(v * 7 + g)], c['fahne'], 4, 8, Z)
    # Ecktürme und Bergfried
    rundturm(-19, 4.2, 2.9, 14.5); rundturm(19, 4.2, 2.9, 14.5 if not c.get('truemmer') else 9.5, 4, stumpf=c.get('truemmer')); rundturm(-18.6, -7.6, 2.6, 16.5, 5, 1.1); rundturm(18.6, -7.6, 2.6, 18.5, 5, 1.1)
    rundturm(-3.4, -8.0, 4.2, 27, 9, .92); rundturm(6.6, -8.6, 2.3, 22, 6, 1.2)
    if c.get('rosen'):
        for x, h in ((-8.6, 5), (8.4, 6), (-14.5, 4), (15.2, 5), (12.0, 3)): z = 6.06 if abs(x) < 9.4 else 4.06; ranke(s, [(x, .1, z), (x + .3, h * .6, z), (x - .5, h, z)], Z, .8, 2 + int(x) % 2, .45)
        for x in (-7.2, 7.2, -12, 12, -16, 16): busch(s, x, 7.0 if abs(x) < 9 else 5.2, .8, 1.0, 2 + int(abs(x)) % 2)
    if c.get('schnee'):
        for x in np.arange(-9, 9.1, 1.1): zapfen(s, (x, 11.3, 6.6), s.r.uniform(.4, 1.3), .07)
        for x in list(np.arange(-18.4, -9.6, 1.0)) + list(np.arange(9.8, 18.5, 1.0)): zapfen(s, (x, 8.0, 4.6), s.r.uniform(.3, 1.0), .06)
    if c.get('wehr'):
        for x in (-3.6, 3.6): feuerschale(s, (x, 0, 12.6), .5, 1.5, ton=T)
    if c.get('truemmer'):
        for i in range(16): w = s.r.uniform(0, 6.3); q = s.r.uniform(.4, 3.6); kasten(s, (20.5 + math.cos(w) * q, s.r.uniform(0, .3), 6.8 + math.sin(w) * q), (math.cos(w), 0, math.sin(w)), (s.r.uniform(.25, .7), s.r.uniform(.2, .5), s.r.uniform(.25, .55)), QUADER, T * s.zufall(.15), .05)
    return s
def _mach(k, i):
    def f(B): return schloss(B, k, 700 + i)
    f.__name__ = k + 'burg'; return plan(f)
for i_, k_ in enumerate('ebdsfkr'): _mach(k_, i_)
# ── Heckenlabyrinth ──
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import irrplan
from teile_bi import blaetter
LAUB = dict(e=((.30, .44, .16), 1.0, 0), b=((.32, .46, .18), 1.0, .10), d=((.24, .22, .16), .55, 0), s=None, f=((.52, .62, .66), 1.0, 0))
def irrgarten(B, k, saat):
    s = B(saat); H, D = irrplan.HOCH, irrplan.DICK; c = LAUB[k]
    for x0, z0, x1, z1 in irrplan.waende(k):
        laengs = x0 != x1; L = abs(x1 - x0) + abs(z1 - z0) + D; m = v3((x0 + x1) / 2, 0, (z0 + z1) / 2); q = X if laengs else Z; n = quer(q)
        if c is None:        # Eisenwall: brusthohe Steingänge aus Basalt
            T = np.array((.74, .68, .66)); [wand(s, (m - q * L / 2 * g + n * D / 2 * g)[[0, 2]], (m + q * L / 2 * g + n * D / 2 * g)[[0, 2]], -1.5, H, n * g, QUADER, 1.6, T) for g in (1, -1)]; [wand(s, (m + q * L / 2 * g + n * D / 2 * g)[[0, 2]], (m + q * L / 2 * g - n * D / 2 * g)[[0, 2]], -1.5, H, q * g, QUADER, 1.6, T) for g in (1, -1)]
            k_ = max(1, round(L / 1.6)); [stein_(s, m + q * L * ((i + .5) / k_ - .5) + O * (H + .08), q, (L / k_ / 2 - .02, .12, D / 2 + .08), QUADER, T * s.zufall(.10) * 1.1) for i in range(k_)]; continue
        g_ = np.array(c[0]); nu = max(2, round(L / 1.4)); T = lambda u, v, P: ((.50 + .62 * np.clip(P[:, 1] / H, 0, 1)) * (1 + fleck(s, P, 1.9) * .16))[:, None] * np.ones(3)
        def welle(P): return .10 * np.sin(P[:, 0] * 2.1 + P[:, 1] * 1.7) * np.sin(P[:, 2] * 2.3 + P[:, 1] * 1.1)
        for g in (1, -1):
            f = lambda u, v, g=g: (lambda P: P + n * g * welle(P)[:, None])(m + q * ((u - .5) * L)[:, None] * g + n * g * (D / 2 * (1 - .16 * np.clip(v * 3 - 2, 0, 1) ** 2))[:, None] + O * (-.5 + v * (H + .5))[:, None]); g0 = s.grob; s.grob = False; s.gitter(f, nu, 4, PUTZ, None, g_, None, 0, n * g, T); s.grob = g0
            s.feld([m + q * g * L / 2 + n * D / 2 - O * .5, m + q * g * L / 2 - n * D / 2 - O * .5, m + q * g * L / 2 - n * D * .42 + O * H, m + q * g * L / 2 + n * D * .42 + O * H], PUTZ, 1.4, g_, q * g, T)
        s.feld([m - q * L / 2 - n * D * .42 + O * H, m + q * L / 2 - n * D * .42 + O * H, m + q * L / 2 + n * D * .42 + O * H, m - q * L / 2 + n * D * .42 + O * H], PUTZ, 1.4, g_ * 1.15, O, T)
        # Blätter machen den Rand unruhig
        N_ = round(L * (7 if s.grob else 26) * c[1]); u = s.g.uniform(-.5, .5, N_); y = s.g.uniform(.1, 1, N_) ** .7; sg = np.where(s.g.random(N_) < .5, 1., -1.); ob = s.g.random(N_) < .34; P = m + q * (u * L)[:, None] + n * (np.where(ob, s.g.uniform(-.5, .5, N_) * D, sg * D * .5))[:, None] + O * np.where(ob, H + .04, y * H)[:, None]; N = np.where(ob[:, None], O, n * sg[:, None]); j = len(s.T[0]); blaetter(s, P, N, .34 if s.grob else .20, 2, c[2])
        if k in 'df': s.T[0][j][4] = s.T[0][j][4] * (np.array([1.3, .9, .9]) if k == 'd' else np.array([2.0, 1.9, 2.6]))
        if k == 'd' and not s.grob:
            for _ in range(round(L * 1.2)): p = m + q * s.r.uniform(-L / 2, L / 2) + O * s.r.uniform(1.2, H); d = einheit(v3(s.r.uniform(-1, 1), s.r.uniform(.2, 1.4), s.r.uniform(-1, 1))); s.rund(p, p + d * s.r.uniform(.4, 1.0), .035, .008, 4, HOLZ, (.4, .36, .34), False)
    return s
def _irr(k, i):
    def f(B): return irrgarten(B, k, 760 + i)
    f.__name__ = 'irrgarten_' + k; return plan(f)
for i_, k_ in enumerate('ebdsf'): _irr(k_, i_)
# ── Springbrunnen ──
@plan
def springbrunnen(B):
    s = B(790); T = np.array((1.12, 1.10, 1.06)); was = (.20, .42, .50); n = 32
    rohr(s, (0, 0), 3.1, 3.0, -1.2, .75, QUADER, n, 2, T); rohr(s, (0, 0), 2.6, 2.6, .1, .75, QUADER, n, 1, T * .8, innen=True); scheibe(s, (0, 0), 3.12, .75, QUADER, n, T * 1.12, 2.58); rohr(s, (0, 0), 3.12, 3.12, .55, .75, QUADER, n, 1, T * 1.1); scheibe(s, (0, 0), 2.62, .55, GLAS, n, was); s.T[0][-1][2][:] = .13
    s.rund((0, .3, 0), (0, 1.1, 0), .62, .42, 14, QUADER, T); s.rund((0, 1.1, 0), (0, 1.9, 0), .30, .24, 14, QUADER, T); s.rund((0, 1.75, 0), (0, 2.15, 0), .5, 1.45, 20, QUADER, T); scheibe(s, (0, 0), 1.36, 2.12, GLAS, 20, was); s.T[0][-1][2][:] = .13; s.rund((0, 2.1, 0), (0, 2.8, 0), .18, .15, 12, QUADER, T); s.rund((0, 2.7, 0), (0, 2.95, 0), .25, .72, 16, QUADER, T); s.rund((0, 2.9, 0), (0, 3.5, 0), .13, .02, 10, QUADER, T)
    for i in range(8): w = i / 8 * math.tau; s.rund((math.sin(w) * 1.42, 2.1, math.cos(w) * 1.42), (math.sin(w) * 1.62, .55, math.cos(w) * 1.62), .05, .09, 6, LEINEN, (.75, .92, 1.0), False)
    return s
