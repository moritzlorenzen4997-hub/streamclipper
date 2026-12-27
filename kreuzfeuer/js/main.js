// Ablauf, Eingabe, Oberfläche und Ton.
{
  const $ = i => document.getElementById(i), { CARDS, MODS, TEAMS, CONST: C, Game, LEVELS, botDeck, stats } = KF;
  const svg = (p, f) => `<svg viewBox="0 0 24 24" fill="${f ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${p}</svg>`;
  const LAYER = { g: ['Boden', svg('<path d="M3 19h18M12 4v10M8 10l4 4 4-4"/>')], a: ['Luft', svg('<path d="M12 9C9 4 4 4 2 7c4 0 5 3 6 6 2-1 3-1 4 1 1-2 2-2 4-1 1-3 2-6 6-6-2-3-7-3-10 2z"/>', 1)], u: ['Untergrund', svg('<path d="M3 6h18M12 9v11M7 15l5 5 5-5"/>')], z: ['Zauber', svg('<path d="M12 2l2.6 7.4L22 12l-7.4 2.6L12 22l-2.6-7.4L2 12l7.4-2.6z"/>', 1)] };
  const IC = {
    rage: ['<path d="M13 2L5 14h6l-1 8 9-13h-6z"/>', 1], giant: ['<path d="M12 21V5M5 11l7-7 7 7M5 21h14"/>'], twin: ['<circle cx="8" cy="8" r="3.5"/><circle cx="16" cy="8" r="3.5"/><path d="M2 21c0-9 12-9 12 0zM15 14c4 0 7 2 7 7h-5z"/>', 1], split: ['<path d="M12 3v6M12 9l-7 10M12 9l7 10M12 9v11"/>'], boom: ['<circle cx="11" cy="14" r="7"/><path d="M16 8l3-4M20 2l1 3"/>', 1], frost: ['<path d="M12 2v20M3.5 7l17 10M20.5 7l-17 10"/>'], vamp: ['<path d="M12 2c5 7 7 9 7 13a7 7 0 01-14 0c0-4 2-6 7-13z"/>', 1], chain: ['<path d="M3 5l6 4-3 3 8 3-3 3 10 3"/>'], fly: LAYER.a, dig: LAYER.u,
    eye: ['<path d="M2 12c5-8 15-8 20 0-5 8-15 8-20 0z"/><circle cx="12" cy="12" r="2.5"/>'], turbo: ['<path d="M4 5l7 7-7 7M13 5l7 7-7 7"/>'], cheap: ['<circle cx="12" cy="12" r="9"/><path d="M8 12h8"/>'], shield: ['<path d="M12 2l8 3v6c0 6-4 9-8 11-4-2-8-5-8-11V5z"/>', 1], knock: ['<path d="M3 12h13M11 6l6 6-6 6M21 4v16"/>'], rebirth: ['<path d="M20 12a8 8 0 11-3-6M20 2v5h-5"/>'], thorns: ['<path d="M12 2l3 6 7-1-4 5 4 5-7-1-3 6-3-6-7 1 4-5-4-5 7 1z"/>', 1]
  };
  const modIcon = m => IC[m] === LAYER.a || IC[m] === LAYER.u ? IC[m][1] : svg(...IC[m]);
  const load = (k, d) => { try { return JSON.parse(localStorage.getItem('kf_' + k)) ?? d; } catch (e) { return d; } }, save = (k, v) => { try { localStorage.setItem('kf_' + k, JSON.stringify(v)); } catch (e) { /* ohne Speicher spielbar */ } };
  let deck = load('deck', KF.DECK), level = load('level', 'normal'), muted = load('mute', false), gq = load('gfx', 'auto');
  if (!Array.isArray(deck) || deck.length !== 8 || new Set(deck).size !== 8 || deck.some(c => !CARDS[c])) deck = KF.DECK.slice(); if (!LEVELS[level]) level = 'normal';

  // ---- Ton ----
  let ac = null, lastS = {};
  function snd(k) {
    if (muted || !ac || mode !== 'play') return; const n = ac.currentTime; if (n - (lastS[k] || 0) < 0.06) return; lastS[k] = n;
    const tone = (f, f2, d, type, v, w = 0) => { const o = ac.createOscillator(), g = ac.createGain(); o.type = type; o.frequency.setValueAtTime(f, n + w); o.frequency.exponentialRampToValueAtTime(f2, n + w + d); g.gain.setValueAtTime(v, n + w); g.gain.exponentialRampToValueAtTime(0.001, n + w + d); o.connect(g).connect(ac.destination); o.start(n + w); o.stop(n + w + d); };
    const noise = (d, v, f) => { const b = ac.createBuffer(1, ac.sampleRate * d, ac.sampleRate), a = b.getChannelData(0); for (let i = 0; i < a.length; i++) a[i] = (Math.random() * 2 - 1) * (1 - i / a.length) ** 2; const s = ac.createBufferSource(), g = ac.createGain(), q = ac.createBiquadFilter(); q.type = 'lowpass'; q.frequency.value = f; g.gain.value = v; s.buffer = b; s.connect(q).connect(g).connect(ac.destination); s.start(); };
    ({ play: () => { tone(260, 520, 0.12, 'triangle', 0.2); noise(0.1, 0.12, 900); }, hit: () => noise(0.06, 0.07, 1800), shoot: () => tone(700, 300, 0.07, 'triangle', 0.04), death: () => tone(320, 90, 0.16, 'square', 0.035), boom: () => { noise(0.6, 0.45, 500); tone(110, 35, 0.5, 'sine', 0.35); }, tower: () => { noise(1.1, 0.6, 420); tone(90, 28, 0.9, 'sine', 0.5); }, chaos: () => [330, 415, 494, 659].forEach((f, i) => tone(f, f * 1.02, 0.28, 'sawtooth', 0.06, i * 0.08)), pick: () => [523, 784, 1047].forEach((f, i) => tone(f, f, 0.18, 'triangle', 0.14, i * 0.06)), no: () => tone(170, 120, 0.13, 'square', 0.06), win: () => [523, 659, 784, 1047, 1319].forEach((f, i) => tone(f, f, 0.35, 'triangle', 0.18, i * 0.13)), lose: () => [440, 370, 311, 220].forEach((f, i) => tone(f, f * 0.98, 0.4, 'triangle', 0.16, i * 0.2)) })[k]();
  }
  function wake() { if (!ac) { try { ac = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return; } } if (ac.state === 'suspended') ac.resume().catch(() => {}); }
  const drawMute = () => { $('snd').innerHTML = svg('<path d="M3 9v6h4l6 5V4L7 9z" fill="currentColor"/>' + (muted ? '<path d="M17 9l5 6M22 9l-5 6"/>' : '<path d="M17 8c2 2 2 6 0 8M20 5c4 4 4 10 0 14"/>')); };
  $('snd').onclick = () => { muted = !muted; save('mute', muted); drawMute(); wake(); }; drawMute();

  // ---- Karten ----
  let icons = {}, view = null, G = null, mode = 'load', paused = false, acc = 0, sel = -1, ptr = null, chaosT = 0, endT = 0;
  const kind = s => s.spell ? 'z' : s.layer;
  function fill(el, id, s, mods) { const k = kind(s); el.className = 'card ' + k; el.dataset.id = id; el.setAttribute('aria-label', `${s.name}, ${s.cost} Energie, ${LAYER[k][0]}`); el.innerHTML = `<img alt="" src="${icons[id]}"><span class="ly">${LAYER[k][1]}</span><span class="md">${(mods || []).map(modIcon).join('')}</span><span class="nm">${s.name}</span><i class="fill" hidden></i><span class="cost">${s.cost}</span>`; }
  const handEl = [0, 1, 2, 3].map(i => { const b = document.createElement('button'); b.id = 'c' + i; return b; }), nextEl = document.createElement('div'); nextEl.id = 'next'; $('hand').append(nextEl, ...handEl); let handKey = '';
  function hand() {
    const T = G.teams[0], key = T.hand.join() + T.queue[0] + Object.values(T.mods).flat().length; if (key !== handKey) { handKey = key; T.hand.forEach((id, i) => fill(handEl[i], id, T.st[id], T.mods[id])); fill(nextEl, T.queue[0], T.st[T.queue[0]]); }
    T.hand.forEach((id, i) => { const c = T.st[id].cost, no = T.energy < c, e = handEl[i]; e.classList.toggle('no', no); e.classList.toggle('sel', sel === i); const f = e.querySelector('.fill'); f.hidden = !no; if (no) f.style.transform = `scaleY(${1 - T.energy / c})`; });
    $('ev').textContent = Math.floor(T.energy); $('bar').firstChild.style.transform = `scaleX(${T.energy / C.MAX})`;
  }
  function aim(px, py, done) {
    const T = G.teams[0], id = T.hand[sel]; if (sel < 0 || !id) return; const s = T.st[id]; let [x, z] = view.ground(px, py); const over = document.elementFromPoint(px, py), onBoard = over && over.id === 'gl';
    const free = G.teams[1].towers.some(w => w.hp <= 0); if (!s.spell && onBoard && Math.abs(x) < C.HALF + 0.8 && z > -9 && z < C.END + 2) { x = Math.max(0.4 - C.ARM, Math.min(C.ARM - 0.4, x)); z = Math.max(free ? 0.6 : C.HALF + 0.05, Math.min(C.END - 0.4, z)); }
    const ok = onBoard && G.canPlace(0, id, x, z);
    if (done) { if (ok && T.energy >= s.cost && G.play(0, sel, x, z)) { snd('play'); sel = -1; view.ghost(null); return true; } if (onBoard) { snd('no'); if (T.energy < s.cost) say('Zu wenig Energie'); else if (!s.spell) say('Setze Truppen auf deiner Seite ab'); } view.ghost(id, s, undefined, 0, 0, free); return false; }
    onBoard ? view.ghost(id, s, x, z, ok && T.energy >= s.cost, free) : view.ghost(id, s, undefined, 0, 0, free);
  }
  const live = () => mode === 'play' && !paused && !G.over && $('chaos').hidden;
  handEl.forEach((b, i) => {
    b.addEventListener('pointerdown', e => { if (!live()) return; e.preventDefault(); wake(); if (b.hasPointerCapture && b.hasPointerCapture(e.pointerId)) b.releasePointerCapture(e.pointerId); ptr = { was: sel === i, x: e.clientX, y: e.clientY, drag: false }; sel = i; aim(e.clientX, e.clientY); });
    b.addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') { sel = i; aim(0, 0); e.preventDefault(); } });
  });
  let edge = 0, pan = null;
  addEventListener('pointermove', e => { if (pan) { if (live()) { view.panBy(-(e.clientY - pan.y)); pan.y = e.clientY; } return; } if (!live() || sel < 0) return; edge = ptr && ptr.drag && G.teams[0].hand[sel] && G.teams[0].st[G.teams[0].hand[sel]].spell ? (e.clientY < 110 ? 1 : 0) : 0; if (ptr && Math.hypot(e.clientX - ptr.x, e.clientY - ptr.y) > 12) ptr.drag = true; if (!ptr || ptr.drag) aim(e.clientX, e.clientY); });
  addEventListener('pointerup', e => { pan = null; edge = 0; if (!ptr) return; const p = ptr; ptr = null; if (!live()) return; if (p.drag) { aim(e.clientX, e.clientY, true); } else if (p.was) { sel = -1; view.ghost(null); } });
  addEventListener('pointercancel', () => { ptr = pan = null; edge = 0; if (view) view.ghost(null); sel = -1; });
  $('gl').addEventListener('pointerdown', e => { if (!live() || ptr) return; if (sel < 0) { pan = { y: e.clientY }; return; } aim(e.clientX, e.clientY); ptr = { drag: true, x: e.clientX, y: e.clientY }; });
  addEventListener('wheel', e => { if (live()) view.panBy(e.deltaY * 0.8); }, { passive: true });
  $('eye').onclick = () => { if (live()) view.panT = view.panT > (view.zMin + view.zMax) / 2 ? view.zMin : view.zMax; };
  addEventListener('contextmenu', e => e.preventDefault());
  addEventListener('keydown', e => { if (mode !== 'play') return; if (e.key === 'Escape') setPause(!paused); else if (+e.key >= 1 && +e.key <= 4) { if (!$('chaos').hidden) choose(+e.key - 1); else if (live()) { sel = +e.key - 1; const id = G.teams[0].hand[sel]; view.ghost(id, G.teams[0].st[id], undefined, 0, 0, G.teams[1].towers.some(w => w.hp <= 0)); } } });

  // ---- Meldungen ----
  function say(t) { const m = $('msg'); m.textContent = t; m.classList.remove('on'); void m.offsetWidth; m.classList.add('on'); }
  function feed(team, card, mod) { const d = document.createElement('div'); d.innerHTML = modIcon(mod); d.firstChild.style.background = TEAMS[team].main; d.append(`${CARDS[card].name}: ${MODS[mod].name}`); $('feed').append(d); setTimeout(() => d.remove(), 4500); while ($('feed').children.length > 5) $('feed').firstChild.remove(); }

  // ---- Chaos-Auswahl ----
  function openChaos() { const T = G.teams[0]; sel = -1; ptr = null; view.ghost(null); $('opts').innerHTML = T.offer.map((o, i) => `<button class="opt" id="o${i}"><div class="pic"><img alt="" src="${icons[o.card]}">${modIcon(o.mod)}</div><b>${MODS[o.mod].name}</b><em>${CARDS[o.card].name}</em><span>${MODS[o.mod].text}</span></button>`).join(''); [...$('opts').children].forEach((b, i) => b.onclick = () => choose(i)); $('chaos').hidden = false; chaosT = 0; }
  function choose(i) { if ($('chaos').hidden || chaosT < 0.25) return; G.choose(0, i); $('chaos').hidden = true; snd('pick'); }

  // ---- Ablauf ----
  const rngDeck = () => botDeck(Math.random);
  function demo() { G = new Game({ seed: Math.random() * 1e9, decks: [0, 1, 2, 3].map(rngDeck), bots: [0, 1, 2, 3].map(() => LEVELS.hard) }); view.reset(); acc = 0; }
  function show(m) { mode = m; paused = false; ['top', 'hand'].forEach(i => $(i).hidden = m !== 'play'); $('menu').hidden = m !== 'menu'; $('pz').hidden = $('end').hidden = $('chaos').hidden = true; $('feed').textContent = ''; $('msg').classList.remove('on'); sel = -1; ptr = null; if (view) view.ghost(null); size(); }
  function start() { wake(); G = new Game({ seed: Math.random() * 1e9, decks: [deck, rngDeck(), rngDeck(), rngDeck()], bots: [null, LEVELS[level], LEVELS[level], LEVELS[level]] }); view.reset(); acc = 0; handKey = ''; endT = 0; show('play'); view.panT = view.zHome; hand(); say('Kampf!'); snd('chaos'); }
  function menu() { demo(); show('menu'); drawDeck(); }
  function setPause(p) { if (mode !== 'play' || G.over || !$('chaos').hidden) return; paused = p; $('pz').hidden = !p; }
  $('go').onclick = $('again').onclick = start; $('home').onclick = $('quit').onclick = menu; $('pause').onclick = () => setPause(true); $('res').onclick = () => { wake(); setPause(false); };
  document.addEventListener('visibilitychange', () => { if (document.hidden) { setPause(true); if (ac) ac.suspend(); } });
  // Zurück-Taste in der Android-App: true = im Spiel verarbeitet
  window.KFback = () => { if (mode !== 'play') return false; if (G.over) menu(); else setPause(!paused); return true; };

  // ---- Menü ----
  let pick = null;
  function drawInfo(id) { const s = CARDS[id], h = s.hits ? [...s.hits].map(l => LAYER[l][0]).join(', ') : 'nur Türme'; $('info').innerHTML = `<b>${s.name}</b> · ${s.spell ? 'Zauber' : 'läuft: ' + LAYER[s.layer][0]} · trifft: ${h}<br>${pick ? 'Tippe auf die Karte im Deck, die weichen soll.' : s.text}`; }
  function drawDeck() {
    $('lv').innerHTML = Object.keys(LEVELS).map(k => `<button id="lv-${k}" aria-pressed="${k === level}">${LEVELS[k].name}</button>`).join(''); [...$('lv').children].forEach(b => b.onclick = () => { level = b.id.slice(3); save('level', level); drawDeck(); });
    const put = (box, ids, fn) => { box.textContent = ''; for (const id of ids) { const b = document.createElement('button'); fill(b, id, CARDS[id]); b.style.touchAction = 'pan-y'; if (id === pick) b.classList.add('sel'); b.onclick = () => fn(id); box.append(b); } };
    put($('deck'), deck, id => { if (pick) { deck[deck.indexOf(id)] = pick; const p = pick; pick = null; save('deck', deck); drawDeck(); drawInfo(p); } else drawInfo(id); });
    put($('coll'), Object.keys(CARDS).filter(c => !deck.includes(c)), id => { pick = pick === id ? null : id; const y = $('sheet').scrollTop; drawDeck(); drawInfo(id); $('sheet').scrollTop = pick ? 0 : y; });
    if (!$('info').textContent) $('info').innerHTML = '<b>Du kämpfst unten gegen oben.</b><br>Links und rechts duellieren sich ebenfalls, und in der Mitte greift jeder jeden an.';
  }

  // ---- Anzeige ----
  function hud() {
    const left = G.overtime ? C.MATCH + C.OVERTIME - G.t : C.MATCH - G.t, s = Math.max(0, Math.ceil(left)); $('time').textContent = `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`; $('nx').textContent = `Chaos in ${Math.max(0, Math.ceil(G.nextChaos - G.t))}`;
    const k = G.teams.map(t => t.crowns).join(); if (k !== hud.k || !$('duels').firstChild) { hud.k = k; const cell = i => `<i style="background:${TEAMS[i].main}">${TEAMS[i].name}<b>${G.teams[i].crowns}</b></i>`; $('duels').innerHTML = `<div class="duel">${cell(0)}${cell(1)}</div><div class="duel side">${cell(2)}${cell(3)}</div>`; }
  }
  function events() {
    for (const e of G.events) {
      { const o = e.x === undefined || e.k === 'attack' ? G.byId.get(e.id) : e; if (mode === 'play' && o && o.x !== undefined && (o.team === undefined ? Math.abs(o.x) > C.HALF + 0.7 && e.k !== 'tower' : view.hidden(o.team, o.x)) && e.k !== 'tower') continue; }
      if (e.k === 'tower' && mode === 'play' && e.team > 1) { view.ruin(e); continue; }
      view.event(e); if (mode !== 'play') continue;
      if (e.k === 'attack') snd('hit'); else if (e.k === 'death') snd('death'); else if (e.k === 'blast' || e.k === 'wave') snd('boom'); else if (e.k === 'tower') { snd('tower'); if (e.team < 2 && !e.king) say(e.team ? 'Turm zerstört!' : 'Turm verloren!'); }
      else if (e.k === 'chaos') { snd('chaos'); if (G.speed() > 1 && G.t < C.MATCH - 58) say('Doppelte Energie!'); } else if (e.k === 'overtime') say('Verlängerung!'); else if (e.k === 'chosen') feed(e.team, e.card, e.mod); else if (e.k === 'out' && e.team > 1) say(`${TEAMS[e.team].name} ist raus!`);
    }
    G.events.length = 0;
  }
  function finish() {
    const w = G.over.winner; $('chaos').hidden = true; $('et').textContent = w === 0 ? 'Sieg!' : w === 1 ? 'Niederlage' : 'Unentschieden'; snd(w === 0 ? 'win' : 'lose');
    const line = (a, b, win) => `<div><b style="color:${TEAMS[a].dark}">${TEAMS[a].name}</b><b>${G.teams[a].crowns} : ${G.teams[b].crowns}</b><b style="color:${TEAMS[b].dark}">${TEAMS[b].name}</b></div>`; $('er').innerHTML = line(0, 1) + line(2, 3); $('end').hidden = false; sel = -1; view.ghost(null);
  }
  function size() { const w = innerWidth, h = innerHeight, wide = w > h * 1.15; document.body.classList.toggle('wide', wide); if (!view) return; const ins = mode === 'menu' ? wide ? { t: 8, b: 8, l: 4, r: Math.min(430, w * 0.54) } : { t: 0, b: h * 0.6, l: 0, r: 0 } : wide ? { t: 6, b: 6, l: 6, r: 222 } : { t: 60, b: $('hand').offsetHeight + 2, l: 2, r: 2 }; view.resize(w, h, ins); }
  addEventListener('resize', size);

  // Grafikstufe: von Hand wählbar; bei „Auto“ schaltet das Spiel herunter, wenn es ruckelt.
  function drawGfx() { for (const b of document.querySelectorAll('.gq')) { b.innerHTML = [['auto', 'Auto'], ...Object.entries(KF.TIERS).map(([k, t]) => [k, t.name])].map(([k, n]) => `<button data-q="${k}" aria-pressed="${k === gq}">${n}</button>`).join(''); for (const x of b.children) x.onclick = () => { gq = x.dataset.q; save('gfx', gq); view.setTier(gq === 'auto' ? load('auto', 'high') : gq); drawGfx(); }; } }
  let ft = [], warm = 0;
  function tune(d) {
    if (d > 1 || document.hidden || gq !== 'auto') { ft = []; return; } if ((warm += d) < 3) return; ft.push(d); if (ft.length < 40) return;
    const m = ft.sort((a, b) => a - b)[20]; ft = []; if (m < 0.026) return; warm = 1;
    const k = ['high', 'mid', 'low'], i = k.indexOf(view.tier); if (i < 2) { view.setTier(k[i + 1]); save('auto', k[i + 1]); } else if (view.q > 0.6) { view.q -= 0.15; size(); }
  }
  let last = 0;
  function frame(now) {
    requestAnimationFrame(frame); tune((now - last) / 1000); const dt = Math.min(0.1, (now - last) / 1000 || 0); last = now;
    const pick = !$('chaos').hidden; if (pick) { chaosT += dt; $('cd').firstChild.style.transform = `scaleX(${Math.max(0, 1 - chaosT / 8)})`; if (chaosT >= 8) choose(Math.floor(Math.random() * 3)); }
    const sp = paused ? 0 : pick ? 0.06 : 1; if (edge) view.panBy(-420 * dt * edge); if (mode === 'menu') view.panT = view.zMin + (view.zMax - view.zMin) * (0.5 + 0.35 * Math.sin(now / 9000)); view.dim = pick ? 0.55 : 0; view.scale = sp; acc += dt * sp;
    while (acc >= 0.05) { acc -= 0.05; if (!G.over) { G.step(0.05); events(); if (G.over && mode === 'play') endT = 1.6; } if (mode === 'play' && G.teams[0].offer && $('chaos').hidden && !G.over) { openChaos(); break; } }
    if (G.over) { if (mode === 'menu') demo(); else if (endT > 0 && (endT -= dt) <= 0) finish(); }
    if (mode === 'play') { hud(); hand(); }
    view.render(G, Math.min(1, acc / 0.05), paused ? 0 : pick ? dt * 0.3 : dt);
  }
  window.KFdebug = () => ({ G, view, mode });
  const boot = () => { try { view = new KF.View($('gl'), $('fx'), gq === 'auto' ? load('auto', 'high') : gq); icons = view.icons(); } catch (e) { console.error(e); $('load').textContent = 'Dein Gerät unterstützt kein WebGL 2.'; return; } drawGfx(); menu(); $('load').remove(); requestAnimationFrame(frame); };
  requestAnimationFrame(() => setTimeout(boot, 30));
}
