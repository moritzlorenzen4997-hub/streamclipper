// Welt: vier Täler zwischen erodierten Bergen, Gelände-Material, Wasser mit Wellen, Lava
import { THREE as T, G, GLSL, WORLD, GRID, CELL, clamp, lerp, sstep, noised, nd, fbm, hsh, pick, patch } from './core.js';
import { TEX } from './tex.js';

const N = GRID + 1, HALF = WORLD / 2;
export const ZONES = [
  { id: 'E', name: 'Eichental', sub: 'Wo der Honigwein fließt und die Börsen verschwinden', c: [-165, 165], v: [-175, 178], vn: 'Eichenbrück', vr: 34 },
  { id: 'B', name: 'Das Blumenmeer', sub: 'Schön ist es hier. Zu schön, sagen die Imker.', c: [165, 165], v: [172, 178], vn: 'Honighag', vr: 30 },
  { id: 'D', name: 'Dunkeltal', sub: 'Bleib im Licht der Laternen', c: [-165, -165], v: [-182, -178], vn: 'Grauenfurt', vr: 34 },
  { id: 'S', name: 'Tal der Naturgewalten', sub: 'Himmel, Erde und Meer führen hier Krieg', c: [165, -165], v: [140, -150], vn: 'Sturmwacht', vr: 28 }
];
export const zw = [0, 0, 0, 0];
export function zoneAt(x, z) { const a = sstep(-42, 42, x), b = sstep(-42, 42, z); zw[0] = (1 - a) * b; zw[1] = a * b; zw[2] = (1 - a) * (1 - b); zw[3] = a * (1 - b); return zw; }
export const zoneIdx = (x, z) => (z > 0 ? 0 : 2) + (x > 0 ? 1 : 0);

const seg = (px, pz, ax, az, bx, bz) => { const dx = bx - ax, dz = bz - az, t = clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz)); return Math.hypot(px - ax - dx * t, pz - az - dz * t); };
// Wege zwischen den Tälern (breite Pässe) und kleine Pfade
const PASS = [[-150, 150, 0, 0], [150, 150, 0, 0], [-150, -150, 0, 0], [150, -150, 0, 0], [-140, 172, 140, 172]];
export const ROADS = [
  [[-175, 178], [-120, 130], [-60, 66], [0, 0]], [[172, 178], [120, 118], [60, 62], [0, 0]], [[-182, -178], [-122, -122], [-60, -64], [0, 0]], [[140, -150], [100, -98], [50, -54], [0, 0]],
  [[-175, 178], [-110, 190], [0, 172], [95, 182], [172, 178]],
  [[-175, 178], [-205, 192]], [[-175, 178], [-200, 128]], [[-120, 188], [-112, 232]], [[-175, 178], [-138, 116]],
  [[172, 178], [226, 226]], [[172, 178], [212, 128]], [[172, 178], [128, 228]],
  [[-182, -178], [-238, -222]], [[-182, -178], [-118, -208]], [[-182, -178], [-228, -128]],
  [[140, -150], [148, -205], [140, -262]], [[140, -150], [205, -118]], [[140, -150], [104, -208]], [[148, -200], [196, -196]]
];
const LAVA = [[240, -240], [212, -222], [186, -236], [190, -275], [176, -335]];
const LAKES = [[-236, 200, 27], [214, 150, 15], [-140, -236, 17]];
export const VOLCANO = [240, -240];
export const HUB = [0, 0];

export const HM = new Float32Array(N * N), MSK = new Uint8Array(N * N * 4), NRM = new Float32Array(N * N * 3), PATH = new Uint8Array(N * N);
const poly = (x, z, P) => { let d = 1e9; for (let i = 0; i < P.length - 1; i++) d = Math.min(d, seg(x, z, P[i][0], P[i][1], P[i + 1][0], P[i + 1][1])); return d; };

