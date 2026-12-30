"""Bruch-, Hack- und Schrittgeräusche aus echten Aufnahmen (0 A.D., CC BY-SA 3.0), geschichtet und angeglichen.
Aufruf: python3 tools/aufnahmen.py <0ad>/binaries/data/mods/public/audio assets/ton"""
import subprocess, sys, os, numpy as np
from concurrent.futures import ThreadPoolExecutor
A, Z = sys.argv[1], sys.argv[2]; R = 44100; _l = {}
HOLZ, BAU, FELS, FUSS, WUCHT = 'resource/lumbering/', 'resource/construction/', 'resource/mining/', 'actor/singlesteps/', 'attack/destruction/'
def lad(n):
    if n not in _l:
        r = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{A}/{n}.ogg', '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
        x = np.frombuffer(r, np.float32).astype(float).copy(); e = np.abs(x); k = np.argmax(e > e.max() * .08); _l[n] = x[max(0, k - 200):] / e.max()
    return _l[n]
def tonh(x, f):              # f > 1 höher und kürzer
    return np.interp(np.arange(0, len(x) - 1, f), np.arange(len(x)), x)
def filt(x, tief=0, hoch=0):  # tief: unterhalb weg, hoch: oberhalb weg
    F = np.fft.rfft(x); fr = np.fft.rfftfreq(len(x), 1 / R)
    if tief: F *= 1 / np.sqrt(1 + (tief / np.maximum(fr, 1)) ** 4)
    if hoch: F *= 1 / np.sqrt(1 + (fr / hoch) ** 4)
    return np.fft.irfft(F, len(x))
def misch(lagen, dauer, sp=.8, tief=0, hoch=0, saett=1.0, hall=0.0):
    y = np.zeros(int(dauer * R))
    for n, t, g, f in lagen:
        x = tonh(lad(n), f) * g; i = int(t * R); m = min(len(x), len(y) - i)
        if m > 0: y[i:i + m] += x[:m]
    if hall:                   # kurzer Nachklang im Freien
        r = np.random.default_rng(len(lagen)); h = r.normal(size=int(.5 * R)) * np.exp(-np.arange(int(.5 * R)) / R * 11); h = filt(h, 180, 2600); h /= np.sqrt((h ** 2).sum()); n = len(y) + len(h); y = y + hall * np.fft.irfft(np.fft.rfft(y, n) * np.fft.rfft(h, n), n)[:len(y)]
    y = filt(y, tief or 35, hoch); y /= np.abs(y).max(); y = np.tanh(y * saett) / np.tanh(saett) * sp
    a = int(.12 * len(y)); y[-a:] *= np.linspace(1, 0, a) ** 1.5; return y
def schreib(n, y):
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', f'{Z}/{n}.ogg'], input=y.astype(np.float32).tobytes(), check=True)
r = np.random.default_rng(7); J = []
def neu(n, *a, **k): J.append((n, misch(*a, **k)))
b = lambda i: HOLZ + 'lumber_tree_%02d' % i
sturz = lambda i: HOLZ + 'lumber_treeexpire_%02d' % i
w = lambda i: BAU + 'con_wood_%02d' % i
s = lambda i: FELS + 'mine_stone_%02d' % i
# Axt oder Klinge im Stamm: trockener Schlag, tiefer Körper, abspringender Span
for q, i in enumerate([1, 3, 4, 5, 14, 20]): neu(f'hack_holz{q+1}', [(b(i), 0, 1, 1), (b(i), 0, .7, .62), (w(q + 1), .05, .22, 1.3)], .7, .85, saett=1.8, hall=.15)
# Holz zerbricht: Einschlag, mehrere Bretter splittern, Stücke klappern nach
for q in range(5):
    l = [(b([1, 3, 4, 14, 20][q]), 0, .9, .8), (sturz(2 + q % 3), 0, .75, 1.35 + q * .08)]
    for k in range(6): l.append((w(1 + (q * 5 + k * 3) % 16), .10 + k * .09 + r.uniform(0, .07), .55 * .82 ** k, r.uniform(.7, 1.25)))
    neu(f'bruch_holz{q+1}', l, 1.5, .9, saett=2.0, hall=.18)
