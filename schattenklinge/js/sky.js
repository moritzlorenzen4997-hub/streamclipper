// Himmel: Atmosphären-Streuung als LUT, volumetrische Wolken (Raymarching, über Frames verteilt), Sternenhimmel
import { THREE as T, G, GLSL, pick, rng } from './core.js';

const VS = 'varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}';
const UNHEMI = `vec3 unhemi(vec2 uv){vec2 q=(uv-.5)/.494;q=clamp(q,-1.,1.);vec2 p=vec2(q.x+q.y,q.x-q.y)*.5;float y=1.-abs(p.x)-abs(p.y);return normalize(vec3(p.x,y,p.y));}`;
const ATMO = `
const vec3 BR=vec3(5.8e-6,13.5e-6,33.1e-6),BO=vec3(.65e-6,1.881e-6,.085e-6);const float RE=6360e3,RA=6420e3;
float far(vec3 o,vec3 d,float R){float b=dot(o,d),c=dot(o,o)-R*R;return -b+sqrt(max(b*b-c,0.));}
vec3 atmo(vec3 rd,vec3 sd,float mieK){vec3 o=vec3(0,RE+300.,0);float L=far(o,rd,RA),ds=L/14.;vec2 od=vec2(0);vec3 sR=vec3(0),sM=vec3(0);
 float mu=dot(rd,sd),pr=.0596831*(1.+mu*mu),g=.76,pm=.1193662*((1.-g*g)*(1.+mu*mu))/((2.+g*g)*pow(1.+g*g-2.*g*mu,1.5));float BM=21e-6*mieK;
 for(int i=0;i<14;i++){vec3 p=o+rd*(float(i)+.5)*ds;float h=length(p)-RE;vec2 d=vec2(exp(-h/8000.),exp(-h/1200.))*ds;od+=d;
  float l=far(p,sd,RA)/5.;vec2 ol=vec2(0);for(int j=0;j<5;j++){float hh=length(p+sd*(float(j)+.5)*l)-RE;ol+=vec2(exp(-hh/8000.),exp(-hh/1200.))*l;}
  vec3 t=exp(-((BR+BO)*(od.x+ol.x)+BM*1.1*(od.y+ol.y)));sR+=d.x*t;sM+=d.y*t;}
 return 22.*(sR*BR*pr+sM*BM*pm);}`;

