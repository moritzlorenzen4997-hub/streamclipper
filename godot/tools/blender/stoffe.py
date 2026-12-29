"""Oberflächen der Gebäude, in Blender aus echter Geometrie geformt und nahtlos abgelichtet.
Aufruf: python stoffe.py <Zwischenordner> <schicht> [schicht ...]   (braucht bpy 4.5)
        python stoffe.py <Zwischenordner> packen <assets/bau>
Schichten: 0 balken 1 putz 2 reet 3 stein 4 bretter 5 schindel 6 glas 7 leinen 8 ziegel 9 schiefer (stoffe_b.py) 10 quader 11 moder (stoffe_d.py)
Ergebnis: farbe.webp (Bild) und relief.webp (Normale xy, Rauheit z), je 4 x 3 Kacheln"""
import sys, os, math, numpy as np
from PIL import Image
aus = sys.argv[1]; N = 1024; ALLE = 'balken putz reet stein bretter schindel glas leinen ziegel schiefer quader moder'.split()
def rausch(seed, fx, fy, steil=1.6, n=N):
    """nahtloses Rauschen; fx, fy: Zahl der Wellen je Kachel, ungleich = gestreckt"""
    g = np.random.default_rng(seed); k = np.fft.fftfreq(n) * n; X, Y = np.meshgrid(k / fx, k / fy); r = np.hypot(X, Y); f = np.fft.ifft2(np.fft.fft2(g.normal(size=(n, n))) / (1 + r ** 2) ** steil * (r > 1e-6)).real; return (f - f.mean()) / f.std()
def hol(a, x, y):
    n = a.shape[0]; x = x % n; y = y % n; i = x.astype(int); j = y.astype(int); u = x - i; v = y - j; i1 = (i + 1) % n; j1 = (j + 1) % n; i %= n; j %= n
    if a.ndim == 3: u = u[..., None]; v = v[..., None]
    return (a[j, i] * (1 - u) + a[j, i1] * u) * (1 - v) + (a[j1, i] * (1 - u) + a[j1, i1] * u) * v
def normale(h, st): dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * st; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * st; n = np.dstack([-dx, dy, np.ones_like(h)]); return n / np.linalg.norm(n, axis=2, keepdims=True)
def weich(h, r): k = np.fft.fftfreq(h.shape[0]); X, Y = np.meshgrid(k, k); return np.fft.ifft2(np.fft.fft2(h) * np.exp(-2 * (math.pi * r) ** 2 * (X ** 2 + Y ** 2))).real
def ecken(h, st=1.0): return np.clip(1 + (h - weich(h, 10)) * st, .35, 1.15) * np.clip(1 + (h - weich(h, 3)) * st, .5, 1.1)
def misch(a, b, t): t = np.clip(t, 0, 1)[..., None]; return np.array(a) * (1 - t) + np.array(b) * t
def schreib(n, farbe, nor, rau):
    Image.fromarray((np.clip(farbe, 0, 1) * 255).astype('u1')).save(f'{aus}/{n}_f.png'); Image.fromarray((np.clip(np.dstack([nor[..., 0] * .5 + .5, nor[..., 1] * .5 + .5, rau]), 0, 1) * 255).astype('u1')).save(f'{aus}/{n}_r.png'); print('fertig', n)
Y, X = np.mgrid[0:N, 0:N].astype(float)
def holzhoehe(seed, lang=2.2, quer=26):
    """Faser längs der x-Achse, mit Verwerfungen und Rissen"""
    w = rausch(seed, 1.2, 3) * 8 + rausch(seed + 1, 4, 9) * 2.2; g = hol(rausch(seed + 2, lang, quer, 1.1), X, Y + w); f = hol(rausch(seed + 3, 5, 150, 1.0), X, Y + w); r = hol(rausch(seed + 4, 1.6, 34, 1.3), X, Y + w * .8)
    riss = np.clip((np.abs(r) * -1 + .10) / .10, 0, 1) * np.clip(rausch(seed + 5, 3, 4) * .7 + .1, 0, 1); return g * .30 + f * .16 - riss * 1.9, g, f, riss
