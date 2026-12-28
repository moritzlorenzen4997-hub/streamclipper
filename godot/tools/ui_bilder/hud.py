"""Bauteile der Anzeige: gehämmertes Metall, Messing, Leder, Pergament, Glas. Höhenfeld + Licht. Danach Packen aller Bilder zu Atlanten.
Aufruf: hud.py assets/ui skripte/ui_atlas.gd Schriftordner Rohordner Sachenordner Zauberordner"""
import sys, os
from strahl import *
from PIL import ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as gf
from scipy.spatial import cKDTree
from zauber import vieleckm, bogen_
pi = np.pi; SS = 2
MESS = C(.86, .60, .26); STAHL = C(.50, .52, .57); EISEN = C(.165, .165, .185); DUNK = C(.085, .08, .095); LED = C(.20, .115, .065)
class Feld:
    """Höhe, Farbe, Metall, Rauheit, Deckung in Pixeln (doppelt aufgelöst)"""
    def __init__(s, b, h, seed=0):
        s.b, s.h = b * SS, h * SS; s.y, s.x = np.mgrid[0:s.h, 0:s.b].astype(float); s.x += .5; s.y += .5; s.H = np.zeros((s.h, s.b)); s.c = np.zeros((s.h, s.b, 3)); s.m = np.zeros((s.h, s.b)); s.r = np.full((s.h, s.b), .5); s.a = np.zeros((s.h, s.b)); s.g = np.zeros((s.h, s.b, 3)); s.seed = seed
        s.n = lambda k, z=0, o=4: fbm(np.stack([s.x / SS / 32 * k, s.y / SS / 32 * k, np.full_like(s.x, z + seed * 1.7)], -1), 1.0, o)
    def kreis(s, cx, cy, r): return r * SS - np.hypot(s.x - cx * SS, s.y - cy * SS)          # Abstand nach innen, in halben Pixeln
    def recht(s, x, y, b, h, r): qx = np.abs(s.x - (x + b / 2) * SS) - (b / 2 - r) * SS; qy = np.abs(s.y - (y + h / 2) * SS) - (h / 2 - r) * SS; return r * SS - np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - np.minimum(np.maximum(qx, qy), 0)
    def leg(s, d, stoff, hoch, fase=3.0, profil='rund', basis=0.0, deck=1.0):
        """d: Innenabstand; legt einen Körper mit gefasten Kanten auf"""
        m = np.clip(d + .5, 0, 1); t = np.clip(d / (fase * SS), 0, 1); f = np.sqrt(np.clip(t * (2 - t), 0, 1)) if profil == 'rund' else t; h = basis * SS + f * hoch * SS; c, me, ra, bu = stoff; h = h + bu(s) * SS
        k = m[..., None]; s.H = s.H * (1 - m) + h * m; s.c = s.c * (1 - k) + (c(s) if callable(c) else np.broadcast_to(c, s.c.shape)) * k; s.m = s.m * (1 - m) + me * m; s.r = s.r * (1 - m) + (ra(s) if callable(ra) else ra) * m; s.a = np.maximum(s.a * (1 - m) + m * deck, 0); return s
    def grav(s, maske, tief, breite=2.0, farbe=None, glut=None):
        """Maske (0..1) eingravieren"""
        d = edt(maske > .5); k = np.minimum(d / (breite * SS), 1); s.H -= gf(k, .8) * tief * SS; m = gf(maske, .6)[..., None]
        if farbe is not None: s.c = s.c * (1 - m) + np.array(farbe, float) * m
        if glut is not None: s.g += m * np.array(glut, float)
        return s
    def niete(s, l, r, stoff=None):
        for x, y in l: d = s.kreis(x, y, r); s.leg(d, stoff or MESSING, r * .8, r, basis=float(np.median(s.H[np.abs(d - 0) < 2]) / SS) if (np.abs(d) < 2).any() else 0)
        return s
    def fertig(s, schatten=0.0, sr=5, licht=1.0):
        gy, gx = np.gradient(gf(s.H, .7)); n = norm(np.dstack([-gx, gy, np.ones_like(s.H)])); ao = np.clip(1 - np.maximum(gf(s.H, 5 * SS) - s.H, 0) / (4.5 * SS), .25, 1)
        off = np.roll(np.roll(gf(s.H, 1.5 * SS), 3 * SS, 0), 2 * SS, 1); sch = np.clip(1 - np.maximum(off - s.H - .4 * SS, 0) / (3.5 * SS), .25, 1)
        c = tonwert(beleuchte(n, np.broadcast_to(C(0, 0, 1.0), n.shape), s.c, s.m, s.r, ao, sch, s.g) * licht); a = s.a; o = np.dstack([c, a]); o[..., :3] *= a[..., None]
        if schatten: sa = np.roll(gf(a, sr * SS), 2 * SS, 0) * schatten; o[..., 3] = a + sa * (1 - a)
        o = o.reshape(s.h // SS, SS, s.b // SS, SS, 4).mean((1, 3)); o[..., :3] /= np.maximum(o[..., 3:], 1e-4); return np.clip(o, 0, 1)
def dellen(s, k=11, t=1.5):
    r = np.random.RandomState(5 + s.seed); n = int(s.b * s.h / (k * SS) ** 2 * 1.5) + 4; p = r.rand(n, 2) * [s.b, s.h]; d, _ = cKDTree(p).query(np.stack([s.x, s.y], -1).reshape(-1, 2)); d = d.reshape(s.x.shape) / (k * SS); return t * np.minimum(d, .9) ** 2 + .25 * s.n(6, 3)
abnutz = lambda c: lambda s: np.array(c, float) * mix(.6, 1.15, s.n(2.2, 1))[..., None]
ROH = (abnutz(EISEN), 1.0, lambda s: .36 + .3 * s.n(3, 5), dellen)
SCHWARZ = (abnutz(DUNK), .9, lambda s: .45 + .3 * s.n(3, 5), lambda s: dellen(s, 12, 1.1))
MESSING = (abnutz(MESS), 1.0, lambda s: .20 + .28 * s.n(4, 6), lambda s: .35 * s.n(5, 2))
ALTM = (abnutz(MESS * .62), 1.0, lambda s: .30 + .3 * s.n(4, 6), lambda s: .5 * s.n(5, 2))
STAHLB = (abnutz(STAHL), 1.0, lambda s: .24 + .28 * s.n(4, 6), lambda s: .4 * s.n(6, 2))
LEDER = (lambda s: LED * mix(.45, 1.25, s.n(1.5, 1))[..., None], 0.0, .62, lambda s: 1.3 * s.n(7, 2, 3) + .5 * np.abs(s.n(3, 8) - .5))
LEDERD = (lambda s: LED * .52 * mix(.55, 1.2, s.n(1.2, 1))[..., None], 0.0, .66, lambda s: 1.1 * s.n(7, 2, 3) + .5 * np.abs(s.n(3, 8) - .5))
PERG = (lambda s: mix(C(.55, .41, .24), C(.86, .74, .53), glatt(.25, .72, s.n(1.0, 4)))[..., None].reshape(s.h, s.b, 3) if False else mix(C(.52, .385, .22), C(.84, .715, .50), glatt(.22, .70, .7 * s.n(.9, 4) + .3 * s.n(6, 2))[..., None]), 0.0, .9, lambda s: .5 * s.n(8, 1) + .5 * s.n(2, 3))
def zeichen(l, px, gr): 
    m = vieleckm(l, gr); o = np.zeros((px * SS, px * SS)); i = Image.fromarray((m * 255).astype('uint8')).resize((gr * SS, gr * SS), Image.LANCZOS); a = (gr - px) * SS // 2; return np.asarray(i, float)[a:a + px * SS, a:a + px * SS] / 255
O = {}
def knopf(px, ri, seed, nieten=0, tief=None):
    f = Feld(px, px, seed); c = px / 2; r = c - px * .06; f.leg(f.kreis(c, c, r), MESSING, ri * .62, ri * .5); f.leg(f.kreis(c, c, r - ri * .36), ALTM, ri * .10, 2, basis=ri * .22); f.leg(f.kreis(c, c, r - ri * .62), STAHLB, ri * .30, ri * .16, basis=ri * .20); f.leg(f.kreis(c, c, r - ri), SCHWARZ, 0, 1)
    d = f.kreis(c, c, r - ri); q = np.clip(1 - d / SS / (r - ri), 0, 1); f.H += (d > 0) * (q ** 4 * px * .035) * SS
    if nieten: f.niete([(c + np.sin(i * 2 * pi / nieten + pi / nieten) * (r - ri * .5), c - np.cos(i * 2 * pi / nieten + pi / nieten) * (r - ri * .5)) for i in range(nieten)], ri * .20)
    return f
O['knopf_gross'] = knopf(268, 21, 1, 8).fertig(.75, 6); O['knopf'] = knopf(184, 15, 2, 0).fertig(.75, 5); O['knopf_klein'] = knopf(128, 11, 3, 0).fertig(.7, 4)
# Ring über den Zauberbildern (Mitte offen)
f = knopf(184, 15, 4); d = f.kreis(92, 92, 92 - 184 * .06 - 13.5); q = f.fertig(.75, 5); k = Feld(184, 184); loch = np.clip(k.kreis(92, 92, 92 - 184 * .06 - 14) + .5, 0, 1).reshape(184, SS, 184, SS).mean((1, 3)); q[..., 3] *= 1 - loch; r = np.hypot(*(np.mgrid[0:184, 0:184] + .5 - 92)); inn = loch * glatt(50, 68, r) * .75; q[..., :3] *= (1 - loch)[..., None]; q[..., 3] = np.maximum(q[..., 3], inn); O['ring'] = q
yy, xx = np.mgrid[0:184, 0:184] + .5; r = np.hypot(xx - 92, yy - 92); O['schein'] = np.dstack([np.ones((184, 184, 3)), np.clip(np.exp(-((r - 74) / 6.0) ** 2) + .45 * np.exp(-np.abs(r - 74) / 10), 0, 1) * glatt(92, 84, r)])
O['punkt'] = np.dstack([np.ones((64, 64, 3)), np.clip(1 - np.hypot(*(np.mgrid[0:64, 0:64] + .5 - 32)) / 31, 0, 1) ** 2]); O['voll'] = np.dstack([np.ones((64, 64, 3)), glatt(31, 29.5, np.hypot(*(np.mgrid[0:64, 0:64] + .5 - 32)))]); O['weiss'] = np.ones((16, 16, 4))
# Stufenmedaillon: außen Rille für den Erfahrungsring
f = Feld(200, 200, 5); f.leg(f.kreis(100, 100, 92), MESSING, 8, 7); f.leg(f.kreis(100, 100, 83), SCHWARZ, 0, 1); f.leg(f.kreis(100, 100, 71), MESSING, 7, 5); f.leg(f.kreis(100, 100, 62), ROH, 1.0, 3, basis=1); f.niete([(100 + np.sin(a) * 87.5, 100 - np.cos(a) * 87.5) for a in np.arange(4) * pi / 2 + pi / 4], 5, STAHLB); O['medaillon'] = f.fertig(.8, 6)
# Glasrohre mit Messingfassung
def rohr(b, h, kappe, seed):
    f = Feld(b, h, seed); m = h / 2; ih = h * .27; f.leg(f.recht(4, m - ih - 5, b - 8, ih * 2 + 10, ih + 5), ALTM, 4, 4); f.leg(f.recht(kappe * .55, m - ih, b - kappe * 1.1, ih * 2, ih), SCHWARZ, 0, 1)
    for x in (3, b - 3 - kappe): f.leg(f.recht(x, 3, kappe, h - 6, 7), MESSING, 6, 6); f.leg(f.recht(x + kappe * .28, 5, kappe * .44, h - 10, 4), STAHLB, 2.5, 3, basis=5)
    for i in range(1, 4): x = kappe + (b - 2 * kappe) * i / 4; f.leg(f.recht(x - 3, m - ih - 6, 6, ih * 2 + 12, 2), ALTM, 3, 2, basis=2.5)
    q = f.fertig(.7, 4); k = Feld(b, h); loch = np.clip(k.recht(kappe + 2, m - ih, b - 2 * kappe - 4, ih * 2, 3) + .5, 0, 1)
    for i in range(1, 4): x = kappe + (b - 2 * kappe) * i / 4; loch *= 1 - np.clip(k.recht(x - 3, 0, 6, h, 2) + .5, 0, 1)
    loch = loch.reshape(h, SS, b, SS).mean((1, 3)); y = (np.arange(h) + .5 - m) / ih; gl = (.75 * np.exp(-((y + .52) / .16) ** 2) + .16 * np.exp(-((y - .62) / .14) ** 2)); du = .55 * glatt(.55, 1.0, np.abs(y)); a = np.clip(gl + du, 0, 1); q[..., 3] = q[..., 3] * (1 - loch) + a[:, None] * loch; q[..., :3] = q[..., :3] * (1 - loch)[..., None] + (gl / np.maximum(a, 1e-3))[:, None, None] * loch[..., None]; return q
O['rohr_gross'] = rohr(500, 62, 26, 6); O['rohr_klein'] = rohr(410, 48, 20, 7)
# Gegnerleiste und Bossleiste
f = Feld(136, 24, 8); f.leg(f.recht(1, 2, 134, 20, 6), ROH, 3, 3); f.leg(f.recht(6, 7, 124, 10, 3), SCHWARZ, 0, 1); O['leiste'] = f.fertig(.6, 2)
f = Feld(960, 84, 9); f.leg(f.recht(60, 22, 840, 40, 10), MESSING, 6, 6); f.leg(f.recht(70, 31, 820, 22, 5), SCHWARZ, 0, 1)
for s in (-1, 1):
    X = lambda l: [(480 + s * x, y) for x, y in l]; im = Image.new('L', (960 * SS, 84 * SS)); ImageDraw.Draw(im).polygon([(x * SS, y * SS) for x, y in X([(474, 42), (440, 12), (404, 8), (414, 24), (396, 42), (414, 60), (404, 76), (440, 72)])], fill=255); mm = np.asarray(im) > 127; f.leg(np.where(mm, edt(mm), -9.0), MESSING, 8, 7); f.leg(f.kreis(480 + s * 430, 42, 13), ROH, 3, 4, basis=5); f.niete(X([(430, 42)]), 6, STAHLB)
O['bossleiste'] = f.fertig(.8, 5); y = np.linspace(-1, 1, 24); O['fuellung'] = np.dstack([np.repeat((np.clip(.62 + .38 * np.exp(-((y + .45) / .3) ** 2) - .28 * glatt(.2, 1, y), 0, 1))[:, None, None], 3, 2) * np.ones((24, 24, 3)), np.ones((24, 24))])
# Kompass: Rahmen
f = Feld(720, 84, 10); f.leg(f.recht(26, 12, 668, 48, 10), ALTM, 5, 4); f.leg(f.recht(34, 19, 652, 34, 5), SCHWARZ, 0, 1)
for x in (6, 670): f.leg(f.recht(x, 6, 44, 60, 9), MESSING, 7, 6); f.leg(f.recht(x + 10, 15, 24, 42, 5), ROH, 2, 3, basis=5); f.niete([(x + 22, 36)], 7)
q = f.fertig(.75, 4); k = Feld(720, 84); loch = np.clip(k.recht(52, 19, 616, 34, 3) + .5, 0, 1).reshape(84, SS, 720, SS).mean((1, 3)); q[..., 3] *= 1 - loch; O['kompass'] = q
# ── 9-Felder-Rahmen ──
def eck(f, b, h, w, stoff=MESSING):
    for x in (0, 1):
        for y in (0, 1): f.leg(np.minimum(f.recht(x * (b - w), y * (h - w), w, w, 7), (w * 1.32 * SS - np.abs(f.x - x * b * SS) - np.abs(f.y - y * h * SS)) / 1.41), stoff, 5, 4, basis=2); f.niete([((w * .34) if not x else b - w * .34, (w * .34) if not y else h - w * .34)], w * .13, STAHLB)
def nahtm(f, x, y, b, h, r, t=3.0):
    d = np.abs(f.recht(x, y, b, h, r)); u = np.where(np.abs(f.x / SS - x - b / 2) / b > np.abs(f.y / SS - y - h / 2) / h, f.y, f.x) / SS; return ((d < 1.0 * SS) & ((u % 9) < 6)).astype(float)
f = Feld(192, 192, 11); f.leg(f.recht(2, 2, 188, 188, 9), ALTM, 5, 4); f.leg(f.recht(9, 9, 174, 174, 5), LEDERD, 1, 2, basis=1); f.H += (f.recht(9, 9, 174, 174, 5) > 0) * -np.clip(1 - f.recht(9, 9, 174, 174, 5) / SS / 14, 0, 1) * 4 * SS; m = nahtm(f, 19, 19, 154, 154, 4); f.leg(np.where(m > .5, 3.0, -3.0), (C(.55, .42, .26), 0, .8, lambda s: 0 * s.x), 1.2, 1, basis=2); eck(f, 192, 192, 34); O['fenster'] = f.fertig(.0)
f = Feld(160, 160, 12); f.leg(f.recht(3, 3, 154, 154, 6) + (f.n(5, 3) - .5) * 9, PERG, 1, 2); d = f.recht(3, 3, 154, 154, 6) / SS; f.c *= (.38 + .62 * glatt(-1, 20, d + 8 * (f.n(3, 9) - .5)))[..., None]; O['pergament'] = f.fertig(.6, 3)
def platte(st, an, sd):
    f = Feld(144, 88, sd); f.leg(f.recht(3, 3, 138, 82, 9), MESSING if an else ALTM, 5, 4); f.leg(f.recht(8, 8, 128, 72, 5), st, 2.0, 5, basis=2); f.niete([(x, y) for x in (13, 131) for y in (13, 75)], 3.4, MESSING); return f
O['taste'] = platte(LEDER, 0, 13).fertig(.6, 3, .9); f = platte(LEDER, 1, 14); f.c = f.c * 1.5; f.g += C(.10, .035, .0) * (f.recht(8, 8, 128, 72, 5) > 0)[..., None]; O['taste_an'] = f.fertig(.6, 3); f = platte((lambda s: np.full(s.c.shape, .05) * mix(.6, 1.2, s.n(2, 1))[..., None], 0, .8, lambda s: 1.0 * s.n(7, 2, 3)), 0, 15); f.c *= .7; q = f.fertig(.4, 3, .55); O['taste_aus'] = q
f = Feld(144, 84, 16); f.leg(f.recht(3, 5, 138, 100, 12), ALTM, 5, 4); f.leg(f.recht(9, 11, 126, 90, 7), LEDERD, 1, 3, basis=1); O['reiter'] = f.fertig(.3, 3, .75); f = Feld(144, 84, 17); f.leg(f.recht(3, 3, 138, 100, 12), MESSING, 6, 5); f.leg(f.recht(9, 9, 126, 90, 7), LEDER, 2, 3, basis=1); f.c *= 1.5; f.g += C(.09, .04, .0) * (f.recht(9, 9, 126, 90, 7) > 0)[..., None]; O['reiter_an'] = f.fertig(.3, 3)
f = Feld(136, 136, 18); f.leg(f.recht(2, 2, 132, 132, 10), ROH, 4, 4); f.leg(f.recht(9, 9, 118, 118, 6), (abnutz(C(.045, .04, .05)), .2, .7, lambda s: .7 * s.n(5, 2)), 0, 1); d = f.recht(9, 9, 118, 118, 6) / SS; f.H += (d > 0) * np.clip(1 - d / 12, 0, 1) ** 2 * 5 * SS; O['fach'] = f.fertig(.4, 2)
f = Feld(136, 136, 19); d = f.recht(4, 4, 128, 128, 9); f.leg(np.minimum(d, 7 * SS - d), (C(.95, .95, .95), 1.0, .3, lambda s: .4 * s.n(5, 2)), 4, 3.5); q = f.fertig(0); l = q[..., :3].mean(-1, keepdims=True); q[..., :3] = np.clip(l * 1.25 + .10, 0, 1); d = d.reshape(136, SS, 136, SS).mean((1, 3)) / SS; in_ = (d > 6) * np.exp(-(d - 6) / 9) * .55; q[..., :3] = np.where((q[..., 3] < .5)[..., None], 1.0, q[..., :3]); q[..., 3] = np.maximum(q[..., 3], in_); O['rahmen'] = q
f = Feld(160, 72, 20); f.leg(f.recht(3, 3, 154, 66, 8), ALTM, 4, 3); f.leg(f.recht(7, 7, 146, 58, 5), SCHWARZ, 0, 1); q = f.fertig(.6, 3, .8); O['karte9'] = q
f = Feld(96, 28, 21); f.leg(f.recht(1, 2, 94, 24, 8), ALTM, 3.5, 3); f.leg(f.recht(6, 7, 84, 14, 4), SCHWARZ, 0, 1); O['rinne'] = f.fertig(.4, 2)
f = Feld(400, 24, 22); xm = np.abs(f.x / SS - 200); f.leg((3.2 * np.clip(1 - xm / 196, 0, 1) ** .6 - np.abs(f.y / SS - 12)) * SS, MESSING, 2.5, 2); f.leg((9 - np.abs(f.x / SS - 200) - np.abs(f.y / SS - 12)) * SS / 1.41, MESSING, 4, 5); O['zierlinie'] = f.fertig(.5, 2)
O['kerbe'] = O['punkt']
# ── Geprägte Zeichen ──
Z = {}
a = bogen_(0, -.06, .48, .5, 5.2, 40); Z['rolle'] = [('l', a, .15), ('p', [(.02, .68), (.54, .44), (.12, .11)])]
Z['menue'] = [('p', [(-.62, y + .10), (.62, y + .10), (.62, y - .10), (-.62, y - .10)]) for y in (.44, 0, -.44)]
Z['karte'] = [('p', [(-.70, .46), (-.24, .60), (.24, .46), (.70, .60), (.70, -.46), (.24, -.60), (-.24, -.46), (-.70, -.60)]), ('-l', [(-.24, .52), (-.24, -.42)], .05), ('-l', [(.24, .42), (.24, -.52)], .05), ('-l', [(-.52, -.20), (-.36, .08), (-.06, -.08), (.12, .20)], .06), ('-l', [(.36, .32), (.56, .10)], .07), ('-l', [(.56, .32), (.36, .10)], .07)]
Z['beutel'] = [('p', bogen_(0, -.16, .60, -2.7, 2.7, 30, .54) + [(.16, .30), (-.16, .30)]), ('p', [(-.40, .70), (-.14, .62), (0, .72), (.14, .62), (.40, .70), (.18, .36), (-.18, .36)]), ('-l', [(-.26, .33), (.26, .33)], .06), ('-l', [(0, .02), (0, -.42)], .07), ('-l', [(-.18, -.06), (.18, -.06)], .07)]
Z['held'] = [('p', bogen_(0, .28, .30, 0, 2 * pi)), ('p', [(-.62, -.70), (-.54, -.26), (-.24, -.06), (0, -.20), (.24, -.06), (.54, -.26), (.62, -.70)]), ('-l', [(-.16, -.10), (0, -.42), (.16, -.10)], .05)]
Z['hand'] = [('l', [(-.36, -.10), (-.40, .40)], .17), ('l', [(-.14, 0), (-.15, .62)], .17), ('l', [(.09, 0), (.11, .60)], .17), ('l', [(.31, -.10), (.36, .38)], .16), ('p', [(-.46, .02), (.40, .02), (.36, -.36), (.18, -.68), (-.20, -.68), (-.42, -.36)]), ('l', [(-.40, -.30), (-.70, .06)], .17)]
Z['mund'] = [('p', bogen_(0, .12, .68, 0, 2 * pi, 40, .48)), ('p', [(-.40, -.20), (-.52, -.66), (.02, -.34)]), ('-k', [(-.30, .12)], .09), ('-k', [(0, .12)], .09), ('-k', [(.30, .12)], .09)]
Z['tuer'] = [('p', [(-.46, -.70)] + bogen_(0, .22, .46, -pi / 2, pi / 2) + [(.46, -.70)]), ('-l', [(0, .62), (0, -.66)], .045), ('-k', [(.13, -.08)], .07), ('-l', [(-.40, .20), (.40, .20)], .05), ('-l', [(-.40, -.42), (.40, -.42)], .05)]
Z['truhe'] = [('p', [(-.66, .06)] + bogen_(0, .06, .66, -pi / 2, pi / 2, 20, .50) + [(.66, .06)]), ('p', [(-.66, -.04), (.66, -.04), (.60, -.60), (-.60, -.60)]), ('-p', [(-.13, .14), (.13, .14), (.13, -.22), (-.13, -.22)]), ('k', [(0, -.03)], .07)]
Z['auftrag'] = [('p', [(0, .74), (.40, 0), (0, -.74), (-.40, 0)]), ('-p', [(0, .40), (.20, 0), (0, -.40), (-.20, 0)]), ('p', [(0, .22), (.10, 0), (0, -.22), (-.10, 0)])]
Z['haus'] = [('p', [(-.70, .02), (0, .66), (.70, .02), (.50, .02), (.50, -.60), (-.50, -.60), (-.50, .02)]), ('-p', [(-.14, -.60), (-.14, -.16), (.14, -.16), (.14, -.60)])]
Z['ort'] = [('p', bogen_(0, .22, .44, -2.2, 2.2, 30) + [(0, -.76)]), ('-k', [(0, .22)], .18)]
Z['hoehle'] = [('p', [(-.74, -.58), (-.52, .14), (-.18, .58), (.22, .50), (.56, .10), (.74, -.58)]), ('-p', [(-.32, -.58)] + bogen_(0, -.22, .32, -pi / 2, pi / 2, 16, .38) + [(.32, -.58)])]
Z['schaedel'] = [('p', bogen_(0, .18, .54, 0, 2 * pi, 30, .50)), ('p', [(-.28, -.10), (.28, -.10), (.26, -.62), (-.26, -.62)]), ('-k', [(-.21, .10)], .14), ('-k', [(.21, .10)], .14), ('-p', [(0, -.06), (.08, -.22), (-.08, -.22)]), ('-l', [(-.09, -.40), (-.09, -.62)], .04), ('-l', [(.09, -.40), (.09, -.62)], .04)]
Z['schloss'] = [('l', bogen_(0, .16, .28, -pi / 2, pi / 2) , .13), ('l', [(-.28, .16), (-.28, -.05)], .13), ('l', [(.28, .16), (.28, -.05)], .13), ('p', [(-.46, .02), (.46, .02), (.46, -.62), (-.46, -.62)]), ('-k', [(0, -.22)], .09), ('-l', [(0, -.22), (0, -.44)], .07)]
Z['kreuz'] = [('l', [(-.44, -.44), (.44, .44)], .20), ('l', [(-.44, .44), (.44, -.44)], .20)]
Z['plus'] = [('l', [(-.50, 0), (.50, 0)], .22), ('l', [(0, -.50), (0, .50)], .22)]
Z['haken'] = [('l', [(-.52, -.02), (-.16, -.40), (.54, .44)], .20)]
Z['stern'] = [('p', [(np.sin(i * pi / 5) * (.74 if i % 2 == 0 else .32), np.cos(i * pi / 5) * (.74 if i % 2 == 0 else .32)) for i in range(10)])]
Z['pfeil'] = [('p', [(0, .70), (.46, -.56), (0, -.28), (-.46, -.56)])]
Z['gilde'] = [('p', [(-.44, .70), (.44, .70), (.44, -.62), (0, -.34), (-.44, -.62)]), ('-p', [(np.sin(i * pi / 5) * (.28 if i % 2 == 0 else .12), .22 + np.cos(i * pi / 5) * (.28 if i % 2 == 0 else .12)) for i in range(10)])]
Z['buch'] = [('p', [(-.66, .50), (-.10, .40), (0, .30), (.10, .40), (.66, .50), (.66, -.46), (.10, -.54), (0, -.64), (-.10, -.54), (-.66, -.46)]), ('-l', [(0, .30), (0, -.58)], .05), ('-l', [(-.52, .24), (-.16, .16)], .05), ('-l', [(-.52, -.02), (-.16, -.10)], .05), ('-l', [(.52, .24), (.16, .16)], .05), ('-l', [(.52, -.02), (.16, -.10)], .05)]
Z['flamme'] = [('p', [(-.02, .80), (.12, .42), (.36, .20), (.46, -.14), (.36, -.50), (0, -.70), (-.36, -.50), (-.46, -.14), (-.32, .16), (-.18, .02), (-.16, .38)]), ('-p', [(.02, .10), (.18, -.16), (.16, -.44), (0, -.56), (-.17, -.42), (-.14, -.18)])]
for k in ('helm', 'brust', 'haende', 'stiefel', 'ring', 'amulett', 'waffe'): pass
Z['s_helm'] = [('p', [(-.50, -.60)] + bogen_(0, .12, .50, -pi / 2, pi / 2, 24, .60) + [(.50, -.60), (.20, -.60), (.16, -.12), (.07, -.02), (.07, -.42), (-.07, -.42), (-.07, -.02), (-.16, -.12), (-.20, -.60)])]
Z['s_brust'] = [('p', [(-.62, .52), (-.26, .66), (-.14, .46), (.14, .46), (.26, .66), (.62, .52), (.56, .08), (.40, .02), (.40, -.62), (-.40, -.62), (-.40, .02), (-.56, .08)]), ('-l', [(0, .40), (0, -.56)], .05), ('-l', [(-.36, -.28), (.36, -.28)], .05)]
Z['s_haende'] = Z['hand'] + [('-l', [(-.40, -.46), (.36, -.46)], .05)]
Z['s_stiefel'] = [('p', [(-.36, .70), (.10, .70), (.10, -.10), (.58, -.34), (.62, -.62), (-.36, -.62)]), ('-l', [(-.36, .48), (.10, .48)], .05), ('-l', [(-.34, -.48), (.60, -.48)], .05)]
Z['s_ring'] = [('l', bogen_(0, -.18, .42, 0, 2 * pi), .13), ('p', [(-.22, .52), (-.12, .72), (.12, .72), (.22, .52), (0, .26)])]
Z['s_amulett'] = [('l', bogen_(0, .62, .52, 1.9, 2 * pi - 1.9, 24, .80), .06), ('p', [(0, .10), (.30, -.22), (0, -.66), (-.30, -.22)]), ('-p', [(0, -.06), (.14, -.24), (0, -.46), (-.14, -.24)])]
Z['s_waffe'] = [('p', [(.66, .70), (.40, .62), (-.24, -.04), (-.06, -.22), (.60, .44)]), ('l', [(-.40, .06), (.04, -.38)], .12), ('l', [(-.22, -.22), (-.52, -.52)], .13), ('k', [(-.56, -.56)], .11)]
def symbol(l, px, gold=True):
    f = Feld(px, px, len(l)); m = zeichen(l, px, int(px * 1.24) // 2 * 2); d = np.where(m > .5, edt(m > .5), -edt(m <= .5) + 1.0); f.leg(d, (abnutz(C(1.0, .83, .52) if gold else C(.8, .8, .82)), 1.0, lambda s: .30 + .15 * s.n(4, 6), lambda s: .15 * s.n(5, 2)), px * .045, px * .055); q = f.fertig(0, licht=1.45); q[..., :3] = np.clip(q[..., :3] * .72 + .28 * C(1.0, .88, .62), 0, 1); a = q[..., 3]; sa = np.clip(gf(a, px * .022) * 1.5, 0, .85); o = q.copy(); o[..., 3] = a + sa * (1 - a); o[..., :3] = q[..., :3] * (a / np.maximum(o[..., 3], 1e-4))[..., None]; return o
GR = {'rolle': 104, 'hand': 88, 'mund': 88, 'tuer': 88, 'truhe': 88}
for k, l in Z.items(): O['i_' + k] = symbol(l, GR.get(k, 64))
# ── Packen ──
def packe(l, b, h, rand=2):
    """l: [(Name, Bild)] -> Bild, Plätze. Reihen nach Höhe; Ränder werden zwei Pixel weit fortgesetzt"""
    o = np.zeros((h, b, 4)); p = {}; x = y = z = 0
    for n, i in sorted(l, key=lambda q: -q[1].shape[0]):
        H, B = i.shape[:2]
        if x + B + 2 * rand > b: x = 0; y += z; z = 0
        assert y + H + 2 * rand <= h, ('Atlas voll', n, y, H)
        o[y:y + H + 2 * rand, x:x + B + 2 * rand] = np.pad(i, ((rand, rand), (rand, rand), (0, 0)), 'edge'); p[n] = (x + rand, y + rand, B, H); x += B + 2 * rand; z = max(z, H + 2 * rand)
    print('Höhe', y + z, 'von', h); return o, p
def lies(p, px, rand=.03):
    a = np.asarray(Image.open(p).convert('RGBA'), float) / 255; m = a[..., 3] > .03; ys, xs = np.where(m.any(1))[0], np.where(m.any(0))[0]; q = a[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]; s = int(max(q.shape[:2]) * (1 + 2 * rand)); o = np.zeros((s, s, 4)); y, x = (s - q.shape[0]) // 2, (s - q.shape[1]) // 2; o[y:y + q.shape[0], x:x + q.shape[1]] = q; return klein(o, px)
def schatten(i, px): a = i[..., 3]; s = np.roll(gf(a, px * .02), 2, 0) * .7; o = i.copy(); o[..., 3] = a + s * (1 - a); o[..., :3] *= (a / np.maximum(o[..., 3], 1e-4))[..., None]; return o
def dunkelklinge(i): l = i[..., :3].mean(-1, keepdims=True); o = i.copy(); g = C(.42, .20, .72) * l * 1.1 + C(.10, .02, .22); o[..., :3] = np.clip(g + np.maximum(l - .6, 0) * C(.9, .6, 1.4), 0, 1); a = gf(i[..., 3], 5); s = np.clip(a * 1.3, 0, .8); o[..., :3] = o[..., :3] * i[..., 3:] + C(.50, .14, .95) * (1 - i[..., 3:]); o[..., 3] = np.maximum(i[..., 3], s); return o
if __name__ == '__main__':
    ziel, gd, schrift, roh, sa, zau = sys.argv[1:7]; os.makedirs(ziel, exist_ok=True); al = {}
    bl, p = packe(list(O.items()), 1024, 1024); bild(bl).save(ziel + '/hud.png'); al.update({k: (0, *v) for k, v in p.items()})
    d = []; E = 124
    for k in ('schatten', 'schwert', 'falcata', 'axt', 'breit', 'hammer', 'khopesh', 'grossaxt', 'rhomphaia', 'lang', 'speer', 'bogen', 'stab'): i = lies(f'{sa}/speer.png' if k == 'speer' else f'{roh}/{k}.png', E); d.append((k, schatten(dunkelklinge(i) if k == 'schatten' else i, E)))
    for s in ('helm', 'brust', 'haende', 'stiefel', 'ring', 'amulett'):
        for t in range(4): f = f'{sa}/{s}{t}.png'; d.append((f'{s}{t}', schatten(lies(f if os.path.exists(f) else f'{roh}/{s}{t}.png', E), E)))
    for k in 'eisen holz leder kohle sehne ranke essenz silber glut frost sturm schwarz stern rune drache fleisch fisch blume trank muenze'.split(): d.append(('st_' + k, schatten(lies(f'{sa}/{k}.png', E), E)))
    for k in ('kraft', 'geschick', 'zaeh', 'geist', 'glueck'): d.append(('a_' + k, lies(f'{zau}/a_{k}.png', E, 0)))
    bl, p = packe(d, 1024, 1024); bild(bl).save(ziel + '/dinge.png'); al.update({k: (1, *v) for k, v in p.items()}); z = []
    for f in sorted(os.listdir(zau)):
        if f.startswith('z_'): z.append((f[:-4], klein(np.asarray(Image.open(f'{zau}/{f}').convert('RGBA'), float) / 255, 124)))
    bl, p = packe(z, 1024, 384); bild(bl).convert('RGB').save(ziel + '/zauber.png'); al.update({k: (2, *v) for k, v in p.items()})
    # Kompassband (läuft waagrecht um)
    B, H = 1536, 48; im = Image.new('L', (B * 2, H * 2)); dr = ImageDraw.Draw(im); fo = ImageFont.truetype(schrift + '/alegreya-700.woff2', 72)
    for i in range(48):
        x = i * B * 2 / 48
        if i % 12 == 0: t = 'NOSW'[i // 12]; q = dr.textbbox((0, 0), t, font=fo); [dr.text((x + o - (q[0] + q[2]) / 2, H - (q[1] + q[3]) / 2), t, fill=255, font=fo) for o in (0, B * 2)]
        else: l = 26 if i % 6 == 0 else 15 if i % 3 == 0 else 8; dr.rectangle([x - 2, H - l, x + 2, H + l], fill=255 if i % 3 == 0 else 150)
    m = np.asarray(im.resize((B, H), Image.LANCZOS), float) / 255; f = Feld(B, H); g = C(.055, .05, .06) * mix(.6, 1.6, f.n(1, 1))[..., None]; g = g.reshape(H, SS, B, SS, 3).mean((1, 3)); sd = gf(m, 2)[..., None]; c = g * (1 - .8 * sd) * (1 - m[..., None]) + C(.98, .86, .58) * m[..., None]; Image.fromarray((np.clip(c, 0, 1) * 255).astype('uint8')).save(ziel + '/kompass.png')
    # Hintergründe
    f = Feld(1024, 512, 31); f.leg(np.full_like(f.x, 99.0), (lambda s: LED * .50 * mix(.35, 1.25, s.n(.5, 1))[..., None], 0.0, .6, lambda s: 1.6 * s.n(5, 2, 3) + 1.2 * np.abs(s.n(1.6, 8) - .5)), 0, 1); v = np.hypot(f.x / f.b * 2 - 1, (f.y / f.h * 2 - 1) * .8); q = f.fertig(0, licht=.62); q[..., :3] *= (1 - .55 * glatt(.45, 1.25, v)).reshape(512, SS, 1024, SS).mean((1, 3))[..., None]; bild(q).convert('RGB').save(ziel + '/leder.jpg', quality=88)
    n = np.random.RandomState(3).rand(128, 128); n = sum(gf(n, s, mode='wrap') * s for s in (2, 4, 8)); n = (n - n.min()) / (n.max() - n.min()); Image.fromarray((n * 255).astype('uint8')).save(ziel + '/rauschen.png')
    open(gd, 'w').write('# Von tools/ui_bilder/hud.py erzeugt: Name -> [Bild (0 hud, 1 dinge, 2 zauber), Ausschnitt]\nconst A := {\n' + '\n'.join(f'\t"{k}": [{v[0]}, Rect2({v[1]}, {v[2]}, {v[3]}, {v[4]})],' for k, v in al.items()) + '\n}\n')