// Erosionsrauschen: hangparallele Rinnen-Oktaven, jede Oktave folgt dem bereits erodierten Gefälle
const er = [0, 0, 0];
function gully(px, py, dx, dy, s) {
  const x = px / s, y = py / s, ix = Math.floor(x), iy = Math.floor(y), fx = x - ix, fy = y - iy; let v = 0, vx = 0, vy = 0, w = 0;
  for (let j = -1; j < 3; j++) for (let i = -1; i < 3; i++) {
    const h = hsh(ix + i + 911, iy + j) - .5, k = hsh(ix + i, iy + j + 477) - .5, qx = fx - i - h * .8, qy = fy - j - k * .8, q = qx * qx + qy * qy, g = Math.exp(-q * 2.2), m = (qx * dx + qy * dy) * 6.2832;
    w += g; v += Math.cos(m) * g; const sn = -Math.sin(m) * 6.2832 * g; vx += sn * dx; vy += sn * dy;
  }
  er[0] = v / w; er[1] = vx / w / s; er[2] = vy / w / s;
}
function mountain(x, z, out) {
  let h = 0, gx = 0, gz = 0, a = 1, f = 1 / 150;
  for (let i = 0; i < 4; i++) { noised(x * f + i * 11.3, z * f - i * 5.1); h += nd[0] * a; gx += nd[1] * a * f; gz += nd[2] * a * f; a *= .46; f *= 2.1; }
  const A = 34; h = 42 + h * A; gx *= A; gz *= A; let e = 0, amp = 6.2, s = 40;
  for (let i = 0; i < 5; i++) { const l = Math.hypot(gx, gz) + 1e-4, k = Math.min(1, l * 1.8) / l; gully(x, z, gz * k, -gx * k, s); h += er[0] * amp; gx += er[1] * amp; gz += er[2] * amp; e += er[0] * (.42 / (i * .6 + 1)); amp *= .5; s *= .52; }
  out[0] = h; out[1] = e;
}

