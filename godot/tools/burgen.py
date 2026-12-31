#!/usr/bin/env python3
"""Burganlagen: außen an jede Stadtmauer eine eigene Burg mit offenem Tor, Vorhof (Läden, Marktstände, Übungsplatz), Haupthaus und Irrgarten;
   dazu größere Haupthäuser und Irrgärten für Rabenhorst und die Frostkronenburg. Als Letztes nach dorfschmuck.py: burgen.py <welt vorher> <welt nachher>"""
import json, math, sys, heapq, numpy as np
from scipy import ndimage as nd
import fussabdruck as FA, irrplan
A, O = sys.argv[1:3]; N = 2049; HALF = 1536.; C = 1.5
W = json.load(open(A + '/welt.json')); H = np.fromfile(A + '/hoehe.bin', '<f4').reshape(N, N).astype(float); ma = np.fromfile(A + '/maske.bin', 'u1').reshape(N, N, 4).copy(); no = np.fromfile(A + '/normal.bin', 'u1').reshape(N, N, 4).copy(); H0 = H.copy()
g1 = np.arange(N) * C - HALF; X, Z = np.meshgrid(g1, g1); r2 = lambda *a: [round(float(x), 3) for x in a]; r = np.random.default_rng(77)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def HL(x, z): u, v = (x + HALF) / C, (z + HALF) / C; i, j = int(u), int(v); a, b = u - i, v - j; return float((H[j, i] * (1 - a) + H[j, i + 1] * a) * (1 - b) + (H[j + 1, i] * (1 - a) + H[j + 1, i + 1] * a) * b)
_m = {}
def form(n):
    if n not in _m: _m[n] = FA.modell(n, n.startswith('orte/'))
    return _m[n]
def koll(i):
    """Hindernisse und Stufen zu Objekt i"""
    n, x, y, z, rot, s = W['obj'][i][:6]; c, q = math.cos(rot), math.sin(rot); ort = lambda a, b: (x + (a * c + b * q) * s, z + (-a * q + b * c) * s)
    if n.startswith('orte/irrgarten'):
        for x0, z0, x1, z1 in irrplan.waende(n[-1]): D = irrplan.DICK / 2 - .06; W['koll'].append(r2(*ort((x0 + x1) / 2, (z0 + z1) / 2), abs(x1 - x0) / 2 + D, abs(z1 - z0) / 2 + D, rot, irrplan.HOCH) + [i])
        return
    _, ka, st = form(n)
    for a in st: W['tritte'].append(r2(*ort(a[0], a[1]), a[2] * s, a[3] * s, a[4] + rot, y + a[5] * s) + [i])
    for a in ka: W['koll'].append(r2(*ort(a[0], a[1]), a[2] * s, a[3] * s, a[4] + rot, a[5] * s) + [i])
def frei_von(nr): W['koll'] = [k for k in W['koll'] if len(k) < 7 or k[6] not in nr]; W['tritte'] = [t for t in W['tritte'] if t[-1] not in nr]
def setz(n, x, z, rot, s=1., k=1, y=None):
    n = n if '/' in n else 'dinge/' + n; W['obj'].append([n, round(x, 2), round(HL(x, z) if y is None else y, 2), round(z, 2), round((rot + math.pi) % math.tau - math.pi, 4), round(s, 3)]); i = len(W['obj']) - 1
    if k: koll(i)
    return i
def tausch(i, n, x=None, z=None):
    o = W['obj'][i]; o[0] = n; frei_von({i}); o[1], o[3] = (o[1], o[3]) if x is None else (round(x, 2), round(z, 2)); o[5] = 1.0; koll(i)
class Rahmen:
    """a = quer, v = Tiefe von der Stadt weg; Drehung 0 blickt zur Stadt"""
    def __init__(s, g, n): s.g = np.array(g, float); s.n = np.array(n, float); s.R = math.atan2(-n[0], -n[1]); c, q = math.cos(s.R), math.sin(s.R); s.a = np.array([c, -q])
    def w(s, a, v): p = s.g + s.a * a + s.n * v; return float(p[0]), float(p[1])
    def um(s, x, z): d0, d1 = x - s.g[0], z - s.g[1]; return d0 * s.a[0] + d1 * s.a[1], d0 * s.n[0] + d1 * s.n[1]
