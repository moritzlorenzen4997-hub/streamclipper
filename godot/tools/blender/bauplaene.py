"""Baupläne: je Gebäude eine Funktion, die ein Bau-Objekt füllt. Grundriss und Tür passen zu den Orten in welt.json."""
import math
CREME, OCKER, ROSE, KALK, LEHM = (1, .97, .90), (1.0, .86, .62), (1.0, .84, .74), (1.05, 1.05, 1.02), (.86, .70, .52)
DUNKEL, WARM, GRAU, ROT = (.66, .60, .55), (1.0, .92, .82), (.92, .94, .96), (.98, .66, .50)
F, T = (lambda t, **k: (t, 'f', k)), (lambda t, **k: (t, 't', k)); PLAENE = {}
def plan(f): PLAENE[f.__name__] = f; return f
X, Z, NX, NZ = (1, 0, 0), (0, 0, 1), (-1, 0, 0), (0, 0, -1)
@plan
def ghaus_0(B):       # Traufe vorn, Brennholz und Bank
    s = B(100, CREME, DUNKEL); s.haus(-3.5, 3.5, -2.7, 2.85, 2.15, 2.35, vorn=(F(.20, blumen=True), T(.50), F(.80, blumen=True)), hinten=(F(.3), F(.72)), links=(F(.5),), rechts=(F(.5),)); s.schlot(2.0, -.9, 2.6, 5.6); s.holzstoss((3.62, 0, -2.2), Z, X, 2.0, 1.15); s.bank((-2.1, 0, 3.0), X, Z); s.fass(2.9, 3.35); return s
@plan
def ghaus_1(B):       # Giebel vorn, hoch
    s = B(101, OCKER, WARM); s.haus(-3.1, 3.1, -3.7, 3.45, 2.2, 2.9, 'z', vorn=(F(.17), T(.5), F(.83)), hinten=(F(.5),), links=(F(.25), F(.7)), rechts=(F(.3), F(.75))); s.schlot(-1.5, -1.6, 2.6, 6.1); s.fass(-2.7, 3.95); s.fass(-3.5, 3.6, .8, .29); s.kiste(2.7, 3.95); return s
@plan
def ghaus_2(B):       # Giebel vorn mit Vordach
    s = B(102, KALK, DUNKEL, (.92, .90, .86)); s.haus(-3.2, 3.2, -3.6, 3.2, 2.25, 2.8, 'z', vorn=(F(.18), T(.5, licht=False), F(.82)), hinten=(F(.5),), links=(F(.3), F(.72)), rechts=(F(.5),)); s.vordach((-1.25, 3.2), (1.25, 3.2), Z, 2.72, 1.35, .42); s.schlot(1.6, -1.8, 2.6, 6.0); s.laterne((1.0, 2.1, 3.3), Z); s.bank((-2.3, 0, 3.35), X, Z, 1.2); s.holzstoss((-3.3, 0, 1.2), NZ, NX, 2.4, 1.2); return s
@plan
def ghaus_3(B):       # breit, Anbau rechts
    s = B(103, ROSE, WARM); s.haus(-3.9, 2.0, -2.7, 2.85, 2.2, 2.45, vorn=(F(.20), T(.55), F(.86)), hinten=(F(.3), F(.7)), links=(F(.5, blumen=True),)); s.haus(1.9, 3.9, -2.2, 2.0, 1.75, 1.35, 'z', .42, vorn=(F(.5, laden=0, w=.6, h=.6),), giebelf=(0, 0), ug=.25, ue=.35, ohne='l'); s.schlot(-2.3, -.8, 2.6, 5.7); s.fass(3.0, 2.75); s.kiste(2.2, 2.8, .28, .1); s.bank((-2.9, 0, 3.0), X, Z, 1.3); return s
@plan
def ghaus_4(B):       # klein und schief, Lehm
    s = B(104, LEHM, GRAU, (.84, .82, .78)); s.haus(-3.2, 3.2, -2.5, 2.8, 1.95, 2.55, vorn=(F(.18), T(.46)), hinten=(F(.5),), links=(F(.5),), rechts=(F(.5),)); s.vordach((.9, 2.8), (3.3, 2.8), Z, 2.25, 1.3, .35); s.holzstoss((1.1, 0, 2.95), X, Z, 1.9, 1.0); s.schlot(-1.9, -.7, 2.4, 5.3); s.fass(-2.8, 3.3); return s
