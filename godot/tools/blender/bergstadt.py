"""Himmelstieg: Häuserzeilen am Stadtberg, Baustein für Baustein per Wave Function Collapse gesetzt, dazu die Himmelsburg auf dem Gipfel.
python bergstadt.py <assets> plan            Bausteine auslosen, Kollision, Türen und Objekte in welt.json eintragen
python bergstadt.py <assets> bau <nr ...>    Stücke bauen (burg = Himmelsburg)"""
import sys, json, math, random
O = sys.argv[1]; W = json.load(open(O + '/welt/welt.json')); H = W['himmelstieg']; GE = 4; SP = 4.7
# ── Wave Function Collapse ──
# Bausteine: Name -> (Geschosse, in denen er stehen darf; Gewicht)
ST = dict(leer=((0, 1, 2, 3), 2.0), tuer=((0,), 2.2), stube=((0,), 2.4), stand=((0,), .8), wand=((1, 2, 3), 1.5), fenster=((1, 2, 3), 5.), balkon=((1, 2, 3), 1.6), erker=((1, 2), 1.3), flach=((1, 2, 3), 2.6), dach=((2, 3), 1.7))
VOLL = {'tuer', 'stube', 'stand', 'wand', 'fenster', 'balkon', 'erker'}; OBEN = {'flach', 'dach'}
def ueber(a, b):         # b steht auf a
    if a in OBEN or a == 'leer': return b == 'leer'
    if b == 'leer': return False                       # jedes Haus bekommt ein Dach
    if a == 'erker' and b in ('balkon', 'erker'): return False
    if a == 'stand' and b in ('erker', 'dach', 'flach'): return False
    return not (a in ('tuer', 'stube') and b == 'dach')
def neben(a, b):
    if a == b == 'tuer' or a == b == 'stand' or a == b == 'erker': return False
    if {a, b} == {'balkon', 'erker'} or {a, b} == {'leer', 'erker'} or {a, b} == {'leer', 'balkon'}: return False
    if {a, b} == {'dach', 'flach'}: return False       # gleiche Höhe, gleiche Dachart
    return True
def wfc(nx, r):
    while True:
        Z = [[{k for k, (g, _) in ST.items() if y in g} for y in range(GE + 1)] for _ in range(nx)]
        for x in range(nx): Z[x][GE] = {'leer', 'flach', 'dach'}
        def ordne(lauf):
            while lauf:
                x, y = lauf.pop()
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    a, b = x + dx, y + dy
                    if not (0 <= a < nx and 0 <= b <= GE): continue
                    ok = {t for t in Z[a][b] if any((neben(s, t) if dx else ueber(s, t) if dy > 0 else ueber(t, s)) for s in Z[x][y])}
                    if ok != Z[a][b]:
                        if not ok: return False
                        Z[a][b] = ok; lauf.append((a, b))
            return True
        if not ordne([(x, y) for x in range(nx) for y in range(GE + 1)]): continue
        gut = True
        while gut:
            offen = [(len(Z[x][y]) + r.random() * .5, x, y) for x in range(nx) for y in range(GE + 1) if len(Z[x][y]) > 1]
            if not offen: return [[next(iter(q)) for q in s] for s in Z]
            _, x, y = min(offen); l = sorted(Z[x][y]); g = [ST[k][1] * (.35 if k == 'leer' and y == 0 else .5 if k in OBEN and y < 2 else 1) for k in l]; Z[x][y] = {r.choices(l, g)[0]}; gut = ordne([(x, y)])
def hoch(l): return H['grund'] + .4 + H['hub'] * min(max(l, 0), H['ende'])
def ort(l, f): a = H['ph'] + l * math.tau; r = H['r0'] - H['gang'] * (l + f); return H['x'] + math.cos(a) * r, H['z'] + math.sin(a) * r, a
def spalten():
    l = .035; o = []
    while l < H['ende'] - .10: r = H['r0'] - H['gang'] * (l + .39); s = SP / r / math.tau; o.append(l + s / 2); l += s
    return o
def stuecke():
    s = spalten(); r = random.Random(77); m = wfc(len(s), r); aus = []; i = 0
    while i < len(s):
        n = 0; a = i
        while i < len(s) and n < 12: i += 1; n += 1
        aus.append(list(zip(s[a:i], m[a:i])))
    return aus
