# Rechnet js/vfxtex.js: Bogen A = volumetrische Explosion (64 Bilder), Bogen B = Flammenschleife und Partikel (Kenney, CC0)
# python3 tools/vfx.py ORDNER_KENNEY_PARTICLE_PACK        Kanäle: R Hitze, G beleuchteter Rauch, B frei, A Deckung
import base64, io, math, os, sys
for k in ('OPENBLAS_NUM_THREADS', 'OMP_NUM_THREADS'): os.environ.setdefault(k, '1')
import numpy as np
from multiprocessing import get_context
from PIL import Image, ImageDraw
SRC = sys.argv[1] if len(sys.argv) > 1 else ''; HERE = os.path.dirname(os.path.abspath(__file__)); N = 160; PAD = 1.12
def tile(n, seed): return np.random.default_rng(seed).random((n, n, n), np.float32)
G1 = tile(32, 7)
def noise(p):   # trilinear, kachelbar mit 32
    i = np.floor(p).astype(np.int32); f = (p - i).astype(np.float32); f = f * f * (3 - 2 * f); a = [i[..., k] & 31 for k in range(3)]; b = [(x + 1) & 31 for x in a]; x, y, z = f[..., 0], f[..., 1], f[..., 2]
    g = lambda u, v, w: G1[(b if u else a)[0], (b if v else a)[1], (b if w else a)[2]]
    q = lambda v, w: g(0, v, w) * (1 - x) + g(1, v, w) * x
    r = lambda w: q(0, w) * (1 - y) + q(1, w) * y
    return r(0) * (1 - z) + r(1) * z
def fbm(p, o=4):
    s = 0; a = 0.5; t = 0
    for _ in range(o): s = s + a * noise(p); t += a; p = p * 2.03 + 11.7; a *= 0.5
    return s / t
sst = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def puffs():
    r = np.random.default_rng(5); out = []
    for i in range(24):
        a = r.random() * 2 * math.pi; e = math.asin(r.uniform(-0.35, 1)); d = np.array([math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)]); out.append((d, r.uniform(0.18, 0.62) if i > 3 else 0.08, r.uniform(0.24, 0.40) if i > 3 else 0.5, r.random()))
    return out
PF = puffs()
def frame(i):
    f = (i / 63) ** 1.25; ax = (np.arange(N) + 0.5) / N * 2 - 1; X, Y = np.meshgrid(ax * PAD, -ax * PAD); C = np.zeros((N, N, 3), np.float32); tr = np.ones((N, N), np.float32); H = np.zeros((N, N), np.float32); L = np.zeros((N, N), np.float32); K = 40
    ex = 1 - math.exp(-7 * f); light = np.array([-0.45, 0.8, 0.42]); light /= np.linalg.norm(light)
    ps = [(d * dist * ex * 1.02 + np.array([0, 0.24 * f - 0.12, 0]), rad * (0.35 + 0.65 * (1 - math.exp(-9 * f))) * (1 + 0.32 * f), q) for d, dist, rad, q in PF]
    for s in range(K):
        z = 1.0 - (s + 0.5) / K * 2; act = tr > 0.02
        if not act.any(): break
        x, y = X[act], Y[act]; P = np.stack([x, y, np.full_like(x, z)], -1).astype(np.float32); best = np.full(len(x), -9., np.float32); nx = np.zeros((len(x), 3), np.float32); hot = np.zeros(len(x), np.float32)
        for c, r, q in ps:
            v = P - c.astype(np.float32); d = 1 - np.sqrt((v * v).sum(-1)) / r; m = d > best; best[m] = d[m]; nx[m] = v[m] / r; hot[m] = q
        w = best > -0.35
        if not w.any(): continue
        n = np.zeros(len(x), np.float32); n[w] = fbm(P[w] * 4.4 + np.array([0, -f * 2.4, f * 1.2], np.float32) + 9, 4)
        dn = best + (n - 0.5) * (1.0 + 0.7 * f) - 0.02 - 1.05 * sst(0.42, 1.0, f) * (0.55 + 0.8 * n); a = sst(0.0, 0.16, dn) * w
        if not a.any(): continue
        al = 1 - np.exp(-a * 7.5 * 2 / K * 3.2); t = tr[act]; depth = np.clip(dn, 0, 1)
        heat = np.clip(1.25 - 2.9 * f + (n - 0.5) * 2.3 * sst(0, 0.25, f) + depth * 1.3 + (hot - 0.5) * 0.5 * (f > 0.05), 0, 1) * (1 - sst(0.45, 0.75, f)); ln = np.sqrt((nx * nx).sum(-1)) + 1e-4; lit = 0.30 + 0.70 * np.clip((nx @ light.astype(np.float32)) / ln * 0.6 + 0.4, 0, 1) * (0.55 + 0.9 * n)
        H[act] += t * al * heat; L[act] += t * al * lit; tr[act] = t * (1 - al)
    A = 1 - tr; k = np.maximum(A, 1e-3); edge = sst(1.0, 0.86, np.hypot(X, Y) / PAD); return np.stack([H / k, L / k, np.zeros_like(A), A * edge], -1)
def flame(i, n=128, T=16):
    ax = (np.arange(n) + 0.5) / n; X, Y = np.meshgrid(ax * 2 - 1, 1 - ax); t = i / T
    P = np.stack([X * 2.6 + 5, Y * 3.0 - t * 4 , np.full_like(X, 3.3)], -1); 
    def loop(P, sc): a = noise(P * sc); return a
    # Kachel 32: Verschiebung um 4 je Umlauf wird durch Überblenden zweier Phasen geschlossen
    def nn(sh): Q = P.copy(); Q[..., 1] -= sh; return fbm(Q, 4)
    a = nn(0) * (1 - t) + nn(-4) * t; sway = (a - 0.5) * 0.9 * Y; r = np.abs(X + sway) / (0.62 * np.sqrt(np.clip(1.02 - Y, 0, 1)) * (0.45 + 0.75 * sst(0, 0.25, Y)) + 1e-3); d = 1 - r - (a - 0.38) * 1.7 * (0.35 + Y); al = sst(0.0, 0.14, d) * sst(0, 0.1, Y) * sst(1, 0.86, Y); heat = np.clip(0.42 + d * 1.0 - Y * 0.35, 0, 1); return np.stack([heat, np.full_like(al, 0.6), np.zeros_like(al), al], -1)
