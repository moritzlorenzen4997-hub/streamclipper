"""Bauteile für Blumenmeer und Naturgewalten: Mauerzüge mit runden Ecken und Böschung, Bögen, Ziegel- und Plattendächer, Ranken.
Alle Funktionen nehmen das Bau-Objekt s als erstes. Seitenlauf wie in haeuser.py: vorn nach +x, rechts nach -z, hinten nach -x, links nach +z"""
import math, numpy as np
HOLZ, PUTZ, REET, STEIN, BRETT, SCHINDEL, GLAS, LEINEN, ZIEGEL, SCHIEFER = range(10); KA = [1.25, 2.6, 1.4, 1.8, 1.6, 1.7, 1.0, .8, 1.6, 1.8]
O = np.array([0., 1, 0]); X, Z, NX, NZ = (1, 0, 0), (0, 0, 1), (-1, 0, 0), (0, 0, -1); EISEN = (.115, .11, .115); EINS = (1, 1, 1)
v3 = lambda *a: np.array(a, float)
def einheit(v): v = np.asarray(v, float); return v / max(1e-9, np.linalg.norm(v))
def rein(s, ton, bild=PUTZ): return np.asarray(ton, float) / np.asarray(s.ton[bild], float)          # Ton unabhängig von der Hausfarbe
def quer(n): return np.cross(O, np.asarray(n, float))
def gi(s, f, nu, nv, bild, gn=None, **k):
    """gitter mit fester Teilung gn für die leichte Fassung"""
    if s.grob: a, b = gn or (max(1, nu // 4), max(1, nv // 4)); p, q = (2, 2.3) if bild in (REET, LEINEN) else (3.5, 3.5); nu, nv = a * p - .01, b * q - .01
    s.gitter(f, nu, nv, bild, **k)
# ── Mauerzüge ──
def _dicht(s, P, nah, fern):
    """Zwischenpunkte auf langen Geraden"""
    o = [P[0]]; m = fern if s.grob else nah
    for a, b in zip(P[:-1], P[1:]): k = max(1, round(np.linalg.norm(b - a) / m)); o += [a + (b - a) * i / k for i in range(1, k + 1)]
    return np.array(o)
def rechteck(s, x0, x1, z0, z1, r=.25, nah=.45, fern=2.2):
    k = (1 if r < .7 else 2) if s.grob else 4; P = []
    for cx, cz, w in ((x1 - r, z1 - r, 0), (x1 - r, z0 + r, 1), (x0 + r, z0 + r, 2), (x0 + r, z1 - r, 3)): P += [(cx + r * math.sin((w + i / k) * math.pi / 2), cz + r * math.cos((w + i / k) * math.pi / 2)) for i in range(k + 1)]
    return _dicht(s, np.array([P[-1]] + P, float), nah, fern)
def kreis(s, x, z, r, w0=0.0, w1=math.tau, rz=None):
    k = max(3, round((w1 - w0) / math.tau * (16 if s.grob else min(48, max(20, r * 13))))); w = np.linspace(w0, w1, k + 1); return np.c_[x + r * np.sin(w), z + (rz or r) * np.cos(w)]
def zug(s, P, y0, y1, bild=PUTZ, ton=None, boe=0.0, aus=0.0, rau=0.0, tonf=None, nv=None):
    """Mauer über dem Grundriss P; boe = Böschung (unten weiter draußen), rau = Unebenheit"""
    P = np.asarray(P, float); n = len(P) - 1; H = y1 - y0; d = np.gradient(P, axis=0); zu = np.allclose(P[0], P[-1])
    if zu: d[0] = d[-1] = P[1] - P[-2]
    d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); N = np.c_[-d[:, 1], d[:, 0]]; l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; i = np.arange(n + 1.); K = KA[bild]
    def f(u, v):
        t = u * n; x, z, a, b = (np.interp(t, i, q) for q in (P[:, 0], P[:, 1], N[:, 0], N[:, 1])); L = np.interp(t, i, l); w = aus + boe * (1 - v) ** 1.25
        if rau and not s.grob: w = w + rau * np.sin(L * 4.7 + v * H * 2.1 + s.ph[3]) * np.sin(v * H * 5.3 + L * 1.3 + s.ph[4]) * np.clip(4 * u * (1 - u) * 40, 0, 1)
        return np.stack([x + a * w, y0 + v * H, z + b * w], -1)
    nv = nv or max(1, round(H / (.42))); gi(s, f, n, nv, bild, (n, 1 if H < 2.6 else 2 if H < 5.5 else 3), ton=ton, uv=lambda u, v, Q: np.c_[np.interp(u * n, i, l) / K + s.ph[6], -Q[:, 1] / K], tonf=tonf or (s.putzton(y0, y1) if bild == PUTZ else sockelton(s) if bild == STEIN else None))
def sockelton(s): return lambda u, v, P: (1 - .34 * np.exp(-np.clip(P[:, 1], 0, 99) * 1.9) + s.wind(P, 1.6) * .06)[:, None] * np.array([1, 1.01, .97])
def russton(s, y, k=.35):
    """nach oben hin verrußt"""
    f = sockelton(s); return lambda u, v, P: f(u, v, P) * (1 - k * np.clip((P[:, 1] - y + 1.6) / 1.6, 0, 1) * (.75 + .25 * s.wind(P, 2.1)))[:, None]
def deckel(s, P, y, bild=STEIN, ton=None, aus=0.0, unten=False):
    """waagrechte Fläche über dem Grundriss"""
    P = np.asarray(P, float); m = P[:-1].mean(0); n = len(P) - 1; i = np.arange(n + 1.); f = lambda u, v: np.stack([m[0] + (np.interp(u * n, i, P[:, 0]) - m[0]) * (1 - v), np.full(len(u), float(y)), m[1] + (np.interp(u * n, i, P[:, 1]) - m[1]) * (1 - v)], -1); gi(s, f, n, 3, bild, (n, 1), ton=ton, aussen=-O if unten else O, uv=lambda u, v, Q: Q[:, [0, 2]] / KA[bild])
def platte(s, m, q, l, t, d, bild=STEIN, ton=None, fase=.03): s.quader(m, q, O, (l / 2, d / 2, t / 2), bild, ton if ton is not None else s.zufall(.08), fase, .008)
def ecksteine(s, x0, x1, z0, z1, y1, boe=0.0, g=(.36, .22), hh=(.24, .36), ton=1.0):
    """große Quader an den vier Ecken einer geböschten Mauer"""
    if s.grob: return
    for x, z, a, b in ((x0, z0, -1, -1), (x1, z0, 1, -1), (x0, z1, -1, 1), (x1, z1, 1, 1)):
        y = -.15; i = s.r.randrange(2)
        while y < y1 - .1:
            h = min(s.r.uniform(*hh), y1 - y); w = boe * max(0, 1 - max(0, y + h / 2) / max(y1, .1)) ** 1.25; l = g if i % 2 else g[::-1]; l = [k * s.r.uniform(.9, 1.15) for k in l]; s.quader((x + a * (w + .045 - l[0]), y + h / 2, z + b * (w + .045 - l[1])), X, O, (l[0], h / 2 - .006, l[1]), STEIN, s.zufall(.13) * ton, .035, .014); y += h; i += 1
def findlinge(s, a, b, n, y0, y1, k, boe=0.0, ton=1.0, H=None, frei=()):
    """einzelne vorstehende Steine in der Wandfläche"""
    if s.grob: return
    a, b, n = v3(a[0], 0, a[1]), v3(b[0], 0, b[1]), np.asarray(n, float); q = einheit(b - a)
    for _ in range(k):
        t = s.r.uniform(.07, .93); y = s.r.uniform(y0, y1)
        if any(abs(t - f) * np.linalg.norm(b - a) < 1.0 for f in frei): continue          # Tür und Fenster frei lassen
        w = boe * max(0, 1 - y / (H or y1)) ** 1.25; s.quader(a + (b - a) * t + n * (w - .02) + O * y, q + O * s.r.gauss(0, .05), O, (s.r.uniform(.14, .27), s.r.uniform(.08, .13), .085), STEIN, s.zufall(.18) * ton, .04, .016)
def strebe(s, m, n, b, t0, t1, h, unten=-2.0, ton=None):
    """Strebepfeiler: unten t0 tief, oben t1, schräge Abdeckplatte"""
    m = v3(m[0], 0, m[1]); n = np.asarray(n, float); q = quer(n); ton = ton if ton is not None else EINS; tf = sockelton(s); T = lambda y: t1 + (t0 - t1) * (1 - y / h) if y > 0 else t0
    for y0, y1 in ((unten, 0), (0, h)):
        a, c = T(y0), T(y1); P = lambda k, t, y: m + q * k * b / 2 + n * t + O * y
        for F, au in (([P(-1, a, y0), P(1, a, y0), P(1, c, y1), P(-1, c, y1)], n), ([P(1, a, y0), P(1, -.2, y0), P(1, -.2, y1), P(1, c, y1)], q), ([P(-1, -.2, y0), P(-1, a, y0), P(-1, c, y1), P(-1, -.2, y1)], -q)): d = einheit(F[1] - F[0]); s.feld(F, STEIN, .45, ton, au, tf, uv=lambda u, v, Q, d=d: np.c_[(Q @ d) / 1.8 + .37, -Q[:, 1] / 1.8])
    s.quader(m + n * t1 * .5 + O * (h + .05), einheit(n - O * .45), O, (t1 * .62 + .12, .06, b / 2 + .07), STEIN, s.zufall(.06) * .9, .03, .01)
    if not s.grob:
        y = -.1; i = 0
        while y < h - .12:
            hh = s.r.uniform(.24, .36); hh = min(hh, h - y); l = b * (.30 if i % 2 else .42)
            for k in (-1, 1): s.quader(m + q * k * (b / 2 + .025 - l / 2) + n * (T(y + hh / 2) - .15) + O * (y + hh / 2), q, O, (l / 2, hh / 2 - .007, .19), STEIN, s.zufall(.14) * ton, .035, .014)
            y += hh; i += 1
# ── Bögen, Fenster, Türen ──
def _bogen(w, h, st, k):
    """Linie der Öffnung (x, y) mit Auswärtsrichtung; st = Stich des Bogens"""
    st = max(st, .01); r = (w * w / 4 + st * st) / (2 * st); a = math.asin(min(1, w / 2 / r)); a = a if st <= w / 2 else math.pi - a; t = np.linspace(-a, a, k + 1); B = np.c_[r * np.sin(t), h - r + r * np.cos(t)]; D = np.c_[np.sin(t), np.cos(t)]; return np.r_[[[-w / 2, 0]], B, [[w / 2, 0]]], np.r_[[[-1, 0]], D, [[1, 0]]], r
def rahmen(s, m, n, w, h, b=.16, t=.12, bild=PUTZ, ton=None, st=None, innen=.0):
    """Leibung und Rahmen um eine Bogenöffnung, m = Mitte der Schwelle auf der Wand; schließt auch das Eck zwischen Kämpfer und Bogen"""
    m, n = np.asarray(m, float), np.asarray(n, float); q = quer(n); st = w / 2 if st is None else st; P, D, r = _bogen(w, h, st, 4 if s.grob else 10); D = D.copy(); D[0] = D[1] * [1, 0]; D[-1] = D[-2] * [1, 0]; D = np.array([einheit(d) for d in D]); k = len(P); ton = ton if ton is not None else s.zufall(.05); A = P + D * b; ton = rein(s, ton) if bild == PUTZ else ton; A[0, 1] = A[-1, 1] = 0; l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    R = lambda Q, d: m + np.outer(Q[:, 0], q) + np.outer(Q[:, 1], O) + n * d; Di = np.outer(D[:, 0], q) + np.outer(D[:, 1], O); F = np.concatenate([[[2 * i, 2 * i + 1, 2 * i + 3], [2 * i, 2 * i + 3, 2 * i + 2]] for i in range(k - 1)]); K = KA[bild]; o = s.g.random(2) * 3
    for p0, p1, N, u in ((R(P, t), R(A, t), np.tile(n, (k, 1)), b), (R(P, innen), R(P, t), -Di, t), (R(A, -.02), R(A, t), Di, t)):
        if s.grob and u == t and N[0] @ Di[0] < 0: continue
        Q = np.stack([p0, p1], 1).reshape(-1, 3); NN = np.repeat(N, 2, 0); s.dazu(Q, NN, np.stack([np.repeat(l, 2) / K, np.tile([0, u / K], k)], 1) + o, s.richt(Q, NN, F), bild, ton)
def bogenfeld(s, m, n, w, h, bild, st=None, ton=None, leucht=0.0, uv=None, halb=0, nu=None, aussen=None, q=None):
    """gefüllte Bogenfläche; halb = -1/1: nur die Hälfte, m am Angelpunkt, q zeigt zum freien Ende"""
    m, n = np.asarray(m, float), np.asarray(n, float); st = w / 2 if st is None else st; r = (w * w / 4 + st * st) / (2 * max(st, .01)); q = quer(n) if q is None else np.asarray(q, float); top = lambda x: h - r + np.sqrt(np.maximum(r * r - x * x, 0))
    if halb: f = lambda u, v: m + np.outer(u * w / 2, q) + np.outer(v * top((1 - u) * w / 2), O)
    else: f = lambda u, v: m + np.outer((u - .5) * w, q) + np.outer(v * top((u - .5) * w), O)
    gi(s, f, 6 if halb else 10, 1 if h < 1.6 else 3, bild, (2, 1) if halb else (4, 1), aussen=n if aussen is None else aussen, ton=ton, leucht=leucht, uv=uv or (lambda u, v, P: np.c_[(P @ q) / KA[bild] + .13, -P[:, 1] / KA[bild]]))
def bogenfenster(s, m, n, w=.72, h=1.12, laden=(.55, 1.15, 1.25), st=None, rahm=(1.12, 1.10, 1.04), blumen=0, licht=1.0, steinig=False):
    """Bogenfenster mit Leibung, Sprossen, farbigen Bogenläden und Blumenkasten; m = Mitte der Öffnung"""
    m, n = np.asarray(m, float), np.asarray(n, float); q = quer(n); u0 = m - O * h / 2; st = w / 2 if st is None else st
    bogenfeld(s, u0 + n * .02, n, w, h, GLAS, st, leucht=licht, uv=lambda u, v, P: np.c_[u * .5, 1 - v * .8]); rahmen(s, u0, n, w, h, .13, .11, STEIN if steinig else PUTZ, rahm, st)
    s.balken(u0 + n * .045, u0 + n * .045 + O * h, .045, .05, n, ton=(.8, .75, .7), ohne='hinten'); s.balken(u0 + n * .045 - q * w / 2 + O * (h - st), u0 + n * .045 + q * w / 2 + O * (h - st), .045, .05, n, ton=(.8, .75, .7)); s.quader(u0 + n * .09 - O * .045, q, O, (w / 2 + .20, .05, .13), STEIN if steinig else PUTZ, rein(s, rahm) * .96 if not steinig else rahm, .02, .004)
    if np.any(laden):
        for sg in (-1, 1):
            a = 0.10 if s.grob else s.r.uniform(.08, .30); d = q * sg * math.cos(a) + n * math.sin(a); c = u0 + q * sg * (w / 2 + .15) + n * .12; nn = einheit(n * math.cos(a) - q * sg * math.sin(a)); t = np.array(laden) * s.zufall(.07); LL = lambda k, g: _laden(s, c + nn * k, d, g, w, h, st, t)
            LL(.022, nn)
            if not s.grob:
                LL(-.022, -nn)
                for y in (.16, .55): s.quader(c + d * w * .25 + O * h * y + nn * .034, d, O, (w * .235, .035, .014), BRETT, t * .82, .006)
                s.quader(c + d * w * .487 + O * h * .5 , O, d, (h * .49, .012, .024), BRETT, t * .8, .004)
    if blumen: kasten(s, u0 + n * .24 - O * .12, q, n, w + .1, blumen)
def _laden(s, c, d, nn, w, h, st, t): bogenfeld(s, c, nn, w, h - .02, BRETT, st, t, halb=1, q=d)
def kasten(s, c, q, n, l, art=2):
    c = np.asarray(c, float); s.quader(c, q, O, (l / 2, .09, .11), BRETT, s.zufall(), .012)
    for i in range(round(l * 13)): p = c + np.asarray(q) * s.r.uniform(-l / 2, l / 2) + np.asarray(n) * s.r.uniform(-.06, .09) + O * .06; s.halm(p, p + O * s.r.uniform(.18, .32) + np.asarray(q) * s.r.uniform(-.07, .07) + np.asarray(n) * s.r.uniform(-.02, .14), np.asarray(q) * .15, art if art < 4 else 2 + i % 2, EINS)
def treppe(s, m, n, w, hoch, k=2, ton=1.08, tief=.34, bild=STEIN):
    """Stufen vor einer Schwelle in Höhe hoch"""
    m, n = np.asarray(m, float), np.asarray(n, float); q = quer(n)
    for i in range(k): hh = hoch * (k - i) / k; t = tief * (i + 1); s.quader(v3(m[0], hh / 2 - .2, m[2]) + n * (t / 2 - .1), q, O, (w / 2 + i * .14, hh / 2 + .2, t / 2 + .1), bild, s.zufall(.06) * ton, .035, .01)
def bogentuer(s, m, n, w=1.08, h=2.2, farbe=(.55, 1.15, 1.25), hoch=0.0, stufen=2, licht=True, rahm=(1.12, 1.10, 1.04), steinig=False):
    """Rundbogentür mit Bandeisen; m auf der Wand in Schwellenhöhe"""
    m, n = np.asarray(m, float), np.asarray(n, float); q = quer(n); t = np.array(farbe) * s.zufall(.05); bogenfeld(s, m + n * .03, n, w, h, BRETT, ton=t, leucht=0); rahmen(s, m, n, w, h, .21, .15, STEIN if steinig else PUTZ, rahm)
    s.quader(m + n * .05 + O * h * .49, O, q, (h * .485, .018, .014), BRETT, t * .6, .004)
    for y in (.38, h - w / 2 - .12):
        for sg in (-1, 1): s.quader(m + n * .047 + O * y + q * sg * w * .27, q, O, (w * .21, .034, .010), LEINEN, EISEN, .004)
    s.rund(m + n * .05 + q * .13 + O * 1.02, m + n * .10 + q * .13 + O * 1.02, .045, .038, 8, LEINEN, EISEN)
    if stufen: treppe(s, m, n, w + .55, m[1], stufen)
    if licht: s.laterne(m + q * (w / 2 + .42) + O * (h - .15) + n * .02, n)
def arkade(s, a, b, n, y0, y1, k, pf=.42, dick=.38, ton=EINS, kaempf=None, st=None, bild=PUTZ, fuss=True):
    """Bogengang: k offene Bögen von a nach b, Pfeiler pf breit"""
    a, b, n = v3(a[0], 0, a[1]), v3(b[0], 0, b[1]), np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); B = (L - pf) / k; w = B - pf; st = w / 2 if st is None else st; yk = kaempf if kaempf is not None else y1 - .35 - st; r = (w * w / 4 + st * st) / (2 * st); K = KA[bild]
    for i in range(k + 1):
        c = a + q * (pf / 2 + B * i); [s.feld([e0 + O * y0, e1 + O * y0, e1 + O * yk, e0 + O * yk], bild, .6, ton, na, uv=lambda u, v, Q, d=einheit(e1 - e0): np.c_[(Q @ d) / K, -Q[:, 1] / K]) for na, h0, h1, d0 in ((n, pf / 2, dick / 2, q), (-n, pf / 2, dick / 2, -q), (q, dick / 2, pf / 2, -n), (-q, dick / 2, pf / 2, n)) for e0, e1 in ((c + na * h1 - d0 * h0, c + na * h1 + d0 * h0),)]; s.quader(c + O * (yk + .02), q, O, (pf / 2 + .05, .055, dick / 2 + .05), STEIN, np.array([1.25, 1.2, 1.1]), .02); fuss and s.quader(c + O * (y0 + .14 - .3), q, O, (pf / 2 + .06, .44, dick / 2 + .06), STEIN, s.zufall(.05) * 1.1, .03)
        for sg in (-1, 1): P = [c - q * pf / 2, c + q * pf / 2]; F = [P[0] + O * yk, P[1] + O * yk, P[1] + O * y1, P[0] + O * y1]; F = [p + n * sg * dick / 2 for p in F]; s.feld(F, bild, .5, ton, n * sg, uv=lambda u, v, Q: np.c_[(Q @ q) / K, -Q[:, 1] / K])
    for i in range(k):
        c = a + q * (pf / 2 + B * (i + .5)); bo = lambda x: yk + np.sqrt(np.maximum(r * r - x * x, 0)) - (r - st)
        for sg in (-1, 1): gi(s, lambda u, v: c + n * sg * dick / 2 + np.outer((u - .5) * w, q) + np.outer(bo((u - .5) * w) * (1 - v) + y1 * v, O), 12, 2, bild, (6, 1), aussen=n * sg, ton=ton, uv=lambda u, v, Q: np.c_[(Q @ q) / K, -Q[:, 1] / K])
        W = lambda u: -math.cos(math.pi * 0) * 0 + (u - .5) * w; gi(s, lambda u, v: c + n * ((v - .5) * dick)[:, None] + np.outer(W(u), q) + np.outer(bo(W(u)), O), 12, 1, bild, (6, 1), aussen=-O, ton=np.array(ton) * .92)
        if not s.grob: P, D, _ = _bogen(w, st + .001, st, 10); [rahmen(s, c + n * sg * (dick / 2 - .005) + O * yk, n * sg, w, st + .001, .10, .035, STEIN, (1.25, 1.2, 1.1), st) for sg in (-1, 1)]
