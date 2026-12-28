# Erzeugt js/figures.js: hochaufgelöste, animierte Figuren.
#   python3 tools/figures.py QUELLEN [id ...]      (pip install bpy numpy pillow)
# QUELLEN enthält die CC0-Modelle: k/ (KayKit-Figuren), w/ (Waffen, Türme), a/ (Animationen), q/ (Quaternius); siehe CREDITS.md.
# Blender rundet Kanten ab, verfeinert und verringert die Netze. Danach werden Farbe, Material, Verschattung und Kantenlicht je Ecke gespeichert.
import base64, colorsys, json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from glb import Glb
import forms as X
SRC = sys.argv[1]; ONLY = sys.argv[2:]; HERE = os.path.dirname(os.path.abspath(__file__)); FPS = 20
_g = {}
def glb(p):
    if p not in _g: _g[p] = Glb(os.path.join(SRC, p + '.glb'))
    return _g[p]
MED = ['a/rig-medium-' + x for x in ('general', 'movement-basic', 'movement-advanced', 'combat-melee', 'combat-ranged', 'tools', 'simulation', 'special')]
LAR = ['a/rig-large-' + x for x in ('general', 'movement-basic', 'combat-melee', 'simulation')]
METAL, STEEL, GOLD = (0.38, 0.8, 0.2, 0), (0.3, 0.85, 0.15, 0), (0.3, 0.3, 0.1, 0.16)
CLOTH, SKIN, LEATHER, BONE, GLOW, EYE = (0.72, 0, 0.35, 0), (0.5, 0, 0.12, 0), (0.55, 0, 0.5, 0), (0.5, 0, 0.35, 0), (0.3, 0, 0, 2.6), (0.12, 0, 0, 0)

# Regeln: (Teilname, Material, H, S, V) -> (Teamfarbe?, Material, Farbe oder None)
def base(n, m, h, s, v):
    if v < 0.2: return 0, EYE, None
    if s < 0.16 and v < 0.93: return 0, METAL, None
    if 0.02 < h < 0.12 and s < 0.5 and v > 0.8: return 0, SKIN, None
    if 0.01 < h < 0.12 and v < 0.75: return 0, LEATHER, None
    return 0, CLOTH, None
def r_knight(n, m, h, s, v):
    if (s > 0.5 and (h > 0.93 or h < 0.02)) or 'Cape' in n: return 1, CLOTH, None
    if 'shield' in n: return (0, GOLD, (255, 200, 70)) if v > 0.72 else (1, (0.35, 0.3, 0.2, 0), None)
    if 0.01 < h < 0.12 and s > 0.4 and v < 0.75: return 1, LEATHER, None
    if s < 0.2 and 0.25 < v < 0.6: return 0, STEEL, (150, 160, 178)
    return (0, STEEL, None) if s < 0.2 and v > 0.25 else base(n, m, h, s, v)
def r_hood(n, m, h, s, v): return (1, CLOTH, None) if 0.25 < h < 0.52 and s > 0.35 else base(n, m, h, s, v)
def r_mage(n, m, h, s, v):
    if h > 0.8 and s > 0.5: return 1, CLOTH, None
    if ('Hat' in n) and 0.6 < h < 0.8: return 1, CLOTH, None
    if 'staff' in n and v > 0.7 and s > 0.3: return 0, GLOW, (90, 235, 255)
    return base(n, m, h, s, v)
def r_ranger(n, m, h, s, v): return (1, CLOTH, None) if 0.5 < h < 0.66 and s > 0.35 else base(n, m, h, s, v)
def r_barb(n, m, h, s, v):
    if s > 0.55 and (h < 0.045 or h > 0.96) and v > 0.35 and 'hammer' not in n: return 1, LEATHER, None
    return base(n, m, h, s, v)
def r_eng(n, m, h, s, v): return (1, LEATHER, None) if 0.085 < h < 0.16 and s > 0.6 else base(n, m, h, s, v)
def r_skel(n, m, h, s, v):
    if m == 'Glow': return 0, GLOW, (120, 240, 255)
    if s > 0.5 and (h < 0.09 or h > 0.95) and v > 0.5: return 1, CLOTH, None
    if 0.6 < h < 0.82 and s > 0.2 and v > 0.2: return 1, CLOTH, None
    if v > 0.72 and s < 0.3: return 0, BONE, None
    return base(n, m, h, s, v)
