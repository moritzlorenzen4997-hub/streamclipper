// node test.js  –  lässt Computergegner gegeneinander spielen und prüft Regeln und Balance
require('./js/data.js'); require('./js/sim.js');
const { Game, LEVELS, botDeck, CARDS, CONST } = KF, assert = require('assert');
const N = +process.argv[2] || 60, OFF = +process.argv[3] || 0, win = [0, 0, 0, 0, 0], use = {}, won = {}; let len = 0, maxE = 0, ot = 0, crowns = 0, ko = 0, stuck = 0, touched = 0; const types = {};
for (let g = OFF; g < OFF + N; g++) {
  let s = g * 7919 + 1; const r = () => { s = Math.imul(s ^ s >>> 15, 0x2c1b3c6d) + 0x1234567 >>> 0; return s / 4294967296; };
  const decks = [0, 1, 2, 3].map(() => botDeck(r)); decks.forEach(d => assert.equal(new Set(d).size, 8));
  const G = new Game({ seed: g + 1, decks, bots: decks.map(() => LEVELS.normal) });
  const seen = new Map(); let chaos = 0, evs = 0;
  while (!G.over) {
    G.step(0.05); maxE = Math.max(maxE, G.ents.length);
    for (const e of G.events) { if (e.k === 'chaos') chaos++; if (e.k === 'event') { evs++; types[e.type] = (types[e.type] || 0) + 1; } if (e.k === 'touched') touched++; } for (const e of G.events) if (e.k === 'attack') { const w = G.byId.get(e.id); assert(!(w && w.tower && Math.abs(e.x) < CONST.HALF && Math.abs(e.z) < CONST.HALF), 'Turm trifft die Mitte'); }
    G.events.length = 0;
    for (const e of G.ents) {
      assert(isFinite(e.x + e.z + e.hp), 'NaN bei ' + e.card);
      assert(e.tower || e.layer === 'a' || KF.walk(e.x, e.z, -0.05), e.card + ' außerhalb');
      if (!e.tower && e.moving) { const q = seen.get(e.id); if (!q || Math.hypot(q.x - e.x, q.z - e.z) > 0.5) seen.set(e.id, { x: e.x, z: e.z, t: G.t }); else if (G.t - q.t > 6) { stuck++; q.t = G.t; } }
    }
    assert(G.t < 260);
  }
  assert.equal(evs, Math.floor(G.t / 90 + 1e-6)); assert.equal(chaos, Math.floor(G.t / 30 + 1e-6)); len += G.t; if (G.overtime) ot++;
  win[G.over.winner < 0 ? 4 : G.over.winner]++; crowns += G.teams[0].crowns + G.teams[1].crowns; if (!G.teams[0].alive || !G.teams[1].alive) ko++;
  [[0, G.over.winner], [1, G.over.winner], [2, G.over.side], [3, G.over.side]].forEach(([t, w]) => decks[t].forEach(c => { use[c] = (use[c] || 0) + 1; if (w === t) won[c] = (won[c] || 0) + 1; }));
}
console.log({ N, win, ko, ot, avg: (len / N).toFixed(0), maxE, stuck, types, touched, crowns: (crowns / N).toFixed(1) });
console.log(Object.keys(CARDS).map(c => c + ' ' + Math.round(100 * (won[c] || 0) / use[c]) + '%').join('  '));
