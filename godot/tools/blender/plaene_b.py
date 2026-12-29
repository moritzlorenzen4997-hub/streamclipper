"""Baupläne Blumenmeer: heiter und südlich. Kalkputz in warmen Farben, Rundbauten, Mönch-und-Nonne-Ziegel, bunte Bogenläden, Rosen und Wein"""
from teile_bi import *
F, T = (lambda t, **k: (t, 'f', k)), (lambda t, **k: (t, 't', k)); PLAENE = {}
def plan(f): PLAENE[f.__name__] = f; return f
WEISS, ZITRON, KORALL, ROSA, APRIKOSE, FLIEDER = (1.12, 1.15, 1.18), (1.14, 1.02, .70), (1.16, .82, .66), (1.18, .92, .88), (1.18, .96, .72), (1.02, .95, 1.10); SAND = (1.18, 1.12, 1.0)
TUERKIS, BLAU, GRUEN, ROT, LILA, SONNE = (.55, 1.15, 1.25), (.45, .78, 1.55), (.62, 1.18, .72), (1.45, .52, .48), (.98, .75, 1.40), (1.5, 1.2, .55)
def loch(s, m, n, art, kw, h, farbe):
    kw = dict(kw)
    if art == 'f': y = kw.pop('y', .52); bogenfenster(s, np.asarray(m, float) + O * h * y, n, **{'laden': farbe, **kw})
    elif art == 'o': rosette(s, np.asarray(m, float) + O * h * kw.pop('y', .5), n, **kw)
    else: bogentuer(s, np.asarray(m, float), n, hoch=m[1], **{'farbe': farbe, 'h': min(2.2, h - .26), **kw})
def rosette(s, m, n, r=.36):
    """rundes Fenster"""
    m = np.asarray(m, float) - O * r; bogenfeld(s, m + np.asarray(n) * .02, n, 2 * r, 2 * r, GLAS, r * 1.0, leucht=1.0, uv=lambda u, v, P: np.c_[u * .5, 1 - v * .6]); q = quer(n); n = np.asarray(n, float); k = 8 if s.grob else 20; w = np.linspace(0, math.tau, k + 1); D = np.outer(np.cos(w), q) + np.outer(np.sin(w), O); c = m + O * r; Fl = np.concatenate([[[2 * i, 2 * i + 1, 2 * i + 3], [2 * i, 2 * i + 3, 2 * i + 2]] for i in range(k)])
    for a, b, N in ((c + D * r + n * .1, c + D * (r + .13) + n * .1, np.tile(n, (k + 1, 1))), (c + D * r, c + D * r + n * .1, -D), (c + D * (r + .13), c + D * (r + .13) + n * .1, D)): Q = np.stack([a, b], 1).reshape(-1, 3); s.dazu(Q, np.repeat(N, 2, 0), Q @ np.stack([q, O], 1) / 2.6, s.richt(Q, np.repeat(N, 2, 0), Fl), PUTZ, rein(s, SAND))
    for a in (0, math.pi / 2): d = q * math.cos(a) + O * math.sin(a); s.balken(c - d * r + n * .05, c + d * r + n * .05, .05, .05, n, ton=(.8, .75, .7))
def koerper(s, P, so, h, unten=-2.0, y=0.0, band=True, bild=PUTZ, sims=True):
    """Bruchsteinsockel, Putzwand und helles Traufgesims über einem Grundriss"""
    if y == 0: zug(s, P, unten, so, STEIN, (1.12, 1.06, .95), aus=.07, rau=.02); zug(s, P, so, so + .05, STEIN, (1.12, 1.06, .95), boe=.075, tonf=lambda u, v, P: np.ones((len(u), 1)))
    zug(s, P, y + so, y + so + h, bild)
    if sims: zug(s, P, y + so + h - .20, y + so + h + .02, PUTZ, rein(s, SAND), aus=.055, tonf=lambda u, v, P: np.ones((len(u), 1)), nv=1)
def haus(s, x0, x1, z0, z1, h, so=.40, r=.28, farbe=TUERKIS, vorn=(), hinten=(), links=(), rechts=(), y=0.0, unten=-2.0, sims=True):
    koerper(s, rechteck(s, x0, x1, z0, z1, r), so, h, unten, y, sims=sims)
    for (a, b, n), oe in zip((((x0, z1), (x1, z1), Z), ((x1, z0), (x0, z0), NZ), ((x0, z0), (x0, z1), NX), ((x1, z1), (x1, z0), X)), (vorn, hinten, links, rechts)):
        for t, art, kw in oe: loch(s, (a[0] + (b[0] - a[0]) * t, y + so, a[1] + (b[1] - a[1]) * t), n, art, kw, h, farbe)
    return y + so + h
def rund(s, x, z, R, h, dh, so=.40, farbe=TUERKIS, oeff=(), ue=.48, bauch=0.0, y=0.0, ton=EINS, unten=-2.0, kappe=True):
    """Rundbau mit Kegeldach; Öffnungen nach Winkel in Grad, 0 = vorn"""
    koerper(s, kreis(s, x, z, R), so, h, unten, y)
    for w, art, kw in oeff: w = math.radians(w); n = (math.sin(w), 0, math.cos(w)); loch(s, (x + n[0] * (R - .01), y + so, z + n[2] * (R - .01)), n, art, kw, h, farbe)
    Re = R + ue; ye = y + so + h - (dh / Re) * ue * (1 + bauch * 1.2) + .06; kegeldach(s, (x, z), Re, ye, dh, 0, bauch, ton, kappe=kappe); return ye + dh
def bogenranke(s, m, n, w, h, art=2, br=.4, dichte=1.0, lang=(0, 0)):
    """Rosen beiderseits und über einer Tür"""
    m, n = np.asarray(m, float), np.asarray(n, float); q = quer(n); r = w / 2; P = [m + q * r * math.cos(a) * 1.0 + O * (h - r + r * math.sin(a)) for a in np.linspace(0, math.pi, 6)]; ranke(s, [m + q * r - O * m[1] + n * .1] + P + [m - q * r + n * .1 - O * m[1]], n, br, art, dichte)
@plan
def bhaus_0(B):       # Rundhaus mit Giebelvorbau, zitronengelb
    s = B(200, ZITRON); rund(s, 0, -.55, 3.4, 2.25, 2.5, farbe=TUERKIS, oeff=((68, 'f', dict(blumen=2)), (-68, 'f', dict(blumen=2)), (130, 'f', {}), (-130, 'f', {}))); haus(s, -1.15, 1.15, 2.0, 3.7, 2.35, farbe=TUERKIS, vorn=(T(.5, h=2.15),), sims=False); giebelwand(s, (-1.15, 3.7), (1.15, 3.7), Z, 2.74, .85); satteldach(s, (0, 2.3), 2.7, 2.3, 2.75, .85, 'z', .32, .28); ranke(s, [(1.05, 0, 3.72), (1.02, 1.6, 3.72), (.85, 2.75, 3.74), (.1, 3.1, 3.74), (-.5, 2.95, 3.74)], Z, .42)
    schlot_b(s, -1.6, -2.0, 3.0, 5.3, .28, ZITRON); topf(s, 1.75, 3.35); topf(s, -1.65, 3.45, art=3); s.bank((-2.6, 0, 2.05), (.82, 0, .57), (-.57, 0, .82), 1.2); krug(s, 2.35, 2.95); return s
