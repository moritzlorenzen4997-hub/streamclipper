class_name Stimmung extends Node3D
# Atmosphäre: Bodennebel, Glühwürmchen, Pollen, Schmetterlinge, Asche, Laub, warme Fenster bei Nacht
var h: Haupt
var dunst: MultiMeshInstance3D
var m_dunst: ShaderMaterial
var schwaden := []
var luft := {}
var fenster: MultiMeshInstance3D
var m_fenster: StandardMaterial3D
var _t := 0.0
var _z := 0

func _init(haupt: Haupt) -> void: h = haupt
func _ready() -> void:
	m_dunst = ShaderMaterial.new(); m_dunst.shader = load("res://shader/dunst.gdshader"); m_dunst.set_shader_parameter("rausch", h.u.rausch); m_dunst.render_priority = 5
	var q := QuadMesh.new(); q.size = Vector2(2, 2); q.material = m_dunst; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 22; dunst = MultiMeshInstance3D.new(); dunst.multimesh = mm; dunst.cast_shadow = 0; dunst.layers = 2; dunst.custom_aabb = AABB(Vector3(-2000, -100, -2000), Vector3(4000, 400, 4000)); add_child(dunst)
	for i in 22: schwaden.append(Vector3(1e6, 0, 0))
	luft = {
		"gluehwurm": _p(26, 7.0, 0.075, Color(1.3, 1.5, 0.45), Vector3(16, 1.6, 16), 0.35, 0.0, true, true),
		"pollen": _p(34, 9.0, 0.035, Color(1.0, 0.95, 0.75, 0.8), Vector3(13, 3, 13), 0.4, -0.01, true, false),
		"falter": _p(7, 11.0, 0.17, Color(1.0, 0.75, 0.35), Vector3(11, 1.0, 11), 0.9, 0.0, false, false),
		"asche": _p(46, 8.0, 0.05, Color(0.42, 0.40, 0.38, 0.9), Vector3(16, 7, 16), 0.9, -0.12, false, false),
		"glut": _p(18, 5.0, 0.05, Color(1.7, 0.6, 0.15), Vector3(14, 3, 14), 1.1, 0.25, true, true),
		"laub": _p(16, 9.0, 0.13, Color(0.45, 0.28, 0.12), Vector3(15, 6, 15), 0.9, -0.35, false, false),
		"seelen": _p(9, 9.0, 0.13, Color(0.35, 0.65, 1.3), Vector3(20, 1.6, 20), 0.45, 0.02, true, true)}
	var tu := []
	for z in W.info.zonen + W.info.get("weiler", []) + [W.ort("hub")]:
		if z.get("id", "") == "D": continue
		for b in z.get("haus", []): if b.has("tx") and not (b.n as String).contains("ruine"): var a := Vector2(b.x, b.z); var t := Vector2(b.tx, b.tz); var p := t + (a - t).normalized() * 1.1; tu.append(Vector3(p.x, W.HL(t.x, t.y) + 1.5, p.y))
	var fm := MultiMesh.new(); fm.transform_format = MultiMesh.TRANSFORM_3D; var fq := QuadMesh.new(); fq.size = Vector2(4.2, 3.4); m_fenster = StandardMaterial3D.new(); m_fenster.shading_mode = 0; m_fenster.blend_mode = 1; m_fenster.transparency = 1; m_fenster.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m_fenster.albedo_texture = h.u._punkt(); m_fenster.albedo_color = Color(0, 0, 0); fq.material = m_fenster; fm.mesh = fq; fm.instance_count = tu.size()
	for i in tu.size(): fm.set_instance_transform(i, Transform3D(Basis(), tu[i]))
	fenster = MultiMeshInstance3D.new(); fenster.multimesh = fm; fenster.cast_shadow = 0; fenster.layers = 2; add_child(fenster)
func _p(n: int, zeit: float, gr: float, f: Color, ext: Vector3, v: float, g: float, add: bool, pulsiert: bool) -> CPUParticles3D:
	var c := CPUParticles3D.new(); c.amount = n; c.lifetime = zeit; c.preprocess = zeit; c.emitting = false; c.local_coords = false; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; c.emission_box_extents = ext; c.direction = Vector3(1, 0.1, 0.4); c.spread = 180 if g > -0.05 else 40; c.initial_velocity_min = v * 0.3; c.initial_velocity_max = v; c.gravity = Vector3(0, g, 0); c.scale_amount_min = 0.6; c.scale_amount_max = 1.3; c.angle_max = 360; c.angular_velocity_max = 90
	var gd := Gradient.new(); var c0 := Color(1, 1, 1, 0); var c1 := Color(1, 1, 1, 1)
	if pulsiert: gd.colors = PackedColorArray([c0, c1, c0, c1, c0, c1, c0]); gd.offsets = PackedFloat32Array([0, 0.15, 0.32, 0.5, 0.66, 0.85, 1])
	else: gd.colors = PackedColorArray([c0, c1, c1, c0]); gd.offsets = PackedFloat32Array([0, 0.15, 0.85, 1])
	c.color_ramp = gd; var q := QuadMesh.new(); q.size = Vector2(gr, gr); var m := StandardMaterial3D.new(); m.shading_mode = 0; m.vertex_color_use_as_albedo = true; m.transparency = 1; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_color = f; m.albedo_texture = h.u._punkt() if add or gr < 0.06 else _blatt(); if add: m.blend_mode = 1
	q.material = m; c.mesh = q; c.cast_shadow = 0; add_child(c); return c
