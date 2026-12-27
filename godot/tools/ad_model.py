"""Wandelt Modelle der freien Sammlung von 0 A.D. (Wildfire Games, CC-BY-SA 3.0) in glTF um.
Aufruf aus Python: Conv(quelle, ziel).statisch('eiche', 'flora/trees/oak.xml', wahl={...})"""
import os, json, struct, re, random, xml.etree.ElementTree as ET
import numpy as np
from PIL import Image
import collada

def idx(a): return np.asarray(a)

class Gltf:
    def __init__(s):
        s.j = dict(asset=dict(version='2.0', generator='schattenklinge'), scene=0, scenes=[dict(nodes=[0])], nodes=[], meshes=[], accessors=[], bufferViews=[], buffers=[], materials=[], textures=[], images=[], samplers=[dict(magFilter=9729, minFilter=9987)])
        s.b = bytearray(); s.im = {}; s.mt = {}
    def acc(s, a, typ, ct, target=None, mm=False):
        a = np.ascontiguousarray(a)
        while len(s.b) % 4: s.b.append(0)
        v = dict(buffer=0, byteOffset=len(s.b), byteLength=a.nbytes)
        if target: v['target'] = target
        s.b += a.tobytes(); s.j['bufferViews'].append(v)
        d = dict(bufferView=len(s.j['bufferViews']) - 1, componentType=ct, count=len(a), type=typ)
        if mm: d['min'] = [float(x) for x in np.atleast_1d(a.min(0))]; d['max'] = [float(x) for x in np.atleast_1d(a.max(0))]
        s.j['accessors'].append(d); return len(s.j['accessors']) - 1
    def tex(s, uri):
        if uri not in s.im:
            s.j['images'].append(dict(uri=uri)); s.j['textures'].append(dict(source=len(s.j['images']) - 1, sampler=0)); s.im[uri] = len(s.j['textures']) - 1
        return s.im[uri]
    def save(s, p):
        n = os.path.basename(p)[:-5] + '.bin'; s.j['buffers'] = [dict(uri=n, byteLength=len(s.b))]
        for k in ('textures', 'images', 'materials'):
            if not s.j[k]: del s.j[k]
        open(os.path.join(os.path.dirname(p), n), 'wb').write(s.b); json.dump(s.j, open(p, 'w'))

