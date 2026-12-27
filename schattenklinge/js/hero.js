// Der Wanderer: nach dem Titelbild gebaut. Stoffe, Gesicht, Tasche und Flicken stammen als Ausschnitte aus dem Bild.
import { THREE as T, clamp, lerp, sstep, patch, rng } from './core.js';
import { P, mtx } from './build.js';
import { headGeo, addHands, moveSet } from './figuren.js';
import { CM, cmats, Parts, Rig, Cape, loft, makeSword, two, wTorso, wArm, wLeg, wSkirt, wB } from './chars.js';
const TX = {}, I = () => new T.Matrix4(), TAU = Math.PI * 2;

export async function loadHero() {
  const L = new T.TextureLoader(), get = n => new Promise((ok, no) => L.load(`img/h-${n}.jpg`, ok, undefined, no));
  await Promise.all(['moos', 'hose', 'leder', 'schuh', 'schaerpe', 'teile'].map(async n => { const t = TX[n] = await get(n); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4; if (n !== 'teile') t.wrapS = t.wrapT = T.MirroredRepeatWrapping; }));
}
// Stoff mit gerissenem Saum. uv in Metern: x entlang des Saums, y Abstand zum Saum
const RAG = `
float hh(float x){return fract(sin(x*127.1)*43758.5453);}
float saum(vec2 k,float R){
  float z=fract(k.x*7.3+vn(vec2(k.x*3.1,4.))),r=R*(.12+.9*pow(vn(vec2(k.x*9.,1.7)),2.)+.45*abs(z-.5)+.16*vn(vec2(k.x*85.,2.)));
  float id=floor(k.x*8.+.6*vn(vec2(k.x*5.,9.))),c=fract(k.x*8.+.6*vn(vec2(k.x*5.,9.)))-.5,L=R*(.5+1.9*hh(id));
  float s=step(abs(c+.12*sin(k.y*60.+id)),.13*(1.-k.y/L))*step(k.y,L);
  float f=k.x*170.,th=step(fract(f),.3)*step(r-R*.28*hh(floor(f)),k.y);
  return max(step(r,k.y)*(1.-s),th*(1.-s*.7));}
vec4 flick(sampler2D t,vec2 k,vec2 c,vec2 h,float a,vec4 q){vec2 d=k-c;float cs=cos(a),sn=sin(a);d=mat2(cs,sn,-sn,cs)*d/h;float m=max(abs(d.x),abs(d.y));if(m>1.)return vec4(0);return vec4(texture2D(t,q.xy+q.zw*(d*.5+.5)).rgb,smoothstep(1.,.82,m));}
`;
const Rred = 'vec4(.752,.505,.246,.49)', Rgrau = 'vec4(.525,.02,.135,.42)', Rhos = 'vec4(.67,.01,.158,.48)';
function rag(tex, key, tile, R, gain, extra = '') {
  const b = TX[tex].clone(); b.repeat.set(tile, tile); b.needsUpdate = true;
  return patch(new T.MeshStandardMaterial({ map: TX[tex], bumpMap: b, bumpScale: 2.2, vertexColors: true, roughness: .96, side: T.DoubleSide }), { key: 'rag' + key, moving: 1, uniforms: { tTeile: { value: TX.teile } }, fpars: 'uniform sampler2D tTeile;' + RAG,
    map: `{vec2 k=vMapUv;if(saum(k,${R.toFixed(3)})<.5)discard;vec3 t=texture2D(map,k*${tile.toFixed(2)}).rgb;vec3 t2=texture2D(map,k.yx*${(tile * .37).toFixed(2)}+.3).rgb;float l=dot(t2,vec3(.33))/.022;t*=mix(.85,1.12,clamp(l*.5,0.,1.));
      float n=vf(k*6.+3.),m=vf(k*21.);${key.startsWith('m') ? 't=mix(t,dot(t,vec3(.4))*vec3(1.2,1.22,.5),smoothstep(.48,.75,n*.6+m*.4)*.6);t=mix(t,t*vec3(1.15,.86,.7),smoothstep(.55,.3,n)*.7);' : ''}
      t*=${gain.toFixed(2)}*(.55+.45*smoothstep(0.,.12,k.y));${extra}diffuseColor.rgb*=t;if(!gl_FrontFacing)diffuseColor.rgb*=.3;}` });
}
function mats() {
  const pa = (c, h, a, q, g) => `{vec4 f=flick(tTeile,k,vec2(${c}),vec2(${h}),${a},${q});t=mix(t,f.rgb*${g},f.a);}`;
  CM.hMoos = rag('moos', 'm1', 4.4, .07, 4., pa('1.87,.36', '.08,.09', '.05', Rred, '3.') + pa('1.72,.17', '.07,.1', '-.1', Rgrau, '3.'));
  CM.hMoos2 = rag('moos', 'm2', 4.4, .1, 3.9); CM.hFetz = rag('hose', 'h', 4.4, .1, 3.4); CM.hSash = rag('schaerpe', 's', 3.2, .07, 2.7);
  CM.hCape = rag('moos', 'm3', 4.4, .13, 3.7, pa('.52,.62', '.08,.09', '.1', Rred, '3.') + pa('1.02,.5', '.085,.12', '-.12', Rgrau, '3.') + pa('.78,.27', '.075,.095', '.06', Rhos, '2.1'));
  const std = (k, tex, rep, gain, o = {}) => { const t = TX[tex].clone(); t.repeat.set(rep, rep); t.needsUpdate = true; CM[k] = patch(new T.MeshStandardMaterial({ map: t, bumpMap: t, bumpScale: 2, vertexColors: true, roughness: .92, ...o }), { key: 'hs', moving: 1 }); CM[k].color.setScalar(gain); };
  std('hHose', 'hose', 2.3, 3.9); std('hLeder', 'leder', 2.6, 3.4, { roughness: .44 }); std('hSchuh', 'schuh', 3, 3.6, { roughness: .8 }); std('hRolle', 'hose', 1.9, 1); CM.hRolle.color.setRGB(3.7, 4., 3.7); std('hHemd', 'hose', 1.6, 1); CM.hHemd.color.setRGB(8.5, 9., 8.); 
  const te = (k, g, o) => { CM[k] = patch(new T.MeshStandardMaterial({ map: TX.teile, vertexColors: true, ...o }), { key: 'ht', moving: 1 }); CM[k].color.setScalar(g); }; te('hTeil', 1, { roughness: .6, bumpMap: TX.teile, bumpScale: 3 }); te('hFace', 3.3, { roughness: .62 }); CM.hSash.color.setRGB(1, .6, .55); CM.hSchuh.color.setRGB(5., 4.5, 3.6); CM.hTeil.color.setRGB(4.1, 3.5, 3.);
}
const geo = (p, u, id) => { const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(p, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(u, 2)); g.setIndex(id); g.computeVertexNormals(); return g; };
const grid = (n, m, f) => { const p = [], u = [], id = []; for (let j = 0; j <= m; j++) for (let i = 0; i <= n; i++) { const q = f(i / n, j / m); p.push(q[0], q[1], q[2]); u.push(q[3], q[4]); if (i < n && j < m) { const a = j * (n + 1) + i; id.push(a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2); } } return geo(p, u, id); };
const tab = (R, d) => { let i = 0; while (i < R.length - 2 && R[i + 1][0] < d) i++; const a = R[i], b = R[i + 1], t = sstep(0, 1, clamp((d - a[0]) / (b[0] - a[0]))) * .35 + clamp((d - a[0]) / (b[0] - a[0])) * .65; return a.map((x, k) => lerp(x, b[k], t)); };
const MANT = [[0, .1, .105], [.035, .185, .15], [.09, .25, .185], [.18, .292, .214], [.34, .322, .236], [.6, .345, .262], [1, .37, .29]];
// Umhanglage: Länge und Öffnung hängen vom Winkel (0 = vorn, π/2 = linke Seite) ab
function drape(o) {
  const n = o.n || 96, m = o.m || 22, sd = o.seed || 0, prof = o.prof || MANT, sc = o.sc || 1;
  return grid(n, m, (u, v) => { let a = lerp(o.a0(0), o.a1(0), u); const L = o.len(a), d = v * L; a = lerp(o.a0(d), o.a1(d), u); const q = tab(prof, d), k = sstep(.03, .3, d); let f = 1 + (o.fold || .07) * k * (Math.sin(a * 6 + sd + Math.sin(d * 7 + sd)) * .55 + Math.sin(a * 13 + sd * 2 + d * 5) * .3 + Math.sin(a * 23 + sd * 3) * .15); f += .022 * Math.sin(d * 34 + Math.sin(a * 2 + sd) * 3) * (1 - k * .6) * sstep(0, .06, d);
    return [Math.sin(a) * q[1] * sc * f, o.top - d + .012 * Math.sin(a * 5 + sd) * k, Math.cos(a) * q[2] * sc * f - .008, a * .35, L - d]; });
}
// Stoffwulst rund um Hals oder Taille
const band = (y, rx, rz, h, d, o = {}) => grid(o.n || 60, 9, (u, v) => { const a = u * TAU, b = -v * TAU, s = o.s || 0, w = 1 + .28 * Math.sin(a * 3 + s) + .14 * Math.sin(a * 7 + s * 2), r = d * w * (1 + .22 * Math.sin(b * 3 + a * 4 + s)); return [Math.sin(a) * (rx + r * Math.cos(b)), y + (o.tz || 0) * Math.sin(a) + (o.tx || 0) * Math.cos(a) + h * w * Math.sin(b), (o.cz || 0) + Math.cos(a) * (rz + r * Math.cos(b)), a * .3, 3 + b * .03]; });
const strip = (x, y, z, w0, w1, L, sd) => grid(12, 16, (u, v) => { const w = lerp(w0, w1, v), s = u - .5; return [x + s * w + .02 * Math.sin(v * 4 + sd) * v, y - v * L, z + .016 * Math.sin(u * 13 + sd + v * 2) * (.4 + v) + .012 * v, u * .13 + sd, L * (1 - v)]; });
const tile = (w, h, bend, r) => grid(10, 8, (u, v) => [(u - .5) * w, (.5 - v) * h, bend * (1 - (2 * u - 1) ** 2) * (1 - .35 * (2 * v - 1) ** 2), r[0] + r[2] * u, r[1] + r[3] * (1 - v)]);