static var blatt: ImageTexture
func _blatt() -> Texture2D:
	if blatt == null:
		var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32: for x in 32: var u := (x - 15.5) / 15.5; var v := (y - 15.5) / 15.5; var b := (1.0 - v * v) * 0.45; im.set_pixel(x, y, Color(1, 1, 1, smoothstep(b, b - 0.12, absf(u))) * (1.0 if absf(u) > 0.05 else 0.75))
		im.generate_mipmaps(); blatt = ImageTexture.create_from_image(im)
	return blatt

func alles(p: Vector3) -> void:
	for c in luft.values(): c.position = p; c.emitting = true
func schritt(dt: float) -> void:
	var p := h.held.position; var u = h.u; var k := h.kerker != null; var tag: float = u.tag(); var nacht := 1.0 - tag; var g: Array = W.gewichte(p.x, p.z); _t -= dt
	# Morgennebel und Dunkeltal: Dichte nach Stunde, Ort, Regen
	var st: float = u.stunde; var morgen := smoothstep(4.0, 5.8, st) * (1.0 - smoothstep(7.5, 9.5, st)); var abend := smoothstep(19.0, 21.0, st)
	var di: float = u.mix4(g, [0.34 * morgen + 0.12 * abend, 0.40 * morgen + 0.12 * abend, 0.62, 0.10 + 0.25 * u.regen, 0.16 + 0.2 * morgen]); u.nebelplus = move_toward(u.nebelplus, u.mix4(g, [0.0045 * morgen + 0.001 * abend, 0.0050 * morgen + 0.001 * abend, 0.0025 * sin(st * 1.7), 0.0015, 0.0012 + 0.006 * u.regen]), dt * 0.0008)
	dunst.visible = di > 0.03 and not k and u.qual > 0; m_dunst.set_shader_parameter("dichte", di)
	if dunst.visible:
		var f: Color = u.umg.fog_light_color; m_dunst.set_shader_parameter("farbe", Vector3(f.r, f.g, f.b) * 1.25 + Vector3(0.02, 0.025, 0.04)); var i := _z % 22; _z += 1; var s: Vector3 = schwaden[i]
		if Vector2(s.x - p.x, s.z - p.z).length() > 62.0: var a := randf() * TAU; var d := randf_range(14, 58); s = p + Vector3(cos(a) * d, 0, sin(a) * d); s.y = maxf(W.HL(s.x, s.z), W.wasser(s.x, s.z)); schwaden[i] = s; dunst.multimesh.set_instance_transform(i, Transform3D(Basis(), s + Vector3(0, 0.7, 0))); dunst.multimesh.set_instance_custom_data(i, Color(randf_range(9, 17), randf_range(0.5, 1.0), 0, 0))
	m_fenster.albedo_color = Color(1.0, 0.55, 0.22) * 0.55 * smoothstep(0.45, 0.9, nacht) * (0.95 + 0.05 * sin(h.zeit * 5.0)); fenster.visible = nacht > 0.45 and not k
	if _t > 0.0: return
	_t = 0.4; var geb := h.gebiet; var nass: bool = W.HL(p.x, p.z) < 6.0
	var an := {"gluehwurm": nacht > 0.6 and geb in ["E", "B", "H"], "pollen": tag > 0.5 and geb in ["E", "B"], "falter": tag > 0.6 and geb in ["B", "E"], "asche": geb == "S", "glut": geb == "S" and h.katart == 1, "laub": geb in ["H", "D"] or geb == "E" and tag > 0.3 and not nass, "seelen": geb == "D"}
	for n in luft: var c: CPUParticles3D = luft[n]; c.emitting = an[n] and not k and u.qual > 0; if c.emitting: c.position = p + Vector3(sin(h.held.kyaw + PI) * 7.0, 1.6, cos(h.held.kyaw + PI) * 7.0)
