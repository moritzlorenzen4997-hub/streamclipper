class_name Tod extends Node3D
# Sterben: Sturz, Wucht, Bruchstücke, Auflösen. Ein Tod hängt an seinem Wesen und treibt dessen Figur.
# Boss-Tode melden sich über Tod.boss_ruf(wesen, dauer), z. B. für die Zeitlupe.
const HOECHSTENS := 8
const LIEGEN := 12.0
# Aufnahme -> Richtung, in die sie aus Sicht der Figur fällt
const RICHTUNG := {"tod": PI, "tod2": PI, "tod3": 0.0, "tod4": PI / 2, "tod5": -PI / 2, "tod6": 2.6, "tod7": PI, "schleuder": PI, "schleuder2": 0.0}
const KLANG := ["fall", "fall_schwer", "knochen", "stein_zerfall", "pflanze_tod", "schrei_m", "schrei_f", "hieb_fleisch"]
static var leichen: Array = []
static var boss_ruf := Callable()
static var _mats := {}
static var _szenen := {}
static var _teile := {}
static var _da := {}
static var _letzte := {}
static var _blutq: PlaneMesh
static var _flockq: QuadMesh
static var _flockk: Curve

class Stueck:
	var p: Vector3; var q: Quaternion; var v: Vector3; var w: Vector3; var hb: Vector3
	var ab := 0.0; var los := false; var ruht := false; var gelenk := 0; var mitte: Vector3; var schwer := false; var n: Node3D; var vers: Transform3D; var klang := ""; var auf := 0; var k: Koerper = null

var h
var wer: Node3D
var fig: Figur
var art := "mensch"
var t := 0.0
var weg := 0.0
var ende := LIEGEN
var boss := false
var gr := 1.0
var wucht := 0.0
var r := Vector3.FORWARD      # Richtung des Treffers (waagrecht)
var v := Vector3.ZERO
var yaw := 0.0
var dreh := 0.0
var hb := -1                  # Beckenknochen
var S0: Transform3D           # Skelett -> Figur
var pe := Vector3.ZERO
var pe0 := 1.0
var vy := 0.0
var unten := false
var ruhig := false
var blut: MeshInstance3D
var blut_t := -1.0
var stuecke: Array = []       # Bruchstücke, je ein Knochen von tsk
var zeug: Array = []          # Waffen, Schilde, Helme
var tsk: Skeleton3D
var tnetz: MeshInstance3D
var netze: Array = []
var gefaerbt := false
var flocken: CPUParticles3D
var hoehe := 0.0
var steig := 0.0
var flugt := 0.0
var _folge := ""
var _nk := 0
var _lang := 0.0
var _offy := 0.0
var _n := Vector3.UP

# o: art (mensch, held, tier, knochen, stein, ranke, asche), yaw, von, wucht, tempo, boss, frau, gr, hoch, liegen
static func neu(haupt, w: Node3D, f: Figur, o: Dictionary) -> Tod:
	var s := Tod.new(); s.h = haupt; s.wer = w; s.fig = f; s.art = o.get("art", "mensch"); s.yaw = o.get("yaw", f.rotation.y); s.boss = o.get("boss", false); s.gr = o.get("gr", 1.0); s.wucht = clampf(o.get("wucht", 0.0), 0.0, 1.5); s.ende = o.get("liegen", LIEGEN) + (4.0 if s.boss else 0.0); s.hoehe = o.get("hoch", 1.8)
	var von: Vector3 = o.get("von", w.position); s.r = Vector3(w.position.x - von.x, 0, w.position.z - von.z); s.r = s.r.normalized() if s.r.length() > 0.05 else -Vector3(sin(s.yaw), 0, cos(s.yaw))
	s.top_level = true; w.add_child(s); s.global_transform = Transform3D(Basis(), w.global_position); f.ruhe(); s._beginn(o)
	leichen = leichen.filter(func(x): return is_instance_valid(x)); leichen.append(s)
	var zu := leichen.size() - HOECHSTENS
	for x in leichen:
		if zu <= 0: break
		if x != s and x.art != "held": x.ende = minf(x.ende, maxf(x.t, 4.5)); zu -= 1
	if s.boss and boss_ruf.is_valid(): boss_ruf.call(w, 2.2)
	return s

