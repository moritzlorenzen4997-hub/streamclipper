"""Gemeinsame Bauteile für Dunkeltal, Mauern und Frostkrone; s ist immer ein Bau-Objekt aus haeuser.py"""
import math, numpy as np
from mathutils import Vector
from mathutils.geometry import tessellate_polygon
HOLZ, PUTZ, REET, STEIN, BRETT, SCHINDEL, GLAS, LEINEN = range(8); QUADER, MODER = 10, 11
KACHEL = [1.25, 2.6, 1.4, 1.8, 1.6, 1.7, 1.0, .8, 1.8, 1.8, 2.4, 1.25]
v3 = lambda *a: np.array(a, float); O = v3(0, 1, 0); X, Z, NX, NZ = v3(1, 0, 0), v3(0, 0, 1), v3(-1, 0, 0), v3(0, 0, -1); RINGS = (Z, X, NZ, NX)
EISEN = (.13, .13, .145); SCHNEE = (1.10, 1.20, 1.38); EIS = (.95, 1.25, 1.60)
def einheit(v): v = np.asarray(v, float); return v / max(1e-9, np.linalg.norm(v))
def quer(n): return np.cross(O, np.asarray(n, float))
def fleck(s, P, k=1.0):
    """ruhiges Rauschen im Raum, etwa -1..1"""
    P = np.asarray(P, float) * k; p = s.ph; return (np.sin(P[..., 0] * 1.31 + P[..., 1] * .72 + p[0]) * np.sin(P[..., 2] * 1.17 - P[..., 1] * .93 + p[1]) + .6 * np.sin(P[..., 0] * 2.9 - P[..., 2] * 2.3 + p[2]) * np.sin(P[..., 1] * 3.1 + P[..., 2] * 1.1 + p[3]) + .4 * np.sin(P[..., 0] * 6.1 + P[..., 1] * 4.3 + p[4]) * np.sin(P[..., 2] * 5.7 + P[..., 1] * 5.1 + p[5])) / 1.5
def verbiege(s, f, ab=0):
    """formt alles bisher Gebaute um (f: Punkte -> Punkte); ab = ab dem wievielten Teil"""
    for fl in s.T:
        for t in s.T[fl][ab if fl == 0 else 0:]: t[0] = f(t[0])
def netz(s, *a, **k):
    """gitter mit genau der verlangten Teilung, auch in der leichten Fassung"""
    g = s.grob; s.grob = False; s.gitter(*a, **k); s.grob = g
def dreck(s, unten=.42, oben=0.0, y0=0.0, moos=.0):
    """Tönung einer Mauer: am Boden dunkel und grünlich, dazu Wolken"""
    def f(u, v, P):
        d = 1 - unten * np.exp(-np.clip(P[:, 1] - y0, 0, 99) * 1.1) + fleck(s, P, .35) * .09; m = np.clip(fleck(s, P[:, [2, 1, 0]], .8) * .7 + moos - .25, 0, .6) * (1 if moos else 0); return np.c_[d * (1 - m * .35), d * (1 - m * .08), d * (1 - m * .5)]
    return f
def wand(s, a, b, y0, y1, n, bild=QUADER, nmax=.9, ton=None, tonf=None, zu=0.0, y0b=None):
    """senkrechte oder (zu) nach oben zurückweichende Wand von a nach b (x, z)"""
    a = v3(a[0], y0, a[1]); b = v3(b[0], y0, b[1]); n = np.asarray(n, float); q = einheit(b - a); K = KACHEL[bild]; h = O * (y1 - y0) - n * zu
    s.feld([a, b, b + h, a + h], bild, nmax, ton, n, tonf or dreck(s), uv=lambda u, v, P: np.c_[P @ q / K + .13, -P[:, 1] / K])
