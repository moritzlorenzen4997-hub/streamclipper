class_name Figur extends Node3D
# Geladenes Modell mit Animation, Waffe, Mimik
static var lager := {}
static var dinge := {}         # Waffen und Werkzeug, einmal geladen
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
var tuch: MeshInstance3D       # Umhang, weht mit dem Tempo
var _tz := 0.0
# Schrittlänge passend zum Weg: natürliches Tempo je Gangart (tools/gang_messen.gd), damit Füße nicht über den Boden rutschen
static var gangarten := {}
var _gang := {}
var _go := Vector3.INF
var _gv := -1.0
var _wunsch := 1.0

# Hub: manche Bewegungen (Knien, Rollen, Ausfallschritt) ragen unter den Fußpunkt; die Tabelle aus tools/hub_messen.gd hebt sie an
static var hube := {}
var _hub := {}
var _koerper: Node3D
var _tuch_da := false
var _vier := false            # Vierbeiner neigen sich mit dem Hang
var _neig := Quaternion.IDENTITY
func hub(dt: float) -> void:
	var y := 0.0
	if _hub.has(akt) and ap.assigned_animation == akt:
		var l: Array = _hub[akt]; var u := clampf(ap.current_animation_position / ap.get_animation(akt).length if ap.is_playing() else 1.0, 0.0, 1.0) * 8.0; var i := mini(7, int(u)); y = lerpf(l[i], l[i + 1], u - i) * 0.01 * _koerper.scale.y
	_koerper.position.y = lerpf(_koerper.position.y, y, 1.0 - exp(-dt * 22.0))
	if not _vier: return
	var o := global_position; var n := Vector3.UP if W.kerker else W.nrm(o.x, o.z); n = global_basis.orthonormalized().inverse() * n; if n.y < 0.5: n = Vector3.UP
	_neig = _neig.slerp(Quaternion(Vector3.UP, n.normalized()), 1.0 - exp(-dt * 9.0)); var g := _koerper.scale; _koerper.basis = Basis(_neig).scaled_local(g)

static func neu(n: String, gr := 1.0) -> Figur:
	var f := Figur.new()
	if not lager.has(n): lager[n] = load("res://assets/" + n + ".gltf")
	var s: Node3D = lager[n].instantiate(); f.add_child(s); s.scale = Vector3.ONE * gr; f._koerper = s; f._vier = n.begins_with("tiere/") and not n.ends_with("huhn"); f._tuch_da = n == "alt/held"
	if hube.is_empty(): hube = JSON.parse_string(FileAccess.get_file_as_string("res://assets/hub.json"))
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
	if gangarten.is_empty(): gangarten = JSON.parse_string(FileAccess.get_file_as_string("res://assets/gang.json"))
	if n != "alt/held": f._gang = gangarten.get("mensch" if f.mensch else n, {}); f.set_meta("gross", gr)
	f._hub = hube.get("mensch" if f.mensch else n, {})
	f._fleck(gr); f.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; f.ap.playback_default_blend_time = 0.18
	return f

# weicher Bodenfleck, wenn echte Schatten ausgeschaltet sind
static var fleckm: StandardMaterial3D
static var fleck_an := false
static var _fleckn := {}
var fleck: MeshInstance3D
func _fleck(gr: float) -> void:
	if fleckm == null:
		var g := Gradient.new(); g.colors = PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0)]); g.offsets = PackedFloat32Array([0, 0.5, 1]); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); t.width = 64; t.height = 64
		fleckm = StandardMaterial3D.new(); fleckm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fleckm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fleckm.albedo_texture = t; fleckm.render_priority = -1
	fleck = MeshInstance3D.new(); if not _fleckn.has(gr): var q := PlaneMesh.new(); q.size = Vector2(1.5, 1.5) * gr; q.material = fleckm; _fleckn[gr] = q
	fleck.mesh = _fleckn[gr]; fleck.cast_shadow = 0; fleck.visible = false; add_child(fleck)