@plan
def bhaus_1(B):       # breites, niedriges Rundhaus mit Kuppeldach, weiß und blau
    s = B(201, WEISS); rund(s, 0, -.5, 3.55, 2.2, 1.35, farbe=BLAU, bauch=.28, oeff=((0, 't', {}), (52, 'f', dict(blumen=4, h=1.05)), (-52, 'f', dict(blumen=4, h=1.05)), (115, 'f', dict(h=1.05)), (-115, 'f', dict(h=1.05)), (180, 'f', dict(h=1.05)))); laube(s, -1.35, 1.35, 3.3, 4.75, 2.72, 2, 2, wand='h', dichte=1.1); ranke(s, [(1.4, 0, 4.75), (1.38, 2.7, 4.75)], Z, .3); topf(s, 2.0, 3.3, art=3); topf(s, -2.1, 3.3); krug(s, -2.7, 2.7); s.bank((2.75, 0, 2.15), (.72, 0, -.69), (.69, 0, .72), 1.2); return s
@plan
def bhaus_2(B):       # niedriges Walmdachhaus mit Weinlaube
    s = B(202, APRIKOSE); y = haus(s, -3.65, 3.65, -3.7, 2.9, 2.32, farbe=GRUEN, vorn=(F(.17, h=1.1), T(.5), F(.83, h=1.1)), hinten=(F(.3, h=1.1), F(.7, h=1.1)), links=(F(.5, h=1.1),), rechts=(F(.5, h=1.1),), so=.36); walmdach(s, (0, -.4), 7.3, 6.6, y, 1.32, ue=.42, sp=8); laube(s, -3.3, 3.3, 3.05, 4.9, 2.42, 5, 4, wand='h'); schlot_b(s, 2.0, -1.4, 2.6, 4.12, .27, APRIKOSE); s.tisch(-2.2, 4.0, 0, 1.4); krug(s, 1.55, 3.3); krug(s, 1.95, 3.55, .55, .2); topf(s, 3.6, 5.3); return s
@plan
def bhaus_3(B):       # Rundhaus mit rechteckigem Flügel, rosa
    s = B(203, ROSA); rund(s, -.65, -.45, 3.05, 2.35, 2.45, farbe=TUERKIS, oeff=((-62, 'f', dict(blumen=2)), (-120, 'f', {}), (178, 'f', {}))); y = haus(s, 1.3, 3.95, -3.3, 1.7, 2.0, farbe=TUERKIS, vorn=(F(.52, w=.66, h=1.0, blumen=4),), hinten=(F(.5, h=1.0, w=.66),), rechts=(F(.3, h=1.0), F(.72, h=1.0))); walmdach(s, (2.6, -.8), 5.0, 2.65, y, .95, 'z', .36); haus(s, -1.2, 1.2, 1.4, 3.2, 2.35, farbe=TUERKIS, vorn=(T(.5, h=2.15),), sims=False); giebelwand(s, (-1.2, 3.2), (1.2, 3.2), Z, 2.74, .8); satteldach(s, (0, 1.8), 2.8, 2.4, 2.75, .8, 'z', .30, .26)
    ranke(s, [(-1.05, 0, 3.22), (-1.08, 2.3, 3.22), (-.6, 3.0, 3.24), (.4, 3.1, 3.24)], Z, .4, 3); schlot_b(s, -1.9, -1.7, 3.2, 5.4, .28, ROSA); mauerchen(s, (1.6, 3.9), (3.9, 3.9), .75, ton=EINS); mauerchen(s, (3.85, 1.6), (3.85, 4.0), .75); busch(s, 2.8, 3.2, .8, .9); topf(s, 1.75, 2.35); topf(s, -1.8, 3.1, art=3); s.bank((-3.0, 0, 2.05), (.75, 0, .66), (-.66, 0, .75), 1.2); return s
@plan
def bhaus_4(B):       # Walmdach mit Bogenlaube vorn
    s = B(204, WEISS); y = haus(s, -3.7, 3.7, -3.9, 2.3, 2.75, farbe=LILA, vorn=(F(.16, y=.45), T(.5), F(.84, y=.45)), hinten=(F(.25), F(.75)), links=(F(.5, blumen=3),), rechts=(F(.5, blumen=3),)); walmdach(s, (0, -.8), 7.4, 6.2, y, 1.95, sp=8); arkade(s, (-3.7, 4.15), (3.7, 4.15), Z, .3, 2.62, 3, .42, .36, WEISS)
    for x in (-3.7, 3.7): sg = 1 if x > 0 else -1; s.feld([(x, 2.28, 2.3), (x, 2.28, 4.0), (x, 2.62, 4.0), (x, 2.62, 2.3)], PUTZ, .6, WEISS, (sg, 0, 0)); s.feld([(x - sg * .3, 2.28, 2.3), (x - sg * .3, 2.28, 4.0), (x - sg * .3, 2.62, 4.0), (x - sg * .3, 2.62, 2.3)], PUTZ, .6, WEISS, (-sg, 0, 0)); s.feld([(x, 2.28, 2.3), (x - sg * .3, 2.28, 2.3), (x - sg * .3, 2.28, 4.0), (x, 2.28, 4.0)], PUTZ, .6, WEISS, -O)
    pultdach(s, (-3.95, 2.3), (3.95, 2.3), Z, 3.06, 2.35, .52); s.quader((0, .02, 3.3), X, O, (3.95, .30, 1.15), STEIN, (1.15, 1.1, 1.0), .03); treppe(s, (0, .32, 4.45), Z, 2.0, .32, 2); ranke(s, [(-3.62, .3, 4.34), (-3.6, 1.9, 4.34), (-2.6, 2.16, 4.34), (-1.0, 2.2, 4.34)], Z, .38, 3); topf(s, -1.35, 4.75, art=2); topf(s, 1.35, 4.75, art=2); schlot_b(s, -1.7, -1.9, 3.6, 5.7, .28, WEISS); return s
@plan
def bhaus_5(B):       # Walmdachhaus mit rundem Eckturm
    s = B(205, KORALL); y = haus(s, -3.9, 2.9, -3.8, 2.7, 2.2, farbe=SONNE, vorn=(F(.20, blumen=3, h=1.1), T(.574)), hinten=(F(.3), F(.7)), links=(F(.3), F(.7)), rechts=(F(.35),)); walmdach(s, (-.5, -.55), 6.8, 6.5, y, 1.75, sp=7); s.ton[PUTZ] = SAND; rund(s, 2.75, 2.35, 1.42, 3.15, 1.75, farbe=ROT, oeff=((0, 'f', dict(y=.78, w=.55, h=.8)), (90, 'f', dict(y=.78, w=.55, h=.8)), (8, 'f', dict(y=.30, w=.6, h=1.0))), ue=.36); s.ton[PUTZ] = KORALL
    ranke(s, [(-1.15, 0, 2.72), (-1.1, 2.1, 2.72), (-2.2, 2.28, 2.74), (-3.5, 2.22, 2.74)], Z, .36); schlot_b(s, -2.2, -1.8, 2.9, 4.95, .27, KORALL); topf(s, -1.4, 3.3, art=3); topf(s, -3.4, 3.2); s.bank((-2.5, 0, 2.9), X, Z, 1.2); krug(s, 1.25, 4.0, .7); return s
