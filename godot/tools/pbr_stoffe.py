#!/usr/bin/env python3
"""Pflegt die PBR-Werte aller glTF-Materialien (mehrfach ausführbar): Rauheit je Stoff, Metall, Relief.
   python3 tools/pbr_stoffe.py            -> assets/{orte,dinge,menschen,tiere,alt}"""
import glob, json, os, re, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as gf
#            Kennung                                            Stoff
ART = [(r'chainmail|helmet_(?!old|hele_kausia)|cuirass|_boss_|orle|anvil|prop_weap|khopesh|bronze|statues_gold|greaves|peytral|battersea|metal_round|slab_.*metal', 'metall'),
       (r'null_white', None), (r'hay|turf|roof_round|basket|grass|thatch', 'stroh'), (r'marble|column|tile|hele_props|hele_decor|obelisk|relief|ptol|statue', 'glattstein'),
       (r'stone|rock|granite|broch|wall_diff|celt_wall|foundation|gravestone|megalith|rubble|mausoleum', 'stein'),
       (r'horse_hair|hair', 'haar'), (r'animal|horse|mastiff|fur', 'fell'), (r'sail|tent|sack|blanket|dress|tunic|pants|druid|citizen|padded|kausia|linothorax|brennus|helmet_old', 'tuch'),
       (r'wood|palisade|ship|scaffold|artillery|structs_nature|cart|wagon|kyrenia|tools|well|crate|barrel|struct|celt_prop|iber|shield', 'holz')]
#          rauh  metall Relief Feinheit
WERT = {'metall': (.42, .72, 1.0, .5), 'stroh': (.98, 0, 1.5, 1.0), 'glattstein': (.48, 0, .7, .5), 'stein': (.93, 0, 1.6, 1.0), 'haar': (.62, 0, .8, .8), 'fell': (.88, 0, .9, .8), 'tuch': (.96, 0, .8, .6), 'holz': (.80, 0, 1.45, 1.0)}
ALT = {'M_metal': (.38, .72, 1.1), 'M_x0': (.30, .72, 1.0), 'M_bone': (.62, 0, 1.3), 'M_rock': (.95, 0, 1.6), 'M_leather': (.52, 0, 1.3), 'M_hLeder': (.46, 0, 1.4), 'M_hSchuh': (.62, 0, 1.4), 'M_skin': (.50, 0, 1.0), 'M_hTeil': (.42, .35, 1.2)}
def art(n):
    for k, a in ART:
        if re.search(k, n): return a
def relief(quelle, ziel, staerke):
    im = Image.open(quelle).convert('RGB'); g = max(im.size)
    if g > 512: im = im.resize([max(4, q * 512 // g) for q in im.size], Image.LANCZOS)
    l = np.asarray(im.convert('L'), float) / 255; w = lambda s: gf(l, s, mode='wrap')
    # Feines Relief aus der Zeichnung; großflächige Helligkeit (gemalter Schatten) bleibt draußen
    h = (w(.6) - w(3)) * 1.0 + (w(2) - w(9)) * .8; h = np.tanh(h * 5) / 5
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)); k = 3.2 * staerke
    n = np.dstack([-dx * k, dy * k, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); Image.fromarray(((n * .5 + .5) * 255).round().astype('uint8')).save(ziel, quality=88)
def glanz(quelle, ziel):
    l = np.asarray(Image.open(quelle).convert('L').resize((256, 256)), float) / 255; v = np.clip((l - l.mean()) / (l.std() * 2 + 1e-3), -1, 1)
    m = np.clip(.78 + .4 * v, .15, 1); Image.fromarray(np.dstack([np.full_like(l, 255), 255 * np.clip(.52 - .22 * v, .2, .95), 255 * m]).astype('uint8')).save(ziel, quality=90)
zahl = {}
neu = set()
for d in sys.argv[1:] or ['orte', 'dinge', 'menschen', 'tiere', 'alt']:
    # Glanzbilder aus 0AD: Metall dort eintragen, wo die Fläche wirklich blank ist
    for f in glob.glob(f'assets/{d}/tex/*_spec_r.jpg'):
        a = np.asarray(Image.open(f).convert('RGB'), float).copy(); stoff = art(os.path.basename(f)); g = a[..., 1] / 255
        b = np.clip((.80 - g) / .25, 0, 1) if stoff == 'metall' else np.clip((.56 - g) / .16, 0, 1)
        if abs(a[..., 2].mean() - 255 * b.mean()) > 4: a[..., 2] = 255 * b; Image.fromarray(a.astype('uint8')).save(f, quality=92)
    for f in sorted(glob.glob(f'assets/{d}/*.gltf')):
        j = json.load(open(f)); alt = json.dumps(j)
        for m in j.get('materials', []):
            p = m.setdefault('pbrMetallicRoughness', {}); n = m.get('name', ''); t = p.get('baseColorTexture')
            if d == 'alt':
                if n in ALT: p['roughnessFactor'], p['metallicFactor'] = ALT[n][:2]; m.get('normalTexture', {})['scale'] = ALT[n][2]
                continue
            if n[:2] in ('K_', 'H_'): p['roughnessFactor'] = .52 if n[0] == 'K' else .60; continue
            if not t or t.get('index') is None: continue
            uri = j['images'][j['textures'][t['index']]['source']]['uri']; a = art(os.path.basename(uri).lower())
            if a is None: continue
            zahl[a] = zahl.get(a, 0) + 1; r, me, tief, fein = WERT[a]; tex = f'assets/{d}/{uri}'; stamm = re.sub(r'\.\w+$', '', uri)
            def dazu(u):
                for i, x in enumerate(j['images']):
                    if x.get('uri') == u: break
                else: j['images'].append(dict(uri=u)); i = len(j['images']) - 1
                for k, x in enumerate(j['textures']):
                    if x.get('source') == i: return k
                q = dict(source=i); 
                if j.get('samplers'): q['sampler'] = 0
                j['textures'].append(q); return len(j['textures']) - 1
            if 'normalTexture' not in m:
                z = stamm + '_hn.jpg'
                if not os.path.exists(f'assets/{d}/{z}'): relief(tex, f'assets/{d}/{z}', fein); neu.add(z)
                m['normalTexture'] = dict(index=dazu(z))
            m['normalTexture']['scale'] = tief if '_hn' in j['images'][j['textures'][m['normalTexture']['index']]['source']]['uri'] else round(min(tief, 1.35), 2)
            if a == 'metall' and 'metallicRoughnessTexture' not in p:
                z = stamm + '_hr.jpg'
                if not os.path.exists(f'assets/{d}/{z}'): glanz(tex, f'assets/{d}/{z}'); neu.add(z)
                p['metallicRoughnessTexture'] = dict(index=dazu(z))
            if 'metallicRoughnessTexture' in p: p['metallicFactor'] = .72; p['roughnessFactor'] = dict(stein=1., holz=.95, metall=.85, glattstein=.72, tuch=1., stroh=1.).get(a, .95)
            else: p['roughnessFactor'], p['metallicFactor'] = r, me
        if json.dumps(j) != alt: json.dump(j, open(f, 'w'), separators=(',', ':'))
print('Stoffe', zahl, 'neue Bilder', len(neu))