def saeule(s, x, z, y0, y1, r=.2, ton=(1.16, 1.13, 1.06), bild=PUTZ):
    ton = rein(s, ton, bild)
    if s.grob: k = 5
    else: k = 12; s.quader((x, y0 + .07, z), X, O, (r * 1.45, .08, r * 1.45), bild, ton, .02); s.quader((x, y1 - .05, z), X, O, (r * 1.5, .06, r * 1.5), bild, ton, .015)
    pr = [(0, 1.32), (.14, 1.32), (.24, 1.18), (.27, 1.0), (.5 * (y1 - y0), .96), (y1 - y0 - .27, .84), (y1 - y0 - .10, 1.4), (y1 - y0, 1.4)] if not s.grob else [(0, 1.25), (.3, 1.0), (.5 * (y1 - y0), .95), (y1 - y0 - .3, .88), (y1 - y0, 1.35)]; Y = [a for a, _ in pr]; H = [b for _, b in pr]; m = len(pr) - 1
    f = lambda u, v: np.stack([x + np.sin(u * math.tau) * r * np.interp(v * m, range(m + 1), H), y0 + np.interp(v * m, range(m + 1), Y), z + np.cos(u * math.tau) * r * np.interp(v * m, range(m + 1), H)], -1); gi(s, f, k, m, bild, (k, m), ton=ton, uv=lambda u, v, P: np.c_[u * math.tau * r / KA[bild], -P[:, 1] / KA[bild]])
