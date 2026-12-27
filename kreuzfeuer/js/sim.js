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

  class Game {
    constructor(o) {
      this.seed = (o.seed || 1) >>> 0; this.t = 0; this.nid = 1; this.ents = []; this.shots = []; this.casts = []; this.events = [];
      this.over = null; this.overtime = false; this.nextChaos = C.CHAOS; this.byId = new Map();
      this.teams = o.decks.map((deck, i) => {
        const q = this.shuffle(deck.slice());
        const T = { i, rival: RIVAL[i], energy: C.START, hand: q.splice(0, 4), queue: q, mods: {}, st: {}, crowns: 0, alive: true, offer: null, bot: o.bots[i], think: 1 + i * 0.3 };
        deck.forEach(c => { T.mods[c] = []; T.st[c] = stats(c, []); });
        return T;
      });
      for (const T of this.teams) {
        T.towers = [['king', 0, C.KING_Z], ['side', -4, C.SIDE_Z], ['side', 4, C.SIDE_Z]].map(([k, x, z]) => {
          const [wx, wz] = toWorld(T.i, x, z), s = C.TOWERS[k];
          return this.add({ tower: k, team: T.i, x: wx, z: wz, s, hp: s.hp, max: s.hp, layer: 'g', cd: 0 });
        });
      }
    }
    rnd() { let t = this.seed = (this.seed + 0x6D2B79F5) >>> 0; t = Math.imul(t ^ t >>> 15, t | 1); t ^= t + Math.imul(t ^ t >>> 7, t | 61); return ((t ^ t >>> 14) >>> 0) / 4294967296; }
    shuffle(a) { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(this.rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }
    pick(a) { return a[Math.floor(this.rnd() * a.length)]; }
    add(e) { e.id = this.nid++; e.px = e.x; e.pz = e.z; e.slow = 0; e.shield = 0; this.ents.push(e); this.byId.set(e.id, e); return e; }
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
      const m = e.s.r * 0.6, h = C.HALF - m, a = C.ARM - m, l = C.END - m;
      e.x = clamp(e.x, -l, l); e.z = clamp(e.z, -l, l);
      if (e.layer === 'a' || this.inside(e.x, e.z, m)) return;
      // auf den nächstgelegenen begehbaren Punkt zurücksetzen
      const x = Math.abs(e.x), z = Math.abs(e.z); let best = null, bd = 1e9;
      for (const [w, d] of [[h, h], [a, l], [l, a]]) { const X = Math.min(x, w), Z = Math.min(z, d), q = Math.hypot(X - x, Z - z); if (q < bd) { bd = q; best = [X, Z]; } }
      e.x = Math.sign(e.x) * best[0]; e.z = Math.sign(e.z) * best[1];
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
      if (e.hp <= 0) return 0;
      if (e.shield > 0) { const a = Math.min(e.shield, d); e.shield -= a; d -= a; if (d <= 0) { this.ev('hurt', { id: e.id, d: a, sh: 1 }); return a; } }
      const real = Math.min(e.hp, d); e.hp -= d; this.ev('hurt', { id: e.id, d });
      if (e.hp <= 0) this.die(e, src);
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
      const real = this.hurt(e, d, src);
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
        sum = this.area(team, x, z, s.splash, d, s.hits || 'g', src); this.ev(s.wave ? 'wave' : 'splash', { x, z, r: s.splash, p: s.proj, team });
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
    die(e) {
      if (e.tower) return this.towerDown(e);
      if (e.s.rebirth && !e.reborn) { e.reborn = true; e.hp = e.max * 0.5; e.wait = 0.9; this.ev('rebirth', { id: e.id, x: e.x, z: e.z }); return; }
      e.dead = true; this.ev('death', { id: e.id, x: e.x, z: e.z, team: e.team, layer: this.layerOf(e) });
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
    speed() { return this.overtime ? 3 : this.t >= C.MATCH - 60 ? 2 : 1; }
    step(dt) {
      if (this.over) return;
      this.t += dt;
      for (const T of this.teams) if (T.alive) T.energy = Math.min(C.MAX, T.energy + C.REGEN * this.speed() * dt * (T.bot ? T.bot.rate : 1));
      if (this.t >= this.nextChaos) {
        this.nextChaos += C.CHAOS;
        for (const T of this.teams) if (T.alive) { if (T.offer) this.choose(T.i, 0); T.offer = this.makeOffer(T); if (T.bot) this.choose(T.i, Math.floor(this.rnd() * 3)); }
        this.ev('chaos', {});
      }
      for (const T of this.teams) if (T.bot && T.alive && (T.think -= dt) <= 0) { T.think = T.bot.pace * (0.6 + this.rnd() * 0.8); this.botThink(T); }
      for (const e of this.ents) { e.px = e.x; e.pz = e.z; }
      for (const e of this.ents) if (e.hp > 0) e.tower ? this.towerTick(e, dt) : this.unitTick(e, dt);
      this.separate();
      for (const p of this.shots) this.shotTick(p, dt);
      this.shots = this.shots.filter(p => !p.done);
      for (const c of this.casts) if ((c.t -= dt) <= 0 && !c.done) {
        c.done = 1;
        for (const e of this.ents.slice()) if (this.hostile(c.team, e) && this.canHit(c.s.hits, e) && Math.hypot(e.x - c.x, e.z - c.z) <= c.s.radius + e.s.r * 0.6) this.hurt(e, c.s.dmg * (e.tower ? c.s.tower : this.layerOf(e) === 'u' && c.s.under ? c.s.under : 1));
        this.ev('blast', { x: c.x, z: c.z, r: c.s.radius, id: c.boom ? 'boom' : c.s.id });
      }
      this.casts = this.casts.filter(c => !c.done);
      this.ents = this.ents.filter(e => { if (e.dead) this.byId.delete(e.id); return !e.dead; });
      this.checkEnd();
    }
    shoot(e, target) {
      const s = e.s; this.ev('attack', { id: e.id, x: target.x, z: target.z });
      if (s.proj) this.shots.push({ id: this.nid++, src: e, team: e.team, target, x: e.x, z: e.z, sx: e.x, sz: e.z, from: e.tower ? (e.tower === 'king' ? 3.6 : 3.3) : this.layerOf(e) === 'a' ? 2.4 : 0.9, kind: s.proj, d: s.dmg, v: s.proj === 'harpoon' ? 15 : 11, tx: target.x, tz: target.z, q: 0 });
      else this.land(e, e.team, target, target.x, target.z, s.dmg);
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
        if (!this.hostile(e.team, o) || o.wait > 0 || (unitsOnly && o.tower) || !this.canHit(e.s.hits, o)) continue;
        const d = D(e, o) - o.s.r - e.s.r; if (d < bd) { bd = d; best = o; }
      }
      return best;
    }
    towerTick(e, dt) {
      e.cd -= dt; if (e.cd > 0) return;
      let t = this.byId.get(e.tid);
      if (!t || t.hp <= 0 || !this.canHit(e.s.hits, t) || D(e, t) - t.s.r - e.s.r > e.s.range) t = this.nearest(e, e.s.range, true);
      e.tid = t && t.id; if (t) { e.cd = e.s.rate; this.shoot(e, t); }
    }
    unitTick(e, dt) {
      if (e.wait > 0) { e.wait -= dt; return; }
      const s = e.s, f = e.slow > 0 ? 0.55 : 1; e.slow -= dt; e.cd -= dt * f; e.surf -= dt; e.moving = false;
      let t = this.byId.get(e.tid);
      const inR = o => D(e, o) - o.s.r - s.r <= s.range;
      if (!t || t.hp <= 0 || !this.canHit(s.hits, t) || t.tower || !inR(t)) {
        t = s.bOnly ? null : this.nearest(e, Math.max(4.2, s.range + 0.6), true);
        if (!t) { let bd = 1e9; for (const w of this.teams[RIVAL[e.team]].towers) if (w.hp > 0 && D(e, w) < bd) { bd = D(e, w); t = w; } }
      }
      e.tid = t && t.id;
      let gx = 0, gz = 0;
      if (t) {
        e.face = Math.atan2(t.x - e.x, t.z - e.z);
        if (inR(t)) { if (e.layer === 'u') { if (e.surf <= 0) { this.ev('surface', { id: e.id, x: e.x, z: e.z }); e.cd = Math.max(e.cd, 0.45); } e.surf = 1.2; } if (e.cd <= 0) { e.cd = s.rate; this.shoot(e, t); } return; }
        gx = t.x; gz = t.z;
      } else if (Math.hypot(e.x, e.z) < 2.2) return; // Duell gewonnen: die Mitte halten
      let dx = gx - e.x, dz = gz - e.z; const l = Math.hypot(dx, dz) || 1; dx /= l; dz /= l;
      if (e.layer !== 'a') {
        // Um Ecken der Kreuzform laufen, wenn das Ziel in einem anderen Arm liegt
        const h = C.ARM - 0.6; if (Math.abs(e.x) > C.HALF && Math.abs(gx) < C.HALF && Math.abs(gz) > C.HALF || Math.abs(e.z) > C.HALF && Math.abs(gz) < C.HALF && Math.abs(gx) > C.HALF) { const cx = clamp(e.x, -h, h) * 0.8, cz = clamp(e.z, -h, h) * 0.8, k = Math.hypot(cx - e.x, cz - e.z); if (k > 0.3) { dx = (cx - e.x) / k; dz = (cz - e.z) / k; } }
        if (e.layer === 'g') for (const o of this.ents) {
          if (!o.tower || o.hp <= 0 || o === t) continue;
          const nx = e.x - o.x, nz = e.z - o.z, d = Math.hypot(nx, nz) || 1;
          if (d < o.s.r + s.r + 0.25) { const dot = (dx * nx + dz * nz) / d; if (dot < 0) { const side = (-nz * dx + nx * dz) / d; let sg = Math.abs(side) > 0.05 ? Math.sign(side) : (e.id & 1 ? 1 : -1);
            // Seitentürme immer innen umlaufen, außen ist der Spalt zu schmal
            if (o.tower === 'side') { const v = o.team < 2 ? -nz * -Math.sign(o.x) : nx * -Math.sign(o.z); if (Math.abs(v) > 0.05) sg = Math.sign(v); }
             dx = -nz / d * sg + nx / d * 0.15; dz = nx / d * sg + nz / d * 0.15; } }
        }
      }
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
      const danger = foes.filter(e => { const [x, z] = L(e); return z > (e.team === T.rival ? 2 : 6) && Math.abs(x) < C.HALF; }).sort((a, b) => L(b)[1] - L(a)[1]);
      const put = (c, lx, lz) => { const [x, z] = toWorld(T.i, clamp(lx, -5.7, 5.7), clamp(lz, C.HALF + 0.1, 20.5)); return this.play(T.i, c.i, x, z); };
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
      put(c, front ? L(front)[0] + (this.rnd() - 0.5) * 2 : lane * (3 + this.rnd() * 2), c === tank ? 12 : front ? Math.max(C.HALF + 0.3, L(front)[1] + 1.5) : C.HALF + 0.3 + this.rnd() * 2);
    }
  }
  const LEVELS = { easy: { name: 'Leicht', pace: 2.6, save: 9.5, rate: 0.75 }, normal: { name: 'Normal', pace: 1.3, save: 7.5, rate: 1 }, hard: { name: 'Schwer', pace: 0.7, save: 6, rate: 1.2 } };
  function botDeck(rnd) {
    const ids = Object.keys(CARDS), sh = a => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
    const deck = new Set(); const need = f => { const c = sh(ids).find(i => !deck.has(i) && f(CARDS[i])); if (c) deck.add(c); };
    need(c => c.spell); need(c => !c.spell && c.hits.includes('a')); need(c => !c.spell && c.hits.includes('u') && c.layer === 'g'); need(c => c.layer === 'u'); need(c => c.layer === 'a'); need(c => c.bOnly); need(c => c.cost <= 3 && !c.spell); need(c => !c.spell && c.hits.includes('a'));
    while (deck.size < 8) need(c => !c.spell); return [...deck];
  }
  Object.assign(root.KF, { Game, stats, toWorld, toLocal, LEVELS, botDeck });
})(typeof window !== 'undefined' ? window : globalThis);
