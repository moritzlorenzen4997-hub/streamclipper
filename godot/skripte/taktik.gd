class_name Taktik extends RefCounted
# Kampfzüge der Gegner: umkreisen, ausweichen, abblocken und je Art eigene Angriffe.
# Zug -> [Gewicht, Abstand von, Abstand bis (0 = eigene Reichweite), ab Stufe]
const ZUEGE := {
	"gauner": {"hieb": [3, 0, 0, 1], "kombo": [3, 0, 0, 1], "stoss": [3, 2.4, 6, 1], "sprung": [2, 3.5, 7.5, 2], "wirbel": [1, 0, 0, 6]},
	"brand": {"hieb": [2, 0, 0, 1], "faecher": [2, 4, 14, 4], "welle": [1, 0, 3.6, 5]},
	"skelett": {"hieb": [3, 0, 0, 1], "kombo": [2, 0, 0, 1], "sprung": [2, 3.5, 7, 2], "wirbel": [2, 0, 0, 3]},
	"wolf": {"hieb": [2, 0, 0, 1], "kombo": [2, 0, 0, 2], "sprung": [5, 3, 8, 1]},
	"eber": {"hieb": [2, 0, 0, 1], "ansturm": [5, 4, 14, 1]},
	"baer": {"hieb": [2, 0, 0, 1], "kombo": [3, 0, 0, 1], "welle": [2, 0, 4, 1], "ansturm": [3, 5, 13, 1]},
	"golem": {"hieb": [2, 0, 0, 1], "kombo": [2, 0, 0, 1], "welle": [2, 0, 5, 1], "sprung": [2, 5, 9, 1], "fels": [3, 6, 17, 1]},
	"ranke": {"hieb": [3, 0, 0, 1], "wirbel": [2, 0, 0, 1], "wurzel": [3, 2.5, 13, 1]},
	"graumaul": {"hieb": [1, 0, 0, 1], "kombo": [3, 0, 0, 1], "sprung": [4, 3.5, 10, 1], "ansturm": [2, 6, 15, 1]},
	"einauge": {"hieb": [1, 0, 0, 1], "kombo": [3, 0, 0, 1], "wirbel": [2, 0, 0, 1], "sprung": [3, 4, 9, 1], "stoss": [2, 3, 7, 1]},
	"hagen": {"hieb": [1, 0, 0, 1], "kombo": [3, 0, 0, 1], "wirbel": [2, 0, 0, 1], "sprung": [3, 4, 9, 1], "ansturm": [2, 6, 13, 1]},
	"jaeger": {"hieb": [2, 0, 0, 1], "kombo": [3, 0, 0, 1], "stoss": [3, 2.8, 7, 1], "wirbel": [1, 0, 0, 1], "sprung": [2, 4, 8, 1]},
	"rankenmutter": {"hieb": [2, 0, 0, 1], "wirbel": [2, 0, 0, 1], "wurzel": [4, 4, 18, 1]},
	"wurzel": {"hieb": [2, 0, 0, 1], "wirbel": [2, 0, 0, 1], "wurzel": [4, 3, 17, 1]},
	"gloeckner": {"hieb": [2, 0, 0, 1], "kombo": [2, 0, 0, 1], "welle": [3, 0, 6, 1], "sprung": [2, 5, 10, 1]},
	"graf": {"hieb": [1, 0, 0, 1], "kombo": [3, 0, 0, 1], "wirbel": [2, 0, 0, 1], "stoss": [3, 3, 8, 1], "sprung": [2, 4, 9, 1]},
	"alter": {"hieb": [1, 0, 0, 1], "kombo": [3, 0, 0, 1], "wirbel": [2, 0, 0, 1], "welle": [2, 0, 6, 1], "sprung": [3, 4, 10, 1]},
	"koloss": {"hieb": [2, 0, 0, 1], "welle": [3, 0, 8, 1], "sprung": [2, 7, 13, 1], "fels": [3, 7, 20, 1]},
	"frostkoenig": {"hieb": [1, 0, 0, 1], "kombo": [3, 0, 0, 1], "wirbel": [2, 0, 0, 1], "welle": [2, 0, 7, 1], "sprung": [2, 5, 11, 1], "wurzel": [2, 5, 16, 1]}}