# ── Dächer ──
def _prof(st, c=.5): return lambda w: st * (w + .5 * c * (np.exp(-np.asarray(w, float) / c) - 1))        # Traufe leicht aufgebogen
def hang(s, m, n, L, W, st, k=0, bild=ZIEGEL, ton=EINS, dick=.10, prof=None, unter=True, sparren=0):
    """Dachfläche: m Traufmitte, n Richtung der Traufe (außen), halbe Länge L, Tiefe W waagrecht, st Neigung; k = 1: Walm (Seiten laufen schräg zu)"""
    m, n = np.asarray(m, float), np.asarray(n, float); q = quer(n); nn = math.hypot(1, st); N = (n * st + O) / nn; pr = prof or _prof(st); wm = lambda x: np.minimum(W, (L - np.abs(x)) / k) if k else np.full(np.shape(x), float(W)); hl = lambda w: L - w * k; Lr = max(0, L - W * k); fl = lambda x, w, d: m + np.outer(x, q) - np.outer(w, n) + np.outer(pr(w) + np.asarray(d) * nn, O); K = KA[bild]
    kn = [-L, L] if not k else [-L, 0, L] if Lr < .02 else [-L, -Lr, Lr, L]; xs = lambda u: np.interp(u, np.linspace(0, 1, len(kn)), kn); uv = lambda u, v, P: np.c_[((P - m) @ q) / K, (-(-(P - m) @ n) * nn) / K]; tf = lambda u, v, P: dachton(s, P, v, bild)
    if bild == ZIEGEL or s.grob:
        def f(u, v):
            x = xs(u); w = v * wm(x); d = dick + s.wind(m + np.outer(x, q) - np.outer(w, n), 1.1) * .028
            if not s.grob: d = d + .030 * np.cos(x / .2 * math.tau) * np.clip(wm(x) / .3, 0, 1)
            return fl(x, w, d)
        a = max(8, round(2 * L / .2) * (4 if .6 < W < 2.5 else 3)); gi(s, f, a if bild == ZIEGEL else 12, 1 if W < .6 else 3 if getattr(s, 'sparsam', 0) else 5, bild, ((len(kn) - 1) * (2 if len(kn) < 4 else 1), 2), ton=ton, aussen=N, uv=uv, tonf=tf)
        if s.grob: s.T[0][-1][1][:] = N          # in den Walmecken fallen Punkte zusammen, dort wäre die Normale falsch
        gi(s, lambda u, v: f(u, 0 * v) - O * ((1 - v) * (dick * nn + .01))[:, None], a if bild == ZIEGEL else 8, 1, bild, (1 if not k else 2, 1), ton=np.array(ton) * .55, aussen=n - O * .2, uv=lambda u, v, P: np.c_[((P - m) @ q) / K, .02 + v * .05])
    else:                       # Steinplatten: jede Reihe ein eigener Absatz
        R = max(2, round(W * nn / .30)); a = max(3, round(2 * L / .5))
        for r in range(R):
            w0, w1 = r * W / R, (r + 1) * W / R; j = s.g.uniform(-.016, .024, a + 1); je = s.g.uniform(-.03, .03, a + 1)
            def f(u, v, w0=w0, w1=w1, j=j, je=je, r=r): w = w0 + (w1 + .04 * (r < R - 1) - w0) * v; x = (2 * u - 1) * hl(np.minimum(w, W)); g = np.interp(u, np.linspace(0, 1, a + 1), je) * (1 - v) * (1 if r else 1.6); return fl(x, np.minimum(w + g * .6, W), dick * .55 + .052 * (1 - v) + np.interp(u, np.linspace(0, 1, a + 1), j) * (1 - v) + s.wind(m + np.outer(x, q) - np.outer(w, n), 1.1) * .03)
            s.gitter(f, a, 1, bild, ton=ton, aussen=N, uv=uv, tonf=tf); s.gitter(lambda u, v: f(u, 0 * v) - O * ((1 - v) * (.085 if r else dick * .55 + .09))[:, None], a, 1, bild, ton=np.array(ton) * .62, aussen=n - O * .2, uv=lambda u, v, P: np.c_[((P - m) @ q) / K, v * .04 + .06])
    if unter: gi(s, lambda u, v: fl(xs(u), v * wm(xs(u)), 0 * u - .005), 6 if k else 4, 3, BRETT, (len(kn) - 1, 1), ton=(.62, .58, .54), aussen=-N, uv=lambda u, v, P: np.c_[-((P - m) @ n) / 1.6, ((P - m) @ q) / 1.6])
    for i in range(0 if s.grob else sparren): x = -L + .3 + i * (2 * L - .6) / max(1, sparren - 1); w = wm(np.array([x])); P = fl(np.array([x, x]), np.array([.06, min(1.1, float(w[0]))]), np.array([-.06, -.06])); s.balken(P[0], P[1], .10, .12, q)
    return fl
def dachton(s, P, v, bild):
    d = 1 + s.wind(P, .8) * .09; m = np.clip(s.wind(P[:, [2, 1, 0]], 1.3) * .8 - .25, 0, 1) * (.35 if bild == ZIEGEL else .22); return np.c_[d * (1 - m * .45), d * (1 - m * .12), d * (1 - m * .40)]
