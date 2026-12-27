// node tools/bake.js  –  verschmilzt die Formen aus shapes.js zu weichen Netzen mit eingebackener Verschattung.
globalThis.THREE = require('../js/three.min.js'); require('../js/noise.js'); require('./shapes.js');
const T = THREE, { SHAPES, noise3 } = KF, fs = require('fs'), V = T.Vector3;
const smooth = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; };
const ridge = (x, y, z) => (1 - Math.abs(noise3(x, y, z))) * 0.6 + (1 - Math.abs(noise3(x * 2.1 + 7, y * 2.1, z * 2.1))) * 0.3;
function prep(o) {
  const rot = o.rot || [0, 0, 0], q = new T.Quaternion().setFromEuler(new T.Euler(...rot)), sc = o.t === 's' || o.t === 'r' ? o.sc || [1, 1, 1] : [1, 1, 1], p = o.p || [0, 0, 0];
  const m = new T.Matrix4().makeRotationFromQuaternion(q).transpose().elements, d = Object.assign({}, o, { q, p, sc, m });
  if (o.t === 'c') { d.rr = Math.min(Math.max(o.a, o.b) * 0.3, o.h * 0.4, 0.07); d.a = Math.max(0.001, o.a - d.rr); d.b = Math.max(0.001, o.b - d.rr); d.hh = o.h / 2 - d.rr; d.ra = Math.max(o.a, o.b); d.th = Math.min(d.ra, Math.max(0.03, o.h / 2)); d.R0 = Math.hypot(d.ra, o.h / 2); }
  if (o.t === 's' || o.t === 'r') { d.th = o.r * Math.min(...sc); d.R0 = o.r * Math.max(...sc) * 1.15; } if (o.t === 'b') { d.th = Math.min(o.w, o.h, o.d) / 2; d.R0 = Math.hypot(o.w, o.h, o.d) / 2; } if (o.t === 't') { d.th = o.r; d.R0 = o.R + o.r; }
  return d;
}
function sd(o, X, Y, Z) {
  X -= o.p[0]; Y -= o.p[1]; Z -= o.p[2]; const m = o.m, x = m[0] * X + m[4] * Y + m[8] * Z, y = m[1] * X + m[5] * Y + m[9] * Z, z = m[2] * X + m[6] * Y + m[10] * Z;
  if (o.t === 's' || o.t === 'r') {
    const a = o.r * o.sc[0], b = o.r * o.sc[1], c = o.r * o.sc[2], k0 = Math.hypot(x / a, y / b, z / c), k1 = Math.hypot(x / a / a, y / b / b, z / c / c); let d = k1 < 1e-6 ? -Math.min(a, b, c) : k0 * (k0 - 1) / k1;
    if (o.t === 'r' && d < o.r) { const f = 1.5 / o.r; d -= (ridge(X * f + o.p[0] * 9, Y * f, Z * f + o.p[2] * 5) - 0.55) * o.r * 0.42; } return d;
  }
  if (o.t === 'b') { const r = o.rad, a = Math.abs(x) - o.w / 2 + r, b = Math.abs(y) - o.h / 2 + r, c = Math.abs(z) - o.d / 2 + r; return Math.hypot(Math.max(a, 0), Math.max(b, 0), Math.max(c, 0)) + Math.min(Math.max(a, b, c), 0) - r; }
  if (o.t === 't') { let a = Math.atan2(y, x); if (a < 0) a += 6.28319; if (a > o.arc) a = a - o.arc < 6.28319 - a ? o.arc : 0; return Math.hypot(x - Math.cos(a) * o.R, y - Math.sin(a) * o.R, z) - o.r; }
  const qx = Math.hypot(x, z), r1 = o.b, r2 = o.a, h = o.hh, k2x = r2 - r1, k2y = 2 * h, cax = qx - Math.min(qx, y < 0 ? r1 : r2), cay = Math.abs(y) - h, t = Math.max(0, Math.min(1, ((r2 - qx) * k2x + (h - y) * k2y) / (k2x * k2x + k2y * k2y))), cbx = qx - r2 + k2x * t, cby = y - h + k2y * t;
  return (cbx < 0 && cay < 0 ? -1 : 1) * Math.sqrt(Math.min(cax * cax + cay * cay, cbx * cbx + cby * cby)) - o.rr;
}
// Naive Surface Nets, danach Punkte exakt auf die Fläche gezogen
function nets(f, lo, hi, c) {
  const n = [0, 1, 2].map(i => Math.ceil((hi[i] - lo[i]) / c) + 3), g = new Float32Array(n[0] * n[1] * n[2]), I = (i, j, k) => i + n[0] * (j + n[1] * k), P = [], X = [], id = new Int32Array(g.length).fill(-1), at = (i, a) => lo[a] + (i - 1) * c;
  for (let k = 0; k < n[2]; k++) for (let j = 0; j < n[1]; j++) for (let i = 0; i < n[0]; i++) g[I(i, j, k)] = f(at(i, 0), at(j, 1), at(k, 2));
  const E = []; for (let a = 0; a < 8; a++) for (const b of [1, 2, 4]) if (!(a & b)) E.push([a, a | b]);
  for (let k = 0; k < n[2] - 1; k++) for (let j = 0; j < n[1] - 1; j++) for (let i = 0; i < n[0] - 1; i++) {
    const v = []; let s = 0; for (let q = 0; q < 8; q++) { v[q] = g[I(i + (q & 1), j + (q >> 1 & 1), k + (q >> 2))]; if (v[q] < 0) s |= 1 << q; } if (!s || s === 255) continue;
    let x = 0, y = 0, z = 0, m = 0; for (const [a, b] of E) if ((v[a] < 0) !== (v[b] < 0)) { const t = v[a] / (v[a] - v[b]); x += (a & 1) + t * ((b & 1) - (a & 1)); y += (a >> 1 & 1) + t * ((b >> 1 & 1) - (a >> 1 & 1)); z += (a >> 2) + t * ((b >> 2) - (a >> 2)); m++; }
    id[I(i, j, k)] = P.length / 3; P.push(at(i, 0) + x / m * c, at(j, 1) + y / m * c, at(k, 2) + z / m * c);
  }
  const quad = (a, b, d, e, fl) => { if (a < 0 || b < 0 || d < 0 || e < 0) return; fl ? X.push(a, b, d, a, d, e) : X.push(a, d, b, a, e, d); };
  for (let k = 1; k < n[2] - 1; k++) for (let j = 1; j < n[1] - 1; j++) for (let i = 1; i < n[0] - 1; i++) {
    const s = g[I(i, j, k)] < 0; if (s !== g[I(i + 1, j, k)] < 0) quad(id[I(i, j - 1, k - 1)], id[I(i, j, k - 1)], id[I(i, j, k)], id[I(i, j - 1, k)], s);
    if (s !== g[I(i, j + 1, k)] < 0) quad(id[I(i - 1, j, k - 1)], id[I(i - 1, j, k)], id[I(i, j, k)], id[I(i, j, k - 1)], s);
    if (s !== g[I(i, j, k + 1)] < 0) quad(id[I(i - 1, j - 1, k)], id[I(i, j - 1, k)], id[I(i, j, k)], id[I(i - 1, j, k)], s);
  }
  return { P, X };
}
const chunks = []; let off = 0; const put = a => { const b = Buffer.from(a.buffer, a.byteOffset, a.byteLength), pad = (4 - b.length % 4) % 4, o = off; chunks.push(b, Buffer.alloc(pad)); off += b.length + pad; return o; };
const pal = [], meta = {}; let tris = 0;
const LIMIT = { u_bats: 4200, u_imps: 5200, u_archers: 8000, t_side: 20000, t_king: 26000, t_ruin: 5000, wm: 3000 };
const count = def => Object.values(def).reduce((s, d) => s + d.tri, 0);
function bake(key, src, detail) {
  const max = LIMIT[key] || (key[0] === 'u' ? 12000 : key[0] === 'p' ? 900 : 2200);
  for (let i = 0; i < 5; i++) { const o = off, c = chunks.length, t = tris, n = build(key, src, detail); if (n <= max * 1.1 || i === 4) return console.log(key, n); off = o; chunks.length = c; tris = t; detail *= Math.sqrt(n / max); }
}
function build(key, def, detail) {
  def = typeof def === 'function' ? def() : def; if (Array.isArray(def)) def = { body: { at: [0, 0, 0], m: def } }; const out = meta[key] = {}, all = [];
  for (const n in def) { def[n].o = def[n].m.flat(4).filter(Boolean).map(prep); for (const o of def[n].o) all.push([o, def[n].at]); }
  const full = (x, y, z) => { let d = 9; for (const [o, a] of all) { const X = x - a[0] - o.p[0], Y = y - a[1] - o.p[1], Z = z - a[2] - o.p[2]; if (Math.hypot(X, Y, Z) - o.R0 > d) continue; d = Math.min(d, sd(o, x - a[0], y - a[1], z - a[2])); } return d; };
  for (const n in def) {
    const os = def[n].o, at = def[n].at, pos = [], nor = [], col = [], ao = [], idx = [];
    // gleiche Farbe + Berührung = eine Gruppe
    const g = os.map((_, i) => i), find = i => g[i] === i ? i : (g[i] = find(g[i]));
    os.forEach((a, i) => os.forEach((b, j) => { if (j > i && a.c === b.c) { const s = 24; let hit = false; for (let k = 0; k <= s && !hit; k++) { const t = k / s, x = a.p[0] + (b.p[0] - a.p[0]) * t, y = a.p[1] + (b.p[1] - a.p[1]) * t, z = a.p[2] + (b.p[2] - a.p[2]) * t; if (sd(a, x, y, z) < 0.01 && sd(b, x, y, z) < 0.01) hit = true; } if (hit) g[find(i)] = find(j); } }));
    const groups = {}; os.forEach((o, i) => (groups[find(i)] = groups[find(i)] || []).push(o));
    for (const G of Object.values(groups)) {
      const th = Math.min(...G.map(o => o.th)), k = G.length > 1 ? Math.max(0.03, Math.min(0.2, th * 0.7)) : 1e-4; const f = (x, y, z) => { let d = sd(G[0], x, y, z); for (let i = 1; i < G.length; i++) d = smooth(d, sd(G[i], x, y, z), k); return d; };
      const lo = [9, 9, 9], hi = [-9, -9, -9]; for (const o of G) for (let i = 0; i < 3; i++) { const e = new V(), r = o.R0 + 0.03; if (o.t === 's' || o.t === 'r') { lo[i] = Math.min(lo[i], o.p[i] - r); hi[i] = Math.max(hi[i], o.p[i] + r); } else { const h = o.t === 'b' ? [o.w / 2, o.h / 2, o.d / 2] : o.t === 't' ? [o.R + o.r, o.R + o.r, o.r] : [o.ra, o.h / 2, o.ra]; const m = o.m, ex = Math.abs(m[i * 4]) * h[0] + Math.abs(m[i * 4 + 1]) * h[1] + Math.abs(m[i * 4 + 2]) * h[2] + 0.03; lo[i] = Math.min(lo[i], o.p[i] - ex); hi[i] = Math.max(hi[i], o.p[i] + ex); } }
      const dim = Math.max(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]), c = Math.max(dim / 70, Math.min(th * 0.42, dim / 15, 0.065)) * detail > th * 0.9 ? Math.max(th * 0.9, dim / 90) : Math.max(dim / 70, Math.min(th * 0.42, dim / 15, 0.065)) * detail; const { P, X } = nets(f, lo, hi, c), base = pos.length / 3, e = 0.004; let ci = pal.indexOf(G[0].c); if (ci < 0) ci = pal.push(G[0].c) - 1;
      const dead = [];
      for (let i = 0; i < P.length; i += 3) {
        let [x, y, z] = [P[i], P[i + 1], P[i + 2]], nx, ny, nz; for (let q = 0; q < 3; q++) { nx = f(x + e, y, z) - f(x - e, y, z); ny = f(x, y + e, z) - f(x, y - e, z); nz = f(x, y, z + e) - f(x, y, z - e); const l = Math.hypot(nx, ny, nz) || 1; nx /= l; ny /= l; nz /= l; if (q < 2) { const d = Math.max(-c, Math.min(c, f(x, y, z))); x -= nx * d; y -= ny * d; z -= nz * d; } }
        let o = 0; for (let q = 1; q <= 4; q++) { const h = 0.07 * q; o += Math.max(0, h - full(x + at[0] + nx * h, y + at[1] + ny * h, z + at[2] + nz * h)) / h * [0, 0.34, 0.28, 0.22, 0.16][q]; }
        let ins = false; for (const p of os) if (!G.includes(p) && sd(p, x, y, z) < -0.03) { ins = true; break; } dead.push(ins);
        pos.push(x, y, z); nor.push(nx, ny, nz); col.push(ci); ao.push(Math.max(0.18, 1 - o * 0.95));
      }
      for (let i = 0; i < X.length; i += 3) if (!(dead[X[i]] && dead[X[i + 1]] && dead[X[i + 2]])) idx.push(X[i] + base, X[i + 1] + base, X[i + 2] + base);
    }
    // unbenutzte Punkte entfernen
    const map = new Int32Array(col.length).fill(-1); let N = 0; for (const i of idx) if (map[i] < 0) map[i] = N++; const p2 = new Int16Array(N * 3), n2 = new Int8Array(N * 4), q = 6000;
    map.forEach((m, i) => { if (m < 0) return; for (let a = 0; a < 3; a++) { p2[m * 3 + a] = Math.round(pos[i * 3 + a] * q); n2[m * 4 + a] = Math.round(nor[i * 3 + a] * 127); } });
    const c2 = new Uint8Array(N * 2); map.forEach((m, i) => { if (m >= 0) { c2[m * 2] = col[i]; c2[m * 2 + 1] = Math.round(ao[i] * 255); } }); const ix = N > 65535 ? new Uint32Array(idx.map(i => map[i])) : new Uint16Array(idx.map(i => map[i]));
    tris += idx.length / 3; out[n] = { at, n: N, p: put(p2), o: put(n2), c: put(c2), i: put(ix), k: idx.length }; def[n].tri = idx.length / 3;
  }
  return Math.round(count(def));
}
for (const k in SHAPES.M) bake('u_' + k, SHAPES.M[k], 1.15); for (const k in SHAPES.TW) bake('t_' + k, SHAPES.TW[k], 1.1); for (const k in SHAPES.PR) bake('p_' + k, SHAPES.PR[k], 1.3); for (const k in SHAPES.DECO) bake('d_' + k, SHAPES.DECO[k], 1.4); bake('wm', SHAPES.wingsMod, 1.3);
fs.writeFileSync(__dirname + '/../js/meshes.js', '// Erzeugt von tools/bake.js, nicht von Hand ändern.\nKF.MESH=' + JSON.stringify({ pal, meta }) + ';\nKF.MESH.b64="' + Buffer.concat(chunks).toString('base64') + '";\n'); console.log('gesamt', tris, (off / 1e6).toFixed(1) + ' MB');