def r_golem(n, m, h, s, v):
    if m == 'Glow': return 0, (0.3, 0, 0, 3.4), (80, 235, 255)
    return r_skel(n, m, h, s, v)
def r_dragon(n, m, h, s, v):
    return {'Dragon_Main': (0, (0.42, 0.05, 0.8, 0), (226, 84, 26)), 'Dragon_Secondary': (1, (0.6, 0, 0.4, 0), None), 'Dragon_Horn': (0, (0.35, 0, 0.3, 0), (255, 240, 205)), 'Eye_Black': (0, EYE, (25, 14, 10))}.get(m) or (0, (0.2, 0, 0, 1.1), (255, 206, 60))
def r_bat(n, m, h, s, v):
    if 'Eye' in m: return 0, (0.2, 0, 0, 2.6), (255, 200, 40)
    if v > 0.6 and s < 0.3: return 0, BONE, (255, 250, 235)
    if 'Wing' in m or 'Dark' in m or 'Light' in m or 'Secondary' in m: return 1, (0.55, 0, 0.4, 0), None
    return 0, (0.6, 0, 0.5, 0), (112, 82, 168)

def r_king(n, m, h, s, v):
    if 'Goggles' in n: return 0, GOLD, (255, 184, 36)
    if 0.015 < h < 0.075 and s > 0.72 and v > 0.45: return 0, (0.8, 0, 0.7, 0), (250, 246, 238)
    if h < 0.1 and s > 0.3 and v < 0.75: return 1, CLOTH, None
    return (1, CLOTH, None) if 0.07 < h < 0.16 and s > 0.3 else base(n, m, h, s, v)
def r_guard(n, m, h, s, v):
    if h < 0.06 and 0.45 < s and v < 0.72 and v > 0.3: return 0, (0.45, 0, 0.6, 0), (250, 196, 92)
    return (1, CLOTH, None) if 0.25 < h < 0.52 and s > 0.35 else base(n, m, h, s, v)
ID = np.eye(4)
def T(x, y, z): m = np.eye(4); m[:3, 3] = (x, y, z); return m
def R(ax, a):
    c, s = math.cos(a), math.sin(a); m = np.eye(4); i, j = {'x': (1, 2), 'y': (2, 0), 'z': (0, 1)}[ax]; m[i, i] = m[j, j] = c; m[i, j] = -s; m[j, i] = s; return m
def Sc(k): return np.diag([k, k, k, 1.0])

