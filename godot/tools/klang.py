#!/usr/bin/env python3
"""Erzeugt alle Klänge, Umgebungsschleifen und Musikstücke in assets/ton/ (reine Synthese).

Aufruf:  python3 tools/klang.py [Name ...]     ohne Namen: alles
Braucht numpy, scipy und ffmpeg mit libvorbis. Gleiche Saat je Name, also wiederholbar.

Schleifen werden als Ring gerechnet (Ereignisse, Filter und Hall laufen über das Ende
in den Anfang), deshalb gibt es an der Naht keinen Sprung.
"""
import os, subprocess, sys, zlib
from functools import lru_cache
import numpy as np
from scipy import signal

SR = 32000
ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ton")
TAU = 2 * np.pi
R = np.random.default_rng(1)

# ───────────────────────── Grundbausteine ─────────────────────────
def N(s): return int(round(s * SR))
def zeit(s): return np.arange(N(s)) / SR
def rausch(s): return R.standard_normal(N(s))
def U(a, b): return float(R.uniform(a, b))

def filt(x, art, f, ordn=2):
    sos = signal.butter(ordn, np.clip(f, 15, SR * 0.47), art, fs=SR, output="sos")
    return signal.sosfilt(sos, x)
def tp(x, f, o=2): return filt(x, "lowpass", f, o)
def hp(x, f, o=2): return filt(x, "highpass", f, o)
def bp(x, a, b, o=2): return filt(x, "bandpass", [a, b], o)

def reso(x, f, q):
    """Ein Resonator (Bandpass 2. Ordnung, Spitze etwa 0 dB)."""
    b, a = signal.iirpeak(np.clip(f, 20, SR * 0.45), q, fs=SR)
    return signal.lfilter(b, a, x)

def fahrt(x, f, q=0.8, art="lp", block=96):
    """Zeitveränderlicher Filter; f ist eine Kurve (Hz) so lang wie x."""
    y = np.empty_like(x); z = np.zeros(2)
    for i in range(0, len(x), block):
        fc = float(np.clip(f[i], 25, SR * 0.45)); w = TAU * fc / SR
        c, al = np.cos(w), np.sin(w) / (2 * q)
        if art == "lp": b = np.array([(1 - c) / 2, 1 - c, (1 - c) / 2])
        elif art == "hp": b = np.array([(1 + c) / 2, -(1 + c), (1 + c) / 2])
        else: b = np.array([al, 0, -al])
        a = np.array([1 + al, -2 * c, 1 - al])
        y[i:i + block], z = signal.lfilter(b / a[0], a / a[0], x[i:i + block], zi=z)
    return y

def braun(s, f=25):
    x = signal.lfilter([1], [1, -0.995], rausch(s))
    x = hp(x, f)
    return x / (np.abs(x).max() + 1e-9)

def kurve(s, punkte):
    """Lineare Stützpunkte [(zeit, wert), ...]."""
    t, w = zip(*punkte)
    return np.interp(zeit(s), t, w)

def huell(s, an=0.005, ab=None, t60=None):
    n = N(s); e = np.ones(n)
    if t60: e = np.exp(-6.9 * np.arange(n) / SR / t60)
    a = max(1, min(n, N(an))); e[:a] *= np.linspace(0, 1, a)
    b = max(1, min(n, N(ab if ab is not None else min(0.02, s / 4)))); e[-b:] *= np.linspace(1, 0, b)
    return e

def knall(s, t60, lo=None, hi=None, an=0.001):
    x = rausch(s) * huell(s, an, t60=t60)
    if hi: x = tp(x, hi)
    if lo: x = hp(x, lo)
    return x / (np.abs(x).max() + 1e-9)

def moden(freqs, t60s, amps, s, streu=0.0):
    """Modalsynthese: Summe gedämpfter Schwingungen."""
    t = zeit(s); y = np.zeros_like(t)
    for f, d, a in zip(freqs, t60s, amps):
        f *= 1 + U(-streu, streu)
        if f < SR * 0.47: y += a * np.sin(TAU * f * t + U(0, 0.6)) * np.exp(-6.9 * t / d)
    a = min(len(y), N(0.0015)); y[:a] *= np.linspace(0, 1, a)
    return y

def leg(ziel, x, t, v=1.0, pan=None, ring=False):
    """x an Zeitpunkt t (s) in ziel mischen; bei ring=True läuft der Rest vorn weiter."""
    i = N(t); L = ziel.shape[-1]
    if ziel.ndim == 2:
        p = 0.0 if pan is None else pan
        g = np.array([np.cos((p + 1) * np.pi / 4), np.sin((p + 1) * np.pi / 4)]) * 1.414
    if ring:
        k = 0
        while k < len(x):
            j = (i + k) % L; m = min(len(x) - k, L - j)
            if ziel.ndim == 2: ziel[:, j:j + m] += np.outer(g, x[k:k + m]) * v
            else: ziel[j:j + m] += x[k:k + m] * v
            k += m
    else:
        if i >= L: return
        m = min(len(x), L - i)
        if ziel.ndim == 2: ziel[:, i:i + m] += np.outer(g, x[:m]) * v
        else: ziel[i:i + m] += x[:m] * v

@lru_cache(maxsize=32)
def raumantwort(t60, hell, seite, vor=0.012):
    g = np.random.default_rng(1000 + seite * 7 + int(t60 * 10))
    n = N(t60 * 1.05); t = np.arange(n) / SR
    tief = tp(g.standard_normal(n), 900) * np.exp(-6.9 * t / t60)
    hoch = hp(tp(g.standard_normal(n), hell), 900) * np.exp(-6.9 * t / (t60 * 0.55))
    ir = (tief + hoch) * np.minimum(1, t / 0.03)
    for _ in range(7):
        i = int(g.uniform(0.004, 0.06) * SR)
        if i < n: ir[i] += g.choice([-1, 1]) * g.uniform(3, 8)
    ir = np.concatenate([np.zeros(N(vor)), ir])
    return ir / np.sqrt(np.sum(ir ** 2))

def hall(x, t60=1.6, nass=0.3, hell=5000, ring=False, vor=0.012):
    """Faltungshall. Stereo bleibt Stereo; ring=True faltet zirkular."""
    if x.ndim == 2: return np.stack([hall1(x[k], t60, nass, hell, ring, vor, k) for k in (0, 1)])
    return hall1(x, t60, nass, hell, ring, vor, 0)
def hall1(x, t60, nass, hell, ring, vor, seite):
    w = signal.fftconvolve(x, raumantwort(t60, hell, seite, vor))
    if ring:
        L = len(x); y = np.zeros(L)
        for i in range(0, len(w), L):
            s = w[i:i + L]; y[:len(s)] += s
        return x * (1 - nass * 0.5) + y * nass
    y = w * nass; y[:len(x)] += x * (1 - nass * 0.5)
    return y

# ── Ringfilter (Frequenzbereich) für Schleifen ──
def rf(x, lo=None, hi=None, o=4):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(x.shape[-1], 1 / SR)
    H = np.ones_like(f)
    if hi: H /= np.sqrt(1 + (f / hi) ** (2 * o))
    if lo: H *= 1 - 1 / np.sqrt(1 + (f / lo) ** (2 * o))
    return np.fft.irfft(X * H, x.shape[-1])

def rrausch(L, lo=None, hi=None, neig=0.0):
    """Periodisches Rauschen mit Spektralneigung (neig=1: braun)."""
    f = np.fft.rfftfreq(L, 1 / SR); A = (np.maximum(f, 20) / 500) ** (-neig)
    A[f < 18] = 0
    if hi: A /= np.sqrt(1 + (f / hi) ** 8)
    if lo: A *= 1 - 1 / np.sqrt(1 + (f / lo) ** 8)
    x = np.fft.irfft(A * np.exp(1j * R.uniform(0, TAU, len(f))), L)
    return x / (x.std() + 1e-12) * 0.25

def welle(L, takte, tiefe=1.0, basis=0.0, form=1.0):
    """Langsame Modulation, die genau in den Ring passt. takte: Liste von Zyklenzahlen."""
    t = np.arange(L) / L; y = np.zeros(L)
    for k in takte: y += np.sin(TAU * (k * t + R.uniform()))
    y = y / len(takte) * 0.5 + 0.5
    y = (y - y.min()) / (np.ptp(y) + 1e-9)
    return basis + tiefe * y ** form

# ───────────────────────── Instrumente ─────────────────────────
NAMEN = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
def midi(n):
    h = NAMEN[n[0]]; r = n[1:]
    while r and r[0] in "#b": h += 1 if r[0] == "#" else -1; r = r[1:]
    return 12 * (int(r) + 1) + h
def hz(n): return 440.0 * 2 ** ((midi(n) - 69) / 12) if isinstance(n, str) else 440.0 * 2 ** ((n - 69) / 12)

@lru_cache(maxsize=4000)
def zupf(f, dauer=2.5, hell=3200, t60=2.6, ort=0.17):
    """Karplus-Strong: Laute/Harfe."""
    g = np.random.default_rng(int(f * 100) % 100000)
    per = SR / f - 0.5; M = int(per); fr = per - M
    n = N(dauer); y = np.zeros(n + M + 3)
    ex = tp(g.uniform(-1, 1, M), hell); ex -= ex.mean()
    k = max(1, int(M * ort)); ex = ex - np.roll(ex, k)
    y[:M] = ex
    d = 10 ** (-3 / (f * t60))
    c0, c1, c2 = d * 0.5 * (1 - fr), d * 0.5, d * 0.5 * fr
    p = np.zeros(n + 2 * M + 6); o = M + 3; p[o:o + M] = ex
    for i in range(o + M, o + n, M):
        m = min(M, o + n - i)
        p[i:i + m] += c0 * p[i - M:i - M + m] + c1 * p[i - M - 1:i - M - 1 + m] + c2 * p[i - M - 2:i - M - 2 + m]
    y = p[o:o + n]
    y = y * huell(dauer, 0.002, min(0.25, dauer * 0.2))
    y = y + 0.5 * reso(y, 230, 3) + 0.35 * reso(y, 420, 4)
    return y / (np.abs(y).max() + 1e-9)

def saege(f, s, vib=0.004, vf=5.2, n_h=36, form=None, gr=1.1, stimmen=3, verstimm=0.004, an_vib=0.3):
    """Bandbegrenzte Sägezahnschar mit Vibrato; form(f) gewichtet die Teiltöne (Formanten)."""
    t = zeit(s); y = np.zeros_like(t)
    for v in range(stimmen):
        fv = f * (1 + verstimm * (v - (stimmen - 1) / 2) + U(-0.0012, 0.0012))
        rate = vf * U(0.85, 1.15)
        tief = vib * np.clip((t - an_vib) / 0.6, 0, 1)
        ph = TAU * fv * t + (fv * tief / rate) * np.sin(TAU * rate * t + U(0, TAU)) + U(0, TAU)
        for k in range(1, n_h + 1):
            if k * f > 7500: break
            a = k ** -gr * (form(k * f) if form else 1.0)
            if a > 0.002: y += a * np.sin(k * ph)
    return y / (np.abs(y).max() + 1e-9)

@lru_cache(maxsize=2000)
def streich(f, s, an=0.5, hell=2600, ab=0.6):
    y = saege(f, s + ab, form=lambda x: 1 / np.sqrt(1 + (x / hell) ** 4) * (1 + 0.6 * np.exp(-((x - 700) / 250) ** 2)), gr=1.0, stimmen=4)
    return y * huell(s + ab, an, ab)

@lru_cache(maxsize=500)
def cello(f, s, an=0.18):
    form = lambda x: 0.25 + np.exp(-((x - 250) / 110) ** 2) + 0.8 * np.exp(-((x - 520) / 180) ** 2) + 0.45 * np.exp(-((x - 1500) / 500) ** 2)
    y = saege(f, s + 0.35, vib=0.006, vf=5.0, form=form, gr=0.95, stimmen=2, verstimm=0.002)
    y += bp(rausch(s + 0.35), 800, 3000)[:len(y)] * 0.018
    return y * huell(s + 0.35, an, 0.35)

VOKAL = {"a": [(800, 80, 1), (1150, 90, .6), (2900, 120, .12)], "o": [(450, 70, 1), (800, 80, .5), (2830, 100, .06)],
         "u": [(325, 60, 1), (700, 70, .25), (2700, 100, .03)], "e": [(400, 70, 1), (1700, 90, .4), (2600, 100, .2)],
         "i": [(300, 60, 1), (2300, 100, .35), (3000, 120, .2)]}
def formant(x, vokal, sc=1.0):
    return sum(a * np.exp(-((x - f * sc) / (b * sc * 1.3)) ** 2) for f, b, a in VOKAL[vokal]) + 0.015

@lru_cache(maxsize=800)
def chor(f, s, vokal="a", an=0.7):
    y = saege(f, s + 0.9, vib=0.008, vf=4.8, form=lambda x: formant(x, vokal), gr=0.6, stimmen=6, verstimm=0.005)
    y += bp(rausch(s + 0.9), VOKAL[vokal][0][0], VOKAL[vokal][1][0] * 1.6)[:len(y)] * 0.025
    return y * huell(s + 0.9, an, 0.9)

@lru_cache(maxsize=1000)
def floete(f, s):
    d = s + 0.15; t = zeit(d)
    rate = U(4.8, 5.4); tief = 0.007 * np.clip((t - 0.25) / 0.5, 0, 1)
    ph = TAU * f * t + f * tief / rate * np.sin(TAU * rate * t)
    y = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.09 * np.sin(3 * ph) + 0.03 * np.sin(4 * ph)
    y *= 1 + 0.12 * tief / 0.007 * np.sin(TAU * rate * t)
    luft = reso(rausch(d), f, 9) * 0.55 + bp(rausch(d), 2500, 7000) * 0.035
    y = y * huell(d, 0.07, 0.16) + luft * huell(d, 0.02, 0.16) * (0.45 + 1.2 * np.exp(-t / 0.05))
    return y / (np.abs(y).max() + 1e-9)

@lru_cache(maxsize=500)
def horn(f, s):
    d = s + 0.25; t = zeit(d)
    hell = 350 + 1900 * np.clip(t / 0.18, 0, 1) * np.exp(-t / (d * 1.6))
    y = saege(f, d, vib=0.003, vf=5, gr=1.0, stimmen=3, verstimm=0.003, an_vib=0.5)
    y = fahrt(y, np.maximum(hell * 1.4, f * 1.5), 0.9, "lp", 64)
    return y / (np.abs(y).max() + 1e-9) * huell(d, 0.06, 0.25)

@lru_cache(maxsize=500)
def spieluhr(f, s=2.2, schief=0.0):
    y = moden([f * (1 + schief), f * 2.005, f * 5.4, f * 8.9], [s, s * 0.5, 0.25, 0.1], [1, 0.12, 0.2, 0.06], s)
    y[:N(0.004)] += rausch(0.004) * 0.08
    return y * huell(s, 0.001, 0.2)

@lru_cache(maxsize=500)
def celesta(f, s=2.6):
    y = moden([f, f * 2.0, f * 3.01, f * 4.17], [s, s * 0.45, s * 0.25, 0.18], [1, 0.3, 0.12, 0.08], s)
    return y * huell(s, 0.004, 0.3)

def glocke(f, s=5.0):
    teil = [0.5, 1.0, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011, 4.166]
    amp = [0.55, 0.9, 0.7, 0.35, 1.0, 0.3, 0.3, 0.25, 0.15]
    dau = [s, s * 0.8, s * 0.65, s * 0.5, s * 0.45, s * 0.25, s * 0.22, s * 0.18, s * 0.1]
    y = moden([f * k for k in teil], dau, amp, s)
    y += moden([f * k * 1.004 for k in teil[:5]], dau[:5], [a * 0.4 for a in amp[:5]], s)
    leg(y, knall(0.03, 0.02, 800, 6000), 0, 0.6)
    return y * huell(s, 0.001, 0.4) / 3

