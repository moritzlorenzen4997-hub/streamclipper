extends SceneTree
# ere <dir> <id>:<x>,<z>[:stunde] … : Ereignisse draußen auslösen, laufen lassen, Bilder nach t Sekunden
var h; var G; var W_; var dir
const ZT := {"steinschlag": [0.8, 4.0, 6.5, 9.0], "lawine": [1.5, 3.5, 5.5, 8.0], "herde": [1.5, 4.0, 5.5, 7.5], "baum": [0.8, 1.9, 3.2, 6.0], "stern": [1.2, 2.6, 3.4, 5.5], "ruine": [1.8, 3.2, 4.6, 9.0], "geysir": [2.2, 4.0, 6.0, 8.5], "erdfall": [1.2, 2.2, 4.0, 6.0], "geisterzug": [6.0, 14.0, 22.0, 30.0], "ueberfall": [1.5, 4.0, 8.0, 14.0], "blitzbaum": [1.25, 1.7, 3.0, 6.0], "nebel": [5.0, 10.0, 15.0, 18.0]}
func _initialize() -> void: lauf.call_deferred()
func knips(n: String) -> void:
	RenderingServer.render_loop_enabled = true; for j in (24 if OS.has_environment("LANG_") else 3): await process_frame
	RenderingServer.render_loop_enabled = false; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, n], 0.88)
func such(k: String, g: String) -> PackedStringArray:
	var e = h.ereig; var alt: Vector3 = h.held.position; var z := 0; var l := []
	for w in W_.info.wege: for q in w: l.append(q)
	seed(7); l.shuffle(); var best := ["0", "0"]
	for q in l:
		var gw = W_.ORD[W_.zone(q[0], q[1])]
		if gw != g or h.beg.im_ort(Vector3(q[0], 0, q[1]), 45.0): continue
		z += 1; if z > 900: break
		h.held.position = Vector3(q[0], W_.H(q[0], q[1]), q[1])
		var ok: bool = e._hang(e.ART[k].hang) != Vector3.ZERO if e.ART[k].has("hang") else e._stamm(8.0, 15.0) >= 0 if k in ["baum", "blitzbaum"] else e._frei_vor(9.0) != Vector3.ZERO
		if ok: best = [str(q[0]), str(q[1])]; break
	h.held.position = alt; print(">> such ", k, " ", g, " nach ", z, " ", best); return PackedStringArray(best)
func lauf() -> void:
	var a := OS.get_cmdline_user_args(); dir = a[0]; RenderingServer.render_loop_enabled = false
	h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	G = root.get_node("S"); W_ = root.get_node("W"); h.auto_qual = false; h.beginne(true); for i in 40: await process_frame
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	G.d.stufe = 20; G.rechne(); G.d.hp = G.max_hp(); var hd = h.held; h.beg.pause = 9999.0
	for e in a.slice(1):
		var t: PackedStringArray = e.split(":"); var xz := t[1].split(",") if "," in t[1] else such(t[0], t[1]); var p := Vector3(float(xz[0]), 0, float(xz[1])); p.y = W_.H(p.x, p.z)
		h.u.stunde = float(t[2]) if t.size() > 2 else 11.0; if t[0] == "geisterzug": p += Vector3(5, 0, 5)
		hd.position = p; h.oben = p; h.u.sofort(p); for i in 70: await process_frame
		hd.yaw = float(t[3]) if t.size() > 3 else 0.0; hd.fig.rotation.y = hd.yaw; hd.kyaw = hd.yaw + PI; G.d.hp = G.max_hp(); h.ereig.pause = 0.0
		var ok := {}; for k in h.ereig.ART: if k == "steinschlag" or k == "lawine": ok[k] = h.ereig._hang(h.ereig.ART[k].hang)
		h.ereig.starte(t[0]); if t[0] == "ruine": print(">> rn ", h.zerst.raster.get(Vector2i(floori(p.x/8), floori(p.z/8)), []).size(), " ", h.ereig._ruine_nah(), " ", p, " ", range(root.get_node("W").info.obj.size()).filter(func(q): return "ruine_1" in W_.info.obj[q][0]).map(func(q): return [q, h.zerst._abstand(q, p), h.u.weg.has(q)]))
		print(">> ", t[0], " gebiet ", h.gebiet, " s ", h.ereig.s, " hang ", ok, " wahl ", h.ereig._waehle()); var i := 0; var n := 0; var xp: int = G.d.xp; var fz := 0; var mx := 0; var m0 := 0
		while n < 1500 and h.ereig.id == t[0]:
			n += 1; for w in h.wesen: if not w in h.ereig.w: w.st = "ruhe"; w.zorn = 0.0; w.position.y = -200.0
			if not i > 3: G.d.hp = G.max_hp()
			var u0 := Time.get_ticks_usec(); await process_frame; var du := Time.get_ticks_usec() - u0; if du > mx: mx = du; m0 = n
			if h.zustand == "film": fz += 1
			if i < 4 and h.ereig.id == t[0] and h.ereig.t >= ZT[t[0]][i]:
				var x = h.ereig.x; var z = x.get("q", null); if t[0] in ["steinschlag", "lawine"]: z = hd.position - h.ereig._v * 20.0
				elif t[0] == "geysir" and x.l.size(): z = x.l.filter(func(g): return g.t > 1.0 or g == x.l[0]).back().q
				elif t[0] == "herde": z = x.t[6].f.position
				elif t[0] == "geisterzug": z = x.f[3].position
				elif t[0] == "ueberfall": z = x.f[i % 3]
				elif h.ereig.w.size() and is_instance_valid(h.ereig.w[0]): z = h.ereig.w[0].position
				if z is Vector3: var v: Vector3 = z - hd.position; if v.length() > 1.0: hd.kyaw = atan2(v.x, v.z) + PI; hd.kpitch = 0.16
				var zu: String = h.zustand; if zu == "spiel" and z is Vector3 and i > 0:
					h.zustand = "menue"; var m: Vector3 = (hd.position + z) * 0.5; var v: Vector3 = z - hd.position; v.y = 0; var se := Vector3(v.z, 0, -v.x).normalized(); hd.kam.global_position = hd.position - v.normalized() * 5.0 + se * 6.0 + Vector3(0, 4.0, 0); hd.kam.global_position.y = maxf(hd.kam.global_position.y, W_.H(hd.kam.global_position.x, hd.kam.global_position.z) + 2.0); hd.kam.look_at(m + Vector3(0, 1.0, 0))
				await knips("%s%d" % [t[0], i]); i += 1; if zu == "spiel": h.zustand = "spiel"
				G.d.hp = G.max_hp()
				if i >= 3: for w in h.ereig.w: if is_instance_valid(w) and w.lebt(): w.treffer(9999, hd.position, true)
			if h.ereig.x.has("d") and h.ereig.x.d.has("f") and i >= 4 and h.ereig.id == t[0]: h.ereig.x.d.f.call()
		print(">>   Ende t %.1f Bilder %d Film %d xp+%d Wächter %d langsam %d ms bei %d" % [h.ereig.t, n, fz, int(G.d.xp) - xp, h.wesen.size(), mx / 1000, m0]); h.ereig.leeren(); if h.zustand == "tod": h.zustand = "spiel"
	quit()
