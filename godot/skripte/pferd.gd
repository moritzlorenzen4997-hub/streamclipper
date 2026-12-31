class_name Pferd extends Node3D
# Das Reitpferd: kommt auf Pfiff, trägt den Helden, springt über Zäune und wartet, wo er absitzt.
# Es gehört ihm nach dem zweiten Hauptauftrag (Blumenmeer). S.d.pferd = {"n": Name, "x", "z"}
const NAMEN := ["Sturmwind", "Nachtschatten", "Krümel", "Herbert"]
const SPITZE := 12.4
const RUMPF := "Horse_Spine_1"
# Maße aus tools/reitpferd.py, im Raum der Bindungspose
const SITZ := Vector3(0, 1.498, 0.06); const KNAUF := Vector3(0, 1.585, 0.285); const BUEGEL := Vector3(0.338, 0.80, 0.12); const GEBISS := Vector3(0.073, 1.528, 1.368)
const TAKTE := {"geh": [0.02, 0.27, 0.52, 0.77], "trab": [0.28, 0.78], "lauf": [0.72, 0.86, 0.01, 0.20]}
var h
var fig: Figur
var st := "steht"             # steht, kommt, traegt, aus (läuft noch aus), flieht
var yaw := 0.0
var tempo := 0.0
var t := 0.0
var _kr := 0.0
var _ph := 0.0
var _hing := 0.0
var _hupf := 0.0
var _auf := 1.0               # 0..1 beim Aufsitzen
var _von := Vector3.ZERO
var _bind := {}
var _zuegel: ImmediateMesh
var _laune := 6.0

static func hat() -> bool: return S.d.has("pferd")
static func name_() -> String: return String(S.d.pferd.n) if hat() else "Das Pferd"
static func weg(h) -> void:
	if h.pferd == null: return
	if h.held.reitet: h.pferd.ab(0)
	h.pferd.queue_free(); h.pferd = null
static var _warte := 0.0
static func takt(h, dt: float) -> void:
	if not hat():
		if int(S.d.q.B) < 4: return
		# Geschenk: erst wenn draußen Ruhe ist
		if h.pferd == null:
			_warte = _warte + dt if h.kerker == null and h.zustand == "spiel" and h.ruhig and h.held.st == "frei" else 0.0
			if _warte > 4.0: _warte = 0.0; neu(h); h.pferd._komm()
			return
	elif h.pferd == null:
		if h.kerker == null: neu(h); h.pferd.position = Vector3(S.d.pferd.x, W.H(S.d.pferd.x, S.d.pferd.z), S.d.pferd.z)
		return
	h.pferd.schritt(dt)
static func neu(h) -> void: var p := Pferd.new(); p.h = h; h.pferd = p; h.add_child(p)
static func ruf(h) -> void:
	if not hat(): return
	if h.held.reitet: h.pferd.ab(1); return
	if h.kerker: S.sag("%s kommt nicht mit hinein." % name_()); return
	if h.zustand != "spiel" or h.held.st != "frei": return
	if not h.ruhig: S.sag("%s traut sich nicht her, solange Gegner in der Nähe sind." % name_()); return
	if W.wasser(h.held.position.x, h.held.position.z) > h.held.position.y + 0.7: S.sag("Hier ist es zu tief."); return
	if h.pferd == null: neu(h)
	Ton.spiel("pferdepfiff", 0.8); h.pferd._komm()
func _ready() -> void:
	fig = Figur.neu("tiere/reitpferd"); add_child(fig); fig.spiel("steh")
	for m in fig.netze:
		if m.skin: for i in m.skin.get_bind_count(): _bind[String(m.skin.get_bind_name(i))] = m.skin.get_bind_pose(i)
	_zuegel = ImmediateMesh.new(); var z := MeshInstance3D.new(); z.mesh = _zuegel; z.top_level = true; z.extra_cull_margin = 4.0; z.visibility_range_end = 26.0; z.cast_shadow = 0; add_child(z)
	var s := StandardMaterial3D.new(); s.albedo_color = Color(0.13, 0.075, 0.045); s.roughness = 0.6; s.cull_mode = 2; z.material_override = s