static func klang(n: String, p: Vector3, l := 1.0, ersatz := "", tonh := 0.0) -> void:
	if not _da.has(n): _da[n] = Ton.MEHR.has(n) or ResourceLoader.exists("res://assets/ton/" + n + ".ogg")
	if _da[n]: Ton.bei(n, p, l, tonh)
	elif ersatz != "": Ton.bei(ersatz, p, l * 0.6, tonh)

func _wahl(l: Array) -> String:
	l = l.filter(func(x): return fig.hat(x)); if l.is_empty(): return "tod"
	var k := art; var a: Array = l.filter(func(x): return x != _letzte.get(k, "")) if l.size() > 1 else l
	var n: String = a[randi() % a.size()]; _letzte[k] = n; return n

func _beginn(o: Dictionary) -> void:
	S0 = fig.global_transform.affine_inverse() * fig.sk.global_transform; hb = maxi(0, fig.sk.find_bone("hip" if fig.mensch else "b0")); netze = fig.netze.duplicate(); fig.fleck.visible = false
	var lokal := wrapf(atan2(r.x, r.z) - yaw, -PI, PI)
	match art:
		"mensch", "held":
			var c: String
			if wucht >= 0.8: c = _wahl(["schleuder", "schleuder2"] if art == "mensch" else ["schleuder"])
			elif boss: c = "tod2"; _folge = "todboss"
			elif absf(lokal) > 2.25: c = _wahl(["tod7", "tod7", "tod"] if wucht > 0.35 else ["tod", "tod2", "tod6"])
			elif absf(lokal) < 0.8: c = _wahl(["tod3"] if wucht > 0.35 else ["tod3", "tod3", "tod6"])
			else: c = _wahl(["tod4" if lokal > 0 else "tod5", "tod4" if lokal > 0 else "tod5", "tod6"]) if art == "mensch" else _wahl(["tod3" if absf(lokal) < 1.5 else "tod", "tod2"])
			dreh = wrapf(lokal - RICHTUNG.get(c, PI), -PI, PI) * (1.0 if wucht >= 0.8 else 0.7); if c in ["tod2", "tod6"]: dreh = clampf(dreh, -0.6, 0.6)
			fig.spiel(c, 0.72 if boss else randf_range(0.94, 1.06), true); _lang = fig.dauer(c); v = r * (1.0 + 2.2 * minf(wucht, 0.7)) * (0.3 if c in ["tod2", "tod6"] else 1.0)
			pe = _becken(); pe0 = pe.y; _umsetzen(); _waffen(0.12 if wucht > 0.3 else 0.3); klang("schrei_f" if o.get("frau", false) else "schrei_m", wer.global_position, 0.8, "", -0.18 if boss else 0.0); klang("hieb_fleisch", wer.global_position, 0.8)
		"tier":
			var c := _wahl(["tod", "tod2"]); _lang = fig.dauer(c); fig.spiel(c, 0.6 if boss else 1.0, true)
			var vor := Vector3(sin(yaw), 0, cos(yaw)); v = vor * minf(6.5, o.get("tempo", 0.0)) * 0.85 + r * (1.2 + 3.5 * wucht); klang("hieb_fleisch", wer.global_position, 0.7)
			if wucht >= 0.8: steig = clampf(6.2 - hoehe * 1.5, 2.6, 5.4); flugt = steig * 2.0 / 11.0; v = r * 4.5; fig.ap.speed_scale = clampf(_lang / (flugt * 1.05), 0.8, 2.5)
		"ranke": fig.spiel("tod", 0.38 if boss else 0.62, true); _lang = fig.dauer("tod"); _faerbe(); klang("pflanze_tod", wer.global_position, 1.1, "", -0.25 if boss else 0.0)
		"asche": fig.spiel("tod", 0.4 if boss else 0.7, true); _lang = fig.dauer("tod"); _faerbe(); ende = 2.0 if boss else 1.1; _setz("kante", Color(0.45, 0.62, 1.0, 1.0)); _setz("hoch", hoehe * 0.9); klang("ghost", wer.global_position, 0.9, "ghost", -0.2); _flock(Color(0.55, 0.72, 1.0))
		"knochen", "stein": _zerlege(o.get("modell", "alt/skelett"))

