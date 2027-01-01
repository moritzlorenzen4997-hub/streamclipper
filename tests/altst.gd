extends SceneTree
func _initialize() -> void: lauf.call_deferred()
func lauf() -> void:
	var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); var R = load("res://skripte/rpg.gd"); h.auto_qual = false; var zwei: bool = "2" in OS.get_cmdline_user_args(); h.beginne(not zwei); for i in 5: await process_frame
	if h.zustand == "rede": h.ui.waehle(0)
	if not zwei:
		# Stand wie aus der letzten Version: zu starke Waffe angelegt, Bolzen Rang 5, keine neuen Felder
		G.d.stufe = 5; var w = G.d.inv[0].duplicate(true); w.u = 991; w.st = 30; w.q = 4; w.plus = 9; w.erase("rel"); G.d.inv.append(w); G.d.an["waffe"] = 991 if G.d.an.has("waffe") else 991; G.d.hund = true
		for k in ["n2", "stern", "relikte"]: G.d.erase(k)
		h.sichern(); for i in 60: await process_frame
		quit(); return
	for i in 120: await process_frame
	print(">> Stufe ", G.d.stufe, " Waffe ", G.d.an, " Schaden ", snappedf(G.schaden(), 0.1), " Gegenstände ", G.d.inv.size(), " Hund ", h.hund != null and h.hund.visible, " Zustand ", h.zustand); quit()