def kasten(s, m, ax, hm, bild=QUADER, ton=None, fase=.03, wack=.006, ohne=''): s.quader(np.asarray(m, float), ax, O, hm, bild, ton, fase, wack, ohne)
def rohr(s, m, r0, r1, y0, y1, bild=QUADER, n=20, nv=6, ton=None, tonf=None, w0=0.0, w1=math.tau, innen=False):
    """runder Mantel, r0 unten, r1 oben"""
    if s.grob: n = max(4, round(n * (w1 - w0) / math.tau * .55 + n * .05)); nv = max(1, math.ceil(nv / 3))
    u, v = np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, nv + 1)); u = u.ravel(); v = v.ravel(); w = w0 + (w1 - w0) * u; r = r0 + (r1 - r0) * v; N = np.c_[np.sin(w), np.full(len(u), (r0 - r1) / max(.01, y1 - y0)), np.cos(w)]; N /= np.linalg.norm(N, axis=1, keepdims=True); P = np.c_[m[0] + np.sin(w) * r, y0 + (y1 - y0) * v, m[1] + np.cos(w) * r]; N = -N if innen else N; K = KACHEL[bild]
    um = max(1, round((w1 - w0) * max(r0, r1) / K)); i = (np.arange(nv)[:, None] * (n + 1) + np.arange(n)[None]).ravel(); F = np.concatenate([np.c_[i, i + 1, i + n + 2], np.c_[i, i + n + 2, i + n + 1]]); t = np.ones((len(P), 3)) * (1 if ton is None else np.asarray(ton, float)) * (tonf or dreck(s))(u, v, P); s.dazu(P, N, np.c_[u * um, -P[:, 1] / K], s.richt(P, N, F), bild, t)
def scheibe(s, m, r, y, bild=QUADER, n=16, ton=None, r0=0.0):
    w = np.linspace(0, math.tau, n + 1); P = np.concatenate([np.c_[m[0] + np.sin(w) * r, np.full(n + 1, y), m[1] + np.cos(w) * r], np.c_[m[0] + np.sin(w) * r0, np.full(n + 1, y), m[1] + np.cos(w) * r0]]); i = np.arange(n); F = np.concatenate([np.c_[i, i + 1, i + n + 2], np.c_[i, i + n + 2, i + n + 1]]) if r0 else np.c_[i, i + 1, i + n + 1]; N = np.tile(O, (len(P), 1)); s.dazu(P, N, P[:, [0, 2]] / KACHEL[bild], s.richt(P, N, F), bild, ton)
def kegel(s, m, r, y0, y1, bild=SCHINDEL, n=16, ton=None, knick=.12):
    """rundes Spitzdach mit leicht ausgestellter Traufe"""
    if s.grob: n = 9
    for k, (ra, ya, rb, yb) in enumerate(((r, y0, r * .72, y0 + (y1 - y0) * (.28 - knick * .6)), (r * .72, y0 + (y1 - y0) * (.28 - knick * .6), .03, y1))): rohr(s, m, ra, rb, ya, yb, bild, n if not s.grob else round(n / .6), 3 + k * 3, ton, lambda u, v, P: (1 + fleck(s, P, .9) * .12)[:, None])
    w = np.linspace(0, math.tau, n + 1); P = np.concatenate([np.c_[m[0] + np.sin(w) * r, np.full(n + 1, y0), m[1] + np.cos(w) * r], [[m[0], y0 + .1, m[1]]]]); N = np.tile(-O, (len(P), 1)); i = np.arange(n); s.dazu(P, N, P[:, [0, 2]] / 1.6, s.richt(P, N, np.c_[i, i + 1, np.full(n, n + 1)]), BRETT, (.45, .42, .4)); s.rund(v3(m[0], y1 - .25, m[1]), v3(m[0], y1 + .5, m[1]), .05, .015, 6, LEINEN, EISEN)
def fahne(s, p, ton, l=1.5, h=.7, w=.6, hoch=1.6):
    p = np.asarray(p, float); d = v3(math.cos(w), 0, math.sin(w)); n = v3(-math.sin(w), 0, math.cos(w)); s.rund(p, p + O * hoch, .035, .02, 6); s.tuch(lambda u, v: p + O * (hoch - .08 - v * h * (1 - .55 * u) - .12 * u * u)[:, None] + d * (u * l)[:, None] + n * (.10 * np.sin(u * 6 + v) * u)[:, None], ton, 6, 3, n)