@plan
def ghaus_5(B):       # Giebel vorn, Anbau links
    s = B(105, CREME, ROT); s.haus(-2.3, 3.7, -3.4, 3.3, 2.25, 2.75, 'z', vorn=(F(.18, blumen=True), T(.5), F(.82, blumen=True)), hinten=(F(.5),), rechts=(F(.3), F(.72))); s.haus(-4.3, -2.2, -2.6, 1.5, 1.8, 1.3, 'z', .42, vorn=(F(.5, laden=0, w=.6, h=.6),), giebelf=(0, 0), ug=.25, ue=.35, ohne='r'); s.schlot(2.2, -1.7, 2.6, 5.9); s.fass(-3.0, 2.2); s.fass(-3.75, 2.15, .8, .3); return s
@plan
def ghaus_6(B):       # Obergeschoss kragt aus
    s = B(106, KALK, DUNKEL); s.haus(-2.4, 3.3, -3.1, 3.0, 2.15, 2.0, 'z', vorn=(F(.17), T(.5), F(.83)), hinten=(F(.5),), links=(F(.5),), rechts=(F(.5),), dach=None, giebelf=(0, 0)); s.haus(-2.65, 3.55, -3.3, 3.4, 1.6, 2.2, 'z', 0, vorn=(F(.28, y=.56, blumen=True), F(.72, y=.56, blumen=True)), hinten=(F(.5, y=.56),), links=(F(.3, y=.56), F(.7, y=.56)), rechts=(F(.5, y=.56),), sock=False, y=2.5, riegel=(.30,), ue=.4); s.schlot(-1.4, -1.6, 4.3, 7.0); s.fass(-2.0, 3.5); s.kiste(2.9, 3.55); return s
@plan
def ghaus_7(B):       # lang, Traufe vorn, zwei Fenster je Seite
    s = B(107, OCKER, DUNKEL, (1.05, 1.0, .92)); s.haus(-4.0, 4.0, -2.6, 3.0, 2.15, 2.5, vorn=(F(.12), F(.32), T(.56), F(.83, blumen=True)), hinten=(F(.25), F(.7)), links=(F(.5),), rechts=(F(.5),)); s.schlot(-2.6, -.7, 2.6, 5.8); s.schlot(2.6, -.7, 2.6, 5.6, .36); s.bank((2.4, 0, 3.15), X, Z); s.fass(-3.4, 3.5); return s
@plan
def ghaus_8(B):       # Steinsockel bis zur Brust
    s = B(108, CREME, WARM, (.95, .92, .85), (1.08, 1.02, .92)); s.haus(-2.6, 3.5, -3.3, 3.3, 1.9, 2.8, 'z', 1.0, vorn=(F(.18, y=.55, h=.7), T(.5, ab=-.62), F(.82, y=.55, h=.7)), hinten=(F(.5, y=.55, h=.7),), links=(F(.35, y=.55, h=.7),), rechts=(F(.3, y=.55, h=.7), F(.7, y=.55, h=.7)), riegel=(.30,)); s.vordach((-3.9, 1.4), (-2.6, 1.4), Z, 2.3, .01, .01, 0) if 0 else None; s.holzstoss((-2.75, 0, 2.6), NZ, NX, 3.0, 1.3); s.schlot(2.0, -1.5, 2.8, 6.2); s.fass(2.9, 3.85); return s
@plan
def ghaus_9(B):       # schmal und hoch
    s = B(109, ROSE, DUNKEL); s.haus(-2.7, 2.7, -3.4, 3.3, 2.35, 3.0, 'z', vorn=(F(.17, w=.6), T(.5), F(.83, w=.6)), hinten=(F(.5),), links=(F(.3), F(.7)), rechts=(F(.3, blumen=True), F(.7, blumen=True))); s.schlot(1.3, -1.7, 2.8, 6.3); s.fass(-2.4, 3.8, .85, .31); s.kiste(2.3, 3.85, .27); return s
