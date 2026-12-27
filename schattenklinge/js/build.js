// Geometrie-Baukasten: Prismen mit Box-UVs, Zusammenführen nach Material und Kachel
import { THREE as T, patch, rng, clamp, hsh } from './core.js';
import { TEX } from './tex.js';
export const MAT = {}, MAT_GLOW = { value: 3 };
export function makeMats() {
  const M = (k, t, o = {}, p = {}) => MAT[k] = patch(new T.MeshStandardMaterial({ map: TEX[t].a, normalMap: TEX[t].n, vertexColors: true, roughness: 1, ...o }), { key: 'st' + (p.key || ''), ...p });
  const wet = { key: 'wet', color: 'diffuseColor.rgb*=1.-.3*uWet;' };
  for (const k of ['planks', 'plaster', 'shingle', 'wall', 'cobble', 'rock', 'dirt']) M(k, k, {}, wet);
  M('thatch', 'thatch'); M('bark', 'bark'); M('metal', 'metal', { metalness: .85 }); M('cloth', 'cloth', { side: T.DoubleSide });
  M('basalt', 'ash');
  MAT.glow = patch(new T.MeshStandardMaterial({ vertexColors: true, roughness: .5 }), { key: 'glow', fpars: 'uniform float uGlow;', uniforms: { uGlow: MAT_GLOW }, emis: 'totalEmissiveRadiance+=vColor.rgb*uGlow*(.85+.15*sin(uTime*7.+vWPos.x*3.+vWPos.z*5.)*sin(uTime*11.+vWPos.z*2.));' });
}

