#!/usr/bin/env python3
"""Baut die Bilder der Innenräume: assets/innen/farbe.webp und relief.webp (je 4 x 4 Kacheln zu 512, als Texture2DArray eingelesen).
Aufruf: innen_tex.py <0ad-art-Ordner> <Ziel>   Quellen: 0 A.D. (CC BY-SA 3.0) und Rechnung mit numpy.
relief: R, G = Normale, B = Rauheit"""
import sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as gf, map_coordinates
A, Z = sys.argv[1:3]; N = 512; R = np.random.default_rng(3)
SK = A + '/textures/skins/structural/'
def bild(p, k=None, g=(N, N)):
    a = Image.open(p).convert('RGB'); a = a.crop(k) if k else a; return np.asarray(a.resize(g, Image.LANCZOS), float) / 255
def G(x, s): return gf(x, (s, s, 0) if x.ndim == 3 else s, mode='wrap')
def naht(a, r=70):
    """kachelbar machen: Ränder mit einer versetzten Fassung überblenden"""
    for ax in (0, 1):
        n = a.shape[ax]; b = np.roll(a, n // 2, ax); t = np.arange(n); w = np.clip((np.minimum(t, n - 1 - t) - 4) / r, 0, 1); w = w * w * (3 - 2 * w); s = [1, 1, 1]; s[ax] = n; w = w.reshape(s); a = a * w + b * (1 - w)
    return a
def flach(a, s=60, st=.8):
    """große Helligkeitsflecken dämpfen"""
    m = G(a, s); return np.clip(a - st * (m - m.mean((0, 1))), 0, 1)
def rausch(sx, sy, okt=4):
    o = np.zeros((N, N)); v = 1.
    for i in range(okt): x = gf(R.standard_normal((N, N)), (max(.4, sy / 2**i), max(.4, sx / 2**i)), mode='wrap'); o += v * x / x.std(); v *= .55
    return o / o.std()
def ton(h, f0, f1, st=1.): t = np.clip(.5 + h * .22 * st, 0, 1)[..., None]; return np.array(f0) * (1 - t) + np.array(f1) * t
def relief(h, st, rau):
    dx = (np.roll(h, 1, 1) - np.roll(h, -1, 1)) * st; dy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * st; v = np.stack([dx, dy, np.ones_like(dx)], -1); v /= np.linalg.norm(v, axis=-1, keepdims=True)
    return np.dstack([v[..., 0] * .5 + .5, v[..., 1] * .5 + .5, np.broadcast_to(np.clip(rau, 0, 1), h.shape)])
def grau(a): return a @ np.array([.3, .59, .11])
def norm(a, m=.5):
    g = grau(a).mean(); return np.clip(a * m / g, 0, 1)
L = []
def leg(a, h, st, rau): L.append((np.clip(a, 0, 1), relief(h, st, rau)))
Y, X = np.mgrid[0:N, 0:N] / N

def maser(seed=0, aeste=3):
    # Holzmaserung längs X: verzerrte Jahresringe, feine Fasern, Äste
    y = Y * 11 + .55 * rausch(150, 22, 2) * .6; ast = np.zeros((N, N))
    for i in range(aeste):
        cx, cy = R.uniform(0, 1, 2); dx = (X - cx + .5) % 1 - .5; dy = (Y - cy + .5) % 1 - .5; d = np.sqrt((dx * .55) ** 2 + dy ** 2); y += 1.4 * np.exp(-(d / .045) ** 2) * np.sign(dy + 1e-6) * .8; ast = np.maximum(ast, np.exp(-(d / .013) ** 2))
    ring = np.sin(y * 2 * np.pi); ring = np.sign(ring) * np.abs(ring) ** .7; ring = gf(ring, 1.2, mode='wrap'); f = rausch(60, .7, 3); p = rausch(26, .55, 1); poren = np.clip(p - 1.35, 0, 2)
    return ring * .55 + f * .55 - poren * 1.1 - ast * 2.6
# 0 Dielen: Bretter längs X mit Fugen, 4 Bretter je Kachel
h = maser(1, 4); q = np.floor(Y * 4).astype(int); ver = np.array([.13, .58, .33, .84]); hell = np.array([.0, .55, -.45, .25]); hh = np.zeros((N, N))
for i in range(4): m = q == i; hh[m] = np.roll(h, int(ver[i] * 377), 1)[m]
fy = np.minimum((Y * 4) % 1, 1 - (Y * 4) % 1) / 4 * N; st = np.abs((X - ver[q] + .5) % 1 - .5) * N; fug = np.minimum(1, np.minimum(fy, st) / 2.6); nag = np.zeros((N, N))
for i in range(4):
    for dx in (-9, 9):
        for dy in (.25, .75): d = np.hypot(((X * N - ver[i] * N - dx + 256) % N) - 256, Y * N - (i + dy) * 128); nag = np.maximum(nag, d < 2.6)
a = ton(hh * .8 + hell[q] * 1.1, (.33, .235, .155), (.67, .52, .375)); a *= (.25 + .75 * fug)[..., None]; a[nag > 0] = (.16, .14, .13); a *= (1 + .06 * rausch(60, 60, 2))[..., None]; leg(a, hh * .35 + fug * 5, .55, .62 + .1 * (1 - fug) - .04 * hh)
# 1 Holz: durchgehende Maserung
h = maser(2, 2); a = ton(h, (.36, .25, .16), (.66, .50, .355)); leg(a, h, .22, .60 - .05 * h)
# 2 Putz: Lehm mit Kellenstrichen
h = rausch(70, 45, 5) * .7 + rausch(9, 4, 2) * .3; a = naht(flach(bild(SK + 'iber_struct.png', (56, 376, 736, 706)), 50, .85)); a = a / a.mean((0, 1)) ; a = np.clip((1 + (a - 1) * .9) * np.array([.78, .735, .655]) * (1 + .035 * h)[..., None], 0, 1); leg(a, gf(h, 1.2, mode='wrap') * 3 + grau(a) * 14, .5, .93)
# 3 Bruchstein
a = naht(bild(SK + 'kush_struct.png', (6, 650, 530, 1018)), 46); a = norm(flach(a, 70), .47); g = grau(a); leg(a, gf(g, .8, mode='wrap') * 22, .55, .88)
# 4 Quader
a = bild(SK + 'hele_blocks.png', (0, 0, 512, 512)); a = norm(a, .58) * np.array([.99, .965, .91]); g = grau(a); leg(a * (1 + .05 * rausch(40, 40, 3))[..., None], gf(g, .8, mode='wrap') * 20, .55, .82)
# 5 Bodenplatten
a = bild(A + '/textures/terrain/types/medit_city_pavement.png'); a = norm(a, .44) * np.array([1., .965, .9]); g = grau(a); a = a * (1 + .05 * rausch(50, 50, 4))[..., None]; leg(a, gf(g, .7, mode='wrap') * 24, .5, .66)
# 6 Leinen: Gewebe
k = 64; w = np.sin(X * k * 2 * np.pi); v = np.sin(Y * k * 2 * np.pi); sch = ((np.floor(X * k * 2) + np.floor(Y * k * 2)) % 2); h = np.where(sch > 0, np.abs(v) , np.abs(w)) ; n = rausch(14, 14, 4); a = np.ones((N, N, 3)) * .60 + ((h - .6) * .20 + n * .022 + rausch(40, .6, 1) * .02 + rausch(.6, 40, 1) * .02)[..., None]; leg(a, h * 2.0 + n * .5, .5, .96)
# 7 Stroh und Schilf
a = bild(SK + 'gaul_struct_1.png', (0, 4, 512, 128), (N, N)); a = naht(a, 40); g = grau(a); a = np.dstack([g * 1.12, g * 1.0, g * .72]) * .75 + a * .25; a[..., 1] = np.minimum(a[..., 1], a[..., 0] * .94); a = norm(a, .42); f = rausch(.8, 26, 2); a = a * .55 + ton(f, (.30, .25, .13), (.66, .57, .34)) * .55; leg(a, f * 1.3 + grau(a) * 8, .5, .95)
# 8 Teppich: Rauten und Bordüre (eine Kachel = ein Teppich)
im = Image.new('RGB', (N * 2, N * 2), (118, 30, 28)); d = ImageDraw.Draw(im); M = N * 2; gold, blau, creme, dkl = (196, 150, 78), (38, 52, 86), (214, 196, 160), (62, 18, 20)
for r, c in ((0, dkl), (18, gold), (28, blau), (104, gold), (114, dkl), (124, (118, 30, 28))): d.rectangle((r, r, M - r, M - r), fill=c)
for s in range(4):
    for i in range(15):
        t = 66 + i * (M - 132) / 14; p = [(t, 66), (M - 66, t), (M - t, M - 66), (66, M - t)][s]; e = 26 if i % 2 else 18
        d.polygon([(p[0] - e, p[1]), (p[0], p[1] - e), (p[0] + e, p[1]), (p[0], p[1] + e)], fill=gold if i % 2 else creme); e *= .5; d.polygon([(p[0] - e, p[1]), (p[0], p[1] - e), (p[0] + e, p[1]), (p[0], p[1] + e)], fill=dkl if i % 2 else (118, 30, 28))
def raute(x, y, e, c): d.polygon([(x - e, y), (x, y - e), (x + e, y), (x, y + e)], fill=c)
for j in range(7):
    for i in range(7):
        x = 124 + (i + .5) * (M - 248) / 7; y = 124 + (j + .5) * (M - 248) / 7
        if (i + j) % 2 == 0 and max(abs(i - 3), abs(j - 3)) > 1: raute(x, y, 40, blau); raute(x, y, 28, gold); raute(x, y, 17, (118, 30, 28))
for e, c in ((230, gold), (218, dkl), (196, blau), (150, creme), (140, (118, 30, 28)), (96, gold), (84, blau), (48, creme), (34, dkl)): raute(M / 2, M / 2, e, c)
a = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255; f = rausch(1.0, 1.0, 1); ab = rausch(40, 40, 4); kn = np.sin(Y * 128 * 2 * np.pi); a = a * (1.0 + .10 * f + .10 * ab + .06 * kn)[..., None] + .02; leg(a, f * .8 + kn * .8, .45, .97)
# 9 Eisen: gehämmert, leicht rostig
h = rausch(9, 9, 2); r = np.clip(rausch(26, 26, 5) - 1.3, 0, 1.2); a = np.ones((N, N, 3)) * .36 * (1 + .05 * h + .05 * rausch(1, 1, 1))[..., None]; a = a * (1 - .35 * r)[..., None] + (r * .35)[..., None] * np.array([.36, .20, .11]); leg(a, h * 1.2, .4, .40 + .28 * r)
# 10 Fell und Leder
f = rausch(1.6, 22, 3); g = rausch(50, 50, 3); a = ton(f + g * .7, (.30, .22, .15), (.68, .56, .42)); leg(a, f * 2.2, .5, .97)
# 11 Ziegel
zy = np.floor(Y * 8).astype(int); xx = X * 4 + .5 * (zy % 2); zx = np.floor(xx).astype(int) % 4; fx = np.minimum(xx % 1, 1 - xx % 1) / 4 * N; fy = np.minimum((Y * 8) % 1, 1 - (Y * 8) % 1) / 8 * N; e = np.minimum(fx, fy) + rausch(7, 7, 2) * .8; m = np.clip((e - 2.2) / 2.5, 0, 1); t = R.uniform(-1, 1, (8, 4))[zy, zx]; n = rausch(6, 6, 4)
a = ton(t * 1.2 + n * .5, (.40, .19, .13), (.66, .37, .26)) * m[..., None] + (1 - m)[..., None] * np.array([.52, .47, .40]) * (1 + .08 * n)[..., None]; leg(a, m * 7 + n * .5, .5, .9)
# 12 Bleiverglasung: Rauten
u = (X * 6 + Y * 8); v = (X * 6 - Y * 8); fu = np.minimum(u % 1, 1 - u % 1); fv = np.minimum(v % 1, 1 - v % 1); b = np.minimum(fu, fv); m = np.clip((b - .045) / .03, 0, 1); sch = R.uniform(.72, 1., (32, 32))[np.floor(u).astype(int) % 6 , np.floor(v).astype(int) % 6]; a = np.ones((N, N, 3)) * (.95 * sch * (1 + .05 * rausch(20, 20, 3)))[..., None] * np.array([1., .97, .86]); a = a * m[..., None] + (1 - m)[..., None] * .09; leg(a, m * -4 + rausch(30, 30, 2) * .8, .5, .25 + .4 * (1 - m))
# 13 Buchrücken: 4 Reihen
im = Image.new('RGB', (N, N), (14, 10, 8)); d = ImageDraw.Draw(im); F = [(92, 34, 26), (52, 62, 44), (74, 52, 32), (42, 48, 70), (112, 82, 48), (60, 34, 42), (134, 112, 78), (38, 34, 32), (84, 66, 40)]
for r in range(4):
    x = 0
    while x < N - 6:
        b = min(int(R.integers(13, 34)), N - x); ho = int(R.integers(92, 122)); y1 = r * 128 + 127; f = np.array(F[R.integers(len(F))]) * R.uniform(.75, 1.2); g = tuple(int(min(255, q * 1.9 + 20)) for q in f)
        for i in range(b): s = np.sin((i + .5) / b * np.pi) ** .55; d.line((x + i, y1 - ho, x + i, y1), fill=tuple(int(q * (.35 + .75 * s)) for q in f))
        for q in (.10, .16, .80, .86): d.line((x + 2, y1 - ho * (1 - q), x + b - 3, y1 - ho * (1 - q)), fill=g)
        if R.uniform() < .6: d.rectangle((x + 4, y1 - ho * .72, x + b - 5, y1 - ho * .56), fill=tuple(int(q * .8) for q in g))
        x += b
a = np.asarray(im, float) / 255 * (1 + .10 * rausch(3, 8, 3))[..., None]; leg(a, grau(gf(a, (1.5, 1.5, 0))) * 14, .5, .7)
# 14 Lehmboden mit Strohresten
a = bild(A + '/textures/terrain/types/temperate/mud_01.png'); a = norm(flach(naht(a), 60, .9), .40); g = grau(a); im = Image.new('L', (N, N), 0); d = ImageDraw.Draw(im)
for i in range(260): x, y, w, l = R.uniform(0, N), R.uniform(0, N), R.uniform(0, 3.14), R.uniform(8, 26); [d.line((x + ox, y + oy, x + ox + np.cos(w) * l, y + oy + np.sin(w) * l), fill=int(R.uniform(90, 230)), width=1) for ox in (-N, 0, N) for oy in (-N, 0, N)]
s = np.asarray(im, float)[..., None] / 255; a = a * .85 * np.array([1.06, .97, .86]) * (1 - s * .8) + s * .8 * np.array([.66, .55, .33]); leg(a, gf(g, 1.5, mode='wrap') * 16 + s[..., 0] * 1.5, .5, .95)
# 15 glatt: Ton, Wachs, Brot
n = rausch(24, 24, 5); f = rausch(1.2, 1.2, 1); leg(np.ones((N, N, 3)) * .62 * (1 + .05 * n + .025 * f)[..., None], n * .8, .5, .62 + .05 * n)
for k, name in ((0, 'farbe'), (1, 'relief')):
    B = np.zeros((N * 4, N * 4, 3))
    for i, l in enumerate(L): B[i // 4 * N:i // 4 * N + N, i % 4 * N:i % 4 * N + N] = l[k]
    Image.fromarray((np.clip(B, 0, 1) * 255 + .5).astype('uint8')).save(f'{Z}/{name}.webp', quality=92 if k == 0 else 94, method=6)
