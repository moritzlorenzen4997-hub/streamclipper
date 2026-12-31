"""Baut assets/tiere/reitpferd.gltf: das Pferd mit eigenem Sattelzeug (Decke, Sattel, Bügel, Zaum, Packtaschen) und Trab.
   <blender-python> tools/reitpferd.py <gltf mit Clip "trab">   Sattelzeug und seine Texturen sind reine Rechnung, kein Fremdmaterial."""
import sys, json, os, copy
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
Q = 'assets/tiere/'; d = json.load(open(Q + 'pferd.gltf')); B = bytearray(open(Q + 'pferd.bin', 'rb').read())
T = {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}; Z = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)
def lies(j, b, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); n = Z[a['type']]
    return np.frombuffer(bytes(b), T[a['componentType']], a['count'] * n, o).reshape(-1, n)
def acc(x, typ, ct, ziel=None, mm=False):
    while len(B) % 4: B.append(0)
    x = np.ascontiguousarray(x, T[ct]); v = dict(buffer=0, byteOffset=len(B), byteLength=x.nbytes); B.extend(x.tobytes())
    if ziel: v['target'] = ziel
    d['bufferViews'].append(v); a = dict(bufferView=len(d['bufferViews']) - 1, componentType=ct, count=len(x), type=typ)
    if mm: y = x.reshape(len(x), -1); a.update(min=y.min(0).tolist(), max=y.max(0).tolist())
    d['accessors'].append(a); return len(d['accessors']) - 1
# ── Trab anhängen: Knoten über ihre Namen zuordnen ──
t = json.load(open(sys.argv[1])); tb = open(sys.argv[1][:-4] + 'bin', 'rb').read(); nr = {n.get('name'): i for i, n in enumerate(d['nodes'])}
an = next(a for a in t['animations'] if a['name'] == 'trab'); neu = dict(name='trab', channels=[], samplers=[]); gemerkt = {}
def hol(i):
    if i not in gemerkt: a = t['accessors'][i]; gemerkt[i] = acc(lies(t, tb, i), a['type'], a['componentType'], mm=a['type'] == 'SCALAR')
    return gemerkt[i]
for c in an['channels']:
    s = an['samplers'][c['sampler']]; k = nr.get(t['nodes'][c['target']['node']]['name'])
    if k is None: continue
    neu['samplers'].append(dict(input=hol(s['input']), output=hol(s['output']), interpolation='LINEAR')); neu['channels'].append(dict(sampler=len(neu['samplers']) - 1, target=dict(node=k, path=c['target']['path'])))
d['animations'].append(neu)
# ── Körper ──
pr = d['meshes'][0]['primitives'][0]; b0 = bytes(B); P = lies(d, b0, pr['attributes']['POSITION']); J = lies(d, b0, pr['attributes']['JOINTS_0']); G = lies(d, b0, pr['attributes']['WEIGHTS_0']); I = lies(d, b0, pr['indices']).reshape(-1, 3)
tree = BVHTree.FromPolygons([Vector(p) for p in P.tolist()], I.tolist()); gel = [d['nodes'][i]['name'] for i in d['skins'][0]['joints']]
ibm = lies(d, b0, d['skins'][0]['inverseBindMatrices']).reshape(-1, 4, 4); ort = {n: np.linalg.inv(ibm[i].T)[:3, 3] for i, n in enumerate(gel)}
def strahl(o, r):
    # von außen nach innen: trifft die Haut, nicht die Innenseite
    r = Vector(r).normalized(); h = tree.ray_cast(Vector(o) + r * 0.75, -r, 0.75); return np.array(h[0]) if h[0] else None
