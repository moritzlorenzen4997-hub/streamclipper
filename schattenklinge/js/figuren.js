// Echte Köpfe, Hände, Tiere und aufgenommene Bewegungen (Microsoft Rocketbox, MIT-Lizenz)
import { THREE as T, clamp, lerp, sstep, damp, patch } from './core.js';
import DL from './d-leute.js';
import DT from './d-tiere.js';
import DM from './d-moves.js';
const dec = (s, A) => { const b = atob(s), u = new Uint8Array(b.length); for (let i = 0; i < b.length; i++) u[i] = b.charCodeAt(i); return new A(u.buffer); };
const L = new T.TextureLoader(), TC = {};
const tex = (n, srgb = 1) => TC[n] || (TC[n] = (() => { const t = L.load('img/p/' + n); if (srgb) t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4; return t; })());
function geom(d, nb, dy = 0, dx = 0) {
  const g = new T.BufferGeometry(), p = dec(d.p, Int16Array), P = new Float32Array(p.length), N = new Float32Array(p.length), n = dec(d.n, Int8Array), u = dec(d.u, Uint16Array), U = new Float32Array(u.length), s = dec(d.s, Uint8Array), w = dec(d.w, Uint8Array), S = new Uint16Array(d.v * 4), W = new Float32Array(d.v * 4);
  for (let i = 0; i < p.length; i++) { P[i] = p[i] / 10000 + (i % 3 === 1 ? dy : i % 3 === 0 ? dx : 0); N[i] = n[i] / 127; } for (let i = 0; i < u.length; i++) U[i] = u[i] / 65535;
  for (let i = 0; i < d.v; i++) for (let j = 0; j < nb; j++) { S[i * 4 + j] = s[i * nb + j]; W[i * 4 + j] = w[i * nb + j] / 255; }
  g.setAttribute('position', new T.BufferAttribute(P, 3)); g.setAttribute('normal', new T.BufferAttribute(N, 3)); g.setAttribute('uv', new T.BufferAttribute(U, 2)); g.setAttribute('skinIndex', new T.BufferAttribute(S, 4)); g.setAttribute('skinWeight', new T.BufferAttribute(W, 4)); g.setAttribute('color', new T.BufferAttribute(new Float32Array(d.v * 3).fill(1), 3)); g.setIndex(new T.BufferAttribute(dec(d.i, Uint16Array), 1)); return g;
}
const GC = {}, geo = (k, f) => { if (!GC[k]) { GC[k] = f(); GC[k].userData.s = 1; } return GC[k]; };
export const headGeo = k => geo('h' + k, () => geom(DL[k].h, 3, 1.58));
const MC = {};
const SKIN = 'totalEmissiveRadiance+=diffuseColor.rgb*vec3(.09,.03,.015)*uSunCol*.3;';
// Haare ergrauen lassen: Gesichtsfläche der Textur bleibt unberührt
const GREY = '{vec2 q=(vMapUv-vec2(.5,.66))*vec2(1.,1.15);float h=smoothstep(.17,.23,length(q))*smoothstep(.62,.7,vMapUv.y+abs(q.x)*.25);float l=dot(diffuseColor.rgb,vec3(.33));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.95,.93,.9)*(l*.8+.16),h*.85);}';
function headMat(k, grey) { const id = k + (grey ? 'g' : ''); return MC[id] || (MC[id] = patch(new T.MeshStandardMaterial({ map: tex(k + '.jpg'), normalMap: tex(k + 'n.jpg', 0), normalScale: new T.Vector2(1, 1), roughness: .58, vertexColors: true }), { key: 'kopf' + (grey ? 'g' : ''), moving: 1, emis: SKIN, color: grey ? GREY : '' })); }
function hairMat(k, grey) { const id = 'o' + k + (grey ? 'g' : ''); return MC[id] || (MC[id] = patch(new T.MeshStandardMaterial({ map: tex(k + 'o.webp'), alphaTest: .4, side: T.DoubleSide, roughness: .7, vertexColors: true }), { key: 'haar' + (grey ? 'g' : ''), moving: 1, color: grey ? 'diffuseColor.rgb=vec3(.95,.93,.9)*(dot(diffuseColor.rgb,vec3(.33))*.8+.16);' : '' })); }
function handMat(g, tone) { const id = 'hd' + g + tone; if (!MC[id]) { MC[id] = patch(new T.MeshStandardMaterial({ map: tex('hand-' + g + '.jpg'), roughness: .6, vertexColors: true }), { key: 'hd', moving: 1, emis: SKIN }); MC[id].color.set(tone); } return MC[id]; }
const part = (rig, g, m, ghost) => { const me = new T.SkinnedMesh(g, ghost || m); me.bind(rig.sk, new T.Matrix4()); me.castShadow = me.receiveShadow = !ghost; me.frustumCulled = false; rig.root.add(me); rig.meshes.push(me); return me; };
const TONE = { m1: 0xffffff, m3: 0xf0c8a8, m4: 0xf4dcc0, m6: 0x7a5444, m9: 0xf4d0c0, m10: 0xc89880, k1: 0xfff0e8, k2: 0x6a4a3c };
export function addHead(rig, k, o = {}) { part(rig, headGeo(k), headMat(k, o.grey), rig.gm); if (DL[k].o && !o.bald) part(rig, geo('o' + k, () => geom(DL[k].o, 3, 1.58)), hairMat(k, o.grey), rig.gm); rig.face = 1; }
// Hände hängen an Knochen 7 (links) und 10 (rechts); grip: Faust um einen Griff
export function addHands(rig, k, o = {}) { const g = k[0] === 'm' ? 'm' : 'f'; for (const s of ['L', 'R']) { const gr = o.grip === s || o.grip === 'LR' ? 'g' : 'r', b = s === 'L' ? 7 : 10; part(rig, geo('hd' + g + s + gr, () => { const q = geom(DL[`hand_${g}_${s}_${gr}`], 1, .86, s === 'L' ? .2 : -.2); q.attributes.skinIndex.array.fill(0); for (let i = 0; i < q.attributes.skinIndex.count; i++) q.attributes.skinIndex.setX(i, b); return q; }), o.mat || handMat(g, o.tone || TONE[k] || 0xffffff), rig.gm); } }
const MEN = ['m1', 'm2', 'm4', 'm5', 'm6', 'm7', 'm8', 'm9', 'm11'], FEM = ['f1', 'f2', 'f3', 'f4', 'f5', 'f6', 'f7', 'f8'];
export function pickHead(o) { const s = o.seed || 0; if (o.kopf) return o.kopf; if (o.child) return o.fem ? (s % 2 ? 'k4' : 'k3') : (s % 2 ? 'k1' : 'k2'); if (o.fem) return FEM[s % 8]; if (o.beard) return s % 2 ? 'm3' : 'm10'; return MEN[s % 9]; }

