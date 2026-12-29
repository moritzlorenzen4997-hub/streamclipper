"""Hochland: gefaltete Bergkämme (Domain Warping), weiche Ufer, Flusssteine und Strömungskarte, Ferngebirge.
python3 hochland.py <alte Weltdaten> <assets/welt>      liest die Ausgabe von welt_aussen.py und schreibt sie ergänzt; danach blender/bergstadt.py plan, dann dorfschmuck.py"""
import sys, json, math, zlib, numpy as np
from scipy.ndimage import gaussian_filter as gf, map_coordinates, distance_transform_edt as edt, label
from scipy.spatial import cKDTree
from PIL import Image
A, O = sys.argv[1:3]; N = 2049; CELL = 1.5; HALF = 1536.
W = json.load(open(A + '/welt.json')); h0 = np.fromfile(A + '/hoehe.bin', '<f4').reshape(N, N).astype(float); h = h0.copy(); ma = np.fromfile(A + '/maske.bin', 'u1').reshape(N, N, 4).copy(); no = np.fromfile(A + '/normal.bin', 'u1').reshape(N, N, 4).copy()
ax = np.arange(N) * CELL - HALF; X, Z = np.meshgrid(ax, ax); ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); lerp = lambda a, b, t: a + (b - a) * t
def noise(x, z, sc, saat):
    T = np.random.default_rng(saat).uniform(-1, 1, (256, 256)); x = x / sc + 500; z = z / sc + 500; i = np.floor(x).astype(int); j = np.floor(z).astype(int); u = x - i; v = z - j; u = u * u * u * (u * (u * 6 - 15) + 10); v = v * v * v * (v * (v * 6 - 15) + 10); q = lambda a, b: T[(j + b) % 256, (i + a) % 256]; return (q(0, 0) * (1 - u) + q(1, 0) * u) * (1 - v) + (q(0, 1) * (1 - u) + q(1, 1) * u) * v
def fbm(x, z, sc, saat, o=4): return sum(noise(x, z, sc / 2 ** k, saat + k) * .5 ** k for k in range(o))
def grat(x, z, sc, saat, o=5):
    """scharfe Kämme; jede feinere Lage sitzt nur auf den Kämmen der gröberen"""
    s = 0; g = 1; a = 1; t = 0
    for k in range(o): n = (1 - np.abs(noise(x, z, sc / 2.05 ** k, saat + k)) * 1.6).clip(0, 1) ** 2; s = s + n * a * g; g = np.clip(n * 1.6, 0, 1); t += a; a *= .52
    return s / t