export class Sky {
  constructor(r) {
    this.r = r; const mk = (n, o = {}) => new T.WebGLRenderTarget(n, n, { type: T.HalfFloatType, depthBuffer: false, ...o });
    this.lut = mk(pick(64, 96, 128)); this.N = pick(384, 640, 1024); this.c = [mk(this.N), mk(this.N)]; this.back = 0; this.slice = 0; this.S = pick(24, 24, 20);
    this.cam = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1); this.sc = new T.Scene(); this.q = new T.Mesh(new T.PlaneGeometry(2, 2)); this.q.frustumCulled = false; this.sc.add(this.q);
    this.p = { mie: { value: 1 }, tint: { value: new T.Color(1, 1, 1) }, gain: { value: 1 }, night: { value: new T.Color(0, 0, 0) } };
    this.lutM = new T.ShaderMaterial({ depthTest: false, uniforms: { uSunDir: G.uSunDir, ...this.p }, vertexShader: VS, fragmentShader: `varying vec2 vUv;uniform vec3 uSunDir,tint,night;uniform float mie,gain;${UNHEMI}${ATMO}
      void main(){vec3 d=unhemi(vUv);vec3 c=atmo(d,uSunDir,mie)*gain;float l=dot(c,vec3(.3,.5,.2));c=mix(vec3(l),c,.9)*tint+night*(.35+.65*pow(1.-d.y,3.));gl_FragColor=vec4(c,1.);}` });
    // 3D-Rauschen (Perlin-Worley, kachelbar)
    const n = 48, dat = new Uint8Array(n * n * n * 2), R = rng(5), cells = {};
    const wor = (x, y, z, P) => { const c = cells[P] || (cells[P] = Float32Array.from({ length: P * P * P * 3 }, () => R())); const ix = Math.floor(x * P), iy = Math.floor(y * P), iz = Math.floor(z * P); let m = 9; for (let k = -1; k < 2; k++) for (let j = -1; j < 2; j++) for (let i = -1; i < 2; i++) { const a = (ix + i + P) % P, b = (iy + j + P) % P, d = (iz + k + P) % P, o = (a + b * P + d * P * P) * 3; const dx = ix + i + c[o] - x * P, dy = iy + j + c[o + 1] - y * P, dz = iz + k + c[o + 2] - z * P, q = dx * dx + dy * dy + dz * dz; if (q < m) m = q; } return 1 - Math.min(1, Math.sqrt(m)); };
    const lat = {}; const val = (x, y, z, P) => { const c = lat[P] || (lat[P] = Float32Array.from({ length: P * P * P }, () => R())); x *= P; y *= P; z *= P; const i = Math.floor(x), j = Math.floor(y), k = Math.floor(z), s = t => t * t * (3 - 2 * t), u = s(x - i), v = s(y - j), w = s(z - k), g = (a, b, d) => c[(i + a) % P + ((j + b) % P) * P + ((k + d) % P) * P * P], m = (a, b, t) => a + (b - a) * t; return m(m(m(g(0, 0, 0), g(1, 0, 0), u), m(g(0, 1, 0), g(1, 1, 0), u), v), m(m(g(0, 0, 1), g(1, 0, 1), u), m(g(0, 1, 1), g(1, 1, 1), u), v), w); };
    let q = 0; for (let z = 0; z < n; z++) for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const a = x / n, b = y / n, c = z / n; const p = val(a, b, c, 4) * .55 + val(a, b, c, 8) * .3 + val(a, b, c, 16) * .15, w = wor(a, b, c, 4) * .65 + wor(a, b, c, 8) * .35; dat[q++] = 255 * Math.min(1, Math.max(0, p * .55 + w * .5)); dat[q++] = 255 * (wor(a, b, c, 8) * .6 + wor(a, b, c, 12) * .4); }
    const t3 = new T.Data3DTexture(dat, n, n, n); t3.format = T.RGFormat; t3.minFilter = t3.magFilter = T.LinearFilter; t3.wrapS = t3.wrapT = t3.wrapR = T.RepeatWrapping; t3.unpackAlignment = 1; t3.needsUpdate = true;
    this.cp = { cov: { value: .5 }, dens: { value: 1 }, amb: { value: new T.Color(.5, .6, .8) }, lit: { value: new T.Color(1, 1, 1) }, T0: { value: 0 }, dark: { value: 1 } };
    this.cM = new T.ShaderMaterial({ depthTest: false, blending: T.NoBlending, uniforms: { N3: { value: t3 }, uSunDir: { value: new T.Vector3() }, uSkyLUT: G.uSkyLUT, ...this.cp }, vertexShader: VS, fragmentShader: `precision highp sampler3D;varying vec2 vUv;uniform sampler3D N3;uniform vec3 uSunDir,amb,lit;uniform float cov,dens,T0,dark;uniform sampler2D uSkyLUT;${UNHEMI}
      float den(vec3 p,bool hi){float y=(p.y-420.)/620.;if(y<0.||y>1.)return 0.;vec3 q=p*.00042+vec3(T0*.0042,0.,T0*.0021);
        float c=texture(N3,q*.27).r;float a=texture(N3,q).r;float prof=smoothstep(0.,.14,y)*smoothstep(1.,.35+.5*c,y);
        float d=(a*.62+c*.55)*prof-(1.-cov)*.92;if(d<=0.)return 0.;if(hi)d-=(1.-texture(N3,q*4.3+.3).g)*.17*(1.-.5*y);return clamp(d*3.2,0.,1.)*dens;}
      float hg(float m,float g){return (1.-g*g)/pow(1.+g*g-2.*g*m,1.5)*.0796;}
      void main(){vec3 rd=unhemi(vUv);float y=rd.y+.035;float t0=420./y,t1=1040./y;float fade=exp(-max(t0-1500.,0.)/5200.);if(rd.y<.004||fade<.01){gl_FragColor=vec4(0,0,0,1);return;}
        float n=float(STEPS),dt=(t1-t0)/n;dt=min(dt,170.);float jit=fract(52.9829*fract(dot(gl_FragCoord.xy,vec2(.06711,.00584))));
        float mu=dot(rd,uSunDir),ph=mix(hg(mu,.72),hg(mu,-.18),.4)*8.;float Tr=1.;vec3 L=vec3(0);vec3 r=vec3(rd.x,y,rd.z);
        for(int i=0;i<STEPS;i++){vec3 p=r*(t0+(float(i)+jit)*dt);float d=den(p,true);if(d>.002){float s=0.;vec3 l=normalize(uSunDir+vec3(0,.06,0));for(int j=1;j<=5;j++)s+=den(p+l*float(j*j)*13.,j<3)*float(j)*24.;
          float b=exp(-s*.02)*.75+exp(-s*.005)*.25;float pw=1.-.65*exp(-d*9.);float h=(p.y-420.)/620.;vec3 e=lit*b*pw*ph+amb*(.35+.75*h)*dark;float a=1.-exp(-d*dt*.02);L+=Tr*a*e;Tr*=1.-a;if(Tr<.012)break;}}
        gl_FragColor=vec4(L*fade,mix(1.,Tr,fade));}`, defines: { STEPS: pick(22, 32, 44) } });
    this.dome = new T.Mesh(new T.SphereGeometry(1, 48, 24), this.domeMat = new T.ShaderMaterial({ side: T.BackSide, depthWrite: false, uniforms: { ...G }, vertexShader: 'varying vec3 vD;void main(){vD=position;vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position*10.,1.);gl_Position=p.xyww;}',
      fragmentShader: `varying vec3 vD;uniform sampler2D uCloudA,uCloudB;uniform float uCloudMix,uStars;${GLSL.noise}${GLSL.sky}
      void main(){vec3 d=normalize(vD);vec3 c=skyAt(d);float mu=dot(d,uSunDir);vec4 cl=mix(texture2D(uCloudA,hemiUV(d)),texture2D(uCloudB,hemiUV(d)),uCloudMix);
       if(d.y<.0)cl=vec4(0,0,0,1);
       if(uStars>.01&&d.y>0.){vec3 q=d*190.;vec3 i=floor(q);float s=h12(i.xy+i.z*17.3);vec3 f=fract(q)-.5;c+=uStars*step(.992,s)*smoothstep(.35,.0,length(f))*(.5+.5*sin(uTime*2.+s*900.))*smoothstep(0.,.3,d.y);}
       float disc=smoothstep(.99955,.9998,mu);c+=uSunCol*(disc*14.+pow(max(mu,0.),700.)*.6+pow(max(mu,0.),40.)*.05);
       c=c*cl.a+cl.rgb+uFlash*(1.-cl.a*.75)*vec3(.7,.75,1.1)*(.4+.6*vf(d.xz*5.));
       // Horizontdunst
       float hz=1.-exp(-uFog.x*260./(max(d.y,0.)*3.+.06)*(.35+.65*smoothstep(.25,.0,d.y)));vec3 ins=skyAt(vec3(d.x,max(d.y,.05),d.z))*uFogTint+uSunCol*pow(max(mu,0.),8.)*.035+uFlash*vec3(.35,.4,.6);
       gl_FragColor=vec4(mix(c,ins,clamp(hz,0.,1.)),1.);}` })); this.dome.frustumCulled = false; this.dome.renderOrder = -10;
    G.uSkyLUT.value = this.lut.texture; G.uCloudA.value = this.c[0].texture; G.uCloudB.value = this.c[1].texture;
    this.pm = new T.PMREMGenerator(r); this.envS = new T.Scene(); this.envDome = new T.Mesh(this.dome.geometry, this.domeMat); this.envDome.frustumCulled = false; this.envS.add(this.envDome); this.envRT = null;
    for (const c of this.c) { r.setRenderTarget(c); r.setClearColor(0, 1); r.clear(); } r.setRenderTarget(null);
  }
  pass(m, rt) { this.q.material = m; this.r.setRenderTarget(rt); this.r.render(this.sc, this.cam); }
  update(time, full) {
    const r = this.r, ac = r.autoClear; r.autoClear = false; this.pass(this.lutM, this.lut);
    const reps = full ? this.S : 1;
    for (let k = 0; k < reps; k++) {
      if (this.slice === 0) { this.cp.T0.value = time; this.cM.uniforms.uSunDir.value.copy(G.uSunDir.value); }
      const rt = this.c[this.back], h = Math.ceil(this.N / this.S); rt.scissorTest = true; rt.scissor.set(0, this.slice * h, this.N, h); this.pass(this.cM, rt); rt.scissorTest = false;
      // Mischung läuft zum jeweils fertigen Puffer
      this.slice++; if (this.slice >= this.S) { this.slice = 0; this.back ^= 1; this.mixT = this.back ? 0 : 1; if (full) G.uCloudMix.value = this.mixT; }
    }
    r.setRenderTarget(null); r.autoClear = ac;
    if (this.mixT !== undefined) { const m = G.uCloudMix, s = 1 / (this.S * .8); m.value = this.mixT > m.value ? Math.min(this.mixT, m.value + s) : Math.max(this.mixT, m.value - s); }
  }
  env(scene) { const n = this.pm.fromScene(this.envS, 0, .1, 100); if (this.envRT) this.envRT.dispose(); this.envRT = n; scene.environment = n.texture; }
}