class Conv:
    ersatz = False
    def __init__(s, art, out, team=(120, 60, 45)):
        s.art, s.out, s.team = art, out, np.array(team, float); s.cache = {}; os.makedirs(out + '/tex', exist_ok=True)
    # ── Texturen ──
    def img(s, rel): return Image.open(os.path.join(s.art, 'textures/skins', rel)) if os.path.exists(os.path.join(s.art, 'textures/skins', rel)) else None
    def bild(s, rel, art, mx=1024):
        name = re.sub(r'[^a-z0-9_]', '_', rel.rsplit('.', 1)[0].lower()) + ('_t' if art == 'trans' else '') + (s.fk(rel) if art == 'base' else '_r' if art == 'spec' else '') + ('.png' if art == 'trans' else '.jpg'); p = s.out + '/tex/' + name
        if not os.path.exists(p):
            im = s.img(rel)
            if im is None: return None
            if max(im.size) > mx: im = im.resize([max(4, int(q * mx / max(im.size))) for q in im.size], Image.LANCZOS)
            if art == 'base':
                a = np.asarray(im.convert('RGBA'), float); k = a[..., 3:] / 255; c = a[..., :3] * k + s.team * (a[..., :3].mean(-1, keepdims=True) / 215) * (1 - k); im = Image.fromarray(np.clip(c, 0, 255).astype('uint8'))
            elif art == 'spec':
                l = np.asarray(im.convert('RGB'), float).max(-1) / 255; im = Image.fromarray(np.dstack([np.full_like(l, 255), 255 * (.97 - .68 * l ** .8), np.zeros_like(l)]).astype('uint8'))
            elif art == 'trans':
                a = np.asarray(im.convert('RGBA')).copy(); al = a[..., 3] > 100
                # Farbe in durchsichtige Bereiche ziehen, damit keine dunklen Ränder entstehen
                rgb = a[..., :3].astype(float); w = al.astype(float)
                for r in (2, 6, 20):
                    from scipy.ndimage import uniform_filter as u
                    ww = u(w, r * 2 + 1); f = np.stack([u(rgb[..., i] * w, r * 2 + 1) for i in range(3)], -1) / np.maximum(ww, 1e-4)[..., None]; m = (w == 0) & (ww > 1e-3); rgb[m] = f[m]; w[m] = 1
                a[..., :3] = np.clip(rgb, 0, 255); im = Image.fromarray(a)
            else: im = im.convert('RGB') if art != 'ao' else im.convert('L').convert('RGB')
            im.save(p, quality=90)
        return 'tex/' + name
    def fk(s, rel):
        '''Farbkennung nur für Bilder, die Wappenfarbe zeigen'''
        q = s.__dict__.setdefault('_fk', {})
        if rel not in q:
            im = s.img(rel); q[rel] = im is not None and im.mode in ('RGBA', 'LA', 'P') and np.asarray(im.convert('RGBA').resize((64, 64)))[..., 3].min() < 200
        return '_%02x%02x%02x' % tuple(int(x) for x in s.team) if q[rel] else ''
    # ── Aktor-XML ──
    def mesh(s, rel):
        if rel in s.cache: return s.cache[rel]
        d = collada.Collada(os.path.join(s.art, 'meshes', rel), ignore=[collada.common.DaeUnsupportedError, collada.common.DaeBrokenRefError])
        up = np.eye(4)
        if d.assetInfo.upaxis != 'Y_UP': up = np.array([[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0], [0, 0, 0, 1.]])
        un = d.assetInfo.unitmeter or 1; un = 1 if abs(un - 1) < .001 else un
        P, N, U, U2, pts = [], [], [], [], {}
        def walk(n, M):
            if s.ersatz and isinstance(n, collada.scene.Node) and not n.children and len(d.scene.nodes) == 1:  # Verweis auf fehlendes Material: Geometrie direkt nehmen
                for q in d.geometries: walk(collada.scene.GeometryNode(q), M @ np.array(n.matrix, float))
                return
            if not hasattr(n, 'children') and not hasattr(n, 'geometry') and not hasattr(n, 'controller'): return
            if isinstance(n, collada.scene.Node):
                M = M @ np.array(n.matrix, float); nm = n.xmlnode.get('name') or n.id or ''; m = re.match(r'prop[-_](.+)', nm) or re.match(r'prop[-_](.+)', n.id or '')
                if m: pts[m.group(1).lower()] = M
                for c in n.children: walk(c, M)
            elif isinstance(n, (collada.scene.GeometryNode, collada.scene.ControllerNode)):
                g = n.geometry if hasattr(n, 'geometry') else n.controller.geometry; NM = np.linalg.inv(M[:3, :3]).T
                for pr in g.primitives:
                    if hasattr(pr, 'triangleset'): pr = pr.triangleset()
                    if pr.vertex_index is None or not len(pr.vertex_index): continue
                    p = pr.vertex[pr.vertex_index].reshape(-1, 3); p = p @ M[:3, :3].T + M[:3, 3]
                    if pr.normal is not None and pr.normal_index is not None: q = pr.normal[pr.normal_index].reshape(-1, 3) @ NM.T
                    else: t = p.reshape(-1, 3, 3); q = np.repeat(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), 3, 0)
                    q = q / np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-9); uv = [t[i].reshape(-1, t.shape[-1])[:, :2] for t, i in zip(pr.texcoordset, pr.texcoord_indexset)]
                    if np.linalg.det(M[:3, :3]) < 0: r = np.arange(len(p)).reshape(-1, 3)[:, ::-1].ravel(); p, q = p[r], q[r]; uv = [x[r] for x in uv]
                    z = np.zeros((len(p), 2)); P.append(p); N.append(q); U.append(uv[0] if uv else z); U2.append(uv[1] if len(uv) > 1 else (uv[0] if uv else z))
        for n in d.scene.nodes: walk(n, up)
        r = dict(p=np.concatenate(P) if P else np.zeros((0, 3)), n=np.concatenate(N) if N else np.zeros((0, 3)), u=np.concatenate(U) if U else np.zeros((0, 2)), u2=np.concatenate(U2) if U2 else np.zeros((0, 2)), pts=pts); s.cache[rel] = r; return r
    def lies(s, rel, wahl, R):
        t = ET.parse(os.path.join(s.art, 'actors', rel)).getroot()
        if t.tag == 'qualitylevels':
            q = t.findall('actor')[-1]
            if q.get('file'): return s.lies(q.get('file'), wahl, R)
            t = t.find('inline')
        a = dict(mesh=None, tex={}, props={}, mat=(t.findtext('material') or '')); 
        def var(v):
            if v.get('file') and os.path.exists(os.path.join(s.art, 'variants', v.get('file'))): var(ET.parse(os.path.join(s.art, 'variants', v.get('file'))).getroot())
            if v.findtext('mesh'): a['mesh'] = v.findtext('mesh')
            for x in v.findall('textures/texture'): a['tex'][x.get('name')] = x.get('file')
            new = {}
            for x in v.findall('props/prop'): new.setdefault(x.get('attachpoint'), []).append(x.get('actor'))
            a['props'].update(new)
        for g in t.findall('group'):
            vs = g.findall('variant'); vs = [v for v in vs if not v.get('maxquality')] or vs; pick = [v for v in vs if (v.get('name') or '').lower() in wahl]
            if not pick:
                fr = [float(v.get('frequency') or 0) for v in vs]
                pick = [R.choices(vs, fr)[0]] if sum(fr) > 0 else ([vs[0]] if len(vs) == 1 and not vs[0].get('name') else [])
                if not pick and vs and vs[0].get('frequency') is None and (vs[0].get('name') or 'x').lower() not in ('garrisoned', 'death', 'dead', 'destruction', 'garrison'): pick = [vs[0]]
            for v in pick: var(v)
        return a
    def teile(s, rel, wahl=(), seed=1, M=None, tiefe=0, out=None, skip=()):
        out = [] if out is None else out; M = np.eye(4) if M is None else M
        if tiefe > 4 or any(k in rel for k in ('decal', 'particle', 'flag', 'light_', *skip)): return out
        if not os.path.exists(os.path.join(s.art, 'actors', rel)): return out
        a = s.lies(rel, set(wahl), random.Random(seed)); m = dict(pts={})
        if a['mesh']:
            m = s.mesh(a['mesh']); out.append((m, a['tex'], a['mat'], M, a['mesh']))
        for at, l in a['props'].items():
            k = at.lower()
            if k == 'root': Q = M
            elif k in m['pts']: Q = M @ m['pts'][k] @ np.linalg.inv(np.array([[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0], [0, 0, 0, 1.]]))
            else: continue
            for x in l:
                if x: s.teile(x, wahl, seed + 1, Q, tiefe + 1, out, skip)
        return out
    def material(s, g, tex, mat, mx):
        b = tex.get('baseTex'); tr = 'trans' in mat and 'player_trans' not in mat or 'basic_trans' in mat; key = (b, tex.get('normTex'), tex.get('aoTex'), tr, tex.get('specTex'))
        if key in g.mt: return g.mt[key]
        m = dict(name=('T_' if tr else 'O_') + re.sub(r'\W', '_', (b or 'leer').rsplit('.', 1)[0]), pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.92))
        t = b and s.bild(b, 'trans' if tr else 'base', mx)
        if t: m['pbrMetallicRoughness']['baseColorTexture'] = dict(index=g.tex(t))
        n = tex.get('normTex')
        if n and 'default' not in n and (t := s.bild(n, 'norm', mx)): m['normalTexture'] = dict(index=g.tex(t))
        n = tex.get('aoTex')
        if n and 'null' not in n and (t := s.bild(n, 'ao', 512)): m['occlusionTexture'] = dict(index=g.tex(t), texCoord=1)
        n = tex.get('specTex')
        if n and 'null' not in n and 'default' not in n and (t := s.bild(n, 'spec', 512)): m['pbrMetallicRoughness'].update(metallicRoughnessTexture=dict(index=g.tex(t)), roughnessFactor=1.)
        if tr: m['alphaMode'] = 'MASK'; m['alphaCutoff'] = .4; m['doubleSided'] = True
        g.j['materials'].append(m); g.mt[key] = len(g.j['materials']) - 1; return g.mt[key]
    def statisch(s, name, quellen, wahl=(), seed=1, mx=1024, scale=1., skip=(), M=None):
        g = Gltf(); by = {}
        for q in ([quellen] if isinstance(quellen, str) else quellen):
            for m, tex, mat, X, _ in s.teile(q, wahl, seed, M, skip=skip):
                if len(m['p']): by.setdefault(s.material(g, tex, mat, mx), []).append((m, X))
        if not by: print('LEER', name); return None
        prims = []; lo, hi = np.full(3, 1e9), np.full(3, -1e9); tri = 0
        for mi, l in by.items():
            P, N, U, U2 = [], [], [], []
            for m, X in l:
                p = (m['p'] @ X[:3, :3].T + X[:3, 3]) * scale; n = m['n'] @ np.linalg.inv(X[:3, :3]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); P.append(p); N.append(n); U.append(m['u'] * [1, -1] + [0, 1]); U2.append(m['u2'] * [1, -1] + [0, 1])
            A = np.concatenate([np.concatenate(P), np.concatenate(N), np.concatenate(U), np.concatenate(U2)], 1).astype('f4'); u, inv = np.unique(np.round(A, 4), axis=0, return_inverse=True); inv = inv.ravel().astype('u4'); lo = np.minimum(lo, u[:, :3].min(0)); hi = np.maximum(hi, u[:, :3].max(0)); tri += len(inv) // 3
            at = dict(POSITION=g.acc(u[:, :3], 'VEC3', 5126, 34962, True), NORMAL=g.acc(u[:, 3:6], 'VEC3', 5126, 34962), TEXCOORD_0=g.acc(u[:, 6:8], 'VEC2', 5126, 34962))
            if 'occlusionTexture' in g.j['materials'][mi]: at['TEXCOORD_1'] = g.acc(u[:, 8:10], 'VEC2', 5126, 34962)
            prims.append(dict(attributes=at, indices=g.acc(inv, 'SCALAR', 5125, 34963), material=mi))
        g.j['meshes'].append(dict(name=name, primitives=prims)); g.j['nodes'].append(dict(name=name, mesh=0)); g.save(f'{s.out}/{name}.gltf')
        r = dict(tri=tri, lo=[round(float(x), 2) for x in lo], hi=[round(float(x), 2) for x in hi]); return r

