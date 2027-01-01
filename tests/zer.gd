extends SceneTree
# Aufruf: -- <kiste|baum|haus|laden> [bild]
var h; var W_; var S_; var kam; var g; var zl := 0
func _initialize() -> void: lauf.call_deferred()
func bild(n: int, a: Vector3, b: Vector3) -> void:
	if g == null: return
	RenderingServer.render_loop_enabled = true; kam.position = a; kam.look_at(b)
	for i in 2: kam.make_current(); await process_frame
	var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); g.blit_rect(im, Rect2i(0, 0, 640, 400), Vector2i(640 * n, 0)); RenderingServer.render_loop_enabled = false
func lauf() -> void:
	var ar := OS.get_cmdline_user_args(); var was: String = ar[0]
	if ar.size() > 1: RenderingServer.render_loop_enabled = false; root.size = Vector2i(640, 400); g = Image.create(2560, 400, false, Image.FORMAT_RGB8)
	W_ = root.get_node("W"); S_ = root.get_node("S"); h = load("res://haupt.tscn").instantiate(); root.add_child(h)
	while not h.bereit: await process_frame
	h.auto_qual = false; h.beginne(true); for i in 3: await process_frame
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	h.ui.visible = false; kam = Camera3D.new(); h.add_child(kam); S_.d.hp = 9999.0; var z = h.zerst; var c = W_.dorf("E").v
	if was == "kiste":
		for k in ["crate_a", "vase", "barrel_a", "fence_stone_long", "bench_1", "handcart_1"]:
			var nr := -1; for i in W_.info.obj.size(): if String(W_.info.obj[i][0]).ends_with(k) and Vector2(W_.info.obj[i][1] - c[0], W_.info.obj[i][3] - c[1]).length() < 90: nr = i; break
			if nr < 0: print("ZER fehlt ", k); continue
			var o: Array = W_.info.obj[nr]; var p := Vector3(o[1], o[2], o[3]); h.held.setz(h._platz(p + Vector3(1.6, 0, 0.6)), 0); h.u.sofort(p); var v: Vector3 = p - h.held.position; h.held.yaw = atan2(v.x, v.z)
			for i in 6: await process_frame
			var n := 0; var t0 := Time.get_ticks_usec(); while not h.u.weg.has(nr) and n < 12: z.hieb(p, 1.2, "schatten"); n += 1; await process_frame
			var ms := 0.0; for i in 60:
				t0 = Time.get_ticks_usec(); await process_frame; ms = maxf(ms, (Time.get_ticks_usec() - t0) / 1000.0)
				if i == 12: await bild(zl, p + Vector3(-2.2, 1.7, 2.6), p + Vector3(0, 0.4, 0)); zl += 1 if zl < 3 else 0
			print("ZER %s nach %d Hieben zerbrochen: %s, Stücke %d, längstes Bild %.1f ms" % [k, n, h.u.weg.has(nr), z.stuecke.size(), ms])
	if was == "baum":
		var s := -1; var bd := 1e9
		for i in W_.stamm.size() / 3: var d := Vector2(W_.stamm[i * 3] - c[0], W_.stamm[i * 3 + 1] - c[1] - 60).length(); if d < bd and z._baum_typ(i) != null: bd = d; s = i
		var p := Vector3(W_.stamm[s * 3], 0, W_.stamm[s * 3 + 1]); p.y = W_.H(p.x, p.z); h.held.setz(p + Vector3(0, 0, 1.4), PI); h.u.sofort(p); for i in 6: await process_frame
		var n := 0; var t0 := Time.get_ticks_usec(); while z.fallend.is_empty() and n < 20: z.hieb(p, 1.2, "schatten"); n += 1; if n < 20 and z.fallend.is_empty(): await process_frame
		print("ZER Baum %s nach %d Hieben, %.1f ms, Holz %s" % [z._typ[s], n, (Time.get_ticks_usec() - t0) / 1000.0, S_.d.stoff.get("holz")]); var zeit := 0
		for b in 4:
			for i in [30, 75, 60, 90][b]: await process_frame; zeit += 1; if z.fallend.size() and z.fallend[0].da and z.fallend[0].t < 0.02: print("ZER liegt nach %.2f s" % (zeit / 60.0))
			await bild(b, p + Vector3(9, 3.5, 7), p + Vector3(0, 2.0, -2))
		print("ZER frei nach dem Fällen: ", W_.frei(p.x, p.z, 0.3), " gespeichert ", S_.d.zerst.b)
	if was == "haus" or was == "laden":
		var nr := -1; var bd := 1e9; for i in W_.info.obj.size(): var o: Array = W_.info.obj[i]; if "haus_" in o[0]: var d := Vector2(o[1] - c[0], o[3] - c[1]).length(); if d < bd: bd = d; nr = i
		var o: Array = W_.info.obj[nr]; var p := Vector3(o[1], o[2], o[3]); h.held.setz(h._platz(p + Vector3(12, 0, 9)), PI); h.u.sofort(p); for i in 90: await process_frame
		var a := p + Vector3(13, 5, 11); var n := 0; var mx := 0.0; var bi := 0
		while n < 9 and not (z.bau.has(nr) and z.bau[nr].aus):
			h.wetter.explosion(p + Vector3(3.0, 0, 2.5), 0.5, 0.0); z.knall(p + Vector3([3.0, -2.0, 2.0][n % 3], 0, [2.5, 3.0, -2.5][n % 3]), 3.0, 1.0, true); n += 1
			for i in 70:
				var t0 := Time.get_ticks_usec(); await process_frame; mx = maxf(mx, (Time.get_ticks_usec() - t0) / 1000.0)
				if i == 22 and bi < 2: await bild(bi, a, p + Vector3(0, 1.5, 0)); bi += 1
			if z.bau.has(nr): print("ZER Treffer %d: %d von %d Teilen stehen, Boden frei %s" % [n, z.bau[nr].st.size(), z.bau[nr].ts.size(), W_.frei(p.x, p.z, 0.3)])
			if n == 2: await bild(2, a, p + Vector3(0, 1.5, 0))
			if n == 1:
				h.sichern(); print("ZER gespeichert t ", S_.d.zerst.t.size())
		print("ZER Haus %s nach %d Meteoren; Kopfgeld %s, Sterne %d" % [o[0], n, S_.d.kopfgeld, S_.sterne("E")])
		for i in 400: var t0 := Time.get_ticks_usec(); await process_frame; mx = maxf(mx, (Time.get_ticks_usec() - t0) / 1000.0)
		await bild(3, a, p + Vector3(0, 1.5, 0)); var hoch := 0.0; for e in z.stuecke: hoch = maxf(hoch, e.n.position.y - W_.H(e.n.position.x, e.n.position.z))
		print("ZER höchstes liegendes Stück %.2f m, noch wach %d" % [hoch, z.stuecke.filter(func(e): return e.k != null).size()])
		var jagd := 0; for b in h.leute.values(): if b.wache and b.st == "kampf": jagd += 1
		print("ZER Stücke ", z.stuecke.size(), " Ruine ", z.ruinen.size(), " längstes Bild %.1f ms, Wachen auf der Jagd %d, begehbar %s" % [mx, jagd, W_.frei(p.x, p.z, 0.3)])
		S_.d.hp = 50.0; h.sichern(); S_.warte(); S_.laden(); h.beginne(false); for i in 120: await process_frame
		print("ZER nach Laden: weg ", h.u.weg.has(nr), " Ruine ", z.ruinen.size()); S_.d.tag = int(S_.d.tag) + 9; h.held.setz(p + Vector3(150, 0, 0), 0); for i in 400: await process_frame
		print("ZER nach 9 Tagen wieder da: ", not h.u.weg.has(nr))
	if g: g.save_jpg(ar[1])
	quit()