# ── Hilfen ──
func _becken() -> Vector3: return S0 * fig.sk.get_bone_global_pose(hb).origin
func _setz(n: String, w) -> void: for m in netze: if is_instance_valid(m): m.set_instance_shader_parameter(n, w)
static func stoff(q: Material) -> ShaderMaterial:
	if q is ShaderMaterial: return q
	if _mats.has(q): return _mats[q]
	var m := ShaderMaterial.new(); m.shader = load("res://shader/aufloesen.gdshader"); var b := q as BaseMaterial3D
	if b:
		m.set_shader_parameter("farbe", b.albedo_color); m.set_shader_parameter("vfarbe", 1.0 if b.vertex_color_use_as_albedo else 0.0); m.set_shader_parameter("metall", b.metallic); m.set_shader_parameter("rauh", b.roughness); m.set_shader_parameter("schnitt", b.alpha_scissor_threshold if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.0)
		if b.albedo_texture: m.set_shader_parameter("bild", b.albedo_texture)
		if b.normal_enabled and b.normal_texture: m.set_shader_parameter("relief", b.normal_texture); m.set_shader_parameter("tiefe", b.normal_scale)
		if b.roughness_texture: m.set_shader_parameter("orm", b.roughness_texture)
		if b.emission_enabled: m.set_shader_parameter("leucht", b.emission); m.set_shader_parameter("leuchtk", b.emission_energy_multiplier)
	_mats[q] = m; return m
func _faerbe() -> void:
	if gefaerbt: return
	gefaerbt = true
	for m: MeshInstance3D in netze:
		if not is_instance_valid(m) or m.mesh == null or m.material_override: continue
		m.material_overlay = null
		for i in m.mesh.get_surface_count():
			var q := m.get_active_material(i); if q: m.set_surface_override_material(i, stoff(q))
func _flock(f: Color) -> void:
	_flockmesh(); flocken = CPUParticles3D.new(); flocken.mesh = _flockq; flocken.amount = 46 if boss else 30; flocken.lifetime = 2.2; flocken.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; flocken.emission_box_extents = Vector3(0.35, 0.5, 0.35) * gr; flocken.direction = Vector3.UP; flocken.spread = 25; flocken.gravity = Vector3(0.25, 0.9, 0.1); flocken.initial_velocity_min = 0.2; flocken.initial_velocity_max = 0.9; flocken.scale_amount_min = 0.4; flocken.scale_amount_max = 1.5; flocken.scale_amount_curve = _flockk; flocken.color = f; flocken.cast_shadow = 0; flocken.emitting = false; add_child(flocken); flocken.position.y = 0.8 * gr
static func _flockmesh() -> void:
	if _flockq: return
	_flockq = QuadMesh.new(); _flockq.size = Vector2(0.07, 0.07); var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0, 0.4, 1]); var b := GradientTexture2D.new(); b.gradient = g; b.fill = GradientTexture2D.FILL_RADIAL; b.fill_from = Vector2(0.5, 0.5); b.fill_to = Vector2(0.5, 0.0); b.width = 32; b.height = 32
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.vertex_color_use_as_albedo = true; m.albedo_texture = b; _flockq.material = m; _flockk = Curve.new(); _flockk.add_point(Vector2(0, 0.3)); _flockk.add_point(Vector2(0.25, 1)); _flockk.add_point(Vector2(1, 0))
static func _blutmesh() -> PlaneMesh:
	if _blutq == null: _blutq = PlaneMesh.new(); _blutq.size = Vector2(2, 2); var m := ShaderMaterial.new(); m.shader = load("res://shader/blut.gdshader"); m.render_priority = -1; _blutq.material = m
	return _blutq
func _lache(p: Vector3, g: float) -> void:
	if blut: return
	blut = MeshInstance3D.new(); blut.mesh = _blutmesh(); blut.cast_shadow = 0; add_child(blut); blut_t = 0.0; var n := Vector3.UP if W.kerker else W.nrm(p.x, p.z); blut.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)).scaled(Vector3.ONE * g), Vector3(p.x, W.H(p.x, p.z), p.z) + n * 0.045); blut.set_instance_shader_parameter("saat", randf() * TAU); blut.set_instance_shader_parameter("gross", 0.0)
