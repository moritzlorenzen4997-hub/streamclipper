// Darstellung: Arena, Kamera, Animationen, Partikel und Lebensbalken.
(function () {
  if (!CanvasRenderingContext2D.prototype.roundRect) CanvasRenderingContext2D.prototype.roundRect = function (x, y, w, h) { this.rect(x, y, w, h); }; // ältere WebViews
  const T = THREE, { lin, prim: { S, Cy, K, To, Rk, B }, CONST: C } = KF;
  class View {
    constructor(cv, fx) {
      this.fx = fx; this.g2 = fx.getContext('2d'); this.r = new T.WebGLRenderer({ canvas: cv, antialias: true, powerPreference: 'high-performance' });
      this.r.outputEncoding = T.sRGBEncoding; this.r.shadowMap.enabled = true; this.r.shadowMap.type = T.PCFSoftShadowMap;
      this.sc = new T.Scene(); this.sc.background = lin('#27a9c4'); this.cam = new T.PerspectiveCamera(30, 1, 1, 200); this.ray = new T.Raycaster();
      this.sc.add(new T.HemisphereLight(lin('#eaf6ff'), lin('#8a7a6a'), 0.75));
      const sun = this.sun = new T.DirectionalLight(lin('#fff0d2'), 0.95); sun.position.set(-14, 30, 12); sun.castShadow = true; const s = sun.shadow; s.mapSize.set(2048, 2048); Object.assign(s.camera, { left: -21, right: 21, top: 21, bottom: -21, near: 5, far: 70 }); s.bias = -0.0008; s.normalBias = 0.03; this.sc.add(sun);
      this.u = new Map(); this.sh = new Map(); this.rings = []; this.pops = []; this.falls = []; this.shake = 0; this.time = 0; this.calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
      this.arena(); this.particles(); this.zone();
    }
    arena() {
      const tex = (w, h, draw) => { const c = document.createElement('canvas'); c.width = w * 64; c.height = h * 64; const g = c.getContext('2d'); g.scale(64, 64); draw(g, w, h); const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.anisotropy = 4; return t; };
      let sd = 5; const R = () => (sd = sd * 16807 % 2147483647) / 2147483647;
      const biome = [['#83d152', '#78c749', '#5fae37', '#a7e573'], ['#c9705a', '#bd644f', '#9a4839', '#ff9b5e'], ['#45b98c', '#3cad80', '#2b8f69', '#7be0b4'], ['#f2d07d', '#eac46d', '#cfa04b', '#fff0b5']];
      const side = ['#8a5a3a', '#6d3a35', '#4f6b52', '#c28a4c'], L = C.END - C.HALF, W = C.HALF * 2;
      const slab = (w, d, x, z, t, c, ry) => { const g = new T.Group(); const top = new T.Mesh(new T.PlaneGeometry(w, d), new T.MeshLambertMaterial({ map: t })); top.rotation.x = -Math.PI / 2; top.receiveShadow = true; const b = new T.Mesh(KF.merge([B(w + 0.5, 1.6, d + 0.5, c, [0, -0.83, 0], 0, 0.2)]), KF.mat); g.add(top, b); g.position.set(x, 0, z); g.rotation.y = ry; this.sc.add(g); };
      biome.forEach((b, i) => {
        const t = tex(W, L, (g, w, h) => {
          for (let x = 0; x < w; x++) for (let y = 0; y < h; y++) { g.fillStyle = b[(x + y) & 1]; g.fillRect(x, y, 1.02, 1.02); }
          g.globalAlpha = 0.35; g.fillStyle = b[2]; for (const lx of [2, 10]) for (let y = 0; y < h; y += 1) { g.beginPath(); g.roundRect(lx - 0.6 + R() * 0.12, y + 0.08, 1.2, 0.84, 0.25); g.fill(); }
          g.globalAlpha = 1; for (let k = 0; k < 90; k++) { g.fillStyle = b[2 + (k & 1)]; const x = R() * w, y = R() * h, s = 0.05 + R() * 0.07; g.beginPath(); if (k % 3) { g.ellipse(x, y, s, s * 0.6, 0, 0, 7); g.fill(); } else { g.moveTo(x - s, y); g.lineTo(x, y - s * 2.6); g.lineTo(x + s, y); g.fill(); } }
        });
        const [x, z] = KF.toWorld(i, 0, C.HALF + L / 2); slab(W, L, x, z, t, side[i], [0, Math.PI, -Math.PI / 2, Math.PI / 2][i]);
      });
      slab(W, W, 0, 0, tex(W, W, (g, w) => {
        for (let x = 0; x < w; x++) for (let y = 0; y < w; y++) { const k = 0.9 + R() * 0.14; g.fillStyle = `rgb(${176 * k},${180 * k},${198 * k})`; g.fillRect(x, y, 1, 1); g.fillStyle = `rgb(${197 * k},${201 * k},${217 * k})`; g.beginPath(); g.roundRect(x + 0.05, y + 0.05, 0.88, 0.86, 0.14); g.fill(); }
        const c = w / 2; g.lineWidth = 0.28; g.strokeStyle = '#7d8199'; g.beginPath(); g.arc(c, c, 3.1, 0, 7); g.stroke(); g.fillStyle = '#8f93ab'; g.beginPath(); g.arc(c, c, 2.2, 0, 7); g.fill();
        // Risse aus der Mitte
        for (let i = 0; i < 9; i++) { let a = i * 0.698 + R() * 0.3, x = c, y = c; const pts = [[x, y]]; for (let k = 0; k < 8; k++) { a += (R() - 0.5) * 1.1; x += Math.cos(a) * 0.62; y += Math.sin(a) * 0.62; pts.push([x, y]); } for (const [lw, col] of [[0.24, '#5b2348'], [0.11, '#ff5fae']]) { g.strokeStyle = col; g.lineWidth = lw; g.lineJoin = 'round'; g.beginPath(); pts.forEach((p, k) => k ? g.lineTo(...p) : g.moveTo(...p)); g.stroke(); } }
      }), '#737891', 0);
      // Dekoration am Rand und auf vier Eckinseln
      const d = [], tree = (x, z, s, c, y = 0) => [Cy(0.13 * s, 0.18 * s, 0.7 * s, '#7a4a2a', [x, y + 0.35 * s, z]), S(0.62 * s, c, [x, y + 1.05 * s, z]), S(0.42 * s, c, [x + 0.3 * s, y + 0.8 * s, z + 0.25 * s]), S(0.4 * s, c, [x - 0.3 * s, y + 0.9 * s, z + 0.15 * s])];
      const shroom = (x, z, s, c, y = 0) => [Cy(0.14 * s, 0.2 * s, 0.8 * s, '#fff3dc', [x, y + 0.4 * s, z]), S(0.6 * s, c, [x, y + 0.8 * s, z], [1, 0.62, 1]), [0, 1, 2, 3].map(i => S(0.11 * s, '#ffffff', [x + Math.cos(i * 1.6 + 0.6) * 0.38 * s, y + 1.05 * s, z + Math.sin(i * 1.6 + 0.6) * 0.38 * s], [1, 0.5, 1]))];
      const cact = (x, z, s, y = 0) => [Cy(0.2 * s, 0.22 * s, 1.3 * s, '#3fa45b', [x, y + 0.65 * s, z]), S(0.2 * s, '#3fa45b', [x, y + 1.3 * s, z]), Cy(0.11 * s, 0.11 * s, 0.45 * s, '#4db56a', [x + 0.33 * s, y + 0.8 * s, z]), S(0.13 * s, '#ff6a9a', [x, y + 1.5 * s, z])];
      const cry = (x, z, s, c, y = 0) => [K(0.3 * s, 1.5 * s, c, [x, y + 0.7 * s, z], [0.1, 0, 0.1], 5), K(0.2 * s, 1 * s, c, [x + 0.32 * s, y + 0.45 * s, z + 0.1 * s], [0, 0, -0.35], 5), K(0.18 * s, 0.8 * s, c, [x - 0.3 * s, y + 0.35 * s, z], [0, 0, 0.4], 5)];
      const isl = (x, z, c1, c2) => d.push(Cy(3.1, 2.6, 1.3, c1, [x, -1.05, z], 0, 14), Cy(3, 3.1, 0.25, c2, [x, -0.35, z], 0, 14));
      const o = 10.7; isl(-o, o, '#8a5a3a', '#7ccb4c'); isl(o, o, '#c28a4c', '#efcb74'); isl(-o, -o, '#4f6b52', '#3fb086'); isl(o, -o, '#5a312e', '#a9523f');
      [[-1.2, -0.9, 1.7], [0.9, -1.2, 1.3], [1.4, 0.7, 1], [-1.5, 1, 1.1]].forEach(([x, z, s], i) => { d.push(tree(-o + x, o + z, s, i % 2 ? '#4fa83a' : '#63bd45', -0.3), cact(o + x, o + z, s * 0.9, -0.3), shroom(-o + x, -o + z, s, ['#ff5d6c', '#ffb13d'][i % 2], -0.3)); });
      d.push(K(2.2, 2.6, '#6a332f', [o, 0.9, -o], 0, 9), Cy(0.75, 1, 0.3, '#ff7a1f', [o, 1.75, -o], 0, 9), Cy(0.55, 0.6, 0.34, '#ffd23d', [o, 1.78, -o], 0, 9), S(0.16, '#ff7a1f', [o + 0.7, 1.2, -o + 0.75], [1, 3, 1]), Rk(0.5, '#8a463c', [o - 2, 0, -o + 1.5]), cry(-o + 0.2, -o + 0.3, 1, '#9af5d0', -0.3), Rk(0.45, '#9aa0ad', [-o - 0.2, -0.1, o + 0.4]), Rk(0.5, '#d9a45c', [o + 0.1, -0.1, o + 0.3]));
      for (let t = 0; t < 4; t++) for (const s of [-1, 1]) for (let i = 0; i < 6; i++) { const [x, z] = KF.toWorld(t, s * 6.05, 6.9 + i * 1.6), f = i % 3; if (t === 0) d.push(f ? S(0.36, i % 2 ? '#4fa83a' : '#63bd45', [x, 0.12, z], [1, 0.9, 1.2]) : tree(x, z, 0.7, '#57b340')); if (t === 1) d.push(f ? Rk(0.34, '#8a463c', [x, 0.1, z], 0, [i, i, 0]) : cry(x, z, 0.6, '#ff8a3d')); if (t === 2) d.push(f ? S(0.33, '#2f9a70', [x, 0.1, z], [1.2, 0.8, 1]) : shroom(x, z, 0.7, '#ff5d6c')); if (t === 3) d.push(f ? Rk(0.32, '#d9a45c', [x, 0.08, z], 0, [i, i, 0]) : cact(x, z, 0.62)); }
      for (const [x, z] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) d.push(Cy(0.42, 0.52, 0.9, '#8f93ab', [x * 6, 0.4, z * 6], 0, 8), Cy(0.55, 0.45, 0.2, '#c9ccda', [x * 6, 0.9, z * 6], 0, 8), K(0.28, 0.75, '#ff5fae', [x * 6, 1.4, z * 6], 0, 5), K(0.28, 0.3, '#ff9bcb', [x * 6, 0.98, z * 6], [3.14, 0, 0], 5));
      const deco = new T.Mesh(KF.merge(d), KF.mat); deco.castShadow = deco.receiveShadow = true; this.sc.add(deco);
      // Wasser mit Schaumkante
      const wt = tex(4, 4, g => { g.fillStyle = '#27a9c4'; g.fillRect(0, 0, 4, 4); g.strokeStyle = '#4cc3da'; g.lineWidth = 0.1; g.lineCap = 'round'; for (let i = 0; i < 9; i++) { const x = 0.4 + R() * 2.6, y = 0.3 + R() * 3.3; g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(x + 0.25, y - 0.16, x + 0.5, y); g.quadraticCurveTo(x + 0.7, y + 0.13, x + 0.9, y); g.stroke(); } }); wt.wrapS = wt.wrapT = T.RepeatWrapping; wt.repeat.set(22, 22); this.wt = wt;
      const w = new T.Mesh(new T.PlaneGeometry(150, 150), new T.MeshBasicMaterial({ map: wt })); w.rotation.x = -Math.PI / 2; w.position.y = -1.4; this.sc.add(w);
      const fm = new T.MeshBasicMaterial({ color: lin('#bff3f5') }), foam = (g, x, z) => { const m = new T.Mesh(g, fm); m.rotation.x = -Math.PI / 2; m.position.set(x, -1.36, z); this.sc.add(m); }; foam(new T.PlaneGeometry(W + 1.5, C.END * 2 + 1.5), 0, 0); foam(new T.PlaneGeometry(C.END * 2 + 1.5, W + 1.5), 0, 0); for (const a of [-o, o]) for (const b of [-o, o]) foam(new T.CircleGeometry(3.25, 20), a, b);
      // Chaosring: füllt sich bis zur nächsten Auswahl
      this.core = new T.Mesh(KF.merge([K(0.42, 1, '#ff5fae', [0, 0.5, 0], 0, 6), K(0.42, 0.6, '#ff9bcb', [0, -0.3, 0], [3.14, 0, 0], 6)]), KF.mat); this.core.castShadow = true; this.sc.add(this.core);
      this.dial = new T.Mesh(new T.BufferGeometry(), new T.MeshBasicMaterial({ color: lin('#ff4fa3') })); this.dial.rotation.x = -Math.PI / 2; this.dial.position.y = 0.03; this.sc.add(this.dial); this.dq = -1;
    }
    particles() { const n = this.pn = 260; this.pm = new T.InstancedMesh(new T.IcosahedronGeometry(1, 0), new T.MeshLambertMaterial({}), n); this.pm.frustumCulled = false; this.pm.instanceMatrix.setUsage(T.DynamicDrawUsage); this.ps = Array.from({ length: n }, () => ({ l: 0 })); this.pi = 0; this.o = new T.Object3D(); this.pm.setColorAt(0, new T.Color()); this.sc.add(this.pm); }
    burst(x, y, z, n, cols, v, size, up) { if (this.calm) n = Math.ceil(n / 3); for (let i = 0; i < n; i++) { const k = this.pi = (this.pi + 1) % this.pn, a = Math.random() * 6.283, s = v * (0.4 + Math.random() * 0.6); this.ps[k] = { l: 1, d: 1.3 + Math.random(), x, y, z, vx: Math.cos(a) * s, vz: Math.sin(a) * s, vy: (up || 3) * (0.4 + Math.random()), s: size * (0.6 + Math.random() * 0.7) }; this.pm.setColorAt(k, lin(cols[i % cols.length])); } this.pm.instanceColor.needsUpdate = true; }
    ring(x, z, r, c, d = 0.45, y = 0.08) { const m = new T.Mesh(this.rg || (this.rg = new T.RingGeometry(0.78, 1, 40)), new T.MeshBasicMaterial({ color: lin(c), transparent: true, depthWrite: false })); m.rotation.x = -Math.PI / 2; m.position.set(x, y, z); this.sc.add(m); this.rings.push({ m, r, d, t: 0 }); }
    zone() {
      this.zm = new T.MeshBasicMaterial({ color: lin('#ffffff'), transparent: true, opacity: 0.22, depthWrite: false }); this.zn = new T.Group(); this.zA = new T.Mesh(new T.PlaneGeometry(C.HALF * 2, C.END - C.HALF), this.zm); this.zA.position.set(0, 0.04, (C.END + C.HALF) / 2); this.zB = new T.Mesh(new T.PlaneGeometry(C.HALF * 2, C.HALF - 0.5), this.zm); this.zB.position.set(0, 0.04, (C.HALF + 0.5) / 2);
      for (const m of [this.zA, this.zB]) { m.rotation.x = -Math.PI / 2; this.zn.add(m); } this.zn.visible = false; this.sc.add(this.zn);
      this.gh = new T.Group(); this.gr = new T.Mesh(new T.RingGeometry(0.94, 1, 48), new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.8, depthWrite: false })); this.gr.rotation.x = -Math.PI / 2; this.gr.position.y = 0.06; this.gh.add(this.gr); this.gh.visible = false; this.sc.add(this.gh);
    }
    ghost(id, s, x, z, ok, free) {
      if (!id) { this.zn.visible = this.gh.visible = false; return; }
      this.zn.visible = !s.spell; this.zB.visible = !!free;
      if (this.gid !== id) { if (this.gm) this.gh.remove(this.gm); this.gm = KF.unit(id, 0, KF.ghost); this.gm.traverse(o => o.castShadow = false); this.gm.rotation.y = Math.PI; this.gh.add(this.gm); this.gid = id; }
      if (x === undefined) { this.gh.visible = false; return; }
      this.gh.visible = true; this.gh.position.set(x, 0, z); this.gm.position.y = s.layer === 'a' ? 2 : 0; this.gm.visible = !s.spell; this.gm.scale.setScalar(s.scale || 1); this.gr.scale.setScalar(s.spell ? s.radius : Math.max(1, s.range + s.r)); this.gr.material.color.set(ok ? 0xffffff : 0xff2222);
    }
    resize(w, h, ins) {
      const dpr = Math.min(devicePixelRatio || 1, 2) * (this.q || 1); this.r.setPixelRatio(dpr); this.r.setSize(w, h, false); this.fx.width = w * dpr; this.fx.height = h * dpr; this.dpr = dpr; this.W = w; this.H = h;
      const c = this.cam, port = w < h, pitch = port ? 1.2 : 0.98, pts = []; for (const [x, z] of [[-6, 15.4], [6, 15.4], [-15.4, 6], [-15.4, -6], [15.4, 6], [15.4, -6], [-6, -15.4], [6, -15.4]]) pts.push([x, 0, z]); pts.push([-1.5, 4, -13], [1.5, 4, -13]);
      const aw = w - ins.l - ins.r, ah = h - ins.t - ins.b; c.aspect = w / h; c.fov = port ? 34 : 27; c.clearViewOffset(); let lo = 15, hi = 170, bx; const v = new T.Vector3();
      for (let i = 0; i < 22; i++) { const d = (lo + hi) / 2; c.position.set(0, Math.sin(pitch) * d, Math.cos(pitch) * d); c.lookAt(0, 0, 0); c.far = d + 90; c.updateProjectionMatrix(); c.updateMatrixWorld(); bx = [1e9, -1e9, 1e9, -1e9]; for (const p of pts) { v.set(...p).project(c); const X = (v.x + 1) / 2 * w, Y = (1 - v.y) / 2 * h; bx = [Math.min(bx[0], X), Math.max(bx[1], X), Math.min(bx[2], Y), Math.max(bx[3], Y)]; } if (bx[1] - bx[0] > aw || bx[3] - bx[2] > ah) lo = d; else hi = d; }
      this.base = c.position.clone(); this.ox = (bx[0] + bx[1]) / 2 - (ins.l + aw / 2); this.oy = (bx[2] + bx[3]) / 2 - (ins.t + ah / 2); c.setViewOffset(w, h, this.ox, this.oy, w, h);
    }
    ground(px, py) { this.ray.setFromCamera({ x: px / this.W * 2 - 1, y: 1 - py / this.H * 2 }, this.cam); const r = this.ray.ray, k = -r.origin.y / r.direction.y; return [r.origin.x + r.direction.x * k, r.origin.z + r.direction.z * k]; }
    reset() { for (const o of this.u.values()) this.sc.remove(o.g); for (const m of this.sh.values()) this.sc.remove(m); for (const f of this.falls) this.sc.remove(f.m); this.u.clear(); this.sh.clear(); this.falls = []; this.pops = []; if (this.ruins) this.ruins.forEach(r => this.sc.remove(r)); this.ruins = []; }
    make(e) {
      const g = new T.Group(), o = { g, y: 0, hitT: 0, atk: 1, born: 0, card: e.card }; o.m = e.tower ? KF.tower(e.tower, e.team) : KF.unit(e.card, e.team); g.add(o.m);
      if (e.tower) o.m.traverse(m => m.receiveShadow = true);
      else {
        this.rgeo = this.rgeo || new T.RingGeometry(0.8, 1.05, 24); this.rmat = this.rmat || KF.TEAMS.map(t => new T.MeshBasicMaterial({ color: lin(t.main), transparent: true, opacity: 0.85, depthWrite: false }));
        o.ring = new T.Mesh(this.rgeo, this.rmat[e.team]); o.ring.rotation.x = -Math.PI / 2; o.ring.position.y = 0.05; g.add(o.ring);
        o.mound = new T.Mesh(this.mg && this.mg[e.team] || ((this.mg = this.mg || {})[e.team] = KF.merge([S(0.75, '#8a5a3a', [0, 0, 0], [1, 0.62, 1]), S(0.3, '#a87048', [0.4, 0.15, 0.3]), S(0.26, '#a87048', [-0.45, 0.12, 0.25]), Rk(0.17, '#6d4529', [0.1, 0.42, 0.3]), K(0.26, 0.4, 'T', [0, 0.85, 0], [3.14, 0, 0], 4)], e.team)), KF.mat); o.mound.castShadow = true; g.add(o.mound);
      }
      this.sc.add(g); this.u.set(e.id, o); return o;
    }
    event(e) {
      const o = this.u.get(e.id), y = o ? o.y : 0;
      switch (e.k) {
        case 'spawn': this.burst(e.x, 0.1, e.z, 7, ['#ffffff', KF.TEAMS[e.team].lite], 2.2, 0.16, 2); break;
        case 'attack': if (o) { o.atk = 0; o.aim = Math.atan2(e.x - o.g.position.x, e.z - o.g.position.z); } break;
        case 'hurt': if (o) o.hitT = 0.09; break;
        case 'surface': this.burst(e.x, 0.1, e.z, 14, ['#8a5a3a', '#a87048', '#6d4529'], 2.6, 0.2, 5); break;
        case 'death': this.burst(e.x, e.layer === 'a' ? 2.2 : 0.6, e.z, 10, ['#ffffff', KF.TEAMS[e.team].lite, KF.TEAMS[e.team].main], 2.6, 0.2, 3); break;
        case 'rebirth': this.ring(e.x, e.z, 1.6, '#fff3a3', 0.8); this.burst(e.x, 0.5, e.z, 12, ['#fff3a3', '#ffffff'], 1.2, 0.14, 5); break;
        case 'wave': this.ring(e.x, e.z, e.r * 1.3, '#ffe9c4'); this.burst(e.x, 0.1, e.z, 9, ['#c98a55', '#a87048'], 3, 0.18, 3); break;
        case 'splash': this.ring(e.x, e.z, e.r, e.p === 'spark' ? '#62f4ff' : '#ff9a3d', 0.35); this.burst(e.x, 0.5, e.z, 7, e.p === 'spark' ? ['#62f4ff', '#ffffff'] : ['#ff7a1f', '#ffe14a'], 2.6, 0.16, 3); break;
        case 'cast': if (e.id === 'meteor') { const m = KF.unit('meteor', 0); this.sc.add(m); this.falls.push({ m, x: e.x, z: e.z, t: 0, d: e.delay }); } this.ring(e.x, e.z, e.r, '#ffffff', e.delay + 0.1); break;
        case 'blast': this.shake = Math.max(this.shake, e.id === 'boom' ? 0.15 : 0.4); this.ring(e.x, e.z, e.r * 1.15, e.id === 'quake' ? '#c98a55' : '#ff9a3d', 0.5); this.burst(e.x, 0.2, e.z, 26, e.id === 'quake' ? ['#8a5a3a', '#c98a55', '#6d4529'] : ['#ff7a1f', '#ffd23d', '#5b3a33'], 5, 0.28, 6); break;
        case 'tower': { this.shake = 0.7; this.burst(e.x, 1.5, e.z, 45, ['#d8dbe6', '#8d92a6', KF.TEAMS[e.team].main, '#ffd23d'], 6, 0.34, 8); this.ring(e.x, e.z, 3.4, '#ffffff', 0.6); const r = KF.tower('ruin', e.team); r.position.set(e.x, 0, e.z); if (e.king) r.scale.setScalar(1.5); this.sc.add(r); this.ruins.push(r); break; }
        case 'mod': if (o) { this.ring(o.g.position.x, o.g.position.z, 1.7, '#ff5fae', 0.7); this.burst(o.g.position.x, 0.6 + Math.max(0, y), o.g.position.z, 8, ['#ff5fae', '#ffd0e6'], 1.5, 0.13, 5); } break;
        case 'bolt': { const Y = l => l === 'a' ? 2.5 : 0.7, a = new T.Vector3(e.a[0], Y(e.a[2]), e.a[1]), b = new T.Vector3(e.b[0], Y(e.b[2]), e.b[1]), p = [a]; for (let i = 1; i < 5; i++) p.push(a.clone().lerp(b, i / 5).add(new T.Vector3((Math.random() - 0.5) * 0.5, (Math.random() - 0.5) * 0.5, (Math.random() - 0.5) * 0.5))); p.push(b); const m = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(p, false, 'catmullrom', 0), 12, 0.06, 4), new T.MeshBasicMaterial({ color: lin('#aef8ff'), transparent: true })); this.sc.add(m); this.rings.push({ m, d: 0.2, t: 0, fix: 1, own: 1 }); break; }
        case 'chaos': this.ring(0, 0, 7, '#ff5fae', 0.9); this.burst(0, 1.5, 0, 34, ['#ff5fae', '#ffd0e6', '#ffffff'], 5, 0.22, 7); this.shake = 0.3; break;
      }
    }
    render(G, a, dt) {
      this.time += dt; const t = this.time, seen = new Set(), ts = new Set();
      for (const e of G.ents) {
        if (e.tower && e.hp <= 0) continue; seen.add(e.id); const o = this.u.get(e.id) || this.make(e), g = o.g, m = o.m, p = m.p; o.e = e; o.hitT -= dt; o.atk += dt; o.born += dt;
        const x = e.px + (e.x - e.px) * a, z = e.pz + (e.z - e.pz) * a; g.position.set(x, 0, z); const mt = o.hitT > 0 ? KF.white : KF.mat; if (o.mt !== mt) { o.mt = mt; for (const k in p) p[k].material = mt; }
        if (e.tower) { if (o.aim !== undefined) { let d = o.aim - p.head.rotation.y; d = Math.atan2(Math.sin(d), Math.cos(d)); p.head.rotation.y += d * Math.min(1, dt * 12); } else p.head.rotation.y = [Math.PI, 0, Math.PI / 2, -Math.PI / 2][e.team]; p.head.position.z = 0; p.head.scale.z = 1 - 0.25 * Math.max(0, 1 - o.atk * 5); continue; }
        const L = e.layer, ty = L === 'a' ? 1.9 : L === 'u' && e.surf <= 0 ? -2.6 * e.s.scale : 0; o.y += (ty - o.y) * Math.min(1, dt * 9); let d = e.face - m.rotation.y; d = Math.atan2(Math.sin(d), Math.cos(d)); m.rotation.y += d * Math.min(1, dt * 10);
        const w = e.moving && !(e.wait > 0) ? 1 : 0, ph = t * e.s.speed * 5.5 + e.id, k = Math.max(0, 1 - o.atk * 3.2), sw = Math.sin(k * Math.PI);
        m.position.y = o.y + (L === 'a' ? Math.sin(t * 3 + e.id) * 0.12 : w * Math.abs(Math.sin(ph)) * 0.09); m.visible = o.y > -2.2 * e.s.scale; const b = Math.min(1, o.born * 4), q = 1.22 * e.s.scale * (b < 1 ? b * (1.6 - 0.6 * b) : 1); m.scale.set(q, q * (1 + Math.sin(t * 4 + e.id) * 0.015), q);
        m.position.x = Math.sin(m.rotation.y) * sw * 0.22; m.position.z = Math.cos(m.rotation.y) * sw * 0.22; m.rotation.z = w * Math.sin(ph) * 0.05;
        if (p.legL) { p.legL.rotation.x = Math.sin(ph) * 0.75 * w; p.legR.rotation.x = -p.legL.rotation.x; } if (p.armR) p.armR.rotation.x = e.s.proj ? -sw * 0.35 : k > 0 ? -1.5 + 2.6 * (1 - k) * 1.0 - (1 - k) * 1.1 : w * -Math.sin(ph) * 0.25; if (p.armL) p.armL.rotation.x = w * Math.sin(ph) * 0.35 - (e.card === 'golem' || e.card === 'mole' ? sw * 1.2 : 0);
        if (p.wingL) { const f = Math.sin(t * (e.card === 'bats' ? 22 : 9) + e.id) * 0.7; p.wingL.rotation.z = -f; p.wingR.rotation.z = f; } if (p.drill) p.drill.rotation.z = t * 14; if (e.card === 'worm') p.body.rotation.x = sw * 0.6;
        if (L === 'a' && KF.CARDS[e.card].layer !== 'a') { if (!o.wm) { o.wm = KF.wingsMod(); m.add(o.wm); } const f = Math.sin(t * 13 + e.id) * 0.6; o.wm.p.wingL.rotation.z = -f; o.wm.p.wingR.rotation.z = f; }
        if (e.s.shield && !o.bub) { o.bub = new T.Mesh(this.bg || (this.bg = new T.SphereGeometry(1, 20, 14)), this.bm || (this.bm = new T.MeshBasicMaterial({ color: lin('#8fe9ff'), transparent: true, opacity: 0.28, depthWrite: false }))); g.add(o.bub); } if (o.bub) { o.bub.visible = e.shield > 0 && o.y > -0.5; o.bub.position.y = o.y + 0.8 * e.s.scale; o.bub.scale.setScalar((0.65 + e.s.r) * e.s.scale); }
        const r = (e.s.r + 0.12) * Math.sqrt(e.s.scale); o.ring.scale.setScalar(r); o.mound.visible = L === 'u' && o.y < -0.5; if (o.mound.visible) { o.mound.scale.setScalar(0.75 + e.s.r * 0.6); o.mound.position.y = Math.sin(ph * 1.5) * 0.05; if (w && Math.random() < dt * 5) this.burst(x, 0.1, z, 1, ['#a87048'], 1.2, 0.13, 2); }
        if (e.slow > 0 && Math.random() < dt * 5) this.burst(x, 0.8 + Math.max(0, o.y), z, 1, ['#c9f3ff'], 0.5, 0.1, 1); if (e.s.boom && o.y > -1 && Math.random() < dt * 2.5) this.burst(x, 1 + o.y, z, 1, ['#ffb13d'], 0.5, 0.08, 2);
      }
      for (const [id, o] of this.u) if (!seen.has(id)) { this.sc.remove(o.g); this.u.delete(id); }
      for (const s of G.shots) { ts.add(s.id); let m = this.sh.get(s.id); if (!m) { m = KF.shot(s.kind, s.team); this.sc.add(m); this.sh.set(s.id, m); } const px = s.px === undefined ? s.x : s.px, pz = s.pz === undefined ? s.z : s.pz, x = px + (s.x - px) * a, z = pz + (s.z - pz) * a, end = s.tl === 'a' ? 2.4 : 0.6, y = s.from + (end - s.from) * s.q + Math.sin(s.q * Math.PI) * (s.kind === 'ball' ? 1.6 : 0.5); m.position.set(x, y, z); m.rotation.set(0, Math.atan2(s.tx - x, s.tz - z), 0); }
      for (const [id, m] of this.sh) if (!ts.has(id)) { this.sc.remove(m); this.sh.delete(id); }
      this.falls = this.falls.filter(f => { f.t += dt * (this.scale || 1); const k = Math.min(1, f.t / f.d); f.m.position.set(f.x - (1 - k) * 7, (1 - k) * 19, f.z - (1 - k) * 7); f.m.scale.setScalar(1.3); if (k >= 1) this.sc.remove(f.m); return k < 1; });
      this.rings = this.rings.filter(r => { r.t += dt; const k = r.t / r.d; if (k >= 1) { this.sc.remove(r.m); r.m.material.dispose(); if (r.own) r.m.geometry.dispose(); return false; } if (!r.fix) r.m.scale.setScalar(r.r * (0.25 + 0.75 * Math.sqrt(k))); r.m.material.opacity = 0.85 * (1 - k * k); return true; });
      this.ps.forEach((p, i) => { if (p.l > 0) { p.l -= dt * p.d; p.vy -= 13 * dt; p.x += p.vx * dt; p.y = Math.max(0.06, p.y + p.vy * dt); p.z += p.vz * dt; } const s = p.l > 0 ? p.s * Math.min(1, p.l * 2) : 0; this.o.position.set(p.x || 0, p.y || -5, p.z || 0); this.o.scale.setScalar(s); this.o.rotation.set(i + t * 3, i, 0); this.o.updateMatrix(); this.pm.setMatrixAt(i, this.o.matrix); }); this.pm.instanceMatrix.needsUpdate = true;
      this.wt.offset.set(t * 0.012, Math.sin(t * 0.4) * 0.02); this.core.position.y = 1.9 + Math.sin(t * 1.6) * 0.15; this.core.rotation.y = t * 1.2; const q = Math.floor((1 - (G.nextChaos - G.t) / 30) * 60); if (q !== this.dq) { this.dq = q; this.dial.geometry.dispose(); this.dial.geometry = new T.RingGeometry(2.45, 2.8, 60, 1, Math.PI / 2, -Math.max(0.01, q / 60 * 6.283)); this.dial.material.side = T.DoubleSide; }
      this.zm.opacity = 0.2 + Math.sin(t * 5) * 0.06; this.shake = Math.max(0, this.shake - dt * 1.4); const k = this.calm ? 0 : this.shake * this.shake * 1.4; this.cam.position.set(this.base.x + (Math.random() - 0.5) * k, this.base.y + (Math.random() - 0.5) * k, this.base.z);
      this.r.render(this.sc, this.cam); this.bars();
    }
    bars() {
      const g = this.g2, v = this.v || (this.v = new T.Vector3()); g.setTransform(this.dpr, 0, 0, this.dpr, 0, 0); g.clearRect(0, 0, this.W, this.H); const u = Math.max(0.62, Math.min(1.15, this.H / this.cam.position.length() / 15)); g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round';
      for (const o of this.u.values()) {
        const e = o.e; if (!e || e.hp <= 0) continue; const tw = !!e.tower; if (!tw && e.hp >= e.max && !(e.shield > 0)) continue;
        const hh = tw ? (e.tower === 'king' ? 4.9 : 4) : e.layer === 'u' && e.surf <= 0 ? 1.5 : Math.max(0, o.y) + (1.35 + e.s.r * 1.3) * e.s.scale; v.set(o.g.position.x, hh, o.g.position.z).project(this.cam);
        const x = (v.x + 1) / 2 * this.W, y = (1 - v.y) / 2 * this.H, w = (tw ? 46 : 18 + e.s.r * 24) * u, h = (tw ? 9 : 5.5) * u; g.fillStyle = '#17203a'; g.beginPath(); g.roundRect(x - w / 2 - 1.5, y - h / 2 - 1.5, w + 3, h + 3, 3); g.fill(); g.fillStyle = KF.TEAMS[e.team].main; g.beginPath(); g.roundRect(x - w / 2, y - h / 2, Math.max(2, w * e.hp / e.max), h, 2); g.fill(); g.fillStyle = 'rgba(255,255,255,.35)'; g.fillRect(x - w / 2, y - h / 2, Math.max(2, w * e.hp / e.max), h * 0.4);
        if (e.shield > 0) { g.fillStyle = '#c9f6ff'; g.fillRect(x - w / 2, y - h / 2 - 4 * u, w * e.shield / e.smax, 3 * u); }
        if (tw) { g.font = `${Math.round(13 * u)}px "Lilita One",sans-serif`; g.lineWidth = 3; g.strokeStyle = '#17203a'; g.fillStyle = '#fff'; g.strokeText(Math.ceil(e.hp), x, y - 11 * u); g.fillText(Math.ceil(e.hp), x, y - 11 * u); }
      }
    }
    icons(team = 0) {
      const c = document.createElement('canvas'), n = 220, r = new T.WebGLRenderer({ canvas: c, alpha: true, antialias: true }), out = {}; r.setSize(n, n, false); r.outputEncoding = T.sRGBEncoding; const cam = new T.PerspectiveCamera(24, 1, 0.1, 50), sc = new T.Scene(), sun = new T.DirectionalLight(lin('#fff0d2'), 1); sun.position.set(-2, 4, 5); sc.add(new T.HemisphereLight(lin('#eaf6ff'), lin('#8a7a6a'), 0.8), sun);
      const bx = new T.Box3(), ce = new T.Vector3(), sz = new T.Vector3();
      for (const id in KF.CARDS) { const m = KF.unit(id, team), K2 = KF.CARDS[id]; const g = new T.Group(); g.add(m); m.rotation.y = -0.45; if (K2.count > 1) { const n2 = KF.unit(id, team); n2.position.set(0.55, -0.02, -0.7); n2.rotation.y = -0.45; m.position.x = -0.3; g.add(n2); } sc.add(g); g.updateMatrixWorld(true); bx.setFromObject(g).getCenter(ce); bx.getSize(sz); for (const w of ['wingL', 'wingR']) for (const c of g.children) if (c.p.wingL) c.p[w].rotation.z = w === 'wingL' ? -0.75 : 0.75; const d = Math.max(sz.y, sz.x * (K2.layer === 'a' ? 0.62 : 0.86)) * 2.55 + sz.z / 2; cam.position.set(ce.x, ce.y + d * 0.22, ce.z + d); cam.lookAt(ce); r.render(sc, cam); const o = document.createElement('canvas'); o.width = o.height = n; o.getContext('2d').drawImage(c, 0, 0); out[id] = o.toDataURL(); sc.remove(g); }
      r.dispose(); r.forceContextLoss(); return out;
    }
  }
  KF.View = View;
})();