# clips: Name -> (Animation, Anfang, Ende); Ende None = ganze Länge
FIG = {
    'knight': dict(src='k/knight', lib=MED, rule=r_knight, h=1.75, tris=(15000, 6000), extra=X.g_knight, arms=[('w/sword-1handed', 'handslot.r', Sc(1.35)), ('w/shield-badge-color', 'handslot.l', Sc(1.25))], clips=dict(idle=('Idle_A', 0, None), run=('Running_A', 0, None), atk=('Melee_1H_Attack_Slice_Diagonal', 0.15, None))),
    'archers': dict(src='k/rogue-hooded', lib=MED, rule=r_hood, h=1.5, tris=(12000, 5000), extra=X.g_archer, arms=[('w/bow-with-string', 'handslot.l', Sc(1.2))], clips=dict(idle=('Ranged_Bow_Idle', 0, None), run=('Running_HoldingBow', 0, None), atk=('Ranged_Bow_Release', 0, None))),
    'imps': dict(src='k/skeleton-minion', lib=MED, rule=r_skel, h=1.2, tris=(8000, 3800), extra=X.g_imp, arms=[('w/skeleton-axe', 'handslot.r', Sc(1.25))], clips=dict(idle=('Idle_B', 0, None), run=('Running_B', 0, None), atk=('Melee_1H_Attack_Chop', 0.15, None))),
    'witch': dict(src='k/mage', lib=MED, rule=r_mage, h=1.95, tris=(15000, 6000), extra=X.g_witch, arms=[('w/staff', 'handslot.r', R('x', 1.7))], clips=dict(idle=('Idle_A', 0, None), run=('Running_A', 0, None), atk=('Ranged_Magic_Shoot', 0, None))),
    'golem': dict(src='k/skeleton-golem', lib=LAR, rule=r_golem, h=2.6, tris=(18000, 6000), extra=X.g_golem, arms=[], clips=dict(idle=('Idle_A', 0, None), run=('Walking_A', 0, None), atk=('Melee_Unarmed_Smash', 'schlag', None))),
    'stomper': dict(src='k/barbarian-large', lib=LAR, rule=r_barb, h=2.15, tris=(20000, 9000), extra=X.g_stomper, arms=[('w/hammer-d', 'handslot.r', Sc(1.6))], clips=dict(idle=('Melee_2H_Idle', 0, None), run=('Running_A', 0, None), atk=('Melee_2H_Slam', 'schlag', None))),
    'harpoon': dict(src='k/ranger', lib=MED, rule=r_ranger, h=1.65, tris=(15000, 6000), extra=X.g_ranger, arms=[('w/crossbow-2handed', 'handslot.r', Sc(1.25))], clips=dict(idle=('Ranged_2H_Aiming', 0, None), run=('Running_HoldingRifle', 0, None), atk=('Ranged_2H_Shoot', 0, None))),
    'mole': dict(src='k/engineer', lib=MED, rule=r_eng, h=1.55, tris=(17000, 6500), extra=X.g_mole, clips=dict(idle=('Idle_B', 0, None), run=('Running_A', 0, None), atk=('Pickaxe', 'schlag', None))),
    'drake': dict(src='q/dragon', lib=['q/dragon'], rule=r_dragon, h=2.0, tris=(17000, 7000), extra=X.g_drake, drop=('Middle', 'Pinky', 'Index', 'Thumb'), clips=dict(idle=('Flying_Idle', 0, None), run=('Fast_Flying', 0, None), atk=('Headbutt', 0.1, None), die=('Death', 0, None))),
    'bats': dict(src='q/bat', lib=['q/bat'], rule=r_bat, h=1.15, tris=(4600, 2000), extra=X.g_bats, clips=dict(idle=('Bat_Flying', 0, None), run=('Bat_Flying', 0, None), atk=('Bat_Attack', 0.1, None), die=('Bat_Death', 0, 0.9))),
    'balloon': dict(src='k/skeleton-minion', lib=MED, rule=r_skel, h=1.0, tris=(6000, 3000), place=T(0, 0.12, 0), extra=X.balloon, clips=dict(idle=('Waving', 0, None), run=('Waving', 0, None), atk=('Throw', 0, None))),
    'worm': dict(extra=X.worm), 'driller': dict(extra=X.driller),
    'king': dict(src='k/engineer', lib=MED, rule=r_king, h=1.6, tris=(15000, 6000), extra=X.g_king, arms=[], clips=dict(idle=('Idle_A', 0, None), atk=('Interact', 0.1, 1.0), win=('Cheering', 0, None), die=('Death_A', 0, None))),
    'guard': dict(src='k/rogue', lib=MED, rule=r_guard, h=1.4, tris=(12000, 5000), extra=X.g_guard, arms=[('w/bow-with-string', 'handslot.l', Sc(1.25))], clips=dict(idle=('Ranged_Bow_Idle', 0, None), atk=('Ranged_Bow_Release', 0, None), win=('Cheering', 0, None), die=('Death_A', 0, None))),
    'tside': dict(extra=X.tower_side), 'tking': dict(extra=X.tower_king), 'ruin': dict(extra=X.ruin), 'cannon': dict(extra=X.cannon), 'bridge': dict(extra=X.bridge),
}

for _k, _f in FIG.items():
    if _f.get('lib') is MED: _f['clips'].setdefault('die', ('Skeletons_Death', 0, 1.5) if _k in ('imps',) else ('Death_A', 0, None))
    if _f.get('lib') is LAR: _f['clips'].setdefault('die', ('Death_A', 0, 1.3))
