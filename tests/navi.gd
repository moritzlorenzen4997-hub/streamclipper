extends SceneTree
var h; var S_; var W_
func _initialize() -> void: lauf.call_deferred()
func warte(n: int) -> void: for i in n: await process_frame
func lauf() -> void:
	h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	W_ = root.get_node("W"); S_ = root.get_node("S"); h.beginne(true); await warte(3); while h.zustand == "rede": h.ui.waehle(0); await process_frame
	var ok := 0; var n := 0; var su := 0.0; var l := []; for i in W_.info.obj.size(): if h.zerst.art(i) == "h" and h.zerst.maass(i).length() > 14.0: l.append(i)
	seed(5); l.shuffle(); var alt := OS.get_cmdline_user_args().has("alt")
	for nr in l.slice(0, 14):
		var o: Array = W_.info.obj[nr]; var c := Vector3(o[1], 0, o[3]); var a: Vector3 = h._platz(c + Vector3(0, 0, 12), 1.0); var b: Vector3 = h._platz(c - Vector3(0, 0, 12), 1.0); h._leere(); h.held.setz(a, 0); h.u.sofort(a); if not alt: Navi_leer()
		await warte(70); for x in h.leute.values(): x.position += Vector3(300, 0, 0)
		var w = h.setze("gauner", b); w.setz_stufe(3); w.hp = 1e6; w.mhp = 1e6; w.st = "jagd"; var t := 0
		while t < 900: t += 1; w.zorn = 9.0; S_.d.hp = 1e5; S_.d.kopfgeld.E = 0; h.held.position = a; await process_frame; if not is_instance_valid(w) or w.position.distance_to(a) < 2.6: break
		n += 1; if t < 900: ok += 1; su += t / 60.0
		else: print("NAVI hängt an ", o[0], " Abstand ", snappedf(w.position.distance_to(a), 0.1), " Weg ", w.get("_weg"), " heim ", w.st)
	print("NAVI ", "alt" if alt else "neu", " angekommen ", ok, "/", n, " mittlere Zeit ", su / maxf(1, ok))
	if not alt:
		var mx := 0; var sm := 0; for i in 240: var p := Vector3(-300 + i * 1.5, 0, 200); var t0 := Time.get_ticks_usec(); load("res://skripte/navi.gd").schritt(p); var t1 := Time.get_ticks_usec() - t0; mx = maxi(mx, t1); sm += t1; await process_frame
		print("NAVI schritt mittel ms ", sm / 240000.0, " höchstens ", mx / 1000.0)
		h._rein("krypta"); await warte(200); var k = h.kerker; var ws: Array = h.wesen.filter(func(x): return x.lebt() and x.position.distance_to(h.held.position) < 45.0); print("NAVI Krypta Wesen ", ws.size(), " Kacheln ", load("res://skripte/navi.gd").kacheln.size(), " Wege ", ws.map(func(x): return load("res://skripte/navi.gd").weg(x.position, h.held.position).size()))
	quit()
func Navi_leer() -> void: load("res://skripte/navi.gd").leeren()
