extends SceneTree
var h; var fehl := 0
func _initialize() -> void: lauf.call_deferred()
func warte(n: int) -> void: for i in n: await process_frame
func pr(was: String, sek := 3.0) -> void:
	var weg := 0; var n := int(sek * 60)
	for i in n:
		await process_frame
		if h.zustand == "rede": h.ui.waehle(0)
		root.get_node("S").d.hp = 9999
	var d: float = h.hund.position.distance_to(h.held.position); var ok: bool = d < 12.0 and h.hund.visible or h.kerker != null and d < 12.0; if not ok: fehl += 1
	print(">> ", "ok   " if ok else "FEHLT", " ", was, " Abstand ", snappedf(d, 0.1), " sichtbar ", h.hund.visible, " Höhe ", snappedf(h.hund.position.y - h.held.position.y, 0.1))
func lauf() -> void:
	h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var S_ = root.get_node("S"); var W_ = root.get_node("W"); h.auto_qual = false; h.beginne(true); await warte(3); if h.zustand == "rede": h.ui.waehle(0)
	S_.d.hund = true; h.u.stunde = 11.0; h._hund(h.held.position); await pr("Start")
	var alle: Array = load("res://skripte/innen.gd").alle
	for i in [0, 9, 20, 33]:
		var d: Dictionary = alle[i]; h.held.setz(W_.befreie(d.vor + Vector3(sin(d.yaw), 0, cos(d.yaw)) * 1.5, 2.0), d.yaw + PI); h.oben = h.held.position; h._leere(); await pr("vor Haus %d" % i, 1.0)
		d.vor = d.vor; h._rein(d.id) if false else null; h._tuer_sperre = 0.0; var z := 0
		while h.kerker == null and z < 120: h.held.kyaw = d.yaw; h.ui.stick = 0; h.ui.stick0 = Vector2(100, 300); h.ui.stickp = Vector2(100, 228); await process_frame; z += 1
		h.ui.stick = -1; if h.kerker == null: print(">> nicht hinein ", i); continue
		h.held.kpitch = 0.4; await pr("drin %d" % i, 1.5); h.hund.visible = false; h._raus(); await pr("wieder draußen %d" % i, 1.5)
	h._rein("hoehle") if h.has_method("_rein") else null; await pr("Höhle", 3.0)
	if h.kerker: h.held.setz(h.kerker.welt(h.kerker.raeume[4][0] + 1, h.kerker.raeume[4][1] + 1), 0.0); await pr("Höhle hinten", 3.0); h._raus(); await pr("aus der Höhle", 2.0)
	for q in ["see", "burg", "kronburg", "stE", "stF"]: var o = W_.ort(q); h.held.setz(h._platz(Vector3(o.x, 0, o.z)), 0.0); await pr("Sprung " + q, 1.5)
	h.held_tot(); await pr("nach dem Tod", 6.0); h.held.setz(h._platz(h.held.position + Vector3(20, 0, 0)), 0.0); await pr("zwanzig Meter weiter", 5.0)
	print(">> FEHLER ", fehl); quit()
