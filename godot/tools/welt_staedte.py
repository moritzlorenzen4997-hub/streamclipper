"""Fünf Städte und eigene Gesichter für alle Dörfer. Wird von welt_aussen.py in dessen Namensraum ausgeführt (exec):
staedte_gelaende() ebnet und modelliert, staedte_bauen() stellt Mauern, Schloss, Läden, Häuser und Markt auf,
dorf_plan() legt die neuen Weiler nach einem Grundriss an, dorf_zusatz() ergänzt die alten Dörfer, ohne etwas zu verschieben.
Stadtmaße sind örtlich: u nach Osten, v nach Süden, in Metern ab der Stadtmitte."""
PI = math.pi
def gpt(q, a): return (q * math.cos(math.radians(a)), q * math.sin(math.radians(a)))
def bogen(r, a0, a1, n=24): return [gpt(r, a0 + (a1 - a0) * i / n) for i in range(n + 1)]
# seiten, stücke je Seite, Drehung der ersten Seitenmitte, Tore (Winkel); strassen: (Breite, Pflaster?, Punkte)
STADT = [
  dict(id='stE', tal='E', name='Falkenmarkt', v=(-1250., 1240.), k=7, m=3, a0=0., tore=[0, 257.14, 102.86], mauer='mauer', turm='mauerturm', tor='mauertor_auf', luecke=0, y=8., markt=(6, 4, 15),
    schloss=('burg', -56, -8, 0, 1.), huegel=[(-60, -8, 15, 4.5)], strassen=[(5.5, 1, [(94, 0), (60, 0), (24, 5), (-8, 2), (-32, -6), (-42, -8)]), (5, 1, [gpt(94, 257.14), gpt(70, 257.14), (-8, -44), (2, -20), (4, 0)]), (5, 1, [gpt(94, 102.86), gpt(70, 102.86), (-10, 44), (2, 22), (4, 6)]),
      (5, 0, [(46, 2), (52, -26), (36, -50), (4, -58), (-12, -56)]), (5, 0, [(48, 2), (54, 30), (34, 54), (4, 62), (-14, 60)]), (5, 0, [(-9, 42), (-34, 38), (-58, 34)]), (5, 0, [(-8, -44), (-32, -46), (-52, -48)]), (5, 0, [(-32, -6), (-36, 16), (-34, 38)])],
    laden=dict(gilde='halle', kramer='markt', taverne='taverne', schmied='schmiede', bank='ghaus_9', waffen='ghaus_1', juwelier='ghaus_3', schneider='ghaus_2', krauter='ghaus_5', tempel='tempel', ruestung='ghaus_7', stall='stall'),
    haus=['ghaus_1', 'ghaus_6', 'ghaus_0', 'langhaus', 'ghaus_9', 'ghaus_8', 'langhaus', 'ghaus_4'], n=42, mitte=[('well_1_a', 0, 0, 0, 1.5, 2)], baum=['eiche3_1', 'birke_1', 'ahorn_0'], kram=['barrel_a', 'crate_a', 'handcart_1', 'bench_1', 'wood_pile', 'food_sack', 'hay_cart', 'woodcord'], turmhaus=['turm']),
  dict(id='stB', tal='B', name='Rosenthron', v=(1250., 1232.), k=26, m=1, a0=180., tore=[180, 276.923, 83.077], mauer='imauer', turm='iturm', tor='imauertor_auf', luecke=0, y=12., markt=(0, 48, 13.5),
    schloss=('mausoleum', 0, -4, 0, .8), huegel=[(0, 0, 27, 3.2), (0, 0, 69, 3.2)], strassen=[(5, 1, [(0, 48), (0, 26), (0, 14)]), (5, 1, bogen(48, 90, 450, 48)), (5, 1, [gpt(118, 180), gpt(80, 180), gpt(48, 180)]), (5, 1, [gpt(118, 276.923), gpt(80, 276.923), gpt(48, 276)]), (5, 1, [gpt(118, 83.077), gpt(80, 84), gpt(48, 90)]), (5, 0, bogen(80, 0, 360, 60)), (5, 1, [gpt(48, 0), gpt(80, 0)])],
    laden=dict(gilde='bhalle', kramer='bmarkt', taverne='taverne', juwelier='bhaus_0', schneider='bhaus_5', krauter='bhof', bank='blager', waffen='bhaus_3', ruestung='bhaus_9', schmied='bschmiede', tempel='btempel', stall='stall'),
    haus=['bhaus_1', 'bhaus_4', 'bhaus_2', 'bhaus_6', 'bhaus_7', 'bhaus_3', 'bhaus_8'], n=43, mitte=[('statue_aphrodite_huge', 0, 0, PI, .62, 2)], baum=['kirsche_0', 'apfelbl_0', 'kirsche_0', 'birke_0'], kram=['vase', 'basket_celt_a', 'bench_1', 'produce_bin_a', 'amphorae', 'column_doric', 'mohn_0', 'lavendel_0', 'mohn_0', 'lavendel_0'], turmhaus=['bturm']),
  dict(id='stD', tal='D', name='Grabenhall', v=(-1295., -602.), k=7, m=3, a0=90., tore=[90, 295.71], mauer='mauer', turm='mauerturm', tor='mauertor_auf', luecke=.34, y=9., markt=(0, 30, 14),
    schloss=('gburg', -4, -50, 0, 1.), huegel=[(-4, -52, 16, 5.)], strassen=[(5, 1, [(0, 94), (0, 72), (5, 52), (0, 30), (-6, 4), (-4, -20), (-4, -34)]), (5, 0, [gpt(94, 295.71), gpt(70, 295.71), (34, -34), (30, -6), (14, 16), (4, 28)]), (5, 0, [(0, 30), (-28, 36), (-54, 28), (-66, 4), (-54, -22), (-28, -12), (-6, 0)]), (5, 0, [(4, 50), (30, 56), (54, 40), (62, 10), (32, -4)])],
    laden=dict(taverne='langhaus', kramer='lager', schmied='schmiede', krauter='chaus_0', waffen='chaus_2', ruestung='chaus_1', schneider='chaus_3', juwelier='langhaus', bank='langhaus', gilde='halle', tempel='tempel', stall='stall'),
    haus=['chaus_1', 'langhaus', 'chaus_3', 'chaus_0', 'langhaus', 'chaus_4', 'chaus_2'], n=16, ruinen=['destruct_wood_3x3', 'ruine_0', 'destruct_stone_3x3', 'destruct_celt_pieces', 'destruct_stone_4x4', 'ruine_1', 'destruct_wood_3x3', 'destruct_brit_cc'], nr=14, mitte=[('obelisk_b', 0, 0, .3, .8, 2)], baum=['totulme_0', 'tot2_0', 'toteiche_1'], kram=['gravestone', 'gravestone', 'handcart_1_broken', 'barrel_a_empty_01', 'crate_a', 'stone_pile', 'skeleton_propped', 'column_doric_fallen_b'], turmhaus=[]),
  dict(id='stS', tal='S', name='Eisenwall', v=(1300., -556.), k=4, m=7, a0=0., tore=[90, 180], mauer='imauer', turm='iturm', tor='imauertor_auf', luecke=0, y=12., markt=(0, 16, 16),
    schloss=('wunder', 0, -58, 0, .82), huegel=[(0, -61, 20, 4.5)], strassen=[(6, 1, [(0, 98), (0, 16), (0, -24), (0, -40)]), (5.4, 1, [(-98, 16), (0, 16), (74, 16)]), (5, 1, [(-46, 74), (-46, -34)]), (5, 1, [(46, 74), (46, -34)]), (5, 1, [(-74, 58), (74, 58)]), (5, 1, [(-74, -26), (74, -26)])],
    laden=dict(schmied='bschmiede', waffen='kaserne', ruestung='ihaus_1', kramer='ihof', taverne='taverne', bank='iturm', gilde='bhalle', juwelier='ihaus_3', krauter='ihaus_7', schneider='ihaus_8', tempel='btempel', stall='stall'),
    haus=['ihaus_0', 'ihaus_2', 'ihaus_5', 'ihaus_6', 'ihaus_4', 'ihaus_8', 'ischmiede', 'ihaus_9', 'ihaus_1', 'ihaus_3', 'ilager'], n=40, mitte=[('obelisk', 0, 0, 0, .62, 2)], baum=['kiefer_0'], kram=['anvil', 'stone_pile', 'brick_pile_01', 'crate_a', 'barrel_a_celt_sword_heap', 'woodcord', 'sword_rack', 'barrel_a', 'plank_pile_big_01'], turmhaus=[]),
  dict(id='stF', tal='F', name='Firnkron', v=(1262., -1240.), k=6, m=3, a0=0., tore=[180, 60], mauer='mauer', turm='holzturm', tor='mauertor_auf', luecke=0, y=24., markt=(4, 41, 12.5),
    schloss=('halle', 0, -4, 0, 1.4), huegel=[(0, -4, 20, 6.)], strassen=[(5, 1, [(4, 41), (1, 26), (0, 13)]), (5, 1, [gpt(82, 180), gpt(60, 180), (-44, 14), (-28, 36), (4, 41)]), (5, 1, [gpt(82, 60), gpt(62, 60), (20, 46), (4, 41)]), (5, 0, [(-44, 14), (-46, -14), (-26, -40), (6, -48), (36, -32), (48, -4), (40, 24), (26, 48)])],
    laden=dict(taverne='taverne', gilde='bhalle', kramer='markt', schmied='schmiede', juwelier='langhaus', schneider='ghaus_2', krauter='bhaus_0', waffen='ghaus_1', ruestung='bhaus_3', bank='lager', tempel='tempel', stall='stall'),
    haus=['langhaus', 'ghaus_5', 'langhaus', 'bhaus_5', 'langhaus', 'ghaus_9', 'langhaus', 'chaus_1'], n=26, mitte=[('campfire', 0, 0, 0, 1.1, 2)], baum=['tanne_1', 'tanne_0'], kram=['woodcord', 'wood_pile', 'barrel_a', 'snowman', 'crate_a', 'bench_1', 'food_sack', 'wood_pile'], turmhaus=['turm'])]
