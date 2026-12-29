"""Frostkrone: nordischer Blockbau aus Rundstämmen, steile Dächer mit Schneelast, Eiszapfen und Drachenköpfen"""
import math, types, numpy as np
from bauplaene import plan, PLAENE
from bauteile import *
F, T = (lambda t, **k: (t, 'f', k)), (lambda t, **k: (t, 't', k))
HONIG, TEER, SILBER, FUCHS = (1.02, .94, .84), (.80, .72, .66), (.86, .90, .94), (.90, .70, .58); FELS = (.86, .92, 1.0); FT = (.84, .92, 1.04)
OCHSE, TANNE, BLAUG, GELB = (.62, .20, .13), (.26, .40, .30), (.26, .36, .48), (.86, .60, .24)
def kappe(s, m, rx, rz, h=.10, w=0.0):
    """Schneehaube auf Fass, Pfosten, Stapel"""
    m = np.asarray(m, float); c, q = math.cos(w), math.sin(w); n = 6 if s.grob else 8; e = .55
    def f(u, v): a = u * math.tau; ca, sa = np.cos(a), np.sin(a); x = np.sign(ca) * np.abs(ca) ** e * rx * v; z = np.sign(sa) * np.abs(sa) ** e * rz * v; return np.stack([m[0] + x * c - z * q, m[1] + h * np.sqrt(np.clip(1 - v ** 4, 0, 1)) * (1 + .1 * np.sin(a * 2 + m[0])) - .02 * v, m[2] + x * q + z * c], -1)
    netz(s, f, n, 2 if s.grob else 3, PUTZ, None, SCHNEE, lambda u, v, P: P[:, [0, 2]] / 2.6, 0, O)
def schneeflaeche(s, f, nor, l, t, dick=.16, seg=.42, uv=None):
    """Schneebrett über der Fläche f(u, v) -> Punkt; l, t = Maße, runde Wülste an allen Rändern"""
    nor = np.asarray(nor, float); nu, nv = max(3, round(l / (seg * (2.2 if s.grob else 1)))), max(2, round(t / (seg * (1.8 if s.grob else 1)))); r = .16
    def g(u, v):
        U = np.clip(u, 0, 1); V = np.clip(v, 0, 1); d = np.minimum(np.minimum(U, 1 - U) * l, np.minimum(V, 1 - V) * t); k = np.sqrt(np.clip(1 - np.clip(1 - d / r, 0, 1) ** 2, 0, 1)); P = f(U, V); return P + nor * (k * dick * (1 + .35 * fleck(s, P, 1.1)) - .012 * (d <= 0))[:, None]
    netz(s, lambda u, v: g(rand_(u, nu, r / l), rand_(v, nv, r / t)), nu + 2, nv + 2, PUTZ, None, SCHNEE, uv or (lambda u, v, P: np.c_[P[:, 0] + P[:, 2] * .3, P[:, 2] + P[:, 1]] / 2.6), 0, nor)
def rand_(t, n, r):
    """verdichtet die Teilung am Rand, damit der Wulst rund wird"""
    r = min(r, .3); i = t * (n + 2); return np.where(i <= 1, i * r * .5, np.where(i >= n + 1, 1 - (n + 2 - i) * r * .5, r * .5 + (i - 1) / n * (1 - r)))
