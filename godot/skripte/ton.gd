extends Node
# Klänge, Musik, Umgebung und Gerätestimme. Alle Dateien erzeugt tools/klang.py.
# Je Bild Ton.lage(...) rufen; geregelt wird hier in _process, höchstens alle 0,05 s.
const PFAD := "res://assets/ton/"
const UMG := ["wind", "regen", "feuer", "voegel", "grillen", "hoehle", "amb_wald", "amb_wiese", "amb_dunkel", "amb_sturm", "amb_dorf", "amb_nacht", "tornado", "lava", "wasser", "unheil", "herz"]
const EINZEL := ["donner_nah1", "donner_nah2", "donner_fern1", "donner_fern2", "donner_fern3", "einschlag", "explosion1", "explosion2", "meteor", "vulkan", "beben", "steinschlag", "ast",
	"uhu", "kauz", "rabe", "wolf_fern", "knarren", "kette", "schritte_hinter", "kichern", "atmen", "schreck1", "schreck2", "stinger_fund", "stinger_gefahr", "specht", "biene", "frosch", "kuckuck", "hahn",
	"glocke_dorf", "hammer_fern", "lachen_dorf", "fall", "fall_schwer", "knochen", "stein_zerfall", "pflanze_tod", "schrei_m", "schrei_f", "hieb_fleisch", "huf", "platsch",
	"schritt_gras1", "schritt_gras2", "schritt_gras3", "schritt_stein1", "schritt_stein2", "schritt_stein3", "schritt_erde1", "schritt_erde2", "schritt_erde3", "schritt_wasser1", "schritt_wasser2",
	"amboss", "baa", "bark", "bell", "boom", "cast", "chicken", "dig", "fluester", "ghost", "gold", "growl", "hit", "howl", "hurt", "klirr", "level", "moo", "potion", "quest", "roar", "roll", "schrei", "swing", "tuer", "ui"]
# Alte Namen auf neue Klänge
const ERSATZ := {"thunder": ["donner_nah1", "donner_nah2"], "rumble": ["beben"], "step": ["schritt_erde1", "schritt_erde2", "schritt_erde3"]}
const ALTLIED := {"musik0": "E", "musik1": "B", "musik2": "D", "musik3": "S"}
const GEBIETE := ["E", "B", "D", "S", "H", "K"]
const WEIT := ["donner_nah1", "donner_nah2", "donner_fern1", "donner_fern2", "donner_fern3", "einschlag", "explosion1", "explosion2", "meteor", "vulkan", "beben", "steinschlag", "wolf_fern", "glocke_dorf"]
const VARIANTEN := {"gras": 3, "stein": 3, "erde": 3, "wasser": 2}
const HOECHSTENS := 5            # gleichzeitig hörbare Umgebungsschleifen
# Gelegentliche Geräusche je Umgebung
const ZUFALL := {
	"Etag": ["specht", "kuckuck", "biene", "ast", "specht", "kuckuck", "rabe", "huf"], "Enacht": ["uhu", "kauz", "frosch", "wolf_fern", "ast"],
	"Btag": ["biene", "kuckuck", "specht", "frosch", "biene"], "Bnacht": ["frosch", "kauz", "uhu", "frosch"],
	"D": ["knarren", "rabe", "uhu", "kauz", "wolf_fern", "ast", "kette", "knarren", "schritte_hinter", "rabe"],
	"S": ["steinschlag", "rabe", "ast", "vulkan", "vulkan", "donner_fern1", "donner_fern2", "donner_fern3"],
	"F": ["ast", "rabe", "wolf_fern", "knarren", "uhu", "steinschlag"],
	"Htag": ["rabe", "specht", "kuckuck", "huf", "ast"], "Hnacht": ["uhu", "kauz", "wolf_fern", "knarren"],
	"dorf": ["hahn", "hammer_fern", "lachen_dorf", "hammer_fern", "lachen_dorf", "glocke_dorf", "huf"], "kerker": ["kette", "knarren", "steinschlag", "kette", "knarren"]}

