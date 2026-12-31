"""Bruch-, Hack- und Schrittgeräusche aus echten Aufnahmen (0 A.D., CC BY-SA 3.0), geschichtet und angeglichen.
Aufruf: python3 tools/aufnahmen.py <0ad>/binaries/data/mods/public/audio assets/ton [nur diese Anfänge, mit Komma]"""
import subprocess, sys, os, zlib, numpy as np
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
# Schritte: g = gehen, r = rennen. Kurz und körperhaft: Ferse, beim Gehen der Ballen hinterher, darunter ein dumpfer Aufsatz.
# Die Aufnahmen rauschen lange nach; bei schnellem Lauf wird daraus ein Dauerzischen. Darum klingt jede Lage nach wenigen Hundertstel aus.
f = lambda art, i: FUSS + 'fs_' + art + str(i)
# Boden: Aufnahmen, Ausklang (s), obere Grenze (Hz), Anteil Aufnahme, dumpfer Aufsatz (Hz, Anteil), Resonanzen (Hz, Ausklang, Anteil), Lautheit
SCH = {'gras': ([f('grass', i) for i in (1, 3, 4, 5, 6, 7)], .050, 3600, .75, (82, .55), [], .120), 'kies': ([f('gravel', i) for i in (2, 3, 4, 5, 7, 8)], .048, 5200, .85, (95, .45), [], .125),
    'erde': ([f('sand', i) for i in (1, 2, 4, 5, 6, 8)], .030, 2600, .55, (78, .85), [(190, .030, .20)], .135), 'schnee': ([f('snow_', i) for i in (11, 12, 13, 14, 15, 18)], .075, 3400, .9, (88, .35), [], .115),
    'holz': ([f('wood', i) for i in (1, 2, 3, 4)], .034, 3800, .75, (92, .50), [(168, .055, .42), (262, .040, .24), (415, .026, .12)], .140), 'stein': ([f('wood', i) for i in (1, 2, 3, 4)], .018, 5600, .85, (110, .40), [(640, .010, .16), (1500, .007, .12)], .115)}
def tritt(art, q, ren):
    l, aus, ob, ant, (bf, bg), res, lt = SCH[art]; n = int((.20 if ren else .26) * R); t = np.arange(n) / R; y = np.zeros(n); z = np.random.default_rng(zlib.crc32(f'{art}{q}{ren}'.encode()))
    def auf(t0, g, dunkel):
        x = tonh(lad(l[(q + (2 if t0 else 0)) % len(l)]), z.uniform(.94, 1.06) * (1.0 if ren else .94)); x = filt(np.pad(x, (0, max(0, n - len(x))))[:n], 120, ob * dunkel); x /= np.abs(x).max()
        u = np.maximum(t - .010, 0); k = x * np.exp(-u / (aus * (.9 if ren else 1.15))) * ant * g
        fr = bf * z.uniform(.94, 1.06) * (1 + .7 * np.exp(-t / .012)); k += np.sin(2 * np.pi * np.cumsum(fr) / R) * np.exp(-t / .030) * np.minimum(1, t / .0015) * bg * .38 * g * (1.25 if ren else 1.0); k += np.sin(2 * np.pi * np.cumsum(fr * 2.6) / R) * np.exp(-t / .020) * np.minimum(1, t / .001) * bg * .42 * g
        for a, d, v in res: k += np.sin(2 * np.pi * a * z.uniform(.95, 1.05) * t + z.uniform(0, 6)) * np.exp(-t / d) * np.minimum(1, t / .001) * v * g
        i = int(t0 * R); y[i:] += k[:n - i]
    auf(0, 1.0, 1.0)
    if not ren: auf(z.uniform(.066, .082), .38, .7)
    y *= lt / np.sqrt(np.mean(y[:int(.12 * R)] ** 2)); y = np.tanh(y * 1.15) / 1.15; a = int(.05 * R); y[-a:] *= np.linspace(1, 0, a) ** 2; return y
for art, w_ in SCH.items():
    for q in range(len(w_[0])):
        for z in 'gr': J.append((f'schritt_{art}_{z}{q+1}', tritt(art, q, z == 'r')))
# Ausrüstung: ein Riemen, der kurz knarzt. Selten und leise
for q in range(6):
    n = int(.15 * R); t = np.arange(n) / R; x = filt(r.normal(size=n), 300, 1500) * np.sin(np.pi * t / t[-1]) ** 2; x /= np.abs(x).max(); fr = r.uniform(230, 330) * (1 + .15 * t / t[-1]); x = .5 * x + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(fr * .22) / R)) * np.sin(2 * np.pi * np.cumsum(fr) / R) * np.sin(np.pi * t / t[-1]) ** 3; x = filt(x, 180, 1800); J.append((f'zeug{q+1}', x / np.abs(x).max() * .4))
