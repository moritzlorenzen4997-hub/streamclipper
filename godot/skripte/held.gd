class_name Held extends Node3D
# Spielfigur: Bewegung, Kampf, Kamera
var fig: Figur
var kam: Camera3D
var yaw := 0.0
var kyaw := 0.0
var kpitch := -0.12
var kdist := 4.0
var kd := 4.0
var st := "frei"
var t := 0.0
var dauer := 0.5
var kombo := 0
var tempo := 0.0
var richt := Vector3.ZERO
var getroffen := false
var gewirkt := false
var schutz := 0.0
var fluch := 0.0
var brand := 0.0
var letzter := 0.0
var wackel := 0.0
var schritt_t := 0.0
var umhang: ShaderMaterial
var flamme: ShaderMaterial
var flm: Node3D
var klinge: MeshInstance3D
var waffe: MeshInstance3D
var zug := Vector3.ZERO
var rampe := 0.0
var bar := 0.0
var schwimmt := false
var spur: MeshInstance3D
var h: Haupt

func _init(haupt: Haupt) -> void:
	h = haupt; fig = Figur.neu("alt/held"); add_child(fig); kam = Camera3D.new(); kam.fov = 64; kam.near = 0.1; kam.far = 2400; h.add_child(kam)
	for m in fig.netze:
		m.lod_bias = 0.7
		if m.name == "Umhang":
			umhang = ShaderMaterial.new(); umhang.shader = load("res://shader/umhang.gdshader"); umhang.set_shader_parameter("bild", (m.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture); m.material_override = umhang
		elif m.name == "Klinge": klinge = m; var k: StandardMaterial3D = m.mesh.surface_get_material(0).duplicate(); k.emission_enabled = true; k.emission = Color(0.30, 0.05, 0.55); k.emission_energy_multiplier = 0.7; m.set_surface_override_material(0, k)
		else:
			for s in m.mesh.get_surface_count(): (m.mesh.surface_get_material(s) as BaseMaterial3D).vertex_color_use_as_albedo = true
	var b := BoneAttachment3D.new(); b.bone_name = "b7"; fig.sk.add_child(b); flm = Node3D.new(); b.add_child(flm); flm.position = Vector3(0, -0.075, 0.012)
	flamme = ShaderMaterial.new(); flamme.shader = load("res://shader/flamme.gdshader"); flamme.set_shader_parameter("rausch", h.u.rausch)
	for w in [0.0, PI * 0.5]:
		var q := QuadMesh.new(); q.size = Vector2(1.02, 0.34 if w == 0.0 else 0.2); q.subdivide_width = 6; var m := MeshInstance3D.new(); m.mesh = q; m.material_override = flamme; m.rotation = Vector3(0, -PI / 2, 0) if w == 0.0 else Vector3(0, -PI / 2, PI / 2); m.rotation.y = -PI / 2; if w > 0.0: m.rotation = Vector3(-PI / 2, -PI / 2, 0)
		m.position = Vector3(0, 0.20 if w == 0.0 else 0.13, 0.58); m.cast_shadow = 0; flm.add_child(m)
	ruest()

func ruest() -> void:
	if waffe: waffe.get_meta("halter").queue_free(); waffe = null
	var w: Dictionary = S.waffe(); klinge.visible = w.m == ""
	flm.scale = Vector3.ONE if w.m == "" else Vector3(1, 1, 0.8)
	if w.m != "": waffe = fig.gib(w.m, "b7", Vector3(PI / 2, 0, 0), Vector3(0, -0.075, 0.03), 1.2)
	var f: Array = {"glut": [Color(1, 0.8, 0.4), Color(1.0, 0.25, 0.03)], "dornen": [Color(0.8, 1, 0.6), Color(0.15, 0.6, 0.1)], "geist": [Color(0.8, 1, 1), Color(0.1, 0.5, 0.8)], "koenig": [Color(1, 0.95, 0.7), Color(0.9, 0.6, 0.1)]}.get(S.waffending().get("id", ""), [Color(0.72, 0.28, 1), Color(0.30, 0.04, 0.70)]); flamme.set_shader_parameter("innen", f[0]); flamme.set_shader_parameter("aussen", f[1])

func setz(p: Vector3, y := 0.0) -> void: position = Vector3(p.x, W.H(p.x, p.z), p.z); yaw = y; kyaw = y + PI; kd = 1.5; zug = Vector3.ZERO

func schaden(n: float, von: Vector3, art := "") -> void:
	if schutz > 0.0 or S.d.hp <= 0.0 or h.zustand != "spiel": return
	if st == "rolle" and t < 0.42: h.ui.zahl(position + Vector3(0, 1.9, 0), "Ausgewichen", Color(0.75, 0.9, 1)); return
	n *= (1.0 - S.abwehr()) * (0.9 if S.hat("marke") else 1.0); S.d.hp = maxf(0.0, S.d.hp - n); wackel = maxf(wackel, 0.25 + n * 0.012); h.ui.zahl(position + Vector3(0, 1.8, 0), str(roundi(n)), Color(1, 0.35, 0.3)); h.ui.rot = 1.0; Ton.spiel("hurt"); schutz = 0.35
	if art == "fluch": fluch = 8.0 * (0.5 if S.hat("ring") else 1.0)
	if art == "brand": brand = 3.0
	h.fx("blut", position + Vector3(0, 1.2, 0))
	if S.d.hp <= 0.0: st = "tod"; t = 0.0; leiche = Tod.neu(h, self, fig, {"art": "held", "yaw": yaw, "von": von, "wucht": clampf(n / 60.0, 0.0, 1.0)}); h.held_tot()
	elif n > 5.0 and st != "schlag": st = "treffer"; t = 0.0; fig.in_zeit("treffer", 0.4)

func schritt(dt: float, e: Dictionary) -> void:
	if leiche and st == "tod": leiche.schritt(dt); _kamera(dt, e); return
	elif leiche: leiche.loesen(); leiche = null
	t += dt; letzter += dt; schutz = maxf(0.0, schutz - dt); rampe = maxf(0.0, rampe - dt * 2.0); var d := S.d
	if fluch > 0.0: fluch -= dt; d.hp = maxf(1.0, d.hp - dt * 1.6)
	if brand > 0.0: brand -= dt; d.hp = maxf(1.0, d.hp - dt * 4.0)
	if st != "tod": d.mp = minf(S.max_mp(), d.mp + dt * (3.2 if fluch <= 0.0 else 0.8))
	if st != "tod" and h.ruhig: d.hp = minf(S.max_hp(), d.hp + dt * 1.1)
	var v: Vector2 = e.lauf; var l := minf(1.0, v.length()); var w := kyaw + PI
	var b := Vector3(sin(w), 0, cos(w)) * v.y + Vector3(-cos(w), 0, sin(w)) * v.x
	var frei := st == "frei"; var tief := W.wasser(position.x, position.z) - position.y; schwimmt = tief > 0.9
	if h.zustand != "spiel": l = 0.0; frei = false
	elif st != "tod":
		if e.rolle and (frei or (st == "schlag" and t / dauer > 0.45)) and not schwimmt:
			st = "rolle"; t = 0.0; Ton.spiel("roll"); fig.in_zeit("rolle", 0.6)
			if l > 0.15: yaw = atan2(b.x, b.z)
		elif e.schlag and (frei or (st == "schlag" and t / dauer > 0.6)):
			var wf: Dictionary = S.waffe(); kombo = (kombo + 1) % 3 if letzter < 0.55 or st == "schlag" else 0; st = "schlag"; t = 0.0; dauer = (0.68 if kombo == 2 else 0.5) / float(wf.t); getroffen = false; gewirkt = false; fig.in_zeit(["hieb", "hieb2", "hieb3"][kombo], dauer); var z = h.naechster(position, 5.0, yaw if l < 0.15 else atan2(b.x, b.z), -0.2)
			if z: yaw = atan2(z.position.x - position.x, z.position.z - position.z)
			elif l > 0.15: yaw = atan2(b.x, b.z)
		elif e.magie and frei:
			var ko := 18.0 * (0.67 if S.hat("glas") else 1.0)
			if d.mp >= ko:
				d.mp -= ko; st = "magie"; t = 0.0; gewirkt = false; fig.in_zeit("magie", 0.75); Ton.spiel("cast"); var z = h.naechster(position, 24.0, kyaw + PI, 0.3); yaw = atan2(z.position.x - position.x, z.position.z - position.z) if z else kyaw + PI
			else: S.sag("Zu wenig Schattenkraft")
		elif e.trank and frei: trink()
	var g := 0.0; var laufart := "steh"
	match st:
		"frei":
			if l > 0.08:
				var ziel := 6.8 if l > 0.9 and e.renn else 4.6 * l; ziel *= 0.55 if schwimmt or tief > 0.45 else 1.0; ziel *= 0.8 if fluch > 0.0 else 1.0; tempo = lerpf(tempo, ziel, minf(1, dt * 8)); yaw = lerp_angle(yaw, atan2(b.x, b.z), minf(1.0, dt * 11.0)); g = tempo
			else: tempo = lerpf(tempo, 0.0, minf(1, dt * 12)); g = tempo
			laufart = "steh" if tempo < 0.35 else "geh" if tempo < 2.6 else "lauf" if tempo < 5.6 else "renn"
			fig.spiel(laufart, 1.0 if laufart == "steh" else tempo / {"geh": 1.5, "lauf": 4.4, "renn": 6.6}[laufart])
		"rolle":
			g = lerpf(9.4, 3.6, t / 0.6)
			if t > 0.6: st = "frei"; tempo = 3.0
		"schlag":
			var q := t / dauer; g = 4.4 if q > 0.15 and q < 0.45 else 0.2; if h.naechster(position, 1.3, yaw, 0.0): g *= 0.1
			if q > 0.26 and not gewirkt: gewirkt = true; Ton.spiel("swing", 0.8); rampe = 1.0
			if q > 0.36 and not getroffen: getroffen = true; h.hieb(self)
			if q >= 1.0: st = "frei"; letzter = 0.0; tempo = 0.0
		"magie":
			if t > 0.32 and not gewirkt: gewirkt = true; h.geschoss(position + Vector3(sin(yaw) * 0.7, 1.35, cos(yaw) * 0.7), yaw, h.naechster(position, 24.0, yaw, 0.5), S.schaden() * 1.35, true)
			if t > 0.75: st = "frei"
		"treffer": if t > 0.4: st = "frei"
		"trink":
			if t > 0.9: st = "frei"
		"tod": pass
	var alt := position
	if g > 0.02 and st != "tod" and h.zustand == "spiel": position = W.geh(position, Vector3(sin(yaw), 0, cos(yaw)) * g * dt, 0.38)
	if st != "tod" and h.zustand == "spiel": _ausweichen(dt)
	if stoss.length_squared() > 0.05: position = W.geh(position, stoss * dt, 0.38); stoss = stoss.lerp(Vector3.ZERO, minf(1.0, dt * 6.0))
	position.y = maxf(W.H(position.x, position.z), W.wasser(position.x, position.z) - 1.15)
	var echt := (position - alt).length() / maxf(dt, 0.001); fig.rotation.y = yaw
	schritt_t += minf(echt, 9.0) * dt
	if schritt_t > 1.55 and st == "frei": schritt_t = 0.0; Ton.schritt("wasser" if tief > 0.02 else "stein" if h.kerker or W.mask(position.x, position.z, 1) > 0.4 else "erde" if W.mask(position.x, position.z, 0) > 0.4 else "gras", laufart == "renn"); if tief > 0.02: h.fx("platsch", Vector3(position.x, W.wasser(position.x, position.z) + 0.05, position.z))
	fig.schritt(dt, 0.0)
	var lok := Vector3(sin(yaw), 0, cos(yaw)); zug = zug.lerp(Vector3(sin(Time.get_ticks_msec() * 0.0011) * 0.05, 0, -clampf(echt * 0.13, 0.0, 0.85)), minf(1, dt * 6)); umhang.set_shader_parameter("zug", zug); umhang.set_shader_parameter("schwung", 0.18 + minf(echt, 7.0) * 0.08); lok = lok
	flamme.set_shader_parameter("kraft", (0.55 if S.waffe().m == "" else 0.25) + rampe * 0.8 + (0.35 if int(d.ruf) < -30 else 0.0))
	_kamera(dt, e)

var seite := 1.0
var leiche: Tod = null
var schulter := 1.0
var stoss := Vector3.ZERO
const LANG := {"pferd": 0.95, "kuh": 0.85, "baer": 0.75, "reh": 0.6, "eber": 0.45, "schwein": 0.45, "schaf": 0.4, "ziege": 0.4, "wolf": 0.5, "graumaul": 0.9}
# Abstand eines Punkts zum Körper eines Wesens (liegende Kapsel bei Vierbeinern)
func _leib(w, p: Vector3) -> Vector3:
	var l: float = LANG.get(w.art, 0.0); var v := Vector3(sin(w.yaw), 0, cos(w.yaw)); var d: Vector3 = p - w.position; d.y = 0; var a := clampf(d.dot(v), -l, l); return d - v * a
func _ausweichen(dt: float) -> void:
	# nicht durch Tiere, Gegner und Leute hindurchlaufen
	for w in h.wesen:
		if absf(w.position.x - position.x) > 3.2 or absf(w.position.z - position.z) > 3.2 or not w.lebt(): continue
		var d := _leib(w, position); var r: float = w.rad + 0.30; var l := d.length()
		if l < r and l > 0.001 and (st != "rolle" or w.a.has("tier")):
			position = W.geh(position, d / l * (r - l) * minf(1.0, dt * 16.0), 0.38); if w.a.has("tier"): w.position = W.geh(w.position, -d / l * (r - l) * minf(1.0, dt * 6.0), 0.3)
	for b in h.leute.values():
		if absf(b.position.x - position.x) > 1.0 or absf(b.position.z - position.z) > 1.0 or not b.lebt(): continue
		var d: Vector3 = position - b.position; d.y = 0; var l := d.length(); if l < 0.62 and l > 0.001: position = W.geh(position, d / l * (0.62 - l) * minf(1.0, dt * 12.0), 0.38)
var _aus := []
func _platz_kamera() -> void:
	# wer der Kamera im Weg steht, wird ausgeblendet und wirft nur noch Schatten
	var k := kam.global_position; var kopf := position + Vector3(0, 1.4, 0); var neu := []; var l: Array = h.wesen + h.leute.values(); if h.hund: l.append(h.hund)
	for w in l:
		if absf(w.position.x - k.x) > 5.0 or absf(w.position.z - k.z) > 5.0: continue
		var hoch_: float = w.hoch if "hoch" in w else 1.85 if not w is Hund else 0.8; if k.y > w.position.y + hoch_ + 0.5: continue
		var r: float = (w.rad if "rad" in w else 0.35) + 0.45; var weg := false; if "tot" in w and w.tot: hoch_ = 0.3
		for i in 3: var q := k.lerp(kopf, i * 0.17); var d: Vector3 = _leib(w, q) if w is Wesen else Vector3(q.x - w.position.x, 0, q.z - w.position.z); if d.length() < r and q.y < w.position.y + hoch_ + 0.35: weg = true
		if weg: neu.append(w)
	for w in _aus: if is_instance_valid(w) and not w in neu and w.fig: w.fig.schatten_nur(false)
	for w in neu: if not w in _aus: w.fig.schatten_nur(true)
	_aus = neu

func trink() -> void:
	if S.hab("trank") < 1: S.sag("Kein Heiltrank mehr"); return
	if S.d.hp >= S.max_hp() - 1: S.sag("Du bist gesund"); return
	S.nimm("trank", -1); st = "trink"; t = 0.0; fig.in_zeit("trink", 0.9); Ton.spiel("potion"); S.d.hp = minf(S.max_hp(), S.d.hp + S.max_hp() * 0.45); fluch = 0.0; h.fx("heil", position + Vector3(0, 1, 0))

func _kamera(dt: float, e: Dictionary) -> void:
	kyaw = wrapf(kyaw - e.blick.x, -PI, PI); kpitch = clampf(kpitch - e.blick.y, -1.1, 0.55); wackel = maxf(0.0, wackel - dt * 1.6)
	if h.zustand == "rede" and h.partner != null and is_instance_valid(h.partner):
		var q: Vector3 = h.partner.position; yaw = lerp_angle(yaw, atan2(q.x - position.x, q.z - position.z), minf(1, dt * 6)); kyaw = lerp_angle(kyaw, yaw + PI + 0.42, minf(1, dt * 4)); kpitch = lerpf(kpitch, -0.02, minf(1, dt * 4))
	var ziel := position + Vector3(0, 1.62, 0); var d := Basis(Vector3.UP, kyaw) * (Basis(Vector3.RIGHT, kpitch) * Vector3(0, 0, 1)); var re := Basis(Vector3.UP, kyaw) * Vector3(1, 0, 0); var weit := kdist if h.zustand != "rede" else 2.3
	# über die Schulter schauen, auf der mehr Platz ist
	var fr := W.strahl(ziel, (d * 1.6 + re).normalized(), 2.6); var fl := W.strahl(ziel, (d * 1.6 - re).normalized(), 2.6)
	if fr < 2.3 and fl > fr + 0.3: seite = -1.0
	elif fl < 2.3 and fr > fl + 0.3 or fr >= 2.6: seite = 1.0
	schulter = lerpf(schulter, seite, minf(1.0, dt * 4.0)); var sr := W.strahl(ziel, re * signf(schulter), 0.9); re *= schulter * (0.42 if sr >= 0.9 else clampf(sr - 0.4, 0.0, 0.42))
	var l := W.strahl(ziel + re, d, weit); kd = minf(l, lerpf(kd, l, minf(1.0, dt * 5.0))) if l < kd else lerpf(kd, l, minf(1.0, dt * 4.0))
	var p := ziel + re * minf(1.0, kd / 2.0) + d * kd; p.y = maxf(p.y, maxf(W.H(p.x, p.z), W.wasser(p.x, p.z)) + 0.3)
	var s := wackel * wackel * 0.16; kam.position = p + Vector3(randf_range(-s, s), randf_range(-s, s), 0); kam.look_at(p - d * 5.0 + Vector3(0, 0, 0)); fig.visible = kd > 0.9; _platz_kamera()
