# Comic-Stil: große Köpfe, Hände und Füße, kurze Beine, glatte Flächen, kräftige Farben, gemalte Gesichter.
import colorsys, math
import numpy as np
# Kennzahl der Oberfläche (rm[2] = Kennzahl / 4), das Muster dazu malt js/models.js
SKIN, METAL, CLOTH, LEATHER, WOOD, HAIR, STONE, BONE, BARK = [k / 4 for k in range(9)]
def vivid(C, sat=1.32, lift=0.88):
    """kräftigere, hellere Farben; C: (..., 3) 0–255"""
    C = np.clip(np.asarray(C, float), 0, 255); m = C.max(-1, keepdims=True); v = 255 * (m / 255) ** lift; C = C * v / np.maximum(m, 1e-6); m = C.max(-1, keepdims=True); g = (m - C.min(-1, keepdims=True)) / np.maximum(m, 1); k = 1 + (sat - 1) * (1 - g) * np.minimum(1, g * 6); return np.clip(m - (m - C) * k, 0, 255)
def paint(ch):
    for c in ch:
        q = (c['rm'][..., 3:4] > 0) | (c['tm'][..., None] > 0.5); c['C'] = np.where(q, c['C'], vivid(c['C'])); t = c['tm'] > 0.5
        if t.any(): l = c['C'][t].max(-1, keepdims=True); c['C'][t] = np.clip(150 + (l - 150) * 0.9, 60, 235)
    return ch
def grow(ch, bone, pivot, k):
    """Teile eines Knochens um sein Gelenk vergrößern"""
    p = np.array(pivot, float)
    for c in ch: w = c['W'][:, bone].sum(1)[:, None]; c['P'] = c['P'] + w * (c['P'] - p) * (np.array(k) - 1)
    return ch
def warp(m, BONES, PAR, head=1.75, leg=0.66, thick=1.28, arm=0.92, hand=1.5, foot=1.38, torso=(1.16, 0.88, 1.2), weapon=1.22, neck=0.03):
    """verformt Körper samt Kleidung auf Comic-Proportionen; Gelenke wandern mit"""
    b = m.b; H = b.H; n = len(BONES); S = np.tile(np.eye(3), (n, 1, 1)); T = np.diag(torso)
    nx = {'upperarm': 'lowerarm', 'lowerarm': 'hand'}
    for i, k in enumerate(BONES):
        r = k.split('.')
        if i < 3: S[i] = T
        elif k == 'head': S[i] = np.eye(3) * head
        elif r[0] in nx: d = H[f'{nx[r[0]]}.{r[1]}'] - H[k]; d /= np.linalg.norm(d); D = np.outer(d, d); S[i] = D * arm + (np.eye(3) - D) * thick
        elif r[0] == 'hand': S[i] *= hand
        elif r[0] in ('upperleg', 'lowerleg'): S[i] = np.diag([thick, leg, thick])
        elif r[0] == 'foot': S[i] *= foot
        elif r[0] == 'slot': S[i] *= weapon
    G = {'hips': H['hips'].copy()}
    for i, k in enumerate(BONES[:16]):
        if i: p = PAR[i]; q = BONES[p]; G[k] = G[q] + S[p] @ (H[k] - H[q])
    G['head'] = G['head'] - [0, neck, 0]; hy, gy = H['hips'][1], G['hips'][1]
    def bend(P): Q = P * [torso[0], 1, torso[2]]; y = P[:, 1]; Q[:, 1] = np.where(y > hy, gy + (y - hy) * torso[1], gy + (y - hy) * leg); return Q
    def go(P, W, N=None, L=None):
        W = W / (W.sum(1, keepdims=True) + 1e-9); O = np.zeros_like(P); SI = np.linalg.inv(S).transpose(0, 2, 1); M = np.einsum('vb,bij->vij', W, SI)
        for i, k in enumerate(BONES):
            w = W[:, i:i + 1]
            if not w.any(): continue
            O += w * (P @ S[i].T if i in (16, 17) else bend(P) if i > 17 else G[k] + (P - H[k]) @ S[i].T)
        if N is None: return O
        N = np.einsum('tkij,tkj->tki', M[L], N); return O, N / (np.linalg.norm(N, axis=2, keepdims=True) + 1e-9)
    for c in m.out: c['P'], c['N'] = go(c['P'], c['W'], c['N'], c['L'])
    g = {x: G['hand.' + x] + (b.grip[x] - H['hand.' + x]) * hand for x in 'lr'}; b.P = go(b.P, b.W); y0 = min(c['P'][c['W'][:, 16:18].sum(1) < 0.5][:, 1].min() if (c['W'][:, 16:18].sum(1) < 0.5).any() else 9 for c in m.out)
    b.P[:, 1] -= y0; b.H = {k: v - [0, y0, 0] for k, v in G.items()}; b.grip = {k: v - [0, y0, 0] for k, v in g.items()}
    for c in m.out: w = c['W'][:, 16:18].sum(1) < 0.5; c['P'][w, 1] -= y0
    if hasattr(m, 'cy'): a = bend(np.array([[0, m.cy[0], m.cy[2]], [0, m.cy[1], m.cy[2]]])); m.cy = (a[0, 1] - y0, a[1, 1] - y0, a[0, 2])
    m.tall = b.P[:13380, 1].max(); return m
