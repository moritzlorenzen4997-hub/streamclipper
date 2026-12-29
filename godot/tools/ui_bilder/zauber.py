"""Bilder der Fähigkeiten (gemaltes Licht) und Attribut-Medaillen. Aufruf: zauber.py Ziel Rohordner(modelle.gd) Sachenordner(sachen.py)"""
import sys
from strahl import *
from PIL import ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as gf, map_coordinates
N = 320; Y, XX = np.mgrid[0:N, 0:N]; X_ = (XX + .5) / N * 2 - 1; Y_ = 1 - (Y + .5) / N * 2; Rr = np.hypot(X_, Y_); Wi = np.arctan2(X_, Y_)
pi = np.pi; R = np.random.RandomState
def n2(s, z=0.0, o=4, x=None, y=None): x = X_ if x is None else x; y = Y_ if y is None else y; return fbm(np.stack([x, y, np.full_like(x, z)], -1), s, o)
def grund(f, z=0): f = np.array(f, float); k = (1 - glatt(.1, 1.45, Rr)) * (.35 + .9 * n2(2.2, z)); return f * k[..., None] * .55 + C(.012, .010, .016)
def add(b, m, f): return b + np.asarray(m)[..., None] * np.array(f, float)
def linie(pts, w=.02, schlank=False):
    """Leuchten entlang eines Streckenzugs"""
    d = np.full((N, N), 9.0); pts = np.array(pts, float); n = len(pts) - 1
    for i in range(n):
        a, b = pts[i], pts[i + 1]; ba = b - a; h = np.clip(((X_ - a[0]) * ba[0] + (Y_ - a[1]) * ba[1]) / max(ba @ ba, 1e-9), 0, 1); q = np.hypot(X_ - a[0] - h * ba[0], Y_ - a[1] - h * ba[1]); d = np.minimum(d, q / (1 if not schlank else max(.12, np.sin((i + .5) / n * pi))))
    return np.exp(-(d / w) ** 2) + .35 * np.exp(-d / (w * 4))
def lade(p, s=1.0, x=0, y=0, dr=0, spiegel=False):
    i = Image.open(p).convert('RGBA'); k = int(N * s); i = i.resize((k, k), Image.LANCZOS)
    if spiegel: i = i.transpose(Image.FLIP_LEFT_RIGHT)
    i = i.rotate(dr, Image.BICUBIC); o = Image.new('RGBA', (N, N)); o.paste(i, (int(N / 2 + x * N / 2 - k / 2), int(N / 2 - y * N / 2 - k / 2))); return np.asarray(o, float) / 255
def auf(b, i, t=(1, 1, 1), schatten=.6): b = b * (1 - schatten * gf(i[..., 3], N / 40))[..., None]; a = i[..., 3:]; return b * (1 - a) + (i[..., :3] ** 1.4) * np.array(t, float) * a
def schein(i, w): return np.maximum(gf(i[..., 3], N * w) - i[..., 3] * .0, 0)
def flammen(z, hoch=1.0, basis=-.8, breit=.6, s=2.2):
    n = n2(s, z, 4, X_ * 1.6, (Y_ - 0) * .8 - z) ; k = (Y_ - basis) / hoch; w = breit * (1 - .75 * np.clip(k, 0, 1)); m = glatt(.0, .45, n * 1.5 - np.abs(X_) / np.maximum(w, .05) * .55 - np.clip(k, 0, 2) * .55 + .12) * (k > -.1); return m
def feuerfarbe(m, a=(1.0, .28, .03), b=(1.0, .85, .35)): return (m[..., None] * mix(np.array(a, float), np.array(b, float), glatt(.45, 1.0, m)[..., None])) * 1.5
LILA = C(.55, .16, 1.15); HELL = C(1.1, .75, 1.6)
def sichel(cx, cy, r, a0, a1, w):
    x, y = X_ - cx, Y_ - cy; a = np.arctan2(y, x); d = np.hypot(x, y); t = ((a - a0) % (2 * pi)) / (a1 - a0); in_ = (t < 1); q = np.sin(np.clip(t, 0, 1) * pi) ** .7; kante = d - r; return in_ * glatt(0, .015, kante + w * q) * glatt(.02, 0, kante) * np.clip(1 + kante / (w * np.maximum(q, .05)), 0, 1) ** 1.3 * q
