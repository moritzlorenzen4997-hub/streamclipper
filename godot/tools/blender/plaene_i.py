"""Baupläne Eisenwall: gedrungen gegen Sturm und Glut. Geböschte Bruchsteinmauern, Strebepfeiler, Steinplattendächer, Eisen, Sturmläden, Ruß"""
from teile_bi import *
F, T = (lambda t, **k: (t, 'f', k)), (lambda t, **k: (t, 't', k)); PLAENE = {}
def plan(f): PLAENE[f.__name__] = f; return f
GRAU, WARM, ROT, DUNKEL = (.98, .98, 1.0), (1.10, .98, .86), (1.06, .88, .78), (.80, .78, .78); TEER = (.80, .73, .68)
RAUCH = (1.25, .45, .16)
def seiten(x0, x1, z0, z1): return {'v': ((x0, z1), (x1, z1), Z), 'h': ((x1, z0), (x0, z0), NZ), 'l': ((x0, z0), (x0, z1), NX), 'r': ((x1, z1), (x1, z0), X)}
def mauern(s, x0, x1, z0, z1, h, boe=.28, vorn=(), hinten=(), links=(), rechts=(), unten=-2.2, so=.34, ohne='', eck=True, stein=7, y=0.0, russ=.25):
    """geböschter Baukörper aus Bruchstein mit Eckquadern, Fenstern und Türen"""
    P = rechteck(s, x0, x1, z0, z1, .06); boe = 0 if y else boe; zug(s, P, y, y + h, STEIN, None, boe, rau=.03, tonf=russton(s, y + h, russ))
    if not y: zug(s, P, unten, 0, STEIN, None, aus=boe)
    if eck and not y: ecksteine(s, x0, x1, z0, z1, h - .02, boe)
    aus = lambda t: boe * max(0, 1 - t / h) ** 1.25
    for k, oe in (('v', vorn), ('h', hinten), ('l', links), ('r', rechts)):
        a, b, n = seiten(x0, x1, z0, z1)[k]; N = np.asarray(n, float)
        if k not in ohne: findlinge(s, a, b, n, y + .25, y + h - .25, stein, boe, 1.05, y + h, [q[0] for q in oe if q[1] != 'a'])
        for t, art, kw in oe:
            kw = dict(kw); m = v3(a[0] + (b[0] - a[0]) * t, y, a[1] + (b[1] - a[1]) * t)
            if art == 'f': yy = kw.pop('y', .60) * h; plattenfenster(s, m + O * yy + N * (aus(yy + .2) - .01), n, **kw)
            elif art == 't': wehrtuer(s, m + O * kw.pop('hoch', so) + N * (aus(so + .08) + .02), n, **kw)
            elif art == 'a': anker(s, m + O * kw.get('y', .86) * h + N * aus(.86 * h), n)
    return y + h
A = lambda t, **k: (t, 'a', k)
def dach(s, x0, x1, z0, z1, y, first, achse='x', art='s', ue=.42, ug=.32, seile=(), steine=6, ton=EINS):
    """schweres Plattendach mit Sturmseilen und Beschwersteinen"""
    b, t = (x1 - x0, z1 - z0) if achse == 'x' else (z1 - z0, x1 - x0); m = ((x0 + x1) / 2, (z0 + z1) / 2); f = (satteldach(s, m, b, t, y, first, achse, ue, ug, SCHIEFER, ton, round(b / .9), .13) if art == 's' else walmdach(s, m, b, t, y, first, achse, ue, SCHIEFER, ton, round(b / .9), .13)); [seil_am_dach(s, m, t, y, first, achse, x, ue, .13) for x in seile]; dachsteine(s, m, b, t, y, first, achse, steine, ue)
    if art == 's': S_ = seiten(x0, x1, z0, z1); [giebelwand(s, *S_[k], y - .02, first, STEIN) for k in (('l', 'r') if achse == 'x' else ('v', 'h'))]
    return f
@plan
def ihaus_0(B):       # Traufe vorn, Strebepfeiler an der Front
    s = B(300, holz=TEER, stein=WARM); y = mauern(s, -3.7, 3.7, -3.5, 3.0, 2.55, vorn=(F(.16, laden=2), T(.5), F(.84, laden=2)), hinten=(F(.3), F(.7)), links=(F(.5), A(.2), A(.8)), rechts=(F(.5), A(.2), A(.8))); dach(s, -3.7, 3.7, -3.5, 3.0, y, 1.75, seile=(-1.45, 1.45)); [strebe(s, (x, 3.0), Z, .62, .95, .34, 2.05) for x in (-3.35, 3.35)]; [strebe(s, (x, -3.5), NZ, .62, .8, .3, 1.9) for x in (-3.3, 3.3)]; wehrschlot(s, 2.0, -1.2, 3.0, 5.35, .46); s.fass(-1.6, 3.65, .85, .3); s.kiste(1.9, 3.8, .3, .2); s.holzstoss((3.95, 0, -2.3), Z, X, 1.7, 1.0); return s