func _aufschlag(stark: bool) -> void:
	var p := wer.global_position; klang("fall_schwer" if stark else "fall", p, 1.0 if stark else 0.8, "roll", -0.15 if gr > 1.1 else 0.0); h.fx("staub", p + Vector3(0, 0.12, 0))
	if stark: var d: float = p.distance_to(h.held.position); h.held.wackel = maxf(h.held.wackel, clampf(0.45 - d * 0.03, 0.0, 0.4))

# ── Takt ──
func schritt(dt: float) -> void:
	t += dt
	if ruhig and t < ende: return
	match art:
		"mensch", "held": _mensch(dt)
		"tier": _tier(dt)
		"ranke": _ranke(dt)
		"asche": _asche(dt)
		_: _bruch(dt)
	for s in zeug: _stueck(s, dt); _lege(s)
	if blut_t >= 0.0: blut_t += dt; blut.set_instance_shader_parameter("gross", 1.0 - exp(-blut_t * 0.8)); if weg > 0.0: blut.set_instance_shader_parameter("deck", 1.0 - weg)
	if t >= ende and art not in ["held", "asche"]:
		if weg == 0.0: _faerbe(); _setz("glut", 0.0); for m in netze: if is_instance_valid(m): m.cast_shadow = 0
		weg = minf(1.0, weg + dt / 1.8); _setz("weg", weg)
	elif t > 6.5 and _still(): ruhig = blut_t < 0.0 or blut_t > 6.0
func _still() -> bool:
	if v.length_squared() > 0.001: return false
	for s in stuecke + zeug: if not s.ruht: return false
	return t > _lang * 2.8 + 0.5
func fertig() -> bool: return weg >= 1.0
# Figur wieder freigeben (Held steht auf)
func loesen() -> void:
	fig.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO); fig.akt = ""; fig.ap.speed_scale = 1.0; leichen.erase(self); queue_free()

func _umsetzen() -> void:
	# Bezugspunkt unter das Becken legen, ohne dass sich im Bild etwas bewegt
	var g := fig.global_transform * pe; wer.position.x = g.x; wer.position.z = g.z; wer.position.y = W.H(g.x, g.z)
func _boden(dt: float, liegt: float) -> void:
	# Lage des Leibes: Drehung, Hangneigung, Becken über dem Bezugspunkt
	var p := wer.position
	if not W.kerker and liegt > 0.0 and (v.length_squared() > 0.0001 or t < 3.0):
		var a := 0.62 * gr; var x0 := W.H(p.x - a, p.z); var x1 := W.H(p.x + a, p.z); var z0 := W.H(p.x, p.z - a); var z1 := W.H(p.x, p.z + a); _n = Vector3(x0 - x1, 2.0 * a, z0 - z1).normalized(); _offy = clampf((x0 + x1 + z0 + z1) * 0.25 - p.y, -0.08, 0.12) * 0.7
	var b := Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, _n), liegt)) * Basis(Vector3.UP, yaw); fig.transform = Transform3D(b, Vector3(0, _offy * liegt, 0) - b * Vector3(pe.x, 0, pe.z))
func _rutsch(dt: float, zus := Vector3.ZERO) -> void:
	var d := v * dt + zus; d.y = 0
	if d.length_squared() > 1e-8: wer.position = W.geh(wer.position, d, 0.25)
	v = v.move_toward(Vector3.ZERO, dt * (7.0 if unten else 3.0))
func _mensch(dt: float) -> void:
	if weg > 0.0 or (unten and _folge == "" and dreh == 0.0 and v == Vector3.ZERO and not fig.ap.is_playing()): return
	fig.ap.advance(dt); fig.hub(dt); if _folge != "" and fig.ap.current_animation_position > 1.12: fig.spiel(_folge, 0.85); _folge = ""; _lang += 1.6; pe = _becken(); dt = 0.0
	if dreh != 0.0: var q := dreh * minf(1.0, dt * 7.0); yaw += q; dreh -= q; if absf(dreh) < 0.01: dreh = 0.0
	var p := _becken(); var d := Basis(Vector3.UP, yaw) * (p - pe); var fall := (p.y - pe.y) / maxf(dt, 0.001) if dt > 0.0 else 0.0; pe = p; _rutsch(dt, d)
	_boden(dt, smoothstep(0.72, 0.28, p.y / pe0) if p.y < pe0 else 0.0)
	if not unten and p.y < 0.34 * gr and fall > -1.2: unten = true; _aufschlag(wucht >= 0.35 or boss); _lache(wer.position + r * 0.1, randf_range(0.5, 0.75) * gr)
	vy = fall if dt > 0.0 else vy
	if not unten and t > 2.4: unten = true; _lache(wer.position, 0.6 * gr)
