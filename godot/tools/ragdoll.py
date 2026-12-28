"""Rechnet Stürze mit einer Physik-Engine (MuJoCo, nur auf dem Bau-Rechner: pip install mujoco) aus und
hängt sie als gewöhnliche Aufnahmen an ein glTF. Aufruf: ragdoll.py <gltf> <mensch|alt|tier|doppelt> [clip ...]
"tier" rechnet nichts Neues, sondern setzt vorhandene Todesaufnahmen sauber auf den Boden und bindet lose Pferdehaare fest.
Nach build_assets.py (menschen) bzw. alt_import.py laufen lassen; vorhandene Clips gleichen Namens werden ersetzt."""
import sys, json, os, zlib, numpy as np
try: import mujoco
except ImportError: mujoco = None  # nur für neue Stürze nötig, nicht für "tiere"
from scipy.spatial.transform import Rotation as R
CT = {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}; NC = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)
RIG = {
    'mensch': dict(pelvis='hip', spine='spine1', chest='chest', head='neck', armL='arm_L', foreL='forearm_L', handL='hand_L', armR='arm_R', foreR='forearm_R', handR='hand_R', thighL='thigh_L', shinL='leg_L', footL='foot_L', thighR='thigh_R', shinR='leg_R', footR='foot_R'),
    'alt': dict(pelvis='b0', spine='b1', chest='b2', head='b4', armL='b5', foreL='b6', handL='b7', armR='b8', foreR='b9', handR='b10', thighL='b11', shinL='b12', footL='b13', thighR='b14', shinR='b15', footR='b16')}
ELTER = dict(spine='pelvis', chest='spine', head='chest', armL='chest', foreL='armL', handL='foreL', armR='chest', foreR='armR', handR='foreR', thighL='pelvis', shinL='thighL', footL='shinL', thighR='pelvis', shinR='thighR', footR='shinR')
MASSE = dict(pelvis=11, spine=9, chest=18, head=5, armL=2.2, foreL=1.4, handL=.5, armR=2.2, foreR=1.4, handR=.5, thighL=8, shinL=3.8, footL=1, thighR=8, shinR=3.8, footR=1)