@plan
def ghaus_10(B):      # Traufe vorn mit Laube
    s = B(110, LEHM, WARM); s.haus(-3.6, 3.6, -2.7, 2.2, 2.2, 2.4, vorn=(F(.18), T(.5), F(.82)), hinten=(F(.3), F(.7)), links=(F(.5),), rechts=(F(.5),), ue=.35); s.vordach((-3.6, 2.2), (3.6, 2.2), Z, 2.45, 1.25, .30, 4, 4 + 0); s.schlot(-2.0, -.8, 2.6, 5.6); s.bank((-2.2, 0, 2.35), X, Z); s.holzstoss((1.5, 0, 2.35), X, Z, 1.8, .9); return s
@plan
def langhaus(B):      # kleines Giebelhaus, 82 mal in der Welt
    s = B(120, CREME, DUNKEL); s.haus(-2.25, 2.25, -3.7, 3.0, 2.2, 2.5, 'z', .62, vorn=(F(.17, w=.5, h=.7), T(.5, stufen=3), F(.83, w=.5, h=.7)), hinten=(F(.5),), links=(F(.3), F(.7)), rechts=(F(.3), F(.7)), ue=.4, ug=.40); s.schlot(1.0, -1.9, 2.8, 5.9, .36); s.fass(-1.9, 3.55, .8, .28); return s
R4 = ((0, 1), (1, 0), (0, -1), (-1, 0))
@plan
def halle(B):         # Gemeindehalle: steinernes Erdgeschoss, ausladendes Fachwerk, Schindeldach mit Glockenstuhl
    s = B(130, CREME, DUNKEL, stein=(1.10, 1.03, .94)); a, b, c, d = -6.2, 6.2, -7.8, 6.2; ec = (((a, d), (b, d), Z), ((b, c), (a, c), NZ), ((a, c), (a, d), NX), ((b, d), (b, c), X))
    for p, q, n in ec: s.sockel(p, q, n, 3.0)
    s.tor((0, .32, d + .06), Z, 2.3, 2.45); [s.quader((0, .16 - .5 * 0 - i * .10, d + .55 + i * .42), X, (0, 1, 0), (1.9 + i * .3, .16, .5), 3, s.zufall(.06) * 1.1, .03, .01) for i in range(2)]
    for x in (-4.3, -2.6, 2.6, 4.3): s.fenster((x, 1.95, d + .10), Z, .72, 1.05, 0)
    for z in (-6.0, -3.2, -.4, 2.4, 4.8): s.fenster((b + .10, 1.95, z), X, .72, 1.05, 0); s.fenster((a - .10, 1.95, z), NX, .72, 1.05, 0)
    y = s.haus(a - .35, b + .35, c - .3, d + .45, 2.2, 4.6, 'z', 0, vorn=(F(.12, y=.56, blumen=True), F(.32, y=.56), F(.5, y=.56, w=1.0, h=1.05), F(.68, y=.56), F(.88, y=.56, blumen=True)), hinten=(F(.25, y=.56), F(.75, y=.56)), links=(F(.15, y=.56), F(.4, y=.56), F(.65, y=.56), F(.88, y=.56)), rechts=(F(.15, y=.56), F(.4, y=.56), F(.65, y=.56), F(.88, y=.56)), dach='schindel', sock=False, y=3.0, riegel=(.30,), ue=.6, ug=.6, laden=1)
    for x in (-5.4, -3.5, -1.6, 1.6, 3.5, 5.4): s.balken((x, 2.35, d + .05), (x, 2.98, d + .55), .14, .16, Z)
    s.vordach((-1.9, d + .1), (1.9, d + .1), Z, 3.0, 1.9, .38); s.laterne((-1.55, 2.5, d + .1), Z); s.laterne((1.55, 2.5, d + .1), Z); s.banner((-3.45, 4.95, d + .5), Z, (.42, .10, .09)); s.banner((3.45, 4.95, d + .5), Z, (.42, .10, .09))
    t = 9.35; zz = 2.6
    for x in (-1, 1):
        for z in (-1, 1): s.balken((x * .72, t - .9, zz + z * .72), (x * .72, t + 1.5, zz + z * .72), .16, .16, Z); s.balken((x * .72, t + 1.0, zz + z * .72), (x * .3, t + 1.45, zz + z * .72), .09, .09, Z)
    s.quader((0, t + .02, zz), X, (0, 1, 0), (.92, .06, .92), 4); s.zeltdach((0, zz), 1.6, t + 1.55, 1.7, .32); s.rund((0, t + .62, zz), (0, t + 1.05, zz), .30, .16, 10, 7, (.62, .42, .16)); s.schlot(-3.3, -3.8, 6.6, 10.4, .5); s.bank((-4.6, 0, d + .2), X, Z); s.bank((3.1, 0, d + .2), X, Z); return s
