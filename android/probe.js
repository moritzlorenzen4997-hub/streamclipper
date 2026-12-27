// Steuert die Anzeige der App über die Entwicklerschnittstelle
const WS = require('ws'), { execSync } = require('child_process'), wait = ms => new Promise(r => setTimeout(r, ms));
const shot = n => execSync(`adb exec-out screencap -p > probe/${n}.png`, { shell: '/bin/bash', maxBuffer: 1e8 });
(async () => {
  let t; for (let i = 0; i < 40 && !t; i++) { try { t = (await (await fetch('http://127.0.0.1:9222/json')).json()).find(p => p.type === 'page'); } catch (e) {} if (!t) await wait(1500); }
  if (!t) throw Error('Keine Anzeige gefunden'); const ws = new WS(t.webSocketDebuggerUrl); await new Promise((r, j) => { ws.on('open', r); ws.on('error', j); }); let id = 0; const P = {};
  ws.on('message', m => { const d = JSON.parse(m); if (P[d.id]) P[d.id](d.result); }); const ev = x => new Promise(r => { P[++id] = r; ws.send(JSON.stringify({ id, method: 'Runtime.evaluate', params: { expression: x, awaitPromise: true, returnByValue: true } })); }).then(r => r.result && r.result.value);
  const until = async (x, s, n) => { const t0 = Date.now(); while (Date.now() - t0 < s * 1000) { if (await ev(x)) { console.log(n, 'nach', Math.round((Date.now() - t0) / 1000), 's'); return; } await wait(1500); } shot('fehler'); throw Error(n + ' nicht erreicht: ' + await ev("document.getElementById('lt').textContent")); };
  console.log(await ev("[navigator.userAgent,innerWidth,innerHeight,devicePixelRatio,typeof SKApp].join(' | ')"));
  await until("!document.getElementById('menu').hidden", 420, 'Titelbild'); if (await ev("document.getElementById('go').hidden")) { shot('fehler'); throw Error(await ev("document.getElementById('lt').textContent")); } shot('1-titel');
  await ev("document.getElementById('go').click()"); await until("!document.getElementById('dlg').hidden", 240, 'Gespräch'); await wait(4000); shot('2-gespraech');
  for (let i = 0; i < 8 && await ev("!document.getElementById('dlg').hidden"); i++) { await ev("document.querySelector('#dC button').click()"); await wait(500); }
  await until("!document.getElementById('hud').hidden", 30, 'Spiel'); await wait(9000); shot('3-spiel'); execSync('adb shell input keyevent 4'); await until("!document.getElementById('pause').hidden", 60, 'Menü per Zurück-Taste'); await wait(3000); shot('4-menue');
  console.log('Spielstand', await ev("(localStorage['schattenklinge-1']||'').length"), 'Schrift', await ev("document.fonts.check('16px Alegreya')")); ws.close();
})().catch(e => { console.error('FEHLER', e.message); process.exit(1); });
