extends SceneTree
# Aufruf: -- <ziel.jpg> <qual> <typ:stunde[:tal]> ... ; je Raum zwei Blicke, dazu Möbelzahl und mittlere Helligkeit
var h
func _initialize() -> void: lauf.call_deferred()
func warte(n: int) -> void: for i in n: await process_frame
func lauf() -> void:
	RenderingServer.render_loop_enabled = false; var a := OS.get_cmdline_user_args(); root.size = Vector2i(800, 360); h = load("res://haupt.tscn").instantiate(); root.add_child(h)
	while not h.bereit: await process_frame
	h.auto_qual = false; h.beginne(true); await warte(3)
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	h.u.setz_qual(int(a[1])); var S_ = root.get_node("S"); var g := Image.create(1600, 360 * (a.size() - 2), false, Image.FORMAT_RGB8); var z := 0
	for x in a.slice(2):
		var q: PackedStringArray = x.split(":"); var l: Array = load("res://skripte/innen.gd").alle.filter(func(d): return d.haus == q[0] and (q.size() < 3 or d.tal == q[2])); if l.is_empty(): print("RAUM fehlt ", x); z += 1; continue
		var d: Dictionary = l[0]; h.u.stunde = float(q[1]); h.held.setz(d.vor, 0); h.u.sofort(d.vor); await warte(3); h._rein("", d); await warte(5)
		while h.kerker == null or h.kerker.bau_.size(): await process_frame
		await warte(20); h.ui.visible = false; h.zustand = "spiel"; var he := []
		for k in 2:
			h.held.kyaw = 0.0 if k == 0 else 1.25; h.held.yaw = h.held.kyaw + PI
			if k == 1: h.held.position = h.kerker.schieb(h.kerker.o + Vector3(-1.0, 0, -0.5), 0.35)
			await warte(12); RenderingServer.render_loop_enabled = true; await warte(4); var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); g.blit_rect(im, Rect2i(0, 0, 800, 360), Vector2i(800 * k, 360 * z)); RenderingServer.render_loop_enabled = false
			var c := im.duplicate(); c.resize(40, 18, Image.INTERPOLATE_BILINEAR); var su := 0.0; var du := 0; for i in 40: for j in 18: var lu: float = c.get_pixel(i, j).get_luminance(); su += lu; du += int(lu < 0.06)
			he.append("%.2f (%d%% schwarz)" % [su / 720.0, du * 100 / 720])
		if "ruine" in x: var e = h.u.umg; print("RAUM umg amb ", e.ambient_light_energy, e.ambient_light_color, " src ", e.ambient_light_source, " bg ", e.background_mode, " fog ", e.fog_enabled, e.fog_density, e.fog_mode, e.fog_light_color, " exp ", e.tonemap_exposure, " br ", e.adjustment_brightness, " trag ", h.u.traglicht.visible, h.u.traglicht.light_energy, h.u.traglicht.global_position, h.held.global_position, " fogdepth ", e.fog_depth_begin, " ", e.fog_depth_end, " kam ", h.held.kam.environment)
		print("RAUM %s Stücke %d Quellen %d warm %s Helligkeit %s fehlt %s Bau %.0f/%.1f ms" % [x, h.kerker.rb.stuecke.size(), h.kerker.quellen.size(), h.kerker.warm, he, h.kerker.rb.fehlt.size(), h.kerker._bauzeit, h.kerker._bild_max]); z += 1; h.ui.visible = true; h._raus(); await warte(6)
	g.save_jpg(a[0]); quit()