@plan
def taverne(B):       # Wirtshaus: zwei Geschosse, vorspringender Eingang, Schankgarten
    s = B(131, OCKER, DUNKEL, (.98, .94, .86)); s.haus(-6.0, 6.0, -5.6, 1.6, 2.3, 2, 'x', .5, vorn=(F(.10), F(.26), F(.76), F(.91)), hinten=(F(.12), F(.35), F(.62), F(.88)), links=(F(.3), F(.7)), rechts=(F(.3), F(.7)), dach=None, giebelf=(0, 0)); s.haus(-6.25, 6.25, -5.85, 1.9, 1.95, 3.0, 'x', 0, vorn=(F(.10, y=.56, blumen=True), F(.26, y=.56, blumen=True), F(.75, y=.56, blumen=True), F(.90, y=.56, blumen=True)), hinten=(F(.2, y=.56), F(.5, y=.56), F(.8, y=.56)), links=(F(.3, y=.56), F(.7, y=.56)), rechts=(F(.3, y=.56), F(.7, y=.56)), sock=False, y=2.8, riegel=(.30,))
    s.haus(-2.2, 2.2, 1.5, 4.9, 2.3, 1.6, 'z', .5, vorn=(F(.16, w=.6), T(.5, w=1.15, h=2.1), F(.84, w=.6)), links=(F(.5),), rechts=(F(.5),), dach=None, giebelf=(0, 0), ohne='h'); s.haus(-2.45, 2.45, .4, 5.25, 1.95, 2.45, 'z', 0, vorn=(F(.27, y=.56, blumen=True), F(.73, y=.56, blumen=True)), links=(F(.75, y=.56, laden=0),), rechts=(F(.75, y=.56, laden=0),), sock=False, y=2.8, riegel=(.30,), giebelf=(1, 0), ohne='h', ue=.45)
    s.schild((1.75, 3.35, 5.3), Z); s.laterne((-1.6, 2.35, 5.0), Z); s.schlot(-4.2, -2.4, 5.4, 9.0, .48); s.schlot(4.4, -2.4, 5.4, 8.7, .42); s.tisch(-4.6, 3.3, 0, 1.6); s.tisch(4.8, 3.9, 0, 1.6); s.tisch(-4.6, 6.0, 0, 1.6); s.zaun((-6.2, 2.2), (-6.2, 6.9)); s.zaun((6.2, 2.2), (6.2, 5.2)); s.fass(3.1, 2.3); s.fass(3.85, 2.25); s.fass(3.5, 2.3, .8, .30, .95); s.fass(5.4, 5.9); return s
