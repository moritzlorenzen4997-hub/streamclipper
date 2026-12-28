extends SceneTree
# Misst je Modell und Gangart, wie schnell der stehende Fuß nach hinten läuft (m/s bei Größe 1) -> assets/gang.json
#   godot --headless --path . -s tools/gang_messen.gd
func _initialize() -> void: l.call_deferred()
func l() -> void:
	var F = load("res://skripte/figur.gd"); var aus := {}; var namen := ["menschen/m_bauer2"]
	for d in ["tiere", "alt"]: for f in DirAccess.get_files_at("res://assets/" + d): if f.ends_with(".gltf") and not "_teile" in f and f != "held.gltf": namen.append(d + "/" + f.get_basename())
	for n in namen:
		var f = F.neu(n); root.add_child(f); if f.ap == null or f.sk == null: continue
		var o := {}
		for k in ["geh", "gehf", "wachgeh", "lauf", "lauff", "renn", "kampfgeh", "kampflauf", "gehaxt", "gehhacke", "trag", "traghk", "tragkorn"]:
			if not f.ap.has_animation(k): continue
			f.ap.stop(); f.ap.playback_default_blend_time = 0.0; f.ap.speed_scale = 1.0; f.ap.play(k); var dt: float = f.ap.get_animation(k).length / 90.0; var ort := []
			for i in 91:
				f.ap.advance(dt if i else 0.0); var z := []
				for b in f.sk.get_bone_count(): z.append(f.sk.global_transform * f.sk.get_bone_global_pose(b).origin)
				ort.append(z)
			# Kandidaten: die tiefsten Knochen; Standphase = nahe am eigenen Tiefpunkt
			var tief := []
			for b in f.sk.get_bone_count():
				var m := 1e9; var h := -1e9
				for z in ort: m = minf(m, z[b].y); h = maxf(h, z[b].y)
				tief.append([m, b, h - m])
			tief.sort_custom(func(a, b): return a[0] < b[0]); var g := []; var bo: float = tief[0][0]
			for c in tief.slice(0, 8):
				if c[0] > bo + 0.10 or c[2] < 0.015: continue
				for i in range(1, 91):
					var a: Vector3 = ort[i - 1][c[1]]; var b: Vector3 = ort[i][c[1]]; if maxf(a.y, b.y) < c[0] + minf(0.035, c[2] * 0.25): g.append((a.z - b.z) / dt)
			g.sort(); if g.size() > 5 and OS.get_environment("VIEL") != "": print("GANG  ", k, " L", snappedf(f.ap.get_animation(k).length, 0.01), " ", [0.25, 0.5, 0.7, 0.8, 0.9].map(func(q): return snappedf(g[int(q * (g.size() - 1))], 0.01)), " n ", g.size())
			var x: float = g[int(g.size() * 0.7)] if g.size() > 20 else 0.0; if x > 0.5: o[k] = snappedf(x, 0.01)
		aus["mensch" if n.begins_with("menschen") else n] = o; print("GANG ", n, " ", o); f.queue_free()
	var d := FileAccess.open("res://assets/gang.json", FileAccess.WRITE); d.store_string(JSON.stringify(aus)); d.close(); quit()