GRAS = []
def ebnen(R, a, v0, v1, y, weich):
    """Rechteck auf Höhe y bringen, Rand weich auslaufen lassen; Bewuchs, Kram und Wege darin räumen"""
    U, V = R.um(X, Z); d = np.hypot(np.maximum(np.abs(U) - a, 0), np.maximum(np.maximum(v0 - V, V - v1), 0)); t = 1 - ss(0, weich, d); global H; H = H * (1 - t) + y * t; GRAS.append((R, a, v0, v1)); drin = d < 2; ma[drin] = 0; ma[..., 2] = (ma[..., 2] * ss(0, 14, d)).astype('u1')
    weg = set()
    for i, o in enumerate(W['obj']):
        u, v = R.um(o[1], o[3])
        if abs(u) < a - 1 and v0 + 1 < v < v1 and 'mauer' not in o[0] and 'turm' not in o[0]: o[0] = 'dinge/sack_1'; o[2] = -400.0; weg.add(i)
        elif d[int((o[3] + HALF) / C), int((o[1] + HALF) / C)] < weich and i not in weg: o[2] = round(o[2] + HL(o[1], o[3]) - bil0(o[1], o[3]), 2)
    frei_von(weg); W['koll'] = [k for k in W['koll'] if len(k) > 6 or not (lambda q: abs(q[0]) < a and v0 + 1 < q[1] < v1)(R.um(k[0], k[1]))]
    for l in W['pfade'] + W['wege']:
        for p in l:
            u, v = R.um(p[0], p[1])
            if abs(u) < a + 5 and v0 < v < v1 + 5: b = min(((a + 6 - u), 0), ((u + a + 6), 1), ((v1 + 6 - v), 2))[1]; p[0], p[1] = [round(q, 2) for q in (R.w(a + 6, v) if b == 0 else R.w(-a - 6, v) if b == 1 else R.w(u, v1 + 6))]
def bil0(x, z): u, v = (x + HALF) / C, (z + HALF) / C; i, j = int(u), int(v); a, b = u - i, v - j; return float((H0[j, i] * (1 - a) + H0[j, i + 1] * a) * (1 - b) + (H0[j + 1, i] * (1 - a) + H0[j + 1, i + 1] * a) * b)
def pflaster(R, form_, art='p'):
    """Hof und Wege pflastern: form_(U, V) = Abstand zum Rand, innen negativ"""
    U, V = R.um(X, Z); rau = nd.gaussian_filter(r.standard_normal((N, N)), 2) * 3.2; d = form_(U, V) + rau * .5; t = 1 - ss(-.8, .9, d); k = 1 if art == 'p' else 0; ma[..., k] = np.maximum(ma[..., k], (t * 255).astype('u1'))
    if art == 'p': ma[..., 0] = np.maximum(ma[..., 0], (t * 255).astype('u1'))
def strasse(R, start):
    """freier Weg vom Straßennetz bis ins Tor"""
    G = 1.0; x0, z0 = min(start[0], R.g[0]) - 45, min(start[1], R.g[1]) - 45; nx, nz = int(abs(start[0] - R.g[0]) + 90), int(abs(start[1] - R.g[1]) + 90); B = np.zeros((nz, nx)); gx, gz = np.meshgrid(x0 + np.arange(nx), z0 + np.arange(nz))
    for k in W['koll']:
        if abs(k[0] - x0 - nx / 2) > nx / 2 + 15 or abs(k[1] - z0 - nz / 2) > nz / 2 + 15: continue
        dx, dz = gx - k[0], gz - k[1]; c, q = math.cos(k[4]), math.sin(k[4]); u, v = dx * c - dz * q, dx * q + dz * c; e = np.maximum(np.abs(u) - k[2], np.abs(v) - (k[3] or k[2])); B = np.maximum(B, e < .4); B = np.maximum(B, np.clip(1 - e / 3.2, 0, .95))
    a, b = (int(start[1] - z0), int(start[0] - x0)), (int(R.w(0, 1)[1] - z0), int(R.w(0, 1)[0] - x0)); D = {a: 0}; vor = {}; q = [(0, a)]
    while q:
        d, p = heapq.heappop(q)
        if p == b: break
        if d > D[p]: continue
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                n = (p[0] + i, p[1] + j)
                if (i or j) and 0 <= n[0] < nz and 0 <= n[1] < nx and B[n] < 1:
                    e = d + math.hypot(i, j) * (1 + 5 * B[n])
                    if e < D.get(n, 1e9): D[n] = e; vor[n] = p; heapq.heappush(q, (e, n))
    if b not in D: print('   KEINE Straße'); return []
    l = [b]
    while l[-1] != a: l.append(vor[l[-1]])
    P = np.array(l[::-1], float); P[1:-1] = nd.gaussian_filter1d(P, 3, axis=0, mode='nearest')[1:-1]; P = P[::4].tolist() + [P[-1].tolist()]; l = [[round(p[1] + x0, 2), round(p[0] + z0, 2)] for p in P]; d = np.full((N, N), 99.); m = (np.abs(X - R.g[0]) < 200) & (np.abs(Z - R.g[1]) < 200)
    for p, q in zip(l[:-1], l[1:]): p, q = np.array(p), np.array(q); w = q - p; t = np.clip(((X[m] - p[0]) * w[0] + (Z[m] - p[1]) * w[1]) / max(1e-6, w @ w), 0, 1); d[m] = np.minimum(d[m], np.hypot(X[m] - p[0] - w[0] * t, Z[m] - p[1] - w[1] * t))
    t = 1 - ss(2.2, 3.4, d); ma[..., 1] = np.maximum(ma[..., 1], (t * 255).astype('u1')); ma[..., 0] = np.maximum(ma[..., 0], (t * 51).astype('u1')); return l