NAMES = ['smoke_01', 'smoke_02', 'smoke_03', 'smoke_04', 'smoke_05', 'smoke_07', 'smoke_08', 'smoke_10', 'spark_04', 'spark_05', 'spark_06', 'spark_01', 'flare_01', 'light_01', 'circle_05', 'star_04', 'star_06', 'star_08', 'star_09', 'twirl_01', 'twirl_02', 'magic_02', 'magic_03', 'magic_05', 'scorch_01', 'scorch_02', 'scorch_03', 'dirt_01', 'dirt_02', 'dirt_03', 'slash_02', 'slash_03', 'muzzle_01', 'muzzle_02', 'muzzle_03', 'muzzle_04', 'trace_01', 'trace_04', 'symbol_01', 'symbol_02', 'light_03', 'circle_02', '*ghost', '*shard', '*bone', '*feather', '*drop', '*dot']
def own(k):
    M = 512; im = Image.new('RGBA', (M, M), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    if k == '*ghost':
        d.ellipse((130, 60, 382, 312), fill=(0, 215, 0, 235)); d.polygon([(130, 186), (382, 186), (372, 330), (330, 400), (300, 360), (262, 460), (222, 370), (180, 410), (140, 330)], fill=(0, 215, 0, 235))
        for x in (205, 307): d.ellipse((x - 26, 160, x + 26, 226), fill=(0, 20, 0, 255))
        d.ellipse((232, 250, 280, 306), fill=(0, 20, 0, 255))
    if k == '*shard': d.polygon([(256, 40), (380, 300), (270, 470), (140, 330)], fill=(0, 170, 0, 255)); d.polygon([(256, 40), (380, 300), (250, 300)], fill=(0, 255, 0, 255))
    if k == '*bone':
        d.line((150, 362, 362, 150), fill=(0, 220, 0, 255), width=66)
        for x, y in ((128, 340), (172, 384), (340, 128), (384, 172)): d.ellipse((x - 50, y - 50, x + 50, y + 50), fill=(0, 235, 0, 255))
    if k == '*feather': d.polygon([(100, 420), (170, 220), (330, 90), (420, 80), (400, 190), (290, 330), (140, 400)], fill=(0, 230, 0, 255)); d.line((90, 430, 400, 100), fill=(0, 130, 0, 255), width=10)
    if k == '*drop': d.ellipse((136, 190, 376, 430), fill=(0, 200, 0, 255)); d.polygon([(256, 50), (366, 262), (146, 262)], fill=(0, 200, 0, 255)); d.ellipse((186, 260, 246, 340), fill=(0, 255, 0, 255))
    a = np.asarray(im.resize((128, 128), Image.LANCZOS), np.float32) / 255
    if k == '*dot': y, x = np.mgrid[0:128, 0:128]; r = np.hypot(x - 63.5, y - 63.5) / 63.5; v = np.clip(1 - r, 0, 1) ** 2.2; a = np.stack([v, np.ones_like(v), v * 0, v], -1)
    else: a = np.stack([a[..., 1], a[..., 1], a[..., 0], a[..., 3]], -1)
    return a
def sprite(k):
    if k[0] == '*': return own(k)
    im = Image.open(os.path.join(SRC, 'addons', 'kenney_particle_pack', k + '.png')).convert('RGBA'); a = np.asarray(im.resize((128, 128), Image.LANCZOS), np.float32) / 255; v = a[..., :3].max(-1); al = a[..., 3] if a[..., 3].min() < 0.9 else v; e = np.minimum(np.minimum(*np.mgrid[0:128, 0:128]), 127 - np.maximum(*np.mgrid[0:128, 0:128])); al = al * np.clip(e / 4, 0, 1); return np.stack([v * al, v, v * 0, al], -1)
def sheet(c, n): o = np.zeros((8 * n, 8 * n, 4), np.float32); [o.__setitem__((slice(i // 8 * n, i // 8 * n + n), slice(i % 8 * n, i % 8 * n + n)), x) for i, x in enumerate(c)]; return Image.fromarray((np.clip(o, 0, 1) * 255).astype('u1'), 'RGBA')
def b64(im, q): b = io.BytesIO(); im.save(b, 'WEBP', quality=q, alpha_quality=92, method=6); print(im.size, len(b.getvalue()) // 1024, 'KB'); return base64.b64encode(b.getvalue()).decode()
if __name__ == '__main__':
    with get_context('fork').Pool(4) as P: A = P.map(frame, range(64), 4); F = P.map(flame, range(16))
    a = sheet(A, N); b = sheet(F + [sprite(k) for k in NAMES], 128)
    if os.environ.get('SCHAU'): [Image.alpha_composite(Image.new('RGBA', i.size, (60, 90, 60, 255)), i).save(os.environ['SCHAU'] + n) for i, n in ((a, 'A.png'), (b, 'B.png'))]
    open(os.path.join(HERE, '..', 'js', 'vfxtex.js'), 'w').write('// Erzeugt von tools/vfx.py. Quellen: CREDITS.md\nKF.VFX={A:"' + b64(a, 86) + '",B:"' + b64(b, 90) + '"};\n')
