extends Node
# Klänge, Musik, Umgebung und Gerätestimme
var pool: Array[AudioStreamPlayer] = []
var raum: Array[AudioStreamPlayer3D] = []
var strom := {}
var musik: Array[AudioStreamPlayer] = []
var umg := {}
var jetzt := ""
var stimmen := []
var i := 0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in 10: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for k in 10: var p := AudioStreamPlayer3D.new(); p.unit_size = 7; p.max_distance = 60; add_child(p); raum.append(p)
	for k in 2: var p := AudioStreamPlayer.new(); p.volume_db = -60; add_child(p); musik.append(p)
	for n in ["wind", "regen", "feuer", "voegel", "grillen", "hoehle"]: var p := AudioStreamPlayer.new(); p.stream = lade(n, true); p.volume_db = -70; add_child(p); umg[n] = p
func lade(n: String, schleife := false) -> AudioStream:
	if not strom.has(n): strom[n] = load("res://assets/ton/" + n + ".ogg")
	if schleife: strom[n].loop = true
	return strom[n]
func laut() -> float: return float(S.d.opt.ton)
func spiel(n: String, v := 1.0, tonh := 0.0) -> void:
	var p := pool[i % 10]; i += 1; p.stream = lade(n); p.volume_db = linear_to_db(maxf(0.0001, v * 0.7 * laut())); p.pitch_scale = 1.0 + tonh + randf_range(-0.05, 0.05); p.play()
func bei(n: String, o: Vector3, v := 1.0, tonh := 0.0) -> void:
	var p := raum[i % 10]; i += 1; p.stream = lade(n); p.global_position = o; p.volume_db = linear_to_db(maxf(0.0001, v * laut())); p.pitch_scale = 1.0 + tonh + randf_range(-0.06, 0.06); p.play()
func lied(n: String) -> void:
	if n == jetzt: return
	jetzt = n; musik.reverse(); musik[0].stream = lade(n, true); musik[0].volume_db = -60; musik[0].play()
func pegel(z: Dictionary, dt: float) -> void:
	for n in umg:
		var p: AudioStreamPlayer = umg[n]; var v: float = float(z.get(n, 0.0)) * laut(); var a := lerpf(db_to_linear(p.volume_db), v, minf(1.0, dt * 1.5)); p.volume_db = linear_to_db(maxf(0.0002, a))
		if a > 0.004 and not p.playing: p.play()
		elif a <= 0.001 and p.playing: p.stop()
	var m := float(S.d.opt.musik) * 0.75
	for k in 2: var a := move_toward(db_to_linear(musik[k].volume_db), m if k == 0 else 0.0, dt * 0.4); musik[k].volume_db = linear_to_db(maxf(0.0002, a)); if k == 1 and a < 0.002: musik[k].stop()
func still() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and ProjectSettings.get_setting("audio/general/text_to_speech"): DisplayServer.tts_stop()
func sprich(t: String, wer: Dictionary) -> void:
	if not S.d.opt.stimme or not ProjectSettings.get_setting("audio/general/text_to_speech") or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): return
	if stimmen.is_empty(): for v in DisplayServer.tts_get_voices(): if str(v.language).begins_with("de"): stimmen.append(v.id)
	if stimmen.is_empty(): return
	DisplayServer.tts_stop(); var q := RegEx.create_from_string("\\*[^*]*\\*").sub(t, "", true)
	if q.strip_edges() != "": DisplayServer.tts_speak(q, stimmen[int(wer.get("seed", 0)) % stimmen.size()], int(80 * laut()), wer.get("hoehe", 1.0), wer.get("tempo", 1.0))