func _tier(dt: float) -> void:
	if weg > 0.0 or (unten and v == Vector3.ZERO and t > flugt + 0.6 and not fig.ap.is_playing()): return
	fig.ap.advance(dt); fig.hub(dt); var f := clampf(fig.ap.current_animation_position / _lang, 0.0, 1.0) if fig.ap.is_playing() else 1.0; var y := 0.0; var k := Basis(); var s := maxf(0.4, hoehe)
	if flugt > 0.0:
		y = maxf(0.0, steig * t - 5.5 * t * t); var u := clampf(t / flugt, 0.0, 1.0); var ax := Vector3.UP.cross(r).normalized(); k = Basis(ax, TAU * u) if s < 1.3 else Basis(ax, sin(u * PI) * 0.7)
		if t > flugt: y = maxf(0.0, 1.4 * (t - flugt) - 5.5 * (t - flugt) * (t - flugt)); if v.length() > 3.0: v *= 0.55
	_rutsch(dt); if not unten and f > 0.6 and (flugt == 0.0 or t >= flugt): unten = true; _aufschlag(s > 1.3 or wucht > 0.5); _lache(wer.position, clampf(s * 0.45, 0.16, 0.95))
	_boden(dt, smoothstep(0.35, 0.85, f)); fig.basis = k * fig.basis; var c := Vector3(0, s * 0.4, 0); fig.position += Vector3(0, y, 0) + (c - k * c if flugt > 0.0 else Vector3.ZERO)
func _ranke(dt: float) -> void:
	fig.ap.advance(dt); var w := smoothstep(0.2, 3.6 if boss else 2.4, t); _setz("welk", w); fig.scale = Vector3(1.0 - 0.10 * w, 1.0 - 0.22 * w, 1.0 - 0.10 * w)
	if t < 2.6 and fmod(t, 0.4) < dt: h.fx("saft", wer.global_position + Vector3(randf_range(-0.4, 0.4), 0.5 + randf() * 0.6, randf_range(-0.4, 0.4)) * gr)
	if not unten and t > _lang * 1.2: unten = true; _aufschlag(boss)
func _asche(dt: float) -> void:
	fig.ap.advance(dt * (1.0 if weg < 0.3 else 0.3))
	if t > ende - 0.4 and flocken and not flocken.emitting and weg < 0.5: flocken.emitting = true; h.fx("seele", wer.global_position + Vector3(0, 1, 0))
	if t > ende: weg = minf(1.0, weg + dt / (3.4 if boss else 2.2)); _setz("weg", minf(weg * 1.15, 1.0)); fig.position.y += dt * 0.14 * gr
	if flocken: flocken.position.y = (0.3 + weg * 1.2) * hoehe * 0.6; if weg > 0.6: flocken.emitting = false

# ── Bruchstücke ──
static func _hol(m: String) -> PackedScene:
	if not _szenen.has(m): _szenen[m] = load("res://assets/" + m + "_teile.gltf")
	if _teile.is_empty(): _teile = JSON.parse_string(FileAccess.get_file_as_string("res://assets/alt/teile.json"))
	return _szenen[m]