@plan
def ihaus_1(B):       # Giebel vorn, Windfang
    s = B(301, holz=TEER, stein=GRAU); y = mauern(s, -3.4, 3.4, -3.8, 3.1, 2.5, vorn=(F(.14, laden=1), F(.86, laden=1)), hinten=(F(.5),), links=(F(.3, laden=2), F(.72, laden=2)), rechts=(F(.3, laden=2), F(.72, laden=2))); dach(s, -3.4, 3.4, -3.8, 3.1, y, 2.0, 'z', seile=(-1.8, 1.6)); plattenfenster(s, (0, 3.35, 3.1), Z, .5, .5, 2)
    mauern(s, -1.15, 1.15, 2.9, 4.3, 2.35, .14, vorn=(T(.5, licht=True, dach=False, w=1.05, h=1.75, stufen=2),), ohne='h', stein=2); pultdach(s, (-1.4, 2.95), (1.4, 2.95), Z, 2.98, 1.75, .42, SCHIEFER, dick=.12); [strebe(s, (sg * 3.4, z), (sg, 0, 0), .6, .85, .3, 1.95) for sg in (-1, 1) for z in (-.4,)]; wehrschlot(s, -1.7, -1.6, 3.0, 5.6, .46); s.fass(-2.3, 3.8, .85, .3); s.fass(2.2, 3.9); s.kiste(2.9, 3.8, .28, .2); return s
@plan
def ihaus_2(B):       # Haupthaus mit niedrigem Vorbau rechts
    s = B(302, holz=TEER, stein=ROT); y = mauern(s, -3.9, 3.7, -4.2, 1.7, 2.55, vorn=(F(.16, laden=1), T(.513)), hinten=(F(.25), F(.75)), links=(F(.5, laden=2),), rechts=(F(.4, laden=2),)); dach(s, -3.9, 3.7, -4.2, 1.7, y, 1.65, seile=(-1.5,)); mauern(s, 1.4, 4.3, 1.5, 4.4, 1.85, .2, vorn=(F(.5, laden=2, y=.55),), rechts=(F(.5, y=.55),), ohne='h', stein=3); dach(s, 1.4, 4.3, .8, 4.4, 1.85, .8, 'z', ue=.32, ug=.28, steine=2); wehrschlot(s, -1.9, -1.9, 3.0, 5.15, .46); strebe(s, (-3.6, 1.7), Z, .6, .9, .32, 1.95); s.holzstoss((-3.2, 0, 2.75), X, Z, 1.5, .9); s.fass(-1.3, 2.4, .85, .3); haufen(s, 3.4, 5.0, .55, .4); return s
@plan
def ihaus_3(B):       # zwei versetzte Blöcke mit Staffelgiebel
    s = B(303, holz=TEER, stein=GRAU); y = mauern(s, .1, 4.0, -3.6, 3.2, 2.75, vorn=(F(.5, laden=1),), hinten=(F(.5),), rechts=(F(.3, laden=2), F(.7, laden=2), A(.5))); dach(s, .1, 4.0, -3.6, 3.2, y, 1.25, 'z', ug=.0, seile=(.4,)); [staffelgiebel(s, *seiten(.1, 4.0, -3.6, 3.2)[k], y, 1.25, 4) for k in 'vh']; yy = mauern(s, -4.0, .3, -3.2, 2.2, 2.3, .24, vorn=(T(.70, w=1.05, h=1.75), F(.24, laden=1)), hinten=(F(.5),), links=(F(.35), F(.7))); dach(s, -4.0, .6, -3.2, 2.2, yy, 1.15, seile=(-.15,), ug=.25, steine=4)
    wehrschlot(s, -2.6, -1.7, 2.6, 4.95, .44); s.fass(-2.2, 2.9, .85, .3); s.kiste(-3.2, 3.0, .3, .1); return s
@plan
def ihaus_4(B):       # Giebel vorn, Schleppdach links bis fast zum Boden
    s = B(304, holz=TEER, stein=WARM); y = mauern(s, -2.4, 3.9, -4.1, 3.0, 2.6, vorn=(F(.15, laden=1), T(.38), F(.80, laden=1)), hinten=(F(.5),), rechts=(F(.25, laden=2), F(.75, laden=2))); dach(s, -2.4, 3.9, -4.1, 3.0, y, 1.8, 'z', seile=(-1.9, 1.5)); plattenfenster(s, (.75, 3.35, 3.0), Z, .5, .45, 0); mauern(s, -4.1, -2.2, -3.6, 1.6, 1.2, .18, links=(F(.5, h=.42, laden=0),), ohne='r', stein=3); pultdach(s, (-2.35, -3.95), (-2.35, 1.95), NX, 2.35, 2.05, 1.05, SCHIEFER, dick=.12); [s.feld([(x0, 1.1, z), (x1, 1.1, z), (x1, h1, z), (x0, h0, z)], STEIN, .5, None, n) for x0, x1, h0, h1, z, n in ((-4.1, -2.3, 1.42, 2.32, 1.6, Z), (-2.3, -4.1, 2.32, 1.42, -3.6, NZ))]
    [strebe(s, (3.9, z), X, .6, .75, .3, 2.0) for z in (-.5,)]; wehrschlot(s, 1.9, -1.8, 3.2, 5.2, .46); s.holzstoss((-3.9, 0, 1.95), X, Z, 1.3, .9); s.fass(1.9, 3.7, .85, .3); s.kiste(3.4, 3.8, .3, .2); s.sack(2.6, 3.7); return s