SG = W['schlossgarten'] = []
def irrgarten(R, k, v, ident, name, feinde, zahl, y):
    """Irrgarten mit Brunnen, Truhen in den Sackgassen und kleinen Gegnern"""
    x, z = R.w(0, v); setz('orte/irrgarten_' + k, x, z, R.R, y=y); setz('orte/springbrunnen', x, z, R.R, y=y); U = lambda a, b: r2(*R.w(a, v - b)); sk = irrplan.sack(k); r.shuffle(sk); sk.sort(key=lambda p: -math.hypot(*p)); tr = [U(*p) for p in sk[:3]]
    zelle = [irrplan.ort(i + .5, j + .5) for i in range(irrplan.NX) for j in range(irrplan.NZ - 1) if not (i in irrplan.MITTE[0] and j in irrplan.MITTE[1])]; f = []
    while len(f) < zahl:
        p = zelle[r.integers(len(zelle))]
        if all(math.hypot(p[0] - q[0], p[1] - q[1]) > 9 for q in f): f.append(p)
    SG.append(dict(id=ident, name=name, x=round(x, 2), z=round(z, 2), rot=round(R.R, 4), truhen=tr, feinde=[[feinde[i % len(feinde)]] + U(*p) for i, p in enumerate(f)], mitte=U(0, -4.8)))
    pflaster(R, lambda a, b: np.hypot(a, b - v) - 5.6)
def mauerzug(R, p, q, n, zahl, lang, nach):
    """zahl Mauerstücke von p nach q; nach = Drehung der Außenseite"""
    L = math.hypot(q[0] - p[0], q[1] - p[1])
    for i in range(zahl): t = (i + .5) / zahl; x, z = R.w(p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t); setz('orte/' + n, x, z, R.R + nach, L / zahl / lang, y=R.y - .05)
