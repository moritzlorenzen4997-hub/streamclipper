"""Baut die Gebäude des Spiels: Fachwerk, Bruchstein, Reet und Schindeln als echte Geometrie, Eckenschatten eingerechnet.
Aufruf: python haeuser.py <assets/orte> [name ...]   (braucht nur mathutils aus bpy)
y zeigt nach oben, die Tür nach +z. Je Haus zwei Flächen: BAU (alles Feste) und BAU_HALME (Halmkanten mit Löchern).
TEXCOORD_1.x = Bildnummer aus stoffe.py, .y = Leuchten bei Nacht; COLOR_0 = Tönung, Alpha = Umgebungsschatten"""
import zlib, sys, json, math, random, numpy as np
import bpy  # macht mathutils verfügbar
from mathutils import Vector
from mathutils.bvhtree import BVHTree
HOLZ, PUTZ, REET, STEIN, BRETT, SCHINDEL, GLAS, LEINEN = range(8); QUADER, MODER = 10, 11; KACHEL = [1.25, 2.6, 1.4, 1.8, 1.6, 1.7, 1.0, .8, 1.6, 1.8, 2.4, 1.25]     # 8 Ziegel, 9 Schiefer: stoffe_b.py
# Lage der einzelnen Steine im Bild 10 (u0, v0, u1, v1), ausgegeben von stoffe_d.py
STEINE = [[0.022, 0.829, 0.195, 0.988], [0.219, 0.829, 0.52, 0.988], [0.543, 0.829, 0.736, 0.988], [0.76, 0.829, 0.999, 0.988], [0.141, 0.677, 0.474, 0.806], [0.497, 0.677, 0.772, 0.806], [0.795, 0.677, 1.117, 0.806], [0.056, 0.503, 0.297, 0.654], [0.321, 0.503, 0.558, 0.654], [0.582, 0.503, 0.773, 0.654], [0.796, 0.503, 1.032, 0.654], [0.156, 0.337, 0.508, 0.48], [0.532, 0.337, 0.753, 0.48], [0.776, 0.337, 1.133, 0.48], [0.145, 0.163, 0.33, 0.313], [0.353, 0.163, 0.654, 0.313], [0.678, 0.163, 0.91, 0.313], [0.934, 0.163, 1.122, 0.313], [0.126, 0.012, 0.355, 0.139], [0.378, 0.012, 0.587, 0.139], [0.61, 0.012, 0.818, 0.139], [0.842, 0.012, 1.103, 0.139]]
v3 = lambda *a: np.array(a, float)
def einheit(v): v = np.asarray(v, float); return v / max(1e-9, np.linalg.norm(v))
class Bau:
    rw = .35; fasemin = .036      # darunter (zweitkleinstes halbes Maß) keine gebrochenen Kanten
    grob = False      # leichte Fassung: Ferne, Schatten, Zerstörung
    def __init__(s, saat, putz=(1, 1, 1), holz=(1, 1, 1), reet=(1, 1, 1), stein=(1, 1, 1)):
        s.saat = saat; s.r = random.Random(saat); s.g = np.random.default_rng(saat); s.T = {0: [], 1: []}; s.ton = {HOLZ: holz, PUTZ: putz, REET: reet, STEIN: stein, BRETT: holz, SCHINDEL: (1, 1, 1), GLAS: (1, 1, 1), LEINEN: (1, 1, 1), 8: (1, 1, 1), 9: (1, 1, 1), 10: (1, 1, 1), 11: (1, 1, 1)}; s.ph = s.g.uniform(0, 6.3, 12)
    def dazu(s, P, N, U, F, bild, ton=None, leucht=0.0, fl=0):
        P = np.asarray(P, float); n = len(P); c = np.asarray(ton if ton is not None else (1, 1, 1), float) * np.asarray(s.ton.get(bild, (1, 1, 1)), float); s.T[fl].append([P, np.asarray(N, float), np.asarray(U, float), np.asarray(F, int), np.broadcast_to(c, (n, 3)).copy(), np.full(n, float(bild)), np.full(n, float(leucht))])
    def zufall(s, d=.14): a = 1 + s.r.uniform(-d, d); return np.array([a * (1 + s.r.uniform(-.03, .03)), a, a * (1 + s.r.uniform(-.04, .02))])
    def wind(s, p, k=1.0): """sanfte Unregelmäßigkeit über das ganze Haus"""; p = np.asarray(p); return np.sin(p[..., 0] * .9 * k + s.ph[0]) * np.cos(p[..., 2] * .8 * k + s.ph[1]) * .6 + np.sin(p[..., 0] * 2.3 * k + p[..., 2] * 1.7 * k + s.ph[2]) * .4
    def steinbild(s, p, a, hm):
        """einzelner Mauerstein: jede Seite zeigt genau einen Stein des Bildes, ohne fremde Fugen; p im Kasten, a = Achse der Seite"""
        u0, v0, u1, v1 = s.r_stein; b, c = (a + 1) % 3, (a + 2) % 3; b, c = (b, c) if hm[b] >= hm[c] else (c, b); l = min(1, hm[b] / max(hm[c], .01) / 1.6); return [u0 + (u1 - u0) * (.5 + p[b] / hm[b] * .5 * l), v0 + (v1 - v0) * (.5 + p[c] / hm[c] * .5)]
    # Quader mit gebrochenen Kanten: x-Achse, y-Achse, halbe Maße
    def quader(s, m, ax, ay, hm, bild=HOLZ, ton=None, fase=.018, wack=0.0, ohne='', kachel=None):
        if s.grob:
            l = sorted(hm)
            if bild != GLAS and (l[1] < .056 or l[2] < .13): return
            return s.leiste(m, ax, ay, hm, bild, ton, ohne)
        if sorted(hm)[1] < s.fasemin: return s.leiste(m, ax, ay, hm, bild, ton, ohne)
        ax = einheit(ax); az = einheit(np.cross(ax, ay)); ay = np.cross(az, ax); R = np.stack([ax, ay, az]); hm = np.asarray(hm, float); f = min(fase, hm.min() * .45); K = kachel or KACHEL[bild]; o = s.g.random(2) * 7; P = []; N = []; U = []; F = []; ix = {}
        W = s.g.uniform(-wack, wack, (2, 2, 2, 3))
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for sg in (-1, 1):
                for sb in (-1, 1):
                    for sc in (-1, 1):
                        p = np.zeros(3); p[a] = sg * hm[a]; p[b] = sb * (hm[b] - f); p[c] = sc * (hm[c] - f); n = np.zeros(3); n[a] = sg; q = [0, 0, 0]; q[a] = sg; q[b] = sb; q[c] = sc; ix[(a, *q)] = len(P); p = p + W[(q[0] + 1) // 2, (q[1] + 1) // 2, (q[2] + 1) // 2]; P.append(p); N.append(n); k = p + np.array([0, hm[0] * .37, 0]); U.append([(p[0] if a != 0 else p[2]) / K + o[0], (p[1] + (hm[1] + hm[2]) * 1.3 if a == 2 else p[2] if a == 1 else p[1]) / K + o[1]])
        if bild == QUADER and hm.max() < .95: s.r_stein = s.r.choice(STEINE); U = [s.steinbild(P[i], a, hm) for (a, *_), i in sorted(ix.items(), key=lambda k: k[1])]
        def fl(l):
            p = [P[i] for i in l]; n = np.cross(p[1] - p[0], p[2] - p[0]); m_ = sum(N[i] for i in l)
            if n @ m_ < 0: l = l[::-1]
            F.append([l[0], l[1], l[2]]);
            if len(l) == 4: F.append([l[0], l[2], l[3]])
        name = {(0, -1): '-x', (0, 1): '+x', (1, -1): '-y', (1, 1): '+y', (2, -1): '-z', (2, 1): '+z'}
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for sg in (-1, 1):
                if name[(a, sg)] in ohne.split(): continue
                l = []
                for sb, sc in ((-1, -1), (1, -1), (1, 1), (-1, 1)): q = [0] * 3; q[a] = sg; q[b] = sb; q[c] = sc; l.append(ix[(a, *q)])
                fl(l)
        for a in range(3):                      # zwölf Kanten
            b, c = (a + 1) % 3, (a + 2) % 3
            for sb in (-1, 1):
                for sc in (-1, 1):
                    if {name[(b, sb)], name[(c, sc)]} & set(ohne.split()): continue
                    l = []
                    for t, w in ((-1, b), (1, b), (1, c), (-1, c)): q = [0] * 3; q[a] = t; q[b] = sb; q[c] = sc; l.append(ix[(w, *q)])
                    fl(l)
        if f > .03 and not ohne.strip():          # stark gebrochene Kanten: auch die acht Ecken schließen
            for q in [(i, j, k) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]: fl([ix[(a, *q)] for a in range(3)])
        N2 = np.array(N) + np.sign(np.array(P)) * .16; N2 /= np.linalg.norm(N2, axis=1, keepdims=True); s.dazu(np.array(P) @ R + m, N2 @ R, U, F, bild, ton if ton is not None else s.zufall())
    def leiste(s, m, ax, ay, hm, bild, ton, ohne=''):
        ax = einheit(ax); az = einheit(np.cross(ax, ay)); ay = np.cross(az, ax); R = np.stack([ax, ay, az]); P = []; N = []; U = []; F = []; o = s.g.random(2) * 7; K = KACHEL[bild]; stein = bild == QUADER and max(hm) < .95; s.r_stein = s.r.choice(STEINE) if stein else None
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            if a == 0 and hm[0] > hm[1] * 6: continue            # Stirnseiten langer Leisten sieht man nicht
            for sg in (-1, 1):
                if s.grob and (a == 1 and sg < 0 and 'hinten' in ohne): continue
                k = len(P)
                for sb, sc in ((-1, -1), (1, -1), (1, 1), (-1, 1)): p = np.zeros(3); p[a] = sg * hm[a]; p[b] = sb * hm[b]; p[c] = sc * hm[c]; n = np.zeros(3); n[a] = sg; n[b] = sb * s.rw; n[c] = sc * s.rw; P.append(p); N.append(n / np.linalg.norm(n)); U.append(s.steinbild(p, a, hm) if stein else [(p[0] if a else p[1]) / K + o[0], (p[2] if a < 2 else p[1]) / K + o[1]])
                F += [[k, k + 1, k + 2], [k, k + 2, k + 3]]
        P = np.array(P) @ R + m; N = np.array(N) @ R; s.dazu(P, N, U, s.richt(P, N, np.array(F)), bild, ton if ton is not None else s.zufall())
    def balken(s, a, b, br=.16, ti=.14, oben=(0, 1, 0), bild=HOLZ, ton=None, wack=.008, fase=.02, ohne=''):
        a = np.asarray(a, float); b = np.asarray(b, float); d = b - a; l = np.linalg.norm(d)
        if abs(einheit(d) @ einheit(oben)) > .95: oben = (0, 0, 1)
        s.quader((a + b) / 2, d, oben, (l / 2, br / 2, ti / 2), bild, ton, fase, wack, ohne + (' hinten' if abs(oben[1]) < .3 else ''))
    def rund(s, a, b, r0, r1=None, n=8, bild=HOLZ, ton=None, deckel=True):
        if s.grob: n = min(n, 6); deckel = deckel and r0 > .12
        if s.grob and r0 < .03: return
        a = np.asarray(a, float); b = np.asarray(b, float); r1 = r0 if r1 is None else r1; d = einheit(b - a); x = einheit(np.cross(d, (0, 1, 0) if abs(d[1]) < .9 else (1, 0, 0))); y = np.cross(d, x); K = KACHEL[bild]; o = s.r.random() * 5; L = np.linalg.norm(b - a); P = []; N = []; U = []; F = []
        for i in range(n + 1):
            w = i / n * math.tau; q = x * math.cos(w) + y * math.sin(w)
            for p, r, u in ((a, r0, 0), (b, r1, L)): P.append(p + q * r); N.append(q); U.append([u / K + o, i / n * math.tau * r0 / K])
        for i in range(n): F += [[2 * i, 2 * i + 2, 2 * i + 1], [2 * i + 1, 2 * i + 2, 2 * i + 3]]
        if deckel:
            for p, r, sg in ((a, r0, -1), (b, r1, 1)):
                k = len(P); P.append(p); N.append(d * sg); U.append([o, o])
                for i in range(n): w = i / n * math.tau; q = x * math.cos(w) + y * math.sin(w); P.append(p + q * r); N.append(d * sg); U.append([o + math.cos(w) * r / K, o + math.sin(w) * r / K])
                F += [[k, k + 1 + (i if sg > 0 else (i + 1) % n), k + 1 + ((i + 1) % n if sg > 0 else i)] for i in range(n)]
        P = np.array(P); F = np.array(F); s.dazu(P, N, U, s.richt(P, np.array(N), F), bild, ton if ton is not None else s.zufall())
    @staticmethod
    def richt(P, N, F):
        F = np.asarray(F).copy(); n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); f = (n * N[F].sum(1)).sum(1) < 0; F[f] = F[f][:, ::-1]; return F
    def gitter(s, f, nu, nv, bild, kachel=None, ton=None, uv=None, leucht=0.0, aussen=None, tonf=None):
        """Fläche aus f(u, v) -> Punkte; Normalen aus der Form"""
        if s.grob: nu = max(1, math.ceil(nu / (2 if bild in (REET, LEINEN) else 3.5))); nv = max(1, math.ceil(nv / (2.3 if bild in (REET, LEINEN) else 3.5)))
        u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)); u = u.ravel(); v = v.ravel(); P = f(u, v); e = 1e-3; a = f(np.minimum(u + e, 1), v) - f(np.maximum(u - e, 0), v); b = f(u, np.minimum(v + e, 1)) - f(u, np.maximum(v - e, 0)); N = np.cross(a, b); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
        if aussen is not None and (N @ np.asarray(aussen, float)).mean() < 0: N = -N
        i = (np.arange(nv)[:, None] * (nu + 1) + np.arange(nu)[None]).ravel(); F = np.concatenate([np.c_[i, i + 1, i + nu + 2], np.c_[i, i + nu + 2, i + nu + 1]]); K = kachel or KACHEL[bild]; U = uv(u, v, P) if uv else np.c_[u * np.linalg.norm(f(np.array([1.]), np.array([.5])) - f(np.array([0.]), np.array([.5]))) / K, v * np.linalg.norm(f(np.array([.5]), np.array([1.])) - f(np.array([.5]), np.array([0.]))) / K] + s.g.random(2) * 5
        t = np.ones((len(P), 3)) * (1 if ton is None else np.asarray(ton, float))
        if tonf: t = t * tonf(u, v, P)
        s.dazu(P, N, U, s.richt(P, N, F), bild, t, leucht)
    def feld(s, p, bild, nmax=.45, ton=None, aussen=None, tonf=None, leucht=0.0, uv=None, kachel=None):
        """Viereck aus vier Ecken (unten links, unten rechts, oben rechts, oben links)"""
        p = [np.asarray(q, float) for q in p]; w = max(np.linalg.norm(p[1] - p[0]), np.linalg.norm(p[2] - p[3])); h = max(np.linalg.norm(p[3] - p[0]), np.linalg.norm(p[2] - p[1])); f = lambda u, v: (p[0] * ((1 - u) * (1 - v))[:, None] + p[1] * (u * (1 - v))[:, None] + p[2] * (u * v)[:, None] + p[3] * ((1 - u) * v)[:, None]); s.gitter(f, max(1, round(w / nmax)), max(1, round(h / nmax)), bild, kachel, ton, uv, leucht, aussen, tonf)
    # ── Bauteile ──
    def putzton(s, y0, y1):
        def f(u, v, P): t = np.clip((P[:, 1] - y0) / max(.1, y1 - y0), 0, 1); w = s.wind(P, 1.7) * .05; d = 1 - .30 * np.exp(-t * 6) + w; return np.c_[d, d * (1 - .03 * np.exp(-t * 6)), d * (1 - .10 * np.exp(-t * 6))]
        return f
    def fenster(s, m, n, w=.74, h=.86, laden=1, licht=1.0, blumen=False):
        n = np.asarray(n, float); q = np.cross((0, 1, 0), n); m = np.asarray(m, float); o = v3(0, 1, 0); g = m + n * .035; s.feld([g - q * w / 2 - o * h / 2, g + q * w / 2 - o * h / 2, g + q * w / 2 + o * h / 2, g - q * w / 2 + o * h / 2], GLAS, 9, aussen=n, leucht=licht, uv=lambda u, v, P: np.c_[u * .5 if w < 1 else u, 1 - v * .8])
        for a, b, d in ((-q * (w / 2 + .04) - o * (h / 2 + .10), -q * (w / 2 + .04) + o * (h / 2 + .10), .10), (q * (w / 2 + .04) - o * (h / 2 + .10), q * (w / 2 + .04) + o * (h / 2 + .10), .10)): s.balken(m + n * .05 + a, m + n * .05 + b, d, .14, n)
        s.balken(m + n * .05 - q * (w / 2 + .13) + o * (h / 2 + .06), m + n * .05 + q * (w / 2 + .13) + o * (h / 2 + .06), .15, .12, n); s.balken(m + n * .08 - q * (w / 2 + .16) - o * (h / 2 + .06), m + n * .08 + q * (w / 2 + .16) - o * (h / 2 + .06), .24, .08, n); s.balken(m + n * .05 - o * h / 2, m + n * .05 + o * h / 2, .05, .04, n); s.balken(m + n * .05 - q * w / 2 + o * h * .12, m + n * .05 + q * w / 2 + o * h * .12, .05, .04, n)
        if laden:
            lb = w * .52
            for sg in (-1, 1):
                a = s.r.uniform(.05, .28); d = q * sg * math.cos(a) + n * math.sin(a); c = m + q * sg * (w / 2 + .10) + n * .11 + d * lb / 2; t = s.zufall(.10) * (.95, .95, .95); s.quader(c, d, o, (lb / 2, h / 2 + .03, .02), BRETT, t, .008); nn = np.cross(d, o) * sg; nn = nn if nn @ n > 0 else -nn
                for y in (-.28, .28): s.quader(c + nn * .032 + o * h * y, d, o, (lb / 2 - .02, .045, .016), HOLZ, t * .8, .006)
        if blumen:
            c = m + n * .24 - o * (h / 2 + .13); s.quader(c, q, o, (w / 2 + .04, .09, .10), BRETT, s.zufall(), .012)
            for i in range(9): p = c + q * s.r.uniform(-w / 2, w / 2) + n * s.r.uniform(-.06, .09) + o * .07; s.halm(p, p + v3(s.r.uniform(-.07, .07), s.r.uniform(.17, .28), 0) + n * s.r.uniform(-.02, .10), q * .13, 2 + i % 2, (1, 1, 1))
    def halm(s, a, b, br, art, ton):
        """Karte aus dem Halmbild: art 0 Halme lang, 1 Halme kurz, 2 und 3 Blumen"""
        if s.grob: return
        a = np.asarray(a, float); b = np.asarray(b, float); P = np.array([a - br, a + br, b + br, b - br]); n = einheit(np.cross(br, b - a)); n = n if n[1] > -.2 else -n; k = s.r.random() * .3 if art < 2 else 0; u0, u1 = (art % 2 * .5 + .01 + k * .5, art % 2 * .5 + .34 + k * .5) if art < 2 else ((art - 2) * .5 + .01, (art - 1) * .5 - .01); V0, V1 = (0.02, .49) if art < 2 else (.98, .51); s.T[1].append([P, np.tile(einheit(n + v3(0, .5, 0)), (4, 1)), np.array([[u0, V0], [u1, V0], [u1, V1], [u0, V1]]), np.array([[0, 1, 2], [0, 2, 3]]), np.tile(np.asarray(ton, float) * (s.ton[REET] if art < 2 else (1, 1, 1)), (4, 1)), np.full(4, 8.), np.zeros(4)])
    def tuer(s, m, n, w=.98, h=2.02, stufen=2, bogen=False, licht=True):
        n = np.asarray(n, float); q = np.cross((0, 1, 0), n); o = v3(0, 1, 0); m = np.asarray(m, float); k = 1 if s.grob else 6; t = s.zufall(.08) * .8
        for i in range(k): s.quader(m + q * (w * ((i + .5) / k - .5)) + n * .04 + o * h / 2, o, q, (h / 2, w / k / 2 - .004, .028), BRETT, t * (1 + s.r.uniform(-.1, .1)), .010, .003)
        for y in (.30, h - .32): s.quader(m + n * .078 + o * y - q * .05, q, o, (w / 2 - .06, .035, .008), LEINEN, (.10, .10, .11), .004)
        s.rund(m + n * .07 + q * w * .34 + o * h * .48, m + n * .13 + q * w * .34 + o * h * .48, .028, .034, 6, LEINEN, (.16, .15, .14))
        for sg in (-1, 1): s.balken(m + q * sg * (w / 2 + .09) + n * .05 - o * .02, m + q * sg * (w / 2 + .09) + n * .05 + o * (h + .1), .19, .20, n)
        s.balken(m + n * .06 - q * (w / 2 + .26) + o * (h + .10), m + n * .06 + q * (w / 2 + .26) + o * (h + .10), .22, .22, n); y = m[1]
        for i in range(stufen): hh = y * (stufen - i) / stufen; t_ = .30 + i * .30; s.quader(v3(m[0], hh / 2 - .15, m[2]) + n * (t_ / 2 + .0), q, o, (w / 2 + .20 + i * .12, hh / 2 + .15, t_ / 2 + .02), STEIN, s.zufall(.08) * 1.1, .03, .012)
        if licht: s.laterne(m + q * (w / 2 + .46) + o * (h - .05) + n * .06, n)
    def laterne(s, p, n):
        n = np.asarray(n, float); p = np.asarray(p, float); e = (.09, .09, .10); q = np.cross((0, 1, 0), n); o = v3(0, 1, 0); s.balken(p, p + n * .34, .03, .03, bild=LEINEN, ton=e, wack=0); s.balken(p - o * .22, p + n * .24, .022, .022, bild=LEINEN, ton=e, wack=0); c = p + n * .30 - o * .24; s.quader(c + o * .13, q, o, (.085, .018, .085), LEINEN, e, .01); s.quader(c + o * .17, q, o, (.045, .03, .045), LEINEN, e, .01); s.quader(c - o * .13, q, o, (.08, .014, .08), LEINEN, e, .006)
        for a in (-1, 1):
            for b in (-1, 1): s.quader(c + q * a * .068 + n * b * .068, o, q, (.12, .008, .008), LEINEN, e, .002)
        s.quader(c - o * .01, q, o, (.055, .10, .055), GLAS, (1, 1, 1), .01); s.T[0][-1][6][:] = 2.4; s.T[0][-1][2][:] = .13
    def sockel(s, a, b, n, y1, y0=-2.0, dick=.09, ecke=True):
        """Bruchsteinband von a nach b (x, z), Außenseite n"""
        a = v3(a[0], 0, a[1]); b = v3(b[0], 0, b[1]); n = np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); H = y1 - y0
        def f(u, v): p = a + (b - a) * u[:, None] + n * dick; p = p + n * ((np.sin(u * L * 5.1 + v * 9 + s.ph[3]) * np.sin(v * H * 6 + u * L * 2 + s.ph[4])) * .018 * (u * (1 - u) > 0) - .05 * np.clip((v - .95) / .05, 0, 1))[:, None]; p[:, 1] = y0 + v * H; return p
        s.gitter(f, max(2, round(L / .4)), max(3, round(H / .38)), STEIN, aussen=n, uv=lambda u, v, P: np.c_[(P @ q) / KACHEL[STEIN] + s.ph[5], -P[:, 1] / KACHEL[STEIN]], tonf=lambda u, v, P: (1 - .32 * np.exp(-np.clip(P[:, 1], 0, 9) * 3.5))[:, None] * np.array([1, 1.02, .95]))
        s.feld([a + n * (dick - .05) + v3(0, y1, 0), b + n * (dick - .05) + v3(0, y1, 0), b - n * .1 + v3(0, y1 + .015, 0), a - n * .1 + v3(0, y1 + .015, 0)], STEIN, .6, aussen=(0, 1, 0))
        if ecke and not s.grob:
            y = -.12; i = 0
            while y < y1 - .08:
                h = s.r.uniform(.20, .30); l = .30 if i % 2 else .20; h = min(h, y1 - y + .02)
                for p, sg in ((a, 1), (b, -1)): s.quader(p + q * sg * (l - dick - .06) + n * (dick - .14) + v3(0, y + h / 2, 0), q, (0, 1, 0), (l, h / 2 - .008, .20), STEIN, s.zufall(.16) * 1.1, .03, .012)
                y += h; i += 1
        for _ in range(0 if s.grob else int(L * 1.3)): t = s.r.uniform(.08, .92); w = s.r.uniform(.12, .24); s.quader(a + (b - a) * t + n * (dick - .03) + v3(0, s.r.uniform(.05, max(.06, y1 - .12)), 0), q + v3(0, s.r.gauss(0, .06), 0), (0, 1, 0), (w, s.r.uniform(.07, .11), .085), STEIN, s.zufall(.2) * 1.05, .035, .014)
    def fachwerk(s, a, b, n, y0, h, felder=None, oeff=(), riegel=(.52,), streben=True, D=.17, bild=PUTZ, sich=True):
        """Wand von a nach b (x, z). oeff: (Lage 0-1, 'f'|'t', dicts)"""
        a = v3(a[0], y0, a[1]); b = v3(b[0], y0, b[1]); n = np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); o = v3(0, 1, 0)
        s.feld([a, b, b + o * h, a + o * h], bild, .42, aussen=n, tonf=s.putzton(y0, y0 + h), uv=lambda u, v, P: np.c_[(P @ q) / KACHEL[bild] + s.ph[6], -P[:, 1] / KACHEL[bild]]); k = felder or max(2, round(L / 1.35)); st = [i / k for i in range(k + 1)]; frei = []
        for t, art, kw in oeff: w = kw.get('w', .98 if art == 't' else .74); frei.append((t - (w / 2 + .20) / L, t + (w / 2 + .20) / L, art, t))
        st = [t for t in st if t in (0, 1) or not any(x < t < y for x, y, _, _ in frei)]; m = n * .0
        for t in st: s.balken(a + q * L * t + m, a + q * L * t + m + o * h, D if t not in (0, 1) else D * 1.15, D, n)
        s.balken(a + m - q * .06 + o * D / 2, b + m + q * .06 + o * D / 2, D * 1.1, D * 1.12, n); s.balken(a + m - q * .10 + o * (h - D / 2), b + m + q * .10 + o * (h - D / 2), D * 1.1, D * 1.12, n)
        for y in riegel:
            for x0, x1 in zip(st[:-1], st[1:]):
                w = [(x, z) for x, z, art, t in frei if x0 < t < x1 and (art == 't' or True)]
                if w: continue
                s.balken(a + q * L * x0 + o * h * y, a + q * L * x1 + o * h * y, D * .9, D * .9, n)
            for x, z, art, t in frei:
                if art == 'f': i = max(j for j in range(len(st)) if st[j] < t); s.balken(a + q * L * st[i] + o * h * .36, a + q * L * st[i + 1] + o * h * .36, D * .9, D * .9, n)
        if streben:
            y = riegel[0] if riegel else 1.0
            for i, sg in ((0, 1), (len(st) - 2, -1)):
                x0, x1 = st[i], st[i + 1]; besetzt = any(x0 < t < x1 for _, _, art, t in frei if art == 't'); yy = .36 if any(x0 < t < x1 for _, _, _, t in frei) else y
                if besetzt or (x1 - x0) * L < .5: continue
                p0, p1 = (x0, x1) if sg > 0 else (x1, x0); s.balken(a + q * L * p0 + o * D, a + q * L * p1 + o * (h * yy - D * .3), D * .78, D * .74, n)
        for t, art, kw in oeff:
            p = a + q * L * t; kw = dict(kw)
            if art == 'f': s.fenster(p + o * h * kw.pop('y', .66), n, **kw)
            else: s.tuer(p + o * kw.pop('ab', 0), n, **kw)
    def giebel(s, a, b, n, y, first, fenster=True, D=.16, bild=PUTZ, blick=None, laden=0):
        """Dreieck über der Wand a-b"""
        a = v3(a[0], y, a[1]); b = v3(b[0], y, b[1]); n = np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); o = v3(0, 1, 0); c = (a + b) / 2
        def f(u, v): w = (1 - v * .985); return c + (u - .5)[:, None] * (q * L)[None] * w[:, None] + o[None] * (v * first)[:, None]
        s.gitter(f, max(4, round(L / .45)), max(4, round(first / .4)), bild, aussen=n, uv=lambda u, v, P: np.c_[(P @ q) / KACHEL[bild] + s.ph[6], -P[:, 1] / KACHEL[bild]], tonf=lambda u, v, P: (1.0 + s.wind(P, 1.7) * .05)[:, None])
        for sg in (-1, 1): s.balken(c + q * sg * L / 2, c + o * first, D * 1.1, D, n)
        y1 = .44; w = L / 2 * (1 - y1); s.balken(c - q * w + o * first * y1, c + q * w + o * first * y1, D, D, n); s.balken(c + o * first * (y1 if fenster else 0), c + o * first, D, D, n)
        for t in ((-.30, .30) if L > 4.4 else (-.27, .27)): s.balken(c + q * L * t, c + q * L * t + o * first * y1, D, D, n)
        for sg in (-1, 1): s.balken(c + q * sg * L * .30, c + q * sg * L * .02 + o * first * (y1 + .22), D * .8, D * .7, n) if not fenster else s.balken(c + q * sg * L * .46 + o * .1, c + q * sg * L * .30 + o * first * (y1 - .08), D * .8, D * .7, n)
        if fenster: s.fenster(c + o * first * .215 + n * .0, n, min(.74, L * .13), min(.62, first * .24), laden)
    def reetdach(s, mitte, b, t, y, first, achse='x', ue=.5, ug=.42, dick=.30, nu=None, nv=9, saege=True, tief=None):
        """b längs des Firsts, t quer. y = Traufhöhe der Wand, first = Höhe darüber"""
        A, Q = (v3(1, 0, 0), v3(0, 0, 1)) if achse == 'x' else (v3(0, 0, 1), v3(-1, 0, 0)); c = v3(mitte[0], y, mitte[1]); o = v3(0, 1, 0); st = first / (t / 2); L = b / 2 + ug; W = t / 2 + ue; nu = nu or round(2 * L / .5); nn = math.hypot(1, st)
        def lin(x, w, sg, d):          # x längs, w quer 0..W, d = Abstand über der Sparrenebene
            z = first - st * w + .10 * st * np.clip((w - t / 2 * .75) / (W - t / 2 * .75), 0, 1) ** 2 * (W - t / 2 * .75) - .05 * first * .5 * (1 - (x / L) ** 2) * np.clip(1 - w / W, 0, 1); p = c + A * x[:, None] + Q * (sg * (w + d * st / nn))[:, None] + o * (z + d / nn)[:, None]; return p
        def decke(sg):
            def f(u, v):
                x = (u * 2 - 1) * L; w = np.maximum(v * W, 0); rand = np.minimum((1 - np.abs(u * 2 - 1)) * L / .22, 1); un = np.minimum((1 - v) * W / .20, 1); d = dick * (.42 + .58 * np.sqrt(np.clip(1 - (1 - rand) ** 2, 0, 1)) * np.sqrt(np.clip(1 - (1 - un) ** 2, 0, 1))); d = d + .035 * np.sin(x * 1.9 + s.ph[7] + sg) * np.sin(w * 2.1 + s.ph[8]) + .016 * np.sin(x * 6.1 + w * 3 + s.ph[9]); fi = np.clip(1 - w / .22, 0, 1); d = d - dick * .30 * fi ** 2; q = lin(x, w, sg, d); q -= Q * (sg * d * st / nn * np.clip(1 - w / .3, 0, 1))[:, None]; return q
            return f
        for sg in (-1, 1):
            f = decke(sg); s.gitter(f, nu, nv, REET, aussen=o + Q * sg, uv=lambda u, v, P: np.c_[u * 2 * L / KACHEL[REET] + s.ph[10], v * W * nn / KACHEL[REET] + s.ph[11]], tonf=lambda u, v, P: s.reetton(u, v, P, W))
            # Unterseite, Traufkante und Ortgang: dunkle Halmenden
            g = lambda u, v: lin((u * 2 - 1) * (L - .02), .02 + v * (W - .02), sg, np.zeros(len(u))); s.gitter(g, max(2, nu // 3), 3, REET, aussen=-o, ton=(.42, .36, .30))
            k = lambda u, v: lin((u * 2 - 1) * L, np.full(len(u), W), sg, 0 * v) * (1 - v)[:, None] + f(u, np.ones(len(u))) * v[:, None]; s.gitter(k, nu, 1, REET, aussen=Q * sg - o * .3, ton=(.62, .54, .44), kachel=.5)
            for e in (0., 1.): k = lambda u, v, e=e: lin(np.full(len(u), (e * 2 - 1) * L), u * W, sg, 0 * v) * (1 - v)[:, None] + f(np.full(len(u), e), u) * v[:, None]; s.gitter(k, nv, 1, REET, aussen=A * (e * 2 - 1), ton=(.66, .57, .46), kachel=.5)
            # Halme an Traufe und Ortgang
            i = 0; x = -L + .1
            while x < L - .1:
                u = np.array([(x / L + 1) / 2]); p = f(u, np.array([.985]))[0]; r = einheit(f(u, np.array([.95]))[0] - f(u, np.array([.75]))[0]); s.halm(p - r * .20 + o * .02, p + r * s.r.uniform(.12, .20) - o * .05, A * .24, i % 2, s.zufall(.1) * .98); x += .36; i += 1
            for e in (-1, 1):
                w = .25
                while w < W: u = np.array([(e + 1) / 2]); p = f(u, np.array([w / W]))[0]; r = einheit(A * e * .7 + Q * sg * .5 - o * .75); s.halm(p - r * .10 + o * .02, p + r * s.r.uniform(.13, .20), einheit(Q * sg - o * st) * .20, i % 2, s.zufall(.1) * .92); w += .34; i += 1
            for i in range(0 if s.grob else max(3, round(b / 1.1)) + 1): x = -b / 2 + .1 + i * (b - .2) / max(3, round(b / 1.1)); p0, p1 = lin(np.array([x, x]), np.array([W - .10, .1]), sg, np.array([-.05, -.05])); s.balken(p0, p1, .09, .11, A)
        # Firsthaube mit gezacktem Rand und Haselruten
        z = lambda x: 1.0
        for sg in (-1, 1):
            zl = .62; f = decke(sg)
            def kappe(u, v): x = u * 2 * L - L; k = .47 + .11 * np.abs(((x / zl) % 1) * 2 - 1) if saege else .5; w = v * k; p = f(u, w / W); return p + o * (.085 * np.sqrt(np.clip(1 - (v * .97) ** 6, 0, 1)) + .0)[:, None] + Q * (sg * .03 * v)[:, None]
            s.gitter(kappe, max(8, round(2 * L / (zl / 4))), 4, REET, aussen=o + Q * sg, ton=(.90, .84, .74), uv=lambda u, v, P: np.c_[u * 2 * L / KACHEL[REET], v * .55 / KACHEL[REET] + .3], tonf=lambda u, v, P: (1 - .25 * np.clip(v - .8, 0, 1) * 5)[:, None])
            for w in (.16, .36):
                n_ = max(3, round(2 * L / 1.4)); ps = [kappe(np.array([i / n_ * .97 + .015]), np.array([w / .52]))[0] + o * .012 for i in range(n_ + 1)]
                for p0, p1 in zip(ps[:-1], ps[1:]): s.balken(p0, p1, .026, .026, ton=(.75, .62, .45), wack=.004, fase=.006)
            n_ = max(4, round(2 * L / .62))
            for i in range(n_): u0, u1 = (i + .1) / n_, (i + .9) / n_; p0 = kappe(np.array([u0]), np.array([.16 / .52 if i % 2 else .36 / .52]))[0]; p1 = kappe(np.array([u1]), np.array([.36 / .52 if i % 2 else .16 / .52]))[0]; s.balken(p0 + o * .012, p1 + o * .012, .022, .022, ton=(.75, .62, .45), wack=.004, fase=.005)
    def reetton(s, u, v, P, W): d = 1 + s.wind(P, .8) * .10 - .16 * np.clip((v - .82) / .18, 0, 1); m = np.clip(s.wind(P[:, [2, 1, 0]], 1.3) * .8 - .15, 0, 1) * .55; return np.c_[d * (1 - m * .42), d * (1 - m * .12), d * (1 - m * .45)]
    def schindeldach(s, mitte, b, t, y, first, achse='x', ue=.5, ug=.4, dick=.12, ton=(1, 1, 1)):
        A, Q = (v3(1, 0, 0), v3(0, 0, 1)) if achse == 'x' else (v3(0, 0, 1), v3(-1, 0, 0)); c = v3(mitte[0], y, mitte[1]); o = v3(0, 1, 0); st = first / (t / 2); L = b / 2 + ug; W = t / 2 + ue; nn = math.hypot(1, st)
        def lin(x, w, sg, d): z = first - st * w + .16 * st * np.clip((w - t * .33) / (W - t * .33), 0, 1) ** 2 * (W - t * .33) - .04 * first * (1 - (x / L) ** 2) * np.clip(1 - w / W, 0, 1); return c + A * x[:, None] + Q * (sg * (w + d * st / nn))[:, None] + o * (z + d / nn)[:, None]
        for sg in (-1, 1):
            f = lambda u, v: lin((u * 2 - 1) * L, .0 + v * W, sg, dick + .02 * np.sin(u * L * 5 + v * 4)); s.gitter(f, round(2 * L / .6), 8, SCHINDEL, aussen=o + Q * sg, ton=ton, uv=lambda u, v, P: np.c_[u * 2 * L / KACHEL[SCHINDEL], v * W * nn / KACHEL[SCHINDEL]], tonf=lambda u, v, P: s.reetton(u, v, P, W))
            s.gitter(lambda u, v: lin((u * 2 - 1) * L, v * W, sg, 0 * v), 4, 3, BRETT, aussen=-o, ton=(.5, .5, .5)); p = lin(np.array([-L, L]), np.array([W, W]), sg, np.array([dick / 2] * 2)); s.balken(p[0], p[1], dick * 1.5, .07, einheit(o + Q * sg))
            for e in (-1, 1): p = lin(np.array([e * L] * 2), np.array([W + .04, 0.]), sg, np.array([dick * .4] * 2)); s.balken(p[0], p[1], .24, .07, einheit(o + Q * sg))
            k = max(3, round(b / 1.2))
            for i in range(k + 1): x = -b / 2 + .1 + i * (b - .2) / k; p0, p1 = lin(np.array([x, x]), np.array([W - .06, .1]), sg, np.array([-.06, -.06])); s.balken(p0, p1, .10, .12, A)
        for i in range(round(2 * L / .5)): x = -L + (i + .5) * 2 * L / round(2 * L / .5); p = lin(np.array([x]), np.array([0.]), 1, np.array([dick]))[0]; [s.quader(p + Q * sg * .10 + o * (.02 - .10 * st * .5), A, einheit(Q * sg - o * st), (.27, .15, .02), SCHINDEL, s.zufall(.15), .006) for sg in (-1, 1)]
    def schlot(s, x, z, y0, y1, w=.42):
        for a, b, n in (((x - w, z + w), (x + w, z + w), (0, 0, 1)), ((x + w, z - w), (x - w, z - w), (0, 0, -1)), ((x + w, z + w), (x + w, z - w), (1, 0, 0)), ((x - w, z - w), (x - w, z + w), (-1, 0, 0))): a = v3(a[0], y0, a[1]); b = v3(b[0], y0, b[1]); q = einheit(b - a); s.feld([a, b, b + v3(0, y1 - y0, 0), a + v3(0, y1 - y0, 0)], STEIN, .4, aussen=n, uv=lambda u, v, P, q=q: np.c_[P @ q / KACHEL[STEIN] + .3, -P[:, 1] / KACHEL[STEIN]])
        y = y0 + .1 if not s.grob else y1; i = 0
        while y < y1:
            for a in (-1, 1):
                for b in (-1, 1): l = (.21, .13) if (i + (a * b > 0)) % 2 else (.13, .21); s.quader(v3(x + a * (w - l[0] + .025), y, z + b * (w - l[1] + .025)), (1, 0, 0), (0, 1, 0), (l[0], .105, l[1]), STEIN, s.zufall(.18), .025, .01)
            y += .225; i += 1
        s.quader(v3(x, y1 + .04, z), (1, 0, 0), (0, 1, 0), (w + .09, .07, w + .09), STEIN, s.zufall(.1), .03, .012); s.quader(v3(x, y1 + .12, z), (1, 0, 0), (0, 1, 0), (w * .6, .02, w * .6), LEINEN, (.02, .02, .02), .005)
    def fass(s, x, z, h=.95, r=.34, y=0.0):
        t = s.zufall(.12); k = 14; pr = [(0, .84), (.18, .95), (.5, 1.0), (.82, .95), (1, .84)]; W = [i / k * math.tau for i in range(k + 1)]
        f = lambda u, v: np.stack([x + np.cos(u * math.tau) * r * np.interp(v, *zip(*pr)), y + v * h, z + np.sin(u * math.tau) * r * np.interp(v, *zip(*pr))], -1); s.dreh(f, k, 5, BRETT, t, (x, z), lambda u, v, P: np.c_[u * 1.35, v * .6]); s.quader(v3(x, y + h - .05, z), (1, 0, 0), (0, 1, 0), (r * .60, .012, r * .60), BRETT, t * .7, .005)
        for v0 in (.10, .30, .70, .90): g = lambda u, v, v0=v0: np.stack([x + np.cos(u * math.tau) * (r * np.interp(v0, *zip(*pr)) + .008), y + (v0 + (v - .5) * .055) * h, z + np.sin(u * math.tau) * (r * np.interp(v0, *zip(*pr)) + .008)], -1); s.dreh(g, k, 1, LEINEN, (.12, .11, .11), (x, z), None)
        w = np.array([[x, y + h - .03, z]]); 
    def dreh(s, f, nu, nv, bild, ton, m, uv):
        if s.grob: nu = min(nu, 7); nv = max(1, nv // 3)
        u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)); u = u.ravel(); v = v.ravel(); P = f(u, v); N = P - v3(m[0], 0, m[1]); N[:, 1] = 0; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); i = (np.arange(nv)[:, None] * (nu + 1) + np.arange(nu)[None]).ravel(); F = np.concatenate([np.c_[i, i + 1, i + nu + 2], np.c_[i, i + nu + 2, i + nu + 1]]); s.dazu(P, N, uv(u, v, P) if uv else np.c_[u, v], s.richt(P, N, F), bild, ton)
    def kiste(s, x, z, g=.32, w=.3, y=0.0):
        a = v3(math.cos(w), 0, math.sin(w)); b = v3(-math.sin(w), 0, math.cos(w)); t = s.zufall(.12); m = v3(x, y + g, z); s.quader(m, a, (0, 1, 0), (g - .02, g - .02, g - .02), BRETT, t, .008)
        for p in (-1, 1):
            for q in (-1, 1): s.quader(m + a * p * (g - .02) + b * q * (g - .02), (0, 1, 0), a, (g, .035, .035), HOLZ, t * .8, .008); s.quader(m + a * p * (g - .02) + v3(0, q * (g - .02), 0), b, (0, 1, 0), (g, .035, .035), HOLZ, t * .8, .008); s.quader(m + b * p * (g - .02) + v3(0, q * (g - .02), 0), a, (0, 1, 0), (g, .035, .035), HOLZ, t * .8, .008)
    def holzstoss(s, a, q, n, l, h):
        """Scheite, Stirnseiten nach n"""
        a = np.asarray(a, float); q = np.asarray(q, float); n = np.asarray(n, float); y = .09; k = 0
        while y < h:
            x = .09 + (k % 2) * .085
            while x < l - .05: r = s.r.uniform(.070, .092); p = a + q * x + v3(0, y, 0); s.rund(p, p + n * s.r.uniform(.40, .48), r, n=6, ton=s.zufall(.2) * 1.15); x += .172
            y += .150; k += 1
        for x in (0, l): s.balken(a + q * x + n * .2, a + q * x + n * .2 + v3(0, h + .15, 0), .07, .07)
    def bank(s, a, q, n, l=1.5):
        a = np.asarray(a, float); q = np.asarray(q, float); n = np.asarray(n, float); t = s.zufall(.1); s.quader(a + n * .22 + v3(0, .45, 0), q, (0, 1, 0), (l / 2, .035, .17), BRETT, t, .012, .004)
        for sg in (-1, 1): s.quader(a + n * .22 + q * sg * (l / 2 - .2) + v3(0, .21, 0), (0, 1, 0), q, (.21, .05, .13), HOLZ, t * .85, .012)
    def vordach(s, a, b, n, y, tief=1.4, ab=.45, pfosten=2, bild=SCHINDEL, unten=0.0):
        """Pultdach an der Wand a-b"""
        a = v3(a[0], y, a[1]); b = v3(b[0], y, b[1]); n = np.asarray(n, float); q = einheit(b - a); o = v3(0, 1, 0); L = np.linalg.norm(b - a); f = lambda u, v: a + (b - a) * u[:, None] + (n * tief - o * ab) * v[:, None] + o * (.07 + .02 * np.sin(u * L * 4))[:, None]; s.gitter(f, max(2, round(L / .5)), 3, bild, aussen=o, uv=lambda u, v, P: np.c_[u * L / KACHEL[bild], v * math.hypot(tief, ab) / KACHEL[bild]]); s.gitter(lambda u, v: f(u, v) - o * .07, 2, 2, BRETT, aussen=-o, ton=(.6, .6, .6)); s.balken(a + n * tief - o * (ab - .03) - q * .05, b + n * tief - o * (ab - .03) + q * .05, .13, .06, o)
        for sg in (a, b): s.balken(sg - o * .0 + o * .03, sg + n * tief - o * (ab - .03), .12, .05, o)
        for i in range(pfosten): t = i / max(1, pfosten - 1); p = a + q * (.12 + (L - .24) * t) + n * (tief - .15); s.balken(v3(p[0], unten - .6, p[2]), v3(p[0], y - ab * .9 - .02, p[2]), .15, .15, n); [s.balken(v3(p[0], y - ab - .48, p[2]), v3(p[0], y - ab - .04, p[2]) + q * k * .42, .09, .09, n) for k in (-1, 1) if 0 <= t + k * .1 <= 1]
        s.balken(a + n * (tief - .15) - o * (ab * .9 + .06), b + n * (tief - .15) - o * (ab * .9 + .06), .13, .12, n)
    # ── Zubehör für Werkstatt, Markt und Hof ──
    def tor(s, m, n, w=2.4, h=2.5, offen=0.0):
        """zweiflügeliges Brettertor mit Kreuzstreben"""
        n = np.asarray(n, float); q = np.cross((0, 1, 0), n); o = v3(0, 1, 0); m = np.asarray(m, float)
        for sg in (-1, 1):
            t = s.zufall(.08) * .9; an = m + q * sg * w / 2 + n * .06; d = einheit(-q * sg * math.cos(offen) + n * math.sin(offen)); nn = np.cross(o, d); nn = nn if nn @ n > 0 else -nn; k = 1 if s.grob else 6; b = w / 2 - .02
            for i in range(k): s.quader(an + d * b * (i + .5) / k + o * h / 2, o, d, (h / 2, b / k / 2 - .004, .028), BRETT, t * (1 + s.r.uniform(-.1, .1)), .01, .003)
            for y in (.25, h - .28): s.balken(an + o * y + nn * .05, an + d * b + o * y + nn * .05, .14, .045, nn, ton=t * .85)
            s.balken(an + o * .32 + nn * .05 + d * .06, an + d * (b - .06) + o * (h - .35) + nn * .05, .13, .04, nn, ton=t * .85)
            s.balken(m + q * sg * (w / 2 + .11) + n * .05, m + q * sg * (w / 2 + .11) + n * .05 + o * (h + .1), .22, .22, n)
        s.balken(m + n * .07 - q * (w / 2 + .3) + o * (h + .14), m + n * .07 + q * (w / 2 + .3) + o * (h + .14), .26, .24, n)
    def zaun(s, a, b, h=1.0, y=0.0):
        a = v3(a[0], y, a[1]); b = v3(b[0], y, b[1]); L = np.linalg.norm(b - a); k = max(1, round(L / 1.6)); o = v3(0, 1, 0)
        for i in range(k + 1): p = a + (b - a) * i / k; s.balken(p - o * .6, p + o * (h + s.r.uniform(0, .12)), .13, .13, (b - a), wack=.015)
        for y_ in (.42, .86):
            for i in range(k): s.balken(a + (b - a) * (i / k - .02) + o * h * (y_ + s.r.uniform(-.03, .03)), a + (b - a) * ((i + 1) / k + .02) + o * h * (y_ + s.r.uniform(-.03, .03)), .11, .06, o, wack=.012)
    def tisch(s, x, z, w=0.0, l=1.7, y=0.0, bank=True):
        q = v3(math.cos(w), 0, math.sin(w)); n = v3(-math.sin(w), 0, math.cos(w)); m = v3(x, y, z); t = s.zufall(.1); o = v3(0, 1, 0)
        for i in (-1, 0, 1): s.quader(m + n * i * .245 + o * .76, q, o, (l / 2, .03, .118), BRETT, t * (1 + i * .05), .01, .004)
        for sg in (-1, 1): s.balken(m + q * sg * (l / 2 - .25) + o * .74, m + q * sg * (l / 2 - .25), .10, .55, q, ton=t * .85)
        if bank: s.bank(m + n * .42, q, n, l * .95); s.bank(m - n * .42, q, -n, l * .95)
    def tuch(s, f, ton, nu=8, nv=6, aussen=(0, 0, 1)):
        """Stoffbahn, von beiden Seiten sichtbar"""
        s.gitter(f, nu, nv, LEINEN, aussen=aussen, ton=ton); T = s.T[0][-1]; s.T[0].append([T[0], -T[1], T[2], T[3][:, ::-1], T[4] * .8, T[5], T[6]])
    def banner(s, m, n, ton, w=.7, l=1.9):
        n = np.asarray(n, float); q = np.cross((0, 1, 0), n); m = np.asarray(m, float); o = v3(0, 1, 0); s.balken(m - q * (w / 2 + .1) + n * .22, m + q * (w / 2 + .1) + n * .22, .05, .05, ton=(.5, .45, .4)); s.balken(m, m + n * .24, .04, .04, bild=LEINEN, ton=(.1, .1, .1))
        s.tuch(lambda u, v: m + q * ((u - .5) * w * (1 - .05 * v))[:, None] - o * (v * l - .28 * np.abs(u - .5) * 2 * (v ** 8) * -1 * 0 - .22 * (1 - np.abs(u - .5) * 2) * v ** 6)[:, None] + n * (.22 + .035 * np.sin(u * 9 + v * 3) * v)[:, None], ton, 6, 6, n)
    def markise(s, a, b, n, y, tief, ab, t1, t2):
        """gestreiftes Tuchdach"""
        a = v3(a[0], y, a[1]); b = v3(b[0], y, b[1]); n = np.asarray(n, float); L = np.linalg.norm(b - a); k = max(3, round(L / .42)); o = v3(0, 1, 0)
        for i in range(k): f = lambda u, v, i=i: a + (b - a) * ((i + u) / k)[:, None] + n * (tief * v)[:, None] - o * (ab * v + .10 * np.sin(v * math.pi) + .03 * np.sin((i + u) * 1.3))[:, None]; s.tuch(f, t1 if i % 2 else t2, 1, 4, o); g = lambda u, v, i=i: f(u, np.ones(len(u))) - o * (v * (.12 + .10 * np.sin(u * math.pi)))[:, None]; s.tuch(g, t1 if i % 2 else t2, 3, 1, n)
        for e in (a, b): s.balken(v3(e[0], 0, e[2]) + n * tief - o * .5, e + n * tief - o * (ab - .02), .09, .09, n)
        s.balken(a + n * tief - o * (ab + .02), b + n * tief - o * (ab + .02), .07, .07, o)
    def ballen(s, x, z, y=0.0, w=0.0, g=(.55, .32, .36)): s.quader(v3(x, y + g[1], z), (math.cos(w), 0, math.sin(w)), (0, 1, 0), g, REET, s.zufall(.1) * 1.05, .07, .02)
    def sack(s, x, z, y=0.0, h=.62): t = s.zufall(.1) * (.80, .68, .50); s.dreh(lambda u, v: np.stack([x + np.cos(u * math.tau) * (.23 * np.interp(v, [0, .1, .5, .8, .9, 1], [.8, 1, 1.02, .65, .35, .5]) * (1 + .05 * np.sin(u * 19))), y + v * h, z + np.sin(u * math.tau) * (.21 * np.interp(v, [0, .1, .5, .8, .9, 1], [.8, 1, 1.02, .65, .35, .5]))], -1), 10, 7, LEINEN, t, (x, z), None)
    def korb(s, x, z, y, ton, r=.24):
        s.dreh(lambda u, v: np.stack([x + np.cos(u * math.tau) * r * (.78 + .22 * v), y + v * .2, z + np.sin(u * math.tau) * r * (.78 + .22 * v)], -1), 10, 1, REET, (.62, .5, .38), (x, z), None)
        for i in range(7 if getattr(s, 'sparsam', 0) else 11): a = s.r.random() * 6.3; d = r * .72 * math.sqrt(s.r.random()); s.quader(v3(x + math.cos(a) * d, y + .19 + .05 * (1 - d / r), z + math.sin(a) * d), (math.cos(a), .2, math.sin(a)), (0, 1, 0), (.052, .046, .05), LEINEN, np.array(ton) * s.zufall(.2), .024)
    def schild(s, m, n, ton=(.55, .20, .14)):
        """Wirtshausschild am Ausleger"""
        n = np.asarray(n, float); m = np.asarray(m, float); o = v3(0, 1, 0); q = np.cross(o, n); s.balken(m, m + n * 1.15, .09, .09); s.balken(m - o * .5, m + n * .55 - o * .03, .07, .07)
        for x in (.38, .98): s.balken(m + n * x, m + n * x - o * .22, .02, .02, bild=LEINEN, ton=(.1, .1, .1))
        s.quader(m + n * .68 - o * .52, n, o, (.40, .30, .03), BRETT, np.array(ton) * 1.6, .02); s.quader(m + n * .68 - o * .52, n, o, (.44, .34, .02), HOLZ, (.8, .7, .6), .01)
        for sg in (-1, 1): s.quader(m + n * .66 - o * .54 + q * sg * .035, n, o, (.12, .15, .012), LEINEN, (1.0, .72, .28), .01); s.quader(m + n * .84 - o * .54 + q * sg * .035, n, o, (.05, .08, .01), LEINEN, (1.0, .72, .28), .008)
    def zeltdach(s, m, b, y, h, ue=.5, ton=(1, 1, 1)):
        """vierseitiges Schindeldach"""
        c = v3(m[0], y, m[1]); W = b / 2 + ue; o = v3(0, 1, 0); st = h / (b / 2); y0 = -ue * st * .8
        for i in range(4):
            a = i * math.pi / 2; n = v3(math.sin(a), 0, math.cos(a)); q = np.cross(o, n); f = lambda u, v: c + (q * 1)[None] * ((u * 2 - 1) * W * (1 - v) + 0)[:, None] + n * (W * (1 - v))[:, None] + o * (y0 + (h - y0) * v - .35 * np.sin(v * math.pi) * .6)[:, None]
            s.gitter(f, 8, 8, SCHINDEL, aussen=n + o, ton=ton, uv=lambda u, v, P: np.c_[(P @ q) / KACHEL[SCHINDEL], -v * math.hypot(W, h - y0) / KACHEL[SCHINDEL]]); s.feld([c - q * W + n * W + o * y0, c + q * W + n * W + o * y0, c + n * .1 + o * y0, c + n * .1 + o * y0], BRETT, 9, (.5, .5, .5), -o); s.balken(c + (q + n) * W + o * (y0 + .02), c + (q + n) * W * .5 + o * (y0 + (h - y0) * .5 - .18), .16, .08, n + q + o); s.balken(c + (q + n) * W * .5 + o * (y0 + (h - y0) * .5 - .18), c + o * (h + .05), .16, .08, n + q + o)
        s.rund(c + o * (h - .2), c + o * (h + .7), .06, .02, 6)
    # ── Haus aus Bausteinen ──
    def haus(s, x0, x1, z0, z1, h, first, achse='x', so=.42, vorn=(), hinten=(), links=(), rechts=(), dach='reet', giebelf=(1, 1), riegel=(.52,), ue=.5, ug=.42, bild=PUTZ, unten=-2.0, sock=True, y=0.0, laden=1, ohne=''):
        ec = {'v': ((x0, z1), (x1, z1), (0, 0, 1), vorn), 'h': ((x1, z0), (x0, z0), (0, 0, -1), hinten), 'l': ((x0, z0), (x0, z1), (-1, 0, 0), links), 'r': ((x1, z1), (x1, z0), (1, 0, 0), rechts)}
        for k, (a, b, n, oe) in ec.items():
            if k in ohne: continue
            if sock: s.sockel(a, b, n, y + so, unten)
            s.fachwerk(a, b, n, y + so, h, None, oe, riegel, bild=bild)
        m = ((x0 + x1) / 2, (z0 + z1) / 2); yy = y + so + h
        if achse == 'x': gi = (ec['l'], ec['r']); b_, t_ = x1 - x0, z1 - z0
        else: gi = (ec['v'], ec['h']); b_, t_ = z1 - z0, x1 - x0
        for (a, b, n, _), f in zip(gi, giebelf): s.giebel(a, b, n, yy - .02, first, f, bild=bild, laden=laden and f == 1)
        if dach == 'reet': s.reetdach(m, b_, t_, yy, first, achse, ue, ug)
        elif dach: s.schindeldach(m, b_, t_, yy, first, achse, ue, ug)
        return yy
    # ── Schatten rechnen und schreiben ──
    def fertig(s, ordner, name, strahlen=56, weit=2.6):
        E = {}; Vk = []; Fk = []; m = 0
        for fl, T in s.T.items():
            if not T: continue
            o = np.cumsum([0] + [len(t[0]) for t in T]); E[fl] = [np.concatenate([t[i] for t in T]) for i in (0, 1, 2)] + [np.concatenate([t[3] + k for t, k in zip(T, o)])] + [np.concatenate([t[i] for t in T]) for i in (4, 5, 6)]
        P, N, _, F = E[0][:4]; B = np.array([[-20, 0, -20], [20, 0, -20], [20, 0, 20], [-20, 0, 20]], float); k = len(P); bv = BVHTree.FromPolygons([tuple(p) for p in np.r_[P, B]], [tuple(int(x) for x in f) for f in F] + [(k, k + 1, k + 2), (k, k + 2, k + 3)]); gi = (1 + 5 ** .5) / 2; i = np.arange(strahlen) + .5; z = np.sqrt(1 - i / strahlen); w = math.tau * i / gi; r = np.sqrt(1 - z * z); D = np.c_[r * np.cos(w), r * np.sin(w), z]
        for fl in E:
            P, N = E[fl][:2]; q, ix, inv = np.unique(np.c_[(P * 200).round(), (N * 8).round()], axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); a = np.empty(len(ix))
            for j, e in enumerate(ix):
                n = N[e]; t = einheit(np.cross(n, (0, 1, 0) if abs(n[1]) < .9 else (1, 0, 0))); b = np.cross(n, t); c = 0.
                for weg in (.025, .5):          # verdeckte Wandpunkte (unter Bändern, Pfeilern) messen weiter vorn, sonst strahlt ihr Schwarz über die ganze Fläche
                    p = Vector(P[e] + n * weg); c = 0.
                    for d in D: ri = Vector(t * d[0] + b * d[1] + n * d[2]); _, hn, _, h = bv.ray_cast(p, ri, weit); c += 1 if h is None or h < .4 and hn.dot(ri) > 0 else (h / weit) ** .8 * .9     # Rückseite dicht davor: Punkt steckt in einem Stein, sonst Rußflecken
                    if weg > .1: c *= .8
                    if c > strahlen * .22: break
                a[j] = c / strahlen
            E[fl].append(np.clip(a[inv], .06, 1))
        g = dict(asset=dict(version='2.0', generator='schattenklinge haeuser.py'), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(name=name, mesh=0)], meshes=[dict(name=name, primitives=[])], accessors=[], bufferViews=[], buffers=[], materials=[]); bu = bytearray()
        def acc(a, typ, ct, ziel, mm=False, norm=False):
            while len(bu) % 4: bu.append(0)
            g['bufferViews'].append(dict(buffer=0, byteOffset=len(bu), byteLength=a.nbytes, target=ziel)); bu.extend(a.tobytes()); d = dict(bufferView=len(g['bufferViews']) - 1, componentType=ct, count=len(a), type=typ)
            if mm: d['min'] = [float(x) for x in a.min(0)]; d['max'] = [float(x) for x in a.max(0)]
            if norm: d['normalized'] = True
            g['accessors'].append(d); return len(g['accessors']) - 1
        for fl, (P, N, U, F, C, L, G, A) in E.items():
            c = np.c_[np.clip(C * .62, 0, 1), A]; f4 = lambda x: np.ascontiguousarray(x, '<f4'); g['meshes'][0]['primitives'].append(dict(attributes=dict(POSITION=acc(f4(P), 'VEC3', 5126, 34962, True), NORMAL=acc(f4(N), 'VEC3', 5126, 34962), TEXCOORD_0=acc(f4(U), 'VEC2', 5126, 34962), TEXCOORD_1=acc(f4(np.c_[L, G]), 'VEC2', 5126, 34962), COLOR_0=acc((c * 255).round().astype('u1'), 'VEC4', 5121, 34962, norm=True)), indices=acc(F.astype('<u4').ravel()[:, None], 'SCALAR', 5125, 34963), material=len(g['materials']))); g['materials'].append(dict(name=['BAU', 'BAU_HALME'][fl]))
        # Prüfsumme im Kopf: Godot liest ein Modell nur neu ein, wenn sich die .gltf selbst ändert
        g['buffers'] = [dict(uri=name + '.bin', byteLength=len(bu))]; g['asset']['extras'] = dict(pruef=zlib.crc32(bu)); open(f'{ordner}/{name}.bin', 'wb').write(bu); json.dump(g, open(f'{ordner}/{name}.gltf', 'w')); P = np.concatenate([e[0] for e in E.values()]); info = dict(hi=[round(float(x), 2) for x in P.max(0)], lo=[round(float(x), 2) for x in P.min(0)], tri=int(sum(len(e[3]) for e in E.values()))); print(name, info); return info
from bauplaene import PLAENE
import plaene_d, plaene_m, plaene_f, plaene_s   # Dunkeltal, Mauern und Burgen, Frostkrone, Schlösser
class Grob(Bau): grob = True; rw = 0.0
if __name__ == '__main__':          # name = leichte Fassung, name_nah = alle Einzelheiten
    o = sys.argv[1]; nur = [a for a in sys.argv[2:] if a in ('grob', 'nah')]
    for n in [a for a in sys.argv[2:] if a not in nur] or PLAENE:
        if 'nah' not in nur: PLAENE[n](Grob).fertig(o, n)
        if 'grob' not in nur: PLAENE[n](Bau).fertig(o, n + '_nah')