_more = dict(knight=('Melee_1H_Attack_Slice_Horizontal', 0.1, None), imps=('Melee_1H_Attack_Slice_Horizontal', 0.1, None), mole=('Melee_2H_Attack_Chop', 'schlag', None), golem=('Melee_Unarmed_Punch', 0.1, None), stomper=('Melee_2H_Attack', 0.1, None), drake=('Punch', 0, None), bats=('Bat_Attack2', 0, None))
for _k, _f in FIG.items():   # zweiter Angriff, zweiter Tod, Treffer, Fall, Landung, Jubel
    _c = _f.get('clips'); _l = _f.get('lib')
    if not _c or _k == 'balloon': continue
    if _k in _more: _c['atk2'] = _more[_k]
    if _l is MED:
        _c['die2'] = ('Death_A' if _k == 'imps' else 'Death_B', 0, None); _c.setdefault('win', ('Cheering', 0, None))
        if _k not in ('king', 'guard'): _c.update(hit=('Hit_A', 0, None), fall=('Jump_Idle', 0, None), land=('Jump_Land', 0, None))
    if _l is LAR: _c.update(hit=('Hit_A', 0, None), win=('Flexing', 0, None))
    if _k == 'drake': _c.update(hit=('HitReact', 0, None), win=('Yes', 0, None))
    if _k == 'bats': _c.update(hit=('Bat_Hit', 0, None))
ONCE = ('atk', 'atk2', 'atk3', 'spawn', 'die', 'die2', 'hit', 'land')

