class_name Taktik extends RefCounted
# Kampfzüge der Gegner: umkreisen, ausweichen, abblocken und je Art eigene Angriffe.
# Zug -> [Gewicht, Abstand von, Abstand bis (0 = eigene Reichweite), ab Stufe]
const ZUEGE := {
	"gauner": {"hieb": [2, 0, 0, 1], "kombo": [1, 0, 0, 1], "stoss": [1, 2.4, 6, 2], "sprung": [1, 3.5, 7.5, 2], "kreuz": [1, 0, 0, 2], "ueberkopf": [1, 0, 0, 2], "finte": [1, 0, 4, 3], "stiche": [1, 0, 3.4, 3], "sichel": [1, 0, 0, 3], "sand": [1, 0, 4, 3], "messer": [1, 5, 14, 2], "umlauf": [1, 0, 5, 4], "wirbel": [1, 0, 0, 6]},
	"brand": {"hieb": [2, 0, 0, 1], "faecher": [2, 4, 14, 4], "welle": [1, 0, 3.6, 5], "hagel": [2, 4, 15, 6], "rueckzug": [1, 0, 3, 3]},
	"skelett": {"hieb": [2, 0, 0, 1], "kombo": [2, 0, 0, 1], "sprung": [1, 3.5, 7, 2], "wirbel": [1, 0, 0, 3], "knochen": [2, 5, 14, 2], "ueberkopf": [2, 0, 0, 3], "graben": [2, 4, 15, 5]},
	"wolf": {"hieb": [1, 0, 0, 1], "biss": [3, 0, 0, 1], "sprung": [4, 3, 8, 1], "umlauf": [3, 0.5, 6, 2], "durchlauf": [2, 3, 9, 4]},
	"eber": {"hieb": [1, 0, 0, 1], "hochwurf": [3, 0, 0, 1], "ansturm": [5, 4, 14, 1]},
	"baer": {"pranken": [3, 0, 0, 1], "griff": [2, 0, 3.5, 1], "welle": [2, 0, 4, 1], "ansturm": [3, 5, 13, 1]},
	"golem": {"hieb": [2, 0, 0, 1], "ueberkopf": [1, 0, 0, 1], "welle": [2, 0, 5, 1], "sprung": [1, 5, 9, 1], "fels": [4, 5, 18, 1], "hagel": [2, 5, 18, 5], "riss": [2, 3, 13, 3]},
	"ranke": {"hieb": [3, 0, 0, 1], "wirbel": [2, 0, 0, 1], "wurzel": [2, 2.5, 13, 1], "fang": [4, 4, 13, 1], "hagel": [1, 3, 14, 6]},
	"graumaul": {"hieb": [1, 0, 0, 1]},
	"jaeger": {"kreuz": [2, 0, 0, 1], "dreier": [2, 0, 0, 1], "finte": [2, 0, 5, 1], "stiche": [2, 0, 3.6, 1], "parade": [1, 0, 4.5, 1], "rueckzug": [2, 0, 5, 1], "ueberkopf": [1, 0, 0, 1], "schildstoss": [2, 0, 4, 1], "durchlauf": [1, 3, 9, 1], "fang": [1, 5, 12, 3]}}