def trommel(f=70, s=0.9, schlag=0.5, fell=0.0):
    t = zeit(s); y = np.zeros_like(t)
    for k, a, d in [(1, 1, 1), (1.59, .5, .6), (2.14, .3, .45), (2.65, .18, .3), (3.16, .1, .2)]:
        ff = f * k * (1 + 0.35 * np.exp(-t / 0.035))
        y += a * np.sin(TAU * np.cumsum(ff) / SR) * np.exp(-6.9 * t / (s * d))
    y += knall(s, 0.06, 100, 2500) * schlag
    if fell: y += knall(s, 0.18, 900, 6000) * fell
    a = N(0.003); y[:a] *= np.linspace(0, 1, a)
    return y / (np.abs(y).max() + 1e-9) * huell(s, 0.0005, 0.05)

# ── Stimme und Tiere ──
def stimme(s, f0, vok, sc=1.0, hauch=0.08, rau=0.0, block=160, n_h=40):
    """Glottisquelle mit gleitenden Formanten. f0: Kurve; vok: Vokalfolge, gleichmäßig verteilt."""
    n = N(s); t = zeit(s)
    f0 = f0 * (1 + rau * tp(rausch(s), 40) * 6 + 0.006 * np.sin(TAU * 5.5 * t))
    ph = TAU * np.cumsum(f0) / SR
    pos = np.linspace(0, len(vok) - 1, n)
    i0 = np.minimum(pos.astype(int), max(0, len(vok) - 2)); m = pos - i0
    y = np.zeros(n)
    idx = np.arange(0, n, block)
    for k in range(1, n_h + 1):
        fk = k * f0[idx]
        if fk.min() > 6500: break
        alle = np.stack([formant(fk, v, sc) for v in vok])
        j = np.arange(len(idx))
        g = alle[i0[idx], j] * (1 - m[idx]) + alle[np.minimum(i0[idx] + 1, len(vok) - 1), j] * m[idx]
        g[fk > 7000] = 0
        y += np.interp(np.arange(n), idx, g) * np.sin(k * ph) / k ** 0.7
    y /= np.abs(y).max() + 1e-9
    if hauch:
        h = rausch(s); a = VOKAL[vok[0]]
        h = sum(reso(h, f * sc, 6) * g for f, _, g in a) + bp(rausch(s), 2000, 6000) * 0.15
        y += h / (np.abs(h).max() + 1e-9) * hauch
    return y

def pfiff(s, f, huelle=None, ober=0.12):
    ph = TAU * np.cumsum(f) / SR
    y = np.sin(ph) + ober * np.sin(2 * ph)
    return y * (huelle if huelle is not None else huell(s, 0.012, s * 0.45))

def vogel(art=None):
    art = R.integers(4) if art is None else art
    y = np.zeros(N(1.6)); t = 0.0
    if art == 0:      # Triller
        f = U(3200, 4200)
        for i in range(int(R.integers(6, 12))):
            d = 0.035; leg(y, pfiff(d, np.linspace(f * 1.15, f * 0.9, N(d))), t); t += 0.062
    elif art == 1:    # zwei, drei Rufe
        f = U(2400, 3200)
        for i in range(int(R.integers(2, 4))):
            d = U(0.12, 0.2); leg(y, pfiff(d, f * (1 + 0.25 * np.sin(np.linspace(0, np.pi, N(d)))) * (1 - i * 0.07)), t); t += d + 0.09
    elif art == 2:    # Zwitscherfolge
        for i in range(int(R.integers(5, 10))):
            d = U(0.04, 0.11); a, b = U(2200, 5200), U(2200, 5200)
            leg(y, pfiff(d, np.linspace(a, b, N(d)) * (1 + 0.04 * np.sin(TAU * 45 * zeit(d)))), t, U(0.5, 1)); t += d + U(0.015, 0.06)
    else:             # Flötenvogel
        f = U(1500, 2100)
        for k in [1, 1.26, 1.12]:
            d = U(0.18, 0.28); leg(y, pfiff(d, np.full(N(d), f * k) * (1 + 0.012 * np.sin(TAU * 18 * zeit(d))), huell(d, 0.03, 0.08), 0.06), t); t += d + 0.03
    return y[:N(t + 0.1)]

def grille(f, s=0.09):
    t = zeit(s)
    y = np.sin(TAU * f * t + 0.3 * np.sin(TAU * f * 0.5 * t))
    imp = np.clip(np.sin(TAU * 52 * t), 0, 1) ** 2
    return y * imp * huell(s, 0.01, 0.02)

def krah(s=0.38, f=430):
    y = stimme(s, kurve(s, [(0, f * 0.9), (0.07, f * 1.1), (s, f * 0.8)]), ["a", "e", "a"], 1.35, 0.25, 0.09)
    y = np.tanh(y * 3) * (0.75 + 0.25 * np.sign(np.sin(TAU * 68 * zeit(s))))
    return bp(y, 500, 4200) * huell(s, 0.02, 0.1)

def uhu_ruf(s, f, h=1.0):
    y = stimme_rund(s, kurve(s, [(0, f * 0.96), (s * 0.2, f), (s, f * 0.9)]))
    return y * huell(s, s * 0.18, s * 0.35) * h
def stimme_rund(s, f):
    ph = TAU * np.cumsum(f) / SR
    y = np.sin(ph) + 0.1 * np.sin(2 * ph) + 0.05 * np.sin(3 * ph)
    return y + reso(rausch(s), float(np.mean(f)), 8) * 0.5

def frosch_ruf():
    s = U(0.22, 0.32); t = zeit(s)
    imp = np.zeros_like(t); tt = 0.0
    while tt < s - 0.01:
        i = N(tt); imp[i] = 1; tt += 1 / U(38, 46)
    y = reso(imp, U(520, 650), 9) + reso(imp, U(1150, 1350), 11) * 0.8 + reso(imp, 2300, 12) * 0.3
    return y / np.abs(y).max() * huell(s, 0.02, 0.07)

def heulen(s=3.4, f=400):
    fk = kurve(s, [(0, f * 0.72), (0.5, f), (1.4, f * 1.38), (s * 0.72, f * 1.3), (s, f * 0.85)])
    y = stimme(s, fk, ["u", "o", "o", "u"], 1.25, 0.05, 0.004)
    ph = TAU * np.cumsum(fk) / SR
    y = 0.6 * y + 0.5 * np.sin(ph) + 0.15 * np.sin(2 * ph)
    return tp(y * huell(s, 0.45, 1.0), 2400)

# ── Geräuschbausteine ──
def stein(f=None, s=0.14):
    f = f or U(500, 2200)
    y = moden([f, f * U(1.5, 1.8), f * U(2.3, 2.9), f * U(3.4, 4.3)], [U(.03, .09), .04, .025, .015], [1, .7, .5, .35], s)
    leg(y, knall(0.012, 0.008, 700, 9000), 0, 1.4)
    return y / np.abs(y).max()

def holz(f=None, s=0.3):
    f = f or U(180, 420)
    y = moden([f, f * 2.37, f * 3.9, f * 5.8], [.12, .07, .045, .025], [1, .6, .35, .2], s, 0.02)
    leg(y, knall(0.015, 0.01, 500, 7000), 0, 0.9)
    return y / np.abs(y).max()

def knochenklick(f=None):
    f = f or U(700, 1700)
    y = moden([f, f * 2.1, f * 3.3, f * 4.4], [.07, .05, .03, .02], [1, .8, .5, .25], 0.15, 0.03)
    leg(y, knall(0.008, 0.006, 1200, 9000), 0, 0.8)
    return y / np.abs(y).max()

def metall(f=None, s=0.7):
    f = f or U(900, 2100)
    y = moden([f, f * 1.47, f * 2.09, f * 2.76, f * 3.62], [.45, .35, .28, .18, .1], [1, .8, .7, .5, .35], s, 0.015)
    leg(y, knall(0.01, 0.008, 1500, 10000), 0, 0.7)
    return y / np.abs(y).max()

def knistern(s, dichte, lo=1500, hi=9000, ver=None):
    """Zufällige kurze Knackser (Funken, Feuer, Blätter)."""
    y = np.zeros(N(s))
    for t in R.uniform(0, s - 0.012, int(dichte * s)):
        d = U(0.001, 0.008)
        v = U(0, 1) ** 2.2 * (1 if ver is None else float(np.interp(t, *ver)))
        leg(y, knall(d, d, lo, U(lo * 1.6, hi), 0.0002), t, v)
    return y

def wumms(s, f1=110, f2=36, t60=None):
    t = zeit(s); f = f2 + (f1 - f2) * np.exp(-t / 0.12)
    y = np.sin(TAU * np.cumsum(f) / SR) * np.exp(-6.9 * t / (t60 or s))
    y[:N(0.003)] *= np.linspace(0, 1, N(0.003))
    return np.tanh(y * 2.2)

def blase(f=None, s=None):
    f = f or U(300, 1300); s = s or U(0.02, 0.07)
    t = zeit(s)
    return np.sin(TAU * np.cumsum(f * (1 + 0.6 * t / s)) / SR) * huell(s, 0.004, s * 0.6)

# ───────────────────────── Einzelklänge ─────────────────────────
S = {}       # Name -> (Funktion, Effektivwert in dBFS)
def schleife(name, rms=-22.0):
    def f(fn): S[name] = (fn, rms); return fn
    return f
E = {}       # Name -> (Funktion, Spitzenpegel)
def klang(name, spitze=0.85):
    def f(fn): E[name] = (fn, spitze); return fn
    return f

def donner_roll(y, t0, s, staerke=1.0, hoch=520):
    """Langes Rollen: mehrere Wellen aus tiefem Rauschen."""
    t = t0
    while t < s - 1.0:
        d = U(0.7, 1.9)
        x = tp(braun(d), U(hoch * 0.4, hoch)) + bp(rausch(d), 90, U(180, 380)) * 0.22
        x *= huell(d, U(0.04, 0.3), d * 0.7) * (1 + 0.5 * tp(rausch(d), 14) * 14).clip(0, 2.5)
        leg(y, x, t, staerke * np.exp(-(t - t0) / (s * 0.45)) * U(0.6, 1.2)); t += U(0.18, 0.6)
    leg(y, braun(s - t0) * huell(s - t0, 0.3, (s - t0) * 0.75), t0, staerke * 0.6)

def donner_nah(s, seite):
    y = np.zeros(N(s))
    # Vorentladung: Knistern, dann der Riss
    leg(y, knistern(0.14, 260, 2000, 12000), 0.0, 0.9)
    t = 0.09
    for i in range(int(R.integers(6, 9))):
        d = U(0.03, 0.14)
        leg(y, knall(d, d * 0.8, U(300, 1800), 13000), t, U(0.6, 1.3) * (1.6 if i == seite else 1)); t += U(0.012, 0.07)
    k = knall(1.1, 0.7, 60, 9000); k = fahrt(k, kurve(1.1, [(0, 9000), (0.15, 2500), (1.1, 300)]))
    leg(y, k / np.abs(k).max(), 0.13, 1.7)
    leg(y, wumms(1.4, 95, 34), 0.14, 1.2)
    y = np.tanh(y * 1.3)
    donner_roll(y, 0.35, s, 0.95, 650)
    y = hall(y, 2.6, 0.28, 3500)[:N(s)]
    return y * huell(s, 0.001, 1.3)

@klang("donner_nah1", 0.92)
def _(): return donner_nah(6.0, 1)
@klang("donner_nah2", 0.92)
def _(): return donner_nah(6.8, 3)

def donner_fern(s, hoch):
    y = np.zeros(N(s))
    leg(y, tp(knall(0.9, 0.7, 40, 900, 0.06), 500), 0.05, 0.7)
    donner_roll(y, 0.1, s, 1.0, hoch)
    y = hall(tp(y, 1200), 3.0, 0.45, 1500)[:N(s)]
    return y * huell(s, 0.12, 1.6)
@klang("donner_fern1", 0.7)
def _(): return donner_fern(5.0, 340)
@klang("donner_fern2", 0.65)
def _(): return donner_fern(6.2, 260)
@klang("donner_fern3", 0.6)
def _(): return donner_fern(4.4, 420)

@klang("einschlag", 0.92)
def _():
    s = 2.0; y = np.zeros(N(s))
    leg(y, knall(0.09, 0.07, 900, 14000), 0, 1.5)
    leg(y, knall(0.35, 0.22, 150, 6000), 0.012, 1.2)
    leg(y, wumms(0.7, 130, 38), 0.01, 1.3)
    leg(y, knistern(1.7, 190, 2200, 13000, ([0, 0.2, 1.7], [1, 0.7, 0.05])), 0.05, 0.9)
    # Restspannung: brummendes Britzeln
    t = zeit(1.0); b = np.sign(np.sin(TAU * 100 * t + 2 * np.sin(TAU * 7 * t))) * rausch(1.0)
    leg(y, hp(b, 2500) * np.clip(tp(rausch(1.0), 25) * 12, 0, 1) * huell(1.0, 0.01, 0.6), 0.08, 0.22)
    for i in range(14): leg(y, stein(U(300, 1100)), 0.12 + U(0, 1) ** 1.6 * 1.0, U(0.05, 0.2))
    return hall(np.tanh(y), 1.1, 0.2, 6000)[:N(2.3)]

def explosion(s, f, n_tr):
    y = np.zeros(N(s))
    leg(y, knall(0.05, 0.04, 500, 9000), 0, 1.0)
    k = knall(1.6, 1.1, 30, 8000, 0.004); k = fahrt(k, kurve(1.6, [(0, 6000), (0.08, 2600), (0.4, 650), (1.6, 140)]))
    leg(y, k / np.abs(k).max(), 0.008, 1.7)
    leg(y, wumms(1.5, f, 30), 0.0, 1.5)
    y = np.tanh(y * 1.5)
    leg(y, braun(s - 0.2) * huell(s - 0.2, 0.05, (s - 0.2) * 0.8), 0.15, 0.55)
    for i in range(n_tr):
        t = 0.3 + U(0, 1) ** 1.5 * (s - 1.0)
        leg(y, stein(U(250, 1500), 0.18), t, U(0.04, 0.26) * (1 - t / s))
    leg(y, knistern(s - 0.3, 70, 900, 8000, ([0, s - 0.3], [1, 0.1])), 0.2, 0.3)
    return hall(y, 1.8, 0.22, 4000)[:N(s + 0.3)] * huell(s + 0.3, 0.001, 0.7)
@klang("explosion1", 0.92)
def _(): return explosion(3.0, 115, 55)
@klang("explosion2", 0.92)
def _(): return explosion(3.4, 90, 80)

@klang("meteor", 0.85)
def _():
    s = 1.8; t = zeit(s)
    anst = (t / s) ** 2.2
    pf = fahrt(rausch(s), 2600 * (380 / 2600) ** (t / s), 14, "bp", 48)
    pf2 = fahrt(rausch(s), 3900 * (610 / 3900) ** (t / s), 18, "bp", 48)
    ton = np.sin(TAU * np.cumsum(1900 * (300 / 1900) ** (t / s) * (1 + 0.01 * np.sin(TAU * 23 * t))) / SR)
    brand = fahrt(rausch(s), 200 + 3000 * anst, 0.7)
    y = pf / np.abs(pf).max() * 0.7 + pf2 / np.abs(pf2).max() * 0.3 + ton * 0.12
    y = y * (0.08 + 0.92 * (t / s) ** 1.5) + brand * anst * 0.8 + braun(s) * anst * 1.1
    y += knistern(s, 90, 1500, 8000, ([0, s], [0.05, 1])) * 0.35
    return np.tanh(y * 1.1) * huell(s, 0.08, 0.012)

@klang("vulkan", 0.85)
def _():
    s = 5.0; y = np.zeros(N(s))
    leg(y, braun(s) * kurve(s, [(0, 0), (0.8, 1), (2.2, 0.8), (s, 0)]), 0, 1.0)
    for t, v in [(0.35, 1.0), (1.1, 0.7), (2.0, 0.45), (2.9, 0.3)]:
        leg(y, wumms(1.3, 80, 30), t, v); leg(y, tp(knall(1.2, 0.9, 40, 900, 0.02), 420), t, v * 0.9)
    leg(y, fahrt(rausch(3.5), kurve(3.5, [(0, 300), (0.6, 1100), (3.5, 200)])) * huell(3.5, 0.4, 2.4), 0.4, 0.22)
    for i in range(30): leg(y, tp(stein(U(200, 700)), 1500), U(1.0, 4.2), U(0.03, 0.14))
    return hall(tp(y, 2200), 3.0, 0.35, 1800)[:N(s)] * huell(s, 0.05, 1.2)