@plan
def ihaus_5(B):       # Traufe vorn, Schutzmauer mit Feuerschale
    s = B(305, holz=TEER, stein=DUNKEL); y = mauern(s, -3.8, 3.6, -3.6, 2.8, 2.5, vorn=(F(.14, laden=1), T(.513), F(.72, laden=2), F(.89, laden=0, w=.4)), hinten=(F(.3), F(.7)), links=(F(.5),), rechts=(F(.5),), russ=.4); dach(s, -3.8, 3.6, -3.6, 2.8, y, 1.8, seile=(-1.35,)); mauerchen(s, (-4.1, 2.6), (-4.1, 4.9), 1.15, .42, EINS, None, bild=STEIN); mauerchen(s, (-4.1, 4.8), (-1.7, 4.8), 1.15, .42, EINS, None, bild=STEIN); wehrschlot(s, -2.0, -1.3, 3.0, 5.5, .5, glut=True); feuerschale(s, -2.9, 3.9); [strebe(s, (x, 2.8), Z, .55, .8, .3, 1.9) for x in (3.4,)]; barren(s, 2.1, 3.5, .1); s.kiste(1.5, 3.7, .28, .3); return s
@plan
def ihaus_6(B):       # Walmdach, ringsum Pfeiler
    s = B(306, holz=TEER, stein=WARM); y = mauern(s, -3.7, 3.7, -3.5, 3.1, 2.65, vorn=(F(.20, laden=2), T(.5), F(.80, laden=2)), hinten=(F(.5),), links=(F(.33), F(.67)), rechts=(F(.33), F(.67))); dach(s, -3.7, 3.7, -3.5, 3.1, y, 1.8, art='w', ue=.46, steine=7); [strebe(s, (x, z), (0, 0, k), .6, .85, .32, 2.1) for x in (-3.3, 3.3) for z, k in ((3.1, 1), (-3.5, -1))]; [strebe(s, (sg * 3.7, 0 - .2), (sg, 0, 0), .55, .7, .3, 2.1) for sg in (-1, 1)]; wehrschlot(s, 1.4, -1.5, 3.2, 5.55, .5); s.fass(1.75, 3.9, .85, .3); s.sack(-1.7, 3.8); s.sack(-1.75, 4.2, 0, .5); return s
@plan
def ihaus_7(B):       # Haus mit stumpfem Rundturm
    s = B(307, holz=TEER, stein=GRAU); y = mauern(s, -4.0, 2.0, -3.5, 2.2, 2.4, vorn=(F(.18, laden=1), T(.667)), hinten=(F(.3), F(.7)), links=(F(.5, laden=2),)); dach(s, -4.0, 2.4, -3.5, 2.2, y, 1.45, seile=(-.9,), ug=.28); R = 1.75; x, z = 2.35, 1.2; zug(s, kreis(s, x, z, R), 0, 3.6, STEIN, None, .32, tonf=russton(s, 3.6, .3), rau=.02); zug(s, kreis(s, x, z, R), -2.2, 0, STEIN, None, aus=.32); kegeldach(s, (x, z), R + .38, 3.42, 1.2, 0, 0, bild=SCHIEFER, kappe=False, dick=.13); s.quader((x, 4.72, z), X, O, (.26, .10, .26), STEIN, None, .05); s.quader((x, 4.88, z), X, O, (.16, .10, .16), STEIN, None, .05)
    for w in (25, 105): a = math.radians(w); n = (math.sin(a), 0, math.cos(a)); plattenfenster(s, (x + n[0] * (R + .06), 2.45, z + n[2] * (R + .06)), n, .42, .62, 0)
    mauern(s, 1.4, 3.9, -3.3, 0, 2.0, .2, rechts=(F(.6),), hinten=(F(.5),), ohne='lv', stein=3); dach(s, 1.0, 3.9, -3.3, .6, 2.0, .85, 'z', ue=.3, ug=.26, steine=2); wehrschlot(s, -2.3, -1.6, 2.7, 4.95, .44); s.fass(-1.6, 2.9, .85, .3); s.holzstoss((-3.8, 0, 2.6), X, Z, 1.4, .9); return s