def schneedach(s, m, b, t, y, first, achse, ue, ug, dick=.12, ton=FT, last=.22, zapf=True, frei=None):
    """Schindeldach, darauf eine geschlossene Schneedecke mit welliger Traufe, Eiszapfen"""
    A, Q = (X, Z) if achse == 'x' else (Z, NX); c = v3(m[0], y, m[1]); st = first / (t / 2); L = b / 2 + ug; W = t / 2 + ue; nn = math.hypot(1, st); e = .16
    def lin(x, w, sg, d): z = first - st * (np.sqrt(w * w + e * e) - e * .35) + .16 * st * np.clip((w - t * .33) / (W - t * .33), 0, 1) ** 2 * (W - t * .33) - .04 * first * (1 - (x / L) ** 2) * np.clip(1 - w / W, 0, 1); return c + A * x[:, None] + Q * (sg * (w + d * st / nn * w / np.sqrt(w * w + e * e)))[:, None] + O * (z + d / nn + d * (1 - 1 / nn) * np.clip(1 - w / .4, 0, 1))[:, None]
    nu, nv = max(4, round(2 * L / (1.0 if s.grob else .42))), 4 if s.grob else 10
    for sg in (-1, 1):
        for d, bi, to, au, v0 in ((dick, SCHINDEL, ton, O + Q * sg, 0 if s.grob else .6), (.0, BRETT, (.5, .5, .5), -O, 0)): netz(s, lambda u, v: lin((u * 2 - 1) * L, (v0 + v * (1 - v0)) * W, sg, d + (.02 * np.sin(u * L * 5) if v0 else 0)), 1 if s.grob else round(2 * L / (.6 if v0 else 2.4)), 3, bi, None, to, lambda u, v, P: np.c_[u * 2 * L, (v0 + v * (1 - v0)) * W * nn] / 1.7, 0, au)      # Haut nur, wo der Schnee sie freigibt
        for e_ in (-1, 1): netz(s, lambda u, v: lin(np.full(len(u), e_ * (L - .01)), u * W, sg, v * (dick + .06)), 3 if s.grob else 8, 1, BRETT, None, (.7, .66, .62), lambda u, v, P: np.c_[u * W * nn, v * .2] / 1.6, 0, A * e_)      # Ortgang zu
        q = lin(np.array([-L, L]), np.array([W, W]), sg, np.array([dick / 2] * 2)); s.balken(q[0], q[1], .19, .07, einheit(O + Q * sg), BRETT, (.7, .66, .62)); k = 0 if s.grob else max(3, round(b / 1.2))
        for i in range(k + 1 if k else 0): x = -b / 2 + .1 + i * (b - .2) / k; q = lin(np.array([x, x]), np.array([W - .06, W * .55]), sg, np.array([-.06, -.06])); s.balken(q[0], q[1], .10, .12, A)
        p = s.r.random() * 9; rand = lambda x: W * np.clip(.86 + .07 * np.sin(x * 1.5 + p) + .045 * np.sin(x * 3.7 + p * 2), .7, 1.0)
        def g(u, v):
            x = (rand_(u, nu, .04) * 2 - 1) * (L - .03); v = 1 - (1 - v) ** 1.7; w = v * rand(x); k = np.sqrt(np.clip(1 - np.clip((v - .90) / .10, 0, 1) ** 2, 0, 1)) * np.sqrt(np.clip(1 - np.clip(1 - (L - .03 - np.abs(x)) / .14, 0, 1) ** 2, 0, 1)); d = dick + .035 + k * last * (.72 + .34 * v + .30 * fleck(s, np.c_[x, w * 0 + sg * 3, w], .9)) + (.02 * np.sin(x * 5 + w * 4) * k if not s.grob else 0); return lin(x, w, sg, d)
        netz(s, g, nu + 2, nv, PUTZ, None, SCHNEE, lambda u, v, P: np.c_[P @ A, v * W * nn] / 2.6, 0, O + Q * sg)
        if zapf and not s.grob:
            x = -L + .1
            while x < L - .1:
                if fleck(s, v3(x, sg * 2, 4), 1.6) > -.35: q = lin(np.array([x]), np.array([W + .035]), sg, np.array([dick * .1]))[0]; zapfen(s, q, s.r.uniform(.10, .30) * (1.7 if s.r.random() < .18 else 1), s.r.uniform(.016, .032))
                x += s.r.uniform(.10, .34)
    return lin
DRACHE = [(-.5, -.10), (.2, -.11), (.42, -.02), (.52, .14), (.55, .24), (.74, .20), (.80, .25), (.62, .31), (.84, .34), (.90, .42), (.84, .48), (.66, .50), (.62, .63), (.50, .52), (.42, .62), (.36, .46), (.25, .52), (.24, .34), (.11, .34), (.13, .18), (0, .10), (-.5, .10)]
DRACHE_G = [(-.5, -.10), (.2, -.11), (.50, .10), (.56, .24), (.80, .23), (.66, .31), (.90, .42), (.62, .58), (.36, .50), (.10, .28), (-.5, .10)]
def drache(s, m, ax, ay, g=1.0, ton=OCHSE, dick=.09):
    """geschnitzter Drachenkopf mit Mähne, Auge und Schneerand"""
    ax = einheit(ax); ay = einheit(ay); m = np.asarray(m, float); az = np.cross(ax, ay); profil(s, [(a * g, b * g) for a, b in (DRACHE_G if s.grob else DRACHE)], m, ax, ay, dick * g, BRETT, np.array(ton) * s.zufall(.06))
    if s.grob: return
    for k in (-1, 1): a = m + (ax * .64 + ay * .425) * g + az * k * dick * g * .5; s.rund(a, a + az * k * .02, .032 * g, .02 * g, 6, GLAS, (1.1, .8, .4)); [s.quader(m + (ax * (.08 + i * .13) + ay * (.08 + .07 * i + .02 * i * i)) * g + az * k * dick * g * .5, ax * .8 + ay * .6, ay, (.05 * g, .012 * g, .012), BRETT, np.array(GELB) * 1.1, .003) for i in range(3)]
