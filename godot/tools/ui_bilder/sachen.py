"""Stoffe, Rüstung, Schmuck als gerenderte Bilder"""
import sys, os
from strahl import *
pi = np.pi
LEDER = C(.30, .155, .075); STAHL = C(.62, .64, .68); GOLD = C(.95, .66, .26); KUPFER = C(.85, .43, .25); SILBER = C(.86, .88, .92); DUNKEL = C(.13, .12, .16)
def fleck(a, b, s, k=.5, w=.12): return lambda p, n: mix(np.array(a, float), np.array(b, float), glatt(k - w, k + w, fbm(p, s, 4))[..., None])
def leder(c=LEDER, **x): return dict(c=lambda p, n: mix(c * .55, c * 1.35, fbm(p, 6, 4)[..., None]), r=.55, b=(.010, 24), **x)
def metall(c=STAHL, r=.28, **x): return dict(c=lambda p, n: c * mix(.72, 1.08, fbm(p, 7, 4))[..., None], m=1.0, r=lambda p, n: r + .22 * fbm(p, 13, 3), b=(.006, 18), **x)
def hammer(c=STAHL, r=.30, s=9.0, t=.012, **x): return dict(c=lambda p, n: c * mix(.72, 1.08, fbm(p, 7, 4))[..., None], m=1.0, r=lambda p, n: r + .2 * fbm(p, 13, 3), bf=lambda p: t * np.minimum(zellen(p, s)[0], .8) ** 2, **x)
def runen(farbe, s=5.5, w=.05, wo=None):
    """leuchtende Rillen aus Zellkanten"""
    def g(p, n): a, b = zellen(p, s, 9); k = glatt(w, w * .25, b - a) * (glatt(.42, .5, fbm(p, 2.2, 2)) if wo is None else wo(p)); return np.array(farbe, float) * k[..., None]
    return g