def grat(s, p, bild=ZIEGEL, ton=EINS, r=.115, auf=O):
    """Reihe von First- oder Gratziegeln entlang der Punkte p, von unten nach oben"""
    p = [np.asarray(x, float) for x in p]
    for a, b in zip(p[:-1], p[1:]):
        l = np.linalg.norm(b - a); k = 1 if s.grob else max(1, round(l / .36)); d = (b - a) / l; q = einheit(np.cross(d, auf)); h = np.cross(q, d)
        for i in range(k):
            c0 = a + d * (l * i / k - (0 if s.grob else .03)); c1 = a + d * l * (i + 1) / k
            if bild == ZIEGEL:
                t = s.zufall(.13) * ton; r1 = r * (1 if s.grob else .86); w = lambda u: (u - .5) * math.pi * 1.06; f = lambda u, v: c0 + np.outer(v, c1 - c0) + (np.outer(np.sin(w(u)), q) + np.outer(np.cos(w(u)), h)) * (r + (r1 - r) * v)[:, None]; sp = s.r.randrange(8); gi(s, f, 6, 1, bild, (3, 1), ton=t, aussen=h, uv=lambda u, v, P: np.c_[(u - .5) * .085 + sp * .125, -(v * (.17 if not s.grob else l / 1.6) + .01)])
                if not s.grob: gi(s, lambda u, v: c0 + (np.outer(np.sin(w(u)), q) + np.outer(np.cos(w(u)), h)) * (r * (1 - .18 * v))[:, None], 6, 1, bild, ton=np.array(t) * .4, aussen=-d)
            else:
                t = s.zufall(.10) * ton; s.quader((c0 + c1) / 2 + h * s.r.uniform(-.01, .012), d, h, (np.linalg.norm(c1 - c0) / 2 + .02, .045, r * 1.7), SCHIEFER, t, .02, .014)
def satteldach(s, m, b, t, y, first, achse='x', ue=.45, ug=.35, bild=ZIEGEL, ton=EINS, sp=0, dick=.10):
    """b längs des Firsts; y Wandhöhe, first Höhe der Giebelspitze darüber"""
    n = v3(0, 0, 1) if achse == 'x' else v3(1, 0, 0); st = first / (t / 2 - .22); pr = _prof(st); W = t / 2 + ue; c = v3(m[0], y - float(pr(ue)), m[1]); L = b / 2 + ug
    for sg in (-1, 1):
        fl = hang(s, c + n * sg * W, n * sg, L, W, st, 0, bild, ton, dick, pr, sparren=sp); q = quer(n * sg)
        for e in (-1, 1) if ug > 0 else ():          # Ortgang; entfällt hinter einer Giebelmauer
            w = np.array([-.03, .5, W * .55, W - .02]); P = fl(np.full(4, e * (L + (.02 if bild == ZIEGEL else -.05))), np.maximum(w, 0), np.full(4, dick + (.02 if bild == ZIEGEL else .075)))
            if bild == ZIEGEL: grat(s, [P[0], P[2], P[3]] if s.grob else P, bild, ton, .10, n * sg * st + O)
            elif not s.grob: grat(s, P, bild, ton, .12, n * sg * st + O)
            P = fl(np.full(4, e * (L + .05)), np.array([.02, .5, W * .55, W]), np.full(4, dick * .30)); P = [P[0], P[3]] if s.grob else P; [s.balken(i, j, .22, .05, n * sg * st + O, ton=(.8, .75, .7) if bild == ZIEGEL else (.62, .58, .55)) for i, j in zip(P[:-1], P[1:])]
    a = v3(1, 0, 0) if achse == 'x' else v3(0, 0, 1); h = c + O * (float(pr(W)) + dick * math.hypot(1, st) + (-.05 * st if bild == ZIEGEL else .05 - .1 * st)); grat(s, [h - a * (L + .14), h + a * (L + .14)], bild, ton, .15 if bild == ZIEGEL else .17); return h[1]
def walmdach(s, m, b, t, y, first, achse='x', ue=.45, bild=ZIEGEL, ton=EINS, sp=0, dick=.10):
    """allseits geneigt; b >= t"""
    n = v3(0, 0, 1) if achse == 'x' else v3(1, 0, 0); a = quer(n); st = first / (t / 2 - .22); pr = _prof(st); W = t / 2 + ue; L = b / 2 + ue; c = v3(m[0], y - float(pr(ue)), m[1])
    for sg in (-1, 1): hang(s, c + n * sg * W, n * sg, L, W, st, 1, bild, ton, dick, pr, sparren=sp); hang(s, c + a * sg * L, a * sg, W, W, st, 1, bild, ton, dick, pr, sparren=max(0, sp - 2))
    auf = dick * math.hypot(1, st) + (-.03 if bild == ZIEGEL else -.02)
    for x in (-1, 1):
        for z in (-1, 1): w = np.array([0, .45, W * .5, W]) if not s.grob else np.array([0, W * .4, W]); P = [c + a * x * (L - k) + n * z * (W - k) + O * (float(pr(k)) + auf) for k in w]; grat(s, P, bild, ton, .13)
    h = c + O * (float(pr(W)) + auf + .02)
    if L - W > .1: grat(s, [h - a * (L - W + .08), h + a * (L - W + .08)], bild, ton, .15 if bild == ZIEGEL else .17)
    return h[1]
def pultdach(s, a, b, n, y, tief, ab, bild=ZIEGEL, ton=EINS, dick=.09, seiten=True, sp=0):
    """Pultdach an der Wand a-b, Oberkante y"""
    a, b, n = v3(a[0], 0, a[1]), v3(b[0], 0, b[1]), np.asarray(n, float); L = np.linalg.norm(b - a) / 2; st = ab / tief; c = (a + b) / 2 + n * tief + O * (y - ab); pr = lambda w: st * np.asarray(w, float); fl = hang(s, c, n, L, tief, st, 0, bild, ton, dick, pr, sparren=sp)
    if seiten:
        for e in (-1, 1): P = fl(np.full(3, e * L), np.array([0, tief * .5, tief]), np.full(3, dick + (.02 if bild == ZIEGEL else .07))); grat(s, P, bild, ton, .09, n * st + O); P = fl(np.full(2, e * (L - .03)), np.array([.02, tief]), np.full(2, dick * .3)); s.balken(P[0], P[1], .16, .05, n * st + O, ton=(.8, .75, .7))
