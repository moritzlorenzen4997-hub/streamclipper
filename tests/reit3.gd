extends SceneTree
# reit3 <teil>: über Land reiten, Zäune springen
func _initialize() -> void: lauf.call_deferred()
func w(n): for i in n: await process_frame
var leer := {"lauf": Vector2(0, 1), "blick": Vector2.ZERO, "renn": true, "schlag": false, "rolle": false, "magie": false, "trank": false, "aktion": false, "pause": false, "karte": false, "zauber": -1}
func lauf() -> void:
	var teil := int(OS.get_cmdline_user_args()[0]); RenderingServer.render_loop_enabled = false; var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); var W = root.get_node("W"); var hd = h.held; h.auto_qual = false; h.beginne(true); await w(5); while h.zustand == "rede": h.ui.waehle(0); await w(1)
	G.d["pferd"] = {"n": "K", "x": 0.0, "z": 0.0}; G.d["tipp_reit"] = 1; var P = load("res://skripte/pferd.gd"); P.neu(h); h.set_process(false); var r := RandomNumberGenerator.new(); r.seed = teil
	if teil < 9:
		var weg := 0.0; var fest := 0; var spr := 0; var zeit := 0.0; var luft := 0; var orte := []
		for f in 14:
			var a := r.randf() * TAU; var p: Vector3 = h._platz(Vector3(r.randf_range(-1300, 1300), 0, r.randf_range(-1300, 1300)), 1.0); hd.setz(p, a); h.pferd.position = p; h.pferd.st = "steht"; h.pferd._auf = 1.0; hd.st = "frei"; h.pferd.auf(); hd.kyaw = a + PI; var ap := p; var at := 0.0
			for i in 900:
				h.zeit += 1.0 / 60; hd.schritt(1.0 / 60, leer); zeit += 1.0 / 60; at += 1.0 / 60; if hd.st == "sprung" and hd.t < 0.02: spr += 1
				if hd.reitet == null: break
				if at > 1.0:
					var d := Vector2(hd.position.x - ap.x, hd.position.z - ap.z).length(); weg += d; if d < 1.2: fest += 1; hd.kyaw += r.randf_range(0.7, 1.6) * (1 if i % 2 else -1); if orte.size() < 5: orte.append([int(hd.position.x), int(hd.position.z), snappedf(W.steil(hd.position.x, hd.position.z), 0.01)])
					ap = hd.position; at = 0.0
			if hd.reitet: h.pferd.ab(0)
		print(">> Land ", teil, ": ", snappedf(weg / zeit, 0.1), " m/s, fest ", fest, " von ", int(zeit), " s, Sprünge ", spr, " ", orte)
	else:
		var z := []; for k in W.info.koll: if k.size() > 6 and k[3] > 0 and k[5] < 1.6 and ("fence" in W.info.obj[k[6]][0] or "bench" in W.info.obj[k[6]][0]): z.append(k)
		var gut := 0; var da := 0; var drin := 0; r.seed = 3
		var w1 := 0; var w2 := 0; var w3 := 0
		for f in 1500:
			if da >= 80: break
			var k: Array = z[r.randi() % z.size()]; var q := Vector3(cos(k[4]), 0, -sin(k[4])) if k[2] < k[3] else Vector3(sin(k[4]), 0, cos(k[4])); var m := Vector3(k[0], 0, k[1]); var a := m - q * 7.0; var ok := true
			for x in [-7.0, -5.0, -3.5, -2.0, 1.8, 3.0]: var y: Vector3 = m + q * x; if not W.frei(y.x, y.z, 0.6): ok = false
			if not ok: w1 += 1; continue
			if absf(W.H(a.x, a.z) - W.H(m.x, m.z)) > 1.0: w2 += 1; continue
			a = h._platz(a, 0.8); a.y = 0.0; if (m - a).normalized().dot(q) < 0.97: w3 += 1; continue
			da += 1; hd.setz(a, atan2(q.x, q.z)); h.pferd.yaw = atan2(q.x, q.z); h.pferd.position = hd.position; h.pferd.st = "steht"; hd.st = "frei"; h.pferd.auf(); h.pferd._auf = 1.0; h.pferd.tempo = 8.0; hd.kyaw = hd.yaw + PI
			for i in 150: h.zeit += 1.0 / 60; hd.schritt(1.0 / 60, leer); if (hd.position - m).dot(q) > 1.5: break
			if (hd.position - m).dot(q) > 1.2: gut += 1
			else:
				var zs := []; var o: Vector3 = m - q * 1.4; for j in 14: var y: Vector3 = o + q * j * 0.4; zs.append(snappedf(W.hoch_hier(y.x, y.z, 0.1), 0.1) if W.frei(y.x, y.z, 0.6) == false else 0)
				print(">> F ", W.info.obj[k[6]][0].get_file(), " h ", snappedf(k[5], 0.1), " dq ", snappedf((hd.position - m).dot(q), 0.1), " quer ", snappedf((hd.position - m).cross(q).y, 0.1), " v ", snappedf(hd.tempo, 0.1), " ", hd.st, " ", zs)
			if not W.frei(hd.position.x, hd.position.z, 0.3): drin += 1
			if hd.reitet: h.pferd.ab(0)
		print(">> Zäune (Liste ", z.size(), "): ", gut, " von ", da, " übersprungen, steckt ", drin)
	quit()