def giebelschmuck(s, m, b, t, y, first, achse, ue, ug, ton=OCHSE, g=1.0, dick=.12, enden=(-1, 1)):
    """gekreuzte Drachenköpfe am First und ausgesägte Windbretter"""
    A, Q = (X, Z) if achse == 'x' else (Z, NX); c = v3(m[0], y, m[1]); st = first / (t / 2); L = b / 2 + ug + .05; W = t / 2 + ue; ton = np.array(ton)
    for e in enden:
        for sg in (-1, 1):
            auf = einheit(O * st - Q * sg); nor = einheit(Q * sg * st + O); p0 = c + A * e * (L + .025 * sg) + O * (first + dick * .4); drache(s, p0 + auf * .16 * g, einheit(O * .8 - Q * sg), einheit(Q * sg * .8 + O), g, ton)
            u = c + A * e * (L + .025) + Q * sg * W + O * (first - st * W + .16 * st * (W - t * .33)); d = p0 - A * e * .025 * sg - u; l = np.linalg.norm(d); d = d / l; no = np.cross(A * e, d); no = no if no[1] > 0 else -no
            if s.grob: s.balken(u - no * .06, u + d * l - no * .06, .24, .05, no, BRETT, ton, ohne='')
            else:
                k = max(4, round(l / (.42 if l < 5 else .6))); pt = [(0, .08), (0, -.10)]
                for i in range(k): a = i / k * l; h = l / k; pt += [(a + h * .12, -.17), (a + h * .32, -.225), (a + h * .5, -.24), (a + h * .68, -.225), (a + h * .88, -.17), (a + h, -.11)]
                profil(s, pt + [(l, .08)], u + A * e * .012 * sg, d, no, .045, BRETT, ton)
                for i in range(k): q = u + d * ((i + .5) / k * l) - no * .13 + A * e * .03; s.rund(q, q + A * e * .02, .045, .03, 7, BRETT, np.array(GELB))
                q = u - d * .02 - no * .02; drache(s, q, -einheit(d * 1 + O * -.35), einheit(np.cross(A * e, d)) * (1 if np.cross(A * e, d)[1] > 0 else -1), .42 * g, ton, .10)
def scheibe_(s, m, n, w, h, licht=1.6, **k):
    """Fenster in der Blockzarge: Glas und Sprossen"""
    m = np.asarray(m, float); n = np.asarray(n, float); q = quer(n); g = m + n * .035; s.feld([g - q * w / 2 - O * h / 2, g + q * w / 2 - O * h / 2, g + q * w / 2 + O * h / 2, g - q * w / 2 + O * h / 2], GLAS, 9, None, n, leucht=licht, uv=lambda u, v, P: np.c_[u * .5 if w < 1 else u, 1 - v * .8])
    if not s.grob: s.balken(g - O * h / 2, g + O * h / 2, .05, .05, n); s.balken(g - q * w / 2 + O * h * .1, g + q * w / 2 + O * h * .1, .05, .05, n)