def balken():
    h, g, f, riss = holzhoehe(3); gr = rausch(9, 2, 3); c = misch((.27, .19, .125), (.52, .385, .265), .5 + g * .22 + f * .10); c = misch(c, (.52, .45, .37), np.clip(gr * .28 + .12, 0, .55)); c = c * (1 - riss * .72)[..., None] * ecken(h, .22)[..., None]; schreib('balken', c, normale(h, 1.0), .80 + riss * .15 - np.clip(g, 0, 2) * .04)
def putz():
    a = rausch(21, 7, 7, 1.5); b = rausch(22, 40, 40, 1.1); s = rausch(23, 3, 9, 1.6); k = np.clip(a * .5 + .1, 0, 1); h = a * .55 + b * .20 + np.abs(s) * .35; fl = rausch(24, 2.2, 2.2); r = np.abs(rausch(25, 4, 4, 1.4)); riss = np.clip((.022 - r) / .022, 0, 1) * np.clip(rausch(26, 2, 2) - .5, 0, 1); h = h - riss * 1.6
    c = misch((.78, .70, .57), (.90, .84, .72), .5 + fl * .28 + a * .08); c = misch(c, (.62, .53, .40), np.clip(rausch(27, 3, 3) * .45 - .28, 0, .6)); c = c * (1 - riss * .55)[..., None] * ecken(h, .10)[..., None]; schreib('putz', c, normale(h, .55), .93 + k * 0)
def leinen():
    p = 128; w = rausch(31, 4, 4) * 3; u = np.sin((X + w) / N * math.tau * p); v = np.sin((Y + w) / N * math.tau * p); sch = np.sign(np.sin((X) / N * math.tau * p / 2) * np.sin((Y) / N * math.tau * p / 2)); h = np.where(sch > 0, np.abs(u) ** .5 * .6, np.abs(v) ** .5 * .6) + rausch(32, 6, 6) * .5; c = np.dstack([.74 + rausch(33, 4, 60) * .02 + h * .06 - .04] * 3) * np.array([1, .97, .92]); schreib('leinen', c, normale(h, .7), np.full((N, N), .95))
def glas():
    """Bleiverglasung: 4 x 5 Scheiben, jede etwas anders geneigt und gefärbt"""
    g = np.random.default_rng(5); nx, ny = 4, 5; u = X / N * nx; v = Y / N * ny; i = u.astype(int); j = v.astype(int); a, b = u - i, v - j; rand = np.minimum(np.minimum(a, 1 - a) / nx, np.minimum(b, 1 - b) / ny) * N; blei = np.clip((13 - rand) / 3, 0, 1); q = g.random((ny, nx)); t = q[j, i]; bl = rausch(41, 5, 5); c = misch((.10, .12, .12), (.20, .24, .22), t * .7 + bl * .12); c = misch(c, (.075, .07, .065), blei); h = blei * np.sqrt(np.clip(1 - ((rand - 0) / 13) ** 2, 0, 1)) * 6 + bl * .5
    n = normale(h, .5); k = g.normal(size=(ny, nx, 2)) * .07; n[..., :2] += k[j, i] * (1 - blei)[..., None]; schreib('glas', c, n, .10 + blei * .45 + np.clip(bl, 0, 1) * .05)
