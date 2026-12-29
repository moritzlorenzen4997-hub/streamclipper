"""Baut die kahlen Bäume: Wurzelanlauf, knorrige Äste, feines Reisig. python3 totholz.py <assets/baeume> [name ...]
Stamm und Äste sind Röhren, Reisig sind schmale Dreiecke. COLOR_0 = Umgebungsschatten und Moosanflug."""
import sys, json, math, zlib, numpy as np
from PIL import Image
v = lambda *a: np.array(a, float)
def ein(a): return a / max(1e-9, np.linalg.norm(a))
# Höhe, Stammradius, Kronenansatz, Gabelungen, Neigung der Äste (1 = steil), Krümmung, Kegelform, Zahl der Hauptäste, Farbe
ART = dict(
    toteiche_0=(11.5, .62, .24, .62, .30, 0, 5, (.92, .84, .74)), toteiche_1=(10.5, .52, .22, .50, .34, 0, 5, (.80, .74, .68)), toteiche_2=(13.0, .60, .32, .72, .28, 0, 6, (.95, .86, .75)),
    totulme_0=(15.5, .50, .36, .95, .20, 0, 6, (.86, .85, .84)), tot2_0=(13.0, .42, .38, .90, .22, 0, 5, (.76, .73, .70)), tot3_0=(14.5, .44, .42, .95, .20, 0, 5, (.90, .82, .72)),
    tot_0=(6.6, .30, .45, .30, .26, 1, 6, (.92, .92, .90)), tot_1=(11.6, .40, .35, .42, .22, 1, 11, (.82, .83, .82)), totkiefer_0=(16.4, .40, .30, .10, .10, 2, 20, (.72, .62, .54)))
