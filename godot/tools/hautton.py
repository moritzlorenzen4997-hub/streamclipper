"""Gleicht die Haut der Körpertexturen an dunkle Gesichter an (Kopf m6). Einmalig, je Aufruf auf das Original aus git anwenden."""
import subprocess, io, numpy as np
from PIL import Image, ImageFilter
for n, kiste in (('skeletal_brit_padded_01_01_2c282a', (.645, 0, 1, .25)), ('skeletal_hele_tunic_01_01_684e34', None)):
    p = f'assets/menschen/tex/{n}.jpg'; im = Image.open(io.BytesIO(subprocess.check_output(['git', 'show', 'HEAD:./' + p]))).convert('RGB')
    a = np.asarray(im) / 255.; h = np.asarray(im.filter(ImageFilter.GaussianBlur(2)).convert("HSV")) / 255.
    m = (h[..., 0] < .098) & (h[..., 1] > .22) & (h[..., 2] > .57)
    H, W = m.shape
    if kiste: x0, y0, x1, y1 = kiste; m[int(y0*H):int(y1*H), int(x0*W):int(x1*W)] = True
    else: m[:int(.25*H)] = True; m[int(.875*H):] = True; m |= (h[..., 2] > .60)
    k = np.asarray(Image.fromarray((m * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.2)))[..., None] / 255.
    d = a ** 1.25 * np.array([.50, .40, .36]); Image.fromarray(((a * (1 - k) + d * k) * 255).clip(0, 255).astype('uint8')).save(p, quality=93)