# ── aus Geometrie ──
def szene(teile, gr, tief, name, rau, nachher=None):
    """teile: Liste (Punkte, Flächen, Farbe je Punkt); wird an den Rändern wiederholt und von oben abgelichtet"""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.cycles.use_adaptive_sampling = False; sc.render.resolution_x = sc.render.resolution_y = N; vl = sc.view_layers[0]
    V = []; F = []; C = []; n = 0
    for v, f, c in teile:
        v = np.asarray(v, float)
        for dx in (-gr, 0, gr):
            for dy in (-gr, 0, gr):
                w = v + [dx, dy, 0]
                if w[:, 0].max() < -.05 or w[:, 0].min() > gr + .05 or w[:, 1].max() < -.05 or w[:, 1].min() > gr + .05: continue
                V.append(w); F.append(np.asarray(f) + n); C.append(np.broadcast_to(c, (len(w), 3))); n += len(w)
    for k in sorted({f.shape[1] for f in F}):
        G = np.concatenate([f for f in F if f.shape[1] == k]); P = np.concatenate(V); m = bpy.data.meshes.new(f'm{k}'); m.vertices.add(len(P)); m.vertices.foreach_set('co', P.astype('f4').ravel()); m.loops.add(G.size); m.loops.foreach_set('vertex_index', G.astype('i4').ravel()); m.polygons.add(len(G)); m.polygons.foreach_set('loop_start', np.arange(0, G.size, k, dtype='i4')); m.polygons.foreach_set('loop_total', np.full(len(G), k, 'i4')); m.polygons.foreach_set('use_smooth', np.ones(len(G), bool)); at = m.attributes.new('farbe', 'FLOAT_COLOR', 'POINT'); at.data.foreach_set('color', np.c_[np.concatenate(C), np.ones(len(P))].astype('f4').ravel()); m.update(); m.validate()
        o = bpy.data.objects.new(f'o{k}', m); sc.collection.objects.link(o); mt = bpy.data.materials.new('m'); mt.use_nodes = True; t = mt.node_tree; a = t.nodes.new('ShaderNodeAttribute'); a.attribute_name = 'farbe'; t.links.new(a.outputs['Color'], t.nodes['Principled BSDF'].inputs['Base Color']); m.materials.append(mt)
    cd = bpy.data.cameras.new('K'); cd.type = 'ORTHO'; cd.ortho_scale = gr; cd.clip_end = 50; k = bpy.data.objects.new('K', cd); k.location = (gr / 2, gr / 2, 10); sc.collection.objects.link(k); sc.camera = k
    w = bpy.data.worlds.new('W'); sc.world = w; w.light_settings.distance = tief; vl.use_pass_diffuse_color = vl.use_pass_normal = vl.use_pass_ambient_occlusion = True; sc.view_settings.view_transform = 'Raw'
    sc.use_nodes = True; t = sc.node_tree; r = t.nodes['Render Layers'] if 'Render Layers' in t.nodes else t.nodes.new('CompositorNodeRLayers'); fo = t.nodes.new('CompositorNodeOutputFile'); fo.base_path = aus + '/roh_' + name; fo.format.file_format = 'OPEN_EXR'; fo.format.color_depth = '32'; fo.file_slots.clear()
    for s in ('DiffCol', 'Normal', 'AO'): fo.file_slots.new(s); t.links.new(r.outputs[s], fo.inputs[s])
    bpy.ops.render.render(); B = {}
    for s in ('DiffCol', 'Normal', 'AO'): i = bpy.data.images.load(f'{fo.base_path}/{s}0001.exr'); i.colorspace_settings.name = 'Non-Color'; a = np.empty(N * N * 4, 'f4'); i.pixels.foreach_get(a); B[s] = a.reshape(N, N, 4)[::-1, :, :3]
    ao = B['AO'][..., :1]; c = B['DiffCol'] * (.30 + .75 * ao); nn = B['Normal']; nn = nn / np.maximum(np.linalg.norm(nn, axis=2, keepdims=True), 1e-6)
    if nachher: c = nachher(c, ao[..., 0])
    schreib(name, c, nn, rau if np.ndim(rau) else np.full((N, N), rau))
def boden(gr, tiefe, seed, fx, st, farben, n=128):
    h = rausch(seed, fx, fx, 1.3, n) * st + tiefe; g = np.arange(n + 1) / n * gr; A, B = np.meshgrid(g, g); i = np.arange(n + 1) % n; H = h[np.ix_(i, i)]; f = (np.arange(n)[:, None] * (n + 1) + np.arange(n)[None]).ravel(); t = np.clip(.5 + rausch(seed + 1, 5, 5, 1.4, n)[np.ix_(i, i)].ravel() * .25, 0, 1); return np.c_[A.ravel(), B.ravel(), H.ravel()], np.c_[f, f + 1, f + n + 2, f + n + 1], misch(farben[0], farben[1], t)