@plan
def bhaus_6(B):       # Giebel vorn mit Rosette und Seitenlaube
    s = B(206, ZITRON); y = haus(s, -2.6, 3.4, -3.8, 3.4, 2.45, farbe=BLAU, vorn=(F(.17, blumen=2), T(.433), F(.80, blumen=2)), hinten=(F(.5),), rechts=(F(.25), F(.7)), links=(F(.2),)); giebelwand(s, (-2.6, 3.4), (3.4, 3.4), Z, y - .02, 2.15); giebelwand(s, (3.4, -3.8), (-2.6, -3.8), NZ, y - .02, 2.15); satteldach(s, (.4, -.2), 7.2, 6.0, y, 2.15, 'z', .42, .34, sp=8); rosette(s, (.4, y + .72, 3.4), Z, .34); laube(s, -4.0, -2.75, -1.6, 3.1, 2.3, 2, 2, wand='r'); s.balken((-4.0, -.8, .75), (-4.0, 2.25, .75), .14, .14)
    ranke(s, [(3.3, 0, 3.42), (3.3, 2.3, 3.42), (2.6, 3.3, 3.44), (1.4, 3.75, 3.44)], Z, .38, 3); schlot_b(s, 2.0, -1.7, 3.0, 5.6, .28, ZITRON); s.tisch(-3.4, .4, 1.57, 1.4, bank=False); topf(s, 1.35, 4.0); topf(s, -1.2, 4.0, art=3); krug(s, 3.0, 4.0); return s
@plan
def bhaus_7(B):       # langes Haus mit Vorgarten hinter weißen Mauern
    s = B(207, FLIEDER); y = haus(s, -3.9, 3.9, -3.9, 1.6, 2.15, farbe=GRUEN, vorn=[T(.5)] + [F(k, blumen=3, h=1.1, w=.6) for k in (.105, .295, .705, .895)], hinten=(F(.3, h=1.1), F(.7, h=1.1)), links=(F(.5, h=1.1),), rechts=(F(.5, h=1.1),)); walmdach(s, (0, -1.15), 7.8, 5.5, y, 1.28, ue=.40, sp=9); W = WEISS; mauerchen(s, (-3.9, 1.5), (-3.9, 4.7), .85, ton=rein(s, W)); mauerchen(s, (-3.9, 4.7), (-1.4, 4.7), .85, ton=rein(s, W)); mauerchen(s, (1.4, 4.7), (3.9, 4.7), .85, ton=rein(s, W)); mauerchen(s, (3.9, 4.7), (3.9, 1.5), .85, ton=rein(s, W))
    for x in (-1.35, 1.35): s.quader((x, .2, 4.7), O, X, (1.05, .24, .24), PUTZ, W, .03); s.quader((x, 1.28, 4.7), X, O, (.30, .05, .30), STEIN, (1.25, 1.2, 1.1), .02); topf(s, x, 4.7, .22, .36, 2, 1.33)
    busch(s, -2.7, 3.4, .75, .9); busch(s, 2.8, 3.5, .75, .85, 3); busch(s, -3.2, 2.3, .4, .7, 3); ranke(s, [(3.75, 0, 1.62), (3.7, 2.2, 1.62)], Z, .35); schlot_b(s, -2.2, -1.8, 2.6, 4.2, .27, FLIEDER); return s
@plan
def bhaus_8(B):       # hohes Mittelhaus, niedrige Seitenschiffe
    s = B(208, APRIKOSE); y = haus(s, -2.0, 2.0, -3.7, 3.6, 2.95, farbe=TUERKIS, vorn=(T(.5, h=2.2),), hinten=(F(.5, y=.4),)); giebelwand(s, (-2.0, 3.6), (2.0, 3.6), Z, y - .02, 1.45); giebelwand(s, (2.0, -3.7), (-2.0, -3.7), NZ, y - .02, 1.45); satteldach(s, (0, -.05), 7.3, 4.0, y, 1.45, 'z', .40, .34); bogenfenster(s, (0, y + .28, 3.6), Z, .6, .9, BLAU and TUERKIS, blumen=2)
    for sg in (-1, 1): a, b = sorted((sg * 1.8, sg * 3.75)); haus(s, a, b, -3.1, 2.5, 1.75, farbe=TUERKIS, vorn=(F(.56 if sg > 0 else .44, w=.62, h=1.0, blumen=2),), hinten=(F(.5, w=.6, h=.9),), **{'rechts' if sg > 0 else 'links': (F(.28, w=.66, h=1.0), F(.72, w=.66, h=1.0))}); P = ((2.0, 2.75), (2.0, -3.35)) if sg > 0 else ((-2.0, -3.35), (-2.0, 2.75)); s.sockel; pultdach(s, *P, (sg, 0, 0), 2.98, 2.15, .95); s.feld([(sg * 1.98, 2.1, 2.5), (sg * 3.72, 2.1, 2.5), (sg * 3.72, 2.18, 2.5), (sg * 1.98, 2.92, 2.5)], PUTZ, .6, None, Z); s.feld([(sg * 1.98, 2.1, -3.1), (sg * 3.72, 2.1, -3.1), (sg * 3.72, 2.18, -3.1), (sg * 1.98, 2.92, -3.1)], PUTZ, .6, None, NZ)
    bogenranke(s, (0, .4, 3.62), Z, 1.75, 2.6, 2, .30); schlot_b(s, 1.0, -2.0, 3.6, 5.6, .26, APRIKOSE); topf(s, -1.4, 4.2, art=3); topf(s, 1.4, 4.2, art=3); s.bank((-2.9, 0, 2.7), X, Z, 1.1); krug(s, 3.0, 3.1); krug(s, 3.4, 3.3, .55, .2); return s