# ── Bögen ──
def bogenhoehe(t, spitz=False): t = np.abs(np.clip(t, -1, 1)); return np.sqrt(np.clip(4 - (t + 1) ** 2, 0, 4)) / math.sqrt(3) if spitz else np.sqrt(np.clip(1 - t * t, 0, 1))
def bogenwand(s, m, n, B, y0, y1, a, kaempfer, stich, bild=QUADER, ton=None, spitz=False, ring=True, tonf=None, nmax=.9):
    """Wand der halben Breite B mit Bogenöffnung (halbe Weite a, Kämpferhöhe, Stich); m = Fußpunkt der Mitte"""
    m = v3(m[0], 0, m[1]); n = np.asarray(n, float); q = quer(n); K = KACHEL[bild]; tf = tonf or dreck(s); uv = lambda u, v, P: np.c_[P @ q / K + .13, -P[:, 1] / K]
    for sg in (-1, 1):
        if B - a > .02: p = m + q * sg * a; r = m + q * sg * B; s.feld([p + O * y0, r + O * y0, r + O * y1, p + O * y1], bild, nmax, ton, n, tf, uv=uv)
    k = 4 if s.grob else 12; f = lambda u, v: m + q * (np.sin((u * 2 - 1) * math.pi / 2) * a)[:, None] + O * ((kaempfer + stich * bogenhoehe(np.sin((u * 2 - 1) * math.pi / 2), spitz)) * (1 - v) + y1 * v)[:, None]; s.gitter(f, k * (4 if s.grob else 1), 3, bild, None, ton, uv, 0, n, tf)
    if ring: ringstein(s, m, n, a, kaempfer, stich, spitz, bild, ton)