V, N_, U, JJ, WW, F = [], [], [], [], [], []; n0 = 0
FELD = dict(tuch=(0, 0), leder=(.5, 0), riemen=(0, .5), metall=(.5, .5))
def netz(p, uv, feld, gew, zu=False, flip=False):
    """p: Gitter (a, b, 3). gew: Gelenkname (starr) oder 'haut' (Gewichte vom nächsten Hautpunkt)."""
    global n0
    p = np.asarray(p, float); a, b, _ = p.shape; q = p.reshape(-1, 3); da = np.gradient(p, axis=0); db = np.gradient(p, axis=1)
    if zu: da[0] = da[-1] = (p[1] - p[-2]) / 2
    n = np.cross(da, db).reshape(-1, 3); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    if flip: n = -n
    f = [];
    for i in range(a - 1):
        for j in range(b - 1): e = [i * b + j, (i + 1) * b + j, (i + 1) * b + j + 1, i * b + j + 1]; e = e[::-1] if flip else e; f += [(e[0], e[1], e[2]), (e[0], e[2], e[3])]
    fx, fy = FELD[feld]; uv = np.asarray(uv, float).reshape(-1, 2); uv = np.clip(uv, 0, 1) * .46 + .02 + [fx, fy]
    if gew == 'haut': k = [int(np.argmin(((P - x) ** 2).sum(1))) for x in q]; jj, ww = J[k], G[k]
    else: jj = np.zeros((len(q), 4), int); jj[:, 0] = gel.index(gew); ww = np.zeros((len(q), 4)); ww[:, 0] = 1
    V.append(q); N_.append(n); U.append(uv); JJ.append(jj); WW.append(ww); F.append(np.array(f) + n0); n0 += len(q)
def gitter(f, us, vs): return np.array([[f(u, v) for v in vs] for u in us]), np.array([[(u, v) for v in np.linspace(0, 1, len(vs))] for u in np.linspace(0, 1, len(us))])
L = np.linspace; st = lambda a, b, x: (lambda q: q * q * (3 - 2 * q))(np.clip((x - a) / (b - a), 0, 1))
SITZ = 0.06; YA = 1.12                                   # Sattelmitte (z) und Achse des Rumpfs (y)
def rumpf(z, w, ab):
    r = np.array([np.sin(w), np.cos(w), 0]); o = np.array([0, YA, z]); h = strahl(o, r); return (h if h is not None else o + r * .3) + r * ab
# Decke: an den Ecken gerundet, Rand liegt auf der Haut
def decke(w, z):
    u = abs(w) / 1.62; k = (abs(z) ** 5 + (u if u > .5 else 0) ** 6); s = 1.0 if k < 1 else 1 / k ** (1 / 5.5); a = min(1, (1 - max(abs(z), u) * .999) * 14)
    return rumpf(SITZ - .02 + z * .36 * s, w * (s if u > .5 else 1), .004 + .016 * a)
p, uv = gitter(decke, L(-1.62, 1.62, 33), L(-1, 1, 13)); netz(p, uv, 'tuch', 'haut')
# Sattel: Mulde, vorn Zwiesel, hinten Kranz; Seitenblätter schmaler
def sattel(w, z):
    u = abs(w) / 1.30; br = .235 * (1 - .30 * st(.30, .62, u) + .10 * st(.7, .95, u) - .55 * max(0, u - .88) / .12 * .6); mitte = -.0 + .035 * st(.3, .8, u); oben = 1 - st(.16, .46, u)
    h = .040 + oben * (.030 + .105 * st(.55, 1., z) + .115 * st(.5, 1., -z) ** 1.2); rand = max(abs(z), u); h = h * min(1, (1.0 - rand) * 11) + .018
    return rumpf(SITZ + mitte + z * br, w, h)
p, uv = gitter(sattel, L(-1.30, 1.30, 33), L(-1, 1, 15)); netz(p, uv, 'leder', 'haut')
# Sattelknauf
def kugel(m, r, feld, gew, y=1.0):
    p, uv = gitter(lambda a, b: np.array(m) + r * np.array([np.sin(b) * np.cos(a), np.cos(b) * y, np.sin(b) * np.sin(a)]), L(0, 2 * np.pi, 11), L(.05, np.pi - .05, 7)); netz(p, uv, feld, gew, True, True)