class Baum:
    def __init__(s, n):
        s.g = np.random.default_rng(zlib.crc32(n.encode())); s.P = []; s.N = []; s.U = []; s.C = []; s.F = []; s.k = 0; s.h, s.r0, s.ansatz, s.steil, s.krumm, s.form, s.aeste, s.farbe = ART[n]
    def rein(s, P, N, U, C, F): s.P.append(P); s.N.append(N); s.U.append(U); s.C.append(C); s.F.append(np.asarray(F) + s.k); s.k += len(P)
    def ton(s, p):
        h = p[:, 1] / s.h; d = .52 + .48 * np.clip(h * 2.4 + .12, 0, 1); m = np.exp(-np.clip(p[:, 1], 0, 99) / 1.1) * .45; c = np.array(s.farbe) * d[:, None]; return c * (1 - m[:, None]) + np.array([.62, .72, .42]) * d[:, None] * m[:, None]
    def rohr(s, pts, rad, n, wurzel=False):
        pts = np.array(pts); m = len(pts); w = np.arange(n + 1) / n * math.tau; up = v(0, 0, 1) if abs(ein(pts[-1] - pts[0])[2]) < .8 else v(1, 0, 0); P = []; N = []; U = []; l = 0; wd = max(1, round(rad[0] * 2.4)); ph = s.g.uniform(0, 6)
        for i in range(m):
            d = ein(pts[min(m - 1, i + 1)] - pts[max(0, i - 1)]); x = ein(np.cross(up, d)); up = np.cross(d, x); l += np.linalg.norm(pts[i] - pts[i - 1]) if i else 0; r = np.full(n + 1, rad[i])
            if wurzel: k = math.exp(-max(0, pts[i][1] + .1) / .55); r = r * (1 + k * (.55 + .50 * np.maximum(0, np.sin(w * 5 + ph)))) * (1 + .07 * np.sin(w * 3 + ph + i * .8))
            q = x * np.cos(w)[:, None] + up * np.sin(w)[:, None]; P.append(pts[i] + q * r[:, None]); N.append(q); U.append(np.c_[w / math.tau * wd, np.full(n + 1, l * .42)])
        i = (np.arange(m - 1)[:, None] * (n + 1) + np.arange(n)[None]).ravel(); F = np.concatenate([np.c_[i, i + n + 2, i + 1], np.c_[i, i + n + 1, i + n + 2]]); P = np.concatenate(P); s.rein(P, np.concatenate(N), np.concatenate(U), s.ton(P), F)
    def reis(s, a, d, l, r):
        """Zweig aus zwei Dreiecken mit Knick"""
        q = ein(np.cross(d, s.g.normal(size=3))); m = a + d * l * .5 + s.g.normal(size=3) * l * .07; e = a + ein(d + s.g.normal(size=3) * .35 + v(0, .12, 0)) * l; P = np.array([a - q * r, a + q * r, m - q * r * .6, m + q * r * .6, e]); s.rein(P, np.tile(ein(np.cross(q, d) + v(0, .5, 0)), (5, 1)), np.array([[0, 0], [.1, 0], [0, .3], [.1, .3], [.05, .6]]), s.ton(P) * .82, [[0, 1, 3], [0, 3, 2], [2, 3, 4]])
    def ast(s, a, d, l, r, stufe):
        g = s.g; n = (5, 4, 3, 3)[min(3, stufe)]; m = (6, 4, 3, 2)[min(3, stufe)]; pts = [a]; rad = [r]; p = a; ab = []; dreh = g.normal(size=3) * s.krumm
        for i in range(m):
            d = ein(d + dreh * .55 + g.normal(size=3) * s.krumm * 1.05 + v(0, (.10 if s.form < 2 else -.05), 0)); dreh = dreh * .4 - g.normal(size=3) * s.krumm * .5; p = p + d * l / m; t = (i + 1) / m; pts.append(p); rad.append(max(.011, r * (1 - t) ** .75 + r * .10 * (1 - t))); ab.append((p, d, t))
        s.rohr(pts, rad, n)
        for j, (p, d, t) in enumerate(ab):
            if stufe < 2 and l > .9 and (t > .3 if stufe == 0 else j in (1, 2)):
                for z in range(1):
                    q = ein(np.cross(d, g.normal(size=3))); f = g.uniform(.6, 1.0); s.ast(p, ein(d * f + q * g.uniform(.55, .95) + v(0, .16, 0)), l * g.uniform(.38, .60) * (1.18 - t * .5), max(.012, r * (1.05 - t) * .62), stufe + 1)
            if stufe >= 1 and (t > .3): [s.reis(p, ein(d + g.normal(size=3) * .75), min(1.0, l * g.uniform(.32, .55)), .021) for _ in range(2 if t > .9 else 1)]
    def bau(s):
        g = s.g; h = s.h * (1.0 if s.form else .74); m = 11; p = v(0, -.75, 0); d = v(0, 1, 0); pts = [p]; rad = [s.r0]; bieg = g.normal(size=3) * v(.10, 0, .10) * (1 if s.form < 2 else .25); st = []
        hoehen = [0., .35, .9] + list(np.linspace(1.8, h, m - 2))
        for i, y in enumerate(hoehen): d = ein(v(0, 1, 0) + bieg * math.sin(i * .7) + g.normal(size=3) * s.krumm * .22 * (i > 2)); p = p + d * ((y - p[1]) / d[1]); t = max(0, y / h); pts.append(p.copy()); rad.append(max(.03, s.r0 * (1 - t * (.80 if s.form == 0 else .90)))); st.append((p.copy(), d, t, rad[-1]))
        s.rohr(pts, rad, 9, True)
        w = g.uniform(0, 6.3)
        for i in range(s.aeste):
            t = s.ansatz + (1 - s.ansatz) * ((i + .5) / s.aeste) ** (.85 if s.form < 2 else .7); y = t * h; k = int(np.searchsorted([q[0][1] for q in st], y)); a_, b_ = st[max(0, k - 1)], st[min(len(st) - 1, k)]; f = np.clip((y - a_[0][1]) / max(.01, b_[0][1] - a_[0][1]), 0, 1); p = a_[0] * (1 - f) + b_[0] * f; r = a_[3] * (1 - f) + b_[3] * f; w += 2.4 + g.uniform(-.4, .4); q = v(math.cos(w), 0, math.sin(w))
            if s.form == 2: s.ast(p, ein(q + v(0, g.uniform(-.25, .12), 0)), s.h * .22 * (1.12 - t) ** .8 * g.uniform(.55, 1.2), r * .30, 1)
            else: s.ast(p, ein(q + v(0, s.steil * g.uniform(.6, 1.5) + t * .4, 0)), s.h * (.60 if s.form == 0 else .26) * (1.22 - t * .55) * g.uniform(.75, 1.1), r * (.60 if s.form == 0 else .40), 0 if s.form == 0 else 1)
        if s.form == 0: s.ast(st[-1][0], ein(st[-1][1] + g.normal(size=3) * .2), s.h * .26, st[-1][3], 1); s.ast(st[-1][0], ein(st[-1][1] + g.normal(size=3) * .7), s.h * .24, st[-1][3] * .8, 1)
        else:       # abgebrochene Spitze: ein paar Splitter
            for _ in range(5): s.reis(st[-1][0], ein(v(0, 1, 0) + g.normal(size=3) * .25), .5, .035)
    def fertig(s, o, n):
        P, N, U, C = (np.concatenate(x).astype('f4') for x in (s.P, s.N, s.U, s.C)); F = np.concatenate(s.F).astype('u2' if s.k < 65536 else 'u4'); C = np.c_[np.clip(C, 0, 1), np.ones(len(C))].astype('f4'); bu = b''; bv = []; ac = []
        for a, ziel, typ in ((P, 34962, 'VEC3'), (N, 34962, 'VEC3'), (U, 34962, 'VEC2'), (C, 34962, 'VEC4'), (F.ravel(), 34963, 'SCALAR')):
            bv.append(dict(buffer=0, byteOffset=len(bu), byteLength=a.nbytes, target=ziel)); d = dict(bufferView=len(bv) - 1, componentType={'f': 5126, 'u': 5123 if a.itemsize == 2 else 5125}[a.dtype.kind], count=len(a), type=typ); bu += a.tobytes() + b'\0' * (-a.nbytes % 4)
            if a is P: d['min'] = P.min(0).tolist(); d['max'] = P.max(0).tolist()
            ac.append(d)
        g = dict(asset=dict(version='2.0', generator='schattenklinge totholz.py', extras=dict(stand=zlib.crc32(bu))), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=n)], meshes=[dict(primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, TEXCOORD_0=2, COLOR_0=3), indices=4, material=0)])],
            materials=[dict(name='TOTHOLZ', doubleSided=True, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.95, baseColorTexture=dict(index=0)), normalTexture=dict(index=1))], textures=[dict(source=0, sampler=0), dict(source=1, sampler=0)], images=[dict(uri='tex/totholz.jpg'), dict(uri='tex/totholz_n.png')], samplers=[dict(wrapS=10497, wrapT=10497, magFilter=9729, minFilter=9987)],
            buffers=[dict(uri=n + '.bin', byteLength=len(bu))], bufferViews=bv, accessors=ac); open(f'{o}/{n}.bin', 'wb').write(bu); json.dump(g, open(f'{o}/{n}.gltf', 'w')); print(n, len(F), P.min(0).round(1), P.max(0).round(1))