@plan
def schmiede(B):      # Wohnhaus und offene Werkstatt mit Esse
    s = B(132, KALK, DUNKEL, stein=(.86, .84, .84)); s.haus(1.0, 6.2, -5.9, 4.6, 2.35, 2.75, 'z', .5, vorn=(F(.18), T(.52), F(.86)), hinten=(F(.5),), rechts=(F(.2), F(.5), F(.8)), links=()); a = (-6.2, -5.9); s.sockel((-6.2, -5.9), (-6.2, .6), NX, 1.25); s.sockel((1.0, -5.9), (-6.2, -5.9), NZ, 2.5); s.sockel((-6.0, .6), (-6.0, -5.7), X, 1.25, ecke=False); s.sockel((-6.0, -5.6), (1.0, -5.6), Z, 2.5, ecke=False)
    s.vordach((-6.4, -6.2), (1.0, -6.2), Z, 4.25, 7.2, 1.35, 4); s.quader((-3.2, .45, -4.3), X, (0, 1, 0), (1.25, .75, .85), 3, (.8, .8, .8), .05, .02)
    s.quader((-3.2, 1.24, -4.2), X, (0, 1, 0), (.75, .05, .5), 7, (.10, .08, .07), .03); s.quader((-3.2, 1.30, -4.2), X, (0, 1, 0), (.55, .05, .34), 7, (1.2, .42, .10), .03); s.T[0][-1][6][:] = 4.0
    s.schlot(-3.2, -4.75, .8, 6.6, .62); [s.balken((-3.2 + x * 1.1, 1.2, -3.6), (-3.2 + x * 1.1, 2.3, -3.6), .16, .16, Z) for x in (-1, 1)]; s.balken((-4.5, 2.35, -3.6), (-1.9, 2.35, -3.6), .24, .24, Z); s.feld([(-4.4, 2.4, -3.55), (-2.0, 2.4, -3.55), (-2.6, 3.9, -4.3), (-3.8, 3.9, -4.3)], 3, .5, (.8, .8, .8), (0, .5, 1)); s.feld([(-4.4, 2.4, -4.6), (-4.4, 2.4, -3.55), (-3.8, 3.9, -4.3), (-3.8, 3.9, -4.6)], 3, .5, (.8, .8, .8), NX); s.feld([(-2.0, 2.4, -3.55), (-2.0, 2.4, -4.6), (-2.6, 3.9, -4.6), (-2.6, 3.9, -4.3)], 3, .5, (.8, .8, .8), X)
    s.rund((-2.4, -.2, -.9), (-2.4, .55, -.9), .32, .29, 10); s.quader((-2.4, .62, -.9), X, (0, 1, 0), (.16, .08, .13), 7, (.16, .16, .18), .02); s.quader((-2.4, .74, -.9), X, (0, 1, 0), (.36, .07, .11), 7, (.24, .24, .27), .025); s.rund((-2.04, .76, -.9), (-1.72, .79, -.9), .075, .015, 8, 7, (.24, .24, .27))
    s.fass(-.3, -1.2, .75, .36); s.quader((-5.2, .35, -1.6), Z, (0, 1, 0), (.9, .30, .32), 4, None, .02); s.quader((-5.2, .60, -1.6), Z, (0, 1, 0), (.82, .02, .25), 6, (.6, .8, .9), .005); s.holzstoss((-.9, 0, -5.3), X, Z, 1.7, 1.2); s.kiste(.4, 1.9); s.kiste(-5.6, 1.6, .3, .2); s.fass(5.6, 5.1); s.laterne((-.4, 2.6, 1.0), Z); s.bank((4.7, 0, 4.8), X, Z, 1.1)
    for i in range(5): s.balken((-5.95, .9, -4.9 + i * .5), (-5.95, 1.95, -4.9 + i * .5), .035, .035, X, ton=(.8, .7, .6)); s.quader((-5.93, 1.98, -4.9 + i * .5), Z, (0, 1, 0), (.12, .055, .03), 7, (.3, .3, .33), .01)
    return s
