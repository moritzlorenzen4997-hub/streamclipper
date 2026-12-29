"""Zwei weitere Oberflächen: 10 quader (behauene Mauer) und 11 moder (verwittertes, vermoostes Holz, Faser längs u).
Aufruf wie stoffe.py: python stoffe_d.py <Zwischenordner> quader moder"""
import sys, math, numpy as np
from PIL import Image
import stoffe as st
from stoffe import N, X, Y, aus, rausch, hol, normale, ecken, misch, schreib, holzhoehe, klotz, boden, szene
class Ruhig:
    """Zufall mit kleinerer Schieflage: behauene Steine sitzen gerade"""
    def __init__(s, g): s.g = g; s.random = g.random; s.uniform = g.uniform
    def normal(s, m=0.0, w=1.0, size=None): return s.g.normal(m, w * (.22 if w < .1 else 1), size)
def quader():
    """sechs Lagen gesägter Quader mit schmalen Fugen, Scharten, Wasserläufen und Flechten"""
    g = np.random.default_rng(31); G = 2.4; T = [boden(G, -.004, 32, 16, .005, ((.25, .235, .21), (.36, .34, .30)), 200)]; R = 6; hh = g.uniform(.90, 1.12, R); hh *= G / hh.sum(); y = 0; lage = []
    for r in range(R):
        x = g.random() * .5; b = []
        while sum(b) < G - .45: b.append(g.uniform(.42, .82))
        b = np.array(b) * G / sum(b)
        for w in b:
            P, F, e = klotz(x + w / 2, y + hh[r] / 2, w - .018, hh[r] - .018, .034 + g.random() * .010, .016, Ruhig(g), .0022, 17); q = P - [x + w / 2, y + hh[r] / 2, 0]; t = g.random(); c = misch((.33, .33, .33), (.50, .49, .465), np.array([t]))[0]
            if g.random() < .20: c = c * [1.08, .99, .88]
            for _ in range(int(g.integers(0, 3))):      # abgeschlagene Ecken und Kanten
                m = np.array([g.choice([-1, 1]) * w / 2, g.uniform(-1, 1) * hh[r] / 2]) if g.random() < .5 else np.array([g.uniform(-1, 1) * w / 2, g.choice([-1, 1]) * hh[r] / 2]); d = np.hypot(q[:, 0] - m[0], q[:, 1] - m[1]); P[:, 2] -= np.clip(1 - d / g.uniform(.04, .09), 0, 1) * .022
            T.append((P, F, np.clip(c * (1 + e[:, None] * .05), 0, 1))); lage.append([round(float(z), 3) for z in ((x + .028) / G, 1 - (y + hh[r] - .028) / G, (x + w - .028) / G, 1 - (y + .028) / G)]); x += w
        y += hh[r]
    print('STEINE =', lage)          # Lage der Steine im Bild (u0, v0, u1, v1), für haeuser.py
    fl = rausch(33, 5, 5); fe = rausch(34, 90, 90, .9); lauf = rausch(35, 14, 1.2); mo = np.clip(rausch(36, 4, 4) * .6 - .55, 0, .55); hell = np.clip(rausch(37, 9, 9, 1.0) * .5 + rausch(38, 70, 70, .9) * .45 - .95, 0, .32)
    def nach(c, ao): c = c * (1 + fl * .06 + fe * .07 - np.clip(lauf * .10, 0, .22))[..., None]; c = misch(c, np.array([.20, .22, .11]), mo * np.clip(1.6 - ao, .25, 1)); return misch(c, np.array([.60, .60, .54]), hell)
    szene(T, G, .06, 'quader', .88, nach)
def moder():
    h, g, f, riss = holzhoehe(41, 2.0, 30); fl = rausch(45, 3, 3); mo = np.clip(rausch(46, 5, 4, 1.5) * .75 - .50 + rausch(47, 40, 40, 1.0) * .22, 0, .92) * np.clip(1.2 - riss, 0, 1); fle = np.clip(rausch(48, 12, 12, 1.3) - 1.25 + rausch(49, 60, 60, 1.) * .3, 0, .75); faul = np.clip(rausch(50, 2.5, 6) * .7 - .45, 0, .8)
    c = misch((.155, .135, .115), (.40, .365, .32), .48 + g * .22 + f * .14); c = misch(c, (.11, .085, .065), faul); c = c * (1 - riss * .82)[..., None]; k = rausch(51, 70, 70, .9); c = misch(c, np.array([.15, .19, .065]) * (1 + k * .28)[..., None], mo); c = misch(c, np.array([.47, .49, .40]) * (1 + k * .15)[..., None], fle)
    h2 = h * 1.25 + mo * (1.6 + k * .55) + fle * .5 - faul * .9; schreib('moder', c * ecken(h2, .20)[..., None], normale(h2, 1.0), np.clip(.86 + riss * .1 + mo * .06, 0, 1))
if __name__ == '__main__':
    for n in sys.argv[2:]: globals()[n]()