export async function buildHeights(progress) {
  const o = [0, 0], vh = ZONES.map(z => 0); const base = (x, z) => {
    const w = zoneAt(x, z), n1 = fbm(x / 58, z / 58, 3), n2 = fbm(x / 21 + 40, z / 21, 3); const hub = 1 - sstep(25, 165, Math.hypot(x, z));
    return 4.6 + hub * 11 + n1 * (w[0] * 6 + w[1] * 8.5 + w[2] * 6 + w[3] * 8) + n2 * (.7 + w[3] * 2.6 + w[2] * .8);
  };
  ZONES.forEach((z, i) => vh[i] = i === 3 ? 9.5 : Math.max(4.2, base(z.v[0], z.v[1])));
  let last = performance.now();
  for (let j = 0; j < N; j++) {
    for (let i = 0; i < N; i++) {
      const x = i * CELL - HALF, z = j * CELL - HALF, k = j * N + i; let dv = 1e9; const wob = fbm(x / 70 + 9, z / 70, 2) * 34;
      for (const Z of ZONES) dv = Math.min(dv, Math.hypot(x - Z.c[0], z - Z.c[1]));
      let m = sstep(88, 158, dv + wob); const wx = fbm(x / 36, z / 36 + 5, 2) * 16, wz = fbm(x / 36 + 70, z / 36, 2) * 16; let dp = Math.hypot(x, z) - 26;
      for (const p of PASS) dp = Math.min(dp, seg(x + wx, z + wz, ...p) - 7);
      m = Math.min(m, sstep(4, 62, dp)); m *= sstep(8, 52, seg(x + wx, z, 142, -190, 142, -400) - 14);
      let h = base(x, z), e = 0; if (m > .002) { mountain(x, z, o); h += (o[0] - 4) * m * (.8 + .2 * m); e = o[1] * Math.min(1, m * 1.6); }
      // Straßen glätten
      const cx = fbm(x / 26, z / 26 + 31, 2) * 9, cz = fbm(x / 26 + 17, z / 26, 2) * 9; let dr = 1e9; ZONES.forEach(Z => { });
      let fade = 1; for (const Z of ZONES) fade = Math.min(fade, sstep(4, 30, Math.hypot(x - Z.v[0], z - Z.v[1]))); fade = Math.min(fade, sstep(3, 24, Math.hypot(x, z)));
      for (const r of ROADS) dr = Math.min(dr, poly(x + cx * fade, z + cz * fade, r));
      let path = 1 - sstep(1.5, 3.4, dr + fbm(x / 3, z / 3, 2) * 1.2), cob = 0, grass = 1 - sstep(.0, .6, path);
      // Dörfer
      ZONES.forEach((Z, q) => { const d = Math.hypot(x - Z.v[0], z - Z.v[1]), t = 1 - sstep(Z.vr, Z.vr + 20, d); h = lerp(h, vh[q] + fbm(x / 20, z / 20, 2) * .5, t); const pl = 1 - sstep(7.5, 10.5, d + fbm(x / 4, z / 4, 2) * 3); path = Math.max(path, pl); cob = Math.max(cob, 1 - sstep(Z.vr * .55, Z.vr * .95, d)); });
      { const d = Math.hypot(x, z); path = Math.max(path, (1 - sstep(6, 11, d + fbm(x / 4, z / 4, 2) * 5)) * .8); cob = Math.max(cob, 1 - sstep(8, 20, d)); }
      for (const L of LAKES) { const d = Math.hypot(x - L[0], z - L[1]) + fbm(x / 16, z / 16, 2) * 12; h = lerp(h, Math.min(h, 1.4), 1 - sstep(L[2], L[2] + 22, d)); h -= 7 * (1 - sstep(L[2] * .25, L[2] + 5, d)); if (d < L[2] + 6) path *= .2; }
      // Bucht im Sturmtal, Insel­rand
      h = lerp(h, -9, sstep(-268, -330, z) * (1 - sstep(8, 60, Math.abs(x - 142) + wx - 14)));
      h = lerp(h, -22, sstep(336, 380, Math.max(Math.abs(x), Math.abs(z)) + fbm(x / 40, z / 40, 3) * 40));
      // Vulkan
      let lava = 0; { const d = Math.hypot(x - 240, z + 240); if (d < 95) { const c = 66 * Math.pow(Math.max(0, 1 - d / 92), 1.35) + 4; gully(x, z, (z + 240) / (d + 1) * .9, -(x - 240) / (d + 1) * .9, 13); const cc = c + er[0] * 1.8 * Math.min(1, d / 30); h = lerp(h, Math.max(h * .4, cc), 1 - sstep(58, 92, d)); if (d < 17) { h = Math.max(46.5, h - 22 * (1 - sstep(9, 17, d))); lava = 1 - sstep(10.5, 13.5, d); } } }
      if (x > 120 && z < -170) { const d = poly(x + wx * .5, z + wz * .5, LAVA) + fbm(x / 9, z / 9, 2) * 3, l = 1 - sstep(2.2, 4.4, d); if (Math.hypot(x - 240, z + 240) > 15) { h -= l * 1.1; lava = Math.max(lava, l); } if (l > .1) { path *= 1 - l; } }
      HM[k] = h; MSK[k * 4] = path * 255; MSK[k * 4 + 1] = grass * 255; MSK[k * 4 + 2] = clamp(e * .5 + .5) * 255; MSK[k * 4 + 3] = lava > .02 ? 128 + lava * 127 : cob * 127;
    }
    if (performance.now() - last > 40) { progress(j / N); await new Promise(r => setTimeout(r)); last = performance.now(); }
  }
  for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const k = j * N + i, a = HM[j * N + Math.max(0, i - 1)], b = HM[j * N + Math.min(GRID, i + 1)], c = HM[Math.max(0, j - 1) * N + i], d = HM[Math.min(GRID, j + 1) * N + i]; const nx = a - b, nz = c - d, ny = 2 * CELL, l = Math.hypot(nx, ny, nz); NRM[k * 3] = nx / l; NRM[k * 3 + 1] = ny / l; NRM[k * 3 + 2] = nz / l;
    const h = HM[k], s = ny / l; const g = MSK[k * 4 + 1] / 255 * sstep(.72, .88, s) * sstep(1.1, 2.4, h) * (MSK[k * 4 + 3] > 127 ? 0 : 1); MSK[k * 4 + 1] = g * 255; }
  const ht = new T.DataTexture(HM, N, N, T.RedFormat, T.FloatType); ht.needsUpdate = true; G.uHeight.value = ht;
  const mt = new T.DataTexture(MSK, N, N, T.RGBAFormat); mt.minFilter = mt.magFilter = T.LinearFilter; mt.needsUpdate = true; G.uMask.value = mt;
}
const ix = v => clamp((v + HALF) / CELL, 0, GRID - 1.001);
export function H(x, z) { const a = ix(x), b = ix(z), i = a | 0, j = b | 0, u = a - i, v = b - j, k = j * N + i; return (HM[k] * (1 - u) + HM[k + 1] * u) * (1 - v) + (HM[k + N] * (1 - u) + HM[k + N + 1] * u) * v; }
export const slope = (x, z) => NRM[(Math.round(ix(z)) * N + Math.round(ix(x))) * 3 + 1];
export const maskAt = (x, z, c) => MSK[(Math.round(ix(z)) * N + Math.round(ix(x))) * 4 + c];
export const lavaAt = (x, z) => maskAt(x, z, 3) > 200;