@plan
def ihaus_8(B):       # Staffelgiebel vorn
    s = B(308, holz=TEER, stein=ROT); y = mauern(s, -3.5, 3.5, -3.7, 3.0, 2.45, vorn=(F(.15, laden=1), T(.5), F(.85, laden=1)), hinten=(F(.5),), links=(F(.3, laden=2), F(.7, laden=2)), rechts=(F(.3, laden=2), F(.7, laden=2))); dach(s, -3.5, 3.5, -3.7, 3.0, y, 1.75, 'z', ug=.0, seile=(-.2,)); [staffelgiebel(s, *seiten(-3.5, 3.5, -3.7, 3.0)[k], y, 1.75, 5) for k in 'vh']; plattenfenster(s, (0, 3.35, 3.08), Z, .5, .5, 0); [strebe(s, (sg * 3.5, -.35), (sg, 0, 0), .6, .8, .3, 1.9) for sg in (-1, 1)]; wehrschlot(s, 1.6, -1.6, 2.9, 4.95, .44); feuerschale(s, 1.9, 4.0, 0, .8, .32); s.fass(-1.8, 3.6, .85, .3); s.kiste(-2.6, 3.7, .3, .1); return s
@plan
def ihaus_9(B):       # steinernes Erdgeschoss, geteertes Wehrgeschoss aus Bohlen
    s = B(309, holz=TEER, stein=WARM); y = mauern(s, -3.5, 3.5, -3.9, 2.9, 2.35, .3, vorn=(F(.16, laden=0, w=.45), T(.5), F(.84, laden=0, w=.45)), hinten=(F(.5, laden=0),), links=(F(.5, laden=0),), rechts=(F(.5, laden=0),)); a, b, c, d = -3.75, 3.75, -4.15, 3.2; h = 1.15
    for k, (p, q, n) in seiten(a, b, c, d).items(): s.fachwerk(p, q, n, y, h, 5, oeff=[(.3, 'f', dict(w=.5, h=.45, laden=0, y=.55)), (.7, 'f', dict(w=.5, h=.45, laden=0, y=.55))] if k in 'vh' else [(.5, 'f', dict(w=.5, h=.45, laden=0, y=.55))], riegel=(), streben=False, bild=BRETT, D=.18)
    s.feld([(a, y, c), (b, y, c), (b, y, d), (a, y, d)], BRETT, 2, (.5, .5, .5), -O); [s.balken((x, y - .10, d + .10), (x, y - .10, d - .6), .18, .18) for x in np.arange(-3.2, 3.3, .8)]; dach(s, a, b, c, d, y + h, 1.35, art='w', ue=.42, steine=6); wehrschlot(s, -1.6, -1.7, 3.8, 5.6, .46); s.fass(-1.8, 3.8, .85, .3); s.sack(1.9, 3.7); s.kiste(2.6, 3.8, .3, .2); s.holzstoss((3.85, 0, -2.6), Z, X, 1.8, 1.0); return s
# ── große Bauten ──
FARBEN = ((.50, .19, .14), (.30, .28, .30))
def pfeilerbau(s, x, z, h, b=.34, boe=.16):
    """gemauerter Freipfeiler"""
    zug(s, rechteck(s, x - b, x + b, z - b, z + b, .05, .5, 2), 0, h, STEIN, None, boe); zug(s, rechteck(s, x - b, x + b, z - b, z + b, .05, .9, 2), -1.5, 0, STEIN, None, aus=boe); s.quader((x, h + .07, z), X, O, (b + .10, .09, b + .10), STEIN, s.zufall(.06), .03, .01)
@plan
def ihof(B):          # Hof: Steinstall mit Futterdach und Pferch
    s = B(310, holz=TEER, stein=WARM); y = mauern(s, -3.9, 1.4, -3.9, 1.7, 2.45, vorn=(T(.72), F(.27, laden=1)), hinten=(F(.5),), links=(F(.3, laden=2), F(.7, laden=2))); dach(s, -3.9, 1.4, -3.9, 1.7, y, 1.55, seile=(.35,)); wehrschlot(s, -2.3, -1.7, 2.9, 5.0, .44)
    for z in (-3.5, 1.6): pfeilerbau(s, 4.35, z, 2.05, .28, .12)
    s.balken((4.35, 2.3, -3.9), (4.35, 2.3, 2.0), .24, .24); pultdach(s, (1.35, 2.05), (1.35, -4.05), X, 3.45, 3.5, .92, SCHIEFER, dick=.12, sp=7); mauerchen(s, (4.35, 1.3), (4.35, -3.2), .85, .40, EINS, None, bild=STEIN); mauerchen(s, (4.35, -3.6), (1.5, -3.6), 1.5, .40, EINS, None, bild=STEIN)
    s.ballen(2.4, -2.8, 0, .1); s.ballen(3.4, -2.7, 0, -.1); s.ballen(2.9, -2.8, .64, .15); trog(s, 3.6, -.6, Z, .9, False); s.sack(2.0, -1.2); s.sack(2.05, -.8, 0, .5); s.fass(-3.2, 2.5, .85, .3); feuerschale(s, 2.4, 2.9, 0, .8, .32); trog(s, -2.0, 2.7, X, .8); s.zaun((4.4, 2.3), (4.4, 4.3), .95); s.zaun((4.4, 4.3), (2.2, 4.3), .95); s.kiste(1.9, 2.3, .28, .2); return s
