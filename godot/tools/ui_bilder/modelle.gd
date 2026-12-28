extends SceneTree
# Rendert Modelle freigestellt als PNG. Aufruf: -s modelle.gd -- Zielordner Helmordner(umgewandelt mit ad_model.py)
# name: [Datei, Drehung um die Hochachse, Neigung, Rollen, Ausschnitt unten 0..1, Verdickung]
const L := {
	"schwert": ["w_spatha", 1.35, 0.0, -0.78, 0.0, 1.5], "falcata": ["w_falcata", 1.35, 0.0, -0.78, 0.0, 1.15], "axt": ["w_doppelaxt", 1.2, 0.0, -0.78, 0.0, 1.0], "breit": ["w_breitschwert", 1.35, 0.0, -0.78, 0.0, 1.6],
	"hammer": ["w_streitkolben", 0.5, 0.0, -0.78, 0.0, 1.05], "khopesh": ["w_khopesh", 1.35, 0.0, -0.78, 0.0, 1.2], "grossaxt": ["w_zweihandaxt", 1.3, 0.0, -0.78, 0.0, 1.25], "rhomphaia": ["w_rhomphaia", 1.35, 0.0, -0.78, 0.0, 1.5],
	"lang": ["w_langschwert", 1.35, 0.0, -0.78, 0.0, 1.4], "bogen": ["w_bogen", 1.45, 0.0, -0.78, 0.0, 1.35], "stab": ["w_stab", 0.4, 0.0, -0.78, 0.5, 1.0], "pfeil": ["w_pfeil", 0.6, 0.0, -0.78, 0.0, 1.8], "schatten": ["w_saebel", 1.35, 0.0, -0.78, 0.0, 1.15],
	"schild": ["schild_1", 0.0, 0.0, 0.0, 0.0, 1.0], "hacke": ["zeug_pick", 1.3, 0.0, -0.78, 0.0, 1.2],
	"helm0": ["#hele_thracian_cap_leather", 0.65, 0.12, 0.0, 0.0, 1.0], "helm1": ["#hele_scythian_b", 0.65, 0.12, 0.0, 0.0, 1.0], "helm2": ["#hele_illyrian_i1", 0.65, 0.12, 0.0, 0.0, 1.0], "helm3": ["#hele_corinthian_i3", 0.65, 0.12, 0.0, 0.0, 1.0], "brust1": ["#stand", 0.35, 0.05, 0.0, 0.0, 1.0]}
func _initialize(): lauf.call_deferred()
func netze(n: Node, t := Transform3D()) -> Array:
	var o := []; var u: Transform3D = t * n.transform if n is Node3D else t
	if n is MeshInstance3D: o.append([n, u])
	for c in n.get_children(): o.append_array(netze(c, u))
	return o
func lauf():
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(512, 512); root.transparent_bg = true; root.msaa_3d = Viewport.MSAA_4X
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_CLEAR_COLOR; e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.62, 0.66, 0.8); e.environment.ambient_light_energy = 0.75; root.add_child(e)
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	for q in [[Vector3(-0.75, -0.65, 0), Color(1.0, 0.93, 0.8), 2.2], [Vector3(-0.3, 2.3, 0), Color(0.55, 0.7, 1.0), 1.7], [Vector3(0.5, 0.9, 0), Color(1.0, 0.6, 0.35), 0.6]]: var l := DirectionalLight3D.new(); root.add_child(l); l.rotation = q[0]; l.light_color = q[1]; l.light_energy = q[2]
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; root.add_child(c); c.position = Vector3(0, 0, 10); c.size = 1.0
	for k in L:
		var v: Array = L[k]; var s: Node
		var d := GLTFDocument.new(); var st := GLTFState.new(); var f: String = a[1] + "/" + v[0].substr(1) + ".gltf" if v[0].begins_with("#") else ""
		if f != "": d.append_from_file(f, st); s = d.generate_scene(st)
		else: s = load("res://assets/dinge/" + v[0] + ".gltf").instantiate()
		var dreh := Basis(Vector3(0, 0, 1), v[3]) * Basis(Vector3.RIGHT, v[2]) * Basis(Vector3.UP, v[1]); var o := Node3D.new(); root.add_child(o); var pts := PackedVector3Array(); var ms := netze(s); var lo := 1e9; var hi := -1e9
		for m in ms:
			for i in m[0].mesh.get_surface_count(): for p in m[0].mesh.surface_get_arrays(i)[0]: var q: Vector3 = m[1] * p; lo = minf(lo, q.y); hi = maxf(hi, q.y)
		for m in ms:
			var x := MeshInstance3D.new(); x.mesh = m[0].mesh; o.add_child(x); x.transform = Transform3D(dreh, Vector3.ZERO) * Transform3D(Basis.from_scale(Vector3(v[5], 1, v[5])), Vector3.ZERO) * m[1]
			for i in m[0].mesh.get_surface_count(): for p in m[0].mesh.surface_get_arrays(i)[0]: if (m[1] * p).y >= lerpf(lo, hi, v[4]): pts.append(x.transform * p)
		var b := AABB(pts[0], Vector3.ZERO)
		for p in pts: b = b.expand(p)
		var g := 0.94 / maxf(b.size.x, b.size.y); o.scale = Vector3.ONE * g; o.position = -b.get_center() * g
		for i in 4: await process_frame
		root.get_texture().get_image().save_png(a[0] + "/" + k + ".png"); o.queue_free(); s.free(); await process_frame
	quit()