spi = 'Horse_Spine_1'
def rohr(pkt, r, feld, gew, n=7, br=1.0, quer=None):
    pkt = np.array(pkt, float); ta = np.gradient(pkt, axis=0); ta /= np.linalg.norm(ta, axis=1, keepdims=True); aus = []
    for x, d_ in zip(pkt, ta):
        q = np.array(quer if quer is not None else [0, 0, 1.0]); q = q - d_ * q.dot(d_); q /= max(np.linalg.norm(q), 1e-6); s = np.cross(d_, q); aus.append([x + (q * np.cos(w) * br + s * np.sin(w)) * r for w in L(0, 2 * np.pi, n)])
    aus = np.array(aus); uv = np.array([[(v, u) for v in L(0, 1, n)] for u in L(0, 1, len(pkt))]); netz(aus, uv, feld, gew, flip=False)
k = rumpf(SITZ + .225, 0, .165); rohr([rumpf(SITZ + .215, 0, .10), k], .017, 'leder', spi, quer=[1, 0, 0]); kugel(k + [0, .014, .004], .034, 'leder', spi, .75)
# Gurt rund um den Bauch
def gurt(w, z): return rumpf(SITZ + .10 + z * .045, w, .012 * (1 - abs(z) ** 4) + .003)
p, uv = gitter(gurt, L(1.15, 2 * np.pi - 1.15, 27), L(-1, 1, 4)); uv = uv[..., ::-1]; netz(p, uv, 'riemen', 'haut')
# Bügelriemen und Steigbügel
BUEGEL = []
for s in (1, -1):
    o = rumpf(SITZ + .05, s * .95, .035); m = rumpf(SITZ + .05, s * 1.45, .045); u = np.array([m[0] + s * .012, .92, SITZ + .06]); rohr([o, (o + m) / 2 + [s * .012, 0, 0], m, (m + u) / 2, u], .006, 'riemen', spi, 5, 3.2)
    b = []
    for w in L(0, 2 * np.pi, 15): x, y = np.sin(w) * .062, np.cos(w) * .078; y = max(y, -.055); b.append(u + [x * .98, y - .072, 0])
    rohr(b, .0065, 'metall', spi, 5, 1.6); rohr([u + [-.055, -.127, 0], u + [.055, -.127, 0]], .007, 'metall', spi, 5, 3.4); BUEGEL.append((u + [0, -.12, 0]).tolist())
# Deckenrolle und Packtaschen hinter dem Sattel
hz = SITZ - .325; hy = rumpf(hz, 0, 0)[1] + .062
def rolle(w, x): r = .062 * (1 - .10 * (abs(abs(x) - .5) < .12)); return np.array([x * .30, hy - .10 * x * x + np.cos(w) * r, hz + np.sin(w) * r])
p, uv = gitter(rolle, L(0, 2 * np.pi, 13), L(-1, 1, 15)); netz(p, uv, 'tuch', spi, True, True)
for s in (1, -1): p, uv = gitter(lambda w, q: np.array([s * (.30 + .002 * q), hy - .10 + np.cos(w) * .060 * q, hz + np.sin(w) * .060 * q]), L(0, 2 * np.pi, 13), L(0.02, 1, 3)); netz(p, uv, 'tuch', spi, True, s < 0)
for x in (.15, -.15): rohr([[x, hy - .10 * (x / .3) ** 2 + np.cos(w) * .061, hz + np.sin(w) * .061] for w in L(0, 2 * np.pi, 13)], .006, 'riemen', spi, 5, 2.6, [1, 0, 0])
for s in (1, -1):
    m = rumpf(hz + .01, s * 1.25, .055)
    def tasche(a, b, m=m, s=s): ca, sa, cb, sb = np.cos(a), np.sin(a), np.cos(b), np.sin(b); e = lambda x: np.sign(x) * abs(x) ** .45; return m + [s * .052 * e(sb) * e(ca), .125 * e(cb) - .02, .115 * e(sb) * e(sa)]
    p, uv = gitter(tasche, L(0, 2 * np.pi, 21), L(.02, np.pi - .02, 13)); netz(p, uv, 'leder', spi, True, s > 0)
    rohr([m + [s * .058, y, .0] for y in L(.10, -.10, 5)], .005, 'riemen', spi, 5, 3.0); kugel(m + [s * .062, -.03, 0], .013, 'metall', spi)
