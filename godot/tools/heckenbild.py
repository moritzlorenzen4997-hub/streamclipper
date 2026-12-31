"""Laubwand für die Irrgärten: tausende gemalte Blätter übereinander, kachelbar. Farbe + Höhe im Alphakanal, dazu Normalen."""
import numpy as np, sys, math
from scipy import ndimage as nd
from PIL import Image
N = 1024; r = np.random.default_rng(5); C = np.zeros((N, N, 3)); H = np.zeros((N, N)); C[:] = (.045, .065, .025)
n = 5200
for i in range(n):
    t = i / n; l = r.uniform(26, 46); b = l * r.uniform(.40, .56); w = r.uniform(0, math.tau); x, y = r.uniform(0, N, 2); k = int(l) + 2; gy, gx = np.mgrid[-k:k + 1, -k:k + 1]; u = (gx * math.cos(w) + gy * math.sin(w)) / l; v = (-gx * math.sin(w) + gy * math.cos(w)) / b
    f = np.sqrt(np.clip(1 - u * u, 0, 1)) * (1 - .35 * u); m = (np.abs(v) < f * .92) & (np.abs(u) < 1); q = np.abs(v) / np.maximum(f, .05)
    ripp = .5 + .5 * np.cos((u * 1.6 + q * .9) * 13); ton = np.array([.20 + r.uniform(-.05, .08), .33 + r.uniform(-.06, .08), .085]) * (.42 + .75 * t) * r.uniform(.8, 1.2); c = ton[None, None] * (1 - .28 * np.exp(-(q * 9) ** 2) - .10 * ripp + .16 * (v > 0))[..., None]
    h = t * .7 + .22 * (1 - q * q) + .05 * (1 - np.abs(u)) - .04 * ripp; iy, ix = (gy + int(y)) % N, (gx + int(x)) % N; C[iy[m], ix[m]] = c[m]; H[iy[m], ix[m]] = h[m]
A = np.clip((H - nd.gaussian_filter(H, 14, mode='wrap')) * 2.2 + .75, .25, 1); C *= A[..., None]; Hg = nd.gaussian_filter(H, 1.0, mode='wrap'); gx, gy = np.roll(Hg, -1, 1) - np.roll(Hg, 1, 1), np.roll(Hg, -1, 0) - np.roll(Hg, 1, 0); nx, ny = -gx * 5, -gy * 5; l = np.sqrt(nx * nx + ny * ny + 1)
Image.fromarray(np.dstack([np.clip(C, 0, 1) ** (1 / 2.2) * 255, np.clip(H, 0, 1) * 255]).astype('u1')).resize((512, 512), Image.LANCZOS).save(sys.argv[1] + '/hecke.webp', quality=88); Image.fromarray(np.dstack([nx / l * 127 + 128, ny / l * 127 + 128, 1 / l * 127 + 128]).astype('u1')).resize((512, 512), Image.LANCZOS).save(sys.argv[1] + '/hecke_n.webp', quality=88)