# ── die fünf Städte ──
STADT = dict(
    stE=dict(k=7, m=3, a0=0, seg=26.8, w=205.7, mauer='mauer', tor='mauertor_auf', turm='mauerturm', haus='eburg', irr='e', schmied='schmiede', laden=('ghaus_4', 'ghaus_6'), extra='kaserne', schild=('Burgschmiede', 'Rüstkammer', 'Hoflieferant'), feind=['ratte', 'wildschwein'], name='Burg Falkenmarkt', garten='Irrgarten von Falkenmarkt', baum='baeume/kirsche_0', zier='statues_roman'),
    stB=dict(k=26, m=1, a0=180, seg=25.9, w=235.4, mauer='imauer', tor='imauertor_auf', turm='iturm', haus='bburg', irr='b', schmied='bschmiede', laden=('bhaus_4', 'bhaus_6'), extra='bhof', schild=('Rosenschmiede', 'Klingen am Hof', 'Hofkrämer'), feind=['ranke', 'wildschwein'], name='Schloss Rosenthron', garten='Rosenirrgarten', baum='baeume/apfelbl_0', zier='statue_aphrodite_small'),
    stD=dict(k=7, m=3, a0=90, seg=26.8, w=244.3, mauer='mauer', tor='mauertor_auf', turm='mauerturm', haus='dburg', irr='d', schmied='schmiede', laden=('chaus_1', 'chaus_3'), extra='langhaus', schild=('Aschenschmiede', 'Klingen der Nacht', 'Letzter Krämer'), feind=['skelett', 'geist'], name='Schloss Grabenhall', garten='Dornengarten', baum='baeume/toteiche_1', zier='statues_ptol'),
    stS=dict(k=4, m=7, a0=0, seg=25.9, w=270, mauer='imauer', tor='imauertor_auf', turm='iturm', haus='sburg', irr='s', schmied='ischmiede', laden=('ihaus_2', 'ihaus_5'), extra='kaserne', schild=('Königliche Esse', 'Zeughaus', 'Marketender'), feind=['brand', 'golem'], name='Burg Eisenwall', garten='Basaltgänge', baum='baeume/trocken', zier='obelisk'),
    stF=dict(k=6, m=3, a0=0, seg=26.8, w=240, mauer='mauer', tor='mauertor_auf', turm='mauerturm', haus='fburg', irr='f', schmied='fschmiede', laden=('fhaus_3', 'fhaus_5'), extra='fhalle', schild=('Frostesse', 'Klingen aus Firn', 'Eiskrämer'), feind=['wolf', 'skelett'], name='Schloss Firnkron', garten='Frostgarten', baum='baeume/tanne_1', zier='statues_roman'))
