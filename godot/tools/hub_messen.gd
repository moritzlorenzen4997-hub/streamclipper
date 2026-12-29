extends SceneTree
# misst, wie weit jede Figur in jeder Bewegung unter ihren Fußpunkt ragt; -- <alt|tiere|menschen> <aus.json>, danach zusammenlegen zu assets/hub.json (cm, neun Proben je Bewegung)
func _initialize() -> void: lauf.call_deferred()
func lauf() -> void:
	var W_ = load("res://skripte/wesen.gd"); var ms := {}; var erg := {}
	for k in W_.ART: for m in W_.ART[k].m: ms[m] = ms.get(m, []) + [k]
	for m in ["alt/held", "tiere/hund", "tiere/kuh", "tiere/reh", "menschen/m_bauer1"]: if not ms.has(m): ms[m] = ["-"]
	var gesehen := false
	for m in ms:
		if OS.get_cmdline_user_args().size() and not OS.get_cmdline_user_args()[0] in m: continue
		if not ResourceLoader.exists("res://assets/" + m + ".gltf"): continue
		var f = load("res://skripte/figur.gd").neu(m, 1.0); root.add_child(f); if f.mensch: if gesehen: f.queue_free(); continue
		if f.mensch: gesehen = true
		var aus := []; var vv := []
		for n in f.netze:
			if n.skin == null: continue
			for si in n.mesh.get_surface_count():
				var ar = n.mesh.surface_get_arrays(si); var l := []; var je: int = ar[10].size() / ar[0].size(); var alle := range(ar[0].size()); alle.sort_custom(func(x, y): return ar[0][x].y < ar[0][y].y)
				var nimm := alle.slice(0, 160); for i in range(160, alle.size(), 9): nimm.append(alle[i])
				var hand := [f.sk.find_bone("b7"), f.sk.find_bone("b10")] if m in ["alt/gloeckner", "alt/skelett", "alt/skelett2", "alt/skelett3"] else []     # die Waffe darf in den Boden fahren
				for i in nimm: if hand.is_empty() or not (n.skin.get_bind_bone(ar[10][i * je]) if n.skin.get_bind_name(ar[10][i * je]) == "" else f.sk.find_bone(n.skin.get_bind_name(ar[10][i * je]))) in hand: l.append([ar[0][i], Array(ar[10].slice(i * je, i * je + 4)), Array(ar[11].slice(i * je, i * je + 4))])
				vv.append({"skin": n.skin, "v": l})
		for c in f.ap.get_animation_list():
			var tief := 9.0; var hoch := -9.0
			var pr := []; for q in 9:
				f.ap.stop(); f.ap.play(c, 0.0); f.ap.seek(f.ap.get_animation(c).length * q / 8.001, true); f.ap.advance(0.0)
				var lo := 9.0
				for e in vv:
					var bo := []; for i in e.skin.get_bind_count(): var bn: String = e.skin.get_bind_name(i); var bi: int = f.sk.find_bone(bn) if bn != "" else e.skin.get_bind_bone(i); bo.append(f.sk.global_transform * f.sk.get_bone_global_pose(bi) * e.skin.get_bind_pose(i))
					for x in e.v:
						var r := Vector3.ZERO; for i in 4: if x[2][i] > 0.0: r += (bo[x[1][i]] * x[0]) * x[2][i]
						lo = minf(lo, r.y)
				pr.append(maxi(0, roundi(-lo * 100.0) - 1)); tief = minf(tief, lo); hoch = maxf(hoch, lo)
			if tief < -0.025: var na: String = "mensch" if f.mensch else m; if not erg.has(na): erg[na] = {}
			if tief < -0.025: erg["mensch" if f.mensch else m][c] = pr
			if tief < -0.05 or tief > 0.08: aus.append("%s %.2f..%.2f" % [c, tief, hoch])
		print(">> ", m, " ", ms[m], " Clips ", f.ap.get_animation_list().size(), ": ", ", ".join(aus)); f.queue_free()
	var fi := FileAccess.open(OS.get_cmdline_user_args()[1], FileAccess.WRITE); fi.store_string(JSON.stringify(erg)); fi.close(); quit()