# Punkt am Pferd in der Welt: folgt dem Gelenk der laufenden Bewegung
func punkt(b: String, p: Vector3) -> Vector3: return fig.sk.global_transform * (fig.sk.get_bone_global_pose(fig.sk.find_bone(b)) * ((_bind.get(b, Transform3D.IDENTITY) as Transform3D) * p))
func nah(p: Vector3) -> bool: return visible and st in ["steht", "aus"] and hat() and Vector2(p.x - position.x, p.z - position.z).length() < 2.7 and absf(p.y - position.y) < 2.0

# ── Kommen ──
func _komm() -> void:
	var p: Vector3 = h.held.position; var l := position.distance_to(p); t = 0.0; _hing = 0.0; visible = true
	if not visible or l > 55.0 or l < 0.01 or not is_inside_tree() or _weit_weg(p): _stelle(p, 34.0); l = position.distance_to(p)
	if l < 3.2: st = "steht"; Ton.bei("schnauben", position, 0.7); return
	st = "kommt"; Ton.bei("wiehern", position, 1.0)
func _weit_weg(p: Vector3) -> bool: return absf(position.y - p.y) > 9.0
# Platz hinter der Kamera, damit es nicht aus der Luft erscheint
func _stelle(p: Vector3, weit: float) -> void:
	var w: float = h.held.kyaw
	for m in [1.0, 0.75, 0.5, 0.3]:
		for a in [0.5, -0.5, 1.1, -1.1, 0.0, 1.7, -1.7]:
			var q: Vector3 = p + Vector3(sin(w + a), 0, cos(w + a)) * weit * m
			if W.frei(q.x, q.z, 0.8) and W.steil(q.x, q.z) > 0.8 and absf(W.H(q.x, q.z) - p.y) < 7.0 and W.wasser(q.x, q.z) < W.H(q.x, q.z) + 0.4: position = Vector3(q.x, W.H(q.x, q.z), q.z); yaw = atan2(p.x - q.x, p.z - q.z); return
	position = h._platz(p + Vector3(sin(w), 0, cos(w)) * 4.0, 0.7)
func _merke() -> void: if hat(): S.d.pferd.x = position.x; S.d.pferd.z = position.z

func schritt(dt: float) -> void:
	if h.kerker: visible = false; return
	t += dt; var p: Vector3 = h.held.position; var l := Vector2(p.x - position.x, p.z - position.z).length()
	if st == "traegt": return            # lenke() macht den Rest
	if l > 110.0 and st != "kommt": visible = false; st = "steht"; return
	visible = true; var alt := position; var v := Vector3(sin(yaw), 0, cos(yaw))
	match st:
		"kommt":
			var r := p - position; var ziel := clampf((l - 2.2) * 1.5, 1.2, 13.5); yaw = lerp_angle(yaw, atan2(r.x, r.z), 1.0 - exp(-dt * 5.0)); tempo = move_toward(tempo, ziel, dt * 9.0); _geh(Vector3(sin(yaw), 0, cos(yaw)), dt)
			_hing = _hing + dt if position.distance_to(alt) < tempo * dt * 0.4 else maxf(0.0, _hing - dt)
			if _hing > 0.7 or t > 9.0: _hing = 0.0; _stelle(p, minf(10.0, l * 0.5) if t < 9.0 else 4.0); t = minf(t, 7.5)
			if l < 2.9: st = "aus"; t = 0.0; Ton.bei("schnauben", position, 0.7); _merke(); if not hat(): _schenke()
		"aus":
			tempo = move_toward(tempo, 0.0, dt * 9.0); _geh(v, dt); if tempo <= 0.0: st = "steht"; _merke()
		"flieht":
			tempo = move_toward(tempo, 11.0, dt * 12.0); _geh(v, dt); if t > 2.6: st = "aus"
		"steht":
			tempo = 0.0; _laune -= dt
			if _laune < 0.0: _laune = randf_range(7.0, 16.0); fig.spiel("steh2" if fig.akt == "steh" else "steh"); if l < 18.0 and randf() < 0.5: Ton.bei("schnauben", position, 0.4)
	position.y = W.H(position.x, position.z); _bewegt(dt, l)