# ── Zaum: Ringe um den Kopf quer zur Kopfachse ──
hk = ort['Horse_Head']; kopf = P[[gel[j[np.argmax(g)]] == 'Horse_Head' for j, g in zip(J, G)]]; maul = kopf[np.argsort(-(kopf - hk) @ np.array([0, -.75, .66]))[:20]].mean(0); ax = (maul - hk); lang = np.linalg.norm(ax); ax /= lang; re = np.array([1., 0, 0]); ob = np.cross(ax, re); ob = -ob if ob[1] < 0 else ob
def ring(tt, w, ab, neig=0.0):
    o = hk + ax * lang * (tt + neig * np.cos(w)); r = re * np.sin(w) + ob * np.cos(w); h = strahl(o, r); return (h if h is not None else o + r * .09) + r * ab
def band(tt, neig, br, w0=0, w1=2 * np.pi, n=25):
    p, uv = gitter(lambda w, z: ring(tt + z * br / lang, w, .008 * (1 - z ** 4) + .003, neig), L(w0, w1, n), L(-1, 1, 4)); netz(p, uv[..., ::-1], 'riemen', 'Horse_Head', w1 - w0 > 6)
def backe(w, t0, t1, br):
    p, uv = gitter(lambda tt, z: ring(tt, w + z * br, .009 * (1 - z ** 4) + .003), L(t0, t1, 9), L(-1, 1, 4)); netz(p, uv[..., ::-1], 'riemen', 'Horse_Head', flip=True)
band(.66, 0, .013); band(.20, .06, .012); GEBISS = []
for s in (1, -1):
    backe(s * 1.55, .22, .86, .11); g = ring(.86, s * 1.55, .016); GEBISS.append(g.tolist()); rohr([g + (ax * np.cos(w) + ob * np.sin(w)) * .028 for w in L(0, 2 * np.pi, 13)], .0045, 'metall', 'Horse_Head', 5, quer=[1, 0, 0]); kugel(ring(.21, s * 1.5, .014), .015, 'metall', 'Horse_Head')
v = np.concatenate(V); n = np.concatenate(N_); u = np.concatenate(U); j = np.concatenate(JJ); w = np.concatenate(WW); f = np.concatenate(F)
# Nach außen gerichtet? Flächen und Normalen zusammen prüfen
fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); gut = np.einsum('ij,ij->i', fn, n[f].mean(1)); print('verdreht', int((gut < 0).sum()), 'von', len(f), 'Punkte', len(v))
# ── Texturen ──
from PIL import Image
g = 256; R = np.random.default_rng(4); yy, xx = np.mgrid[0:g, 0:g] / g
def rau(k, a=1.0):
    q = np.fft.fft2(R.standard_normal((g, g))); fy, fx = np.meshgrid(np.fft.fftfreq(g), np.fft.fftfreq(g)); r = np.fft.ifft2(q * np.exp(-((fx ** 2 + fy ** 2) * (k * g / 6) ** 2))).real; return r / r.std() * a