# Baum: Fasern reißen und knarzen, dann der Aufschlag mit Ästen
for q in range(3): neu(f'baum_reisst{q+1}', [(sturz(2 + q), 0, 1, .85), (sturz(2 + (q + 1) % 3), .5, .6, 1.1), (b(1), 0, .4, .7)], 2.9, .85, saett=1.6, hall=.25)
for q in range(2): neu(f'baum_auf{q+1}', [('attack/impact/siegeprojectilehit_0%d' % (2 + q), 0, 1, .8), (sturz(2 + q), .02, .8, 1.0), (sturz(3 + q), .15, .5, 1.3)] + [(w(3 + k), .25 + k * .13, .3, .8) for k in range(5)], 2.6, .95, saett=1.8, hall=.2)
# Stein: harter Schlag, Riss, Brocken rollen aus
for q in range(6): neu(f'hack_stein{q+1}', [(s(3 + q * 2), 0, 1, .95), (s(4 + q * 2), .015, .6, .6), (BAU + 'con_stone_0%d' % (1 + q % 4), .06, .25, 1.2)], .7, .85, saett=1.5, hall=.15)
for q in range(5):
    l = [(s(1 + q), 0, 1, .55), (s(8 + q), .01, .8, .8), ('attack/impact/siegeprojectilehit_0%d' % (1 + q % 4), 0, .55, 1.25)]
    for k in range(9): l.append((s(1 + (q * 7 + k * 5) % 25), .14 + k * .10 + r.uniform(0, .08), .6 * .82 ** k, r.uniform(.55, 1.1)))
    neu(f'bruch_stein{q+1}', l, 1.8, .92, saett=2.0, hall=.18)
# Nachklappernde Stücke, je nach Aufprall leise gespielt
for q in range(5): neu(f'klapper_holz{q+1}', [(w(2 + q * 3), 0, 1, r.uniform(.7, 1.0)), (w(1 + q * 3), .09, .45, 1.15), (w(1 + q), .19, .2, 1.3)], .55, .7, hall=.1)
for q in range(5): neu(f'klapper_stein{q+1}', [(s(5 + q * 3), 0, 1, r.uniform(.6, .85)), (s(6 + q * 3), .10, .45, 1.0), (s(1 + q), .2, .2, 1.2)], .6, .7, hall=.1)
# Haus stürzt ein: Balken brechen, dann Mauerwerk
for q in range(2): neu(f'einsturz{q+1}', [(WUCHT + 'building_collapse_large_0%d' % (q + 1), 0, 1, .92), (sturz(2), .1, .5, .9), (sturz(4), .9, .4, .8), ('attack/impact/siegeprojectilehit_04', .5, .6, .7)] + [(s(1 + k * 2), .8 + k * .28, .35 * .92 ** k, .7) for k in range(11)], 5.5, .95, saett=2.2, hall=.2)
# Schritte: g = gehen (weicher), r = rennen (härter, mit mehr Körper)
f = lambda art, i: FUSS + 'fs_' + art + str(i)
SCH = {'gras': ([f('grass', i) for i in (1, 3, 4, 5, 6, 7)], 0), 'kies': ([f('gravel', i) for i in (2, 3, 4, 5, 7, 8)], 1), 'erde': ([f('sand', i) for i in (1, 2, 4, 5, 6, 8)], 2), 'schnee': ([f('snow_', i) for i in (11, 12, 13, 14, 15, 18)], 3), 'holz': ([f('wood', i) for i in (1, 2, 3, 4)], 4), 'stein': ([f('wood', i) for i in (1, 2, 3, 4)], 5)}
for art, (l, k) in SCH.items():
    for q, n in enumerate(l):
        for z in 'gr':
            ren = z == 'r'; la = [(n, 0, 1, 1.06 if ren else .97)]
            if art == 'erde': la.append((f('gravel', 1 + q), 0, .5, .9))
            if art == 'schnee': la.append((f('snow_', 11 + (q + 1) % 3), .03, .6, .8)); la.append((f('wood', 1 + q % 4), 0, .25, .8))
            if art == 'holz': la += [(w(1 + q * 3), .0, .20 if ren else .10, .55), (w(2 + q * 3), .10, .06, .8)]
            if art == 'stein': la += [(BAU + 'con_stone_0%d' % (1 + q), .0, .16 if ren else .08, .7), (f('sand', 1 + q), .02, .10, 1.2)]
            if ren: la.append((f('wood', 1 + q % 4), 0, .35, .9))
            neu(f'schritt_{art}_{z}{q+1}', la, .34 if ren else .42, .62, tief=70 if art != 'stein' else 95, hoch=9000 if ren else 5200)
# Kleidung und Ausrüstung: Stoff reibt, eine Schnalle klickt
for q in range(6):
    n = int(.26 * R); t = np.arange(n) / R; x = filt(r.normal(size=n), 700, 3600) * np.sin(np.pi * t / t[-1]) ** 1.5 * (1 + .6 * np.sin(2 * np.pi * r.uniform(9, 16) * t)); x /= np.abs(x).max()
    for g in (r.uniform(2100, 2700), r.uniform(3300, 4100)): x += .16 * np.sin(2 * np.pi * g * t) * np.exp(-np.maximum(t - .09, 0) * 60) * (t > .09)
    J.append((f'zeug{q+1}', x / np.abs(x).max() * .5))
with ThreadPoolExecutor(4) as t: list(t.map(lambda j: schreib(*j), J))
print(len(J), 'Klänge', sum(os.path.getsize(f'{Z}/{n}.ogg') for n, _ in J) // 1024, 'kB')