func _zerlege(m: String) -> void:
	var s: Node3D = _hol(m).instantiate(); add_child(s); tsk = s.find_children("*", "Skeleton3D", true, false)[0]; tnetz = s.find_children("*", "MeshInstance3D", true, false)[0]; tnetz.extra_cull_margin = 4.0
	for i in tnetz.mesh.get_surface_count():
		var q := tnetz.mesh.surface_get_material(i) as BaseMaterial3D
		if q: q.vertex_color_use_as_albedo = true; if q.resource_name == "M_glut": q.emission_energy_multiplier = 2.4
	var stein := art == "stein"; var l: Array = _teile[m.get_file()]; var warte := (1.3 if boss else 0.55) if stein else (0.5 if boss else 0.10)
	for z in l:
		var x := Stueck.new(); x.gelenk = int(z[0]); x.mitte = Vector3(z[1], z[2], z[3]); x.hb = Vector3(z[4], z[5], z[6]) * gr * (0.8 if stein else 0.6 if z[4] > 0.17 and z[5] > 0.13 else 0.9); x.schwer = stein; x.klang = "stein_zerfall" if stein else "hieb_knochen"
		# Beine brechen zuerst weg, der Rest folgt
		x.ab = warte + (0.10 + 0.16 * z[2] + randf() * 0.16 if stein else randf() * 0.22 + 0.05 * z[2]) * (1.6 if boss else 1.0); stuecke.append(x)
	fig.spiel("tod" if stein or boss else "treffer", 0.55 if stein else 1.0, true); for q in fig.netze: q.visible = false
	netze = [tnetz]; _waffen(0.05 if not stein else 0.4); _faerbe(); _pose()
	klang("knochen" if not stein else "stein_zerfall", wer.global_position, 1.0, "klirr" if not stein else "rumble", -0.2 if boss else 0.0)
	if stein: h.fx("staub", wer.global_position + Vector3(0, 0.8, 0) * gr)
func _pose() -> void:
	var g := fig.sk.global_transform; var o := global_position
	for i in stuecke.size():
		var s: Stueck = stuecke[i]
		if not s.los: var x := g * fig.sk.get_bone_global_pose(s.gelenk) * fig.sk.get_bone_global_rest(s.gelenk).affine_inverse(); s.p = x * s.mitte; s.q = x.basis.get_rotation_quaternion()
		elif s.ruht: continue
		tsk.set_bone_pose_position(i, s.p - o); tsk.set_bone_pose_rotation(i, s.q); if t <= 0.0: tsk.set_bone_pose_scale(i, Vector3.ONE * gr)
func _bruch(dt: float) -> void:
	var stein := art == "stein"; var fest := false; _setz("glut", clampf(1.0 - t / (1.8 if boss else 0.9) + (0.25 * sin(t * 40.0) if t < 0.8 else 0.0), 0.0, 1.0))
	for s in stuecke:
		if s.los: _stueck(s, dt)
		elif t >= s.ab:
			s.los = true; var a: Vector3 = s.p - wer.global_position; a.y = 0; a = a.normalized() if a.length() > 0.05 else r; var k := (0.7 if stein else 1.3) * sqrt(gr); s.v = r * (0.6 + 3.8 * wucht + randf() * 1.4) * (0.6 if stein else 1.0) + a * randf_range(0.3, 1.3) * k * (1.0 + wucht) + Vector3(0, randf_range(0.0, 1.6) * (0.5 if stein else 1.0) + 4.0 * maxf(0.0, wucht - 0.4), 0); s.w = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * (2.0 if stein else 5.0)
		else: fest = true
	if fest: fig.ap.advance(dt)
	_pose()
	if not unten and t > (1.7 if boss else 0.85) and stein:
		unten = true; _aufschlag(true); for i in (4 if boss else 2): h.fx("staub", wer.global_position + Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)) * gr)
	elif not unten and not stein and t > 0.6: unten = true; h.fx("staub", wer.global_position + Vector3(0, 0.1, 0))
func _stueck(s: Stueck, dt: float) -> void:
	if s.ruht: return
	if s.n and not s.los:
		s.ab -= dt; if s.ab > 0.0: return
		_loes(s)
	if s.k == null:
		# Schilde und Klingen: Schwerpunkt am Griff bzw. Kopf, Knochen und Stein in der Mitte
		var lang: int = 0 if s.hb.x > s.hb.y and s.hb.x > s.hb.z else 1 if s.hb.y > s.hb.z else 2; var sp := Vector3.ZERO; if s.n and s.hb[lang] > 0.3 and s.hb[lang] > 2.5 * s.hb[(lang + 1) % 3]: sp[lang] = -s.hb[lang] * 0.22
		s.k = Koerper.new(s.hb * 0.92, "stein" if s.schwer else "metall" if s.n and s.hb.length() < 0.75 and sp != Vector3.ZERO else "holz" if s.n else "knochen", Transform3D(Basis(s.q), s.p), s.v, s.w, sp)
		# Knochen und Zeug fallen einzeln zu Boden, statt sich gegenseitig in der Luft zu stützen
		if not s.schwer: s.k.einzeln()
	s.k.schau(dt); var la := s.k.lage(); s.p = la.origin; s.q = la.basis.get_rotation_quaternion(); s.v = s.k.tempo(); s.ruht = s.k.ruht
	if s.k.stoss > 1.3 and s.auf < 2:
		if s.auf == 0 and _nk < 3 and s.hb.length() > 0.12 * gr: _nk += 1; klang(s.klang if s.klang != "" else "klirr", s.p, clampf(s.k.stoss * 0.12, 0.15, 0.5), "klirr" if not s.schwer else "", randf_range(-0.1, 0.25))
		s.auf += 1