@plan
def markt(B):         # Kaufmannshaus und überdachte Marktstände
    s = B(133, ROSE, WARM); s.haus(-6.4, .2, -6.6, -1.2, 2.3, 2.6, 'x', .5, vorn=(F(.14, blumen=True), F(.34), T(.62), F(.88, blumen=True)), hinten=(F(.3), F(.7)), links=(F(.5),), rechts=(F(.5),)); s.schlot(-4.6, -4.4, 2.8, 6.4)
    x0, x1, z0, z1 = 1.3, 7.0, -3.2, 5.0; P = [(x, z) for x in (x0, x1) for z in (z0, (z0 + z1) / 2, z1)]
    for x, z in P: s.quader((x, .1, z), X, (0, 1, 0), (.24, .3, .24), 3, None, .04); s.balken((x, .3, z), (x, 2.9, z), .22, .22, Z); [s.balken((x, 2.1, z), (x, 2.8, z + k * .7), .13, .13, X) for k in (-1, 1) if z0 <= z + k * .7 <= z1]; s.balken((x, 2.1, z), (x + (.7 if x < 4 else -.7), 2.8, z), .13, .13, Z)
    for x in (x0, x1): s.balken((x, 2.9, z0 - .2), (x, 2.9, z1 + .2), .22, .22, (0, 1, 0))
    for z in (z0, (z0 + z1) / 2, z1): s.balken((x0 - .2, 2.9, z), (x1 + .2, 2.9, z), .2, .2, (0, 1, 0))
    s.giebel((x0, z1), (x1, z1), Z, 2.98, 2.3, False); s.giebel((x1, z0), (x0, z0), NZ, 2.98, 2.3, False); s.schindeldach(((x0 + x1) / 2, (z0 + z1) / 2), z1 - z0, x1 - x0, 3.0, 2.3, 'z', .5, .5)
    W = [(.62, .12, .08), (.75, .50, .10), (.28, .42, .10), (.45, .22, .42), (.72, .30, .08), (.80, .72, .48)]
    def stand(x, z, w, l=2.2):
        c, q = math.cos(w), math.sin(w); s.quader((x, .82, z), (c, 0, q), (0, 1, 0), (l / 2, .035, .45), 4, None, .012); [s.balken((x + c * k * (l / 2 - .15) - q * j * .36, 0, z + q * k * (l / 2 - .15) + c * j * .36), (x + c * k * (l / 2 - .15) - q * j * .36, .8, z + q * k * (l / 2 - .15) + c * j * .36), .09, .09, (c, 0, q)) for k in (-1, 1) for j in (-1, 1)]
        for i in range(4): k = -.75 + i * .5; s.korb(x + c * k - q * .05, z + q * k + c * .05, .86, W[(i + int(x * 3 + z)) % 6])
    stand(2.9, 4.2, 0); stand(5.5, 4.2, 0); stand(6.4, .9, 1.57); stand(3.4, -2.6, 0)
    s.markise((-5.9, 1.6), (-2.7, 1.6), Z, 2.55, 1.9, .5, (.55, .13, .10), (.86, .80, .66)); [s.balken((x, -.5, 1.6), (x, 2.55, 1.6), .09, .09, Z) for x in (-5.9, -2.7)]; stand(-4.3, 2.9, 0, 2.8); s.fass(-6.0, 4.4); s.sack(-2.2, 2.4); s.sack(-1.8, 2.8); s.sack(-2.3, 3.0); s.kiste(4.4, .4); s.kiste(4.5, .5, .24, .6, .64); s.fass(5.0, -2.5); s.sack(2.2, .5); s.laterne((1.3, 2.4, 5.1), Z); return s
@plan
def hof(B):           # Bauernhof: Wohnhaus links, Scheune rechts
    s = B(134, LEHM, WARM, (1.02, .98, .90)); s.haus(-6.2, .3, -4.4, .8, 2.1, 2.5, 'x', vorn=(F(.14, blumen=True), F(.36), T(.64)), hinten=(F(.3), F(.7)), links=(F(.5),), rechts=()); s.schlot(-4.4, -2.0, 2.6, 5.9); x0, x1, z0, z1 = .6, 6.4, -5.0, 4.7
    s.haus(x0, x1, z0, z1, 2.9, 2.9, 'z', .45, vorn=(), hinten=(F(.5, laden=0),), links=(), rechts=(F(.3, laden=0, y=.75, h=.6), F(.7, laden=0, y=.75, h=.6)), bild=4, giebelf=(0, 0)); s.tor((3.5, .05, z1 + .16), Z, 2.6, 2.7, .18); s.tuer((3.5, 3.95, z1 + .10), Z, .95, 1.2, 0, licht=False); s.balken((3.5, 6.05, z1 - .3), (3.5, 6.05, z1 + 1.1), .16, .18); s.rund((3.5, 5.95, z1 + .95), (3.5, 5.0, z1 + .95), .02, n=5, bild=7, ton=(.6, .5, .35))
    s.ballen(5.6, 5.3, 0, .1); s.ballen(5.5, 5.35, .64, -.1); s.ballen(4.9 + .9, 6.0, 0, 1.2); s.zaun((-6.4, 1.4), (-6.4, 5.4)); s.zaun((-6.4, 5.4), (-2.2, 5.4)); s.fass(-.2, 1.4); s.sack(-1.0, 1.35); s.sack(-.75, 1.75); s.holzstoss((-6.3, 0, -.2), NZ, NX, 0.0 + 2.6, 1.2) if 0 else s.holzstoss((-5.6, 0, .92), X, Z, 1.6, 1.0); s.laterne((1.6, 2.4, z1 + .1), Z); s.quader((-4.6, .3, 3.9), X, (0, 1, 0), (1.0, .28, .3), 4, None, .02); s.quader((-4.6, .54, 3.9), X, (0, 1, 0), (.92, .02, .22), 6, (.6, .8, .9), .005); return s