# Wie oft wird ein Hieb des Helden vermieden? Schwerfällige weichen nie aus
const FLINK := {"gauner": 0.42, "brand": 0.45, "skelett": 0.32, "wolf": 0.46, "ranke": 0.28, "jaeger": 0.52, "einauge": 0.18, "hagen": 0.18, "graf": 0.20, "graumaul": 0.18, "alter": 0.15, "frostkoenig": 0.08, "gloeckner": 0.06}
const CLIP := {"hieb": ["hieb", "hieb2", "hieb3", "angriff"], "sprung": ["axthieb", "slam", "angriff2", "hieb3", "hieb"], "stoss": ["stoss", "hieb", "angriff"], "wirbel": ["zwei", "hieb3", "hieb"], "welle": ["axthieb", "slam", "angriff2", "hieb3", "hieb"], "fels": ["schleuder", "magie", "hieb3"], "wurzel": ["magie", "hieb3"], "faecher": ["magie", "schleuder", "hieb2"]}
# Mehr und vielfältigere Angriffe, dafür je Treffer weniger Schaden. Anfänger werden zusätzlich geschont
static func hart() -> float: return lerpf(0.46, 0.68, clampf((int(S.d.stufe) - 3) / 17.0, 0.0, 1.0))
var w                        # Wesen
var h
var zug := ""
var i := 0                   # Treffer oder Abschnitt im Zug
var n := 1
var von := Vector3.ZERO
var ziel := Vector3.ZERO
var ri := Vector3.ZERO
var seite := 1.0
var seite_t := 0.0
var pruef := 0.0
var aus_cd := 1.0
var gesehen := -1            # Schlagnummer des Helden, auf die schon reagiert wurde
var hopp := 0.38
var weite := 1.0
var fern := false            # zieht sich nach diesem Zug zurück, um Anlauf zu nehmen
var tauch := false
func _init(wesen) -> void: w = wesen; h = w.h; seite = 1.0 if randf() < 0.5 else -1.0
func _clip(l: Array) -> String:
	for k in l: if w.fig.hat(k): return k
	return "steh"
func _hin(p: Vector3) -> Vector3: var v: Vector3 = p - w.position; v.y = 0; return v
func _vor() -> Vector3: return Vector3(sin(w.yaw), 0, cos(w.yaw))

# ── Wahl ──
# Nur einer bis drei greifen zugleich an, je nach Stufe des Helden, der Rest lauert und umkreist
func frei() -> bool:
	if w.boss(): return true
	var z := 0; for x in h.wesen: if x != w and x.st == "angriff" and x.position.distance_squared_to(w.position) < 200.0: z += 1
	return z < (1 if int(S.d.stufe) < 8 else 2 if int(S.d.stufe) < 18 else 3)
func waehle(dz: float) -> String:
	var l: Dictionary = ZUEGE.get(w.art, {"hieb": [1, 0, 0, 1]}); var su := 0.0; var o := []
	for k in l: var x: Array = l[k]; var bis: float = float(x[2]) if x[2] > 0 else w.a.r; if dz >= float(x[1]) and dz <= bis and w.stufe >= int(x[3]): su += float(x[0]) * (0.35 if k == zug else 1.0); o.append([k, su])
	if w.a.has("wurf") and dz < 20.0 and dz > (w.a.r + 0.6 if w.a.v == 0.0 else 4.5): su += 3.0 * (0.4 if zug == "wurf" else 1.0); o.append(["wurf", su])
	var r := randf() * su; for x in o: if r <= x[1]: return x[0]
	return ""
# Ruft _feind in der Jagd auf. true = Zug beginnt
func versuche(dt: float, dz: float, zp: Vector3) -> bool:
	pruef -= dt; if w.cd > 0.0 or pruef > 0.0: return false
	pruef = 0.12 if dz < w.a.r else 0.45
	if dz >= w.a.r and randf() > (0.55 if not w.boss() else 0.7): return false
	var k := waehle(dz); if k == "" or not frei(): return false
	beginne(k, zp); return true