# ───────── Bewegte Figuren ─────────
NS = '{http://www.collada.org/2005/11/COLLADASchema}'
def fl(t): return np.array(t.split(), float)
def rotm(ax, d):
    ax = ax / max(np.linalg.norm(ax), 1e-9); a = np.radians(d); K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); M = np.eye(4); M[:3, :3] = np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K; return M
class Szene:
    """Knotenbaum einer Collada-Datei mit abspielbaren Kanälen"""
    def __init__(s, pfad):
        s.x = ET.parse(pfad).getroot(); f = lambda q: s.x.find(q.replace('/', '/' + NS).replace('.//' + '/' + NS, './/' + NS))
        up = s.x.find(f'{NS}asset/{NS}up_axis'); un = s.x.find(f'{NS}asset/{NS}unit'); u = float(un.get('meter')) if un is not None and un.get('meter') else 1
        s.C = np.eye(4) if up is not None and up.text == 'Y_UP' else np.array([[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0], [0, 0, 0, 1.]]); s.C = s.C @ np.diag([u, u, u, 1])
        s.k = []; s.byid = {}
        def walk(n, p):
            T = [(c.tag[len(NS):], c.get('sid') or '', fl(c.text)) for c in n if c.tag[len(NS):] in ('matrix', 'translate', 'rotate', 'scale')]; i = len(s.k); s.k.append(dict(id=n.get('id'), name=n.get('name') or n.get('id') or '', sid=n.get('sid'), p=p, T=T, joint=n.get('type') == 'JOINT')); s.byid[n.get('id')] = i
            for c in n.findall(NS + 'node'): walk(c, i)
        for n in s.x.findall(f'{NS}library_visual_scenes/{NS}visual_scene/{NS}node'): walk(n, -1)
        s.ch = {}
        for a in s.x.iter(NS + 'animation'):
            src = {q.get('id'): q.find(NS + 'float_array') for q in a.findall(NS + 'source')}; sm = {q.get('id'): {i.get('semantic'): i.get('source')[1:] for i in q.findall(NS + 'input')} for q in a.findall(NS + 'sampler')}
            for c in a.findall(NS + 'channel'):
                t = c.get('target'); nd, _, wo = t.partition('/')
                if nd not in s.byid or not wo or '#' in wo: continue
                q = sm.get(c.get('source')[1:]); 
                if not q or src.get(q['INPUT']) is None or src.get(q['OUTPUT']) is None: continue
                ti, v = fl(src[q['INPUT']].text or ''), fl(src[q['OUTPUT']].text or '')
                if len(ti): s.ch[(s.byid[nd], wo)] = (ti, v.reshape(len(ti), -1))
        s.ende = max([t[-1] for t, _ in s.ch.values()], default=0); s.start = min([t[0] for t, _ in s.ch.values()], default=0)
    def welt(s, t=None):
        W = []
        for i, k in enumerate(s.k):
            M = np.eye(4)
            for art, sid, v in k['T']:
                v = v.copy()
                if t is not None:
                    for wo in (sid, sid + '.ANGLE', sid + '.X', sid + '.Y', sid + '.Z', 'transform' if art == 'matrix' else '?'):
                        c = s.ch.get((i, wo))
                        if c is None: continue
                        ti, w = c; j = int(np.clip(np.searchsorted(ti, t) - 1, 0, len(ti) - 1)); j2 = min(j + 1, len(ti) - 1); f = 0 if j2 == j else np.clip((t - ti[j]) / max(ti[j2] - ti[j], 1e-6), 0, 1); z = w[j] * (1 - f) + w[j2] * f
                        if wo.endswith('.ANGLE'): v[3] = z[0]
                        elif wo.endswith(('.X', '.Y', '.Z')): v['XYZ'.index(wo[-1])] = z[0]
                        else: v = z
                M = M @ (v.reshape(4, 4) if art == 'matrix' else rotm(v[:3], v[3]) if art == 'rotate' else np.diag([*v, 1]) if art == 'scale' else np.block([[np.eye(3), v.reshape(3, 1)], [np.zeros((1, 3)), np.ones((1, 1))]]))
            W.append(M if k['p'] < 0 else W[k['p']] @ M)
        return [s.C @ w for w in W]