@plan
def lager(B):         # Lagerhaus aus Bohlen mit Ladebaum
    s = B(135, CREME, GRAU, stein=(1, .98, .94)); s.haus(-3.6, 3.6, -5.4, 4.0, 2.9, 3.0, 'z', .6, vorn=(), hinten=(F(.5, laden=0),), links=(F(.25, laden=0, y=.78, h=.5), F(.75, laden=0, y=.78, h=.5)), rechts=(F(.25, laden=0, y=.78, h=.5), F(.75, laden=0, y=.78, h=.5)), bild=4, giebelf=(0, 0), dach='schindel'); s.tor((0, .10, 4.16), Z, 2.4, 2.7); s.quader((0, -.1, 4.8), X, (0, 1, 0), (1.6, .2, .7), 3, None, .04); s.tuer((0, 3.95, 4.1), Z, 1.0, 1.25, 0, licht=False); s.balken((0, 6.0, 3.6), (0, 6.0, 5.6), .18, .2); s.rund((0, 5.9, 5.4), (0, 3.2, 5.4), .022, n=5, bild=7, ton=(.6, .5, .35)); s.sack(0, 5.4, 2.55, .75)
    s.kiste(-2.7, 4.8, .42, .1); s.kiste(-2.6, 4.75, .32, .3, .85); s.kiste(-3.6, 5.0, .3, -.2); s.fass(2.6, 4.7); s.fass(3.3, 4.6); s.fass(2.95, 5.25, .85, .3); s.sack(1.7, 4.7); s.laterne((1.75, 2.7, 4.1), Z); s.vordach((-3.6, -4.9), (-3.6, -.6), NX, 2.7, 1.3, .4, 3); s.holzstoss((-3.75, 0, -4.7), Z, NX, 3.8, 1.35); return s
@plan
def stall(B):         # Pferdestall: Boxen vorn offen, Heuboden darüber
    s = B(136, LEHM, WARM, (1.0, .96, .88)); x0, x1, z0, z1 = -6.4, 6.4, -5.4, 1.6; s.haus(x0, x1, z0, z1, 2.6, 3.0, 'x', .4, vorn=(), hinten=(F(.2, laden=0), F(.5, laden=0), F(.8, laden=0)), links=(F(.5, laden=0),), rechts=(F(.5, laden=0),), bild=4, giebelf=(0, 0)); o = (0, 1, 0)
    for i in range(4):
        x = -4.75 + i * 3.17 - (.0 if i < 2 else 0); s.quader((x, 1.75, z1 + .10), X, o, (.95, 1.18, .02), 7, (.035, .03, .028), .005); s.quader((x, .85, z1 + .17), X, o, (.92, .55, .035), 4, None, .012); s.balken((x - .85, .4, z1 + .22), (x + .85, 1.3, z1 + .22), .11, .04, Z); s.balken((x - .95, 1.40, z1 + .2), (x + .95, 1.40, z1 + .2), .12, .10, Z); [s.balken((x + k * 1.03, .3, z1 + .12), (x + k * 1.03, 3.0, z1 + .12), .19, .2, Z) for k in (-1, 1)]; s.balken((x - 1.15, 2.95, z1 + .12), (x + 1.15, 2.95, z1 + .12), .2, .2, Z)
    s.vordach((x0, z1 + .05), (x1, z1 + .05), Z, 3.35, 2.1, .55, 5); s.ballen(6.0, 4.5, 0, .1); s.ballen(5.95, 4.55, .64, -.15); s.ballen(5.0, 4.7, 0, 1.4); s.zaun((-6.5, 3.9), (-6.5, 6.6)); s.zaun((-6.5, 6.6), (-2.6, 6.6)); s.quader((-4.4, .3, 5.9), X, o, (1.1, .28, .32), 4, None, .02); s.quader((-4.4, .54, 5.9), X, o, (1.02, .02, .24), 6, (.6, .8, .9), .005); s.laterne((-1.6, 2.6, z1 + .15), Z); s.laterne((4.75, 2.6, z1 + .15), Z) if 0 else None; s.sack(3.2, 4.0) if 0 else None; s.fass(.0, 4.6, .8, .33) if 0 else None; return s