def reet():
    g = np.random.default_rng(7); G = 1.4; T = [boden(G, -.06, 3, 4, .008, ((.16, .11, .05), (.24, .17, .08)))]; Z = 4
    for lage in range(3):
        n = 11000; x = g.random(n) * G; y = (np.floor(g.random(n) * Z) + g.random(n) ** 1.6 * .8) / Z * G; l = g.uniform(.26, .50, n); a = g.normal(0, .085, n); d = np.c_[np.sin(a), -np.cos(a)]; b = g.uniform(.0022, .0048, n); z0 = -.05 + lage * .016 + g.random(n) * .012; z1 = z0 + g.uniform(.010, .040, n); W = np.c_[x, y]; S = W + d * l[:, None]; M = (W + S) / 2 + g.normal(0, .006, (n, 2)); q = np.c_[d[:, 1], -d[:, 0]] * b[:, None]
        P = np.stack([np.c_[W - q, z0], np.c_[W, z0 + b * .9], np.c_[W + q, z0], np.c_[M - q, (z0 + z1) / 2], np.c_[M, (z0 + z1) / 2 + b * .9], np.c_[M + q, (z0 + z1) / 2], np.c_[S - q * .8, z1], np.c_[S, z1 + b * .7], np.c_[S + q * .8, z1]], 1)
        t = g.random(n); c = misch((.35, .27, .15), (.66, .55, .36), t); c = np.where((g.random(n) < .12)[:, None], c * [.62, .60, .58], c); c = np.where((g.random(n) < .05)[:, None], [.74, .66, .48], c)
        f0 = np.array([[0, 1, 4, 3], [1, 2, 5, 4], [3, 4, 7, 6], [4, 5, 8, 7]]); Pm = P[:, :, :2].min(1); Px = P[:, :, :2].max(1); drin = (Pm > .0).all(1) & (Px < G).all(1); cc = np.repeat(c[:, None], 9, 1); cc[:, 6:] *= 1.12; cc[:, :3] *= .8
        def bund(m): i = np.where(m)[0]; return P[i].reshape(-1, 3), (np.arange(len(i))[:, None, None] * 9 + f0).reshape(-1, 4), cc[i].reshape(-1, 3)
        T.append(bund(drin)); r = np.where(~drin)[0]; T += [(P[i], f0, cc[i]) for i in r]
    szene(T, G, .06, 'reet', .92)
def klotz(cx, cy, w, h, d, rund, g, uneben, n=9):
    """abgerundeter, unebener Stein, Oberseite bei z = d"""
    s = np.linspace(-1, 1, n); A, B = np.meshgrid(s, s); P = []; F = []; m = 0
    for ax in range(5):
        c = np.ones_like(A); q = [(A, B, c), (A, c, -B), (A, -c, B), (c, A, B), (-c, A, -B)][ax]; p = np.stack(q, -1).reshape(-1, 3)
        k = np.sign(p) * np.abs(p); L = np.array([w / 2, h / 2, d]); x = p * L; i = np.clip(x, -(L - rund), L - rund); v = x - i; l = np.linalg.norm(v, axis=1, keepdims=True); x = i + v / np.maximum(l, 1e-6) * np.minimum(l, rund); P.append(x); f = (np.arange(n - 1)[:, None] * n + np.arange(n - 1)[None]).ravel(); F.append(np.c_[f, f + 1, f + n + 1, f + n] + m); m += n * n
    P = np.concatenate(P); e = np.zeros(len(P))
    for _ in range(7): v = g.normal(size=3) * g.uniform(12, 45); e += np.sin(P @ v + g.random() * 6.3) / (1 + np.linalg.norm(v) / 20)
    a = g.normal(0, .035); P = P + P / np.maximum(np.linalg.norm(P, axis=1, keepdims=True), 1e-6) * (e * uneben)[:, None]; P[:, 2] += (P[:, 0] * g.normal(0, .06) + P[:, 1] * g.normal(0, .06)); c_, s_ = math.cos(a), math.sin(a); P[:, :2] = P[:, :2] @ np.array([[c_, s_], [-s_, c_]]); return P + [cx, cy, 0], np.concatenate(F), e
def stein():
    g = np.random.default_rng(12); G = 1.8; T = [boden(G, .004, 5, 14, .006, ((.30, .26, .20), (.42, .37, .29)), 220)]; R = 9; hh = g.uniform(.8, 1.25, R); hh *= G / hh.sum(); y = 0
    for r in range(R):
        x = g.random() * .4; b = []
        while sum(b) < G - .30: b.append(g.uniform(.17, .42))
        b = np.array(b) * G / sum(b)
        for w in b:
            P, F, e = klotz(x + w / 2, y + hh[r] / 2, w - .022, hh[r] - .022, .036 + g.random() * .022, .032, g, .0036, 13); t = g.random(); c = misch((.27, .26, .25), (.50, .47, .42), np.array([t]))[0]
            if g.random() < .22: c = c * [1.12, .98, .80]
            T.append((P, F, np.clip(c * (1 + e[:, None] * .07), 0, 1))); x += w
        y += hh[r]
    fl = rausch(61, 5, 5); fe = rausch(62, 60, 60, 1.0); mo = np.clip(rausch(63, 3, 3) * .6 - .35, 0, .7)
    szene(T, G, .07, 'stein', .90, lambda c, ao: misch(c * (1 + fl * .07 + fe * .06)[..., None], np.array([.20, .22, .10]), mo * np.clip(1.5 - ao, .3, 1)))