def ortho(M):
    U, _, V = np.linalg.svd(M[:3, :3]); R = U @ V
    if np.linalg.det(R) < 0: U[:, -1] *= -1; R = U @ V
    return R
def quat(R):
    from scipy.spatial.transform import Rotation as Ro
    return Ro.from_matrix(R).as_quat()
def skin(sz):
    """Haut: Punkte, Normalen, UV, Gelenknamen, Gewichte, inverse Bindung"""
    c = next(sz.x.iter(NS + 'controller')); sk = c.find(NS + 'skin'); geo = next(g for g in sz.x.iter(NS + 'geometry') if g.get('id') == sk.get('source')[1:]); m = geo.find(NS + 'mesh')
    B = sk.find(NS + 'bind_shape_matrix'); B = fl(B.text).reshape(4, 4) if B is not None else np.eye(4)
    src = {}
    for q in list(sk.findall(NS + 'source')) + list(m.findall(NS + 'source')):
        a = q.find(NS + 'float_array'); st = q.find(f'{NS}technique_common/{NS}accessor'); n = int(st.get('stride') or 1) if st is not None else 1
        src[q.get('id')] = fl(a.text).reshape(-1, n) if a is not None else (q.find(NS + 'Name_array') if q.find(NS + 'Name_array') is not None else q.find(NS + 'IDREF_array')).text.split()
    J = {i.get('semantic'): i.get('source')[1:] for i in sk.find(NS + 'joints')}; names = src[J['JOINT']]; ibm = src[J['INV_BIND_MATRIX']].reshape(-1, 4, 4)
    vw = sk.find(NS + 'vertex_weights'); inp = {i.get('semantic'): (int(i.get('offset')), i.get('source')[1:]) for i in vw.findall(NS + 'input')}; cnt = np.array(vw.find(NS + 'vcount').text.split(), int); v = np.array(vw.find(NS + 'v').text.split(), int).reshape(-1, len(inp)); wt = src[inp['WEIGHT'][1]].ravel()
    JI = np.zeros((len(cnt), 4), int); JW = np.zeros((len(cnt), 4)); o = 0
    for i, n in enumerate(cnt):
        l = sorted([(wt[r[inp['WEIGHT'][0]]], r[inp['JOINT'][0]]) for r in v[o:o + n]], reverse=True)[:4]; o += n
        for k, (w, j) in enumerate(l): JI[i, k] = max(j, 0); JW[i, k] = w
    JW /= np.maximum(JW.sum(1, keepdims=True), 1e-9)
    vs = {i.get('semantic'): i.get('source')[1:] for i in m.find(NS + 'vertices')}; P, N, U, I = [], [], [], []
    for pr in [q for q in m if q.tag[len(NS):] in ('triangles', 'polylist', 'polygons')]:
        inp = [(i.get('semantic'), int(i.get('offset')), i.get('source')[1:], int(i.get('set') or 0)) for i in pr.findall(NS + 'input')]; st = max(i[1] for i in inp) + 1
        if pr.tag.endswith('polygons'): ps = [np.array(q.text.split(), int).reshape(-1, st) for q in pr.findall(NS + 'p')]
        else:
            a = np.array(pr.find(NS + 'p').text.split(), int).reshape(-1, st); vc = np.array(pr.find(NS + 'vcount').text.split(), int) if pr.tag.endswith('polylist') else np.full(len(a) // 3, 3); ps = np.split(a, np.cumsum(vc)[:-1])
        T = np.concatenate([q[[0, k, k + 1]] for q in ps for k in range(1, len(q) - 1)]); uvs = sorted([i for i in inp if i[0] == 'TEXCOORD'], key=lambda i: i[3]); vo = next(i for i in inp if i[0] == 'VERTEX')[1]; no = next((i for i in inp if i[0] == 'NORMAL'), None)
        pi = T[:, vo]; P.append(src[vs['POSITION']][pi, :3]); I.append(pi); U.append(src[uvs[0][2]][T[:, uvs[0][1]], :2] if uvs else np.zeros((len(pi), 2)))
        if no: N.append(src[no[2]][T[:, no[1]], :3])
        elif 'NORMAL' in vs: N.append(src[vs['NORMAL']][pi, :3])
        else: t = P[-1].reshape(-1, 3, 3); N.append(np.repeat(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), 3, 0))
    P, N, U, I = map(np.concatenate, (P, N, U, I)); P = P @ B[:3, :3].T + B[:3, 3]; N = N @ np.linalg.inv(B[:3, :3])
    return P, N, U, names, JI[I], JW[I], ibm
