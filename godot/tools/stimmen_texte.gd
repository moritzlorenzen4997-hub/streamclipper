extends SceneTree
# Schreibt alle gesprochenen Texte mit Sprecher nach user-Pfad (Argument): godot --headless -s tools/stimmen_texte.gd -- ziel.json
var o := []
func nimm(wer: String, x, art := "") -> void:
	if x is String: o.append([wer, x, art])
	elif x is Array:
		# [Text, [Antwort, Folge], …]: gesprochen wird nur der Text, die Antworten sind die des Helden
		if x.size() > 1 and x[0] is String and x[1] is Array and x[1].size() == 2 and x[1][0] is String and not x[1][1] is Array: o.append([wer, x[0], art]); return
		for e in x: nimm(wer, e, art)
	elif x is Dictionary: for k in x: nimm(wer, x[k], art)
func _initialize() -> void:
	await process_frame
	var L = load("res://skripte/leute.gd"); var T = load("res://skripte/innentexte.gd"); var g = JSON.parse_string(FileAccess.get_file_as_string("res://daten/geschichte.json")); var q = JSON.parse_string(FileAccess.get_file_as_string("res://daten/neben2.json")); var b = JSON.parse_string(FileAccess.get_file_as_string("res://daten/begegnungen.json"))
	for k in L.REDE: nimm(k, L.REDE[k])
	for k in g.rede: nimm(k, g.rede[k])
	for k in g.neben: for e in ["ask", "wait", "end"]: nimm(g.neben[k].giver, g.neben[k].get(e, []))
	for k in q:
		for e in ["ask", "wait", "end"]: nimm(q[k].g, q[k][e])
		for s in q[k].schritte: for e in ["rede", "gefasst", "duell"]: if s.has(e): nimm(s.id if s.a == "person" else "q_" + k, s[e])
	nimm("", g.rufe, "mf"); nimm("", b, "mf"); for e in T.GEIST: nimm("geist", e[1])   # [Name, [Sätze]]: der Name wird nicht gesprochen
	for k in ["GERUECHT", "FREMD", "DIEB", "WACH", "BURGHERR", "GAST", "AUFGABE"]: if k in T: nimm("", T.get(k), "mf")
	var leute := []; for p in L.L: leute.append({"id": p.id, "n": p.n, "z": p.z, "b": p.get("beruf", ""), "f": p.has("frau"), "geist": p.has("geist")})
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); f.store_string(JSON.stringify({"t": o, "leute": leute})); f.close(); quit()
