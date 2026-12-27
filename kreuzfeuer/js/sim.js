// Reine Spiellogik ohne Grafik: fester Takt, eigener Zufall, lauffähig in Browser und Node.
(function (root) {
  const { CARDS, MODS, CONST: C } = root.KF;
  const RIVAL = [1, 0, 3, 2];
  const D = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

  // Lokale Koordinaten (eigene Basis bei +z) in Weltkoordinaten und zurück
  function toWorld(t, x, z) { return t === 0 ? [x, z] : t === 1 ? [-x, -z] : t === 2 ? [-z, x] : [z, -x]; }
  function toLocal(t, x, z) { return t === 0 ? [x, z] : t === 1 ? [-x, -z] : t === 2 ? [z, -x] : [-z, x]; }

  function stats(id, mods) {
    const s = Object.assign({ scale: 1 }, CARDS[id]);
    if (!s.spell) for (const m of mods || []) MODS[m].apply(s);
    return s;
  }

  // ---- Wege: vier Arme, je zwei Brücken über den Fluss, in der Mitte ein Ring um das Becken ----
  const LN = C.LANE, inMid = o => Math.abs(o.x) < C.HALF && Math.abs(o.z) < C.HALF; // Türme schießen nie in die Mitte
  function walk(x, z, m) {
    const p = Math.max(Math.abs(x), Math.abs(z)), q = Math.min(Math.abs(x), Math.abs(z));
    if (p <= C.RING - m) { if (Math.hypot(x, z) >= C.POOL + m) return true; }
    if (p >= C.HALF + m && p <= C.END - m && q <= C.ARM - m) return true;
    return p >= C.RING - 1 && p <= C.HALF + 1 && Math.abs(q - LN) <= C.BR - m;
  }
  function project(x, z, m) {
    let best = null, bd = 1e9; const X = Math.abs(x), Z = Math.abs(z), tryIt = (a, b) => { const d = Math.hypot(a - X, b - Z); if (d < bd) { bd = d; best = [a, b]; } };
    for (const f of [0, 1]) { const p = f ? X : Z, q = f ? Z : X, put = (P, Q) => f ? tryIt(P, Q) : tryIt(Q, P); put(clamp(p, C.HALF + m, C.END - m), Math.min(q, C.ARM - m)); put(clamp(p, C.RING - 1, C.HALF + 1), clamp(q, LN - C.BR + m, LN + C.BR - m)); }
    let a = Math.min(X, C.RING - m), b = Math.min(Z, C.RING - m); const l = Math.hypot(a, b), R = C.POOL + m + 0.001; if (l < R) { if (l < 0.01) { a = R; b = 0; } else { a *= R / l; b *= R / l; } } tryIt(a, b);
    return [x < 0 ? -best[0] : best[0], z < 0 ? -best[1] : best[1]];
  }
  const TW = []; for (let t = 0; t < 4; t++) for (const [k, x, z] of [['king', 0, C.KING_Z], ['side', -LN, C.SIDE_Z], ['side', LN, C.SIDE_Z]]) { const w = toWorld(t, x, z); TW.push({ x: w[0], z: w[1], r: C.TOWERS[k].r }); }
  // Entfernungsfeld je Ziel (Dijkstra auf einem Raster); die Straßenmitte ist billiger als der Rand
  const CS = 0.4, GN = 2 * Math.ceil(C.END / CS) + 1, GH = (GN - 1) / 2, cell = v => clamp(Math.round(v / CS) + GH, 0, GN - 1), pos = i => (i - GH) * CS, fields = new Map(); let base = null;
  function field(goal) {
    let f = fields.get(goal); if (f) return f;
    if (!base) { base = new Float32Array(GN * GN); for (let j = 0; j < GN; j++) for (let i = 0; i < GN; i++) { const x = pos(i), z = pos(j), p = Math.max(Math.abs(x), Math.abs(z)), q = Math.min(Math.abs(x), Math.abs(z)); base[j * GN + i] = walk(x, z, 0.3) ? 1 + 0.55 * Math.min(1.5, Math.abs((p < C.RING ? p : q) - LN)) * (p < 13 ? 1 : 0.2) : 0; } }
    f = new Float64Array(GN * GN).fill(1e9); const g = goal >= 0 ? TW[goal] : null, heap = [], push = (d, k) => { let i = heap.length; heap.push([d, k]); while (i) { const q = (i - 1) >> 1; if (heap[q][0] <= heap[i][0]) break; [heap[q], heap[i]] = [heap[i], heap[q]]; i = q; } }, pop = () => { const t = heap[0], l = heap.pop(); if (heap.length) { heap[0] = l; let i = 0; for (;;) { let c = 2 * i + 1; if (c >= heap.length) break; if (c + 1 < heap.length && heap[c + 1][0] < heap[c][0]) c++; if (heap[i][0] <= heap[c][0]) break; [heap[c], heap[i]] = [heap[i], heap[c]]; i = c; } } return t; };
    const cost = base.slice(); for (const w of TW) if (w !== g) for (let j = 0; j < GN; j++) for (let i = 0; i < GN; i++) if (Math.hypot(pos(i) - w.x, pos(j) - w.z) < w.r + 0.5) cost[j * GN + i] = 0;
    for (let j = 0; j < GN; j++) for (let i = 0; i < GN; i++) { const x = pos(i), z = pos(j); if (g ? Math.hypot(x - g.x, z - g.z) < 0.5 : cost[j * GN + i] && Math.max(Math.abs(x), Math.abs(z)) < C.RING - 0.8) { f[j * GN + i] = 0; push(0, j * GN + i); } }
    while (heap.length) { const [d, k] = pop(); if (d > f[k]) continue; const i = k % GN, j = (k - i) / GN; for (let b = -1; b < 2; b++) for (let a = -1; a < 2; a++) { const I = i + a, J = j + b; if ((!a && !b) || I < 0 || J < 0 || I >= GN || J >= GN) continue; const q = J * GN + I; if (!cost[q] || (a && b && (!cost[j * GN + I] || !cost[J * GN + i]))) continue; const n = d + cost[q] * (a && b ? 1.414 : 1) * CS; if (n < f[q] - 1e-6) { f[q] = n; push(n, q); } } }
    f.cost = cost; fields.set(goal, f); return f;
  }
  function near(f, x, z) { const i = cell(x), j = cell(z); let k = j * GN + i; if (f[k] < 1e8) return k; let b = -1, bd = 1e9; for (let R = 1; R < 6 && b < 0; R++) for (let a = -R; a <= R; a++) for (let c = -R; c <= R; c++) { const I = i + a, J = j + c; if (I < 0 || J < 0 || I >= GN || J >= GN) continue; const q = J * GN + I, d = Math.hypot(a, c); if (f[q] < 1e8 && d < bd) { bd = d; b = q; } } return b; }
  function clear(ax, az, bx, bz, cost) { const n = Math.ceil(Math.hypot(bx - ax, bz - az) / 0.3); for (let i = 1; i < n; i++) { const x = ax + (bx - ax) * i / n, z = az + (bz - az) * i / n; if (!walk(x, z, 0.25) || (cost && !cost[cell(z) * GN + cell(x)])) return false; } return true; }
  function steer(goal, x, z) {
    const f = field(goal); let k = near(f, x, z); if (k < 0) return null; const path = [k];
    for (let s = 0; s < 9 && f[k] > 0; s++) { let b = k; const i = k % GN, j = (k - i) / GN; for (let c = -1; c < 2; c++) for (let a = -1; a < 2; a++) { const I = i + a, J = j + c; if (I < 0 || J < 0 || I >= GN || J >= GN || (a && c && (!f.cost[j * GN + I] || !f.cost[J * GN + i]))) continue; const q = J * GN + I; if (f[q] < f[b]) b = q; } if (b === k) break; path.push(k = b); }
    for (let s = path.length - 1; s > 0; s -= s > 4 ? 3 : 1) { const i = path[s] % GN, X = pos(i), Z = pos((path[s] - i) / GN); if (clear(x, z, X, Z, f.cost)) return [X, Z]; }
    const q = path[Math.min(1, path.length - 1)], i = q % GN; return [pos(i), pos((q - i) / GN)];
  }

  class Game {
    constructor(o) {
      this.seed = (o.seed || 1) >>> 0; this.t = 0; this.nid = 1; this.ents = []; this.shots = []; this.casts = []; this.events = [];
      this.over = null; this.overtime = false; this.nextChaos = C.CHAOS; this.nextEvent = C.EVENT; this.omen = null; this.byId = new Map();
      this.teams = o.decks.map((deck, i) => {
        const q = this.shuffle(deck.slice());
        const T = { i, rival: RIVAL[i], energy: C.START, hand: q.splice(0, 4), queue: q, mods: {}, st: {}, crowns: 0, alive: true, offer: null, bot: o.bots[i], think: 1 + i * 0.3 };
        deck.forEach(c => { T.mods[c] = []; T.st[c] = stats(c, []); });
        return T;
      });
      for (const T of this.teams) {
        T.towers = [['king', 0, C.KING_Z], ['side', -4, C.SIDE_Z], ['side', 4, C.SIDE_Z]].map(([k, x, z], n) => {
          const [wx, wz] = toWorld(T.i, x, z), s = C.TOWERS[k];
          return this.add({ nav: T.i * 3 + n, tower: k, team: T.i, x: wx, z: wz, s, hp: s.hp, max: s.hp, layer: 'g', cd: 0 });
        });
      }
    }
    rnd() { let t = this.seed = (this.seed + 0x6D2B79F5) >>> 0; t = Math.imul(t ^ t >>> 15, t | 1); t ^= t + Math.imul(t ^ t >>> 7, t | 61); return ((t ^ t >>> 14) >>> 0) / 4294967296; }
    shuffle(a) { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(this.rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }
    pick(a) { return a[Math.floor(this.rnd() * a.length)]; }
    add(e) { e.id = this.nid++; e.px = e.x; e.pz = e.z; e.slow = 0; e.buff = 0; e.grown = 0; e.shield = 0; this.ents.push(e); this.byId.set(e.id, e); return e; }
    ev(k, o) { this.events.push(Object.assign({ k }, o)); }
    layerOf(e) { return e.tower ? 'g' : e.layer === 'u' && e.surf > 0 ? 'g' : e.layer; }
    // Boden aus fünf Feldern in Kreuzform
    inside(x, z, m) { const h = C.HALF - m, a = C.ARM - m, l = C.END - m; x = Math.abs(x); z = Math.abs(z); return (x <= h && z <= h) || (x <= a && z <= l) || (z <= a && x <= l); }

    canPlace(t, id, x, z) {
      if (CARDS[id].spell) return this.inside(x, z, 0);
      const [lx, lz] = toLocal(t, x, z);
      const free = this.teams[RIVAL[t]].towers.some(w => w.hp <= 0);
      return Math.abs(lx) <= C.ARM - 0.3 && lz <= C.END - 0.3 && lz >= (free ? 0.5 : C.HALF);
    }
    play(t, slot, x, z) {
      const T = this.teams[t], id = T.hand[slot], s = T.st[id];
      if (this.over || !T.alive || !id || T.energy < s.cost || !this.canPlace(t, id, x, z)) return false;
      T.energy -= s.cost; T.hand[slot] = T.queue.shift(); T.queue.push(id);
      if (s.spell) { this.casts.push({ t: s.delay, x, z, s, team: t }); this.ev('cast', { id, x, z, team: t, delay: s.delay, r: s.radius }); return true; }
      for (let i = 0; i < s.count; i++) {
        const a = i / s.count * 6.283 + t, r = s.count > 1 ? 0.5 + s.count * 0.06 : 0;
        this.spawn(t, id, s, x + Math.cos(a) * r, z + Math.sin(a) * r, 0.8);
      }
      return true;
    }
    spawn(t, id, s, x, z, delay) {
      const e = this.add({ card: id, team: t, x, z, s, hp: s.hp, max: s.hp, layer: s.layer, cd: 0.3, wait: delay || 0, surf: 0, face: 0 });
      if (s.shield) e.shield = e.smax = s.hp * s.shield;
      this.confine(e); e.px = e.x; e.pz = e.z;
      this.ev('spawn', { id: e.id, x: e.x, z: e.z, team: t });
      return e;
    }
    confine(e) {
      const m = e.s.r * 0.6;
      if (e.layer === 'a') { const l = C.END - m; e.x = clamp(e.x, -l, l); e.z = clamp(e.z, -l, l); return; }
      if (!walk(e.x, e.z, m)) [e.x, e.z] = project(e.x, e.z, m);
    }

    // ---- Großes Ereignis in der Mitte ----
    centerEvent() {
      const k = this.omen; this.omen = null; let n = 0; this.ev('event', { type: k });
      for (const e of this.ents.slice()) {
        if (e.tower || e.hp <= 0 || Math.max(Math.abs(e.x), Math.abs(e.z)) > C.HALF) continue; n++;
        if (k === 'bless') { e.buff = 20; e.hp = Math.min(e.max, e.hp + e.max * 0.5); }
        else if (k === 'doom') { e.shield = 0; e.reborn = true; e.hp = 0; this.why = { id: 'doom', x: e.x, z: e.z }; this.die(e); this.why = null; }
        else { const t = RIVAL[e.team]; if (!this.teams[t].alive) continue; e.team = t; e.tid = 0; }
        this.ev('touched', { id: e.id, type: k });
      }
      return n;
    }

    // ---- Chaos-Auswahl ----
    makeOffer(T) {
      const all = [];
      for (const c in T.mods) { const card = CARDS[c]; if (card.spell) continue; for (const m in MODS) { if (T.mods[c].includes(m)) continue; if ((m === 'fly' && T.mods[c].includes('dig')) || (m === 'dig' && T.mods[c].includes('fly'))) continue; if (MODS[m].ok && !MODS[m].ok(card)) continue; all.push({ card: c, mod: m }); } }
      this.shuffle(all); const out = [];
      for (const o of all) { if (out.length < 3 && !out.some(p => p.mod === o.mod || p.card === o.card)) out.push(o); }
      for (const o of all) { if (out.length < 3 && !out.includes(o)) out.push(o); }
      return out;
    }
    choose(t, i) {
      const T = this.teams[t], o = T.offer && T.offer[i]; if (!o) return false;
      T.offer = null; T.mods[o.card].push(o.mod); const s = T.st[o.card] = stats(o.card, T.mods[o.card]);
      for (const e of this.ents) if (e.team === t && e.card === o.card && !e.child) {
        const q = e.hp / e.max; e.s = s; e.max = s.hp; e.hp = q * s.hp; e.layer = s.layer;
        if (o.mod === 'shield') e.shield = e.smax = s.hp * s.shield;
        this.ev('mod', { id: e.id });
      }
      this.ev('chosen', { team: t, card: o.card, mod: o.mod }); return true;
    }

    // ---- Schaden ----
    hostile(team, e) { return e.hp > 0 && e.team !== team && (!e.tower || RIVAL[team] === e.team); }
    canHit(hits, e) { return !!e.tower || hits.includes(this.layerOf(e)); }
    hurt(e, d, src) {
      if (e.hp <= 0) return 0; if (e.s.armor) d *= e.s.armor;
      if (e.shield > 0) { const a = Math.min(e.shield, d); e.shield -= a; d -= a; if (d <= 0) { this.ev('hurt', { id: e.id, d: a, sh: 1 }); return a; } }
      const real = Math.min(e.hp, d); e.hp -= d; this.ev('hurt', { id: e.id, d });
      if (e.hp <= 0) { this.die(e, src); if (src && src.s && src.hp > 0 && !src.tower && !e.tower && e.dead) { if (src.s.thief) { const T = this.teams[src.team]; T.energy = Math.min(C.MAX, T.energy + 1); } if (src.s.glutton && src.grown < 5) { src.grown++; src.max *= 1 + src.s.glutton * 0.5; src.hp = Math.min(src.max, src.hp + src.max * 0.2); this.ev('grow', { id: src.id }); } } }
      else if (e.s.copy && !e.copied && !e.child && e.hp < e.max * 0.5) { e.copied = true; const c = this.spawn(e.team, e.card, e.s, e.x + 0.6, e.z + 0.3, 0.2); c.copied = true; c.child = true; c.hp = e.max * 0.4; this.ev('mod', { id: c.id }); }
      return real;
    }
    area(team, x, z, r, d, hits, src, towerF) {
      let sum = 0; this.inArea = true;
      for (const e of this.ents.slice()) {
        if (!this.hostile(team, e) || !this.canHit(hits, e)) continue;
        if (Math.hypot(e.x - x, e.z - z) <= r + e.s.r * 0.6) sum += this.strike(src, e, e.tower ? d * (towerF === undefined ? 1 : towerF) : d);
      }
      return sum;
    }
    strike(src, e, d) {
      const S = src && src.s;
      if (S && !src.tower) { if (S.siege && e.tower) d *= S.siege; if (S.execute && !e.tower && e.hp < e.max * 0.35) d *= S.execute; }
      const real = this.hurt(e, d, src);
      if (S && !e.tower && e.hp > 0) {
        if (S.poison) { e.psn = 3; e.pd = Math.max(e.pd || 0, d * S.poison / 3); e.pby = src; }
        if (S.stun && src.n % S.stun === 0) { e.wait = Math.max(e.wait || 0, 0.8); this.ev('stun', { id: e.id }); }
        if (S.charm && src.hp > 0 && this.rnd() < S.charm) { e.team = src.team; e.tid = 0; this.ev('touched', { id: e.id, type: 'swap' }); return real; }
      }
      if (src && src.s && !e.tower && e.hp > 0) {
        if (src.s.frost) e.slow = Math.max(e.slow, src.s.frost);
        if (src.s.knock && src.x !== undefined) { const l = D(e, src) || 1, k = src.s.knock / (e.s.r > 0.8 ? 3 : 1); e.x += (e.x - src.x) / l * k; e.z += (e.z - src.z) / l * k; this.confine(e); }
        if (e.s.thorns && src.hp > 0 && src.s.range < 2) this.hurt(src, d * e.s.thorns, null);
      }
      return real;
    }
    land(src, team, target, x, z, d) {
      const s = src.s; let sum = 0;
      if (s.splash) {
        // bOnly-Truppen treffen mit ihrer Fläche auch Bodentruppen
        sum = this.area(team, x, z, s.splash, d, s.hits || 'g', src); this.ev(s.wave ? 'wave' : 'splash', { x, z, r: s.splash, p: s.proj, team, c: src.card });
      } else if (target && target.hp > 0) sum = this.strike(src, target, d);
      if (s.chain && target) {
        let from = target; const seen = new Set([target.id]);
        for (let i = 0; i < s.chain; i++) {
          let best = null, bd = 3.4;
          for (const e of this.ents) if (!seen.has(e.id) && this.hostile(team, e) && this.canHit(s.hits, e) && D(e, from) < bd) { bd = D(e, from); best = e; }
          if (!best) break; seen.add(best.id); this.ev('bolt', { a: [from.x, from.z, this.layerOf(from)], b: [best.x, best.z, this.layerOf(best)] });
          sum += this.hurt(best, d * 0.55, src); from = best;
        }
      }
      if (s.vamp && src.hp > 0) src.hp = Math.min(src.max, src.hp + sum * s.vamp);
    }
    die(e, src) {
      if (e.tower) return this.towerDown(e);
      if (e.s.rebirth && !e.reborn) { e.reborn = true; e.hp = e.max * 0.5; e.wait = 0.9; this.ev('rebirth', { id: e.id, x: e.x, z: e.z }); return; }
      if (e.s.nova) { this.ev('nova', { x: e.x, z: e.z, r: 2.6 }); for (const o of this.ents) if (!o.tower && this.hostile(e.team, o) && D(o, e) < 2.6) { o.wait = Math.max(o.wait || 0, 1.5); o.slow = Math.max(o.slow, 3); } }
      e.dead = true; const w = this.why; this.ev('death', { id: e.id, x: e.x, z: e.z, team: e.team, layer: this.layerOf(e), by: w ? w.id : src ? src.tower ? 'tower' : src.card : '', sx: w ? w.x : src ? src.x : e.x, sz: w ? w.z : src ? src.z : e.z });
      if (e.s.boom) { this.casts.push({ t: 0.15, x: e.x, z: e.z, s: { dmg: e.s.boom, radius: 2, hits: 'gau', tower: 0.6 }, team: e.team, boom: 1 }); }
      if (e.s.split) for (let i = 0; i < e.s.split; i++) { const c = this.spawn(e.team, 'imps', stats('imps'), e.x + Math.cos(i * 2.1) * 0.6, e.z + Math.sin(i * 2.1) * 0.6, 0.3); c.child = true; }
    }
    towerDown(e) {
      const T = this.teams[e.team], R = this.teams[RIVAL[e.team]];
      this.ev('tower', { id: e.id, x: e.x, z: e.z, team: e.team, king: e.tower === 'king' });
      if (e.tower === 'king') {
        R.crowns = 3; T.alive = false; T.offer = null;
        for (const w of T.towers) if (w !== e && w.hp > 0) { w.hp = 0; this.ev('tower', { id: w.id, x: w.x, z: w.z, team: w.team }); }
        for (const u of this.ents) if (u.team === e.team && !u.tower && !u.dead) { u.hp = 0; u.dead = true; this.ev('death', { id: u.id, x: u.x, z: u.z, team: u.team, layer: 'g' }); }
        this.ev('out', { team: e.team });
      } else if (T.alive) R.crowns++;
    }

    // ---- Takt ----
    speed() { return this.t >= C.MATCH - 60 ? 3 : 1; }
    step(dt) {
      if (this.over) return;
      this.t += dt;
      for (const T of this.teams) if (T.alive) T.energy = Math.min(C.MAX, T.energy + C.REGEN * this.speed() * dt * (T.bot ? T.bot.rate : 1));
      if (this.t >= this.nextChaos) {
        this.nextChaos += C.CHAOS;
        for (const T of this.teams) if (T.alive) { if (T.offer) this.choose(T.i, 0); T.offer = this.makeOffer(T); if (T.bot) this.choose(T.i, Math.floor(this.rnd() * 3)); }
        this.ev('chaos', {});
      }
      if (!this.omen && this.t >= this.nextEvent - C.WARN) { this.omen = this.pick(['bless', 'doom', 'swap']); this.ev('omen', { type: this.omen }); }
      if (this.t >= this.nextEvent) { this.nextEvent += C.EVENT; this.centerEvent(); }
      for (const T of this.teams) if (T.bot && T.alive && (T.think -= dt) <= 0) { T.think = T.bot.pace * (0.6 + this.rnd() * 0.8); this.botThink(T); }
      for (const e of this.ents) { e.px = e.x; e.pz = e.z; }
      for (const e of this.ents) if (e.hp > 0) e.tower ? this.towerTick(e, dt) : this.unitTick(e, dt);
      this.separate();
      for (const p of this.shots) this.shotTick(p, dt);
      this.shots = this.shots.filter(p => !p.done);
      for (const c of this.casts) if ((c.t -= dt) <= 0 && !c.done) {
        c.done = 1; this.why = { id: c.boom ? 'boom' : c.s.id, x: c.x, z: c.z };
        for (const e of this.ents.slice()) if (this.hostile(c.team, e) && this.canHit(c.s.hits, e) && Math.hypot(e.x - c.x, e.z - c.z) <= c.s.radius + e.s.r * 0.6) this.hurt(e, c.s.dmg * (e.tower ? c.s.tower : this.layerOf(e) === 'u' && c.s.under ? c.s.under : 1));
        this.why = null; this.ev('blast', { x: c.x, z: c.z, r: c.s.radius, id: c.boom ? 'boom' : c.s.id });
      }
      this.casts = this.casts.filter(c => !c.done);
      this.ents = this.ents.filter(e => { if (e.dead) this.byId.delete(e.id); return !e.dead; });
      this.checkEnd();
    }
    power(e) {
      let k = e.buff > 0 ? 1.4 : 1; if (e.tower) return 1; e.n = (e.n || 0) + 1;
      if (e.s.crit && e.n % e.s.crit === 0) { k *= 3; this.ev('crit', { id: e.id }); } k *= 1 + 0.15 * e.grown;
      for (const o of this.ents) if (o.s.leader && o !== e && o.team === e.team && !o.tower && o.hp > 0 && D(o, e) < 3.4) { k *= o.s.leader; break; }
      return k;
    }
    shoot(e, target) {
      const s = e.s, k = this.power(e); this.ev('attack', { id: e.id, x: target.x, z: target.z });
      if (s.proj) {
        const go = target => this.shots.push({ id: this.nid++, src: e, team: e.team, target, x: e.x, z: e.z, sx: e.x, sz: e.z, from: e.tower ? (e.tower === 'king' ? 3.6 : 3.3) : this.layerOf(e) === 'a' ? 2.4 : 0.9, kind: s.proj, d: s.dmg * k, v: s.proj === 'harpoon' ? 15 : 11, tx: target.x, tz: target.z, q: 0 }); go(target);
        if (s.double) { let b = null, bd = s.range + 0.8; for (const o of this.ents) if (o !== target && this.hostile(e.team, o) && !(o.wait > 0) && this.canHit(s.hits, o)) { const d = D(e, o) - o.s.r - s.r; if (d < bd) { bd = d; b = o; } } if (b) go(b); }
      }
      else this.land(e, e.team, target, target.x, target.z, s.dmg * k);
    }
    shotTick(p, dt) {
      if (p.target.hp > 0) { p.tx = p.target.x; p.tz = p.target.z; p.tl = this.layerOf(p.target); }
      const dx = p.tx - p.x, dz = p.tz - p.z, l = Math.hypot(dx, dz), v = p.v * dt; p.px = p.x; p.pz = p.z;
      if (l <= v + 0.1) { p.done = true; p.x = p.tx; p.z = p.tz; this.land(p.src, p.team, p.target, p.tx, p.tz, p.d); return; }
      p.x += dx / l * v; p.z += dz / l * v; const g = Math.hypot(p.x - p.sx, p.z - p.sz); p.q = g / (g + l - v);
    }
    nearest(e, max, unitsOnly) {
      let best = null, bd = max;
      for (const o of this.ents) {
        if (!this.hostile(e.team, o) || o.wait > 0 || (unitsOnly && o.tower) || (e.tower && inMid(o)) || !this.canHit(e.s.hits, o)) continue;
        const d = D(e, o) - o.s.r - e.s.r; if (d >= bd) continue;
        // über den Fluss hinweg nur angreifen, was schon in Reichweite ist
        if (!e.tower && e.layer !== 'a' && d > e.s.range && !clear(e.x, e.z, o.x, o.z)) continue; bd = d; best = o;
      }
      return best;
    }
    towerTick(e, dt) {
      e.cd -= dt; if (e.cd > 0) return;
      let t = this.byId.get(e.tid);
      if (!t || t.hp <= 0 || inMid(t) || !this.canHit(e.s.hits, t) || D(e, t) - t.s.r - e.s.r > e.s.range) t = this.nearest(e, e.s.range, true);
      e.tid = t && t.id; if (t) { e.cd = e.s.rate; this.shoot(e, t); }
    }
    unitTick(e, dt) {
      if (e.psn > 0) { e.psn -= dt; this.why = { id: 'poison', x: e.x, z: e.z }; this.hurt(e, e.pd * dt, e.pby); this.why = null; if (e.hp <= 0) return; }
      if (e.wait > 0) { e.wait -= dt; e.moving = false; if (e.wait <= 0 && e.s.impact && !e.landed && !e.child) { e.landed = true; this.area(e.team, e.x, e.z, 2.2, e.s.impact, 'gu', null); this.ev('wave', { x: e.x, z: e.z, r: 2.2 }); } return; }
      if (e.s.regen && e.hp < e.max) e.hp = Math.min(e.max, e.hp + e.max * e.s.regen * dt);
      if (e.s.burn && (e.bt = (e.bt || 0) - dt) <= 0) { e.bt = 0.5; for (const o of this.ents) if (!o.tower && this.hostile(e.team, o) && this.layerOf(o) === this.layerOf(e) && D(o, e) < 1.5 + o.s.r) { this.why = { id: 'burn', x: e.x, z: e.z }; this.hurt(o, e.s.burn * 0.5, e); this.why = null; } }
      const s = e.s, f = (e.slow > 0 ? 0.55 : 1) * (e.buff > 0 ? 1.35 : 1) * (e.s.fury && e.hp < e.max * 0.5 ? e.s.fury : 1); e.slow -= dt; e.buff -= dt; e.cd -= dt * f; e.surf -= dt; e.moving = false;
      let t = this.byId.get(e.tid);
      const inR = o => !(o.tower && inMid(e)) && D(e, o) - o.s.r - s.r <= s.range;
      if (!t || t.hp <= 0 || !this.canHit(s.hits, t) || t.tower || !inR(t)) {
        t = s.bOnly ? null : this.nearest(e, Math.max(4.2, s.range + 0.6), true);
        if (!t) { let bd = 1e9; for (const w of this.teams[RIVAL[e.team]].towers) if (w.hp > 0) { let d = D(e, w); if (e.layer !== 'a') { const f = field(w.nav), k = near(f, e.x, e.z); if (k >= 0) d = f[k]; } if (d < bd) { bd = d; t = w; } } }
      }
      e.tid = t && t.id;
      let gx = 0, gz = 0;
      if (t) {
        e.face = Math.atan2(t.x - e.x, t.z - e.z);
        if (inR(t)) { if (e.layer === 'u') { if (e.surf <= 0) { this.ev('surface', { id: e.id, x: e.x, z: e.z }); e.cd = Math.max(e.cd, 0.45); } e.surf = 1.2; } if (e.cd <= 0) { e.cd = s.rate; this.shoot(e, t); } return; }
        gx = t.x; gz = t.z;
      } else if (e.layer === 'a' ? Math.hypot(e.x, e.z) < 3 : Math.max(Math.abs(e.x), Math.abs(e.z)) < C.RING - 0.8) return; // Duell gewonnen: die Mitte halten
      if (e.layer !== 'a' && (!t || t.tower)) { const w = steer(t ? t.nav : -1, e.x, e.z); if (w) [gx, gz] = w; }
      let dx = gx - e.x, dz = gz - e.z; const l = Math.hypot(dx, dz) || 1; dx /= l; dz /= l;
      const v = s.speed * f * dt; e.x += dx * v; e.z += dz * v; e.face = Math.atan2(dx, dz); e.moving = true; this.confine(e);
    }
    separate() {
      const E = this.ents, n = E.length;
      for (let i = 0; i < n; i++) {
        const a = E[i]; if (a.hp <= 0) continue; const la = this.layerOf(a);
        for (let j = i + 1; j < n; j++) {
          const b = E[j]; if (b.hp <= 0 || (a.tower && b.tower) || la !== this.layerOf(b)) continue;
          const m = (a.s.r + b.s.r) * (a.tower || b.tower ? 1 : 0.92), dx = b.x - a.x, dz = b.z - a.z; if (Math.abs(dx) > m || Math.abs(dz) > m) continue;
          let d = Math.hypot(dx, dz); if (d >= m) continue; if (d < 0.01) d = 0.01;
          const p = (m - d) / d * 0.5, wa = a.tower ? 0 : b.tower ? 1 : b.s.r * b.s.r / (a.s.r * a.s.r + b.s.r * b.s.r), wb = b.tower ? 0 : 1 - wa;
          a.x -= (dx + 0.001) * p * wa; a.z -= dz * p * wa; b.x += (dx + 0.001) * p * wb; b.z += dz * p * wb;
          if (!a.tower) this.confine(a); if (!b.tower) this.confine(b);
        }
      }
    }
    duel(a) {
      const A = this.teams[a], B = this.teams[RIVAL[a]];
      if (A.crowns !== B.crowns) return A.crowns > B.crowns ? a : B.i;
      const low = T => Math.min(...T.towers.filter(w => w.hp > 0).map(w => w.hp / w.max).concat(1)), x = low(A), y = low(B);
      return Math.abs(x - y) < 0.001 ? -1 : x > y ? a : B.i;
    }
    checkEnd() {
      const [A, B] = this.teams; let end = !A.alive || !B.alive;
      if (!end && this.t >= C.MATCH) {
        if (A.crowns !== B.crowns) end = true;
        else if (!this.overtime) { this.overtime = true; this.ev('overtime', {}); }
        else if (this.t >= C.MATCH + C.OVERTIME) end = true;
      }
      if (end) { this.over = { winner: this.duel(0), side: this.duel(2) }; this.ev('over', this.over); }
    }

    // ---- Computergegner ----
    botThink(T) {
      const hand = T.hand.map((id, i) => ({ id, i, s: T.st[id] })).filter(c => c.s.cost <= T.energy); if (!hand.length) return;
      const L = e => toLocal(T.i, e.x, e.z);
      const foes = this.ents.filter(e => !e.tower && e.team !== T.i && e.hp > 0);
      const danger = foes.filter(e => { const [x, z] = L(e); return z > (e.team === T.rival ? 2 : 5.4) && Math.abs(x) < C.HALF; }).sort((a, b) => L(b)[1] - L(a)[1]);
      const put = (c, lx, lz) => { const [x, z] = toWorld(T.i, clamp(lx, -5.7, 5.7), clamp(lz, C.HALF + 0.1, C.END - 0.7)); return this.play(T.i, c.i, x, z); };
      const spells = hand.filter(c => c.s.spell), units = hand.filter(c => !c.s.spell);
      for (const c of spells) {
        let best = null, bn = 0;
        for (const e of foes) { let n = 0; for (const o of foes) if (D(e, o) < c.s.radius && this.canHit(c.s.hits, o)) n += Math.min(o.hp, c.s.dmg * (c.s.under && this.layerOf(o) === 'u' ? 2 : 1)); if (n > bn) { bn = n; best = e; } }
        if (best && bn > c.s.dmg * 1.9) { if (this.play(T.i, c.i, best.x, best.z)) return; }
        const w = this.teams[T.rival].towers.find(w => w.hp > 0 && w.hp < c.s.dmg * c.s.tower); if (w && this.play(T.i, c.i, w.x, w.z)) return;
      }
      if (danger.length) {
        const e = danger[0], [x, z] = L(e), threat = danger.reduce((n, o) => n + (o.s.cost || 2) / (o.s.count || 1), 0);
        const own = this.ents.filter(o => o.team === T.i && !o.tower && L(o)[1] > 2 && o.hp > 0).reduce((n, o) => n + (o.s.cost || 2) / (o.s.count || 1), 0);
        if (own < threat * 1.2) { const a = units.filter(c => c.s.hits.includes(this.layerOf(e))); if (a.length) { a.sort((p, q) => p.s.cost - q.s.cost); const c = this.rnd() < 0.6 ? a[0] : this.pick(a); return put(c, x * 0.7, Math.max(z + (c.s.range > 2 ? 3 : 0.8), C.HALF + 0.6)); } }
      }
      if (!units.length || T.energy < T.bot.save * (this.speed() > 1 ? 0.75 : 1)) return;
      const lane = this.rnd() < 0.5 ? -1 : 1, tank = units.find(c => c.s.hp > 1900), c = tank && this.rnd() < 0.7 ? tank : this.pick(units);
      const front = this.ents.find(o => o.team === T.i && !o.tower && o.s.hp > 1200 && L(o)[1] > 0);
      put(c, front ? L(front)[0] + (this.rnd() - 0.5) * 2 : lane * (3 + this.rnd() * 2), c === tank ? 8.8 : front ? Math.max(C.HALF + 0.3, L(front)[1] + 1.5) : C.HALF + 0.3 + this.rnd() * 2);
    }
  }
  const LEVELS = { easy: { name: 'Leicht', pace: 2.6, save: 9.5, rate: 0.75 }, normal: { name: 'Normal', pace: 1.3, save: 7.5, rate: 1 }, hard: { name: 'Schwer', pace: 0.7, save: 6, rate: 1.2 } };
  function botDeck(rnd) {
    const ids = Object.keys(CARDS), sh = a => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
    const deck = new Set(); const need = f => { const c = sh(ids).find(i => !deck.has(i) && f(CARDS[i])); if (c) deck.add(c); };
    need(c => c.spell); need(c => !c.spell && c.hits.includes('a')); need(c => !c.spell && c.hits.includes('u') && c.layer === 'g'); need(c => c.layer === 'u'); need(c => c.layer === 'a'); need(c => c.bOnly); need(c => c.cost <= 3 && !c.spell); need(c => !c.spell && c.hits.includes('a'));
    while (deck.size < 8) need(c => !c.spell); return [...deck];
  }
  Object.assign(root.KF, { Game, walk, stats, toWorld, toLocal, LEVELS, botDeck });
})(typeof window !== 'undefined' ? window : globalThis);