var pool: Array[AudioStreamPlayer] = []
var raum: Array[AudioStreamPlayer3D] = []
var strom := {}
var i := 0
var stimmen := []
var umg := {}                    # Name -> Spieler
var ziel := {}                   # Name -> gewünschte Lautstärke 0..1
var ist := {}                    # Name -> aktuelle Lautstärke (mit Regler)
var fach := []                   # zwei Musikfächer zum Überblenden: {p, s, n, v, mel}
var kfach := {}                  # Kampfmusik
var fa := 0
var stueck := ""                 # gewünschtes Gebietsstück
var ruhen := false               # darf die Musik Pausen machen?
var phase := "an"                # "an" = Musik, "ruhe" = nur Umgebung
var phase_t := 0.0
var ruhe_dauer := 60.0
var kampf := false
var kampf_rest := 0.0
var kampf_t := 0.0
var gefahr := 0.0
var duck := 1.0
var duck_t := 0.0
var stich: AudioStreamPlayer
var _takt := 0.0
var _zt := 8.0
var _frisch := 0.0               # solange > 0, kommt lage() regelmäßig an
var _wo := {"gebiet": "E", "tag": 1.0, "kerker": false, "dorf": false, "wasser": 0.0, "pos": Vector3.ZERO, "titel": false}
var _schritt_alt := {}
var _laut_sortiert: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in 10: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for k in 10: var p := AudioStreamPlayer3D.new(); p.unit_size = 7; p.max_distance = 60; add_child(p); raum.append(p)
	for n in UMG: var p := AudioStreamPlayer.new(); p.volume_db = -70; add_child(p); umg[n] = p; ziel[n] = 0.0; ist[n] = 0.0
	for k in 2: fach.append(_fach())
	kfach = _fach()
	stich = AudioStreamPlayer.new(); add_child(stich)
func _fach() -> Dictionary:
	var p := AudioStreamPlayer.new(); p.volume_db = -60; add_child(p); return {"p": p, "n": "", "v": 0.0, "mel": 0.0}

# ── Laden ──
func lade(n: String, schleife := false) -> AudioStream:
	if ERSATZ.has(n): var l: Array = ERSATZ[n]; n = l[randi() % l.size()]
	if not strom.has(n):
		var pf := PFAD + n + ".ogg"
		strom[n] = load(pf) if ResourceLoader.exists(pf) else null
	var s: AudioStream = strom[n]
	if schleife and s: s.loop = true
	return s
# Zwei Schichten eines Stücks, taktgenau gekoppelt
func _stueck(n: String) -> AudioStreamSynchronized:
	var key := "m:" + n
	if not strom.has(key):
		var a := lade("m_%s_basis" % n, true); var b := lade("m_%s_%s" % [n, "voll" if n == "kampf" else "melodie"], true)
		if a == null or b == null: strom[key] = null
		else: var s := AudioStreamSynchronized.new(); s.stream_count = 2; s.set_sync_stream(0, a); s.set_sync_stream(1, b); s.set_sync_stream_volume(1, -60.0); strom[key] = s
	return strom[key]
func vorladen() -> void:
	for n in EINZEL: lade(n)
	for n in UMG: lade(n, true)
	for n in GEBIETE: _stueck(n)
	_stueck("kampf")

# ── Einzelklänge ──
func laut() -> float: return float(S.d.opt.ton)
func _frei(l: Array) -> Node:
	for k in l.size():
		var p = l[(i + k) % l.size()]
		if not p.playing: i += k + 1; return p
	i += 1; return l[i % l.size()]
func spiel(n: String, v := 1.0, tonh := 0.0) -> void:
	var s := lade(n)
	if s == null or laut() <= 0.001: return
	var p: AudioStreamPlayer = _frei(pool); p.stream = s; p.volume_db = linear_to_db(maxf(0.0001, v * 0.7 * laut())); p.pitch_scale = 1.0 + tonh + randf_range(-0.05, 0.05); p.play()