@plan
def bhaus_9(B):       # Rundhaus mit steilem Hut und Backofen
    s = B(209, KORALL); rund(s, 0, -.65, 3.2, 2.3, 2.75, farbe=BLAU, bauch=-.10, oeff=((0, 't', {}), (55, 'f', dict(blumen=3)), (-55, 'f', dict(blumen=3)), (125, 'f', {}), (-125, 'f', {}))); [ranke(s, [(x, 0, 2.6 - .1 * abs(x)), (x, 2.05, 2.6 - .1 * abs(x))], Z, .36, 3) for x in (-.98, .98)]; s.ton[PUTZ] = WEISS; zug(s, kreis(s, 3.0, 1.5, .95), -.8, .75, STEIN, (1.12, 1.06, .95)); kegeldach(s, (3.0, 1.5), 1.02, .72, .95, 0, .95, WEISS, .02, bild=PUTZ, unter=False, kappe=False); n = einheit((.35, 0, .94)); bogenfeld(s, v3(3.0, .82, 1.5) + n * 1.0, n, .5, .42, LEINEN, ton=(.05, .04, .04), aussen=n); rahmen(s, v3(3.0, .80, 1.5) + n * .92, n, .5, .44, .11, .09, STEIN, (1.1, 1.0, .9)); s.ton[PUTZ] = KORALL
    s.quader((2.75, 1.68, 1.15), O, X, (.35, .12, .12), PUTZ, WEISS, .02); s.holzstoss((1.55, 0, 2.75), (.82, 0, -.57), (.57, 0, .82), .9, .6); topf(s, -1.5, 2.95); topf(s, 1.45, 3.9, art=3); krug(s, -2.2, 2.7); schlot_b(s, -1.5, -2.0, 3.2, 5.4, .27, KORALL); s.bank((-2.75, 0, 1.75), (.66, 0, .75), (-.75, 0, .66), 1.1); return s
# ── große Bauten ──
BANNER = ((1.15, .38, .48), (1.3, 1.22, 1.05)); GOLD = (1.45, 1.02, .34)
def goldrose(s, p, r):
    """vergoldete Rose als Turmzier"""
    p = np.asarray(p, float); s.rund(p - O * r, p + O * r * .8, .05, .04, 8, LEINEN, GOLD)
    for i in range(3 if s.grob else 13): w = i * 2.4; d = v3(math.cos(w), 0, math.sin(w)); h = i / 12; s.quader(p + O * r * (.9 + .5 * h) + d * r * (.5 - .32 * h), einheit(O + d * (.9 - .8 * h)), d, (r * .5, r * .10, r * (.42 - .15 * h)), LEINEN, GOLD, .02)
@plan
def bhof(B):          # Hof: Wohnhaus, offener Heuschuppen, Taubenturm
    s = B(210, APRIKOSE); y = haus(s, -2.3, 4.0, -3.9, 2.5, 2.4, farbe=GRUEN, vorn=(F(.12, w=.6), T(.366), F(.70, blumen=2)), hinten=(F(.3), F(.7)), rechts=(F(.3), F(.7, blumen=2))); satteldach(s, (.85, -.7), 6.3, 6.4, y, 2.05, 'x', .42, .32, sp=8); [giebelwand(s, a, b, n, y - .02, 2.05) for a, b, n in (((4.0, 2.5), (4.0, -3.9), X), ((-2.3, -3.9), (-2.3, 2.5), NX))]; schlot_b(s, 2.4, -1.6, 3.2, 5.7, .28, APRIKOSE)
    s.ton[PUTZ] = WEISS; rund(s, -3.9, -2.4, 1.45, 4.5, 1.25, farbe=GRUEN, ue=.32, oeff=((-90, 'f', dict(y=.35, w=.5, h=.8, laden=0)), (180, 'f', dict(y=.35, w=.5, h=.8, laden=0))))
    for w in (0, 50, -50, -100, 180): n = v3(math.sin(math.radians(w)), 0, math.cos(math.radians(w))); [(bogenfeld(s, v3(-3.9, 4.15, -2.4) + n * 1.46 + quer(n) * k, n, .19, .30, LEINEN, ton=(.05, .04, .04)), rahmen(s, v3(-3.9, 4.15, -2.4) + n * 1.44 + quer(n) * k, n, .19, .30, .06, .05, PUTZ, SAND)) for k in (-.2, .2)]
    zug(s, kreis(s, -3.9, -2.4, 1.45), 3.98, 4.08, PUTZ, rein(s, SAND), aus=.13, nv=1); ring(s, -3.9, -2.4, 1.4, 1.58, 4.08, PUTZ, rein(s, SAND)); ring(s, -3.9, -2.4, 1.4, 1.58, 3.98, PUTZ, rein(s, SAND), True); s.ton[PUTZ] = APRIKOSE
    arkade(s, (-6.0, 1.9), (-2.45, 1.9), Z, 0, 2.35, 2, .36, .34, EINS); pultdach(s, (-6.2, -1.7), (-2.35, -1.7), Z, 3.55, 3.95, 1.05, sp=5); s.balken((-6.05, 2.36, -1.6), (-6.05, 2.36, 2.0), .18, .18); s.balken((-6.05, -.6, -1.3), (-6.05, 3.1, -1.3), .2, .2, Z); s.balken((-6.05, 3.25, -1.5), (-6.05, 2.45, 1.9), .16, .16)
    s.ballen(-3.4, .3, 0, .1); s.ballen(-4.6, .1, 0, -.15); s.ballen(-3.9, .2, .64, .2); s.ballen(-5.3, .6, 0, 1.4); s.sack(-2.75, 1.0); topf(s, -1.15, 3.2); topf(s, 1.2, 3.15, art=3); s.bank((2.3, 0, 2.65), X, Z, 1.3); trog(s, 3.2, 3.9, X, .8); krug(s, -1.7, 3.0); ranke(s, [(3.9, 0, 2.52), (3.88, 2.1, 2.52), (2.9, 2.3, 2.52)], Z, .36); return s
@plan
def blager(B):        # Kontor mit großem Bogentor, Ladebaum und Laubengang
    s = B(211, SAND); y = haus(s, -3.1, 3.7, -5.2, 3.9, 4.35, so=.45, farbe=ROT, vorn=(('t'),)[:0], hinten=(F(.3, y=.3), F(.7, y=.3), F(.5, y=.74)), rechts=[F(k, y=.30) for k in (.2, .5, .8)] + [F(k, y=.76, h=.95) for k in (.2, .5, .8)], links=[F(k, y=.80, h=.85, w=.6) for k in (.2, .5, .8)]); [giebelwand(s, a, b, n, y - .02, 2.25) for a, b, n in (((-3.1, 3.9), (3.7, 3.9), Z), ((3.7, -5.2), (-3.1, -5.2), NZ))]; satteldach(s, (.3, -.65), 9.1, 6.8, y, 2.25, 'z', .5, .5, sp=11)
    bogentuer(s, (.3, .1, 3.98), Z, 2.35, 2.75, ROT, .1, 0, False); s.quader((.3, -.06, 4.6), X, O, (1.7, .18, .75), STEIN, (1.1, 1.05, 1), .04); s.laterne((-1.35, 2.5, 3.95), Z); s.laterne((1.95, 2.5, 3.95), Z); bogentuer(s, (.3, 3.3, 3.9), Z, 1.0, 1.28, ROT, 0, 0, False); bogenfenster(s, (-1.75, 4.15, 3.9), Z, .66, 1.0, ROT, blumen=2); bogenfenster(s, (2.35, 4.15, 3.9), Z, .66, 1.0, ROT, blumen=2); rosette(s, (.3, 5.75, 3.9), Z, .30); s.balken((.3, 5.35, 3.6), (.3, 5.35, 5.75), .17, .2); s.balken((.3, 4.95, 3.95), (.3, 5.3, 4.8), .10, .10); s.rund((.3, 5.3, 5.55), (.3, 2.6, 5.55), .022, n=5, bild=LEINEN, ton=(.7, .56, .38)); s.sack(.3, 5.55, 1.98, .7)
    arkade(s, (-5.2, -4.9), (-5.2, 2.6), NX, 0, 2.5, 4, .38, .36, EINS); arkade(s, (-5.38, 2.42), (-3.0, 2.42), Z, 0, 2.5, 1, .38, .36, EINS); pultdach(s, (-3.1, -5.1), (-3.1, 2.8), NX, 3.35, 2.45, .72, sp=8); s.feld([(-3.0, 2.48, 2.6), (-5.38, 2.48, 2.6), (-5.38, 2.52, 2.6), (-3.0, 3.2, 2.6)], PUTZ, .6, None, Z)
    for x, z, h in ((-4.6, 3.4, 1.0), (-4.0, 3.7, .85), (-4.4, 4.2, .75), (-3.6, 4.3, .95), (-4.6, 1.2, .9), (-4.0, .8, .8)): krug(s, x, z, h, h * .32)
    s.fass(2.6, 4.7); s.fass(3.35, 4.6); s.fass(2.95, 5.3, .85, .3); s.kiste(4.3, 3.6, .40, .1); s.kiste(4.3, 3.5, .30, .4, .8); s.sack(-1.7, 4.6); s.sack(-2.2, 4.9); s.holzstoss((-3.35, 0, -4.4), Z, NX, 2.6, 1.3); ranke(s, [(3.6, 0, 3.94), (3.55, 3.0, 3.94), (3.0, 4.0, 3.94)], Z, .42, 3); return s
