#!/usr/bin/env python3
"""Grasbüschel als Bild: R = Helligkeit, G = Blütenmaske, B = Trockenheit, Alpha = Halm. Vier Büschel nebeneinander."""
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import uniform_filter
import numpy as np, math
B, H, S = 512, 384, 4; bild = np.zeros((H, B * 4, 4), 'f4'); r = np.random.default_rng(11)
for k in range(4):
    im = Image.new('RGBA', (B * S, H * S), (90, 0, 0, 0)); d = ImageDraw.Draw(im); n = 88 if k < 3 else 62
    for i in range(n):
        t = i / n; x = r.uniform(.07, .93) * B * S; rand = abs(x / B / S - .5) * 2; h = H * S * r.uniform(.42, .97) * (1 - .42 * rand ** 2) * (.72 + .28 * t) ; nei = r.normal(0, .20) * h + (x / B / S - .5) * h * .35; bi = r.normal(0, .14) * h; br = r.uniform(5.5, 10.5) * S * .55; v = np.linspace(0, 1, 13)
        px = x + nei * v + bi * v ** 2.4; py = H * S - h * (v - .10 * abs(bi) / h * v ** 3); q = br * (1 - v ** 1.7) + .6; hell = r.uniform(.50, 1.0) * (.62 + .38 * t); tr = 255 if r.random() < .10 else int(r.uniform(0, 70))
        for a in range(12):
            for sg, f in ((-1, .80), (1, 1.0)): c = int(255 * min(1, hell * f * (.34 + .66 * v[a] ** .7))); d.polygon([(px[a], py[a]), (px[a] + sg * q[a], py[a]), (px[a + 1] + sg * q[a + 1], py[a + 1]), (px[a + 1], py[a + 1])], fill=(c, 0, tr, 255))
    if k == 3:
        for i in range(9):      # Blüten
            x = r.uniform(.12, .88) * B * S; y = r.uniform(.05, .42) * H * S; R = r.uniform(10, 15) * S; d.line([(x, y), (x + r.normal(0, 30), H * S)], fill=(120, 0, 20, 255), width=3 * S)
            for p in range(6): w = p / 6 * math.tau + i; d.ellipse([x + math.cos(w) * R * .8 - R * .5, y + math.sin(w) * R * .55 - R * .4, x + math.cos(w) * R * .8 + R * .5, y + math.sin(w) * R * .55 + R * .4], fill=(225, 255, 0, 255))
            d.ellipse([x - R * .35, y - R * .28, x + R * .35, y + R * .28], fill=(130, 140, 255, 255))
    a = np.asarray(im, 'f4').reshape(H, S, B, S, 4); al = a[..., 3:]; s = al.sum((1, 3)); f = np.where(s > 0, (a[..., :3] * al).sum((1, 3)) / np.maximum(s, 1), 0); bild[:, k * B:(k + 1) * B] = np.dstack([f, al.mean((1, 3))])
# Farbe in die Lücken ziehen, damit ferne Stufen nicht dunkel werden
A = bild[..., 3:]; F = bild[..., :3]; 
for s in (2, 6, 20):
    w = uniform_filter(A, (s * 2 + 1, s * 2 + 1, 1)); g = uniform_filter(F * A / 255, (s * 2 + 1, s * 2 + 1, 1)) * 255 / np.maximum(w, 1); F = np.where((A < 8) & (w > 4) & (F.sum(-1, keepdims=True) < 1), g, F)
Image.fromarray(np.dstack([F, A[..., 0]]).clip(0, 255).astype('u1')).resize((1024, 192), Image.LANCZOS).save('assets/boden/halmbild.webp', lossless=True, exact=True); print('gras')