def holzplatte(cx, cy, w, l, z, k, g, quer, nx=5, ny=12, dreh=0.0):
    """Brett in y-Richtung: gewölbte Oberfläche, gebrochene Kanten"""
    a = np.array([-1, -.88, 0, .88, 1.0]); s = np.linspace(-1, 1, ny); A, B = np.meshgrid(a, s); h = np.where(np.abs(A) > .95, -.012, 0) + (1 - A * A) * g.uniform(-.003, .004) + z + k * B; P = np.c_[(A * w / 2).ravel(), (B * l / 2).ravel(), h.ravel()]; P[np.abs(B.ravel()) > .99, 2] -= .004; c_, s_ = math.cos(dreh), math.sin(dreh); P[:, :2] = P[:, :2] @ np.array([[c_, s_], [-s_, c_]]); f = (np.arange(ny - 1)[:, None] * 5 + np.arange(4)[None]).ravel(); return P + [cx, cy, 0], np.c_[f, f + 1, f + 6, f + 5]
def _faser(seed):
    h, g, f, riss = holzhoehe(seed, 2.0, 40); return [np.rot90(x) for x in (h, g, f, riss)]
def _mitfaser(name, seed, st):
    """legt die Holzfaser über das abgelichtete Bild"""
    h, g, f, riss = _faser(seed); a = np.asarray(Image.open(f'{aus}/{name}_f.png'), float) / 255; r = np.asarray(Image.open(f'{aus}/{name}_r.png'), float) / 255; a = a * np.clip(1 + g * .13 + f * .08, .5, 1.5)[..., None] * (1 - riss * .6)[..., None]; n = normale(h, st); xy = r[..., :2] * 2 - 1 + n[..., :2]; nn = np.dstack([xy, np.ones((N, N))]); nn /= np.linalg.norm(nn, axis=2, keepdims=True); schreib(name, a, nn, r[..., 2])
def bretter():
    g = np.random.default_rng(15); G = 1.6; T = [([[0, 0, -.05], [G, 0, -.05], [G, G, -.05], [0, G, -.05]], [[0, 1, 2, 3]], (.05, .04, .03))]; b = g.uniform(.8, 1.25, 9); b *= G / b.sum(); x = 0
    for w in b: j = g.random() * G; P, F = holzplatte(x + w / 2, j, w - .010, G - .008, g.uniform(-.006, .006), 0, g, 0); t = g.random(); T.append((P, F, misch((.27, .195, .13), (.47, .36, .25), np.array([t]))[0])); x += w
    szene(T, G, .05, 'bretter', .84); _mitfaser('bretter', 71, .8)
def schindel():
    g = np.random.default_rng(16); G = 1.6; T = [([[0, 0, -.08], [G, 0, -.08], [G, G, -.08], [0, G, -.08]], [[0, 1, 2, 3]], (.05, .04, .035))]; R = 8
    for r in range(R):
        b = g.uniform(.7, 1.35, 11); b *= G / b.sum(); x = g.random() * .15
        for w in b: l = .34; y = (r + .5) / R * G + g.normal(0, .010); P, F = holzplatte(x + w / 2, y, w - .009, l, g.uniform(-.004, .004), -.022, g, 0, dreh=g.normal(0, .018)); P[:, 2] += .0; t = g.random(); c = misch((.25, .21, .175), (.47, .42, .36), np.array([t]))[0]; T.append((P, F, c)); x += w
    szene(T, G, .06, 'schindel', .86); _mitfaser('schindel', 81, .7)
