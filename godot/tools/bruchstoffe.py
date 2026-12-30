"""Vierte Reihe für assets/bau/{farbe,relief}.webp: Innenflächen für Bruchstücke, nahtlos kachelnd.
12 gespaltenes Holz (Faser längs v), 13 gebrochener Stein, 14 Mauerkern (Bruchsteine in Mörtel), 15 Lehm mit Stroh.
Dazu assets/bau/ringe.webp (Jahresringe) und ringe_n.webp."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc
N = 1024; Z = 'assets/bau/'; R = np.random.default_rng(4)
def rausch(sx, sy, saat=0):
    a = gf(np.random.default_rng(saat).normal(size=(N, N)), (sy, sx), mode='wrap'); a -= a.mean(); return a / a.std()
def fbm(s, saat, n=5): return sum(rausch(s / 2 ** i, s / 2 ** i, saat * 10 + i) * .55 ** i for i in range(n)) / 1.6
def zellen(n, saat, st=.8):       # nahtloses Voronoi: Abstand zur nächsten Grenze, Zellnummer
    r = np.random.default_rng(saat); p = (np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1) + .5 + st * (r.random((n, n, 2)) - .5)) / n * N; y, x = np.mgrid[:N, :N].astype(float)
    x = x + fbm(40, saat + 1) * 9; y = y + fbm(40, saat + 2) * 9; a = np.full((N, N), 1e9); b = a.copy(); k = np.zeros((N, N), int)
    for i, q in enumerate(p.reshape(-1, 2)):
        dx = np.abs(x - q[0]) % N; dy = np.abs(y - q[1]) % N; d = np.hypot(np.minimum(dx, N - dx), np.minimum(dy, N - dy)); m = d < a; b = np.where(m, a, np.minimum(b, d)); k[m] = i; a = np.where(m, d, a)
    return b - a, k, a
def farb(t, l): t = np.clip(t, 0, 1)[..., None]; x = np.linspace(0, 1, len(l)); return np.stack([np.interp(t[..., 0], x, [c[i] for c in l]) for i in range(3)], -1)
def norm(h, k): dx = np.roll(h, -1, 1) - np.roll(h, 1, 1); dy = np.roll(h, -1, 0) - np.roll(h, 1, 0); n = np.dstack([-dx * k, dy * k, np.ones_like(h)]); return n / np.linalg.norm(n, axis=2, keepdims=True)
def fertig(c, h, k, rau):
    ao = np.clip(1 + (h - gf(h, 14, mode='wrap')) * .35, .45, 1.15); c = np.clip(c * ao[..., None], 0, 1); n = norm(h, k); return (c * 255).astype('uint8'), (np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, np.clip(rau, 0, 1)]) * 255).round().astype('uint8')
def holz():
    # Fasern laufen längs, reißen in Stufen auf, einzelne Splitter stehen vor
    y, x = np.mgrid[:N, :N].astype(float); w = rausch(60, 260, 1) * 16; g = lambda a: mc(a, [y, (x + w) % N], order=1, mode='wrap')
    fein = g(rausch(.9, 55, 2)); mittel = g(rausch(3.5, 120, 3)); stufe = g(rausch(16, 90, 4)); stufe = np.round(stufe * 1.6) / 1.6; h = stufe * .9 + mittel * .5 + fein * .33; riss = np.clip(g(rausch(1.6, 45, 5)) - 1.7, 0, 1); h -= riss * 2.4
    t = .5 + .17 * mittel + .13 * fein + .10 * rausch(120, 200, 6) - riss * .5; return fertig(farb(t, [(.33, .20, .10), (.62, .42, .23), (.80, .60, .37), (.93, .77, .53)]), h, 1.7, .86 + .05 * fein - .1 * (stufe > .5))
def stein():
    # Muschelige Bruchflächen, Körner, einzelne Adern
    d, k, a = zellen(7, 11, 1.0); r = np.random.default_rng(3); nx = r.normal(size=(49, 2)) * .9; y, x = np.mgrid[:N, :N] / N * 7; f = nx[k, 0] * np.sin(x * 2 * np.pi / 7 * 2 + k) + nx[k, 1] * np.cos(y * 2 * np.pi / 7 * 2 + k)
    korn = rausch(1.1, 1.1, 21); grob = fbm(26, 22, 6); h = gf(f, 2, mode='wrap') * 1.6 + grob * .9 + korn * .16 + np.clip(d / 26, 0, 1) * .8; ader = np.exp(-(rausch(50, 28, 23) * 9) ** 2) * .5; sp = np.clip(rausch(1.6, 1.6, 24) - 1.5, 0, 1)
    c = farb(.5 + .14 * grob + .10 * korn + .04 * f, [(.29, .27, .25), (.47, .44, .40), (.62, .58, .53), (.78, .75, .70)]); c = c + ader[..., None] * np.array([.16, .15, .13]) + sp[..., None] * np.array([.25, .24, .22]); return fertig(c, h, 1.5, .90 - .25 * sp + .03 * korn)
def mauer():
    d, k, a = zellen(6, 31, .85); fuge = 1 - np.clip((d - 9) / 14, 0, 1); r = np.random.default_rng(5); ton = r.uniform(.25, .8, 36)[k]; rot = (r.random(36) < .28)[k]; korn = rausch(1.2, 1.2, 32); grob = fbm(18, 33, 5)
    s = farb(ton * .7 + .12 * grob + .07 * korn + .1, [(.30, .28, .26), (.50, .46, .41), (.70, .66, .58)]); z = farb(ton * .6 + .1 * grob + .2, [(.36, .17, .10), (.58, .30, .19), (.72, .44, .30)]); s = np.where(rot[..., None], z, s); m = farb(.5 + .15 * grob + .12 * korn, [(.52, .47, .39), (.68, .62, .53), (.82, .77, .67)])
    c = s * (1 - fuge[..., None]) + m * fuge[..., None]; h = (1 - fuge) * (1.6 + np.clip(d / 60, 0, 1) * .9 + grob * .3) + fuge * grob * .5 + korn * .14; return fertig(c, h, 1.6, .92 + .03 * korn)
def lehm():
    grob = fbm(34, 41, 6); korn = rausch(1.3, 1.3, 42); im = Image.new('L', (N * 2, N * 2)); im2 = Image.new('L', (N * 2, N * 2)); r = np.random.default_rng(6); D, E = ImageDraw.Draw(im), ImageDraw.Draw(im2)
    for i in range(420):
        x, y, w, l = r.uniform(0, N), r.uniform(0, N), r.uniform(0, 6.28), r.uniform(26, 120); hell = int(r.uniform(110, 255))
        for ox in (0, N):
            for oy in (0, N): q = [(x + ox, y + oy), (x + ox + np.cos(w) * l, y + oy + np.sin(w) * l)]; D.line(q, fill=hell, width=int(r.integers(3, 6))); E.line(q, fill=255, width=4)
    fa = lambda b: np.max([np.asarray(b, float)[i:i + N, j:j + N] for i in (0, N) for j in (0, N)], 0) / 255
    s = gf(fa(im), .8, mode='wrap'); riss = np.clip(6 - zellen(5, 43, .9)[0], 0, 6) / 6; c = farb(.5 + .16 * grob + .09 * korn, [(.33, .23, .15), (.53, .39, .26), (.70, .55, .39)]) * (1 - .5 * riss[..., None]); st = np.clip(s * 1.4, 0, 1)[..., None]; c = c * (1 - st) + np.array([.86, .70, .40]) * (.55 + .55 * s[..., None]) * st
    return fertig(c, grob * .8 + korn * .15 + s * 1.5 - riss * 1.6, 1.5, .95 - .12 * s)
def ringe():
    n = 512; y, x = (np.mgrid[:n, :n] - 255.5) / 256; w = np.arctan2(y, x); r = np.hypot(x * 1.03, y); q = lambda s, a: np.asarray(Image.fromarray(rausch(s, s, a).astype('float32')).resize((n, n)))
    r2 = r + .022 * q(90, 51) + .008 * np.sin(w * 3 + 1); z = r2 * 17 + .5 * np.sin(r2 * 9); ring = (z % 1) ** 2.4; saum = np.clip((r - .86) / .04, 0, 1); kern = np.clip((.5 - r) / .25, 0, 1); str_ = q(2, 52)
    c = farb(.72 - .42 * ring - .2 * kern + .05 * str_, [(.36, .22, .12), (.62, .43, .25), (.85, .67, .44)]); spalt = sum(np.exp(-((np.angle(np.exp(1j * (w - a)))) * np.maximum(r, .05) * 90) ** 2) * (r > b) for a, b in ((.4, .1), (2.5, .35), (4.4, .22), (5.5, .5))); c *= (1 - .75 * np.clip(spalt, 0, 1))[..., None]; c = c * (1 - saum[..., None]) + np.array([.21, .15, .10]) * (.8 + .2 * str_[..., None]) * saum[..., None]
    h = -ring * .8 + .25 * str_ - spalt * 3; Image.fromarray((np.clip(c, 0, 1) * 255).astype('uint8')).save(Z + 'ringe.webp', quality=90); Image.fromarray(((norm(h, 1.2) * .5 + .5) * 255).astype('uint8')).save(Z + 'ringe_n.webp', quality=90)
T = [holz(), stein(), mauer(), lehm()]; ringe()
for i, n in enumerate(['farbe', 'relief']):
    a = np.asarray(Image.open(Z + n + '.webp').convert('RGB'))[:3 * N]; Image.fromarray(np.vstack([a, np.hstack([t[i] for t in T])])).save(Z + n + '.webp', quality=90 if i == 0 else 88, method=4)
    p = Z + n + '.webp.import'; s = open(p).read().replace('slices/vertical=3', 'slices/vertical=4'); open(p, 'w').write(s)