def kegeldach(s, m, R, y, h, r1=0.0, bauch=0.0, ton=EINS, dick=.10, rz=1.0, bild=ZIEGEL, unter=True, kappe=True, nk=None):
    """Kegel- oder Kuppeldach: Traufhalbmesser R in Höhe y, Spitze h darüber; bauch > 0 kuppelig, < 0 geschweift"""
    Rk = lambda v: R + (r1 - R) * v; Yk = lambda v: h * (v + bauch * np.sin(math.pi * v) * .5) + .10 * (np.exp(-v * R / .35) - 1) * (bauch <= 0); vv = np.linspace(0, 1, 60); bl = np.r_[0, np.cumsum(np.hypot(np.diff(Rk(vv)), np.diff(Yk(vv))))]; N0 = nk or round(math.tau * R / (.2 if R < 5 else .27) / 2) * 2; ba = [(0, .56, N0), (.56, 1, N0 // 2)] if R > 1.2 else [(0, 1, N0)]; p = lambda w, v, d: np.stack([m[0] + np.sin(w) * (Rk(v) + d * .5), y + Yk(v) + d * .85, m[1] + np.cos(w) * (Rk(v) + d * .5) * rz], -1)
    for j, (v0, v1, Nk) in enumerate(ba):
        def f(u, v, v0=v0, v1=v1, Nk=Nk, j=j): w = u * math.tau; t = v0 + (v1 - v0) * v; return p(w, t, dick + j * .035 * (1 - v) + (0 if s.grob or bild != ZIEGEL else .030 * np.cos(w * Nk) * np.clip((1 - t) * 6, .15, 1)))
        kn = 4 if R < 2.6 else 3; gi(s, f, Nk * kn, (4 if j == 0 else 3) - (abs(bauch) < .3) - getattr(s, 'sparsam', 0), bild, (16 if R > 1.6 else 8, 2 if j == 0 else 1), ton=ton, uv=lambda u, v, P, v0=v0, v1=v1, Nk=Nk: np.c_[u * Nk / 8, -np.interp(v0 + (v1 - v0) * v, vv, bl) / 1.6], tonf=lambda u, v, P: dachton(s, P, v, bild)); g = lambda u, v, f=f, j=j: f(u, 0 * v) - O * ((1 - v) * (dick + .02 if j == 0 else .05))[:, None]
        if j == 0 or not s.grob: gi(s, g, Nk * kn, 1, bild, (16 if R > 1.6 else 8, 1), ton=np.array(ton) * .5, uv=lambda u, v, P: np.c_[u * 12, v * .05])
    if unter: gi(s, lambda u, v: p(u * math.tau, v * min(.5, 1.2 / R), 0 * u - .01), 24, 2, BRETT, (16 if R > 1.6 else 8, 1), ton=(.62, .58, .54), aussen=-O)
    if kappe: knauf(s, (m[0], y + h + dick * .6, m[1]), .17 + .012 * R, ton)
def knauf(s, p, r, ton=EINS):
    """tönerner Dachabschluss"""
    p = np.asarray(p, float); t = rein(s, (1.12, .62, .42)) * ton; pr = [(0, 1.5), (.10, 1.35), (.24, .7), (.40, .55), (.58, .95), (.76, .85), (.92, .35), (1, .02)]; kr = lambda u, v: np.stack([p[0] + np.cos(u * math.tau) * r * np.interp(v, *zip(*pr)), p[1] - .06 + v * r * 3.6, p[2] + np.sin(u * math.tau) * r * np.interp(v, *zip(*pr))], -1); gi(s, lambda u, v: kr(-u, v), 12, 14, PUTZ, (6, 5), ton=t)
def giebelwand(s, a, b, n, y, first, bild=PUTZ, ton=None, dach=.0):
    """glattes Giebeldreieck über der Wand a-b"""
    a, b, n = v3(a[0], y, a[1]), v3(b[0], y, b[1]), np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); c = (a + b) / 2; f = lambda u, v: c + np.outer((u - .5) * L * (1 - v * .985), q) + np.outer(v * first, O); K = KA[bild]; gi(s, f, max(4, round(L / .45)), max(3, round(first / .4)), bild, (2, 1), ton=ton, aussen=n, uv=lambda u, v, P: np.c_[(P @ q) / K + s.ph[6], -P[:, 1] / K])
def ring(s, x, z, r0, r1, y, bild=STEIN, ton=None, unten=False):
    """waagrechter Kreisring"""
    k = 16 if s.grob else 40; f = lambda u, v: np.stack([x + np.sin(u * math.tau) * (r0 + (r1 - r0) * v), np.full(len(u), float(y)), z + np.cos(u * math.tau) * (r0 + (r1 - r0) * v)], -1); gi(s, f, k, max(1, round((r1 - r0) / .6)), bild, (k, 1), ton=ton, aussen=-O if unten else O, uv=lambda u, v, P: P[:, [0, 2]] / KA[bild])
def gluehe(s):
    """zuletzt gebautes Teil glüht"""
    s.T[0][-1][6][:] = 4.0
def esse(s, x, z, n=Z, ton=1.0, hoch=6.5, b=1.25, bild=STEIN, huete=None):
    """Schmiedeesse mit Glut, Rauchfang und Blasebalg; offen nach n"""
    q, n = quer(n), np.asarray(n, float); m = v3(x, 0, z); T = np.array([ton] * 3); s.quader(m + O * .42, q, O, (b, .52, .85), STEIN, T, .05, .02); s.quader(m + O * .97 + n * .08, q, O, (b * .62, .05, .52), LEINEN, (.10, .08, .07), .03); s.quader(m + O * 1.03 + n * .08, q, O, (b * .46, .05, .36), LEINEN, (.45, .09, .02), .03); gluehe(s)
    if not s.grob:
        for i in range(16): s.quader(m + O * 1.07 + n * (.08 + s.r.uniform(-.38, .38)) + q * s.r.uniform(-.6, .6), (1, .3, i), O, (.07, .045, .055), LEINEN, (.07, .06, .06) if i % 3 else (.45, .09, .02), .02); s.T[0][-1][6][:] = 0 if i % 3 else 4.0
    for k in (-1, 1): s.quader(m + q * k * (b - .16) + O * 1.55 + n * .58, O, q, (.72, .15, .15), STEIN, T, .03, .012)
    s.quader(m + O * 2.32 + n * .58, q, O, (b + .08, .15, .20), STEIN, T * 1.05, .035, .01); a = m - n * .85; e = lambda k, d, y: m + q * k + n * d + O * y; B = b + .02; w = .5
    for F, au in (([e(-B, .74, 2.45), e(B, .74, 2.45), e(w, .10, 3.75), e(-w, .10, 3.75)], n + O * .4), ([e(B, .74, 2.45), e(B, -.85, 2.45), e(w, -.85, 3.75), e(w, .10, 3.75)], q), ([e(-B, -.85, 2.45), e(-B, .74, 2.45), e(-w, .10, 3.75), e(-w, -.85, 3.75)], -q), ([e(B, -.85, 2.45), e(-B, -.85, 2.45), e(-w, -.85, 3.75), e(w, -.85, 3.75)], -n)): s.feld(F, bild, .5, T if bild == STEIN else None, au)
    s.feld([e(-B, .74, 2.45), e(B, .74, 2.45), e(B, -.85, 2.45), e(-B, -.85, 2.45)], LEINEN, 9, (.05, .04, .04), -O); return m - n * .37
def amboss(s, x, z, w=0.0):
    q = v3(math.cos(w), 0, math.sin(w)); m = v3(x, 0, z); E = np.array([.23, .23, .26]); s.rund(m - O * .2, m + O * .52, .31, .28, 12, HOLZ); s.quader(m + O * .58, q, O, (.17, .07, .13), LEINEN, E * .7, .02); s.quader(m + O * .66, q, O, (.10, .06, .08), LEINEN, E * .8, .015); s.quader(m + O * .76, q, O, (.33, .065, .11), LEINEN, E, .02); s.rund(m + O * .775 + q * .3, m + O * .80 + q * .64, .07, .012, 8, LEINEN, E); s.balken(m + O * .86 - q * .2, m + O * .85 + q * .12 + quer(q) * .1, .035, .035, ton=(.9, .8, .7)); s.quader(m + O * .87 + q * .14 + quer(q) * .11, quer(q), O, (.10, .045, .05), LEINEN, E * .8, .01)
def gestell(s, a, b, n, art='waffen'):
    """Werkzeug an der Wand: Leiste mit Hämmern und Klingen"""
    a, b, n = np.asarray(a, float), np.asarray(b, float), np.asarray(n, float); s.balken(a + n * .05, b + n * .05, .09, .06, n); k = round(np.linalg.norm(b - a) / .32); q = einheit(b - a)
    for i in range(k):
        p = a + (b - a) * (i + .5) / k + n * .12; l = s.r.uniform(.5, .95); s.quader(p - O * l * .5, O, q, (l / 2, .035 if i % 2 else .022, .012 if i % 2 else .022), LEINEN if i % 2 else HOLZ, (.36, .36, .40) if i % 2 else None, .006)
        if not i % 2: s.quader(p - O * l, q, O, (.11, .05, .045), LEINEN, (.25, .25, .28), .012)
def trog(s, x, z, q=X, l=.9, wasser=True):
    q = np.asarray(q, float); m = v3(x, 0, z); n = quer(q)
    for k in (-1, 1): s.quader(m + O * .32 + n * k * .30, q, O, (l, .30, .045), BRETT, None, .012); s.quader(m + O * .32 + q * k * (l - .05), n, O, (.30, .30, .045), BRETT, None, .012)
    s.quader(m + O * .50, q, O, (l - .06, .02, .27), GLAS, (.6, .8, .9), .004)
def stand(s, x, z, w=0.0, l=2.2, dach=None, tief=.9, waren=None):
    """Marktstand mit Körben; dach = zwei Stofffarben"""
    q = v3(math.cos(w), 0, math.sin(w)); n = v3(-math.sin(w), 0, math.cos(w)); m = v3(x, 0, z); W = waren or [(.62, .12, .08), (.85, .55, .10), (.28, .46, .10), (.50, .22, .46), (.80, .32, .08), (.88, .80, .52)]; s.quader(m + O * .82, q, O, (l / 2, .035, tief / 2), BRETT, None, .012); s.quader(m + O * .45 + n * (tief / 2 - .05), q, O, (l / 2 - .08, .33, .02), BRETT, s.zufall() * .8, .008)
    for k in (-1, 1): [s.balken(m + q * k * (l / 2 - .1) + n * j * (tief / 2 - .08) - O * .3, m + q * k * (l / 2 - .1) + n * j * (tief / 2 - .08) + O * .8, .09, .09, q) for j in (-1, 1)]
    k = max(2, round(l / .85)); [s.korb(*(m + q * (l * ((i + .5) / k - .5)) + n * .06)[[0, 2]], .86, W[(i + int(abs(x) * 3 + abs(z))) % len(W)], .22) for i in range(k)]
    if dach:
        a, b = m - q * (l / 2 + .15) - n * (tief / 2 + .15), m + q * (l / 2 + .15) - n * (tief / 2 + .15); s.markise(a[[0, 2]], b[[0, 2]], n, 2.55, tief + .75, .5, *dach); [s.balken(v3(e[0], -.4, e[2]), v3(e[0], 2.56, e[2]), .09, .09, n) for e in (a, b)]; s.balken(a + O * 2.55, b + O * 2.55, .08, .08, n)
# ── Grün ──
GRUENS = ((.26, .60, .14), (.34, .68, .16), (.20, .48, .13), (.44, .70, .20)); BLUET = {2: ((1.35, .32, .42), (1.45, .55, .62), (1.2, .16, .20)), 3: ((.80, .50, 1.25), (.62, .34, 1.10), (1.30, 1.28, 1.35)), 4: ((1.45, 1.38, 1.25), (1.45, 1.05, .55), (1.4, .75, .75)), 5: ()}
def blaetter(s, P, N, g=.13, art=2, bl=.16):
    """einzelne Blätter an den Orten P mit Blickseite N, dazwischen Rosenblüten (bl = Anteil)"""
    P = np.asarray(P, float); N = np.asarray(N, float); k = len(P)
    if not k: return
    G = s.g; d = G.normal(size=(k, 3)) + [0, -.5, 0]; m = N + G.normal(size=(k, 3)) * .42; m /= np.linalg.norm(m, axis=1, keepdims=True); d -= m * (d * m).sum(1, keepdims=True); d /= np.linalg.norm(d, axis=1, keepdims=True); e = np.cross(m, d); l = (g * G.uniform(.7, 1.3, k))[:, None]; Q = np.stack([P - d * l * .5, P + e * l * .42 + m * l * .10, P + d * l * .6 - m * l * .12, P - e * l * .42 + m * l * .10], 1).reshape(-1, 3); NN = np.repeat(einheiten(m * .6 + N * .7), 4, 0); i = np.arange(k)[:, None] * 4; F = np.r_[i + [0, 1, 2], i + [0, 2, 3]]; c = np.array(GRUENS)[G.integers(0, 4, k)] * G.uniform(.8, 1.2, (k, 1)); T = s.ton[PUTZ]; s.ton[PUTZ] = EINS; j = len(s.T[0]); s.dazu(Q, NN, Q[:, [0, 1]] * .3, s.richt(Q, NN, F), PUTZ); s.T[0][j][4] = np.repeat(c, 4, 0) * np.tile(np.array([.72, 1, 1.12, 1])[:, None], (k, 1))
    if art < 5 and bl:
        h = G.random(k) < bl * (1.0 if not s.grob else 1.3); P, m = P[h], m[h]; k = len(P)
        if k:
            r = (g * (.44 if not s.grob else .62) * G.uniform(.75, 1.25, k))[:, None]; m = einheiten(N[h] + m * .5); u = einheiten(np.cross(m, [.3, 1, .2])); v = np.cross(m, u); z = 5 if s.grob else 8; c = np.array(BLUET[art])[G.integers(0, len(BLUET[art]), k)]; o = P + m * g * .42; A = [o + m * r * .55]; R = [o + (u * math.cos(w) + v * math.sin(w)) * r for w in np.arange(z) / z * math.tau]; Q = np.stack(A + R, 1).reshape(-1, 3); i = np.arange(k)[:, None] * (z + 1); F = np.concatenate([i + [0, 1 + a, 1 + (a + 1) % z] for a in range(z)]); NN = np.repeat(m, z + 1, 0); j = len(s.T[0]); s.dazu(Q, NN, Q[:, [0, 1]] * .3, s.richt(Q, NN, F), PUTZ); s.T[0][j][4] = np.repeat(c, z + 1, 0) * np.tile(np.r_[.62, np.tile([1.12, .86], z)[:z]][:, None], (k, 1))
    s.ton[PUTZ] = T
def einheiten(v): return v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)
def ranke(s, pkte, n, br=.5, art=2, dichte=1.0, stamm=True):
    """Kletterrose entlang der Punkte an einer Wand mit Außenseite n"""
    pkte = [np.asarray(p, float) for p in pkte]; n = np.asarray(n, float); q = quer(einheit(n * [1, 0, 1])); P = []; g = s.g
    for a, b in zip(pkte[:-1], pkte[1:]):
        if stamm: s.rund(a + n * .05, b + n * .05, .032, .026, 5, HOLZ, (.8, .8, .7), False)
        k = max(1, round(np.linalg.norm(b - a) * (20 if s.grob else 115) * dichte * br / .4)); t = g.random((k, 1)); w = g.uniform(0, math.tau, (k, 1)); r = br * .62 * np.sqrt(g.random((k, 1))) * (.75 + .45 * np.sin(t * 9 + a[0] * 5)); P.append(a + (b - a) * t + q * r * np.cos(w) + O * r * np.sin(w) + n * (.05 + .12 * g.random((k, 1)) * (1 - r / br)))
    P = np.concatenate(P); P = P[P[:, 1] > .03]; blaetter(s, P, np.tile(n, (len(P), 1)), .30 if s.grob else .135, art, .14)