def spiegel(f): return lambda p: f(np.concatenate([np.abs(p[..., :1]), p[..., 1:]], -1))
X = {}
# ── Erze, Steine, Stoffe ──
def brocken(seed, r=.62, flach=.8): q = C(seed * 3.1, seed * 1.7, seed * 2.3); return lambda p: (ellip(r, r * flach, r * .9)(p) + (fbm(p + q, 1.6, 2) - .5) * .5 + (zellen(p + q, 2.6)[0] - .5) * .22) * .6
def erz(grund, ader, met, k=.56, r=.22): return dict(f=brocken(1), c=lambda p, n: mix(grund * mix(.6, 1.3, fbm(p, 6)[..., None]), ader, glatt(k - .04, k + .04, fbm(p + 5, 3.4, 4))[..., None]), m=lambda p, n: met * glatt(k - .04, k + .04, fbm(p + 5, 3.4, 4)), r=lambda p, n: mix(.92, r, glatt(k - .04, k + .04, fbm(p + 5, 3.4, 4))), b=(.09, 9))
X['eisen'] = [erz(C(.33, .19, .12), C(.62, .55, .50), 1, .52, .3)]
X['silber'] = [erz(C(.22, .24, .30), C(.90, .94, 1.0), 1, .49, .15)]
X['schwarz'] = [erz(C(.035, .03, .045), C(.34, .22, .50), 1, .50, .14)]
X['stern'] = [dict(erz(C(.10, .11, .20), C(1.0, .80, .42), 1, .54, .12), g=lambda p, n: C(1.0, .82, .45) * (glatt(.12, .03, zellen(p, 6.5)[0]) * 2.2)[..., None] + C(.12, .28, .8) * (glatt(.5, .8, fbm(p, 2.5)) * .8)[..., None])]
X['kohle'] = [dict(f=ver(lage(brocken(2, .42), (-.28, -.18, 0)), lage(brocken(3, .38), (.34, -.2, .1)), lage(brocken(5, .36), (.04, .28, -.05))), c=C(.022, .021, .025), r=lambda p, n: .22 + .5 * fbm(p, 5), b=(.07, 8))]
def stamm(t, l=.72, r=.2): return lage(zyl(r, l, .02), t, ('z', pi / 2))
def holzf(p, n): e = glatt(.6, .8, np.abs(n[..., 0]))[..., None]; return mix(C(.21, .13, .075) * mix(.5, 1.5, fbm(p * C(1, 7, 7), 2, 4)[..., None]), C(.70, .49, .28) * (.78 + .22 * np.sin(np.hypot((p[..., 1] + .22) % .44 - .22, p[..., 2] % .4 - .2) * 95)[..., None]), e)
X['holz'] = [dict(f=lage(ver(stamm((0, -.22, .22)), stamm((.05, -.22, -.21)), stamm((-.02, .16, 0))), (0, 0, 0), ('y', .55)), c=lambda p, n: holzf(p @ rot('y', .55), n @ rot('y', .55)), r=.88, b=(.035, 11)), dict(f=lage(ver(*[lage(lambda p: np.abs(ver(zyl(.225, .035), )(p)), (0, 0, 0))][:0] or [lage(ohne(kasten((.035, .43, .46), .02), kasten((.05, .40, .43), .02)), (.12, -.05, 0))]), (0, 0, 0), ('y', .55)), **leder(C(.24, .14, .07)))]
X['leder'] = [dict(f=lage(weich(.03, *[lambda p, k=k: np.abs(np.hypot(p[..., 1], p[..., 2]) - .07 - .088 * (np.arctan2(p[..., 2], p[..., 1]) / (2 * pi) + k)) - .026 for k in (0, 1, 2, 3)]), (0, .02, 0), ('y', .5)), **leder(C(.42, .22, .11)))]
_l = X['leder'][0]['f']; X['leder'][0]['f'] = schnitt(lambda p: _l(p) * .8, lage(zyl(.44, .72, .03), (0, .02, 0), ('z', pi / 2), ('y', .5))); X['leder'].append(dict(f=lage(ohne(zyl(.47, .05, .02), zyl(.42, .2)), (.0, .02, 0), ('z', pi / 2), ('y', .5)), **leder(C(.16, .09, .05))))
_s = [(np.cos(t) * (.46 + .05 * np.sin(t * 3.1)), .05 * np.sin(t * 2.3) + (t - 12) * .012, np.sin(t) * (.46 + .05 * np.sin(t * 3.1))) for t in np.linspace(0, 8 * pi, 90)]
X['sehne'] = [dict(f=lage(pfad(_s, .055), (0, 0, 0), ('x', .55)), c=lambda p, n: mix(C(.55, .43, .28), C(.86, .77, .60), fbm(p, 9)[..., None]), r=.45, b=(.03, 20), d=.3), dict(f=lage(kasten((.13, .22, .13), .05), (.46, 0, .0), ('x', .55)), **leder(C(.25, .12, .06)))]
_r = [(np.sin(t * 1.5) * .34 + .1 * np.cos(t * 4), t * .24 - .78, np.cos(t * 1.5) * .3) for t in np.linspace(0, 6.6, 46)]
def dorn(i): q = np.array(_r[i]); a = i * 2.1; return kapsel(q, q + C(np.cos(a) * .2, .1, np.sin(a) * .2), .045, .003)
X['ranke'] = [dict(f=weich(.03, pfad(_r, list(np.linspace(.115, .035, 46))), *[dorn(i) for i in range(3, 44, 4)]), c=fleck((.09, .20, .05), (.30, .42, .12), 5), r=.5, b=(.04, 10)), dict(f=ver(*[lage(ellip(.17, .035, .09), np.array(_r[i]) + C(.15 * s, .05, .05), ('z', .5 * s), ('y', i)) for i, s in ((10, 1), (22, -1), (33, 1), (41, -1))]), c=fleck((.16, .36, .07), (.42, .62, .18), 4), r=.45, d=.8, b=(.02, 14))]
def flasche(f, g, kork=True, form=None):
    pr = form or [(0, -.72), (.30, -.72), (.42, -.62), (.47, -.40), (.44, -.12), (.32, .08), (.17, .20), (.15, .48), (.20, .52), (.20, .58), (0, .58)]
    inn = [(a * .88, b * .93 - .01) for a, b in pr if b < .12]; inn.append((0, inn[-1][1])); t = [dict(f=dreh(inn, .0), c=f, r=.35, g=g, d=.6), dict(f=dreh(pr, .012), c=C(.55, .65, .7), r=.08, glas=.05)]
    return t + [dict(f=lage(zyl(.13, .16, .03), (0, .64, 0)), c=fleck((.35, .22, .12), (.62, .44, .26), 14), r=.9, b=(.04, 15)), dict(f=lage(ring(.165, .028), (0, .30, 0)), **leder(C(.4, .25, .12))), dict(f=lage(ring(.170, .028), (0, .245, 0)), **leder(C(.4, .25, .12)))]
