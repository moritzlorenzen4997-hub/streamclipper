extends SceneTree
# Rendert jeden Baum als kleines Fernbild in einen Atlas
func _initialize() -> void: lauf.call_deferred()
func lauf() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/welt/welt.json")); var ns: Array = info.bewuchs.baum.keys(); var G := 8; var S := 256
	var at := Image.create(G * S, G * S, false, Image.FORMAT_RGBA8); var out := {}
	var v := SubViewport.new(); v.size = Vector2i(S * 2, S * 2); v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; root.add_child(v)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.far = 200; v.add_child(c); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.55; c.environment = e
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-1.2, 0.4, 0); l.light_energy = 0.75; v.add_child(l)
	for i in ns.size():
		var s: Node3D = load("res://assets/baeume/" + ns[i] + ".gltf").instantiate(); v.add_child(s); var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var b := m.mesh.get_aabb(); m.lod_bias = 100
		for q in m.mesh.get_surface_count(): var mt: BaseMaterial3D = m.mesh.surface_get_material(q).duplicate(); mt.roughness = 1; mt.metallic_specular = 0; mt.normal_enabled = false; m.set_surface_override_material(q, mt)
		var w := maxf(absf(b.position.x), absf(b.end.x)) * 1.02; var h := b.end.y * 1.04; var gr := maxf(w * 2, h); c.size = gr; c.position = Vector3(0, gr / 2 - h * 0.02, 90)
		for q in 4: await process_frame
		var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(S, S, Image.INTERPOLATE_LANCZOS)
		# Farbe in die durchsichtigen Ränder ziehen
		var mu := Color(0, 0, 0); var n := 0.0
		for y in S: for x in S:
			var p := im.get_pixel(x, y); if p.a > 0.5: mu += p; n += 1.0
		mu /= maxf(n, 1.0)
		for y in S: for x in S:
			var p := im.get_pixel(x, y); if p.a < 0.5: im.set_pixel(x, y, Color(mu.r, mu.g, mu.b, minf(1.0, p.a * (3.0 if ns[i].begins_with("tot") else 1.5))))
			else: im.set_pixel(x, y, Color(p.r, p.g, p.b, minf(1.0, p.a * (3.0 if ns[i].begins_with("tot") else 1.5))))
		at.blit_rect(im, Rect2i(0, 0, S, S), Vector2i(i % G, i / G) * S); out[ns[i]] = [i % G, i / G, gr / 2, gr]; s.queue_free()
	at.save_png("res://assets/welt/fernbild.png"); FileAccess.open("res://assets/welt/fernbild.json", FileAccess.WRITE).store_string(JSON.stringify(out)); print("fernbild ", ns.size()); quit()