@klang("beben", 0.88)
def _():
    s = 6.0; h = kurve(s, [(0, 0), (1.0, 0.8), (2.4, 1), (4.2, 0.75), (s, 0)])
    y = braun(s, 22) * (0.7 + 0.6 * np.abs(tp(rausch(s), 7)) * 8).clip(0, 1.6)
    y += tp(braun(s), 90) * 0.8 * np.sin(TAU * 11 * zeit(s) + 3 * tp(rausch(s), 3) * 10)
    mahl = bp(rausch(s), 150, 900) * np.clip(tp(rausch(s), 18) * 11, 0, 1.5)
    y = (y + mahl * 0.45) * h
    for i in range(140):
        t = U(0.4, 5.2); leg(y, stein(U(180, 1100)), t, U(0.03, 0.22) * float(np.interp(t, [0, 2.4, 6], [0.2, 1, 0.2])))
    for t in [1.3, 2.7, 3.9]: leg(y, wumms(0.9, 70, 28), t, 0.7)
    return hall(np.tanh(y), 1.4, 0.2, 3000)[:N(s)] * huell(s, 0.05, 1.0)

@klang("steinschlag", 0.88)
def _():
    s = 2.6; y = np.zeros(N(s))
    for i in range(90):
        t = 0.02 + R.beta(1.6, 3.2) * 2.0
        leg(y, stein(U(220, 1700), 0.2), t, U(0.1, 0.75))
    for t in [0.15, 0.42, 0.7, 1.05]:
        leg(y, stein(U(150, 320), 0.35), t, 1.1); leg(y, wumms(0.35, 110, 45), t, 0.6)
    y += braun(s) * kurve(s, [(0, 0), (0.3, 0.6), (1.4, 0.25), (s, 0)])
    return hall(y, 1.3, 0.22, 5000)[:N(s)] * huell(s, 0.002, 0.5)

@klang("ast", 0.85)
def _():
    y = np.zeros(N(0.8))
    leg(y, knall(0.02, 0.012, 1200, 12000), 0.01, 1.2)
    leg(y, holz(310, 0.3), 0.012, 0.9)
    leg(y, knall(0.015, 0.01, 800, 9000), 0.055, 1.0); leg(y, holz(470, 0.2), 0.057, 0.6)
    leg(y, knistern(0.4, 110, 900, 8000, ([0, 0.4], [1, 0.05])), 0.07, 0.6)
    return hall(y, 0.7, 0.18, 5000)[:N(0.9)]

@klang("uhu", 0.6)
def _():
    y = np.zeros(N(2.2))
    leg(y, uhu_ruf(0.34, 335), 0.05, 0.85); leg(y, uhu_ruf(0.78, 315), 0.6, 1.0)
    return hall(y, 1.8, 0.4, 2500)[:N(2.6)] * huell(2.6, 0.01, 0.5)

@klang("kauz", 0.6)
def _():
    y = np.zeros(N(3.6))
    leg(y, uhu_ruf(0.55, 560), 0.05); t = 1.35
    leg(y, uhu_ruf(0.13, 500), t, 0.5)
    s = 1.3; x = stimme_rund(s, kurve(s, [(0, 520), (0.4, 590), (s, 500)])) * (0.6 + 0.4 * np.sin(TAU * 11 * zeit(s)) ** 2)
    leg(y, x * huell(s, 0.2, 0.55), t + 0.35, 0.95)
    return hall(y, 1.8, 0.4, 3000)[:N(4.0)] * huell(4.0, 0.01, 0.5)

@klang("rabe", 0.7)
def _():
    y = np.zeros(N(1.8))
    for t, f, v in [(0.02, 440, 1), (0.5, 420, 0.9), (1.0, 395, 0.75)]: leg(y, krah(U(0.3, 0.4), f), t, v)
    return hall(y, 1.2, 0.25, 4000)[:N(2.0)] * huell(2.0, 0.002, 0.3)

@klang("wolf_fern", 0.5)
def _():
    y = np.zeros(N(5.0))
    leg(y, heulen(3.3, 390), 0.1); leg(y, heulen(2.6, 455), 1.7, 0.45)
    return tp(hall(y, 3.0, 0.6, 2200)[:N(5.8)], 2000) * huell(5.8, 0.05, 1.2)

def reibung(s, rate, koerper):
    """Haft-Gleit-Anregung durch Holzresonanzen."""
    imp = np.zeros(N(s)); t = 0.0
    while t < s:
        i = N(t)
        if i < len(imp): imp[i] = U(0.5, 1.0)
        t += 1 / max(5, float(np.interp(t, *rate))) * U(0.9, 1.1)
    y = sum(reso(imp, f, q) * a for f, q, a in koerper)
    return y / (np.abs(y).max() + 1e-9)

@klang("knarren", 0.7)
def _():
    k = [(310, 25, 1), (780, 30, .8), (1420, 30, .5), (2300, 25, .25)]
    y = np.zeros(N(2.2))
    a = reibung(0.9, ([0, 0.4, 0.9], [28, 85, 45]), k); leg(y, a * huell(0.9, 0.12, 0.2), 0.02)
    b = reibung(0.8, ([0, 0.8], [70, 18]), k); leg(y, b * huell(0.8, 0.08, 0.25), 1.15, 0.85)
    return hall(y, 0.9, 0.22, 4500)[:N(2.4)] * huell(2.4, 0.01, 0.3)

@klang("kette", 0.7)
def _():
    y = np.zeros(N(2.2))
    for i in range(46):
        t = 0.02 + (R.beta(1.3, 1.6) * 1.3 if i % 3 else U(0, 0.5))
        leg(y, metall(U(1100, 3200), 0.35), t, U(0.08, 0.55))
    leg(y, bp(rausch(1.3), 900, 4000) * np.clip(tp(rausch(1.3), 30) * 9, 0, 1) * huell(1.3, 0.1, 0.4), 0.05, 0.18)
    return hall(y, 1.6, 0.3, 6000)[:N(2.4)] * huell(2.4, 0.002, 0.4)

def laubschritt(v=1.0):
    y = np.zeros(N(0.42))
    leg(y, tp(knall(0.2, 0.11, 60, 700, 0.015), 500), 0.0, 0.9)
    leg(y, knistern(0.3, 420, 800, 7000, ([0, 0.08, 0.3], [0.3, 1, 0.05])), 0.01, 0.9)
    leg(y, bp(rausch(0.3), 1200, 5000) * huell(0.3, 0.06, 0.18), 0.02, 0.09)
    return y * v

@klang("schritte_hinter", 0.7)
def _():
    y = np.zeros(N(3.0))
    for t, v in [(0.05, 0.6), (1.0, 0.8), (2.05, 1.0)]:
        leg(y, laubschritt(v), t); leg(y, wumms(0.18, 90, 55), t + 0.01, v * 0.25)
    return hall(y, 0.6, 0.12, 4000)[:N(3.0)] * huell(3.0, 0.002, 0.3)

@klang("kichern", 0.55)
def _():
    y = np.zeros(N(2.6)); t = 0.1; f = 560
    for gruppe in (5, 3):
        for i in range(gruppe):
            d = U(0.085, 0.12)
            x = stimme(d, kurve(d, [(0, f * 1.12), (d, f * 0.9)]), ["i", "e"] if gruppe == 5 else ["e", "i"], 1.45, 0.35)
            leg(y, x * huell(d, 0.015, 0.045), t, U(0.6, 1.0) * (1 - i * 0.08)); t += d + U(0.04, 0.07); f *= 0.965
        t += 0.35; f = 640
    y += hp(y, 2000) * 0.2
    w = hall(y, 2.6, 0.65, 4500)[:N(3.4)]
    return w * huell(3.4, 0.01, 1.0)

@klang("atmen", 0.6)
def _():
    y = np.zeros(N(3.8))
    for t, d, ein in [(0.05, 0.9, True), (1.15, 1.2, False), (2.6, 0.8, True)]:
        n = rausch(d)
        x = (reso(n, 620 if ein else 430, 4) + reso(n, 1500 if ein else 1100, 5) * 0.8 + reso(n, 2700, 5) * 0.45 + hp(n, 3500) * 0.08)
        h = huell(d, d * (0.55 if ein else 0.15), d * (0.2 if ein else 0.7))
        x = x * h * (1 + 0.35 * np.clip(tp(rausch(d), 28) * 10, -1, 1))
        if not ein: x += tp(stimme(d, np.full(N(d), 74.0), ["o", "u"], 0.9, 0.0, 0.05), 900) * h * 0.14
        leg(y, x, t, 0.75 if ein else 1.0)
    return tp(y, 4200) * huell(3.8, 0.01, 0.3)

@klang("schwarm", 0.7)
def _():   # Fledermäuse: Flattern und hohe Rufe, die vorüberziehen
    d = 2.6; y = np.zeros(N(d))
    for i in range(170):
        t = float(np.clip(R.normal(1.0, 0.42), 0.05, 2.35)); n = tp(rausch(0.06), U(900, 2600)) * huell(0.06, 0.008, 0.04); leg(y, n, t, U(0.3, 1.0))
    for i in range(34):
        t = float(np.clip(R.normal(1.0, 0.45), 0.05, 2.3)); k = 0.045; tt = np.arange(N(k)) / SR; f = U(3800, 6200); leg(y, np.sin(2 * np.pi * (f * tt - f * 4.5 * tt ** 2)) * huell(k, 0.004, 0.03), t, U(0.05, 0.16))
    return hall(y, 1.8, 0.4, 5000)[:N(3.2)] * huell(3.2, 0.05, 0.9)

@schleife("summen", -21)
def _():   # Truhe hinter der Wand: gläserner, schwebender Akkord, 8 s ohne Naht
    s = 8.0; t = np.arange(N(s)) / SR; y = np.zeros(N(s))
    for f, v, w in [(220.0, 1.0, 2), (329.625, 0.7, 3), (440.0, 0.55, 5), (554.375, 0.35, 4), (880.0, 0.16, 7), (1318.5, 0.10, 6)]:
        f = round(f * s) / s; y += v * np.sin(2 * np.pi * f * t) * (0.62 + 0.38 * np.sin(2 * np.pi * w / s * t + f)) + v * 0.5 * np.sin(2 * np.pi * (f + 3 / s) * t)
    return y

@schleife("herz", -19)
def _():
    s = 0.86 * 4; y = np.zeros(N(s))
    for i in range(4):
        for dt, f, v in [(0.03, 62, 1.0), (0.27, 74, 0.7)]:
            x = wumms(0.24, f * 1.5, f * 0.75, 0.22) + tp(knall(0.24, 0.07, 30, 300, 0.008), 160) * 0.4
            leg(y, x * huell(0.24, 0.012, 0.08), i * 0.86 + dt, v, ring=True)
    return rf(y, None, 420)

def stachel(f, s, gliss=1.0, an=0.005):
    """Raue Streicher für Schreckmomente."""
    t = zeit(s); fk = f * gliss ** np.clip(t / s, 0, 1) * (1 + 0.012 * np.sin(TAU * 9 * t))
    ph = TAU * np.cumsum(fk) / SR; y = np.zeros_like(t)
    for k in range(1, 18):
        if k * f * max(1, gliss) > 12000: break
        y += np.sin(k * ph + U(0, TAU)) / k ** 0.8
    y *= 0.65 + 0.35 * np.sin(TAU * U(11, 15) * t) ** 2
    return y / np.abs(y).max() * huell(s, an, s * 0.6)

@klang("schreck1", 0.86)
def _():
    s = 2.2; y = np.zeros(N(s))
    leg(y, wumms(1.2, 160, 40), 0, 1.3); leg(y, knall(0.3, 0.2, 200, 9000), 0, 1.1)
    for n in ["D5", "Eb5", "Ab5", "A5", "E6", "F6"]: leg(y, stachel(hz(n), 1.7, U(0.96, 1.04)), 0.0, 0.42)
    for n in ["C2", "Db2", "F#2"]: leg(y, stachel(hz(n), 1.9, 0.94), 0.0, 0.55)
    leg(y, moden([2137, 2911, 3643, 4409, 5279], [1.2, 1.0, .9, .7, .5], [1, .8, .7, .5, .4], 1.4), 0.01, 0.18)
    return hall(np.tanh(y * 1.2), 2.0, 0.3, 6000)[:N(2.8)] * huell(2.8, 0.001, 0.8)

@klang("schreck2", 0.9)
def _():
    s = 2.4; y = np.zeros(N(s))
    leg(y, knall(0.15, 0.1, 400, 11000), 0, 1.0); leg(y, trommel(52, 1.4, 1.0), 0, 1.3)
    schrei = stimme(1.3, kurve(1.3, [(0, 620), (0.12, 1180), (1.3, 940)]), ["a", "e", "a"], 1.3, 0.3, 0.07)
    leg(y, np.tanh(schrei * 2.5) * huell(1.3, 0.008, 0.8), 0.0, 0.8)
    for n in ["B1", "C2", "E3", "F3", "B3", "C4"]: leg(y, moden([hz(n) * k for k in range(1, 9)], [1.6 / k ** 0.3 for k in range(1, 9)], [1 / k ** 0.7 for k in range(1, 9)], 2.0, 0.006), 0.0, 0.2)
    leg(y, stachel(hz("F#5"), 1.6, 1.5), 0.05, 0.35); leg(y, stachel(hz("G5"), 1.6, 1.42), 0.05, 0.3)
    return hall(np.tanh(y * 1.2), 2.4, 0.35, 5000)[:N(3.0)] * huell(3.0, 0.001, 0.9)

@klang("stinger_fund", 0.75)
def _():
    y = np.zeros(N(2.6))
    for i, n in enumerate(["D4", "F#4", "A4", "D5", "F#5", "A5"]): leg(y, zupf(hz(n), 2.0, 4500, 2.0), 0.02 + i * 0.085, 0.55)
    for n in ["D6", "A6"]: leg(y, celesta(hz(n), 1.8), 0.56, 0.22)
    for n in ["D4", "A4", "F#5"]: leg(y, streich(hz(n), 1.2, 0.35, 2400, 0.7), 0.25, 0.14)
    return hall(y, 1.8, 0.3, 6000)[:N(3.0)] * huell(3.0, 0.002, 0.7)

@klang("stinger_gefahr", 0.85)
def _():
    y = np.zeros(N(2.6))
    leg(y, trommel(55, 1.3, 0.7), 0.02, 1.0); leg(y, trommel(58, 1.0, 0.6), 0.42, 0.8)
    for n in ["C2", "G2", "C3"]: leg(y, horn(hz(n), 1.5), 0.02, 0.4)
    leg(y, horn(hz("F#3"), 1.3), 0.42, 0.45); leg(y, horn(hz("C4"), 1.3), 0.42, 0.25)
    leg(y, streich(hz("C2"), 1.4, 0.05, 1200, 0.7), 0.02, 0.35)
    return hall(y, 2.0, 0.3, 4000)[:N(3.0)] * huell(3.0, 0.002, 0.7)

@klang("specht", 0.6)
def _():
    y = np.zeros(N(1.2))
    for i in range(14): leg(y, holz(U(560, 600), 0.12), 0.05 + i * 0.052 * (1 - i * 0.008), np.sin((i + 2) / 18 * np.pi))
    return hall(y, 1.4, 0.35, 4000)[:N(1.6)] * huell(1.6, 0.002, 0.4)

@klang("biene", 0.45)
def _():
    s = 2.4; t = zeit(s)
    f = 215 * (1 + 0.07 * np.sin(TAU * 0.9 * t) + 0.05 * tp(rausch(s), 6) * 15)
    ph = TAU * np.cumsum(f) / SR
    y = sum(np.sin(k * ph) / k ** 0.8 * (1.0 if k % 2 else 0.7) for k in range(1, 22))
    y = y * (0.8 + 0.2 * np.sin(TAU * 31 * t))
    y = bp(y, 150, 3200) * kurve(s, [(0, 0), (0.5, 0.5), (1.1, 1), (1.5, 0.45), (1.9, 0.8), (s, 0)])
    return y