// Tiefe Kapuze: Bögen vom Gesichtsrand über den Scheitel in den Nacken
function hood(k) {
  const R = [[0, .176, .108, 1.757, 1.49, .55], [.07, .172, .122, 1.792, 1.485, .6], [.2, .135, .147, 1.858, 1.478, .5], [.36, .07, .165, 1.912, 1.47, .3], [.52, -.005, .167, 1.925, 1.468, .15], [.68, -.08, .15, 1.895, 1.47, .06], [.84, -.145, .108, 1.83, 1.485, 0], [.95, -.178, .055, 1.755, 1.52, 0], [1, -.182, .006, 1.7, 1.6, 0]];
  return grid(46, 26, (u, v) => { const q = tab(R, v), f = (.5 - u) * 2 * 2.5, s = Math.sin(f), c = Math.cos(f), C = 1.665, low = Math.max(0, -c) / .8; let x = s * q[2] * (1 + low * q[5]), y = c > 0 ? C + Math.pow(c, .8) * (q[3] - C) : C - low * (C - q[4]), z = q[1] + (1 - v) * .03 * Math.max(0, c) - low * .055 * (1 - v);
    const fo = (Math.sin(f * 4 + v * 5) * .5 + Math.sin(f * 9 + v * 11 + 1) * .3 + Math.sin(v * 21 + f * 2) * .25) * .0085 * sstep(0, .15, v) * sstep(1, .8, v); x += s * fo * 1.3; y += c * fo; y -= .006 * Math.exp(-((f) ** 2) * 60) * 0; if (v < .02) y += .006 * Math.sin(u * 61) + .004 * Math.sin(u * 143);
    if (k) { x *= .95; y = lerp(1.66, y, .945); z = lerp(-.005, z, .93); } return [x, y, z, f * .16 + 1, .1 + v * .5]; });
}
const foot = (p, mat, s, c, sole) => { const w = wB(s > 0 ? 13 : 16), x = s * .1; p.add(mat, loft([[0, .03, .022], [.03, .044, .05], [.09, .044, .062, 0, .006], [.15, .049, .05, 0, .01], [.2, .051, .042, 0, .011], [.25, .042, .034, 0, .01], [.285, .024, .022, 0, .004], [.296, .002, .002]].map(r => [-r[0], ...r.slice(1)]), { n: 18, wrink: .025, sub: 4 }), w, c, mtx(x, .056, -.078, -Math.PI / 2, 0, 0)); const g = new T.CylinderGeometry(1, 1, .016, 20); g.scale(.049, 1, .15); p.add('hLeder', g, w, sole, mtx(x, .009, .062)); p.add('hLeder', P.box(.07, .024, .07, 3), w, sole, mtx(x, .013, -.05)); };