STK = stuecke()
def anker(k): l = STK[k][len(STK[k]) // 2][0]; x, z, _ = ort(l, .5); return round(x, 2), round(hoch(l), 2), round(z, 2)
if sys.argv[2] == 'plan':
    W['obj'] = [o for o in W['obj'] if 'himmel_' not in o[0]]; W['koll'] = [k for k in W['koll'] if len(k) < 7 or k[6] < len(W['obj'])]; W['weiler'] = [w for w in W['weiler'] if w['id'] != 'wHS']; haus = []; nb = 0
    for k, stk in enumerate(STK):
        nr = len(W['obj']); x, y, z = anker(k); W['obj'].append([f'orte/himmel_{k}', x, y, z, 0, 1])
        for l, sp in stk:
            g = sum(t in VOLL for t in sp)
            if g: x, z, a = ort(l, .57); nb += g; W['koll'].append([round(x, 2), round(z, 2), 2.75, SP / 2 + .1, round(-a, 3), round(g * 3 + 1., 1), nr])
            if sp[0] == 'tuer' and l < 3.4: x, z, a = ort(l, .57); tx, tz, _ = ort(l, .30); haus.append(dict(n=f'himmel_{k}', x=round(x, 2), z=round(z, 2), rot=round(math.pi / 2 - a, 3), tx=round(tx, 2), tz=round(tz, 2)))
    nr = len(W['obj']); W['obj'].append(['orte/himmel_burg', H['x'], round(hoch(9), 2), H['z'], 0, 1]); W['koll'].append([H['x'], H['z'], 5.6, 5.0, 0, 20, nr])
    W['weiler'].append(dict(id='wHS', tal='F', name='Himmelstieg', r=62, v=[H['x'], H['z']], y=round(hoch(9), 2), dorf='Himmelstieg', haus=haus[::max(1, len(haus) // 14)][:14], berg=1)); W['poi'] = [p for p in W['poi'] if p['id'] != 'wHS'] + [dict(id='wHS', name='Himmelstieg', x=H['x'], z=H['z'], r=62, weiler=1, y=round(hoch(9), 2))]
    g_ = lambda sp: sum(t in VOLL for t in sp); H['daecher'] = [[*[round(v, 2) for v in ort(l, .57 - 2.2 / H['gang'])[:2]], round(hoch(l) + g_(sp) * 3 + .5, 2), round(l, 3)] for stk in STK for l, sp in stk if g_(sp)]; H['rand'] = [[*[round(v, 2) for v in ort(l, .03)[:2]], round(hoch(l) + 3.7, 2)] for stk in STK for l, sp in stk if g_(sp)]; H['spitze'] = round(hoch(9) + 16.6, 2)
    json.dump(W, open(O + '/welt/welt.json', 'w'), separators=(',', ':'), ensure_ascii=False); print('Stücke', len(STK), 'Spalten', sum(map(len, STK)), 'Räume', nb, 'Türen', len(haus)); sys.exit()
import numpy as np
from haeuser import *; from teile_bi import walmdach
O_ = v3(0, 1, 0); SCHIEFER = 9; ROT = (.78, .30, .24); WEISS = [(1.02, .98, .92), (.98, .90, .78), (.94, .92, .90), (1.0, .84, .70), (.90, .82, .74)]; DUNKEL = (.55, .45, .40)
def band(s, m, q, n, w, y, h=.34): s.quader(m + O_ * y + n * .07, q, O_, (w / 2 + .05, h / 2, .12), PUTZ, np.array(ROT) * .75, .03); s.quader(m + O_ * (y + h / 2 + .06) + n * .14, q, O_, (w / 2 + .08, .055, .22), HOLZ, DUNKEL, .015)
def mauer(s, p, n, w, y0, y1, ton, schraeg=0., tief=5.4, bild=PUTZ):
    """Kasten mit leicht geböschter Front"""
    q = np.cross(O_, n); a = lambda u, y, t: p + q * u * (w / 2) + O_ * y + n * (t + (schraeg if y == y0 else 0)); s.feld([a(-1, y0, 0), a(1, y0, 0), a(1, y1, 0), a(-1, y1, 0)], bild, .8, aussen=n, ton=ton, tonf=s.putzton(y0, y1) if bild == PUTZ else None)
    for g in (-1, 1): s.feld([a(g, y0, 0), a(g, y0, -tief), a(g, y1, -tief), a(g, y1, 0)], bild, 1.2, aussen=q * g, ton=ton)
def glas(s, m, n, w, h, licht):
    """Fenster mit dunklem, nach unten breiterem Rahmen und Holzsims"""
    q = np.cross(O_, n); f = lambda u, y: m + q * u + O_ * y; s.feld([f(-w / 2 - .20, -h / 2 - .12) + n * .02, f(w / 2 + .20, -h / 2 - .12) + n * .02, f(w / 2 + .10, h / 2 + .10) + n * .02, f(-w / 2 - .10, h / 2 + .10) + n * .02], HOLZ, 9, aussen=n, ton=(.30, .22, .20)); s.feld([f(-w / 2, -h / 2) + n * .05, f(w / 2, -h / 2) + n * .05, f(w / 2, h / 2) + n * .05, f(-w / 2, h / 2) + n * .05], GLAS, 9, aussen=n, leucht=licht, uv=lambda u, v, P: np.c_[u * .5 if w < 1 else u, 1 - v * .8])
    s.balken(f(-w / 2 - .22, h / 2 + .17) + n * .12, f(w / 2 + .22, h / 2 + .17) + n * .12, .12, .26, n, ton=np.array(ROT)); s.balken(f(0, -h / 2) + n * .07, f(0, h / 2) + n * .07, .06, .05, n, ton=DUNKEL); s.balken(f(-w / 2, .12 * h) + n * .07, f(w / 2, .12 * h) + n * .07, .05, .05, n, ton=DUNKEL); s.balken(f(-w / 2 - .2, -h / 2 - .1) + n * .1, f(w / 2 + .2, -h / 2 - .1) + n * .1, .09, .2, n, ton=DUNKEL)
def dachrand(s, p, n, w, y, links, rechts):
    q = np.cross(O_, n); s.feld([p - q * w / 2 + O_ * y, p + q * w / 2 + O_ * y, p + q * w / 2 + O_ * y - n * 5.4, p - q * w / 2 + O_ * y - n * 5.4], BRETT, 1.4, aussen=O_, ton=(.62, .56, .52)); s.quader(p + O_ * (y + .18) - n * .12, q, O_, (w / 2 + .05, .30, .16), PUTZ, np.array(ROT) * .8, .03); s.quader(p + O_ * (y + .52) - n * .10, q, O_, (w / 2 + .12, .05, .26), HOLZ, DUNKEL, .015)
    for g, da in ((-1, links), (1, rechts)):
        if da: s.quader(p + q * g * (w / 2 - .14) + O_ * (y + .18) - n * 2.7, n, O_, (2.6, .30, .15), PUTZ, np.array(ROT) * .8, .03)
def stueck(B, k):
    s = B(900 + k); ax, ay, az = anker(k); st = STK[k]; r = random.Random(k); ton = None; putz = WEISS[0]; tief = 0.; R = random.Random(k * 7 + 1); kante = lambda i: 0 <= i < len(st)
    g_ = lambda i: sum(t in VOLL for t in st[i][1]) if kante(i) else 0; bis = 0
    for i, (l, sp) in enumerate(st):
        if i >= bis: bis = i + R.randint(1, 3); putz = np.array(R.choice(WEISS)) * R.uniform(.92, 1.04); tief = R.uniform(-.35, .45)
        x, z, a = ort(l, .57); n = v3(math.cos(a), 0, math.sin(a)); q = np.cross(O_, n); y = hoch(l) - ay; p = v3(x - ax, y, z - az) + n * (2.75 + tief); w = SP + .12; g = g_(i)
        # Brüstung am äußeren Straßenrand
        x2, z2, _ = ort(l, .015); s.quader(v3(x2 - ax, y + .12, z2 - az), q, O_, (SP * .5 * (1 + .39 * H['gang'] / (H['r0'] - H['gang'] * (l + .39))) + .06, .42, .19), STEIN, None, .05, .02)
        if not g:
            if i % 2 == 0: s.rund(p - n * .8 + O_ * -.4, p - n * .8 + O_ * 5.2, .07, .05, 7, HOLZ, DUNKEL)
            continue
        mauer(s, p, n, w, -1.6, .55, (.92, .90, .90), .14, bild=STEIN)
        for e in range(g):
            t = sp[e]; y0, y1 = max(.55, e * 3.0), (e + 1) * 3.0; mauer(s, p, n, w, y0, y1, putz, .05 if e == 0 else 0.); licht = lambda: R.choice((0., .8, 1., 1., .5, 1.))
            if t == 'tuer': s.tuer(p + O_ * .06 + n * .06, n, 1.05, 2.05, 1); glas(s, p + q * 1.55 + O_ * 1.75, n, .6, .8, 1.); band(s, p, q, n, w, 2.82, .16)
            elif t == 'stube': [glas(s, p + q * u + O_ * 1.75, n, .72, .95, licht()) for u in (-1.15, 1.15)]
            elif t == 'stand':
                glas(s, p + O_ * 1.55, n, 2.3, 1.1, 1.); s.quader(p + O_ * .86 + n * .55, q, O_, (1.5, .05, .42), BRETT, None, .012); [s.balken(p + q * u + n * .85 + O_ * -.1, p + q * u + n * .85 + O_ * .85, .10, .10, n) for u in (-1.35, 1.35)]
                s.gitter(lambda u, v: p + np.outer(u * 3.6 - 1.8, q) + np.outer(2.75 - v * .55 - .10 * np.sin(v * 3.1), O_) + np.outer(.1 + v * 1.45, n), 6, 4, LEINEN, None, R.choice(((1.0, .42, .30), (.95, .72, .28), (.42, .55, .80))), aussen=O_)
                for u in range(7): s.rund(p + q * (-1.2 + u * .4) + n * .6 + O_ * .90, p + q * (-1.2 + u * .4) + n * .6 + O_ * (1.02 + .06 * (u % 3)), .13, .10, 7, PUTZ, R.choice(((.9, .35, .2), (.95, .7, .2), (.5, .6, .25))))
            elif t == 'wand': glas(s, p + q * R.uniform(-1, 1) + O_ * (y0 + 1.7), n, .55, .7, licht())
            elif t == 'fenster': [glas(s, p + q * u + O_ * (e * 3 + 1.55), n, .78, 1.12, licht()) for u in ((-1.3, 0., 1.3) if R.random() < .35 else (-1.1, 1.1))]
            elif t == 'balkon':
                glas(s, p + O_ * (e * 3 + 1.35), n, 1.5, 1.75, licht()); s.quader(p + O_ * (e * 3 + .16) + n * .55, q, O_, (1.75, .07, .62), BRETT, None, .012); [s.balken(p + q * u + O_ * (e * 3 - .55), p + q * u + O_ * (e * 3 + .08) + n * .95, .12, .12, q) for u in (-1.4, 1.4)]
                s.balken(p + q * -1.7 + n * 1.1 + O_ * (e * 3 + 1.05), p + q * 1.7 + n * 1.1 + O_ * (e * 3 + 1.05), .09, .09, n, ton=np.array(ROT)); [s.balken(p + q * u + n * 1.1 + O_ * (e * 3 + .2), p + q * u + n * 1.1 + O_ * (e * 3 + 1.05), .06, .06, n) for u in np.linspace(-1.7, 1.7, 9)]
            elif t == 'erker':
                f = p + n * .85; [s.feld([f - q * 1.3 + O_ * (e * 3 + .5), f + q * 1.3 + O_ * (e * 3 + .5), f + q * 1.3 + O_ * (e * 3 + 2.7), f - q * 1.3 + O_ * (e * 3 + 2.7)], BRETT, 1.2, aussen=n, ton=(.80, .55, .46))]; [s.feld([f + q * 1.3 * h + O_ * (e * 3 + .5), f + q * 1.3 * h - n * .9 + O_ * (e * 3 + .5), f + q * 1.3 * h - n * .9 + O_ * (e * 3 + 2.7), f + q * 1.3 * h + O_ * (e * 3 + 2.7)], BRETT, 1.2, aussen=q * h, ton=(.72, .5, .42)) for h in (-1, 1)]; glas(s, f + O_ * (e * 3 + 1.6), n, 1.6, 1.15, 1.)
                s.quader(f - n * .42 + O_ * (e * 3 + .42), q, O_, (1.42, .09, .52), HOLZ, DUNKEL, .02); s.quader(f - n * .38 + O_ * (e * 3 + 2.80), q, O_, (1.55, .10, .64), PUTZ, np.array(ROT) * .85, .03); [s.balken(p + q * u + O_ * (e * 3 - .35), p + q * u + O_ * (e * 3 + .35) + n * .75, .13, .13, q) for u in (-1.0, 1.0)]
            if e and t != 'erker': band(s, p, q, n, w, e * 3 - .02, .14)
        o = sp[g] if g < len(sp) else 'flach'; yy = g * 3.0
        if o == 'dach':
            e = lambda u, t, h: p + q * u * (w / 2 + (.02 if (g_(i + u) == g and kante(i + u)) else .28)) + n * t + O_ * (yy + h); [s.feld([e(-1, a_, b_), e(1, a_, b_), e(1, c_, d_), e(-1, c_, d_)], SCHIEFER, .7, aussen=v3(0, 1, 0) + n * v_, ton=(.86, .62, .54)) for a_, b_, c_, d_, v_ in ((.75, -.25, -2.6, 1.55, .5), (-2.6, 1.55, -5.6, .1, -.5))]; s.quader(p + n * .70 + O_ * (yy - .27), q, O_, (w / 2 + .1, .10, .08), HOLZ, DUNKEL, .02); s.balken(e(-1, -2.6, 1.6), e(1, -2.6, 1.6), .22, .18, O_, ton=np.array(ROT))
            for u in (-1, 1):
                if g_(i + u) <= g: s.feld([p + q * u * w / 2 + O_ * yy, p + q * u * w / 2 - n * 5.4 + O_ * yy, p + q * u * w / 2 - n * 2.7 + O_ * (yy + 1.45), p + q * u * w / 2 - n * 2.5 + O_ * (yy + 1.45)], PUTZ, 1.5, aussen=q * u, ton=putz)
        else:
            band(s, p, q, n, w, yy - .28, .42); dachrand(s, p, n, w, yy, g_(i - 1) != g, g_(i + 1) != g)
            if R.random() < .45: c = p + q * R.uniform(-1.4, 1.4) - n * R.uniform(1.5, 4); s.quader(c + O_ * (yy + .7), q, O_, (.36, .75, .36), PUTZ, putz * .9, .04); s.quader(c + O_ * (yy + 1.5), q, O_, (.45, .07, .45), STEIN, None, .02)
            if R.random() < .5: [s.rund(p + q * (u + R.uniform(-.1, .1)) - n * .7 + O_ * yy, p + q * u - n * .7 + O_ * (yy + .42), .20, .25, 8, 8, (1.0, .7, .55)) for u in (-1.6, -.9)]
    return s
def burg(B):
    s = B(990); y = 0.
    for b, t, h, nf, ton in ((11.6, 10.4, 6.2, 5, (1.0, .97, .93)), (9.4, 8.4, 4.6, 4, (.92, .55, .46)), (7.0, 6.2, 4.0, 3, (1.0, .96, .90)), (4.2, 3.8, 3.2, 1, (.92, .55, .46))):
        for n, w, d in ((v3(0, 0, 1), b, t), (v3(0, 0, -1), b, t), (v3(1, 0, 0), t, b), (v3(-1, 0, 0), t, b)):
            q = np.cross(O_, n); p = n * d / 2 + O_ * y; u = -2.0 if y == 0 else -.8; bo = .5 if y == 0 else .16; a = lambda g, yy, m: p + q * g * (w / 2 + m) + O_ * yy + n * m; s.feld([a(-1, u, bo), a(1, u, bo), a(1, h, 0), a(-1, h, 0)], PUTZ, .7, aussen=n, ton=ton, tonf=s.putzton(y + u, y + h)); band(s, p, q, n, w, h - .35, .6)
            for e in range(2 if h > 4.5 else 1):
                for i in range(nf):
                    if y == 0 and e == 0 and i == nf // 2 and n[2] > 0: s.tuer(p + n * .42 + O_ * .1, n, 1.7, 2.7, 0); continue
                    yy = h - 1.75 - e * 2.6; glas(s, p + q * ((i + .5) / nf - .5) * (w - .8) + O_ * yy + n * (bo * (h - yy) / (h - u) + .01), n, .85 if nf > 1 else 1.3, 1.25, 1. if (i + e) % 3 else .7)
        y += h; walmdach(s, (0, 0), b, t, y - .05, 1.3 if b > 5 else 2.4, 'x', 1.15, SCHIEFER, (.88, .52, .44), round(b / .9), .14)
        for gx in (-1, 1):
            for gz in (-1, 1): s.rund(v3(gx * (b / 2 + 1.0), y - .15, gz * (t / 2 + 1.0)), v3(gx * (b / 2 + 1.25), y + .55, gz * (t / 2 + 1.25)), .10, .03, 7, LEINEN, (1.25, .85, .28))
        y += .55
    s.rund(v3(0, y + 1.3, 0), v3(0, y + 2.0, 0), .42, .30, 12, LEINEN, (1.3, .9, .3)); s.rund(v3(0, y + 2.0, 0), v3(0, y + 2.5, 0), .16, .34, 12, LEINEN, (1.3, .9, .3)); s.rund(v3(0, y + 2.5, 0), v3(0, y + 4.1, 0), .30, .02, 12, LEINEN, (1.3, .9, .3)); return s
class Grob(Bau): grob = True; rw = 0.0
for k in sys.argv[3:]:
    for B, e in ((Grob, ''), (Bau, '_nah')): (burg(B) if k == 'burg' else stueck(B, int(k))).fertig(O + '/orte', f'himmel_{k}{e}', 26)