# Geübte Fechter kontern nach jeder gelungenen Parade
const FECHTER := {"jaeger": 0.45, "gauner": 0.18, "einauge": 0.15, "graf": 0.5, "mundschenk": 0.5, "frostkoenig": 0.3, "aufgeschoben": 0.35, "gaertnerin": 0.25}
# Wie oft wird ein Hieb des Helden vermieden? Schwerfällige weichen nie aus
const FLINK := {"gauner": 0.42, "brand": 0.45, "skelett": 0.32, "wolf": 0.46, "ranke": 0.28, "jaeger": 0.52, "einauge": 0.18, "hagen": 0.18, "graf": 0.25, "mundschenk": 0.3, "gaertnerin": 0.3, "leerseite": 0.35, "ertrunkene": 0.2, "grossmutter": 0.2, "aufgeschoben": 0.15, "graumaul": 0.18, "alter": 0.15, "frostkoenig": 0.08, "gloeckner": 0.06}
const CLIP := {"hieb": ["hieb", "hieb2", "hieb3", "angriff"], "sprung": ["zwei", "slam", "angriff2", "hieb3", "hieb"], "stoss": ["stoss", "hieb", "angriff"], "wirbel": ["zwei4", "hieb3", "hieb"], "welle": ["zwei", "slam", "angriff2", "hieb3", "hieb"], "fels": ["wurf", "magie", "hieb3"], "wurzel": ["magie", "hieb3"], "faecher": ["magie", "wurf2", "hieb2"], "ruf": ["magie", "bet", "jubel", "steh2", "steh"], "wucht": ["slam", "zwei", "magie", "angriff2", "hieb3", "hieb"]}
# Mehr und vielfältigere Angriffe, dafür je Treffer weniger Schaden. Anfänger werden zusätzlich geschont
# Ab dem zweiten Gebiet (Stufe 9 bis 14) schlagen Gegner spürbar härter zu
static func hart() -> float: var s := int(S.d.stufe); return lerpf(0.47, 0.70, clampf((s - 3) / 17.0, 0.0, 1.0)) * (1.0 + 0.22 * clampf((s - 8) / 6.0, 0.0, 1.0)) * (1.0 + 0.25 * clampf((s - 12) / 14.0, 0.0, 1.0))
# Angriffe, gegen die keine Deckung hilft
const WUCHT := ["sprung", "welle", "ansturm", "sog", "fang"]
func wuchtig() -> bool: return zug in WUCHT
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
var deckt := 0.75            # Dauer der Deckung
var seq: Array = []
var hp0 := 0.0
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
	var s := int(S.d.stufe); return z < (1 if s < 8 else 2 if s < 15 else 3 if s < 28 else 4)
func waehle(dz: float) -> String:
	var l: Dictionary = Endgegner.zuege(w); var su := 0.0; var o := []; var stil: Array = Zuege.STIL.get(w.waffe_, []) if not w.boss() else []
	for k in l:
		var x: Array = l[k]; var bis: float = float(x[2]) if x[2] > 0 else w.a.r; if k == "schildstoss" and not w.schild or k == "fang" and not h.zuege._s.is_empty(): continue
		if dz >= float(x[1]) and dz <= bis and w.stufe >= int(x[3]): su += float(x[0]) * (0.35 if k == zug else 1.0) * (3.5 if k in stil else 1.0); o.append([k, su])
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
	if zug in WUCHT or zug == "fels": h.ui.zahl(w.position + Vector3(0, w.hoch + 0.25, 0), "!", Color(1, 0.30, 0.18))
	if Zuege.SEQ.has(k): seq = Zuege.SEQ[k]; n = seq.size(); _folge_an(); return
	match k:
		"fang": w.fig.in_zeit(_clip(CLIP.fels), 1.1, 0.46); _ruf(0.6); h.fx("staub", w.position)
		"hagel", "riss", "kreis", "sog": w.fig.in_zeit(_clip(CLIP.wucht), 1.5, 0.48); _ruf(0.8); Ton.bei("cast", w.position, 0.6)
		"heilen": w.fig.in_zeit(_clip(CLIP.ruf), 1.2); hp0 = w.hp; h.ui.zahl(w.position + Vector3(0, w.hoch, 0), "Heilt sich! Unterbrich es!", Color(0.55, 1.0, 0.6))
		"graben": h.fx("staub", w.position); Ton.bei("dig" if w.koerper_() in ["knochen", "ranke", "asche"] else "cast", w.position, 0.6)
		"parade": deckt = 1.5; w.st = "block"; w.fig.spiel("kampf" if w.fig.hat("kampf") else "steh")
		"wurf": w.st = "wurf"; w.fig.in_zeit("magie" if w.fig.hat("magie") else "wurf2", 0.95, 0.53)
		"hieb": w.fig.in_zeit(["hieb", "hieb2", "hieb3", "hieb4", "arm1", "arm2"][randi() % 6] if w.fig.mensch else _clip(["slam", "hieb"] if w.a.has("stampf") and randf() < 0.5 else ["angriff", "hieb"]), au)
		"kombo": n = 2 + int(w.stufe >= 4 and randf() < 0.6) + int(w.boss() and randf() < 0.5); _schlag()
		"sprung":
			# etwas vorhalten: dorthin springen, wo der Held gleich ist
			var hv: Vector3 = Vector3(sin(h.held.yaw), 0, cos(h.held.yaw)) * minf(h.held.tempo, 6.0) * 0.35 if w.opfer == null else Vector3.ZERO; var s := _hin(zp + hv); ziel = w.position + s.limit_length(9.0 if not w.boss() else 12.0) * (1.0 - 0.8 / maxf(1.6, s.length())); w.fig.in_zeit(_clip(CLIP.sprung), 1.15 + 0.2 * int(schwer), 0.8); _ruf(0.7)
		"stoss": w.fig.in_zeit(_clip(CLIP.stoss), 0.95); _ruf(0.5)
		"wirbel": w.fig.in_zeit(_clip(CLIP.wirbel), 1.25, 0.45); _ruf(0.6)
		"ansturm": w.fig.spiel("steh2" if w.fig.hat("steh2") else "steh"); _ruf(0.9); h.fx("staub", w.position)
		"welle": w.fig.in_zeit(_clip(CLIP.welle), 1.5, 0.57); _ruf(0.8)
		"fels": w.fig.in_zeit(_clip(CLIP.fels), 1.2, 0.5); _ruf(0.5)
		"faecher": w.fig.in_zeit(_clip(CLIP.faecher), 1.1, 0.55); Ton.bei("cast", w.position, 0.5)
		"wurzel": w.fig.in_zeit(_clip(CLIP.wurzel), 1.2); n = 3 if w.boss() else 1; for j in n: _wurzel(zp + (Vector3.ZERO if j == 0 else Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5))), j * 0.28)
