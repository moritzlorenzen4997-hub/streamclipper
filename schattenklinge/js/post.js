// Nachbearbeitung: AO, Motion Blur aus der Tiefe, Bloom, Lichtstrahlen, Color Grading je Tal
import { THREE as T, G, pick, Q } from './core.js';
const VS = 'varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}';
const sm = (u, f, d) => new T.ShaderMaterial({ uniforms: u, vertexShader: VS, fragmentShader: 'varying vec2 vUv;\n' + f, depthTest: false, depthWrite: false, blending: T.NoBlending, defines: d || {} });
const v = x => ({ value: x });

export class Post {
  constructor(r) {
    this.r = r; this.cam = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1); this.sc = new T.Scene(); this.q = new T.Mesh(new T.PlaneGeometry(2, 2)); this.q.frustumCulled = false; this.sc.add(this.q);
    this.blur = 1; this.prev = new T.Matrix4(); this.vp = new T.Matrix4(); this.first = true;
    const H = `uniform sampler2D tD;uniform mat4 iVP,iP;uniform vec2 px;`;
    this.ao = sm({ tD: v(null), iP: v(new T.Matrix4()), P: v(new T.Matrix4()), px: v(new T.Vector2()), iVP: v(null) }, `${H}uniform mat4 P;vec3 vp(vec2 u){vec4 q=iP*vec4(vec3(u,texture2D(tD,u).r)*2.-1.,1.);return q.xyz/q.w;}
      void main(){vec3 p=vp(vUv);if(p.z<-60.){gl_FragColor=vec4(1);return;}vec3 a=vp(vUv+vec2(px.x,0)),b=vp(vUv-vec2(px.x,0)),c=vp(vUv+vec2(0,px.y)),d=vp(vUv-vec2(0,px.y));vec3 dx=abs(a.z-p.z)<abs(b.z-p.z)?a-p:p-b,dy=abs(c.z-p.z)<abs(d.z-p.z)?c-p:p-d;vec3 n=normalize(cross(dx,dy));
      float j=fract(52.9829*fract(dot(gl_FragCoord.xy,vec2(.06711,.00584)))),o=0.;float R=.75;float rs=R*P[1][1]*.5/-p.z;rs=min(rs,.18);for(int i=0;i<10;i++){float t=(float(i)+j)/10.,an=(float(i)+j)*2.4;vec2 u=vUv+vec2(cos(an)*P[0][0]/P[1][1],sin(an))*t*rs;vec3 q=vp(u)-p;float l=length(q);o+=max(dot(q/l,n)-.12,0.)*smoothstep(R*1.6,R*.3,l);}
      gl_FragColor=vec4(clamp(1.-o*.21,0.,1.));}`);
    this.mb = sm({ tC: v(null), tD: v(null), tA: v(null), iVP: v(new T.Matrix4()), pVP: v(new T.Matrix4()), amt: v(.5), px: v(new T.Vector2()), iP: v(null), hasAO: v(0) }, `${H}uniform sampler2D tC,tA;uniform mat4 pVP;uniform float amt,hasAO;
      vec3 ok(vec3 c){return vec3(c.r>=0.&&c.r<=65000.?min(c.r,40.):0.,c.g>=0.&&c.g<=65000.?min(c.g,40.):0.,c.b>=0.&&c.b<=65000.?min(c.b,40.):0.);}vec3 S(vec2 u){return ok(texture2D(tC,u).rgb);}
      void main(){vec4 c0=texture2D(tC,vUv);c0.a=c0.a>=0.&&c0.a<=1.?c0.a:0.;float d=texture2D(tD,vUv).r;vec4 w=iVP*vec4(vec3(vUv,d)*2.-1.,1.);w/=w.w;vec4 p=pVP*w;vec2 vel=vUv-(p.xy/p.w*.5+.5);if(p.w<=0.)vel=vec2(0);vel*=amt*c0.a;float l=length(vel);vel*=min(1.,.045/max(l,1e-5));
      vec3 c=S(vUv);if(l>px.x*.75){float j=fract(52.9829*fract(dot(gl_FragCoord.xy,vec2(.06711,.00584))));float W=1.;for(int i=0;i<TAPS;i++){vec2 u=vUv+vel*((float(i)+j)/float(TAPS)-.5);vec4 s=texture2D(tC,u);float k=.05+(s.a>=0.&&s.a<=1.?s.a:0.)*.95;c+=ok(s.rgb)*k;W+=k;}c/=W;}
      if(hasAO>.5){float a=0.;for(int y=-1;y<2;y++)for(int x=-1;x<2;x++)a+=texture2D(tA,vUv+vec2(x,y)*px*2.).r;c*=mix(1.,a/9.,.9);}
      gl_FragColor=vec4(max(c,0.),1.);}`, { TAPS: pick(6, 8, 14) });
    this.dn = sm({ tC: v(null), px: v(new T.Vector2()), first: v(0) }, `uniform sampler2D tC;uniform vec2 px;uniform float first;vec3 k(vec3 c){if(first>.5){float l=max(c.r,max(c.g,c.b));c*=smoothstep(.75,2.2,l)*min(1.,9./max(l,.01));}return c;}
      void main(){vec3 c=k(texture2D(tC,vUv).rgb)*4.;c+=k(texture2D(tC,vUv+px).rgb)+k(texture2D(tC,vUv-px).rgb)+k(texture2D(tC,vUv+vec2(px.x,-px.y)).rgb)+k(texture2D(tC,vUv+vec2(-px.x,px.y)).rgb);gl_FragColor=vec4(c/8.,1.);}`);
    this.up = sm({ tC: v(null), px: v(new T.Vector2()), k: v(1) }, `uniform sampler2D tC;uniform vec2 px;uniform float k;void main(){vec3 c=vec3(0);c+=texture2D(tC,vUv+vec2(px.x*2.,0)).rgb+texture2D(tC,vUv-vec2(px.x*2.,0)).rgb+texture2D(tC,vUv+vec2(0,px.y*2.)).rgb+texture2D(tC,vUv-vec2(0,px.y*2.)).rgb;c+=2.*(texture2D(tC,vUv+px).rgb+texture2D(tC,vUv-px).rgb+texture2D(tC,vUv+vec2(px.x,-px.y)).rgb+texture2D(tC,vUv+vec2(-px.x,px.y)).rgb);gl_FragColor=vec4(c/12.*k,1.);}`); this.up.blending = T.AdditiveBlending;
    this.ray = sm({ tC: v(null), tD: v(null), sp: v(new T.Vector2()), k: v(0) }, `uniform sampler2D tC,tD;uniform vec2 sp;uniform float k;void main(){vec2 u=vUv,d=(sp-vUv)/20.;float j=fract(52.9829*fract(dot(gl_FragCoord.xy,vec2(.06711,.00584))));u+=d*j;vec3 c=vec3(0);float w=1.;for(int i=0;i<20;i++){float s=step(.99999,texture2D(tD,u).r);c+=clamp(texture2D(tC,u).rgb,0.,5.)*s*w;w*=.94;u+=d;}gl_FragColor=vec4(c*k/14.,1.);}`);
    this.g = { lift: v(new T.Vector3()), gamma: v(new T.Vector3(1, 1, 1)), gain: v(new T.Vector3(1, 1, 1)), sat: v(1), con: v(1), exp: v(1), hurt: v(0), curse: v(0), vig: v(.35), fade: v(0) };
    this.fin = sm({ tC: v(null), tB: v(null), tR: v(null), t: G.uTime, asp: v(1), px: v(new T.Vector2()), ...this.g }, `uniform sampler2D tC,tB,tR;uniform vec3 lift,gamma,gain;uniform float sat,con,exp_,hurt,curse,vig,t,asp,fade;uniform vec2 px;
      vec3 aces(vec3 c){const mat3 a=mat3(.59719,.076,.0284,.35458,.90834,.13383,.04823,.01566,.83777),b=mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602);c=a*c;c=(c*(c+.0245786)-.000090537)/(c*(.983729*c+.4329510)+.238081);return clamp(b*c,0.,1.);}
      void main(){vec2 q=vUv-.5;float r2=dot(q,q);vec2 ca=q*r2*(.006+curse*.03);vec3 c=vec3(texture2D(tC,vUv-ca).r,texture2D(tC,vUv).g,texture2D(tC,vUv+ca).b);
       vec3 n=texture2D(tC,vUv+vec2(px.x,0)).rgb+texture2D(tC,vUv-vec2(px.x,0)).rgb+texture2D(tC,vUv+vec2(0,px.y)).rgb+texture2D(tC,vUv-vec2(0,px.y)).rgb;c=max(c+clamp(c-n*.25,-.08,.08)*.55,0.);
       c+=texture2D(tB,vUv).rgb*.16+texture2D(tR,vUv).rgb;c*=exp_;c=aces(c*1.45);
       c=pow(max(c,0.),vec3(1./2.2));
       // Lift / Gamma / Gain, Kontrast, Sättigung
       c=c*gain+lift*(1.-c);c=pow(max(c,0.),1./gamma);c=(c-.5)*con+.5;float l=dot(c,vec3(.299,.587,.114));c=mix(vec3(l),c,sat*(1.-curse*.55));
       float vg=smoothstep(.85,.2,length(q*vec2(mix(1.,asp,.4),1.)));c*=mix(1.,vg,vig+curse*.45);
       c=mix(c,vec3(.45,.02,.02)*(.5+l),hurt*smoothstep(.15,.75,length(q)));c=mix(c,c*vec3(.75,.55,1.05),curse*.7);
       float g=fract(sin(dot(gl_FragCoord.xy+fract(t)*91.,vec2(12.9898,78.233)))*43758.5453)-.5;c+=g*.022;gl_FragColor=vec4(clamp(c,0.,1.)*(1.-fade),1.);}`);
    this.fin.uniforms.exp_ = this.g.exp; this.scale = 1; this.ms = this.testMs(pick(0, 2, 4));
  }
  // Manche Handy-Treiber liefern mit Kantenglättung und Tiefentextur nur Schwarz: kurz ausprobieren, sonst ohne
  testMs(n) {
    if (!n) return 0; const r = this.r, d = new T.DepthTexture(16, 16); d.type = T.UnsignedIntType; const t = new T.WebGLRenderTarget(16, 16, { type: T.HalfFloatType, depthTexture: d, samples: n }), m = new T.MeshBasicMaterial({ color: 0xffffff, depthTest: false }), b = new Uint16Array(4);
    try { this.pass(m, t); r.readRenderTargetPixels(t, 8, 8, 1, 1, b); } catch (e) {} r.setRenderTarget(null); t.dispose(); d.dispose(); m.dispose(); return b[0] > 14000 ? n : 0;
  }
  size(w, h) {
    for (const t of this.all || []) t.dispose(); if (this.rt) { this.rt.depthTexture.dispose(); }
    this.w = w; this.h = h; const o = { type: T.HalfFloatType, depthBuffer: false }, mk = (a, b) => new T.WebGLRenderTarget(Math.max(2, a | 0), Math.max(2, b | 0), o);
    const d = new T.DepthTexture(w, h); d.type = T.UnsignedIntType; this.rt = new T.WebGLRenderTarget(w, h, { type: T.HalfFloatType, depthTexture: d, samples: this.ms });
    this.a = mk(w, h); this.oA = pick(0, 0, 1) ? mk(w / 2, h / 2) : null; this.b = []; let x = w / 2, y = h / 2; for (let i = 0; i < pick(4, 5, 6); i++) { this.b.push(mk(x, y)); x /= 2; y /= 2; } this.rr = mk(w / 4, h / 4); this.all = [this.rt, this.a, this.rr, ...this.b]; if (this.oA) this.all.push(this.oA); this.first = true;
  }
  pass(m, rt) { this.q.material = m; this.r.setRenderTarget(rt); this.r.render(this.sc, this.cam); }
  render(scene, cam, dt) {
    const r = this.r; r.info.reset(); r.setRenderTarget(this.rt); r.autoClear = true; r.render(scene, cam); r.autoClear = false;
    this.vp.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse); if (this.first) { this.prev.copy(this.vp); this.first = false; }
    const d = this.rt.depthTexture, px = [1 / this.w, 1 / this.h];
    if (this.oA) { const u = this.ao.uniforms; u.tD.value = d; u.iP.value.copy(cam.projectionMatrixInverse); u.P.value.copy(cam.projectionMatrix); u.px.value.set(...px); this.pass(this.ao, this.oA); }
    { const u = this.mb.uniforms; u.tC.value = this.rt.texture; u.tD.value = d; u.tA.value = this.oA && this.oA.texture; u.hasAO.value = this.oA ? 1 : 0; u.iVP.value.copy(this.vp).invert(); u.pVP.value.copy(this.prev); u.amt.value = this.blur * Math.min(1.2, .013 / Math.max(dt, .004)); u.px.value.set(...px); this.pass(this.mb, this.a); }
    this.prev.copy(this.vp);
    let s = this.a; this.b.forEach((t, i) => { const u = this.dn.uniforms; u.tC.value = s.texture; u.px.value.set(1 / s.width, 1 / s.height); u.first.value = i ? 0 : 1; this.pass(this.dn, t); s = t; });
    for (let i = this.b.length - 1; i > 0; i--) { const u = this.up.uniforms; u.tC.value = this.b[i].texture; u.px.value.set(.5 / this.b[i].width, .5 / this.b[i].height); u.k.value = .9; this.pass(this.up, this.b[i - 1]); }
    const p = G.uSunDir.value.clone().multiplyScalar(1000).add(cam.position).project(cam), f = p.z < 1 ? Math.max(0, 1 - Math.max(Math.abs(p.x), Math.abs(p.y)) / 1.7) : 0;
    { const u = this.ray.uniforms; u.tC.value = this.a.texture; u.tD.value = d; u.sp.value.set(p.x * .5 + .5, p.y * .5 + .5); u.k.value = f * .3; if (f > 0) this.pass(this.ray, this.rr); else { r.setRenderTarget(this.rr); r.setClearColor(0, 1); r.clear(); } }
    { const u = this.fin.uniforms; u.tC.value = this.a.texture; u.tB.value = this.b[0].texture; u.tR.value = this.rr.texture; u.asp.value = this.w / this.h; u.px.value.set(...px); this.pass(this.fin, null); }
    r.autoClear = true;
  }
}