def blitz(a, b, seed, t=5, st=.22):
    r = R(seed); p = [np.array(a, float), np.array(b, float)]
    for k in range(t):
        q = [p[0]]
        for i in range(len(p) - 1): v = p[i + 1] - p[i]; q += [(p[i] + p[i + 1]) / 2 + C(-v[1], v[0]) * r.uniform(-st, st), p[i + 1]]
        p = q
    return p
def funken(seed, n, f, r=.9): 
    q = R(seed); m = np.zeros((N, N))
    for i in range(n): x, y, s = q.uniform(-r, r), q.uniform(-r, r), q.uniform(.008, .02); d2 = (X_ - x) ** 2 + (Y_ - y) ** 2; m += np.exp(-d2 / s ** 2) + .25 * np.exp(-np.sqrt(d2) / (s * 3))
    return m[..., None] * np.array(f, float)
def bau(roh, sa):
    w = lambda k, *a, **b: lade(f'{roh}/{k}.png', *a, **b); s = lambda k, *a, **b: lade(f'{sa}/{k}.png', *a, **b); o = {}
    b = grund((1.0, .35, .1), 1); b = add(b, sichel(.35, -.35, 1.05, pi * .55, pi * 1.0, .42), C(1.0, .42, .10) * 1.6); i = w('breit', .92, .02, -.02); b = add(b, schein(i, .04), (.9, .35, .08)); o['wucht'] = auf(b, i, (1.25, 1.1, 1)) + funken(3, 26, (1.4, .7, .25))
    b = grund(LILA, 2); tw = np.zeros((N, N))
    for k in range(3): xx = X_ / (.18 + .42 * (Y_ + .9) / 1.8); tw = np.maximum(tw, glatt(.50, .80, n2(1.7, k * 3 + 1, 4, xx * .9 + Y_ * 2.2 + k, Y_ * 1.2 - xx * .8)) * glatt(1.08, .75, np.abs(xx)) * (.55 + .45 * np.abs(xx)))
    b = b + feuerfarbe(tw, LILA, HELL) + feuerfarbe(glatt(.25, 0, np.hypot(X_ * .6, (Y_ + .86) * 2.4)) * .8, LILA, HELL); o['feuersturm'] = b + funken(5, 22, HELL)
    b = grund((.9, .65, .25), 3); i = w('schild', .84); b = add(b, schein(i, .06), C(1.0, .66, .2) * 1.1); b = auf(b, i, (1.05, 1.0, .95)); o['standfest'] = add(b, np.exp(-np.abs(Rr - .88) / .02) * .7, (1.0, .75, .35))
    b = grund((.9, .06, .05), 4); tr = np.where(Y_ < -.15, np.hypot(X_, Y_ + .15) - .50, np.abs(X_) - .50 * np.clip(1 - (Y_ + .15) / 1.0, 0, 1) ** 1.35); m = glatt(.012, -.012, tr); h = np.clip(-tr / .5, 0, 1); dn = np.sqrt(np.clip(h * (2 - h), 0, 1)); b = add(b, np.exp(-np.maximum(tr, 0) / .16) * (1 - m), (.8, .05, .04)); b = b * (1 - m)[..., None] + m[..., None] * mix(C(.16, .0, .01), C(.80, .03, .03), dn[..., None]); b = add(b, m * np.exp(-(((X_ + .20) / .09) ** 2 + ((Y_ + .02) / .22) ** 2)), (1.2, .8, .75)); o['blutdurst'] = add(b, m * np.exp(-((np.hypot(X_ - .02, Y_ + .17) - .40) / .035) ** 2) * (X_ > .02) * (Y_ < 0), (.9, .2, .15))
    b = grund((.9, .10, .06), 5); i = s('schaedel', .80, 0, -.02); b = add(b, schein(i, .07), (.8, .08, .05)); b = auf(b, i, (.95, .85, .8)); b = add(b, linie([(-.85, .75), (0, .03), (.85, -.75)], .035, True), (1.6, .22, .12)); o['hinrichten'] = add(b, linie([(-.85, .75), (0, .03), (.85, -.75)], .012, True), (1.5, 1.1, .9))
    b = grund((.45, .65, 1.0), 6)
    for k in range(3): b = add(b, sichel(0, 0, .86 - k * .02, k * 2 * pi / 3, k * 2 * pi / 3 + 1.95, .40), C(.75, .92, 1.25) * 1.3)
    o['wirbel'] = auf(b, w('schwert', .62), (1.2, 1.2, 1.25)) + funken(6, 14, (.9, 1.0, 1.4))
    b = grund((.55, .30, .14), 7); st = zellen(np.stack([X_ * 1.0, Y_ * 1.9, np.zeros_like(X_)], -1), 2.6, 4); fels = mix(C(.05, .035, .03), C(.36, .25, .17), (n2(5, 1) * glatt(0, .25, st[1] - st[0]))[..., None]); bo = glatt(.32, .22, Y_ + .08 * n2(4, 3)); b = b * (1 - bo)[..., None] + fels * bo[..., None]; ri = linie(blitz((-.05, .28), (.10, -1.0), 4, 4, .28), .045) + .8 * linie(blitz((.0, -.2), (.75, -.75), 7, 4, .25), .028) + .8 * linie(blitz((0, -.1), (-.8, -.62), 9, 4, .25), .028); b = b + feuerfarbe(np.clip(ri, 0, 1.2) * glatt(.42, .25, Y_)); 
    for x, y, r_, k in ((-.45, .45, .13, 1), (.30, .55, .16, 2), (.62, .22, .09, 3), (-.15, .72, .08, 4), (-.72, .18, .07, 5)): q = np.hypot(X_ - x, Y_ - y) + .06 * n2(6, k) - .03; m = glatt(r_, r_ - .03, q); b = b * (1 - m)[..., None] + (m * (.4 + .9 * glatt(-.1, .15, (Y_ - y) - (X_ - x))))[..., None] * C(.36, .25, .18) * (.5 + n2(7, k))[..., None]; b = add(b, m * glatt(.0, -.12, Y_ - y), (.7, .22, .03))
    o['erdschlag'] = b
    b = grund(LILA, 8); xx, yy = (X_ + Y_) / 2 ** .5, (Y_ - X_) / 2 ** .5; q = (.38 - xx); sw = glatt(.36, .75, n2(2.0, 5, 4, xx * .9, yy * 3.4) + .35 - np.abs(yy) / (.36 * np.clip(1 - q / 1.7, .02, 1)) * .5) * (q > -.1) * np.clip(1 - q / 1.65, 0, 1); b = b + feuerfarbe(sw, LILA * .9, HELL); k = np.hypot(xx - .38, yy); b = add(b, np.exp(-(k / .19) ** 2), C(1.6, 1.3, 1.9)); b = add(b, np.exp(-k / .22), LILA * 1.4); o['bolzen'] = b + funken(9, 16, HELL)
    b = grund(LILA, 10); a = Wi + 1.9 * np.exp(-Rr * 1.2) * 2; sp = glatt(.45, .75, n2(1.6, 2, 4, np.cos(a) * (1 + Rr), np.sin(a) * (1 + Rr))) * glatt(.30, .5, Rr) * glatt(1.05, .6, Rr); b = b + feuerfarbe(sp * .8, LILA, HELL); b = b * glatt(.30, .42, Rr)[..., None]; o['tiefe'] = add(b, np.exp(-np.abs(Rr - .41) / .035) * (.6 + .5 * np.cos(Wi - .6)), HELL * 1.3)
    b = grund((1, .3, .05), 11); f = glatt(.40, .75, n2(2.4, 4, 4, np.sin(Wi) * 1.2 * (1.4 - Rr), np.cos(Wi) * 1.2 * (1.4 - Rr)) + .5 - np.abs(Rr - .62) / .30 * .5); b = b + feuerfarbe(f); b = add(b, np.exp(-((Rr - .60) / .035) ** 2), (1.3, .85, .4)); o['nova'] = add(b, np.exp(-(Rr / .16) ** 2), (1.2, .55, .15)) + funken(12, 20, (1.5, .7, .2))
    b = grund((.2, .55, 1.0), 12); i = s('frost', .86, 0, -.10); b = add(b, glatt(.45, .85, n2(2.2, 9)) * .5, (.4, .75, 1.1)); b = add(b, schein(i, .06), C(.25, .65, 1.2)); o['frost'] = auf(b, i, (.75, .95, 1.1), .3) + funken(13, 26, (.7, 1.0, 1.4))
    b = grund(LILA, 13); wx = np.hypot(X_, (Y_ + .42) * 2.6); 
    for k in range(4): b = add(b, np.exp(-((wx - .25 - k * .24) / .035) ** 2) * (1 - k * .2), LILA * 1.3)
    tr = np.where(Y_ < .05, np.hypot(X_, Y_ - .05) - .26, np.abs(X_) - .26 * np.clip(1 - (Y_ - .05) / .75, 0, 1) ** 1.4); m = glatt(.01, -.01, tr); b = add(b, np.exp(-np.maximum(tr, 0) / .12) * (1 - m), LILA); b = b * (1 - m)[..., None] + m[..., None] * mix(C(.08, .02, .2), C(.62, .25, 1.3), np.clip(-tr / .25, 0, 1)[..., None]); o['quelle'] = add(b, m * np.exp(-(((X_ + .09) / .05) ** 2 + ((Y_ - .10) / .12) ** 2)), (1.2, 1.0, 1.5))
    b = grund((.3, .45, 1.1), 14); b = add(b, linie(blitz((-.35, 1.05), (.18, -1.05), 21, 5, .24), .032), C(.75, .95, 1.7) * 1.3)
    for q, r_, sd in (((-.12, .35), (.80, .10), 5), ((.0, -.05), (-.75, -.45), 8), ((.05, -.35), (.70, -.75), 11)): b = add(b, linie(blitz(q, r_, sd, 4, .25), .016), (.55, .75, 1.5))
    o['blitz'] = b
    b = grund((.1, .7, .6), 15); a = Wi - 2.6 * np.log(Rr + .12); sp = np.clip(np.sin(a * 3 + n2(2, 3) * 2), 0, 1) ** 2.5 * glatt(1.05, .5, Rr) * glatt(.08, .3, Rr); b = add(b, sp, (.18, .95, .75)); b = add(b, np.exp(-(Rr / .17) ** 2) + .5 * np.exp(-Rr / .2), (.8, 1.5, 1.2)); 
    for k in range(3): x, y = np.sin(k * 2.1 + .4) * .62, np.cos(k * 2.1 + .4) * .62; d = np.hypot((X_ - x), (Y_ - y) * .85); m = glatt(.17, .10, d + .05 * n2(5, k)); b = add(b, m, (.55, 1.0, .9)); b = b * (1 - .92 * np.maximum(glatt(.035, .02, np.hypot(X_ - x - .055, Y_ - y - .02)), np.maximum(glatt(.035, .02, np.hypot(X_ - x + .055, Y_ - y - .02)), glatt(.04, .02, np.hypot((X_ - x) * 1.4, Y_ - y + .075)))))[..., None]
    o['seelensog'] = b
    b = grund((.35, .15, .75), 16) + funken(17, 40, (.8, .8, 1.2)) * .5; xx, yy = (X_ + Y_) / 2 ** .5, (Y_ - X_) / 2 ** .5; q = xx + .30; sw = glatt(.36, .75, n2(2.0, 8, 4, xx * .9, yy * 3) + .35 - np.abs(yy) / (.46 * np.clip(1 - q / 1.8, .02, 1)) * .5) * (q > -.4) * np.clip(1 - q / 1.8, 0, 1); b = b + feuerfarbe(sw); i = s('glut', .46, -.24, -.24); b = auf(b, i, (1.4, 1.1, 1), 0); o['meteor'] = add(b, np.exp(-np.maximum(np.hypot(X_ + .24, Y_ + .24) - .36, 0) / .10) * .5, (1.2, .45, .1))
    b = grund(LILA, 18)
    for k, a in ((3, .16), (2, .30), (1, .55)): i = s('stiefel2', .72, -.02 - k * .19, -.05, 0, True); b = add(b, gf(i[..., 3], 3) * a, LILA * .9)
    i = s('stiefel2', .72, .16, -.05, 0, True); b = add(b, schein(i, .04), LILA); o['schritt'] = auf(b, i, (.95, .85, 1.25), .2) + funken(19, 14, HELL)
    b = grund((.9, .6, .15), 19); a1 = np.maximum(np.hypot(X_, Y_ + .55), np.hypot(X_, Y_ - .55)) - 1.0; m = glatt(.01, -.02, a1); b = add(b, np.exp(-np.maximum(a1, 0) / .10) * (1 - m), (.9, .5, .1)); iris = glatt(.36, .34, Rr); st = .5 + .5 * n2(3, 2, 4, np.sin(Wi) * 4, np.cos(Wi) * 4); aug = mix(C(.75, .68, .55) * (1 - .5 * np.abs(X_))[..., None], (st * (.4 + 1.8 * Rr))[..., None] * C(1.5, .75, .12), iris[..., None]); aug = aug * (1 - glatt(.34, .30, np.abs(Rr - .36) * 8))[..., None] * glatt(.0, .05, np.hypot(X_ * 3.2, Y_) - .27)[..., None]; b = b * (1 - m)[..., None] + aug * m[..., None] * glatt(0, -.18, a1)[..., None]; b = add(b, np.exp(-(np.hypot(X_ + .12, Y_ - .14) / .05) ** 2), (1.5, 1.5, 1.5)); o['auge'] = add(b, np.exp(-np.abs(a1) / .02), (1.1, .75, .25))
    b = grund((.35, .7, .25), 20)
    for a, x in ((26, -.28), (-26, .28), (0, 0)): b = auf(b, w('pfeil', .96, x, -.02, a), (1.25, 1.2, 1.1))
    o['pfeile'] = b
    b = grund((.4, .75, .2), 21); b = auf(b, w('hacke', .95, .05, .02), (1.3, 1.25, 1.3)); b = auf(b, s('blume', .62, -.40, -.05)); o['sammler'] = auf(b, s('eisen', .46, .42, -.42), (1.2, 1.2, 1.2))
    b = grund((.15, .8, .25), 22); xx, yy = (X_ + Y_) / 2 ** .5, (Y_ - X_) / 2 ** .5; bl = np.abs(yy) - .40 * np.sin(np.clip((xx + .72) / 1.44, 0, 1) * pi) ** .8; m = glatt(.01, -.01, bl) * (np.abs(xx) < .72); ad = np.exp(-(yy / .018) ** 2) + sum(np.exp(-((np.abs(yy) - (xx - c) * .8) / .014) ** 2) * (xx > c) for c in np.arange(-.6, .5, .17)); b = add(b, gf(m, N * .05) * (1 - m), (.35, 1.2, .35)); b = b * (1 - m)[..., None] + m[..., None] * mix(C(.04, .22, .05), C(.30, .80, .18), (.3 + .7 * n2(3, 4) + .4 * (yy > 0) * .5)[..., None]); b = add(b, m * np.clip(ad, 0, 1), (.55, 1.0, .35)); o['heilung'] = b + funken(23, 22, (.7, 1.5, .6))
    b = grund((1.0, .65, .15), 24); i = s('muenze', .86); b = add(b, schein(i, .05), (.7, .42, .1)); o['handel'] = auf(b, i, (1.35, 1.2, 1.0)) + funken(25, 10, (1.4, 1.1, .5))
    b = grund((1.0, .4, .1), 26); i = s('amboss', .88, 0, -.04); b = add(b, np.exp(-np.hypot(X_ - .15, Y_ - .22) / .25), (1.0, .4, .08)); b = auf(b, i, (1.4, 1.3, 1.25)); fu = R(4)
    for k in range(16): a = fu.uniform(-1.4, 1.4); r_ = fu.uniform(.3, .75); b = add(b, linie([(.15 + np.sin(a) * r_ * .45, .22 + np.cos(a) * r_ * .45), (.15 + np.sin(a) * r_, .22 + np.cos(a) * r_)], .010), C(1.6, .85, .3) * .9)
    o['meister'] = b
    b = grund(LILA, 27)
    for x, y, g in ((-.52, .30, .55), (.10, .42, .62), (.58, .22, .5), (-.22, -.30, .66), (.38, -.36, .62)): i = w('pfeil', g, x, y, 200); b = add(b, schein(i, .025), LILA * 1.6); b = add(b, linie([(x + .10 * g, y + .3 * g), (x + .30 * g, y + 1.5 * g)], .02, True), LILA * .9); b = auf(b, i, (1.1, .95, 1.5), 0)
    o['hagel'] = b; return o
