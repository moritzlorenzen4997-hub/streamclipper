// Lädt Figuren (figures.js, mit Skelett) sowie gebackene Netze (meshes.js) und versieht sie mit PBR-Material (Rauheit, Metall, Oberflächenstruktur, Leuchten je Ecke).
(function () {
  const T = THREE, lin = h => new T.Color(h).convertSRGBToLinear(), U = KF.U = { nTex: { value: null }, time: { value: 0 } };
  const raw = Uint8Array.from(atob(KF.MESH.b64), c => c.charCodeAt(0)).buffer; KF.MESH.b64 = null;
  // Farbe -> [Rauheit, Metall, Struktur, Leuchten]
  const PBR = { '#c3cedb': [0.3, 0.9, 0.25, 0], '#66758c': [0.42, 0.85, 0.3, 0], '#ffc933': [0.26, 1, 0.1, 0], '#eef4fb': [0.18, 0.9, 0.1, 0], '#dbe5f0': [0.22, 0.95, 0.15, 0], '#7f8b9e': [0.4, 0.8, 0.5, 0], '#3b4358': [0.35, 0.85, 0.4, 0], '#30384a': [0.6, 0.3, 0.3, 0], '#4d5a72': [0.4, 0.8, 0.2, 0], '#2c3142': [0.4, 0.7, 0.2, 0], '#9aa7ba': [0.35, 0.9, 0.2, 0],
    '#62f4ff': [0.2, 0, 0, 2.2], '#7dfaff': [0.2, 0, 0, 3], '#ff5fae': [0.15, 0, 0.1, 1.1], '#ffe14a': [0.3, 0, 0, 0.5], '#ff7a1f': [0.5, 0, 0.2, 1.7], '#ffd23d': [0.5, 0, 0.2, 1.6], '#ff8a3d': [0.2, 0, 0.1, 0.8], '#ffb53d': [0.4, 0, 0, 1.6], '#fff3a3': [0.3, 0, 0, 1.4], '#ff5a3c': [0.3, 0, 0, 1], '#aef1ff': [0.06, 0.1, 0, 0.2], '#ffffff': [0.12, 0, 0, 0], '#1b1626': [0.08, 0, 0, 0], '#1d2230': [0.3, 0.2, 0, 0],
    T: [0.62, 0.05, 0.45, 0], D: [0.65, 0.05, 0.45, 0], L: [0.6, 0, 0.3, 0], '#8a5429': [0.7, 0, 0.9, 0], '#b87a40': [0.7, 0, 0.9, 0], '#e0578c': [0.32, 0, 0.35, 0], '#f5749f': [0.3, 0, 0.35, 0] };
  const rock = new Set(['#a4988b', '#b5a99b', '#8d8277', '#cfc5b8', '#6e645a', '#d8dbe6', '#b9bdce', '#8d92a6', '#eceef5', '#a9adbd', '#777b8c', '#9a9488', '#6e3f37', '#8a5a3a', '#6d4529', '#5b3a33', '#c98a55', '#a9744a']);
  const pbr = c => PBR[c] || (rock.has(c) ? [0.88, 0, 1.6, 0] : [0.6, 0, 0.3, 0]);

  const NB = KF.NB = 26, bones = `attribute vec4 jt;attribute vec4 wt;uniform vec4 bM[${NB * 3}];
  vec4 bR(int r){return bM[int(jt.x)*3+r]*wt.x+bM[int(jt.y)*3+r]*wt.y+bM[int(jt.z)*3+r]*wt.z+bM[int(jt.w)*3+r]*wt.w;}vec3 bP(vec3 p){vec4 q=vec4(p,1.);return vec3(dot(bR(0),q),dot(bR(1),q),dot(bR(2),q));}vec3 bN(vec3 n){return normalize(vec3(dot(bR(0).xyz,n),dot(bR(1).xyz,n),dot(bR(2).xyz,n)));}
`;
  // Modellierte Figuren: Farbe, Teamfarbe, Rauheit, Metall und Leuchten kommen aus gemalten Texturen
  const TEX = {}, jobs = []; function tex(id, lod) {
    const k = id + lod; if (TEX[k]) return TEX[k]; const d = KF.FIG[id].lod[lod]; return TEX[k] = [d.t, d.m].map((r, i) => {
      const t = new T.Texture(); t.flipY = false; t.generateMipmaps = true; t.minFilter = T.LinearMipmapLinearFilter; t.anisotropy = lod ? 1 : 4; if (!i) t.encoding = T.sRGBEncoding; let b = ''; const u = new Uint8Array(FR, r[0], r[1]); for (let a = 0; a < u.length; a += 8192) b += String.fromCharCode.apply(null, u.subarray(a, a + 8192));
      const im = new Image(); im.src = 'data:image/webp;base64,' + btoa(b); jobs.push(im.decode().then(() => { t.image = im; t.needsUpdate = true; })); return t; });
  }
  function patchTex(m, fig) {
    const tm = lin((KF.TEAMS[fig.team] || KF.TEAMS[0]).main); fig.tex = [{ value: null }, { value: null }];
    m.onBeforeCompile = s => {
      Object.assign(s.uniforms, { nTex: U.nTex, bM: fig.bM, hit: fig.hit, dis: fig.dis, charr: fig.char, cT: fig.tex[0], mT: fig.tex[1], tC: { value: tm } });
      s.vertexShader = bones + s.vertexShader.replace('#include <beginnormal_vertex>', 'vec3 objectNormal=bN(normal);').replace('#include <common>', '#include <common>\nvarying vec2 vT;varying vec3 vOP;').replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed=bP(position);vT=uv;vOP=position;');
      s.fragmentShader = 'uniform float hit,charr;uniform vec4 dis;uniform sampler2D cT,mT,nTex;uniform vec3 tC;varying vec2 vT;varying vec3 vOP;\n' + s.fragmentShader.replace('#include <map_fragment>', `vec3 tx=texture2D(cT,vT).rgb,tm=texture2D(mT,vT).rgb;float gl=smoothstep(.48,.62,tm.b)*(.5+tm.b),tl=dot(tx,vec3(.3,.59,.11));vec3 tq=tC*tl*1.42;tq=mix(tq,vec3(tl),smoothstep(.7,1.,tl)*.2);diffuseColor.rgb=mix(tx,tq,tm.g);
        vec4 d1=texture2D(nTex,vOP.xy*.42+vOP.z*.27),d2=texture2D(nTex,vec2(vOP.x+vOP.z,vOP.y)*1.5);float dq=smoothstep(.2,.8,d1.g*.6+d2.r*.4)*.86+.08;if(dq<dis.x)discard;diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.018,.014,.016),charr*(.75+.25*smoothstep(.3,.5,dq)));`)
        .replace('#include <roughnessmap_fragment>', 'float roughnessFactor=clamp(tm.r,.06,1.);').replace('#include <metalnessmap_fragment>', 'float metalnessFactor=tm.b*(1.-smoothstep(.45,.55,tm.b));')
        .replace('#include <emissivemap_fragment>', 'totalEmissiveRadiance+=diffuseColor.rgb*diffuseColor.rgb*gl*1.5+vec3(.9,.75,.65)*hit;if(dis.x>.001)totalEmissiveRadiance+=dis.yzw*6.*smoothstep(.13,.0,dq-dis.x);if(charr>.01)totalEmissiveRadiance+=vec3(2.4,.45,.04)*charr*smoothstep(.62,.8,d2.g)*(1.-dis.x);')
        .replace('#include <aomap_fragment>', 'float hemi=.5+.5*dot(normal,normalize((viewMatrix*vec4(0.,1.,0.,0.)).xyz));reflectedLight.indirectDiffuse*=mix(vec3(.70,.62,.78),vec3(1.10,1.10,1.12),hemi);reflectedLight.directDiffuse*=1.-min(gl,1.)*.85;reflectedLight.indirectDiffuse*=1.-min(gl,1.)*.3;')
        .replace('#include <output_fragment>', '{float f=pow(1.-saturate(dot(normalize(vViewPosition),normal)),2.6);vec3 up=normalize((viewMatrix*vec4(.35,.55,-.75,0.)).xyz);outgoingLight+=diffuseColor.rgb*.16;outgoingLight+=(diffuseColor.rgb*1.5+.05)*f*smoothstep(-.15,.75,dot(normal,up))*vec3(1.05,.95,.8);float l0=dot(outgoingLight,vec3(.3,.59,.11));outgoingLight=max(vec3(0.),mix(vec3(l0),outgoingLight,1.24));}\n#include <output_fragment>');
    };
    m.customProgramCacheKey = () => 'kftex'; return m;
  }
  function patch(m, fig) {
    m.onBeforeCompile = s => {
      s.uniforms.nTex = U.nTex; if (fig) { s.uniforms.bM = fig.bM; s.uniforms.hit = fig.hit; s.uniforms.dis = fig.dis; s.uniforms.charr = fig.char; s.vertexShader = bones + s.vertexShader.replace('#include <beginnormal_vertex>', 'vec3 objectNormal=bN(normal);').replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed=bP(position);'); s.fragmentShader = 'uniform float hit,charr;uniform vec4 dis;\n' + s.fragmentShader; }
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec4 rm;attribute float ao;varying vec4 vRM;varying float vAO;varying vec3 vOP;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvRM=rm*vec4(1.,1.,2.,4.);vAO=ao;vOP=position;');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec4 vRM;varying float vAO;varying vec3 vOP;uniform sampler2D nTex;uniform mat3 normalMatrix;float dH;')
        .replace('#include <map_fragment>', (fig ? `float mk=floor(vRM.z*4.+.5),me2=vOP.x+vOP.z;vec2 tu=mk==1.?vec2(me2*.22,vOP.y*1.6):mk==4.||mk==8.?vec2(me2*2.6,vOP.y*.32):mk==5.?vec2(me2*3.4,vOP.y*.42):mk==6.?vec2(me2*.9,vOP.y*.9):vec2(me2*1.5,vOP.y*1.5+vOP.z*.4);
        vec4 d1=texture2D(nTex,vOP.xy*.42+vOP.z*.27),d2=texture2D(nTex,tu);dH=.5;float ps=mk==0.?.03:mk==1.?.16:mk==2.?.12:mk==3.?.22:mk==4.?.42:mk==5.?.46:mk==6.?.34:mk==7.?.14:.62;float pa=(d2.r-.5)*ps+(d1.g-.5)*.12;
        if(mk==2.){float fw=clamp(1.-fwidth(vOP.y)*55.,0.,1.);pa+=sin((me2+vOP.y)*170.)*sin((me2-vOP.y)*170.)*.07*fw;}if(mk==6.)pa+=(smoothstep(.47,.53,d2.g)-.5)*.12;if(mk==4.||mk==8.)pa-=smoothstep(.06,.0,abs(d2.g-.5))*.16;if(mk==5.)pa+=smoothstep(.55,.72,d2.g)*.16;diffuseColor.rgb*=1.+pa;diffuseColor.rgb=mix(diffuseColor.rgb*diffuseColor.rgb*1.15,diffuseColor.rgb,smoothstep(-.32,.06,pa));` : 'vec4 d1=texture2D(nTex,vOP.xy*.55+vOP.z*.31),d2=texture2D(nTex,vOP.zy*1.7+vOP.x*.43);dH=d1.r*.65+d2.g*.35;diffuseColor.rgb*=1.+(dH-.5)*(.22+.5*min(vRM.z,1.2));') + (fig ? 'float dq=smoothstep(.2,.8,d1.g*.6+d2.r*.4)*.86+.08;if(dq<dis.x)discard;diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.018,.014,.016),charr*(.75+.25*smoothstep(.3,.5,dq)));' : ''))
        .replace('#include <roughnessmap_fragment>', 'float roughnessFactor=clamp(vRM.x+(dH-.5)*.35,.05,1.);').replace('#include <metalnessmap_fragment>', 'float metalnessFactor=vRM.y;')
        .replace('#include <normal_fragment_maps>', '{vec2 g1=d1.ba-.502,g2=d2.ba-.502;normal=normalize(normal-normalMatrix*vec3(g1.x,g1.y+g2.y*.5,g2.x*.5)*' + (fig ? '(mk>2.?.10:.0)' : 'vRM.z*.55') + ');}')
        .replace('#include <emissivemap_fragment>', 'totalEmissiveRadiance+=diffuseColor.rgb*vRM.w+vec3(.9,.75,.65)*HIT;' + (fig ? 'if(dis.x>.001)totalEmissiveRadiance+=dis.yzw*6.*smoothstep(.13,.0,dq-dis.x);if(charr>.01)totalEmissiveRadiance+=vec3(2.4,.45,.04)*charr*smoothstep(.62,.8,d2.g)*(1.-dis.x);' : ''))
        .replace('#include <aomap_fragment>', 'float hemi=.5+.5*dot(normal,normalize((viewMatrix*vec4(0.,1.,0.,0.)).xyz));reflectedLight.indirectDiffuse*=vAO*vAO*mix(vec3(.62,.50,.60),vec3(1.06,1.08,1.12),hemi);reflectedLight.indirectSpecular*=vAO*vAO;reflectedLight.directDiffuse*=mix(.42,1.08,vAO);reflectedLight.directSpecular*=vAO;')
        .replace('#include <output_fragment>', '{float f=pow(1.-saturate(dot(normalize(vViewPosition),normal)),2.4);vec3 up=normalize((viewMatrix*vec4(.35,.55,-.75,0.)).xyz);' + (fig ? 'outgoingLight+=diffuseColor.rgb*.10*vAO;outgoingLight+=(diffuseColor.rgb*1.7+.13)*f' : 'outgoingLight+=(diffuseColor.rgb*.9+.05)*f') + '*smoothstep(-.1,.75,dot(normal,up))*vec3(1.05,.95,.8)*vAO;float l0=dot(outgoingLight,vec3(.3,.59,.11));outgoingLight=max(vec3(0.),mix(vec3(l0),outgoingLight,' + (fig ? '1.14' : '1.06') + '));}\n#include <output_fragment>').replace(/HIT/g, fig ? 'hit' : m.userData.hit || '0.');
    };
    m.customProgramCacheKey = () => 'kf' + (fig ? 'fig' : m.userData.hit || ''); return m;
  }
  const mk = (o, hit) => { const m = new T.MeshStandardMaterial(Object.assign({ vertexColors: true, envMapIntensity: 0.62 }, o)); m.userData.hit = hit; return patch(m); };
  const mat = mk({}), hit = mk({}, '1.'), ghost = mk({ transparent: true, opacity: 0.55 });

  const cache = {};
  function geo(key, part, team) {
    const k = key + part + team; if (cache[k]) return cache[k]; const d = KF.MESH.meta[key][part], tm = KF.TEAMS[team] || KF.TEAMS[0], g = new T.BufferGeometry(), n = d.n, src = new Uint8Array(raw, d.c, n * 2);
    const base = cache[key + part] || (cache[key + part] = { p: new T.BufferAttribute(new Int16Array(raw, d.p, n * 3), 3), n: new T.BufferAttribute(new Int8Array(raw, d.o, n * 4), 4, true), i: new T.BufferAttribute(d.n > 65535 ? new Uint32Array(raw, d.i, d.k) : new Uint16Array(raw, d.i, d.k), 1) });
    if (!base.f) { const f = new Float32Array(n * 3); for (let i = 0; i < f.length; i++) f[i] = base.p.array[i] / 6000; base.f = new T.BufferAttribute(f, 3); const m = new Uint8Array(n * 4), a = new Uint8Array(n); base.w = new T.BufferAttribute(m, 4, true); base.a = new T.BufferAttribute(a, 1, true); for (let i = 0; i < n; i++) { const r = pbr(KF.MESH.pal[src[i * 2]]); m[i * 4] = r[0] * 255; m[i * 4 + 1] = r[1] * 255; m[i * 4 + 2] = Math.min(1, r[2] / 2) * 255; m[i * 4 + 3] = Math.min(1, r[3] / 4) * 255; a[i] = src[i * 2 + 1]; } }
    const pal = KF.MESH.pal.map(c => { const q = lin(c === 'T' ? tm.main : c === 'D' ? tm.dark : c === 'L' ? tm.lite : c === '#ff5fae' ? '#ff9a3d' : c), l = q.r * 0.3 + q.g * 0.59 + q.b * 0.11, t = c.length < 2; return pbr(c)[3] ? q : q.lerp(new T.Color(l, l, l), t ? 0.04 : 0.14).multiplyScalar(t ? 1 : 0.9); }), col = new Uint16Array(n * 3); for (let i = 0; i < n; i++) { const c = pal[src[i * 2]]; col[i * 3] = c.r * 65535; col[i * 3 + 1] = c.g * 65535; col[i * 3 + 2] = c.b * 65535; }
    g.setAttribute('position', base.f); g.setAttribute('normal', base.n); g.setAttribute('color', new T.BufferAttribute(col, 3, true)); g.setAttribute('rm', base.w); g.setAttribute('ao', base.a); g.setIndex(base.i); return cache[k] = g;
  }
  function build(key, team, m) { const g = new T.Group(), P = KF.MESH.meta[key]; g.p = {}; for (const n in P) { const me = new T.Mesh(geo(key, n, team), m || mat); me.position.set(...P[n].at); me.castShadow = true; me.receiveShadow = true; g.p[n] = me; g.add(me); } return g; }

  // ---- Figuren mit Skelett: Farbe je Team, Pose auf der CPU gemischt, Haut im Shader ----
  const FR = Uint8Array.from(atob(KF.FIG64), c => c.charCodeAt(0)).buffer; KF.FIG64 = null; const fc = {}, s2l = Float32Array.from({ length: 256 }, (_, i) => { const x = i / 255; return x < 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4; });
  function figGeo(id, team, lod) {
    const k = id + team + lod; if (fc[k]) return fc[k]; const d = KF.FIG[id].lod[lod], n = d.n, g = new T.BufferGeometry(), bk = id + '_' + lod;
    const b = fc[bk] || (fc[bk] = (() => { const f = new Float32Array(new Int16Array(FR, d.p, n * 3)); for (let i = 0; i < f.length; i++) f[i] /= 6000; return { p: new T.BufferAttribute(f, 3), n: new T.BufferAttribute(new Int8Array(FR, d.o, n * 4), 4, true), u: d.u !== undefined && new T.BufferAttribute(new Uint16Array(FR, d.u, n * 2), 2, true), r: d.u === undefined && new T.BufferAttribute(new Uint8Array(FR, d.r, n * 4), 4, true), a: d.u === undefined && new T.BufferAttribute(new Uint8Array(FR, d.a, n), 1, true), j: new T.BufferAttribute(new Uint8Array(FR, d.j, n * 4), 4), w: new T.BufferAttribute(new Uint8Array(FR, d.w, n * 4), 4, true), i: new T.BufferAttribute(n < 65536 ? new Uint16Array(FR, d.i, d.k) : new Uint32Array(FR, d.i, d.k), 1) }; })());
    if (d.u !== undefined) { g.setAttribute('position', b.p); g.setAttribute('normal', b.n); g.setAttribute('uv', b.u); g.setAttribute('jt', b.j); g.setAttribute('wt', b.w); g.setIndex(b.i); return fc[k] = g; }
    const c = new Uint8Array(FR, d.c, n * 4), col = new Uint16Array(n * 3), tm = lin((KF.TEAMS[team] || KF.TEAMS[0]).main), gl = tm.r * 0.3 + tm.g * 0.59 + tm.b * 0.11; tm.lerp(new T.Color(gl, gl, gl), -0.04); for (let i = 0; i < n; i++) { const t = c[i * 4 + 3] > 127, q = [tm.r, tm.g, tm.b]; for (let a = 0; a < 3; a++) col[i * 3 + a] = 65535 * Math.min(1, t ? q[a] * s2l[c[i * 4 + a]] * 2.1 : s2l[c[i * 4 + a]]); }
    g.setAttribute('position', b.p); g.setAttribute('normal', b.n); g.setAttribute('color', new T.BufferAttribute(col, 3, true)); g.setAttribute('rm', b.r); g.setAttribute('ao', b.a); g.setAttribute('jt', b.j); g.setAttribute('wt', b.w); g.setIndex(b.i); return fc[k] = g;
  }
  const ONE = { atk: 1, atk2: 1, atk3: 1, spawn: 1, die: 1, die2: 1, hit: 1, land: 1 };
  class Fig {
    constructor(id, team, opt) {
      const d = this.d = KF.FIG[id]; this.id = id; this.team = team; this.A = d.A || (d.A = new Int16Array(FR, d.anim)); this.bM = { value: new Float32Array(NB * 12) }; this.pM = new Float32Array(NB * 12); this.hit = { value: 0 }; this.dis = { value: new T.Vector4(0, 1, 0.4, 0.05) }; this.char = { value: 0 }; this.c = 'idle'; this.t = Math.random() * d.clips.idle[2]; this.o = null; this.f = 1; this.atk = 0; this.lod = -1;
      const px = this.px = d.lod[0].u !== undefined; this.mesh = new T.Mesh(undefined, (px ? patchTex : patch)(new T.MeshStandardMaterial(Object.assign({ vertexColors: !px, roughness: 1, envMapIntensity: px ? 0.72 : 0.62 }, opt)), this)); this.dep = this.mesh.customDepthMaterial = new T.MeshDepthMaterial({ depthPacking: T.RGBADepthPacking }); this.dep.onBeforeCompile = s => { s.uniforms.bM = this.bM; s.vertexShader = bones + s.vertexShader.replace('#include <begin_vertex>', 'vec3 transformed=bP(position);'); }; this.dep.customProgramCacheKey = () => 'kffig';
      this.mesh.fig = this; this.mesh.frustumCulled = false; this.mesh.castShadow = this.mesh.receiveShadow = !opt; this.detail(KF.lod || 0); this.write(); this.pM.set(this.bM.value);
    }
    detail(l) { if (this.far) l = 1; if (l !== this.lod) { this.lod = l; this.mesh.geometry = figGeo(this.id, this.team, l); if (this.px) { const t = tex(this.id, l); this.tex[0].value = t[0]; this.tex[1].value = t[1]; } } }
    set(c, t = 0) { if (!this.d.clips[c]) c = 'idle'; if (c === this.c && !c.startsWith('atk')) return; this.o = [this.c, this.t]; this.f = 0; this.c = c; this.t = t; }
    attack(rate) { const A = this.at = this.at || ['atk', 'atk', 'atk2', 'atk3'].filter(k => this.d.clips[k]); let c = A[Math.random() * A.length | 0]; if (c === this.la) c = A[Math.random() * A.length | 0]; this.la = c; const d = this.d.clips[c][2]; this.sp = Math.max(1, d / Math.max(0.25, rate * 0.92)); this.atk = d / this.sp; this.set(c); }
    once(c, sp = 1) { if (!this.d.clips[c]) return 0; this.sp = sp; this.atk = this.d.clips[c][2] / sp; this.o = null; this.set(c); return this.atk; }
    update(dt, moving, speed) {
      this.atk -= dt; if (this.hold) this.set(this.hold); else if (this.air) this.set('fall'); else if (this.atk <= 0) this.set(this.cheer && this.d.clips.win ? 'win' : moving ? 'run' : 'idle'); const k = this.hold ? this.hs || 1 : this.c in ONE ? this.sp : this.c === 'run' ? speed : 1; this.t += dt * k; if (this.o) { this.o[1] += dt; this.f += dt / 0.13; if (this.f >= 1) this.o = null; } this.write();
    }
    add(c, t, w, first) { const [s, n, d] = this.d.clips[c], one = c in ONE, x = one ? Math.min(t / d, 1) * (n - 1) : (t / d % 1) * n, i = Math.min(n - 1, Math.floor(x)), j = one ? Math.min(n - 1, i + 1) : (i + 1) % n, f = x - i, L = this.d.bones * 12, a = (s + i) * L, b = (s + j) * L, M = this.bM.value, A = this.A, p = w * (1 - f) / 4096, q = w * f / 4096; for (let k = 0; k < L; k++) M[k] = (first ? 0 : M[k]) + A[a + k] * p + A[b + k] * q; }
    write() { if (this.o) { const f = this.f * this.f * (3 - 2 * this.f); this.add(this.o[0], this.o[1], 1 - f, true); this.add(this.c, this.t, f); } else this.add(this.c, this.t, 1, true); }
    box(b) { const g = this.mesh.geometry.attributes, M = this.bM.value, P = g.position.array, J = g.jt.array, W = g.wt.array, v = new T.Vector3(); b.makeEmpty(); for (let i = 0; i < g.position.count; i += 3) { const r = [0, 0, 0]; for (let k = 0; k < 4; k++) { const w = W[i * 4 + k] / 255; if (w) for (let a = 0; a < 3; a++) { const o = J[i * 4 + k] * 12 + a * 4; r[a] += w * (M[o] * P[i * 3] + M[o + 1] * P[i * 3 + 1] + M[o + 2] * P[i * 3 + 2] + M[o + 3]); } } b.expandByPoint(v.set(...r)); } return b; }
    dispose() { this.mesh.material.dispose(); this.dep.dispose(); }
  }
  function unit(id, team, opt) { if (!KF.FIG[id]) return build('u_' + id, team, opt && ghost); const g = new T.Group(); g.p = {}; g.fig = new Fig(id, team, opt); g.add(g.fig.mesh); return g; }
  KF.ready = () => { for (const id in KF.FIG) if (KF.FIG[id].lod[0].u !== undefined) { tex(id, 0); tex(id, 1); } return Promise.all(jobs); }; // alle Texturen vor dem Start entpacken
  Object.assign(KF, { bones, lin, mat, white: hit, ghost: { transparent: true, opacity: 0.55 }, geo, patch, unit, tower: (k, t) => build('t_' + k, t), wingsMod: () => build('wm', 0), deco: k => geo('d_' + k, 'body', 0), decoMesh: (k, t) => new T.Mesh(geo('d_' + k, 'body', t || 0), mat), fig: (id, t, opt) => { const g = new T.Group(); g.p = {}; g.fig = new Fig(id, t, opt); g.add(g.fig.mesh); return g; }, shot: (k, t) => new T.Mesh(geo('p_' + k, 'body', t), mat) });
})();