# ── Kampf ──
WAF, TREF, TODM = 'attack/weapon/', 'attack/impact/', 'actor/human/death/'
def zug(dauer, von, bis, spitze, z, eng=.45):      # Klinge durch die Luft: Rauschen, dessen Tonhöhe mit dem Tempo steigt und fällt
    n = int(dauer * R); t = np.arange(n) / n; ro = z.normal(size=n); y = np.zeros(n); fr = von + (bis - von) * np.exp(-((t - spitze) / .20) ** 2); a = b = 0.0
    for i in range(n):
        g = 2 * np.sin(np.pi * min(fr[i], 9000) / R); b += g * a; h_ = ro[i] - b - eng * a; a += g * h_; y[i] = a
    y *= np.exp(-((t - spitze) / .17) ** 2); return y / np.abs(y).max()
def dazu(y, x, t0, g):
    i = int(t0 * R); m = min(len(x), len(y) - i); y[i:i + m] += x[:m] * g
def fest(y, sp, saett=1.4):
    y = filt(y, 38); y = y / np.abs(y).max(); y = np.tanh(y * saett) / np.tanh(saett) * sp; a = int(.15 * len(y)); y[-a:] *= np.linspace(1, 0, a) ** 1.6; return y
def dumpf(f0, f1, dauer, z):      # Wucht im Körper
    n = int(dauer * R); t = np.arange(n) / R; f_ = f1 + (f0 - f1) * np.exp(-t / .018); return np.sin(2 * np.pi * np.cumsum(f_) / R) * np.exp(-t / (dauer * .28)) * np.minimum(1, t / .001)
# Hieb in die Luft: erst Stoff und Arm, dann die Klinge, die oben hell singt
for q in range(6):
    z = np.random.default_rng(100 + q); y = np.zeros(int(.55 * R)); d = .30 + .03 * (q % 3); dazu(y, zug(d, 260, 1500 + 160 * q, .45, z, .55), 0, 1.0); dazu(y, zug(d * .8, 900, 4600 + 300 * (q % 4), .5, z, .35), .035, .42); dazu(y, filt(tonh(lad(WAF + 'sword_attack_%02d' % (1 + q * 2)), 1.12), 400), 0, .35); J.append((f'swing{q+1}', fest(y, .82)))
# Klinge trifft Fleisch und Stoff: harter Anriss, dumpfer Leib, nasser Schnitt
for q in range(6):
    z = np.random.default_rng(200 + q); y = np.zeros(int(.5 * R)); dazu(y, dumpf(210 + 14 * q, 58, .24, z), .004, 1.0); dazu(y, filt(lad(TREF + 'shield_wood_%02d' % (2 + q)), 0, 1500), 0, .55); dazu(y, filt(lad(TREF + 'fleshimp_1%d' % (q % 3)), 60, 5200), 0, .8); dazu(y, filt(tonh(lad(TREF + 'fleshstab_0%d' % (1 + q % 3)), 1.15), 700), .012, 1.1)
    nass = zug(.17, 700, 2600 + 180 * q, .3, z, .5); dazu(y, nass, .012, .38); J.append((f'hieb_fleisch{q+1}', fest(y, .88, 1.8))); J.append((f'hit{q+1}', fest(y[:int(.34 * R)], .85, 1.7)))
# Metall auf Metall: Anschlag, dann schwingt die Klinge aus
for q in range(6):
    y = np.zeros(int(1.0 * R)); dazu(y, lad(WAF + 'swordhit_1%d' % (1 + q)), 0, 1.0); dazu(y, tonh(lad(TREF + 'shield_metal_%02d' % (1 + q * 2)), .82), .003, .5); dazu(y, tonh(lad(WAF + 'swordhit_1%da' % (q + 1)), .72), .02, .28); dazu(y, dumpf(320, 120, .10, None), 0, .35); J.append((f'klirr{q+1}', fest(y, .82, 1.3)))