def ringstein(s, m, n, a, kaempfer, stich, spitz=False, bild=QUADER, ton=None, d=.30, vor=.07):
    """Keilsteine um den Bogen"""
    m = v3(m[0], 0, m[1]) if len(m) == 2 else np.asarray(m, float) * [1, 0, 1]; n = np.asarray(n, float); q = quer(n); k = 9 if s.grob else 17 if a > 2 else 13; ton = np.asarray(ton if ton is not None else (1, 1, 1), float); W = np.linspace(-1, 1, k + 1); ort = lambda w: m + q * (math.sin(w * math.pi / 2) * a) + O * (kaempfer + stich * float(bogenhoehe(math.sin(w * math.pi / 2), spitz)))
    for i in range(k):
        p0, p1 = ort(W[i]), ort(W[i + 1]); t = einheit(p1 - p0); r = np.cross(n, t); r = r if r @ ((p0 + p1) / 2 - (m + O * kaempfer * .6)) > 0 else -r; g = d * (1.25 if i == k // 2 else 1); s.quader((p0 + p1) / 2 + r * g * .5 + n * (vor - .12), t, r, (np.linalg.norm(p1 - p0) / 2 * 1.06, g / 2, .13), bild, ton * s.zufall(.10) * 1.08, .025, .004, 'hinten' if s.grob else '')
def tunnel(s, m, n, tief, y0, a, kaempfer, stich, bild=QUADER, ton=None, spitz=False):
    """Leibung und Gewölbe eines Tors, von der Vorderkante nach hinten"""
    m = v3(m[0], 0, m[1]); n = np.asarray(n, float); q = quer(n); K = KACHEL[bild]
    for sg in (-1, 1): p = m + q * sg * a; s.feld([p + O * y0, p - n * tief + O * y0, p - n * tief + O * kaempfer, p + O * kaempfer], bild, .9, ton, -q * sg, dreck(s), uv=lambda u, v, P: np.c_[P @ n / K, -P[:, 1] / K])
    f = lambda u, v: m - n * (v * tief)[:, None] + q * (np.sin((u * 2 - 1) * math.pi / 2) * a)[:, None] + O * (kaempfer + stich * bogenhoehe(np.sin((u * 2 - 1) * math.pi / 2), spitz))[:, None]; s.gitter(f, 28 if s.grob else 14, max(2, round(tief / 1.2)), bild, None, ton, lambda u, v, P: np.c_[u * a * 3 / K, v * tief / K], 0, -O)
def stein_(s, m, ax, hm, bild, ton, ohne=''): s.leiste(np.asarray(m, float), ax, O, hm, bild, ton, ohne)      # Quader ohne gebrochene Kanten: 12 statt 44 Dreiecke
def scharte(s, m, n, h=1.1, w=.16, bild=QUADER, ton=None):
    """Schießscharte: dunkler Schlitz mit Rahmen"""
    if s.grob: m = np.asarray(m, float); n = np.asarray(n, float); q = quer(n); s.feld([m + n * .05 - q * w * .6 - O * h / 2, m + n * .05 + q * w * .6 - O * h / 2, m + n * .05 + q * w * .6 + O * h / 2, m + n * .05 - q * w * .6 + O * h / 2], LEINEN, 9, (.03, .03, .03), n); return
    m = np.asarray(m, float); n = np.asarray(n, float); q = quer(n); s.quader(m + n * .0, q, O, (w / 2, h / 2, .035), LEINEN, (.022, .02, .02), .004); t = np.asarray(ton if ton is not None else (1, 1, 1), float) * 1.12
    for sg in (-1, 1): s.quader(m + q * sg * (w / 2 + .11), O, q, (h / 2 + .06, .11, .07), bild, t * s.zufall(.08), .02)
    s.quader(m + O * (h / 2 + .13), q, O, (w / 2 + .3, .11, .085), bild, t * s.zufall(.08), .02); s.quader(m - O * (h / 2 + .11), q, O, (w / 2 + .3, .09, .11), bild, t * s.zufall(.08), .02)
# ── Zinnen ──
def zinnen(s, a, b, n, y, brust=.75, hoch=.85, dick=.42, breit=1.25, luecke=.85, bild=QUADER, ton=None, deckel=True, rand=0.0, spitze=False, tond=None):
    """Brustwehr von a nach b (x, z) mit Zinnen; Außenseite n, Außenkante auf der Linie"""
    a = v3(a[0], y, a[1]); b = v3(b[0], y, b[1]); n = np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); ton = np.asarray(ton if ton is not None else (1, 1, 1), float); td = ton * 1.1 if tond is None else np.asarray(tond, float); db = bild if tond is None else LEINEN; c = (a + b) / 2 - n * dick / 2
    if s.grob: breit *= 1.25; luecke *= 1.25
    stein_(s, c + O * brust / 2, q, (L / 2, brust / 2, dick / 2), bild, ton); k = max(2, round((L - 2 * rand + luecke) / (breit + luecke))); g = (L - 2 * rand + luecke) / k; w = g - luecke
    for i in range(k):
        p = a + q * (rand + g * i + w / 2) - n * dick / 2 + O * brust; t = ton * s.zufall(.06); stein_(s, p + O * (hoch / 2 + (.05 if s.grob else 0)), q, (w / 2, hoch / 2 + (.05 if s.grob else 0), dick / 2), bild, t)
        if deckel and not s.grob: s.quader(p + O * (hoch + .05), q, O, (w / 2 + .07, .06, dick / 2 + .07), db, td * s.zufall(.06), .025, .006)
        if spitze and not s.grob: s.rund(p + O * (hoch + .1), p + O * (hoch + .75), .06, .008, 5, LEINEN, EISEN)
    if deckel and not s.grob:
        for i in range(k - 1): p = a + q * (rand + g * i + w + luecke / 2) - n * dick / 2 + O * brust; stein_(s, p + O * .03, q, (luecke / 2 - .02, .04, dick / 2 + .05), db, td * s.zufall(.06))
def ringzinnen(s, m, r, y, k=8, brust=.7, hoch=.8, dick=.38, bild=QUADER, ton=None, anteil=.6, deckel=True, tond=None, spitze=False):
    """Zinnenkranz eines Rundturms"""
    rohr(s, m, r, r, y, y + brust, bild, k * 2, 1, ton); rohr(s, m, r - dick, r - dick, y, y + brust, bild, k * 2, 1, ton, innen=True); scheibe(s, m, r, y + brust, bild, k * (1 if s.grob else 2), ton, r - dick); ton = np.asarray(ton if ton is not None else (1, 1, 1), float); td = ton * 1.1 if tond is None else np.asarray(tond, float); db = bild if tond is None else LEINEN
    for i in range(k):
        w = (i + .5) / k * math.tau; n = v3(math.sin(w), 0, math.cos(w)); p = v3(m[0], y + brust + hoch / 2, m[1]) + n * (r - dick / 2 - .02); b = r * math.tan(math.pi / k) * anteil; stein_(s, p, quer(n), (b, hoch / 2, dick / 2), bild, ton * s.zufall(.06))
        if deckel and not s.grob: s.quader(p + O * (hoch / 2 + .05), quer(n), O, (b + .06, .06, dick / 2 + .07), db, td * s.zufall(.06), .025, .006)
        if spitze and not s.grob: s.rund(p + O * hoch / 2, p + O * (hoch / 2 + .75), .055, .008, 5, LEINEN, EISEN)