const HGL = `uniform sampler2D uHeight,uMask;
float hAt(vec2 p){vec2 q=clamp((p+${HALF}.)/${CELL.toFixed(2)},0.,${GRID - 1}.);ivec2 i=ivec2(q);vec2 f=fract(q);return mix(mix(texelFetch(uHeight,i,0).r,texelFetch(uHeight,i+ivec2(1,0),0).r,f.x),mix(texelFetch(uHeight,i+ivec2(0,1),0).r,texelFetch(uHeight,i+ivec2(1,1),0).r,f.x),f.y);}
vec4 mAt(vec2 p){return texture2D(uMask,(p+${HALF}.)/${CELL.toFixed(2)}/${N}.+${(.5 / N).toFixed(6)});}`;
export { HGL };

export class Terrain extends T.Group {
  constructor() {
    super(); const C = 32, K = GRID / C; this.ch = [];
    const tx = { tGa: { value: TEX.grass.a }, tGn: { value: TEX.grass.n }, tDa: { value: TEX.dirt.a }, tDn: { value: TEX.dirt.n }, tRa: { value: TEX.rock.a }, tRn: { value: TEX.rock.n }, tCa: { value: TEX.cobble.a }, tCn: { value: TEX.cobble.n }, tAa: { value: TEX.ash.a }, tAn: { value: TEX.ash.n } };
    const m = patch(new T.MeshStandardMaterial({ roughness: 1, metalness: 0 }), {
      key: 'terrain', uniforms: tx, vpars: 'attribute vec4 aM;varying vec4 vM;varying vec3 vNW;', vend: 'vM=aM;vNW=normal;',
      fpars: `varying vec4 vM;varying vec3 vNW;uniform sampler2D tGa,tGn,tDa,tDn,tRa,tRn,tCa,tCn,tAa,tAn;uniform vec3 uHero;vec3 tNW;float tR;vec3 tE;
        void lay(inout vec4 A,inout vec4 N,vec4 a,vec4 n,float w){float k=smoothstep(.0,1.,clamp((w*2.-1.)+ (a.a-A.a)*.9+.5,0.,1.))*step(.004,w);k=mix(k,1.,step(.996,w));A=mix(A,a,k);N=mix(N,n,k);}`,
      map: `vec2 p=vWPos.xz;vec3 gn=normalize(vNW);vec4 Z=zoneW(p);float nn=vf(p*.045),n2=vf(p*.21+9.);float st=1.-gn.y;float ero=vM.z*2.-1.;
        vec4 A=texture2D(tGa,p*.31),N=texture2D(tGn,p*.31);{vec4 a2=texture2D(tGa,p*.067+.3);A.rgb=mix(A.rgb,a2.rgb,.45);}
        vec3 gt=Z.x*mix(vec3(.95,1.08,.72),vec3(1.25,1.12,.6),nn)+Z.y*mix(vec3(.85,1.25,.62),vec3(1.2,1.25,.7),nn)+Z.z*mix(vec3(.62,.58,.5),vec3(.85,.72,.5),nn)+Z.w*mix(vec3(.6,.62,.5),vec3(.9,.8,.58),nn);A.rgb*=gt;
        float dw=smoothstep(.62,.36,n2*.6+nn*.4)*(.25*Z.x+.15*Z.y+.75*Z.z+.8*Z.w);dw=max(dw,smoothstep(.13,.24,st+n2*.08));dw=max(dw,vM.x);dw=max(dw,smoothstep(2.3,1.2,vWPos.y+n2*.8));
        vec4 da=texture2D(tDa,p*.27),dn=texture2D(tDn,p*.27);da.rgb*=Z.x*vec3(1.05,1.,.9)+Z.y*vec3(1.1,1.,.85)+Z.z*vec3(.62,.62,.7)+Z.w*vec3(.6,.55,.55);da.rgb=mix(da.rgb,vec3(.42,.36,.25)*(.7+.5*da.a)*(1.-.6*Z.w-.4*Z.z),smoothstep(2.,1.2,vWPos.y+n2*.6));
        lay(A,N,da,dn,dw);
        float aw=Z.w*smoothstep(.35,.7,vf(p*.03+4.)+.25*vM.x);if(aw>.01){lay(A,N,texture2D(tAa,p*.27),texture2D(tAn,p*.27),aw);}
        float cw=vM.w*2.*step(vM.w,.5)*vM.x;if(cw>.01){vec4 ca=texture2D(tCa,p*.36);ca.rgb*=mix(vec3(1.),vec3(.62,.63,.75),Z.z);lay(A,N,ca,texture2D(tCn,p*.36),smoothstep(.1,.6,cw));}
        vec3 bn=vec3(N.xy*2.-1.,0.);tNW=normalize(gn+vec3(bn.x,0.,bn.y)*.9);tR=N.w;
        float rw=smoothstep(.2,.36,st+(n2-.5)*.14+max(-ero,0.)*.05);
        if(rw>.003){vec2 w=pow(abs(gn.zx),vec2(3.));w/=w.x+w.y+1e-4;vec2 u1=p.xy;u1=vec2(vWPos.x,vWPos.y)*.12;vec2 u2=vec2(vWPos.z,vWPos.y)*.12;vec4 ra=texture2D(tRa,u1)*w.x+texture2D(tRa,u2)*w.y,ra2=texture2D(tRa,u1*.23+.4)*w.x+texture2D(tRa,u2*.23+.4)*w.y;vec4 r1=texture2D(tRn,u1),r2=texture2D(tRn,u2);
          ra.rgb=mix(ra.rgb,ra2.rgb,.45)*(Z.x*vec3(1.12,1.06,.95)+Z.y*vec3(1.2,1.1,.95)+Z.z*vec3(.6,.62,.72)+Z.w*vec3(.55,.5,.5));ra.rgb*=.78+.42*smoothstep(-.7,.7,ero);
          float ba=A.a;lay(A,N,ra,vec4(0,0,0,mix(r1.w,r2.w,w.y)),rw);vec3 rn=normalize(gn+(vec3(r1.x*2.-1.,r1.y*2.-1.,0.)*w.x+vec3(0.,r2.y*2.-1.,r2.x*2.-1.)*w.y)*1.1);tNW=normalize(mix(tNW,rn,smoothstep(.2,.7,rw)));tR=mix(tR,.86,rw);}
        // Schnee, Rinnenfeuchte
        float sn=smoothstep(50.,64.,vWPos.y+n2*12.+ero*5.)*smoothstep(.62,.35,st)*(1.-Z.w)*(1.-.5*Z.z);A.rgb=mix(A.rgb,vec3(.8,.84,.9),sn);tR=mix(tR,.6,sn);
        float wet=clamp(uWet+smoothstep(1.5,.2,vWPos.y),0.,1.);float pud=smoothstep(.45,.2,A.a+n2*.25)*wet*smoothstep(.93,.99,gn.y);A.rgb*=1.-.42*wet;tR=mix(tR,tR*.6,wet);tR=mix(tR,.06,pud);tNW=normalize(mix(tNW,vec3(0,1,0),pud*.9));
        // Lava
        tE=vec3(0);float lv=smoothstep(.55,.95,vM.w);if(lv>.0){float t=uTime*.12;vec2 q=p*.32+vec2(t*.6,t);float a=vf(q+vf(q*1.7-t)*1.6),b=vf(p*.9-vec2(t*2.,0.));float cr=smoothstep(.36,.62,a*.7+b*.35);A.rgb=mix(A.rgb,vec3(.03),lv);tE=mix(vec3(1.,.12,.01)*.15,vec3(1.,.36,.05)*6.,cr*cr)*lv+vec3(1.,.8,.3)*4.*smoothstep(.62,.8,a)*lv;tR=mix(tR,.7,lv);}
        diffuseColor.rgb=A.rgb;`,
      rough: 'roughnessFactor=tR;', nrm: 'normal=normalize((viewMatrix*vec4(tNW,0.)).xyz);', emis: 'totalEmissiveRadiance+=tE;'
    });
    this.material = m;
    const build = (ci, cj, st) => {
      const n = C / st, V = (n + 3) * (n + 3), pos = new Float32Array(V * 3), nr = new Float32Array(V * 3), am = new Uint8Array(V * 4), id = []; let v = 0;
      for (let b = -1; b <= n + 1; b++) for (let a = -1; a <= n + 1; a++) {
        const i = ci * C + clamp(a, 0, n) * st, j = cj * C + clamp(b, 0, n) * st, k = j * N + i, sk = a < 0 || b < 0 || a > n || b > n;
        pos[v * 3] = i * CELL - HALF; pos[v * 3 + 1] = HM[k] - (sk ? 2.5 * st : 0); pos[v * 3 + 2] = j * CELL - HALF; for (let q = 0; q < 3; q++) nr[v * 3 + q] = NRM[k * 3 + q];
        am[v * 4] = MSK[k * 4]; am[v * 4 + 1] = MSK[k * 4 + 1]; am[v * 4 + 2] = MSK[k * 4 + 2]; am[v * 4 + 3] = MSK[k * 4 + 3]; v++;
      }
      const w = n + 3; for (let b = 0; b < w - 1; b++) for (let a = 0; a < w - 1; a++) { const q = b * w + a; id.push(q, q + w, q + 1, q + 1, q + w, q + w + 1); }
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('normal', new T.BufferAttribute(nr, 3)); g.setAttribute('aM', new T.BufferAttribute(am, 4, true)); g.setIndex(id); g.computeBoundingSphere();
      const me = new T.Mesh(g, m); me.receiveShadow = true; me.matrixAutoUpdate = false; this.add(me); return me;
    };
    for (let j = 0; j < K; j++) for (let i = 0; i < K; i++) this.ch.push({ x: (i + .5) * C * CELL - HALF, z: (j + .5) * C * CELL - HALF, a: build(i, j, 1), b: build(i, j, 4) });
  }
  update(p) { const D = pick(80, 120, 190); for (const c of this.ch) { const near = Math.max(Math.abs(c.x - p.x), Math.abs(c.z - p.z)) < D; c.a.visible = near; c.b.visible = !near; } }
}

