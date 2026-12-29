extends SubViewportContainer
# Drehbare Vorschau der Spielfigur mit eigener kleiner Welt. Läuft nur, solange das Menü offen ist.
const Neu := preload("res://skripte/ui_neu.gd")
var sv: SubViewport
var fig: Figur
var dreh := -0.6
var schwung := 0.0
var teller: Node3D
var klinge: MeshInstance3D
var waffe: MeshInstance3D
var umhang: ShaderMaterial
var flamme: ShaderMaterial
var flm: Node3D
var _zieht := false
func _init(g: Vector2) -> void:
	custom_minimum_size = g; stretch = false; mouse_filter = MOUSE_FILTER_STOP
	sv = SubViewport.new(); sv.own_world_3d = true; sv.transparent_bg = true; sv.size = Vector2i(g * 1.6); sv.msaa_3d = Viewport.MSAA_2X; sv.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; stretch = true; stretch_shrink = 1; add_child(sv)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_CLEAR_COLOR; e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.62, 0.60, 0.72); e.environment.ambient_light_energy = 0.75; sv.add_child(e)
	for q in [[Vector3(-0.6, -0.6, 0), Color(1.0, 0.90, 0.74), 2.0], [Vector3(-0.35, 2.5, 0), Color(0.80, 0.78, 0.86), 0.6], [Vector3(0.1, 1.0, 0), Color(1.0, 0.55, 0.3), 0.5]]: var l := DirectionalLight3D.new(); l.rotation = q[0]; l.light_color = q[1]; l.light_energy = q[2]; sv.add_child(l)
	var k := Camera3D.new(); sv.add_child(k); k.position = Vector3(0, 1.22, 4.35); k.rotation.x = -atan(0.34 / 4.35); var weit := func(): k.fov = rad_to_deg(2.0 * atan(maxf(1.09, 0.88 * size.y / maxf(1.0, size.x)) / 4.35))
	resized.connect(weit); weit.call(); teller = Node3D.new(); sv.add_child(teller)
	var s := MeshInstance3D.new(); var z := CylinderMesh.new(); z.top_radius = 0.74; z.bottom_radius = 0.80; z.height = 0.09; z.radial_segments = 40; s.mesh = z; s.position.y = -0.05; var sm := StandardMaterial3D.new(); sm.albedo_texture = load("res://assets/boden/pflaster.webp"); sm.albedo_color = Color(0.62, 0.58, 0.56); sm.uv1_triplanar = true; sm.uv1_scale = Vector3(0.9, 0.9, 0.9); s.material_override = sm; teller.add_child(s)
	fig = Figur.neu("alt/held"); teller.add_child(fig); fig.fleck.visible = false
	for m in fig.netze:
		if m.name == "Umhang": umhang = ShaderMaterial.new(); umhang.shader = load("res://shader/ui_umhang.gdshader"); umhang.set_shader_parameter("bild", (m.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture); m.material_override = umhang
		elif m.name == "Klinge": klinge = m; var q: StandardMaterial3D = m.mesh.surface_get_material(0).duplicate(); q.emission_enabled = true; q.emission = Color(0.30, 0.05, 0.55); q.emission_energy_multiplier = 0.7; m.set_surface_override_material(0, q)
		else: for i in m.mesh.get_surface_count(): (m.mesh.surface_get_material(i) as BaseMaterial3D).vertex_color_use_as_albedo = true
	var b := BoneAttachment3D.new(); b.bone_name = "b7"; fig.sk.add_child(b); flm = Node3D.new(); b.add_child(flm); flm.position = Vector3(0, -0.075, 0.012); flamme = ShaderMaterial.new(); flamme.shader = load("res://shader/flamme.gdshader"); flamme.set_shader_parameter("rausch", load("res://assets/ui/rauschen.png")); flamme.set_shader_parameter("kraft", 0.9)
	for w in 2: var q := QuadMesh.new(); q.size = Vector2(1.02, 0.34 if w == 0 else 0.2); var m := MeshInstance3D.new(); m.mesh = q; m.material_override = flamme; m.rotation = Vector3(0 if w == 0 else -PI / 2, -PI / 2, 0); m.position = Vector3(0, 0.20 if w == 0 else 0.13, 0.58); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; flm.add_child(m)
	fig.spiel("steh")
func zeig(f: Dictionary, typ: String) -> void:
	var u: int = clampi(int(f.get("umhang", 0)), 0, Neu.UMHANG.size() - 1); var c: Color = Neu.UMHANG[u][1]; umhang.set_shader_parameter("farbe", c); var fl: Array = Neu.FLAMME[clampi(int(f.get("flamme", 0)), 0, Neu.FLAMME.size() - 1)]; flamme.set_shader_parameter("innen", fl[1]); flamme.set_shader_parameter("aussen", fl[2]); fig.scale = Vector3.ONE * float(f.get("gr", 1.0))
	if waffe: waffe.get_meta("halter").queue_free(); waffe = null
	var m: String = Rpg.WAFFE[typ].m; klinge.visible = m == ""; flm.visible = true; if m != "": waffe = fig.gib(m, "b7", Vector3(PI / 2, 0, 0), Vector3(0, -0.075, 0.03), 1.2)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: _zieht = e.pressed; accept_event()
	elif e is InputEventMouseMotion and _zieht: dreh += e.relative.x * 0.012; schwung = e.relative.x * 0.35; accept_event()
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	if not _zieht: schwung = lerpf(schwung, 0.0, minf(1.0, dt * 3.0)); dreh += schwung * dt
	teller.rotation.y = dreh; fig.schritt(minf(dt, 0.05), 0.0); fig.fleck.visible = false
