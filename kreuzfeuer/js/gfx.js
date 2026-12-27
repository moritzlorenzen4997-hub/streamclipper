// Grafik-Pipeline: Himmel/Streuung, Gelände mit Erosion, Wellen, volumetrische Wolken, Bewegungsunschärfe, Bloom, Farbkorrektur.
(function () {
  const T = THREE, { noise2, noise3, fbm2, erosion, lin, U, CONST: C } = KF, H = C.HALF, A = C.ARM, E = C.END;
  const SUN = new T.Vector3(-0.55, 0.72, 0.16).normalize(), glv = v => `vec3(${[...v].map(n => n.toFixed(4))})`;
  // Einfachstreuung nach Rayleigh und Mie; dieselben Koeffizienten für Himmel, Spiegelung und Luftperspektive
  const SKY = `
  const vec3 SUN=${glv([SUN.x, SUN.y, SUN.z])};const vec3 BR=vec3(5.8,13.5,33.1)*1e-3;const vec3 BM=vec3(21.)*1e-3;
  float phR(float c){return .0597*(1.+c*c);}float phM(float c){const float g=.76;return .1194*(1.-g*g)*(1.+c*c)/((2.+g*g)*pow(1.+g*g-2.*g*c,1.5));}
  vec3 sunTint(){float m=1./(max(SUN.y,.02)+.05);return exp(-(BR*8.+BM*1.2)*m*.55);}
  vec3 sky(vec3 d){float c=dot(d,SUN),y=max(d.y,0.),m=1./(y+.12*pow(1.-y,3.)+.02);vec3 oR=BR*8.*m,oM=BM*1.2*m,ex=exp(-(oR+oM));vec3 s=(oR*phR(c)+oM*phM(c))/(oR+oM)*(1.-ex)*20.*sunTint();s+=vec3(.03,.06,.12);return mix(s,vec3(.10,.17,.20),smoothstep(0.,-.25,d.y));}
  vec3 aerial(vec3 col,vec3 ro,vec3 p){vec3 v=p-ro;float t=length(v);v/=t;float hh=exp(-max(p.y,0.)*.16),d=max(t-AIR,0.)*hh;vec3 ex=exp(-(BR*.8+BM*.35)*d);float c=dot(v,SUN);vec3 ins=(BR*phR(c)+BM*phM(c)*.6)/(BR+BM)*16.*sunTint()+vec3(.10,.17,.25);return col*ex+ins*(1.-ex);}`;
  const FS = 'varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}';

  // ---- Rauschtexturen ----
  function textures() {
    const n = 256, d = new Uint8Array(n * n * 4), h = new Float32Array(n * n), P = 4;
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const u = x / n * P, v = y / n * P, e = 0.02, f = fbm2(u, v, 5, P), sx = (fbm2(u + e, v, 3, P) - fbm2(u - e, v, 3, P)) / (2 * e), sy = (fbm2(u, v + e, 3, P) - fbm2(u, v - e, 3, P)) / (2 * e); h[y * n + x] = f * 0.8 + erosion(u * 2, v * 2, sx * 1.6, sy * 1.6, 4, P * 2) * 0.55; d[(y * n + x) * 4 + 1] = 128 + f * 170; }
    let lo = 9, hi = -9; h.forEach(v => { lo = Math.min(lo, v); hi = Math.max(hi, v); });
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const i = y * n + x, k = 110 / (hi - lo); d[i * 4] = (h[i] - lo) / (hi - lo) * 255; const gx = h[y * n + (x + 1) % n] - h[y * n + (x + n - 1) % n], gy = h[(y + 1) % n * n + x] - h[(y + n - 1) % n * n + x]; d[i * 4 + 2] = Math.max(0, Math.min(255, 128 + gx * k * 5)); d[i * 4 + 3] = Math.max(0, Math.min(255, 128 + gy * k * 5)); }
    const t = new T.DataTexture(d, n, n); t.wrapS = t.wrapT = T.RepeatWrapping; t.magFilter = T.LinearFilter; t.minFilter = T.LinearMipmapLinearFilter; t.generateMipmaps = true; t.anisotropy = 4; t.needsUpdate = true; U.nTex.value = t;
    // 3D: Perlin-Worley für Wolken
    const m = 40, v3 = new Uint8Array(m * m * m), W = 5, cell = []; let s = 77; for (let i = 0; i < W * W * W * 3; i++) { s = s * 16807 % 2147483647; cell.push(s / 2147483647); }
    for (let z = 0; z < m; z++) for (let y = 0; y < m; y++) for (let x = 0; x < m; x++) { const a = x / m * W, b = y / m * W, c = z / m * W, X = a | 0, Y = b | 0, Z = c | 0; let w = 9; for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (let k = -1; k < 2; k++) { const q = (((X + i + W) % W) + W * (((Y + j + W) % W) + W * ((Z + k + W) % W))) * 3, r = (X + i + cell[q] - a) ** 2 + (Y + j + cell[q + 1] - b) ** 2 + (Z + k + cell[q + 2] - c) ** 2; if (r < w) w = r; } const p = noise3(a * 0.8, b * 0.8, c * 0.8, 4) * 0.5 + noise3(a * 1.6, b * 1.6, c * 1.6, 8) * 0.25; v3[x + m * (y + m * z)] = Math.max(0, Math.min(255, (0.62 * (1 - Math.sqrt(w)) + 0.38 * (0.5 + p)) * 255)); }
    const t3 = new T.Data3DTexture(v3, m, m, m); t3.format = T.RedFormat; t3.type = T.UnsignedByteType; t3.wrapS = t3.wrapT = t3.wrapR = T.RepeatWrapping; t3.minFilter = t3.magFilter = T.LinearFilter; t3.unpackAlignment = 1; t3.needsUpdate = true; return t3;
  }

  // ---- Gelände ----
  const box = (x, z, a, b) => { const p = Math.abs(x) - a, q = Math.abs(z) - b; return Math.hypot(Math.max(p, 0), Math.max(q, 0)) + Math.min(Math.max(p, q), 0); }, smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; };
  const cross = (x, z) => smin(smin(box(x, z, A - 0.3, E - 0.3), box(x, z, E - 0.3, A - 0.3), 1.6), box(x, z, H - 0.5, H - 0.5), 1.2) - 0.75;
  const st = (a, b, x) => { x = Math.max(0, Math.min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
  // Fluss um die Mitte und rundes Becken: negativ = im Wasser
  const river = (x, z) => { const p = Math.max(Math.abs(x), Math.abs(z)), mid = (C.RING + H) / 2; return Math.min(Math.abs(p - mid) - (H - C.RING) / 2, Math.hypot(x, z) - C.POOL); };
  function massif(x, z) { const qx = Math.abs(x) - 15.5, qz = Math.abs(z) - 15.5, k = 1 - st(1, 8.2, Math.hypot(qx, qz) + fbm2(x * 0.35 + 9, z * 0.35, 3) * 2.6); return k * k * (4.2 + 1.6 * noise2(x * 0.3, z * 0.3 + 5)); }
  function height(x, z) {
    const d = cross(x, z) + fbm2(x * 0.55, z * 0.55, 3) * 0.55; if (d < 0) { const w = river(x, z) + fbm2(x * 1.3, z * 1.3, 2) * 0.10; return fbm2(x * 0.8, z * 0.8, 3) * 0.05 * st(0, 0.5, w) - st(0.10, -0.42, w) * 2.1; }
    const cliff = -st(0, 2.4, d) * 2.7, m = massif(x, z) * st(0.6, 2.6, d); let y = cliff + m; const e = 0.05;
    const sx = -(massif(x + e, z) - massif(x - e, z)) / (2 * e) + (cross(x + e, z) - cross(x - e, z)) / (2 * e) * 0.8 * (1 - st(1.6, 3, d)), sz = -(massif(x, z + e) - massif(x, z - e)) / (2 * e) + (cross(x, z + e) - cross(x, z - e)) / (2 * e) * 0.8 * (1 - st(1.6, 3, d));
    return y + erosion(x * 0.62, z * 0.62, sx * 0.9, sz * 0.9, 5) * 0.75 * st(0.15, 1.3, d) * (0.35 + Math.min(1, m * 0.5 + st(0, 1, d) * (1 - st(2, 3.4, d))));
  }
  const NEST = `float vn(vec2 p){return texture2D(nTex,p).g;}`;
  function terrain() {
    const S = 64, N = 256, M = 256, g = new T.PlaneGeometry(S, S, N, N); g.rotateX(-Math.PI / 2); const p = g.attributes.position, hm = new Uint8Array(M * M), w = v => { const u = Math.abs(v) / 32; return Math.sign(v) * 32 * (0.55 * u + 0.45 * u * u * u); }; // Netz zur Mitte hin dichter
    for (let i = 0; i < p.count; i++) { const x = w(p.getX(i)), z = w(p.getZ(i)); p.setXYZ(i, x, height(x, z), z); } g.computeVertexNormals();
    for (let j = 0; j < M; j++) for (let i = 0; i < M; i++) hm[j * M + i] = Math.max(0, Math.min(255, (height(((i + 0.5) / M - 0.5) * S, ((j + 0.5) / M - 0.5) * S) + 3) / 4 * 255));
    const ht = new T.DataTexture(hm, M, M, T.RedFormat); ht.unpackAlignment = 1; ht.magFilter = ht.minFilter = T.LinearFilter; ht.needsUpdate = true;
    const m = new T.MeshStandardMaterial({ envMapIntensity: 0.75 }); U.dial = { value: 0 };
    m.onBeforeCompile = s => {
      s.uniforms.nTex = U.nTex; s.uniforms.time = U.time; s.uniforms.dial = U.dial;
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vW;varying vec3 vN2;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvW=position;vN2=normal;');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
        varying vec3 vW;varying vec3 vN2;uniform sampler2D nTex;uniform float time,dial;float gR;vec3 gN,gE;${NEST}
        float hs(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);}`)
      .replace('#include <map_fragment>', `
        vec2 q=vW.xz;vec4 a=texture2D(nTex,q*.115),b=texture2D(nTex,q*.43+.3),c=texture2D(nTex,q*.031+.17);float w=(b.g-.5)*1.6+(a.r-.5)*2.;gE=vec3(0.);
        vec2 aq=abs(q);bool vert=aq.y>aq.x;float slope=1.-normalize(vN2).y;
        // vier Lebensräume
        vec3 grass=mix(vec3(.105,.26,.030),vec3(.30,.44,.055),a.r*.75+b.g*.45-.1);grass=mix(grass,vec3(.42,.40,.10),smoothstep(.56,.75,c.g)*.55);
        vec3 lava=mix(vec3(.15,.052,.036),vec3(.42,.155,.085),a.r*.8+b.r*.3);vec3 moss=mix(vec3(.025,.16,.095),vec3(.12,.36,.19),a.r*.8+b.g*.3);vec3 sand=mix(vec3(.50,.32,.13),vec3(.84,.62,.31),a.r*.75+b.g*.35);
        vec3 al=vert?(q.y>0.?grass:lava):(q.x>0.?sand:moss);float ro=vert?(q.y>0.?.86:.72):.9,bu=1.;
        // ausgetretene Wege vor den Türmen
        float lx=vert?aq.x:aq.y,lz=vert?aq.y:aq.x;float path=smoothstep(1.62,1.34,abs(lx-4.)+w*.3)*smoothstep(${(H - 1).toFixed(1)},${H.toFixed(1)},lz)*(1.-smoothstep(${(C.SIDE_Z - 0.3).toFixed(1)},${(C.SIDE_Z + 0.5).toFixed(1)},lz));vec3 dirt=mix(vec3(.30,.19,.095),vec3(.62,.44,.25),a.r+b.g*.3);if(vert&&q.y<0.)dirt=dirt*vec3(1.12,.86,.74)+.05;
        // Spielfeld: helle Steinplatten, je Seite leicht getönt, die beiden Bahnen als Plattenweg
        float pm=smoothstep(.10,-.10,max(lx-5.85,lz-${(E - 0.35).toFixed(2)})+w*.10)*step(${(H - 0.6).toFixed(1)},lz);vec2 tq=vec2(lx*sign(vert?q.x:q.y),lz)+.5,ti=floor(tq),tf=fract(tq);float ln=step(abs(lx-4.),.5);if(ln>.5){tq=vec2(0.,lz*.5+hs(ti.xx)*.7);ti=vec2(ti.x,floor(tq.y)+40.);tf=vec2(tf.x,fract(tq.y));}
        float ty=(ln>.5?2.:1.),ex0=min(tf.x,1.-tf.x),ey0=min(tf.y,1.-tf.y)*ty,te=min(ex0,ey0)+(b.g-.5)*.035,tg=smoothstep(.012,.055,te),id0=hs(ti+(vert?0.:31.)+step(0.,vert?q.y:q.x)*17.),up=step(.90,id0)*(1.-ln);
        vec3 tb=vert?(q.y>0.?vec3(.66,.49,.30):vec3(.62,.40,.28)):(q.x>0.?vec3(.68,.52,.28):vec3(.44,.48,.34));tb=mix(vec3(dot(tb,vec3(.34,.5,.16))),tb,.62)*.74;vec3 tc=tb*(.90+.14*id0+.07*mod(ti.x+ti.y,2.)*(1.-ln))*(.93+.14*b.r);tc=mix(tc,tb*1.24,ln*.75+up*.45);tc*=mix(.60,1.,tg);tc*=1.+.16*(up+ln*.5)*(smoothstep(.2,.05,tf.y*ty)-smoothstep(.2,.05,(1.-tf.y)*ty));
        { // Verwitterung: Risse, ausgebrochene Platten, Schlamm in den Senken
        float ck=abs(texture2D(nTex,q*.19+.13).r+(c.g-.5)*.22-.5),cz=smoothstep(.40,.62,texture2D(nTex,q*.07+.4).b);float cr=smoothstep(.022,.004,ck)*cz;tc*=1.-.62*cr;float br=step(.93,hs(ti.yx+9.))*(1.-ln)*smoothstep(.30,.55,a.r+b.g*.4);vec3 mud=mix(vec3(.20,.145,.09),vec3(.36,.27,.17),b.r);tc=mix(tc,mud,br*.85);float md=smoothstep(.56,.80,texture2D(nTex,q*.045+.7).r+(c.r-.5)*.35);tc=mix(tc,mud*1.1,md*.62);tc*=.80+.42*c.r*b.g+.10*a.g;tc=mix(tc,tc*vec3(.55,.62,.42),(1.-tg)*.7);}
        float ms=smoothstep(.60,.78,a.g+c.g*.35)*(1.-ln*.6);if(vert&&q.y>0.||!vert&&q.x<0.)tc=mix(tc,vec3(.30,.36,.10),ms*.55);al=mix(al,tc,pm);ro=mix(ro,.82,pm);bu=mix(bu,.22,pm);path=pm;
        if(vert&&q.y<-${H.toFixed(1)}&&vW.y>-.2){float cr=smoothstep(.024,.0,abs(c.g+a.g*.35-.68));gE+=vec3(3.2,.75,.12)*cr*cr*(.6+.4*sin(time*1.4+q.x))*(1.-path);al*=1.-cr*.6;}
        // Felsen am Hang, nasser Sand am Ufer
        vec3 rk=mix(vec3(.16,.135,.12),vec3(.47,.41,.35),b.r*.8+a.r*.25);rk=mix(rk,rk*vec3(1.2,.82,.62),smoothstep(.35,.65,texture2D(nTex,vec2(q.x*.02,vW.y*.35)).g)*.7);float rf=smoothstep(.10,.30,slope+w*.05);al=mix(al,rk,rf);ro=mix(ro,.9,rf);bu=mix(bu,2.2,rf);
        vec3 peak=vec3(.72,.70,.66);al=mix(al,peak,smoothstep(3.1,4.2,vW.y+w*.4)*.8);
        float sh=smoothstep(-.35,-.85,vW.y+w*.12);al=mix(al,vec3(.55,.43,.26),sh*.75);float wet=smoothstep(-.8,-1.05,vW.y);al*=1.-wet*.5;ro=mix(ro,.25,wet);
        // Mitte: ringförmiges Pflaster mit glühenden Adern
        bu=mix(bu,.75,pm*(1.-rf));float ce=1.-smoothstep(-.35,.25,max(aq.x,aq.y)-${(C.RING - 0.1).toFixed(2)}+w*.2);gN=vec3(0.);
        if(ce>0.&&vW.y>-.3){float r=length(q),R=1.18,ri=floor(r/R),fr=fract(r/R),n=max(3.,floor(6.2832*(ri+.5)*R/1.55)),an=atan(q.y,q.x)/6.2832*n+hs(vec2(ri,3.)),fa=fract(an),id=hs(vec2(mod(floor(an),n),ri));
          float ex=min(fa,1.-fa)/n*6.2832*r,ey=min(fr,1.-fr)*R,e1=min(ex,ey)+(b.g-.5)*.10,gap=smoothstep(.03,.12,e1);vec3 stn=mix(vec3(.46,.38,.29),vec3(.62,.52,.39),id*.75+a.r*.2)*(.9+.2*b.r);stn=mix(stn,vec3(.16,.24,.08),smoothstep(.58,.76,a.g+c.g*.4-.12)*.4);stn=mix(vec3(dot(stn,vec3(.34,.5,.16))),stn,.6)*(.62+.36*c.r*b.g+.12*a.g);{float ck=abs(texture2D(nTex,q*.21+.3).r+(c.g-.5)*.22-.5);stn*=1.-.55*smoothstep(.020,.004,ck)*smoothstep(.35,.6,a.b);}stn=mix(stn*.42,stn,gap);
          float ring=smoothstep(.09,.0,abs(r-2.98)-.13);float ang=fract(atan(q.x,-q.y)/6.2832+.5);float on=step(1.-ang,dial);stn=mix(stn,vec3(.10,.07,.11),ring*.8);gE+=ce*ring*on*vec3(3.4,.32,1.35)*(.75+.25*sin(time*3.));
          float vein=smoothstep(.055,.0,abs(texture2D(nTex,q*.085+.55).g+(b.r-.5)*.12-.5))*exp(-r*r*.055);vein*=.22;gE+=ce*vein*vec3(2.6,.22,1.)*(.65+.35*sin(time*2.-r*1.6));stn*=1.-vein*.6;
          al=mix(al,stn,ce);ro=mix(ro,mix(.95,.5+.3*a.r,gap),ce);bu=mix(bu,.7,ce);vec2 dg=vec2(dFdx(gap),dFdy(gap));gN=vec3(dg*ce*1.6,0.);}
        // ziehende Wolkenschatten
        float cs=smoothstep(.46,.62,texture2D(nTex,q*.012+vec2(time*.0022,time*.0012)).g);al*=1.-.34*cs;
        al*=mix(.80+.36*a.r,1.,max(pm,ce));gR=ro;diffuseColor.rgb=al;`)
      .replace('#include <roughnessmap_fragment>', 'float roughnessFactor=clamp(gR+(b.r-.5)*.25,.08,1.);')
      .replace('#include <normal_fragment_maps>', 'vec2 nb=((a.ba-.502)*1.5+(b.ba-.502)*1.0+(texture2D(nTex,q*1.7).ba-.502)*.5)*bu;normal=normalize(normal-(viewMatrix*vec4(nb.x,0.,nb.y,0.)).xyz-vec3(gN.xy,0.));')
      .replace('#include <emissivemap_fragment>', 'totalEmissiveRadiance+=gE;');
    };
    const me = new T.Mesh(g, m); me.receiveShadow = true; me.castShadow = true; return { me, ht };
  }

  // ---- Wasser: Gerstner-Wellen, Fresnel, Glitzern, Brandung ----
  function water(ht) {
    const g = new T.PlaneGeometry(190, 190, 200, 200); g.rotateX(-Math.PI / 2);
    const m = new T.ShaderMaterial({ defines: { AIR: '30.' }, uniforms: { nTex: U.nTex, time: U.time, hm: { value: ht } }, vertexShader: `uniform float time;varying vec3 vW;varying vec3 vN;varying float vC;
      void wave(vec2 d,float L,float a,float s,inout vec3 p,inout vec3 n,vec2 x){d=normalize(d);float k=6.2832/L,f=k*dot(d,x)-sqrt(9.8*k)*time*.55,c=cos(f),q=s/k;p.xz+=d*q*c;p.y+=a*sin(f);n.xz-=d*k*a*c;n.y-=s*sin(f)*a*k;}
      void main(){vec3 p=vec3(position.x,-1.02,position.z),n=vec3(0.,1.,0.);vec2 x=p.xz;wave(vec2(1.,.45),9.,.085,.22,p,n,x);wave(vec2(.6,1.),5.6,.055,.2,p,n,x);wave(vec2(-.4,1.),3.7,.035,.18,p,n,x);wave(vec2(1.,-.55),2.6,.022,.15,p,n,x);wave(vec2(-1.,.2),13.,.07,.12,p,n,x);vC=p.y+1.02;vW=p;vN=n;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}`,
      fragmentShader: `${SKY}uniform sampler2D nTex,hm;uniform float time;varying vec3 vW;varying vec3 vN;varying float vC;
      void main(){vec2 q=vW.xz;vec4 a=texture2D(nTex,q*.09+vec2(time*.012,time*.007)),b=texture2D(nTex,q*.21-vec2(time*.017,-time*.011)),c=texture2D(nTex,q*.52+vec2(-time*.02,time*.026));
      vec2 r=(a.ba-.502)*.5+(b.ba-.502)*.42+(c.ba-.502)*.25;vec3 n=normalize(vec3(vN.x-r.x,vN.y,vN.z-r.y)),v=normalize(cameraPosition-vW);
      vec2 u=q/64.+.5;float h=(u.x>0.&&u.x<1.&&u.y>0.&&u.y<1.)?texture2D(hm,u).r*4.-3.:-3.;float de=max(-1.02-h,0.);
      float F=.02+.98*pow(1.-max(dot(n,v),0.),5.);vec3 deep=vec3(.004,.085,.13),shal=vec3(.05,.42,.42);vec3 body=mix(shal,deep,1.-exp(-de*1.5));body+=vec3(.02,.20,.18)*max(vC*3.2+.2,0.)*.6;body*=.55+.6*max(dot(n,SUN),0.);
      vec3 rd=reflect(-v,n);rd.y=abs(rd.y);vec3 col=mix(body,sky(rd),F);vec3 hv=normalize(v+SUN);float nh=max(dot(n,hv),0.);col+=sunTint()*(pow(nh,420.)*14.+pow(nh,60.)*.35);
      float l=de*3.2-time*.55+a.r*2.4;float surf=smoothstep(.55,1.,sin(l*3.1416)*.5+.5)*smoothstep(.95,.1,de)+smoothstep(.16,.02,de);float cr=smoothstep(.13,.24,vC+(b.r-.5)*.2)*.5;float fo=clamp((surf+cr)*smoothstep(.34,.62,c.r*.6+b.r*.5),0.,1.);col=mix(col,vec3(.86,.93,.95),fo*.85);
      gl_FragColor=vec4(col,1.);}` });
    const me = new T.Mesh(g, m); me.frustumCulled = false; return me;
  }

  // ---- Gras im Wind ----
  function grass(n) {
    const B = [], I = [], bl = 6; for (let i = 0; i < bl; i++) { const a = i * 2.4, r = 0.05 + 0.02 * i, x = Math.cos(a) * r, z = Math.sin(a) * r, w = 0.026, c = Math.cos(a * 1.7) * w, s = Math.sin(a * 1.7) * w, h = 0.2 + (i % 3) * 0.055, k = B.length / 3; B.push(x - c, 0, z - s, x + c, 0, z + s, x + Math.cos(a) * 0.045 - c * 0.6, h * 0.6, z + Math.sin(a) * 0.045 - s * 0.6, x + Math.cos(a) * 0.045 + c * 0.6, h * 0.6, z + Math.sin(a) * 0.045 + s * 0.6, x + Math.cos(a) * 0.11, h, z + Math.sin(a) * 0.11); I.push(k, k + 1, k + 2, k + 1, k + 3, k + 2, k + 2, k + 3, k + 4); }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(B, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(B.map((_, i) => i % 3 === 1 ? 1 : 0), 3)); g.setIndex(I);
    const m = new T.MeshStandardMaterial({ side: T.DoubleSide, roughness: 0.8, envMapIntensity: 0.6 }); m.onBeforeCompile = s => { s.uniforms.time = U.time; s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nuniform float time;varying float vH;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvH=position.y*4.;vec3 ip=instanceMatrix[3].xyz;float wi=sin(time*1.7+ip.x*.7+ip.z*.5)*.5+sin(time*3.1+ip.x*1.9)*.25;transformed.xz+=vec2(.09,.05)*wi*vH*vH;'); s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying float vH;').replace('#include <color_fragment>', '#include <color_fragment>\ndiffuseColor.rgb*=.42+.75*vH;').replace('#include <normal_fragment_begin>', 'vec3 normal=normalize((viewMatrix*vec4(0.,1.,0.,0.)).xyz);vec3 geometryNormal=normal;float faceDirection=1.;'); };
    const me = new T.InstancedMesh(g, m, n), o = new T.Object3D(); let s = 99, k = 0; const R = () => (s = s * 16807 % 2147483647) / 2147483647;
    for (let t = 0; t < n * 30 && k < n; t++) { const x = (R() - 0.5) * (A * 2 + 2), z = H + 0.3 + R() * (E - H + 0.8), d = cross(x, z), lane = Math.abs(Math.abs(x) - 4); if (d > 0.3 || (Math.abs(x) < 5.95 && z < E - 0.3) || fbm2(x * 0.45, z * 0.45, 2) * 1.2 + R() * 0.45 < (d > -1.1 ? -0.1 : 0.3) || (lane < 1.5 && z < 13.5) || Math.hypot(Math.abs(x) - 4, z - C.SIDE_Z) < 1.3 || Math.hypot(x, z - C.KING_Z) < 2) continue; o.position.set(x, height(x, z) - 0.01, z); o.rotation.y = R() * 6; const q = (d > -1.1 ? 1.15 : 0.75) + R() * 0.6; o.scale.set(q, q, q); o.updateMatrix(); me.setMatrixAt(k, o.matrix); const y = R(); me.setColorAt(k, new T.Color(0.17 + y * 0.17, 0.27 + y * 0.10, 0.075)); k++; }
    me.count = k; me.receiveShadow = true; me.frustumCulled = false; return me;
  }

  // ---- Nachbearbeitung ----
  const TIERS = { high: { name: 'Hoch', ao: 0.6, dpr: 2.25, msaa: 4, steps: 26, cres: 0.42, mb: 2, shadow: 2048, bloom: 1, grass: 1 }, mid: { name: 'Mittel', ao: 0.5, dpr: 1.5, msaa: 2, steps: 15, cres: 0.32, mb: 1, shadow: 1536, bloom: 1, grass: 0.5 }, low: { name: 'Niedrig', ao: 0, dpr: 1.1, msaa: 0, steps: 9, cres: 0.25, mb: 0, shadow: 1024, bloom: 0, grass: 0 } };
  class Post {
    constructor(r, t3) {
      this.r = r; this.cam = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1); this.q = new T.Mesh(new T.PlaneGeometry(2, 2)); this.q.frustumCulled = false; this.s = new T.Scene(); this.s.add(this.q); this.prev = new T.Matrix4(); this.vp = new T.Matrix4(); this.inv = new T.Matrix4(); this.first = true;
      const pass = (u, f, d) => new T.ShaderMaterial({ uniforms: u, defines: Object.assign({ AIR: '30.' }, d), vertexShader: FS, fragmentShader: f, depthTest: false, depthWrite: false, toneMapped: false }), v = x => ({ value: x }); const inv = v(this.inv), cp = v(new T.Vector3()), dt = this.dt = v(null);
      this.mC = pass({ inv, cp, dT: dt, n3: v(t3), time: U.time, hide: v(1), sz: v(new T.Vector2()) }, `${SKY}precision highp sampler3D;varying vec2 vUv;uniform mat4 inv;uniform vec3 cp;uniform sampler2D dT;uniform sampler3D n3;uniform float time,hide;uniform vec2 sz;
        float den(vec3 p,bool fine){vec2 a=abs(p.xz);float side=smoothstep(${(H + 0.1).toFixed(1)},${(H + 2.0).toFixed(1)},a.x)*(1.-smoothstep(${(H + 2).toFixed(1)},${(H + 6.5).toFixed(1)},a.y))*hide;float rim=smoothstep(12.,19.,a.x)*.62+smoothstep(${(E + 3).toFixed(1)},${(E + 9).toFixed(1)},a.y)*.6;float cov=clamp(max(side,rim),0.,1.);if(cov<.02)return 0.;
          float top=mix(2.6,4.6,smoothstep(${H.toFixed(1)},11.,a.x)),y=(p.y+.7)/top;float pr=smoothstep(0.,.18,y)*(1.-smoothstep(.45,1.,y));vec3 w=vec3(time*.10,-time*.03,time*.045);float n=texture(n3,(p+w)*.085).r;if(fine)n=n*.68+texture(n3,(p+w*2.2)*.27).r*.24+texture(n3,(p-w)*.7).r*.08;float th=mix(.80,.12,cov);return smoothstep(th,th+.26,n+side*.16)*pr;}
        void main(){float z=texture2D(dT,vUv).r;vec4 q=inv*vec4(vUv*2.-1.,z*2.-1.,1.);vec3 p=q.xyz/q.w,rd=p-cp;float T1=length(rd);rd/=T1;float t0=max(0.,(4.-cp.y)/rd.y),t1=min(T1,(-.8-cp.y)/rd.y);if(t1<=t0){gl_FragColor=vec4(0.,0.,0.,1.);return;}
        float n=float(STEPS),dl=(t1-t0)/n,j=fract(52.9829*fract(dot(gl_FragCoord.xy,vec2(.06711,.00584))));float t=t0+dl*j,tr=1.;vec3 L=vec3(0.),st=sunTint()*1.25;float c=dot(rd,SUN),ph=mix(phM(c)*2.2,.30,.62);
        for(int i=0;i<STEPS;i++){vec3 x=cp+rd*t;float d=den(x,true);if(d>.01){float s=den(x+SUN*.45,false)+den(x+SUN*1.1,false)*1.2+den(x+SUN*2.2,false)*1.4,be=exp(-s*1.15),po=1.-exp(-(d+s)*2.4);vec3 li=st*(be+.22*exp(-s*.3))*ph*3.4*mix(.6,1.,po)+vec3(.32,.42,.58)*(.45+.3*clamp(x.y/3.,0.,1.));float a=1.-exp(-d*dl*2.6);L+=li*a*tr;tr*=1.-a;if(tr<.015)break;}t+=dl;}
        gl_FragColor=vec4(L,tr);}`, { STEPS: 20 });
      // Umgebungsverschattung im Bildraum: Ecken, Fugen und Kontaktstellen werden dunkler
      this.mA = pass({ inv, cp, dT: dt, vp: v(this.vp), px: v(new T.Vector2()) }, `varying vec2 vUv;uniform mat4 inv,vp;uniform vec3 cp;uniform sampler2D dT;uniform vec2 px;
        vec3 P(vec2 u){vec4 q=inv*vec4(u*2.-1.,texture2D(dT,u).r*2.-1.,1.);return q.xyz/q.w;}
        void main(){vec3 p=P(vUv);if(p.y<-1.6){gl_FragColor=vec4(1.);return;}vec3 r=P(vUv+vec2(px.x,0.)),l=P(vUv-vec2(px.x,0.)),t=P(vUv+vec2(0.,px.y)),b=P(vUv-vec2(0.,px.y));vec3 dx=abs(r-p).y+length(r-p)<abs(l-p).y+length(l-p)?r-p:p-l,dy=length(t-p)<length(b-p)?t-p:p-b;vec3 n=normalize(cross(dx,dy));if(dot(n,cp-p)<0.)n=-n;
        float a=6.2832*fract(52.9829*fract(dot(gl_FragCoord.xy,vec2(.06711,.00584)))),o=0.;for(int i=0;i<12;i++){float f=(float(i)+.5)/12.,z=1.-f*.95,s=sqrt(1.-z*z),w=a+float(i)*2.39996;vec3 h=vec3(cos(w)*s,z,sin(w)*s);h=dot(h,n)<0.?reflect(h,n):h;h=normalize(h+n*.45);float R=.12+.75*fract(f*5.3+a);vec3 q=p+n*.03+h*R;vec4 c=vp*vec4(q,1.);vec2 u=c.xy/c.w*.5+.5;float d=distance(P(u),cp),e=distance(q,cp);o+=step(d+.03,e)*smoothstep(1.6,.5,e-d);}
        gl_FragColor=vec4(vec3(1.-o/12.),1.);}`);
      this.mB = pass({ t: v(null), d: v(new T.Vector2()), first: v(1) }, 'varying vec2 vUv;uniform sampler2D t;uniform vec2 d;uniform float first;vec3 g(vec2 o){vec3 c=texture2D(t,vUv+o*d).rgb;return first>.5?c*smoothstep(1.,2.2,max(c.r,max(c.g,c.b))):c;}void main(){gl_FragColor=vec4(min(g(vec2(0.))*.227+(g(vec2(1.38))+g(vec2(-1.38)))*.316+(g(vec2(3.23))+g(vec2(-3.23)))*.0703,vec3(8.)),1.);}');
      this.mF = pass({ inv, cp, dT: dt, sT: v(null), cT: v(null), bT: v(null), vT: v(null), aT: v(null), as: v(new T.Vector2()), tint: v(new T.Vector4()), pv: v(this.prev), sh: v(0), cs: v(new T.Vector2()), time: U.time, chaos: v(0), air: v(40) }, `uniform float air;
${SKY}varying vec2 vUv;uniform mat4 inv,pv;uniform vec3 cp;uniform sampler2D dT,sT,cT,bT,vT,aT;uniform vec2 as;uniform vec4 tint;uniform float sh,time,chaos;uniform vec2 cs;
        vec3 aces(vec3 x){mat3 a=mat3(.59719,.076,.0284,.35458,.90834,.13383,.04823,.01566,.83777),b=mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602);x=a*x;x=(x*(x+.0245786)-.000090537)/(x*(.983729*x+.432951)+.238081);return clamp(b*x,0.,1.);}
        void main(){float z=texture2D(dT,vUv).r;vec4 q=inv*vec4(vUv*2.-1.,z*2.-1.,1.);vec3 p=q.xyz/q.w;vec3 col=texture2D(sT,vUv).rgb;
        #if MB>0
        vec4 o=pv*vec4(p,1.);vec2 ve=vUv-(o.xy/o.w*.5+.5);
        #if MB>1
        vec4 ov=texture2D(vT,vUv);ve=mix(ve,ov.xy,ov.a);
        #endif
        ve*=sh;float l=length(ve);if(l>.045)ve*=.045/l;if(l>.0012){col*=.16;float W=.16;for(int i=1;i<=6;i++){float k=(float(i)-3.5)/6.;vec2 uv=vUv+ve*k;col+=texture2D(sT,uv).rgb*.14;W+=.14;}col/=W;}
        #endif
        #if AO
        float ao=0.;for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++)ao+=texture2D(aT,vUv+vec2(float(i),float(j))*as*1.1).r;ao/=9.;ao=clamp(1.-(1.-ao)*1.55,0.,1.);col*=mix(vec3(.20,.15,.27),vec3(1.),ao);
        #endif
        col=aerial(col,cp,p);
        vec4 c=(texture2D(cT,vUv+cs*vec2(.6,.6))+texture2D(cT,vUv+cs*vec2(-.6,.6))+texture2D(cT,vUv+cs*vec2(.6,-.6))+texture2D(cT,vUv-cs*.6))*.25;col=col*c.a+c.rgb;
        #if BLOOM
        col+=texture2D(bT,vUv).rgb*.55;
        #endif
        // Farbkorrektur: Belichtung, ACES, Kontrast, warme Lichter und kühle Schatten, Sättigung, Vignette
        col=aces(col*1.12);col=pow(col,vec3(1./2.2));float lu=dot(col,vec3(.2126,.7152,.0722));col=mix(col,col*col*(3.-2.*col),.26);col+=mix(vec3(-.010,.002,.018),vec3(.022,.010,-.018),smoothstep(.1,.85,lu));col=mix(vec3(lu),col,1.0);col=mix(col,tint.rgb,tint.a);col=mix(col,col*vec3(1.12,.84,1.04),chaos);
        vec2 e=vUv-.5;col*=1.-dot(e,e)*.42;col+=(fract(sin(dot(gl_FragCoord.xy,vec2(12.9,78.2)))*43758.5)-.5)/255.;gl_FragColor=vec4(col,1.);}`, { MB: 2, BLOOM: 1, AO: 1, AIR: 'air' });
      this.mV = new T.ShaderMaterial({ uniforms: { pmv: { value: new T.Matrix4() }, bM: { value: new Float32Array(KF.NB * 12) }, qM: { value: new Float32Array(KF.NB * 12) }, sk: { value: 0 }, dT: dt, sz: { value: new T.Vector2() } }, vertexShader: KF.bones + KF.bones.replace(/^.*?uniform/, 'uniform').replace(/bM/g, 'qM').replace(/b([RPN])\(/g, 'q$1(') + 'uniform mat4 pmv;uniform float sk;varying vec4 a,b;void main(){vec3 p=position,q=p;if(sk>.5){p=bP(position);q=qP(position);}a=projectionMatrix*modelViewMatrix*vec4(p,1.);b=pmv*vec4(q,1.);gl_Position=a;}', fragmentShader: 'varying vec4 a,b;uniform sampler2D dT;uniform vec2 sz;void main(){if(gl_FragCoord.z>texture2D(dT,gl_FragCoord.xy/sz).r+.0006)discard;gl_FragColor=vec4((a.xy/a.w-b.xy/b.w)*.5,0.,1.);}' });
      const self = this; this.onVel = function (r, s, c, g, m) { if (m !== self.mV) return; const pm = this.userData.pm || (this.userData.pm = this.matrixWorld.clone()); m.uniforms.pmv.value.multiplyMatrices(self.prev, pm); const f = this.fig; m.uniforms.sk.value = f ? 1 : 0; if (f) { m.uniforms.bM.value = f.bM.value; m.uniforms.qM.value = f.pM; } m.uniformsNeedUpdate = true; };
    }
    size(w, h, t) {
      const H2 = T.HalfFloatType, L = T.LinearFilter, mk = (a, b, o) => new T.WebGLRenderTarget(Math.max(2, Math.round(a)), Math.max(2, Math.round(b)), Object.assign({ type: H2, minFilter: L, magFilter: L, depthBuffer: false }, o)); for (const k of ['sc', 'cl', 'b1', 'b2', 've', 'ao']) if (this[k]) { if (this[k].depthTexture) this[k].depthTexture.dispose(); this[k].dispose(); this[k] = null; }
      const d = new T.DepthTexture(w, h, T.UnsignedIntType); this.sc = mk(w, h, { depthBuffer: true, depthTexture: d, samples: t.msaa }); this.cl = mk(w * t.cres, h * t.cres); if (t.ao) { this.ao = mk(w * t.ao, h * t.ao, { type: T.UnsignedByteType }); this.mA.uniforms.px.value.set(1 / w, 1 / h); this.mF.uniforms.as.value.set(1 / this.ao.width, 1 / this.ao.height); } if (t.bloom) { this.b1 = mk(w / 5, h / 5); this.b2 = mk(w / 5, h / 5); } if (t.mb > 1) { this.ve = mk(w / 3, h / 3, { depthBuffer: true, minFilter: L, magFilter: L }); this.mV.uniforms.sz.value.set(this.ve.width, this.ve.height); }
      this.dt.value = d; this.t = t; this.mC.defines.STEPS = t.steps; this.mC.needsUpdate = true; this.mF.defines.MB = t.mb; this.mF.defines.BLOOM = t.bloom; this.mF.defines.AO = t.ao ? 1 : 0; this.mF.needsUpdate = true; this.first = true;
    }
    draw(m, rt) { this.q.material = m; this.r.setRenderTarget(rt); this.r.render(this.s, this.cam); }
    render(scene, cam, dt, movers) {
      const r = this.r, t = this.t; cam.updateMatrixWorld(); this.vp.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse); this.inv.copy(this.vp).invert(); if (this.first) { this.prev.copy(this.vp); this.first = false; } this.mC.uniforms.cp.value.copy(cam.position);
      r.setRenderTarget(this.sc); r.clear(); r.render(scene, cam); this.draw(this.mC, this.cl); if (t.ao) this.draw(this.mA, this.ao);
      if (t.bloom) { const b = this.mB.uniforms; b.t.value = this.sc.texture; b.first.value = 1; b.d.value.set(1 / this.b1.width, 0); this.draw(this.mB, this.b1); b.first.value = 0; b.t.value = this.b1.texture; b.d.value.set(0, 1 / this.b1.height); this.draw(this.mB, this.b2); b.t.value = this.b2.texture; b.d.value.set(2 / this.b1.width, 0); this.draw(this.mB, this.b1); b.t.value = this.b1.texture; b.d.value.set(0, 2 / this.b1.height); this.draw(this.mB, this.b2); }
      if (t.mb > 1) { const sa = r.shadowMap.autoUpdate; r.shadowMap.autoUpdate = false; cam.layers.set(1); scene.overrideMaterial = this.mV; r.setRenderTarget(this.ve); r.setClearColor(0, 0); r.clear(); r.render(scene, cam); scene.overrideMaterial = null; cam.layers.set(0); r.shadowMap.autoUpdate = sa; for (const m of movers) { (m.userData.pm || (m.userData.pm = new T.Matrix4())).copy(m.matrixWorld); if (m.fig) m.fig.pM.set(m.fig.bM.value); } }
      const f = this.mF.uniforms; f.sT.value = this.sc.texture; f.cT.value = this.cl.texture; f.aT.value = t.ao ? this.ao.texture : null; f.bT.value = t.bloom ? this.b2.texture : null; f.vT.value = t.mb > 1 ? this.ve.texture : null; f.sh.value = dt > 0 ? Math.min(1.2, 0.011 / dt) : 0; f.cs.value.set(1 / this.cl.width, 1 / this.cl.height); this.draw(this.mF, null); this.prev.copy(this.vp);
    }
  }
  function env(r) {
    const s = new T.Scene(), m = new T.Mesh(new T.SphereGeometry(20, 48, 32), new T.ShaderMaterial({ side: T.BackSide, defines: { AIR: '30.' }, vertexShader: 'varying vec3 d;void main(){d=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: `${SKY}varying vec3 d;void main(){vec3 n=normalize(d);gl_FragColor=vec4(sky(n)+sunTint()*4.*smoothstep(.93,.99,dot(n,SUN)),1.);}` })); s.add(m); const p = new T.PMREMGenerator(r), t = p.fromScene(s, 0.01); p.dispose(); return t.texture;
  }
  Object.assign(KF, { SUN, TIERS, textures, terrain, water, grass, Post, env, groundY: height, cross, river });
})();