for s in STADT:
    s['seg'] = 26.8 if s['mauer'] == 'mauer' else 25.9; L_ = s['m'] * s['seg']; s['R'] = L_ / (2 * math.sin(PI / s['k'])); s['apo'] = L_ / (2 * math.tan(PI / s['k'])); s['r'] = round(s['R'] + 4)
    s['ecken'] = [gpt(s['R'], s['a0'] + (i - .5) * 360 / s['k']) for i in range(s['k'])]; s['welt'] = lambda u, v, s=s: (s['v'][0] + u, s['v'][1] + v)
    s['tor'], s['torname'] = [gpt(s['apo'], a) for a in s['tore']], s['tor']; s['L'] = [np.array(kurve(p) if len(p) < 20 else p, float) for _, _, p in s['strassen']]
STADTD = np.full((N, N), 99.); STADTPF = np.zeros((N, N)); STADTWEG = np.zeros((N, N)); STADTINNEN = np.zeros((N, N))
def fenster(s, rand): return np.s_[int((s['v'][1] - rand + HALF) / CELL):int((s['v'][1] + rand + HALF) / CELL) + 1, int((s['v'][0] - rand + HALF) / CELL):int((s['v'][0] + rand + HALF) / CELL) + 1]
def staedte_gelaende():
    for s in STADT:
        T_ = fenster(s, s['R'] + 62); U, V_ = X[T_] - s['v'][0], Z[T_] - s['v'][1]; q = np.hypot(U, V_); ds_ = np.full(U.shape, 99.); fl = np.c_[U.ravel(), V_.ravel()]
        for (b, pf, _), l in zip(s['strassen'], s['L']):
            d_ = cKDTree(wegpunkte([l], .5)).query(fl)[0].reshape(U.shape); ds_ = np.minimum(ds_, d_ - b / 2); k_ = ss(.9, -.3, d_ - b / 2 + noise(5, 200)[T_] * .35); STADTPF[T_] = np.maximum(STADTPF[T_], k_ * pf); STADTWEG[T_] = np.maximum(STADTWEG[T_], k_ * (1 - pf * .8))
        mu, mv, mr = s['markt']; mq = np.hypot(U - mu, V_ - mv); STADTPF[T_] = np.maximum(STADTPF[T_], ss(mr + .8, mr - .6, mq + noise(6, 201)[T_] * .6)); ds_ = np.minimum(ds_, mq - mr); STADTD[T_] = np.minimum(STADTD[T_], ds_)
        y = max(s['y'], float(np.median(h[T_][q < s['R'] * .8]))) if s['tal'] != 'E' else s['y']; s['yb'] = y; auf = np.zeros(U.shape); s['oben'] = []
        for a, b, r, hoch in s['huegel']: d_ = np.hypot(U - a, V_ - b); auf += hoch * lerp(ss(r + 3.2, r - .4, d_), ss(r + 15, r + 1, d_), ss(3.4, .6, ds_))
        h[T_] = lerp(h[T_], y + (h[T_] - y) * .03 * (q > s['R'] + 6) + auf, ss(s['R'] + 48, s['R'] + 9, q)); STADTINNEN[T_] = np.maximum(STADTINNEN[T_], ss(s['R'] + 8, s['R'] + 2, q)); plaetze.append((*s['v'], s['r'] + 4)); s['y'] = y
        print('Stadt', s['name'], 'R', round(s['R']), 'y', round(y, 1))