func _geh(v: Vector3, dt: float) -> void:
	var weg_ := tempo * dt; var n := maxi(1, ceili(weg_ / 0.28))
	for i in n: position = W.geh(position, v * weg_ / n, 0.5)
	var vorn := position + v * 1.15; var s := W.schieb(vorn, 0.28) - vorn; s.y = 0.0
	if s.length_squared() > 1e-5: position = W.geh(position, s.limit_length(0.14), 0.5)
func _bewegt(dt: float, l: float) -> void:
	fig.rotation.y = yaw; fig.rotation.z = lerpf(fig.rotation.z, clampf(_kr * tempo * 0.010, -0.16, 0.16), minf(1.0, dt * 6.0))
	if tempo > 0.25:
		var g := "geh" if tempo < 2.4 else "trab" if tempo < 7.2 else "lauf"; fig.spiel(g, clampf(tempo / 1.2, 0.6, 1.9) if g == "geh" else clampf(tempo / 3.4, 0.7, 1.8) if g == "trab" else clampf(tempo / 11.5, 0.72, 1.15))
	elif not fig.akt in ["steh", "steh2"]: fig.spiel("steh")
	fig.schritt(dt, l if st != "traegt" else 0.0); _hufe(l); if l < 26.0: _zieh()
# Hufschlag im Takt der Gangart, je nach Boden weich oder hart
func _hufe(l: float) -> void:
	if not TAKTE.has(fig.akt) or fig.ap.assigned_animation != fig.akt: return
	var ph: float = fposmod(fig.ap.current_animation_position / fig.dauer(fig.akt), 1.0); var a := _ph; _ph = ph
	for k in TAKTE[fig.akt]:
		if not (a < k and ph >= k or ph < a and (k > a or k <= ph)): continue
		var bo := Ton.untergrund(position); var la := 0.30 if fig.akt == "geh" else 0.46 if fig.akt == "trab" else 0.52
		if bo == "wasser": Ton.schritt("wasser", true, position, 1.3); if tempo > 3.0: h.fx("platsch", Vector3(position.x, W.wasser(position.x, position.z) + 0.05, position.z))
		elif l < 45.0: var n := "huf_h" if bo in ["stein", "kies", "holz"] else "huf_w"; if st == "traegt": Ton.spiel(n, la)
		else: Ton.bei(n, position, la * 1.2)
		if tempo > 5.0 and l < 30.0 and k == TAKTE[fig.akt][0]: h.held._wirbel(position - Vector3(sin(yaw), 0, cos(yaw)) * 0.6, bo)
		return
# Zügel: vom Gebiss zur Hand oder, ohne Reiter, zum Knauf
func _zieh() -> void:
	_zuegel.clear_surfaces(); var ziel := punkt(RUMPF, KNAUF); if st == "traegt" and _auf >= 1.0: ziel = h.held.zuegelhand()
	_zuegel.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [1.0, -1.0]:
		var a := punkt("Horse_Head", GEBISS * Vector3(s, 1, 1)); var hals := Vector3(cos(yaw), 0, -sin(yaw)) * s; var alt := a
		for i in range(1, 9):
			var q := i / 8.0; var p := a.lerp(ziel, q) + hals * sin(q * PI) * 0.10 - Vector3(0, sin(q * PI) * 0.09, 0); var b := Vector3(0, 0.011, 0)
			for x in [alt - b, p - b, p + b, alt - b, p + b, alt + b]: _zuegel.surface_set_normal((hals + Vector3(0, 0.5, 0)).normalized()); _zuegel.surface_add_vertex(x)
			alt = p
	_zuegel.surface_end()