func beginne(k: String, zp: Vector3) -> void:
	zug = k; i = 0; w.st = "angriff"; w.t = 0.0; w.phase = 0; fern = randf() < 0.5; var v := _hin(zp); w.yaw = atan2(v.x, v.z); von = w.position; ziel = zp; ri = v.normalized(); var au: float = w.a.au; var schwer: bool = w.boss() or w.art in ["golem", "baer"]
	match k:
		"wurf": w.st = "wurf"; w.fig.in_zeit("magie" if w.fig.hat("magie") else "hieb2", 0.95)
		"hieb": w.fig.in_zeit(["hieb", "hieb2", "hieb3"][randi() % 3] if w.fig.mensch else _clip(["slam", "hieb"] if w.a.has("stampf") and randf() < 0.5 else ["angriff", "hieb"]), au); if schwer: h.ring(w.position + ri * w.a.r * 0.45, w.a.r * 0.75, au * 0.5)
		"kombo": n = 2 + int(w.stufe >= 4 and randf() < 0.6) + int(w.boss() and randf() < 0.5); _schlag()
		"sprung":
			# etwas vorhalten: dorthin springen, wo der Held gleich ist
			var hv: Vector3 = Vector3(sin(h.held.yaw), 0, cos(h.held.yaw)) * minf(h.held.tempo, 6.0) * 0.35 if w.opfer == null else Vector3.ZERO; var s := _hin(zp + hv); ziel = w.position + s.limit_length(9.0 if not w.boss() else 12.0) * (1.0 - 0.8 / maxf(1.6, s.length())); w.fig.in_zeit(_clip(CLIP.sprung), 1.15 + 0.2 * int(schwer)); h.ring(ziel, _wucht_r(), 0.95 + 0.2 * int(schwer)); _ruf(0.7)
		"stoss": w.fig.in_zeit(_clip(CLIP.stoss), 0.95); _ruf(0.5)
		"wirbel": w.fig.in_zeit(_clip(CLIP.wirbel), 1.25); h.ring(w.position, w.a.r + 0.35, 0.5); _ruf(0.6)
		"ansturm": w.fig.spiel("steh2" if w.fig.hat("steh2") else "steh"); _ruf(0.9); h.fx("staub", w.position); h.ring(w.position + ri * 3.0, 1.2, 0.65)
		"welle": var r := _well_r(); w.fig.in_zeit(_clip(CLIP.welle), 1.5); h.ring(w.position, r, 0.85); _ruf(0.8)
		"fels": w.fig.in_zeit(_clip(CLIP.fels), 1.2); _ruf(0.5)
		"faecher": w.fig.in_zeit(_clip(CLIP.faecher), 1.1); Ton.bei("cast", w.position, 0.5)
		"wurzel": w.fig.in_zeit(_clip(CLIP.wurzel), 1.2); n = 3 if w.boss() else 1; for j in n: _wurzel(zp + (Vector3.ZERO if j == 0 else Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5))), j * 0.28)
func _ruf(l: float) -> void: if w.art in ["wolf", "graumaul", "baer", "eber"]: Ton.bei("growl", w.position, l)
func _wucht_r() -> float: return 1.7 + (1.0 if w.boss() else 0.7 if w.art in ["golem"] else 0.0) + w.rad * 0.4
func _well_r() -> float: return float(ZUEGE[w.art].welle[2]) + 0.4
func _schlag() -> void: w.fig.in_zeit(["hieb", "hieb2", "hieb3"][i % 3] if w.fig.mensch else _clip(["hieb3", "angriff2", "hieb"] if i % 2 else ["hieb", "angriff"]), _takt())
func _takt() -> float: return 0.62 if not w.boss() and w.art != "golem" else 0.78
func _ende(a: float, b: float) -> void:
	w.st = "jagd"; w.t = 0.0; w.dreh = 0.0; w.cd = randf_range(a, b) * (0.75 if w.boss() else 1.0); if w.cd > 0.0 and randf() < 0.35 and FLINK.has(w.art) and not w.boss() and w.a.v > 0.0: springe(-_vor().rotated(Vector3.UP, randf_range(-0.6, 0.6)), 2.4)

# Schaden an Held oder Opfer. r ab Punkt p, enge = Blickwinkel (-1 = rundum)
func _hau(o, p: Vector3, r: float, f: float, enge := 0.35, wurf := 0.0) -> bool:
	var zp: Vector3 = o.position if o else h.held.position; var v := zp - p; v.y = 0; var l := v.length(); if l > r or (l > 0.9 and v.normalized().dot(_vor()) < enge): return false
	if o: o.treffer(w.kraft() * 1.4 * f, w.position, false); return true
	var hp: float = S.d.hp; h.held.schaden(w.kraft() * f * hart(), w.position, "fluch" if randf() < w.a.get("fluch", 0.0) else ""); if S.d.hp < hp and wurf > 0.0: h.held.stoss = (v / l if l > 0.3 else _vor()) * wurf
	return S.d.hp < hp
