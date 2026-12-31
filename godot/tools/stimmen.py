"""Spricht alle Dialoge vor: freie deutsche Piper-Stimmen, mit WORLD zu eigenen Figuren und Gefühlen umgeformt.
Aufruf: stimmen.py <modellordner> <texte.json> <ausgabeordner> <teil> <teile>   (Teile laufen nebenher)
        stimmen.py packen <ausgabeordner> <assets/ton>
Jede Figur hat feste Werte (Grundstimme, Tonlage, Rachenraum, Tempo), jeder Satz ein eigenes Gefühl."""
import sys, re, json, os, glob, io, random, unicodedata, struct
import numpy as np

SR = 16000
def schluessel(t):          # wie String.hash() in Godot
    h = 5381
    for c in t: h = (h * 33 + ord(c)) & 0xffffffff
    return h
def rein(t):                # wie Ton._rein()
    return re.sub(r'\s+', ' ', re.sub(r'\*[^*]*\*', ' ', t)).strip()

# ── Figuren ──
# emo = Thorsten mit echten, eingesprochenen Gefühlen (acht Sprecher im Modell)
M, F = ['emo', 'emo', 'karlsson-low'], ['kerstin-low', 'eva_k-x-low', 'eva_k-x-low', 'kerstin-low']
EMO = dict(ruhig=4, frage=4, ernst=4, froh=0, wut=1, spott=2, angst=6, trauer=5, fluester=7)
DATEI = {'emo': 'sh/vits-piper-de_DE-thorsten_emotional-medium/de_DE-thorsten_emotional-medium.onnx'}
def figur(wer, leute):
    r = random.Random('v' + wer); p = leute.get(wer); n = p['n'] if p else ''
    if wer == 'geist' or wer in ('mina1', 'mina2') or p and p['geist']:
        w = wer.startswith('mina') or bool(p and p['f']); kind = 'mina' in wer
        return dict(basis=r.choice(F if w else M), f0=1.3 if kind else 1.0, form=1.14 if kind else 0.98, tempo=1.16, hauch=0.45, geist=1)
    if wer == 'erz': return dict(basis='emo', f0=.88, form=.95, tempo=1.1, hauch=.06)
    if wer in ('m', 'f', 'm2', 'f2'): return dict(m2=dict(basis='karlsson-low', f0=1.06, form=1.02, tempo=.97), f2=dict(basis='kerstin-low', f0=1.05, form=1.03, tempo=.97), m=dict(basis='emo', f0=.96, form=.97, tempo=1.0), f=dict(basis='eva_k-x-low', f0=1.0, form=1.0, tempo=1.0), k=dict(basis='eva_k-x-low', f0=1.34, form=1.17, tempo=.95))[wer]
    if wer == 'q_name' or p and p['b'] == 'kind' or re.search(r'Kind|Zwilling|q_rennen|q_bande', n + wer):
        return dict(basis=r.choice(F), f0=r.uniform(1.2, 1.38), form=r.uniform(1.10, 1.17), tempo=r.uniform(.9, 1.0))
    if p and p['f']: b = r.choice(F); f0 = r.uniform(.86, 1.16)
    else: b = r.choice(M); f0 = r.uniform(.84, 1.18)
    d = dict(basis=b, f0=f0, form=1 + (f0 - 1) * .35 + r.uniform(-.05, .05), tempo=r.uniform(.92, 1.08), hauch=r.uniform(0, .12))
    if re.search(r'Alte|Alter|Witwe|Mutter|mutter|Hebamme|Pater|Bruder|Priester', n): d.update(tempo=1.12, zitter=.022, hauch=.2)
    if p and p['b'] in ('wache', 'schmied', 'erz') and not p['f']: d['f0'] = min(d['f0'], .92); d['form'] = min(d['form'], .95)
    return d