// Gesicht: echte Kopfform, davor das Gesicht aus dem Bild gelegt; darüber Kapuzenschatten
function face(rig) {
  const g = headGeo('m1').clone(), q = g.attributes.position, u = g.attributes.uv, c = g.attributes.color, N = g.attributes.normal, Y = [[1.48, 203], [1.54, 196], [1.565, 187], [1.611, 155], [1.655, 136], [1.679, 123], [1.72, 118], [1.9, 117]];
  for (let i = 0; i < q.count; i++) { const x = q.getX(i), y = q.getY(i), z = q.getZ(i); let k = 0; while (k < Y.length - 2 && Y[k + 1][0] < y) k++; const py = lerp(Y[k][1], Y[k + 1][1], clamp((y - Y[k][0]) / (Y[k + 1][0] - Y[k][0]))), kq = sstep(125, 160, py), px = clamp(331 + x * (x < 0 ? 720 : 520), lerp(306, 281, kq), lerp(352, 357, kq)); u.setXY(i, (px - 262) / 110 * .5, 1 - (py - 108) / 100); const d = (1 - .93 * sstep(1.655, 1.685, y)) * (.25 + .75 * sstep(-.02, .05, z)) * (1 - .6 * sstep(1.56, 1.5, y)); c.setXYZ(i, d, d, d); }
  const m = new T.SkinnedMesh(g, CM.hFace); m.bind(rig.sk, new T.Matrix4()); m.castShadow = m.receiveShadow = true; m.frustumCulled = false; rig.root.add(m); rig.meshes.push(m);
}
export function makeHero(scene) {
  if (!CM.cloth) cmats(); mats(); const p = new Parts(), W = 0xffffff, SK = 0x6b4836;
  // Gesicht: planar aus dem Bild auf den Kopf gelegt, oberhalb der Nase im Kapuzenschatten
  p.add('skin', loft([[1.6, .038, .044, 0, -.012], [1.54, .044, .048, 0, -.004], [1.48, .062, .06], [1.44, .11, .085], [1.3, .13, .1, 0, .005]], { n: 18 }), (x, y) => two(2, 3, sstep(1.46, 1.54, y)), 0x4e3329);
  // Kapuze mit umgeschlagenem Rand
  const wH = (x, y) => two(2, 4, sstep(1.5, 1.62, y)); p.add('hMoos2', hood(0), wH, W); p.add('hMoos2', hood(1), wH, 0x0c0a08);
  // Geraffter Kragen
  const wC = (x, y) => two(2, 3, sstep(1.5, 1.58, y) * .5); p.add('hMoos2', band(1.545, .118, .11, .03, .026, { tx: -.03, tz: .008, s: 1 }), wC, W); p.add('hMoos2', band(1.515, .16, .135, .033, .03, { tx: -.045, tz: -.012, s: 3 }), wC, W); p.add('hMoos2', band(1.478, .2, .162, .034, .03, { tx: -.05, tz: .014, s: 5 }), wC, W);
  // Umhang: rechts lang, links kurz über der Schulter, vorn schräg geöffnet
  const wM = (x, y) => { const a = sstep(.16, .29, Math.abs(x)) * sstep(1.47, 1.2, y) * .7; return a > .01 ? two(2, x > 0 ? 5 : 8, a) : two(1, 2, sstep(1.0, 1.3, y)); };
  const side = (a, l, b, r) => { const s = Math.sin(a); return s > 0 ? lerp(b, l, s) : lerp(b, r, -s); };
  p.add('hMoos', drape({ top: 1.52, a0: d => .1 + d * 1.5, a1: d => 6.16 - d * 1.35, len: a => side(a, .36, .46, .7), seed: 1, fold: .085 }), wM, W);
  p.add('hMoos2', drape({ top: 1.5, a0: d => .35 + d * 1.6, a1: d => 5.95 - d * 1.5, len: a => side(a, .47, .7, .92), seed: 4, fold: .1, sc: .955 }), wM, 0xc9c0b0);
  p.add('hMoos2', drape({ top: 1.53, a0: d => .06 + d * 1.2, a1: d => 6.22 - d * 1.9, len: a => side(a, .2, .26, .27), seed: 7, fold: .06, sc: 1.05 }), wM, W);
  // Ringfibel
  { const w = wB(2), z = .208, y = 1.425, s = 0x5e5a5c; p.add('metal', new T.TorusGeometry(.03, .0065, 8, 28), w, s, mtx(.012, y, z, -.22)); p.add('metal', new T.TorusGeometry(.022, .0025, 6, 24), w, 0x55525a, mtx(.012, y, z + .004, -.22)); p.add('metal', P.cyl(.0045, .0015, .15, 6), w, 0xb5b0ac, mtx(.014, y - .062, z + .014, -.1)); for (const [a, l] of [[1.9, .04], [-1.8, .028]]) p.add('metal', P.cyl(.0008, .003, l, 5), w, 0xb5b0ac, mtx(.012 + Math.sin(-a) * -.045, y + Math.cos(a) * .04, z + .006, 0, 0, -a)); }
  // Offenes Hemd, dunkle Weste, Knöpfe
  p.add('hHemd', loft([[1.48, .1, .08, 0, 0, .6], [1.42, .158, .108, 0, 0, .34], [1.34, .166, .118, 0, 0, .16], [1.25, .158, .118, 0, 0, .02], [1.1, .15, .114, 0, 0, .0], [.95, .16, .122, 0, 0, 0]], { n: 32, open: 1, fold: .035, fq: 9, wrink: .02, sub: 5 }), wTorso, W);
  p.add('hHose', loft([[1.47, .13, .096, 0, 0, 1.1], [1.4, .176, .118, 0, 0, .85], [1.3, .183, .13, 0, 0, .62], [1.17, .166, .126, 0, 0, .46], [1.02, .17, .128, 0, 0, .34]], { n: 30, open: 1, wrink: .012 }), wTorso, 0x59657c); for (let i = 0; i < 5; i++) { const y = 1.35 - i * .055, x = -.062 + i * .004; p.add('metal', new T.SphereGeometry(.0095, 10, 6).scale(1, 1, .5), wTorso, 0x8f7448, mtx(x, y, .127 + (i > 0 && i < 4 ? .003 : 0))); }
  // Schärpe, Gürtel, hängende Enden
  for (const [y, tz, s] of [[1.075, .02, 1], [1.045, -.018, 3], [1.012, .012, 6]]) p.add('hSash', band(y, .16, .128, .024, .017, { tz, s }), wTorso, s === 3 ? 0xb8a8a8 : W); p.add('hSash', new T.SphereGeometry(.035, 12, 8).scale(1, 1.2, .7), wTorso, W, mtx(.115, 1.02, .118)); p.add('hSash', strip(.115, 1.02, .142, .045, .085, .56, 2), wSkirt, W); p.add('hSash', strip(.15, 1.01, .125, .04, .07, .44, 5), wSkirt, 0xc8b0b8); p.add('hSash', strip(.085, 1.0, .148, .035, .05, .33, 9), wSkirt, 0xd8c0c0);
  p.add('hLeder', loft([[.985, .182, .144], [.965, .187, .149], [.935, .187, .149], [.915, .183, .146]], { n: 26 }), wTorso, 0xb09080); { const f = mtx(.045, .95, .154); for (const [x, y, w, h] of [[-.024, 0, .006, .058], [.024, 0, .006, .058], [0, .027, .054, .006], [0, -.027, .054, .006], [.008, 0, .034, .004]]) p.add('metal', P.box(w, h, .007), wTorso, 0xa88a54, f.clone().multiply(mtx(x, y, 0))); }
  // Zerrissene Schöße über der Hose
  const SCH = [[0, .176, .14], [.12, .2, .16], [.3, .222, .172], [.6, .24, .185]]; p.add('hFetz', drape({ top: .955, prof: SCH, a0: () => .25, a1: () => 6.03, len: a => .3 + .1 * Math.sin(a * 3 + 1) + .07 * Math.sin(a * 7), seed: 2, fold: .1, m: 12 }), wSkirt, 0xd8c8b8); p.add('hFetz', drape({ top: .95, prof: SCH, a0: () => .7, a1: () => 5.6, len: a => .46 + .09 * Math.sin(a * 4), seed: 6, fold: .12, sc: .96, m: 12 }), wSkirt, 0x8d8078);
  // Brustriemen von der linken Schulter zur rechten Hüfte
  { const c = new T.CatmullRomCurve3([[.13, 1.44, .1], [.075, 1.33, .137], [0, 1.2, .148], [-.09, 1.07, .152], [-.165, .97, .095], [-.15, 1.05, -.1], [0, 1.25, -.14], [.12, 1.42, -.08]].map(q => new T.Vector3(...q)), true), n = 60; const g = grid(4, n, (u, v) => { const o = c.getPointAt(v), t = c.getTangentAt(v), out = new T.Vector3(o.x, 0, o.z).normalize(), s = new T.Vector3().crossVectors(t, out).normalize(); const k = (u - .5) * .052, e = u === 0 || u === 1 ? 0 : .006; return [o.x + s.x * k + out.x * e, o.y + s.y * k, o.z + s.z * k + out.z * e, u * .1, v * 3]; }); CM.hLeder.side = T.DoubleSide; p.add('hLeder', g, wTorso, 0xffe0c8); const f = mtx(-.028, 1.155, .16, 0, 0, .62); for (const [x, y, w, h] of [[-.033, 0, .007, .06], [.033, 0, .007, .06], [0, .03, .072, .007], [0, -.03, .072, .007], [0, 0, .006, .06]]) p.add('metal', P.box(w, h, .008), wTorso, 0xb0925a, f.clone().multiply(mtx(x, y, 0))); }
  // Ärmel in vielen Falten
  for (const s of [1, -1]) { const rows = []; for (let i = 0; i <= 26; i++) { const t = i / 26, y = lerp(1.475, .925, t), b = i % 2 ? 1 : .93 - .03 * Math.sin(i * 1.7), r = lerp(.074, .053, t) * b * (t < .06 ? .72 : 1) * (1 + .12 * Math.exp(-((t - .82) ** 2) * 90)); rows.push([y, r, r * 1.06, s * lerp(.178, .2, sstep(0, .1, t)) + .003 * Math.sin(i * 2.1), .003 * Math.cos(i * 1.3)]); } p.add('hHose', loft(rows, { n: 18, wrink: .05, seed: s * 2, sub: 2 }), wArm(s), 0xb9a3b4); p.add('hLeder', loft([[.96, .05, .054, s * .2], [.95, .053, .057, s * .2], [.9, .046, .05, s * .2], [.885, .042, .047, s * .2]], { n: 16 }), wArm(s), 0x7d6a80); }
  // Ausgebeulte Hose mit Flicken
  p.add('hHose', loft([[1.0, .15, .12], [.93, .172, .135], [.85, .178, .14], [.8, .15, .12]], { n: 20, wrink: .02 }), (x, y) => two(0, x > 0 ? 11 : 14, sstep(.95, .8, y) * .5), W);
  for (const s of [1, -1]) p.add('hHose', loft([[.93, .082, .11, s * .085], [.8, .102, .12, s * .098], [.68, .1, .115, s * .1], [.6, .11, .118, s * .1], [.53, .124, .13, s * .1, .006], [.475, .124, .128, s * .1, .006], [.44, .09, .094, s * .1]].concat(s > 0 ? [[.4, .086, .09, s * .1], [.34, .092, .096, s * .1, .004], [.29, .074, .078, s * .1], [.25, .084, .088, s * .1]] : []), { n: 24, wrink: .06, fold: .035, fq: 5, seed: s * 3, sub: 6 }), wLeg(s), s > 0 ? 0xd0c4bc : W); p.add('hFetz', drape({ top: .32, prof: [[0, .072, .076], [.05, .08, .084], [.16, .088, .092]], a0: () => 0, a1: () => TAU, len: () => .15, fold: .05, m: 8, n: 40 }).translate(.1, 0, 0), wLeg(1), 0xe8d8c8);
  p.add('hTeil', tile(.125, .15, .022, [.67, .01, .158, .48]), wLeg(-1), W, mtx(-.115, .7, .098, -.04, -.12, .03));
  // Rechts: hoher Stulpenstiefel mit Schnalle
  { const w = wLeg(-1), x = -.1, D = 0xe0ccc0; p.add('hLeder', loft([[.45, .07, .076, x], [.4, .073, .08, x], [.34, .067, .074, x, -.004], [.28, .071, .078, x, -.004], [.23, .061, .068, x, -.004], [.19, .065, .072, x], [.15, .054, .062, x, .002], [.12, .06, .07, x, .004], [.08, .05, .064, x, .006]], { n: 24, wrink: .035, fold: .03, fq: 3, sub: 6 }), w, D); p.add('hLeder', loft([[.56, .094, .102, x, .004], [.557, .103, .111, x, .004], [.5, .098, .106, x, .002], [.42, .087, .095, x], [.385, .09, .098, x], [.38, .08, .086, x]], { n: 28, wrink: .012, sub: 4 }), w, 0xcdb4a4); for (const y of [.545, .397]) p.add('hLeder', loft([[y + .004, .1, .108, x, .003], [y, y > .5 ? .106 : .094, y > .5 ? .114 : .102, x, .003], [y - .004, .1, .108, x, .003]], { n: 28 }), w, 0x6b5448); p.add('hLeder', P.box(.012, .035, .1, 3), w, 0xb09080, mtx(x - .1, .455, .02)); p.add('metal', new T.TorusGeometry(.022, .004, 6, 4), w, 0x9a8258, mtx(x - .108, .455, .045, 0, -1.45, .78)); foot(p, 'hLeder', -1, D, 0x4a3a34); p.add('hLeder', loft([[.03, .056, .064], [0, .058, .066], [-.02, .054, .062]], { n: 18 }), wB(16), 0x8a7468, mtx(x, .1, .012, .25)); }
  // Links: Wadenwickel und geflickter Schnürschuh
  { const w = wLeg(1), x = .1; p.add('hHose', loft([[.27, .05, .054, x], [.23, .057, .061, x], [.21, .052, .056, x], [.185, .058, .063, x], [.165, .052, .057, x], [.14, .057, .062, x], [.115, .051, .058, x], [.085, .055, .062, x, .004]], { n: 18, wrink: .05, sub: 4 }), w, 0x6e5f5a); foot(p, 'hSchuh', 1, W, 0x8a7466); p.add('hSchuh', loft([[.115, .054, .066, x, .0], [.1, .057, .068, x, .002], [.06, .055, .068, x, .004]], { n: 20, a0: .55, a1: 5.73 }), wB(13), 0xe0d0c0); for (let i = 0; i < 5; i++) for (const k of [-1, 1]) p.add('cloth', P.cyl(.0028, .0028, .056, 5), wB(13), 0x4a3a30, mtx(x, .112 - i * .009, .055 + i * .022, .42, 0, 1.57 + k * .38)); for (const k of [-1, 1]) p.add('cloth', P.tube([[0, 0, 0], [k * .022, .02, .008], [k * .042, .004, .012], [k * .02, -.004, .006], [0, 0, 0]], .0028, 14, 5), wB(13), 0x5a4638, mtx(x, .122, .055)); for (let i = 0; i < 9; i++) p.add('cloth', P.box(.003, .003, .02), wB(13), 0xb09a78, mtx(x + .045 - i * .011, .062 - Math.abs(i - 4) * .004, .13 + .012 * Math.sin(i), .3)); }
  // Umhängetasche aus dem Bild, Messer, Zange, Kugelflasche
  { const w = (x, y) => two(0, 14, .35), m = mtx(-.155, .835, .135, 0, -.42, .04); p.add('hLeder', loft([[.115, .02, .01], [.11, .092, .03], [.05, .104, .046], [-.06, .108, .05], [-.115, .1, .044], [-.128, .02, .01]], { n: 22, sub: 4 }), w, W, m); p.add('hTeil', tile(.205, .235, .014, [.505, .51, .24, .48]), w, W, m.clone().multiply(mtx(0, -.006, .043))); p.add('hLeder', P.box(.03, .14, .008, 3), w, W, m.clone().multiply(mtx(-.05, .13, .01, -.1))); p.add('hLeder', P.box(.03, .14, .008, 3), w, W, m.clone().multiply(mtx(.06, .13, .01, -.1))); }
  for (const [x, c, r] of [[-.105, 0x4a5262, .016], [-.075, 0x4a5262, .016]]) p.add('metal', P.cyl(r, r, .1, 10), wTorso, c, mtx(x, .985, .148, .1)); p.add('hLeder', P.cyl(.012, .013, .085, 9, 3), wTorso, 0xb07850, mtx(-.045, 1.05, .165, .08, 0, -.18)); p.add('metal', P.cyl(.0145, .0145, .022, 9), wTorso, 0xb08c48, mtx(-.053, 1.005, .162, .08, 0, -.18));
  p.add('hLeder', P.box(.072, .12, .034, 3), wTorso, 0xf0d8c8, mtx(-.005, .865, .162, -.08)); p.add('hLeder', P.box(.078, .012, .04, 3), wTorso, 0x90786c, mtx(-.005, .92, .16, -.08)); for (const s of [-1, 1]) p.add('metal', P.tube([[0, -.02, 0], [s * .007, .02, 0], [s * .017, .05, 0], [s * .013, .078, 0], [s * .003, .1, 0]], .0055, 12, 6), wTorso, 0x9a9ca4, mtx(-.002, .94, .166));
  p.add('metal', P.cyl(.0065, .0065, .06, 8), wTorso, 0xa88448, mtx(-.062, .885, .172)); p.add('metal', new T.TorusGeometry(.011, .0025, 6, 14), wTorso, 0x9a9498, mtx(-.062, .845, .176)); p.add('metal', new T.SphereGeometry(.038, 20, 14), wTorso, 0x5c5a64, mtx(-.062, .796, .182)); p.add('metal', new T.TorusGeometry(.0385, .0028, 6, 26), wTorso, 0x8a868e, mtx(-.062, .796, .182, 0, .5, .15)); p.add('metal', P.cyl(.012, .015, .012, 10), wTorso, 0x8a868e, mtx(-.062, .835, .181));
  // Rucksack und Deckenrolle über der rechten Schulter
  { const w = wB(2), X = -.045; p.add('hLeder', loft([[1.42, .1, .05], [1.39, .135, .08], [1.25, .155, .09], [1.1, .15, .09], [1.05, .11, .06], [1.045, .01, .01]], { n: 24, wrink: .02, sub: 4 }), w, 0xd8c0b0, mtx(X, 0, -.31)); p.add('hLeder', loft([[1.43, .02, .01, 0, .01], [1.42, .142, .09], [1.33, .165, .104], [1.25, .16, .104]], { n: 24, a0: 1.3, a1: 4.98, sub: 4 }), w, W, mtx(X, 0, -.31)); for (const s of [-1, 1]) { p.add('hLeder', P.box(.028, .3, .01, 3), w, 0xa08474, mtx(X + s * .07, 1.25, -.418)); p.add('metal', new T.TorusGeometry(.02, .004, 6, 4), w, 0x9a8258, mtx(X + s * .07, 1.21, -.425, 0, 0, .78)); }
    const m = mtx(X - .03, 1.53, -.3, 0, 0, Math.PI / 2 - .06), rows = []; for (let i = 0; i <= 20; i++) { const y = .27 - i * .027, e = Math.min(1, (1 - Math.abs(y) / .285) * 6), r = .112 * (.86 + .14 * e) * (i === 6 || i === 14 ? .93 : 1); rows.push([y, r, r]); } p.add('hRolle', loft(rows, { n: 26, wrink: .02, fold: .02, fq: 5 }), w, W, m);
    for (const e of [-1, 1]) { const g = grid(140, 5, (u, v) => { const a = u * TAU * 3.3, r = .012 + .088 * u, b = v * Math.PI; return [Math.cos(a) * (r + .014 * Math.cos(b)), .02 * Math.sin(b), Math.sin(a) * (r + .014 * Math.cos(b)), a * .12, v * .1]; }); CM.hRolle.side = T.DoubleSide; p.add('hRolle', g, w, W, m.clone().multiply(mtx(0, e * .262, 0, e > 0 ? 0 : Math.PI))); }
    for (const e of [-.105, .105]) p.add('hLeder', loft([[.016, .108, .108], [.014, .115, .115], [-.014, .115, .115], [-.016, .108, .108]], { n: 26 }), w, 0x806a60, m.clone().multiply(mtx(0, e, 0))); }
  const rig = new Rig(p, { side: 1 }); rig.armed = rig.hold = rig.face = true; rig.mo = moveSet({ seed: 2 }); scene.add(rig.root); face(rig); addHands(rig, 'm1', { grip: 'L', tone: 0xc49a84 });
  rig.sword = makeSword(); rig.bones[7].add(rig.sword.group); rig.sword.group.position.set(0, -.075, .012);
  // Langer Stoffumhang mit Simulation, gleicher Stoff aus dem Bild
  const cape = rig.cape = new Cape(rig, scene), u = cape.g.attributes.uv; for (let i = 0; i < u.count; i++) u.setXY(i, u.getX(i) * 1.55, (1 - u.getY(i)) * 1.13); cape.g.setAttribute('color', new T.BufferAttribute(new Float32Array(u.count * 3).fill(1), 3)); cape.mesh.material = CM.hCape;
  return rig;
}