@klang("frosch", 0.55)
def _():
    y = np.zeros(N(1.4))
    a = frosch_ruf(); leg(y, a, 0.03); leg(y, a, 0.45, 0.8); leg(y, frosch_ruf(), 0.82, 0.6)
    return hall(y, 0.6, 0.15, 3000)[:N(1.5)] * huell(1.5, 0.002, 0.2)

@klang("kuckuck", 0.55)
def _():
    y = np.zeros(N(2.4))
    for t0 in (0.05, 1.2):
        for dt, n, d in [(0, "E5", 0.2), (0.34, "C5", 0.34)]:
            leg(y, floete(hz(n), d) * huell(d + 0.15, 0.025, 0.2), t0 + dt)
    return hall(tp(y, 3000), 1.8, 0.4, 3000)[:N(2.8)] * huell(2.8, 0.002, 0.5)

@klang("hahn", 0.6)
def _():
    y = np.zeros(N(2.0)); t = 0.03
    for d, p, rau in [(0.16, [480, 640, 600], 0.05), (0.13, [560, 700, 660], 0.04), (0.2, [650, 860, 820], 0.03), (0.85, [800, 1060, 980, 560], 0.05)]:
        fk = np.interp(zeit(d), np.linspace(0, d, len(p)), p)
        x = np.tanh(stimme(d, fk, ["e", "a", "o"], 1.45, 0.15, rau) * 2.2)
        leg(y, bp(x, 500, 5200) * huell(d, 0.02, min(0.25, d * 0.3)), t); t += d + 0.04
    return hall(y, 1.2, 0.3, 4000)[:N(2.3)] * huell(2.3, 0.002, 0.4)

@klang("glocke_dorf", 0.7)
def _():
    y = np.zeros(N(6.5))
    for t, v in [(0.02, 1.0), (1.5, 0.85), (3.0, 0.9)]: leg(y, glocke(392, 3.4), t, v)
    return hall(y, 2.2, 0.3, 3500)[:N(6.8)] * huell(6.8, 0.001, 1.5)

@klang("hammer_fern", 0.5)
def _():
    y = np.zeros(N(2.4))
    for t, v in [(0.03, 1), (0.6, 0.85), (1.17, 1.0), (1.45, 0.3)]:
        leg(y, metall(1240, 0.6), t, v); leg(y, wumms(0.15, 180, 90), t, v * 0.4)
    return tp(hall(y, 1.6, 0.45, 3000), 3500)[:N(2.8)] * huell(2.8, 0.001, 0.5)

def gemurmel(s, n, ring=False, lachen=True):
    y = np.zeros(N(s))
    for i in range(n):
        f = U(95, 150) if i % 2 == 0 else U(180, 270)
        t = U(0, s if ring else s * 0.6)
        for k in range(int(R.integers(3, 9))):
            d = U(0.09, 0.24)
            v = [str(x) for x in R.choice(list("aoeiu"), 2)]
            x = stimme(d, kurve(d, [(0, f * U(0.9, 1.2)), (d, f * U(0.85, 1.1))]), v, U(0.95, 1.2), 0.15, 0.02, n_h=30)
            leg(y, x * huell(d, 0.03, 0.06), t, U(0.3, 0.8), ring=ring); t += d * U(0.8, 1.15)
    if lachen:
        t = s * 0.55; f = 260
        for i in range(6):
            d = 0.1; x = stimme(d, kurve(d, [(0, f * 1.15), (d, f * 0.9)]), ["a", "a"], 1.15, 0.3)
            leg(y, x * huell(d, 0.015, 0.05), t, 0.9 * (1 - i * 0.1), ring=ring); t += 0.145; f *= 0.95
    return y

@klang("lachen_dorf", 0.45)
def _():
    y = gemurmel(3.6, 7)
    return tp(hall(y, 1.0, 0.4, 3000), 2800)[:N(4.0)] * huell(4.0, 0.3, 0.9)

# ── Große Ereignisse: brechende Brücke, Eis, Lawine, Herde, Geysir ──
@klang("bruecke_reisst", 0.9)
def _():
    s = 3.6; y = np.zeros(N(s))
    leg(y, E["knarren"][0](), 0.0, 0.7)
    for t, f in [(0.75, 1900), (1.25, 1500), (1.7, 2300)]:      # Seile peitschen
        leg(y, knall(0.03, 0.02, 1500, 12000), t, 1.0); x = fahrt(rausch(0.35), kurve(0.35, [(0, f * 2), (0.35, f * 0.3)]), 3.0, "bp") * huell(0.35, 0.002, 0.25); leg(y, x, t + 0.01, 0.5)
    for i in range(16): t = 1.2 + R.beta(1.3, 2.4) * 1.9; leg(y, holz(U(140, 480), U(0.15, 0.4)), t, U(0.4, 1.0)); leg(y, knall(0.02, 0.015, 900, 9000), t, U(0.3, 0.9))
    for t in [1.3, 1.9, 2.4]: leg(y, wumms(0.6, 95, 38), t, 0.9)
    y += braun(s) * kurve(s, [(0, 0), (1.2, 0.1), (1.8, 0.6), (s, 0)])
    return hall(y, 2.2, 0.3, 4000)[:N(s)] * huell(s, 0.005, 0.8)

@klang("sturzwind", 0.8)
def _():
    s = 2.4; w = fahrt(rausch(s), kurve(s, [(0, 250), (1.2, 900), (s, 2600)]), 1.4, "bp") * kurve(s, [(0, 0), (0.3, 0.3), (2.2, 1.0), (s, 0.0)])
    return w + braun(s) * kurve(s, [(0, 0), (2.2, 0.5), (s, 0)])

def eis_ton(s, f0, f1):
    """Eis singt: hohe Töne laufen dem Knall voraus (Dispersion)."""
    t = zeit(s); f = f1 + (f0 - f1) * np.exp(-t * 14); return np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t * 5.5)
@klang("eis_kracht1", 0.88)
def _():
    y = np.zeros(N(2.2))
    leg(y, eis_ton(1.2, 4200, 240), 0.0, 0.8); leg(y, eis_ton(1.0, 3000, 170), 0.09, 0.6); leg(y, knall(0.05, 0.03, 700, 11000), 0.0, 0.9); leg(y, wumms(0.7, 120, 42), 0.01, 0.8)
    leg(y, knistern(1.1, 90, 1500, 9000, ([0, 1.1], [1, 0.03])), 0.05, 0.6)
    return hall(y, 2.6, 0.4, 6000)[:N(2.4)] * huell(2.4, 0.001, 0.8)
@klang("eis_kracht2", 0.88)
def _():
    y = np.zeros(N(2.4))
    for t, a, b in [(0.0, 5200, 320), (0.17, 3600, 210), (0.31, 2600, 150)]: leg(y, eis_ton(1.3, a, b), t, 0.7); leg(y, knall(0.03, 0.02, 1200, 12000), t, 0.8)
    leg(y, wumms(0.9, 100, 36), 0.3, 0.9); leg(y, knistern(1.4, 120, 1200, 9000, ([0, 1.4], [1, 0.02])), 0.1, 0.6)
    return hall(y, 2.6, 0.4, 6000)[:N(2.6)] * huell(2.6, 0.001, 0.9)
@klang("eis_bricht1", 0.9)
def _():
    s = 1.9; y = np.zeros(N(s))
    leg(y, knall(0.12, 0.09, 400, 9000), 0, 1.0); leg(y, wumms(0.6, 130, 45), 0, 1.0); leg(y, eis_ton(0.6, 2400, 200), 0, 0.5)
    for i in range(26): leg(y, moden([U(1800, 5200), U(2600, 7000)], [0.10, 0.07], [1, 0.6], 0.2), 0.03 + R.beta(1.2, 3) * 1.0, U(0.05, 0.3))
    leg(y, spritzer(1.3, 60, 1.0), 0.18, 0.8)
    return hall(y, 1.6, 0.25, 6000)[:N(s)] * huell(s, 0.001, 0.5)
@klang("eis_bricht2", 0.9)
def _():
    s = 1.7; y = np.zeros(N(s))
    for t in [0, 0.12, 0.2]: leg(y, knall(0.08, 0.06, 500, 10000), t, 0.8); leg(y, stein(U(500, 900), 0.2), t, 0.6)
    leg(y, wumms(0.5, 110, 40), 0.1, 1.0); leg(y, spritzer(1.2, 50, 1.0), 0.25, 0.8)
    for i in range(20): leg(y, moden([U(2000, 6000)], [0.09], [1], 0.18), 0.05 + U(0, 0.9), U(0.05, 0.25))
    return hall(y, 1.6, 0.25, 6000)[:N(s)] * huell(s, 0.001, 0.5)
@klang("tiefe_ruft", 0.85)
def _():
    s = 5.2; t = zeit(s); f = kurve(s, [(0, 62), (1.2, 88), (2.6, 58), (3.6, 70), (s, 40)]); ph = TAU * np.cumsum(f * (1 + 0.012 * np.sin(TAU * 5.1 * t))) / SR
    y = sum(np.sin(ph * k + k) * a for k, a in [(1, 1), (2, .7), (3, .45), (4, .3), (5.02, .22), (7.03, .12)]); y *= 1 + 0.35 * np.sin(TAU * kurve(s, [(0, 9), (s, 17)]) * t)
    y = y * kurve(s, [(0, 0), (0.6, 0.8), (1.6, 1), (2.6, 0.4), (3.3, 0.9), (s, 0)]) + bp(rausch(s), 80, 420) * 0.12
    return hall(np.tanh(y * 0.8), 4.5, 0.55, 1500)[:N(s)] * huell(s, 0.1, 1.2)
@klang("lawine", 0.92)
def _():
    s = 9.0; h = kurve(s, [(0, 0), (0.6, 0.35), (2.5, 0.8), (5.0, 1), (7.0, 0.7), (s, 0)])
    y = braun(s, 20) * 1.1 + tp(braun(s), 80) * 1.1 + fahrt(rausch(s), kurve(s, [(0, 300), (4.5, 1500), (s, 250)])) * 0.30
    y *= h * (1 + 0.35 * tp(rausch(s), 6) * 12).clip(0.3, 1.8)
    leg(y, knall(0.5, 0.35, 60, 3000), 0.0, 0.8); leg(y, wumms(1.4, 70, 26), 0.0, 1.0)
    for i in range(16): leg(y, wumms(0.6, U(60, 100), 30), U(1.0, 7.0), U(0.3, 0.7))
    return hall(np.tanh(y), 2.6, 0.3, 2500)[:N(s)] * huell(s, 0.01, 1.8)
@klang("herde", 0.88)
def _():
    s = 7.5; y = braun(s, 25) * kurve(s, [(0, 0), (2.5, 0.35), (4.5, 0.4), (s, 0)])
    for i in range(330):
        t = float(np.clip(R.normal(3.6, 1.6), 0.02, s - 0.3)); v = float(np.interp(t, [0, 3, 4.6, s], [0.15, 0.8, 1, 0.1])); leg(y, wumms(0.16, U(95, 170), 48), t, U(0.3, 0.8) * v); leg(y, bp(knall(0.05, 0.035, 200, 2600), 200, 2400), t, U(0.15, 0.4) * v)
    return hall(np.tanh(y * 0.9), 1.0, 0.15, 3000)[:N(s)] * huell(s, 0.05, 1.0)
@klang("geysir", 0.9)
def _():
    s = 4.6; y = fahrt(rausch(s), kurve(s, [(0, 500), (0.3, 4500), (2.6, 3200), (s, 900)])) * kurve(s, [(0, 0), (0.12, 1), (2.4, 0.75), (s, 0)]) * 0.6
    y += braun(s) * kurve(s, [(0, 0), (0.1, 1), (1.4, 0.5), (s, 0)]); leg(y, wumms(0.9, 110, 34), 0, 1.1); leg(y, spritzer(2.0, 80, 1.0), 1.7, 0.7)
    return hall(y, 1.3, 0.2, 6000)[:N(s)] * huell(s, 0.004, 1.2)
@klang("sternfall", 0.9)
def _():
    s = 4.2; t = zeit(s); y = fahrt(rausch(s), kurve(s, [(0, 5200), (3.2, 900), (s, 300)]), 1.6, "bp") * kurve(s, [(0, 0), (1.0, 0.2), (3.1, 1), (3.2, 0), (s, 0)])
    for f in [1480, 1976, 2637]: y += np.sin(TAU * np.cumsum(f * kurve(s, [(0, 1.5), (3.2, 0.7), (s, 0.7)])) / SR) * kurve(s, [(0, 0), (0.8, 0.10), (3.0, 0.16), (3.2, 0), (s, 0)])
    leg(y, knall(0.7, 0.5, 40, 5000), 3.15, 1.2); leg(y, wumms(1.0, 90, 26), 3.15, 1.4); leg(y, tp(knall(0.9, 0.8, 40, 900), 600), 3.2, 1.0)
    return hall(y, 1.8, 0.28, 5000)[:N(s)]
@klang("seil", 0.6)
def _():
    s = 1.4; y = np.zeros(N(s))
    for t in [0.05, 0.38, 0.72, 1.05]: leg(y, bp(rausch(0.2), 500, 3200) * huell(0.2, 0.03, 0.14), t, 0.7); leg(y, holz(U(180, 260), 0.12), t + 0.1, 0.25)
    return hall(y, 1.2, 0.2, 4000)[:N(s)]

@klang("fall", 0.75)
def _():
    y = np.zeros(N(0.8))
    leg(y, wumms(0.35, 120, 45), 0.02, 1.0); leg(y, tp(knall(0.25, 0.14, 60, 1200, 0.006), 800), 0.02, 0.9)
    leg(y, bp(rausch(0.3), 700, 3500) * huell(0.3, 0.03, 0.22), 0.0, 0.12)
    leg(y, wumms(0.25, 90, 45), 0.19, 0.45); leg(y, tp(knall(0.2, 0.1, 80, 900), 700), 0.19, 0.35)
    return hall(y, 0.6, 0.15, 3000)[:N(0.9)]

@klang("fall_schwer", 0.92)
def _():
    y = np.zeros(N(1.6))
    leg(y, wumms(1.1, 100, 28), 0.01, 1.4); leg(y, tp(knall(0.6, 0.4, 40, 1800, 0.004), 900), 0.01, 1.0)
    leg(y, wumms(0.5, 70, 30), 0.3, 0.6); leg(y, braun(1.3) * huell(1.3, 0.02, 1.1), 0.05, 0.5)
    for i in range(24): leg(y, stein(U(200, 900)), 0.08 + U(0, 1) ** 2 * 0.8, U(0.04, 0.2))
    return hall(np.tanh(y * 1.2), 1.0, 0.2, 2500)[:N(1.9)] * huell(1.9, 0.001, 0.4)

@klang("knochen", 0.8)
def _():
    y = np.zeros(N(1.6))
    for i in range(34):
        t = 0.01 + R.beta(1.4, 3.0) * 1.2
        leg(y, knochenklick(), t, U(0.15, 0.9) * (1 - t / 1.8))
    for t in [0.05, 0.3, 0.55]: leg(y, knochenklick(420), t, 0.8); leg(y, tp(knall(0.1, 0.06, 80, 900), 700), t, 0.4)
    return hall(y, 0.7, 0.18, 6000)[:N(1.8)] * huell(1.8, 0.001, 0.3)

@klang("stein_zerfall", 0.9)
def _():
    s = 2.4; y = np.zeros(N(s))
    leg(y, knall(0.12, 0.08, 200, 5000), 0, 0.9); leg(y, wumms(0.8, 90, 32), 0.02, 1.0)
    leg(y, bp(rausch(1.4), 120, 1100) * np.clip(tp(rausch(1.4), 22) * 10, 0, 1.4) * huell(1.4, 0.03, 0.9), 0.02, 0.7)
    for i in range(80):
        t = R.beta(1.4, 2.4) * 1.8; leg(y, stein(U(150, 1100), 0.22), t, U(0.08, 0.7))
    for t in [0.5, 0.85, 1.3]: leg(y, stein(U(130, 220), 0.4), t, 1.0); leg(y, wumms(0.4, 80, 35), t, 0.7)
    return hall(y, 1.1, 0.22, 4000)[:N(2.7)] * huell(2.7, 0.001, 0.4)