# ── Gefühle: Tonhöhe, Spannweite der Melodie, Länge, Lautstärke, Hauch, Helligkeit, Zittern ──
G = dict(
    ruhig=dict(), frage=dict(weite=1.2, f0=1.03),
    froh=dict(f0=1.09, weite=1.45, lang=.94, laut=1.1, hell=.12),
    wut=dict(f0=1.12, weite=1.55, lang=.88, laut=1.45, hell=.34),
    angst=dict(f0=1.2, weite=1.25, lang=.86, laut=1.1, zitter=.035, hauch=.15, hell=.1),
    trauer=dict(f0=.93, weite=.62, lang=1.17, laut=.8, hauch=.18, hell=-.16, zitter=.012),
    fluester=dict(lang=1.08, laut=.62, hauch=.93, hell=.05),
    ernst=dict(f0=.96, weite=.85, lang=1.07, laut=.95, hell=-.05),
    spott=dict(f0=1.02, weite=1.65, lang=1.05))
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
class Sprecher:
    def __init__(s, ordner):
        from piper import PiperVoice, SynthesisConfig
        s.K = SynthesisConfig; s.v = {}; s.o = ordner; s.P = PiperVoice
    def stimme(s, b):
        if b not in s.v:
            v = s.P.load(s.o + '/' + DATEI.get(b, f'm_{b}/de-{b}.onnx')); alt = v.phonemize
            # espeak liefert ç zerlegt, das Modell kennt es nur am Stück: sonst fehlte jedes »ich«
            v.phonemize = lambda t: [list(re.sub('c\u0327', 'ç', ''.join(x))) for x in alt(t)]
            s.v[b] = v
        return s.v[b]
    def satz(s, text, fig, gef):
        import pyworld as pw
        e = {**dict(f0=1., weite=1., lang=1., laut=1., hauch=0., hell=0., zitter=0.), **G[gef]}; emo = fig['basis'] == 'emo'
        if emo: e.update(weite=1., f0=1., hauch=0., hell=e['hell'] * .4, lang=1. if gef != 'trauer' else .95, zitter=e['zitter'] * .5)
        t = re.sub(r'\b([A-ZÄÖÜ]{3,})\b', lambda m: m[1].capitalize(), text); t = re.sub(r'[»«„“”"]', '', t).replace('…', ' … ').replace('–', ',')
        v = s.stimme(fig['basis']); SR = v.config.sample_rate; k = s.K(speaker_id=EMO['fluester' if fig.get('geist') else gef] if emo else None, length_scale=max(fig['tempo'] * e['lang'], 1.12 if len(text) < 26 else .9), noise_scale=.74, noise_w_scale=.9)
        x = [c.audio_float_array for c in v.synthesize(t, k)]
        if not x: return None
        x = np.concatenate(x).astype(np.float64)
        f, ti = pw.dio(x, SR); f = pw.stonemask(x, f, ti, SR); sp = pw.cheaptrick(x, f, ti, SR); ap = pw.d4c(x, f, ti, SR); st = f > 0
        if st.sum() < 5: return x
        m = np.exp(np.log(f[st]).mean()); weite = e['weite'] * (1.0 if emo else 1.12 if not fig.get('geist') else .55)
        g = np.zeros_like(f); g[st] = m * fig['f0'] * e['f0'] * (f[st] / m) ** weite; z = fig.get('zitter', 0) + e['zitter']
        if z: g[st] *= (1 + z * np.sin(2 * np.pi * 5.6 * ti) + z * .4 * np.sin(2 * np.pi * 8.3 * ti))[st]
        g[st] = np.clip(g[st], 60, 560); n = sp.shape[1]; hz = np.arange(n) * SR / 2 / (n - 1)
        q = np.clip(np.arange(n) / fig['form'], 0, n - 1); a = q.astype(int); b = np.minimum(a + 1, n - 1); w = q - a
        sp = sp[:, a] * (1 - w) + sp[:, b] * w; ap = ap[:, a] * (1 - w) + ap[:, b] * w
        sp = sp * (np.clip(hz, 200, 6000) / 1000) ** (2 * e['hell']) ; h = 0 if emo and (fig.get('geist') or gef == 'fluester') else min(.97, fig.get('hauch', 0) + e['hauch']); ap = np.clip(ap + (1 - ap) * h, 0, 1)
        y = pw.synthesize(g if h < .85 else np.zeros_like(g), np.ascontiguousarray(sp), np.ascontiguousarray(ap), SR)
        an = np.abs(y) > .012 * np.abs(y).max(); i = np.flatnonzero(an); y = y[max(0, i[0] - 320):i[-1] + 900]
        r = np.sqrt((y[np.abs(y) > .05 * np.abs(y).max()] ** 2).mean()); return y / r * .11 * e['laut']
    def text(s, roh, fig, zone):
        SR = s.stimme(fig['basis']).config.sample_rate; teile = []; vor = ''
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
        sf.write(z + '.t', y.astype(np.float32), sr, format='OGG', subtype='VORBIS', compression_level=.92); os.replace(z + '.t', z); n += 1
    print(teil, n, 'gesprochen')