def innen(a, b, s=2.4): return lambda p, n: np.array(a, float) * glatt(.30, .75, fbm(p * C(1, .6, 1) + C(0, 0, 3), s, 4))[..., None] + np.array(b, float) * glatt(-.75, .05, p[..., 1])[..., None]
X['trank'] = flasche(C(.55, .008, .012), innen((.42, .015, .01), (.12, .0, .005)))
X['essenz'] = flasche(C(.03, .22, .25), innen((.25, 1.25, 1.2), (.02, .28, .33), 3.2), form=[(0, -.72), (.22, -.72), (.30, -.66), (.30, .10), (.17, .22), (.15, .46), (.20, .50), (.20, .56), (0, .56)])
X['glut'] = [dict(f=brocken(4, .62, .9), c=fleck((.05, .03, .03), (.16, .07, .05), 6), r=.85, b=(.08, 8), g=lambda p, n: C(1.9, .50, .06) * (lambda a: glatt(.17, .02, a[1] - a[0]))(zellen(p + .05 * fbm(p, 6)[..., None], 3.0, 5))[..., None] * 1.4 + C(1.2, .25, .02) * glatt(.55, .75, fbm(p, 2.2))[..., None])]
def drusen(li): return ver(*[lage(kristall(h, r), (x, y, z), ('z', a), ('x', b)) for x, y, z, h, r, a, b in li])
_k = [(0, .08, 0, .62, .17, 0, 0), (-.27, -.12, .1, .45, .13, .42, .2), (.28, -.10, .06, .48, .13, -.40, .15), (.10, -.28, .28, .32, .11, -.2, .6), (-.10, -.25, -.25, .38, .11, .2, -.6), (-.46, -.35, 0, .28, .09, .8, 0), (.47, -.35, 0, .27, .09, -.8, 0)]
X['frost'] = [dict(f=drusen(_k), c=lambda p, n: mix(C(.16, .42, .72), C(.80, .94, 1.0), glatt(-.6, .7, p[..., 1] + .3 * fbm(p, 4))[..., None]), r=.10, d=1.2, g=lambda p, n: C(.05, .20, .38) * (1 - np.abs(n[..., 2:3])) + C(.15, .3, .4) * glatt(.6, .8, fbm(p, 6))[..., None])]
X['sturm'] = [dict(f=drusen([(0, .02, 0, .70, .20, .15, 0), (-.25, -.25, .12, .42, .13, .6, .2), (.27, -.28, .1, .40, .13, -.55, .1)]), c=C(.16, .10, .42), r=.12, d=.8, g=lambda p, n: C(.75, .85, 1.7) * (lambda a: glatt(.07, .01, a[1] - a[0]))(zellen(p + .18 * fbm(p, 5)[..., None], 2.6, 2))[..., None] * 1.6 + C(.10, .05, .35) * fbm(p, 3)[..., None])]
def strich(*s): return ver(*[kapsel((a, b, .2), (c, d, .2), .035) for a, b, c, d in s])
_ru = strich((-.02, -.42, -.02, .42), (-.02, .42, .24, .2), (.24, .2, -.02, .02), (-.02, .02, .24, -.2), (-.24, .1, -.02, .26))
X['rune'] = [dict(f=lambda p: np.maximum(ohne(beule(kasten((.46, .68, .17), .10), .12, 3), _ru)(p), -9) * .8, c=fleck((.20, .20, .23), (.42, .41, .42), 5), r=.85, b=(.05, 10), g=lambda p, n: C(.55, .22, 1.6) * glatt(.075, .0, _ru(p))[..., None] * 2.2)]
X['drache'] = [dict(f=lambda p: (weich(.12, lage(ellip(.40, .46, .32), (-.19, .10, 0), ('z', .45)), lage(ellip(.40, .46, .32), (.19, .10, 0), ('z', -.45)), lage(ellip(.24, .34, .22), (0, -.32, 0)))(p) + .05 * zellen(p, 4.2)[0]) * .75, c=fleck((.22, .01, .02), (.55, .05, .03), 5), r=.22, b=(.03, 9), g=lambda p, n: C(2.0, .42, .05) * (lambda a: glatt(.14, .01, a[1] - a[0]))(zellen(p, 4.2))[..., None] * 1.1 + C(.5, .03, .02) * glatt(.7, .0, np.linalg.norm(p, axis=-1))[..., None]), dict(f=weich(.04, kapsel((-.12, .45, 0), (-.20, .78, .02), .10, .085), kapsel((.10, .45, 0), (.26, .72, 0), .09, .07), kapsel((0, .45, -.1), (.02, .82, -.05), .08, .06)), **metall(C(.75, .45, .2), .3))]
X['fleisch'] = [dict(f=lage(weich(.12, ellip(.50, .40, .34), lage(ellip(.30, .24, .22), (.36, .20, 0), ('z', .5))), (-.14, -.10, 0)), c=lambda p, n: mix(mix(C(.40, .07, .05), C(.62, .16, .10), fbm(p, 5)[..., None]), C(.90, .72, .58), glatt(.60, .66, rausch(p * C(1.3, 5, 1.3), 1.8))[..., None]), r=.35, b=(.03, 8)), dict(f=lage(weich(.05, kapsel((.2, .1, 0), (.68, .52, 0), .075, .07), lage(kugel(.10), (.76, .52, .02)), lage(kugel(.095), (.68, .63, -.02))), (-.05, -.05, 0)), c=fleck((.72, .63, .48), (.93, .88, .76), 6), r=.5)]
X['fisch'] = [dict(f=lage(weich(.06, ellip(.60, .25, .13), lage(ellip(.2, .17, .05), (-.05, .20, 0), ('z', .3)), vieleck([(-.50, 0), (-.80, .27), (-.72, 0), (-.80, -.27)], .015, .02), lage(ellip(.12, .10, .05), (.05, -.22, 0), ('z', -.5))), (0, 0, 0), ('z', .45)), c=lambda p, n: mix(C(.80, .82, .80), C(.16, .27, .30), glatt(-.12, .18, (p @ rot('z', .45))[..., 1])[..., None]) * mix(.75, 1.1, fbm(p, 8)[..., None]), m=.35, r=.25, bf=lambda p: .022 * zellen(p * C(1, 1.2, .3), 11)[0]), dict(f=lage(kugel(.045), (.40, .24, .10)), c=C(.01, .01, .01), r=.05), dict(f=lage(ring(.05, .012), (.40, .24, .09), ('x', pi / 2)), **metall(GOLD, .3))]
_st = [[(0, -.75, 0), (-.05, -.3, 0), (-.18, .1, .05), (-.30, .42, .05)], [(0, -.75, 0), (.03, -.2, 0), (.05, .3, -.05), (.03, .62, 0)], [(0, -.75, 0), (.08, -.3, .03), (.25, .05, .05), (.42, .28, .08)]]
def bluete(t, r=.15): return ver(*[lage(ellip(.095, .03, .055), np.array(t) + r * .62 * C(np.cos(a), .12, np.sin(a)), ('z', .35), ('y', -a)) for a in np.arange(5) * 2 * pi / 5])
X['blume'] = [dict(f=ver(*[pfad(s, [.035, .03, .025, .02]) for s in _st]), c=C(.13, .27, .06), r=.6), dict(f=ver(*[lage(ellip(.21, .02, .085), t, ('z', a), ('y', b)) for t, a, b in (((-.23, -.15, .05), -.5, .3), ((.22, -.25, .05), .5, -.3), ((-.12, .15, .1), .7, 1), ((.17, .10, 0), .8, .4), ((-.2, -.45, .1), -.3, -.4), ((.18, -.5, .1), .3, .6))]), c=fleck((.12, .32, .06), (.36, .58, .14), 5), r=.45, d=.9, b=(.02, 14)), dict(f=ver(*[bluete(np.array(s[-1])) for s in _st]), c=fleck((.72, .26, .74), (1.0, .66, .95), 5), r=.55, d=.7), dict(f=ver(*[lage(kugel(.05), np.array(s[-1]) + C(0, .03, 0)) for s in _st]), c=C(1.0, .72, .12), r=.7, b=(.02, 30))]
X['muenze'] = [dict(f=ver(*[lage(ohne(zyl(.36, .045, .015), lage(ohne(zyl(.29, .02), zyl(.25, .1)), (0, .05, 0))), (x, y, z), ('x', a), ('z', b)) for x, y, z, a, b in ((-.12, -.42, 0, 0, 0), (-.08, -.31, .03, .02, 0), (-.15, -.20, 0, 0, .03), (-.10, -.09, .02, 0, 0), (.42, -.36, .3, .2, -.35), (.16, .22, .25, 1.15, -.3))]), **metall(C(1.0, .70, .24), .2))]
# ── Rüstung ──
def torso(dick=0.0):
    k = weich(.14, lage(ellip(.50, .46, .30), (0, .22, 0)), lage(ellip(.40, .45, .26), (0, -.30, 0)), spiegel(lage(ellip(.24, .17, .20), (.40, .46, 0), ('z', -.35))))
    return ohne(lambda p: k(p) - dick, lage(ellip(.23, .22, .4), (0, .80, .03)), spiegel(lage(ellip(.17, .27, .4), (.70, .18, 0))), halb((0, 1, 0), -.66))
