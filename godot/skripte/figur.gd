class_name Figur extends Node3D
# Geladenes Modell mit Animation, Waffe, Mimik
static var lager := {}
static var bib: AnimationLibrary
static var geistmat: ShaderMaterial
const SCHLEIFE := ["steh", "steh2", "steh3", "stehf", "stehf2", "geh", "gehf", "lauf", "lauff", "renn", "bau", "bet", "heil", "holz", "erz", "ernte", "saat", "beeren", "obst", "schlachten", "traghk", "tragkorn", "trag", "gehaxt", "gehhacke", "stehhacke", "stehaxt", "kampf", "kampfgeh", "kampflauf", "wache", "wachgeh", "angel", "jubel", "flug", "gleit", "rede", "bogen"]
var ap: AnimationPlayer
var sk: Skeleton3D
var netze: Array[MeshInstance3D] = []
var kopf: MeshInstance3D
var akt := ""
var fern := 0.0
var _acc := 0.0
var _blink := 2.0
var redet := false
var hand: BoneAttachment3D
var mensch := false

static func neu(n: String, gr := 1.0) -> Figur:
	var f := Figur.new()
	if not lager.has(n): lager[n] = load("res://assets/" + n + ".gltf")
	var s: Node3D = lager[n].instantiate(); f.add_child(s); s.scale = Vector3.ONE * gr
	f.sk = s.find_children("*", "Skeleton3D", true, false)[0]; f.ap = s.get_node_or_null("AnimationPlayer")
	for m in s.find_children("*", "MeshInstance3D", true, false):
		f.netze.append(m); m.extra_cull_margin = 1.5
		if m.name == "Kopf": f.kopf = m
	if f.ap == null:
		f.mensch = true; f.ap = AnimationPlayer.new(); s.add_child(f.ap)
		if bib == null:
			var a: Node = load("res://assets/menschen/anim.gltf").instantiate(); bib = a.get_node("AnimationPlayer").get_animation_library(""); a.free()
			for k in SCHLEIFE: if bib.has_animation(k): bib.get_animation(k).loop_mode = Animation.LOOP_LINEAR
		f.ap.add_animation_library("", bib)
	else: for k in f.ap.get_animation_list(): if k in SCHLEIFE: f.ap.get_animation(k).loop_mode = Animation.LOOP_LINEAR
	f.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; f.ap.playback_default_blend_time = 0.18
	return f

func hat(n: String) -> bool: return ap.has_animation(n)
func spiel(n: String, tempo := 1.0, neu_ := false) -> void:
	if not ap.has_animation(n): return
	if akt != n or neu_:
		if neu_ and akt == n: ap.stop(true)
		ap.play(n); akt = n
		if n in SCHLEIFE and not neu_: ap.seek(randf() * ap.current_animation_length, false)
	ap.speed_scale = tempo
func dauer(n: String) -> float: return ap.get_animation(n).length if ap.has_animation(n) else 1.0
func in_zeit(n: String, t: float) -> void: spiel(n, dauer(n) / maxf(0.05, t), true)

func schritt(dt: float, d := 0.0) -> void:
	# entfernte Figuren seltener bewegen
	_acc += dt; var takt := 0.0 if d < 16.0 else 0.05 if d < 32.0 else 0.11 if d < 60.0 else 0.25
	if _acc < takt: return
	ap.advance(_acc)
	if kopf and d < 14.0:
		_blink -= _acc; if _blink < -0.13: _blink = randf_range(1.6, 5.0)
		kopf.set_blend_shape_value(1, sin(clampf(-_blink / 0.13, 0, 1) * PI)); var t := Time.get_ticks_msec() * 0.001
		kopf.set_blend_shape_value(0, move_toward(kopf.get_blend_shape_value(0), maxf(0.0, sin(t * 17.0) * 0.5 + sin(t * 27.0 + 1.0) * 0.4 + 0.25) if redet else 0.0, _acc * 12.0))
	_acc = 0.0

func gib(modell: String, knochen := "weapon_R", dreh := Vector3.ZERO, lage := Vector3.ZERO, gr := 1.0) -> MeshInstance3D:
	var b := BoneAttachment3D.new(); b.bone_name = knochen; sk.add_child(b); var s: Node = load("res://assets/dinge/" + modell + ".gltf").instantiate(); var m := MeshInstance3D.new(); m.mesh = s.find_children("*", "MeshInstance3D", true, false)[0].mesh; s.free(); b.add_child(m); m.rotation = dreh; m.position = lage; m.scale = Vector3.ONE * gr; m.set_meta("halter", b); return m

func schatten(an: bool) -> void: for m in netze: m.cast_shadow = 1 if an else 0
func geist(farbe := Color(0.45, 0.72, 1.0)) -> void:
	var gm := ShaderMaterial.new(); gm.shader = load("res://shader/geist.gdshader"); gm.set_shader_parameter("farbe", farbe); geistmat = gm
	for m in netze: m.material_override = gm; m.cast_shadow = 0
	set_meta("gm", gm)
func geist_a(a: float) -> void: if has_meta("gm"): get_meta("gm").set_shader_parameter("staerke", a)
var _treff: StandardMaterial3D
func blitz(an: bool) -> void:
	if an and _treff == null: _treff = StandardMaterial3D.new(); _treff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _treff.albedo_color = Color(1, 0.85, 0.8, 0.5); _treff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for m in netze: m.material_overlay = _treff if an else null
