"""Spricht alle Dialoge vor: Supertonic 3 (zehn Stimmen, 44 kHz, Modell OpenRAIL-M, Code MIT) über sherpa-onnx.
Tonlage und Rachenraum einer Figur entstehen durch Umtasten, nicht durch einen Vocoder, damit nichts blechern klingt.
Aufruf: stimmen.py <modellordner> <texte.json> <ausgabeordner> <teil> <teile>   (Teile laufen nebenher)
        stimmen.py packen <ausgabeordner> <assets/ton>
Jede Figur hat feste Werte (Grundstimme, Tonlage, Rachenraum, Tempo), jeder Satz ein eigenes Gefühl."""
import sys, re, json, os, glob, io, random, unicodedata, struct
import numpy as np

def schluessel(t):          # wie String.hash() in Godot
    h = 5381
    for c in t: h = (h * 33 + ord(c)) & 0xffffffff
    return h
def rein(t):                # wie Ton._rein()
    return re.sub(r'\s+', ' ', re.sub(r'\*[^*]*\*', ' ', t)).strip()

# ── Figuren ──
def figur(wer, leute):
    """sid: 0-4 Frauen, 5-9 Männer; k: Umtastung (Tonlage samt Rachenraum); tempo > 1 spricht schneller"""
    r = random.Random('w' + wer); p = leute.get(wer); n = p['n'] if p else ''
    if wer == 'geist' or wer in ('mina1', 'mina2') or p and p['geist']:
        w = wer.startswith('mina') or bool(p and p['f']); kind = 'mina' in wer
        return dict(sid=r.randrange(5) if w else 5 + r.randrange(5), k=1.2 if kind else .95, tempo=.84, geist=1)
    if wer == 'erz': return dict(sid=9, k=.95, tempo=.9)
    if wer in ('m', 'f', 'm2', 'f2'): return dict(m=dict(sid=8, k=.97, tempo=1.02), f=dict(sid=1, k=1.0, tempo=1.02), m2=dict(sid=6, k=1.05, tempo=1.05), f2=dict(sid=4, k=.96, tempo=1.05))[wer]
    if wer == 'q_name' or p and p['b'] == 'kind' or re.search(r'Kind|Zwilling|q_rennen|q_bande', n + wer): return dict(sid=r.choice([0, 1, 3]), k=r.uniform(1.17, 1.26), tempo=r.uniform(1.0, 1.1))
    w = bool(p and p['f']); d = dict(sid=r.randrange(5) if w else 5 + r.randrange(5), k=r.uniform(.91, 1.09) if w else r.uniform(.89, 1.1), tempo=r.uniform(.94, 1.09))
    if re.search(r'Alte|Alter|Witwe|Mutter|mutter|Hebamme|Pater|Bruder|Priester', n): d.update(tempo=.88, k=d['k'] * .96, alt=1)
    if p and p['b'] in ('wache', 'schmied', 'erz') and not w: d['k'] = min(d['k'], .95)
    return d

# ── Gefühle: Tonlage, Tempo, Lautstärke, Helligkeit, Druck; dreh = in welche Richtung unter mehreren Aufnahmen gewählt wird ──
G = dict(
    ruhig=dict(), frage=dict(k=1.01, dreh=1),
    froh=dict(k=1.03, tempo=1.08, laut=1.1, hell=.10, dreh=2),
    wut=dict(k=1.02, tempo=1.12, laut=1.4, hell=.24, druck=2.2, dreh=3),
    angst=dict(k=1.05, tempo=1.18, laut=1.05, hell=.10, zitter=.02, dreh=3),
    trauer=dict(k=.975, tempo=.84, laut=.78, hell=-.16, zitter=.006, dreh=-2),
    fluester=dict(tempo=.93, laut=.6),
    ernst=dict(k=.98, tempo=.91, laut=.95, hell=-.05, dreh=-1),
    spott=dict(k=1.01, tempo=.95, laut=1.05, dreh=2))
def gefuehl(satz, vorher, zone):
    s = satz.lower(); v = vorher.lower()
    if re.search(r'flüster|leise|raunt|haucht', v) or re.search(r'\bpsss?t|leise!|nicht so laut|unter uns', s): return 'fluester'
    if re.search(r'weint|schluchz|seufz|träne|senkt|schweigt|tonlos', v): return 'trauer'
    if re.search(r'lacht|grinst|strahlt|kicher|jubel|zwinker|lächelt', v): return 'froh'
    if re.search(r'brüllt|knurrt|faucht|schreit|zornig|wütend', v): return 'wut'
    gross = re.search(r'\b[A-ZÄÖÜ]{3,}\b', satz)
    if re.search(r'\bhilfe\b|bitte nicht|lauft|rette mich|er kommt|sie kommen|tu mir nichts|ich ergebe', s): return 'angst'
    if '!' in satz and (gross or re.search(r'mörder|dieb|verschwinde|raus|halt\b|weg da|finger weg|schuft|verflucht|wache|wehe|gold her|feigling', s)): return 'wut'
    if gross: return 'spott'
    if re.search(r'\btot\b|gestorben|starb|verloren|begraben|vermiss|allein\b|nie wieder|vergeben|weinen|grab\b|verzeih|nicht mehr da|nach hause wollten|erlös', s): return 'trauer'
    if '!' in satz: return 'froh'
    if '…' in satz: return 'ernst' if zone != 'D' else 'trauer'
    if satz.rstrip('»“"').endswith('?'): return 'frage'
    if re.search(r'nur|schon mal|natürlich|ehrlich gesagt|na ja|wenigstens|angeblich|höflich', s): return 'spott'
    return 'ernst' if zone == 'D' else 'ruhig'

