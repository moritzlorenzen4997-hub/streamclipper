extends SceneTree
# Prüfbericht: Speichern, Laden, Uhr, Tod, Relikte, Takt, Netz
var h; var G; var fehler := 0; var texte := []; var gut := []
func _initialize() -> void: lauf.call_deferred()
func w(n: int) -> void: for i in n: await process_frame
func p(n: String, ok: bool, x = "") -> void:
	if not ok: fehler += 1
	print(">> ", "ok    " if ok else "FALSCH ", n, " ", x)
func roh(f: String) -> Dictionary: var x = JSON.parse_string(FileAccess.get_file_as_string(f)); return x if x is Dictionary else {}
func schreib(f: String, t: String) -> void: var d := FileAccess.open(f, FileAccess.WRITE); d.store_string(t); d.close()
func reden() -> void: while h.zustand == "rede": h.ui.waehle(0); await process_frame
func lauf() -> void:
	RenderingServer.render_loop_enabled = false; h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	G = root.get_node("S"); h.auto_qual = false; G.meldung.connect(func(t, _a): texte.append(t)); G.gesichert.connect(func(x): gut.append(x)); var R = load("res://skripte/rpg.gd")
	# 1 Überschreiben
	G.neu(); G.d.figur.n = "Alt"; G.d.stufe = 9; G.neuer_stand(2); h.beginne(true, true); await w(5); await reden(); h.sichern(); G.punkt(); G.warte(); await w(2); h.hauptmenue(); await w(3)
	G.neu(); G.d.figur.n = "Neu"; G.neuer_stand(2); var s: Dictionary = roh("user://spielstand2.json")
	p("1 neue Figur liegt vor dem Vorspann auf dem Platz", s.get("figur", {}).get("n") == "Neu" and s.has("tore"), s.get("figur")); p("1 alter Checkpoint weg", not FileAccess.file_exists("user://checkpoint2.json"))
	h.beginne(true, true); await w(5); await reden(); h.sichern(); G.warte()
	# 2 Schreibfehler: ein Ordner sperrt die Zweitdatei
	await w(3); texte.clear(); gut.clear(); DirAccess.make_dir_absolute("user://spielstand2.json.neu"); G.d.gold = 4321; h.sichern("Gesichert"); G.warte(); await w(3)
	p("2 Fehler gemeldet, kein falsches Gesichert", not gut.is_empty() and not true in gut and not "Gesichert" in texte and texte.any(func(t): return t.begins_with("Speichern hat nicht")), texte); p("2 alter Stand noch da", int(roh("user://spielstand2.json").gold) != 4321)
	DirAccess.remove_absolute("user://spielstand2.json.neu"); texte.clear(); h.sichern("Gesichert"); G.warte(); await w(3); p("2 danach klappt es wieder", "Gesichert" in texte and int(roh("user://spielstand2.json").gold) == 4321, texte)
	# 3 Defekter Checkpoint im Dungeon, defekte Stände
	h.checkpoint(); h._punkt = 0.01; await w(3); G.warte(); h._rein("hoehle"); await w(5); var gp := FileAccess.get_file_as_string("user://checkpoint2.json"); schreib("user://checkpoint2.json", gp.left(gp.length() / 2)); h.punkt_laden(); await w(3)
	p("3 defekter Checkpoint: Held bleibt im Dungeon", h.kerker != null and h.zustand == "spiel"); schreib("user://checkpoint2.json", gp); h.punkt_laden(); await w(3); p("3 guter Checkpoint lädt", h.kerker == null and int(G.d.gold) == 4321); await reden()
	h.hauptmenue(); await w(3); G.warte(); var gs := FileAccess.get_file_as_string("user://spielstand2.json"); schreib("user://spielstand2.json", gs.left(900))
	p("3 kaputter Stand, Checkpoint springt ein", G.laden() and G.gerettet and FileAccess.file_exists("user://spielstand2.json.defekt")); DirAccess.remove_absolute("user://checkpoint2.json"); p("3 kaputt ohne Checkpoint", not G.laden() and not G.lesbar and G.info(2).has("kaputt"))
	var U = load("res://skripte/ui_neu.gd").new(h.ui); var t := Control.new(); h.ui.add_child(t); U._titeltasten(t); p("3 kein Weiterspielen", not t.get_children().any(func(c): return c.get("text") == "Weiterspielen"), t.get_children().map(func(c): return c.get("text"))); t.queue_free()
	var x := roh2(gs); x.inv = "falsch"; schreib("user://spielstand2.json", JSON.stringify(x)); p("3 falscher Typ abgelehnt", not G.laden()); x = roh2(gs); x.orte = 5; x.att.erase("kraft"); schreib("user://spielstand2.json", JSON.stringify(x)); p("3 Nebensache repariert", G.laden() and G.d.orte is Array and G.d.att.kraft == 3)
	schreib("user://spielstand2.json", gs); G.laden(); h.beginne(false); await w(5); await reden()
	# 4 Tod
	G.d.orte = ["E"]; h.held.setz(h._platz(Vector3(600, 0, 300))); await w(5); h.held_tot(); await w(200); G.warte(); var ps: Array = roh("user://spielstand2.json").pos; p("4 Wiederbelebung gespeichert am Dorf", Vector2(ps[0] - h.held.position.x, ps[1] - h.held.position.z).length() < 6.0 and h.zustand == "spiel", ps); await reden()
	# 5 Uhr
	h.u.stunde = 8.0; h.held.brand = 9.0; h.hauptmenue(); var hp: float = G.d.hp; await w(1800); p("5 Titel verändert Leben nicht", G.d.hp == hp); h.beginne(false); await w(2); p("5 Uhr aus dem Stand, kein Brand", absf(h.u.stunde - 8.0) < 0.1 and h.held.brand <= 0.0, h.u.stunde); await reden()
	G.warte(); schreib("user://spielstand4.json", JSON.stringify(G.d.duplicate(true).merged({"stunde": 22.0}, true))); h.hauptmenue(); G.setz_platz(4); G.laden(); h.beginne(false); await w(2); p("5 anderer Platz 22 Uhr", absf(h.u.stunde - 22.0) < 0.1, h.u.stunde); await reden()
	# 6 Mitternacht
	h._leere(); h.ruhig = true; h.u.stunde = 23.5; var tg := int(G.d.tag); var go := int(G.d.gold); var z = root.get_node("W").dorf("E"); var ok: bool = h.reise({"name": "x", "x": z.v[0], "z": z.v[1]}, 20); p("6 Reise über Mitternacht", ok and int(G.d.tag) == tg + 1 and absf(h.u.stunde - 0.5) < 0.05 and int(G.d.gold) == go - 20, [G.d.tag - tg, h.u.stunde]); await w(3); p("6 nur ein Tag", int(G.d.tag) == tg + 1)
	h.ruhig = false; go = int(G.d.gold); p("6 abgelehnt kostet nichts", not h.reise({"name": "x", "x": z.v[0], "z": z.v[1]}, 20) and int(G.d.gold) == go)
	# 7 Relikte
	G.d.stufe = 30; G.rechne(); var k: String = R.RELIKT.keys()[0]; G.nimm(k, 1, true); var wf: Dictionary = R.neu("waffe", "schwert", 25, 2); G.d.inv.append(wf); p("7 eingesetzt", G.setze_ein(wf.u, k) and G.hab(k) == 0); go = int(G.d.gold); G.verkaufe(wf.u); p("7 nach Verkauf zurück", G.hab(k) == 1 and G.item(wf.u).is_empty() and int(G.d.gold) > go); G.nimm(k, -1, true); p("7 verlorenes Relikt wieder findbar", not k in G.relikte())
	# 8 Checkpoint vor Titel
	h.checkpoint(); h.hauptmenue(); G.warte(); p("8 Checkpoint trotz sofortigem Titel", FileAccess.file_exists("user://checkpoint4.json")); G.laden(); h.beginne(false); await w(3); await reden()
	DirAccess.remove_absolute("user://checkpoint4.json"); G.d.aushang = [{"id": "t1", "art": "jagd", "n": 3, "need": 3, "z": "E", "t": "Test", "gold": 5, "was": "wolf"}]; var L = load("res://skripte/ui_laden.gd").new(h.ui); L.brett("E"); await w(2)
	for b in h.ui.find_children("*", "Button", true, false): if b.text == "Lohn nehmen" or b.find_children("*", "Label", true, false).any(func(l): return l.text == "Lohn nehmen"): b.pressed.emit(); break
	h.ui.zu(); await w(130); G.warte(); p("8 Checkpoint nach Aushang", FileAccess.file_exists("user://checkpoint4.json"))
	# 9 Takt
	h._taktn = 2; h.setz_takt(h._taktn); p("9 Index begrenzt", h._taktn < h.takte().size(), h.takte())
	# 10 Netz
	var N = root.get_node("Netz"); N.beitreten("127.0.0.1"); var lief: bool = N.dienst.laeuft(); h.hauptmenue(); await w(3); p("10 Beitritt abgebrochen", lief and not N.dienst.laeuft() and not N.offen(), lief)
	print(">> Fehler ", fehler); quit()
func roh2(t: String) -> Dictionary: return JSON.parse_string(t)