B_ = 38.; TIEF = 139.; HAUS = 74.
nurst = sys.argv[3:]
for st in W['staedte']:
    c = STADT[st['id']]
    if nurst and st['id'] not in nurst: continue
    apo = c['m'] * c['seg'] / (2 * math.tan(math.pi / c['k'])); a = math.radians(c['w']); n = (math.cos(a), math.sin(a)); R = Rahmen((st['v'][0] + n[0] * apo, st['v'][1] + n[1] * apo), n)
    i = min((i for i, o in enumerate(W['obj']) if 'mauer' in o[0] or 'destruct' in o[0]), key=lambda i: math.hypot(W['obj'][i][1] - R.g[0], W['obj'][i][3] - R.g[1])); print(st['id'], 'Tor statt', W['obj'][i]); y = R.y = W['obj'][i][2] if c['k'] != 7 or st['id'] == 'stE' else HL(*R.w(0, -6)); y = R.y = HL(*R.w(0, -4)); W['obj'][i][2] = round(y, 2)
    ebnen(R, B_ + 5, 2.5, TIEF + 5, y, 34); tausch(i, 'orte/' + c['tor'], *R.w(0, 0)); W['obj'][i][4] = round(R.R + math.pi, 4); frei_von({i}); koll(i)
    ml = 27. if c['mauer'] == 'mauer' else 26.; v0 = -7 if c['k'] == 26 else -1
    for g in (-1, 1): mauerzug(R, (g * B_, v0), (g * B_, 66), c['mauer'], 3, ml, -g * math.pi / 2 + math.pi); mauerzug(R, (g * B_, 66), (g * B_, TIEF), c['mauer'], 3, ml, -g * math.pi / 2 + math.pi)
    mauerzug(R, (-B_, TIEF), (B_, TIEF), c['mauer'], 3, ml, math.pi)
    for g in (-1, 1):
        for v, dr in ((v0 + 1, 0), (66, -g * math.pi / 2 + math.pi), (TIEF, math.pi)): x, z = R.w(g * B_, v); setz('orte/' + c['turm'], x, z, R.R + dr, 1.1 if v == TIEF else 1., y=y - .1)
    # Haupthaus
    x, z = R.w(0, HAUS); setz('orte/' + c['haus'], x, z, R.R, y=y); t = R.w(0, HAUS - 10.0); alt = dict(st['schloss']); neu = dict(n=c['haus'], x=round(x, 2), z=round(z, 2), rot=round(R.R, 4), tx=round(t[0], 2), tz=round(t[1], 2), burg=1, name=c['name'])
    poi = next(p for p in W['poi'] if p['id'] == st['id'] or p.get('stadt') and math.hypot(p['x'] - st['v'][0], p['z'] - st['v'][1]) < 5); on = min(W['obj'], key=lambda o: math.hypot(o[1] - alt['x'], o[3] - alt['z']))[0][5:]
    for q in poi['haus']:
        if q.get('burg'): q.pop('burg'); q['als'] = 'halle'; q['n'] = on; st['haus'].append(q)
    st['schloss'] = neu; poi['haus'].append(neu)
    # Läden, Marktstände und Kaserne um den Brunnen
    def haus(n_, a_, v_, art=None, nr=0):
        dr = math.pi / 2 if a_ < 0 else -math.pi / 2; lo, hi = np.array(INFO[n_]['lo']), np.array(INFO[n_]['hi']); x, z = R.w(a_, v_); i = setz('orte/' + n_, x, z, R.R + dr, y=y); w = R.R + dr; f = hi[2] + .9; h = dict(n=n_, x=round(x, 2), z=round(z, 2), rot=round(w, 4), tx=round(x + math.sin(w) * f, 2), tz=round(z + math.cos(w) * f, 2))
        if art: h['laden'] = art; h['schild'] = c['schild'][nr]; st['laeden'].append(dict(id=f"{st['id']}_{art}_hof", art=art, name=c['schild'][nr], h=h, stand=[round(x + math.sin(w) * (f + 1.6), 2), round(z + math.cos(w) * (f + 1.6), 2)], hof=1))
        else: st['haus'].append(h)
        poi['haus'].append(h); return i
    INFO = json.load(open('assets/orte/info.json'))
    haus(c['schmied'], -25.5, 19, 'schmied', 0); haus(c['laden'][0], 26, 16, 'waffen', 1); haus(c['laden'][1], 26, 33, 'kramer', 2); haus(c['extra'], -25.5, 40)
    x, z = R.w(0, 27); setz('well_1_a', x, z, R.R, 1.15, y=y)
    for j, (w, art) in enumerate(((55, 'brot'), (100, 'obst'), (260, 'stoff'), (305, 'trank'))):
        w = math.radians(w); x, z = R.w(math.sin(w) * 11.5, 27 - math.cos(w) * 11.5); dr = R.R + math.atan2(-math.sin(w), -math.cos(w)); setz('awning_wood_large', x, z, dr, 1., y=y); q = R.w(math.sin(w) * 12.2, 27 - math.cos(w) * 12.2); setz(('table1_long', 'produce_bins', 'table1_long', 'produce_bins')[j], *q, dr, 1., y=y); st['staende'].append(dict(x=round(x, 2), z=round(z, 2), rot=round(dr, 4), art=art))
    # Übungsplatz und Hofgut
    for a_, v_, n_, dr, s_ in ((-19, 51, 'sword_rack', .3, 1), (-24, 53.5, 'blacksmith_armorstand_armor', 0, 1), (-28, 52, 'hay_large', .4, 1), (-14.5, 54, 'sword_rack', 0, 1), (18, 47, 'hay_cart', 1.2, 1), (25, 49, 'crate_pile', .2, 1), (30, 46, 'barrel_a', 0, 1.1), (29, 48, 'barrel_a', 1, 1.1), (30, 5.5, 'wagon_four_wheel_empty', 1.4, 1), (-29, 6, 'woodcord', .1, 1), (22, 6, 'food_sack', 0, 1), (-20, 6.5, 'waterbin_a', 0, 1), (8, 46, 'bench_1', math.pi, 1), (-8, 46, 'bench_1', math.pi, 1)): setz(n_, *R.w(a_, v_), R.R + dr, s_, y=y)
    for g in (-1, 1): setz(c['zier'], *R.w(g * 6.4, 53), R.R, 1.1, y=y)
    # Bäume am Rand, Bänke im Garten
    for g in (-1, 1):
        for v_ in (57.5, 91, 104, 118, 132): setz(c['baum'], *R.w(g * (32.2 if v_ > 60 else 33), v_), r.uniform(0, 6), r.uniform(.72, .95), y=y)
        for v_ in (97.5, 125): setz('bench_1', *R.w(g * 29.6, v_), R.R - g * math.pi / 2, 1, y=y)
    irrgarten(R, c['irr'], 113.5, 'irr_' + st['id'], c['garten'], c['feind'], 6, y)
    pflaster(R, lambda a, b: np.minimum.reduce([np.maximum(np.abs(a) - 4.2, np.abs(b - 30) - 34), np.hypot(a, b - 27) - 15.5, np.maximum(np.abs(a) - 11, np.abs(b - 57) - 5), np.maximum(np.abs(b - 19) - 2.2, np.abs(a) - 20), np.maximum(np.abs(b - 38) - 2.2, np.abs(a) - 20)]))
    pflaster(R, lambda a, b: np.minimum(np.maximum(np.abs(np.abs(a) - 29) - 1.6, np.abs(b - 91) - 41), np.maximum(np.abs(a) - 29, np.abs(b - 91) - 1.7)), 'w')
    for a_, v_ in ((-5.2, 8), (5.2, 8), (-5.2, 46), (5.2, 46), (-15.2, 27), (15.2, 27), (-26.2, 66), (26.2, 66), (-27.2, 91), (27.2, 91), (-27.2, 113), (27.2, 113)): p = R.w(a_, v_); st['laternen'].append(r2(*p)); W['koll'].append(r2(*p, .12, 0, 0, 2.7))
    # Straße: vom nächsten Punkt des Netzes durchs Tor zum Schloss
    P = sorted((q for l in st['strassen'] for q in l), key=lambda q: math.hypot(q[0] - R.w(0, -8)[0], q[1] - R.w(0, -8)[1])); l = strasse(R, P[0]); st['tore'].append(r2(*R.g) + ([st['tore'][0][2]] if len(st['tore'][0]) > 2 else []))
    st['strassen'] += [l + [r2(*R.w(0, v_)) for v_ in (8, 14)], [r2(*R.w(math.sin(w) * 7.5, 27 - math.cos(w) * 7.5)) for w in np.linspace(0, math.tau, 13)], [r2(*R.w(0, v_)) for v_ in (40, 50, 58)], [r2(*R.w(a_, v_)) for a_, v_ in ((-29, 58), (-29, 91), (-29, 130))], [r2(*R.w(a_, v_)) for a_, v_ in ((29, 58), (29, 91), (29, 130))]]
    st['hof'] = dict(x=r2(*R.w(0, 27))[0], z=r2(*R.w(0, 27))[1], r=48, rot=round(R.R, 4), g=r2(*R.g), a=B_, t=TIEF, uebung=[r2(*R.w(a_, v_)) for a_, v_ in ((-21, 56), (-16, 57.5), (-26, 57))]); print('   Höhe', round(y, 1), 'Weg', len(l))