@klang("pflanze_tod", 0.75)
def _():
    y = np.zeros(N(1.6))
    leg(y, knistern(0.45, 260, 600, 6000, ([0, 0.1, 0.45], [0.6, 1, 0.1])), 0.01, 1.0)
    a = reibung(1.0, ([0, 1.0], [110, 22]), [(520, 18, 1), (1150, 20, .7), (2100, 18, .35)]); leg(y, a * huell(1.0, 0.06, 0.5), 0.12, 0.7)
    for i in range(26): leg(y, blase(U(180, 700), U(0.02, 0.05)), 0.08 + U(0, 1) ** 1.4 * 1.0, U(0.1, 0.35))
    leg(y, fahrt(rausch(0.9), kurve(0.9, [(0, 4000), (0.9, 500)])) * huell(0.9, 0.05, 0.6), 0.35, 0.22)
    return hall(y, 0.6, 0.15, 5000)[:N(1.7)] * huell(1.7, 0.001, 0.3)

def schrei(f, sc):
    s = 0.62
    y = stimme(s, kurve(s, [(0, f * 1.05), (0.07, f * 1.22), (0.3, f * 0.95), (s, f * 0.55)]), ["a", "a", "o", "u"], sc, 0.22, 0.035)
    y = np.tanh(y * 1.8) * huell(s, 0.018, 0.28)
    return hall(y, 0.9, 0.25, 4000)[:N(1.0)] * huell(1.0, 0.002, 0.25)
@klang("schrei_m", 0.7)
def _(): return schrei(150, 1.0)
@klang("schrei_f", 0.6)
def _(): return schrei(340, 1.2)

@klang("hieb_fleisch", 0.82)
def _():
    y = np.zeros(N(0.45))
    leg(y, fahrt(knall(0.14, 0.09, 80, 6000, 0.002), kurve(0.14, [(0, 4000), (0.14, 300)])), 0, 1.4)
    leg(y, wumms(0.2, 170, 65), 0.003, 0.9)
    for i in range(12): leg(y, blase(U(250, 900), U(0.012, 0.035)), 0.012 + U(0, 1) ** 2 * 0.14, U(0.15, 0.45))
    leg(y, bp(rausch(0.18), 1500, 6000) * huell(0.18, 0.005, 0.15), 0.01, 0.18)
    return y * huell(0.45, 0.001, 0.08)

@klang("huf", 0.65)
def _():
    y = np.zeros(N(0.9))
    for t, f, v in [(0.02, 390, 1), (0.16, 330, 0.75), (0.45, 400, 0.95), (0.59, 340, 0.7)]:
        leg(y, holz(f, 0.14), t, v); leg(y, tp(knall(0.07, 0.04, 60, 1000), 700), t, v * 0.8)
    return hall(y, 0.5, 0.15, 4000)[:N(1.0)]

# Reitpferd: einzelne Hufschläge auf weichem und hartem Grund, Pfiff, Wiehern, Schnauben
for _i in range(1, 5):
    @klang("huf_w%d" % _i, 0.6)
    def _():
        y = np.zeros(N(0.24)); leg(y, wumms(0.18, U(105, 130), U(48, 58)), 0, 1.0); leg(y, tp(knall(0.09, 0.05, 60, 900, 0.004), U(420, 620)), 0.002, 0.9)
        leg(y, bp(rausch(0.12), 900, 3800) * huell(0.12, 0.012, 0.09), 0.012, 0.07); return y * huell(0.24, 0.001, 0.08)
    @klang("huf_h%d" % _i, 0.55)
    def _():
        y = np.zeros(N(0.3)); f = U(560, 760); leg(y, holz(f, 0.12), 0, 1.0); leg(y, metall(U(1900, 2500), 0.10), 0.001, 0.10); leg(y, stein(None, 0.08), 0.004, 0.45); leg(y, tp(knall(0.06, 0.03, 60, 900), 600), 0, 0.6)
        return hall(y, 0.3, 0.10, 4500)[:N(0.3)] * huell(0.3, 0.001, 0.1)
@klang("pferdepfiff", 0.5)
def _():
    a = pfiff(0.24, kurve(0.24, [(0, 1500), (0.10, 2300), (0.24, 2250)]), huell(0.24, 0.02, 0.06)); b = pfiff(0.62, kurve(0.62, [(0, 2350), (0.12, 1750), (0.30, 2500), (0.62, 2050)]), huell(0.62, 0.03, 0.25))
    y = np.zeros(N(1.1)); leg(y, a, 0.0, 1.0); leg(y, b, 0.30, 1.0); leg(y, bp(rausch(0.9), 1800, 4200) * huell(0.9, 0.02, 0.4), 0, 0.03); return hall(y, 1.1, 0.22, 5000)[:N(1.6)] * huell(1.6, 0.001, 0.5)
for _i, (_f, _s) in enumerate([(1.0, 1.5), (0.88, 1.15)], 1):
    @klang("wiehern%d" % _i, 0.62)
    def _(f=_f, s=_s):
        t = zeit(s); q = t / s; tief = np.interp(q, [0, .15, .45, 1], [.02, .05, .16, .22]); takt = 10.5 - 3.5 * q; zit = np.sin(TAU * np.cumsum(takt) / SR)
        f0 = f * kurve(s, [(0, 520), (s * .12, 1050), (s * .35, 900), (s * .7, 560), (s, 300)]) * (1 + tief * zit)
        y = stimme(s, f0, ["i", "e", "a", "o"], 0.72, 0.30, 0.05); y = np.tanh(y * 2.0) * (1 - np.clip(tief * 2.6, 0, .55) * (0.5 - 0.5 * zit)) * huell(s, 0.05, s * 0.4)
        return hall(y, 0.9, 0.2, 4200)[:N(s + .4)] * huell(s + .4, 0.002, 0.35)
@klang("schnauben", 0.45)
def _():
    s = 0.85; q = zeit(s); fl = 0.5 + 0.5 * np.sin(TAU * np.cumsum(kurve(s, [(0, 34), (s, 17)])) / SR); y = bp(rausch(s), 180, 2600) * (0.25 + 0.75 * fl ** 2) * huell(s, 0.04, 0.5) + 0.35 * tp(rausch(s), 220) * fl * huell(s, 0.05, 0.4)
    return y

def spritzer(s, n, v):
    y = np.zeros(N(s))
    k = fahrt(knall(min(s, 0.45), 0.25, 150, 9000, 0.008), kurve(min(s, 0.45), [(0, 1200), (0.05, 6000), (0.45, 1500)]))
    leg(y, k / np.abs(k).max(), 0.0, v)
    for i in range(n): leg(y, blase(), 0.03 + U(0, 1) ** 1.8 * (s - 0.12), U(0.05, 0.3))
    return y
@klang("platsch", 0.75)
def _():
    y = spritzer(1.1, 45, 1.0); leg(y, wumms(0.25, 140, 60), 0, 0.5)
    return hall(y, 0.5, 0.12, 6000)[:N(1.2)] * huell(1.2, 0.001, 0.3)

def schritt_gras():
    y = np.zeros(N(0.26))
    leg(y, tp(knall(0.12, 0.07, 60, 600, 0.008), 450), 0.0, 0.8)
    leg(y, bp(rausch(0.2), 1500, 6500) * huell(0.2, 0.035, 0.13), 0.005, 0.11)
    leg(y, knistern(0.18, 190, 1800, 7000), 0.015, 0.35)
    return y * huell(0.26, 0.002, 0.05)
def schritt_stein():
    y = np.zeros(N(0.24))
    leg(y, stein(U(900, 1500), 0.1), 0.004, 0.55)
    leg(y, knall(0.05, 0.03, 300, 4500), 0.004, 0.8)
    leg(y, wumms(0.09, 150, 70), 0.003, 0.5)
    leg(y, knistern(0.12, 100, 2000, 8000), 0.035, 0.18)
    return hall(y, 0.35, 0.14, 6000)[:N(0.3)] * huell(0.3, 0.001, 0.08)
def schritt_erde():
    y = np.zeros(N(0.24))
    leg(y, tp(knall(0.12, 0.08, 60, 1100, 0.004), 800), 0.0, 1.0)
    leg(y, wumms(0.1, 120, 60), 0.002, 0.45)
    leg(y, knistern(0.16, 260, 700, 4500, ([0, 0.16], [1, 0.1])), 0.01, 0.42)
    return y * huell(0.24, 0.001, 0.05)
def schritt_wasser():
    y = spritzer(0.45, 14, 0.8)
    return y * huell(0.45, 0.002, 0.15)
for _i in (1, 2, 3):
    E[f"schritt_gras{_i}"] = (schritt_gras, 0.5); E[f"schritt_stein{_i}"] = (schritt_stein, 0.6); E[f"schritt_erde{_i}"] = (schritt_erde, 0.6)
for _i in (1, 2): E[f"schritt_wasser{_i}"] = (schritt_wasser, 0.55)

# ───────────────────────── Schleifen ─────────────────────────

def wind(L, lo, hi, takte, stark=0.8, pfeif=0.0, pf=(450, 900)):
    y = rrausch(L, lo, hi, 0.6) * welle(L, takte, stark, 1 - stark, 1.6)
    y += rrausch(L, hi * 0.6, hi * 2.5, 0.3) * welle(L, [k + 2 for k in takte], 0.35, 0.02, 2.5)
    if pfeif:
        for i, f in enumerate(pf):
            y += rrausch(L, f * 0.94, f * 1.06) * welle(L, [takte[0] + i, takte[-1] + 2 * i + 1], pfeif, 0, 4)
    return y

def streu(y, n, fn, v=(0.3, 1.0), v0=1.0):
    """n Ereignisse gleichmäßig (mit Zittern) über den Ring verteilen."""
    s = len(y) / SR
    for i in range(n):
        leg(y, fn(), (i + U(0.05, 0.95)) * s / n, U(*v) * v0, ring=True)

def fern(x, t60=1.8, nass=0.45, hi=5000):
    return tp(hall(x, t60, nass, hi), hi)

@schleife("wind", -23)
def _():
    L = N(24); return wind(L, 90, 800, [2, 3, 5], 0.75, 0.12)

@schleife("regen", -22)
def _():
    L = N(20)
    y = rrausch(L, 700, 7000, 0.15) * welle(L, [3, 7], 0.25, 0.8) * 0.8 + rrausch(L, 100, 700, 0.4) * 0.3
    streu(y, 1700, lambda: knall(U(0.002, 0.012), 0.006, U(900, 3000), 9000), (0.05, 0.5))
    streu(y, 160, lambda: blase(U(500, 2000), U(0.01, 0.03)), (0.05, 0.25))
    return y

@schleife("feuer", -23)
def _():
    L = N(20)
    y = rrausch(L, 70, 500, 0.8) * welle(L, [11, 17, 29], 0.7, 0.5) * 0.7 + rrausch(L, 1500, 5000) * welle(L, [7, 13], 0.12, 0.02, 3)
    streu(y, 260, lambda: knall(U(0.002, 0.012), 0.008, U(900, 2500), 8000, 0.0002) * U(0.1, 1) ** 2, (0.2, 1.3))
    streu(y, 14, lambda: holz(U(600, 1300), 0.08), (0.15, 0.5))
    return y

@schleife("voegel", -28)
def _():
    L = N(32); y = np.zeros(L)
    streu(y, 22, vogel, (0.15, 1.0))
    return hall(y, 1.8, 0.4, 7000, ring=True) + rrausch(L, 200, 1500, 0.5) * welle(L, [2, 5], 0.02, 0.008)

def grillenchor(L, n, v):
    y = np.zeros(L); s = L / SR
    for i in range(n):
        f = U(3900, 5200); per = U(0.55, 0.95); k = max(1, int(s / per)); per = s / k
        ph = U(0, per); laut = U(0.3, 1.0); g = grille(f, U(0.06, 0.11))
        an = welle(k, [1, 2], 1.0, 0.0)
        for j in range(k):
            if an[j] > 0.3: leg(y, g, ph + j * per, laut * v, ring=True)
    return y

@schleife("grillen", -30)
def _():
    L = N(24); return hall(grillenchor(L, 7, 0.3), 0.8, 0.3, 7000, ring=True) + rrausch(L, 100, 600, 0.5) * 0.02

@schleife("hoehle", -27)
def _():
    L = N(28); y = rrausch(L, 45, 260, 0.9) * welle(L, [2, 3], 0.4, 0.5) * 0.55
    d = np.zeros(L)
    streu(d, 26, lambda: blase(U(700, 1900), U(0.025, 0.05)), (0.15, 0.8))
    streu(d, 3, lambda: stein(U(300, 900)), (0.05, 0.2))
    return y + hall(d, 3.2, 0.6, 5000, ring=True)

@schleife("amb_wald", -26)
def _():
    L = N(36)
    y = wind(L, 250, 1600, [2, 3, 5], 0.7) * 0.45 + rrausch(L, 2500, 7000) * welle(L, [3, 4, 7], 0.11, 0.01, 2.5)
    v = np.zeros(L)
    streu(v, 12, vogel, (0.08, 0.45))
    for t in [9.0, 27.5]:
        for i in range(12): leg(v, holz(590, 0.1), t + i * 0.055, 0.14, ring=True)
    for t in [17.0]:
        for dt, n in [(0, "E5"), (0.35, "C5"), (1.2, "E5"), (1.55, "C5")]: leg(v, floete(hz(n), 0.2), t + dt, 0.07, ring=True)
    streu(v, 3, lambda: holz(U(150, 260), 0.3), (0.04, 0.1))
    return y + hall(v, 2.0, 0.45, 7000, ring=True)

@schleife("amb_wiese", -27)
def _():
    L = N(32)
    y = wind(L, 150, 900, [2, 3], 0.65) * 0.55 + rrausch(L, 3000, 8000) * welle(L, [2, 5], 0.05, 0.008, 2)
    v = np.zeros(L)
    streu(v, 7, vogel, (0.1, 0.35))
    y += grillenchor(L, 3, 0.035) * welle(L, [2], 1.0, 0.1)
    t = zeit(3.0); ph = TAU * 208 * t + 9 * np.sin(TAU * 1.1 * t)
    summ = bp(sum(np.sin(k * ph) / k for k in range(1, 14)), 150, 2500) * np.sin(np.pi * t / 3.0) ** 2
    leg(y, summ, 7.0, 0.045); leg(y, summ, 23.0, 0.03)
    return y + hall(v, 1.4, 0.35, 8000, ring=True)

def aechzen(s, f):
    fk = kurve(s, [(0, f), (s * 0.4, f * 1.18), (s, f * 0.78)])
    y = stimme(s, fk, ["u", "o", "u"], 0.85, 0.12, 0.02, n_h=30)
    return y * np.sin(np.pi * zeit(s) / s) ** 1.6

@schleife("amb_dunkel", -24)
def _():
    L = N(40); s = 40; t = np.arange(L) / SR
    y = np.zeros(L)
    for f, v in [(55.0, 1.0), (55.4, 0.8), (82.4, 0.35), (58.25, 0.3)]:
        f = round(f * s) / s
        y += v * np.sin(TAU * f * t + 0.6 * np.sin(TAU * 3 * t / s + f)) * welle(L, [1, 3], 0.5, 0.5)
    y = y * 0.08 + rrausch(L, 35, 180, 1.0) * 0.4
    y += wind(L, 200, 650, [2, 3, 7], 0.9, 0.55, (330, 470)) * 0.33
    g = np.zeros(L)
    for tt, f, v in [(5, 92, .5), (19, 130, .3), (31, 75, .45)]: leg(g, aechzen(U(2.6, 3.6), f), tt, v * 0.5, ring=True)
    leg(g, E["knarren"][0](), 12.5, 0.12, ring=True)
    leg(g, E["kette"][0](), 26.0, 0.07, ring=True)
    leg(g, glocke(146.8, 5.0), 36.5, 0.09, ring=True)
    return y + rf(hall(g, 3.5, 0.65, 2500, ring=True), None, 2500)