func _folge_an() -> void: var e: Dictionary = seq[i]; w.t = 0.0; w.phase = 0; w.fig.in_zeit(_clip(e.c), e.t, e.get("h", 0.5) if e.get("h", 0.5) < 1.0 else 0.0)
# Eine Schwertfolge: Schritt für Schritt aus der Tabelle
func _folge(dt: float, dz: float, zp: Vector3, o) -> void:
	var e: Dictionary = seq[i]; var q: float = w.t / e.t; var h_: float = e.get("h", 0.5); var v := _hin(zp)
	if q < minf(h_, 0.6) * 0.85 and not e.has("g"): w.yaw = lerp_angle(w.yaw, atan2(v.x, v.z), minf(1.0, dt * (9.0 if i == 0 else 7.0)))
	var vor: float = e.get("v", 0.0); var s: float = e.get("s", 0.0)
	if w.a.v > 0.0 and (vor != 0.0 or s != 0.0):
		var an := smoothstep(0.10, 0.3, q) * (1.0 - smoothstep(h_ + 0.05 if h_ < 1.0 else 0.85, 1.0, q)); if vor > 0.0 and not e.has("g") and v.length() < w.a.r * 0.5: vor = 0.0
		w.position = W.geh(w.position, (_vor() * vor + _vor().cross(Vector3.UP) * s * seite) * an * dt, w.rad)
	if w.phase == 0 and q >= h_:
		w.phase = 1
		if e.has("p"): h.geschoss(w.position + _vor() * (w.rad + 0.2) + Vector3(0, w.hoch * 0.72, 0), w.yaw, null, w.kraft() * 0.75 * hart(), false, e.p, zp); Ton.bei("swing", w.position, 0.6)
		else:
			Ton.bei("swing", w.position, 0.6); if e.has("b"): _bebt(w.position + _vor() * w.a.r * 0.5, e.b); Ton.bei("boom", w.position, 0.5)
			if e.has("z"): h.fx("staub", w.position + _vor() * 1.2 + Vector3(0, 1.0, 0)); h.fx("staub", w.position + _vor() * 2.2 + Vector3(0, 1.2, 0))
			var traf := _hau(o, w.position, w.a.r + e.get("r", 0.3), e.f, e.get("e", 0.35), e.get("w", 0.0))
			if traf and o == null:
				if e.has("k"): h.held.fessel = maxf(h.held.fessel, e.k)
				if e.has("z"): h.held.zaeh = e.z
				if e.has("zerr"): h.held.stoss = -_vor() * 5.0
	if q >= 1.0:
		i += 1; if i >= n or dz > w.a.r + 6.0: seite = -seite; _ende(1.1, 2.2); return
		_folge_an()