func bei(n: String, o: Vector3, v := 1.0, tonh := 0.0) -> void:
	var s := lade(n)
	if s == null or laut() <= 0.001: return
	var weit := n in WEIT or n == "thunder"
	var p: AudioStreamPlayer3D = _frei(raum); p.stream = s; p.unit_size = 28.0 if weit else 7.0; p.max_distance = 220.0 if weit else 60.0; p.global_position = o; p.volume_db = linear_to_db(maxf(0.0001, v * laut())); p.pitch_scale = 1.0 + tonh + randf_range(-0.06, 0.06); p.play()
func schritt(boden: String, lauf: bool) -> void:
	if not VARIANTEN.has(boden): boden = "erde"
	var c: int = VARIANTEN[boden]; var alt: int = _schritt_alt.get(boden, -1); var k := randi() % (c if alt < 0 else c - 1)
	if alt >= 0 and k >= alt: k += 1
	_schritt_alt[boden] = k; spiel("schritt_%s%d" % [boden, k + 1], 1.2 if lauf else 0.9, 0.04 if lauf else -0.03)
func stinger(n: String) -> void:
	var s := lade("stinger_" + n if ResourceLoader.exists(PFAD + "stinger_" + n + ".ogg") else n)
	if s == null or laut() <= 0.001: return
	stich.stream = s; stich.volume_db = linear_to_db(maxf(0.0001, 0.85 * laut())); stich.play(); duck_t = minf(4.0, s.get_length() * 0.75)

# ── Lage: Umgebung, Musik, Zufallsgeräusche ──
func lied(n: String) -> void:
	if n == "kampf": kampf = true; kampf_rest = 5.0; return
	kampf = false
	var g: String = ALTLIED.get(n, n)
	if g != stueck: stueck = g; _neu_an()
	ruhen = false
func pegel(z: Dictionary, _dt: float) -> void:
	for n in UMG: ziel[n] = float(z.get(n, 0.0))
func lage(l: Dictionary, dt: float) -> void:
	for n in UMG: ziel[n] = 0.0
	var titel: bool = l.get("titel", false); var kerker: bool = l.get("kerker", false); var g: String = l.get("gebiet", "E")
	var tag: float = l.get("tag", 1.0); var nacht := 1.0 - tag; var dorf: bool = l.get("dorf", false)
	var regen: float = l.get("regen", 0.0); var sturm: float = l.get("sturm", 0.0); var feuer: float = l.get("feuer", 0.0); var wasser: float = l.get("wasser", 0.0)
	gefahr = l.get("gefahr", 0.0); kampf = l.get("kampf", false) and not titel
	_wo.gebiet = g; _wo.tag = tag; _wo.kerker = kerker; _wo.dorf = dorf; _wo.wasser = wasser; _wo.pos = l.get("pos", Vector3.ZERO); _wo.titel = titel; _frisch = 0.5
	var neu: String = "E" if titel else "K" if kerker else "H" if g == "F" else g if g in GEBIETE else "E"
	if neu != stueck: stueck = neu; _neu_an()
	ruhen = not titel
	if titel: ziel.amb_wiese = 0.5; ziel.amb_wald = 0.3; return
	if kerker:
		ziel.hoehle = 0.75; ziel.amb_dunkel = 0.25; ziel.feuer = feuer * 0.45; ziel.unheil = gefahr * 0.55
	else:
		match g:
			"F": ziel.wind = 0.45; ziel.amb_sturm = 0.16; ziel.amb_nacht = 0.10 * nacht
			"E": ziel.amb_wald = 0.6 * tag; ziel.amb_wiese = 0.25 * tag; ziel.amb_nacht = 0.65 * nacht
			"B": ziel.amb_wiese = 0.7 * tag; ziel.voegel = 0.2 * tag; ziel.amb_nacht = 0.6 * nacht
			"D": ziel.amb_dunkel = 0.7; ziel.amb_nacht = 0.15 * nacht
			"S": ziel.amb_sturm = 0.35; ziel.amb_dunkel = 0.15; ziel.lava = float(l.get("lava", 0.25))
			_: ziel.amb_wiese = 0.35 * tag; ziel.amb_wald = 0.25 * tag; ziel.amb_nacht = 0.5 * nacht; ziel.wind = 0.25
		if dorf:
			for n in ["amb_wald", "amb_wiese", "amb_dunkel", "amb_nacht"]: ziel[n] *= 0.6
			ziel.amb_dorf = 0.65 * (0.3 + 0.7 * tag)
		ziel.regen = regen * 0.75; ziel.amb_sturm = maxf(ziel.amb_sturm, sturm * 0.8); ziel.tornado = float(l.get("tornado", 0.0)) * 0.9
		ziel.feuer = feuer * 0.5; ziel.wasser = wasser * 0.6; ziel.unheil = gefahr * 0.5
	ziel.herz = clampf((gefahr - 0.65) * 2.5, 0.0, 0.8)