func _bebt(p: Vector3, k: float) -> void: h.fx("staub", p); h.held.wackel = maxf(h.held.wackel, clampf(k * (1.0 - p.distance_to(h.held.position) / 16.0), 0.0, 0.9))

# ── Ablauf ──
func schritt(dt: float, dz: float, zp: Vector3, o) -> void:
	var t: float = w.t; var a: Dictionary = w.a
	match zug:
		"kombo":
			var q := t / _takt(); var v := _hin(zp); if q < 0.4: w.yaw = lerp_angle(w.yaw, atan2(v.x, v.z), minf(1.0, dt * 6.0)); if a.v > 0.0 and v.length() > a.r * 0.55: w.position = W.geh(w.position, _vor() * dt * 3.4, w.rad)
			if w.phase == 0 and q > 0.45: w.phase = 1; Ton.bei("swing", w.position, 0.5); _hau(o, w.position, a.r + 0.4, 0.62 if i < n - 1 else 1.0, 0.35, 5.0 if i == n - 1 else 0.0)
			if q >= 1.0:
				i += 1; if i >= n or dz > a.r + 2.6: _ende(1.5, 2.6); return
				w.t = 0.0; w.phase = 0; _schlag()
		"sprung":
			var ab := 0.34 if not w.boss() else 0.5; var fl := 0.58
			if t < ab: w.yaw = lerp_angle(w.yaw, atan2(ziel.x - w.position.x, ziel.z - w.position.z), minf(1.0, dt * 9.0)); von = w.position
			elif t < ab + fl:
				var q := (t - ab) / fl; var v := _hin(ziel); var rest := maxf(dt, ab + fl - t); w.position = W.geh(w.position, v * minf(1.0, dt / rest), w.rad * 0.7); w.luft = sin(q * PI) * (1.1 + 0.11 * von.distance_to(ziel)) * (1.25 if w.art not in ["wolf", "graumaul"] else 0.75)
			else:
				if w.phase == 0:
					w.phase = 1; w.luft = 0.0; _bebt(w.position, 0.55 if not w.boss() else 0.9); Ton.bei("boom" if w.boss() or w.art == "golem" else "fall", w.position, 0.6); _hau(o, w.position, _wucht_r(), 1.35, -1.0, 6.5)
					if h.kerker == null and (w.boss() or w.art == "golem"): h.zerst.knall(w.position, 1.8, 0.3, false, false)
				if t > ab + fl + 0.5: _ende(1.3, 2.4)
		"stoss":
			if t < 0.38: var v := _hin(zp); w.yaw = lerp_angle(w.yaw, atan2(v.x, v.z), minf(1.0, dt * 8.0))
			elif t < 0.72:
				w.position = W.geh(w.position, _vor() * dt * 12.5, w.rad); if w.phase == 0 and _hau(o, w.position, a.r * 0.8, 1.1, 0.5, 4.0): w.phase = 1
			elif t > 1.15: _ende(1.2, 2.2)
		"wirbel":
			w.dreh = TAU * 2.0 * smoothstep(0.42, 1.12, t); var v := _hin(zp); if a.v > 0.0 and t > 0.42 and t < 1.1 and v.length() > 0.8: w.position = W.geh(w.position, v.normalized() * dt * 2.6, w.rad)
			if i < 2 and t > [0.55, 0.92][i]: i += 1; Ton.bei("swing", w.position, 0.8); _hau(o, w.position, a.r + 0.45, 0.75, -1.0, 4.5 if i == 2 else 0.0)
			if t > 1.45: _ende(1.6, 2.8)
		"ansturm":
			if t < 0.65: var v := _hin(zp); w.yaw = lerp_angle(w.yaw, atan2(v.x, v.z), minf(1.0, dt * 7.0)); ri = _vor(); return
			if w.phase == 0:
				w.fig.spiel("lauf" if w.fig.hat("lauf") else "kampflauf", 1.6); var v := _hin(zp); if v.normalized().dot(_vor()) > 0.3: w.yaw = lerp_angle(w.yaw, atan2(v.x, v.z), minf(1.0, dt * 1.3))
				var alt: Vector3 = w.position; w.position = W.geh(w.position, _vor() * dt * 11.0, w.rad)
				if _hau(o, w.position, a.r * 0.75, 1.4, 0.2, 10.0): w.phase = 1; w.t = 2.0; _bebt(w.position, 0.6)
				elif Vector2(w.position.x - alt.x, w.position.z - alt.z).length() < dt * 4.0:
					# vor die Wand gerannt: benommen, das ist die Gelegenheit
					w.phase = 2; w.t = 2.0; w.schock = 1.1; _bebt(w.position, 0.6); Ton.bei("holzstoss", w.position, 1.0); if h.kerker == null: h.zerst.knall(w.position + _vor(), 1.2, 0.3, false, false)
				elif t > 1.9: w.phase = 1; w.t = 2.0
			elif t > 2.5: _ende(1.4, 2.6)
		"welle":
			if w.phase == 0 and t > 0.85:
				w.phase = 1; var r := _well_r(); _bebt(w.position, 0.9); Ton.bei("boom", w.position, 0.9); h.zauber._kranz(w.position, r, 0.55, Zauber.EIS if w.art == "frostkoenig" else [Color(0.75, 0.65, 0.5), Color(0.35, 0.27, 0.2)], 0.5); _hau(o, w.position, r, 1.0, -1.0, 8.0); if h.kerker == null: h.zerst.knall(w.position, r * 0.6, 0.3, false, false)
			if t > 1.6: _ende(1.6, 2.8)
		"fels", "faecher":
			var v := _hin(zp); if t < 0.55: w.yaw = lerp_angle(w.yaw, atan2(v.x, v.z), minf(1.0, dt * 7.0))
			if w.phase == 0 and t > 0.6:
				w.phase = 1; var o_: Vector3 = w.position + _vor() * (w.rad + 0.2) + Vector3(0, w.hoch * 0.75, 0)
				if zug == "fels": h.geschoss(o_, w.yaw, null, w.kraft() * 1.1 * hart(), false, "fels", zp); Ton.bei("swing", w.position, 0.9)
				else: for j in 3: h.geschoss(o_, w.yaw + (j - 1) * 0.24, null, w.kraft() * 0.75 * hart(), false, "feuer", zp)
			if t > 1.2: _ende(1.8, 3.0)
		"wurzel": if t > 1.25: _ende(1.8, 3.2)
		_:
			if w.phase == 0 and t > a.au * 0.5:
				w.phase = 1; if a.has("stampf"): Ton.bei("boom", w.position, 0.7); _bebt(w.position + _vor() * a.r * 0.5, 0.7)
				_hau(o, w.position, a.r + 0.5, 1.0)
			if t > a.au: _ende(0.7, 1.6)
