extends SceneTree
# schloss.gd ordner stadt(stE|rabenhorst..) art(-|burgoben|burgkeller) stunde tag bild...
const V := {
 "": {"thron": [0,2.4,8, 0,2.6,-21], "thron2": [-3.5,2.2,-13, 2,1.8,-22], "ball": [-10.4,2.6,22, -17,1.4,3], "ball2": [-20.5,1.9,-3, -14,1.2,12], "tanz": [-15.5,1.9,-1.0, -15.5,1.0,8], "paar": [-18.6,1.7,6, -14.5,1.1,9], "kapelle": [-14.5,1.8,16.5, -15.4,.9,21.5], "bib": [-10.4,2.4,-8.4, -18,1.4,-19], "fest": [10.6,2.8,22, 17,1,8], "kueche": [10.4,2.3,1.6, 18,1,-5], "treppe": [10.4,2.2,-11, 20,1,-11.5], "wache": [10.4,2.4,-15.6, 18,1,-21]},
 "burgoben": {"herr": [-5,2.2,-2.2, -11,.8,-9], "arbeit": [-3,2.2,-2.2, 1.5,.8,-9], "salon": [6,2.2,-2.4, 12,.8,-9], "gast": [-7.8,2.2,2.2, -12,.6,9], "kind": [-.8,2.2,2.2, -5,.4,8], "bad": [6.2,2.2,2.2, 2,.4,8.5], "flur": [-14,2,0, 5,1,0]},
 "burgkeller": {"an": [0,2.2,11, 0,1.4,21], "gang": [0,2.0,9, 0,1.4,-8], "wein": [-7,2.3,-4, -16,1.2,9], "wein2": [-14.9,2.2,21, -15,1.4,4], "kerker": [7.2,2.3,21, 15,1,4], "halle": [0,2.2,-7, 0,1.4,-20], "spuk": [-10,2.2,-7, -19,.6,-12], "trauer": [-10,2.2,-15, -20,.8,-19], "schatz": [12.6,2.2,-14, 10.6,.4,-8], "wand": [19.6,1.8,-1, 19.4,1.1,-6]}}
func _initialize() -> void: l.call_deferred()
func l() -> void:
	RenderingServer.render_loop_enabled = false; var a := OS.get_cmdline_user_args(); var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	h.auto_qual = false; h.beginne(true); for i in 20: await process_frame
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	var S = root.get_node("S"); var W = root.get_node("W"); var I = load("res://skripte/innen.gd"); var ort := Vector2.ZERO
	for s in W.info.staedte: if s.id == a[1]: ort = Vector2(s.schloss.x, s.schloss.z)
	for s in W.info.poi: if s.id == a[1]: ort = Vector2(s.x, s.z)
	var d := {}; var bd := 1e9; for e in I.alle: if e.haus == "burg" and Vector2(e.mitte.x, e.mitte.z).distance_to(ort) < bd: bd = Vector2(e.mitte.x, e.mitte.z).distance_to(ort); d = e
	h.u.stunde = float(a[3]); S.d.tag = int(a[4]); S.d.stufe = 12
	if int(a[4]) < 0:
		for t in range(2, 12): S.d.tag = t; if load("res://skripte/schlossleben.gd").heute(d) == ("ball" if a[4] == "-1" else "masken"): break
	print(">> Tuer ", d.id, " ", d.get("schild"), " tot ", d.tot, " feind ", d.feind, " fest ", load("res://skripte/schlossleben.gd").heute(d))
	h._rein("", d); for i in 90: await process_frame
	if a[2] != "-": h.kerker.nach(a[2]); for i in 90: await process_frame
	var k = h.kerker; h.u.stunde = float(a[3]); var tri := 0; for n in k.get_children(): if n is MeshInstance3D: for q in n.mesh.get_surface_count(): tri += n.mesh.surface_get_array_len(q) / 3
	print(">> ", k.typ, " Stücke ", k.rb.stuecke.size(), " Dreiecke ", tri, " Leute ", h.leute.size(), " Gegner ", h.wesen.size(), " Bau ms ", k._bauzeit, " max ", k._bild_max, " fehlt ", k.rb.fehlt)
	h.ui.visible = false; var c := Camera3D.new(); c.fov = 72; root.add_child(c)
	for n in a.slice(5):
		var v: Array = V[k.typ if k.typ != "burg" else ""][n]; var p: Vector3 = k.o + Vector3(v[0], v[1], v[2]); h.held.setz(k.schieb(k.o + Vector3(lerpf(v[0], v[3], 0.25), 0, lerpf(v[2], v[5], 0.25)), 0.3)); h.zustand = "spiel"
		for i in 40: h.held.visible = false; S.d.hp = 999; await process_frame
		for b in h.leute.values() + h.wesen: b.visible = true
		c.global_position = p; c.look_at(k.o + Vector3(v[3], v[4], v[5])); c.make_current(); h.held.visible = false; h.ui.schwarz = 0.0
		RenderingServer.render_loop_enabled = true; for i in 5: c.make_current(); h.u.traglicht.position = p; await process_frame
		root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [a[0], a[1], n], 0.9); RenderingServer.render_loop_enabled = false
	quit()