def zufahrt(s, i, *weiter): a = s['tore'][i]; return [s['welt'](*gpt(s['apo'] - 3, a)), s['welt'](*gpt(s['apo'] + 22, a)), *weiter]
S_ = {s['id']: s for s in STADT}
STADTWEGE = [zufahrt(S_['stE'], 0, (-1010, 1290), (-800, 1312), (-590, 1312)), zufahrt(S_['stE'], 1, (-1290, 1080), (-1288, 960), (-1290, 845)), zufahrt(S_['stB'], 0, (1040, 1285), (800, 1285), (560, 1305), (435, 1322)), zufahrt(S_['stB'], 1, (1285, 1050), (1300, 880), (1300, 700), (1292, 470)),
    zufahrt(S_['stD'], 0, (-1285, -445), (-1255, -380), (-1225, -308)), zufahrt(S_['stD'], 1, (-1225, -790)), zufahrt(S_['stS'], 0, (1296, -390), (1290, -300)), zufahrt(S_['stS'], 1, (1130, -510), (1085, -492)), zufahrt(S_['stF'], 0, (1080, -1262), (965, -1297)), zufahrt(S_['stF'], 1, (1312, -1060), (1300, -900))]
STUMPF = [('xD', STADTWEGE[5][-1]), ('xF', STADTWEGE[9][-1])]
# ── Aufstellen mit echten Rechtecken statt Kreisen, damit Häuser dicht stehen können ──
def recht(n, x, z, rot, s=1., rand=0., schmal=.92):
    lo, hi = np.array(info[n][1]['lo']) * s, np.array(info[n][1]['hi']) * s; m = (lo + hi) / 2; w = (hi - lo) / 2 * schmal + rand; c, q = math.cos(rot), math.sin(rot); return np.array([(x + (m[0] + a * w[0]) * c + (m[2] + b * w[2]) * q, z - (m[0] + a * w[0]) * q + (m[2] + b * w[2]) * c) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
def schneidet(A_, B_):
    for P_ in (A_, B_):
        for i in range(4):
            e = P_[(i + 1) % 4] - P_[i]; nn_ = np.array([-e[1], e[0]]); a, b = A_ @ nn_, B_ @ nn_
            if a.max() < b.min() or b.max() < a.min(): return False
    return True
def abst_recht(R_, p):
    a = R_[1] - R_[0]; b = R_[3] - R_[0]; la, lb = np.hypot(*a), np.hypot(*b); q = p - R_.mean(0); u = np.abs(q @ a / la) - la / 2; v = np.abs(q @ b / lb) - lb / 2; return np.hypot(np.maximum(u, 0), np.maximum(v, 0)) + np.minimum(np.maximum(u, v), 0)
def staedte_bauen():
    global STAEDTE; STAEDTE = []
    for s in STADT:
        ox, oz = s['v']; bau = []; frei_t = []; stp = np.vstack([np.c_[wegpunkte([l], .8), np.full(len(wegpunkte([l], .8)), b / 2)] for (b, _, _), l in zip(s['strassen'], s['L'])]); mu, mv, mr = s['markt']; ec = np.array(s['ecken']); haus = []; laeden = []; hl_ = gf(h, .6)
        def passt(n, u, v, rot, sk=1., rand=.35, str_=.5, eben=.45, tuer_=True):
            B_ = recht(n, u, v, rot, sk, rand)
            for i in range(len(ec)):      # innerhalb der Mauer
                a, b = ec[i], ec[(i + 1) % len(ec)]; e = b - a; nn_ = np.array([-e[1], e[0]]) / np.hypot(*e)
                if ((B_ - a) @ nn_).min() < 4.6: return False
            if (abst_recht(B_, stp[:, :2]) < stp[:, 2] + str_).any() or abst_recht(B_, np.array([[mu, mv]]))[0] < mr + str_: return False
            if any(schneidet(B_, C_) for C_ in bau) or any(schneidet(B_, C_) for C_ in frei_t): return False
            ys = [float(sample(hl_, ox + p[0], oz + p[1])) for p in (*B_, B_.mean(0))]; return max(ys) - min(ys) < eben
        def stelle(n, u, v, rot, sk=1., k=1, dy=0., tuer_=False, y=None):
            setz(n, ox + u, oz + v, rot, sk, k=k, dy=dy, y=y); bau.append(recht(n, u, v, rot, sk))
            if tuer_:
                t = tuer(n, ox + u, oz + v, rot, sk); q = info[n][1]['hi'][2] * sk; c, q_ = math.cos(rot), math.sin(rot); frei_t.append(np.array([(u + a * c + b * q_, v - a * q_ + b * c) for a, b in ((-2.3, q - .2), (2.3, q - .2), (2.3, q + 3.3), (-2.3, q + 3.3))])); return t
        # Schloss: Tür zur Hauptstraße
        n, u, v, _, sk = s['schloss']; ziel_ = s['L'][0][-1] if s['id'] != 'stB' else (0, 30); rot = math.atan2(ziel_[0] - u, ziel_[1] - v); schl = dict(stelle(n, u, v, rot, sk, tuer_=True), burg=1); schl['n'] = n if n in ('burg', 'gburg') else 'burg'; c, q = math.cos(rot), math.sin(rot)
        # Mauer, Türme, Tore
        for i in range(s['k']):
            a, b = ec[i], ec[(i + 1) % s['k']]; e = (b - a) / np.hypot(*(b - a)); wi = s['a0'] + i * 360 / s['k']; rot_ = math.atan2(math.cos(math.radians(wi)), math.sin(math.radians(wi))); auf_ = any(abs((wi - t + 180) % 360 - 180) < 1 for t in s['tore'])
            for j in range(s['m']):
                p = a + e * (j + .5) * s['seg']
                if auf_ and j == s['m'] // 2: setz(s['torname'], ox + p[0], oz + p[1], rot_); bau.append(recht(s['torname'], *p, rot_)); continue
                if s['luecke'] and R.random() < s['luecke']: setz('destruct_stone_4x4', ox + p[0], oz + p[1], rot_, .8, k=0); bau.append(recht('destruct_stone_4x4', *p, rot_, .8)); continue
                stelle(s['mauer'], *p, rot_)
            if s['k'] < 12 or i % 4 == 2: stelle(s['turm'], *a, rot_, .8 if s['turm'] == 'iturm' else 1.)
            if s['k'] == 4 and auf_:      # iturm hat neun Materialien: sparsam setzen
                for j in (2,): p = a + e * j * s['seg']; stelle(s['turm'], *p, rot_, .72)
        # Markt
        for n, du, dv, rot, sk, k in s['mitte']: setz(n, ox + mu + du, oz + mv + dv, rot, sk, k=k)
        arten = {'stE': ['obst', 'stoff', 'fisch', 'brot', 'zeug', 'trank', 'obst', 'stoff', 'brot'], 'stB': ['obst', 'stoff', 'trank', 'brot', 'obst', 'fisch', 'stoff', 'zeug'], 'stD': ['trank', 'zeug', 'brot', 'stoff', 'fisch', 'obst'], 'stS': ['zeug', 'zeug', 'brot', 'obst', 'stoff', 'trank', 'fisch', 'zeug'], 'stF': ['fisch', 'brot', 'stoff', 'trank', 'zeug', 'obst']}[s['id']]; staende = []; ST = [l for l in s['L']]
        ein = np.vstack([l for l in s['L']]); ein = ein[np.abs(np.hypot(ein[:, 0] - mu, ein[:, 1] - mv) - (mr - 3)) < 1.6]; wn_ = np.arctan2(ein[:, 1] - mv, ein[:, 0] - mu); moegl = [a for a in np.arange(0, 6.283, .05) if (np.abs((a - wn_ + PI) % (2 * PI) - PI) * (mr - 3) > 4.4).all()]; nehme = []
        for a in moegl:
            if all(abs((a - b + PI) % (2 * PI) - PI) * (mr - 3) > 5.6 for b in nehme): nehme.append(a)
        for a, art in zip(nehme, arten):
            u, v = mu + math.cos(a) * (mr - 2.6), mv + math.sin(a) * (mr - 2.6); rot = math.atan2(mu - u, mv - v); c, q = math.cos(rot), math.sin(rot); w = lambda p, t: (ox + u + p * c + t * q, oz + v - p * q + t * c); setz('awning_wood_large', *w(0, 0), rot, 1.05, k=0); setz('table1_long', *w(0, .75), rot, 1., k=1); staende.append(dict(x=round(ox + u, 2), z=round(oz + v, 2), rot=round(rot, 3), art=art))
            for n, p, t, sk in {'obst': [('produce_bin_a', -2.2, .3, 1), ('basket_celt_a', 2., .5, 1.2)], 'fisch': [('basket_celt_a', -2., .5, 1.3), ('barrel_a', 2.1, .3, .8)], 'stoff': [('sack_1', -2.1, .4, 1.2), ('box', 2., .4, 1.1)], 'brot': [('food_sack', -2, .4, 1), ('basket_celt_a', 2, .4, 1.2)], 'trank': [('vase', -2, .4, 1.4), ('barrel_a', 2.1, .3, .9)], 'zeug': [('storehouse_tools_heap', -2, .4, 1), ('crate_a', 2, .4, 1)]}[art]: setz(n, *w(p, t), rot + p, sk, k=0)
        s['stand'] = staende
        # Läden zuerst, die wichtigsten am Markt; danach Wohnhäuser dicht an dicht
        kand = []
        for (b, pf, _), l in zip(s['strassen'], s['L']):
            q_ = wegpunkte([l], 1.4); g_ = np.gradient(gf(q_, (1.5, 0)), axis=0)
            for p, t in zip(q_, g_):
                t = t / (np.hypot(*t) + 1e-9)
                for si in (-1, 1): kand.append((p[0], p[1], -t[1] * si, t[0] * si, b / 2))
        for a in np.arange(0, 6.283, .1): kand.append((mu + math.cos(a) * (mr - 2), mv + math.sin(a) * (mr - 2), math.cos(a), math.sin(a), 2.))
        def baue(n, wert, erlaubt=lambda u, v: True, sk=1., mit=True, vor=(2.6, 3.4, 4.6)):
            best = None
            for p0, p1, n0, n1, hb in kand:
                for ab in vor:
                    q = hb + ab + info[n][1]['hi'][2] * sk; u, v = p0 + n0 * q, p1 + n1 * q
                    if not erlaubt(u, v): continue
                    w_ = wert(u, v) + ab * .8
                    if best and w_ >= best[0]: continue
                    rot = math.atan2(-n0, -n1)
                    if passt(n, u, v, rot, sk): best = (w_, u, v, rot)
            if best is None: return None
            return stelle(n, *best[1:], sk, tuer_=mit) or True
        mark = lambda u, v: math.hypot(u - mu, v - mv); leb = (lambda u, v: v > -8) if s['tal'] == 'D' else (lambda u, v: True); NAME = {'schmied': 'Schmiede', 'waffen': 'Waffenladen', 'ruestung': 'Rüstungen', 'krauter': 'Kräuterladen', 'kramer': 'Kramladen', 'schneider': 'Schneiderei', 'juwelier': 'Juwelier', 'taverne': 'Taverne', 'stall': 'Mietstall', 'gilde': 'Gildenhaus', 'tempel': 'Tempel', 'bank': 'Bank'}; tm = np.array(s['tor'])
        for art, n in s['laden'].items():
            wert = (lambda u, v: float(np.hypot(*(tm - (u, v)).T).min())) if art == 'stall' else mark; t = baue(n, wert, leb) or baue(n, wert, sk=.85) or baue(n, wert, sk=.75) or baue({'E': 'ghaus_9', 'B': 'bhaus_9', 'D': 'chaus_4', 'S': 'ihaus_3', 'F': 'langhaus'}[s['tal']], wert)
            if not isinstance(t, dict): print('  kein Laden', s['name'], art); continue
            if t['n'] != n: print('  Laden kleiner', s['name'], art, t['n'])
            laeden.append(dict(id=f"{s['id']}_{art}", art=art, name=LADENNAME[s['id']].get(art, NAME[art]), h=t, stand=[round(t['tx'] + math.sin(t['rot']) * 1.5, 2), round(t['tz'] + math.cos(t['rot']) * 1.5, 2)]))
        mitten = lambda: np.array([b.mean(0) for b in bau]); zahl = 0
        for i in range(s['n']):
            M_ = mitten(); t = baue(s['haus'][i % len(s['haus'])], (lambda u, v: -float(np.hypot(M_[:, 0] - u, M_[:, 1] - v).min())) if i % 8 == 5 else lambda u, v: float(np.sort(np.hypot(M_[:, 0] - u, M_[:, 1] - v))[:2].sum()) + .1 * mark(u, v), leb)      # jedes achte Haus gründet ein neues Viertel
            if isinstance(t, dict): haus.append(t); zahl += 1
        for i in range(s.get('nr', 0)): M_ = mitten(); zahl += bool(baue(s['ruinen'][i % len(s['ruinen'])], lambda u, v: float(np.hypot(M_[:, 0] - u, M_[:, 1] - v).min()) + R.random() * 14, sk=.8, mit=False, vor=(2., 5.)))
        # Laternen, Bänke, Beete, Bäume, Kram
        lat = []
        for (b, pf, _), l in zip(s['strassen'], s['L']):
            q_ = wegpunkte([l], 1.); g_ = np.gradient(q_, axis=0); seit = 9; si = 1
            for p, t in zip(q_, g_):
                seit += 1
                if seit < (17 if pf else 23): continue
                t = t / (np.hypot(*t) + 1e-9); o_ = p + np.array([-t[1], t[0]]) * si * (b / 2 + .55)
                if any(abst_recht(B_, o_[None])[0] < .5 for B_ in bau) or any(abst_recht(B_, o_[None])[0] < .2 for B_ in frei_t) or (np.hypot(stp[:, 0] - o_[0], stp[:, 1] - o_[1]) < stp[:, 2] + .3).any() or any(math.hypot(o_[0] - a, o_[1] - c_) < 9 for a, c_ in lat) or np.hypot(*(o_ - (mu, mv))) < mr - .2: continue
                lat.append((o_[0], o_[1])); koll.append([round(ox + o_[0], 2), round(oz + o_[1], 2), .12, 0, 0, 2.7]); belegt.append((ox + o_[0], oz + o_[1], .3)); seit = 0; si = -si
        klein = []
        def streue(namen, zahl_, r0, luft, k, sk=1., bei=None):
            for i in range(zahl_):
                n = namen[i % len(namen)]; g_ = groesse(n) * .5 * sk
                for t in range(70):
                    a = R.random() * 6.283; q = s['apo'] * math.sqrt(R.random()) * .94; u, v = q * math.cos(a), q * math.sin(a); p = np.array([[u, v]])
                    if (np.hypot(stp[:, 0] - u, stp[:, 1] - v) < stp[:, 2] + r0 + min(g_, 1.4)).any() or mark(u, v) < mr + r0: continue
                    dd_ = min(abst_recht(B_, p)[0] for B_ in bau); 
                    if dd_ < luft + min(g_, 1.5) or (bei and dd_ > bei) or any(abst_recht(B_, p)[0] < 1. + g_ for B_ in frei_t) or any(math.hypot(u - a_, v - b_) < c_ + g_ + .5 for a_, b_, c_ in klein + [(*l_, .4) for l_ in lat]): continue
                    setz(n, ox + u, oz + v, R.random() * 6.28, sk * (.85 + R.random() * .3), k=k if k == 3 else 2 if info[n][1]['hi'][1] > .7 and n not in BEET else 0); klein.append((u, v, g_ if k != 3 else 1.4)); break
        streue(s['baum'], {'E': 16, 'B': 26, 'D': 13, 'S': 6, 'F': 11}[s['tal']], 1.6, 2.2, 3, .72); streue(s['kram'], 46 if s['tal'] == 'B' else 34, .5, .3, 0, 1., 4.5)
        fuss = wegpunkte([[(ox + a, oz + b) for a, b in l] for l in s['L']], 6.)
        STAEDTE.append(dict(id=s['id'], name=s['name'], tal=s['tal'], v=[ox, oz], r=s['r'], y=round(s['y'], 2), markt=[round(ox + mu, 2), round(oz + mv, 2)], markt_r=mr, schloss=schl, tore=[[round(ox + a, 2), round(oz + b, 2)] for a, b in s['tor']], strassen=[np.round(np.vstack([wegpunkte([l], 5.), l[-1:]]) + (ox, oz), 1).tolist() for l in s['L']], laeden=laeden, haus=haus, staende=staende, laternen=[[round(ox + a, 2), round(oz + b, 2)] for a, b in lat], mauer=[[round(ox + a, 1), round(oz + b, 1)] for a, b in s['ecken']]))
        POI.append(dict(id=s['id'], name=s['name'], x=ox, z=oz, r=s['r'], stadt=1, tal=s['tal'], haus=[schl] + [l['h'] for l in laeden] + haus)); print('Stadt', s['name'], 'Läden', len(laeden), 'Häuser', zahl, 'Stände', len(staende), 'Laternen', len(lat), 'Kleinkram', len(klein))
BEET = ('mohn_0', 'lavendel_0', 'gravestone', 'skeleton_propped')
LADENNAME = {'stE': dict(schmied='Zum Glühenden Nagel', taverne='Der Fette Falke', gilde='Haus der Abenteurer', bank='Pfennigfuchs & Söhne', kramer='Alles und Mehr', waffen='Scharf & Schärfer', ruestung='Blech für alle Fälle', krauter='Wurzel-Trude', schneider='Nadel und Faden', juwelier='Zum Falschen Rubin', stall='Mietstall Hufeisen', tempel='Tempel der Ernte'),
    'stB': dict(schmied='Die Leise Esse', taverne='Zum Beschwipsten Schmetterling', gilde='Rosengilde', bank='Honigtopf-Bank', kramer='Krimskrams & Blüten', waffen='Dorn und Degen', ruestung='Rosenrüstung', krauter='Blütenapotheke', schneider='Seidenspinnerei', juwelier='Tautropfen', stall='Stall am Rosentor', tempel='Tempel der Morgensonne'),
    'stD': dict(schmied='Letzte Hammerschläge', taverne='Zum Halben Skelett', gilde='Gilde der Übriggebliebenen', bank='Totengeld-Bank', kramer='Nachlass & Co.', waffen='Klingen aus Zweiter Hand', ruestung='Kaum Getragen', krauter='Giftig oder Gesund', schneider='Leichentuch und Sonntagsstaat', juwelier='Grabschmuck', stall='Rappenstall', tempel='Kapelle der Stillen'),
    'stS': dict(schmied='Die Große Esse', taverne='Zum Donnerkrug', gilde='Schmiedegilde', bank='Eisenkammer', kramer='Schraube Locker', waffen='Arsenal am Markt', ruestung='Plattnerei Eisenwall', krauter='Brandsalben-Erna', schneider='Lederschürze', juwelier='Funkelstein', stall='Stall der Festung', tempel='Tempel des Hammers'),
    'stF': dict(schmied='Zum Heißen Eisen', taverne='Die Warme Stube', gilde='Wolfsgilde', bank='Eingefrorene Konten', kramer='Schlitten & Schnur', waffen='Eiszapfen und Stahl', ruestung='Pelz und Panzer', krauter='Tee gegen Alles', schneider='Dicke Socken', juwelier='Eisblume', stall='Schlittenhof', tempel='Tempel des Nordlichts')}
# ── Weiler nach Plan: örtliche Lage, Haus blickt zur Mitte oder in Richtung rot ──
reihe = lambda ns, a0, da, q: [(n, math.cos(a0 + i * da) * q, math.sin(a0 + i * da) * q, None) for i, n in enumerate(ns)]
PLAN = {
  'wE5': dict(haus=[('langhaus', -19, -9, PI * 0), ('ghaus_3', -6, -10, 0), ('chaus_1', 8, -10, 0), ('ghaus_8', -13, 11, PI), ('ghaus_10', 5, 11, PI), ('chaus_3', 20, 10, PI)], mitte=[('kult', 22, -7, 0, 1., 2)], kram=['basket_celt_a', 'barrel_a', 'boot', 'bench_1', 'waterbin_a'], zaun='palisade_rocks_short', ring=0),      # Straßendorf der Reetschneider
  'wE6': dict(haus=[('hof', 0, -17, None), ('langhaus', -15, -7, None), ('ghaus_5', 15, -8, None), ('ghaus_9', -15, 9, None), ('ghaus_1', 15, 9, None)], mitte=[('campfire', 0, 0, 0, 1.2, 2), ('dead_bull_head', 1.8, 2.2, .4, 2.2, 0), ('holzturm', -5, 21, PI, 1., 1)], kram=['wood_pile', 'woodcord', 'palisade_small_spikes', 'hay_small'], zaun='palisade_rocks_long', ring=1),      # Palisadendorf der Bärenjäger
  'wB5': dict(haus=[('bhaus_4', -14, -13, None), ('bhaus_7', 0, -20, None), ('bhof', 14, -13, None), ('bhaus_9', -19, 4, None), ('bhaus_2', 19, 4, None)], mitte=[('muehle', 0, 19, 0, .5, 1), ('well_1_b', 0, 0, 0, 1.1, 2)], kram=['hay_large', 'hay_cart', 'food_sack', 'basket_celt_a'], zaun='fence_stone_long', ring=.6),      # Mühlendorf
  'wB6': dict(haus=[('btempel', 0, -17, 0), ('bhaus_1', -17, -3, PI / 2), ('bhaus_6', -16, 10, PI / 2), ('taverne', 18, -4, -PI / 2), ('bhaus_3', 16, 12, -PI / 2)], mitte=[('statue_aphrodite_huge', 0, 1, 0, .5, 2)] + [('column_doric', a, b, 0, .8, 2) for a in (-7, 7) for b in (-6, 0, 6)], kram=['mohn_0', 'lavendel_0', 'mohn_0', 'lavendel_0', 'vase', 'bench_1'], zaun='fence_stone_long', ring=.8),      # Klosterdorf mit Säulenhof
  'wD4': dict(haus=[('chaus_1', -13, -12, None), ('langhaus', 13, -12, None), ('chaus_3', -18, 5, None), ('chaus_0', 17, 6, None)], mitte=[('steinbruch', 2, -23, 0, .7, 1), ('erz2', -5, 6, 0, .5, 2), ('handcart_1', 4, 4, .7, 1.1, 2)], kram=['zeug_pick', 'stone_pile', 'handcart_1_broken', 'plank_pile_big_01', 'stone_pile', 'campfire'], zaun='palisade_small_spikes', ring=.3),      # Bergwerkssiedlung
  'wS4': dict(haus=[('ihof', 0, -17, 0), ('ihaus_1', -15, -12, PI / 2), ('ihaus_4', -15, 3, PI / 2), ('ihaus_7', 15, -11, -PI / 2), ('ihaus_6', 15, 4, -PI / 2)], mitte=[('iturm', 0, 20, PI, .9, 1), ('fboot', 2, 1, .8, .9, 1)], kram=['crate_a', 'barrel_a', 'basket_celt_a', 'plank_pile_big_01'], zaun='fence_rock_long', ring=.6),      # Vierkanthof mit Leuchtturm
  'wF3': dict(haus=reihe(['langhaus', 'ghaus_7', 'langhaus', 'bhaus_0', 'langhaus', 'ghaus_2'], -2.6, 1.047, 17), mitte=[('campfire', 0, 0, 0, 1.7, 2), ('snowman', 6.4, 3, 1, 1., 2), ('snowman', -5, 5.6, -1, .7, 2)], kram=['woodcord', 'wood_pile', 'bench_1', 'snowman'], zaun='fence_rock_long', ring=.5),      # Runddorf um das große Feuer
  'wF4': dict(haus=[('ghaus_6', -11, -11, None), ('langhaus', 11, -11, None), ('taverne', -13, 13, None), ('bhaus_3', 12, 12, None), ('ghaus_4', 0, -23, 0)], mitte=[('bturm', 0, 1, 0, .85, 1), ('tent_big', 22, 2, -PI / 2, .8, 1)], kram=['wood_pile', 'food_sack', 'crate_a', 'barrel_a'], zaun='palisade_rocks_short', ring=.4)}      # Kreuzgassen um den Feuerturm
def dorf_plan(w):
    vx, vz = w['v']; P_ = PLAN[w['id']]; best = None
    def welt_(u, v, a): c, q = math.cos(a), math.sin(a); return vx + u * c + v * q, vz - u * q + v * c
    def blick(u, v, rot, a): return (math.atan2(-u, -v) if rot is None else rot) + a
    def weg_ok(n, x, z, rot, sk=1.): B_ = recht(n, x, z, rot, sk); return float(abst_recht(B_, wn_).min())
    alle_ = WT.data; wn_ = alle_[np.hypot(alle_[:, 0] - vx, alle_[:, 1] - vz) < 44]
    for i in range(72):      # Grundriss so drehen, dass die Wege zwischen den Häusern liegen
        a = i * PI / 36; e = [min(weg_ok(n, *welt_(u, v, a), blick(u, v, rot, a)), 2.2) for n, u, v, rot in P_['haus']] + [min(weg_ok(n, *welt_(u, v, a), rot + a, sk), 1.2) for n, u, v, rot, sk, k in P_['mitte'] if k]; g_ = sum(e) + 6 * min(0, min(e))
        if best is None or g_ > best[0]: best = (g_, a)
    a = best[1]; w['haus'] = []; w['dreh'] = round(a, 3)
    for n, u, v, rot, sk, k in P_['mitte']:
        x, z = welt_(u, v, a)
        for t in range(30):
            if not k or weg_ok(n, x, z, rot + a, sk) > .9: break
            b = t * 2.4; q = .8 * math.sqrt(t + 1) * 1.3; x, z = welt_(u + math.cos(b) * q, v + math.sin(b) * q, a)
        else: print('  Wahrzeichen gestrichen', w['id'], n); continue
        setz(n, x, z, rot + a, sk, k=k)
    BB = []
    for n, u, v, rot in P_['haus']:
        gut = False
        for t in range(90):      # Weg im Weg: Haus spiralförmig rücken
            b = t * 2.4; q = 1.1 * math.sqrt(t); u_, v_ = u + math.cos(b) * q, v + math.sin(b) * q; x, z = welt_(u_, v_, a); r_ = blick(u_, v_, rot, a); B_ = recht(n, x, z, r_, 1., .5)
            if weg_ok(n, x, z, r_) > 1.6 and not any(schneidet(B_, C_) for C_ in BB) and all(abst_recht(B_, np.array([[p, q_]]))[0] > min(c_, 5) * .8 for p, q_, c_ in belegt[-60:] if math.hypot(p - vx, q_ - vz) < 40 and not any(abs(p - C_.mean(0)[0]) < 1.5 and abs(q_ - C_.mean(0)[1]) < 1.5 for C_ in BB)): gut = True; break
        if not gut: print('  Haus gestrichen', w['id'], n); continue
        setz(n, x, z, r_, flachen=1); w['haus'].append(tuer(n, x, z, r_)); BB.append(recht(n, x, z, r_))
    kram(vx, vz, P_['kram'], 13, 5, w['r'], wegd, w['haus']); zn = P_['zaun']; nz = int(6.283 * (w['r'] + 3) / (groesse(zn) + .3)); q = w['r'] + 3
    for i in range(nz):
        b = i * 6.2832 / nz + .3; x, z = vx + math.cos(b) * q, vz + math.sin(b) * q; g_ = groesse(zn) * .5
        if R.random() < P_['ring'] and sample(drw, x, z) > g_ + 2.2 and frei(x - math.sin(b) * g_ * .5, z + math.cos(b) * g_ * .5, 1.) and frei(x + math.sin(b) * g_ * .5, z - math.cos(b) * g_ * .5, 1.): setz(zn, x, z, -b + PI / 2)
    k = 0
    for t in range(1500):      # Felder nur, wo es passt
        b = R.random() * 6.28; q = w['r'] + 9 + R.random() * 16; x, z = vx + math.cos(b) * q, vz + math.sin(b) * q
        if w['id'] in ('wE5', 'wB5', 'wB6', 'wS4') and k < 3 and frei(x, z, 9.5) and sample(drw, x, z) > 11 and sample(m, x, z) < .1 and sample(h, x, z) > 2.6: felder.append((x, z, b, .62)); flach(x, z, 9, 9, weich=.3); belegt.append((x, z, 8.5)); k += 1
# ── Alte Dörfer: Wahrzeichen (Name, Größe, Art), weitere Häuser, Umfriedung (Teil, Anteil), Kleinkram, Bäume ──
ZUSATZ = {'E': (('steinkreis', .22, 2), ['langhaus', 'ghaus_10'], ('fence_stone_long', .55), ['bench_1', 'hay_cart', 'wood_pile', 'waterbin_a'], ['eiche3_1', 'ahorn_0'], 4), 'B': (('column_doric', 1.2, 2), ['bhaus_8', 'bhaus_4'], ('fence_stone_long', .35), ['mohn_0', 'lavendel_0', 'mohn_0', 'lavendel_0', 'vase', 'bench_1'], ['kirsche_0', 'apfelbl_0', 'kirsche_0'], 0),
  'D': (('statues_ptol', 1.5, 2), ['destruct_wood_3x3', 'langhaus'], ('palisade_small_spikes', .3), ['gravestone', 'gravestone', 'gravestone', 'handcart_1_broken', 'skeleton_propped'], ['totulme_0', 'tot2_0'], 0), 'S': (('obelisk', .9, 2), ['ihaus_9', 'ihaus_7'], ('palisade_tall_spikes', .4), ['anvil', 'sword_rack', 'stone_pile', 'brick_pile_01'], [], 0), 'F': (('statues_roman', 1.4, 2), ['bhaus_8', 'langhaus'], ('palisade_rocks_long', .5), ['snowman', 'woodcord', 'wood_pile', 'campfire'], ['tanne_1', 'tanne_0'], 0),
  'wE1': (('kult', 1.1, 2), ['langhaus'], ('palisade_rocks_short', .8), ['wood_pile', 'dead_bull_head'], [], 0), 'wE2': (('boot', 1., 1), ['ghaus_9'], None, ['basket_celt_a', 'waterbin_a', 'boot', 'barrel_a'], ['weide_0', 'weide_0'], 0), 'wE3': (('holzturm', 1., 1), ['chaus_2'], ('fence_rock_long', .4), ['woodcord', 'wood_pile', 'wood_sm_pile_a', 'woodcord', 'zeug_axe'], ['tanne_1', 'tanne_0', 'kiefer_0'], 0), 'wE4': (('megalith_a', 1.6, 2), ['ghaus_10', 'langhaus'], None, ['fels6', 'bench_1', 'stone_pile'], ['birke_1', 'birke_0', 'birke_1'], 3),
  'wB1': (('muehle', .3, 1), ['bhaus_6'], ('fence_stone_long', .3), ['hay_large', 'hay_cart', 'hay_small', 'food_sack'], [], 5), 'wB2': (('statue_aphrodite_small', 1.2, 2), [], ('fence_stone_long', .8), ['lavendel_0'] * 5, ['lavendel_0'], 0), 'wB3': (('gehege', .8, 1), ['bhaus_4'], ('palisade_rocks_short', .3), ['hay_small', 'produce_bins', 'basket_celt_a'], ['apfel_0', 'apfel_0', 'apfel_0'], 4), 'wB4': (('bturm', .8, 1), ['bhaus_7', 'bhof'], None, ['trocken', 'mohn_0', 'barrel_a'], ['pappel_0', 'pappel_0', 'pappel_0'], 0),
  'wD1': (('obelisk_b', .55, 2), ['chaus_2', 'destruct_wood_3x3'], ('fence_rock_long', .45), ['gravestone', 'gravestone', 'crate_a', 'stone_pile'], ['toteiche_1'], 0), 'wD2': (('mauerturm', .7, 1), ['chaus_1'], None, ['campfire', 'campfire', 'handcart_1_broken', 'food_sack'], ['tot2_0', 'tot2_0'], 0), 'wD3': (('standing_stones', 1.9, 2), ['tent_arab', 'tent_big', 'tent_arab'], ('palisade_small_spikes', .5), ['campfire', 'skeleton', 'crate_a', 'sack_1'], ['totulme_0'], 0),
  'wS1': (('shipwreck_hull', .8, 1), ['ihaus_5'], ('fence_rock_long', .5), ['plank_pile_big_01', 'barrel_a', 'basket_celt_a'], [], 0), 'wS2': (('iturm', .8, 1), ['ihof'], None, ['brick_pile_01', 'stone_pile', 'crate_a'], ['kiefer_0', 'kiefer_1'], 0), 'wS3': (('steinbruch', .5, 1), ['ihaus_7'], ('palisade_tall_spikes', .5), ['zeug_pick', 'handcart_1', 'stone_pile', 'erz2'], [], 0),
  'wF1': (('snowman', 1.6, 2), ['chaus_3'], ('fence_rock_long', .4), ['basket_celt_a', 'barrel_a', 'woodcord'], ['tanne_0'], 0), 'wF2': (('tent_big', .8, 1), ['tent_arab', 'langhaus', 'tent_arab'], ('palisade_rocks_short', .6), ['campfire', 'unyoked_chariot_celt', 'crate_a', 'wood_pile'], ['tanne_1', 'tanne_1'], 0)}
def dorf_zusatz(z):
    vx, vz = z['v']; wz_, hs_, zaun, kr, bm, fe = ZUSATZ[z['id']]; tz_ = z['haus']; n0 = len(obj); neu_ = []
    def suche(n, sk, r0, r1, luft, wluft):
        g_ = groesse(n) * sk * .56 if n not in BAUMHOCH else 1.6
        for i in range(420):
            q = r0 + (r1 - r0) * i / 420; b = i * 2.39996; x, y_ = vx + math.cos(b) * q, vz + math.sin(b) * q
            if frei(x, y_, g_ + luft) and sample(drw, x, y_) > g_ * .8 + wluft and sample(h, x, y_) > 1.6 and all(math.hypot(x - u['tx'], y_ - u['tz']) > g_ + 2.6 for u in tz_ + neu_) and float(np.ptp(sample(h, x + np.cos(np.arange(4) * 1.57) * g_, y_ + np.sin(np.arange(4) * 1.57) * g_))) < .9: return x, y_
    n, sk, k = wz_; o_ = suche(n, sk, 3, z['r'], .5, 1.2)
    if o_: setz(n, *o_, math.atan2(vx - o_[0], vz - o_[1]), sk, k=k)
    else: print('  kein Platz fürs Wahrzeichen', z['id'], n)
    for n in hs_:
        o_ = suche(n, 1., z['r'] * .72, z['r'] + 16, .9, 2.6)
        if o_ is None: print('  kein Platz', z['id'], n); continue
        _, wp = wegd(*o_); d_ = math.hypot(wp[0] - o_[0], wp[1] - o_[1]); zu = wp if d_ < 22 else (vx, vz); rot = math.atan2(zu[0] - o_[0], zu[1] - o_[1]); setz(n, *o_, rot)
        if 'haus' in n: neu_.append(tuer(n, *o_, rot))
    if zaun:
        q = z['r'] + 5; nz = int(6.283 * q / (groesse(zaun[0]) + .4)); g_ = groesse(zaun[0]) * .5
        for i in range(nz):
            b = i * 6.2832 / nz; x, y_ = vx + math.cos(b) * q, vz + math.sin(b) * q
            if R.random() < zaun[1] and sample(drw, x, y_) > g_ + 2.4 and sample(h, x, y_) > 1.5 and all(frei(x + t * math.sin(b) * g_ * .6, y_ - t * math.cos(b) * g_ * .6, 1.1) for t in (-1, 0, 1)) and all(math.hypot(x - u['tx'], y_ - u['tz']) > g_ + 2.5 for u in tz_ + neu_): setz(zaun[0], x, y_, -b + PI / 2)
    kram(vx, vz, kr, 8 if z['r'] < 40 else 14, z['r'] * .35, z['r'], wegd, tz_ + neu_)
    for n in bm:
        o_ = suche(n, .8, z['r'] * (.4 + .4 * R.random()), z['r'] + 12, 1.2, 3.)
        if o_: setz(n, *o_, R.random() * 6.28, .8 if n in BAUMHOCH else 1., k=3 if n in BAUMHOCH else 0)
    for i in range(fe):      # Beete und Blumenstreifen
        o_ = suche('mohn_0' if z['tal_'] == 'B' else 'gras3', 1., z['r'] * .5, z['r'] + 10, .6, 1.6)
        if o_: setz('mohn_0' if z['tal_'] == 'B' else 'gras3', *o_, R.random() * 6, .9, k=0)
    z['haus'] = tz_ + neu_; return len(obj) - n0
BAUMHOCH = {n for n, (g, v) in info.items() if g == 'baeume' and v['hi'][1] > 6}

def plan_bild(datei):
    """Grundrisse aller Städte und Dörfer zum Ansehen: PLAN=bild.png python3 tools/welt_aussen.py ..."""
    from PIL import Image, ImageDraw
    alle = [(s['v'], 118, s['name']) for s in STADT] + [(z['v'], z['r'] + 26 if len(z['id']) > 1 else 84, z['dorf']) for z in DZ + WN]; k = 420; sp = 6; B_ = Image.new('RGB', (k * sp, k * ((len(alle) + sp - 1) // sp)), 'white'); hell = (h - gf(h, 3)) * 60
    for nr, ((x, z), r, na) in enumerate(alle):
        f = k / (2 * r); a = np.arange(k) / f - r; xx, zz = np.meshgrid(x + a, z + a); g_ = sample(h, xx, zz); g = np.clip(150 + sample(hell, xx, zz), 60, 230)[..., None] * [.8, .9, .7]; g = np.where((sample(np.maximum(STADTPF, STADTWEG), xx, zz) > .5)[..., None], [205, 190, 160], g); g = np.where((sample(drw, xx, zz) < 1.6)[..., None], [220, 190, 130], g); g = np.where((g_ < .1)[..., None], [90, 130, 190], g); T_ = Image.fromarray(g.astype('u1')); d_ = ImageDraw.Draw(T_); p = lambda q: ((q[0] - x + r) * f, (q[1] - z + r) * f)
        for i, o in enumerate(w0['obj'] + obj):
            if abs(o[1] - x) > r + 15 or abs(o[3 if i < n_obj else 2] - z) > r + 15: continue
            n, ox, oz, rot, sk = (o[0], o[1], o[3], o[4], o[5]) if i < n_obj else o[:5]; g2, n2 = n.split('/'); R_ = recht(n2, ox, oz, rot, sk) if n2 not in BAUMHOCH else recht('barrel_a', ox, oz, 0, 3); d_.polygon([p(q) for q in R_], fill=(120, 120, 130) if i < n_obj else (40, 120, 40) if g2 == 'baeume' else (170, 80, 60) if g2 == 'orte' else (90, 60, 40), outline='black')
        for s in STAEDTE:
            if s['name'] == na:
                for l in s['laeden']: t = l['h']; d_.line([p((t['x'], t['z'])), p(l['stand'])], fill='yellow', width=2); d_.text(p((t['x'], t['z'])), l['art'], fill='white')
                for t in s['haus'] + [s['schloss']]: d_.line([p((t['x'], t['z'])), p((t['tx'], t['tz']))], fill='cyan')
                for q in s['laternen']: u, v = p(q); d_.ellipse([u - 2, v - 2, u + 2, v + 2], fill='orange')
        d_.text((6, 6), na, fill='black'); B_.paste(T_, (nr % sp * k, nr // sp * k))
    B_.save(datei)
