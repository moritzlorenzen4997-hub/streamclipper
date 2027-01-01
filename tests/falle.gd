extends SceneTree
# Läuft wie mit dem Stick um Häuser und Bäume; zählt Stillstand trotz Eingabe und echte Fallen (keine Richtung führt heraus)
func _initialize() -> void: l.call_deferred()
func flucht(W_, p: Vector3) -> float:
	var best := 0.0
	for k in 16:
		var q := p; var d := Vector3(sin(k * TAU / 16), 0, cos(k * TAU / 16))
		for i in 50: q = W_.geh(q, d * 0.076, 0.38)
		best = maxf(best, Vector2(q.x - p.x, q.z - p.z).length())
	return best
func l() -> void:
	var W_ = root.get_node("W"); seed(7); var n := 0; var steht := 0; var schr := 0; var lang := 0; var fallen := {}; var art := OS.get_cmdline_user_args()
	var ob: Array = []
	if "baum" in art: for i in 700: var k: int = randi() % (W_.stamm.size() / 3); ob.append(["stamm", W_.stamm[k * 3], 0, W_.stamm[k * 3 + 1]])
	else: ob = W_.info.obj.filter(func(o): return absf(o[1]) < 1100 and absf(o[3]) < 1100); ob.shuffle(); ob = ob.slice(0, 1500)
	for o in ob:
		var a := randf() * TAU; var p := Vector3(o[1] + cos(a) * 6, 0, o[3] + sin(a) * 6); if not W_.frei(p.x, p.z, 0.4): continue
		n += 1; var still := 0
		for v in 14:
			var ku := (Vector3(o[1], 0, o[3]) - p).normalized().rotated(Vector3.UP, randf_range(-1.3, 1.3)); var g := 0.076 if randf() < 0.8 else 0.15
			for i in 40:
				var q: Vector3 = W_.geh(p, ku * g, 0.38); schr += 1
				if Vector2(q.x - p.x, q.z - p.z).length() < 0.006: steht += 1; still += 1; if still == 30: lang += 1
				else: still = 0
				p = q
		var f := flucht(W_, p); if f < 1.0: fallen[str(o[0])] = fallen.get(str(o[0]), []) + [[snappedf(p.x, 0.1), snappedf(p.z, 0.1), snappedf(f, 0.01)]]
	print("FALLE %d Läufe, Stillstand %.2f %%, lange Hänger %d, echte Fallen %d" % [n, 100.0 * steht / schr, lang, fallen.size()]); print("FALLE ", str(fallen).left(1500)); quit()