def kragsteine(s, a, b, n, y, tief=.45, abst=.85, bild=QUADER, ton=None):
    """Konsolen unter einer Auskragung"""
    a = v3(a[0], y, a[1]); b = v3(b[0], y, b[1]); n = np.asarray(n, float); L = np.linalg.norm(b - a); q = einheit(b - a); k = max(1, round(L / abst)); ton = np.asarray(ton if ton is not None else (1, 1, 1), float)
    if s.grob: s.feld([a - O * .4, b - O * .4, b + n * tief, a + n * tief], bild, 9, ton * .8, n - O); return
    for i in range(k): p = a + q * L * (i + .5) / k; stein_(s, p + n * tief * .45 - O * .14, n, (tief * .55, .14, .13), bild, ton * s.zufall(.1)); stein_(s, p + n * tief * .2 - O * .38, n, (tief * .3, .12, .12), bild, ton * s.zufall(.1) * .92)
def bossen(s, a, b, n, y0, y1, k, bild=QUADER, ton=None, vor=.035):
    """einzelne vorstehende Quader lockern die Fläche auf"""
    if s.grob: return
    a = v3(a[0], 0, a[1]); b = v3(b[0], 0, b[1]); n = np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); ton = np.asarray(ton if ton is not None else (1, 1, 1), float)
    for _ in range(k): w = s.r.uniform(.22, .38); stein_(s, a + q * s.r.uniform(w, max(w, L - w)) + O * (y0 + round(s.r.uniform(0, y1 - y0) / .4) * .4 + .2) + n * (vor - .10), q, (w, .185, .10), bild, ton * s.zufall(.14))
def ecksteine(s, p, n1, n2, y0, y1, bild=QUADER, ton=None, zu=0.0, h=.42, vor=.05):
    """verzahnte Eckquader an der Kante p (x, z) zwischen den Außenseiten n1 und n2; zu = Rücksprung bis oben"""
    if s.grob: return
    n1 = np.asarray(n1, float); n2 = np.asarray(n2, float); y = y0; i = 0; ton = np.asarray(ton if ton is not None else (1, 1, 1), float) * 1.08
    while y < y1 - .1: hh = min(h, y1 - y); l = (.42, .26) if i % 2 else (.26, .42); t = zu * (y - y0) / (y1 - y0); c = v3(p[0], y + hh / 2, p[1]) - (n1 + n2) * t; stein_(s, c - n1 * (l[0] - vor) - n2 * (l[1] - vor), n1, (l[0], hh / 2 - .012, l[1]), bild, ton * s.zufall(.1)); y += hh; i += 1
# ── Umrisse, Eisen, Eiszapfen ──
def profil(s, pts, m, ax, ay, dick, bild=BRETT, ton=None, uv=1.0):
    """ausgesägtes Brett: Umriss in (ax, ay) um m, nach beiden Seiten dick/2"""
    ax = np.asarray(ax, float); ay = np.asarray(ay, float); az = np.cross(ax, ay); p = np.asarray(pts, float); m = np.asarray(m, float); T = np.array(tessellate_polygon([[Vector((a, b, 0)) for a, b in p]])); k = len(p); K = KACHEL[bild] * uv; ton = s.zufall(.08) if ton is None else ton; c = m + ax * p[:, :1] + ay * p[:, 1:]
    for sg in (-1, 1): P = c + az * sg * dick / 2; N = np.tile(az * sg, (k, 1)); s.dazu(P, N, p / K, s.richt(P, N, T), bild, ton)
    A = (np.roll(p, -1, 0) * np.roll(p, 0, 0)[:, ::-1] * [1, -1]).sum(); P = []; N = []; U = []; F = []; l = 0
    for i in range(k):
        j = (i + 1) % k; d = p[j] - p[i]; g = np.linalg.norm(d); e = np.array([d[1], -d[0]]) / max(g, 1e-6) * (1 if A > 0 else -1); nn = ax * e[0] + ay * e[1]; b = len(P); P += [c[i] - az * dick / 2, c[j] - az * dick / 2, c[j] + az * dick / 2, c[i] + az * dick / 2]; N += [nn] * 4; U += [[l / K, 0], [(l + g) / K, 0], [(l + g) / K, dick / K], [l / K, dick / K]]; F += [[b, b + 1, b + 2], [b, b + 2, b + 3]]; l += g
    P = np.array(P); N = np.array(N); s.dazu(P, N, U, s.richt(P, N, np.array(F)), bild, np.asarray(ton) * .9)
