"""Baut die Modelle für das Spiel. Aufruf: build_assets.py <0ad-art-Ordner> <js-Ordner> <Ziel> [gruppe ...]"""
import sys, json, os, traceback
from ad_model import *
art, js, ziel = sys.argv[1:4]; nur = set(sys.argv[4:]); info = {}
def lauf(gruppe, f):
    if nur and gruppe not in nur: return
    c = Conv(art, f'{ziel}/{gruppe}'); c.js = js; info[gruppe] = {}
    f(c, info[gruppe]); json.dump(info[gruppe], open(f'{ziel}/{gruppe}/info.json', 'w'), indent=0, sort_keys=True)
    print(gruppe, len(info[gruppe]), sum(os.path.getsize(os.path.join(r, x)) for r, _, y in os.walk(f'{ziel}/{gruppe}') for x in y) // 1000000, 'MB')
def st(c, I, name, a, **k):
    try:
        r = c.statisch(name, a, **k)
        if r: I[name] = r
    except Exception as e: print('FEHLER', name, repr(e)[:160])

def baeume(c, I):
    B = dict(eiche='oak_large', eiche2='oak_new', eiche3='oak_hungarian', buche='european_beech', birke='euro_birch_tree', ahorn='maple_autumn', herbst='oak_new_aut', tanne='fir_tree', kiefer='pine_black', apfel='apple', apfelbl='apple_bloom', kirsche='cherryblossom', pappel='poplar', weide='willow_a', tot='temperate_dead_forest', toteiche='oak_dead', totpappel='poplar_dead', totkiefer='pine_black_dead', totulme='elm_dead', totzeder='cedar_atlas_dead', tot2='dead_a_1', tot3='dead_a_2', lavendel='lavender_bush_01', mohn='poppy_bush_01')
    for n, a in B.items():
        for i in range(3 if n in ('eiche2', 'birke', 'tanne', 'tot', 'kiefer', 'totpappel', 'toteiche', 'eiche3') else 1): st(c, I, f'{n}_{i}', f'flora/trees/{a}.xml', seed=i * 7 + 1, scale=.72)
    for n, a in dict(busch='bush_tempe_la', busch2='bush_tempe_me', busch3='bush_temperate_autumn', beere='berry_bush', farn='ferns', schilf='reeds_pond_lush_a', schilf2='cattails', trocken='bush_tempe_la_dry', pilz='foliagebush').items(): st(c, I, n, f'props/flora/{a}.xml', scale=.6)
    for n, a in dict(gras='grass_soft_large', gras2='grass_field_lush_tall', gras3='grass_field_flowering_tall', gras4='grass_soft_dry_large', gras5='grass_field_parched_tall', gras6='grass_tufts_a', blume='flower_bright', weizen='farming_wheat_harvest_a', seerose='water_lillies', gras7='grass_temp_field', gras8='grass_field_bloom_short').items(): st(c, I, n, f'props/flora/{a}.xml', scale=.45)
    for n, a in dict(fels='stone_granite_large', fels2='stone_granite_med', fels3='stone_granite_boulder', fels4='stone_granite_peak', fels5='highland1_moss', fels6='highland2', fels7='stone_temperate_cubic_weathered', fels8='highland_c', erz='metal_temperate_round', erz2='metalmine_temperate_slabs', steinbruch='stonemine_temperate_quarry', fels9='stone_savanna_furrowed', kueste='shoreline_large').items(): st(c, I, n, f'geology/{a}.xml', scale=.8)

def orte(c, I):
    S = .72
    for i in range(12): st(c, I, f'ghaus_{i}', 'structures/gauls/house.xml', seed=i * 13 + 1, scale=S)
    for i in range(10): st(c, I, f'bhaus_{i}', 'structures/britons/house.xml', seed=i * 13 + 1, scale=S)
    for i in range(10): st(c, I, f'ihaus_{i}', 'structures/iberians/house.xml', seed=i * 13 + 1, scale=S)
    for i in range(5): st(c, I, f'chaus_{i}', 'structures/celts/house.xml', seed=i * 13 + 1, scale=S)
    L = dict(schmiede='gauls/blacksmith', bschmiede='britons/blacksmith', ischmiede='iberians/blacksmith', taverne='celts/tavern', markt='gauls/market', bmarkt='britons/market', imarkt='iberians/market', hof='gauls/farmstead', bhof='britons/farmstead', ihof='iberians/farmstead', lager='gauls/storehouse', blager='britons/storehouse', ilager='iberians/storehouse', turm='gauls/scout_tower', bturm='britons/scout_tower', iturm='iberians/scout_tower', holzturm='gauls/wooden_tower', burg='britons/fortress', gburg='gauls/fortress', halle='gauls/civic_centre', bhalle='britons/civic_centre', langhaus='celts/longhouse', tempel='celts/temple', btempel='britons/temple', stall='gauls/stable', werkstatt='gauls/workshop', kaserne='britons/barracks', steinkreis='celts/stone_monument', mauer='britons/wall_long', mauertor='britons/wall_gate', mauerturm='britons/wall_tower', imauer='iberians/wall_long', imauertor='iberians/wall_gate', steg='celts/dock', boot='celts/rowboat', fboot='celts/fishing_boat', kult='gauls/cult_statue', muehle='celts/special', gehege='celts/plot_corral', mausoleum='global/mausoleum', wunder='britons/wonder', theater='gauls/theater')
    for n, a in L.items(): st(c, I, n, f'structures/{a}.xml', scale=S)
    for n in ('gravestone', 'plot_field_new', 'plot_field_3D_8x8', 'tent_big', 'tent_arab', 'destruct_stone_4x4', 'destruct_stone_3x3', 'destruct_stone_6x6', 'destruct_celt_pieces', 'destruct_gaul_civic_center', 'destruct_wood_3x3', 'destruct_brit_cc', 'destruct_iber_pieces'): st(c, I, n, f'structures/{n}.xml', scale=S)
    c2 = Conv(art, c.out); c2.mesh_nur = 1
    for i, m in enumerate(('structural/gaul_civic_centre_destroyed.dae', 'structural/celt_broch_wall.dae')):
        try: c.teile_direkt = [(c.mesh(m), dict(baseTex='structural/celt_struct_1.dds', normTex='structural/celt_struct_1_norm.png'), 'player_trans', np.eye(4), m)]; o = c.teile; c.teile = lambda *a, **k: c.teile_direkt; st(c, I, f'ruine_{i}', 'x', scale=S)
        finally: c.teile = o

def dinge(c, I):
    c.ersatz = True
    S = .5; E = 'props/special/eyecandy/'
    for n in 'amphorae anvil awning_wood_large barrel_a barrel_a_celt_sword_heap barrel_a_empty_01 basket_celt_a bench_1 block_granite blocks_granite_pile_a box box_pile brick_pile_01 campfire celt_sword_heap_01 column_doric column_doric_fallen column_doric_fallen_b crate_a crate_pile dead_bull_head fence_rock_long fence_rock_short fence_stone_long fence_stone_short fence_stone_stub food_sack handcart_1 handcart_1_broken hay_cart hay_large hay_small obelisk obelisk_b plank_pile_big_01 produce_bin_a produce_bins sack_1 shipwreck_hull shipwreck_ram_bow shipwreck_sail_boat skeleton skeleton_propped snowman standing_stones statue_aphrodite_huge statue_aphrodite_small statues_roman statues_ptol stone_pile storehouse_tools_heap sword_rack table1_long table1_short table_rectangle table_square treasure_persian_food_big treasure_persian_metal_big treasure_persian_metal_small treasure_weapons unyoked_chariot_celt vase waterbin_a well_1_a well_1_b wheel_laying wood_pile wood_pile_1_a woodcord wood_sm_pile_a ptol_statues_dog_base'.split(): st(c, I, n, E + n + '.xml', scale=S)
    for n in 'palisade_rocks_long palisade_rocks_short palisade_rocks_gate palisade_rocks_tower palisade_rocks_watchtower palisade_rocks_fort palisade_tall_spikes wagon_four_wheel_empty wagon_two_wheel_empty palisade_small_spikes'.split(): st(c, I, n, 'props/special/' + n + '.xml', scale=S * 1.2)
    for n in 'megalith_a megalith_b1 celt_tavern_table blacksmith_armorstand_armor'.split(): st(c, I, n, 'props/structures/celts/' + n + '.xml', scale=S)
    W = .4215
    for n, a in dict(schwert='csword', gladius='gladius', falcata='falcata', spatha='spatha', breitschwert='broadsword', langschwert='longsword_mauryan', dolch='dagger', axt='axe_single', doppelaxt='axe_double', zweihandaxt='axe_twohanded_mauryan', keule='kush_nubian_mace', streitkolben='mace_mauryan', rhomphaia='rhomphaia', speer='spear', bogen='bow_recurve', stab='iber_healer_staff', pfeil='arrow_front', khopesh='khopesh', saebel='xiphos').items(): st(c, I, 'w_' + n, f'props/units/weapons/{a}.xml', scale=W)
    d = art + '/actors/props/units/shields'; k = [x for x in sorted(os.listdir(d)) if x.startswith(('gaul_shield_spear', 'brit', 'iber'))][::4][:8]
    for i, x in enumerate(k): st(c, I, f'schild_{i}', f'props/units/shields/{x}', scale=W)
    for n in ('hammer', 'axe', 'hoe', 'pick', 'shovel', 'sickle', 'basket'): 
        f = [os.path.relpath(os.path.join(r, x), art + '/actors') for r, _, y in os.walk(art + '/actors/props') for x in y if n in x and 'units' in r and 'weapon' not in r]
        if f: st(c, I, 'zeug_' + n, sorted(f, key=len)[0], scale=W)

Q = 'quadraped/'
def tiere(c, I):
    T = dict(wolf=('wolf', 1.0, dict(geh='wolf_walk', lauf='wolf_run', steh='wolf_idle_01', steh2='wolf_idle_02', angriff='wolf_attack_01', angriff2='wolf_attack_02', tod='wolf_death_01', tod2='wolf_death_02')), reh=('deer', 1.25, dict(geh='deer_walk_01', lauf='deer_run_01', steh='deer_idle_01', steh2='deer_idle_03', tod='deer_death_01')), baer=('bear_brown', 1.35, dict(geh='bear_walk', lauf='bear_run', steh='bear_idle_01', steh2='bear_idle_03', angriff='bear_attack_01', angriff2='bear_attack_02', tod='bear_death_01')), eber=('boar', .95, dict(geh='animal_boar_walk_01', lauf='animal_boar_run_01', steh='animal_boar_idle_01', angriff='animal_boar_attack_01', tod='animal_boar_death_01')), huhn=('chicken', .42, dict(geh='chicken_walk', lauf='chicken_run_01', steh='chicken_idle_01', steh2='chicken_idle_02', tod='chicken_death')), kuh=('cow', 1.6, dict(geh='bovidae_walk', lauf='bovidae_run', steh='bovidae_idle_a', steh2='bovidae_feeding', tod='bovidae_death_a', tod2='bovidae_death_b')), pferd=('horse_celtic', 2.0, dict(geh='horse_walk', lauf='horse_gallop', steh='horse_idle_01', steh2='horse_idle_02', tod='horse_death_01', tod2='horse_death_02')), fuchs=('fox_red', .55, dict(geh='fox_walk', lauf='fox_run', steh='fox_idle', steh2='fox_feeding', tod='fox_death')), ziege=('goat', 1.05, dict(geh='goat_walk', steh='goat_idle_01', steh2='goat_idle_02', tod='goat_death')), schaf=('sheep1', 1.0, dict(geh='sheep_walk', lauf='sheep_run', steh='sheep_idle_01', steh2='sheep_idle_02', tod='sheep_death')), hase=('rabbit1', .32, dict(geh='rabbit_walk', steh='rabbit_idle_01', steh2='rabbit_idle_02', tod='rabbit_death')), schwein=('pig1', .85, dict(geh='animal_pig_walk_01', lauf='animal_pig_run_01', steh='animal_pig_idle_01', steh2='animal_pig_feeding_01', tod='animal_pig_death_01')), hund=('mastiff', .8, dict(lauf='mastiff_run', steh='mastiff_idle', steh2='mastiff_idle2', angriff='mastiff_attack', tod='mastiff_death')), kraehe=('crow', .3, dict(flug='../other/crow_flight', gleit='../other/crow_glide')), drache=('dragon', 2.5, dict()))
    # danach: ragdoll.py <tier>.gltf tier (Bodenkontakt der Todesaufnahmen, Pferdehaare)
    for n, (a, h, cl) in T.items():
        if os.environ.get('NUR') and n not in os.environ['NUR'].split(): continue
        try: I[n] = c.figur(n, f'fauna/{a}.xml', {k: Q + v + '.dae' for k, v in cl.items()}, hoehe=h, wurzel='Figur')
        except Exception as e: print('FEHLER', n, repr(e)[:160])

def menschen(c, I):
    # danach: ragdoll.py anim.gltf mensch (gerechnete Stürze tod3-tod7, schleuder, todboss)
    S = .4215; SK = ('weapon', 'shield', 'sheath', 'head', 'quiver', 'arrow', 'bow')
    A = dict(geh='citizen/walk_relax_m', gehf='citizen/walk_relax_f', lauf='citizen/jog_m', lauff='citizen/jog_f', renn='citizen/run', steh='citizen/idle_relax_m_a', steh2='citizen/idle_relax_m_c', steh3='citizen/idle_relax_m_f', stehf='citizen/idle_relax_f', stehf2='citizen/idle_relax_f_long', bau='citizen/build', bet='citizen/pray', heil='citizen/healing_m',
        holz='gatherer/gather_wood', erz='gatherer/gather_mine', ernte='gatherer/farming', saat='gatherer/seeding', beeren='gatherer/gather_berries', obst='gatherer/gather_fruit_m', schlachten='gatherer/gather_meat', traghk='gatherer/carry_wood_m', tragkorn='gatherer/carry_grain_f', trag='gatherer/idle_carry_grain_f', gehaxt='gatherer/walk_axe', gehhacke='gatherer/walk_hoe', stehhacke='gatherer/idle_hoe_01', stehaxt='gatherer/idle_axe_02',
        kampf='infantry/swordsman/idle_ready_shield_01', kampfgeh='infantry/swordsman/walk_ready_shield', kampflauf='infantry/swordsman/run_ready_shield', hieb='infantry/swordsman/attack_melee_shield_01', hieb2='infantry/swordsman/attack_melee_shield_03', hieb3='infantry/swordsman/attack_melee_shield_05', zwei='infantry/swordsman/attack_melee_2h_01', zwei2='infantry/swordsman/attack_melee_2h_03', stoss='infantry/spearman/attack_melee_01', schuss='infantry/archer/attack_ranged', bogen='infantry/archer/idle_ready', axthieb='infantry/axe/attack_melee_shield_01', dolch='infantry/knife/attack_melee_knife_a', wache='infantry/spearman/idle_relax_shield_01', wachgeh='infantry/spearman/walk_relax_shield', tod='infantry/death_a', tod2='infantry/death_b', jubel='infantry/promotion', angel='fisher/' + sorted(os.listdir(art + '/animation/biped/fisher'))[0][:-4])
    I['anim'] = c.figur('anim', 'units/gauls/infantry_spearman_b.xml', {k: f'biped/{v}.dae' for k, v in A.items()}, skip=SK, scale=S, wurzel='Figur', fps=15)
    rot, blau, gruen, braun, grau, gelb, dunkel, weiss, violett = (128, 44, 34), (52, 74, 108), (70, 88, 46), (104, 78, 52), (92, 90, 86), (150, 116, 52), (44, 40, 42), (190, 180, 160), (90, 60, 100)
    F = [('m_bauer1', 'gauls/infantry_swordsman_b', 2, 'm2', braun), ('m_bauer2', 'gauls/infantry_spearman_b', 1, 'm1', braun), ('m_bauer3', 'britons/infantry_slinger_b', 4, 'm5', gruen), ('m_bauer4', 'iberians/infantry_javelinist_b', 1, 'm11', gruen), ('m_bauer5', 'spartans/helot_male', 1, 'm9', grau), ('m_bauer6', 'macedonians/infantry_archer_b', 1, 'm4', blau), ('m_bauer7', 'gauls/infantry_swordsman_b', 5, 'm10', blau), ('m_alter', 'gauls/infantry_swordsman_b', 7, 'm3', grau), ('m_schmied', 'global/slave', 1, 'm6', braun),
        ('m_wache1', 'gauls/infantry_swordsman_e', 3, 'm7', blau), ('m_wache2', 'gauls/infantry_spearman_e', 1, 'm8', blau), ('m_ritter', 'gauls/hero_infantry_swordsman_brennus', 1, 'm10', blau), ('m_hauptmann', 'gauls/infantry_spearman_e', 3, 'm3', blau), ('m_gauner1', 'britons/infantry_spearman_e', 2, 'm6', dunkel), ('m_gauner2', 'iberians/infantry_swordsman_e', 3, 'm4', dunkel), ('m_gauner3', 'gauls/infantry_spearman_b', 4, 'm8', dunkel), ('m_gauner4', 'britons/infantry_slinger_b', 1, 'm9', rot), ('m_einauge', 'gauls/hero_infantry_swordsman_brennus', 3, 'm3', rot), ('m_priester', 'celts/healer', 1, 'm3', weiss), ('m_adel', 'romans/hero_infantry_swordsman_maximus', 1, 'm1', violett),
        ('f_1', 'celts/female_citizen', 1, 'f1', rot), ('f_2', 'celts/female_citizen', 5, 'f2', blau), ('f_3', 'celts/female_citizen', 9, 'f3', gelb), ('f_4', 'romans/female_citizen', 1, 'f4', violett), ('f_5', 'iberians/female_citizen', 2, 'f5', gruen), ('f_6', 'britons/hero_infantry_swordsman_boudicca', 1, 'f6', gruen), ('f_7', 'celts/female_citizen', 13, 'f7', gruen), ('f_8', 'iberians/female_citizen', 5, 'f8', rot)]
    for n, a, sd, k, t in F:
        c.team = np.array(t, float)
        try: I[n] = c.figur(n, f'units/{a}.xml', {}, seed=sd, skip=SK, scale=S, kopf=dict(k=k), wurzel='Figur')
        except Exception as e: print('FEHLER', n, repr(e)[:160])
    for n, k, fem in (('k_1', 'k1', 0), ('k_2', 'k2', 0), ('k_3', 'k3', 1), ('k_4', 'k4', 1)):
        c.team = np.array(gruen if k in 'k1k3' else rot, float); I[n] = c.figur(n, f"units/{'celts/female_citizen' if fem else 'gauls/infantry_swordsman_b'}.xml", {}, seed=3 + int(k[1]), skip=SK, scale=S, kopf=dict(k=k, f=1.25), wurzel='Figur')

def boden(c, I):
    """Bodenbilder: Farbe + Höhe im Alpha-Kanal, dazu Normalen"""
    B = dict(gras='temperate/grass_04', wiese='temperate/grass_02', erde='temperate/mud_01', wald='temperate/forestfloor_003', fels='temperate/cliff_01', pflaster='temperate/paving_001', matsch='temp_mud_a', tot='temperate_autumn/forestfloor_004', asche='alpine_arctic/gravel_dirt_01', schnee='alpine_snow_a', dunkel='alpine_arctic/cliff_02', sand='baltic_nordic/dirt_rocks_01')
    def lade(p):
        for e in ('.png', '.dds'):
            if os.path.exists(f'{art}/textures/terrain/types/{p}{e}'): return Image.open(f'{art}/textures/terrain/types/{p}{e}').convert('RGB')
    for n, p in B.items():
        a = lade(p)
        if a is None: print('fehlt', p); continue
        a = a.resize((1024, 1024), Image.LANCZOS); g = np.asarray(a.convert('L'), float); from scipy.ndimage import gaussian_filter as gf
        h = g - gf(g, 40, mode='wrap'); h = np.clip(128 + h * 1.6, 0, 255); x = np.asarray(a, float); m = gf(x, (90, 90, 0), mode='wrap'); x = np.clip(x - m + x.mean((0, 1)) * .6 + m * .4, 0, 255)
        nr = lade(p + '_norm')
        if nr is None:
            q = gf(h, 1, mode='wrap'); dx = (np.roll(q, 1, 1) - np.roll(q, -1, 1)) / 40; dy = (np.roll(q, 1, 0) - np.roll(q, -1, 0)) / 40; v = np.stack([dx, dy, np.ones_like(dx)], -1); v /= np.linalg.norm(v, axis=-1, keepdims=True); nr = Image.fromarray(((v * .5 + .5) * 255).astype('uint8'))
        Image.fromarray(np.dstack([x, h]).astype('uint8')).save(f'{c.out}/{n}.webp', quality=88, method=4); nr.resize((1024, 1024), Image.LANCZOS).convert('RGB').save(f'{c.out}/{n}_n.webp', quality=90, method=4); I[n] = [int(q) for q in x.mean((0, 1))]
    for n in ('water_1',):
        pass
for n in ('boden', 'baeume', 'orte', 'dinge', 'tiere', 'menschen'): lauf(n, globals()[n])