class Datei:
    def __init__(s, p):
        s.p = p; s.j = json.load(open(p)); s.b = bytearray(open(p[:-5] + '.bin', 'rb').read()); s.N = s.j['nodes']; s.par = {c: i for i, n in enumerate(s.N) for c in n.get('children', [])}; s.id = {n['name']: i for i, n in enumerate(s.N)}
        s.ord = []; st = [0]
        while st: i = st.pop(); s.ord.append(i); st += s.N[i].get('children', [])
    def acc(s, i):
        a = s.j['accessors'][i]; v = s.j['bufferViews'][a['bufferView']]; return np.frombuffer(bytes(s.b[v['byteOffset']:v['byteOffset'] + v['byteLength']]), CT[a['componentType']]).reshape(a['count'], -1)
    def neu(s, a, typ, mm=False):
        a = np.ascontiguousarray(a, 'f4')
        while len(s.b) % 4: s.b.append(0)
        s.j['bufferViews'].append(dict(buffer=0, byteOffset=len(s.b), byteLength=a.nbytes)); s.b += a.tobytes(); d = dict(bufferView=len(s.j['bufferViews']) - 1, componentType=5126, count=len(a), type=typ)
        if mm: d.update(min=[float(a.min())], max=[float(a.max())])
        s.j['accessors'].append(d); return len(s.j['accessors']) - 1
    def pose(s, clip, t):
        """lokale (Verschiebung, Drehung) aller Knoten zur Zeit t"""
        L = {i: (np.array(n.get('translation', [0, 0, 0]), float), np.array(n.get('rotation', [0, 0, 0, 1]), float)) for i, n in enumerate(s.N)}
        an = next(a for a in s.j['animations'] if a['name'] == clip)
        for c in an['channels']:
            q = an['samplers'][c['sampler']]; ti = s.acc(q['input']).ravel(); v = s.acc(q['output']); k = c['target']['node']; f = np.interp(t, ti, np.arange(len(ti))); a = int(f); b = min(a + 1, len(ti) - 1); f -= a
            if c['target']['path'] == 'translation': L[k] = (v[a] * (1 - f) + v[b] * f, L[k][1])
            elif c['target']['path'] == 'rotation': w = v[b] * (1 if v[a] @ v[b] >= 0 else -1); w = v[a] * (1 - f) + w * f; L[k] = (L[k][0], w / np.linalg.norm(w))
        return L
    def welt(s, L):
        W = {}
        for i in s.ord:
            t, q = L[i]; Q = R.from_quat(q)
            if i in s.par: P, O = W[s.par[i]]; W[i] = (P + O.apply(t), O * Q)
            else: W[i] = (np.array(t), Q)
        return W
    def raus(s, namen): s.j['animations'] = [a for a in s.j['animations'] if a['name'] not in namen]
    def sichern(s):
        # verwaiste Zugriffe entfernen, damit wiederholte Läufe die Datei nicht aufblähen
        j = s.j; use = set(); ref = []
        for m in j.get('meshes', []):
            for p in m['primitives']: ref += [(p['attributes'], k) for k in p['attributes']] + ([(p, 'indices')] if 'indices' in p else []) + [(t, k) for t in p.get('targets', []) for k in t]
        ref += [(k, 'inverseBindMatrices') for k in j.get('skins', [])] + [(q, k) for a in j['animations'] for q in a['samplers'] for k in ('input', 'output')]
        ids = sorted({o[k] for o, k in ref}); nb = bytearray(); na = []; nv = []; mp = {}
        for i in ids:
            a = dict(j['accessors'][i]); v = dict(j['bufferViews'][a['bufferView']])
            while len(nb) % 4: nb.append(0)
            d = s.b[v['byteOffset']:v['byteOffset'] + v['byteLength']]; v['byteOffset'] = len(nb); nb += d; a['bufferView'] = len(nv); nv.append(v); mp[i] = len(na); na.append(a)
        for o, k in ref: o[k] = mp[o[k]]
        j['accessors'] = na; j['bufferViews'] = nv; j['buffers'] = [dict(uri=os.path.basename(s.p)[:-5] + '.bin', byteLength=len(nb))]; j['asset'].setdefault('extras', {})['summe'] = zlib.crc32(nb)  # sonst bemerkt Godot reine .bin-Änderungen nicht
        open(s.p[:-5] + '.bin', 'wb').write(nb); json.dump(j, open(s.p, 'w'))