def blockwand(s, a, b, n, y0, h, oeff=(), ton=HONIG, d=None, versatz=0, enden=(1, 1), raus=.30):
    """Wand aus liegenden Rundstämmen; Öffnungen wie bei fachwerk"""
    d = d or s.stark; a = v3(a[0], 0, a[1]); b = v3(b[0], 0, b[1]); n = np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); k = max(3, round(h / d)); d = h / k; r = d * .56; ton = np.asarray(ton, float); fr = []
    s.feld([a + n * .05 + O * y0, b + n * .05 + O * y0, b + n * .05 + O * (y0 + h), a + n * .05 + O * (y0 + h)], REET, 9, (.36, .34, .28), n)
    for t, art, kw in oeff:
        kw = dict(kw); w = kw.get('w', .98 if art == 't' else .62)
        if art == 'f': hh = kw.get('h', .66); y = kw.pop('y', .62) * h; kw.update(w=w, h=hh); fr.append((t * L - w / 2 - .08, t * L + w / 2 + .08, y - hh / 2 - .05, y + hh / 2 + .05, art, t, y, kw))
        else: hh = kw.get('h', min(2.02, h - .12)); kw.update(w=w, h=hh); ab = kw.pop('ab', 0); fr.append((t * L - w / 2 - .06, t * L + w / 2 + .06, ab - .1, ab + hh + .04, art, t, ab, kw))
    m = 2 if s.grob else 5 if s.stark < .3 else 4
    for i in range(k + (1 if versatz else 0)):
        y = (i + (.0 if versatz else .5)) * d; rr = r * s.r.uniform(.94, 1.05); st = [(0.0, L)]; col = ton * s.zufall(.13) * (1 - .22 * math.exp(-i * .9))
        for x0, x1, u0, u1, *_ in fr:
            if u0 < y < u1: st = [z for p0, p1 in st for z in ((p0, min(p1, x0)), (max(p0, x1), p1)) if z[1] - z[0] > .04]
        yy = min(max(y, r * .4), h - r * .2) + y0; ph = s.r.random() * 5
        for x0, x1 in st:
            f = lambda u, v: (a + q * x0) + q[None] * (u * (x1 - x0))[:, None] + n * (np.cos((v * 2 - 1) * 1.25) * rr + .012 * np.sin(u * (x1 - x0) * 2.1 + ph) * (not s.grob))[:, None] + O * (yy + np.sin((v * 2 - 1) * 1.25) * rr)[:, None]
            netz(s, f, 1 if s.grob else max(1, round((x1 - x0) / 1.7)), m, HOLZ, None, col, lambda u, v, P: np.c_[P @ q / 1.25 + ph, v * .55 + ph], 0, n, lambda u, v, P: (1 - .34 * np.abs(v * 2 - 1) ** 3)[:, None])
        for sg, p, an in ((-1, a, enden[0]), (1, b, enden[1])):
            if not an: continue
            l = raus * s.r.uniform(.82, 1.12); s.rund(p - q * sg * .12 + O * yy, p + q * sg * l + O * yy, rr, rr * .97, 4 if s.grob else 8, HOLZ, col, False); e = p + q * sg * l + O * yy; ec = [e + (n * math.cos(w) + O * math.sin(w)) * rr * .97 for w in np.arange(8) * math.pi / 4 + (0 if s.grob else math.pi / 8)][::2 if s.grob else 1]; P = np.array(ec); s.dazu(P, np.tile(q * sg, (len(P), 1)), np.c_[P @ n, P[:, 1]] / 1.6, s.richt(P, np.tile(q * sg, (len(P), 1)), np.array([[0, i, i + 1] for i in range(1, len(P) - 1)])), BRETT, (1.05, .92, .72))
    for x0, x1, u0, u1, art, t, y, kw in fr:
        p = a + q * L * t + O * (y0 + y); w = (x1 - x0) / 2; hm = (u1 - u0) / 2; mi = a + q * L * t + O * (y0 + (u0 + u1) / 2); hb = np.array(TEER) * .95
        for sg in (-1, 1): s.balken(mi + q * sg * (w + .05) + n * .10 - O * hm, mi + q * sg * (w + .05) + n * .10 + O * hm, .17, .28, n, HOLZ, hb, ohne='hinten')
        if art == 'f':
            kw.setdefault('licht', 1.6); kw.pop('laden', None); s.grob or s.balken(mi - O * (hm + .02) - q * (w + .18) + n * .13, mi - O * (hm + .02) + q * (w + .18) + n * .13, .15, .30, n, HOLZ, hb); s.balken(mi + O * (hm + .02) - q * (w + .18) + n * .13, mi + O * (hm + .02) + q * (w + .18) + n * .13, .17, .30, n, HOLZ, hb); scheibe_(s, p + n * .10, n, **{k: v for k, v in kw.items() if k != 'blumen'})
            if not s.grob: profil(s, [(-w - .22, 0), (w + .22, 0), (w + .26, .10), (w * .5, .13), (w * .25, .24), (0, .30), (-w * .25, .24), (-w * .5, .13), (-w - .26, .10)], mi + O * (hm + .09) + n * .24, q, O, .035, BRETT, s.zier)
            s.grob or kappe(s, mi - O * (hm - .05) + n * .24, w + .16, .10, .07, 0 if abs(q[0]) > .5 else math.pi / 2)
        else:
            s.tuer(p + n * .10, n, **kw); top = p + O * (kw['h'] + .13); s.balken(top - q * (w + .30) + n * .13, top + q * (w + .30) + n * .13, .22, .34, n, HOLZ, hb)
            if h > kw['h'] + .5 or s.grob is False: profil(s, [(-w - .34, 0), (w + .34, 0), (w + .40, .16), (w * .55, .15), (w * .3, .30), (0, .38), (-w * .3, .30), (-w * .55, .15), (-w - .40, .16)], top + O * .06 + n * .31, q, O, .04, BRETT, s.zier)
def brettgiebel(s, a, b, n, y, first, fenster=True, ton=TEER):
    """Giebelfeld aus stehenden Bohlen mit Deckleisten, kleines Fenster"""
    a = v3(a[0], y, a[1]); b = v3(b[0], y, b[1]); n = np.asarray(n, float); q = einheit(b - a); L = np.linalg.norm(b - a); c = (a + b) / 2; ton = np.asarray(ton, float); f = lambda x: first * (1 - abs(x) / (L / 2)); g = n * .07
    s.feld([a + g, b + g, c + O * first + g, c + O * first + g], BRETT, .9, ton * 1.05, n, uv=lambda u, v, P: np.c_[P @ q, P[:, 1]] / 1.6)
    w = .30 if L < 8 else .42; u0 = first * .20; hh = w * 2.1
    if not s.grob:
        x = -L / 2 + .3
        while x < L / 2 - .2:
            t = f(x) - .08; frei = fenster and abs(x) < w + .06
            for y0, y1 in (((0.05, u0 - .04), (u0 + hh + .04, t)) if frei else ((.05, t),)):
                if y1 - y0 > .08: s.balken(c + q * x + g + O * y0, c + q * x + g + O * y1, .055, .05, n, BRETT, ton * s.zufall(.1) * 1.1, fase=.008)
            x += .30
    s.balken(a - q * .1 + n * .08, b + q * .1 + n * .08, .26, .28, n, HOLZ, ton * 1.1)
    if fenster:
        m = c + O * (u0 + hh / 2) + g; scheibe_(s, m, n, w * 2, hh); [s.balken(m + q * sg * (w + .05) - O * hh / 2, m + q * sg * (w + .05) + O * hh / 2, .13, .20, n, HOLZ, ton) for sg in (-1, 1)]; s.balken(m - q * (w + .15) + O * (hh / 2 + .05), m + q * (w + .15) + O * (hh / 2 + .05), .13, .22, n, HOLZ, ton); kappe(s, m - O * (hh / 2 - .03) + n * .14, w + .08, .08, .06, 0 if abs(q[0]) > .5 else math.pi / 2)
    if first > 2.4: yy = u0 + hh + .22; l = L / 2 * (1 - yy / first); s.balken(c - q * l + O * yy + n * .09, c + q * l + O * yy + n * .09, .15, .16, n, HOLZ, ton * 1.1)