# ── Sprechen ──
AUS = 24000
class Sprecher:
    def __init__(s, ordner):
        import sherpa_onnx as so
        d = ordner.rstrip('/') + '/'; s.so = so
        m = so.OfflineTtsSupertonicModelConfig(duration_predictor=d + 'duration_predictor.int8.onnx', text_encoder=d + 'text_encoder.int8.onnx', vector_estimator=d + 'vector_estimator.int8.onnx', vocoder=d + 'vocoder.int8.onnx', tts_json=d + 'tts.json', unicode_indexer=d + 'unicode_indexer.bin', voice_style=d + 'voice.bin')
        s.t = so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(supertonic=m, num_threads=1)))
    def roh(s, t, sid, tempo):
        g = s.so.GenerationConfig(); g.sid = sid; g.num_steps = 7; g.speed = tempo; g.extra = {'lang': 'de'}
        a = s.t.generate(t, g); return np.asarray(a.samples, float), a.sample_rate
    def satz(s, text, fig, gef):
        import pyworld as pw
        from scipy.signal import resample_poly
        from fractions import Fraction
        e = {**dict(k=1., tempo=1., laut=1., hell=0., druck=0., zitter=0., dreh=0), **G[gef]}
        t = re.sub(r'\b([A-ZÄÖÜ]{3,})\b', lambda m: m[1].capitalize(), text); t = re.sub(r'[»«„“”"]', '', t).replace('–', ',')
        if gef == 'wut': t = re.sub(r'\.(\s|$)', r'!\1', t)
        k = fig['k'] * e['k']; tempo = min(1.35, max(.7, fig['tempo'] * e['tempo'] / k)); best = None
        # mehrere Aufnahmen desselben Satzes: die mit dem stärksten Ausdruck gewinnt
        for _ in range(2 if e['dreh'] and len(t) < 110 else 1):
            x, SR = s.roh(t, fig['sid'], tempo)
            if len(x) < SR // 8: continue
            w = 0.
            if e['dreh']:
                y = resample_poly(x, 1, 4); f, _t = pw.dio(y, SR // 4, f0_floor=65, f0_ceil=480); f = f[f > 0]
                if len(f) > 8: w = np.sign(e['dreh']) * (12 * np.log2(np.median(f) / 100) + .45 * (12 * np.log2(np.percentile(f, 92) / np.percentile(f, 8)) if e['dreh'] > 0 else 0))
            if best is None or w > best[0]: best = (w, x)
        if best is None: return None
        x = best[1]; q = Fraction(AUS / (SR * k)).limit_denominator(160); y = resample_poly(x, q.numerator, q.denominator)
        if gef == 'fluester' or fig.get('geist'):    # nur Atem: Stimmbänder aus, Geister halb
            f, ti = pw.harvest(y, AUS, 60, 500); sp = pw.cheaptrick(y, f, ti, AUS); ap = pw.d4c(y, f, ti, AUS)
            if gef == 'fluester': sp[:, :int(sp.shape[1] * 450 / (AUS / 2))] *= .12; f = np.zeros_like(f)
            else: ap = np.clip(ap + (1 - ap) * .38, 0, 1); m = np.exp(np.log(f[f > 0]).mean()) if (f > 0).any() else 120; f = np.where(f > 0, m * (np.maximum(f, 1) / m) ** .7, 0)
            y = pw.synthesize(f, sp, ap, AUS)
        z = e['zitter'] + (.006 if fig.get('alt') else 0)
        if z:      # Zittern als kleine Schwankung der Bandgeschwindigkeit
            n = np.arange(len(y)); p = n + np.cumsum(z * np.sin(2 * np.pi * 5.7 * n / AUS)); y = np.interp(np.clip(p, 0, len(y) - 1), n, y)
        F = np.fft.rfft(y); h = np.fft.rfftfreq(len(y), 1 / AUS); F *= (np.clip(h, 250, 6000) / 1200) ** (2 * e['hell']) * (h > 55); y = np.fft.irfft(F, len(y))
        a = np.abs(y); i = np.flatnonzero(a > .015 * a.max()); y = y[max(0, i[0] - 360):i[-1] + 1300]; b = min(200, len(y) // 4); y[:b] *= np.linspace(0, 1, b); y[-b:] *= np.linspace(1, 0, b)
        a = np.abs(y); y = y / np.sqrt((y[a > .05 * a.max()] ** 2).mean())
        if e['druck']: y = np.tanh(y * e['druck'] * .35) / (e['druck'] * .35); y /= np.sqrt((y ** 2).mean())
        return y * .11 * e['laut']
    def text(s, roh, fig, zone):
        SR = AUS; teile = []; vor = ''
        for stueck in re.split(r'(\*[^*]*\*)', roh):
            if stueck.startswith('*') and len(stueck) > 1: vor = stueck; continue
            for x in re.findall(r'[^.!?…]+(?:[.!?…]+[»“"]*|$)', stueck):
                if not re.search(r'\w', x): continue
                x = x.strip()
                # Kurze Bröckchen klingen allein abgehackt: an den Vorgänger hängen, wenn das Gefühl gleich ist
                g = gefuehl(x, vor, zone)
                if teile and teile[-1][1] == g and len(teile[-1][0]) + len(x) < 150: teile[-1][0] += ' ' + x
                else: teile.append([x, g])
            if stueck.strip(): vor = ''
        o = []
        for x, g in teile:
            y = s.satz(x, fig, g)
            if y is None: continue
            o += [y, np.zeros(int(SR * (.30 if g in ('trauer', 'ernst') else .16)))]
        if not o: return None, 0
        y = np.concatenate(o[:-1])
        if fig.get('geist'):    # Hall wie aus einem leeren Raum
            y = np.concatenate([y, np.zeros(SR // 2)]); z = y.copy()
            for d, a in ((.043, .34), (.071, .27), (.113, .2), (.19, .13), (.31, .08)): k = int(d * SR); z[k:] += y[:-k] * a
            y = z * .85
        return np.tanh(y * 1.05) * .92, SR

def liste(datei):
    d = json.load(open(datei)); leute = {p['id']: p for p in d['leute']}; o = {}
    for wer, t, art in d['t']:
        r = rein(t)
        if len(r) < 3 or '%' in r or not re.search(r'[ .!?…]', r) or re.match(r'^(m|f|k)_', r): continue
        if art == 'mf' and not re.search(r'[.!?…]', r): continue
        for w in (['m', 'f', 'm2', 'f2'] if art == 'mf' else [art] if art else [wer]): o[(w, schluessel(r))] = t
    for t in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../daten/geschichte.json')))['film']: o[('erz', schluessel(rein(t)))] = t
    # Zurufe und Gespräche, die direkt in den Skripten stehen
    for f in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../skripte/*.gd'))):
        if re.search(r'(ui_|netz|kerker|raumbau|moebel|rpg|neben|leute|umwelt|welt|ton|figur)', os.path.basename(f)): continue
        for z in open(f):
            if not re.search(r'ruf\(|rede\(|sag\(b|"ruf"|"rede"|"gruss"|"sagt"', z): continue
            for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', z):
                if re.search(r'(S\.sag|_ei|_lohn|_n)\([^()]*$', z[:m.start()]): continue
                t = m[1].replace('\\"', '"'); r = rein(t)
                if len(r) < 4 or not re.search(r'[.!?…]["»“]?$', r) or '%' in r or '\\n' in r or not re.match(r'[»„…]?\s?[A-ZÄÖÜ]', r): continue
                for w in ('m', 'f', 'm2', 'f2'): o.setdefault((w, schluessel(r)), t)
    return leute, sorted(o.items())

if __name__ == '__main__':
    if sys.argv[1] == 'packen':
        if '--ersetzen' not in sys.argv: sys.exit('Die Bank enthält nachbearbeitete Aufnahmen, die sich hier nicht neu erzeugen lassen. Einzelne Sätze: stimmen_dazu.py. Wirklich alles ersetzen: --ersetzen')
        import soundfile as sf
        idx = {}; bl = [b'']; 
        for f in sorted(glob.glob(sys.argv[2] + '/*.ogg')):
            w, h = os.path.basename(f)[:-4].rsplit('-', 1); b = open(f, 'rb').read()
            if len(bl[-1]) + len(b) > 40_000_000: bl.append(b'')
            idx.setdefault(h, []).append([w, len(bl) - 1, len(bl[-1]), len(b)]); bl[-1] += b
        for i, b in enumerate(bl): open(f'{sys.argv[3]}/stimmen{i}.bin', 'wb').write(b)
        json.dump(idx, open(sys.argv[3] + '/stimmen.json', 'w'), separators=(',', ':')); print(len(idx), 'Texte', sum(map(len, idx.values())), 'Aufnahmen', sum(map(len, bl)) // 1000, 'kB'); sys.exit()
    import soundfile as sf
    leute, l = liste(sys.argv[2]); aus = sys.argv[3]; teil, teile = int(sys.argv[4]), int(sys.argv[5]); os.makedirs(aus, exist_ok=True); s = Sprecher(sys.argv[1]); n = 0
    for i, ((w, h), t) in enumerate(l):
        z = f'{aus}/{w}-{h}.ogg'
        if i % teile != teil or os.path.exists(z): continue
        np.random.seed(h & 0x7fffffff); y, sr = s.text(t, figur(w, leute), leute[w]['z'] if w in leute else '')
        if y is None: continue
        sf.write(z + '.t', y.astype(np.float32), sr, format='OGG', subtype='VORBIS', compression_level=.8); os.replace(z + '.t', z); n += 1
    print(teil, n, 'gesprochen')
