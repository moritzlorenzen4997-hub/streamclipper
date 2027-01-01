extends SceneTree
func _initialize() -> void: lauf.call_deferred()
func lauf() -> void:
	var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); var W_ = root.get_node("W"); var R = load("res://skripte/rpg.gd"); h.auto_qual = false; h.beginne(true); for i in 5: await process_frame
	if h.zustand == "rede": h.ui.waehle(0)
	var alle = W_.info.zonen + W_.info.weiler + W_.info.staedte; var f := 0
	print(">> anfangs besucht ", G.d.orte)
	# alles besucht: neben jedem Ort sterben -> dort aufwachen, frei stehend
	var o0 = G.d.orte.duplicate()
	for z in alle: if not z.id in G.d.orte: G.d.orte.append(z.id)
	for z in alle:
		h.held.setz(h._platz(Vector3(z.v[0], 0, z.v[1] + float(z.r) * 0.6))); h.held_tot(); for i in 170: await process_frame
		var p = h.held.position; var l := Vector2(p.x - z.v[0], p.z - z.v[1]).length(); var ok: bool = h.zustand == "spiel" and l < float(z.r) + 12 and W_.frei(p.x, p.z, 0.4); if not ok: f += 1; print(">> FALSCH ", z.id, " Abstand ", l, " ", h.zustand, " frei ", W_.frei(p.x, p.z, 0.4))
		if h.zustand == "rede": h.ui.waehle(0)
	print(">> Orte ", alle.size(), " falsch ", f)
	G.d.orte = o0; h.held.setz(h._platz(Vector3(600, 0, -900))); h.held_tot(); for i in 170: await process_frame
	print(">> nur E besucht, Tod im Norden -> ", h.held.position, " E ", W_.dorf("E").v)
	h._rein("hoehle"); for i in 10: await process_frame
	h.held_tot(); for i in 170: await process_frame
	print(">> Tod in der Höhle -> ", h.held.position, " Kerker ", h.kerker)
	# Funde: nie zu stark
	var zu := 0; for hs in [1, 5, 9, 15, 22, 30, 40]:
		G.d.stufe = hs; G.rechne(); var q := [0, 0, 0, 0, 0]
		for i in 3000: var x = R.zufall([hs, 20, 45].pick_random(), 5.0, 0, i % 2); q[x.q] += 1; if R.trag_ab(x) > hs: zu += 1
		print(">> Held ", hs, " Qualität ", q, " ", R.trag_ab(R.einzig(R.EINZIG.keys()[0], 45)))
	print(">> zu stark ", zu); quit()