def sturz(D, rig, start, st0, stoss, dauer=2.6, spann=.35, knick=0., drall=(0, 0, 0), arme=0., hoch=0., wo='chest', saat=0, fps=24, vor=0., v0=(0, 0, 0), schlaff=.03, nick=0., kipp=0.):
    """start: (Clip, Zeit) der Ausgangshaltung; stoss: Geschwindigkeit (m/s), die der Treffer mitgibt"""
    rg = np.random.default_rng(saat); L0 = D.pose(start, st0); W0 = D.welt(L0); K = {k: D.id[n] for k, n in RIG[rig].items()}; P = {k: W0[i][0] for k, i in K.items()}; Bk = W0[K['pelvis']][1]
    # Körperachsen der Ausgangshaltung: Blick aus Hüftlinie
    lr = P['thighL'] - P['thighR']; lr[1] = 0; X = lr / np.linalg.norm(lr); Y = np.array([0, 1., 0]); Z = np.cross(X, Y)
    e = {k: 'foot' in k and P[k] + np.array([0, -.02, 0]) + Z * .14 or None for k in ()}
    end = dict(pelvis=P['spine'], spine=P['chest'], chest=(P['armL'] + P['armR']) / 2, head=P['head'] + (P['head'] - P['chest']) / np.linalg.norm(P['head'] - P['chest']) * .22 + Z * .03, armL=P['foreL'], armR=P['foreR'], foreL=P['handL'], foreR=P['handR'], thighL=P['shinL'], thighR=P['shinR'], shinL=P['footL'], shinR=P['footR'])
    for s in 'LR': d = P['hand' + s] - P['fore' + s]; end['hand' + s] = P['hand' + s] + d / np.linalg.norm(d) * .13; end['foot' + s] = P['foot' + s] + Z * .17
    v3 = lambda v: ' '.join('%.5f' % q for q in v)
    def gel(n, ax, lo, hi, kf, da): return f'<joint name="{n}" type="hinge" axis="{v3(ax)}" range="{lo:.1f} {hi:.1f}" stiffness="{kf}" damping="{da}" armature="0.01" limited="true"/>'
    def gelenke(k):
        o = ''; s = k[-1]; sg = 1 if s == 'L' else -1
        if k[:4] in ('thig', 'armL', 'armR'):
            d = end[k] - P[k]; d /= np.linalg.norm(d); fl = np.degrees(np.arctan2(d @ Z, -(d @ Y))); ab = np.degrees(np.arcsin(np.clip(d @ X * sg, -1, 1)))
            if k[:4] == 'thig': a, b, c = (-28, 115), (-22, 48), 32; kf, da = 12, 5
            else: a, b, c = (-55, 165), (-35, 95), 60; kf, da = 4, 1.6
            # Beugen nach vorn = negative Drehung um X; Abspreizen = Drehung um Z
            o += gel(k + '_f', -X, a[0] - fl, a[1] - fl, kf, da) + gel(k + '_a', Z * sg, b[0] - ab, b[1] - ab, kf, da) + gel(k + '_t', d, -c, c, kf * .6, da * .6)
        elif k[:4] in ('shin', 'fore'):
            p = ELTER[k]; u = P[k] - P[p]; w = end[k] - P[k]; u /= np.linalg.norm(u); w /= np.linalg.norm(w); th = np.degrees(np.arccos(np.clip(u @ w, -1, 1))); n = np.cross(u, w); knie = k[:4] == 'shin'; ref = X if knie else -X
            if np.linalg.norm(n) < .12: n = ref
            n = n / np.linalg.norm(n)
            if n @ ref < 0 and knie: n = ref
            o += gel(k + '_f', n, 2 - th, (140 if knie else 145) - th, 8 if knie else 2, 3.5 if knie else 1)
        elif k[:4] == 'hand': o += gel(k + '_f', X, -45, 45, 2, .4) + gel(k + '_a', Z, -20, 20, 2, .4)
        elif k[:4] == 'foot': o += gel(k + '_f', X, -28, 40, 4, 1) + gel(k + '_a', Z, -15, 15, 4, 1)
        elif k == 'head': o += gel(k + '_f', X, -42, 48, 5, 1.6) + gel(k + '_a', Z, -32, 32, 5, 1.6) + gel(k + '_t', Y, -55, 55, 4, 1.4)
        else: o += gel(k + '_f', X, -16, 34, 45, 9) + gel(k + '_a', Z, -18, 18, 45, 9) + gel(k + '_t', Y, -20, 20, 40, 8)
        return o
    rad = dict(thigh=.078, shin=.052, arm=.045, fore=.038, hand=.03, foot=.035)
    def geo(k):
        m = MASSE[k]; f = f'mass="{m}" friction="{.95 if k[:4] not in ("hand", "foot") else .8} .03 .01" condim="4"'; o = P[k]
        if k == 'pelvis': return f'<geom type="capsule" fromto="{v3(X * -.07 - Y * .0)} {v3(X * .07)}" size=".105" {f}/>'
        if k == 'spine': return f'<geom type="capsule" fromto="{v3(X * -.05 + Y * .05)} {v3(X * .05 + Y * .05)}" size=".105" {f}/>'
        if k == 'chest': return f'<geom type="capsule" fromto="{v3(X * -.075 + Y * .13)} {v3(X * .075 + Y * .13)}" size=".118" {f}/><geom type="capsule" fromto="{v3(X * -.12 + Y * .22 - Z * .02)} {v3(X * .12 + Y * .22 - Z * .02)}" size=".07" mass="1"/>'
        if k == 'handL' and rig == 'alt':
            H = W0[K[k]][1]; r = rad['hand']; d = end[k] - o; return f'<geom type="capsule" fromto="{v3(d * 0)} {v3(d * .8)}" size="{r}" {f}/><geom type="capsule" fromto="{v3(H.apply([0, -.07, .1]))} {v3(H.apply([0, -.02, 1.05]))}" size=".02" mass=".5" friction=".5 .01 .01"/>'
        if k == 'head': d = end[k] - o; return f'<geom type="sphere" pos="{v3(d * .62)}" size=".105" {f}/>'
        r = rad[k[:-1]]; d = end[k] - o
        if k[:4] == 'foot': return f'<geom type="capsule" fromto="{v3(Z * -.03 - Y * .015)} {v3(d - Y * .025)}" size="{r}" {f}/>'
        l = np.linalg.norm(d); a, b = d * (.12 if k[:3] in ('arm', 'thi') else 0), d * (1 - .3 * r / l); return f'<geom type="capsule" fromto="{v3(a)} {v3(b)}" size="{r}" {f}/>'
    def koerper(k):
        p = ELTER.get(k); q = P[k] - (P[p] if p else 0); return f'<body name="{k}" pos="{v3(q)}">' + ('<freejoint/>' if not p else gelenke(k)) + geo(k) + ''.join(koerper(c) for c in ELTER if ELTER[c] == k) + '</body>'
    aus = ''.join(f'<exclude body1="{a}" body2="{b}"/>' for a, b in [('pelvis', 'chest'), ('spine', 'head'), ('spine', 'thighL'), ('spine', 'thighR'), ('spine', 'armL'), ('spine', 'armR'), ('thighL', 'thighR'), ('thighL', 'footL'), ('thighR', 'footR'), ('armL', 'handL'), ('armR', 'handR'), ('head', 'armL'), ('head', 'armR')])
    x = f'<mujoco><option gravity="0 -9.81 0" timestep="0.002" integrator="implicitfast" iterations="60"/><default><geom solref="0.012 1.1"/></default><worldbody><geom name="boden" type="plane" size="30 30 1" zaxis="0 1 0" friction=".95 .03 .01" condim="4"/>{koerper("pelvis")}</worldbody><contact>{aus}</contact></mujoco>'
    m = mujoco.MjModel.from_xml_string(x); d = mujoco.MjData(m); mujoco.mj_forward(m, d)
    # nicht im Boden anfangen
    tief = min(m.geom_size[g][0] * -1 + min(d.geom_xpos[g][1] - abs(d.geom_xmat[g].reshape(3, 3)[1, 2]) * m.geom_size[g][1] if m.geom_type[g] == 3 else 9, d.geom_xpos[g][1]) for g in range(1, m.ngeom)); d.qpos[1] -= min(0, tief) - 0.0
    v = np.array([stoss[0], hoch, stoss[2]], float)  # Richtung aus Sicht der Figur (x links, z Blick)
    mujoco.mj_forward(m, d); bi = {k: m.body(k).id for k in MASSE}; d.qvel[:3] = v0
    kn = [m.joint(f'shin{s}_f') for s in 'LR']; ks = m.jnt_stiffness.copy(); n = int(dauer / m.opt.timestep); jede = int(round(1 / fps / m.opt.timestep)); F = []; zu = {k: rg.normal(0, 1) for k in ('a', 'b', 'c', 'd')}
    dm = m.dof_damping.copy(); bod = {bi[k] for k in ('pelvis', 'spine', 'chest', 'head')}
    for i in range(n + 1):
        t = i * m.opt.timestep
        if i % jede == 0: F.append((d.qpos[:3].copy(), {k: d.xquat[bi[k]].copy() for k in MASSE}))
        sp = max(schlaff, 1 - t / spann) if spann > 0 else schlaff
        weich = max(0, 1 - max(0, t - .5) / .5); m.jnt_stiffness[:] = ks * (.15 * weich + 6 * sp * max(weich, .0)); m.dof_damping[:] = dm * (1 + 1.5 * sp)
        if t > dauer - .7: m.dof_damping[:] = dm * (1 + 12 * (t - dauer + .7) / .7); m.jnt_stiffness[:] = 0
        for s, q in zip('LR', kn): m.qpos_spring[q.qposadr] = np.radians(knick * (1 if s == 'L' else .8)) * min(1, t / .25)
        if arme:
            for s in 'LR': m.qpos_spring[m.joint(f'arm{s}_f').qposadr] = np.radians(arme)
        d.xfrc_applied[:] = 0
        T = .09
        if t < T:
            # Stoß über 0,09 s; Schwerpunkt bei der getroffenen Stelle, Rest über den ganzen Leib
            for k in MASSE: d.xfrc_applied[bi[k], :3] = MASSE[k] * v / T * (.55 if k != wo else 1)
            g = sum(MASSE.values()) * .45 - MASSE[wo] * .45; d.xfrc_applied[bi[wo], :3] += (g * v / T) * .8
            if hoch: d.xfrc_applied[bi['pelvis'], 1] += sum(MASSE.values()) * .1 * hoch / T
            d.xfrc_applied[bi['chest'], 3:] = np.array(drall, float) / T
        if nick and t < .5: d.xfrc_applied[bi['chest'], 3:] += X * nick
        if kipp and .45 < t < 1.1: d.xfrc_applied[bi['chest'], :3] += np.array([kipp, 0, 0])
        mujoco.mj_step(m, d)
    q0 = P['pelvis']; lies = lambda q: R.from_quat([q[1], q[2], q[3], q[0]])
    # Weltdrehung der Kernknochen -> lokale Haltung aller Knoten
    inv = {i: k for k, i in K.items()}; aus = []
    for p, Q in F:
        W = {}; L = {}
        for i in D.ord:
            t0, r0 = L0[i]
            if i in inv:
                O = lies(Q[inv[i]]) * W0[i][1]; pp, po = W[D.par[i]] if i in D.par else (np.zeros(3), R.identity())
                pos = p if inv[i] == 'pelvis' else pp + po.apply(t0); L[i] = (po.inv().apply(pos - pp), (po.inv() * O).as_quat()); W[i] = (pos, O)
            else:
                pp, po = W[D.par[i]] if i in D.par else (np.zeros(3), R.identity()); L[i] = (np.array(t0), np.array(r0)); W[i] = (pp + po.apply(t0), po * R.from_quat(r0))
        aus.append((L, W))
    kopf = np.array([a[1][K['head']][0] for a in aus]); bw = [np.linalg.norm(np.array([aus[f][1][i][0] - aus[f - 1][1][i][0] for i in K.values()]), axis=1).max() * fps for f in range(1, len(aus))]
    return aus, dict(kopf_y=round(float(kopf[-1][1]), 2), becken_y=round(float(F[-1][0][1]), 2), weg=(F[-1][0] - q0).round(2).tolist(), ruhe=round(next((f / fps for f in range(len(bw) - 1, 0, -1) if bw[f] > .15), 0), 2), maxy=round(float(max(f[0][1] for f in F)), 2))