def blockhaus(s, x0, x1, z0, z1, h, first, achse='x', so=.45, vorn=(), hinten=(), links=(), rechts=(), dach='schnee', giebelf=(1, 1), riegel=(), ue=.45, ug=.42, bild=PUTZ, unten=-2.0, sock=True, y=0.0, laden=1, ohne='', schmuck=1.0, last=.24):
    """wie Bau.haus, nur aus Stämmen und mit Schneedach"""
    ec = {'v': ((x0, z1), (x1, z1), Z, vorn), 'h': ((x1, z0), (x0, z0), NZ, hinten), 'l': ((x0, z0), (x0, z1), NX, links), 'r': ((x1, z1), (x1, z0), X, rechts)}
    for k, (a, b, n, oe) in ec.items():
        if k in ohne: continue
        if sock: s.sockel(a, b, n, y + so, unten, .14)
        blockwand(s, a, b, n, y + so, h, oe, s.stamm, versatz=k in 'lr', enden=(1, 1))
    m = ((x0 + x1) / 2, (z0 + z1) / 2); yy = y + so + h; gi = (ec['l'], ec['r']) if achse == 'x' else (ec['v'], ec['h']); b_, t_ = (x1 - x0, z1 - z0) if achse == 'x' else (z1 - z0, x1 - x0); rf = max(ug, .42)
    if dach:
        for (a, b, n, _), f, k in zip(gi, giebelf, ('l', 'r') if achse == 'x' else ('v', 'h')):
            if k not in ohne: brettgiebel(s, a, b, n, yy - .02, first, bool(f), s.giebelton)
        schneedach(s, m, b_, t_, yy + .06, first, achse, ue, rf, last=last); en = [e for e, k in ((-1, 'l'), (1, 'r')) if k not in ohne] if achse == 'x' else [e for e, k in ((1, 'v'), (-1, 'h')) if k not in ohne]; schmuck and giebelschmuck(s, m, b_, t_, yy + .06, first, achse, ue, rf, s.zier, schmuck, enden=en)
    return yy
