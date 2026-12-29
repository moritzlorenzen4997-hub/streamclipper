"""Dachdeckungen für Blumenmeer (ziegel) und Naturgewalten (schiefer); wird von stoffe.py eingebunden"""
import math, numpy as np
from __main__ import N, szene, misch, rausch, klotz
def ziegel():
    """Mönch und Nonne: 8 Bahnen, 5 Reihen auf 1,6 m; oben im Bild = zum First. Bahnmitte bei x = 0, 0.2, ..."""
    g = np.random.default_rng(18); G = 1.6; T = [([[0, 0, -.09], [G, 0, -.09], [G, G, -.09], [0, G, -.09]], [[0, 1, 2, 3]], (.10, .05, .03))]; w = np.linspace(0, math.pi, 9)
    def rinne(cx, y, l, r0, r1, z0, z1, sg, c):
        a = g.normal(0, .02); P = []
        for t in np.linspace(0, 1, 5): r = r0 + (r1 - r0) * t; z = z0 + (z1 - z0) * t; P.append(np.c_[cx + np.cos(w) * r + a * (t - .5) * l, np.full(9, y + t * l), z + sg * np.sin(w) * r * .82])
        n = 9; F = [[j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i] for j in range(4) for i in range(n - 1)]; e = np.repeat(np.array([.80, 1.05, 1., .96, .9]), n)
        k = 5 * n; q = P[0].copy(); q[:, 0] = cx + (q[:, 0] - cx) * .80; q[:, 2] -= sg * .013; P.append(q); F += [[k + i, k + i + 1, i + 1, i] for i in range(n - 1)]; T.append((np.concatenate(P), np.array(F), np.clip(c * np.r_[e, np.full(n, .5)][:, None], 0, 1)))
    def farbe():
        c = misch((.50, .205, .115), (.70, .36, .20), np.array([g.random()]))[0]; u = g.random()
        return c * [.80, .74, .72] if u < .14 else np.array([.70, .44, .27]) if u < .23 else c
    for r in range(5):
        for i in range(8): x = i * .2; y = r * .32; rinne(x + .1, y + g.normal(0, .006) - .02, .42, .074, .064, .012, -.030, -1, farbe() * .82); rinne(x, y + g.normal(0, .009), .42, .078, .062, .026, -.012, 1, farbe())
    fl = rausch(64, 5, 5); fe = rausch(65, 70, 70, 1.0); mo = np.clip(rausch(66, 4, 4) * .5 - .42, 0, .5); he = np.clip(rausch(67, 9, 9) * .5 - .62, 0, .6)
    szene(T, G, .07, 'ziegel', .86, lambda c, ao: misch(misch(c * (1 + fl * .07 + fe * .07)[..., None], np.array([.24, .23, .10]), mo * np.clip(1.5 - ao, .3, 1)), np.array([.72, .66, .50]), he))
def schiefer():
    """schwere Steinplatten: 6 Reihen auf 1,8 m, ungleich breit, Kanten gebrochen"""
    g = np.random.default_rng(19); G = 1.8; T = [([[0, 0, -.09], [G, 0, -.09], [G, G, -.09], [0, G, -.09]], [[0, 1, 2, 3]], (.03, .03, .03))]
    for r in range(6):
        b = []
        while sum(b) < G - .25: b.append(g.uniform(.17, .46))
        b = np.array(b) * G / sum(b); x = g.random() * .3
        for w in b:
            l = .40 + g.uniform(-.015, .03); y = r * .3 - .015 + g.normal(0, .010); P, F, e = klotz(0, 0, w - .010, l, .016 + g.random() * .012, .012, g, .0045, 11); P[:, 0] += np.sign(P[:, 0]) * -np.clip((-P[:, 1] - l * .36) / .06, 0, 1) * g.uniform(0, .025); P[:, 2] += -P[:, 1] * .10 + g.normal(0, .004); P = P + [x + w / 2, y + l / 2, 0]
            t = g.random(); c = misch((.165, .175, .19), (.36, .37, .37), np.array([t]))[0]; u = g.random(); c = c * [1.12, 1.0, .88] if u < .14 else c * [.92, 1.02, .98] if u < .3 else c; T.append((P, F, np.clip(c * (1 + e[:, None] * .08), 0, 1))); x += w
    fl = rausch(74, 4, 7); fe = rausch(75, 80, 30, 1.0); ro = np.clip(rausch(76, 4, 4) * .5 - .55, 0, .5); he = np.clip(rausch(77, 12, 12) * .5 - .70, 0, .5)
    szene(T, G, .06, 'schiefer', .74, lambda c, ao: misch(misch(c * (1 + fl * .09 + fe * .08)[..., None], np.array([.34, .20, .11]), ro), np.array([.46, .47, .40]), he))