const m4 = new T.Matrix4(), e = new T.Euler(), q = new T.Quaternion(), v3 = new T.Vector3(), s3 = new T.Vector3(1, 1, 1);
export const mtx = (x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, s = 1) => new T.Matrix4().compose(new T.Vector3(x, y, z), new T.Quaternion().setFromEuler(new T.Euler(rx, ry, rz, 'YXZ')), new T.Vector3(s, s, s));
export function boxUV(g, s = .5) { const p = g.attributes.position, n = g.attributes.normal, u = g.attributes.uv || (g.setAttribute('uv', new T.BufferAttribute(new Float32Array(p.count * 2), 2)), g.attributes.uv); for (let i = 0; i < p.count; i++) { const a = Math.abs(n.getX(i)), b = Math.abs(n.getY(i)), c = Math.abs(n.getZ(i)); if (b > a && b > c) u.setXY(i, p.getX(i) * s, p.getZ(i) * s); else if (a > c) u.setXY(i, p.getZ(i) * s, p.getY(i) * s); else u.setXY(i, p.getX(i) * s, p.getY(i) * s); } return g; }
export const P = {
  box: (w, h, d, s = .5) => boxUV(new T.BoxGeometry(w, h, d), s),
  // Balken: Maserung entlang der längsten Achse
  beam: (w, h, d) => { const g = new T.BoxGeometry(w, h, d); boxUV(g, .5); if (h > w && h > d) { const u = g.attributes.uv; for (let i = 0; i < u.count; i++) u.setXY(i, u.getY(i), u.getX(i)); } return g; },
  cyl: (a, b, h, n = 10, s = .5) => { const g = new T.CylinderGeometry(a, b, h, n, Math.max(1, Math.round(h))); const u = g.attributes.uv, k = Math.max(1, Math.round((a + b) * 3.14 * s)); for (let i = 0; i < u.count; i++) u.setXY(i, u.getX(i) * k, u.getY(i) * h * s); return g; },
  cone: (r, h, n = 12, s = .5) => P.cyl(.01, r, h, n, s),
  rock: (r, seed = 1, d = 2, amt = .35) => { const g = new T.IcosahedronGeometry(r, d), p = g.attributes.position, m = new Map(); const R = rng(seed), o = R() * 100; for (let i = 0; i < p.count; i++) { v3.fromBufferAttribute(p, i).divideScalar(r); const f = 1 + amt * (Math.sin(v3.x * 3.1 + o) * Math.sin(v3.y * 2.7 + o * 1.3) * Math.sin(v3.z * 3.3 + o * .7) + .5 * Math.sin(v3.x * 6.3 + v3.z * 5.1 + o * 2) * Math.sin(v3.y * 7.1 + o)); const c = 1 - .22 * Math.max(0, v3.y - .55); p.setXYZ(i, v3.x * r * f, v3.y * r * f * c, v3.z * r * f); } g.computeVertexNormals(); const n = g.attributes.normal; for (let i = 0; i < p.count; i++) { const k = p.getX(i).toFixed(3) + p.getY(i).toFixed(3) + p.getZ(i).toFixed(3); const a = m.get(k) || [0, 0, 0]; a[0] += n.getX(i); a[1] += n.getY(i); a[2] += n.getZ(i); m.set(k, a); } for (let i = 0; i < p.count; i++) { const a = m.get(p.getX(i).toFixed(3) + p.getY(i).toFixed(3) + p.getZ(i).toFixed(3)), l = Math.hypot(...a) || 1; n.setXYZ(i, a[0] / l, a[1] / l, a[2] / l); } return boxUV(g, .4); },
  // Prisma (Giebeldreieck)
  gable: (w, h, d, s = .5) => { const sh = new T.Shape(); sh.moveTo(-w / 2, 0); sh.lineTo(w / 2, 0); sh.lineTo(0, h); const g = new T.ExtrudeGeometry(sh, { depth: d, bevelEnabled: false }); g.translate(0, 0, -d / 2); return boxUV(g, s); },
  sphere: (r, a = 12, b = 8) => new T.SphereGeometry(r, a, b),
  torus: (r, t, a = Math.PI * 2, n = 16) => new T.TorusGeometry(r, t, 6, n, a),
  tube: (pts, r, n = 12, m = 6) => new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(p => new T.Vector3(...p))), n, r, m)
};
const col = new T.Color();
export function merge(items) { // [{g,m,c,ao}]
  let V = 0, I = 0; for (const t of items) { V += t.g.attributes.position.count; I += t.g.index ? t.g.index.count : t.g.attributes.position.count; }
  const p = new Float32Array(V * 3), n = new Float32Array(V * 3), u = new Float32Array(V * 2), c = new Float32Array(V * 3), id = V > 65535 ? new Uint32Array(I) : new Uint16Array(I); let a = 0, b = 0; const nm = new T.Matrix3();
  for (const t of items) {
    const g = t.g, P0 = g.attributes.position, N0 = g.attributes.normal, U0 = g.attributes.uv, M = t.m; nm.getNormalMatrix(M); const k = t.c === undefined ? 0xffffff : t.c; col.set(k); const flip = M.determinant() < 0;
    for (let i = 0; i < P0.count; i++) { v3.fromBufferAttribute(P0, i).applyMatrix4(M); const o = a + i; p[o * 3] = v3.x; p[o * 3 + 1] = v3.y; p[o * 3 + 2] = v3.z; const ao = t.ao === undefined ? 1 : clamp(.45 + (v3.y - t.ao) * .55, .45, 1); c[o * 3] = col.r * ao; c[o * 3 + 1] = col.g * ao; c[o * 3 + 2] = col.b * ao; v3.fromBufferAttribute(N0, i).applyMatrix3(nm).normalize(); n[o * 3] = v3.x; n[o * 3 + 1] = v3.y; n[o * 3 + 2] = v3.z; if (U0) { u[o * 2] = U0.getX(i); u[o * 2 + 1] = U0.getY(i); } }
    const cnt = g.index ? g.index.count : P0.count; for (let i = 0; i < cnt; i++) { let j = i; if (flip) { const r = i % 3; j = i - r + [0, 2, 1][r]; } id[b++] = a + (g.index ? g.index.getX(j) : j); } a += P0.count;
  }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(p, 3)); g.setAttribute('normal', new T.BufferAttribute(n, 3)); g.setAttribute('uv', new T.BufferAttribute(u, 2)); g.setAttribute('color', new T.BufferAttribute(c, 3)); g.setIndex(new T.BufferAttribute(id, 1)); return g;
}
export class Builder {
  constructor(cell = 64) { this.b = new Map(); this.cell = cell; this.M = new T.Matrix4(); this.ao = undefined; }
  at(x, y, z, ry = 0, s = 1, rx = 0, rz = 0) { this.M = mtx(x, y, z, rx, ry, rz, s); this.key = Math.floor(x / this.cell) + ',' + Math.floor(z / this.cell); this.ao = y; return this; }
  add(mat, g, m, c) { const k = this.key + '|' + mat; let a = this.b.get(k); if (!a) this.b.set(k, a = []); a.push({ g, m: this.M.clone().multiply(m || m4.identity()), c, ao: this.ao }); return this; }
  finish(parent) { for (const [k, a] of this.b) { const mat = k.split('|')[1], me = new T.Mesh(merge(a), MAT[mat]); me.castShadow = mat !== 'glow'; me.receiveShadow = true; me.matrixAutoUpdate = false; parent.add(me); } this.b.clear(); }
}