func hat(n: String) -> bool: return ap.has_animation(n)
func spiel(n: String, tempo := 1.0, neu_ := false) -> void:
	if not ap.has_animation(n): return
	if akt == "renn" and n in ["lauf", "lauff"] and _gv > 1.9 * float(get_meta("gross", 1.0)): return
	if akt != n or neu_:
		if neu_ and akt == n: ap.stop(true)
		ap.play(n); akt = n
		if n in SCHLEIFE and not neu_: ap.seek(randf() * ap.current_animation_length, false)
	_wunsch = tempo; if not _gang.has(n) or _gv < 0.0: ap.speed_scale = tempo
func dauer(n: String) -> float: return ap.get_animation(n).length if ap.has_animation(n) else 1.0
func in_zeit(n: String, t: float, h := 0.0) -> void:
	_hieb = {}; spiel(n, dauer(n) / maxf(0.05, t), true)
	var e: Array = STREICH.get(n, []) if mensch else HELDENHIEB.get(n, []); if e.is_empty() or akt != n: return
	# Rhythmus: ausholen, kurz verharren, durchziehen, ausschwingen; bei h (Anteil von t) sitzt der Treffer
	var L := dauer(n); _hieb = {"t": 0.0, "d": t, "h": clampf(h if h > 0.0 else 0.48, 0.2, 0.8), "a": e[0] * L, "m": e[1] * L, "e": e[2] * L}; if e[0] > 0.0: ap.seek(e[0] * L, false)
# Clip: Anfang, Treffer, Ende als Anteil der Aufnahme
const STREICH := {"hieb": [0.05, 0.52, 1.0], "hieb2": [0.05, 0.57, 1.0], "hieb3": [0.05, 0.57, 1.0], "hieb4": [0.08, 0.60, 1.0], "hieb5": [0.05, 0.44, 1.0], "hieb6": [0.10, 0.57, 1.0], "arm1": [0.05, 0.47, 1.0], "arm2": [0.05, 0.43, 1.0], "arm3": [0.0, 0.31, 0.95], "zwei": [0.05, 0.53, 1.0], "zwei2": [0.02, 0.34, 0.62], "zwei3": [0.0, 0.33, 0.95], "zwei4": [0.02, 0.40, 0.95],
	"dolch": [0.20, 0.47, 0.95], "dolch2": [0.15, 0.47, 0.95], "dolch3": [0.20, 0.47, 0.95], "stoss": [0.15, 0.47, 0.95], "wurf": [0.20, 0.50, 0.85], "wurf2": [0.22, 0.48, 0.80]}
const HELDENHIEB := {"hieb": [0.08, 0.46, 0.98], "hieb2": [0.12, 0.42, 0.98], "hieb3": [0.04, 0.33, 0.90], "slam": [0.05, 0.52, 1.0]}
var _hieb := {}
func _rhythmus(dt: float) -> void:
	if ap.assigned_animation != akt or not ap.is_playing(): _hieb = {}; return
	_hieb.t += dt; var q := clampf(_hieb.t / _hieb.d, 0.0, 1.0); var h: float = _hieb.h; var z: float
	if q < h: var u := q / h; z = lerpf(_hieb.a, _hieb.m, 0.74 * sin(minf(1.0, u / 0.62) * PI * 0.5) if u < 0.72 else 0.74 + 0.26 * pow((u - 0.72) / 0.28, 1.6))
	else: var u := (q - h) / (1.0 - h); z = lerpf(_hieb.m, _hieb.e, 0.22 * sqrt(u / 0.25) if u < 0.25 else 0.22 + 0.78 * smoothstep(0.0, 1.0, (u - 0.25) / 0.75))
	ap.speed_scale = maxf(0.02, (z - ap.current_animation_position) / maxf(dt, 0.001)); if q >= 1.0: _hieb = {}

