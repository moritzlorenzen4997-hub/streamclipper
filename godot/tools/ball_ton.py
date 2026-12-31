#!/usr/bin/env python3
"""Ballmusik für die Schlösser (assets/ton/ball.ogg): langsamer Walzer für Streicher, Flöte, Harfe und Celesta.
Reine Synthese mit den Bausteinen aus klang.py; nahtlose Schleife. Aufruf: python3 tools/ball_ton.py"""
import sys
sys.dont_write_bytecode = True
import numpy as np
import klang as K
K.saat("ball")
V = 0.42                                    # Viertel in Sekunden
TAKTE = 32; L = TAKTE * 3 * V
geige = np.zeros((2, K.N(L))); wind = geige.copy(); harfe = geige.copy(); bass = geige.copy()
A = "D5:3|F5:2 E5:1|D5:2 A4:1|D5:3|G5:2 F5:1|E5:2 C5:1|D5:3|-:3"
A2 = "D5:3|F5:2 G5:1|A5:3|D6:2 C6:1|Bb5:2 A5:1|G5:1 E5:1 C#5:1|D5:3|-:3"
B = "A5:2 Bb5:1|C6:3|Bb5:1 A5:1 G5:1|A5:3|G5:2 A5:1|Bb5:2 G5:1|A5:3|F5:1 G5:1 A5:1"
B2 = "Bb5:2 C6:1|D6:3|C6:1 Bb5:1 A5:1|Bb5:2 G5:1|F5:2 E5:1|G5:1 E5:1 C#5:1|D5:3|-:3"
HA = ["Dm", "Dm", "Dm", "Dm", "Gm", "C", "Dm", "A"]; HA2 = ["Dm", "Dm", "F", "Bb", "Gm", "A", "Dm", "A"]
HB = ["F", "F", "Gm", "F", "C", "Gm", "F", "F"]; HB2 = ["Bb", "Bb", "F", "Gm", "Dm", "A", "Dm", "A"]
G = {"Dm": ("D3", ["F4", "A4", "D5"]), "Gm": ("G2", ["G4", "Bb4", "D5"]), "C": ("C3", ["G4", "C5", "E5"]), "F": ("F2", ["F4", "A4", "C5"]), "Bb": ("Bb2", ["F4", "Bb4", "D5"]), "A": ("A2", ["E4", "A4", "C#5"])}
def hz(t):
    t = t.replace("Bb", "A#"); return round(float(K.hz(t)), 2)
for block, (teil, harm) in enumerate([(A, HA), (A2, HA2), (B, HB), (B2, HB2)]):
    for i, takt in enumerate(teil.split("|")):
        t0 = (block * 8 + i) * 3 * V; pos = 0.0
        for n in takt.split():
            ton, d = n.split(":"); d = float(d)
            if ton != "-":
                z = t0 + pos * V + K.U(-0.01, 0.015); f = hz(ton)
                K.leg(geige, K.streich(f, round(d * V + 0.35, 2), 0.10, 3000, 0.35), z, 0.20, -0.2, True)
                if block in (1, 3): K.leg(wind, K.floete(f, round(max(0.2, d * V - 0.05), 2)), z, 0.11, 0.35, True)
                if block == 2: K.leg(harfe, K.celesta(round(f * 2, 2)), z, 0.10, 0.4, True)
            pos += d
        g, griff = G[harm[i]]
        K.leg(bass, K.cello(hz(g), round(V * 1.6, 2), 0.05), t0, 0.26, 0.05, True)
        K.leg(harfe, K.zupf(hz(g), 1.8, 1800, 1.8), t0, 0.30, 0.1, True)
        for s in (1, 2):
            for k, t in enumerate(griff):
                K.leg(harfe, K.zupf(hz(t), 1.0, 2800, 1.1), t0 + s * V + k * 0.008, 0.12, 0.25 - 0.1 * k, True)
                K.leg(geige, K.streich(hz(t), 0.34, 0.05, 1800, 0.12), t0 + s * V, 0.030, -0.4 + 0.3 * k, True)
x = K.hall(geige + wind + harfe + bass, 1.9, 0.30, 4200, True)
x = K.rf(x, 45, 11000, 2); x *= 10 ** (-19 / 20) / np.sqrt(np.mean(x ** 2))
K.schreibe("ball", K.begrenze(x, 0.55, 0.85), 2)