def nord(B, stamm=HONIG, zier=OCHSE, giebel=TEER, stein=FELS, stark=.27):
    """Bau-Objekt, das alles nordisch baut: gleiche Aufrufe wie im Eichental, andere Bauweise"""
    def neu(saat, *a, **k):
        s = B(saat + 400, (1, 1, 1), stamm, (.9, .9, .9), stein); s.stamm = np.ones(3); s.zier = np.asarray(zier, float); s.stark = stark; K = type(s); s.haus = types.MethodType(blockhaus, s)
        s.giebelton = np.asarray(giebel, float)
        def vordach(a, b, n, y, tief=1.4, ab=.45, pfosten=2, bild=SCHINDEL, unten=0.0):
            K.vordach(s, a, b, n, y, tief, ab, pfosten, bild, unten); n = np.asarray(n, float); a = v3(a[0], y, a[1]); b = v3(b[0], y, b[1]); q = einheit(b - a); f = lambda u, v: a - q * .16 + (b - a + q * .32)[None] * u[:, None] + n * (v * (tief + .16) + .02)[:, None] - O * (v * ab * (tief + .16) / tief)[:, None] + O * .12; no = einheit(O * tief + n * ab); schneeflaeche(s, f, no, np.linalg.norm(b - a) + .32, tief, .17); L = np.linalg.norm(b - a); x = .05
            while x < L: s.r.random() < .75 and zapfen(s, a + q * x + n * (tief + .16) - O * (ab + .02), s.r.uniform(.08, .28), s.r.uniform(.015, .028)); x += s.r.uniform(.08, .25)
        def schlot(x, z, y0, y1, w=.42): K.schlot(s, x, z, y0, y1, w); [kappe(s, (x + a * w * .72, y1 + .05, z + b * w * .72), w * (.30 if a else .95), w * (.95 if a else .30), .10) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        def fass(x, z, h=.95, r=.34, y=0.0): K.fass(s, x, z, h, r, y); kappe(s, (x, y + h - .01, z), r * .92, r * .92, .13)
        def kiste(x, z, g=.32, w=.3, y=0.0): K.kiste(s, x, z, g, w, y); kappe(s, (x, y + g * 2 - .01, z), g * .95, g * .95, .10, w)
        def holzstoss(a, q, n, l, h): (s.quader(np.asarray(a, float) + np.asarray(q, float) * l / 2 + np.asarray(n, float) * .24 + O * h / 2, q, O, (l / 2, h / 2, .22), BRETT, (1.0, .85, .66)) if s.grob else K.holzstoss(s, a, q, n, l, h)); m = np.asarray(a, float) + np.asarray(q, float) * l / 2 + np.asarray(n, float) * .28 + O * (h + .02); kappe(s, m, l / 2 if abs(q[0]) > .5 else .32, .32 if abs(q[0]) > .5 else l / 2, .16)
        def bank(a, q, n, l=1.5): K.bank(s, a, q, n, l); m = np.asarray(a, float) + np.asarray(n, float) * .30 + O * .47; kappe(s, m, l * .3 if abs(q[0]) > .5 else .15, .15 if abs(q[0]) > .5 else l * .3, .07) if not s.grob else None
        def markise(a, b, n, y, tief, ab, t1, t2): K.markise(s, a, b, n, y, tief, ab, t1, t2); a_, b_ = v3(a[0], y, a[1]), v3(b[0], y, b[1]); n_ = np.asarray(n, float); schneeflaeche(s, lambda u, v: a_ + (b_ - a_)[None] * (.03 + u * .94)[:, None] + n_ * (v * tief * .55 + .02)[:, None] - O * (v * ab * .55)[:, None] + O * .05, einheit(O * tief + n_ * ab), np.linalg.norm(b_ - a_) * .94, tief * .55, .10)
        for f in (vordach, schlot, fass, kiste, holzstoss, bank, markise): setattr(s, f.__name__, f)
        s.reetdach = lambda m, b, t, y, first, achse='x', ue=.5, ug=.42, **k: (schneedach(s, m, b, t, y + .1, first, achse, ue, ug), giebelschmuck(s, m, b, t, y + .1, first, achse, ue, ug, s.zier, .8)); s.schindeldach = lambda m, b, t, y, first, achse='x', ue=.5, ug=.4, *a, **k: s.reetdach(m, b, t, y, first, achse, ue, ug); s.giebel = lambda a, b, n, y, first, fenster=True, *x, **k: brettgiebel(s, a, b, n, y, first, bool(fenster), s.giebelton); return s
    return neu
def wehe(s, x, z, rx, rz, h=.35):
    """Schneewehe an der Wand"""
    netz(s, lambda u, v: np.stack([x + np.cos(u * math.tau) * v * rx, h * (1 - v ** 1.6) * (1 + .15 * np.sin(u * 13 + x)) - .06 * v - .02, z + np.sin(u * math.tau) * v * rz], -1), 7 if s.grob else 16, 2 if s.grob else 5, PUTZ, None, SCHNEE, lambda u, v, P: P[:, [0, 2]] / 2.6, 0, O)
def schildwand(s, m, n, r=.36, ton=OCHSE, ton2=GELB):
    """runder Holzschild mit Buckel"""
    m = np.asarray(m, float); n = np.asarray(n, float); s.rund(m, m + n * .04, r, r, 8 if s.grob else 18, BRETT, ton); s.rund(m + n * .03, m + n * .11, r * .28, r * .12, 6 if s.grob else 10, LEINEN, (.42, .42, .45))
    if not s.grob: q = quer(n); [s.quader(m + n * .045 + d * r * .5 * g, d, n, (r * .42, .012, .05), BRETT, ton2, .004) for d in (q, O) for g in (-1, 1)]; [s.rund(m + n * .03 + (q * math.cos(w) + O * math.sin(w)) * r * .92, m + n * .06 + (q * math.cos(w) + O * math.sin(w)) * r * .92, .025, .015, 5, LEINEN, (.4, .4, .43)) for w in np.linspace(0, 6.28, 9)[:-1]]
@plan
def fhaus_0(B):       # schmales Giebelhaus
    s = nord(B, HONIG, OCHSE)(1); s.haus(-2.2, 2.2, -3.55, 2.9, 2.15, 2.95, 'z', .58, vorn=(F(.17, w=.46, h=.6), T(.5, stufen=3), F(.83, w=.46, h=.6)), hinten=(F(.5),), links=(F(.3), F(.7)), rechts=(F(.3), F(.7)), schmuck=.85, ue=.42); s.schlot(1.0, -1.9, 2.9, 5.95, .36); s.fass(-1.8, 3.5, .8, .28); wehe(s, 2.5, -1.5, .5, 1.6); return s
@plan
def fhaus_1(B):       # schmal, mit kleinem Vordach und Holzstoß
    s = nord(B, FUCHS, TANNE)(2); s.haus(-2.2, 2.2, -3.55, 2.5, 2.15, 2.9, 'z', .58, vorn=(F(.17, w=.46, h=.6), T(.5, stufen=2), F(.83, w=.46, h=.6)), hinten=(F(.5),), links=(F(.5),), rechts=(F(.35), F(.72)), schmuck=.8, ue=.42); s.vordach((-1.0, 2.6), (1.0, 2.6), Z, 2.84, 1.0, .30); s.schlot(-1.0, -1.7, 2.9, 5.9, .36); s.holzstoss((-2.0, 0, -3.72), X, NZ, 1.8, .9); wehe(s, -2.5, .6, .45, 1.5); return s
@plan
def fhaus_2(B):       # Giebel vorn, hoch
    s = nord(B, HONIG, BLAUG, SILBER)(3); s.haus(-2.9, 2.9, -3.45, 3.2, 2.15, 3.2, 'z', .48, vorn=(F(.17), T(.5), F(.83)), hinten=(F(.5),), links=(F(.25), F(.7)), rechts=(F(.3), F(.75)), schmuck=.95); s.schlot(-1.4, -1.6, 2.8, 6.15); s.fass(-2.5, 3.85); s.kiste(2.4, 3.8); wehe(s, 3.2, 1.0, .45, 1.7, .4); return s
@plan
def fhaus_3(B):       # Giebel vorn, Anbau links
    s = nord(B, SILBER, OCHSE)(4); s.haus(-2.1, 3.45, -3.2, 3.0, 2.15, 2.95, 'z', .48, vorn=(F(.18), T(.5), F(.82)), hinten=(F(.5),), rechts=(F(.3), F(.72)), links=(), schmuck=.9); s.haus(-4.0, -1.0, -2.3, 1.2, 1.55, 1.75, 'x', .42, vorn=(F(.35, w=.5, h=.5),), hinten=(F(.65, w=.5, h=.5),), giebelf=(0, 0), ug=.42, ue=.32, ohne='r', schmuck=.6, last=.18); s.schlot(2.1, -1.7, 2.7, 6.0); s.fass(-2.9, 2.1); wehe(s, -3.7, -2.9, 1.2, .4); return s
@plan
def fhaus_4(B):       # Giebel vorn mit Laube
    s = nord(B, TEER, GELB, (.85, .74, .60))(5); s.haus(-2.95, 2.95, -3.35, 2.55, 2.15, 3.05, 'z', .48, vorn=(F(.17), T(.5, licht=False), F(.83)), hinten=(F(.5),), links=(F(.3), F(.72)), rechts=(F(.5),), schmuck=.95, ug=.45); s.vordach((-2.7, 2.65), (2.7, 2.65), Z, 2.76, 1.35, .34, 4); s.laterne((.95, 2.05, 2.78), Z); s.schlot(1.5, -1.6, 2.8, 6.0); s.bank((-1.8, 0, 2.8), X, Z, 1.2); s.holzstoss((1.1, 0, 2.8), X, Z, 1.5, .8); return s
@plan
def fhaus_5(B):       # Traufe vorn
    s = nord(B, HONIG, OCHSE)(6); s.haus(-3.15, 3.15, -2.55, 2.55, 2.1, 2.75, 'x', .45, vorn=(F(.18), T(.5), F(.82)), hinten=(F(.3), F(.72)), links=(F(.5),), rechts=(F(.5),), schmuck=.85, ug=.36); s.schlot(-1.9, -.8, 2.6, 5.85); s.fass(2.7, 3.2); s.bank((-1.9, 0, 2.78), X, Z, 1.2); wehe(s, 1.2, -2.9, 1.8, .4); return s
@plan
def fhaus_6(B):       # großer Giebel mit Kniestock und Quergiebel
    s = nord(B, FUCHS, BLAUG, TEER)(7); s.haus(-3.45, 3.45, -3.0, 4.6, 2.2, 2.95, 'z', .5, vorn=(F(.14), T(.5), F(.86)), hinten=(F(.3), F(.7)), links=(F(.2), F(.5), F(.8)), rechts=(F(.2), F(.5), F(.8)), ug=.45, schmuck=.95); s.vordach((-1.25, 4.7), (1.25, 4.7), Z, 2.80, 1.0, .3); s.schlot(1.8, -1.0, 2.8, 6.0); s.fass(-3.0, 5.2); s.kiste(2.8, 5.15); schildwand(s, (-1.55, 1.65, 4.83), Z, .30, OCHSE); schildwand(s, (1.55, 1.65, 4.83), Z, .30, BLAUG); wehe(s, 3.8, .5, .4, 2.0, .4); return s
@plan
def fhaus_7(B):       # breit, Traufe vorn, Giebel über der Tür
    s = nord(B, SILBER, TANNE)(8); s.haus(-3.7, 3.7, -3.2, 2.9, 2.15, 2.95, 'x', .48, vorn=(F(.12), F(.30), F(.70), F(.88)), hinten=(F(.25), F(.7)), links=(F(.5),), rechts=(F(.5),), ug=.38, schmuck=.9); s.haus(-1.3, 1.3, 1.9, 4.4, 2.15, 1.75, 'z', .48, vorn=(T(.5, stufen=2),), links=(), rechts=(), ohne='h', ue=.38, giebelf=(0, 0), schmuck=.7, last=.2); s.schlot(-2.3, -.9, 2.7, 6.1); s.fass(-3.1, 3.5); s.holzstoss((1.75, 0, 3.12), X, Z, 1.9, 1.0); wehe(s, -1.5, -3.55, 2.0, .4); return s
@plan
def fhalle(B):        # Methalle: Stützbalken an den Langseiten, abgetreppte Dächer wie eine Stabkirche
    s = nord(B, TEER, GELB, (.95, .78, .62))(30); s.stark = .43; a, b, c, d = -5.7, 5.7, -7.6, 5.9; zz = (c + d) / 2
    s.haus(a, b, c, d, 3.0, 4.9, 'z', .7, vorn=(F(.13, w=.7, h=.95), F(.28, w=.7, h=.95), T(.5, w=1.9, h=2.4, ab=-.05, stufen=2), F(.72, w=.7, h=.95), F(.87, w=.7, h=.95)), hinten=(F(.25), F(.75)), links=[F(t, w=.6, h=.9) for t in (.1, .3, .5, .7, .9)], rechts=[F(t, w=.6, h=.9) for t in (.1, .3, .5, .7, .9)], ue=1.0, ug=.75, giebelf=(1, 1), schmuck=1.45, last=.30)
    for sg in (-1, 1): [(s.balken((sg * 6.75, -.6, z), (sg * 5.8, 3.65, z), .28, .28, (sg, 0, 0), HOLZ, None), s.quader((sg * 6.72, .05, z), X, O, (.32, .30, .30), STEIN, s.zufall(.1), .05)) for z in np.linspace(c + 1.35, d - 1.35, 5)]
    y = 6.4; s.haus(-1.9, 1.9, zz - 3.6, zz + 3.6, 1.7, 2.35, 'z', 0, vorn=(F(.5, w=1.0, h=.7),), hinten=(F(.5, w=1.0, h=.7),), links=[F(t, w=.5, h=.6) for t in (.2, .5, .8)], rechts=[F(t, w=.5, h=.6) for t in (.2, .5, .8)], sock=False, y=y, ue=.55, ug=.55, giebelf=(0, 0), schmuck=1.1, last=.26)
    p = v3(0, 0, zz); [s.balken(p + v3(x * .5, 9.9, z * .5), p + v3(x * .42, 11.2, z * .42), .13, .13, Z) for x in (-1, 1) for z in (-1, 1)]; s.quader(p + O * 10.35, X, O, (.62, .05, .62), BRETT, None, .02); w0 = math.pi / 4
    rohr(s, (0, zz), 1.05, .06, 11.1, 12.9, SCHINDEL, 4, 3, FT, w0=w0, w1=math.tau + w0); rohr(s, (0, zz), .92, .10, 11.36, 12.92, PUTZ, 4, 2, SCHNEE, w0=w0, w1=math.tau + w0); s.feld([(-.74, 11.1, zz + .74), (.74, 11.1, zz + .74), (.74, 11.1, zz - .74), (-.74, 11.1, zz - .74)], BRETT, 9, (.4, .36, .32), -O); s.rund(p + O * 12.8, p + O * 13.35, .035, .01, 5, LEINEN, EISEN); s.rund(p + O * 10.75, p + O * 11.05, .24, .12, 10, LEINEN, (.62, .42, .16))
    s.vordach((-1.9, d + .12), (1.9, d + .12), Z, 3.62, 1.75, .42); [drache(s, (x * 1.85, 3.22, d + 1.75), Z, O, .85, s.zier) for x in (-1, 1)]; [schildwand(s, (x, 2.75, d + .22), Z, .40, t) for x, t in ((-3.55, OCHSE), (3.55, OCHSE), (-5.2, BLAUG), (5.2, BLAUG))]; s.laterne((-1.35, 2.5, d + .18), Z); s.laterne((1.35, 2.5, d + .18), Z)
    [feuerschale(s, (x * 3.0, 0, d + 1.9), .42, .85, STEIN) for x in (-1, 1)]; s.schlot(-2.9, -3.8, 5.6, 9.4, .5); s.bank((-5.0, 0, d + .4), X, Z); s.fass(5.0, d + .75); wehe(s, -6.6, -6.4, .6, 1.0, .4); wehe(s, 6.6, 2.0, .5, 1.1, .4); return s
def hoeher(B, k):
    """steilere Dächer beim Übernehmen eines Grundrisses"""
    def neu(*a, **kw): s = B(*a, **kw); h = s.haus; s.haus = lambda x0, x1, z0, z1, hh, first, *r, **q: h(x0, x1, z0, z1, hh, first * k, *r, **q); return s
    return neu
@plan
def ftaverne(B):      # Grundriss der Taverne, zwei Blockgeschosse
    s = PLAENE['taverne'](hoeher(nord(B, HONIG, TANNE, stark=.42), 1.0)); [schildwand(s, (x, 2.95, 2.13), Z, .34, t) for x, t in ((-3.05, OCHSE), (3.05, BLAUG))]; wehe(s, -5.0, 2.3, 1.0, .5); wehe(s, 6.5, -2.0, .4, 1.8); return s
@plan
def fschmiede(B):     # Blockhaus und offene Esse unter Schneedach
    s = PLAENE['schmiede'](nord(B, TEER, OCHSE, (.95, .76, .58))); wehe(s, 6.6, -1.5, .4, 2.0); wehe(s, -5.0, -6.3, 1.2, .4); return s
@plan
def fmarkt(B):        # Kaufmannshof mit überdachten Ständen
    s = PLAENE['markt'](nord(B, FUCHS, BLAUG)); wehe(s, -3.0, -7.0, 2.0, .45); wehe(s, -6.8, -4.0, .4, 1.4); return s