// ── Bewegungen ──
const CL = {}; const q0 = new T.Quaternion(), q1 = new T.Quaternion(), eu = new T.Euler();
function clip(k) { if (CL[k]) return CL[k]; const d = DM[k], q = dec(d.q, Int16Array), y = dec(d.y, Int16Array), Q = new Float32Array(q.length); for (let i = 0; i < q.length; i++) Q[i] = q[i] / 32767; const c = CL[k] = { n: d.n, d: d.d, v: d.v, Q, y, off: 0 }; if (d.v) { let m = 9; for (let i = 0; i < c.n; i++) { q0.fromArray(Q, (i * 17 + 11) * 4); eu.setFromQuaternion(q0); if (eu.x < m) { m = eu.x; c.off = i / c.n; } } } return c; }
function sample(c, u, out) { u = ((u % 1) + 1) % 1 * c.n; const a = Math.floor(u) % c.n, b = (a + 1) % c.n, t = u - Math.floor(u); for (let i = 0; i < 17; i++) T.Quaternion.slerpFlat(out.q, i * 4, c.Q, (a * 17 + i) * 4, c.Q, (b * 17 + i) * 4, t); out.y = lerp(c.y[a], c.y[b], t) / 10000; }
const buf = () => ({ q: new Float32Array(68), y: 0 }), A = buf(), B2 = buf();
function mix(a, b, t) { for (let i = 0; i < 17; i++) T.Quaternion.slerpFlat(a.q, i * 4, a.q, i * 4, b.q, i * 4, t); a.y = lerp(a.y, b.y, t); }
export function moveSet(o) { const f = o.fem, s = o.seed || 0; return { walk: o.gait || (f ? 'walkF' : 'walk'), run: f ? 'runF' : 'run', idle: o.idle || (f ? ['idleF1', 'idleF2'][s % 2] : ['idle1', 'idle2', 'idle3'][s % 3]), talk: o.talk || (f ? ['talkF1', 'talkF2'][s % 2] : ['talk1', 'talk2', 'talk3'][s % 3]), wave: f ? 'waveF' : 'wave', cheer: f ? 'cheerF' : 'cheer', laugh: 'laugh', work: f ? 'workF' : 'work', dance: 'dance', clap: 'clap' }; }
// Mischt die Aufnahme über die berechnete Haltung. Rückgabe: Hüfthöhe
export function mocap(rig, dt, sp, st, hy) {
  const M = rig.mo, S = rig.mst || (rig.mst = { k: null, u: Math.random(), w: 0, cur: buf(), old: buf(), x: 1, ph: Math.random(), init: 0 }), s = sp / rig.scale, loc = s > .15; let k = null;
  if (st === 'idle' || M[st] && !loc) k = loc ? 'geh' : st === 'idle' && rig.act && M[rig.act] ? rig.act : st;
  if (!k || rig.robe && 0) S.w = damp(S.w, 0, 16, dt); else {
    if (k !== S.k) { if (S.init) { S.old.q.set(S.cur.q); S.old.y = S.cur.y; S.x = 0; } S.k = k; if (k !== 'geh') S.u = k === 'idle' || k === 'talk' ? Math.random() : 0; }
    if (k === 'geh') { const a = clip(M.walk), b = clip(M.run), r = clamp((s - 1.9) / 1.3), v = lerp(a.v, b.v, r), d = lerp(a.d, b.d, r); S.ph += dt * s / v / d; sample(a, S.ph + a.off, A); if (r > .01) { sample(b, S.ph + b.off, B2); mix(A, B2, r); } }
    else { const c = clip(M[k]); S.u += dt / c.d; sample(c, S.u, A); }
    S.x = Math.min(1, S.x + dt / .28); if (S.x < 1) { const t = S.x * S.x * (3 - 2 * S.x); S.cur.q.set(S.old.q); S.cur.y = S.old.y; mix(S.cur, A, t); } else { S.cur.q.set(A.q); S.cur.y = A.y; } S.init = 1; S.w = damp(S.w, 1, 9, dt);
  }
  const w = S.w; if (w < .01) return hy; const ar = rig.armed ? (rig.s > 0 ? 5 : 8) : -9, hold = rig.hold && !loc;
  for (let i = 0; i < 17; i++) { let q = w; if (i >= ar && i < ar + 3) q *= loc ? .3 : .06; else if (hold) q *= i > 10 || i === 0 ? .12 : .75; if (rig.robe && i > 10) q *= .85; q1.fromArray(S.cur.q, i * 4); rig.bones[i].quaternion.slerp(q1, q); }
  return lerp(hy, S.cur.y, hold ? w * .2 : w);
}
export function faceAnim(rig, dt, talk) { const F = rig.fa || (rig.fa = { t: Math.random() * 3, j: 0, c: Math.random() * 9 }); F.t -= dt; F.c += dt; if (F.t < -.16) F.t = 1.5 + Math.random() * 4; rig.bones[18].rotation.x = F.t < 0 ? .42 * Math.sin((-F.t) / .16 * Math.PI) : 0; const o = talk ? Math.max(0, Math.sin(F.c * 11) * .5 + Math.sin(F.c * 17.3) * .35 + Math.sin(F.c * 2.1) * .35) * .17 : 0; F.j = damp(F.j, o, 22, dt); rig.bones[17].rotation.x = F.j; }

