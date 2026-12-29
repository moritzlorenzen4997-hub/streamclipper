"""Kleiner Strahlenmarschierer: rendert Symbole aus Abstandsfunktionen mit Metall, Leder, Glas und Glut. Nur numpy."""
import numpy as np
from PIL import Image

def norm(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def mix(a, b, t): return a + (b - a) * t
def glatt(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
C = lambda *c: np.array(c, float)
# ── Rauschen ──
_T = np.random.RandomState(7).rand(64, 64, 64).astype(np.float32)
def rausch(p, s=1.0):
    q = np.asarray(p) * s + 100.37; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2])
                r = r + w * _T[(i[..., 0] + a) & 63, (i[..., 1] + b) & 63, (i[..., 2] + c) & 63]
    return r
def fbm(p, s=1.0, o=4):
    r = 0; g = 0.5; t = 0
    for k in range(o): r = r + rausch(p, s * 2 ** k) * g; t += g; g *= 0.5
    return r / t
def zellen(p, s=1.0, seed=3):
    """Abstand zum nächsten und zweitnächsten Zellpunkt"""
    q = p * s; i = np.floor(q).astype(int); d1 = np.full(q.shape[:-1], 9.0); d2 = d1.copy()
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                k = i + [a, b, c]; h = np.stack([_T[(k[..., 0] + 11 * n + seed) & 63, (k[..., 1] + 23 * n) & 63, (k[..., 2] + 37 * n) & 63] for n in (0, 1, 2)], -1); d = np.linalg.norm(k + h - q, axis=-1)
                d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
    return d1, d2
# ── Formen: Funktionen p -> Abstand ──
def rot(ax, a):
    c, s = np.cos(a), np.sin(a); return {'x': np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), 'y': np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), 'z': np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[ax]
def lage(f, t=(0, 0, 0), *r, s=1.0):
    R = np.eye(3)
    for ax, a in r: R = rot(ax, a) @ R
    t = np.array(t, float); return lambda p: f(((p - t) @ R) / s) * s
kugel = lambda r: lambda p: np.linalg.norm(p, axis=-1) - r
def ellip(*r): r = np.array(r, float); return lambda p: (lambda k0, k1: k0 * (k0 - 1) / np.maximum(k1, 1e-6))(np.linalg.norm(p / r, axis=-1), np.linalg.norm(p / r ** 2, axis=-1))
def kasten(b, r=0.02): b = np.array(b, float) - r; return lambda p: (lambda q: np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r)(np.abs(p) - b)
def ring(R, r): return lambda p: np.hypot(np.hypot(p[..., 0], p[..., 2]) - R, p[..., 1]) - r
def zyl(R, h, r=0.01): return lambda p: (lambda a, b: np.minimum(np.maximum(a, b), 0) + np.hypot(np.maximum(a, 0), np.maximum(b, 0)) - r)(np.hypot(p[..., 0], p[..., 2]) - R + r, np.abs(p[..., 1]) - h + r)
def kapsel(a, b, r1, r2=None):
    a, b = np.array(a, float), np.array(b, float); r2 = r1 if r2 is None else r2; ba = b - a; l = ba @ ba
    def f(p): h = np.clip(((p - a) @ ba) / l, 0, 1); return (np.linalg.norm(p - a - h[..., None] * ba, axis=-1) - mix(r1, r2, h)) * 0.9
    return f
def pfad(pts, r):
    """Schlauch entlang von Punkten; r Zahl oder Liste"""
    pts = [np.array(q, float) for q in pts]; r = r if hasattr(r, '__len__') else [r] * len(pts); k = [kapsel(pts[i], pts[i + 1], r[i], r[i + 1]) for i in range(len(pts) - 1)]; return lambda p: np.min([f(p) for f in k], 0)
def vieleck(pts, h, r=0.01, wolb=0.0):
    """ausgezogenes Vieleck in der xy-Ebene, halbe Dicke h, wolb verjüngt zum Rand"""
    v = np.array(pts, float)
    def f(p):
        q = p[..., :2]; d = np.full(q.shape[:-1], 1e9); s = np.ones(q.shape[:-1]); n = len(v)
        for i in range(n):
            j = i - 1; e = v[j] - v[i]; w = q - v[i]; b = w - np.clip((w @ e) / (e @ e), 0, 1)[..., None] * e; d = np.minimum(d, (b ** 2).sum(-1)); c = np.stack([q[..., 1] >= v[i][1], q[..., 1] < v[j][1], e[0] * w[..., 1] > e[1] * w[..., 0]]); s = np.where(c.all(0) | (~c).all(0), -s, s)
        d = s * np.sqrt(d); g = h if wolb == 0 else np.minimum(h, np.maximum(-d, 0) * wolb); z = np.abs(p[..., 2]) - g
        return (np.minimum(np.maximum(d, z), 0) + np.hypot(np.maximum(d, 0), np.maximum(z, 0)) - r) * (1.0 if wolb == 0 else 0.75)
    return f