func _ruf(l: float) -> void: if w.art in ["wolf", "graumaul", "baer", "eber"]: Ton.bei("growl", w.position, l)
func _wucht_r() -> float: return 1.7 + (1.0 if w.boss() else 0.7 if w.art in ["golem"] else 0.0) + w.rad * 0.4
func _well_r() -> float: return float(Endgegner.zuege(w).get("welle", [0, 0, 5.0])[2]) + 0.4
func _schlag() -> void: w.fig.in_zeit(["arm1", "hieb2", "hieb4", "arm3"][i % 4] if w.fig.mensch else _clip(["hieb3", "angriff2", "hieb"] if i % 2 else ["hieb", "angriff"]), _takt(), 0.45)
func _takt() -> float: return 0.62 if not w.boss() and w.art != "golem" else 0.78
func _ende(a: float, b: float) -> void:
	w.st = "jagd"; w.t = 0.0; w.dreh = 0.0; w.cd = randf_range(a, b) * (0.82 - 0.004 * minf(50.0, w.stufe) - 0.07 * w.bphase if w.boss() else 1.0); if w.cd > 0.0 and randf() < 0.35 and FLINK.has(w.art) and not w.boss() and w.a.v > 0.0: springe(-_vor().rotated(Vector3.UP, randf_range(-0.6, 0.6)), 2.4)

# Schaden an Held oder Opfer. r ab Punkt p, enge = Blickwinkel (-1 = rundum)
func _hau(o, p: Vector3, r: float, f: float, enge := 0.35, wurf := 0.0) -> bool:
	var zp: Vector3 = o.position if o else h.held.position; var v := zp - p; v.y = 0; var l := v.length(); if l > r or (l > 0.9 and v.normalized().dot(_vor()) < enge): return false
	if o: o.treffer(w.kraft() * 1.4 * f, w.position, false); return true
	var hp: float = S.d.hp; h.held.schaden(w.kraft() * f * hart(), w.position, "fluch" if randf() < w.a.get("fluch", 0.0) else "", 2 if wuchtig() else 1, w); if S.d.hp < hp and wurf > 0.0: h.held.stoss = (v / l if l > 0.3 else _vor()) * wurf
	return S.d.hp < hp
func _bebt(p: Vector3, k: float) -> void: h.fx("staub", p); h.held.wackel = maxf(h.held.wackel, clampf(k * (1.0 - p.distance_to(h.held.position) / 16.0), 0.0, 0.9))