// ── Tiere ──
export class Beast {
  constructor(k, o = {}) {
    const d = DT[k]; this.k = k; this.root = new T.Group(); this.in = new T.Group(); this.root.add(this.in); this.n = {}; this.bones = d.b.map(b => { const q = new T.Bone(); this.n[b[0]] = q; return q; }); d.b.forEach((b, i) => { const p = b[1] < 0 ? [0, 0, 0, 0, 0] : d.b[b[1]]; this.bones[i].position.set(b[2] - p[2], b[3] - p[3], b[4] - p[4]); (b[1] < 0 ? this.in : this.bones[b[1]]).add(this.bones[i]); });
    this.root.updateMatrixWorld(true); this.sk = new T.Skeleton(this.bones); const id = 't' + k + (o.tint || ''), m = MC[id] || (MC[id] = patch(new T.MeshStandardMaterial({ map: tex(k + '.jpg'), vertexColors: true, roughness: .85, side: T.DoubleSide }), { key: 'tier' + (o.wolf ? 'w' : ''), moving: 1, color: o.wolf ? '{float l=dot(diffuseColor.rgb,vec3(.33));l=.1+pow(l,.75)*.62;diffuseColor.rgb=mix(vec3(l),diffuseColor.rgb,.18)*vec3(.92,.95,1.04);}' : '', emis: '{vec3 V=normalize(cameraPosition-vWPos);float f=pow(1.-max(dot(normalize(vNormal),normalize((viewMatrix*vec4(V,0.)).xyz)),0.),3.);totalEmissiveRadiance+=diffuseColor.rgb*skyAt(vec3(0,1,0))*f*.5;}' })); if (o.tint) m.color.set(o.tint);
    this.mesh = new T.SkinnedMesh(geo('t' + k, () => geom(d.m, 4)), m); this.mesh.bind(this.sk, new T.Matrix4()); this.mesh.castShadow = this.mesh.receiveShadow = true; this.mesh.frustumCulled = false; this.in.add(this.mesh); this.meshes = [this.mesh]; this.scale = o.scale || 1; this.root.scale.setScalar(this.scale); this.bird = !!DT[k].b.find(b => /Toe0|Mouth/.test(b[0])) && /huhn|hahn|gans/.test(k); this.h = this.n.L_Thigh ? DT[k].b.find(b => b[0] === 'L_Thigh')[3] : .5; this.ph = Math.random() * 6; this.c = Math.random() * 20; this.r = {}; this.gr = 0; this.root.traverse(o => o.isBone && (o.userData.y = o.position.y));
    if (o.wolf) { const e = new T.Mesh(new T.SphereGeometry(.012, 6, 5), new T.MeshBasicMaterial({ color: new T.Color(4, 2.2, .3) })); const hd = d.b.find(b => b[0] === 'Head'); for (const s of [-1, 1]) { const q = e.clone(); q.position.set(s * .038, .035, .075); this.n.Head.add(q); } }
  }
  rot(b, x, y = 0, z = 0) { const n = this.n[b]; if (n) { const k = this.f; n.rotation.x += (x - n.rotation.x) * k; n.rotation.y += (y - n.rotation.y) * k; n.rotation.z += (z - n.rotation.z) * k; } }
  // st: idle, graze, attack, hit, die, howl
  pose(dt, sp, st = 'idle', k = 0) {
    this.c += dt; const c = this.c, s = sp / this.scale, H = this.h, stride = H * (this.bird ? 1.5 : 2.6), mv = clamp(s / (H * 1.2)), run = clamp((s / H - 4) / 5); this.ph += dt * s / stride * Math.PI * (1 - run * .35); this.f = 1 - Math.exp(-(st === 'attack' ? 30 : 16) * dt); const p = this.ph, a = (.42 + run * .35) * mv;
    if (this.bird) { for (const [n, q] of [['L', p], ['R', p + Math.PI]]) { this.rot(n + '_Thigh', -Math.sin(q) * a * 1.1); this.rot(n + '_Calf', Math.max(0, Math.cos(q)) * .5 * mv); this.rot(n + '_Foot', Math.max(0, Math.cos(q)) * -.5 * mv + Math.sin(q) * a * .5); } const pk = st === 'graze' ? Math.max(0, Math.sin(c * 5.3)) * .35 + .75 : 0, bob = Math.sin(p * 2) * .22 * mv, fl = st === 'fly' ? Math.sin(c * 45) * 1.1 : 0; this.rot('Neck', pk + bob); this.rot('Neck1', pk * .6 - bob * .5); this.rot('Neck2', pk * .3 - bob * .5); this.rot('Head', -.2 * pk, Math.sin(c * .7) * .4 * (1 - mv)); this.rot('Spine', pk * .35); for (const z of [-1, 1]) { const n = z > 0 ? 'L' : 'R'; this.rot(n + '_UpperArm', 0, 0, z * Math.abs(fl) * 1.2); } this.in.position.y = Math.abs(Math.sin(p)) * .012 * mv; return; }
    const gal = run > .5, off = gal ? [0, .5, Math.PI + .3, Math.PI + .8] : [0, Math.PI, Math.PI * .95, -.15]; [['L', 'UpperArm', 'Forearm', 'Hand', off[0]], ['R', 'UpperArm', 'Forearm', 'Hand', off[1]], ['L', 'Thigh', 'Calf', 'Foot', off[2]], ['R', 'Thigh', 'Calf', 'Foot', off[3]]].forEach(([n, u, l, h, o], i) => { const q = p + o, li = Math.max(0, Math.cos(q)) * mv; this.rot(n + '_' + u, -Math.sin(q) * a - li * .15); if (i < 2) { this.rot(n + '_' + l, li * (.7 + run * .5)); this.rot(n + '_' + h, li * .7 - Math.sin(q) * -.1 * mv); } else { this.rot(n + '_' + l, li * (.6 + run * .3)); this.rot(n + '_' + h, -li * .55); } });
    this.gr = damp(this.gr, st === 'graze' ? 1 : 0, 2, dt); const g = this.gr, ch = Math.sin(c * 6) * .03 * g, tail = Math.sin(c * (st === 'wag' ? 13 : 2.3)) * (st === 'wag' ? .5 : .16); let nk = g * (this.k === 'schwein' ? .16 : .42) + Math.sin(c * 1.3) * .02 + Math.sin(p * 2) * .05 * mv, hd = g * -.1 + ch, sy = 0, yy = Math.sin(c * .4) * .22 * (1 - g) * (1 - mv), sx = gal ? Math.sin(p) * .14 * run : 0, up = 0;
    if (st === 'attack') { const w = sstep(0, .35, k) * (1 - sstep(.35, .5, k)), hi = sstep(.35, .5, k) * (1 - sstep(.7, 1, k)); nk = -.25 * w + .1 * hi; hd = -.5 * w + .3 * hi; sx = -.25 * w - .3 * hi; up = .18 * hi; this.rot('L_UpperArm', -1.2 * hi); this.rot('R_UpperArm', -1.0 * hi); this.rot('L_Thigh', .6 * hi - .4 * w); this.rot('R_Thigh', .6 * hi - .4 * w); this.rot('Xtra_Mouth', .5 * w); }
    else if (st === 'hit') { const h = Math.sin(k * Math.PI); sx = .2 * h; hd = .4 * h; yy = .6 * h; } else if (st === 'howl') { nk = -.45; hd = -.5; }
    this.rot('Spine', sx, 0, 0); this.rot('Spine1', -sx * .6, yy * .3); this.rot('Neck', nk, yy * .5); this.rot('Neck1', nk * .8, yy * .5); this.rot('Neck2', nk * .4, yy * .3); this.rot('Head', hd, yy * .4); for (let i = 0; i < 4; i++) this.rot('Tail' + (i || ''), st === 'attack' ? .5 : gal ? .35 : 0, tail * .5, tail);
    const die = st === 'die' ? sstep(0, .6, k) : 0; this.in.rotation.z = die * 1.5; this.in.position.y = up * H + Math.abs(Math.sin(p)) * H * .05 * mv * (1 + run) + die * .12 * H - g * H * .02;
  }
}

// Alle Bilder vor dem Start laden, damit nie eine Figur ohne Haut dasteht
export async function loadFiguren(on) { const L2 = new T.TextureLoader(), J = []; for (const k in DL) if (DL[k].h) { J.push([k + '.jpg', 1], [k + 'n.jpg', 0]); if (DL[k].o) J.push([k + 'o.webp', 1]); } J.push(['hand-m.jpg', 1], ['hand-f.jpg', 1]); for (const k in DT) J.push([k + '.jpg', 1]); let n = 0; await Promise.all(J.map(([f, c]) => new Promise(ok => { const done = () => { on && on(++n / J.length); ok(); }; const t = L2.load('img/p/' + f, done, undefined, done); if (c) t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4; TC[f] = t; }))); }
