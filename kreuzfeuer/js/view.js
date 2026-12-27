// Darstellung: Kamera, Figuren, Partikel und Lebensbalken. Shader und Nachbearbeitung stehen in gfx.js.
(function () {
  if (!CanvasRenderingContext2D.prototype.roundRect) CanvasRenderingContext2D.prototype.roundRect = function (x, y, w, h) { this.rect(x, y, w, h); }; // ältere WebViews
  const T = THREE, { lin, U, CONST: C } = KF, H = C.HALF, A = C.ARM, E = C.END;
  class View {
    constructor(cv, fx, tier) {
      this.fx = fx; this.g2 = fx.getContext('2d'); this.r = new T.WebGLRenderer({ canvas: cv, antialias: false, powerPreference: 'high-performance' }); if (!this.r.capabilities.isWebGL2) throw new Error('WebGL2 fehlt');
      this.r.shadowMap.enabled = true; this.r.shadowMap.type = T.PCFSoftShadowMap; this.r.setClearColor(0x0b2a35, 1); this.r.info.autoReset = false;
      this.sc = new T.Scene(); this.cam = new T.PerspectiveCamera(30, 1, 4, 160); this.ray = new T.Raycaster(); const t3 = KF.textures(); this.sc.environment = KF.env(this.r); this.post = new KF.Post(this.r, t3);
      this.sc.add(new T.HemisphereLight(lin('#bcdcff'), lin('#8a7a5a'), 0.22)); const sun = this.sun = new T.DirectionalLight(lin('#ffe6bd'), 2.5); sun.castShadow = true; Object.assign(sun.shadow.camera, { left: -17, right: 17, top: 23, bottom: -23, near: 5, far: 80 }); sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.035; sun.shadow.radius = 2.5; this.sc.add(sun, sun.target);
      this.u = new Map(); this.sh = new Map(); this.rings = []; this.pops = []; this.falls = []; this.ruins = []; this.shake = 0; this.time = 0; this.chaosFx = 0; this.pan = this.panT = 0; this.zMin = -5; this.zMax = 5; this.hide = true; this.calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
      this.arena(); this.particles(); this.zone(); this.setTier(tier || 'high');
    }
    setTier(k) { this.tier = k; this.t = KF.TIERS[k]; this.q = 1; KF.lod = k === 'high' ? 0 : 1; for (const o of this.u.values()) if (o.m.fig) o.m.fig.detail(KF.lod); const s = this.sun.shadow; s.mapSize.set(this.t.shadow, this.t.shadow); if (s.map) { s.map.dispose(); s.map = null; } this.gr2.visible = this.t.grass > 0; this.gr2.count = Math.round(this.gr2.userData.n * this.t.grass); if (this.W) this.resize(this.W, this.H, this.ins); }
    // Seitenarme liegen unter Wolken: fremde Truppen erscheinen erst, wenn sie die Mitte betreten
    hidden(team, x) { return this.hide && team !== 0 && Math.abs(x) > H + 0.7; }
    arena() {
      const te = KF.terrain(); this.sc.add(te.me, KF.water(te.ht)); this.gr2 = KF.grass(5200); this.gr2.userData.n = this.gr2.count; this.sc.add(this.gr2);
      const items = {}, add = (k, x, z, s, ry) => (items[k] = items[k] || []).push([x, z, s, ry === undefined ? x * 7 + z * 3 : ry]); let sd = 7; const R = () => (sd = sd * 16807 % 2147483647) / 2147483647, kinds = [['bush', 'bush', 'tree', 'rock'], ['ember', 'ember', 'crystal'], ['rock', 'shroom', 'bush'], ['rock', 'cactus', 'rock']];
      for (let t = 0; t < 4; t++) for (const s of [-1, 1]) for (let i = 0; i < 9; i++) { const [x, z] = KF.toWorld(t, s * (A + 0.15 + R() * 0.5), H + 1 + i * 1.55 + R() * 0.5), k = kinds[t][i % kinds[t].length]; add(k, x, z, (k === 'tree' ? 0.95 : k === 'crystal' ? 0.7 : 0.72) * (0.8 + R() * 0.45)); }
      for (let t = 0; t < 4; t++) for (let i = 0; i < 5; i++) { const [x, z] = KF.toWorld(t, (i - 2) * 2.7, E + 0.05); add(kinds[t][(i + 1) % kinds[t].length], x, z, 0.8 + R() * 0.4); }
      for (const sx of [-1, 1]) for (const sz of [-1, 1]) { add('pillar', sx * (H - 0.35), sz * (H - 0.35), 1, 0.4); for (let i = 0; i < 15; i++) { const x = sx * (9 + R() * 9), z = sz * (9 + R() * 9), y = KF.groundY(x, z); if (y > 0.2 && y < 3.6) add(sz > 0 ? (sx < 0 ? 'tree' : i % 3 ? 'bush' : 'cactus') : sx > 0 ? 'ember' : 'shroom', x, z, 0.8 + R() * 0.7); } }
      const o = new T.Object3D(); for (const k in items) { const m = new T.InstancedMesh(KF.deco(k), KF.mat, items[k].length); items[k].forEach(([x, z, s, ry], i) => { o.position.set(x, KF.groundY(x, z) - 0.03, z); o.scale.setScalar(s); o.rotation.set(0, ry, 0); o.updateMatrix(); m.setMatrixAt(i, o.matrix); }); m.castShadow = m.receiveShadow = true; m.frustumCulled = false; this.sc.add(m); }
      this.core = KF.decoMesh('core'); this.core.castShadow = true; this.sc.add(this.core);
    }
    particles() {
      const n = this.pn = 420, g = new T.InstancedBufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); this.pA = new T.InstancedBufferAttribute(new Float32Array(n * 4), 4); this.pB = new T.InstancedBufferAttribute(new Float32Array(n * 4), 4); g.setAttribute('a', this.pA); g.setAttribute('c', this.pB); g.instanceCount = n;
      const m = new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneMinusSrcAlphaFactor, vertexShader: 'attribute vec4 a;attribute vec4 c;varying vec2 p;varying vec4 k;void main(){p=position.xy;k=c;vec4 v=viewMatrix*vec4(a.xyz,1.);v.xy+=p*a.w;gl_Position=projectionMatrix*v;}', fragmentShader: 'varying vec2 p;varying vec4 k;void main(){float r=dot(p,p);if(r>1.)discard;float z=sqrt(1.-r);vec3 n=vec3(p,z);float glow=step(1.5,max(k.r,max(k.g,k.b)));float l=mix(.45+.75*max(dot(n,vec3(-.5,.75,.42)),0.),.5+1.1*z*z,glow);float a=smoothstep(0.,mix(.35,.85,glow),1.-r)*k.a;gl_FragColor=vec4(k.rgb*l*a,a);}' });
      this.pm = new T.Mesh(g, m); this.pm.frustumCulled = false; this.sc.add(this.pm); this.ps = Array.from({ length: n }, () => ({ l: 0 })); this.pi = 0;
    }
    burst(x, y, z, n, cols, v, size, up) { if (this.calm) n = Math.ceil(n / 3); n = Math.ceil(n * 1.4); for (let i = 0; i < n; i++) { const k = this.pi = (this.pi + 1) % this.pn, a = Math.random() * 6.283, s = v * (0.3 + Math.random() * 0.7), h = cols[i % cols.length], c = lin(h), g = /^#(ff7a1f|ffd23d|ffe14a|62f4ff|ff5fae|ffb13d|fff3a3)$/.test(h) ? 4 : 1; this.ps[k] = { l: 1, d: 1.1 + Math.random(), x, y, z, vx: Math.cos(a) * s, vz: Math.sin(a) * s, vy: (up || 3) * (0.3 + Math.random()), s: size * (0.5 + Math.random() * 0.8), r: c.r * g, g: c.g * g, b: c.b * g }; } }
    ring(x, z, r, c, d = 0.45, y = 0.09) { const m = new T.Mesh(this.rg || (this.rg = new T.RingGeometry(0.72, 1, 64, 3)), new T.MeshBasicMaterial({ color: lin(c).multiplyScalar(2.2), transparent: true, depthWrite: false })); m.rotation.x = -Math.PI / 2; m.position.set(x, y, z); this.sc.add(m); this.rings.push({ m, r, d, t: 0 }); }
    zone() {
      this.zm = new T.MeshBasicMaterial({ color: lin('#bfe0ff'), transparent: true, opacity: 0.22, depthWrite: false }); this.zn = new T.Group(); this.zA = new T.Mesh(new T.PlaneGeometry(A * 2, E - H), this.zm); this.zA.position.set(0, 0.09, (E + H) / 2); this.zB = new T.Mesh(new T.PlaneGeometry(A * 2, H - 0.5), this.zm); this.zB.position.set(0, 0.09, (H + 0.5) / 2);
      for (const m of [this.zA, this.zB]) { m.rotation.x = -Math.PI / 2; this.zn.add(m); } this.zn.visible = false; this.sc.add(this.zn);
      this.gh = new T.Group(); this.gr = new T.Mesh(new T.RingGeometry(0.95, 1, 96), new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.85, depthWrite: false })); this.gr.rotation.x = -Math.PI / 2; this.gr.position.y = 0.1; this.gh.add(this.gr); this.gh.visible = false; this.sc.add(this.gh);
    }
    ghost(id, s, x, z, ok, free) {
      if (!id) { this.zn.visible = this.gh.visible = false; return; }
      this.zn.visible = !s.spell; this.zB.visible = !!free;
      if (this.gid !== id) { if (this.gm) { this.gh.remove(this.gm); if (this.gm.fig) this.gm.fig.dispose(); } this.gm = KF.unit(id, 0, KF.ghost); this.gm.traverse(o => { o.castShadow = false; }); this.gm.rotation.y = Math.PI; this.gh.add(this.gm); this.gid = id; }
      if (x === undefined) { this.gh.visible = false; return; }
      this.gh.visible = true; this.gh.position.set(x, 0, z); this.gm.position.y = s.layer === 'a' ? 2 : 0; this.gm.visible = !s.spell; if (this.gm.fig) this.gm.fig.update(0.016, 0, 1); this.gm.scale.setScalar(1.32 * (s.scale || 1)); this.gr.scale.setScalar(s.spell ? s.radius : Math.max(1, s.range + s.r)); this.gr.material.color.set(ok ? 0xffffff : 0xff2222);
    }
    // ---- Kamera: die ganze Bahn von der eigenen bis zur gegnerischen Burg bleibt im Bild. So steil und nah, wie das Format es zulässt ----
    at(z) { this.cam.position.set(0, Math.sin(this.pitch) * this.dist, z + Math.cos(this.pitch) * this.dist); }
    resize(w, h, ins) {
      this.ins = ins; const t = this.t, dpr = Math.min(devicePixelRatio || 1, t.dpr) * this.q, W = Math.round(w * dpr), HH = Math.round(h * dpr); this.r.setPixelRatio(1); this.r.setSize(W, HH, false); this.post.size(W, HH, t); const fd = Math.min(devicePixelRatio || 1, 2); this.fx.width = w * fd; this.fx.height = h * fd; this.dpr = fd; this.W = w; this.H = h;
      const c = this.cam, aw = w - ins.l - ins.r, ah = h - ins.t - ins.b, v = new T.Vector3(); c.aspect = w / h; c.fov = 30; c.clearViewOffset(); this.ox = -(ins.l + aw / 2 - w / 2); this.oy = -(ins.t + ah / 2 - h / 2); c.setViewOffset(w, h, this.ox, this.oy, w, h);
      const px = (x, y, z) => { v.set(x, y, z).project(c); return [(v.x + 1) / 2 * w, (1 - v.y) / 2 * h]; }, upd = () => { this.at(this.pan = this.panT); c.rotation.set(-this.pitch, 0, 0); c.updateProjectionMatrix(); c.updateMatrixWorld(); };
      const fits = p => { this.pitch = p; let lo = 14, hi = 130, ok = false; for (let i = 0; i < 16; i++) { this.dist = (lo + hi) / 2; this.panT = 0; for (let k = 0; k < 4; k++) { upd(); const o = px(0, 6.6, -E + 1)[1] - ins.t, u = h - ins.b - px(0, 0, E - 0.5)[1]; this.panT += (o - u) / 2 / Math.abs(px(0, 0, 0.5)[1] - px(0, 0, -0.5)[1]); } upd(); const g = px(0, 0, E - 0.5)[1] - px(0, 6.6, -E + 1)[1] <= ah, b = px(H + 0.1, 0, H)[0] - px(-H - 0.1, 0, H)[0] <= aw && px(A + 0.1, 0, E - 2)[0] - px(-A - 0.1, 0, E - 2)[0] <= aw; if (g && b) hi = this.dist; else lo = this.dist; ok = b && !g; } this.dist = hi; return hi; };
      if (ins.menu) { this.pitch = 0.95; let lo = 14, hi = 110; for (let i = 0; i < 18; i++) { this.dist = (lo + hi) / 2; this.panT = 0; upd(); px(H, 0, 0)[0] - px(-H, 0, 0)[0] > aw ? lo = this.dist : hi = this.dist; } this.zMin = -9; this.zMax = 9; this.panT = 0; }
      else { let best = 0.95, sc = 0; for (let p = 0.95; p >= 0.59; p -= 0.04) { const d = fits(p), k = Math.sin(p) ** 0.5 / d; if (k > sc) { sc = k; best = p; } } fits(best); this.zMin = this.zMax = this.panT; }
      upd(); this.ppu = px(1, 0, 0)[0] - px(0, 0, 0)[0]; this.post.mF.uniforms.air.value = this.dist + 8;
    }
    ground(px, py) { this.ray.setFromCamera({ x: px / (this.W) * 2 - 1, y: 1 - py / this.H * 2 }, this.cam); const r = this.ray.ray, k = -r.origin.y / r.direction.y; return [r.origin.x + r.direction.x * k, r.origin.z + r.direction.z * k]; }
    reset() { for (const o of this.u.values()) this.drop(o); for (const m of this.sh.values()) this.sc.remove(m); for (const f of this.falls) this.sc.remove(f.m); this.u.clear(); this.sh.clear(); this.falls = []; for (const r of this.ruins) this.sc.remove(r); this.ruins = []; this.movers = null; }
    drop(o) { this.sc.remove(o.g); if (o.m.fig) o.m.fig.dispose(); }
    make(e) {
      const g = new T.Group(), o = { g, y: 0, hitT: 0, atk: 1, born: 0, card: e.card }; o.m = e.tower ? KF.tower(e.tower, e.team) : KF.unit(e.card, e.team); g.add(o.m); this.move(o.m);
      if (!e.tower) {
        this.rgeo = this.rgeo || new T.RingGeometry(0.84, 1.04, 48); this.rmat = this.rmat || KF.TEAMS.map(t => new T.MeshBasicMaterial({ color: lin(t.main).multiplyScalar(1.6), transparent: true, opacity: 0.9, depthWrite: false }));
        o.ring = new T.Mesh(this.rgeo, this.rmat[e.team]); o.ring.rotation.x = -Math.PI / 2; o.ring.position.y = 0.09; g.add(o.ring); o.mound = KF.decoMesh('mound', e.team); o.mound.castShadow = true; o.mound.receiveShadow = true; g.add(o.mound); this.move(o.mound);
      }
      this.sc.add(g); this.u.set(e.id, o); return o;
    }
    ruin(e) { const r = KF.tower('ruin', e.team); r.userData.side = true; r.position.set(e.x, 0, e.z); this.sc.add(r); this.ruins.push(r); }
    move(g) { g.traverse(m => { if (m.isMesh) { m.layers.enable(1); m.onBeforeRender = this.post.onVel; } }); this.movers = null; }
    event(e) {
      const o = this.u.get(e.id), y = o ? o.y : 0;
      switch (e.k) {
        case 'spawn': this.burst(e.x, 0.1, e.z, 7, ['#ffffff', KF.TEAMS[e.team].lite], 2.2, 0.16, 2); break;
        case 'attack': if (o) { o.atk = 0; o.aim = Math.atan2(e.x - o.g.position.x, e.z - o.g.position.z); if (o.m.fig) o.m.fig.attack(o.e ? o.e.s.rate : 1); } break;
        case 'hurt': if (o) o.hitT = 0.09; break;
        case 'surface': this.burst(e.x, 0.1, e.z, 14, ['#8a5a3a', '#a87048', '#6d4529'], 2.6, 0.2, 5); break;
        case 'death': this.burst(e.x, e.layer === 'a' ? 2.2 : 0.6, e.z, 10, ['#ffffff', KF.TEAMS[e.team].lite, KF.TEAMS[e.team].main], 2.6, 0.2, 3); break;
        case 'rebirth': this.ring(e.x, e.z, 1.6, '#fff3a3', 0.8); this.burst(e.x, 0.5, e.z, 12, ['#fff3a3', '#ffffff'], 1.2, 0.14, 5); break;
        case 'wave': this.ring(e.x, e.z, e.r * 1.3, '#ffe9c4'); this.burst(e.x, 0.1, e.z, 9, ['#c98a55', '#a87048'], 3, 0.18, 3); break;
        case 'splash': this.ring(e.x, e.z, e.r, e.p === 'spark' ? '#62f4ff' : '#ff9a3d', 0.35); this.burst(e.x, 0.5, e.z, 7, e.p === 'spark' ? ['#62f4ff', '#ffffff'] : ['#ff7a1f', '#ffe14a'], 2.6, 0.16, 3); break;
        case 'cast': if (e.id === 'meteor') { const m = KF.unit('meteor', 0); this.sc.add(m); this.falls.push({ m, x: e.x, z: e.z, t: 0, d: e.delay }); } this.ring(e.x, e.z, e.r, '#ffffff', e.delay + 0.1); break;
        case 'blast': this.shake = Math.max(this.shake, e.id === 'boom' ? 0.15 : 0.4); this.ring(e.x, e.z, e.r * 1.15, e.id === 'quake' ? '#c98a55' : '#ff9a3d', 0.5); this.burst(e.x, 0.2, e.z, 26, e.id === 'quake' ? ['#8a5a3a', '#c98a55', '#6d4529'] : ['#ff7a1f', '#ffd23d', '#5b3a33'], 5, 0.28, 6); break;
        case 'tower': { this.shake = 0.7; this.burst(e.x, 1.5, e.z, 45, ['#d8dbe6', '#8d92a6', KF.TEAMS[e.team].main, '#ffd23d'], 6, 0.34, 8); this.ring(e.x, e.z, 3.4, '#ffffff', 0.6); const r = KF.tower('ruin', e.team); r.userData.side = e.team > 1; r.position.set(e.x, 0, e.z); if (e.king) r.scale.setScalar(1.5); this.sc.add(r); this.ruins.push(r); break; }
        case 'mod': if (o) { this.ring(o.g.position.x, o.g.position.z, 1.7, '#ff5fae', 0.7); this.burst(o.g.position.x, 0.6 + Math.max(0, y), o.g.position.z, 8, ['#ff5fae', '#ffd0e6'], 1.5, 0.13, 5); } break;
        case 'bolt': { const Y = l => l === 'a' ? 2.5 : 0.7, a = new T.Vector3(e.a[0], Y(e.a[2]), e.a[1]), b = new T.Vector3(e.b[0], Y(e.b[2]), e.b[1]), p = [a]; for (let i = 1; i < 5; i++) p.push(a.clone().lerp(b, i / 5).add(new T.Vector3((Math.random() - 0.5) * 0.5, (Math.random() - 0.5) * 0.5, (Math.random() - 0.5) * 0.5))); p.push(b); const m = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(p, false, 'catmullrom', 0), 14, 0.045, 6), new T.MeshBasicMaterial({ color: lin('#aef8ff').multiplyScalar(5), transparent: true })); this.sc.add(m); this.rings.push({ m, d: 0.2, t: 0, fix: 1, own: 1 }); break; }
        case 'chaos': this.ring(0, 0, 8, '#ff5fae', 0.9); this.chaosFx = 1; this.burst(0, 1.5, 0, 34, ['#ff5fae', '#ffd0e6', '#ffffff'], 5, 0.22, 7); this.shake = 0.3; break;
      }
    }
    render(G, a, dt) {
      this.time += dt; const t = this.time; U.time.value = t; const seen = new Set(), ts = new Set();
      for (const e of G.ents) {
        if (e.tower && e.hp <= 0) continue; seen.add(e.id); const o = this.u.get(e.id) || this.make(e), g = o.g, m = o.m, p = m.p; o.e = e; o.hitT -= dt; o.atk += dt; o.born += dt;
        const x = e.px + (e.x - e.px) * a, z = e.pz + (e.z - e.pz) * a; g.position.set(x, 0, z); g.visible = !this.hidden(e.team, x); if (!g.visible) continue; if (m.fig) m.fig.hit.value = Math.max(0, o.hitT / 0.09); const mt = o.hitT > 0 ? KF.white : KF.mat; if (!m.fig && o.mt !== mt) { o.mt = mt; for (const k in p) p[k].material = mt; }
        if (e.tower) { if (o.aim !== undefined) { let d = o.aim - p.head.rotation.y; d = Math.atan2(Math.sin(d), Math.cos(d)); p.head.rotation.y += d * Math.min(1, dt * 12); } else p.head.rotation.y = [Math.PI, 0, Math.PI / 2, -Math.PI / 2][e.team]; p.head.position.z = 0; p.head.scale.z = 1 - 0.25 * Math.max(0, 1 - o.atk * 5); continue; }
        const L = e.layer, ty = L === 'a' ? 1.9 : L === 'u' && e.surf <= 0 ? -2.6 * e.s.scale : 0; o.y += (ty - o.y) * Math.min(1, dt * 9); let d = e.face - m.rotation.y; d = Math.atan2(Math.sin(d), Math.cos(d)); m.rotation.y += d * Math.min(1, dt * 10);
        const w = e.moving && !(e.wait > 0) ? 1 : 0, ph = t * e.s.speed * 5.5 + e.id, k = Math.max(0, 1 - o.atk * 3.2), sw = Math.sin(k * Math.PI);
        if (m.visible) m.fig.update(dt, w, 0.55 + e.s.speed * 0.3 / Math.sqrt(e.s.scale)); m.position.y = o.y + (L === 'a' ? Math.sin(t * 3 + e.id) * 0.12 : 0); m.visible = o.y > -2.2 * e.s.scale; const b = Math.min(1, o.born * 4), q = 1.32 * e.s.scale * (b < 1 ? b * (1.6 - 0.6 * b) : 1); m.scale.setScalar(q);
        m.position.x = Math.sin(m.rotation.y) * (e.s.proj ? -0.05 : 0.14) * sw; m.position.z = Math.cos(m.rotation.y) * (e.s.proj ? -0.05 : 0.14) * sw;
        if (L === 'a' && KF.CARDS[e.card].layer !== 'a') { if (!o.wm) { o.wm = KF.wingsMod(); m.add(o.wm); this.move(o.wm); } const f = Math.sin(t * 13 + e.id) * 0.6; o.wm.p.wingL.rotation.z = -f; o.wm.p.wingR.rotation.z = f; }
        if (e.s.shield && !o.bub) { o.bub = new T.Mesh(this.bg || (this.bg = new T.SphereGeometry(1, 40, 28)), this.bm || (this.bm = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { time: U.time }, vertexShader: 'varying vec3 n;varying vec3 p;void main(){n=normalMatrix*normal;p=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec3 n;varying vec3 p;uniform float time;void main(){float f=pow(1.-abs(normalize(n).z),2.);float h=.5+.5*sin(p.y*14.-time*4.);gl_FragColor=vec4(vec3(.35,1.2,1.7)*(.6+f*2.),f*.75+.06+.05*h);}' }))); g.add(o.bub); } if (o.bub) { o.bub.visible = e.shield > 0 && o.y > -0.5; o.bub.position.y = o.y + 0.8 * e.s.scale; o.bub.scale.setScalar((0.65 + e.s.r) * e.s.scale); }
        const r = (e.s.r + 0.12) * Math.sqrt(e.s.scale); o.ring.scale.setScalar(r); o.mound.visible = L === 'u' && o.y < -0.5; if (o.mound.visible) { o.mound.scale.setScalar(0.75 + e.s.r * 0.6); o.mound.position.y = Math.sin(ph * 1.5) * 0.05; if (w && Math.random() < dt * 5) this.burst(x, 0.1, z, 1, ['#a87048'], 1.2, 0.13, 2); }
        if (e.slow > 0 && Math.random() < dt * 5) this.burst(x, 0.8 + Math.max(0, o.y), z, 1, ['#c9f3ff'], 0.5, 0.1, 1); if (e.s.boom && o.y > -1 && Math.random() < dt * 2.5) this.burst(x, 1 + o.y, z, 1, ['#ffb13d'], 0.5, 0.08, 2);
      }
      for (const [id, o] of this.u) if (!seen.has(id)) { this.drop(o); this.u.delete(id); this.movers = null; }
      for (const s of G.shots) { ts.add(s.id); let m = this.sh.get(s.id); if (!m) { m = KF.shot(s.kind, s.team); m.scale.setScalar(1.25); this.move(m); this.sc.add(m); this.sh.set(s.id, m); } const px = s.px === undefined ? s.x : s.px, pz = s.pz === undefined ? s.z : s.pz, x = px + (s.x - px) * a, z = pz + (s.z - pz) * a, end = s.tl === 'a' ? 2.4 : 0.6, y = s.from + (end - s.from) * s.q + Math.sin(s.q * Math.PI) * (s.kind === 'ball' ? 1.6 : 0.5); m.visible = !this.hidden(s.team, x); m.position.set(x, y, z); if ((s.kind === 'fire' || s.kind === 'spark') && m.visible && Math.random() < dt * 40) this.burst(x, y, z, 1, s.kind === 'fire' ? ['#ff7a1f'] : ['#62f4ff'], 0.4, 0.12, 0.6); m.rotation.set(0, Math.atan2(s.tx - x, s.tz - z), 0); }
      for (const [id, m] of this.sh) if (!ts.has(id)) { this.sc.remove(m); this.sh.delete(id); }
      this.falls = this.falls.filter(f => { f.t += dt * (this.scale || 1); const k = Math.min(1, f.t / f.d); f.m.position.set(f.x - (1 - k) * 7, (1 - k) * 19, f.z - (1 - k) * 7); f.m.scale.setScalar(1.3); if (Math.random() < dt * 60) this.burst(f.m.position.x, f.m.position.y + 1, f.m.position.z, 1, ['#ff7a1f', '#ffd23d'], 0.6, 0.35, 1); if (k >= 1) this.sc.remove(f.m); return k < 1; });
      this.rings = this.rings.filter(r => { r.t += dt; const k = r.t / r.d; if (k >= 1) { this.sc.remove(r.m); r.m.material.dispose(); if (r.own) r.m.geometry.dispose(); return false; } if (!r.fix) r.m.scale.setScalar(r.r * (0.25 + 0.75 * Math.sqrt(k))); r.m.material.opacity = 0.85 * (1 - k * k); return true; });
      for (let i = 0; i < this.pn; i++) { const p = this.ps[i], A4 = this.pA.array, B4 = this.pB.array, k = i * 4; if (p.l > 0) { p.l -= dt * p.d; p.vy -= 11 * dt; p.x += p.vx * dt; p.y = Math.max(0.08, p.y + p.vy * dt); p.z += p.vz * dt; p.vx *= 1 - dt * 1.6; p.vz *= 1 - dt * 1.6; } if (p.l > 0) { A4[k] = p.x; A4[k + 1] = p.y; A4[k + 2] = p.z; A4[k + 3] = p.s * (1.35 - 0.6 * p.l); B4[k] = p.r; B4[k + 1] = p.g; B4[k + 2] = p.b; B4[k + 3] = Math.min(1, p.l * 1.8); } else A4[k + 3] = 0; } this.pA.needsUpdate = this.pB.needsUpdate = true;
      for (const r of this.ruins) r.visible = !(this.hide && r.userData.side);
      this.core.position.y = 2 + Math.sin(t * 1.6) * 0.15; this.core.rotation.y = t * 1.2; U.dial.value = 1 - (G.nextChaos - G.t) / 30; this.zm.opacity = 0.17 + Math.sin(t * 5) * 0.05; this.chaosFx = Math.max(0, this.chaosFx - dt * 0.8); this.post.mF.uniforms.chaos.value = Math.max(this.chaosFx * 0.8, this.dim || 0);
      if (this.ins && this.ins.menu) this.pan += (this.panT - this.pan) * (1 - Math.exp(-dt * 11 - (dt ? 0 : 0.2))); this.shake = Math.max(0, this.shake - dt * 1.4); const k = this.calm ? 0 : this.shake * this.shake * 0.7; this.at(this.pan); this.cam.position.x += (Math.random() - 0.5) * k; this.cam.position.y += (Math.random() - 0.5) * k;
      const cz = this.ins && this.ins.menu ? this.pan + 0.5 : 0; this.sun.position.copy(KF.SUN).multiplyScalar(38); this.sun.position.z += cz; this.sun.target.position.set(0, 0, cz); this.post.mC.uniforms.hide.value = this.hide ? 1 : 0; this.r.info.reset();
      if (!this.movers) { this.movers = []; const f = g => g.traverse(m => { if (m.isMesh && m.onBeforeRender === this.post.onVel) this.movers.push(m); }); for (const o of this.u.values()) f(o.g); for (const m of this.sh.values()) f(m); }
      this.post.render(this.sc, this.cam, this.calm ? 0 : dt, this.movers); this.bars();
    }
    bars() {
      const g = this.g2, v = this.v || (this.v = new T.Vector3()); g.setTransform(this.dpr, 0, 0, this.dpr, 0, 0); g.clearRect(0, 0, this.W, this.H); const u = Math.max(0.8, Math.min(1.5, this.ppu / 27)); g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round';
      for (const o of this.u.values()) {
        const e = o.e; if (!e || e.hp <= 0 || !o.g.visible) continue; const tw = !!e.tower; if (!tw && e.hp >= e.max && !(e.shield > 0)) continue;
        const hh = tw ? (e.tower === 'king' ? 5.2 : 4) : e.layer === 'u' && e.surf <= 0 ? 1.5 : Math.max(0, o.y) + (1.95 + e.s.r * 1.5) * e.s.scale; v.set(o.g.position.x, hh, o.g.position.z).project(this.cam);
        const x = (v.x + 1) / 2 * this.W, y = (1 - v.y) / 2 * this.H, w = (tw ? 46 : 18 + e.s.r * 24) * u, h = (tw ? 9 : 5.5) * u; g.fillStyle = '#17203a'; g.beginPath(); g.roundRect(x - w / 2 - 1.5, y - h / 2 - 1.5, w + 3, h + 3, 3); g.fill(); g.fillStyle = KF.TEAMS[e.team].main; g.beginPath(); g.roundRect(x - w / 2, y - h / 2, Math.max(2, w * e.hp / e.max), h, 2); g.fill(); g.fillStyle = 'rgba(255,255,255,.35)'; g.fillRect(x - w / 2, y - h / 2, Math.max(2, w * e.hp / e.max), h * 0.4);
        if (e.shield > 0) { g.fillStyle = '#c9f6ff'; g.fillRect(x - w / 2, y - h / 2 - 4 * u, w * e.shield / e.smax, 3 * u); }
        if (tw) { g.font = `${Math.round(13 * u)}px "Lilita One",sans-serif`; g.lineWidth = 3; g.strokeStyle = '#17203a'; g.fillStyle = '#fff'; g.strokeText(Math.ceil(e.hp), x, y - 11 * u); g.fillText(Math.ceil(e.hp), x, y - 11 * u); }
      }
    }
    icons(team = 0) {
      const c = document.createElement('canvas'), n = 256, r = new T.WebGLRenderer({ canvas: c, alpha: true, antialias: true }), out = {}; r.setSize(n, n, false); r.outputEncoding = T.sRGBEncoding; r.toneMapping = T.ACESFilmicToneMapping; r.toneMappingExposure = 0.72; const cam = new T.PerspectiveCamera(24, 1, 0.1, 50), sc = new T.Scene(), sun = new T.DirectionalLight(lin('#ffe6bd'), 2.6), rim = new T.DirectionalLight(lin('#9ed0ff'), 1.6); sun.position.set(-2, 3.5, 4); rim.position.set(3, 2, -3); sc.environment = KF.env(r); sc.add(sun, rim);
      const bx = new T.Box3(), b2 = new T.Box3(), ce = new T.Vector3(), sz = new T.Vector3(), POSE = { knight: ['run', 0.25], archers: ['atk', 0.12], imps: ['atk', 0.2], witch: ['atk', 0.35], golem: ['run', 0.1], stomper: ['idle', 0.1], harpoon: ['idle', 0.1], drake: ['idle', 0.2], bats: ['idle', 0.1], balloon: ['idle', 0.4], mole: ['atk', 0.25], worm: ['atk', 0.28], driller: ['run', 0.1] };
      for (const id in KF.CARDS) {
        const K2 = KF.CARDS[id], g = new T.Group(), one = (x, z, s, ry) => { const m = KF.unit(id, team, null); m.position.set(x, 0, z); m.scale.setScalar(s); m.rotation.y = ry; if (m.fig) { const [c, k] = POSE[id]; m.fig.detail(0); m.fig.o = null; m.fig.c = c; m.fig.t = KF.FIG[id].clips[c][2] * k + (s < 1 ? 0.15 : 0); m.fig.write(); } g.add(m); m.updateMatrixWorld(true); m.fig ? b2.copy(m.fig.box(new T.Box3())).applyMatrix4(m.matrixWorld) : b2.setFromObject(m); return m; };
        one(0, 0, 1, 0.42); bx.copy(b2); if (K2.count > 1) { one(-0.95, -0.9, 0.95, 0.2); bx.union(b2); if (K2.count > 2) { one(0.95, -1, 0.95, 0.6); bx.union(b2); } }
        sc.add(g); bx.getCenter(ce); bx.getSize(sz); const d = Math.max(sz.y, sz.x * 0.86) * 2.2 + sz.z / 2; cam.position.set(ce.x, ce.y + d * 0.2, ce.z + d); cam.lookAt(ce); r.render(sc, cam); const o = document.createElement('canvas'); o.width = o.height = n; o.getContext('2d').drawImage(c, 0, 0); out[id] = o.toDataURL(); sc.remove(g); g.traverse(m => m.fig && m.isMesh && m.fig.dispose());
      }
      r.dispose(); r.forceContextLoss(); return out;
    }
  }
  KF.View = View;
})();