@schleife("amb_sturm", -20)
def _():
    L = N(32)
    y = wind(L, 60, 700, [3, 5, 8], 0.8, 0.45, (520, 760)) + rrausch(L, 28, 130, 1.0) * welle(L, [4, 7], 0.6, 0.3)
    y += rrausch(L, 1200, 6000, 0.2) * welle(L, [3, 5, 8], 0.3, 0.02, 3)
    d = np.zeros(L); leg(d, donner_fern(5.0, 300), 11, 0.22, ring=True); leg(d, donner_fern(4.0, 240), 25, 0.15, ring=True)
    return y + d

@schleife("amb_dorf", -28)
def _():
    L = N(36); y = wind(L, 120, 600, [2, 3], 0.5) * 0.25
    m = gemurmel(36.0, 28, ring=True, lachen=False)
    y += rf(hall(m, 1.2, 0.5, 2500, ring=True), 120, 2200) * 0.07 * welle(L, [3, 5], 0.7, 0.4)
    d = np.zeros(L)
    for t0 in [4.0, 22.0]:
        for i in range(5): leg(d, metall(1240, 0.5), t0 + i * 0.62, 0.07 * U(0.7, 1), ring=True)
    for t0 in [11.0, 30.5]:   # Huhn
        tt = t0
        for i in range(int(R.integers(4, 7))):
            du = 0.09 if i % 4 else 0.22
            x = stimme(du, kurve(du, [(0, 430), (du, 560 if du > 0.1 else 390)]), ["o", "a"], 1.5, 0.2, 0.04)
            leg(d, x * huell(du, 0.008, du * 0.5), tt, 0.1, ring=True); tt += du + U(0.07, 0.2)
    for t0 in [16.0]:         # Hund in der Ferne
        for i in range(3):
            x = stimme(0.16, kurve(0.16, [(0, 330), (0.04, 420), (0.16, 250)]), ["o", "a", "u"], 1.0, 0.3, 0.06)
            leg(d, x * huell(0.16, 0.01, 0.09), t0 + i * 0.42, 0.11, ring=True)
    leg(d, E["knarren"][0](), 27.0, 0.07, ring=True)
    streu(d, 4, lambda: vogel(), (0.05, 0.18))
    return y + hall(d, 1.6, 0.45, 5000, ring=True)

@schleife("amb_nacht", -28)
def _():
    L = N(36)
    y = wind(L, 90, 500, [2, 3], 0.6) * 0.28 + grillenchor(L, 6, 0.09)
    d = np.zeros(L)
    for t0 in [6.0, 7.4, 24.0]:
        for i in range(int(R.integers(2, 4))): leg(d, frosch_ruf(), t0 + i * 0.42, U(0.05, 0.11), ring=True)
    leg(d, uhu_ruf(0.3, 330), 15.0, 0.07, ring=True); leg(d, uhu_ruf(0.7, 310), 15.55, 0.09, ring=True)
    return y + rf(hall(d, 2.2, 0.55, 3000, ring=True), None, 3200)

@schleife("tornado", -19)
def _():
    L = N(24)
    dreh = welle(L, [31, 32], 0.6, 0.45, 1.0)
    y = rrausch(L, 45, 350, 0.9) * dreh * 1.2 + rrausch(L, 300, 1100, 0.3) * welle(L, [29, 47], 0.8, 0.2, 2) * 0.7
    for f in (420, 640, 980):
        y += rrausch(L, f * 0.93, f * 1.07) * welle(L, [int(R.integers(3, 9)), int(R.integers(11, 19))], 0.55, 0.05, 3)
    d = np.zeros(L)
    streu(d, 70, lambda: holz(U(150, 700), 0.2), (0.05, 0.4))
    streu(d, 60, lambda: stein(U(200, 900)), (0.05, 0.3))
    return y + d * 0.6

@schleife("lava", -23)
def _():
    L = N(24)
    y = rrausch(L, 30, 190, 1.0) * welle(L, [5, 9], 0.5, 0.5) * 0.8 + rrausch(L, 2500, 7000) * welle(L, [4, 7, 11], 0.09, 0.008, 4)
    streu(y, 150, lambda: tp(blase(U(60, 260), U(0.05, 0.16)), 900), (0.1, 0.7))
    streu(y, 120, lambda: knall(U(0.003, 0.02), 0.01, 500, 4000), (0.05, 0.4))
    for t in [3.0, 9.5, 15.0, 20.5]:
        leg(y, fahrt(rausch(1.2), kurve(1.2, [(0, 1500), (1.2, 6000)])) * np.sin(np.pi * zeit(1.2) / 1.2) ** 2, t, 0.05, ring=True)
    return y

@schleife("wasser", -26)
def _():
    L = N(30)
    a = welle(L, [6], 1.0, 0.0, 2.5); b = welle(L, [7, 11], 0.6, 0.0, 2.0)
    y = rrausch(L, 200, 1500, 0.5) * (0.18 + 0.8 * a) + rrausch(L, 1800, 7000, 0.2) * (np.roll(a, N(0.7)) * 0.4 + b * 0.12)
    streu(y, 190, lambda: blase(U(400, 1700), U(0.015, 0.05)), (0.03, 0.3))
    return y

@schleife("unheil", -23)
def _():
    L = N(30); s = 30; t = np.arange(L) / SR; y = np.zeros(L)
    for f, v, k in [(36.7, 1.0, 1), (38.9, 0.5, 2), (110.0, 0.25, 3), (116.5, 0.2, 2)]:
        f = round(f * s) / s
        y += v * np.tanh(2 * np.sin(TAU * f * t)) * welle(L, [k], 0.8, 0.2, 2) * 0.2
    y = rf(y, None, 500)
    st = np.zeros(L)
    for n, tt, d in [("B4", 0, 11), ("C5", 3, 12), ("F#5", 12, 10), ("G5", 16, 11), ("E5", 24, 9)]:
        leg(st, streich(hz(n), d, 4.0, 2200, 4.0), tt, 0.09, ring=True)
    tr = 0.75 + 0.25 * np.sin(TAU * round(6.3 * s) / s * t)
    y += hall(st * tr, 3.0, 0.5, 4000, ring=True) + rrausch(L, 60, 250, 0.8) * welle(L, [2, 5], 0.3, 0.05, 2)
    return y

# ───────────────────────── Musik ─────────────────────────
M = {}       # Name des Stücks -> Funktion, die {"basis": x, "melodie": y} liefert
def stueck(name):
    def f(fn): M[name] = fn; return fn
    return f

def akkord(n):
    """'D', 'Bm', 'Fmaj7', 'Am7', 'A7', 'Bdim' -> Halbtöne (MIDI, Grundton in Oktave 3)."""
    g = n[0]; r = n[1:]
    if r[:1] in ("#", "b"): g += r[0]; r = r[1:]
    w = midi(g + "3")
    iv = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "maj7": [0, 4, 7, 11], "dim": [0, 3, 6], "sus": [0, 5, 7]}[r]
    return [w + i for i in iv]