@plan
def turm(B):          # Wachturm: Bruchstein, oben Wehrgang aus Holz
    s = B(137, CREME, DUNKEL, stein=(1.02, .98, .90)); a = 1.95; h = 7.2
    for p, q, n in (((-a, a), (a, a), Z), ((a, -a), (-a, -a), NZ), ((-a, -a), (-a, a), NX), ((a, a), (a, -a), X)): s.sockel(p, q, n, h); s.fenster((n[0] * (a + .1), 4.6, n[2] * (a + .1)), n, .42, .85, 0)
    s.tuer((0, .32, a + .10), Z, .95, 2.0, 1); b = 2.35
    for i, n in enumerate((Z, X, NZ, NX)):
        q = (n[2], 0, -n[0])
        for k in (-1.5, -.5, .5, 1.5): s.balken((n[0] * a + q[0] * k, h - .75, n[2] * a + q[2] * k), (n[0] * (b + .05) + q[0] * k, h - .02, n[2] * (b + .05) + q[2] * k), .17, .17, q)
    s.haus(-b, b, -b, b, 1.05, .1, 'z', 0, sock=False, y=h, dach=None, giebelf=(), bild=4, riegel=(), streben=True) if 0 else [s.fachwerk(p, q, n, h, 1.1, 3, riegel=(), bild=4) for p, q, n in (((-b, b), (b, b), Z), ((b, -b), (-b, -b), NZ), ((-b, -b), (-b, b), NX), ((b, b), (b, -b), X))]
    s.quader((0, h + .02, 0), X, (0, 1, 0), (b, .08, b), 4, None, .02); [s.balken((x * b, h + 1.0, z * b), (x * b, h + 2.75, z * b), .2, .2, Z) for x in (-1, 1) for z in (-1, 1)]; [s.balken((x * b, h + 2.1, z * b), (x * (b - .55), h + 2.7, z * b), .12, .12, Z) for x in (-1, 1) for z in (-1, 1)]; [s.balken((x * b, h + 2.1, z * b), (x * b, h + 2.7, z * (b - .55)), .12, .12, X) for x in (-1, 1) for z in (-1, 1)]
    for k in (-1, 1): s.balken((-b - .15, h + 2.78, k * b), (b + .15, h + 2.78, k * b), .2, .2); s.balken((k * b, h + 2.78, -b - .15), (k * b, h + 2.78, b + .15), .2, .2)
    s.zeltdach((0, 0), 2 * b, h + 2.85, 2.9, .5); s.banner((1.35, h - .9, a + .05), Z, (.12, .20, .40), .6, 1.7) if 0 else s.banner((-1.3, h - 1.0, a + .06), Z, (.12, .20, .40), .6, 1.7); s.laterne((0, h + 2.55, b - .3), Z); s.fass(1.5, 2.55, .8, .3); return s
PLAENE.update(__import__('plaene_b').PLAENE)          # Blumenmeer
PLAENE.update(__import__('plaene_i').PLAENE)          # Tal der Naturgewalten