def laubdach(s, x0, x1, z0, z1, y, art=2, dichte=1.0, haeng=.35):
    """Blätterdach über einer Laube, mit hängenden Trieben am Rand und Trauben (art 5)"""
    g = s.g; k = round((x1 - x0) * (z1 - z0) * (8 if s.grob else 70) * dichte); x = g.uniform(x0, x1, k); z = g.uniform(z0, z1, k); l = np.sin(x * 3.1 + s.ph[1]) * np.sin(z * 2.7 + s.ph[2]) > -.72; x, z = x[l], z[l]; k = len(x); h = .10 + .09 * np.sin(x * 2.3 + s.ph[3]) * np.cos(z * 2.9); P = np.c_[x, y + g.uniform(-.05, 1, k) * h, z]; N = np.c_[g.normal(0, .3, k), np.where(g.random(k) < .32, -1., 1.), g.normal(0, .3, k)]; Q = [P]; M = [einheiten(N)]
    U = 2 * (x1 - x0 + z1 - z0); k = round(U * (6 if s.grob else 42) * dichte); t = g.random(k) * U; w = x1 - x0; d = z1 - z0; j = np.round(t / .24); f = g.random(k) * np.where(g.random(k) < .4, .14, .12 + haeng * (.5 + .5 * np.sin(j * 2.3 + s.ph[4]))); t = np.where(f > .15, np.clip(j * .24 + .05 * np.sin(j * 7.) + g.normal(0, .03, k), .01, U - .01), t)
    for a, b, ort, n in ((0, w, lambda t: (x0 + t, z1), Z), (w, w + d, lambda t: (x1, z1 - t), X), (w + d, 2 * w + d, lambda t: (x1 - t, z0), NZ), (2 * w + d, U, lambda t: (x0, z0 + t), NX)): i = (t >= a) & (t < b); xx, zz = ort(t[i] - a); m = i.sum(); Q.append(np.c_[np.broadcast_to(xx, m), y + .10 - f[i], np.broadcast_to(zz, m)] + np.asarray(n) * g.uniform(-.05, .12, (m, 1))); M.append(np.tile(n, (m, 1)))
    blaetter(s, np.concatenate(Q), np.concatenate(M), .36 if s.grob else .16, art, .08)
    if art == 5:
        for _ in range(0 if s.grob else round((x1 - x0) * (z1 - z0) * 1.7)): traube(s, s.r.uniform(x0 + .2, x1 - .2), y - .10, s.r.uniform(z0 + .2, z1 - .1))
def traube(s, x, y, z):
    t = np.array(s.r.choice(((.42, .20, .55), (.36, .16, .46), (.62, .78, .30))))
    for i, (r, h) in enumerate(((.055, 0), (.075, .07), (.06, .14), (.035, .20))): s.quader((x + s.r.uniform(-.01, .01), y - h, z), (1, .2, i), O, (r, .042, r), LEINEN, t * s.zufall(.15), .03)
def busch(s, x, z, r=.5, h=.8, art=2, y=0.0):
    """Blütenbusch als unregelmäßige Kuppel aus Blättern"""
    g = s.g; k = round((r * 2 + h) * r * (34 if s.grob else 380 if r < .45 else 200)); v = g.normal(size=(k, 3)); v[:, 1] = np.abs(v[:, 1]); v = einheiten(v); d = .82 + .20 * np.sin(v[:, 0] * 5 + s.ph[5] + x) * np.cos(v[:, 2] * 4 + v[:, 1] * 3); d = d * g.uniform(.82, 1, k); P = np.c_[x + v[:, 0] * r * d, y + v[:, 1] * h * d + .02, z + v[:, 2] * r * d]; blaetter(s, P, v, (.32 if r > .4 else .24) if s.grob else .125 if r < .45 else .16, art, .17); i = 6 if s.grob else 10; gi(s, lambda u, w: np.stack([x + np.sin(u * math.tau) * r * .72 * np.cos(w * 1.5), y - .1 + h * .78 * np.sin(w * 1.5), z + np.cos(u * math.tau) * r * .72 * np.cos(w * 1.5)], -1), i, 4, PUTZ, (6, 2), ton=(.13 / s.ton[PUTZ][0], .27 / s.ton[PUTZ][1], .09 / s.ton[PUTZ][2]))
def laube(s, x0, x1, z0, z1, y, art=2, kx=3, ton=(1.1, 1.0, .9), pfosten=None, dichte=1.0, wand=''):
    """Pergola: Pfosten, Pfetten, Latten, Laub; wand: Seiten ohne Pfosten (h, v, l, r)"""
    xs = np.linspace(x0, x1, kx); zs = [z for z, k in ((z0, 'h'), (z1, 'v')) if k not in wand]
    for x in xs:
        if x == x0 and 'l' in wand or x == x1 and 'r' in wand: continue
        for z in zs:
            if pfosten == 'saeule': saeule(s, x, z, 0, y - .08, .15); s.rund((x, -.8, z), (x, .1, z), .24, n=8, bild=STEIN)
            else: s.balken((x, -.8, z), (x, y - .05, z), .14, .14, Z, ton=ton); [s.balken((x, y - .55, z), (x + k * .42, y - .06, z), .08, .08, Z, ton=ton) for k in (-1, 1) if x0 <= x + k * .4 <= x1]
    for z in (z0, z1): s.balken((x0 - .25, y, z), (x1 + .25, y, z), .13, .15, O, ton=ton)
    k = max(3, round((x1 - x0) / .55))
    for i in range(k + 1): x = x0 + (x1 - x0) * i / k; s.balken((x, y + .11, z0 - .22), (x, y + .11, z1 + .22), .06, .09, O, ton=np.array(ton) * s.zufall(.08))
    laubdach(s, x0 - .1, x1 + .1, z0 - .1, z1 + .1, y + .13, art, dichte)
def topf(s, x, z, r=.24, h=.42, art=2, y=0.0, ton=(1.0, .55, .38), hoch=.42):
    """Tontopf mit Blumen"""
    pr = [(0, .66), (.06, .72), (.75, .98), (.80, 1.12), (1, 1.12)]; f = lambda u, v: np.stack([x + np.sin(u * math.tau) * r * np.interp(v, *zip(*pr)), y + v * h, z + np.cos(u * math.tau) * r * np.interp(v, *zip(*pr))], -1); gi(s, f, 12, 8, PUTZ, (7, 2), ton=rein(s, ton) * s.zufall(.08)); s.quader((x, y + h - .03, z), X, O, (r * .74, .01, r * .74), LEINEN, (.16, .11, .07), .003)
    busch(s, x, z, r * 1.25, hoch, art, y + h - .06)
def krug(s, x, z, h=.8, r=.26, y=0.0, ton=(1.0, .60, .42)):
    pr = [(0, .45), (.08, .55), (.45, 1.0), (.70, .82), (.84, .42), (.92, .40), (1, .56)]; f = lambda u, v: np.stack([x + np.sin(u * math.tau) * r * np.interp(v, *zip(*pr)), y + v * h, z + np.cos(u * math.tau) * r * np.interp(v, *zip(*pr))], -1); gi(s, f, 12, 12, PUTZ, (7, 4), ton=rein(s, ton) * s.zufall(.10)); s.quader((x, y + h - .02, z), X, O, (r * .34, .006, r * .34), LEINEN, (.05, .04, .04), .002)
