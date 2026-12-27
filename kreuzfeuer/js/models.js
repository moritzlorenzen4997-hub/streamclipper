// Lädt die gebackenen Netze und versieht sie mit PBR-Material (Rauheit, Metall, Oberflächenstruktur, Leuchten je Ecke).
(function () {
  const T = THREE, lin = h => new T.Color(h).convertSRGBToLinear(), U = KF.U = { nTex: { value: null }, time: { value: 0 } };
  const raw = Uint8Array.from(atob(KF.MESH.b64), c => c.charCodeAt(0)).buffer; KF.MESH.b64 = null;
  // Farbe -> [Rauheit, Metall, Struktur, Leuchten]
  const PBR = { '#c3cedb': [0.3, 0.9, 0.25, 0], '#66758c': [0.42, 0.85, 0.3, 0], '#ffc933': [0.26, 1, 0.1, 0], '#eef4fb': [0.18, 0.9, 0.1, 0], '#dbe5f0': [0.22, 0.95, 0.15, 0], '#7f8b9e': [0.4, 0.8, 0.5, 0], '#3b4358': [0.35, 0.85, 0.4, 0], '#30384a': [0.6, 0.3, 0.3, 0], '#4d5a72': [0.4, 0.8, 0.2, 0], '#2c3142': [0.4, 0.7, 0.2, 0], '#9aa7ba': [0.35, 0.9, 0.2, 0],
    '#62f4ff': [0.2, 0, 0, 2.2], '#7dfaff': [0.2, 0, 0, 3], '#ff5fae': [0.15, 0, 0.1, 1.1], '#ffe14a': [0.3, 0, 0, 0.5], '#ff7a1f': [0.5, 0, 0.2, 1.7], '#ffd23d': [0.5, 0, 0.2, 1.6], '#ff8a3d': [0.2, 0, 0.1, 0.8], '#ffb53d': [0.4, 0, 0, 1.6], '#fff3a3': [0.3, 0, 0, 1.4], '#ff5a3c': [0.3, 0, 0, 1], '#aef1ff': [0.06, 0.1, 0, 0.2], '#ffffff': [0.12, 0, 0, 0], '#1b1626': [0.08, 0, 0, 0], '#1d2230': [0.3, 0.2, 0, 0],
    T: [0.62, 0.05, 0.45, 0], D: [0.65, 0.05, 0.45, 0], L: [0.6, 0, 0.3, 0], '#8a5429': [0.7, 0, 0.9, 0], '#b87a40': [0.7, 0, 0.9, 0], '#e0578c': [0.32, 0, 0.35, 0], '#f5749f': [0.3, 0, 0.35, 0] };
  const rock = new Set(['#a4988b', '#b5a99b', '#8d8277', '#cfc5b8', '#6e645a', '#d8dbe6', '#b9bdce', '#8d92a6', '#eceef5', '#a9adbd', '#777b8c', '#9a9488', '#6e3f37', '#8a5a3a', '#6d4529', '#5b3a33', '#c98a55', '#a9744a']);
  const pbr = c => PBR[c] || (rock.has(c) ? [0.88, 0, 1.6, 0] : [0.6, 0, 0.3, 0]);

  function patch(m) {
    m.onBeforeCompile = s => {
      s.uniforms.nTex = U.nTex;
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec4 rm;attribute float ao;varying vec4 vRM;varying float vAO;varying vec3 vOP;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvRM=rm*vec4(1.,1.,2.,4.);vAO=ao;vOP=position;');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec4 vRM;varying float vAO;varying vec3 vOP;uniform sampler2D nTex;uniform mat3 normalMatrix;float dH;')
        .replace('#include <map_fragment>', 'vec4 d1=texture2D(nTex,vOP.xy*.55+vOP.z*.31),d2=texture2D(nTex,vOP.zy*1.7+vOP.x*.43);dH=d1.r*.65+d2.g*.35;diffuseColor.rgb*=1.+(dH-.5)*(.22+.5*min(vRM.z,1.2));')
        .replace('#include <roughnessmap_fragment>', 'float roughnessFactor=clamp(vRM.x+(dH-.5)*.35,.05,1.);').replace('#include <metalnessmap_fragment>', 'float metalnessFactor=vRM.y;')
        .replace('#include <normal_fragment_maps>', '{vec2 g1=d1.ba-.502,g2=d2.ba-.502;normal=normalize(normal-normalMatrix*vec3(g1.x,g1.y+g2.y*.5,g2.x*.5)*vRM.z*.55);}')
        .replace('#include <emissivemap_fragment>', 'totalEmissiveRadiance+=diffuseColor.rgb*vRM.w+vec3(HIT);')
        .replace('#include <aomap_fragment>', 'reflectedLight.indirectDiffuse*=vAO*vAO;reflectedLight.indirectSpecular*=vAO*vAO;reflectedLight.directDiffuse*=mix(.55,1.,vAO);reflectedLight.directSpecular*=vAO;')
        .replace('#include <output_fragment>', '{float f=pow(1.-saturate(dot(normalize(vViewPosition),normal)),3.5);outgoingLight+=diffuseColor.rgb*f*vec3(.35,.5,.7)*vAO*(1.-vRM.y);}\n#include <output_fragment>').replace(/HIT/g, m.userData.hit || '0.');
    };
    m.customProgramCacheKey = () => 'kf' + (m.userData.hit || ''); return m;
  }
  const mk = (o, hit) => { const m = new T.MeshStandardMaterial(Object.assign({ vertexColors: true, envMapIntensity: 0.85 }, o)); m.userData.hit = hit; return patch(m); };
  const mat = mk({}), hit = mk({}, '.9,.75,.65'), ghost = mk({ transparent: true, opacity: 0.55 });

  const cache = {};
  function geo(key, part, team) {
    const k = key + part + team; if (cache[k]) return cache[k]; const d = KF.MESH.meta[key][part], tm = KF.TEAMS[team] || KF.TEAMS[0], g = new T.BufferGeometry(), n = d.n, src = new Uint8Array(raw, d.c, n * 2);
    const base = cache[key + part] || (cache[key + part] = { p: new T.BufferAttribute(new Int16Array(raw, d.p, n * 3), 3), n: new T.BufferAttribute(new Int8Array(raw, d.o, n * 4), 4, true), i: new T.BufferAttribute(d.n > 65535 ? new Uint32Array(raw, d.i, d.k) : new Uint16Array(raw, d.i, d.k), 1) });
    if (!base.f) { const f = new Float32Array(n * 3); for (let i = 0; i < f.length; i++) f[i] = base.p.array[i] / 6000; base.f = new T.BufferAttribute(f, 3); const m = new Uint8Array(n * 4), a = new Uint8Array(n); base.w = new T.BufferAttribute(m, 4, true); base.a = new T.BufferAttribute(a, 1, true); for (let i = 0; i < n; i++) { const r = pbr(KF.MESH.pal[src[i * 2]]); m[i * 4] = r[0] * 255; m[i * 4 + 1] = r[1] * 255; m[i * 4 + 2] = Math.min(1, r[2] / 2) * 255; m[i * 4 + 3] = Math.min(1, r[3] / 4) * 255; a[i] = src[i * 2 + 1]; } }
    const pal = KF.MESH.pal.map(c => lin(c === 'T' ? tm.main : c === 'D' ? tm.dark : c === 'L' ? tm.lite : c)), col = new Uint16Array(n * 3); for (let i = 0; i < n; i++) { const c = pal[src[i * 2]]; col[i * 3] = c.r * 65535; col[i * 3 + 1] = c.g * 65535; col[i * 3 + 2] = c.b * 65535; }
    g.setAttribute('position', base.f); g.setAttribute('normal', base.n); g.setAttribute('color', new T.BufferAttribute(col, 3, true)); g.setAttribute('rm', base.w); g.setAttribute('ao', base.a); g.setIndex(base.i); return cache[k] = g;
  }
  function build(key, team, m) { const g = new T.Group(), P = KF.MESH.meta[key]; g.p = {}; for (const n in P) { const me = new T.Mesh(geo(key, n, team), m || mat); me.position.set(...P[n].at); me.castShadow = true; me.receiveShadow = true; g.p[n] = me; g.add(me); } return g; }
  Object.assign(KF, { lin, mat, white: hit, ghost, geo, patch, unit: (id, t, m) => build('u_' + id, t, m), tower: (k, t) => build('t_' + k, t), wingsMod: () => build('wm', 0), deco: k => geo('d_' + k, 'body', 0), decoMesh: (k, t) => new T.Mesh(geo('d_' + k, 'body', t || 0), mat), shot: (k, t) => new T.Mesh(geo('p_' + k, 'body', t), mat) });
})();