# ── Attribut-Medaillen: geprägtes Metall ──
def vieleckm(l, px=N): 
    i = Image.new('L', (px * 2, px * 2)); d = ImageDraw.Draw(i)
    for art, *q in l:
        f = 0 if art[0] == '-' else 255; art = art.lstrip('-'); z = [((x + 1) * px, (1 - y) * px) for x, y in q[0]]
        if art == 'p': d.polygon(z, fill=f)
        elif art == 'l': d.line(z, fill=f, width=int(q[1] * px), joint='curve'); [d.ellipse([x - q[1] * px / 2, y - q[1] * px / 2, x + q[1] * px / 2, y + q[1] * px / 2], fill=f) for x, y in (z[0], z[-1])]
        elif art == 'k': x, y = z[0]; r = q[1] * px; d.ellipse([x - r, y - r, x + r, y + r], fill=f)
    return np.asarray(i.resize((px, px), Image.LANCZOS), float) / 255
def bogen_(cx, cy, r, a, b, n=30, ry=None): return [(cx + np.sin(t) * r, cy + np.cos(t) * (ry or r)) for t in np.linspace(a, b, n)]
ZEI = {
    'kraft': [('l', [(-.40, -.40), (.28, .28)], .11), ('l', [(.40, -.40), (-.28, .28)], .11), ('p', bogen_(.32, .32, .30, -.35, 1.9) + [(.18, .18)]), ('p', bogen_(-.32, .32, .30, -1.9, .35) + [(-.18, .18)]), ('k', [(-.42, -.42)], .08), ('k', [(.42, -.42)], .08)],
    'geschick': [('p', [(-.42, -.52), (-.30, -.10), (-.08, .28), (.24, .56), (.44, .62), (.42, .38), (.24, .02), (-.04, -.26), (-.30, -.42)]), ('-l', [(-.42, -.54), (.05, .08), (.34, .48)], .035), ('-l', [(-.10, -.12), (.10, -.10)], .03), ('-l', [(.02, .06), (.24, .10)], .03), ('-l', [(-.12, -.10), (-.18, .12)], .03), ('-l', [(.06, .12), (.02, .32)], .03), ('l', [(-.52, -.66), (-.36, -.42)], .05)],
    'zaeh': [('p', [(0, .62), (.24, .50), (.50, .48), (.48, .05), (.32, -.34), (0, -.62), (-.32, -.34), (-.48, .05), (-.50, .48), (-.24, .50)]), ('-l', [(0, .48), (.34, .37), (.33, .02), (.20, -.26), (0, -.44), (-.20, -.26), (-.33, .02), (-.34, .37), (0, .48)], .035), ('-p', [(-.06, .30), (.06, .30), (.06, .10), (.20, .10), (.20, -.01), (.06, -.01), (.06, -.26), (-.06, -.26), (-.06, -.01), (-.20, -.01), (-.20, .10), (-.06, .10)])],
    'geist': [('p', [(-.62, 0), (-.40, .22), (-.15, .33), (.15, .33), (.40, .22), (.62, 0), (.40, -.22), (.15, -.33), (-.15, -.33), (-.40, -.22)]), ('-k', [(0, 0)], .26), ('k', [(0, 0)], .17), ('-k', [(0, 0)], .06)] + [('l', [(np.sin(a) * .50, np.cos(a) * .50), (np.sin(a) * .66, np.cos(a) * .66)], .06) for a in (-.6, -.2, .2, .6, pi - .6, pi - .2, pi + .2, pi + .6)],
    'glueck': [('l', [(0, 0), (.06, -.30), (.24, -.60)], .07)] + [x for a in (0, pi / 2, pi, 3 * pi / 2) for x in [('k', [(np.sin(a) * .32 + np.cos(a) * .125, np.cos(a) * .32 - np.sin(a) * .125 + .08)], .165), ('k', [(np.sin(a) * .32 - np.cos(a) * .125, np.cos(a) * .32 + np.sin(a) * .125 + .08)], .165), ('p', [(0, .08), (np.sin(a) * .34 + np.cos(a) * .27, np.cos(a) * .34 - np.sin(a) * .27 + .08), (np.sin(a) * .34 - np.cos(a) * .27, np.cos(a) * .34 + np.sin(a) * .27 + .08)]), ('-l', [(np.sin(a) * .08, np.cos(a) * .08 + .08), (np.sin(a) * .36, np.cos(a) * .36 + .08)], .03)]]}
