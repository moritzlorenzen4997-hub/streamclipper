"""Frostkrone bekommt eigene Häuser: tauscht in welt.json die Modellnamen gegen die f-Familie (gleiche Plätze, gleiche Türen).
Nach jedem Lauf von tools/welt.py aufrufen, danach: tools/fussabdruck.py nur fhaus_0 … fmarkt"""
import json, math
P = 'assets/welt/welt.json'; w = json.load(open(P))
FEST = {'halle': 'fhalle', 'bhalle': 'fhalle', 'taverne': 'ftaverne', 'schmiede': 'fschmiede', 'markt': 'fmarkt', 'ghaus_1': 'fhaus_2', 'ghaus_9': 'fhaus_2', 'ghaus_5': 'fhaus_3', 'ghaus_2': 'fhaus_4', 'ghaus_6': 'fhaus_4', 'bhaus_0': 'fhaus_6', 'bhaus_8': 'fhaus_6', 'bhaus_3': 'fhaus_7', 'bhaus_5': 'fhaus_7', 'chaus_1': 'fhaus_5', 'chaus_3': 'fhaus_5'}
FEST |= {f'ghaus_{i}': 'fhaus_5' for i in (0, 3, 4, 7, 8, 10, 11)}
def neu(n, x, z): return f'fhaus_{int(abs(x * 7.3 + z * 3.1)) % 2}' if n == 'langhaus' else FEST.get(n, n)       # Langhäuser wechseln nach Ort ab
O = [(z['v'], z['r']) for z in w['zonen'] if z['id'] == 'F'] + [(z['v'], z['r']) for z in w['weiler'] if z['id'].startswith('wF')] + [(s['v'], s['r']) for s in w['staedte'] if s['id'] == 'stF']; k = 0
for o in w['obj']:
    if not o[0].startswith('orte/') or not any(math.hypot(o[1] - v[0], o[3] - v[1]) < r + 14 for v, r in O): continue
    m = 'orte/' + neu(o[0][5:], o[1], o[3]); k += m != o[0]; o[0] = m
nach = {(round(o[1], 1), round(o[3], 1)): o[0][5:] for o in w['obj']}
def haus(h):
    """Einträge der Orte folgen dem Objekt am selben Platz"""
    if isinstance(h, dict):
        if 'n' in h and 'tx' in h: h['n'] = next((nach[q] for d in (0, .1, -.1) for e in (0, .1, -.1) if (q := (round(h['x'] + d, 1), round(h['z'] + e, 1))) in nach and nach[q][0] == 'f' and neu(h['n'], h['x'], h['z'])[:3] == nach[q][:3]), h['n'])
        for v in h.values(): haus(v)
    elif isinstance(h, list):
        for v in h: haus(v)
for z in w['zonen'] + w['weiler'] + w['staedte'] + w['poi']:
    if z['id'] in ('F', 'stF') or z['id'].startswith('wF'): haus(z)
json.dump(w, open(P, 'w'), separators=(',', ':'), ensure_ascii=False); print(k, 'Häuser getauscht')