def mauerchen(s, a, b, h=1.0, dick=.32, ton=EINS, kappe=ZIEGEL, unten=-1.2, bild=PUTZ):
    """niedrige Gartenmauer mit Ziegelkappe"""
    a, b = v3(a[0], 0, a[1]), v3(b[0], 0, b[1]); q = einheit(b - a); n = np.cross(q, O); L = np.linalg.norm(b - a)
    for sg in (-1, 1): s.feld([a + n * sg * dick / 2 + O * unten, b + n * sg * dick / 2 + O * unten, b + n * sg * dick / 2 + O * h, a + n * sg * dick / 2 + O * h], bild, .6, ton, n * sg, s.putzton(0, h) if bild == PUTZ else sockelton(s), uv=lambda u, v, P: np.c_[(P @ q) / KA[bild], -P[:, 1] / KA[bild]])
    for p, sg in ((a, -1), (b, 1)): s.feld([p + n * dick / 2 + O * unten, p - n * dick / 2 + O * unten, p - n * dick / 2 + O * h, p + n * dick / 2 + O * h], bild, .6, ton, q * sg, uv=lambda u, v, P: np.c_[(P @ n) / KA[bild], -P[:, 1] / KA[bild]])
    if kappe == ZIEGEL:
        for sg in (-1, 1): m = (a + b) / 2 + n * sg * (dick / 2 + .10) + O * (h - .03); hang(s, m, n * sg, L / 2 + .06, dick / 2 + .10, .55, 0, ZIEGEL, EINS, .05, lambda w: .55 * np.asarray(w, float), False)
        grat(s, [a - q * .08 + O * (h + .24), b + q * .08 + O * (h + .24)], ZIEGEL, EINS, .10)
    else:
        k = 1 if s.grob else max(1, round(L / .7)); [s.quader(a + q * L * (i + .5) / k + O * (h + .06), q, O, (L / k / 2 - .008, .07, dick / 2 + .07), STEIN, s.zufall(.1), .035, .012) for i in range(k)]
def schlot_b(s, x, z, y0, y1, w=.30, ton=EINS):
    """verputzter Kamin mit Ziegelhäubchen"""
    s.quader((x, (y0 + y1) / 2, z), O, X, ((y1 - y0) / 2, w, w), PUTZ, ton, .03, .006); s.quader((x, y1, z), X, O, (w + .07, .05, w + .07), PUTZ, np.array(ton) * 1.05, .02); s.quader((x, y1 + .14, z), X, O, (w * .7, .11, w * .7), LEINEN, (.05, .04, .04), .005)
    for a in (-1, 1):
        for b in (-1, 1): s.quader((x + a * w * .8, y1 + .15, z + b * w * .8), O, X, (.12, .06, .06), PUTZ, ton, .01)
        s.quader((x + a * w * .55, y1 + .36, z), Z, (a * .62, 1, 0), (w + .10, .03, w * .78), ZIEGEL, s.zufall(.08), .01)
    s.rund((x, y1 + .46, z - w - .12), (x, y1 + .46, z + w + .12), .06, n=8, bild=PUTZ, ton=(1, .55, .36))
# ── wehrhafte Teile ──
def plattenfenster(s, m, n, w=.56, h=.66, laden=1, licht=1.0, ton=1.0, boe=0.0):
    """tiefes kleines Fenster: Sturzplatte, Gewände, Eisengitter, schwerer Sturmladen; laden 1 zur Seite offen, 2 oben aufgestellt"""
    m, n = np.asarray(m, float), np.asarray(n, float); q = quer(n); s.feld([m + n * .03 - q * w / 2 - O * h / 2, m + n * .03 + q * w / 2 - O * h / 2, m + n * .03 + q * w / 2 + O * h / 2, m + n * .03 - q * w / 2 + O * h / 2], GLAS, 9, aussen=n, leucht=licht, uv=lambda u, v, P: np.c_[u * .5, 1 - v * .6]); t = ton * np.array([1.05, 1.02, .98])
    for sg in (-1, 1):
        if s.grob: s.quader(m + q * sg * (w / 2 + .11) + n * .05, O, q, (h / 2 + .02, .11, .15), STEIN, t)
        else: [s.quader(m + q * sg * (w / 2 + .11 + .03 * (k % 2)) + n * .05 + O * (k - 1) * h / 3, q, O, (.11 + .03 * (k % 2), h / 6 - .004, .15), STEIN, t * s.zufall(.12), .025, .01) for k in range(3)]
    s.quader(m + O * (h / 2 + .13) + n * .06, q, O, (w / 2 + .32, .13, .17), STEIN, t * s.zufall(.08), .035, .012); s.quader(m - O * (h / 2 + .08) + n * .09, q, O, (w / 2 + .24, .08, .20), STEIN, t * s.zufall(.08), .03, .01); s.quader(m + O * (h / 2 + .29) + n * .15, q, einheit(O + n * .22), (w / 2 + .42, .035, .28), SCHIEFER, s.zufall(.08), .012, .006)
    for k in (-1, 0, 1): s.balken(m + n * .13 + q * k * w * .27 - O * h / 2, m + n * .13 + q * k * w * .27 + O * h / 2, .028, .028, n, LEINEN, EISEN, 0, .004)
    for k in (-.5, .5): s.balken(m + n * .135 - q * w / 2 + O * k * h * .5, m + n * .135 + q * w / 2 + O * k * h * .5, .03, .02, n, LEINEN, EISEN, 0, .004)
    if laden == 1:
        for sg in (-1, 1):
            a = s.r.uniform(.12, .32); d = q * sg * math.cos(a) + n * math.sin(a); c = m + q * sg * (w / 2 + .24) + n * .22 + d * w * .28; nn = einheit(n * math.cos(a) - q * sg * math.sin(a)); s.quader(c, d, O, (w * .28, h / 2 + .06, .032), BRETT, s.zufall(.08) * .72, .01, .003); [s.quader(c + nn * .038 + O * y * h, d, O, (w * .28, .035, .010), LEINEN, EISEN, .003) for y in (-.3, .3)]
    elif laden == 2:
        d = einheit(n * .75 - O * .62); c = m + O * (h / 2 + .03) + n * .22 + d * h * .48; s.quader(c, q, d, (w / 2 + .05, h * .48, .035), BRETT, s.zufall(.08) * .72, .01, .003); [s.quader(c + einheit(n * .62 + O * .75) * .04 + q * k * w * .3, d, q, (h * .46, .03, .010), LEINEN, EISEN, .003) for k in (-1, 1)]; s.balken(m - O * h * .42 + n * .16 + q * w * .42, c + d * h * .40 + q * w * .42, .03, .03, n, LEINEN, EISEN, 0)
def wehrtuer(s, m, n, w=1.1, h=2.05, stufen=2, licht=True, ton=1.0, dach=True):
    """Bohlentür mit Eisenbändern und Nägeln in schwerem Steingewände; m auf der Wand in Schwellenhöhe"""
    m, n = np.asarray(m, float), np.asarray(n, float); q = quer(n); t = s.zufall(.06) * .62; k = 1 if s.grob else 5; T = ton * np.array([1.06, 1.03, .99])
    for i in range(k): s.quader(m + q * (w * ((i + .5) / k - .5)) + n * .05 + O * h / 2, O, q, (h / 2, w / k / 2 - .004, .035), BRETT, t * s.zufall(.08), .010, .003)
    for y in (.28, h * .5, h - .28):
        s.quader(m + n * .095 + O * y, q, O, (w / 2 - .02, .055, .012), LEINEN, EISEN, .004)
        if not s.grob: [s.quader(m + n * .112 + O * y + q * w * j, q, O, (.02, .02, .012), LEINEN, np.array(EISEN) * 1.5, .008) for j in (-.40, -.2, 0, .2, .40)]
    s.rund(m + n * .10 + q * w * .32 + O * h * .40, m + n * .16 + q * w * .32 + O * h * .40, .05, .05, 8, LEINEN, EISEN)
    for sg in (-1, 1):
        y = 0; j = 0
        while y < h: hh = h if s.grob else min(s.r.uniform(.36, .56), h - y); hh = h - y if h - y - hh < .2 else hh; l = .19 if s.grob else .17 + .05 * (j % 2); s.quader(m + q * sg * (w / 2 + l) + n * .06 + O * (y + hh / 2), q, O, (l, hh / 2 - .004, .20), STEIN, T * s.zufall(.10), .035, .01); y += hh; j += 1
    s.quader(m + n * .08 + O * (h + .19), q, O, (w / 2 + .48, .19, .24), STEIN, T * s.zufall(.05), .045, .014)
    if dach:
        for sg in (-1, 1): s.balken(m + q * sg * (w / 2 + .30) + O * (h - .02) + n * .22, m + q * sg * (w / 2 + .30) + O * (h + .40) + n * .72, .13, .13, q, ton=(.7, .65, .6)); s.balken(m + q * sg * (w / 2 + .30) + O * (h + .46) + n * .02, m + q * sg * (w / 2 + .30) + O * (h + .40) + n * .82, .13, .13, O, ton=(.7, .65, .6))
        [s.quader(m + O * (h + .62 - i * .07) + n * (.20 + i * .42), q + O * s.r.uniform(-.01, .01), einheit(O + n * .20), (w / 2 + .56 + .03 * i, .045, .27), SCHIEFER, s.zufall(.10), .018, .008) for i in range(2)]
    if stufen: treppe(s, m + n * .06, n, w + .7, m[1], stufen, ton * 1.0, .38)
    if licht: s.laterne(m + q * (w / 2 + .72) + O * (h - .1) + n * .05, n)