def anhaengen(D, name, folge, fps, vorspann=()):
    """folge: Liste lokaler Haltungen; schreibt Spuren für alle Knoten, die sich von der Ruhelage unterscheiden"""
    ps = list(vorspann) + [f[0] for f in folge]; D.raus([name]); an = dict(name=name, channels=[], samplers=[]); ti = D.neu(np.arange(len(ps)) / fps, 'SCALAR', True); nul = D.neu(np.zeros(1), 'SCALAR', True)
    for i, n in enumerate(D.N):
        if 'mesh' in n or i == 0: continue
        T = np.array([p[i][0] for p in ps]); Q = np.array([p[i][1] for p in ps])
        for z in range(1, len(Q)): Q[z] *= 1 if Q[z] @ Q[z - 1] >= 0 else -1
        r0 = np.array(n.get('rotation', [0, 0, 0, 1])); r0 = r0 * (1 if r0 @ Q[0] >= 0 else -1)
        for A, pf, ty, z in ((T, 'translation', 'VEC3', n.get('translation', [0, 0, 0])), (Q, 'rotation', 'VEC4', r0)):
            fest = np.ptp(A, 0).max() < 2e-4
            if fest and np.abs(A[0] - z).max() < 1e-3: continue
            an['samplers'].append(dict(input=nul if fest else ti, output=D.neu(A[:1] if fest else A, ty), interpolation='LINEAR')); an['channels'].append(dict(sampler=len(an['samplers']) - 1, target=dict(node=i, path=pf)))
    D.j['animations'].append(an); return (len(ps) - 1) / fps