KEY = lambda n: re.sub(r'[^a-z0-9]', '', n.lower())

def figur(s, name, aktor, clips, wahl=(), seed=1, mx=1024, fps=20, skip=(), scale=1., hoehe=None, kopf=None, clipnur=False, wurzel=None):
    a = s.lies(aktor, set(wahl), random.Random(seed)); sz = Szene(os.path.join(s.art, 'meshes', a['mesh'])); P, N, U, jn, JI, JW, ibm = skin(sz); W0 = sz.welt()
    if hoehe: q = P @ sz.C[:3, :3].T; scale = hoehe / np.ptp(q[:, 1])
    ids = {k['sid'] or k['id']: i for i, k in enumerate(sz.k)}; ids.update({k['name']: i for i, k in enumerate(sz.k) if k['name'] not in ids}); ids.update({k['id']: i for i, k in enumerate(sz.k)}); jk = [ids[n] for n in jn]
    # alle Gelenke samt Vorfahren und Ansatzpunkte
    need = set()
    for i in jk + [i for i, k in enumerate(sz.k) if re.match('prop[-_]', k['name']) or KEY(k['name']).endswith(('weaponr', 'weaponl', 'shield', 'propweaponr'))]:
        while i >= 0: need.add(i); i = sz.k[i]['p']
    L = sorted(need); pos = {n: i for i, n in enumerate(L)}
    bindW = {k: sz.C @ np.linalg.inv(ibm[q]) for q, k in enumerate(jk)}; R0 = {n: bindW.get(n, W0[n]) for n in L}
    g = Gltf(); nodes = g.j['nodes']; nodes.append(dict(name=wurzel or name, children=[])); sc = {n: np.linalg.norm(R0[n][:3, :3], axis=0).mean() for n in L}
    def rigid(M): Q = np.eye(4); Q[:3, :3] = ortho(M); Q[:3, 3] = M[:3, 3] * scale; return Q
    RW = {n: rigid(W0[n]) for n in L}; BW = {n: rigid(R0[n]) for n in L}
    def lokal(W, n): p = sz.k[n]['p']; return np.linalg.inv(W[p]) @ W[n] if p in pos else W[n]
    for n in L:
        M = lokal(RW, n); nodes.append(dict(name=sz.k[n]['name'].replace('.', '_'), translation=[float(x) for x in M[:3, 3]], rotation=[float(x) for x in quat(M[:3, :3])])); q = len(nodes) - 1; p = sz.k[n]['p']; nodes[(pos[p] + 1) if p in pos else 0].setdefault('children', []).append(q)
    # Haut in Bindungspose (Meter, y oben)
    C = sz.C; p = (P @ C[:3, :3].T + C[:3, 3]) * scale; n = N @ np.linalg.inv(C[:3, :3]); parts = [(p, n, U, np.array([pos[jk[j]] for j in range(len(jk))])[JI], JW, a['tex'], a['mat'])]
    pts = {re.sub('^prop[-_]', '', k['name']).lower(): i for i, k in enumerate(sz.k)}
    FIX = np.linalg.inv(np.array([[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0], [0, 0, 0, 1.]]))
    for at, l in a['props'].items():
        q = pts.get(at.lower())
        for x in l:
            if not x or q is None or q not in pos: continue
            X = bindW.get(q, W0[q]); X = np.block([[ortho(X), X[:3, 3:]], [np.zeros((1, 3)), np.ones((1, 1))]])
            for m, tex, mat, Y, _ in s.teile(x, wahl, seed, skip=skip):
                Z = X @ FIX @ Y; pp = (m['p'] @ Z[:3, :3].T + Z[:3, 3]) * scale; w = np.zeros((len(pp), 4)); w[:, 0] = 1; parts.append((pp, m['n'] @ np.linalg.inv(Z[:3, :3]), m['u'], np.full((len(pp), 4), pos[q]), w, tex, mat))
    by = {}
    for t in parts: by.setdefault(s.material(g, {k: v for k, v in t[5].items() if k != 'aoTex'}, t[6], mx), []).append(t)
    prims = []; tri = 0; lo = np.full(3, 1e9); hi = -lo
    for mi, l in by.items():
        A = np.concatenate([np.concatenate([t[0], t[1] / np.maximum(np.linalg.norm(t[1], axis=1, keepdims=True), 1e-9), t[2] * [1, -1] + [0, 1], t[3], t[4]], 1) for t in l]).astype('f4'); u, inv = np.unique(np.round(A, 4), axis=0, return_inverse=True); inv = inv.ravel().astype('u4'); tri += len(inv) // 3; lo = np.minimum(lo, u[:, :3].min(0)); hi = np.maximum(hi, u[:, :3].max(0)); w = u[:, 12:16]; w = w / np.maximum(w.sum(1, keepdims=True), 1e-9)
        prims.append(dict(attributes=dict(POSITION=g.acc(u[:, :3], 'VEC3', 5126, 34962, True), NORMAL=g.acc(u[:, 3:6], 'VEC3', 5126, 34962), TEXCOORD_0=g.acc(u[:, 6:8], 'VEC2', 5126, 34962), JOINTS_0=g.acc(u[:, 8:12].astype('u2'), 'VEC4', 5123, 34962), WEIGHTS_0=g.acc(w.astype('f4'), 'VEC4', 5126, 34962)), indices=g.acc(inv, 'SCALAR', 5125, 34963), material=mi))
    ib = np.stack([np.linalg.inv(BW[n]).T for n in L]).astype('f4').reshape(-1, 16); g.j['skins'] = [dict(joints=list(range(1, len(L) + 1)), inverseBindMatrices=g.acc(ib, 'MAT4', 5126))]
    g.j['meshes'].append(dict(name=name, primitives=prims)); nodes.append(dict(name='Haut', mesh=0, skin=0)); nodes[0]['children'].append(len(nodes) - 1)
    g.j['animations'] = []; info = {}
    for cn, datei in clips.items():
        an = Szene(os.path.join(s.art, 'animation', datei)); ak = {KEY(k['name']): i for i, k in enumerate(an.k)}; fr = max(2, int(round((an.ende - an.start) * fps)) + 1); ts = np.linspace(an.start, an.ende, fr); TR, RO = np.zeros((len(L), fr, 3), 'f4'), np.zeros((len(L), fr, 4), 'f4')
        for f, t in enumerate(ts):
            W = an.welt(t); Q = {}
            for n in L:
                i = ak.get(KEY(sz.k[n]['name'])); Q[n] = rigid(W[i]) if i is not None else ((Q[sz.k[n]['p']] @ lokal(RW, n)) if sz.k[n]['p'] in pos else RW[n]); M = lokal(Q, n); TR[pos[n], f] = M[:3, 3]; q = quat(M[:3, :3]); RO[pos[n], f] = -q if f and np.dot(q, RO[pos[n], f - 1]) < 0 else q
        tm = g.acc((ts - ts[0]).astype('f4'), 'SCALAR', 5126, mm=False); g.j['accessors'][tm].update(min=[0.0], max=[float(ts[-1] - ts[0])]); an_ = dict(name=cn, channels=[], samplers=[])
        for n in L:
            for X, w, ty in ((TR, 'translation', 'VEC3'), (RO, 'rotation', 'VEC4')):
                x = X[pos[n]]; k = np.ptp(x, 0).max() < 1e-4; an_['samplers'].append(dict(input=tm if not k else g.acc(np.zeros(1, 'f4'), 'SCALAR', 5126, mm=True), output=g.acc(x[:1] if k else x, ty, 5126), interpolation='LINEAR')); an_['channels'].append(dict(sampler=len(an_['samplers']) - 1, target=dict(node=pos[n] + 1, path=w)))
        g.j['animations'].append(an_); info[cn] = round(float(ts[-1] - ts[0]), 2)
    if kopf: kopf_an(s, g, kopf, L, pos, sz, BW, scale)
    if clipnur:
        for q in nodes:
            if q.get('mesh') is not None: pass
    if not clips: del g.j['animations']
    g.save(f'{s.out}/{name}.gltf'); return dict(tri=tri, lo=[round(float(x), 2) for x in lo], hi=[round(float(x), 2) for x in hi], clips=info, joints=len(L))