def refine(V, F, uv, mats, W, target, sub):
    """Netz in Blender verschweißen, Kanten runden (Catmull-Clark mit Falten) und auf die Zielgröße bringen."""
    q = np.round(V / (np.ptp(V, axis=0).max() * 2e-5)).astype(np.int64); _, first, inv = np.unique(q, axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
    F2 = inv[F]; ok = (F2[:, 0] != F2[:, 1]) & (F2[:, 1] != F2[:, 2]) & (F2[:, 0] != F2[:, 2]); F2 = F2[ok]; F = F[ok]; mats = mats[ok]
    me = bpy.data.meshes.new('m'); me.from_pydata(V[first].tolist(), [], F2.tolist()); 
    for i in range(int(mats.max()) + 1): me.materials.append(bpy.data.materials.new('m'))
    if len(me.polygons) != len(F2): raise RuntimeError('Flächen verloren')
    me.polygons.foreach_set('material_index', mats.astype(np.int32)); lay = me.uv_layers.new(name='u'); lay.data.foreach_set('uv', uv[F].reshape(-1).astype(np.float32))
    ob = bpy.data.objects.new('o', me); bpy.context.scene.collection.objects.link(ob); w1 = W[first]
    for b in range(W.shape[1]):
        vg = ob.vertex_groups.new(name=str(b)); idx = np.nonzero(w1[:, b] > 0.004)[0]
        for i in idx: vg.add([int(i)], float(w1[i, b]), 'REPLACE')
    bm = bmesh.new(); bm.from_mesh(me)
    if sub:
        bmesh.ops.join_triangles(bm, faces=bm.faces, cmp_seam=False, cmp_sharp=False, cmp_uvs=True, cmp_materials=True, angle_face_threshold=0.7, angle_shape_threshold=0.9)
        cr = bm.edges.layers.float.get('crease_edge') or bm.edges.layers.float.new('crease_edge')
        for e in bm.edges:
            if len(e.link_faces) != 2: e[cr] = 1.0; continue
            a = e.calc_face_angle(0); e[cr] = 0 if a < 0.6 else min(0.72, (a - 0.6) * 0.9)
    bm.to_mesh(me); bm.free()
    if sub: s = ob.modifiers.new('s', 'SUBSURF'); s.levels = s.render_levels = sub; s.uv_smooth = 'NONE'; s.boundary_smooth = 'PRESERVE_CORNERS'
    dg = bpy.context.evaluated_depsgraph_get(); dg.update(); ev = ob.evaluated_get(dg); tm = ev.to_mesh(); tm.calc_loop_triangles(); n = len(tm.loop_triangles); ev.to_mesh_clear()
    if n > target * 1.05: d = ob.modifiers.new('d', 'DECIMATE'); d.ratio = target / n; d.use_collapse_triangulate = True
    t = ob.modifiers.new('t', 'TRIANGULATE'); dg = bpy.context.evaluated_depsgraph_get(); dg.update(); ev = ob.evaluated_get(dg); me2 = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
    me2.polygons.foreach_set('use_smooth', np.ones(len(me2.polygons), bool)); me2.set_sharp_from_angle(angle=math.radians(52 if sub else 46))
    nv, nl = len(me2.vertices), len(me2.loops); P = np.zeros(nv * 3, np.float32); me2.vertices.foreach_get('co', P); L = np.zeros(nl, np.int32); me2.loops.foreach_get('vertex_index', L); N = np.zeros(nl * 3, np.float32); me2.corner_normals.foreach_get('vector', N); U = np.zeros(nl * 2, np.float32); me2.uv_layers[0].data.foreach_get('uv', U); M = np.zeros(len(me2.polygons), np.int32); me2.polygons.foreach_get('material_index', M)
    WW = np.zeros((nv, W.shape[1]), np.float32)
    for v in me2.vertices:
        for g in v.groups: WW[v.index, g.group] = g.weight
    bpy.data.objects.remove(ob); bpy.data.meshes.remove(me); bpy.data.meshes.remove(me2)
    return P.reshape(-1, 3).astype(float), L.reshape(-1, 3), N.reshape(-1, 3, 3), U.reshape(-1, 3, 2), M, WW

def srgb(c): return tuple(round(255 * (12.92 * x if x < 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055)) for x in c[:3])

def source(f, lod):
    """Figur + Waffen -> Ecken im Bindungsraum: P, N, Farbe, Team, Material, Gewichte je Ecke."""
    g = glb(f['src']); B = len(g.joints); names = [g.nodes[i]['name'] for i in g.joints]; rest = [g.world(i) for i in g.joints]; items = []
    drop = f.get('drop', ()); mp = list(range(B)); jp = {n: i for i, n in enumerate(g.joints)}
    for k, i in enumerate(g.joints):
        q = i
        while any(d in g.nodes[q].get('name', '') for d in drop): q = g.par[q]
        mp[k] = jp.get(q, k)
    use = sorted(set(mp)); all_ = names; names = [names[k] for k in use]; f['use'] = use
    for i, name, m, V, F, uv, J, W in g.parts():
        D = np.zeros((len(V), B))
        if J is not None:
            for a in range(4): np.add.at(D, (np.arange(len(V)), [mp[x] for x in J[:, a]]), W[:, a])
        else:
            q = i
            while q in g.par and q not in jp: q = g.par[q]
            k = jp[q]; M = np.linalg.inv(rest[k] @ g.ibm[k]) @ g.world(i); V = V @ M[:3, :3].T + M[:3, 3]; D[:, k] = 1
        items.append((name, m, V, F, uv, D[:, use], g))
    for path, slot, M in f.get('arms', []):
        w = glb(path); k = names.index(slot); M = np.linalg.inv(g.ibm[use[k]]) @ M
        for i, name, m, V, F, uv, J, W in w.parts(): D = np.zeros((len(V), len(use))); D[:, k] = 1; items.append((os.path.basename(path), m, V @ M[:3, :3].T + M[:3, 3], F, uv, D, w))
    tot = sum(len(it[3]) for it in items); out = []
    for name, m, V, F, uv, D, w in items:
        sub = 1 if lod == 0 else 0; P, L, N, U, _, WW = refine(V, F, uv, np.zeros(len(F), int), D, max(60, int(f['tris'][lod] * len(F) / tot)), sub)
        pb = m.get('pbrMetallicRoughness', {}); mn = m.get('name', ''); C = np.zeros((len(L), 3, 3))
        if 'baseColorTexture' in pb or (w.tex and 'baseColorFactor' not in pb):
            tx = w.tex[0]; hh, ww = tx.shape[:2]; mid = U.mean(1, keepdims=True); u2 = U * 0.96 + mid * 0.04; C = tx[np.clip((u2[..., 1] % 1 * hh).astype(int), 0, hh - 1), np.clip((u2[..., 0] % 1 * ww).astype(int), 0, ww - 1)].astype(float)
        else: C[:] = srgb(pb.get('baseColorFactor', (1, 1, 1)))
        tm = np.zeros(len(L)); rm = np.zeros((len(L), 4))
        for k in range(len(L)):
            c = C[k].mean(0); h, s, v = colorsys.rgb_to_hsv(*(c / 255)); a, r, col = f['rule'](name, mn, h, s, v); tm[k] = a; rm[k] = r
            if col: C[k] = col
            if a: lu = C[k] @ [0.3, 0.59, 0.11]; C[k] = np.clip(lu / max(40, lu.mean()) * 0.5 + 0.5, 0, 1.15)[:, None] * 215
        out.append(dict(P=P, L=L, N=N, C=C, tm=np.repeat(tm[:, None], 3, 1), rm=np.repeat(rm[:, None], 3, 1), W=WW))
    return g, names, out

def shade(chunks):
    """Verschattung und bemaltes Kantenlicht aus der Geometrie."""
    vs = []; fs = []; o = 0
    for c in chunks: vs += c['P'].tolist(); fs += (c['L'] + o).tolist(); o += len(c['P'])
    t = BVHTree.FromPolygons(vs, fs); size = np.ptp(np.array(vs), axis=0)[1]; y0 = min(v[1] for v in vs); rng = np.random.default_rng(3); d = rng.normal(size=(26, 3)); d /= np.linalg.norm(d, axis=1)[:, None]
    for c in chunks:
        n = np.zeros_like(c['P']); np.add.at(n, c['L'].ravel(), c['N'].reshape(-1, 3)); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9; R0 = size * 0.22; ao = np.ones(len(n))
        for i, (p, q) in enumerate(zip(c['P'], n)):
            s = np.where(d @ q < 0, -1, 1); hit = 0; pp = Vector(p + q * size * 0.006)
            for k in range(len(d)):
                r = t.ray_cast(pp, Vector(d[k] * s[k] + q * 0.35).normalized(), R0)
                if r[0] is not None: hit += 1 - 0.55 * r[3] / R0
            ao[i] = max(0.16, 1 - hit / len(d) * 1.05)
        cu = np.zeros(len(n)); ct = np.zeros(len(n))
        for a, b in ((0, 1), (1, 2), (2, 0)):
            i, j = c['L'][:, a], c['L'][:, b]; e = c['P'][j] - c['P'][i]; l = np.linalg.norm(e, axis=1) + 1e-9
            for x, y, sg in ((i, j, 1), (j, i, -1)): np.add.at(cu, x, -(n[x] * e).sum(1) * sg / l); np.add.at(ct, x, 1)
        c['ao'] = ao; c['gr'] = np.interp(c['P'][:, 1], (y0, y0 + size * 0.55, y0 + size), (0.80, 1.0, 1.08)); c['cu'] = np.clip(cu / np.maximum(ct, 1), -0.5, 0.5)

def pack(chunks, B, scale):
    K = []; 
    for c in chunks:
        L = c['L'].ravel(); C = c['C'].reshape(-1, 3) * ((1 + np.clip(c['cu'][L], -0.3, 0.4) * 0.8) * c['gr'][L])[:, None]; W = c['W'][L]; W = np.pad(W, ((0, 0), (0, B - W.shape[1]))) if W.shape[1] < B else W
        J = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, J, 1); w /= w.sum(1, keepdims=True) + 1e-9; w = np.round(w * 255); w[:, 0] += 255 - w.sum(1); J[w == 0] = 0
        rm = c['rm'].reshape(-1, 4); K.append(np.concatenate([np.round(c['P'][L] * scale * 6000), np.round(c['N'].reshape(-1, 3) * 60) * 2, np.round(np.clip(C, 0, 255) / 3) * 3, c['tm'].reshape(-1, 1) * 255, np.round(np.clip(rm * [1, 1, 0.5, 0.25], 0, 1) * 255), np.round(c['ao'][L] * 255)[:, None], J, w], 1).astype(np.int32))
    A = np.concatenate(K); u, idx = np.unique(A, axis=0, return_inverse=True); idx = idx.ravel(); seen = {}; order = []; ni = np.zeros(len(idx), np.int64)
    for i, x in enumerate(idx):
        if x not in seen: seen[x] = len(order); order.append(x)
        ni[i] = seen[x]
    return u[order], ni