def band(s, a, b, n, br=.16, d=.02, nieten=.45, ton=EISEN):
    """Eisenband mit Nieten"""
    a = np.asarray(a, float); b = np.asarray(b, float); n = np.asarray(n, float); L = np.linalg.norm(b - a); q = einheit(b - a); s.quader((a + b) / 2 + n * d, q, np.cross(n, q), (L / 2, br / 2, d), LEINEN, ton, .006)
    if not s.grob and nieten:
        k = max(1, int(L / nieten))
        for i in range(k): p = a + q * L * (i + .5) / k + n * d * 2; s.rund(p, p + n * .02, .032, .018, 5, LEINEN, np.array(ton) * 1.5)
def zapfen(s, p, l, r=.035): 
    if s.grob: return
    p = np.asarray(p, float); s.rund(p + O * .05, p - O * l, r, .003, 5, PUTZ, EIS, False)
def feuerschale(s, m, r=.34, h=1.1, bild=QUADER, ton=None):
    m = np.asarray(m, float); s.quader(m + O * h * .5, X, O, (r * .55, h * .5, r * .55), bild, ton, .03); s.quader(m + O * .08, X, O, (r * .8, .1, r * .8), bild, ton, .03); s.rund(m + O * h, m + O * (h + .3), r * .55, r, 10, LEINEN, EISEN, False); s.rund(m + O * (h + .2), m + O * (h + .24), r * .86, r * .7, 8, GLAS, (1.1, .5, .2)); s.T[0][-1][6][:] = 2.4; s.T[0][-1][2][:] = .13