@plan
def bhalle(B):        # Festhalle: großer Rundbau mit Laterne, Giebelvorhalle und Rosentor
    s = B(212, ZITRON); s.sparsam = 1; zz = -3.3; R = 6.7; W = [32, 64, 96, 128, 160]; koerper(s, kreis(s, 0, zz, R), .5, 3.9)
    for w in [k * v for k in W for v in (-1, 1)]: a = math.radians(w); n = (math.sin(a), 0, math.cos(a)); bogenfenster(s, (n[0] * R, 2.35, zz + n[2] * R), n, .95, 2.05, TUERKIS, blumen=2 if abs(w) < 100 else 0)
    Re = R + .6; kegeldach(s, (0, zz), Re, 4.15, 2.45, 1.35, .10, kappe=False); koerper(s, kreis(s, 0, zz, 1.38), 0, .95, y=6.5, sims=False)
    for k in range(6): a = k * math.pi / 3; n = (math.sin(a), 0, math.cos(a)); bogenfenster(s, (n[0] * 1.37, 7.02, zz + n[2] * 1.37), n, .40, .62, 0)
    kegeldach(s, (0, zz), 1.75, 7.38, .85, 0, .0, kappe=False); goldrose(s, (0, 8.25, zz), .26); s.ton[PUTZ] = WEISS
    y = haus(s, -3.0, 3.0, 1.6, 6.1, 3.35, so=.5, farbe=TUERKIS, rechts=(F(.45, h=1.6, y=.5),), links=(F(.55, h=1.6, y=.5),)); giebelwand(s, (-3.0, 6.1), (3.0, 6.1), Z, y - .02, 1.75); satteldach(s, (0, 3.0), 6.2, 6.0, y, 1.75, 'z', .45, .4, sp=8); bogentuer(s, (0, .5, 6.1), Z, 1.9, 2.7, TUERKIS, .5, 3); rosette(s, (0, 4.45, 6.1), Z, .42); bogenranke(s, (0, .5, 6.12), Z, 2.75, 3.15, 2, .38); [bogenfenster(s, (x, 2.25, 6.1), Z, .62, 1.5, TUERKIS, blumen=2) for x in (-2.2, 2.2)]
    for sg in (-1, 1):          # Laubengänge entlang der Rundung
        laube(s, *sorted((sg * 3.6, sg * 8.8)), 3.6, 5.6, 2.6, 2, 3, pfosten='saeule', dichte=.42); mauerchen(s, (sg * 3.6, 7.6), (sg * 8.9, 7.6), .6, ton=rein(s, ZITRON)); busch(s, sg * 7.2, 6.9, .7, .85, 2); s.bank((sg * 6.2, 0, 4.0), X, Z, 1.8)
        saeule(s, sg * 1.7, 9.4, -.0, 2.75, .20); s.rund((sg * 1.7, -.8, 9.4), (sg * 1.7, .1, 9.4), .3, n=10, bild=STEIN); topf(s, sg * 2.5, 9.4, .32, .5, 2)
    s.balken((-2.1, 2.85, 9.4), (2.1, 2.85, 9.4), .22, .2, O); P = [(1.72, .2, 9.4), (1.7, 2.7, 9.4), (.8, 3.05, 9.4), (-.8, 3.05, 9.4), (-1.7, 2.7, 9.4), (-1.72, .2, 9.4)]; ranke(s, P, Z, .42, 2, .75); return s
@plan
def tempel(B):        # Rundtempel der Rose: Säulenkranz, Tambour, Kuppel
    s = B(213, WEISS); zug(s, kreis(s, 0, 0, 6.6), -2.5, .5, STEIN, (1.3, 1.25, 1.14)); zug(s, kreis(s, 0, 0, 6.95), -2.5, .25, STEIN, (1.3, 1.25, 1.14)); ring(s, 0, 0, 6.5, 6.95, .25, STEIN, (1.35, 1.3, 1.2)); ring(s, 0, 0, 3.4, 6.6, .5, STEIN, (1.38, 1.32, 1.22)); treppe(s, (0, .5, 6.5), Z, 3.6, .5, 2, 1.32, .55); [s.quader((x, .30, 7.15), X, O, (.34, .55, .75), STEIN, (1.3, 1.25, 1.14), .04) for x in (-2.35, 2.35)]; [topf(s, x, 7.3, .36, .55, 2, .84) for x in (-2.35, 2.35)]
    k = 12
    for i in range(k): a = (i + .5) / k * math.tau; saeule(s, math.sin(a) * 5.55, math.cos(a) * 5.55, .5, 4.3, .27)
    Q = SAND; zug(s, kreis(s, 0, 0, 5.92), 4.3, 4.95, PUTZ, rein(s, Q)); zug(s, kreis(s, 0, 0, 5.18)[::-1], 4.3, 4.95, PUTZ, rein(s, Q)); ring(s, 0, 0, 5.18, 5.92, 4.3, PUTZ, rein(s, Q), True); zug(s, kreis(s, 0, 0, 5.92), 4.52, 4.62, PUTZ, rein(s, (1.4, .55, .62)), aus=.03, nv=1); kegeldach(s, (0, 0), 6.35, 4.92, 1.45, 3.55, kappe=False)
    zug(s, kreis(s, 0, 0, 3.75), .5, 7.35, PUTZ, None, tonf=s.putzton(.5, 4)); zug(s, kreis(s, 0, 0, 3.75), .5, .95, PUTZ, rein(s, (1.35, .78, .80)), aus=.04); zug(s, kreis(s, 0, 0, 3.75), 7.12, 7.38, PUTZ, rein(s, Q), aus=.09, nv=1); ring(s, 0, 0, 3.7, 3.84, 7.12, PUTZ, rein(s, Q), True)
    bogentuer(s, (0, .5, 3.76), Z, 1.7, 2.95, (1.4, .62, .66), 0, 0, False); bogenranke(s, (0, .5, 3.80), Z, 2.55, 3.35, 2, .36); [s.laterne((x, 2.9, 3.35), Z) for x in (-1.75, 1.75)]
    for w in (70, 180, 290): a = math.radians(w); n = (math.sin(a), 0, math.cos(a)); bogenfenster(s, (n[0] * 3.74, 2.6, n[2] * 3.74), n, .85, 2.0, 0)
    for i in range(6): a = (i + .5) / 6 * math.tau; n = (math.sin(a), 0, math.cos(a)); rosette(s, (n[0] * 3.74, 6.72, n[2] * 3.74), n, .26)
    kegeldach(s, (0, 0), 4.3, 7.22, 2.65, .62, .62, kappe=False); koerper(s, kreis(s, 0, 0, .62), 0, .75, y=9.75, sims=False); [bogenfenster(s, (math.sin(a) * .61, 10.12, math.cos(a) * .61), (math.sin(a), 0, math.cos(a)), .24, .44, 0) for a in np.arange(4) * math.pi / 2]; kegeldach(s, (0, 0), .95, 10.42, .5, 0, .2, kappe=False); goldrose(s, (0, 10.95, 0), .22)
    for i in (0, 11, 2, 9): a = (i + .5) / k * math.tau; m = v3(math.sin(a), 0, math.cos(a)); s.ton; ranke(s, [m * 5.85 + O * .6, m * 5.82 + O * 4.2], m, .42, 2 if i in (0, 11) else 3)
    for sg in (-1, 1): busch(s, sg * 5.6, 5.3, .8, .9, 2); busch(s, sg * 6.6, 3.9, .7, .75, 3); s.bank((sg * 4.4, .5, .0), Z, (sg, 0, 0), 1.7)
    return s
