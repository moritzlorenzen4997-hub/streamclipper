# Erzeugt js/sounds.js aus CC0-Aufnahmen:  python3 -I tools/sounds.py ORDNER_SOUNDS MUSIK.mp3   (braucht ffmpeg, Quellen: CREDITS.md)
import base64, json, os, subprocess, sys
D, MUS = sys.argv[1:3]; O, I, R, F, S, J = 'opengameart/', 'impact-sounds/', 'rpg-audio/', 'freesound/', 'sci-fi-sounds/', 'music-jingles/'
# Name -> (Dateien, längste Dauer in s, Lautstärke in LUFS-Näherung über den Spitzenpegel)
SET = {
    'click': (['ui-audio/click1', 'ui-audio/click2'], 0.3), 'no': (['interface-sounds/error_004'], 0.5), 'pick': ([O + 'chime-1'], 1.6), 'drop': ([O + 'whoosh-1', O + 'whoosh-2'], 0.5),
    'land': ([I + 'impactSoft_heavy_000', I + 'impactSoft_heavy_001', I + 'impactSoft_heavy_002'], 0.5), 'landbig': ([O + 'ground_slam-1', O + 'ground_slam-3'], 1.0),
    'sword': ([I + 'impactMetal_medium_000', I + 'impactMetal_medium_001', I + 'impactMetal_medium_002', R + 'knifeSlice', R + 'knifeSlice2'], 0.45), 'bone': ([I + 'impactWood_light_000', I + 'impactWood_light_001', I + 'impactWood_medium_002'], 0.35),
    'bow': ([O + 'arrow-1', O + 'arrow-2'], 0.6), 'magic': ([O + 'magic-1', O + 'magic-2', O + 'magic-3'], 0.8), 'zap': ([O + 'electric-1'], 0.6), 'fire': ([O + 'whoosh-4', O + 'whoosh-5'], 0.6), 'bite': ([O + 'eat-1', O + 'eat-3'], 0.35), 'flap': ([O + 'wing_flap-1', O + 'wing_flap-2'], 0.5),
    'slam': ([O + 'ground_slam-2', O + 'ground_slam-4'], 1.1), 'pickaxe': ([I + 'impactMining_000', I + 'impactMining_001', I + 'impactMining_002'], 0.4), 'drill': ([O + 'drill-1', O + 'drill-2'], 0.6), 'dig': ([O + 'dig-1', I + 'impactSoft_heavy_004'], 0.8),
    'boom': ([S + 'explosionCrunch_000', S + 'explosionCrunch_001', S + 'explosionCrunch_002'], 1.5), 'cannon': ([S + 'explosionCrunch_003'], 0.8), 'hit': ([I + 'impactPunch_medium_000', I + 'impactPunch_medium_001', I + 'impactPunch_medium_002'], 0.3), 'stone': ([I + 'impactPlate_heavy_000', I + 'impactPlate_heavy_002'], 0.4),
    'pop': ([O + 'pop-1', O + 'pop-2', O + 'pop-3'], 0.4), 'clatter': ([I + 'impactWood_heavy_000', I + 'impactPlank_medium_001'], 0.5), 'crash': ([O + 'car_crash-1'], 1.8), 'rubble': ([O + 'ground_slam-5'], 1.6),
    'roar': ([O + 'roar-1', O + 'roar-2'], 1.2), 'growl': ([O + 'roar-4', O + 'roar-5'], 1.2), 'groan': ([O + 'zombie-1', O + 'zombie-3'], 1.0), 'laugh': ([O + 'laugh-1'], 1.3), 'draw': ([R + 'drawKnife1', R + 'drawKnife2'], 0.6), 'gear': ([O + 'wrench-1', O + 'reload-1'], 0.7),
    'chaos': ([O + 'portal-1'], 1.8), 'horn': ([F + 'trumpet-1'], 2.0), 'drum': ([O + 'drumroll-1'], 3.0), 'bless': ([O + 'magic-5'], 1.8), 'doom': ([O + 'thunder-1'], 2.6), 'swap': ([O + 'portal-3'], 1.8), 'ice': ([O + 'ice-1'], 0.8), 'bell': ([O + 'bell-1'], 1.6), 'win': ([J + 'jingles_STEEL07'], 2.5), 'lose': ([J + 'jingles_SAX07'], 2.5), 'cheer': ([O + 'crowd-1', ], 3.0)
}
def enc(src, d, extra=(), rate='40k', ss=0):
    f = f'afade=t=out:st={max(0, d - 0.12)}:d=0.12'; return subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(ss), '-t', str(d), '-i', src, '-af', ','.join([*extra, f]), '-ac', '1', '-ar', '32000', '-b:a', rate, '-f', 'mp3', '-'], capture_output=True, check=True).stdout
out = {}; n = 0
for k, (fs, d) in SET.items():
    out[k] = []
    for f in fs: b = enc(os.path.join(D, f + '.mp3'), d, ['dynaudnorm=f=150:g=5:p=0.85'] if d > 1 else []); n += len(b); out[k].append(base64.b64encode(b).decode())
m = enc(MUS, 62, rate='56k', ss=1); out['music'] = [base64.b64encode(m).decode()]
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'js', 'sounds.js'), 'w').write('// Erzeugt von tools/sounds.py. Quellen: CREDITS.md\nKF.SND=' + json.dumps(out, separators=(',', ':')) + ';\n'); print('Effekte', n // 1024, 'KB, Musik', len(m) // 1024, 'KB')