def medaille(l, f):
    m = vieleckm(l); h = np.minimum(edt(m > .5) / N, .035) * 1.1; r = Rr; h = h + .05 * glatt(.10, .0, np.abs(r - .86)) - .02 * glatt(.80, .70, r) + .012 * n2(9, 3); h = gf(h, 1.1); gy, gx = np.gradient(h * N / 2 * 2.2); n = norm(np.dstack([-gx, gy, np.ones_like(h)])); rille = glatt(.02, 0, gf(np.minimum(edt(m < .5) / N, .03), 1)) * (m < .5)
    alb = np.array(f, float) * mix(.45, 1.1, np.clip(m * 1.0 + .45 * (r > .78) + .2 * n2(6, 2), 0, 1))[..., None]; c = beleuchte(n, np.broadcast_to(C(0, 0, 1.0), n.shape), alb, 1.0, mix(.5, .24, m), 1 - .5 * rille); return np.dstack([tonwert(c), glatt(.97, .95, r)])
ATTF = {'kraft': (.95, .42, .25), 'geschick': (.55, .85, .40), 'zaeh': (.80, .80, .86), 'geist': (.66, .48, 1.0), 'glueck': (1.0, .74, .30)}
if __name__ == '__main__':
    z, roh, sa = sys.argv[1:4]; vig = (.45 + .55 * glatt(1.35, .7, Rr))[..., None]
    for k, b in bau(roh, sa).items(): bild(np.dstack([tonwert(b * vig * 1.15), np.ones((N, N))])).convert('RGB').save(f'{z}/z_{k}.png')
    for k in ZEI: bild(medaille(ZEI[k], ATTF[k])).save(f'{z}/a_{k}.png')