def boden(D, clip, haut=None, tief=.012, anteil=.4):
    """Hebt/senkt die Wurzel so, dass der Körper am Ende genau aufliegt (weder schwebt noch einsinkt)"""
    H = haut or D; j = H.j; sk = j['skins'][0]; ib = H.acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float); V = []
    for m in j['meshes']:
        if m['name'] in ('Umhang', 'Klinge'): continue
        for p in m['primitives']:
            a = p['attributes']; V.append((H.acc(a['POSITION'])[::3].astype(float), H.acc(a['JOINTS_0'])[::3], H.acc(a['WEIGHTS_0'])[::3].astype(float)))
    P, J, W = (np.concatenate([v[i] for v in V]) for i in range(3)); an = next(a for a in D.j['animations'] if a['name'] == clip); ends = [D.acc(q['input']).ravel()[-1] for q in an['samplers']]; te = max(ends); wz = next(c for c in D.N[0]['children'] if 'mesh' not in D.N[c])
    ts = np.linspace(0, te, max(3, int(round(te * 24)) + 1)); mn = []
    for t in ts:
        w = D.welt(D.pose(clip, t)); M = np.zeros((len(sk['joints']), 3, 4))
        for q, jn in enumerate(sk['joints']):
            o, r = w[D.id[H.N[jn]['name']]]; B = np.eye(4); B[:3, :3] = r.as_matrix(); B[:3, 3] = o; M[q] = (B @ ib[q])[:3]
        y = sum(W[:, k] * (np.einsum('ij,ij->i', M[J[:, k], 1, :3], P) + M[J[:, k], 1, 3]) for k in range(4)); mn.append(np.percentile(y, anteil))
    mn = np.array(mn); f = np.clip((ts / te - .25) / .6, 0, 1); c = np.where(mn < -tief, -tief - mn, (-tief - mn) * f * f * (3 - 2 * f))
    c = np.convolve(np.pad(c, 3, 'edge'), np.ones(7) / 7, 'valid'); g = D.pose(clip, 0)[wz][0]; T = np.array([D.pose(clip, t)[wz][0] for t in ts]); T[:, 1] += c
    nr = next((k for k in an['channels'] if k['target'] == dict(node=wz, path='translation')), None)
    if nr is None: nr = dict(sampler=len(an['samplers']), target=dict(node=wz, path='translation')); an['channels'].append(nr); an['samplers'].append({})
    else: an['samplers'].append({}); nr['sampler'] = len(an['samplers']) - 1
    an['samplers'][nr['sampler']] = dict(input=D.neu(ts, 'SCALAR', True), output=D.neu(T, 'VEC3'), interpolation='LINEAR')
    ben = {k['sampler'] for k in an['channels']}; neu = {}; ns = []
    for i, q in enumerate(an['samplers']):
        if i in ben: neu[i] = len(ns); ns.append(q)
    an['samplers'] = ns
    for k in an['channels']: k['sampler'] = neu[k['sampler']]
    return round(float(mn[-1]), 3), round(float(mn.min()), 3)