class Stueck:
    def __init__(self, bpm, schlaege, takte):
        self.b = 60.0 / bpm; self.sp = schlaege; self.takte = takte
        self.L = N(takte * schlaege * self.b)
        self.spuren = {}
    def spur(self, name):
        if name not in self.spuren: self.spuren[name] = np.zeros((2, self.L))
        return self.spuren[name]
    def t(self, takt, schlag=0.0): return (takt * self.sp + schlag) * self.b
    def note(self, spur, x, takt, schlag, v=1.0, pan=0.0, wackel=0.006):
        leg(self.spur(spur), x, max(0.0, self.t(takt, schlag) + U(-wackel, wackel)) % (self.L / SR), v * U(0.88, 1.08), pan, ring=True)
    def melodie(self, spur, instr, text, takt, v=1.0, pan=0.0, legato=1.0, okt=0):
        """'F#5:2 A5:1 -:1 | ...' Dauern in Schlägen; | nur zur Prüfung der Taktgrenzen."""
        pos = 0.0
        for tok in text.split():
            if tok == "|":
                assert abs(pos % self.sp) < 1e-6 or abs(pos % self.sp - self.sp) < 1e-6, f"Takt falsch vor {pos} in {text}"
                continue
            n, d = tok.split(":"); d = float(d)
            if n != "-":
                self.note(spur, instr(hz(midi(n) + 12 * okt), d * self.b * legato), takt + int(pos // self.sp), pos % self.sp, v, pan)
            pos += d
    def misch(self, gruppen, t60, nass, hell=5500):
        """gruppen: Liste der Spurnamen; liefert die verhallte Summe."""
        y = np.zeros((2, self.L))
        for g in gruppen: y += self.spuren[g]
        y = np.stack([rf(y[0], 35, 11000, 2), rf(y[1], 35, 11000, 2)])
        return hall(y, t60, nass, hell, ring=True, vor=0.02)

def i_zupf(f, d): return zupf(round(f, 2), min(3.2, max(0.5, d + 1.2)), 3200, 2.4)
def i_harfe(f, d): return zupf(round(f, 2), 3.2, 2200, 3.6, 0.45)
def i_floete(f, d): return floete(round(f, 2), round(max(0.12, d - 0.06), 3))
def i_cello(f, d): return cello(round(f, 2), round(d, 3))
def i_horn(f, d): return horn(round(f, 2), round(d * 0.92, 3))
def i_celesta(f, d): return celesta(round(f, 2))
def i_spieluhr(f, d): return spieluhr(round(f, 2), 2.2, 0.0)

def flaeche(st, spur, toene, takt, takte, v, art="streich", **kw):
    d = round(takte * st.sp * st.b * 0.96, 3)
    for i, m in enumerate(toene):
        f = round(hz(m), 2)
        x = streich(f, d, kw.get("an", 0.7), kw.get("hell", 2200), kw.get("ab", 0.8)) if art == "streich" else chor(f, d, kw.get("vokal", "u"), kw.get("an", 0.9))
        st.note(spur, x, takt, 0, v, (i / max(1, len(toene) - 1) - 0.5) * 1.2, 0.0)

@stueck("E")
def _():
    st = Stueck(86, 3, 32)
    A = "D G D A Bm G A D".split(); B = "G D Em A Bm G A7 D".split()
    akk = A + A + B + A
    for t, name in enumerate(akk):
        a = akkord(name)
        g, ter, q = a[0], a[1], a[2]
        for i, m in enumerate([g, q, g + 12, ter + 12, g + 12, q]):
            st.note("laute", zupf(round(hz(m), 2), 2.2, 2800, 2.2), t, i * 0.5, 0.42 if i == 0 else 0.3, -0.35)
        st.note("bass", zupf(round(hz(g - 12), 2), 2.4, 900, 2.5, 0.3), t, 0, 0.6, 0.05)
        flaeche(st, "streich", [g, ter + 12 if ter < 57 else ter, q], t, 1, 0.085, hell=1800, an=0.6)
        if 16 <= t < 24 or t >= 28:
            st.note("trommel", trommel(105, 0.5, 0.4), t, 0, 0.17, 0.2); st.note("trommel", trommel(160, 0.25, 0.7, 0.3), t, 2, 0.07, 0.25)
    TA = "F#5:2 A5:1 | B5:1.5 A5:0.5 G5:1 | F#5:2 D5:1 | E5:3 | D5:1 F#5:1 B5:1 | B5:1 A5:1 G5:1 | F#5:1 E5:1 C#5:1 | D5:3 |"
    TA2 = "A5:1.5 G5:0.5 F#5:1 | G5:1 B5:1 D6:1 | A5:2 F#5:1 | E5:2 A5:1 | B5:1 F#5:1 D5:1 | G5:1.5 A5:0.5 B5:1 | A5:1 E5:1 C#5:1 | D5:3 |"
    TB = "B4:1 D5:1 G5:1 | F#5:2 A5:1 | G5:1.5 F#5:0.5 E5:1 | C#5:2 E5:1 | D5:1 F#5:1 B5:1 | D6:2 B5:1 | A5:1 G5:1 E5:1 | D5:3 |"
    st.melodie("floete", i_floete, TA, 0, 0.34, 0.25)
    st.melodie("floete", i_floete, TA2, 8, 0.34, 0.25)
    st.melodie("harfe", i_zupf, TB, 16, 0.62, 0.35)
    st.melodie("streich2", i_cello, "G3:3 | A3:3 | B3:3 | A3:3 | F#3:3 | G3:3 | C#4:3 | D4:3 |", 16, 0.2, -0.15)
    st.melodie("floete", i_floete, TA, 24, 0.34, 0.25)
    for t, name in enumerate(akk):
        if t >= 24: a = akkord(name); st.note("harfe", i_harfe(hz(a[0] + 24), 1), t, 0, 0.16, 0.5); st.note("harfe", i_harfe(hz(a[2] + 24), 1), t, 1.5, 0.11, -0.5)
    return {"basis": st.misch(["laute", "bass", "streich", "trommel"], 1.8, 0.28), "melodie": st.misch(["floete", "harfe", "streich2"], 2.2, 0.36)}

@stueck("B")
def _():
    st = Stueck(66, 4, 20)
    akk = "Fmaj7 G Em7 Am7 Fmaj7 G C C Dm7 Em7 Fmaj7 G Fmaj7 G Em7 Am7 Dm7 G Fmaj7 Fmaj7".split()
    for t, name in enumerate(akk):
        a = akkord(name)
        folge = [a[0], a[2], a[0] + 12, a[1] + 12, a[2] + 12, a[1] + 12, a[-1] + (12 if len(a) > 3 else 0), a[2]]
        for i, m in enumerate(folge):
            st.note("harfe", i_harfe(hz(m), 1), t, i * 0.5, 0.3 if i % 4 == 0 else 0.2, -0.4 + i * 0.1, 0.012)
        flaeche(st, "chor", [a[0] + 12, a[1] + 12, a[2] + 12], t, 1, 0.075, "chor", vokal="u")
        flaeche(st, "tief", [a[0] - 12, a[0]], t, 1, 0.09, hell=900)
    mel = ("A5:3 C6:1 | B5:4 | G5:2 E5:2 | C6:3 B5:1 | A5:2 F5:2 | D6:3 B5:1 | C6:4 | -:2 G5:2 | "
           "F5:2 A5:2 | G5:2 B5:2 | A5:3 C6:1 | D6:4 | E6:3 C6:1 | B5:2 D6:2 | G5:4 | A5:2 E5:2 | F5:2 A5:1 C6:1 | B5:3 G5:1 | A5:4 | -:4 |")
    st.melodie("celesta", i_celesta, mel, 0, 0.26, 0.3)
    st.melodie("floete", i_floete, "-:4 | -:4 | -:4 | -:4 | -:4 | -:4 | -:4 | -:4 | A4:4 | B4:4 | C5:4 | B4:2 D5:2 | C5:3 A4:1 | D5:4 | B4:4 | C5:4 | A4:4 | D5:2 B4:2 | E5:4 | -:4 |", 0, 0.24, -0.2, 1.02)
    return {"basis": st.misch(["harfe", "chor", "tief"], 3.0, 0.4), "melodie": st.misch(["celesta", "floete"], 3.2, 0.45)}

@stueck("D")
def _():
    st = Stueck(70, 3, 28)
    akk = "Dm Dm Bb A Dm Gm Eb A Dm Dm Bb A Gm Eb Dm Dm Gm Dm Eb Dm Bb Gm A A Dm Eb A Dm".split()
    for t in range(0, 28, 2):
        a = akkord(akk[t])
        st.note("cello", cello(round(hz(a[0] - 12), 2), round(2 * 3 * st.b, 3), 1.2), t, 0, 0.3, -0.2, 0.0)
        flaeche(st, "chor", [a[0], a[2]] if t % 8 != 6 else [a[0], a[0] + 1, a[0] + 6], t, 2, 0.11, "chor", vokal="o", an=1.8)
    for t in range(28):
        if t % 4 == 0: st.note("puls", trommel(46, 1.3, 0.15), t, 0, 0.3); st.note("puls", trommel(46, 1.0, 0.1), t, 0.55, 0.17)
        if t % 7 == 5: st.note("fern", streich(round(hz("A5") if t < 14 else hz("Bb5"), 2), 5.0, 2.4, 2600, 1.6), t, 0, 0.055, 0.6)
    uhr = ("D5:1 A5:1 F5:1 | E5:1 F5:1 D5:1 | D5:1 F5:1 Bb5:1 | A5:2 C#5:1 | D5:1 A5:1 F5:1 | G5:1 Bb5:1 D6:1 | Eb6:1 D6:1 Bb5:1 | A5:3 | "
           "D5:1 A5:1 F5:1 | E5:1 F5:1 A4:1 | Bb4:1 D5:1 F5:1 | E5:2 C#5:1 | -:3 | -:3 |")
    pos = 0.0
    for tok in uhr.split():
        if tok == "|": continue
        n, d = tok.split(":"); d = float(d)
        if n != "-":
            st.note("uhr", spieluhr(round(hz(n), 2), 2.4, U(-0.006, 0.006)), int(pos // 3), pos % 3, 0.25, 0.35, 0.03)
        pos += d
    st.melodie("solo", i_cello, "D3:3 | A3:2 G#3:1 | Bb3:3 | A3:3 | F3:2 E3:1 | D3:3 | G3:2 Eb3:1 | C#3:3 |", 14, 0.3, 0.15, 1.05)
    st.melodie("uhr", i_spieluhr, "F5:1 -:2 | E5:1 -:2 | D5:1 -:1 Ab5:1 | D5:2 -:1 | -:3 | A5:1 F5:1 D5:1 |", 22, 0.2, -0.4)
    return {"basis": st.misch(["cello", "chor", "puls", "fern"], 3.6, 0.45, 3500), "melodie": st.misch(["uhr", "solo"], 3.4, 0.5, 5000)}

@stueck("S")
def _():
    st = Stueck(92, 4, 28)
    akk = "Cm Cm Ab Bb Cm Cm Ab G Cm Fm Ab Eb Fm Cm Db G Cm Cm Ab Bb Fm Ab Bb G Cm Ab G G".split()
    for t, name in enumerate(akk):
        a = akkord(name); g = a[0] - 12 if a[0] - 12 >= 36 else a[0]
        for i, (m, v) in enumerate([(g, 1), (g, .55), (g + 7, .7), (g, .55), (g + 12, .8), (g, .55), (g + 7, .65), (g + (3 if "m" in name else 4), .6)]):
            st.note("ost", streich(round(hz(m), 2), 0.22, 0.02, 1500, 0.14), t, i * 0.5, 0.2 * v, -0.15, 0.004)
        flaeche(st, "tief", [g - 12 if g >= 43 else g, g], t, 1, 0.09, hell=700, an=0.15, ab=0.3)
        st.note("tr", trommel(55, 1.1, 0.7), t, 0, 0.42, -0.1)
        st.note("tr", trommel(62, 0.8, 0.6), t, 2.5, 0.26, 0.15)
        if t % 2: st.note("tr", trommel(88, 0.45, 0.8, 0.2), t, 3.5, 0.17, 0.3); st.note("tr", trommel(88, 0.4, 0.8, 0.2), t, 3.0, 0.12, 0.3)
    mel = ("C4:2 Eb4:1 G4:1 | G4:3 F4:1 | Ab4:2 G4:1 Eb4:1 | F4:4 | G4:2 C5:1 Bb4:1 | G4:4 | Ab4:2 C5:2 | B4:3 -:1 | "
           "C5:3 G4:1 | Ab4:2 F4:2 | Eb4:2 Ab4:1 C5:1 | Bb4:4 | C5:2 Ab4:2 | G4:2 Eb4:2 | F4:2 Ab4:1 Db5:1 | D5:4 |")
    st.melodie("horn", i_horn, mel, 4, 0.34, 0.2)
    st.melodie("horn2", i_horn, mel.replace("5:", "4:").replace("4:", "3:"), 4, 0.2, -0.3)
    for t in range(20, 28):
        a = akkord(akk[t]); flaeche(st, "chor", [a[0] + 12, a[1] + 12, a[2] + 12], t, 1, 0.17, "chor", vokal="a", an=0.25)
    st.melodie("horn", i_horn, "C5:4 | Eb5:4 | D5:4 | B4:2 G4:2 |", 24, 0.3, 0.2)
    return {"basis": st.misch(["ost", "tief", "tr"], 2.0, 0.25, 4000), "melodie": st.misch(["horn", "horn2", "chor"], 2.8, 0.36, 4500)}

@stueck("H")
def _():
    st = Stueck(168, 6, 32)     # 6/8, Schlag = Achtel
    akk = ("Am G Am D C G Am Am " "Am G C D F C G Am " "C G D Am C G Em Em " "Am G Am D F G Am Am").split()
    for t, name in enumerate(akk):
        a = akkord(name)
        for i, m in enumerate([a[0], a[2], a[0] + 12, a[1] + 12, a[0] + 12, a[2]]):
            st.note("laute", zupf(round(hz(m), 2), 2.0, 2600, 2.0), t, i, 0.38 if i % 3 == 0 else 0.24, -0.3)
        st.note("bass", zupf(round(hz(a[0] - 12), 2), 2.2, 800, 2.2, 0.3), t, 0, 0.55)
        if t % 2 == 0: flaeche(st, "streich", [a[0], a[2], a[1] + 12], t, 2, 0.07, hell=1700, an=1.0)
        st.note("tr", trommel(98, 0.45, 0.35), t, 0, 0.13, 0.2); st.note("tr", trommel(150, 0.22, 0.6, 0.3), t, 4, 0.05, 0.25)
    mel = ("E5:4 A5:2 | G5:4 D5:2 | E5:3 C5:3 | D5:6 | E5:3 G5:3 | D5:4 B4:2 | C5:3 B4:3 | A4:6 | "
           "A5:4 B5:2 | G5:3 B5:3 | C6:4 G5:2 | A5:4 F#5:2 | A5:3 F5:3 | G5:3 E5:3 | D5:4 G5:2 | E5:6 |")
    st.melodie("floete", i_floete, mel, 0, 0.3, 0.25)
    st.melodie("cello", i_cello, "E4:6 | D4:6 | F#4:6 | E4:6 | G4:4 E4:2 | D4:6 | E4:4 G4:2 | B3:6 |", 16, 0.3, -0.1)
    st.melodie("floete", i_floete, "A5:4 C6:2 | B5:4 D6:2 | C6:3 A5:3 | A5:3 F#5:3 | A5:4 G5:2 | B5:3 G5:3 | A5:6 | -:6 |", 24, 0.3, 0.25)
    return {"basis": st.misch(["laute", "bass", "streich", "tr"], 2.0, 0.3), "melodie": st.misch(["floete", "cello"], 2.6, 0.4)}

@stueck("K")
def _():
    st = Stueck(50, 4, 16)
    akk = "Em Em F Em Dm Em F Em Em C F Em Dm Dm F Em".split()
    for t, name in enumerate(akk):
        a = akkord(name)
        g = a[0] - 12 if a[0] - 12 >= 36 else a[0]
        if t % 2 == 0:
            flaeche(st, "drone", [40, 47], t, 2, 0.13, hell=600, an=2.0, ab=2.5)
        flaeche(st, "chor", [g + 12, a[2] - 12 + 12], t, 1, 0.09, "chor", vokal="u", an=1.6)
        st.note("tr", trommel(44, 1.8, 0.2), t, 0, 0.32)
        st.note("tr", trommel(44, 1.2, 0.15), t, 0.7, 0.16)
        if t % 4 == 2: st.note("tr", metall(520, 1.5), t, 2.6, 0.05, 0.7)
        if t % 5 == 3: st.note("tr", blase(1200, 0.05), t, 1.4, 0.12, -0.7)
    st.melodie("cello", i_cello, "-:4 | E3:3 F3:1 | E3:4 | -:4 | D3:2 F3:2 | E3:4 | -:4 | B2:4 | -:4 | C3:3 E3:1 | F3:4 | E3:4 | -:4 | A3:2 G3:2 | F3:3 E3:1 | E3:4 |", 0, 0.45, 0.1, 1.05)
    for tt, n, sl, p in [(0, "E4", 0, -0.5), (3, "B4", 2, 0.5), (6, "F4", 1, -0.3), (8, "E5", 0, 0.4), (11, "C5", 2, -0.5), (13, "F4", 0, 0.3)]:
        st.note("glocke", glocke(hz(n), 5.0), tt, sl, 0.16, p)
    return {"basis": st.misch(["drone", "chor", "tr"], 4.0, 0.45, 3000), "melodie": st.misch(["cello", "glocke"], 4.0, 0.5, 4000)}

@stueck("kampf")
def _():
    st = Stueck(138, 4, 36)
    akk = ("Dm Dm Bb C Dm Dm Bb A " "Dm F C Gm Dm Bb A A " "Gm Gm Dm Dm Bb C Dm Dm " "Dm Dm Bb C Gm Bb A A " "Bb C A A").split()
    for t, name in enumerate(akk):
        a = akkord(name); g = a[0] - 12 if a[0] - 12 >= 36 else a[0]
        for i, v in enumerate([1, .5, .6, .9, .5, .6, .85, .6]):
            st.note("ost", streich(round(hz(g + (12 if i == 6 else 0)), 2), 0.14, 0.01, 1700, 0.09), t, i * 0.5, 0.27 * v, -0.2, 0.003)
        for sl, v in [(0, 1), (1.5, .6), (2, .85)]: st.note("tr", trommel(58, 0.8, 0.8), t, sl, 0.42 * v)
        for sl in [1, 3]: st.note("tr", trommel(150, 0.3, 0.8, 0.5), t, sl, 0.19, 0.25)
        for i in range(8): st.note("tr", trommel(210, 0.1, 1.2, 0.5), t, i * 0.5, 0.05 if i % 2 else 0.035, -0.4, 0.003)
        if t % 4 == 3:
            for i in range(4): st.note("tr", trommel(95 - i * 8, 0.35, 0.7), t, 3 + i * 0.25, 0.2 + i * 0.04, -0.2 + i * 0.15)
        # volle Schicht: Akzente
        for sl in [0, 1.5]:
            for m in [a[0] + 12, a[1] + 12, a[2] + 12]:
                st.note("chor", chor(round(hz(m), 2), 0.22, "a", 0.04)[:N(0.6)] * huell(0.6, 0.01, 0.35), t, sl, 0.09 if sl == 0 else 0.065, 0.0, 0.004)
        for i in range(8):
            m = [a[2], a[0] + 12, a[2], a[1] + 12][i % 4] + 12
            st.note("hoch", streich(round(hz(m), 2), 0.11, 0.01, 3500, 0.08), t, i * 0.5, 0.075, 0.4, 0.003)
        st.note("tr2", trommel(72, 0.6, 1.0, 0.2), t, 2.75, 0.2, -0.35); st.note("tr2", trommel(72, 0.6, 1.0, 0.2), t, 3.5, 0.24, 0.35)
    mel = ("D4:1.5 D4:0.5 F4:1 A4:1 | G4:3 F4:1 | F4:1.5 D4:0.5 F4:1 Bb4:1 | G4:2 E4:2 | D4:1.5 D4:0.5 A4:1 D5:1 | C5:2 A4:2 | Bb4:2 F4:2 | E4:3 -:1 |")
    mel2 = ("A4:2 D5:2 | C5:3 A4:1 | G4:2 C5:2 | Bb4:4 | A4:2 F5:2 | D5:3 Bb4:1 | C#5:4 | E5:2 A4:2 |")
    st.melodie("horn", i_horn, mel, 0, 0.3, 0.15); st.melodie("horn", i_horn, mel2, 8, 0.3, 0.15)
    st.melodie("horn", i_horn, "Bb4:4 | D5:2 Bb4:2 | A4:4 | F4:2 D4:2 | F4:2 Bb4:2 | G4:2 C5:2 | D5:4 | -:4 |", 16, 0.3, 0.15)
    st.melodie("horn", i_horn, mel, 24, 0.3, 0.15)
    st.melodie("horn", i_horn, "D5:4 | E5:4 | C#5:4 | A4:2 C#5:2 |", 32, 0.3, 0.15)
    return {"basis": st.misch(["ost", "tr"], 1.3, 0.2, 5000), "voll": st.misch(["horn", "chor", "hoch", "tr2"], 1.8, 0.28, 5000)}

def rueck(x, an=1.4):
    """Rückwärts anschwellend und abrupt weg."""
    y = np.asarray(x)[::-1].copy(); return y * np.linspace(0, 1, len(y)) ** an

@stueck("J")
def _():
    # Lauf! Naturgewalt im Nacken: treibende Trommeln, hastige Streicher, Hörner steigen in Halbtönen
    st = Stueck(156, 4, 24)
    akk = "Cm Cm Ab Bb Cm Cm Fm G Cm Eb Ab G Dm Dm Bb A Dm F Bb A Gm Ab A G".split()
    for t, name in enumerate(akk):
        a = akkord(name); g = a[0] - 12 if a[0] - 12 >= 36 else a[0]
        for i in range(16): st.note("ost", streich(round(hz([g, g + 12, a[2], g + 12, a[1], g + 12, a[2], g + 12][i % 8]), 2), 0.08, 0.008, 2100, 0.06), t, i * 0.25, (0.24 if i % 4 == 0 else 0.13), -0.25, 0.003)
        for sl, v in [(0, 1), (0.75, .55), (1.5, .85), (2, .7), (2.75, .55), (3.25, .8)]: st.note("tr", trommel(52, 0.7, 0.8), t, sl, 0.44 * v)
        for i in range(8): st.note("tr", trommel(190, 0.09, 1.2, 0.5), t, i * 0.5 + 0.25, 0.05, 0.4, 0.003)
        if t % 4 == 3:
            for i in range(8): st.note("tr", trommel(120 - i * 7, 0.3, 0.7), t, 2 + i * 0.25, 0.14 + i * 0.03, -0.4 + i * 0.1)
        if t % 8 == 0: st.note("tr", metall(180, 3.0), t, 0, 0.10, 0.3)
        for m in [a[0] + 12, a[1] + 12, a[2] + 12]: st.note("chor", chor(round(hz(m), 2), 0.20, "a", 0.03)[:N(0.55)] * huell(0.55, 0.01, 0.3), t, 0, 0.09); st.note("chor", chor(round(hz(m), 2), 0.16, "a", 0.03)[:N(0.5)] * huell(0.5, 0.01, 0.3), t, 2.75, 0.06)
        for i in range(8): st.note("hoch", streich(round(hz([a[2] + 12, a[1] + 24, a[0] + 24, a[1] + 24][i % 4]), 2), 0.09, 0.008, 3800, 0.07), t, i * 0.5, 0.07, 0.45, 0.003)
    st.melodie("horn", i_horn, "G4:3 Ab4:1 | G4:4 | Eb4:2 Ab4:2 | Bb4:4 | C5:3 D5:1 | Eb5:4 | C5:2 Ab4:2 | B4:4 | C5:3 Eb5:1 | G4:4 | Ab4:2 C5:2 | B4:4 | A4:3 Bb4:1 | D5:4 | D5:2 Bb4:2 | C#5:4 | D5:3 E5:1 | F5:4 | D5:2 F5:2 | E5:4 | D5:4 | Eb5:4 | E5:4 | D5:2 B4:2 |", 0, 0.32, 0.15)
    return {"basis": st.misch(["ost", "tr"], 1.2, 0.18, 5200), "melodie": st.misch(["horn", "chor", "hoch"], 1.8, 0.28, 5200)}

@stueck("G")
def _():
    # Grusel: kaum Harmonie, reibende Halbtöne, ein Herzschlag, verstimmte Spieluhr, etwas atmet hinter der Wand
    st = Stueck(46, 4, 20)
    for t in range(0, 20, 2):
        g = [38, 38, 37, 38, 36, 38, 39, 38, 37, 38][t // 2]
        flaeche(st, "drone", [g, g + 6 if t % 4 else g + 7], t, 2, 0.17, hell=420, an=3.0, ab=3.0)
        flaeche(st, "reib", [g + 24, g + 25], t, 2, 0.030 + 0.012 * (t % 4 == 2), hell=1500, an=4.0, ab=2.5)
        flaeche(st, "chor", [g + 12, g + 13] if t % 6 == 4 else [g + 12], t, 2, 0.085, "chor", vokal="o", an=3.2)
    for t in range(20):
        if t % 5 != 4: st.note("puls", trommel(41, 1.4, 0.10), t, 0, 0.42); st.note("puls", trommel(39, 1.2, 0.08), t, 0.42, 0.26)
        if t % 4 == 3: st.note("puls", rueck(streich(round(hz(62 + t % 3), 2), 4.2, 0.4, 2600, 0.3)), t, 0.4, 0.055, 0.6 if t % 8 == 3 else -0.6)
        if t % 3 == 1: st.note("fern", metall(U(210, 330), 2.6), t, U(0, 3), 0.035, U(-0.9, 0.9))
        if t % 5 == 2: st.note("fern", blase(U(900, 1500), 0.05), t, U(0, 3), 0.10, U(-0.8, 0.8))
    for t, l in [(1, "D5 Eb5 A4"), (5, "F5 E5 Ab4"), (9, "D5 Eb5 Bb5 A5"), (14, "C#5 D5 Ab4"), (17, "D5 Eb5 A4")]:
        for i, n in enumerate(l.split()): st.note("uhr", spieluhr(round(hz(n) * U(0.985, 1.012), 2), 2.6, U(-0.02, 0.02)), t, i * 1.0 + (0.35 if i == 2 else 0), 0.20, U(-0.5, 0.5), 0.05)
    st.melodie("solo", i_cello, "-:4 | -:4 | D3:3 Eb3:1 | D3:4 | -:4 | -:4 | Ab2:4 | A2:3 -:1 | -:4 | F3:2 E3:2 | Eb3:4 | -:4 | -:4 | D3:4 | C#3:3 C3:1 | B2:4 | -:4 | -:4 | Eb3:4 | D3:4 |", 0, 0.34, 0.2, 1.05)
    for t in (3, 11, 16): st.note("solo", stachel(U(780, 1100), 3.0, 0.90, 1.2), t, 0.5, 0.045, U(-0.7, 0.7))
    return {"basis": st.misch(["drone", "reib", "chor", "puls", "fern"], 5.0, 0.5, 2600), "melodie": st.misch(["uhr", "solo"], 5.0, 0.55, 3600)}

@stueck("V")
def _():
    # Gruft und Verlies: tiefer Männerchor, Glocke, schleifende Streicher
    st = Stueck(54, 3, 28)
    akk = "Dm Dm Eb Dm Gm Dm Bb A Dm Dm Eb Dm Bb Gm A A Dm Eb Dm Dm Gm Eb Bb A Dm Eb A Dm".split()
    for t, name in enumerate(akk):
        a = akkord(name); g = a[0] - 12 if a[0] - 12 >= 36 else a[0]
        flaeche(st, "maenner", [g, g + 7, a[1]], t, 1, 0.115, "chor", vokal="o" if t % 4 else "u", an=1.1)
        if t % 2 == 0: flaeche(st, "tief", [g - 12 if g >= 40 else g, g], t, 2, 0.12, hell=520, an=1.6, ab=1.4)
        if t % 4 == 0: st.note("glocke", glocke(hz("D3"), 7.0), t, 0, 0.20, -0.3); st.note("tr", trommel(40, 1.8, 0.2), t, 0, 0.42)
        if t % 4 == 2: st.note("tr", trommel(44, 1.3, 0.15), t, 0, 0.22); st.note("tr", metall(260, 2.0), t, 1.4, 0.03, 0.7)
    for t in range(1, 28, 3): st.note("schleif", streich(round(hz([69, 70, 68, 69, 74, 70, 68, 69, 67][t // 3]) , 2), 4.6, 2.2, 2300, 1.8), t, 0, 0.048, 0.7 if t % 2 else -0.7)
    st.melodie("solo", i_cello, "D4:3 | F4:2 E4:1 | Eb4:3 | D4:3 | Bb3:2 A3:1 | F3:3 | D3:2 F3:1 | E3:3 |", 8, 0.30, 0.15, 1.05)
    st.melodie("solo", i_cello, "G3:3 | Bb3:2 G3:1 | F3:3 | E3:3 | D3:3 | Eb3:2 G3:1 | C#3:3 | D3:3 |", 20, 0.32, -0.1, 1.05)
    for t, n in [(4, "D5"), (12, "Bb4"), (16, "D5"), (17, "Eb5"), (24, "A4")]: st.note("solo", spieluhr(round(hz(n), 2), 2.8, 0.012), t, 0.5, 0.17, 0.4)
    return {"basis": st.misch(["maenner", "tief", "glocke", "tr", "schleif"], 4.6, 0.5, 3000), "melodie": st.misch(["solo"], 4.4, 0.5, 3800)}

@stueck("R")
def _():
    # Blumengrotte: Harfe in Wellen, warme Flächen, Celesta wie Tropfen, eine Flöte mit viel Raum
    st = Stueck(58, 4, 24)
    akk = "Dmaj7 A Bm7 Gmaj7 D A Gmaj7 A Bm7 Em7 A D Gmaj7 D Em7 A Dmaj7 Bm7 Gmaj7 A Em7 Gmaj7 D D".split()
    for t, name in enumerate(akk):
        a = akkord(name); f = [a[0], a[2], a[0] + 12, a[1] + 12, a[2] + 12, a[0] + 24, a[2] + 12, a[1] + 12]
        for i, m in enumerate(f): st.note("harfe", i_harfe(hz(m), 1), t, i * 0.5 + 0.02 * i, 0.26 if i % 4 == 0 else 0.17, -0.5 + i * 0.14, 0.015)
        flaeche(st, "warm", [a[0], a[2], a[1] + 12], t, 1, 0.085, hell=1200, an=1.4, ab=1.2); flaeche(st, "chor", [a[0] + 12, a[2] + 12], t, 1, 0.055, "chor", vokal="u", an=1.6)
        st.note("tief", zupf(round(hz(a[0] - 12), 2), 3.4, 700, 3.4, 0.3), t, 0, 0.42)
        if t % 2: st.note("tropf", i_celesta(hz([a[2], a[0], a[1]][t % 3] + 36), 1), t, U(0.5, 3.4), 0.085, U(-0.8, 0.8), 0.05)
    st.melodie("floete", i_floete, "-:4 | -:4 | F#5:3 E5:1 | D5:4 | -:2 A4:2 | C#5:2 E5:2 | F#5:3 G5:1 | E5:4 | D5:2 F#5:2 | G5:3 F#5:1 | E5:2 C#5:2 | D5:4 | B4:2 D5:2 | F#5:3 A5:1 | G5:2 E5:2 | E5:4 | -:4 | D5:2 F#5:2 | B5:3 A5:1 | A5:4 | G5:2 E5:2 | D5:2 B4:2 | D5:4 | -:4 |", 0, 0.27, 0.2, 1.02)
    st.melodie("cel", i_celesta, "-:4 | A5:2 E5:2 | -:4 | B5:1 A5:1 F#5:2 | -:4 | -:4 | -:4 | C#6:2 A5:2 | -:4 | -:4 | -:4 | A5:1 F#5:1 D6:2 | -:4 | -:4 | -:4 | C#6:4 | F#6:2 D6:2 | -:4 | -:4 | E6:2 C#6:2 | -:4 | B5:2 F#5:2 | A5:4 | -:4 |", 0, 0.15, -0.4)
    return {"basis": st.misch(["harfe", "warm", "chor", "tief", "tropf"], 3.8, 0.46), "melodie": st.misch(["floete", "cel"], 4.0, 0.5)}

@stueck("L")
def _():
    # Hauptthema: Ladebild und Titel. Ruhige Laute, dann Streicher und Horn
    st = Stueck(76, 3, 32)
    akk = "Dm Bb F C Dm Gm A A Dm Bb F C Gm Bb A Dm Bb F Gm Dm Bb F C C Dm Bb F C Gm A Dm Dm".split()
    for t, name in enumerate(akk):
        a = akkord(name)
        for i, m in enumerate([a[0], a[2], a[0] + 12, a[1] + 12, a[0] + 12, a[2]]): st.note("laute", zupf(round(hz(m), 2), 2.4, 2500, 2.4), t, i * 0.5, 0.36 if i == 0 else 0.23, -0.3)
        st.note("bass", zupf(round(hz(a[0] - 12), 2), 2.6, 800, 2.6, 0.3), t, 0, 0.5)
        flaeche(st, "streich", [a[0], a[2], a[1] + 12], t, 1, 0.06 if t < 8 else 0.10, hell=1700, an=0.7)
        if t >= 16: st.note("tr", trommel(52, 1.2, 0.4), t, 0, 0.26); st.note("tr", trommel(70, 0.7, 0.4), t, 2, 0.12, 0.2)
        if t >= 16: flaeche(st, "chor", [a[0] + 12, a[1] + 12], t, 1, 0.075, "chor", vokal="a", an=0.8)
    T = "D5:2 E5:1 | F5:2 D5:1 | C5:2 A4:1 | G4:3 | A4:2 D5:1 | Bb4:1 A4:1 G4:1 | A4:3 | C#5:3 | D5:2 E5:1 | F5:2 G5:1 | A5:2 F5:1 | G5:3 | Bb5:1 A5:1 G5:1 | F5:2 D5:1 | E5:2 C#5:1 | D5:3 |"
    st.melodie("floete", i_floete, T, 0, 0.27, 0.25); st.melodie("horn", i_horn, "F4:2 Bb4:1 | A4:3 | G4:2 Bb4:1 | A4:3 | D5:2 Bb4:1 | C5:2 A4:1 | G4:3 | E4:3 | D5:2 F4:1 | F4:3 | A4:2 C5:1 | G4:3 | Bb4:2 G4:1 | A4:3 | D4:3 | D4:3 |", 16, 0.28, -0.15)
    st.melodie("floete", i_floete, "D5:2 E5:1 | F5:2 G5:1 | A5:2 F5:1 | G5:3 | Bb5:1 A5:1 G5:1 | E5:2 C#5:1 | D5:3 | -:3 |", 24, 0.27, 0.25)
    return {"basis": st.misch(["laute", "bass", "streich", "tr", "chor"], 2.6, 0.36), "melodie": st.misch(["floete", "horn"], 3.0, 0.42)}

@stueck("I")
def _():
    # Vorspann: erst fast nichts, dann Nacht, Bruch, Aufbruch. 26 Takte zu 4 Schlägen, 66 bpm = 94 s
    st = Stueck(66, 4, 26)
    akk = "Dm Dm Bb Gm Dm Dm Bb A Dm Eb Dm A Eb Dm Bb A Gm Dm Bb F Gm Bb C C Dm Dm".split()
    for t, name in enumerate(akk):
        a = akkord(name); g = a[0] - 12 if a[0] - 12 >= 36 else a[0]; stark = 0.6 if t < 8 else 0.9 if t < 16 else 1.15
        flaeche(st, "tief", [g, g + 7], t, 1, 0.12 * stark, hell=700, an=1.2); flaeche(st, "chor", [a[0] + 12, a[1] + 12] if t >= 16 else [a[0], a[2]], t, 1, 0.09 * stark, "chor", vokal="u" if t < 8 else "o" if t < 16 else "a", an=1.1)
        if 8 <= t < 16: st.note("tr", trommel(46, 1.6, 0.4), t, 0, 0.40); st.note("tr", trommel(46, 1.2, 0.3), t, 2.5, 0.22)
        if t >= 16:
            for i, m in enumerate([a[0], a[2], a[0] + 12, a[1] + 12, a[2] + 12, a[1] + 12, a[0] + 12, a[2]]): st.note("laute", i_harfe(hz(m), 1), t, i * 0.5, 0.22 if i % 4 else 0.32, -0.3 + i * 0.08)
            st.note("tr", trommel(55, 1.2, 0.6), t, 0, 0.32); st.note("tr", trommel(74, 0.7, 0.6), t, 2, 0.18, 0.2)
    st.note("tr", donner_nah(5.0, 1), 12, 0, 0.34)
    st.melodie("uhr", i_spieluhr, "-:4 | D5:1 A5:1 F5:2 | -:4 | Bb5:1 A5:1 G5:2 | -:4 | D5:1 A5:1 F5:2 | -:4 | C#5:4 |", 0, 0.24, 0.3)
    st.melodie("solo", i_cello, "D3:4 | Bb3:3 A3:1 | A3:4 | E3:4 | G3:3 Bb3:1 | F3:4 | D3:4 | C#3:4 |", 8, 0.34, -0.1, 1.05)
    st.melodie("horn", i_horn, "Bb4:3 A4:1 | F4:2 A4:2 | D5:3 C5:1 | A4:4 | Bb4:2 D5:2 | F5:3 D5:1 | E5:4 | G5:2 E5:2 | D5:4 | -:4 |", 16, 0.32, 0.1)
    return {"basis": st.misch(["tief", "chor", "tr", "laute"], 3.6, 0.42), "melodie": st.misch(["uhr", "solo", "horn"], 3.6, 0.46)}

# ───────────────────────── Ausgabe ─────────────────────────
def schreibe(name, x, q):
    pfad = os.path.join(ZIEL, name + ".ogg")
    k = 1 if x.ndim == 1 else 2
    roh = np.asarray(x if k == 1 else x.T, dtype="<f4").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(k), "-i", "pipe:0",
                    "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", pfad],
                   input=roh, check=True)

def begrenze(x, knie=0.7, decke=0.85):
    """Weicher Begrenzer ohne Gedächtnis (ringfest)."""
    a = np.abs(x); u = a > knie
    y = x.copy(); y[u] = np.sign(x[u]) * (knie + (decke - knie) * np.tanh((a[u] - knie) / (decke - knie)))
    return y

def saat(name):
    global R
    R = np.random.default_rng(zlib.crc32(name.encode()))

def mach_einzel(name):
    fn, spitze = E[name]; saat(name)
    x = hp(fn(), 22)
    laut = np.nonzero(np.abs(x) > np.abs(x).max() * 0.0012)[0]
    x = x[:min(len(x), laut[-1] + N(0.02))]
    a, b = N(0.0015), min(len(x) // 4, N(0.025))
    x[:a] *= np.linspace(0, 1, a); x[-b:] *= np.linspace(1, 0, b)
    schreibe(name, x / np.abs(x).max() * spitze, 3)

def mach_schleife(name):
    fn, rms = S[name]; saat(name)
    x = rf(fn(), 25, 13000, 2)
    x *= 10 ** (rms / 20) / np.sqrt(np.mean(x ** 2))
    schreibe(name, begrenze(x, 0.55, 0.85), 2)

def mach_musik(name):
    saat("m_" + name)
    d = M[name]()
    k = list(d)
    summe = d[k[0]] + d[k[1]]
    # gemeinsamer Faktor: Verhältnis der Schichten bleibt, die Summe übersteuert nicht
    ziel = {"kampf": -16.0, "J": -16.5, "D": -20.0, "K": -20.0, "G": -19.5, "V": -19.5, "R": -20.5, "S": -17.5}.get(name, -19.0)
    g = 10 ** (ziel / 20) / np.sqrt(np.mean(summe ** 2))
    g = min(g, 1.25 / np.abs(summe).max())
    for s in k:
        schreibe(f"m_{name}_{s}", begrenze(d[s] * g, 0.45, 0.6), 2.5)

def alle_namen():
    return list(E) + list(S) + ["m_" + n for n in M]

if __name__ == "__main__":
    os.makedirs(ZIEL, exist_ok=True)
    namen = sys.argv[1:] or alle_namen()
    for n in namen:
        if n in E: mach_einzel(n)
        elif n in S: mach_schleife(n)
        elif n.startswith("m_") and n[2:] in M: mach_musik(n[2:])
        else: print("unbekannt:", n); continue
        print(n, flush=True)