@plan
def ilager(B):        # Erzlager: halb gewölbter Steinspeicher mit Eisentor
    s = B(311, holz=TEER, stein=DUNKEL); h = 2.15; y = mauern(s, -3.7, 3.7, -4.2, 2.6, h, .32, links=(F(.25, w=.42, h=.42, laden=0, y=.68), F(.75, w=.42, h=.42, laden=0, y=.68)), rechts=(F(.25, w=.42, h=.42, laden=0, y=.68), F(.75, w=.42, h=.42, laden=0, y=.68)), russ=.4); dach(s, -3.7, 3.7, -4.2, 2.6, y, 1.35, 'z', ug=.0, seile=(-1.9, .6), steine=8, ue=.36); [staffelgiebel(s, *seiten(-3.7, 3.7, -4.2, 2.6)[k], y, 1.35, 5, .5) for k in 'vh']; [strebe(s, (sg * 3.7, z), (sg, 0, 0), .6, .75, .3, 1.7) for sg in (-1, 1) for z in (-.8,)]
    m = v3(0, .06, 3.07); w = 1.95; hh = 1.95          # zweiflügeliges Eisentor
    for sg in (-1, 1):
        s.quader(m + v3(sg * w / 4, hh / 2, .06), O, X, (hh / 2, w / 4 - .01, .05), BRETT, s.zufall(.05) * .6, .012); [s.quader(m + v3(sg * w / 4, q, .12), X, O, (w / 4 - .02, .06, .014), LEINEN, EISEN, .004) for q in (.25, .75, 1.25, 1.72)]; s.balken(m + v3(sg * .12, .2, .13), m + v3(sg * (w / 2 - .1), hh - .2, .13), .07, .02, Z, LEINEN, EISEN, 0); s.rund(m + v3(sg * .14, .98, .10), m + v3(sg * .14, .98, .19), .07, .07, 8, LEINEN, EISEN)
        for j in range(4): l = .24 + .06 * (j % 2); s.quader(m + v3(sg * (w / 2 + l), .25 + j * .5, .06), X, O, (l, .245, .38), STEIN, s.zufall(.10) * 1.15, .04, .012)
    s.quader(m + v3(0, hh + .24, .08), X, O, (w / 2 + .62, .24, .42), STEIN, (1.15, 1.1, 1.06), .05, .014); [s.quader(m + v3(x, hh + .24, .51), X, O, (.09, .09, .02), LEINEN, np.array(EISEN) * 1.5, .02) for x in (-1.1, 0, 1.1)]; s.quader((0, -.06, 3.4), X, O, (1.6, .10, .75), STEIN, (1.0, .97, .94), .03); s.laterne((-1.8, 1.9, 2.75), Z); s.laterne((1.8, 1.9, 2.75), Z)
    haufen(s, -2.7, 3.9, .85, .55, (.62, .42, .32)); haufen(s, 3.3, 4.0, .75, .5, (.28, .27, .29)); barren(s, 2.1, 3.4, 0, 3); s.kiste(-1.75, 4.2, .3, .2); s.fass(-3.4, 3.1, .8, .3); s.kiste(2.3, 4.3, .26, .4); return s