Conv.figur = figur

import base64
def leute(js): return json.loads(re.sub(r'^.*?export default ', '', open(js + '/d-leute.js').read(), flags=re.S).rstrip().rstrip(';'))
def kopf_an(s, g, o, L, pos, sz, BW, scale):
    """Kopf (Microsoft Rocketbox, MIT) auf das Kopfgelenk setzen; Kiefer und Lider werden zu Formzielen"""
    D = s.__dict__.setdefault('leute', None) or leute(s.js); s.leute = D; k = o['k']; dec = lambda t, d: np.frombuffer(base64.b64decode(t), d)
    n = next(n for n in L if KEY(sz.k[n]['name']) == 'head'); M = BW[n]; f = o.get('f', 1.); off = M[:3, 3] + np.array(o.get('off', (0, 0, 0)), float); prims, tgt = [], []
    for part, bild in (('h', '.jpg'), ('o', 'o.webp')):
        d = D[k].get(part)
        if not d or (part == 'o' and o.get('kahl')): continue
        P = dec(d['p'], '<i2').reshape(-1, 3) / 10000.; N = dec(d['n'], 'i1').reshape(-1, 3) / 127.; U = dec(d['u'], '<u2').reshape(-1, 2) / 65535.; J = dec(d['s'], 'u1').reshape(-1, 3); W = dec(d['w'], 'u1').reshape(-1, 3) / 255.; I = dec(d['i'], '<u2')
        def ziel(b, piv, a):
            w = (W * (J == b)).sum(1); c, q = np.cos(a), np.sin(a); R = np.array([[1, 0, 0], [0, c, -q], [0, q, c]]); return (((P - piv) @ R.T + piv - P) * w[:, None] * f)
        T_ = [ziel(17, np.array([0, .031, .017]), .2), ziel(18, np.array([0, .10, .08]), .42)]; X = P * f + off
        dst = f"tex/kopf_{k}{'o' if part == 'o' else ''}" + ('.png' if part == 'o' else '.jpg')
        for a, b in ((f'{s.js}/../img/p/{k}{bild}', dst), (f'{s.js}/../img/p/{k}n.jpg', f'tex/kopf_{k}_n.jpg')):
            if not os.path.exists(s.out + '/' + b): Image.open(a).convert('RGBA' if b.endswith('png') else 'RGB').save(s.out + '/' + b, quality=92)
        m = dict(name=('H_' if part == 'o' else 'K_') + k, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.6 if part == 'h' else .75, baseColorTexture=dict(index=g.tex(dst))))
        if part == 'o': m.update(alphaMode='MASK', alphaCutoff=.4, doubleSided=True)
        else: m['normalTexture'] = dict(index=g.tex(f'tex/kopf_{k}_n.jpg'))
        g.j['materials'].append(m); q = len(P); ji = np.full((q, 4), pos[n], 'u2'); w = np.zeros((q, 4), 'f4'); w[:, 0] = 1
        prims.append(dict(attributes=dict(POSITION=g.acc(X.astype('f4'), 'VEC3', 5126, 34962, True), NORMAL=g.acc(N.astype('f4'), 'VEC3', 5126, 34962), TEXCOORD_0=g.acc((U * [1, -1] + [0, 1]).astype('f4'), 'VEC2', 5126, 34962), JOINTS_0=g.acc(ji, 'VEC4', 5123, 34962), WEIGHTS_0=g.acc(w, 'VEC4', 5126, 34962)), indices=g.acc(I.astype('u4'), 'SCALAR', 5125, 34963), material=len(g.j['materials']) - 1, targets=[dict(POSITION=g.acc(t.astype('f4'), 'VEC3', 5126, 34962, True)) for t in T_]))
    g.j['meshes'].append(dict(name='Kopf', primitives=prims, extras=dict(targetNames=['mund', 'lid']), weights=[0, 0])); g.j['nodes'].append(dict(name='Kopf', mesh=len(g.j['meshes']) - 1, skin=0)); g.j['nodes'][0]['children'].append(len(g.j['nodes']) - 1)