# ── die beiden feindlichen Burgen ──
def feindburg(pid, alt, haus, wo, rot, weg, tor, n, irr, name, feinde):
    if nurst and pid not in nurst: return
    p = next(q for q in W['poi'] if q['id'] == pid); y = p['y']
    for i in weg: W['obj'][i][0] = 'dinge/sack_1'; W['obj'][i][2] = -400.
    frei_von(set(weg)); tausch(alt, 'orte/' + haus, *wo); W['obj'][alt][2] = round(HL(*wo), 2); W['obj'][alt][4] = rot; frei_von({alt}); koll(alt); t = (wo[0] + math.sin(rot) * 10., wo[1] + math.cos(rot) * 10.)
    p['haus'][0].update(n=haus, x=round(wo[0], 2), z=round(wo[1], 2), rot=rot, tx=round(t[0], 2), tz=round(t[1], 2))
    o = W['obj'][tor]; R = Rahmen((o[1], o[3]), n); R.y = HL(*R.w(0, 0)); ebnen(R, 27, 5, 51, R.y, 24); tausch(tor, 'orte/mauertor_auf'); W['obj'][tor][4] = round(R.R + math.pi, 4); frei_von({tor}); koll(tor); irrgarten(R, irr, 27.5, 'irr_' + pid, name, feinde, 8, R.y); pflaster(R, lambda a, b: np.maximum(np.abs(a) - 3, np.abs(b - 3) - 8))