# Ranken brechen unter dem Ziel aus dem Boden
func _wurzel(p: Vector3, spaet: float) -> void:
	var q := Vector3(p.x, W.H(p.x, p.z), p.z); var eis: bool = w.art == "frostkoenig"; var we: WeakRef = weakref(w); var hp: Haupt = h; var k: float = w.kraft()
	h.ring(q, 1.6, 0.9 + spaet, Color(0.35, 0.8, 1.0) if eis else Color(0.55, 0.9, 0.2), func():
		var x = we.get_ref(); if x == null or x.tot or hp.zustand != "spiel": return
		hp.ball.ranken_boden(q, 1.6, eis); hp.glanz.glueh(q + Vector3(0, 0.9, 0), Color(0.45, 0.75, 1.0) if eis else Color(0.55, 0.95, 0.30), 3.0, 0.8, 6.0); Ton.bei("eis" if eis else "ast", q, 0.8); hp.fx("staub", q); var v := hp.held.position - q; v.y = 0; if v.length() < 1.75: hp.held.schaden(k * 0.9 * hart(), q, ""))

# ── Bewegung im Kampf ──
# Umkreisen: Gesicht zum Ziel, Füße in Bewegung. Fernkämpfer halten Abstand
func tanz(dt: float, dz: float, zp: Vector3) -> void:
	seite_t -= dt; if seite_t < 0.0: seite_t = randf_range(0.9, 2.6); if randf() < 0.6: seite = -seite
	var v := _hin(zp).normalized(); var soll: float = w.a.r + (3.6 if fern and w.cd > 0.5 and ZUEGE.get(w.art, {}).keys().any(func(k): return k in ["sprung", "ansturm", "fels", "stoss"]) else 0.8 if frei_c else 2.2) if not w.a.has("wurf") else 8.0; var zu := clampf((dz - soll) * 0.9, -1.0, 1.0); var r := (v * zu + v.cross(Vector3.UP) * seite * 0.85)
	for x in h.wesen:
		if x == w or not x.lebt() or absf(x.position.x - w.position.x) > 1.6 or absf(x.position.z - w.position.z) > 1.6: continue
		var q: Vector3 = w.position - x.position; q.y = 0; r += q.normalized() * 0.8
	var alt: Vector3 = w.position; var g: float = minf(w.a.v, 3.2 if fern and dz < soll - 1.0 else 2.3) * (0.45 if w.langsam > 0.0 else 1.0); w.position = W.geh(w.position, r.limit_length(1.0) * g * dt, w.rad); if w.position.distance_to(alt) < g * dt * 0.2: seite = -seite; seite_t = 1.0
	w.yaw = lerp_angle(w.yaw, atan2(v.x, v.z), minf(1.0, dt * 8.0)); w.tempo = g; w.fig.spiel("kampfgeh" if w.fig.hat("kampfgeh") else "geh")