def dreh(prof, r=0.0):
    """Drehkörper um y aus Profilpunkten (Radius, Höhe)"""
    g = vieleck(prof, 9.0, 0.0); return lambda p: g(np.stack([np.hypot(p[..., 0], p[..., 2]), p[..., 1], np.zeros(p.shape[:-1])], -1)) - r
def kristall(h, r, n=6, spitz=0.35):
    w = [np.array([np.cos(i * 2 * np.pi / n), 0, np.sin(i * 2 * np.pi / n)]) for i in range(n)]; k = r / spitz / h
    def f(p): s = np.max([p @ v for v in w], 0); return np.maximum(np.maximum(s - r, -p[..., 1] - h), (s + (p[..., 1] - h) * r / (h * spitz * 2)) / np.hypot(1, r / (h * spitz * 2)))
    return f
def ver(*f): return lambda p: np.min([g(p) for g in f], 0)
def weich(k, *f):
    def g(p):
        d = f[0](p)
        for q in f[1:]: e = q(p); h = np.clip(0.5 + 0.5 * (e - d) / k, 0, 1); d = mix(e, d, h) - k * h * (1 - h)
        return d
    return g
def ohne(a, *b): return lambda p: np.maximum(a(p), -np.min([g(p) for g in b], 0))
def schnitt(*f): return lambda p: np.max([g(p) for g in f], 0)
def hohl(f, d): return lambda p: np.abs(f(p)) - d
def halb(n, d): n = norm(np.array(n, float)); return lambda p: p @ n - d
def beule(f, amp, s, o=3): return lambda p: f(p) + (fbm(p, s, o) - 0.5) * amp

# ── Licht ──
SCHL = norm(C(-0.55, 0.75, 0.62)); RAND = norm(C(0.85, 0.35, -0.35)); FUELL = norm(C(0.7, -0.3, 0.6))
def himmel(d, rau):
    y = d[..., 1:2]; k = 0.08 + rau * 0.9
    g = mix(C(0.10, 0.075, 0.06), C(0.36, 0.40, 0.52), glatt(-0.35 - k * .6, 0.45 + k * .6, y)); a = (d @ SCHL)[..., None]; b = (d @ RAND)[..., None]
    g = g + C(3.0, 2.7, 2.3) * glatt(0.93 - k * .75, 0.97 + k * .15, a) * (1 - .80 * rau) + C(0.8, 1.05, 1.6) * glatt(0.86 - k * .75, 0.96 + k * .2, b) * (1 - .8 * rau)
    s = glatt(0.10 + k * .3, 0.0, np.abs(d[..., 0:1] * .8 + d[..., 1:2] * .5 - .35)); return g + C(.55, .52, .5) * s * (1 - rau) ** 2
def beleuchte(n, v, alb, met, rau, ao=1.0, sch=1.0, glut=0.0, durch=0.0):
    met = np.broadcast_to(np.asarray(met, float), n.shape[:-1])[..., None]; rau = np.broadcast_to(np.asarray(rau, float), n.shape[:-1])[..., None]; ao = np.broadcast_to(np.asarray(ao, float), n.shape[:-1])[..., None]; sch = np.broadcast_to(np.asarray(sch, float), n.shape[:-1])[..., None]
    nv = np.clip((n * v).sum(-1, keepdims=True), 0.02, 1); f0 = mix(C(.04, .04, .04), alb, met); r = 2 * nv * n - v; fr = f0 + (np.maximum(1 - rau, f0) - f0) * (1 - nv) ** 5; o = 0
    for L, c in ((SCHL, C(2.5, 2.3, 2.0) * 1.0), (RAND, C(.6, .85, 1.35)), (FUELL, C(.32, .24, .18))):
        nl = np.clip((n @ L)[..., None], 0, 1) * (sch if L is SCHL else 1); h = norm(v + L); nh = np.clip((n * h).sum(-1, keepdims=True), 0, 1); a = np.maximum(rau, .12) ** 2; D = a * a / (np.pi * (nh * nh * (a * a - 1) + 1) ** 2); o = o + c * nl * (alb * (1 - met) * .75 + np.minimum(D * f0 * .28 / np.maximum(nv, .3), 3.0))
        if np.any(durch): o = o + c * alb * durch * np.clip(-(n @ L)[..., None] * .5 + .5, 0, 1) * .6
    o = o + alb * (1 - met) * mix(C(.16, .13, .13), C(.42, .46, .56), n[..., 1:2] * .5 + .5) * ao
    return o + himmel(r, rau) * fr * mix(ao, 1, .25) * mix(sch, 1, .5) + glut
def tonwert(c): c = np.maximum(c, 0) * .92; return np.clip((c * (2.51 * c + .03)) / (c * (2.43 * c + .59) + .14), 0, 1) ** (1 / 1.12)