guert = lambda y, r: lage(lambda p: np.maximum(np.abs(torso(r)(p + C(0, y, 0)) + .0) - .03, np.abs(p[..., 1]) - .065), (0, y, 0))
naht = lambda p: .02 * glatt(.03, .0, np.abs(p[..., 0])) - .012 * glatt(.02, 0, np.abs(np.abs(p[..., 0]) - .06)) * (np.sin(p[..., 1] * 60) > 0)
X['brust0'] = [dict(f=torso(), **{**leder(C(.36, .19, .09)), 'bf': naht}), dict(f=guert(-.36, .02), **leder(C(.14, .075, .04))), dict(f=lage(ohne(kasten((.10, .085, .03), .02), kasten((.06, .05, .1), .01)), (0, -.36, .33)), **metall(GOLD)), dict(f=ver(*[lage(kugel(.028), (s * .09, y, .325 - abs(y) * .05)) for s in (-1, 1) for y in (.38, .2, .02, -.14)]), **metall(GOLD, .3))]
platte = lambda p: -.030 * glatt(.10, .0, np.abs(p[..., 0])) - .02 * glatt(.03, 0, np.abs(p[..., 1] + .14 + .25 * p[..., 0] ** 2)) + .018 * glatt(.02, 0, np.abs(p[..., 1] + .19 + .25 * p[..., 0] ** 2))
def rand(d): return spiegel(lage(lambda p: np.hypot(np.hypot(p[..., 0] / .19, p[..., 1] / .29) * .22 - .22, np.abs(torso(d)(p + C(.70, .18, 0)))) - .03, (.70, .18, 0)))
schuppe = spiegel(ver(*[lage(ohne(ellip(.27, .13, .27), halb((0, 1, 0), -.02)), (.50 + i * .05, .52 - i * .10, 0), ('z', -.55)) for i in range(3)]))
X['brust2'] = [dict(f=torso(), **{**metall(C(.66, .69, .75), .2), 'bf': platte}), dict(f=schuppe, **metall(C(.60, .63, .70), .24)), dict(f=guert(-.40, .03), **leder(C(.20, .10, .05))), dict(f=lage(kasten((.09, .08, .03), .02), (0, -.40, .33)), **metall(GOLD))]
X['brust3'] = [dict(f=torso(), **{**metall(C(.20, .18, .27), .22), 'bf': platte}, g=runen((.75, .25, 1.9), 4.2, .06, lambda p: glatt(.05, .12, np.abs(p[..., 0])))), dict(f=schuppe, **metall(C(.24, .21, .32), .24)), dict(f=spiegel(lage(kristall(.17, .05), (.60, .72, 0), ('z', -.45))), **metall(GOLD, .25)), dict(f=guert(-.40, .03), **metall(GOLD, .3)), dict(f=lage(ellip(.10, .12, .06), (0, .16, .30)), c=C(.35, .08, .7), r=.06, g=C(.55, .15, 1.2))]
FI = ((-.215, .50, -.09), (-.075, .64, -.03), (.070, .66, .03), (.205, .56, .10))
def hand():
    f = [weich(.02, kapsel((x, .10, .02), (x + s * .5, .10 + (l - .1) * .55, .06), .083, .074), kapsel((x + s * .5, .10 + (l - .1) * .55, .06), (x + s, l, .02), .074, .060)) for x, l, s in FI]
    return weich(.03, ver(*f), weich(.06, ellip(.30, .30, .13), kapsel((-.20, -.12, .04), (-.43, .10, .12), .10, .078)), kapsel((-.43, .10, .12), (-.47, .32, .14), .078, .062))