# ── Waffe und Schild ──
func _waffen(nach: float) -> void:
	if art == "held": return
	for b in fig.sk.get_children():
		if b.has_meta("augen"): b.queue_free(); continue      # das Glühen erlischt
		if b.has_meta("fest"): continue      # Umhänge, Kapuzen und Tücher bleiben am Leib
		if not (b is BoneAttachment3D) or b.is_queued_for_deletion() or b.get_child_count() == 0 or not (b.get_child(0) is MeshInstance3D): continue
		var s := Stueck.new(); s.n = b.get_child(0); s.ab = nach + randf() * 0.12; var a: AABB = (s.n as MeshInstance3D).mesh.get_aabb(); s.mitte = a.get_center(); s.hb = a.size * 0.5; s.klang = "klirr"; zeug.append(s)
func _loes(s: Stueck) -> void:
	s.n.visible = true; s.los = true; var g := s.n.global_transform; var sk := g.basis.get_scale(); s.hb *= sk; s.vers = Transform3D(Basis.from_scale(sk), -s.mitte * sk); s.q = g.basis.get_rotation_quaternion(); s.p = g * s.mitte; s.n.reparent(self, false); netze.append(s.n)
	var se := Vector3(r.z, 0, -r.x) * randf_range(-1.4, 1.4); s.v = r * randf_range(0.6, 1.8) * (1.0 + 1.6 * wucht) + se + Vector3(0, randf_range(1.2, 2.6) * (1.0 + 0.8 * wucht), 0); s.w = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 5.0
func _lege(s: Stueck) -> void: if s.los and s.n and not ruhig: s.n.global_transform = Transform3D(Basis(s.q), s.p) * s.vers

# ── Vorwärmen: je ein Vertreter aller Materialien, im Ladebildschirm einmal zeichnen, danach löschen ──
static func vorwaermen(eltern: Node3D) -> Array[Node3D]:
	var o: Array[Node3D] = []; _flockmesh(); var x := 0.0
	for m in ["alt/skelett", "alt/skelett2", "alt/skelett3", "alt/golem"]:
		var s: Node3D = _hol(m).instantiate(); eltern.add_child(s); var n: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; s.position = Vector3(x, 0, 0); x += 1.0; o.append(s)
		for i in n.mesh.get_surface_count():
			var q := n.mesh.surface_get_material(i); if q is BaseMaterial3D: q.vertex_color_use_as_albedo = true; if q.resource_name == "M_glut": q.emission_energy_multiplier = 2.4
			n.set_surface_override_material(i, stoff(q))
		n.set_instance_shader_parameter("weg", 0.3)
	var bl := MeshInstance3D.new(); bl.mesh = _blutmesh(); eltern.add_child(bl); bl.set_instance_shader_parameter("gross", 1.0); o.append(bl)
	# ein ungehäutetes Netz (Waffe) mit dem Auflöse-Shader und die Flocken
	var w := MeshInstance3D.new(); var k := BoxMesh.new(); w.mesh = k; w.material_override = stoff(StandardMaterial3D.new()); eltern.add_child(w); w.position.y = 1.0; o.append(w)
	var c := CPUParticles3D.new(); c.mesh = _flockq; c.amount = 4; c.preprocess = 0.3; c.lifetime = 1.0; eltern.add_child(c); c.position.y = 1.5; o.append(c)
	for n in KLANG: if Ton.MEHR.has(n) or ResourceLoader.exists("res://assets/ton/" + n + ".ogg"): _da[n] = true; Ton.lade(n)
	return o
