class_name Kamfahrt extends Control
# Gemeinsames für Vorspann und Rundflug: eigene Kamera, die Welt lädt um sie herum, der Held ist fort und niemand greift an
const St := preload("res://skripte/ui_stil.gd")
var h: Haupt
var kam: Camera3D
var ort := Vector3.ZERO      # um diesen Punkt wird die Welt aufgebaut
var _sl: ColorRect
var _dunkel := 1.0           # 1 = ganz schwarz
var _hin := 0.0
var _dann: Callable
var _n := 0
var _t := 0.0

func _init(haupt: Haupt) -> void: h = haupt
func _an() -> void:
	h.ui.add_child(self); set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	kam = Camera3D.new(); kam.near = 0.15; kam.far = h.held.kam.far; kam.fov = 60.0; h.add_child(kam); kam.make_current(); h.u.kam = kam; h.held.visible = false
	if h.hund: h.hund.visible = false
	_sl = ColorRect.new(); _sl.color = Color(0.01, 0.008, 0.02, 1); _sl.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_sl); _sl.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if h.held.reitet: h.pferd.ab(0)
	h.zustand = "film"; h.film = self; h.ui.los(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _aus() -> void:
	h.film = null; h.held.visible = true; h.held.kam.make_current(); h.u.kam = h.held.kam; kam.queue_free(); queue_free()
	if h.hund: h.hund.visible = true
# Erst abblenden, dann umbauen, dann wieder auf: das Laden bleibt unsichtbar
func blende(f: Callable) -> void:
	if _dann.is_valid(): return
	_dann = f; _hin = 1.0
func _blende_takt(dt: float) -> void:
	_dunkel = move_toward(_dunkel, _hin, dt * 2.4); _sl.color.a = _dunkel
	if _dann.is_valid() and _dunkel >= 0.999: var f := _dann; _dann = Callable(); _hin = 0.0; f.call()
func hier(p: Vector3) -> void: ort = p; h.held.position = Vector3(p.x, W.H(p.x, p.z), p.z)
func hin(p: Vector3) -> void:
	hier(p)
	if h.kerker == null: h.oben = h.held.position; h.u.sofort(ort); h._bewohner(); h._orte(); Fundorte.takt(h)
func _welt(dt: float) -> void:
	h.zeit += dt; h.u.schritt(dt, h.held.position); h.stimmung.schritt(dt); _t += dt
	if h.kerker == null: h.oben = h.held.position; W.netz_schritt(h.oben)
	for b in h.leute.values(): b.schritt(dt); if b.fertig(): h.leute.erase(b.id); b.queue_free()
	for l in h._stueck.values(): for x in l: if x is Figur: x.schritt(dt, x.position.distance_to(h.held.position))
	for w in h.wesen: if w.fig: w.fig.schritt(dt, w.position.distance_to(kam.position))
	if _t > 0.06:
		_t = 0.0; _n = (_n + 1) % 3
		if h.kerker or _n > 0: h._runde([2, 6, 7][_n])
		else: h._bewohner()