def falten(x, z, sc, st, saat): qx = fbm(x, z, sc, saat, 3); qz = fbm(x, z, sc, saat + 9, 3); return x + st * qx + st * .35 * fbm(x + 40 * qz, z + 40 * qx, sc * .35, saat + 20, 2), z + st * qz + st * .35 * fbm(x - 40 * qx, z + 40 * qz, sc * .35, saat + 30, 2)
# ── Kämme: nur im Hochgebirge und weit weg von Wegen und Orten ──
P = [[p['x'] + a_ * math.cos(q), p['z'] + a_ * math.sin(q)] for p in W['poi'] for a_ in (0, min(p.get('r', 9), 40)) for q in range(6)] + [o[1:4:2] for o in W['obj']] + [q[:2] for l in W['wege'] + W['pfade'] for q in l] + [q[:2] for q in W['strasse']] + [[f[0], f[1]] for f in W['felder']]
fest = np.zeros((N, N), bool); q = np.array([p[:2] for p in P], float); fest[np.clip(((q[:, 1] + HALF) / CELL).round().astype(int), 0, N - 1), np.clip(((q[:, 0] + HALF) / CELL).round().astype(int), 0, N - 1)] = True; frei = edt(~fest) * CELL
v = W['vulkan']; print('Vulkan', str(v)[:120]); vx, vz = (v[0], v[1]) if isinstance(v, list) else (v.get('x', 0), v.get('z', 0))
wx, wz = falten(X, Z, 170., 46., 71); k = ss(22, 52, gf(h, 8)) * ss(14, 56, frei) * ss(130, 210, np.hypot(X - vx, Z - vz)) * (np.maximum(np.abs(X), np.abs(Z)) < 1524); r = grat(wx, wz, 128., 51); h += k * (r - .30) * 62; print('Grate: ', round(float((k > .3).mean() * 100), 1), '% der Fläche, neu', h.min().round(1), h.max().round(1))
# kleinere Falten im übrigen Hügelland, damit auch sanfte Hänge Rippen und Rinnen haben
bod = ss(5, 20, frei) * ss(1.5, 6, h) * (1 - ss(30, 66, gf(h, 8)) * ss(24, 80, frei)); ax_, az_ = falten(X, Z, 62., 17., 311); h += bod * (grat(ax_, az_, 44., 333, 4) - .30) * (3.2 + 5.5 * ss(.10, .45, np.hypot(*np.gradient(gf(h, 3), CELL))))
# weiche Ufer: die geraden Grabenwände laufen flach und ungleich aus
nah = edt(h > -.25) * 0 + edt(~(h < -.25)) * CELL; brei = 5 + 4 * noise(X, Z, 23., 401); w = ss(22, 6, nah) * ss(5, 12, frei) * (nah > 0) * (np.maximum(np.abs(X), np.abs(Z)) < 1440); flach = np.minimum(h, .35 + np.maximum(0, nah - brei * .35) * .34 + .5 * noise(X, Z, 6., 77) * ss(1, 5, nah)); h = lerp(h, gf(flach, 1.2), w)
# ── Stadtberg: eine Straße windet sich hinauf, dahinter Hausplätze, dann die Stützwand zur nächsten Windung ──
BX, BZ, R0, R1, GANG, HUB, PH0 = -186., -1344., 68., 11., 15., 13.5, .55; dx, dz = X - BX, Z - BZ; rr = np.hypot(dx, dz); ph = np.mod(np.arctan2(dz, dx) - PH0, math.tau) / math.tau
grund = float(np.median(h0[(rr > R0) & (rr < R0 + 14) & (h0 > 3)])); u = (R0 - rr) / GANG - ph; n = np.floor(u); f = u - n; lauf = n + ph; ende = (R0 - R1) / GANG
def hoehe(l): return grund + .4 + HUB * np.clip(l, 0, ende)
kl = ss(.60, .80, f); berg = lerp(hoehe(lauf), hoehe(lauf + 1), kl); berg = np.where(lauf < 0, lerp(grund + .4, hoehe(np.maximum(lauf + 1, 0)), kl), berg); berg = np.minimum(berg, hoehe(ende)); berg = np.where(rr < R1 + 1.5, hoehe(ende), berg)
w = ss(R0 + 24, R0 + 1, rr); w = np.where(h0 < 1, w * ss(R0 + 9, R0 + 1, rr), w); h = lerp(h, berg, w); q = ss(R0 - 3, R0 + 2, rr) * ss(R0 + 40, R0 + 20, rr); h = lerp(h, gf(h, 2.2), q); strasse = (f < .36) & (rr < R0 + .5) & (lauf >= 0) & (lauf < ende) | (rr < R1 + 1)
t = np.linspace(0, ende, 260); a = PH0 + t * math.tau; rad = R0 - GANG * (t + .16); W['_weg'] = weg = np.c_[BX + np.cos(a) * rad, BZ + np.sin(a) * rad]; stadt = dict(x=BX, z=BZ, r0=R0, r1=R1, gang=GANG, hub=HUB, ph=PH0, grund=grund, ende=ende)
ma[..., 0] = np.maximum(np.where(rr < R0 + 3, 0, ma[..., 0]), np.where(strasse, 90, 0)); ma[..., 1] = np.maximum(ma[..., 1], (gf(strasse * 1., .8) * 215).astype('u1')); ma[..., 2] = (ma[..., 2] * ss(R0 - 4, R0 + 14, rr)).astype('u1')
# Anschluss an den nächsten Pfad
fuss = weg[0]; alle = np.array([q[:2] for l in W['wege'] + W['pfade'] for q in l]); ziel = alle[np.hypot(alle[:, 0] - fuss[0], alle[:, 1] - fuss[1]).argmin()]; t = np.linspace(0, 1, 60)[:, None]; aus = np.array([math.cos(PH0), math.sin(PH0)]); m1 = fuss + aus * 26; zug = (1 - t) ** 2 * fuss + 2 * t * (1 - t) * m1 + t * t * ziel; print('Anschluss', ziel.round(), 'Länge', np.hypot(*np.diff(zug, axis=0).T).sum().round())
b = map_coordinates(h, [(zug[:, 1] + HALF) / CELL, (zug[:, 0] + HALF) / CELL], order=1); b = np.maximum(gf(np.interp(np.arange(60), [0, 6, 53, 59], [b[0], b[6], b[53], b[59]]) * .6 + b * .4, 6, mode='nearest'), 1.6); d, i = cKDTree(zug).query(np.c_[X.ravel(), Z.ravel()], distance_upper_bound=16); d = d.reshape(N, N); i = np.where(np.isfinite(d), i.reshape(N, N), 0); q = ss(9, 2.2, np.where(np.isfinite(d), d, 99)) * ss(R0 - 6, R0 + 1, rr); h = lerp(h, b[i], q); ma[..., 0] = np.maximum(ma[..., 0], (ss(2.2, 1.1, np.where(np.isfinite(d), d, 99)) * 200).astype('u1'))
W['pfade'].append(np.round(np.vstack([zug[::-1][::4], weg[::4]]), 1).tolist()); del W['_weg']
# ── Flüsse: Steine und Strömung (Potentialströmung um die Steine herum) ──
nass = h < -.25; mitte = edt(nass) * CELL; rand = np.maximum(np.abs(X), np.abs(Z)); breit = map_coordinates(mitte, np.indices((N, N)), order=0)
kern = nass & (rand < 1470); gross = edt(~(mitte > 26)) * CELL < 40; flussz = kern & ~gross; lab, nl = label(flussz); zahl = np.bincount(lab.ravel()); R = np.random.default_rng(5); fx = np.zeros((N, N)); fz = np.zeros((N, N)); schaum = np.zeros((N, N)); STEINE = []
br = [np.array([o[1], o[3]]) for o in W['obj'] if 'steg' in o[0] or 'brueck' in o[0] or 'bridge' in o[0]] + [np.array(p[:2]) for l in W['wege'] + W['pfade'] for p in l]; bt = cKDTree(np.array(br))
from scipy.sparse import coo_matrix; from scipy.sparse.linalg import spsolve
for c in range(1, nl + 1):
    if zahl[c] < 1400: continue
    M = lab == c; js, is_ = np.nonzero(M); laenge = max(np.ptp(js), np.ptp(is_)) * CELL
    if laenge < 60: continue
    kand = np.flatnonzero((mitte[js, is_] > 3.2) & (h[js, is_] > -9)); R.shuffle(kand); da = []
    for e in kand[:4000]:
        p = np.array([ax[is_[e]], ax[js[e]]]); s = R.uniform(.9, 2.3) * min(1, mitte[js[e], is_[e]] / 5)
        if all(np.hypot(*(p - q[:2])) > 7 + 3 * R.random() + q[2] * 2 for q in da) and bt.query(p)[0] > 9 and len(da) < laenge / 9: da.append((*p, s))
    fest = np.zeros((N, N), bool)
    for x, z, s in da: fest |= np.hypot(X - x, Z - z) < s * .95
    F = M & ~fest; nr = np.full((N, N), -1); js, is_ = np.nonzero(F); nr[js, is_] = np.arange(len(js)); see = rand[js, is_]; quelle = see <= np.partition(see, 25)[25] + 3; senke = see >= np.partition(see, -26)[-26] - 3
    if laenge > 200 and see.max() - see.min() < 120: xs = ax[is_]; quelle = xs <= xs.min() + 4; senke = xs >= xs.max() - 4
    I, J, V = [], [], []; diag = np.zeros(len(js))
    for a_, b_ in ((0, 1), (0, -1), (1, 0), (-1, 0)): m = nr[np.clip(js + a_, 0, N - 1), np.clip(is_ + b_, 0, N - 1)]; g = m >= 0; I.append(np.flatnonzero(g)); J.append(m[g]); V.append(-np.ones(g.sum())); diag += g
    fix = quelle | senke; diag[fix] = 1; I, J, V = map(np.concatenate, (I, J, V)); g = ~fix[I]; diag[diag == 0] = 1; L = coo_matrix((np.r_[V[g], diag], (np.r_[I[g], np.arange(len(js))], np.r_[J[g], np.arange(len(js))]))).tocsc(); phi = spsolve(L, np.where(quelle, 1., 0.)); B = np.full((N, N), np.nan); B[js, is_] = phi
    def abl(sh):
        p, q = np.roll(B, -1, sh), np.roll(B, 1, sh); return np.where(np.isfinite(p) & np.isfinite(q), (p - q) / 2, np.where(np.isfinite(p), p - B, np.where(np.isfinite(q), B - q, 0)))
    gx, gz = -abl(1)[js, is_], -abl(0)[js, is_]; v_ = np.hypot(gx, gz); m = np.median(v_[v_ > 0]) + 1e-12; k_ = np.minimum(1, 2.4 * m / (v_ + 1e-12)) / m * .42; fx[js, is_] = np.nan_to_num(gx * k_); fz[js, is_] = np.nan_to_num(gz * k_)
    for x, z, s in da:
        jj, ii = int(round((z + HALF) / CELL)), int(round((x + HALF) / CELL)); T_ = np.s_[max(jj - 9, 0):jj + 10, max(ii - 9, 0):ii + 10]; q = np.array([fx[T_].sum(), fz[T_].sum()]); q /= np.hypot(*q) + 1e-9; a_, b_ = X[T_] - x, Z[T_] - z; l = a_ * q[0] + b_ * q[1]; s_ = -a_ * q[1] + b_ * q[0]; e = np.hypot(a_, b_); fahne = np.exp(-(s_ / (s * .7 + .12 * np.maximum(l, 0))) ** 2) * ss(-.5, s, l) * np.exp(-np.maximum(l - s, 0) / 6); ring = np.exp(-((e - s * 1.05) / .9) ** 2) * np.where(l < 0, 1, .7); schaum[T_] = np.maximum(schaum[T_], np.maximum(fahne * .9, ring)); STEINE.append([round(x, 2), round(z, 2), round(s, 2), round(float(R.uniform(0, 6.28)), 2), int(R.integers(0, 3))])
    print('Fluss', c, 'Länge', round(laenge), 'Steine', len(da))