# ── Reiten ──
func auf() -> void:
	var he = h.held; if he.reitet or he.st != "frei" or he.schwimmt: return
	st = "traegt"; tempo = 0.0; _kr = 0.0; _auf = 0.0; _von = he.position; he.reitet = self; he.position = position; he.yaw = yaw; he.tempo = 0.0; he.wehr = 0; Ton.spiel("zeug", 0.5); Ton.spiel("schnauben", 0.4)
	if not S.d.has("tipp_reit"): S.d["tipp_reit"] = 1; S.sag("Schieb den Stick ganz durch, dann galoppiert %s. Ein Hieb springt vom Sattel aus auf den Gegner." % name_())
# art 0: sofort und an Ort und Stelle, 1: neben das Pferd absitzen, 2: Sprungangriff aus dem Sattel
func ab(art := 1) -> void:
	var he = h.held; if he.reitet != self: return
	he.reitet = null; he.fig.position = Vector3.ZERO; he.fig.rotation.z = 0.0; he.luft = 0.0; he.st = "frei"; he.t = 0.0; he.puste_t = 0.0; _auf = 1.0; st = "aus" if tempo > 0.5 else "steht"; t = 0.0; _laune = 8.0; _merke()
	for f in he.fuss: f.fest = false; f.w = Vector3.ZERO
	if art == 2: he.tempo = 6.6; return
	he.tempo = 0.0; if art == 0: return
	tempo = minf(tempo, 2.5); Ton.spiel("zeug", 0.4)
	for w in [1.57, -1.57, 2.4, -2.4, PI, 0.0]:
		for d in [1.0, 1.4]:
			var q: Vector3 = position + Vector3(sin(yaw + w), 0, cos(yaw + w)) * d
			if W.frei(q.x, q.z, 0.38) and absf(W.H(q.x, q.z) - position.y) < 1.0: he._sp = {"von": position, "nach": Vector3(q.x, W.H(q.x, q.z), q.z), "a": 0.12, "d": 0.36, "h": 0.62}; he.st = "sprung"; he.fig.spiel("renn", 0.25); return
func abwurf() -> void:
	ab(1); h.ui.zahl(h.held.position + Vector3(0, 2.2, 0), "Abgeworfen!", Color(1, 0.55, 0.25)); Ton.bei("wiehern", position, 1.0); st = "flieht"; t = 0.0; yaw += PI * (0.8 if randf() < 0.5 else -0.8)