@plan
def btempel(B):       # Rosenkapelle mit Glockenturm
    s = B(214, ROSA, stein=(1.1, 1.06, .98)); y = haus(s, -4.0, 2.8, -6.4, 4.0, 4.7, so=.5, farbe=0, links=[F(k, w=.8, h=2.3, y=.55) for k in (.18, .5, .82)], rechts=[F(k, w=.8, h=2.3, y=.55) for k in (.55, .85)], hinten=(F(.5, w=1.0, h=2.5, y=.55),)); [giebelwand(s, a, b, n, y - .02, 2.35) for a, b, n in (((-4.0, 4.0), (2.8, 4.0), Z), ((2.8, -6.4), (-4.0, -6.4), NZ))]; satteldach(s, (-.6, -1.2), 10.4, 6.8, y, 2.35, 'z', .5, .45, sp=12); rosette(s, (-.6, 5.95, 4.0), Z, .58)
    arkade(s, (-4.0, 6.5), (2.8, 6.5), Z, .5, 3.35, 3, .46, .42, EINS); [arkade(s, a, b, n, .5, 3.35, 1, .42, .40, EINS) for a, b, n in (((2.6, 6.55), (2.6, 3.9), X), ((-3.8, 3.9), (-3.8, 6.55), NX))]; pultdach(s, (-4.35, 4.0), (3.15, 4.0), Z, 4.15, 3.05, .72, sp=8); s.quader((-.6, .0, 5.4), X, O, (3.65, .5, 1.45), STEIN, (1.2, 1.14, 1.04), .03); treppe(s, (-.6 + .3, .5, 6.75), Z, 3.4, .5, 2, 1.15, .42); bogentuer(s, (-.3, .5, 4.0), Z, 1.5, 2.6, (1.35, .60, .62), 0, 0, False)
    a, b, c, d = 2.7, 5.9, -.2, 3.0; s.ton[PUTZ] = WEISS; koerper(s, rechteck(s, a, b, c, d, .22), .5, 6.6, sims=False); mx, mz = (a + b) / 2, (c + d) / 2
    zug(s, rechteck(s, a, b, c, d, .22), 7.0, 7.22, PUTZ, rein(s, SAND), aus=.12, nv=1); deckel(s, rechteck(s, a - .12, b + .12, c - .12, d + .12, .2), 7.22, PUTZ, rein(s, SAND)); [arkade(s, p, q, n, 7.2, 9.15, 1, .55, .34, EINS, st=.75, fuss=False) for p, q, n in (((a, d - .17), (b, d - .17), Z), ((b, c + .17), (a, c + .17), NZ), ((a + .17, c + .1), (a + .17, d - .1), NX), ((b - .17, d - .1), (b - .17, c + .1), X))]; walmdach(s, (mx, mz), b - a, d - c, 9.12, 1.5, ue=.35)
    s.rund((mx, 8.05, mz), (mx, 8.6, mz), .42, .24, 12, LEINEN, (.95, .66, .26)); s.balken((a + .2, 8.75, mz), (b - .2, 8.75, mz), .14, .14); goldrose(s, (mx, 10.75, mz), .24); [bogenfenster(s, (mx, h, d), Z, .55, 1.0, 0) for h in (2.9, 5.4)]; [bogenfenster(s, (b, h, mz), X, .55, 1.0, 0) for h in (2.9, 5.4)]; s.ton[PUTZ] = ROSA
    ranke(s, [(-3.78, .1, 6.74), (-3.75, 2.1, 6.74), (-2.9, 2.95, 6.74), (-1.2, 3.0, 6.74)], Z, .42); ranke(s, [(2.65, .1, 6.74), (2.6, 2.4, 6.74)], Z, .4, 3); ranke(s, [(5.7, 0, 3.02), (5.6, 3.4, 3.02), (5.0, 4.6, 3.02)], Z, .45); busch(s, 4.3, 3.9, .9, .9, 3); busch(s, -5.0, 3.4, .8, 1.0); busch(s, -5.1, .4, .8, .9, 3); s.bank((4.6, 0, 5.2), X, Z, 1.5); mauerchen(s, (-6.4, -2.6), (-6.4, 6.6), .7); mauerchen(s, (-6.4, 6.6), (-4.3, 6.6), .7); mauerchen(s, (-4.1, -2.6), (-6.4, -2.6), .7); return s