fx, fz = gf(fx, .7), gf(fz, .7); fl = np.clip(np.dstack([fx * .5 + .5, fz * .5 + .5, schaum]), 0, 1); Image.fromarray((fl * 255).round().astype('u1')).save(O + '/stroemung.png'); W['flusssteine'] = STEINE
W['koll'] = [k for k in W['koll'] if k[2] and math.hypot(k[0] - BX, k[1] - BZ) > R0 + 4] + [[x, z, round(s * .82, 2), 0, 0, 3.0] for x, z, s, _, _ in STEINE]
# ── Bewuchs folgt dem Boden ; auf nacktem Fels verschwindet er ──
dh = h - h0; gx = np.gradient(h, CELL, axis=1); gz = np.gradient(h, CELL, axis=0); nl_ = 1 / np.sqrt(1 + gx * gx + gz * gz); s_ = lambda F, x, z: map_coordinates(F, [(z + HALF) / CELL, (x + HALF) / CELL], order=1, mode='nearest')
def nach(a): x, z = a[:, 3], a[:, 11]; a[:, 7] += s_(dh, x, z).astype('f4'); fort = (np.hypot(x - BX, z - BZ) < R0 + 3) | (s_(gf(np.isfinite(d) & (d < 3) & (rr > R0), .7) * 1., x, z) > .3) | (s_(nl_, x, z) < .62) & (np.abs(s_(dh, x, z)) > .5) | (s_(h, x, z) < .05) & (s_(h0, x, z) > .3); a[fort, 7] = -400; return int(fort.sum())
a = np.fromfile(A + '/bewuchs.bin', '<f4').reshape(-1, 12); print('Bewuchs fort', nach(a), 'von', len(a)); a.tofile(O + '/bewuchs.bin'); a = np.fromfile(A + '/fern.bin', '<f4').reshape(-1, 16); nach(a); a.tofile(O + '/fern.bin')
roh = open(A + '/stamm.bin', 'rb').read(); M8 = int(2 * HALF / 8); kopf = (M8 * M8 + 1) * 4; st = np.frombuffer(roh[kopf:], '<f4').reshape(-1, 3).copy(); st[(np.hypot(st[:, 0] - BX, st[:, 1] - BZ) < R0 + 3) | (cKDTree(zug).query(st[:, :2])[0] < 3) | (s_(nl_, st[:, 0], st[:, 1]) < .62) & (np.abs(s_(dh, st[:, 0], st[:, 1])) > .5), 2] = 0; open(O + '/stamm.bin', 'wb').write(roh[:kopf] + st.tobytes())
b8 = lambda q: np.clip(np.round(q * 255), 0, 255).astype('u1'); neu = np.abs(gf(np.abs(dh), 2)) > .01; q = np.dstack([b8(-gx * nl_ * .5 + .5), b8(-gz * nl_ * .5 + .5), b8(np.clip(.5 + (h - gf(h, 7)) * .05, 0, 1))]); no[..., :3] = np.where(neu[..., None], q, no[..., :3])
h.astype('<f4').tofile(O + '/hoehe.bin'); ma.tofile(O + '/maske.bin'); no[rr < R0 + 2, 3] = 0; no.tofile(O + '/normal.bin'); W['himmelstieg'] = stadt; json.dump(W, open(O + '/welt.json', 'w'), separators=(',', ':'), ensure_ascii=False)
# ── Karte: nur die geänderten Stellen nachschattieren ──
K = np.asarray(Image.open(A + '/karte.webp').convert('RGB').resize((N, N))).astype(float); def_ = lambda H: (lambda a, b: 1.0 / np.sqrt(1 + 2.2 * (a * a + b * b)) * (1 + .74 * a + .89 * b))(np.gradient(gf(H, .8), CELL, axis=1), np.gradient(gf(H, .8), CELL, axis=0)); K *= np.where(neu, np.clip(def_(h), .25, 1.6) / np.clip(def_(h0), .25, 1.6), 1).clip(.4, 1.7)[..., None]; q = (strasse & (rr < R0 + 1))[..., None]; K = np.where(q, [215, 180, 130], K); K = lerp(K, np.array([205., 175, 125]), (ss(2.4, 1.2, np.where(np.isfinite(d), d, 99)) * .9)[..., None]); Image.fromarray(K.clip(0, 255).astype('u1')).save(O + '/karte.webp', quality=84, method=6)
# ── Ferngebirge: Ring um die Welt, wird zum Horizont hin höher ──
nu, nv = 520, 22; a = np.linspace(0, math.tau, nu + 1); t = np.linspace(0, 1, nv + 1); Q, T = np.meshgrid(a, t); D = 2050 + 1500 * T ** 1.15; gx_, gz_ = np.cos(Q) * D, np.sin(Q) * D; qx, qz = falten(gx_, gz_, 900., 260., 171); zone = .72 + .5 * ss(.2, -.6, np.sin(Q)) + .25 * noise(gx_, gz_, 1300., 190); Y = grat(qx, qz, 820., 151, 6) * (150 + 640 * T) * zone * ss(0, .22, T) * (1 - .55 * ss(.86, 1, T)) - 30
P = np.stack([gx_, Y, gz_], -1); da = np.roll(P[:, :-1], -1, 1) - np.roll(P[:, :-1], 1, 1); da = np.concatenate([da, da[:, :1]], 1); db = np.gradient(P, axis=0); NN = np.cross(db, da); NN /= np.linalg.norm(NN, axis=-1, keepdims=True); NN *= np.sign(NN[..., 1:2]); i = (np.arange(nv)[:, None] * (nu + 1) + np.arange(nu)[None]).ravel(); F = np.concatenate([np.c_[i, i + 1, i + nu + 2], np.c_[i, i + nu + 2, i + nu + 1]]); pv = P.reshape(-1, 3); g = np.cross(pv[F[:, 1]] - pv[F[:, 0]], pv[F[:, 2]] - pv[F[:, 0]])[:, 1] < 0; F[g] = F[g][:, ::-1]
F = F[:, ::-1]; teile = [np.ascontiguousarray(pv, '<f4'), np.ascontiguousarray(NN.reshape(-1, 3), '<f4'), np.ascontiguousarray(F.ravel(), '<u4')]; bu = b''.join(x.tobytes() for x in teile); o = np.cumsum([0] + [x.nbytes for x in teile]); open(O + '/gebirge.bin', 'wb').write(bu)
json.dump(dict(asset=dict(version='2.0', extras=dict(stand=zlib.crc32(bu))), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name='gebirge')], meshes=[dict(name='gebirge', primitives=[dict(attributes=dict(POSITION=0, NORMAL=1), indices=2)])], buffers=[dict(uri='gebirge.bin', byteLength=len(bu))], bufferViews=[dict(buffer=0, byteOffset=int(o[i]), byteLength=teile[i].nbytes) for i in range(3)], accessors=[dict(bufferView=0, componentType=5126, count=len(pv), type='VEC3', min=[float(v) for v in teile[0].min(0)], max=[float(v) for v in teile[0].max(0)]), dict(bufferView=1, componentType=5126, count=len(pv), type='VEC3'), dict(bufferView=2, componentType=5125, count=F.size, type='SCALAR')]), open(O + '/gebirge.gltf', 'w')); print('Ferngebirge', len(F), 'Dreiecke, höchster Gipfel', Y.max().round())