# true = der Held sitzt noch im Sattel
func lenke(dt: float, e: Dictionary) -> bool:
	var he = h.held
	if h.kerker or he.fessel > 0.0 or he.st in ["tod", "treffer", "wank", "satz"]: ab(0); return false
	_auf = minf(1.0, _auf + dt / 0.38); var spielt: bool = h.zustand == "spiel"
	if spielt and _auf >= 1.0 and he.st == "frei":
		if e.rolle or he._zauberwahl(e) != "": ab(0); return false
		if e.schlag:
			var v0 := tempo; ab(2); if he._satz(): he._sp["h"] = 0.75
			elif v0 < 5.0: he.tempo = 0.0
			return false
		if e.trank: he.trink()
	if he.st == "trink" and he.t > 0.9: he.st = "frei"
	var v: Vector2 = e.lauf if spielt and _auf >= 1.0 else Vector2.ZERO; var l := minf(1.0, v.length()); var w: float = he.kyaw + PI; var b := Vector3(sin(w), 0, cos(w)) * v.y + Vector3(-cos(w), 0, sin(w)) * v.x
	position = he.position; var alt := position
	if he.st == "sprung":
		var q: float = minf(1.0, he.t / float(he._sp.d)); position = (he._sp.von as Vector3).lerp(he._sp.nach, q); he.luft = 4.0 * float(he._sp.a) * q * (1.0 - q); fig.position.y = he.luft; fig.rotation.x = lerpf(-0.30, 0.26, q); _kr = 0.0
		if q >= 1.0: he.st = "frei"; he.luft = 0.0; fig.position.y = 0.0; fig.rotation.x = 0.0; he.wackel = maxf(he.wackel, 0.2); var bo := Ton.untergrund(position); Ton.spiel("huf_h" if bo in ["stein", "kies"] else "huf_w", 0.8); he._wirbel(position, bo); _hupf = 0.4
	else:
		var tief := W.wasser(position.x, position.z) - W.H(position.x, position.z); var ziel := 0.0; var om := lerpf(3.6, 2.0, clampf(tempo / SPITZE, 0.0, 1.0)); var d := 0.0
		if l > 0.08:
			ziel = SPITZE if l > 0.9 and e.renn else lerpf(1.2, 6.4, l); d = angle_difference(yaw, atan2(b.x, b.z)); if absf(d) > 1.7 and tempo > 2.5: ziel *= 0.25
			if tief > 0.5: ziel *= 0.45
		tempo = move_toward(tempo, ziel, dt * (6.5 if ziel > tempo else 10.0)); _kr = lerpf(_kr, clampf(d * 4.5, -om, om), 1.0 - exp(-dt * 9.0)); yaw = wrapf(yaw + _kr * dt, -PI, PI); var vor := Vector3(sin(yaw), 0, cos(yaw))
		_hupf -= dt; he.tempo = tempo; he.yaw = yaw
		if tempo > 3.5 and l > 0.6 and absf(d) < 0.5 and _hupf <= 0.0:
			_hupf = 0.05; if he._huepf(vor): Ton.spiel("schnauben", 0.35)
		if he.st == "frei":
			_geh(vor, dt); var echt := Vector2(position.x - alt.x, position.z - alt.z).length() / maxf(dt, 0.001); if echt < tempo * 0.6: tempo = lerpf(tempo, echt, minf(1.0, dt * 5.0))
	position.y = maxf(W.H(position.x, position.z), W.wasser(position.x, position.z) - 1.0); he.position = position; he.yaw = yaw; he.tempo = tempo; _bewegt(dt, 0.0); return true

# ── Das Geschenk ──
func _schenke() -> void:
	h.ui.rede("Ein Rappe ohne Reiter", ["*Er ist gesattelt und bleibt vor dir stehen, als hätte er dich gesucht. An der Packtasche hängt ein Zettel.*", "»Er gehörte meinem Bruder und frisst mir die Bienenwiese leer. Dein Weg ist noch weit, nimm ihn mit. Liesel«", ["*Auf dem Sattelblatt ist noch Platz für einen Namen.*", [NAMEN[0], 0], [NAMEN[1], 1], [NAMEN[2], 2], [NAMEN[3], 3]]], func(a):
		S.d["pferd"] = {"n": NAMEN[int(a) if a != null else 0], "x": position.x, "z": position.z}; Ton.spiel("wiehern", 0.7); S.sag("%s gehört jetzt zu dir" % name_(), "gross"); S.sag("%s ruft %s, wo immer du draußen bist. Tritt neben das Pferd, um aufzusitzen." % ["Das Hufeisen oben rechts" if h.ui.touch else "Die Taste H", name_()]); h.sichern_bald())

static func hufeisen(c: CanvasItem, z: Vector2, r: float, f := Color.WHITE) -> void:
	for u in 2:
		var fa := Color(0.05, 0.03, 0.03, 0.9) if u == 0 else Color(1.0, 0.88, 0.58) * f; var b := r * (0.62 if u == 0 else 0.40); var pt := PackedVector2Array(); for i in 21: var w := lerpf(-PI * 1.30, PI * 0.30, i / 20.0); pt.append(z + Vector2(cos(w) * 0.80, sin(w) * 0.92 + 0.06) * r)
		c.draw_polyline(pt, fa, b, true); for q in [pt[0], pt[20]]: c.draw_circle(q, b * 0.62, fa)
	if r > 8.0: for i in 6: var w := lerpf(-PI * 1.12, PI * 0.12, i / 5.0); c.draw_circle(z + Vector2(cos(w) * 0.80, sin(w) * 0.92 + 0.06) * r, r * 0.085, Color(0.20, 0.12, 0.07))