@plan
def ischmiede(B):     # Eisenhütte: Meisterhaus in der Mitte, links die offene Esse, rechts Schmelzofen und Lager
    s = B(312, holz=TEER, stein=DUNKEL); y = mauern(s, -2.4, 2.9, -5.6, 4.6, 2.85, .32, vorn=(T(.453, w=1.2), F(.13, laden=0, w=.42), F(.84, laden=1)), hinten=(F(.5),), rechts=(F(.24, laden=2),), russ=.4); dach(s, -2.4, 2.9, -5.6, 4.6, y, 1.7, 'z', ug=.0, seile=(-2.6, 2.6)); [staffelgiebel(s, *seiten(-2.4, 2.9, -5.6, 4.6)[k], y, 1.7, 4, .5) for k in 'vh']; plattenfenster(s, (.25, 3.75, 4.68), Z, .5, .46, 0); wehrschlot(s, 1.3, -2.4, 3.6, 5.9, .46); strebe(s, (2.6, 4.6), Z, .6, .8, .3, 2.2)
    a, b, c, d = -7.7, -2.4, -6.4, 1.9          # offene Esse links
    zug(s, _zug([(b, c), (a, c), (a, -1.2)]), -2.2, 0, STEIN, None, aus=.24); zug(s, _zug([(b, c), (a, c), (a, -1.2)]), 0, 3.6, STEIN, None, .24, tonf=russton(s, 3.6, .5), rau=.02); zug(s, _zug([(a + .5, -1.2), (a + .5, c + .5), (b, c + .5)]), 0, 3.6, STEIN, (.8, .78, .78), tonf=russton(s, 3.6, .5)); s.feld([(a - .02, 0, -1.2), (a + .5, 0, -1.2), (a + .5, 3.6, -1.2), (a - .02, 3.6, -1.2)], STEIN, .5, None, Z)
    pfeilerbau(s, a + .2, d - .2, 2.4, .32, .14); pfeilerbau(s, -4.9, d - .2, 2.4, .32, .14); s.balken((a - .1, 2.72, d - .2), (b, 2.72, d - .2), .28, .28); [s.balken((x, 2.72, d - .2), (x, 3.45, -1.0), .2, .2, X) for x in (a + .25,)]; pultdach(s, (a - .35, c - .15), (b + .05, c - .15), Z, 4.55, 8.75, 1.62, SCHIEFER, dick=.14, sp=6)
    s.feld([(b, 3.6, c), (a, 3.6, c), (a, 4.53, c), (b, 4.53, c)], STEIN, .6, (.8, .78, .78), NZ); s.feld([(a, 3.5, c), (a, 3.5, d - 1.0), (a, 3.10, d - 1.0), (a, 4.53, c)], STEIN, .6, (.8, .78, .78), NX); e = esse(s, -5.3, -5.0, Z, .85, b=1.35); wehrschlot(s, e[0], e[2], 3.6, 6.35, .55, .7, True); amboss(s, -4.4, -2.0, .5); amboss(s, -6.2, -1.6, -.3); trog(s, -3.1, -2.6, Z, .9); gestell(s, (a + .52, 2.2, -4.0), (a + .52, 2.2, -2.0), X); barren(s, -3.2, .4, 1.57, 3); s.fass(-3.0, -5.3, .85, .33); haufen(s, -7.0, -3.9, .5, .4, (.16, .15, .16)); s.laterne((-4.9, 2.2, d + .16), Z)
    x, z = 5.6, -1.6          # runder Schmelzofen
    zug(s, kreis(s, x, z, 1.5), -2.2, 0, STEIN, None, aus=.75); zug(s, kreis(s, x, z, 1.15), 0, 4.6, STEIN, (.9, .82, .78), 1.10, tonf=russton(s, 4.6, .6), rau=.03, nv=12); [zug(s, kreis(s, x, z, 1.15), q, q + .16, LEINEN, np.array(EISEN) * 1.1, aus=1.10 * (1 - (q + .08) / 4.6) ** 1.25 + .035, nv=1) for q in (.95, 2.0, 3.1, 4.1)]; zug(s, kreis(s, x, z, 1.2), 4.55, 4.85, STEIN, None, aus=.08, nv=1); ring(s, x, z, .72, 1.28, 4.85, STEIN, None); ring(s, x, z, 0, .74, 4.78, LEINEN, (.45, .09, .02)); s.T[0][-1][6][:] = 4.0
    n = v3(0, 0, 1); m = v3(x, .1, z + 2.12); rahmen(s, m, n, .95, 1.15, .24, .26, STEIN, (1.1, 1.0, .95), innen=-.3); bogenfeld(s, m + n * .06, n, .95, 1.15, LEINEN, ton=(.45, .09, .02), leucht=4.0); [s.balken(m + n * .22 + v3(k, 0, 0), m + n * .22 + v3(k, 1.0, 0), .04, .04, Z, LEINEN, EISEN, 0) for k in (-.3, -.1, .1, .3)]
    haufen(s, 7.4, 1.9, .95, .7, (.62, .42, .32)); haufen(s, 7.0, -4.8, 1.0, .75, (.17, .16, .17)); mauerchen(s, (8.2, -6.0), (8.2, 3.2), 1.25, .45, EINS, None, bild=STEIN); mauerchen(s, (3.1, -6.0), (8.4, -6.0), 1.25, .45, EINS, None, bild=STEIN); s.balken((3.9, -.5, 1.6), (3.9, 3.9, 1.6), .22, .22, Z); s.balken((3.9, 3.6, 1.6), (6.1, 3.9, .7), .18, .2); s.balken((3.9, 2.4, 1.6), (4.9, 3.7, 1.2), .12, .12, Z); s.rund((5.9, 3.8, .8), (5.9, 1.7, .8), .025, n=5, bild=LEINEN, ton=EISEN); s.dreh(lambda u, v: np.stack([5.9 + np.cos(u * math.tau) * .3 * (.7 + .4 * v), 1.2 + v * .5, .8 + np.sin(u * math.tau) * .3 * (.7 + .4 * v)], -1), 12, 2, LEINEN, EISEN, (5.9, .8), None)
    barren(s, 4.3, 3.4, .2, 4); s.kiste(5.4, 3.9, .34, .2); s.kiste(5.35, 3.9, .26, .5, .68); s.fass(6.4, 3.8); s.fass(-1.9, 5.5, .85, .3); feuerschale(s, 2.0, 6.0, 0, .9, .36); feuerschale(s, -3.4, 4.6, 0, .9, .36); s.holzstoss((-7.2, 0, 2.6), X, Z, 2.4, 1.1); s.schild((1.35, 3.1, 4.9), Z, (.5, .2, .1)); return s