F_ = np.zeros((512, 512, 3)); H = np.zeros((512, 512)); OR = np.zeros((512, 512, 3)); OR[..., 0] = 1
def feld(n, far, h, ro, me): x, y = FELD[n]; x, y = int(x * 512), int(y * 512); F_[y:y + g, x:x + g] = far; H[y:y + g, x:x + g] = h; OR[y:y + g, x:x + g, 1] = ro; OR[y:y + g, x:x + g, 2] = me
web = np.sin(xx * 2 * np.pi * 64) * np.sin(yy * 2 * np.pi * 64); c = np.array([.17, .085, .24]) * (1 + .10 * web + .10 * rau(.03))[..., None]; m = np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy))
gold = np.array([.62, .43, .15]) * (1 + .16 * web + .08 * rau(.02))[..., None]; bo = ((m > .045) & (m < .075)) | ((m > .115) & (m < .125)) | ((m > .075) & (m < .115) & (np.abs(((xx + yy) * 12) % 1 - .5) < .16)); c = np.where(bo[..., None], gold, c); feld('tuch', c, .35 * web + .5 * bo, .93, 0)
na = rau(.012, .5) + rau(.004, .4); naht = ((np.abs(m - .055) < .006) & (((xx + yy) * 40) % 1 < .6)); c = np.array([.27, .125, .055]) * (1 + .05 * na + .14 * rau(.12))[..., None] * (.62 + .38 * np.clip(m / .10, 0, 1))[..., None]; c = np.where(naht[..., None], [.55, .42, .25], c); feld('leder', c, .5 * na + 1.2 * naht, .50 + .07 * na, 0)
na = rau(.012, .5); m2 = np.minimum(xx, 1 - xx); c = np.array([.105, .055, .035]) * (1 + .14 * na + .2 * rau(.1))[..., None]; naht = (np.abs(m2 - .16) < .02) & ((yy * 30) % 1 < .6); c = np.where(naht[..., None], [.42, .32, .19], c); feld('riemen', c, .5 * na + naht, .52, 0)
c = np.array([.66, .60, .50]) * (1 + .10 * rau(.08) + .05 * rau(.005))[..., None]; feld('metall', c, .15 * rau(.01), .34 + .07 * np.abs(rau(.06)), 1)
gx = np.gradient(H, axis=1); gy = np.gradient(H, axis=0); nm = np.stack([-gx * .9, gy * .9, np.ones_like(H)], -1); nm /= np.linalg.norm(nm, axis=-1, keepdims=True); by = lambda x: Image.fromarray((np.clip(x, 0, 1) * 255).astype('u1')); srgb = lambda x: np.clip(x, 0, 1) ** .86
by(srgb(F_)).save(Q + 'tex/sattel_f.png'); by(nm * .5 + .5).save(Q + 'tex/sattel_n.png'); by(OR).save(Q + 'tex/sattel_r.png')
i0 = len(d['images']); t0 = len(d['textures'])
for x in 'fnr': d['images'].append(dict(uri=f'tex/sattel_{x}.png')); d['textures'].append({**{k: v for k, v in d['textures'][0].items() if k != 'source'}, 'source': len(d['images']) - 1})
d['materials'].append(dict(name='Sattelzeug', doubleSided=True, pbrMetallicRoughness=dict(baseColorTexture=dict(index=t0), metallicRoughnessTexture=dict(index=t0 + 2), metallicFactor=1.0, roughnessFactor=1.0), normalTexture=dict(index=t0 + 1)))
d['meshes'][0]['primitives'].append(dict(attributes=dict(POSITION=acc(v, 'VEC3', 5126, 34962, True), NORMAL=acc(n, 'VEC3', 5126, 34962), TEXCOORD_0=acc(u, 'VEC2', 5126, 34962), JOINTS_0=acc(j, 'VEC4', 5123, 34962), WEIGHTS_0=acc(w, 'VEC4', 5126, 34962)), indices=acc(f.reshape(-1, 1), 'SCALAR', 5125, 34963), material=len(d['materials']) - 1))
d['buffers'] = [dict(uri='reitpferd.bin', byteLength=len(B))]; open(Q + 'reitpferd.bin', 'wb').write(B); json.dump(d, open(Q + 'reitpferd.gltf', 'w'), separators=(',', ':'))
# Orte für Reiter und Zügel, im Raum ihres Gelenks
print('BUEGEL', np.round(BUEGEL, 3).tolist(), 'GEBISS', np.round(GEBISS, 3).tolist(), 'SITZ', np.round(rumpf(SITZ, 0, .07), 3).tolist(), 'KNAUF', np.round(k, 3).tolist()); print({x: np.round(ort[x], 3).tolist() for x in (spi, 'Horse_Head')}, 'Maul', maul.round(3))
