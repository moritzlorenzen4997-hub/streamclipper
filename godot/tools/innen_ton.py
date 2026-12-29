#!/usr/bin/env python3
"""Wirtshausmusik (assets/ton/schenke.ogg): Tanz im 6/8-Takt für Laute, Flöte und Trommel, dazu Stimmengemurmel.
Reine Synthese mit den Bausteinen aus klang.py; nahtlose Schleife. Aufruf: python3 tools/innen_ton.py"""
import sys
sys.dont_write_bytecode = True
import numpy as np
import klang as K
K.saat("schenke")
A = 0.185                                   # Achtel in Sekunden
TAKTE = 32; L = TAKTE * 6 * A
laute = np.zeros((2, K.N(L))); wind = laute.copy(); fell = laute.copy(); raum = laute.copy()
# Stimme je Takt: "Ton:Achtel"
TEIL_A = "D5:1 E5:1 F5:1 A5:2 G5:1|F5:1 E5:1 D5:1 E5:2 C5:1|D5:1 E5:1 F5:1 G5:1 F5:1 E5:1|D5:2 A4:1 D5:3|D5:1 E5:1 F5:1 A5:2 B5:1|C6:1 B5:1 A5:1 G5:2 E5:1|F5:1 A5:1 F5:1 E5:1 G5:1 E5:1|D5:3 D5:3"
TEIL_B = "A5:2 A5:1 D6:2 A5:1|C6:1 B5:1 A5:1 G5:3|F5:2 F5:1 A5:2 F5:1|E5:1 F5:1 G5:1 C5:3|A5:2 A5:1 D6:2 A5:1|C6:1 B5:1 A5:1 G5:1 A5:1 G5:1|F5:1 E5:1 D5:1 E5:1 D5:1 C5:1|D5:3 -:3"
HARM = {"A": ["D", "C", "D", "D", "D", "C", "F", "D"], "B": ["D", "C", "F", "C", "D", "C", "C", "D"]}
GRIFF = {"D": ("D3", ["A3", "D4", "F4"]), "C": ("C3", ["G3", "C4", "E4"]), "F": ("F3", ["A3", "C4", "F4"])}
for block, (teil, name) in enumerate([(TEIL_A, "A"), (TEIL_A, "A"), (TEIL_B, "B"), (TEIL_B, "B")]):
    for i, takt in enumerate(teil.split("|")):
        t0 = (block * 8 + i) * 6 * A; pos = 0.0
        for n in takt.split():
            ton, d = n.split(":"); d = float(d)
            if ton != "-":
                f = round(K.hz(ton), 2); z = t0 + pos * A + K.U(-0.006, 0.010); laut = 1.0 if pos in (0, 3) else 0.78
                K.leg(laute, K.zupf(f, 1.6, 3600, 1.5), z, 0.30 * laut, -0.25, True)
                if block % 2 == 1 or name == "B": K.leg(wind, K.floete(f, d * A * 0.82), z, 0.13 * laut, 0.35, True)   # Flöte erst in der Wiederholung
            pos += d
        bass, griff = GRIFF[HARM[name][i]]
        for s, v in ((0, 1.0), (3, 0.8)): K.leg(laute, K.zupf(round(K.hz(bass), 2), 1.8, 1500, 1.8), t0 + s * A, 0.42 * v, 0.1, True)
        for s in (2, 5):
            for k, g in enumerate(griff): K.leg(laute, K.zupf(round(K.hz(g), 2), 0.7, 2600, 0.8), t0 + s * A + k * 0.007, 0.13, 0.15, True)
        for s, v, f in ((0, .30, 82), (2, .10, 170), (3, .22, 95), (5, .12, 170)): K.leg(fell, K.trommel(f, 0.4, 0.5, 0.25), t0 + s * A + K.U(-0.005, 0.005), v * K.U(0.8, 1.05), -0.1, True)
        if block in (1, 3) and i % 2 == 1:
            for s in (0, 3): K.leg(fell, K.bp(K.knall(0.09, 0.05, 700, 5000), 800, 3500), t0 + s * A + K.U(-0.01, 0.015), 0.10, K.U(-0.7, 0.7), True)   # Klatschen
# Gemurmel: viele leise, tiefpassgefilterte Stimmen; ab und zu ein Krug
for _ in range(120):
    f0 = K.U(95, 210); silben = int(K.U(3, 9)); t = K.U(0, L); pan = K.U(-0.9, 0.9); v = K.U(0.012, 0.035)
    for _s in range(silben):
        d = K.U(0.09, 0.2); y = K.stimme(d, f0 * K.U(0.9, 1.15), [str(K.R.choice(list("aeou"))), str(K.R.choice(list("aeio")))], K.U(0.95, 1.15), 0.15)
        K.leg(raum, K.tp(y * K.huell(d, 0.03, 0.05), 1500), t, v, pan, True); t += d + K.U(0.0, 0.06)
for _ in range(14): K.leg(raum, K.holz(K.U(300, 620), 0.25), K.U(0, L), K.U(0.03, 0.07), K.U(-0.8, 0.8), True)
x = K.hall(laute + wind + fell * 0.9, 0.7, 0.16, 4200, True) + K.hall(raum, 0.9, 0.35, 3000, True)
x = K.rf(x, 45, 11000, 2); x *= 10 ** (-19 / 20) / np.sqrt(np.mean(x ** 2))
K.schreibe("schenke", K.begrenze(x, 0.55, 0.85), 2)
