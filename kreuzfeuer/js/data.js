// Spieldaten: Truppen, Zauber, Chaos-Fähigkeiten. Hier wird balanciert.
// layer: g = Boden, a = Luft, u = unter der Erde.  hits: welche Ebenen getroffen werden.
(function (root) {
  const CARDS = {
    knight: { name: 'Bastionswächter', cost: 3, layer: 'g', hits: 'g', hp: 1450, dmg: 165, rate: 1.1, range: 0.7, speed: 2.03, count: 1, r: 0.5, text: 'Zäher Nahkämpfer. Hält die Mitte.' },
    archers: { name: 'Obsidianschützen', cost: 3, layer: 'g', hits: 'ga', hp: 310, dmg: 95, rate: 0.95, range: 3.5, speed: 2.03, count: 2, r: 0.4, proj: 'arrow', text: 'Zwei Schützinnen gegen Boden und Luft.' },
    imps: { name: 'Knochenbande', cost: 2, layer: 'g', hits: 'g', hp: 218, dmg: 86, rate: 0.9, range: 0.5, speed: 3.10, count: 5, r: 0.32, text: 'Fünf schnelle Klappergestelle.' },
    witch: { name: 'Sturmheroldin', cost: 5, layer: 'g', hits: 'ga', hp: 640, dmg: 210, rate: 1.4, range: 3.5, speed: 1.89, count: 1, r: 0.45, splash: 1.4, proj: 'spark', text: 'Flächenschaden an Boden und Luft.' },
    golem: { name: 'Wurzelkoloss', cost: 7, layer: 'g', hits: '', bOnly: true, hp: 3950, dmg: 265, rate: 1.7, range: 0.7, speed: 1.28, count: 1, r: 0.85, text: 'Läuft stur auf Türme zu.' },
    stomper: { name: 'Dombrecher', cost: 4, layer: 'g', hits: 'gu', hp: 1250, dmg: 185, rate: 1.5, range: 0.9, speed: 1.76, count: 1, r: 0.6, splash: 1.7, wave: true, text: 'Schockwellen treffen Boden und Untergrund.' },
    harpoon: { name: 'Himmelslanzer', cost: 4, layer: 'g', hits: 'gau', hp: 720, dmg: 215, rate: 1.5, range: 3.8, speed: 1.82, count: 1, r: 0.45, proj: 'harpoon', text: 'Trifft als Einziger alle drei Ebenen.' },
    drake: { name: 'Aschewyvern', cost: 4, layer: 'a', hits: 'ga', hp: 950, dmg: 135, rate: 1.4, range: 3.0, speed: 2.16, count: 1, r: 0.55, splash: 1.2, proj: 'fire', text: 'Speit Feuer auf Boden und Luft.' },
    bats: { name: 'Nachtschwärmer', cost: 2, layer: 'a', hits: 'ga', hp: 85, dmg: 70, rate: 1.0, range: 0.7, speed: 3.38, count: 5, r: 0.28, text: 'Fünf bissige Fledermäuse.' },
    balloon: { name: 'Kriegsballon', cost: 5, layer: 'a', hits: '', bOnly: true, hp: 1500, dmg: 480, rate: 2.6, range: 0.5, speed: 1.55, count: 1, r: 0.7, splash: 1.5, text: 'Schwebt zum Turm und lässt es krachen.' },
    mole: { name: 'Kesselgräber', cost: 3, layer: 'u', hits: 'gu', hp: 980, dmg: 130, rate: 1.0, range: 0.7, speed: 2.29, count: 1, r: 0.45, text: 'Gräbt sich unter der Front hindurch.' },
    worm: { name: 'Sandschlund', cost: 6, layer: 'u', hits: 'gu', hp: 2400, dmg: 360, rate: 1.8, range: 1.1, speed: 1.62, count: 1, r: 0.7, splash: 1.5, text: 'Bricht hervor und beißt eine ganze Gruppe.' },
    driller: { name: 'Bohrpanzer', cost: 4, layer: 'u', hits: '', bOnly: true, hp: 1150, dmg: 125, rate: 0.7, range: 0.6, speed: 1.89, count: 1, r: 0.5, text: 'Unterirdisch direkt zum Turm.' },
    meteor: { name: 'Meteor', cost: 4, spell: true, hits: 'ga', dmg: 480, radius: 2.4, delay: 1.0, tower: 0.35, text: 'Schwerer Einschlag auf Boden und Luft.' },
    quake: { name: 'Erdbeben', cost: 3, spell: true, hits: 'gu', dmg: 330, radius: 3, delay: 0.5, tower: 0.7, under: 2, text: 'Doppelter Schaden unter der Erde.' }
  };
  for (const k in CARDS) CARDS[k].id = k;

  // ok(card): für welche Truppe die Fähigkeit angeboten wird. apply(s): verändert die Werte.
  const MODS = {
    rage: { name: 'Raserei', text: 'greift 55 % schneller an', apply: s => { s.rate /= 1.55; } },
    giant: { name: 'Riesenwuchs', text: 'wächst: +60 % Leben, +15 % Schaden', apply: s => { s.hp *= 1.6; s.dmg *= 1.15; s.scale *= 1.35; } },
    twin: { name: 'Verdopplung', text: 'kommt mit Verstärkung aufs Feld', ok: c => c.cost < 7, apply: s => { s.count += Math.max(1, Math.ceil(s.count / 2)); } },
    split: { name: 'Knochenfüllung', text: 'zerfällt beim Tod in 3 Skelette', ok: c => c.count < 3, apply: s => { s.split = 3; } },
    boom: { name: 'Sprengladung', text: 'explodiert beim Tod', apply: s => { s.boom = s.count > 2 ? 130 : 330; } },
    frost: { name: 'Frostschlag', text: 'Treffer verlangsamen den Gegner', ok: c => !c.bOnly, apply: s => { s.frost = 1.6; } },
    vamp: { name: 'Blutdurst', text: 'heilt sich um 45 % des Schadens', apply: s => { s.vamp = 0.45; } },
    chain: { name: 'Kettenblitz', text: 'Treffer springen auf 2 weitere Gegner', ok: c => !c.bOnly, apply: s => { s.chain = 2; } },
    fly: { name: 'Abheben', text: 'kann jetzt fliegen', ok: c => c.layer !== 'a', apply: s => { s.layer = 'a'; } },
    dig: { name: 'Abtauchen', text: 'läuft jetzt unter der Erde', ok: c => c.layer === 'g', apply: s => { s.layer = 'u'; } },
    eye: { name: 'Allseher', text: 'trifft Boden, Luft und Untergrund', ok: c => !c.bOnly && c.hits.length < 3, apply: s => { s.hits = 'gau'; } },
    turbo: { name: 'Turbo', text: 'bewegt sich 60 % schneller', apply: s => { s.speed *= 1.6; } },
    cheap: { name: 'Sonderangebot', text: 'kostet 1 Elixier weniger', ok: c => c.cost > 2, apply: s => { s.cost -= 1; } },
    shield: { name: 'Schutzblase', text: 'startet mit einem Schild (+40 %)', apply: s => { s.shield = 0.4; } },
    knock: { name: 'Wuchtschlag', text: 'schleudert Gegner zurück', ok: c => !c.bOnly && c.count < 4, apply: s => { s.knock = 1.1; } },
    rebirth: { name: 'Zweites Leben', text: 'steht einmal mit halbem Leben auf', apply: s => { s.rebirth = true; } },
    thorns: { name: 'Stachelhaut', text: 'wirft 35 % Nahkampfschaden zurück', ok: c => c.hp > 500, apply: s => { s.thorns = 0.35; } },
    regen: { name: 'Selbstheilung', text: 'heilt 4 % Leben pro Sekunde', ok: c => c.hp > 250, apply: s => { s.regen = 0.04; } },
    sniper: { name: 'Adlerauge', text: 'schießt deutlich weiter', ok: c => c.proj, apply: s => { s.range += 1.3; } },
    crit: { name: 'Volltreffer', text: 'jeder 4. Angriff macht 3-fachen Schaden', apply: s => { s.crit = 4; } },
    stun: { name: 'Donnerschlag', text: 'jeder 3. Treffer betäubt kurz', ok: c => !c.bOnly, apply: s => { s.stun = 3; } },
    poison: { name: 'Giftklinge', text: 'vergiftet: +60 % Schaden über 3 Sekunden', ok: c => !c.bOnly, apply: s => { s.poison = 0.6; } },
    execute: { name: 'Henker', text: 'doppelter Schaden an fast besiegten Gegnern', ok: c => !c.bOnly, apply: s => { s.execute = 2; } },
    siege: { name: 'Turmbrecher', text: '+60 % Schaden an Türmen', apply: s => { s.siege = 1.6; } },
    armor: { name: 'Panzerung', text: 'erleidet 25 % weniger Schaden', apply: s => { s.armor = 0.75; } },
    fury: { name: 'Wutanfall', text: 'unter halbem Leben viel schneller', ok: c => c.hp > 250, apply: s => { s.fury = 1.6; } },
    impact: { name: 'Bruchlandung', text: 'landet mit einer Schockwelle', ok: c => c.count < 3, apply: s => { s.impact = 220; } },
    leader: { name: 'Anführer', text: 'Truppen in der Nähe machen 30 % mehr Schaden', ok: c => c.count === 1, apply: s => { s.leader = 1.3; } },
    thief: { name: 'Elixierdieb', text: 'jeder Sieg bringt 1 Elixier', ok: c => !c.bOnly, apply: s => { s.thief = 1; } },
    glutton: { name: 'Fressgier', text: 'wächst mit jedem besiegten Gegner', ok: c => !c.bOnly, apply: s => { s.glutton = 0.2; } },
    double: { name: 'Doppelschuss', text: 'schießt auf zwei Ziele zugleich', ok: c => c.proj, apply: s => { s.double = 1; } },
    copy: { name: 'Spiegelbild', text: 'teilt sich bei halbem Leben', ok: c => c.count < 3 && c.cost < 7, apply: s => { s.copy = 1; } },
    nova: { name: 'Frostgrab', text: 'friert beim Tod alles ringsum ein', apply: s => { s.nova = 1; } },
    charm: { name: 'Verführer', text: 'Treffer bekehren manchmal den Gegner', ok: c => !c.bOnly && c.count < 4, apply: s => { s.charm = 0.12; } },
    phoenix: { name: 'Feuerspur', text: 'verbrennt Gegner in nächster Nähe', ok: c => c.hp > 500, apply: s => { s.burn = 45; } }
  };
  for (const k in MODS) MODS[k].id = k;

  const CONST = {
    HALF: 6.4, ARM: 6.2, RING: 5.2, POOL: 2.2, LANE: 4, BR: 1.35, EVENT: 90, WARN: 6, END: 14.2, SIDE_Z: 10.3, KING_Z: 12.3, MATCH: 180, OVERTIME: 60, CHAOS: 30, START: 5, MAX: 10, REGEN: 1 / 2,
    TOWERS: {
      side: { hp: 1500, dmg: 62, rate: 0.85, range: 3.3, r: 0.95, hits: 'ga', proj: 'bolt' },
      king: { hp: 2600, dmg: 85, rate: 1.0, range: 4.2, r: 1.3, hits: 'ga', proj: 'ball' }
    }
  };
  // Alle 90 Sekunden trifft eines davon jede Truppe in der Mitte
  const EVENTS = {
    bless: { name: 'Segen', warn: 'Truppen in der Mitte werden gestärkt', done: 'Mitte gestärkt: mehr Leben, Schaden und Tempo', color: '#ffd23d' },
    doom: { name: 'Vernichtung', warn: 'Alles in der Mitte wird zerstört', done: 'Die Mitte wurde ausgelöscht', color: '#ff5a3c' },
    swap: { name: 'Seitenwechsel', warn: 'Truppen in der Mitte laufen zum Gegner über', done: 'Truppen haben die Seite gewechselt', color: '#c07bff' }
  };
  const TEAMS = [
    { name: 'Du', main: '#2f86ff', dark: '#1553bd', lite: '#8cc4ff' },
    { name: 'Oben', main: '#f2413d', dark: '#a81a25', lite: '#ff9a8c' },
    { name: 'Links', main: '#27b85a', dark: '#0f7a3c', lite: '#8df0a4' },
    { name: 'Rechts', main: '#ffae1a', dark: '#c26a00', lite: '#ffe08a' }
  ];
  const DECK = ['knight', 'archers', 'golem', 'harpoon', 'drake', 'bats', 'mole', 'meteor'];
  root.KF = Object.assign(root.KF || {}, { CARDS, MODS, CONST, EVENTS, TEAMS, DECK });
})(typeof window !== 'undefined' ? window : globalThis);