def treffer(D, name, clip, spitze, dauer=.7, fps=24):
    """Trefferreaktion: Anfang eines Sturzes, der sich fängt und in die Kampfhaltung zurückkehrt"""
    ziel = D.pose('kampf', .1); n = int(dauer * fps) + 1; F = []
    for i in range(n):
        u = i / (n - 1); L = D.pose(clip, spitze * np.sin(np.pi * u ** .55)); w = np.clip((u - .45) / .55, 0, 1); w = w * w * (3 - 2 * w); o = {}
        for k, (t, q) in L.items(): z = ziel[k][1]; z = z * (1 if z @ q >= 0 else -1); r = q * (1 - w) + z * w; o[k] = (t * (1 - w) + ziel[k][0] * w, r / np.linalg.norm(r))
        F.append((o,))
    return anhaengen(D, name, F, fps)

def kippen(D, clip, grad):
    """Aufnahme endet kauernd: Leib in der zweiten Hälfte auf die Seite rollen"""
    an = next(a for a in D.j['animations'] if a['name'] == clip); te = max(D.acc(q['input']).ravel()[-1] for q in an['samplers']); wz = next(c for c in D.N[0]['children'] if 'mesh' not in D.N[c]); ts = np.linspace(0, te, int(te * 30) + 2); T, Q = [], []
    becken = max(range(len(D.N)), key=lambda i: len(D.N[i].get('children', [])) if i not in (0, wz) else 0)
    for t in ts:
        L = D.pose(clip, t); f = np.clip((t / te - .4) / .5, 0, 1); f = f * f * (1.6 - .6 * f); r = R.from_euler('z', grad * f, degrees=True); c = D.welt(L)[becken][0]; T.append(c + r.apply(L[wz][0] - c)); Q.append((r * R.from_quat(L[wz][1])).as_quat())
    an['channels'] = [c for c in an['channels'] if c['target']['node'] != wz]; ti = D.neu(ts, 'SCALAR', True)
    for z in range(1, len(Q)): Q[z] = Q[z] * (1 if Q[z] @ Q[z - 1] >= 0 else -1)
    for A, pf, ty in ((T, 'translation', 'VEC3'), (Q, 'rotation', 'VEC4')): an['samplers'].append(dict(input=ti, output=D.neu(np.array(A), ty), interpolation='LINEAR')); an['channels'].append(dict(sampler=len(an['samplers']) - 1, target=dict(node=wz, path=pf)))