def _zug(P): return np.concatenate([[P[0]]] + [np.linspace(a, b, max(2, round(math.dist(a, b) / 1.0)) + 1)[1:] for a, b in zip(P[:-1], P[1:])])
@plan
def imarkt(B):        # Markthalle auf Steinpfeilern, ringsum offen
    s = B(313, holz=TEER, stein=GRAU); X0, X1 = -3.1, 3.1; Zs = (-4.8, -1.6, 1.6, 4.8)
    for x in (X0, X1):
        for z in Zs: pfeilerbau(s, x, z, 2.55, .32, .14); [s.balken((x, 2.15, z + k * .35), (x, 2.75, z + k * .95), .14, .14, X) for k in (-1, 1) if -5 < z + k * .95 < 5]; s.balken((x - np.sign(x) * .35, 2.15, z), (x - np.sign(x) * .95, 2.75, z), .14, .14, Z)
        s.balken((x, 2.80, -5.1), (x, 2.80, 5.1), .26, .28)
    [s.balken((X0 - .2, 2.95, z), (X1 + .2, 2.95, z), .22, .24) for z in Zs]; walmdach(s, (0, 0), 10.0, 6.6, 3.02, 2.35, 'z', .45, SCHIEFER, EINS, 10, .13); dachsteine(s, (0, 0), 10.0, 6.6, 3.02, 2.35, 'z', 8); s.quader((0, 5.60, 0), X, O, (.3, .12, .5), STEIN, None, .05); s.quader((0, -.05, 0), X, O, (2.65, .12, 5.0), STEIN, (.95, .93, .9), .03)
    E = [(.34, .34, .38), (.55, .30, .16), (.62, .52, .34), (.42, .40, .44)]; stand(s, -1.95, -3.2, 1.57, 2.4, waren=E); stand(s, 1.95, -3.2, -1.57, 2.4, waren=E); stand(s, -1.95, .0, 1.57, 2.2); barren(s, 1.9, -.1, 1.57, 3); s.kiste(2.0, 1.0, .32, .1); s.fass(-2.0, 2.6, .9, .33); s.fass(-2.1, 3.4, .85, .3); s.sack(2.1, 3.2); s.sack(2.0, 3.7, 0, .5); feuerschale(s, -2.6, 5.75, 0, .9, .36); feuerschale(s, 2.6, 5.75, 0, .9, .36)
    [s.banner((x, 2.62, 5.24), Z, FARBEN[0], .6, 1.35) for x in (X0, X1)]; [s.laterne((0, 2.86, z + .1), Z) for z in (-1.6, 4.8)]; return s
@plan
def kaserne(B):       # Wachhaus: geböschter Block, Zinnenkranz, zwei stumpfe Ecktürme
    s = B(314, holz=TEER, stein=GRAU); y = mauern(s, -6.0, 6.0, -6.6, 4.4, 5.0, .55, vorn=[F(k, y=.78, laden=2, w=.62, h=.72) for k in (.28, .5, .72)] + [F(.28, y=.36, laden=1), F(.72, y=.36, laden=1), A(.39, y=.6), A(.61, y=.6)], hinten=[F(k, y=.78, laden=2) for k in (.25, .75)] + [F(.5, y=.36, laden=0)], links=[F(k, y=.78, laden=2) for k in (.3, .7)] + [F(.5, y=.36, laden=1)], rechts=[F(k, y=.78, laden=2) for k in (.3, .7)] + [F(.5, y=.36, laden=1)], stein=4, russ=.3, eck=False)
    zug(s, rechteck(s, -6.0, 6.0, -6.6, 4.4, .05), y - .12, y + .12, STEIN, (1.15, 1.12, 1.08), aus=.14, nv=1); [zinnen(s, *seiten(-6.1, 6.1, -6.7, 4.5)[k], y + .1, .8) for k in 'vhlr']; deckel(s, rechteck(s, -5.9, 5.9, -6.5, 4.3, .05), y + .14, STEIN, (.85, .83, .82)); walmdach(s, (0, -1.1), 9.4, 8.4, y + .55, 2.35, 'x', .05, SCHIEFER, dick=.13); zug(s, rechteck(s, -4.7, 4.7, -5.3, 3.1, .05), y, y + .7, STEIN)
    for x in (-6.0, 6.0):          # Ecktürme vorn
        a, b, c, d = x - 1.45, x + 1.45, 2.3, 5.2; P = rechteck(s, a, b, c, d, .06); h = 6.6; zug(s, P, -3, 0, STEIN, None, aus=.45); zug(s, P, 0, h, STEIN, None, .45, rau=.02, tonf=russton(s, h, .3)); ecksteine(s, a, b, c, d, h, .45, hh=(.55, .75)); zug(s, P, h - .10, h + .12, STEIN, (1.15, 1.12, 1.08), aus=.16, nv=1); deckel(s, P, h + .14, STEIN, (.85, .83, .82), aus=0); [zinnen(s, *seiten(a - .1, b + .1, c - .1, d + .1)[k], h + .1, .5, .5, .36) for k in 'vhlr']; [plattenfenster(s, (x, q, d + .45 * (1 - q / h) ** 1.25), Z, .42, .75, 0) for q in (2.6, 5.2)]; plattenfenster(s, (x + np.sign(x) * (1.45 + .06), 5.2, (c + d) / 2), (np.sign(x), 0, 0), .42, .75, 0); feuerschale(s, x, (c + d) / 2, h + .1, 1.0, .42)
    m = v3(0, .34, 4.86); wehrtuer(s, m, Z, 1.9, 2.35, 2, False, 1.1, True); [s.laterne((k, 2.75, 4.74), Z) for k in (-1.75, 1.75)]; [s.banner((k, 4.72, 4.52), Z, FARBEN[0], .75, 1.9) for k in (-1.32, 1.32)]; [strebe(s, (k, -6.6), NZ, .8, 1.25, .5, 3.6, -3) for k in (-3.0, 3.0)]; wehrschlot(s, 2.6, -3.0, 6.6, 8.7, .5)
    for k in (-1, 1):          # Waffenständer und Übungspuppen
        x = k * 3.5; s.balken((x - .8, .95, 5.9), (x + .8, .95, 5.9), .08, .08); [s.balken((x + j * .75, -.4, 5.9), (x + j * .75, 1.0, 5.9), .09, .09) for j in (-1, 1)]; [(s.balken((x + j * .28, 0, 6.12), (x + j * .28, 1.75, 5.84), .035, .035, ton=(1, .9, .8)), s.quader((x + j * .28, 1.88, 5.82), O, X, (.15, .045, .012), LEINEN, (.42, .42, .46), .008)) for j in (-2, -1, 0, 1, 2)]
    s.fass(-2.2, 5.9, .9, .32); s.kiste(2.0, 5.9, .32, .2); return s
