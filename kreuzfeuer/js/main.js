// Ablauf, Eingabe, Oberfläche und Ton.
{
  const $ = i => document.getElementById(i), { CARDS, MODS, TEAMS, CONST: C, Game, LEVELS, botDeck, stats } = KF;
  const svg = (p, f) => `<svg viewBox="0 0 24 24" fill="${f ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${p}</svg>`;
  const LAYER = { g: ['Boden', svg('<path d="M3 19h18M12 4v10M8 10l4 4 4-4"/>')], a: ['Luft', svg('<path d="M12 9C9 4 4 4 2 7c4 0 5 3 6 6 2-1 3-1 4 1 1-2 2-2 4-1 1-3 2-6 6-6-2-3-7-3-10 2z"/>', 1)], u: ['Untergrund', svg('<path d="M3 6h18M12 9v11M7 15l5 5 5-5"/>')], z: ['Zauber', svg('<path d="M12 2l2.6 7.4L22 12l-7.4 2.6L12 22l-2.6-7.4L2 12l7.4-2.6z"/>', 1)] };
  const IC = {
    rage: ['<path d="M13 2L5 14h6l-1 8 9-13h-6z"/>', 1], giant: ['<path d="M12 21V5M5 11l7-7 7 7M5 21h14"/>'], twin: ['<circle cx="8" cy="8" r="3.5"/><circle cx="16" cy="8" r="3.5"/><path d="M2 21c0-9 12-9 12 0zM15 14c4 0 7 2 7 7h-5z"/>', 1], split: ['<path d="M12 3v6M12 9l-7 10M12 9l7 10M12 9v11"/>'], boom: ['<circle cx="11" cy="14" r="7"/><path d="M16 8l3-4M20 2l1 3"/>', 1], frost: ['<path d="M12 2v20M3.5 7l17 10M20.5 7l-17 10"/>'], vamp: ['<path d="M12 2c5 7 7 9 7 13a7 7 0 01-14 0c0-4 2-6 7-13z"/>', 1], chain: ['<path d="M3 5l6 4-3 3 8 3-3 3 10 3"/>'], fly: LAYER.a, dig: LAYER.u,
    eye: ['<path d="M2 12c5-8 15-8 20 0-5 8-15 8-20 0z"/><circle cx="12" cy="12" r="2.5"/>'], turbo: ['<path d="M4 5l7 7-7 7M13 5l7 7-7 7"/>'], cheap: ['<circle cx="12" cy="12" r="9"/><path d="M8 12h8"/>'], shield: ['<path d="M12 2l8 3v6c0 6-4 9-8 11-4-2-8-5-8-11V5z"/>', 1], knock: ['<path d="M3 12h13M11 6l6 6-6 6M21 4v16"/>'], rebirth: ['<path d="M20 12a8 8 0 11-3-6M20 2v5h-5"/>'], thorns: ['<path d="M12 2l3 6 7-1-4 5 4 5-7-1-3 6-3-6-7 1 4-5-4-5 7 1z"/>', 1]
  };
  Object.assign(IC, {
    regen: ['<path d="M12 21C4 15 2 11 2 8a5 5 0 0110-1 5 5 0 0110 1c0 3-2 7-10 13z"/>', 1], sniper: ['<circle cx="12" cy="12" r="7"/><path d="M12 1v6M12 17v6M1 12h6M17 12h6"/>'], crit: ['<path d="M12 1l2.5 6L21 5l-2 6 4 4-6 1-1 6-4-4-5 4v-7l-6-3 6-3-1-6 6 2z"/>', 1], stun: ['<path d="M10 2L4 13h5l-2 9 12-13h-6l3-7z"/><path d="M21 14v7"/>'], poison: ['<path d="M9 2h6M10 2v6L4 19c-1 2 0 3 2 3h12c2 0 3-1 2-3L14 8V2M7 15h10"/>'], execute: ['<path d="M4 3v18M4 4c9-2 14 2 16 8-5-2-10-1-16 1"/>', 0], siege: ['<path d="M4 21V9h3V5h3v4h4V5h3v4h3v12zM10 21v-5h4v5"/>'], armor: ['<path d="M7 3l5 3 5-3 4 5-3 3v10H6V11L3 8z"/>', 1],
    fury: ['<path d="M12 2c1 5 7 7 7 13a7 7 0 01-14 0c0-3 2-5 3-7 1 2 2 3 3 3 0-3 0-6 1-9z"/>', 1], impact: ['<path d="M12 2v10M8 8l4 4 4-4M3 18c5-4 13-4 18 0M6 22c3-2 9-2 12 0"/>'], leader: ['<path d="M5 22V3M5 4h14l-4 4 4 4H5"/>'], thief: ['<path d="M12 2c5 7 7 9 7 13a7 7 0 01-14 0c0-4 2-6 7-13zM9 15h6"/>'], glutton: ['<path d="M21 6A10 10 0 1021 18l-9-6z"/>', 1], double: ['<path d="M3 8h15M13 3l5 5-5 5M3 17h15M14 13l4 4-4 4"/>'], copy: ['<rect x="3" y="3" width="12" height="12" rx="2"/><path d="M9 19v2h12V9h-2"/>'], nova: ['<path d="M12 2v20M2 12h20M5 5l14 14M19 5L5 19"/><circle cx="12" cy="12" r="4"/>'], charm: ['<path d="M12 21C4 15 2 11 2 8a5 5 0 0110-1 5 5 0 0110 1c0 3-2 7-10 13z"/><path d="M8 9l3 3-2 3"/>'], phoenix: ['<path d="M4 20c2-4 0-6 3-9 0 3 2 3 2 5 1-5 0-8 5-13 0 5 5 7 5 12 0 2-1 4-2 5z"/>']
  });
  const modIcon = m => IC[m] === LAYER.a || IC[m] === LAYER.u ? IC[m][1] : svg(...IC[m]);
  const load = (k, d) => { try { return JSON.parse(localStorage.getItem('kf_' + k)) ?? d; } catch (e) { return d; } }, save = (k, v) => { try { localStorage.setItem('kf_' + k, JSON.stringify(v)); } catch (e) { /* ohne Speicher spielbar */ } };
  let deck = load('deck', KF.DECK), level = load('level', 'normal'), muted = load('mute', false), gq = load('gfx', 'auto');
  if (!Array.isArray(deck) || deck.length !== 8 || new Set(deck).size !== 8 || deck.some(c => !CARDS[c])) deck = KF.DECK.slice(); if (!LEVELS[level]) level = 'normal';

  // ---- Ton ----
  let ac = null, out = null, mus = null, lastS = {}, voices = 0; const buf = {};
  function wake() {
    if (!ac) {
      try { ac = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return; }
      const c = ac.createDynamicsCompressor(); c.threshold.value = -14; c.ratio.value = 5; out = ac.createGain(); out.gain.value = muted ? 0 : 0.9; mus = ac.createGain(); mus.gain.value = 0.16; mus.connect(out); out.connect(c).connect(ac.destination);
      for (const k in KF.SND) { buf[k] = []; for (const b of KF.SND[k]) ac.decodeAudioData(Uint8Array.from(atob(b), x => x.charCodeAt(0)).buffer, a => { buf[k].push(a); if (k === 'music') tune0(); if (k === 'sea') ambience(k, 0.10); if (k === 'wind') ambience(k, 0.05); }, () => {}); } KF.SND = {};
    }
    if (ac.state === 'suspended') ac.resume().catch(() => {});
  }
  // Musik in Schleife, Anfang und Ende überblendet
  function tune0(at) { const b = buf.music[0], X = 2.5, t = at || ac.currentTime + 0.1, s = ac.createBufferSource(), g = ac.createGain(); s.buffer = b; g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(1, t + X); g.gain.setValueAtTime(1, t + b.duration - X); g.gain.linearRampToValueAtTime(0.0001, t + b.duration); s.connect(g).connect(mus); s.start(t); s.stop(t + b.duration); s.onended = () => s.disconnect(); const n = t + b.duration - X, w = () => { if (ac.currentTime > n - 3) tune0(Math.max(n, ac.currentTime + 0.05)); else setTimeout(w, 1000); }; setTimeout(w, 1000); }
  function snd(k, vol = 0.6, o = {}) {
    if (muted || !ac || !buf[k] || !buf[k].length || (mode !== 'play' && !o.ui)) return; const n = ac.currentTime; if (n - (lastS[k] || 0) < (o.gap || 0.07) || (voices > 20 && vol < 0.5)) return; lastS[k] = n;
    const s = ac.createBufferSource(), g = ac.createGain(); s.buffer = buf[k][Math.random() * buf[k].length | 0]; s.playbackRate.value = (o.rate || 1) * (0.93 + Math.random() * 0.14); g.gain.value = vol; let e = g; if (o.x !== undefined && ac.createStereoPanner) { e = ac.createStereoPanner(); e.pan.value = Math.max(-0.7, Math.min(0.7, o.x / 9)); g.connect(e); } s.connect(g); e.connect(out); s.start(n + (o.at || 0)); voices++; s.onended = () => { voices--; e.disconnect(); };
  }
  // Einsatzruf und Angriff je Karte: [Name, Lautstärke, Tonhöhe]
  const CRY = { knight: [['draw', 0.45], ['v_m1', 0.55]], archers: [['v_f1', 0.5, 1.1], ['draw', 0.25, 1.4]], imps: [['v_sk', 0.5], ['bone', 0.4]], witch: [['l_f2', 0.6, 1.1], ['magic', 0.35]], golem: [['v_gi', 0.8, 0.85]], stomper: [['v_og', 0.75]], harpoon: [['v_m2', 0.55], ['gear', 0.3]], drake: [['v_dr', 0.65, 1.15]], bats: [['v_ba', 0.45], ['flap', 0.6, 1.4]], balloon: [['evil', 0.45, 1.25], ['flap', 0.4, 0.7]], mole: [['v_mo', 0.55], ['dig', 0.5]], worm: [['v_wo', 0.75], ['dig', 0.5]], driller: [['drill', 0.45], ['gear', 0.4]] };
  const HIT = { knight: ['sword', 0.45], archers: ['bow', 0.4], imps: ['bone', 0.35], witch: ['zap', 0.4], golem: ['slam', 0.65, 0.85], stomper: ['slam', 0.6, 1.05], harpoon: ['harpoon', 0.5], drake: ['fire', 0.55], bats: ['bite', 0.25, 1.4], mole: ['pickaxe', 0.45], worm: ['gore', 0.55, 0.85], driller: ['drill', 0.35, 1.3] };
  // Anstrengung beim Schlag, Schmerz, Tod: [Klang, Tonhöhe]
  const VOX = { knight: ['v_m1', 'h_m1', 'd_m1', 1], archers: ['v_f1', 'h_f1', 'd_f1', 1.1], imps: [0, 0, 'd_sk', 1], witch: [0, 'h_f2', 'd_f2', 1], golem: ['v_gi', 'h_gi', 'd_gi', 0.85], stomper: ['v_og', 'h_og', 'd_og', 1], harpoon: ['v_m2', 'h_m2', 'd_m2', 1], drake: [0, 0, 'd_dr', 1.1], bats: [0, 0, 'd_ba', 1], mole: ['v_mo', 0, 'd_m2', 1.15], worm: ['v_wo', 0, 'd_wo', 1], king: ['v_m2', 'h_m2', 'd_m2', 0.85] };
  const LEFT = { imps: ['clatter', 0.5, 1.15], golem: ['crystal', 0.6], stomper: ['metal', 0.4, 0.8], knight: ['metal', 0.4], worm: ['gore', 0.5], witch: ['magic', 0.35], driller: ['metal', 0.5], harpoon: ['metal', 0.3] };
  function voice(card, n, vol, o) { const w = VOX[card]; if (w && w[n]) snd(w[n], vol, Object.assign({ gap: n === 2 ? 0.12 : 0.5, rate: w[3] }, o)); }
  // Umgebung: Brandung und Wind laufen leise mit
  function ambience(k, vol) { if (!ac || !buf[k] || !buf[k][0]) return; const s2 = ac.createBufferSource(), g = ac.createGain(); s2.buffer = buf[k][0]; s2.loop = true; s2.loopStart = 0.04; s2.loopEnd = s2.buffer.duration - 0.04; g.gain.value = vol; s2.connect(g).connect(out); s2.start(); }
  const drawMute = () => { $('snd').innerHTML = svg('<path d="M3 9v6h4l6 5V4L7 9z" fill="currentColor"/>' + (muted ? '<path d="M17 9l5 6M22 9l-5 6"/>' : '<path d="M17 8c2 2 2 6 0 8M20 5c4 4 4 10 0 14"/>')); };
  $('snd').onclick = () => { muted = !muted; save('mute', muted); drawMute(); wake(); if (out) out.gain.value = muted ? 0 : 0.9; snd('click', 0.5, { ui: 1 }); }; drawMute();

  // ---- Karten ----
  let icons = {}, view = null, G = null, mode = 'load', paused = false, acc = 0, sel = -1, ptr = null, chaosT = 0, endT = 0;
  const kind = s => s.spell ? 'z' : s.layer;
  function fill(el, id, s, mods) { const k = kind(s); el.className = 'card ' + k; el.dataset.id = id; el.setAttribute('aria-label', `${s.name}, ${s.cost} Elixier, ${LAYER[k][0]}`); el.innerHTML = `<img alt="" src="${icons[id]}"><span class="ly">${LAYER[k][1]}</span><span class="md">${(mods || []).map(modIcon).join('')}</span><span class="nm"${s.name.length > 11 ? ' style="font-size:clamp(8px,2.2vw,11px)"' : ''}>${s.name}</span><i class="fill" hidden></i><span class="cost"><s>${s.cost}</s></span>`; }
  const handEl = [0, 1, 2, 3].map(i => { const b = document.createElement('button'); b.id = 'c' + i; return b; }), nextEl = document.createElement('div'); nextEl.id = 'next'; $('hand').prepend(nextEl, ...handEl); let handKey = '';
  function hand() {
    const T = G.teams[0], key = T.hand.join() + T.queue[0] + Object.values(T.mods).flat().length; if (key !== handKey) { handKey = key; T.hand.forEach((id, i) => fill(handEl[i], id, T.st[id], T.mods[id])); fill(nextEl, T.queue[0], T.st[T.queue[0]]); }
    T.hand.forEach((id, i) => { const c = T.st[id].cost, no = T.energy < c, e = handEl[i]; e.classList.toggle('no', no); e.classList.toggle('sel', sel === i); const f = e.querySelector('.fill'); f.hidden = !no; if (no) f.style.transform = `scaleY(${1 - T.energy / c})`; });
    $('ev').textContent = Math.floor(T.energy); $('bar').firstChild.style.transform = `scaleX(${T.energy / C.MAX})`;
  }
  function aim(px, py, done) {
    const T = G.teams[0], id = T.hand[sel]; if (sel < 0 || !id) return; const s = T.st[id]; let [x, z] = view.ground(px, py); const over = document.elementFromPoint(px, py), onBoard = over && over.id === 'gl';
    const free = G.teams[1].towers.some(w => w.hp <= 0); if (!s.spell && onBoard && Math.abs(x) < C.HALF + 0.8 && z > -9 && z < C.END + 2) { x = Math.max(0.4 - C.ARM, Math.min(C.ARM - 0.4, x)); z = Math.max(free ? 0.6 : C.HALF + 0.05, Math.min(C.END - 0.4, z)); }
    const ok = onBoard && G.canPlace(0, id, x, z);
    if (done) { if (ok && T.energy >= s.cost && G.play(0, sel, x, z)) { snd('drop', 0.5); sel = -1; view.ghost(null); return true; } if (onBoard) { snd('no', 0.4); if (T.energy < s.cost) say('Zu wenig Elixier'); else if (!s.spell) say('Setze Truppen auf deiner Seite ab'); } view.ghost(id, s, undefined, 0, 0, free); return false; }
    onBoard ? view.ghost(id, s, x, z, ok && T.energy >= s.cost, free) : view.ghost(id, s, undefined, 0, 0, free);
  }
  const live = () => mode === 'play' && !paused && !G.over && $('chaos').hidden;
  handEl.forEach((b, i) => {
    b.addEventListener('pointerdown', e => { if (!live()) return; e.preventDefault(); wake(); if (b.hasPointerCapture && b.hasPointerCapture(e.pointerId)) b.releasePointerCapture(e.pointerId); ptr = { was: sel === i, x: e.clientX, y: e.clientY, drag: false }; sel = i; aim(e.clientX, e.clientY); });
    b.addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') { sel = i; aim(0, 0); e.preventDefault(); } });
  });
  addEventListener('pointermove', e => { if (!live() || sel < 0) return; if (ptr && Math.hypot(e.clientX - ptr.x, e.clientY - ptr.y) > 12) ptr.drag = true; if (!ptr || ptr.drag) aim(e.clientX, e.clientY); });
  addEventListener('pointerup', e => { if (!ptr) return; const p = ptr; ptr = null; if (!live()) return; if (p.drag) { aim(e.clientX, e.clientY, true); } else if (p.was) { sel = -1; view.ghost(null); } });
  addEventListener('pointercancel', () => { ptr = null; if (view) view.ghost(null); sel = -1; });
  $('gl').addEventListener('pointerdown', e => { if (!live() || ptr) return; if (sel < 0) return; aim(e.clientX, e.clientY); ptr = { drag: true, x: e.clientX, y: e.clientY }; });
  addEventListener('contextmenu', e => e.preventDefault());
  addEventListener('keydown', e => { if (mode !== 'play') return; if (e.key === 'Escape') setPause(!paused); else if (+e.key >= 1 && +e.key <= 4) { if (!$('chaos').hidden) choose(+e.key - 1); else if (live()) { sel = +e.key - 1; const id = G.teams[0].hand[sel]; view.ghost(id, G.teams[0].st[id], undefined, 0, 0, G.teams[1].towers.some(w => w.hp <= 0)); } } });

  // ---- Meldungen ----
  function say(t) { const m = $('msg'); m.textContent = t; m.classList.remove('on'); void m.offsetWidth; m.classList.add('on'); }
  function feed(team, card, mod) { const d = document.createElement('div'); d.innerHTML = modIcon(mod); d.firstChild.style.background = TEAMS[team].main; d.append(`${CARDS[card].name}: ${MODS[mod].name}`); $('feed').append(d); setTimeout(() => d.remove(), 4500); while ($('feed').children.length > 5) $('feed').firstChild.remove(); }

  // ---- Chaos-Auswahl ----
  function openChaos() { const T = G.teams[0]; sel = -1; ptr = null; view.ghost(null); $('opts').innerHTML = T.offer.map((o, i) => `<button class="opt" id="o${i}"><div class="pic"><img alt="" src="${icons[o.card]}">${modIcon(o.mod)}</div><b>${MODS[o.mod].name}</b><em>${CARDS[o.card].name}</em><span>${MODS[o.mod].text}</span></button>`).join(''); [...$('opts').children].forEach((b, i) => b.onclick = () => choose(i)); $('chaos').hidden = false; chaosT = 0; }
  function choose(i) { if ($('chaos').hidden || chaosT < 0.25) return; G.choose(0, i); $('chaos').hidden = true; snd('pick', 0.7); }

  // ---- Ablauf ----
  let spd = 1;
  addEventListener('click', e => { if (e.target.closest && e.target.closest('button') && !e.target.closest('#hand')) { wake(); snd('click', 0.45, { ui: 1 }); } });
  const rngDeck = () => botDeck(Math.random);
  function demo() { G = new Game({ seed: Math.random() * 1e9, decks: [0, 1, 2, 3].map(rngDeck), bots: [0, 1, 2, 3].map(() => LEVELS.hard) }); view.reset(); acc = 0; }
  function show(m) { mode = m; paused = false; ['top', 'hand'].forEach(i => $(i).hidden = m !== 'play'); $('menu').hidden = m !== 'menu'; $('pz').hidden = $('end').hidden = $('chaos').hidden = true; $('feed').textContent = ''; $('msg').classList.remove('on'); sel = -1; ptr = null; if (view) view.ghost(null); size(); }
  function start() { wake(); G = new Game({ seed: Math.random() * 1e9, decks: [deck, rngDeck(), rngDeck(), rngDeck()], bots: [null, LEVELS[level], LEVELS[level], LEVELS[level]] }); view.reset(); acc = 0; handKey = ''; endT = 0; show('play'); hand(); size(); say('Kampf!'); spd = 1; $('omen').hidden = true; setTimeout(() => snd('horn', 0.55), 60); }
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
    if (!$('info').textContent) $('info').innerHTML = '<b>Du kämpfst unten gegen oben.</b><br>Links und rechts duellieren sich ebenfalls, und in der Mitte greift jeder jeden an. Alle 90 Sekunden trifft dort ein Ereignis alle Truppen: Segen, Vernichtung oder Seitenwechsel.';
  }

  // ---- Anzeige ----
  function hud() {
    const left = G.overtime ? C.MATCH + C.OVERTIME - G.t : C.MATCH - G.t, s = Math.max(0, Math.ceil(left)); $('time').textContent = `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`; $('nx').textContent = `Chaos in ${Math.max(0, Math.ceil(G.nextChaos - G.t))}`; const ne = Math.max(0, Math.ceil(G.nextEvent - G.t)); $('ne').textContent = `Ereignis in ${ne}`;
    $('omen').hidden = !G.omen; if (G.omen) $('ot').textContent = ne; const sp = G.speed(); $('x3').hidden = sp < 2; if (sp !== spd) { spd = sp; say('Dreifaches Elixier!'); snd('bell', 0.6); }
    const k = G.teams.map(t => t.crowns).join(); if (k !== hud.k || !$('duels').firstChild) { hud.k = k; const cell = i => `<i style="background:${TEAMS[i].main}">${TEAMS[i].name}<b>${G.teams[i].crowns}</b></i>`; $('duels').innerHTML = `<div class="duel">${cell(0)}${cell(1)}</div><div class="duel side">${cell(2)}${cell(3)}</div>`; }
  }
  function events() {
    for (const e of G.events) {
      { const o = e.x === undefined || e.k === 'attack' ? G.byId.get(e.id) : e; if (mode === 'play' && o && o.x !== undefined && (o.team === undefined ? Math.abs(o.x) > C.HALF + 0.7 && e.k !== 'tower' : view.hidden(o.team, o.x)) && e.k !== 'tower') continue; }
      if (e.k === 'tower' && mode === 'play' && e.team > 1) { view.ruin(e); continue; }
      view.event(e); if (mode !== 'play') continue;
      const P = e.x === undefined ? undefined : { x: e.x }, src = e.id && G.byId.get(e.id);
      if (e.k === 'attack') { if (src && src.tower) snd(src.tower === 'king' ? 'cannon' : 'bow', src.tower === 'king' ? 0.5 : 0.28, P); else if (src) { const h = HIT[src.card]; if (h) { if (!src.s.proj) snd('swing', 0.2, { x: e.x }); snd(h[0], h[1], { x: e.x, rate: h[2], at: src.s.proj ? 0 : 0.12 }); } if (Math.random() < 0.22) voice(src.card, 0, 0.3, { x: e.x }); } }
      else if (e.k === 'hurt') { if (src && src.tower) snd('stone', 0.32, { x: src.x, gap: 0.16 }); else if (e.d > 60) { snd(e.d > 260 ? 'hitbig' : 'hit', e.d > 260 ? 0.4 : 0.24, { gap: 0.1, x: src && src.x }); if (src && !e.sh && e.d > src.max * 0.1 && Math.random() < 0.4) voice(src.card, 1, 0.38, { x: src.x }); } }
      else if (e.k === 'spawn') { snd('whoosh', 0.3, { x: e.x, gap: 0.2 }); const c = src && CRY[src.card]; if (c) c.forEach((q, i) => snd(q[0], q[1] * (e.team ? 0.6 : 1), { x: e.x, rate: q[2], at: 0.3 + i * 0.12, gap: 0.3 })); }
      else if (e.k === 'death') { const c = (view.gone || {}).card, by = e.by; if (c) { voice(c, 2, by === 'tower' || c === 'imps' ? 0.45 : 0.55, { x: e.x }); const q = LEFT[c]; if (q) snd(q[0], q[1], { x: e.x, rate: q[2], at: 0.12, gap: 0.12 }); if (['meteor', 'drake', 'burn'].includes(by)) snd('burn', 0.4, P); else if (by === 'witch') snd('zap', 0.4, { x: e.x, rate: 1.25 }); snd('ghost', 0.22, { x: e.x, at: 0.55, gap: 0.2 }); } }
      else if (e.k === 'surface') snd('dig', 0.6, P); else if (e.k === 'cast') { snd('magic', 0.35, P); if (e.id === 'meteor') snd('meteor', 0.7, { x: e.x }); else snd('rubble', 0.4, { x: e.x, rate: 0.7 }); } else if (e.k === 'blast') { if (e.id === 'quake') { snd('landbig', 0.9, P); snd('rubble', 0.8, { x: e.x, at: 0.1 }); } else snd(e.id === 'boom' ? 'boom' : 'boombig', e.id === 'boom' ? 0.6 : 0.95, P); } else if (e.k === 'wave') snd('slam', 0.5, P); else if (e.k === 'splash') { if (e.p === 'fire' || e.p === 'ball') snd('boomsmall', 0.42, P); else if (!e.p) snd('boom', 0.6, P); } else if (e.k === 'bolt' || e.k === 'stun') snd('zap', 0.4); else if (e.k === 'nova') snd('ice', 0.7, P); else if (e.k === 'crit') snd('sword', 0.6, { rate: 0.7 }); else if (e.k === 'rebirth' || e.k === 'grow') snd('magic', 0.45);
      else if (e.k === 'tower') { snd('boombig', 0.9, P); snd('crash', 0.8, P); snd('rubble', 0.7, { at: 0.5 }); voice(e.king ? 'king' : 'archers', 2, 0.6, { x: e.x, at: 0.2 }); if (e.team === 1) snd('cheer', 0.4, { at: 0.5 }); if (e.team < 2 && !e.king) say(e.team ? 'Turm zerstört!' : 'Turm verloren!'); }
      else if (e.k === 'omen') { const E = KF.EVENTS[e.type]; $('omen').style.setProperty('--c', E.color); $('on').textContent = E.name; $('ow').textContent = E.warn; snd('drum', 0.7); snd('horn', 0.4, { rate: 0.75 }); } else if (e.k === 'event') { say(KF.EVENTS[e.type].done); snd(e.type, 0.95); if (e.type === 'doom') { snd('boombig', 0.8, { at: 0.1 }); snd('evil', 0.5, { at: 0.7 }); } }
      else if (e.k === 'chaos') snd('chaos', 0.7); else if (e.k === 'overtime') { say('Gleichstand: Verlängerung!'); snd('horn', 0.6); } else if (e.k === 'chosen') feed(e.team, e.card, e.mod); else if (e.k === 'out' && e.team > 1) say(`${TEAMS[e.team].name} ist raus!`);
    }
    G.events.length = 0;
  }
  function finish() {
    const w = G.over.winner; $('chaos').hidden = $('omen').hidden = true; $('et').textContent = w === 0 ? 'Sieg!' : w === 1 ? 'Niederlage' : 'Unentschieden';  if (w === 0) snd('cheer', 0.5, { at: 0.4 });
    const line = (a, b, win) => `<div><b style="color:${TEAMS[a].dark}">${TEAMS[a].name}</b><b>${G.teams[a].crowns} : ${G.teams[b].crowns}</b><b style="color:${TEAMS[b].dark}">${TEAMS[b].name}</b></div>`; $('er').innerHTML = line(0, 1) + line(2, 3); $('end').hidden = false; sel = -1; view.ghost(null);
  }
  function size() { const w = innerWidth, h = innerHeight, wide = w > h * 1.15; document.body.classList.toggle('wide', wide); if (!view) return; const ins = mode === 'menu' ? wide ? { menu: 1, t: 8, b: 8, l: 4, r: Math.min(430, w * 0.54) } : { menu: 1, t: 0, b: h * 0.6, l: 0, r: 0 } : wide ? { t: 6, b: 6, l: 6, r: 222 } : { t: 16, b: $('hand').offsetHeight + 8, l: 0, r: 0 }; view.resize(w, h, ins); }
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
    const sp = paused ? 0 : pick ? 0.06 : 1; if (mode === 'menu') view.panT = view.zMin + (view.zMax - view.zMin) * (0.5 + 0.35 * Math.sin(now / 9000)); view.dim = pick ? 0.55 : 0; view.scale = sp; acc += dt * sp;
    while (acc >= 0.05) { acc -= 0.05; if (!G.over) { G.step(0.05); events(); if (G.over && mode === 'play') { endT = 2.8; if (G.over.winner >= 0) view.win(G.over.winner); snd(G.over.winner === 0 ? 'win' : 'lose', 0.85, { at: 0.5 }); if (mus) { const n = ac.currentTime; mus.gain.setTargetAtTime(0.03, n, 0.2); mus.gain.setTargetAtTime(0.16, n + 6, 1.2); } } } if (mode === 'play' && G.teams[0].offer && $('chaos').hidden && !G.over) { openChaos(); break; } }
    if (G.over) { if (mode === 'menu') demo(); else if (endT > 0 && (endT -= dt) <= 0) finish(); }
    if (mode === 'play') { hud(); hand(); }
    view.render(G, Math.min(1, acc / 0.05), paused ? 0 : pick ? dt * 0.3 : dt);
  }
  window.KFdebug = () => ({ G, view, mode });
  const boot = () => { try { view = new KF.View($('gl'), $('fx'), gq === 'auto' ? load('auto', 'high') : gq); icons = view.icons(); view.onland = e => { if (mode === 'play') e.s.r > 0.6 ? snd('landbig', 0.6, { x: e.x }) : snd('land', 0.5, { x: e.x, gap: 0.12 }); }; view.onstep = (e, x) => { if (mode === 'play') snd('step', 0.3, { x, gap: 0.16, rate: e.s.r > 0.8 ? 0.85 : 1 }); }; view.onthud = (c, x) => { if (mode === 'play') c === 'golem' || c === 'stomper' || c === 'worm' ? snd('landbig', 0.45, { x }) : snd('thud', 0.35, { x }); }; view.onboom = x => { if (mode === 'play') snd('boom', 0.65, { x }); }; } catch (e) { console.error(e); $('load').textContent = 'Dein Gerät unterstützt kein WebGL 2.'; return; } drawGfx(); menu(); $('load').remove(); requestAnimationFrame(frame); };
  requestAnimationFrame(() => setTimeout(boot, 30));
}
