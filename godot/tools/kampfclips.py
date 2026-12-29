"""Holt die Kampfbewegungen (30 Bilder je Sekunde) und hängt sie an anim.gltf. Aufruf: kampfclips.py <0ad-art-Ordner> <Zwischenordner>
axthieb und schleuder waren als Angriff unbrauchbar: das eine ohne Skelett, das andere ein Sturz."""
import sys, json, os, zlib, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from ad_model import *
from ragdoll import Datei
I = 'biped/infantry/'
A = dict(hieb='swordsman/attack_melee_shield_01', hieb2='swordsman/attack_melee_shield_03', hieb3='swordsman/attack_melee_shield_05', hieb4='swordsman/attack_melee_shield_02', hieb5='swordsman/attack_melee_shield_04', hieb6='swordsman/attack_melee_shield_06',
    arm1='swordsman/attack_melee_shieldarm_01', arm2='swordsman/attack_melee_shieldarm_02', arm3='swordsman/attack_melee_shieldarm_03', zwei='swordsman/attack_melee_2h_01', zwei2='swordsman/attack_melee_2h_03', zwei3='swordsman/attack_melee_2h_02', zwei4='swordsman/attack_melee_2h_04',
    dolch='knife/attack_melee_knife_a', dolch2='knife/attack_melee_knife_b', dolch3='knife/attack_melee_knife_c', stoss='spearman/attack_melee_01', wurf='javelinist/attack_ranged', wurf2='slinger/attack_ranged')
art, zw = sys.argv[1:3]; p = 'assets/menschen/anim.gltf'
c = Conv(art, zw); c.js = ''
c.figur('kampf', 'units/gauls/infantry_spearman_b.xml', {k: I + v + '.dae' for k, v in A.items()}, skip=('weapon', 'shield', 'sheath', 'head', 'quiver', 'arrow', 'bow'), scale=.4215, wurzel='Figur', fps=30)
Q, D = Datei(zw + '/kampf.gltf'), Datei(p); nr = {n['name']: i for i, n in enumerate(D.N) if 'mesh' not in n}
D.raus(list(A) + ['axthieb'])
for a in Q.j['animations']:
    an = dict(name=a['name'], channels=[], samplers=[]); zeit = {}
    for k in a['channels']:
        n = Q.N[k['target']['node']]['name']; s = a['samplers'][k['sampler']]
        if n not in nr: continue
        t = s['input']; zeit.setdefault(t, None)
        if zeit[t] is None: zeit[t] = D.neu(np.asarray(Q.acc(t)).reshape(-1), 'SCALAR', True)
        an['samplers'].append(dict(input=zeit[t], output=D.neu(np.asarray(Q.acc(s['output'])), 'VEC4' if k['target']['path'] == 'rotation' else 'VEC3'), interpolation='LINEAR')); an['channels'].append(dict(sampler=len(an['samplers']) - 1, target=dict(node=nr[n], path=k['target']['path'])))
    D.j['animations'].append(an); print(a['name'], len(an['channels']), max(D.acc(z).max() for z in zeit.values()))
D.sichern()