def bilder(o):
    """Farbe und Normalen aus dem vorhandenen Rindenrelief (rg = Neigung, b = Höhe)"""
    a = np.asarray(Image.open(o + '/../boden/rinde.png').convert('RGB')).astype(float) / 255; h = a[..., 2]; h = (h - h.min()) / (h.max() - h.min()); g = np.random.default_rng(3); r = np.zeros(h.shape)
    for k in (4, 8, 16, 32): q = g.random((k, k)); q = np.tile(q, (3, 3)); r += np.asarray(Image.fromarray((q * 255).astype('u1')).resize((h.shape[1] * 3, h.shape[0] * 3), 3))[h.shape[0]:2 * h.shape[0], h.shape[1]:2 * h.shape[1]] / 255 / k ** .3
    r = (r - r.min()) / (r.max() - r.min()); fa = np.array([.165, .135, .105])[None, None] * (1 - h[..., None]) + np.array([.60, .545, .47])[None, None] * h[..., None]; fl = np.clip(r - .55, 0, 1)[..., None] * 1.6; fa = fa * (.78 + .44 * r[..., None]) * (1 - fl) + np.array([.52, .55, .44]) * (.5 + .6 * h[..., None]) * fl
    Image.fromarray((np.clip(fa, 0, 1) * 255).astype('u1')).save(o + '/tex/totholz.jpg', quality=90); x = (a[..., 0] - .5) * 1.7; y = (a[..., 1] - .5) * 1.7; n = np.stack([x, y, np.sqrt(np.clip(1 - x * x - y * y, .1, 1))], -1); Image.fromarray(((n * .5 + .5) * 255).astype('u1')).save(o + '/tex/totholz_n.png')
if __name__ == '__main__':
    o = sys.argv[1]; bilder(o)
    for n in sys.argv[2:] or ART: b = Baum(n); b.bau(); b.fertig(o, n)