func _neu_an() -> void: phase = "an"; phase_t = 0.0

func _process(dt: float) -> void:
	_takt += dt
	if _takt < 0.05 or not S.d.has("opt"): return
	var d := minf(_takt, 0.25); _takt = 0.0
	_umgebung(d); _musik(d)
	if _frisch > 0.0: _frisch -= d; _zufall(d)
func _umgebung(dt: float) -> void:
	# nur die lautesten Schleifen laufen (Handy)
	_laut_sortiert.clear()
	for n in UMG: if ziel[n] > 0.01: _laut_sortiert.append(ziel[n])
	var schwelle := 0.01
	if _laut_sortiert.size() > HOECHSTENS: _laut_sortiert.sort(); schwelle = _laut_sortiert[-HOECHSTENS]
	var a := laut(); var f := minf(1.0, dt * 1.4)
	for n in UMG:
		var z: float = ziel[n] * a if ziel[n] >= schwelle else 0.0
		var p: AudioStreamPlayer = umg[n]
		if z == 0.0 and not p.playing: ist[n] = 0.0; continue
		var v: float = lerpf(ist[n], z, f); ist[n] = v
		if z == 0.0 and v < 0.004: p.stop(); continue
		if v > 0.003 or z > 0.003:
			p.volume_db = linear_to_db(maxf(0.0002, v))
			if not p.playing:
				if p.stream == null: p.stream = lade(n, true)
				if p.stream: p.play(0.0 if n == "herz" else randf() * p.stream.get_length())
func _musik(dt: float) -> void:
	var m := float(S.d.opt.musik) * 0.75
	if duck_t > 0.0: duck_t -= dt; duck = move_toward(duck, 0.25, dt * 5.0)
	else: duck = move_toward(duck, 1.0, dt * 0.6)
	# Kampf mit Nachlauf
	if kampf: kampf_rest = 5.0
	else: kampf_rest = maxf(0.0, kampf_rest - dt)
	var streit := kampf_rest > 0.0
	kampf_t = kampf_t + dt if streit else 0.0
	var mel: float = 1.0 if streit and (gefahr > 0.5 or kampf_t > 6.0) else 0.0
	_regle_fach(kfach, "kampf", streit, mel, m * duck, dt, 2.0, 0.5)
	# Gebietsmusik: Einleitung ohne Melodie, ein Durchlauf, dann eine Weile nur Umgebung
	phase_t += dt
	var s: AudioStreamSynchronized = _stueck(stueck) if stueck != "" else null
	if ruhen and s and not streit:
		if phase == "an" and phase_t > s.get_sync_stream(0).get_length(): phase = "ruhe"; phase_t = 0.0; ruhe_dauer = randf_range(40.0, 90.0)
		elif phase == "ruhe" and phase_t > ruhe_dauer: _neu_an()
	elif streit or not ruhen: phase = "an"
	if streit: phase_t = 0.0
	var melodie := 1.0 if not ruhen or phase_t > 12.0 else 0.0
	if stueck != "" and fach[fa].n != stueck:
		fa = 1 - fa
	for k in 2:
		var dran: bool = k == fa
		_regle_fach(fach[k], stueck if dran else fach[k].n, dran and not streit and phase == "an", melodie, m * duck, dt, 0.4, 0.2)