def stulpe(o=.36, u=.27, y0=-.30, y1=-.78): return dreh([(0, y0), (u, y0), (o, y1), (o - .05, y1), (u - .06, y0 - .1), (0, y0 - .1)], .012)
def handschuh(a, b, extra=()): v = (0, .12, 0); return [dict(a, f=lage(hand(), v)), dict(b, f=lage(stulpe(), v))] + [dict(e, f=lage(e['f'], v)) for e in extra]
ringe = lambda p: .030 * np.minimum(zellen(p * C(1, 1.5, 1), 15)[0], .7)
knoechel = ver(*[lage(ellip(.080, .105, .055), (x, .10, .075)) for x, l, q in FI] + [lage(ellip(.074, .095, .055), (x + q * .55, .10 + (l - .1) * .55, .095)) for x, l, q in FI] + [lage(ellip(.062, .085, .05), (x + q * .95, l - .06, .055)) for x, l, q in FI])
rueck = lage(ellip(.28, .17, .07), (0, -.10, .09))
X['haende0'] = handschuh(leder(C(.40, .22, .11)), leder(C(.27, .14, .07)), [dict(f=lage(ring(.285, .028), (0, -.33, 0)), **leder(C(.13, .07, .04)))])
X['haende1'] = handschuh(leder(C(.22, .12, .07)), {**metall(C(.50, .52, .56), .35), 'bf': ringe}, [dict(f=rueck, **{**metall(C(.50, .52, .56), .35), 'bf': ringe}), dict(f=lage(ring(.37, .03), (0, -.76, 0)), **metall(GOLD, .3))])
X['haende2'] = handschuh(leder(C(.15, .09, .06)), metall(C(.66, .69, .75), .2), [dict(f=ver(knoechel, rueck), **metall(C(.66, .69, .75), .2)), dict(f=ver(lage(ring(.37, .028), (0, -.76, 0)), lage(ring(.29, .024), (0, -.33, 0))), **metall(GOLD, .28))])
X['haende3'] = handschuh(leder(C(.09, .07, .11)), dict(metall(C(.22, .19, .30), .2), g=runen((.75, .25, 1.9), 5, .07, lambda p: 1.0)), [dict(f=ver(knoechel, rueck), **metall(C(.24, .21, .33), .2)), dict(f=ver(lage(ring(.37, .03), (0, -.76, 0)), lage(ring(.29, .024), (0, -.33, 0))), **metall(GOLD, .28)), dict(f=lage(ellip(.08, .08, .05), (0, -.10, .16)), c=C(.35, .08, .7), r=.06, g=C(.55, .15, 1.2))])
def stiefel(): return ohne(weich(.12, dreh([(0, -.50), (.20, -.50), (.21, -.2), (.27, .30), (.29, .72), (0, .72)], .0), lage(ellip(.23, .20, .42), (0, -.52, .24)), lage(ellip(.20, .19, .20), (0, -.53, -.03))), halb((0, 1, 0), -.66), lage(zyl(.235, .3, .02), (0, .80, 0)))
sohle = lage(lambda p: np.maximum(weich(.1, ellip(.25, .3, .45), lage(ellip(.23, .3, .24), (0, 0, -.27)))(p), np.abs(p[..., 1]) - .045), (0, -.675, .23))
kappe = schnitt(lambda p: stiefel()(p) - .022, halb((0, .35, -1), -.42)); schiene = schnitt(lambda p: stiefel()(p) - .03, halb((0, 0, -1), -.03), lambda p: np.abs(p[..., 1] - .12) - .40 - .12 * glatt(.2, 0, np.abs(p[..., 0])))
def schuh(a, sohl, ex=()): return [dict(a, f=stiefel()), dict(sohl, f=sohle)] + list(ex)
riem = lambda y, r: lage(ohne(zyl(r, .045, .015), zyl(r - .06, .2)), (0, y, 0))
X['stiefel0'] = schuh({**leder(C(.38, .20, .10))}, leder(C(.10, .06, .04)), [dict(f=ver(riem(.60, .315), riem(.10, .265), riem(-.22, .235)), **leder(C(.17, .09, .05))), dict(f=lage(kasten((.05, .055, .03), .015), (0, .10, .265)), **metall(GOLD))])
X['stiefel1'] = schuh(leder(C(.27, .14, .08)), metall(C(.45, .45, .48), .4), [dict(f=kappe, **metall(C(.55, .57, .60), .3)), dict(f=ver(riem(.60, .315), riem(.10, .265)), **leder(C(.13, .07, .04))), dict(f=ver(*[lage(kugel(.032), (x, y, .27 - abs(x) * .3)) for x in (-.12, 0, .12) for y in (.36, -.06)]), **metall(C(.6, .6, .62), .3))])
X['stiefel2'] = schuh(leder(C(.14, .08, .05)), metall(C(.4, .4, .44), .4), [dict(f=ver(kappe, schiene), **{**metall(C(.66, .69, .75), .2), 'bf': lambda p: -.02 * glatt(.05, 0, np.abs(p[..., 0])) + .02 * glatt(.02, 0, np.abs((p[..., 2] * 7) % 1 - .5) * .14) * (p[..., 1] < -.4)}), dict(f=riem(.60, .325), **metall(GOLD, .28))])
X['stiefel3'] = schuh(leder(C(.09, .07, .11)), metall(C(.2, .18, .26), .4), [dict(f=ver(kappe, schiene), **metall(C(.24, .21, .33), .2), g=runen((.75, .25, 1.9), 5, .065, lambda p: 1.0)), dict(f=riem(.60, .325), **metall(GOLD, .28)), dict(f=lage(ellip(.07, .10, .05), (0, .36, .33)), c=C(.35, .08, .7), r=.06, g=C(.55, .15, 1.2))])
def reif(c, r=.09, **k): return dict(f=lage(ver(ring(.50, r)), (0, -.14, 0), ('x', pi / 2)), **metall(c, .18), **k)
def stein(c, g, y=.50, s=1.0): return dict(f=lage(schnitt(kristall(.16 * s, .20 * s, 8, .9), halb((0, 1, 0), .13 * s)), (0, y, 0)), c=np.array(c, float), r=.05, g=np.array(g, float), d=.6)
fass = lambda c, y=.42: dict(f=weich(.03, lage(zyl(.19, .06, .02), (0, y, 0)), *[kapsel((np.cos(a) * .19, y, np.sin(a) * .19), (np.cos(a) * .17, y + .19, np.sin(a) * .17), .032, .025) for a in np.arange(4) * pi / 2 + .5]), **metall(c, .2))
X['ring0'] = [dict(f=lage(ver(ring(.50, .085), lambda p: ring(.50, .03)(p - C(0, .085, 0)), lambda p: ring(.50, .03)(p + C(0, .085, 0))), (0, -.05, 0), ('x', pi / 2)), **metall(KUPFER, .25))]
X['ring1'] = [reif(SILBER, .075), fass(SILBER), stein((.05, .25, .65), (.02, .12, .35))]
X['ring2'] = [reif(GOLD, .095), dict(f=lage(weich(.03, zyl(.27, .055, .02), lage(ring(.25, .03), (0, .05, 0))), (0, .44, 0)), **{**metall(GOLD, .2), 'bf': lambda p: .035 * glatt(.03, 0, np.abs(np.hypot(p[..., 0], p[..., 2]) - .11)) + .035 * glatt(.03, 0, np.abs(p[..., 0])) * (np.hypot(p[..., 0], p[..., 2]) < .2)}), dict(f=spiegel(lage(ellip(.05, .12, .08), (.33, .28, 0), ('z', .7))), c=C(.6, .02, .03), r=.06, g=C(.25, .0, .0))]
X['ring3'] = [dict(reif(C(.26, .22, .36), .10), g=runen((.75, .25, 1.9), 6, .08, lambda p: 1.0)), fass(GOLD), stein((.35, .08, .75), (.60, .18, 1.4), .52, 1.15)]
def kette(c): return dict(f=ver(*[lage(ring(.052, .017), (x, .80 - .02 - .85 * (1 - (x / .50) ** 2) ** 1 * .55 if False else .15 + 1.9 * x * x + .02, 0), ('x', pi / 2 * (i % 2)), ('z', (1 if x > 0 else -1) * min(1.2, abs(x) * 3))) for i, x in enumerate(np.concatenate([-(np.linspace(.0, .42, 90) ** .5 * .9)[::9][::-1] * .95, (np.linspace(.0, .42, 90) ** .5 * .9)[::9][1:] * .95]))]), **metall(c, .25))
def schnur(c): return dict(f=pfad([(x, .10 + 1.9 * x * x, 0) for x in np.linspace(-.64, .64, 24)], .028), **c)
def haenger(f): return lage(f, (0, -.32, 0))
ose = lambda c: dict(f=lage(ring(.075, .024), (0, .10, 0), ('x', pi / 2)), **metall(c, .25))
X['amulett0'] = [schnur(leder(C(.25, .14, .07))), ose(KUPFER), dict(f=haenger(ohne(lage(zyl(.33, .045, .02), (0, 0, 0), ('x', pi / 2)), lage(ring(.24, .022), (0, 0, .05), ('x', pi / 2)), lage(ring(.10, .022), (0, 0, .05), ('x', pi / 2)))), **metall(KUPFER, .3))]
X['amulett1'] = [schnur(metall(SILBER, .3, )), ose(SILBER), dict(f=haenger(ohne(lage(zyl(.32, .06, .03), (0, 0, 0), ('x', pi / 2)), lage(zyl(.22, .1), (0, 0, .1), ('x', pi / 2)))), **metall(SILBER, .2)), dict(f=haenger(ellip(.22, .22, .11)), c=C(.03, .35, .28), r=.05, g=lambda p, n: C(.02, .22, .16) * fbm(p, 5)[..., None], d=.5)]
stern8 = [(np.sin(a) * r, np.cos(a) * r) for a, r in zip(np.arange(16) * pi / 8, [.42, .20] * 8)]
X['amulett2'] = [schnur(metall(GOLD, .3)), ose(GOLD), dict(f=haenger(vieleck(stern8, .06, .015, .7)), **metall(GOLD, .2)), dict(f=haenger(ellip(.14, .14, .12)), c=C(.6, .02, .04), r=.05, g=C(.28, .0, .01), d=.5)]
auge = lambda p: np.maximum(np.linalg.norm(p - C(0, -.30, 0), axis=-1) - .52, np.linalg.norm(p - C(0, .30, 0), axis=-1) - .52)
X['amulett3'] = [schnur(metall(GOLD, .3)), ose(GOLD), dict(f=haenger(weich(.02, lage(ring(.33, .045), (0, 0, 0), ('x', pi / 2)), *[lage(ellip(.05, .11, .04), (np.cos(a) * .38, np.sin(a) * .38, 0), ('z', a - pi / 2)) for a in np.arange(8) * pi / 4])), **metall(GOLD, .22)), dict(f=haenger(lambda p: np.maximum(auge(p), np.abs(p[..., 2]) - .06)), **metall(C(.24, .21, .33), .2)), dict(f=haenger(lage(kugel(.15), (0, 0, .02))), c=C(.30, .06, .65), r=.05, g=lambda p, n: C(.8, .25, 1.9) * glatt(.12, .15, np.hypot(p[..., 0], p[..., 1] + .32))[..., None] + C(.35, .08, .7) * (np.abs(p[..., 0]) > .03)[..., None])]
# ── Sonstiges für Fähigkeiten und Anzeige ──
blatt = vieleck([(0, .98), (.10, .72), (.085, .45), (.03, .36), (-.03, .36), (-.085, .45), (-.10, .72)], .05, .004, .5)
X['speer'] = [dict(f=lage(blatt, (0, 0, 0), ('z', -.78)), **metall(STAHL, .22)), dict(f=lage(ver(kapsel((0, -1.0, 0), (0, .3, 0), .038)), (0, 0, 0), ('z', -.78)), c=lambda p, n: C(.36, .22, .12) * mix(.6, 1.3, fbm((p @ rot('z', -.78)) * C(5, .7, 5), 3)[..., None]), r=.7), dict(f=lage(ver(lage(zyl(.06, .07, .02), (0, .34, 0)), lage(zyl(.058, .02), (0, .20, 0))), (0, 0, 0), ('z', -.78)), **metall(GOLD, .28)), dict(f=lage(ver(*[lage(ring(.045, .016), (0, .16 - i * .035, 0)) for i in range(8)]), (0, 0, 0), ('z', -.78)), **leder(C(.45, .08, .06)))]
def ambossf(): return weich(.04, kasten((.40, .13, .19), .03), lage(lambda p: ellip(.42, .125, .16)(p), (-.42, .01, 0)), lage(kasten((.20, .17, .13), .03), (0, -.25, 0)), lage(kasten((.34, .08, .23), .03), (0, -.45, 0)))
X['amboss'] = [dict(f=lage(ambossf(), (.10, .12, 0)), **hammer(C(.36, .37, .41), .3, 7, .02)), dict(f=lage(zyl(.42, .16, .03), (.1, -.52, 0)), c=lambda p, n: mix(C(.24, .15, .08), C(.55, .38, .2), glatt(.7, .9, n[..., 1])[..., None]) * mix(.6, 1.3, fbm(p * C(4, 1, 4), 3)[..., None]), r=.9, b=(.04, 9)), dict(f=lage(weich(.03, lage(kasten((.17, .09, .09), .02), (0, 0, 0))), (.18, .52, .05), ('z', .5)), **metall(C(.45, .46, .5), .3)), dict(f=kapsel((.18, .52, .05), (.55, .98, .05), .04), c=C(.42, .26, .13), r=.7)]
_kopf = weich(.08, ellip(.42, .44, .46), lage(ellip(.24, .24, .20), (0, -.38, .22)), spiegel(lage(ellip(.13, .07, .10), (.24, -.16, .30))))
X['schaedel'] = [dict(f=ohne(_kopf, spiegel(lage(ellip(.135, .125, .2), (.165, -.06, .42))), lage(vieleck([(0, .12), (.07, -.05), (-.07, -.05)], .2, .015), (0, -.24, .40)), ver(*[lage(kasten((.008, .10, .1), .004), (x, -.52, .42)) for x in np.linspace(-.15, .15, 6)]), lage(kasten((.22, .008, .1), .004), (0, -.50, .42))), c=fleck((.60, .52, .40), (.90, .85, .74), 5), r=.5, b=(.03, 7)), dict(f=spiegel(lage(kugel(.10), (.165, -.06, .22))), c=C(.05, .02, .02), r=.9)]
BL = {'eisen': (.3, .4), 'fisch': (.0, 0), 'fleisch': (.1, .0), 'rune': (.12, .28), 'drache': (.05, .15), 'speer': (0, 0), 'schaedel': (.05, .35), 'leder': (.3, .2), 'muenze': (.45, .2), 'blume': (.15, .1), 'trank': (.18, 0), 'essenz': (.18, 0), 'ranke': (.1, .2), 'frost': (.15, .2), 'sturm': (.1, .2), 'holz': (.4, .0), 'amboss': (.3, .35)}
def blick(k): return BL.get(k) or (dict(brust=(.08, .35), haende=(.05, .30), stiefel=(.22, .95), ring=(.35, .5), amulett=(.05, .15)).get(k.rstrip('0123')) or (.3, .4))
def auf_mitte(b, rand=.04):
    """auf sichtbaren Ausschnitt zuschneiden, quadratisch"""
    a = b[..., 3] > .02
    if not a.any(): print('LEER'); return b
    ys, xs = np.where(a.any(1))[0], np.where(a.any(0))[0]; q = b[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]; s = int(max(q.shape[:2]) * (1 + 2 * rand)); o = np.zeros((s, s, 4)); y, x = (s - q.shape[0]) // 2, (s - q.shape[1]) // 2; o[y:y + q.shape[0], x:x + q.shape[1]] = q; return o
if __name__ == '__main__':
    from multiprocessing import Pool
    ziel = sys.argv[1]; l = sys.argv[2:] or list(X)
    def tu(k): print(k, end=' ', flush=True); bild(auf_mitte(zeichne(X[k], 480, blick(k), 1.15))).save(f'{ziel}/{k}.png'); return k
    with Pool(3) as p:
        for k in p.imap_unordered(tu, l): pass