@plan
def iturm(B):         # Sturmwarte: hoher geböschter Turm mit Hurde und Feuerkorb
    s = B(315, holz=TEER, stein=GRAU); a = 2.25; h = 8.6; P = rechteck(s, -a, a, -a, a, .07); zug(s, P, -5.0, 0, STEIN, None, aus=.75); zug(s, P, 0, h, STEIN, None, .75, rau=.03, tonf=russton(s, h, .25)); ecksteine(s, -a, a, -a, a, h, .75, hh=(.30, .46)); [findlinge(s, p, q, n, .5, h - .5, 12, .75, 1.05, None, (.5,)) for p, q, n in seiten(-a, a, -a, a).values()]; w = lambda y: .75 * (1 - y / h) ** 1.25
    wehrtuer(s, (0, .34, a + w(.9)), Z, 1.05, 2.0, 2)
    for i, (p, q, n) in enumerate(seiten(-a, a, -a, a).values()):
        n = np.asarray(n, float); [plattenfenster(s, n * (a + w(k)) + O * k, n, .40, .8, 0) for k in ((4.3, 6.9) if i in (0, 1) else (3.4, 6.0))]; [anker(s, n * (a + w(5.4)) + quer(n) * k + O * 5.4, n, .32) for k in (-1.3, 1.3)]
    [strebe(s, (k * (a - .2), a), Z, .7, 1.35, .45, 3.3, -5) for k in (-1, 1)]; [strebe(s, (k * (a - .2), -a), NZ, .7, 1.35, .45, 3.3, -5) for k in (-1, 1)]; b = 2.85
    for p, q, n in seiten(-b, b, -b, b).values():          # auskragende Hurde aus geteerten Bohlen
        N = np.asarray(n, float); [s.balken(N * (a - .1) + quer(n) * k + O * (h - .95), N * (b + .02) + quer(n) * k + O * (h - .02), .2, .2, quer(n)) for k in (-1.9, -.65, .65, 1.9)]; s.fachwerk(p, q, n, h, 1.75, 4, oeff=[(.27, 'f', dict(w=.55, h=.42, laden=0, y=.66)), (.73, 'f', dict(w=.55, h=.42, laden=0, y=.66))], riegel=(), streben=False, bild=BRETT, D=.2)
    s.feld([(-b, h, -b), (b, h, -b), (b, h, b), (-b, h, b)], BRETT, 1.5, (.5, .5, .5), -O); y = h + 1.75; [zinnen(s, *seiten(-b - .05, b + .05, -b - .05, b + .05)[k], y, .60, .55, .40, brust=.40) for k in 'vhlr']; s.quader((0, y - .02, 0), X, O, (b, .06, b), STEIN, (.85, .83, .82), .02)
    [pfeilerbau_oben(s, i * 1.45, k * 1.45, y, 1.55) for i in (-1, 1) for k in (-1, 1)]; walmdach(s, (0, 0), 3.5, 3.5, y + 1.62, 1.25, 'x', .35, SCHIEFER, EINS, 0, .13); feuerschale(s, 0, 0, y + .05, .75, .55); s.fass(2.6, 3.9, .9, .33); s.kiste(-2.5, 4.0, .34, .2); s.kiste(-2.45, 4.0, .26, .5, .68); return s
def pfeilerbau_oben(s, x, z, y, h): s.balken((x, y, z), (x, y + h, z), .3, .3, Z, STEIN, (1.0, .98, .96)); s.quader((x, y + h - .02, z), X, O, (.24, .07, .24), STEIN, None, .02)