def haare(D, lose=('Horse_Hair', 'prop_hair'), ziel=('Horse_Neck', 'Horse_Neck_1', 'Horse_Neck_2', 'Horse_Head', 'Horse_Tail_base', 'Horse_Tail', 'Horse_Tail_2', 'Horse_Tail_3', 'Horse_Tail_4', 'Horse_Tail_5', 'Horse_Tail_6', 'Horse_Tail_7')):
    """Mähne und Schweif hängen an einem Knochen, den die Todesaufnahmen nicht bewegen: an Hals und Schweifrübe binden"""
    sk = D.j['skins'][0]; nm = [D.N[i]['name'] for i in sk['joints']]; w = D.welt({i: (np.array(n.get('translation', [0, 0, 0]), float), np.array(n.get('rotation', [0, 0, 0, 1]), float)) for i, n in enumerate(D.N)}); ib = D.acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1); B = {n: np.linalg.inv(ib[nm.index(n)])[:3, 3] for n in ziel}; k = [nm.index(n) for n in ziel]; C = np.array([B[n] for n in ziel]); lo = [nm.index(n) for n in lose if n in nm]; z = 0
    for m in D.j['meshes']:
        for p in m['primitives']:
            a = p['attributes']; P = D.acc(a['POSITION']); J = D.acc(a['JOINTS_0']).copy(); W = D.acc(a['WEIGHTS_0']).copy(); s = np.isin(J[np.arange(len(J)), W.argmax(1)], lo)
            if not s.any(): continue
            d = np.linalg.norm(P[s][:, None] - C[None], axis=2); o = np.argsort(d, 1)[:, :2]; e = np.take_along_axis(d, o, 1); g = 1 / np.maximum(e, .02) ** 2; g /= g.sum(1, keepdims=True); j2 = np.zeros((s.sum(), 4), 'u2'); w2 = np.zeros((s.sum(), 4), 'f4'); j2[:, :2] = np.array(k)[o]; w2[:, :2] = g; J[s] = j2; W[s] = w2; z += s.sum()
            for n, A in (('JOINTS_0', J.astype('u2')), ('WEIGHTS_0', W.astype('f4'))): v = D.j['bufferViews'][D.j['accessors'][a[n]]['bufferView']]; D.b[v['byteOffset']:v['byteOffset'] + v['byteLength']] = A.tobytes()
    return z

def doppelt(D):
    """Manche Quelle enthält das Skelett zweimal; die Haut hängt dann an der Kopie, die keine Aufnahme bewegt. Auf das erste umhängen"""
    sk = D.j['skins'][0]; nm = [D.N[i]['name'] for i in sk['joints']]; ib = D.acc(sk['inverseBindMatrices']).reshape(-1, 16); st = [next(i for i, n in enumerate(D.N) if n['name'] == 'Biped')]; baum = set()
    while st: i = st.pop(); baum.add(i); st += D.N[i].get('children', [])
    erst = {D.N[k]['name']: i for i, k in enumerate(sk['joints']) if k in baum}
    def ziel(k):  # fehlt der Knochen im ersten Baum (Fingerkuppen), den nächsten Vorfahren nehmen
        while D.N[k]['name'] not in erst and k in D.par: k = D.par[k]
        return erst.get(D.N[k]['name'], 0)
    mp = np.array([ziel(k) for k in sk['joints']]); ab = max(np.abs(ib[i] - ib[k]).max() for i, k in enumerate(mp) if nm[i] == nm[k]); z = 0
    for m in D.j['meshes']:
        for p in m['primitives']:
            c = D.j['accessors'][p['attributes']['JOINTS_0']]; J = D.acc(p['attributes']['JOINTS_0']); v = D.j['bufferViews'][c['bufferView']]; n = mp[J].astype(CT[c['componentType']]); z += int((n != J).any(1).sum()); D.b[v['byteOffset']:v['byteOffset'] + v['byteLength']] = n.tobytes()
    return z, 'Punkte umgehängt, größte Abweichung der Bindung', round(float(ab), 4)