buf = bytearray()
def put(a):
    o = len(buf); buf.extend(a.tobytes()); buf.extend(b'\0' * (-len(buf) % 4)); return o

def bake(id, f):
    meta = dict(lod=[]); ex = None
    if 'src' in f:
        g = glb(f['src']); libs = [glb(p) for p in f['lib']]; n0 = len(g.joints); G = f.get('place', ID)
        def pose(clip, t):
            lib = next(l for l in libs if clip in l.anims); p = g.sample(lib, clip, t)
            for d in [i for i in g.joints if g.nodes[i].get('name') == 'root']: p.pop(d, None)
            return np.array([g.world(g.joints[k], p) @ g.ibm[k] for k in f['use']])
    for lod in (0, 1):
        ch = []; names = []
        if 'src' in f: _, names, ch = source(f, lod)
        if 'extra' in f: ex = f['extra'](lod, names, g if 'src' in f else None); ch += ex.get('chunks', [])
        B = len(names) + len(ex['bones'] if ex else [])
        if lod == 0:
            if 'src' in f:
                n0 = len(names)
                P0 = np.concatenate([c['P'] for c in ch[:len(ch) - len(ex['chunks'] if ex else [])]]); W0 = np.concatenate([np.pad(c['W'], ((0, 0), (0, B - c['W'].shape[1]))) for c in ch[:len(ch) - len(ex['chunks'] if ex else [])]]); nm = f['clips']['idle'][0]; M = pose(nm, 0.2); M = np.pad(M, ((0, B - len(M)), (0, 0), (0, 0)))
                body = W0[:, [names.index(s) for s in names if 'handslot' in s]].sum(1) < 0.5; Q = np.einsum('vb,bij,vj->vi', W0, M[:, :3], np.c_[P0, np.ones(len(P0))])[body]; lo, hi = Q[:, 1].min(), Q[:, 1].max(); S = f['h'] / (hi - lo); k = np.cbrt(abs(np.linalg.det(M[0][:3, :3]))); bind = S * k; cx, cz = (0, 0) if 'q/' not in f['src'] else ((Q[:, 0].min() + Q[:, 0].max()) / 2, 0); off = np.array([-cx * S, -lo * S if not f['src'].startswith('q/') else -lo * S, -cz * S])
            else: bind = 1
            clips = {}; fr = []
            C = f.get('clips') or ex['clips']
            for c, v in C.items():
                if 'src' in f:
                    nm, a, b = v; lib = next(l for l in libs if nm in l.anims); b = b or lib.dur(nm)
                    if a == 'schlag':   # Ausschnitt um die schnellste Handbewegung
                        ts = np.arange(0, lib.dur(nm), 0.05); hw = np.array([[(g.world(g.name[h], g.sample(lib, nm, t)))[1, 3] for h in ('hand.r', 'hand.l')] for t in ts]); vy = np.diff(hw, axis=0).min(1); tp = ts[int(vy.argmin())]; a = max(0, tp - 0.5); b = min(lib.dur(nm), tp + 0.45)
                    d = b - a
                else: d = v; a = 0
                n = max(2, round(d * FPS) + (c in ONCE)); clips[c] = [len(fr), n, round(d, 3)]
                for i in range(n):
                    t = d * i / (n - 1 if c in ONCE else n); m = np.zeros((B, 3, 4)); m[:, :3, :3] = np.eye(3)
                    if 'src' in f:
                        p = pose(nm, a + t); p[:, :3, 3] = p[:, :3, 3] * S + off; p[:, :3, :3] *= S / bind; p = G @ p; m[:n0] = p[:, :3]
                        ex and ex.get('scale') and None
                    if ex: m[n0 if 'src' in f else 0:] = [q[:3] for q in ex['pose'](c, t / d, t)] if ex['bones'] else m[n0:]
                    fr.append(m)
            A = np.round(np.array(fr) * 4096); assert abs(A).max() < 32767, (id, abs(A).max()); meta.update(clips=clips, bones=B, anim=put(A.astype('<i2')))
        if ex and 'mesh' in ex:   # modellierte Figur mit gemalten Texturen
            X = ex['mesh']; Jt = np.argsort(-X['W'], 1)[:, :4]; w = np.take_along_axis(X['W'], Jt, 1); w /= w.sum(1, keepdims=True); w = np.round(w * 255); w[:, 0] += 255 - w.sum(1); Jt[w == 0] = 0; n = len(X['P']); assert n < 65536 and abs(X['P']).max() < 5.4
            def im(a, q):
                from PIL import Image; import io
                o_ = io.BytesIO(); Image.fromarray(a).save(o_, 'webp', quality=q, method=6); v = np.frombuffer(o_.getvalue(), 'u1'); return [put(v), len(v)]
            mt = X['mat']; mt = np.asarray(__import__('PIL.Image').Image.fromarray(mt).resize((mt.shape[1] // 2,) * 2, 4)) if lod == 0 else mt
            meta['lod'].append(dict(n=n, k=X['L'].size, p=put(np.round(X['P'] * 6000).astype('<i2')), o=put(np.c_[np.round(X['N'] * 126), np.zeros(n)].astype('i1')), u=put(np.round(np.clip(X['UV'], 0, 1) * 65535).astype('<u2')), j=put(Jt.astype('u1')), w=put(w.astype('u1')), i=put(X['L'].ravel().astype('<u2')), t=im(X['col'], 86), m=im(mt, 84))); continue
        nx = len(ex['chunks']) if ex else 0
        for c in ch[:len(ch) - nx]: c['P'] = c['P'] * bind
        if ex and ex.get('own'):   # Zusatzteile, die an einem Knochen der Figur hängen, sind schon im Bindungsraum
            for c in ch[len(ch) - nx:]: c['P'] = c['P'] * bind
        shade(ch); u, ni = pack(ch, B, 1); n = len(u); assert abs(u[:, :3]).max() < 32767, id
        meta['lod'].append(dict(n=n, k=len(ni), p=put(u[:, :3].astype('<i2')), o=put(np.c_[u[:, 3:6], np.zeros(n)].astype('i1')), c=put(u[:, 6:10].astype('u1')), r=put(u[:, 10:14].astype('u1')), a=put(u[:, 14].astype('u1')), j=put(u[:, 15:19].astype('u1')), w=put(u[:, 19:23].astype('u1')), i=put(ni.astype('<u2' if n < 65536 else '<u4'))))
    print(id, 'Knochen', B, 'Bilder', len(fr), [(l['k'] // 3, l['n']) for l in meta['lod']], round(len(buf) / 1e6, 2), 'MB', {k: v[2] for k, v in clips.items()}, flush=True); return meta

# ---- Besetzung: ersetzt die Ausgangsfiguren, Bewegungen bleiben dieselben ----
import human, cast, beasts, sculpt, heroes
human.SRC = SRC; human.glb = glb; human.refine = refine
MOVE = {'golem': ('k/barbarian-large', LAR), 'stomper': ('k/barbarian-large', LAR)}
for _k in ('drake', 'bats', 'balloon', 'worm', 'driller'): FIG[_k] = dict(extra=getattr(heroes, _k))
for _k, _h in dict(knight=1.80, archers=1.60, stomper=2.15, harpoon=1.80, witch=1.95, imps=1.30, golem=2.45, mole=1.60, king=1.95, guard=1.75).items():
    _f = FIG[_k]; _f['clips'].update(cast.CLIPS.get(_k, {})); _rig, _lib = MOVE.get(_k, ('k/knight', MED)); FIG[_k] = dict(extra=sculpt.make(getattr(heroes, _k), _h, _rig, _lib, _f['clips']))

if __name__ == '__main__':
    import pickle, subprocess, time
    parts = os.path.join(HERE, '.teile'); os.makedirs(parts, exist_ok=True)
    if ONLY[:1] == ['--teil']:
        m = bake(ONLY[1], FIG[ONLY[1]]); pickle.dump((m, bytes(buf)), open(os.path.join(parts, ONLY[1]), 'wb')); sys.exit()
    # je Figur ein Prozess; mit Namen werden nur diese neu gebaut
    todo = [k for k in FIG if not ONLY or k in ONLY]; run = []; bad = 0
    while todo or run:
        while todo and len(run) < 4: run.append(subprocess.Popen([sys.executable, os.path.abspath(__file__), SRC, '--teil', todo.pop(0)]))
        for q in run[:]:
            if q.poll() is not None: bad += q.returncode != 0; run.remove(q)
        time.sleep(0.05)
    if bad: sys.exit(f'{bad} Figuren fehlgeschlagen')
    out = os.path.join(HERE, '..', 'js', 'figures.js'); M = {}; data = bytearray()
    for id in FIG:
        m, b = pickle.load(open(os.path.join(parts, id), 'rb')); o = len(data); data.extend(b); m['anim'] += o; M[id] = m
        for l in m['lod']:
            for k in 'pocrajwiutm':
                if k in l: l[k] = [l[k][0] + o, l[k][1]] if isinstance(l[k], list) else l[k] + o
    open(out, 'w').write('// Erzeugt von tools/figures.py, nicht von Hand ändern. Quellen: CREDITS.md\nKF.FIG=' + json.dumps(M, separators=(',', ':'), default=float) + ';\nKF.FIG64="' + base64.b64encode(bytes(data)).decode() + '";\n'); print('gesamt', round(len(data) / 1e6, 2), 'MB')
