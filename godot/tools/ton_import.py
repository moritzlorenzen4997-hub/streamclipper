"""json aus ton_export.js -> ogg; dazu eigene Klänge. Aufruf: ton_import.py <json> <ziel>"""
import sys, json, base64, glob, os
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True); R = np.random.default_rng(3); SR = 24000
def w(n, x, sr=SR, pk=.8): x = np.asarray(x, 'f4'); x = x / max(1e-4, np.abs(x).max()) * pk; sf.write(f'{out}/{n}.ogg', x, sr, format='OGG', subtype='VORBIS')
for f in glob.glob(src + '/*.json'):
    n = os.path.basename(f)[:-5]; d = json.load(open(f)); x = np.stack([np.frombuffer(base64.b64decode(c), '<f4') for c in d['s']], 1)
    if n.startswith('musik') or n == 'kampf':  # Nachhall in den Anfang falten, damit die Schleife nahtlos läuft
        t = (3 if n != 'kampf' else 2) * d['sr']; b = x[:-t].copy(); b[:t] += x[-t:]; x = b
    w(n, x[:, 0] if x.shape[1] == 1 else x, d['sr'], .55 if n.startswith('musik') else .8)
def bp(x, a, b, sr=SR): return sosfilt(butter(2, [a, b], 'band', fs=sr, output='sos'), x)
def loop(x, k): y = x[:-k].copy(); f = np.linspace(0, 1, k); y[:k] = y[:k] * f + x[-k:] * (1 - f); return y
t = np.arange(SR * 9) / SR; n = R.normal(size=len(t)); w('wind', loop(bp(n, 120, 520) * (.55 + .3 * np.sin(t * .7) + .15 * np.sin(t * 1.9)), SR), pk=.5); w('regen', loop(bp(R.normal(size=len(t)), 1500, 9000), SR), pk=.35); kn = (R.random(len(t)) > .9994) * R.random(len(t)); w('feuer', loop(bp(n, 80, 500) * .25 + bp(kn, 800, 6000) * 3, SR), pk=.5)
v = np.zeros(len(t))
for _ in range(26):
    a = int(R.random() * SR * 8); f = 2400 + R.random() * 2400; d = .06 + R.random() * .12
    for k in range(R.integers(2, 6)): s = a + int(k * d * 1.6 * SR); m = int(d * SR); q = np.arange(m) / SR; e = np.sin(np.pi * q / d) ** 2; seg = np.sin(6.283 * (f * q + 900 * np.sin(q * 60) * .01)) * e; v[s:s + m] += seg[:max(0, len(v) - s)] * .5
w('voegel', loop(v, SR), pk=.25); g = np.zeros(len(t))
for f in (4200, 4470, 4710): g += np.sin(6.283 * f * t) * (np.sin(t * 6.283 * 22 + f) > 0) * (np.sin(t * 1.3 + f) > .1)
w('grillen', loop(g, SR), pk=.12)
t = np.arange(int(SR * 1.7)) / SR; f = 520 + 900 * np.exp(-t * 2) + 60 * np.sin(t * 90); ph = 6.283 * np.cumsum(f) / SR; s = sum(np.sign(np.sin(ph * k)) * a for k, a in ((1, .5), (1.06, .4), (1.41, .35), (.5, .5))); s = bp(s + R.normal(size=len(t)) * .8, 300, 5200); w('schrei', np.tanh(s * 2.2) * np.minimum(1, t * 60) * np.exp(-t * 1.6), pk=.95)
t = np.arange(int(SR * .9)) / SR; w('amboss', sum(np.sin(6.283 * f * t) * np.exp(-t * d) * a for f, d, a in ((1180, 6, 1), (2840, 8, .7), (4410, 11, .5), (5930, 14, .3))) + R.normal(size=len(t)) * np.exp(-t * 90)); w('klirr', sum(np.sin(6.283 * f * t) * np.exp(-t * d) * a for f, d, a in ((2300, 14, 1), (3710, 18, .8), (5210, 22, .6))) + R.normal(size=len(t)) * np.exp(-t * 60))
t = np.arange(int(SR * 1.3)) / SR; w('tuer', bp(np.sin(6.283 * np.cumsum(90 + 40 * np.sin(t * 13)) / SR) ** 9 + R.normal(size=len(t)) * .1, 150, 1800) * np.sin(np.pi * t / 1.3)); w('fluester', bp(R.normal(size=len(t)), 1500, 5200) * (np.sin(t * 34) > -.2) * np.sin(np.pi * t / 1.3) ** 2, pk=.4)
t = np.arange(SR * 12) / SR; w('hoehle', loop(bp(R.normal(size=len(t)), 40, 160) * 2 + .15 * np.sin(6.283 * 55 * t) + sum(np.where(t > q, np.sin(6.283 * (900 + q * 90) * (t - q)) * np.exp(-(t - q) * 16), 0) * .5 for q in (1.2, 3.9, 6.1, 9.4)), SR), pk=.4)