@plan
def bschmiede(B):     # Schmiede: Wohnhaus mit Tür nach vorn, links die offene Bogenwerkstatt
    s = B(215, KORALL); y = haus(s, -1.7, 3.5, -6.0, 5.0, 2.75, farbe=BLAU, vorn=(T(.327), F(.75, blumen=2)), hinten=(F(.5),), rechts=[F(k) for k in (.15, .42, .82)]); [giebelwand(s, a, b, n, y - .02, 1.95) for a, b, n in (((-1.7, 5.0), (3.5, 5.0), Z), ((3.5, -6.0), (-1.7, -6.0), NZ))]; satteldach(s, (.9, -.5), 11.0, 5.2, y, 1.95, 'z', .42, .38, sp=12); rosette(s, (.9, 3.85, 5.0), Z, .32); schlot_b(s, 2.2, -3.6, 3.6, 5.9, .3, KORALL)
    W = (1.12, 1.06, .95); a, b, c, d = -6.5, -1.7, -6.7, 1.0; dach = lambda z: 4.72 - (z - c) * .236
    for x0, x1, z0, z1, n in ((b, a, c, c, NZ), (a, b, c + .34, c + .34, Z), (a, a, c, d, NX), (a + .34, a + .34, d, c, X), (b, b, d, c, X)):          # Werkstattmauern mit schräger Krone
        q = quer(n); f = lambda u, v, x0=x0, x1=x1, z0=z0, z1=z1: np.stack([x0 + (x1 - x0) * u, -1.5 + v * (dach(z0 + (z1 - z0) * u) + 1.5), z0 + (z1 - z0) * u], -1); gi(s, f, 12, 12, STEIN, (3, 3), ton=W, aussen=n, tonf=sockelton(s), uv=lambda u, v, P, q=q: np.c_[(P @ q) / 1.8, -P[:, 1] / 1.8])
    arkade(s, (a, d - .12), (b + .1, d - .12), Z, 0, 2.9, 2, .48, .42, EINS); pultdach(s, (a - .2, c - .25), (b + .02, c - .25), Z, 4.80, 8.35, 1.97, sp=6)
    e = esse(s, -4.3, -5.4, Z, 1.05); zug(s, kreis(s, e[0], e[2], .62), 3.6, 7.9, PUTZ, rein(s, WEISS), .12); zug(s, kreis(s, e[0], e[2], .62), 7.72, 7.98, STEIN, W, aus=.09, nv=1); ring(s, e[0], e[2], .45, .71, 7.98, STEIN, W); ring(s, e[0], e[2], .0, .5, 7.95, LEINEN, (.05, .04, .04)); [s.quader((e[0] + i * .42, 8.15, e[2] + k * .42), X, O, (.09, .2, .09), STEIN, W, .02) for i in (-1, 1) for k in (-1, 1)]; kegeldach(s, (e[0], e[2]), .85, 8.32, .48, kappe=False, unter=False)
    amboss(s, -3.9, -2.4, .4); trog(s, -5.6, -2.4, Z, .8); gestell(s, (-6.1, 2.1, -5.0), (-6.1, 2.1, -3.6), X); s.fass(-2.3, -5.6, .8, .34); s.kiste(-2.3, -4.6, .3, .2); s.sack(-5.7, -.9); s.sack(-5.75, -.4, 0, .5); s.laterne((-4.1, 2.2, 1.12), Z)
    ranke(s, [(3.4, 0, 5.02), (3.35, 2.3, 5.02), (2.6, 3.4, 5.02)], Z, .4); topf(s, -1.25, 5.6); topf(s, 1.2, 5.6, art=3); s.bank((2.3, 0, 5.15), X, Z, 1.4); laube(s, 3.75, 6.6, .6, 4.4, 2.55, 5, 2, wand='l'); s.balken((3.62, 2.55, .6), (3.62, 2.55, 4.4), .12, .12, O); s.tisch(5.2, 2.5, 1.57, 1.8); s.holzstoss((3.75, 0, -5.4), Z, X, 2.6, 1.2); s.kiste(-5.9, 2.2, .3, .2); s.fass(-5.0, 2.1); s.schild((1.75, 3.0, 5.05), Z, (.25, .35, .6)); return s
@plan
def bmarkt(B):        # Kaufhaus mit Bogenhalle und bunten Ständen
    s = B(216, ROSA); s.sparsam = 1; y = haus(s, -7.0, 2.2, -7.0, -1.8, 4.9, farbe=TUERKIS, vorn=[F(k, y=.27) for k in (.12, .34)] + [T(.70)] + [F(k, y=.74, blumen=2 + i % 2) for i, k in enumerate((.12, .34, .56, .78))] + [F(.90, y=.27, w=.6)], hinten=[F(k, y=j) for k in (.3, .7) for j in (.27, .74)], links=[F(.5, y=j) for j in (.27, .74)], rechts=[F(.5, y=.80, h=.9)]); walmdach(s, (-2.4, -4.4), 9.2, 5.2, y, 1.75, sp=10); zug(s, rechteck(s, -7.0, 2.2, -7.0, -1.8, .28), 2.82, 2.95, PUTZ, rein(s, SAND), aus=.05, nv=1); schlot_b(s, -5.0, -5.2, 5.6, 7.7, .3, ROSA)
    a, b, c, d = 2.4, 7.1, -6.4, 3.2; [arkade(s, p, q, n, 0, 2.95, k, .46, .42, EINS) for p, q, n, k in (((a, d - .2), (b, d - .2), Z, 2), ((b, c + .2), (a, c + .2), NZ, 2), ((b - .2, d - .02), (b - .2, c + .02), X, 4))]; arkade(s, (a + .2, -1.7), (a + .2, d - .02), NX, 0, 2.95, 2, .46, .42, EINS); walmdach(s, ((a + b) / 2, (c + d) / 2), d - c, b - a, 2.95, 1.5, 'z', .42, sp=8); s.quader(((a + b) / 2, -.06, (c + d) / 2), X, O, (2.25, .12, 4.7), STEIN, (1.2, 1.14, 1.05), .02)
    stand(s, 4.75, 1.4, 0, 2.4); stand(s, 4.2, -4.9, 0, 2.2); A = ((1.25, .36, .30), (1.35, 1.28, 1.12)); C = ((.42, .85, .95), (1.35, 1.28, 1.12)); D = ((1.35, .98, .40), (1.35, 1.28, 1.12)); stand(s, -5.4, 1.6, .12, 2.4, A); stand(s, -5.6, 5.4, -.1, 2.4, C); stand(s, 4.6, 5.9, .08, 2.6, D)
    ranke(s, [(-6.9, 0, -1.78), (-6.9, 2.4, -1.78), (-6.3, 4.6, -1.78)], Z, .42, 3); [topf(s, x, -1.0, .28, .45, i) for x, i in ((-1.55, 2), (.4, 3), (-3.0, 2))]; s.sack(-3.6, 2.2); s.sack(-3.3, 2.7); s.kiste(-3.7, 5.6); s.fass(2.6, 6.2); s.fass(6.6, 6.0); krug(s, -7.1, 3.4); krug(s, -7.0, 3.9, .55, .2)
    for x in (-1.75, 1.75): saeule(s, x, 6.9, 0, 2.85, .20); s.rund((x, -.8, 6.9), (x, .1, 6.9), .3, n=10, bild=STEIN); topf(s, x * 1.45, 6.7, .28, .45, 3)
    s.balken((-2.2, 2.95, 6.9), (2.2, 2.95, 6.9), .22, .2, O); P = [(1.77, .2, 6.9), (1.75, 2.8, 6.9), (.8, 3.15, 6.9), (-.8, 3.15, 6.9), (-1.75, 2.8, 6.9), (-1.77, .2, 6.9)]; ranke(s, P, Z, .4, 2, .7); ranke(s, P[1:5], NZ, .4, 2, .5, False); return s