// Wasser: Gerstner-Wellen, Tiefe aus der Höhenkarte, Himmelsspiegelung, Gischt
export function surgeAt(x, z) { return G.uSurge.value * sstep(20, 70, x) * sstep(-60, -110, z); }
export const waterY = (x, z) => .55 + surgeAt(x, z);
export function makeWater() {
  const n = pick(96, 160, 256), g = new T.PlaneGeometry(2, 2, n, n), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i); p.setXYZ(i, Math.sign(x) * Math.pow(Math.abs(x), 2.6) * 1500, 0, Math.sign(y) * Math.pow(Math.abs(y), 2.6) * -1500); }
  const m = new T.ShaderMaterial({
    transparent: true, uniforms: { ...G, uC: { value: new T.Vector3() } },
    vertexShader: `uniform vec3 uC,uWind;uniform float uTime,uSurge;varying vec3 vP;varying vec3 vN;varying float vD,vJ;${HGL}
      void gw(vec2 d,float k,float a,float sp,vec2 q,inout vec3 o,inout vec3 n,inout float J){float f=k*dot(d,q)-sp*uTime;float s=sin(f),c=cos(f);o+=vec3(d.x*a*.75*c,a*s,d.y*a*.75*c);n-=vec3(d.x*k*a*c,k*a*s*.75,d.y*k*a*c);J+=k*a*s;}
      void main(){vec3 w=position+vec3(uC.x,0.,uC.z);float h=hAt(w.xz);float edge=max(abs(w.x),abs(w.z));if(edge>384.)h=-22.;float dep=.55-h;float sg=uSurge*smoothstep(20.,70.,w.x)*smoothstep(-60.,-110.,w.z);
       float st=smoothstep(0.,120.,w.x)*smoothstep(0.,-160.,w.z);float sea=smoothstep(1.,14.,dep)*smoothstep(260.,340.,edge);float A=.05+sea*(.35+1.35*st)+sg*.12;A*=smoothstep(-.4,2.5,dep+sg);
       vec3 o=vec3(0),n=vec3(0,1,0);float J=0.;vec2 q=w.xz;
       gw(vec2(.2,.98),.16,A,1.25,q,o,n,J);gw(vec2(-.55,.83),.27,A*.5,1.6,q,o,n,J);gw(vec2(.83,.55),.45,A*.28,2.1,q,o,n,J);gw(vec2(-.9,-.43),.85,A*.12,2.9,q,o,n,J);
       w+=o;w.y+=.55+sg;vP=w;vN=normalize(n);vD=dep+sg+o.y;vJ=J;gl_Position=projectionMatrix*viewMatrix*vec4(w,1.);}`,
    fragmentShader: `varying vec3 vP;varying vec3 vN;varying float vD,vJ;uniform sampler2D uCloudA,uCloudB,uHeight;uniform float uCloudMix,uSurge;${GLSL.noise}${GLSL.sky}
      vec2 rip(vec2 p){float e=.06;float a=vf(p),b=vf(p+vec2(e,0)),c=vf(p+vec2(0,e));return vec2(a-b,a-c)/e;}
      void main(){vec3 V=cameraPosition-vP;float D=length(V);V/=D;vec2 p=vP.xz;vec2 r=(rip(p*.9+vec2(uTime*.35,uTime*.2))+rip(p*2.3-vec2(uTime*.3,-uTime*.45))*.6)*.13/(1.+D*.02);vec3 N=normalize(vN+vec3(r.x,0.,r.y));
       vec2 hq=(p+${HALF}.)/${CELL.toFixed(2)};float gh=-22.;if(hq.x>0.&&hq.y>0.&&hq.x<512.&&hq.y<512.){ivec2 i=ivec2(hq);vec2 f=fract(hq);gh=mix(mix(texelFetch(uHeight,i,0).r,texelFetch(uHeight,i+ivec2(1,0),0).r,f.x),mix(texelFetch(uHeight,i+ivec2(0,1),0).r,texelFetch(uHeight,i+ivec2(1,1),0).r,f.x),f.y);}
       float dep=max(vP.y-gh,0.);vec4 Z=zoneW(p);
       vec3 R=reflect(-V,N);R.y=abs(R.y);vec4 cl=mix(texture2D(uCloudA,hemiUV(R)),texture2D(uCloudB,hemiUV(R)),uCloudMix);vec3 sk=skyAt(R)*cl.a+cl.rgb+uFlash*.4;
       float F=.02+.98*pow(1.-max(dot(N,V),0.),5.);vec3 amb=skyAt(vec3(0,1,0));float sun=max(uSunDir.y,0.);
       vec3 deep=Z.x*vec3(.02,.085,.09)+Z.y*vec3(.02,.12,.12)+Z.z*vec3(.018,.03,.04)+Z.w*vec3(.02,.055,.07);vec3 sh=Z.x*vec3(.12,.24,.17)+Z.y*vec3(.12,.34,.28)+Z.z*vec3(.06,.08,.075)+Z.w*vec3(.09,.15,.15);
       vec3 body=mix(sh,deep,1.-exp(-dep*.45))*(amb*1.6+uSunCol*sun*.45)+sh*uSunCol*pow(max(dot(V,-uSunDir)*.5+.5,0.),3.)*max(vN.x*.0+vP.y-.8,0.)*.25;
       vec3 Hh=normalize(V+uSunDir);float sp=pow(max(dot(N,Hh),0.),420.)*9.;
       vec3 c=mix(body,sk,F)+uSunCol*sp*step(0.,uSunDir.y);
       float fo=smoothstep(.55,.0,dep-.12*sin(uTime*1.3+p.x*.4+p.y*.3))*smoothstep(.35,.62,vf(p*1.6+uTime*.12));fo+=smoothstep(.32,.62,vJ+ (vf(p*.7+uTime*.1)-.5)*.5)*smoothstep(.3,.7,vf(p*2.1));fo=clamp(fo,0.,1.);
       c=mix(c,(amb*1.5+uSunCol*sun*.5)*.62,fo*.85);float a=clamp(1.-exp(-dep*1.4)+F*.5,0.,1.);a=max(a*smoothstep(0.,.12,dep),fo*.8);
       gl_FragColor=vec4(applyFog(c,vP),a);}`
  });
  const w = new T.Mesh(g, m); w.frustumCulled = false; w.renderOrder = 1; w.update = c => { const s = 6; m.uniforms.uC.value.set(Math.round(c.x / s) * s, 0, Math.round(c.z / s) * s); }; return w;
}