var frei_c := true
var _fc := 0.0
func lauern(dt: float) -> void: _fc -= dt; if _fc < 0.0: _fc = 0.3; frei_c = frei()

# ── Ausweichen ──
func springe(r: Vector3, m: float) -> void:
	r.y = 0; ri = r.normalized(); weite = m; hopp = 0.40; tauch = false; w.st = "aus"; w.t = 0.0; w.dreh = 0.0; w.fig.spiel("kampflauf" if w.fig.hat("kampflauf") else "lauf" if w.fig.hat("lauf") else "geh", 1.4, true)
func _weiche(r: Vector3, m: float) -> void:
	aus_cd = randf_range(1.0, 2.2); h.ui.zahl(w.position + Vector3(0, w.hoch, 0), "Ausgewichen", Color(0.80, 0.86, 0.95)); Ton.bei("roll", w.position, 0.5)
	if w.a.v <= 0.0: tauch = true; hopp = 0.85; ri = Vector3.ZERO; w.st = "aus"; w.t = 0.0; h.fx("staub", w.position); return
	springe(r, m)
# Droht ein Hieb oder ein Zauberball? Je Angriff wird nur einmal gewürfelt
func schau(dt: float) -> void:
	aus_cd -= dt; if aus_cd > 0.0 or w.fessel > 0.0: return
	var p: float = FLINK.get(w.art, 0.0); if p <= 0.0: return
	p = minf(0.6, p + 0.006 * w.stufe + (0.12 if w.elite else 0.0)); var hd = h.held; var v: Vector3 = w.position - hd.position; v.y = 0; var l := v.length()
	if hd.st == "schlag" and hd.schlagnr != gesehen and hd.t < 0.2 and l < float(S.waffe().r) + 1.4 and S.waffe().art in ["hieb", "stich"] and (hd.kombo == 2 or v.normalized().dot(Vector3(sin(hd.yaw), 0, cos(hd.yaw))) > 0.3):
		gesehen = hd.schlagnr; if randf() > p: return
		if w.schild and randf() < 0.55: aus_cd = randf_range(1.2, 2.6); w.st = "block"; w.t = 0.0; w.yaw = atan2(-v.x, -v.z); w.fig.spiel("kampf"); return
		_weiche(v.normalized().rotated(Vector3.UP, randf_range(-1.1, 1.1)), 2.9); return
	for g in h.geschosse:
		if not g.h or g.get("aus_" + str(w.get_instance_id()), false): continue
		var q: Vector3 = w.position - g.n.position; q.y = 0; var gv := Vector3(g.v.x, 0, g.v.z).normalized(); var vorn := q.dot(gv); if vorn < 0.5 or vorn > 7.0 or (q - gv * vorn).length() > 1.2: continue
		g["aus_" + str(w.get_instance_id())] = true; if randf() > p: continue
		if g.z == w: g.z = null
		_weiche(gv.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0), 2.8); return
func hopser(dt: float) -> void:
	var q: float = w.t / hopp
	if tauch: w.luft = -w.hoch * 0.95 * smoothstep(0.0, 0.25, q) * (1.0 - smoothstep(0.72, 1.0, q))
	else: w.position = W.geh(w.position, ri * weite / hopp * dt * (1.5 - q), w.rad); w.luft = sin(minf(q, 1.0) * PI) * 0.34
	if q >= 1.0: w.luft = 0.0; w.st = "jagd"; w.t = 0.0; w.cd = minf(w.cd, randf_range(0.1, 0.7)); if tauch: h.fx("staub", w.position)