# ── Ablauf ──
func schritt(dt: float, dz: float, zp: Vector3, o) -> void:
	var t: float = w.t; var a: Dictionary = w.a
	if Zuege.SEQ.has(zug): _folge(dt, dz, zp, o); return
	match zug:
		"fang":
			var v := _hin(zp); if t < 0.4: w.yaw = lerp_angle(w.yaw, atan2(v.x, v.z), minf(1.0, dt * 8.0))
			if w.phase == 0 and t > 0.5:
				w.phase = 1; Ton.bei("swing", w.position, 0.9); if o == null: h.zuege.fang(w, a.get("seil", "ranke"), 1.7 if not w.boss() else 2.2, 5.0 if w.art != "jaeger" else 0.0)
			if t > 1.0 and w.phase == 1:
				if h.held.fessel <= 0.0 or o != null: _ende(1.6, 2.8)
				elif dz < a.r: w.phase = 2; i = 0; w.t = 2.0; w.fig.in_zeit(_clip(CLIP.hieb), 0.8)
				elif t > 3.4: _ende(1.4, 2.4)
			elif w.phase == 2:
				if i == 0 and t > 2.4: i = 1; Ton.bei("swing", w.position, 0.7); _hau(o, w.position, a.r + 0.5, 0.9, -1.0, 4.0); h.held.fessel = 0.0
				if t > 2.9: _ende(1.4, 2.4)
		"hagel":
			if w.phase == 0 and t > 0.7:
				w.phase = 1; var m: int = (4 if w.boss() else 2) + int(w.stufe >= 12) + w.bphase * 2; var hv: Vector3 = Vector3(sin(h.held.yaw), 0, cos(h.held.yaw)) * h.held.tempo * 0.5 if o == null else Vector3.ZERO; _bebt(w.position, 0.4)
				for j in m: h.zuege.zone(zp + (hv if j == 0 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (2.5 + 0.5 * m)), 1.5 if not w.boss() else 1.9, 0.75 + j * 0.2, a.get("zone", "stein"), w.kraft() * 0.75 * hart(), w)
			if t > 1.5: _ende(1.8, 3.0)
		"riss":
			var v := _hin(zp); if t < 0.6: w.yaw = lerp_angle(w.yaw, atan2(v.x, v.z), minf(1.0, dt * 8.0))
			if w.phase == 0 and t > 0.75:
				w.phase = 1; _bebt(w.position, 0.6); Ton.bei("boom", w.position, 0.8); var z: String = a.get("zone", "stein"); if z in ["stein", "kristall"]: z = "fels"
				for r_ in ([-0.42, 0.0, 0.42] if w.boss() and w.stufe >= 20 else [0.0]):
					var ri_ := _vor().rotated(Vector3.UP, r_); for j in (7 if w.boss() else 5): h.zuege.zone(w.position + ri_ * (w.rad + 1.3 + j * 1.7), 1.15, 0.12 + j * 0.10, z, w.kraft() * 0.8 * hart(), w)
			if t > 1.55: _ende(1.6, 2.8)
		"kreis":
			var m: int = 8 + int(w.stufe / 12.0) * 2
			if i < (2 if w.stufe >= 20 else 1) and t > 0.7 + i * 0.45:
				for j in m: h.geschoss(w.position + Vector3(0, minf(1.3, w.hoch * 0.6), 0), w.yaw + (j + 0.5 * i) * TAU / m, null, w.kraft() * 0.6 * hart(), false, a.get("kugel", "schatten"))
				i += 1; Ton.bei("cast", w.position, 1.0); h.glanz.glueh(w.position + Vector3(0, 1.4, 0), Zuege.FARBE.get(a.get("kugel", "schatten")), 4.0, 0.5, 9.0)
			if t > 1.7: _ende(1.7, 2.8)
		"sog":
			var v := _hin(zp); if t < 1.5 and o == null and dz < 13.0 and dz > a.r * 0.7 and h.held.st != "rolle": h.held.position = W.geh(h.held.position, -v.normalized() * dt * 3.9 * smoothstep(0.2, 0.6, t), 0.38)
			if fmod(t, 0.25) < dt and t < 1.5: h.fx("staub", w.position + Vector3(randf_range(-3, 3), 0.3, randf_range(-3, 3)))
			if t < 1.5: h.glanz.leuchte(w.position + Vector3(0, 1.2, 0), Zuege.FARBE.get(a.get("zone", "schatten"), Color.WHITE), 3.0 * t, 9.0)
			if w.phase == 0 and t > 1.65: w.phase = 1; w.fig.in_zeit(_clip(CLIP.welle), 0.6); _bebt(w.position, 0.9); Ton.bei("boom", w.position, 1.0); h.zuege._trifft(w.position, 0.1, a.get("zone", "stein"), 0.0); _hau(o, w.position, a.r + 1.3, 1.4, -1.0, 9.0)
			if t > 2.3: _ende(1.7, 2.8)
		"heilen":
			if fmod(t, 0.5) < dt: h.fx("heil", w.position + Vector3(0, 0.6, 0)); w.fig.spiel(_clip(CLIP.ruf))
			if w.hp < hp0 - w.mhp * 0.035: h.ui.zahl(w.position + Vector3(0, w.hoch, 0), "Unterbrochen!", Color(1, 0.9, 0.5)); w.schock = 1.3; _ende(1.0, 1.6); return
			if t > 3.0: w.hp = minf(w.mhp * (1.0 - float(w.bphase) / Endgegner.BOSS[w.art].ph.size()), w.hp + w.mhp * 0.09); h.fx("heil", w.position + Vector3(0, 1.2, 0)); Ton.bei("potion", w.position, 0.8); _ende(1.5, 2.4)
		"graben":
			# versinkt oder verschwindet und taucht im Rücken des Helden wieder auf
			var erde: bool = w.koerper_() in ["knochen", "ranke", "asche", "stein"]
			if t < 0.55: w.luft = -w.hoch * smoothstep(0.0, 0.5, t) if erde else 0.0
			elif w.phase == 0:
				w.phase = 1; var ab: float = maxf(1.6, w.rad + 1.0) if a.v > 0.0 else a.r * 0.6; var hy: float = h.held.yaw if o == null else 0.0; var p2 := zp - Vector3(sin(hy), 0, cos(hy)) * ab; p2 = W.geh(zp, p2 - zp, w.rad * 0.7) if h.kerker == null else W.schieb(p2, w.rad * 0.7)
				if not erde: h.fx("schatten", w.position + Vector3(0, 1.0, 0)); Efk.spiel("schatten", w.position + Vector3(0, 1, 0), 1.0)
				if W._leer(p2, w.rad * 0.6) and p2.distance_to(zp) < a.r + 2.5: w.position = Vector3(p2.x, W.H(p2.x, p2.z), p2.z)
				h.fx("staub" if erde else "schatten", w.position + Vector3(0, 0.6, 0)); Ton.bei("steinschlag" if erde else "cast", w.position, 0.6)
			elif t < 1.05:
				var v := _hin(zp); w.yaw = atan2(v.x, v.z); w.luft = -w.hoch * (1.0 - smoothstep(0.6, 1.0, t)) if erde else 0.0; if t + dt >= 1.05: w.luft = 0.0; w.fig.in_zeit(_clip(CLIP.hieb), 0.75)
			elif w.phase == 1 and t > 1.42: w.phase = 2; w.luft = 0.0; Ton.bei("swing", w.position, 0.7); _hau(o, w.position, a.r + 0.4, 1.0, 0.0, 3.0)
			elif t > 1.95: w.luft = 0.0; _ende(1.2, 2.2)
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
				w.phase = 1; var r := _well_r(); _bebt(w.position, 0.9); Ton.bei("boom", w.position, 0.9); _hau(o, w.position, r, 1.0, -1.0, 8.0); if h.kerker == null: h.zerst.knall(w.position, r * 0.6, 0.3, false, false)
				for i in 3: h.fx("staub", w.position + Vector3(sin(i * 2.1), 0.05, cos(i * 2.1)) * r * 0.6)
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
	h.fx("staub", q); Ton.bei("steinschlag", q, 0.4); h.ring(0.9 + spaet, func():
		var x = we.get_ref(); if x == null or x.tot or hp.zustand != "spiel": return
		hp.ball.ranken_boden(q, 1.6, eis); hp.glanz.glueh(q + Vector3(0, 0.9, 0), Color(0.45, 0.75, 1.0) if eis else Color(0.55, 0.95, 0.30), 3.0, 0.8, 6.0); Ton.bei("eis" if eis else "ast", q, 0.8); hp.fx("staub", q); var v := hp.held.position - q; v.y = 0; if v.length() < 1.75: hp.held.schaden(k * 0.9 * hart(), q, ""))

