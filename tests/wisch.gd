extends SceneTree
# Bedienung: Wischen über Knöpfe dreht nur die Kamera, Tippen löst aus
var h; var u; var aus := {}
func _initialize() -> void: lauf.call_deferred()
func fing(i: int, p: Vector2, an: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = an; u._input(e)
func zieh(i: int, p: Vector2, r: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = p; e.relative = r; u._input(e)
func lauf() -> void:
	h = load("res://szenen/haupt.tscn").instantiate() if ResourceLoader.exists("res://szenen/haupt.tscn") else load(ProjectSettings.get_setting("application/run/main_scene")).instantiate(); root.add_child(h)
	RenderingServer.render_loop_enabled = false
	while not h.bereit: await process_frame
	h.beginne(true); await process_frame; u = h.ui; while h.zustand == "rede": u.waehle(0); await process_frame
	u.zu(); root.get_node("S").d.stoff["trank"] = 5; root.get_node("S").d.koennen["nova"] = 1; root.get_node("S").d.elem["feuer"] = 1; root.get_node("S").d.zauber[1] = "nova"; root.get_node("S").d.koennen["frost"] = 1; root.get_node("S").d.zauber[2] = "frost"; u.touch = true
	for i in 30: await process_frame
	h.set_process(false); h.set_physics_process(false); h.held.set_process(false); h.held.set_physics_process(false)
	var k: Dictionary = u.hud.knoepfe(); print(">> Knöpfe ", k.keys())
	for n in k:
		if n == "pause" or n == "karte" or n == "held": continue
		var p: Vector2 = k[n][0]; u.eingabe()
		fing(3, p, true); for i in 6: zieh(3, p + Vector2(-12.0 * (i + 1), 0), Vector2(-12, 0))
		var b: Vector2 = u.blick; var o1: Dictionary = u.eingabe(); fing(3, p, false); var o2: Dictionary = u.eingabe()
		fing(3, p, true); zieh(3, p + Vector2(4, 2), Vector2(4, 2)); var o3: Dictionary = u.eingabe(); fing(3, p, false); var o4: Dictionary = u.eingabe()
		var w := func(o: Dictionary) -> String: return ",".join(["schlag", "rolle", "magie", "trank", "aktion", "sprung"].filter(func(x): return o.get(x, false))) + ("z%d" % o.zauber if o.zauber >= 0 else "") + ("w%d" % o.wehr if o.wehr > 0 else "")
		print(">> %s wischen: dreht %.2f, löst aus [%s|%s]; tippen [%s|%s]" % [n, b.x, w.call(o1), w.call(o2), w.call(o3), w.call(o4)])
	var a = OS.get_cmdline_user_args()
	if a.size() and a[0] != "x":
		h.set_process(true); h.held.set_process(true); h.set_physics_process(true); h.held.set_physics_process(true); RenderingServer.render_loop_enabled = true
		for i in 12: await process_frame
		root.get_texture().get_image().save_jpg(a[0], 0.9)
	quit()