@plan
def bturm(B):         # runder Aussichtsturm mit Säulenkranz
    s = B(217, ZITRON); R = 2.45; zug(s, kreis(s, 0, 0, R), -3.5, 1.9, STEIN, (1.14, 1.08, .97), .55, rau=.02); zug(s, kreis(s, 0, 0, R), 1.9, 1.98, STEIN, (1.14, 1.08, .97), .05, nv=1); zug(s, kreis(s, 0, 0, R - .02), 1.96, 9.4, PUTZ, tonf=s.putzton(1.9, 6)); [zug(s, kreis(s, 0, 0, R), h, h + .16, PUTZ, rein(s, SAND), aus=.07, nv=1) for h in (5.3, 8.6)]; bogentuer(s, (0, .3, R + .36), Z, 1.05, 2.15, TUERKIS, .3, 1); s.quader((0, 1.2, R + .1), X, O, (.92, 1.35, .24), PUTZ, rein(s, SAND), .03)
    for w, h in ((0, 4.1), (90, 5.0 + 1.8), (180, 4.1), (270, 6.8), (0, 7.2), (150, 7.2), (60, 3.6)): a = math.radians(w); n = (math.sin(a), 0, math.cos(a)); bogenfenster(s, (n[0] * (R - .03), h, n[2] * (R - .03)), n, .55, 1.0, TUERKIS, blumen=2 if w < 100 else 0)
    k = 16
    for i in range(k): a = i / k * math.tau; m = v3(math.sin(a), 0, math.cos(a)); s.quader(m * (R + .32) + O * 9.12, m, O, (.38, .15, .11), STEIN, (1.25, 1.18, 1.06), .04); s.quader(m * (R + .16) + O * 8.88, m, O, (.2, .12, .09), STEIN, (1.25, 1.18, 1.06), .04)
    Q = R + .72; zug(s, kreis(s, 0, 0, Q), 9.25, 9.5, PUTZ, rein(s, SAND), nv=1); ring(s, 0, 0, 2.2, Q, 9.25, PUTZ, rein(s, SAND), True); ring(s, 0, 0, 0, Q, 9.5, STEIN, (1.2, 1.14, 1.04)); zug(s, kreis(s, 0, 0, Q - .08), 9.5, 10.35, PUTZ, rein(s, WEISS)); zug(s, kreis(s, 0, 0, Q - .30)[::-1], 9.5, 10.35, PUTZ, rein(s, WEISS)); ring(s, 0, 0, Q - .36, Q - .02, 10.4, STEIN, (1.25, 1.18, 1.06)); zug(s, kreis(s, 0, 0, Q - .02), 10.32, 10.4, STEIN, (1.25, 1.18, 1.06), nv=1)
    for i in range(8): a = (i + .5) / 8 * math.tau; saeule(s, math.sin(a) * (Q - .19), math.cos(a) * (Q - .19), 10.38, 11.95, .11)
    zug(s, kreis(s, 0, 0, Q - .05), 11.95, 12.2, PUTZ, rein(s, SAND), nv=1); zug(s, kreis(s, 0, 0, Q - .33)[::-1], 11.95, 12.2, PUTZ, rein(s, SAND), nv=1); ring(s, 0, 0, Q - .33, Q - .05, 11.95, PUTZ, rein(s, SAND), True); kegeldach(s, (0, 0), Q + .42, 11.98, 2.15, 0, -.08); s.laterne((0, 11.7, .6), Z); s.balken((-2.4, 12.0, .6), (2.4, 12.0, .6), .12, .12)
    ranke(s, [(1.25, 0, R + .28), (1.2, 2.0, R - .22), (1.25, 4.6, R - .32), (.7, 5.6, R - .1)], einheit((.35, 0, .95)), .5, 2, 1.1); busch(s, 2.6, 2.6, .6, .7, 3); topf(s, -1.35, 3.35, .28, .45); krug(s, -2.3, 2.7); return s
@plan
def muehle(B):        # Rossmühle: offener Göpelbau mit Mahlgang, dahinter die Kornkammer (steht im Spiel in halber Größe, daher doppelt gebaut)
    s = B(218, APRIKOSE); R = 3.5; mz = 2.2; ring(s, 0, mz, 0, R + .25, .08, STEIN, (1.2, 1.12, 1.0)); zug(s, kreis(s, 0, mz, R + .25), -.8, .08, STEIN, (1.2, 1.12, 1.0))
    for i in range(8): a = (i + .5) / 8 * math.tau; saeule(s, math.sin(a) * R, mz + math.cos(a) * R, .08, 2.05, .17)
    zug(s, kreis(s, 0, mz, R + .16), 2.03, 2.27, PUTZ, nv=1); zug(s, kreis(s, 0, mz, R - .16)[::-1], 2.03, 2.27, PUTZ, nv=1); ring(s, 0, mz, R - .16, R + .16, 2.03, PUTZ, None, True); kegeldach(s, (0, mz), R + .55, 2.18, .92, 0, .12); zug(s, kreis(s, 0, mz, 1.05), 0, .62, STEIN, (1.15, 1.08, .98)); ring(s, 0, mz, 0, 1.05, .62, STEIN, (1.3, 1.24, 1.12)); s.rund((0, .5, mz), (0, 2.9, mz), .11, n=8); s.rund((.30, 1.08, mz), (.62, 1.08, mz), .46, n=14, bild=STEIN, ton=(1.35, 1.3, 1.2)); s.rund((-2.6, 1.08, mz), (.75, 1.08, mz), .07, n=8); s.sack(-1.6, mz + 1.3); s.sack(1.7, mz + .9); s.sack(1.9, mz + .4, 0, .5)
    y = haus(s, -3.4, 3.4, -8.2, -3.2, 1.72, so=.3, farbe=GRUEN, vorn=(T(.5), F(.17, h=.95, w=.62, blumen=2), F(.83, h=.95, w=.62, blumen=2)), hinten=(F(.3, h=.95, w=.62), F(.7, h=.95, w=.62)), links=(F(.5, h=.95, w=.62),), rechts=(F(.5, h=.95, w=.62),)); walmdach(s, (0, -5.7), 6.8, 5.0, y, 1.15, ue=.4, sp=7); ranke(s, [(3.3, 0, -3.18), (3.25, 1.7, -3.18)], Z, .32); topf(s, 1.1, -2.6); topf(s, -1.1, -2.6, art=3)
    s.ballen(-3.2, 7.2, 0, .2); s.ballen(-4.0, 6.8, 0, 1.2); s.ballen(-3.5, 7.0, .64, .5); s.fass(3.2, 6.6); s.sack(2.6, 7.0); s.kiste(3.9, 7.1, .3, .3); mauerchen(s, (-5.0, -6.0), (-5.0, 5.0), .6); busch(s, -4.4, -4.0, .6, .8); busch(s, 4.6, -4.6, .7, .8, 3); trog(s, 4.7, 2.2, Z, .9)
    for T_ in s.T.values():
        for q in T_: q[0] = q[0] * 2.0
    return s