# Umhang mit eigenen Knochen: oben liegt er am Rücken, ab der Hüfte hängt er lotrecht und schwingt träge nach
var _tk := []
var _tq := [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _tv := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
func _tuch(dt: float) -> void:
	if _tk.is_empty(): _tk = [sk.find_bone("k1"), sk.find_bone("k2"), sk.find_bone("k3")]; for i in 3: _tq[i] = global_basis.get_rotation_quaternion()
	var fb := global_basis.orthonormalized(); var brust := fb * sk.get_bone_global_pose(sk.get_bone_parent(_tk[0])).basis.orthonormalized(); var becken := fb * sk.get_bone_global_pose(sk.get_bone_parent(sk.get_bone_parent(sk.get_bone_parent(_tk[0])))).basis.orthonormalized()
	var vb := brust.z; var vh := becken.z; var v := Vector3(vb.x + vh.x, 0, vb.z + vh.z); v = v.normalized() if v.length() > 0.1 else fb.z; var lot := Basis(Vector3.UP.cross(v), Vector3.UP, v)
	# nach vorn gebeugt liegt der Stoff auf dem Rücken, nach hinten gelehnt fällt er frei
	var vor := asin(clampf(brust.y.dot(v), -1.0, 1.0)); var seit := asin(clampf(brust.y.dot(lot.x), -1.0, 1.0)); var n := maxi(1, ceili(dt / 0.02)); var e := minf(dt, 0.1) / n
	for i in 3:
		var g: float = [0.62, 0.16, 0.04][i] if vor > 0.0 else 0.0; var ziel := (lot * Basis(Vector3.RIGHT, vor * g + 0.03) * Basis(Vector3.BACK, -seit * [0.5, 0.15, 0.0][i])).get_rotation_quaternion(); var kf: float = [260.0, 120.0, 80.0][i]
		for j in n:
			var d: Quaternion = ziel * _tq[i].inverse(); if d.w < 0.0: d = -d
			var w := Vector3(d.x, d.y, d.z) * 2.0; if w.length() > 1.2: w = w.normalized() * 1.2
			_tv[i] += (w * kf - _tv[i] * sqrt(kf) * 1.25) * e; var l: float = _tv[i].length(); if l > 0.0001: _tq[i] = (Quaternion(_tv[i] / l, l * e) * _tq[i]).normalized()
	var el := brust.get_rotation_quaternion()
	for i in 3: sk.set_bone_pose_rotation(_tk[i], el.inverse() * _tq[i]); el = _tq[i]

# gedämpfte Feder für Treffer: x = nach vorn/hinten, y = zur Seite (aus Sicht der Figur)
var _ruck := Vector2.ZERO
var _rv := Vector2.ZERO
var _rk: Array = []          # [Knochen, unveränderte Drehung]
func ruck(richtung: Vector3, kraft: float) -> void:
	var l := global_basis.orthonormalized().inverse() * richtung; _rv += Vector2(l.z, l.x) * 5.5 * kraft; _rv = _rv.limit_length(14.0)
# passende Trefferaufnahme: r = Richtung, in die der Schlag treibt
func treffclip(r: Vector3) -> String:
	if not mensch: return "treffer"
	var l := global_basis.orthonormalized().inverse() * r; return "treffer_l" if l.x > 0.75 else "treffer_r" if l.x < -0.75 else "treffer_v" if l.z > 0.0 else "treffer"
func ruhe() -> void:
	_ruck = Vector2.ZERO; _rv = Vector2.ZERO; rotation.x = 0.0; rotation.z = 0.0
	for k in _rk: sk.set_bone_pose_rotation(k[0], k[1])
	_rk.clear()
static var _biegsam := ["spine1", "chest", "neck"]
func _feder(dt: float) -> void:
	var n := maxi(1, ceili(dt / 0.02)); var e := minf(dt, 0.12) / n
	for i in n: _rv += (-_ruck * 170.0 - _rv * 15.0) * e; _ruck += _rv * e
	if _ruck.length_squared() + _rv.length_squared() < 0.0004: _ruck = Vector2.ZERO; _rv = Vector2.ZERO; rotation.x = 0.0; rotation.z = 0.0; return
	if not mensch: rotation.x = _ruck.x * 0.35; rotation.z = -_ruck.y * 0.45; return
	var a := Vector3(_ruck.x, 0, -_ruck.y); var l := a.length(); if l < 0.002: return
	a /= l; var s := sk.global_basis.orthonormalized().inverse() * (global_basis.orthonormalized() * a)
	for i in 3:
		var k := sk.find_bone(_biegsam[i]); if k < 0: continue
		var q := sk.get_bone_pose_rotation(k); _rk.append([k, q]); var ax := (sk.get_bone_global_pose(k).basis.orthonormalized().inverse() * s).normalized(); sk.set_bone_pose_rotation(k, q * Quaternion(ax, l * [0.45, 0.4, -0.25][i]))

# Kamera einmal je Bild merken: was nicht im Bild ist, wird nur selten bewegt
static var _kb := -1
static var _kp := Vector3.ZERO
static var _kv := Vector3.FORWARD
func _im_bild() -> bool:
	var b := Engine.get_process_frames()
	if b != _kb: _kb = b; var c := get_viewport().get_camera_3d(); if c: _kp = c.global_position; _kv = -c.global_basis.z
	var r := global_position - _kp; var l := r.length(); return l < 6.0 or r.dot(_kv) > l * 0.42

func schritt(dt: float, d := 0.0) -> void:
	# entfernte und nicht sichtbare Figuren seltener bewegen
	_acc += dt; var takt := 0.0 if d < 16.0 else 0.05 if d < 32.0 else 0.11 if d < 60.0 else 0.25
	if takt < 0.25 and d > 0.0 and _acc < 0.25 and not _im_bild(): return
	if _acc < takt: return
	if tuch and is_instance_valid(tuch) and d < 45.0: _tz = lerpf(_tz, -clampf(_gv * 0.11, 0.0, 0.62), 1.0 - exp(-_acc * 5.0)); tuch.set_instance_shader_parameter("zug", Color(sin(Time.get_ticks_msec() * 0.0013 + get_instance_id() % 7) * 0.03, 0, _tz, 1))
	if not _rk.is_empty():
		for k in _rk: sk.set_bone_pose_rotation(k[0], k[1])
		_rk.clear()
	if _gang.has(akt):
		var o := global_position; var v := Vector2(o.x - _go.x, o.z - _go.z).length() / _acc; _go = o
		if v < 9.0:
			_gv = v if _gv < 0.0 else lerpf(_gv, v, 1.0 - exp(-_acc * 9.0)); var gr: float = get_meta("gross", 1.0)
			# Menschen traben nur bis 2,2 m/s, darüber rennen sie
			if mensch and akt in ["lauf", "lauff"] and _gv > 2.4 * gr and ap.has_animation("renn"): ap.play("renn"); akt = "renn"
			ap.speed_scale = clampf(_gv / (float(_gang[akt]) * gr), 0.45, 1.75)
	else: _go = global_position; _gv = -1.0
	if not _hieb.is_empty(): _rhythmus(_acc)
	ap.advance(_acc); if d > 0.0 and d < 17.0 and _gv > 0.4: _tritte()
	hub(_acc); if _tuch_da: _tuch(_acc)
	if _rv != Vector2.ZERO or _ruck != Vector2.ZERO: _feder(_acc)
	fleck.visible = fleck_an and not has_meta("gm") and d < 45.0
	if fleck.visible: var o := fleck.get_parent_node_3d().global_position; fleck.global_position = Vector3(o.x, W.H(o.x, o.z) + 0.06, o.z); var n := Vector3.UP if W.kerker else W.nrm(o.x, o.z); fleck.global_basis = Basis(Quaternion(Vector3.UP, n))
	if kopf and d < 14.0:
		_blink -= _acc; if _blink < -0.13: _blink = randf_range(1.6, 5.0)
		kopf.set_blend_shape_value(1, sin(clampf(-_blink / 0.13, 0, 1) * PI)); var t := Time.get_ticks_msec() * 0.001
		kopf.set_blend_shape_value(0, move_toward(kopf.get_blend_shape_value(0), maxf(0.0, sin(t * 17.0) * 0.5 + sin(t * 27.0 + 1.0) * 0.4 + 0.25) if redet else 0.0, _acc * 12.0))
	_acc = 0.0

var _fk := []; var _fy := []; var _fu := [true, true]
func _tritte() -> void:
	if _fk.is_empty():
		for p in [["foot_L", "foot_R"], ["b13", "b16"]]: if sk.find_bone(p[0]) >= 0: _fk = [sk.find_bone(p[0]), sk.find_bone(p[1])]; break
		if _fk.is_empty(): _fk = [-1]
	if _fk[0] < 0: _huf(); return
	for i in 2:
		var o := sk.get_bone_global_pose(_fk[i]).origin; var g := sk.get_bone_global_pose(_fk[1 - i]).origin; var tief := o.y < g.y - 0.03
		if tief and not _fu[i]: var p := sk.global_transform * o; Ton.schritt(Ton.untergrund(p), _gv > 2.6, p, clampf(float(get_meta("gross", 1.0)), 0.8, 2.2))
		if tief: _fu[i] = true
		elif o.y > g.y + 0.03: _fu[i] = false
var _hu := 0.0
func _huf() -> void:      # Tiere: leise nach Weg
	_hu += _gv * 0.016; if _hu > 0.55 * maxf(0.7, float(get_meta("gross", 1.0))): _hu = 0.0; if _gv > 1.2: Ton.schritt(Ton.untergrund(global_position), false, global_position, 0.7)
static func ding(modell: String) -> Mesh:
	if not dinge.has(modell): var s: Node = load("res://assets/dinge/" + modell + ".gltf").instantiate(); dinge[modell] = s.find_children("*", "MeshInstance3D", true, false)[0].mesh; s.free()
	return dinge[modell]
func gib(modell: String, knochen := "weapon_R", dreh := Vector3.ZERO, lage := Vector3.ZERO, gr := 1.0) -> MeshInstance3D:
	var b := BoneAttachment3D.new(); b.bone_name = knochen; sk.add_child(b); 
	var m := MeshInstance3D.new(); m.mesh = ding(modell); b.add_child(m); m.rotation = dreh; m.position = lage; m.scale = Vector3.ONE * gr; m.set_meta("halter", b); return m

func schatten(an: bool) -> void: for m in netze: m.cast_shadow = 1 if an else 0
var _nurs := false
func schatten_nur(an: bool) -> void:
	if an == _nurs or has_meta("gm"): return
	_nurs = an
	for m in sk.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = 3 if an else 1
func geist(farbe := Color(0.45, 0.72, 1.0)) -> void:
	var gm := ShaderMaterial.new(); gm.shader = load("res://shader/geist.gdshader"); gm.set_shader_parameter("farbe", farbe); geistmat = gm
	for m in netze: m.material_override = gm; m.cast_shadow = 0
	set_meta("gm", gm)
func geist_a(a: float) -> void: if has_meta("gm"): get_meta("gm").set_shader_parameter("staerke", a)
static var _treff: StandardMaterial3D
func blitz(an: bool) -> void:
	if an and _treff == null: _treff = StandardMaterial3D.new(); _treff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _treff.albedo_color = Color(1, 0.85, 0.8, 0.5); _treff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for m in netze: m.material_overlay = _treff if an else null