# Knochen: hohle, trockene Stäbe. Kurz angeschlagenes Holz, hoch gestimmt, dazu die Eigentöne eines Röhrenknochens
def bein(z, hoch=1.0, kopf=False):
    n = int(.16 * R); t = np.arange(n) / R; y = np.zeros(n); g0 = z.uniform(620, 1500) * hoch * (.42 if kopf else 1)
    for v, d, a in ((1, .020, 1), (2.31, .012, .6), (3.9, .008, .45), (5.7, .005, .3)): y += a * np.sin(2 * np.pi * g0 * v * t + z.uniform(0, 6)) * np.exp(-t / (d * (2.0 if kopf else 1)))
    y *= np.minimum(1, t / .0006); x = tonh(lad(TREF + 'sling_wood_%02d' % z.integers(1, 13)), z.uniform(1.5, 2.3) * hoch * (.6 if kopf else 1)); m = min(n, len(x)); y[:m] += x[:m] * 1.3 * np.exp(-np.arange(m) / R / .05); return y / np.abs(y).max()
for q in range(6):      # Hieb ins Gerippe: Knacken, zwei, drei lose Rippen
    z = np.random.default_rng(300 + q); y = np.zeros(int(.45 * R)); dazu(y, bein(z, .8, True), 0, 1.0); dazu(y, filt(lad(b([1, 3, 4, 5, 14, 20][q])), 500), 0, .5); dazu(y, dumpf(260, 90, .12, z), 0, .5)
    for k in range(4): dazu(y, bein(z), .02 + k * .045 + z.uniform(0, .03), .55 * .7 ** k)
    J.append((f'hieb_knochen{q+1}', fest(y, .85, 1.7)))
for q in range(4):      # Zusammenbruch: letzter Seufzer, es bricht, dann regnet es Knochen, zuletzt kullert der Schädel
    z = np.random.default_rng(400 + q); y = np.zeros(int(2.3 * R)); dazu(y, filt(lad(sturz(2 + q % 3)), 700, 5000), 0, .35); dazu(y, bein(z, .6, True), 0, .9)
    seufz = filt(tonh(lad(TODM + 'male_death_%02d' % [5, 17, 29, 41][q]), .62), 150, 1700); u = min(len(seufz), int(1.1 * R)); dazu(y, seufz[:u] * np.linspace(1, 0, u) ** 1.2, .02, .42)
    for k in range(34): t_ = .10 + .95 * z.beta(1.6, 2.6); dazu(y, bein(z, z.uniform(.7, 1.35)), t_, z.uniform(.25, .9) * (1.15 - .6 * t_))
    for k in range(6): dazu(y, bein(z, .75 + .03 * k, True), .92 + .62 * (1 - .74 ** k), .75 * .78 ** k)
    for k in range(7): dazu(y, bein(z, 1.3), 1.25 + .8 * z.random(), z.uniform(.08, .2))
    raum_ = z.normal(size=int(.35 * R)) * np.exp(-np.arange(int(.35 * R)) / R * 16); raum_ = filt(raum_, 300, 4500); raum_ /= np.sqrt((raum_ ** 2).sum()); N_ = len(y) + len(raum_); y = y + .16 * np.fft.irfft(np.fft.rfft(y, N_) * np.fft.rfft(raum_, N_), N_)[:len(y)]
    J.append((f'knochen{q+1}', fest(y, .9, 1.7)))
# Todesschreie und Schmerzlaute: echte Stimmen
def ruf_(n, sp, lang=1.6):
    x = lad(TODM + n)[:int(lang * R)].copy(); return fest(filt(x, 90), sp, 1.2)
for q, i in enumerate([19, 21, 35, 36, 39, 47, 55, 58]): J.append((f'schrei_m{q+1}', ruf_('male_death_%02d' % i, .72)))
for q, i in enumerate([1, 3, 6, 7, 11, 12]): J.append((f'schrei_f{q+1}', ruf_('female_death_%02d' % i, .62)))
for q, i in enumerate([7, 14, 16, 28, 43, 44]): J.append((f'schmerz_m{q+1}', ruf_('male_death_%02d' % i, .6, .6))); J.append((f'hurt{q+1}', ruf_('male_death_%02d' % [17, 6, 9, 2, 28, 43][q], .6, .55)))
for q, i in enumerate([2, 8, 9, 10]): J.append((f'schmerz_f{q+1}', ruf_('female_death_%02d' % i, .55, .7)))
NUR = sys.argv[3] if len(sys.argv) > 3 else ''; J = [j for j in J if j[0].startswith(tuple(NUR.split(',')))] if NUR else J
with ThreadPoolExecutor(4) as t: list(t.map(lambda j: schreib(*j), J))
print(len(J), 'Klänge', sum(os.path.getsize(f'{Z}/{n}.ogg') for n, _ in J) // 1024, 'kB')