V = {  # Name: Ausgangshaltung und Stoß (x links, z vorn aus Sicht der Figur)
    'mensch': dict(
        tod3=dict(start='kampf', st0=.1, stoss=(.1, 0, 2.6), wo='chest', spann=.28, knick=45, arme=-35, saat=1),
        tod4=dict(start='kampf', st0=.4, stoss=(2.7, 0, -.3), wo='chest', spann=.3, knick=30, saat=2),
        tod5=dict(start='kampf', st0=.7, stoss=(-2.5, 0, -.9), wo='chest', spann=.3, knick=10, saat=3),
        tod6=dict(start='steh', st0=.2, stoss=(.5, 0, .3), wo='pelvis', spann=.12, knick=105, saat=4, nick=12, kipp=60),
        tod7=dict(start='kampf', st0=.2, stoss=(.2, 0, -4.6), hoch=1.5, wo='chest', spann=.25, arme=-50, saat=5),
        schleuder=dict(start='kampf', st0=.3, stoss=(.4, 0, -5.0), hoch=5.0, wo='pelvis', drall=(6, 4, 0), spann=.2, dauer=3.4, saat=6),
        schleuder2=dict(start='kampf', st0=.3, stoss=(-.5, 0, 5.0), hoch=4.8, wo='pelvis', drall=(8, -4, 3), spann=.2, dauer=3.4, saat=7),
        todboss=dict(start='tod2', st0=1.15, stoss=(.1, 0, .9), wo='chest', spann=.5, knick=20, nick=25, saat=8, arme=-20)),
    'alt': dict(
        tod=dict(start='steh', st0=.1, stoss=(.2, 0, -2.4), wo='chest', spann=.3, knick=35, saat=11, dauer=3.),
        tod2=dict(start='steh', st0=.5, stoss=(.2, 0, .5), wo='pelvis', spann=.15, knick=105, nick=14, kipp=-50, saat=12, dauer=3.),
        tod3=dict(start='steh', st0=.1, stoss=(-.2, 0, 2.6), wo='chest', spann=.28, knick=45, arme=-30, saat=13, dauer=3.),
        schleuder=dict(start='steh', st0=.1, stoss=(.3, 0, -4.8), hoch=4.6, wo='pelvis', drall=(6, 3, 0), spann=.2, dauer=3.4, saat=14))}
if __name__ == '__main__':
    p, rig, *nur = sys.argv[1:]; D = Datei(p)
    if rig == 'doppelt': D.j.setdefault('animations', []); print(doppelt(D)); D.j['animations'] or D.j.pop('animations'); open(p[:-5] + '.bin', 'wb').write(D.b); D.j['asset']['extras'] = dict(summe=zlib.crc32(D.b)); json.dump(D.j, open(p, 'w')); sys.exit()  # .gltf muss sich ändern, sonst importiert Godot nicht neu
    if rig == 'tier':
        if 'pferd' in p: print('Haare', haare(D))
        if 'schaf' in p and not D.j['asset'].get('extras', {}).get('gekippt'): kippen(D, 'tod', 82); D.j['asset']['extras'] = dict(gekippt=1)
        for a in list(D.j['animations']):
            if a['name'].startswith('tod'): print(os.path.basename(p), a['name'], 'Unterkante vorher (Ende, tiefste)', boden(D, a['name']))
    else:
        haut = Datei(os.path.join(os.path.dirname(p), 'm_gauner1.gltf')) if rig == 'mensch' else None
        # Ausgangshaltungen stammen aus der unveränderten Datei; tod/tod2 von 0 A.D. bekommen nur Bodenkontakt
        fertig = {n: sturz(D, rig, **dict(k)) for n, k in V[rig].items() if not nur or n in nur}
        for n, (f, i) in fertig.items(): print(n, round(anhaengen(D, n, f, 24), 2), i, boden(D, n, haut, anteil=9 if rig == 'alt' else .4))
        if rig == 'mensch' and not nur:
            for n, c, z in (('treffer', 'tod', .40), ('treffer_v', 'tod3', .20), ('treffer_l', 'tod4', .24), ('treffer_r', 'tod5', .22)): print(n, round(treffer(D, n, c, z), 2))
            for n in ('tod', 'tod2'): print(n, boden(D, n, haut, anteil=9 if rig == 'alt' else .4))
    D.sichern(); print(os.path.getsize(p) // 1000, 'kB', os.path.getsize(p[:-5] + '.bin') // 1000, 'kB')
