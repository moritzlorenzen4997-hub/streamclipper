// Grundlagen: Zufall, Rauschen, geteilte Uniforms, PBR-Materialien mit Atmosphäre
import * as THREE from '../lib/three.module.min.js';
export { THREE };
const T = THREE;

export const touch = matchMedia('(pointer:coarse)').matches;
const qs = { niedrig: 0, mittel: 1, hoch: 2 };
let saved = null; try { saved = localStorage.getItem('sk-quality'); } catch (e) {}
export const Q = { level: saved in qs ? qs[saved] : (touch ? 1 : 2) };
export const setQuality = n => { try { localStorage.setItem('sk-quality', n); } catch (e) {} };
export const pick = (a, b, c) => [a, b, c][Q.level];

export const clamp = (x, a = 0, b = 1) => x < a ? a : x > b ? b : x;
export const lerp = (a, b, t) => a + (b - a) * t;
export const sstep = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
export const damp = (a, b, k, dt) => lerp(a, b, 1 - Math.exp(-k * dt));
export const dampAngle = (a, b, k, dt) => { let d = (b - a) % (Math.PI * 2); if (d > Math.PI) d -= Math.PI * 2; if (d < -Math.PI) d += Math.PI * 2; return a + d * (1 - Math.exp(-k * dt)); };
export const rng = s => () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
export const rand = (a = 1, b) => b === undefined ? Math.random() * a : a + Math.random() * (b - a);

const hsh = (x, y) => { let h = Math.imul(x, 374761393) + Math.imul(y, 668265263) | 0; h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967296; };
export { hsh };
// Gradientenrauschen mit analytischer Ableitung → nd = [wert, d/dx, d/dy]
export const nd = new Float64Array(3);
export function noised(x, y) {
  const ix = Math.floor(x), iy = Math.floor(y), fx = x - ix, fy = y - iy;
  const ux = fx * fx * fx * (fx * (fx * 6 - 15) + 10), uy = fy * fy * fy * (fy * (fy * 6 - 15) + 10);
  const dux = 30 * fx * fx * (fx * (fx - 2) + 1), duy = 30 * fy * fy * (fy * (fy - 2) + 1);
  const a0 = hsh(ix, iy) * 6.2832, b0 = hsh(ix + 1, iy) * 6.2832, c0 = hsh(ix, iy + 1) * 6.2832, d0 = hsh(ix + 1, iy + 1) * 6.2832;
  const gax = Math.cos(a0), gay = Math.sin(a0), gbx = Math.cos(b0), gby = Math.sin(b0), gcx = Math.cos(c0), gcy = Math.sin(c0), gdx = Math.cos(d0), gdy = Math.sin(d0);
  const va = gax * fx + gay * fy, vb = gbx * (fx - 1) + gby * fy, vc = gcx * fx + gcy * (fy - 1), vd = gdx * (fx - 1) + gdy * (fy - 1);
  const k = va - vb - vc + vd;
  nd[0] = va + ux * (vb - va) + uy * (vc - va) + ux * uy * k;
  nd[1] = gax + ux * (gbx - gax) + uy * (gcx - gax) + ux * uy * (gax - gbx - gcx + gdx) + dux * (uy * k + vb - va);
  nd[2] = gay + ux * (gby - gay) + uy * (gcy - gay) + ux * uy * (gay - gby - gcy + gdy) + duy * (ux * k + vc - va);
  return nd[0];
}
export function fbm(x, y, o = 4) { let a = .5, s = 0; for (let i = 0; i < o; i++) { s += a * noised(x, y); a *= .5; const t = x * 1.6 - y * 1.2; y = x * 1.2 + y * 1.6; x = t + 7.3; } return s; }

// ───────── geteilte Uniforms ─────────
const u = v => ({ value: v });
export const G = {
  uTime: u(0), uSkyLUT: u(null), uCloudA: u(null), uCloudB: u(null), uCloudMix: u(0),
  uSunDir: u(new T.Vector3(.4, .6, .3).normalize()), uSunCol: u(new T.Color(1, 1, 1)), uFog: u(new T.Vector4(.002, .05, .3, 1)),
  uFogTint: u(new T.Color(1, 1, 1)), uFlash: u(0), uWind: u(new T.Vector3(1, .3, .4)), uCamW: u(new T.Matrix4()),
  uHeight: u(null), uMask: u(null), uHero: u(new T.Vector3()), uSurge: u(0), uStars: u(0), uWet: u(0), uCloudRes: u(new T.Vector2(1, 1))
};
export const WORLD = 768, GRID = 512, CELL = WORLD / GRID;