def wehrschlot(s, x, z, y0, y1, w=.42, ton=.9, glut=False):
    """gedrungener Steinkamin, nach oben schmaler, Platte auf vier Steinen"""
    zug(s, rechteck(s, x - w, x + w, z - w, z + w, .05, .4, 2), y0, y1, STEIN, (ton,) * 3, w * .30, tonf=russton(s, y1, .5)); s.quader((x, y1 + .02, z), X, O, (w + .10, .07, w + .10), STEIN, s.zufall(.06) * ton * .8, .03, .01); s.quader((x, y1 + .10, z), X, O, (w * .6, .012, w * .6), LEINEN, (.02, .02, .02) if not glut else (.45, .09, .02), .003)
    if glut: gluehe(s)
    if s.grob: s.quader((x, y1 + .19, z), X, O, (w * .8, .13, w * .8), STEIN, (.10, .09, .09))
    for a in (-1, 1):
        for b in (-1, 1): s.quader((x + a * w * .72, y1 + .19, z + b * w * .72), X, O, (.10, .11, .10), STEIN, s.zufall(.12) * ton * .7, .03, .012)
    s.quader((x, y1 + .34, z), (1, .03, 0), O, (w + .08, .05, w + .08), SCHIEFER, s.zufall(.08) * .8, .02, .01)
def sturmseil(s, P, stein=True):
    """Tau über das Dach, an beiden Enden mit Steinen beschwert; P Punkte von Traufe zu Traufe"""
    P = [np.asarray(p, float) for p in P]
    if s.grob: return
    for a, b in zip(P[:-1], P[1:]): s.rund(a, b, .024, n=5, bild=LEINEN, ton=(.62, .50, .36), deckel=False)
    if stein:
        for p in (P[0], P[-1]): s.rund(p, p - O * .42, .02, n=5, bild=LEINEN, ton=(.62, .50, .36), deckel=False); s.quader(p - O * .56, einheit((1, .2, .3)), O, (.17, .15, .14), STEIN, s.zufall(.12), .07, .02)
def seil_am_dach(s, m, t, y, first, achse, x, ue=.45, dick=.10):
    """Sturmseil passend zu satteldach oder walmdach bei x längs des Firsts"""
    n = v3(0, 0, 1) if achse == 'x' else v3(1, 0, 0); a = v3(1, 0, 0) if achse == 'x' else v3(0, 0, 1); st = first / (t / 2 - .22); pr = _prof(st); W = t / 2 + ue; c = v3(m[0], y - float(pr(ue)), m[1]) + a * x; h = lambda w: float(pr(w)) + (dick * .55 + .10) * math.hypot(1, st); L = [c + n * sg * (W + .06 - k) + O * h(k) for sg in (-1,) for k in (0, .5, W * .55, W - .1)]; R = [c - (p - c) * [1, 0, 1] + O * (p - c)[1] for p in L[::-1]]; sturmseil(s, L[:-1] + [L[-1] + O * .10] + [R[0] + O * .10] + R[1:])
def dachsteine(s, m, b, t, y, first, achse, k, ue=.45):
    """lose Beschwersteine auf den Platten"""
    if s.grob: return
    n = v3(0, 0, 1) if achse == 'x' else v3(1, 0, 0); a = v3(1, 0, 0) if achse == 'x' else v3(0, 0, 1); st = first / (t / 2 - .22); pr = _prof(st); W = t / 2 + ue
    for _ in range(k): sg = s.r.choice((-1, 1)); w = s.r.uniform(.35, W * .6); x = s.r.uniform(-.5, .5) * (b - t * .8); s.quader(v3(m[0], y - float(pr(ue)) + float(pr(w)) + .20 * math.hypot(1, st), m[1]) + a * x + n * sg * (W - w), einheit(a + n * s.r.uniform(-.5, .5)), O + n * sg * st, (s.r.uniform(.13, .24), .09, s.r.uniform(.11, .17)), STEIN, s.zufall(.15), .06, .02)
def zinnen(s, a, b, n, y, g=.62, h=.62, dick=.42, ton=1.0, brust=.55):
    """Brüstung mit Zinnen und Deckplatten; Außenkante auf a-b"""
    a, b, n = v3(a[0], y, a[1]), v3(b[0], y, b[1]), np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); k = max(2, round(L / (g * 1.75))); c = -n * dick / 2; T = np.array([ton] * 3)
    for sg in (-1, 1): F = [p + c + n * sg * dick / 2 for p in ((a, b) if sg > 0 else (b, a))]; s.feld([F[0] - O * .05, F[1] - O * .05, F[1] + O * brust, F[0] + O * brust], STEIN, .6, T, n * sg, uv=lambda u, v, P: np.c_[(P @ q) / 1.8, -P[:, 1] / 1.8])
    s.feld([a + O * brust, b + O * brust, b + c * 2 + O * brust, a + c * 2 + O * brust], STEIN, .6, T, O)
    for i in range(k):
        m = a + q * (L * (i / (k - 1)) if k > 1 else 0) + c; m = m + q * (g / 2 - .02 if i == 0 else -g / 2 + .02 if i == k - 1 else 0); s.quader(m + O * (brust + h / 2), q, O, (g / 2, h / 2, dick / 2 - .005), STEIN, T * s.zufall(.10), .035, .014); s.quader(m + O * (brust + h + .04), q, O, (g / 2 + .05, .05, dick / 2 + .06), SCHIEFER, s.zufall(.08) * 1.15, .02, .008)
def staffelgiebel(s, a, b, n, y, first, k=5, dick=.46, ton=1.0):
    """Giebelmauer mit Treppenstufen, höher als das Dach"""
    a, b, n = v3(a[0], y, a[1]), v3(b[0], y, b[1]), np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); c = (a + b) / 2 - n * (dick / 2 - .08); B = L / 2 / (k + .5); T = np.array([ton] * 3)
    for sg in (-1, 1):
        for i in range(k): x = L / 2 - (i + .5) * B; h1 = first * (i + 1) / (k + .5) + .34; h0 = max(-.2, first * i / (k + .5) - .35); s.quader(c + q * sg * x + O * (h0 + h1) / 2, q, O, (B / 2 + .012, (h1 - h0) / 2, dick / 2), STEIN, T * s.zufall(.06), .03, .008); s.quader(c + q * sg * x + O * (h1 + .05), q, O, (B / 2 + .06, .055, dick / 2 + .07), SCHIEFER, s.zufall(.08) * 1.1, .02, .008)
    h1 = first + .42; s.quader(c + O * (first * .82 + h1) / 2, q, O, (B / 2 + .012, (h1 - first * .82) / 2, dick / 2), STEIN, T, .03, .008); s.quader(c + O * (h1 + .05), q, O, (B / 2 + .07, .055, dick / 2 + .08), SCHIEFER, None, .02, .008)
def anker(s, m, n, g=.26):
    """eiserner Maueranker"""
    if s.grob: return
    m, n = np.asarray(m, float), np.asarray(n, float); q = quer(n); [s.quader(m + n * .05, einheit(q * k + O), n, (g, .018, .032), LEINEN, EISEN, .006) for k in (-1, 1)]; s.quader(m + n * .07, q, O, (.06, .06, .03), LEINEN, np.array(EISEN) * 1.4, .015)
def feuerschale(s, x, z, y=0.0, h=.9, r=.36):
    """Eisenschale mit Glut auf drei Beinen"""
    for i in range(3): w = i * 2.094 + .5; s.balken((x + math.sin(w) * r * .95, y - .05, z + math.cos(w) * r * .95), (x + math.sin(w) * r * .5, y + h, z + math.cos(w) * r * .5), .12 if s.grob else .05, .12 if s.grob else .05, bild=LEINEN, ton=EISEN, wack=0)
    pr = [(0, .35), (.35, .8), (.85, 1.0), (1, 1.06)]; gi(s, lambda u, v: np.stack([x + np.sin(u * math.tau) * r * np.interp(v, *zip(*pr)), y + h - .12 + v * .26, z + np.cos(u * math.tau) * r * np.interp(v, *zip(*pr))], -1), 14, 4, LEINEN, (8, 1), ton=EISEN); s.quader((x, y + h + .06, z), X, O, (r * .70, .03, r * .70), LEINEN, (.45, .09, .02), .02); gluehe(s)
    for i in range(0 if s.grob else 9): w = i * 2.4; d = r * .75 * (i / 9) ** .5; s.quader((x + math.sin(w) * d, y + h + .11, z + math.cos(w) * d), (1, .3, i), O, (.085, .06, .07), LEINEN, (.45, .09, .02) if i % 2 else (.06, .05, .05), .025); gluehe(s) if i % 2 else 0
def haufen(s, x, z, r=.9, h=.6, ton=(.35, .33, .34), bild=STEIN):
    """Erz-, Kohle- oder Schlackehaufen"""
    f = lambda u, v: np.stack([x + np.sin(u * math.tau) * r * (1 - v) * (1 + .12 * np.sin(u * 19 + x)), -.05 + h * (v ** .8) + .04 * np.sin(u * 31 + v * 9), z + np.cos(u * math.tau) * r * (1 - v) * (1 + .12 * np.cos(u * 25))], -1); gi(s, f, 14, 4, bild, (8, 2), ton=ton)
    for i in range(0 if s.grob else round(26 * r)): w = s.r.random() * 6.3; d = s.r.random() ** .6 * r; g = s.r.uniform(.06, .13); s.quader((x + math.sin(w) * d, h * (1 - d / r) ** .8 + .0, z + math.cos(w) * d), (1, s.r.uniform(-.5, .5), i % 5 - 2), O, (g, g * .7, g * .85), bild, np.array(ton) * s.zufall(.3) * 1.2, .03, .015)
def barren(s, x, z, w=0.0, n=3, y=0.0, ton=(.30, .30, .33)):
    q = v3(math.cos(w), 0, math.sin(w)); p = quer(q)
    for j in range(n):
        for i in range(n - j): s.quader(v3(x, y + .06 + j * .115, z) + p * ((i - (n - j - 1) / 2) * .20), q, O, (.27, .05, .085), LEINEN, np.array(ton) * s.zufall(.12), .02)
