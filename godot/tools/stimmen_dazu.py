"""Hängt einzelne Sätze an die Sprachbank an, ohne die vorhandenen Aufnahmen anzufassen:
stimmen_dazu.py <modellordner> <liste.json>   mit liste = [[Rolle, Text, {sid, k, tempo, geist}], …]
Die Bank (assets/ton/stimmen*) ist seit dem überarbeiteten Sprachpaket selbst die Quelle. tools/stimmen.py packen würde sie ersetzen."""
import sys, json, io, glob, os, numpy as np, soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stimmen import Sprecher, schluessel, rein
ton = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/ton/'); idx = json.load(open(ton + 'stimmen.json')); n = len(glob.glob(ton + 'stimmen*.bin')) - 1
b = open(f'{ton}stimmen{n}.bin', 'rb').read(); s = Sprecher(sys.argv[1])
for wer, t, fig in json.load(open(sys.argv[2])):
    h = str(schluessel(rein(t)))
    if any(e[0] == wer for e in idx.get(h, [])): print('schon da', t); continue
    np.random.seed(int(h) & 0x7fffffff); y, sr = s.text(t, fig, 'D'); o = io.BytesIO(); sf.write(o, y.astype(np.float32), sr, format='OGG', subtype='VORBIS', compression_level=.8); o = o.getvalue()
    idx.setdefault(h, []).append([wer, n, len(b), len(o)]); b += o; print(h, round(len(y) / sr, 1), t)
open(f'{ton}stimmen{n}.bin', 'wb').write(b); json.dump(idx, open(ton + 'stimmen.json', 'w'), separators=(',', ':'))
