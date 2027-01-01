extends SceneTree
# Läuft um jedes Gebäude an der Wand entlang; misst Hänger, Abstand zur Wand, Höhensprünge
func _initialize() -> void: l.call_deferred()
func l() -> void:
	var W_ = root.get_node("W"); var haeng := 0; var schritte := 0; var sprung := 0.0; var tief := 0.0; var zz := {}; var n := 0; seed(5)
	var ob: Array = W_.info.obj.filter(func(o): return String(o[0]).begins_with("orte/") and not "grave" in o[0])
	for o in ob:
		for r in 3:
			var a := randf() * TAU; var p := Vector3(o[1] + cos(a) * 14, 0, o[3] + sin(a) * 14); if not W_.frei(p.x, p.z, 0.4): continue
			# quer auf das Gebäude zu und mit festem Kurs daran entlang
			var ku := (Vector3(o[1], 0, o[3]) - p).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7)); var alt := p; n += 1; p.y = W_.H(p.x, p.z)
			for i in 300:
				var q: Vector3 = W_.geh(p, ku * 0.085, 0.35); schritte += 1; var w := Vector2(q.x - p.x, q.z - p.z).length(); var gleit: bool = W_.schieb(p + ku * 0.1, 0.35) != p + ku * 0.1
				if gleit and w < 0.004: haeng += 1; zz[o[0]] = zz.get(o[0], 0) + 1
				if w > 0.2: sprung += 1
				if absf(q.y - p.y) > 0.2: print("KANTEH ", o[0], " ", p, " ", q, " ", W_.HL(p.x, p.z), " ", W_.HL(q.x, q.z))
				p = q
			if W_.gefangen(p): print("GEFANGEN ", o[0], " ", p)
	print("KANTE %d Läufe, hängt in %.1f %% der Schritte, %d seitliche Sprünge, größte Höhenstufe je Bild %.2f m" % [n, 100.0 * haeng / schritte, int(sprung), tief]); print("KANTE ", zz); quit()