# ── Schindeldach aus einzelnen Schindeln, mit Löchern ──
def altdach(s, mitte, b, t, y, first, achse='x', ue=.45, ug=.35, loch=None, bild=MODER, ton=(1, 1, 1), tonfern=(.72, .70, .66), dick=.09, reihe=.30, fehl=.03, sparren=.8, moos=.6, boden=True, ortgang=True, unruhe=1.0):
    """loch(sg, x, w) -> bool: wo die Haut fehlt; x längs von der Mitte, w quer ab First"""
    A, Q = (X, Z) if achse == 'x' else (Z, NX); c = v3(mitte[0], y, mitte[1]); st = first / (t / 2); L = b / 2 + ug; W = t / 2 + ue; nn = math.hypot(1, st); loch = loch or (lambda sg, x, w: np.zeros(np.shape(x), bool)); ton = np.asarray(ton, float)
    def lin(x, w, sg, d): x = np.asarray(x, float); w = np.asarray(w, float); z = first - st * w + .14 * st * np.clip((w - t * .33) / (W - t * .33), 0, 1) ** 2 * (W - t * .33); return c + A * x[..., None] + Q * (sg * (w + d * st / nn))[..., None] + O * (z + d / nn)[..., None]
    moosf = lambda P: np.clip(fleck(s, P, .75) * .9 - .55 + moos, 0, 1)
    def farbe(P, k): m = moosf(P)[:, None]; return k * (1 - m * np.array([.42, .10, .55]))
    for sg in (-1, 1):
        nor = einheit(Q * sg * st + O); ab = einheit(Q * sg - O * st)
        if s.grob:
            nx, nw = max(3, round(2 * L / .62)), max(3, round(W / .5)); gx = np.linspace(-L, L, nx + 1); gw = np.linspace(0, W, nw + 1); u, v = np.meshgrid(gx, gw); P = lin(u.ravel(), v.ravel(), sg, dick); F = []; G = []
            for j in range(nw):
                for i in range(nx):
                    if loch(sg, (gx[i] + gx[i + 1]) / 2, (gw[j] + gw[j + 1]) / 2): continue
                    k = j * (nx + 1) + i; F += [[k, k + 1, k + nx + 2], [k, k + nx + 2, k + nx + 1]]
            if F: F = np.array(F); N = np.tile(nor, (len(P), 1)); s.dazu(P, N, np.c_[u.ravel() / 1.7, v.ravel() * nn / 1.7], s.richt(P, N, F), SCHINDEL, farbe(P, np.asarray(tonfern, float))); Pu = lin(u.ravel(), v.ravel(), sg, -.01); s.dazu(Pu, -N, np.c_[u.ravel() / 1.6, v.ravel() / 1.6], s.richt(Pu, -N, F), BRETT, (.30, .28, .26))
        else:
            R = max(4, round(W * nn / reihe)); eh = W / R; Ps = []; Ns = []; Us = []; Cs = []; Fs = []; m = 0
            for r in range(R):
                x = -L + s.r.uniform(-.1, 0); w1 = W - r * eh + .02; w0 = max(.0, w1 - eh * 1.5)
                while x < L:
                    br = s.r.uniform(.17, .34); xa, xb = max(-L, x + .006), min(L, x + br - .006); x += br
                    if xb - xa < .06: continue
                    mx, mw = (xa + xb) / 2, w1 - eh * .5; fl = float(fehl)
                    if loch(sg, mx, mw) or s.r.random() < fl: continue
                    nah_am = loch(sg, mx + .3, mw) or loch(sg, mx - .3, mw) or loch(sg, mx, mw - .3) or loch(sg, mx, mw + .3); k = s.r.uniform(-.02, .02) * unruhe; dw = s.r.uniform(-.03, .03) * unruhe + (s.r.uniform(-.05, .14) if nah_am else 0); h0, h1 = dick - .02, dick + .045 + s.r.uniform(-.012, .02) * unruhe + (s.r.uniform(0, .07) if nah_am else 0); sp = .02
                    e = lin(np.array([xa, xb, xb + k, xa + k]), np.array([w0, w0, w1 + dw, w1 + dw]), sg, np.array([h0, h0, h1, h1])); f = e[2:] - nor * sp * 1.6; o1, o2 = s.r.random() * 3, s.r.random() * 3; tt = s.zufall(.20) * ton; cc = farbe(e, tt[None])
                    l = np.linalg.norm(e[3] - e[0]) / 1.25; q = (xb - xa) / 1.25; n1 = einheit(np.cross(e[1] - e[0], e[3] - e[0])); n1 = n1 if n1 @ nor > 0 else -n1
                    Ps += [e, np.array([e[3], e[2], f[0], f[1]]), np.array([e[0], e[3], f[1]]), np.array([e[1], e[2], f[0]])]; Ns += [np.tile(n1, (4, 1)), np.tile(ab, (4, 1)), np.tile(-A, (3, 1)), np.tile(A, (3, 1))]; Us += [np.array([[0, 0], [0, q], [l, q], [l, 0]]) + [o1, o2], np.array([[0, 0], [q, 0], [q, .03], [0, .03]]) + [o1, o2], np.array([[0, 0], [l, 0], [l, .03]]) + [o1, o2], np.array([[0, 0], [l, 0], [l, .03]]) + [o1, o2]]
                    Cs += [cc, np.tile(cc[3] * .55, (4, 1)), np.tile(cc[3] * .6, (3, 1)), np.tile(cc[3] * .6, (3, 1))]; Fs += [np.array([[0, 1, 2], [0, 2, 3]]) + m, np.array([[0, 1, 2], [0, 2, 3]]) + m + 4, np.array([[0, 1, 2]]) + m + 8, np.array([[0, 1, 2]]) + m + 11]; m += 14
            if Ps: P = np.concatenate(Ps); N = np.concatenate(Ns); s.dazu(P, N, np.concatenate(Us), s.richt(P, N, np.concatenate(Fs)), bild, np.concatenate(Cs))
            nx, nw = max(4, round(2 * L / .35)), max(4, round(W / .28)); gx = np.linspace(-L, L, nx + 1); gw = np.linspace(0, W, nw + 1)          # Schalung von unten
            u, v = np.meshgrid(gx, gw); P = lin(u.ravel(), v.ravel(), sg, .0); F = [f for j in range(nw) for i in range(nx) if not loch(sg, (gx[i] + gx[i + 1]) / 2, (gw[j] + gw[j + 1]) / 2) for k in [j * (nx + 1) + i] for f in ([k, k + 1, k + nx + 2], [k, k + nx + 2, k + nx + 1])]
            if F: N = np.tile(-nor, (len(P), 1)); s.dazu(P, N, np.c_[v.ravel() / 1.6, u.ravel() / 1.6], s.richt(P, N, np.array(F)), BRETT, (.32, .30, .28))
            for r in range(R):                          # Latten im Loch
                w = W - (r + .5) * eh; xs = np.linspace(-L + .1, L - .1, 40); an = np.array([bool(loch(sg, x_, w)) for x_ in xs]); i = 0
                while i < 40:
                    if not an[i]: i += 1; continue
                    j = i
                    while j < 40 and an[j]: j += 1
                    if j - i > 1 and s.r.random() < .62: x0, x1 = xs[i] - .2, xs[j - 1] + .2; x1 = x0 + (x1 - x0) * (s.r.uniform(.4, .8) if s.r.random() < .4 else 1); p = lin(np.array([x0, x1]), np.array([w, w + s.r.uniform(-.06, .06)]), sg, np.array([.03, .03 - s.r.uniform(0, .10)])); s.balken(p[0], p[1], .055, .03, nor, MODER, s.zufall(.15) * .8)
                    i = j
        k = max(3, round(b / sparren))
        for i in range(k + 1): x = -b / 2 + .08 + i * (b - .16) / k; p = lin(np.array([x, x]), np.array([W - .05, .04]), sg, np.array([-.07, -.07])); s.balken(p[0], p[1], .11, .13, A, MODER, s.zufall(.12) * .8)
        if ortgang:
            for e in (-1, 1): p = lin(np.array([e * L] * 2), np.array([W + .02, .0]), sg, np.array([dick * .35] * 2)); s.balken(p[0], p[1], .24, .06, nor, bild, ton * s.zufall(.08) * .8, .02)
    k = 1 if s.grob and not loch(1, 0, .2) else 6; p = lin(np.linspace(-L + .05, L - .05, k + 1), np.zeros(k + 1), 1, np.full(k + 1, -.14)); [s.balken(p[i], p[i + 1], .16, .18, O, MODER, (.8, .8, .8)) for i in range(k)]      # Firstpfette, biegt sich mit
    n = round(2 * L / .42)
    for i in range(n):                                   # Firstbretter
        x = -L + (i + .5) * 2 * L / n
        if loch(1, x, .15) or loch(-1, x, .15): continue
        p = lin(np.array([x]), np.array([0.]), 1, np.array([dick]))[0]; [s.quader(p + Q * sg * .11 - O * (.11 * st - .06), A, einheit(Q * sg - O * st), (L / n + .02, .15, .016), bild, ton * s.zufall(.15) * .95, .006, .008) for sg in (-1, 1)]
    if boden: h = v3(0, -.04, 0); q = Q * t / 2; l = A * b / 2; s.feld([c - q - l + h, c + q - l + h, c + q + l + h, c - q + l + h], BRETT, 1.2, (.30, .27, .25), O)
    return lin
def kraut(s, pts, l=.42, ton=(.50, .52, .30)):
    """dürre Grasbüschel aus einzelnen Halmen"""
    if s.grob: return
    P = []; C = []
    for x, z in pts:
        for _ in range(6): w = s.r.random() * math.tau; h = l * s.r.uniform(.5, 1.25); d = v3(math.cos(w), 0, math.sin(w)); f = v3(x, -.08, z) + d * s.r.uniform(0, .08); q = quer(d) * .016; g = f + d * h * s.r.uniform(.15, .6) + O * (h + .08); P += [f - q, f + q, g]; k = np.asarray(ton) * s.zufall(.25); C += [k * .5, k * .5, k * 1.15]
    P = np.array(P); n = len(P); F = np.arange(n).reshape(-1, 3); N = np.tile(einheit((.0, 1, .25)), (n, 1)); s.dazu(P, N, P[:, :2] * .3, np.r_[F, F[:, ::-1]], LEINEN, np.array(C))