# Stoff: dict(f=Form, c=Farbe oder fn(p,n), m=Metall, r=Rauheit, b=[Stärke, Maß], bf=eigene Beulfunktion, g=Glut fn oder Farbe, d=Durchscheinen, glas=Deckkraft)
def zeichne(teile, px=384, blick=(0.35, 0.45), weit=1.12, dreh=0.0, schatten=True):
    """-> RGBA-Feld (vorvervielfacht nicht), 0..1. blick = Neigung, Drehung"""
    R = rot('y', blick[1]) @ rot('x', -blick[0]) @ rot('z', dreh); y, x = np.mgrid[0:px, 0:px]; u = ((x + .5) / px * 2 - 1) * weit; w = -((y + .5) / px * 2 - 1) * weit
    o = (np.stack([u, w, np.full_like(u, 3.0)], -1).reshape(-1, 3)) @ R.T; d = R @ C(0, 0, -1.0); v = -d; n_ = len(o)
    def alle(p, auch_glas=False): return np.stack([t['f'](p) if (auch_glas or not t.get('glas')) else np.full(len(p), 9.0) for t in teile])
    def marsch(mitglas):
        t = np.zeros(n_); an = np.arange(n_); treffer = np.zeros(n_, bool)
        for _ in range(110):
            if not len(an): break
            e = alle(o[an] + d * t[an, None], mitglas).min(0); t[an] += np.maximum(e, 0.0008) * .82; tr = e < .0018; treffer[an[tr]] = True; an = an[~tr & (t[an] < 6)]
        return t, treffer
    def farbe(t, tr, mitglas):
        k = np.where(tr)[0]; p = o[k] + d * t[k, None]; D = alle(p, mitglas); m = D.argmin(0); aus = np.zeros((n_, 3)); al = np.zeros(n_)
        for i, s in enumerate(teile):
            q = m == i
            if not q.any(): continue
            P = p[q]; amp, sc = s.get('b', (0, 1)); bf = s.get('bf'); f = lambda x: s['f'](x) + ((fbm(x, sc, 3) - .5) * amp if amp else 0) + (bf(x) if bf else 0); e = .004
            n = norm(np.stack([f(P + a) - f(P - a) for a in np.eye(3) * e], -1)); n = np.where(((n @ v) < 0)[:, None], norm(n - 1.02 * (n @ v)[:, None] * v), n)
            ao = np.ones(len(P))
            for h in (.05, .12, .24): ao -= np.clip(h - alle(P + n * h).min(0), 0, h) * (1.5 / h) * .22
            sh = np.ones(len(P))
            if schatten:
                Ls = R @ SCHL; tt = np.full(len(P), .04)
                for _ in range(22): e2 = alle(P + n * .01 + Ls * tt[:, None]).min(0); sh = np.minimum(sh, np.clip(9 * e2 / tt, 0, 1)); tt += np.clip(e2, .015, .15)
            c = s['c'](P, n) if callable(s['c']) else np.broadcast_to(np.array(s['c'], float), P.shape); val = lambda z: z(P, n) if callable(z) else z
            nb = n @ R; vb = np.broadcast_to(C(0, 0, 1.0), nb.shape); L = beleuchte(nb, vb, c, val(s.get('m', 0)), np.clip(val(s.get('r', .7)), .05, 1), np.clip(ao, .15, 1), mix(.25, 1, sh), val(s.get('g', 0.0)), s.get('d', 0)); aus[k[q]] = L
            if s.get('glas'): al[k[q]] = np.clip(s['glas'] + (1 - np.clip(n @ v, 0, 1)) ** 2.2 * .75 + np.clip(L.max(-1) - .75, 0, 1), 0, 1)
            else: al[k[q]] = 1
        return aus, al
    t, tr = marsch(False); c, a = farbe(t, tr, False)
    if any(s.get('glas') for s in teile):
        t2, tr2 = marsch(True); vor = tr2 & (t2 < t - .003); c2, a2 = farbe(t2, vor, True); c = np.where(vor[:, None], c2 * a2[:, None] + c * a[:, None] * (1 - a2[:, None]), c * a[:, None]); a = np.where(vor, a2 + a * (1 - a2), a); c = c / np.maximum(a, 1e-4)[:, None]
    return np.dstack([tonwert(c).reshape(px, px, 3), a.reshape(px, px)])
def klein(b, px):
    """vorvervielfacht verkleinern"""
    q = b.copy(); q[..., :3] *= q[..., 3:]; k = b.shape[0] // px
    if k * px == b.shape[0]: q = q.reshape(px, k, px, k, 4).mean((1, 3))
    else: q = np.dstack([np.asarray(Image.fromarray(q[..., i].astype(np.float32)).resize((px, px), Image.LANCZOS)) for i in range(4)])
    q[..., :3] /= np.maximum(q[..., 3:], 1e-4); return np.clip(q, 0, 1)
def bild(b): return Image.fromarray((np.clip(b, 0, 1) * 255 + .5).astype('uint8'), 'RGBA')