# ── Bewegung im Kampf ──
# Umkreisen: Gesicht zum Ziel, Füße in Bewegung. Fernkämpfer halten Abstand
func tanz(dt: float, dz: float, zp: Vector3) -> void:
	seite_t -= dt; if seite_t < 0.0: seite_t = randf_range(0.9, 2.6); if randf() < 0.6: seite = -seite
	var v := _hin(zp).normalized(); var soll: float = w.a.r + (3.6 if fern and w.cd > 0.5 and Endgegner.zuege(w).keys().any(func(k): return k in ["sprung", "ansturm", "fels", "stoss", "durchlauf"]) else 0.8 if frei_c else 2.2) if not w.a.has("wurf") else 8.0; var zu := clampf((dz - soll) * 0.9, -1.0, 1.0); var r := (v * zu + v.cross(Vector3.UP) * seite * 0.85)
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
	if hd.st == "satz" and hd.schlagnr != gesehen and hd.t > 0.16 and hd.fliegt() and l < 5.5:
		gesehen = hd.schlagnr; if randf() < p * 0.8: _weiche(v.normalized().rotated(Vector3.UP, 1.2 if randf() < 0.5 else -1.2), 2.9); return
	if hd.st == "schlag" and hd.schlagnr != gesehen and hd.t < 0.2 and l < float(S.waffe().r) + 1.4 and S.waffe().art in ["hieb", "stich"] and (hd.kombo == 2 or v.normalized().dot(Vector3(sin(hd.yaw), 0, cos(hd.yaw))) > 0.3):
		gesehen = hd.schlagnr; if randf() > p: return
		if (w.schild or FECHTER.has(w.art) and w.waffe_ != "" or w.art in ["graf", "aufgeschoben", "frostkoenig"]) and randf() < (0.55 if w.schild else float(FECHTER[w.art])): deckt = 0.75; w.konter = false; aus_cd = randf_range(1.2, 2.6); w.st = "block"; w.t = 0.0; w.yaw = atan2(-v.x, -v.z); w.fig.spiel("kampf"); return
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
