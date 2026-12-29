# Kachelbare Rindenstruktur (R,G = Neigung, B = Höhe) aus gestrecktem, verzerrtem Rauschen
import numpy as np, sys
from PIL import Image
N = 512; r = np.random.default_rng(5)
def rausch(fx, fy):
    g = r.random((fy, fx)); x = np.arange(N) * fx / N; y = np.arange(N) * fy / N
    xi, yi = x.astype(int), y.astype(int); u = x - xi; v = y - yi; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
    a = lambda j, i: g[np.ix_((yi + j) % fy, (xi + i) % fx)]
    return (a(0, 0) * (1 - u) + a(0, 1) * u) * (1 - v)[:, None] + (a(1, 0) * (1 - u) + a(1, 1) * u) * v[:, None]
def zieh(b, dx): j, i = np.mgrid[0:N, 0:N]; return b[j, (i + dx.astype(int)) % N]
w = (rausch(6, 8) - .5) * 46 + (rausch(14, 22) - .5) * 18
rip = np.zeros((N, N))
for fx, fy, k in [(18, 4, 1.), (34, 9, .55)]: rip += k * (1 - np.abs(zieh(rausch(fx, fy), w) * 2 - 1))
rip = np.clip((rip / 1.55 - .35) / .6, 0, 1)
quer = np.clip(1 - np.abs(rausch(10, 26) * 2 - 1) * 5, 0, 1)
h = 1 - rip ** 2.2 * .85 - quer * .22 * (1 - rip) + (rausch(90, 40) - .5) * .16 + (rausch(170, 120) - .5) * .10
h = (h - h.min()) / (h.max() - h.min())
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 5; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 5
Image.fromarray((np.clip(np.dstack([.5 - gx * .5, .5 - gy * .5, h]), 0, 1) * 255).astype('uint8')).save(sys.argv[1])