export const GLSL = {
  noise: `
float h12(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h12(i),h12(i+vec2(1,0)),f.x),mix(h12(i+vec2(0,1)),h12(i+vec2(1,1)),f.x),f.y);}
float vf(vec2 p){return vn(p)*.5+vn(p*2.03+7.1)*.3+vn(p*4.1+3.7)*.2;}
vec4 zoneW(vec2 p){vec2 w=smoothstep(-42.,42.,p);return vec4((1.-w.x)*w.y,w.x*w.y,(1.-w.x)*(1.-w.y),w.x*(1.-w.y));}
`,
  sky: `
uniform sampler2D uSkyLUT;uniform vec3 uSunDir;uniform vec3 uSunCol;uniform vec3 uFogTint;uniform vec4 uFog;uniform float uFlash;uniform float uTime;
vec2 hemiUV(vec3 d){d.y=max(d.y,0.);vec2 p=d.xz/(abs(d.x)+abs(d.y)+abs(d.z));return vec2(p.x+p.y,p.x-p.y)*.494+.5;}
vec3 skyAt(vec3 d){d.y=max(d.y,.015);return texture2D(uSkyLUT,hemiUV(normalize(d))).rgb;}
// Luftperspektive: Rayleigh-Auslöschung + exponentieller Höhennebel, Einstreuung aus der Himmels-LUT
vec4 fogOf(vec3 wp){
  vec3 r=wp-cameraPosition;float d=length(r);vec3 rd=r/max(d,1e-3);
  float b=uFog.y,ky=b*rd.y*d;float o=uFog.x*exp(-b*max(cameraPosition.y-4.,-6.))*d*(abs(ky)<1e-3?1.:(1.-exp(-ky))/ky);
  float n=sin(wp.x*.061+uTime*.23+sin(wp.z*.043)*2.)*sin(wp.z*.052-uTime*.17+sin(wp.x*.031)*2.);
  o*=1.+uFog.z*n;
  vec3 ex=vec3(.00016,.00038,.00092)*uFog.w*d+min(o,9.);
  float mu=max(dot(rd,uSunDir),0.);
  return vec4(d,mu,o,dot(ex,vec3(.3333)));
}
vec3 applyFog(vec3 c,vec3 wp){
  vec4 f=fogOf(wp);vec3 T=exp(-(vec3(.00016,.00038,.00092)*uFog.w*f.x+min(max(f.z,0.),9.)));
  vec3 rd=normalize(wp-cameraPosition);
  vec3 ins=skyAt(vec3(rd.x,max(rd.y,.05),rd.z))*uFogTint+uSunCol*(pow(f.y,8.)*.035+pow(f.y,64.)*.05)+uFlash*vec3(.35,.4,.6);
  return c*T+ins*(1.-T);
}`
};

// Jedes Material durchläuft patch(): Atmosphäre, gepackte Rauheit, Maske für Motion Blur
export function patch(m, o = {}) {
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, G, o.uniforms || {});
    s.vertexShader = s.vertexShader.replace('#include <fog_pars_vertex>', 'varying vec3 vWPos;uniform mat4 uCamW;uniform float uTime;uniform vec3 uWind;' + (o.vpars || ''))
      .replace('#include <fog_vertex>', 'vWPos=(uCamW*mvPosition).xyz;' + (o.vend || ''));
    if (o.normal) s.vertexShader = s.vertexShader.replace('#include <beginnormal_vertex>', o.normal);
    if (o.begin) s.vertexShader = s.vertexShader.replace('#include <begin_vertex>', o.begin);
    let f = s.fragmentShader;
    f = f.replace('#include <fog_pars_fragment>', 'varying vec3 vWPos;uniform float uWet;' + GLSL.sky + GLSL.noise + (o.fpars || ''))
      .replace('#include <roughnessmap_fragment>', 'float roughnessFactor=roughness;\n#ifdef USE_NORMALMAP\nroughnessFactor*=texture2D(normalMap,vNormalMapUv).a;\n#endif\n' + (o.rough || ''))
      .replace('#include <fog_fragment>', (o.fend || '') + 'gl_FragColor.rgb=applyFog(gl_FragColor.rgb,vWPos);' + (o.moving ? 'gl_FragColor.a=0.;' : ''));
    if (o.map) f = f.replace('#include <map_fragment>', o.map);
    if (o.color) f = f.replace('#include <color_fragment>', '#include <color_fragment>\n' + o.color);
    if (o.nrm) f = f.replace('#include <normal_fragment_maps>', o.nrm);
    if (o.emis) f = f.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n' + o.emis);
    s.fragmentShader = f;
    // Rückseiten von Stoff korrekt, Uniform-Kollisionen vermeiden
  };
  m.customProgramCacheKey = () => (o.key || 'std') + (o.moving ? 'M' : '');
  return m;
}