def halme():
    """Halmkanten und Fensterblumen mit durchsichtigem Grund: oben links lange, oben rechts kurze Halme, unten zwei Blumenkästen"""
    from PIL import ImageDraw
    g = np.random.default_rng(9); K = 4; b = Image.new('RGBA', (1024 * K, 1024 * K), (190, 150, 85, 0)); d = ImageDraw.Draw(b)
    for f in range(2):
        for i in range(620):
            x = (f * 512 + 6 + g.random() * 500) * K; t = i / 620; l = (300 + g.random() * 200 if f == 0 else 200 + g.random() * 230) * K; w = g.uniform(1.6, 3.6) * K; a = g.normal(0, .07); c = np.array(misch((.36, .26, .12), (.80, .66, .38), np.array([g.random() * .5 + t * .5]))[0]) * 255; x = min(max(x, f * 512 * K + 14 * K), (f + 1) * 512 * K - 14 * K); x1 = min(max(x + a * l, f * 512 * K + 8 * K), (f + 1) * 512 * K - 8 * K); d.polygon([(x - w, 0), (x + w, 0), (x1, l)], fill=(*c.astype(int), 255))
    for f, bl in enumerate((((205, 40, 36), (230, 90, 70)), ((236, 226, 205), (150, 95, 190)))):
        x0 = f * 512 * K
        for i in range(190):
            x = x0 + g.uniform(50, 462) * K; y = 1020 * K; l = g.uniform(120, 420) * K; a = g.normal(0, .25); x1 = min(max(x + a * l, x0 + 30 * K), x0 + 482 * K); q = g.uniform(2, 4) * K; d.line([(x, y), (x1, y - l)], fill=(52, 84 + int(g.random() * 40), 30, 255), width=int(q))
            for _ in range(3): t = g.random(); px, py = x + (x1 - x) * t, y - l * t; r = g.uniform(9, 20) * K; w = g.random() * 3.14; d.polygon([(px - math.cos(w) * r, py - math.sin(w) * r), (px + math.sin(w) * r * .35, py - math.cos(w) * r * .35), (px + math.cos(w) * r, py + math.sin(w) * r), (px - math.sin(w) * r * .35, py + math.cos(w) * r * .35)], fill=(48 + int(g.random() * 40), 92 + int(g.random() * 45), 30, 255))
        for i in range(46):
            x = x0 + g.uniform(50, 462) * K; y = g.uniform(570, 830) * K; r = g.uniform(17, 27) * K; c = bl[i % 2]
            for k in range(6): w = k / 6 * 6.283 + i; px, py = x + math.cos(w) * r * .6, y + math.sin(w) * r * .6; h = g.uniform(.82, 1.08); d.ellipse([px - r * .5, py - r * .5, px + r * .5, py + r * .5], fill=(*[min(255, int(v * h)) for v in c], 255))
            d.ellipse([x - r * .28, y - r * .28, x + r * .28, y + r * .28], fill=(225, 175, 60, 255))
    b = b.resize((1024, 1024), Image.LANCZOS); a = np.asarray(b).astype(float); f = a[..., 3:] / 255; m = a[..., :3] * f; q = f.copy()       # Farbe in den durchsichtigen Grund ziehen
    for r in (2, 4, 8, 16, 32): mm = np.dstack([weich(m[..., k], r) for k in range(3)]); ff = weich(q[..., 0], r)[..., None]; w = np.clip(1 - f, 0, 1); a[..., :3] = np.where(f > .5, a[..., :3], np.where(ff > .02, mm / np.maximum(ff, 1e-3), a[..., :3])); m = a[..., :3] * np.maximum(f, .3); q = np.maximum(f, .3)
    Image.fromarray(np.clip(a, 0, 255).astype('u1')).save(f'{aus}/halme.png'); print('fertig halme')
if __name__ == '__main__':
    if sys.argv[2] == 'packen':
        Image.open(f'{aus}/halme.png').save(f'{sys.argv[3]}/halme.webp', quality=90, method=6)
        for k, z in (('f', 'farbe'), ('r', 'relief')):
            b = Image.new('RGB', (N * 4, N * 3))
            for i, n in enumerate(ALLE): b.paste(Image.open(f'{aus}/{n if os.path.exists(f"{aus}/{n}_{k}.png") else "stein"}_{k}.png'), (i % 4 * N, i // 4 * N))
            b.save(f'{sys.argv[3]}/{z}.webp', quality=90 if k == 'f' else 92, method=6)
    else:
        from stoffe_b import *          # weitere Schichten
        for n in sys.argv[2:]: globals()[n]()