feindburg('kronburg', 1044, 'kburg', (850., -967.), 0., (1049, 1050), 1035, (1., 0.), 'f', 'Garten der Frostkrone', ['skelett', 'wolf'])
feindburg('rabenhorst', 996, 'rburg', (-937., -652.5), .5, (997, 998, 999), 995, (-math.cos(.5), math.sin(.5)), 'd', 'Rabengarten', ['skelett', 'geist'])
# ── Bewuchs räumen, Normalen und Karte ──
def drin(x, z, m=2.): o = np.zeros(len(x), bool); [o.__ior__((lambda q: (np.abs(q[0]) < a + m) & (q[1] > v0 - 1) & (q[1] < v1 + m))(R.um(x, z))) for R, a, v0, v1 in GRAS]; return o
def geglaettet(a, k): 
    x, z = a[:, 3], a[:, 11]; u, v = (x + HALF) / C, (z + HALF) / C; i, j = np.clip(u.astype(int), 0, N - 2), np.clip(v.astype(int), 0, N - 2); p, q = u - i, v - j; b = lambda F: (F[j, i] * (1 - p) + F[j, i + 1] * p) * (1 - q) + (F[j + 1, i] * (1 - p) + F[j + 1, i + 1] * p) * q; d = b(H) - b(H0); a[:, 7] += np.where(a[:, 7] > -300, d, 0).astype('f4'); a[drin(x, z) | (ma[np.round(v).astype(int).clip(0, N - 1), np.round(u).astype(int).clip(0, N - 1), 1] > 90) & (np.abs(d) >= 0) & (np.array([ma0[int(round(q_)), int(round(p_)), 1] for p_, q_ in zip(u.clip(0, N - 1), v.clip(0, N - 1))]) < 90), 7] = -400; return a
ma0 = np.fromfile(A + '/maske.bin', 'u1').reshape(N, N, 4)
for n_, k in (('bewuchs', 12), ('fern', 16)): geglaettet(np.fromfile(f'{A}/{n_}.bin', '<f4').reshape(-1, k), k).tofile(f'{O}/{n_}.bin')
roh = open(A + '/stamm.bin', 'rb').read(); kopf = (384 * 384 + 1) * 4; a = np.frombuffer(roh[kopf:], '<f4').reshape(-1, 3).copy(); a[drin(a[:, 0], a[:, 1]) | (ma[np.round((a[:, 1] + HALF) / C).astype(int).clip(0, N - 1), np.round((a[:, 0] + HALF) / C).astype(int).clip(0, N - 1), 1] > 90) & (ma0[np.round((a[:, 1] + HALF) / C).astype(int).clip(0, N - 1), np.round((a[:, 0] + HALF) / C).astype(int).clip(0, N - 1), 1] < 90), 2] = 0; open(O + '/stamm.bin', 'wb').write(roh[:kopf] + a.tobytes())
anders = nd.binary_dilation(np.abs(H - H0) > .01, iterations=6); gz, gx = np.gradient(H, C); nl = 1 / np.sqrt(1 + gx * gx + gz * gz); ao = np.clip(.5 + (H - nd.gaussian_filter(H, 7)) * .05, 0, 1); b8 = lambda q: np.clip(q * 255, 0, 255).astype('u1')
for k, q in ((0, -gx * nl * .5 + .5), (1, -gz * nl * .5 + .5), (2, ao)): no[..., k] = np.where(anders, b8(q), no[..., k])
no[..., 3][drin(X.ravel(), Z.ravel()).reshape(N, N)] = 0
from PIL import Image
K = np.asarray(Image.open(A + '/karte.webp').convert('RGB')).astype(float); d = nd.gaussian_filter(anders.astype(float), 3); gras = np.array(nd.gaussian_filter(K, (9, 9, 0))); sch = (1 + np.clip((gx * .7 + gz * .8) * nl, -.5, .5) * -.55)[..., None]; neu = gras * sch; pf = nd.gaussian_filter(ma[..., 1] / 255., .7)[..., None]; neu = neu * (1 - pf) + np.array([176, 160, 132.]) * pf; dr_ = drin(X.ravel(), Z.ravel(), 6.).reshape(N, N) | (np.abs(ma[..., 1].astype(int) - ma0[..., 1]) > 60); d = np.maximum(d, nd.gaussian_filter(dr_.astype(float), 1.5))[..., None]; K = K * (1 - d) + neu * d
Image.fromarray(np.clip(K, 0, 255).astype('u1')).save(O + '/karte.webp', quality=88)
H.astype('<f4').tofile(O + '/hoehe.bin'); ma.tofile(O + '/maske.bin'); no.tofile(O + '/normal.bin'); json.dump(W, open(O + '/welt.json', 'w'), separators=(',', ':'), ensure_ascii=False); print(len(W['obj']), 'Objekte,', len(W['koll']), 'Hindernisse')