func _regle_fach(f: Dictionary, n: String, an: bool, mel: float, m: float, dt: float, auf: float, mel_tempo: float) -> void:
	var p: AudioStreamPlayer = f.p
	if f.n != n: p.stop(); p.stream = _stueck(n); f.n = n; f.v = 0.0; f.mel = 0.0
	f.v = move_toward(f.v, 1.0 if an else 0.0, dt * (auf if an else 0.35))
	if f.v <= 0.0 or m <= 0.001:
		if p.playing: p.stop(); f.mel = 0.0
		return
	if p.stream == null: return
	f.mel = move_toward(f.mel, mel, dt * mel_tempo)
	p.volume_db = linear_to_db(maxf(0.0002, f.v * m))
	(p.stream as AudioStreamSynchronized).set_sync_stream_volume(1, linear_to_db(maxf(0.0001, f.mel)))
	if not p.playing: p.play()
func _zufall(dt: float) -> void:
	_zt -= dt
	if _zt > 0.0: return
	_zt = randf_range(6.0, 20.0)
	if _wo.titel or kampf_rest > 0.0 or stich.playing: return
	var g: String = _wo.gebiet; var schreck: bool = S.d.opt.get("schreck", true)
	var k: String = "kerker" if _wo.kerker else "dorf" if _wo.dorf else g if g in ["D", "S", "F"] else (g if g in ["E", "B"] else "H") + ("tag" if _wo.tag > 0.4 else "nacht")
	var n: String = ZUFALL[k].pick_random()
	if not _wo.kerker and _wo.wasser > 0.4 and randf() < 0.3: n = "frosch" if randf() < 0.7 else "platsch"
	if (_wo.kerker or (g == "D" and not _wo.dorf)) and randf() < 0.07: n = "kichern" if randf() < 0.6 else "atmen"
	if not schreck and n in ["kichern", "atmen", "schritte_hinter"]: n = "knarren"
	if n == "hahn" and _wo.tag < 0.6: n = "lachen_dorf"
	if n == "atmen": spiel(n, 0.45); return
	var o: Vector3 = _wo.pos; var w := randf() * TAU
	o += Vector3(cos(w), 0, sin(w)) * randf_range(10.0, 25.0) + Vector3(0, 2.0, 0)
	if n == "schritte_hinter":
		var kam := get_viewport().get_camera_3d()
		if kam: o = kam.global_position + Vector3(kam.global_basis.z.x, 0, kam.global_basis.z.z).normalized() * 3.0 - Vector3(0, 1.5, 0)
	bei(n, o, 0.5 if n == "schritte_hinter" else randf_range(0.55, 0.9))

# ── Gerätestimme ──
func still() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and ProjectSettings.get_setting("audio/general/text_to_speech"): DisplayServer.tts_stop()
func sprich(t: String, wer: Dictionary) -> void:
	if not S.d.opt.stimme or not ProjectSettings.get_setting("audio/general/text_to_speech") or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): return
	if stimmen.is_empty(): for v in DisplayServer.tts_get_voices(): if str(v.language).begins_with("de"): stimmen.append(v.id)
	if stimmen.is_empty(): return
	DisplayServer.tts_stop(); var q := RegEx.create_from_string("\\*[^*]*\\*").sub(t, "", true)
	if q.strip_edges() != "": DisplayServer.tts_speak(q, stimmen[int(wer.get("seed", 0)) % stimmen.size()], int(80 * laut()), wer.get("hoehe", 1.0), wer.get("tempo", 1.0))
