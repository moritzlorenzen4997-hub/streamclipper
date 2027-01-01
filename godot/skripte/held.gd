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
var umhang: ShaderMaterial
var flamme: ShaderMaterial
var flm: Node3D
var klinge: MeshInstance3D
var waffe: MeshInstance3D
var zug := Vector3.ZERO
var rampe := 0.0
var bar := 0.0
var schwimmt := false
var _flieh := 0.0
var _yalt := 0.0
var spur: MeshInstance3D
var h: Haupt
var cd := {}                 # Zauber -> Restsekunden
var wirkt := ""              # laufender Zauber
var schlagnr := 0            # zählt Hiebe, damit Gegner je Hieb einmal reagieren
var sturm := false           # dieser dritte Schlag entfesselt den Tornado
var sperre := 0.0            # Atempause nach dem Rundumschlag
var dreh := 0.0             # Körperdrehung beim Rundumschlag

func _init(haupt: Haupt) -> void:
	h = haupt; fig = Figur.neu("alt/held"); add_child(fig); kam = Camera3D.new(); kam.fov = 64; kam.near = 0.1; kam.far = 6500; h.add_child(kam)
	var fein := func(q: int) -> void: for m in fig.netze: m.lod_bias = [0.10, 0.22, 0.6][q] if m.name == "Umhang" else [0.06, 0.09, 0.25][q]
	fein.call(h.u.qual); h.u.detail.connect(fein)
	for m in fig.netze:
		if m.name == "Umhang":
			umhang = ShaderMaterial.new(); umhang.shader = load("res://shader/umhang.gdshader"); umhang.set_shader_parameter("bild", (m.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture); m.material_override = umhang
		elif m.name == "Klinge": klinge = m; var k: StandardMaterial3D = m.mesh.surface_get_material(0).duplicate(); k.emission_enabled = true; k.emission = Color(0.30, 0.05, 0.55); k.emission_energy_multiplier = 0.7; m.set_surface_override_material(0, k)
		else:
			for s in m.mesh.get_surface_count(): (m.mesh.surface_get_material(s) as BaseMaterial3D).vertex_color_use_as_albedo = true
	flamme = ShaderMaterial.new(); flamme.shader = load("res://shader/flamme.gdshader"); flamme.set_shader_parameter("rausch", h.u.rausch); flm = Klingenfeuer.saebel(fig, klinge, flamme)
	ruest()

func ruest() -> void:
	if waffe: waffe.get_meta("halter").queue_free(); waffe = null
	var w: Dictionary = S.waffe(); klinge.visible = w.m == ""
	var bo: bool = w.art == "bogen"; if w.m != "": waffe = fig.gib(w.m, "b7", Vector3(PI / 2, 0, 0) if not bo else Vector3(0, PI, 0), Vector3(0, -0.075, 0.03 if w.art != "stab" else 0.18), 1.2 if w.art != "stab" else 0.85)
	flm.visible = w.m == ""; if waffe and not bo: Klingenfeuer.waffe(waffe, String(S.waffending().typ), flamme)
	var fi: Dictionary = S.d.figur; var um: Array = load("res://skripte/ui_neu.gd").UMHANG; umhang.set_shader_parameter("farbe", um[clampi(int(fi.get("umhang", 0)), 0, um.size() - 1)][1]); fig.scale = Vector3.ONE * clampf(float(fi.get("gr", 1.0)), 0.9, 1.1)
	var f: Array = Zauber.farben(); flamme.set_shader_parameter("innen", f[0]); flamme.set_shader_parameter("aussen", f[1])

func setz(p: Vector3, y := 0.0) -> void: position = Vector3(p.x, W.H(p.x, p.z), p.z); yaw = y; kyaw = y + PI; kd = 1.5; zug = Vector3.ZERO; fessel = 0.0; _boden()

# ── Im Sattel: Das Pferd lenkt (pferd.gd), hier sitzt nur die Figur ──
var reitet = null
var _rk := 0.0                # Kamera: 0 zu Fuß, 1 im Sattel
func zuegelhand() -> Vector3: return fig.sk.global_transform * fig.sk.get_bone_global_pose(_knochen("b10")).origin
func _sitz(dt: float) -> void:
	var gr := fig.scale.y; var sz: Vector3 = reitet.punkt(Pferd.RUMPF, Pferd.SITZ); var eil := clampf(reitet.tempo / Pferd.SPITZE, 0.0, 1.0)
	if st != "trink": fig.spiel("steh")
	fig.schritt(dt, 0.0); fig.rotation = Vector3(0.0, yaw, reitet.fig.rotation.z * 0.6); var ort := sz - position - Vector3(0, 0.87 * gr, 0); var a: float = reitet._auf
	if a < 1.0: var q := smoothstep(0.0, 1.0, a); ort = (reitet._von - position as Vector3).lerp(ort, q) + Vector3(0, sin(q * PI) * 0.35, 0)
	fig.position = ort; if a < 0.55: return
	# Oberkörper vor, im Galopp tiefer; Füße in die Bügel, eine Hand am Zügel, die Klinge seitlich nach hinten
	var sk := fig.sk; var vor := 0.05 + 0.30 * eil * eil; for b in ["b1", "b2"]: var k := _knochen(b); sk.set_bone_pose_rotation(k, sk.get_bone_pose_rotation(k) * Quaternion(Vector3.RIGHT, vor * 0.5))
	var n := _knochen("b3"); sk.set_bone_pose_rotation(n, sk.get_bone_pose_rotation(n) * Quaternion(Vector3.RIGHT, -vor * 0.6)); var inv := sk.global_transform.affine_inverse()
	for s in [1.0, -1.0]:
		var z: Vector3 = inv * (reitet.punkt(Pferd.RUMPF, Pferd.BUEGEL * Vector3(s, 1, 1)) + Vector3(0, 0.10, 0)); z.z -= 0.05
		_glied("b0", ["b11", "b12", "b13"] if s > 0.0 else ["b14", "b15", "b16"], z, Vector3(0.75 * s, 0.25, 1.0), Basis(Vector3.UP, 0.30 * s) * Basis(Vector3.RIGHT, -0.12), 1.0, 0.42, 0.41)
	if st == "trink": return
	var hz: Vector3 = inv * reitet.punkt(Pferd.RUMPF, Pferd.KNAUF + Vector3(-0.05, 0.17, 0.02)); _arm(["b8", "b9", "b10"], hz, Vector3(-1, -0.7, -0.4), Basis(Vector3.RIGHT, -0.9), 1.0)
	var kl := Vector3(0.42, -0.30 + 0.25 * eil, -0.86).normalized(); _arm(["b5", "b6", "b7"], Vector3(0.44, 1.02 + 0.10 * eil, -0.10), Vector3(0.7, 0.1, -1), Basis(Quaternion(Vector3.BACK, kl)), 1.0)

# ── Springen: Wer auf einen Zaun, Stamm oder eine Bank zuläuft, setzt von selbst hinüber. Ein Hieb aus vollem Lauf wird zum Sprungangriff ──
var luft := 0.0               # Höhe über dem Boden, nur die Figur hebt ab, position bleibt am Grund
var satz_cd := 0.0
var _sp := {"von": Vector3.ZERO, "nach": Vector3.ZERO, "a": 0.0, "d": 0.5}
var _spt := 0.0
func fliegt() -> bool: return st == "sprung" or st == "satz" and not getroffen
func _boden() -> void:
	if reitet: reitet.ab(0)
	luft = 0.0; fig.position.y = 0.0; for f in fuss: f.fest = false; f.w = Vector3.ZERO
	if st in ["sprung", "satz"]: st = "frei"; t = 0.0
# Sprung über das, was in Richtung v im Weg steht; false = nichts da oder zu hoch
var _spk := 0.0               # Sprungknopf: gilt noch einen Augenblick nach, damit ein zu früher Druck zählt
func _huepf(v: Vector3) -> bool:
	if W.kerker or schwimmt or fluch > 0.0 and tempo < 2.0: return false
	var y := W.HL(position.x, position.z); var weit := 0.50 + tempo * 0.09 if reitet == null else 1.15 + tempo * 0.10; var oben := 0.0; var da := false; var s := 0.30
	while s < (4.0 if reitet == null else 6.0):
		var p := position + v * s; if W.hoch_hier(p.x, p.z, 0.30) >= 99.0: return false
		var k := W.hoch_hier(p.x, p.z, 0.10)
		if k > 0.0: da = true; oben = maxf(oben, W.HL(p.x, p.z) + k - y)
		elif da:
			if W.frei(p.x, p.z, 0.42 if reitet == null else 0.85): return absf(W.HL(p.x, p.z) - y) < 1.2 and W.steil(p.x, p.z) > 0.72 and _ab(p, maxf(0.55, oben - 0.12))
		elif s > weit: break
		s += 0.15
	return false
func _ab(p: Vector3, a: float) -> bool:
	if a > 1.75: return false
	_sp = {"von": position, "nach": p, "a": a, "d": clampf(maxf(position.distance_to(p) / maxf(tempo, 4.2), 2.0 * sqrt(2.0 * a / 19.0)), 0.40, 0.95)}
	st = "sprung"; t = 0.0; yaw = atan2(p.x - position.x, p.z - position.z); dreh = 0.0; if reitet: return true
	fig.spiel("renn", 0.25); Ton.spiel("swing", 0.35, -0.2); return true
# Sprungangriff: ein Satz auf den Gegner zu, die Klinge kommt von oben
func _satz() -> bool:
	if satz_cd > 0.0 or tempo < 5.4 or schwimmt or zaeh > 0.3 or not S.waffe().art in ["hieb", "stich"]: return false
	var z = h.naechster(position, 8.0, yaw, 0.55); var v := Vector3(sin(yaw), 0, cos(yaw)); var weit := 3.2
	if z: v = z.position - position; v.y = 0.0; weit = v.length() - 1.2 - z.rad; v = v.normalized()
	if weit < 1.1: return false
	var p := position
	for i in ceili(minf(weit, 5.4) / 0.25):
		var q := W.geh(p, v * 0.25, 0.38); if (q - p).dot(v) < 0.16: break
		p = q
	if p.distance_to(position) < 1.0: return false
	_sp = {"von": position, "nach": p, "a": 1.05, "d": clampf(p.distance_to(position) / 8.5, 0.42, 0.62)}; yaw = atan2(v.x, v.z); t = 0.0; _schwing(); return true
func _schwing() -> void:
	# auch mitten im Sprung über ein Hindernis: der Rest des Flugs wird zum Ausholen
	var r: float = _sp.d - t; st = "satz"; kombo = 0; schlagnr += 1; satz_cd = 2.4; getroffen = false; dreh = 0.0; fig.in_zeit("slam", r + 0.42, r / (r + 0.42)); Ton.spiel("swing", 0.9)
func _fliege(e: Dictionary) -> void:
	var q := minf(1.0, t / float(_sp.d)); position = (_sp.von as Vector3).lerp(_sp.nach, q); luft = 4.0 * float(_sp.a) * q * (1.0 - q) + float(_sp.get("h", 0.0)) * (1.0 - q * q)
	if st == "sprung" and e.schlag and q > 0.05 and q < 0.75 and satz_cd <= 0.0 and S.waffe().art in ["hieb", "stich"]: _schwing()
	if q < 1.0: return
	luft = 0.0; for f in fuss: f.fest = false; f.w = Vector3.ZERO
	h.fx("staub", position); Ton.schritt(Ton.untergrund(position), true)
	if st == "sprung": st = "frei"; t = 0.0; _bw = 0.3; tempo = maxf(tempo * 0.85, 2.0); return
	getroffen = true; rampe = 1.8; wackel = maxf(wackel, 0.35); Ton.spiel("boom", 0.35, 0.4); h.hieb(self)
# Beine in der Luft: eins vorn angezogen, eins hinten
func _flug() -> void:
	if luft < 0.02: return
	var g := smoothstep(0.02, 0.45, luft); _glied("b0", ["b11", "b12", "b13"], Vector3(0.11, 0.56, 0.30), Vector3(0.1, 0, 1), Basis(Vector3.RIGHT, 0.15), g, 0.42, 0.41); _glied("b0", ["b14", "b15", "b16"], Vector3(-0.11, 0.42, -0.26), Vector3(-0.1, 0, 1), Basis(Vector3.RIGHT, 0.95), g, 0.42, 0.41)

# ── Abwehr: halten = blocken, im letzten Augenblick heben = Parade ──
var puste := 1.0              # Ausdauer für die Deckung
var puste_t := 0.0            # Pause, bevor sie sich erholt
var wehr := 0                 # 0 unten, 1 hebt sich gerade, 2 oben
var wehr_t := 9.0             # Sekunden seit dem Heben
var wehr_ab := 9.0            # Sekunden seit dem letzten Heben, gegen Dauertippen
var parade_an := false        # dieses Heben darf noch parieren
var gegen := 0.0              # Zeitfenster für den Gegenhieb nach einer Parade
var _ww := 0.0
const PARADE := 0.27
func _wehrt(dt: float, e: Dictionary) -> void:
	var neu: int = e.get("wehr", 0); gegen = maxf(0.0, gegen - dt); wehr_t += dt; wehr_ab += dt; puste_t = maxf(0.0, puste_t - dt)
	if puste_t <= 0.0 and wehr == 0: puste = minf(1.0, puste + dt * 0.30)
	if neu > 0 and (schwimmt or fessel > 0.0 or puste <= 0.0 or st in ["tod", "wank", "magie", "trink"]): neu = 0
	if neu > 0 and wehr == 0: parade_an = wehr_ab > 0.65; wehr_t = 0.0; wehr_ab = 0.0
	wehr = neu
	if wehr == 2 and (st == "frei" or st == "treffer" or st == "schlag" and t / dauer > 0.5):
		st = "wehr"; t = 0.0; dreh = 0.0; tempo = 0.0; Ton.spiel("swing", 0.25); _zuwenden(100.0)
	elif st == "wehr" and wehr != 2: st = "frei"; t = 0.0
func _zuwenden(k: float) -> void:
	var z = h.naechster(position, 6.0, yaw, -1.01)
	if z: yaw = lerp_angle(yaw, atan2(z.position.x - position.x, z.position.z - position.z), minf(1.0, k))
# true = Treffer erledigt. stufe 1: abwehrbar, 2: zu wuchtig für jede Deckung
func _abgewehrt(n: float, von: Vector3, stufe: int, wer) -> bool:
	if stufe < 1 or wehr == 0 or not (st == "wehr" or st == "frei"): return false
	var v := von - position; v.y = 0; if v.length() > 0.4 and v.normalized().dot(Vector3(sin(yaw), 0, cos(yaw))) < (0.0 if st == "wehr" else -0.4): return false
	if h.ui._roll_t >= 0.0: h.ui._roll_t = maxf(h.ui._roll_t, 0.2)   # nach einem Klingenkontakt rollt das Loslassen nicht mehr
	var o := position + Vector3(sin(yaw) * 0.6, 1.3, cos(yaw) * 0.6)
	if stufe > 1: h.ui.zahl(position + Vector3(0, 2.1, 0), "Zu wuchtig!", Color(1, 0.55, 0.25)); _bricht(); return false
	if parade_an and wehr_t < PARADE:
		parade_an = false; wehr_ab = 9.0; schutz = 0.3; gegen = 1.8; puste = minf(1.0, puste + 0.25); wackel = maxf(wackel, 0.3); fig.ruck(-v.normalized(), 0.5)
		h.ui.zahl(position + Vector3(0, 2.1, 0), "Parade!", Color(1, 0.88, 0.45)); h.fx("funken", o); h.fx("funken", o); h.glanz.glueh(o, Color(1.0, 0.85, 0.5), 4.5, 0.35, 7.0); Ton.spiel("klirr", 1.2)
		if wer and is_instance_valid(wer) and wer.has_method("pariert"): wer.pariert(position)
		return true
	puste -= 0.16 + 1.1 * n / S.max_hp(); puste_t = 0.9; schutz = 0.2
	var rest := maxf(1.0, n * 0.25); S.d.hp = maxf(1.0, S.d.hp - rest); wackel = maxf(wackel, 0.2); fig.ruck(-v.normalized(), 1.0); stoss = -v.normalized() * 2.2
	h.ui.zahl(position + Vector3(0, 1.9, 0), str(roundi(rest)), Color(0.80, 0.86, 0.95)); h.fx("funken", o); h.glanz.glueh(o, Color(1.0, 0.75, 0.4), 2.0, 0.2, 4.0); Ton.spiel("klirr", 0.9)
	if puste <= 0.0: h.ui.zahl(position + Vector3(0, 2.2, 0), "Deckung durchbrochen!", Color(1, 0.55, 0.25)); _bricht()
	return true
func _bricht() -> void: puste = 0.0; puste_t = 1.3; wehr = 0; st = "wank"; t = 0.0; fig.in_zeit("treffer", 0.9)

func schaden(n: float, von: Vector3, art := "", stufe := 0, wer = null) -> void:
	if schutz > 0.0 or S.d.hp <= 0.0 or h.zustand != "spiel": return
	if st == "rolle" and t < 0.42: h.ui.zahl(position + Vector3(0, 1.9, 0), "Ausgewichen", Color(0.75, 0.9, 1)); return
	h.held_getroffen.emit(n, von); n *= (1.0 - S.abwehr()) * (0.9 if S.hat("marke") else 1.0)
	if _abgewehrt(n, von, stufe, wer): return
	if stufe == 1 and not S.d.has("tipp_wehr") and S.d.hp < S.max_hp() * 0.7: S.d["tipp_wehr"] = 1; S.sag("Halte den Rollen-Knopf gedrückt, um zu blocken. Hebst du die Klinge im letzten Moment, wird es eine Parade.")
	S.d.hp = maxf(0.0, S.d.hp - n); wackel = maxf(wackel, 0.25 + n * 0.012); h.ui.zahl(position + Vector3(0, 1.8, 0), str(roundi(n)), Color(1, 0.35, 0.3)); h.ui.rot = 1.0; Ton.spiel("hurt"); schutz = 0.35
	if art == "fluch": fluch = 8.0 * (0.5 if S.hat("ring") else 1.0)
	if art == "brand": brand = 3.0
	h.fx("blut", position + Vector3(0, 1.2, 0))
	if S.d.hp <= 0.0: _boden(); st = "tod"; t = 0.0; leiche = Tod.neu(h, self, fig, {"art": "held", "yaw": yaw, "von": von, "wucht": clampf(n / 60.0, 0.0, 1.0)}); h.held_tot()
	elif reitet:
		if n > S.max_hp() * 0.16: reitet.abwurf(); st = "treffer"; t = 0.0; luft = 0.0; fig.in_zeit("treffer", 0.4)
	elif n > S.max_hp() * 0.04 and st not in ["schlag", "zauber", "wank", "sprung", "satz"] and randf() > 0.2 * S.rang("standfest"): st = "treffer"; t = 0.0; fig.in_zeit("treffer", 0.4)

func schritt(dt: float, e: Dictionary) -> void:
	if leiche and st == "tod": leiche.schritt(dt); _kamera(dt, e); return
	elif leiche: leiche.loesen(); leiche = null
	t += dt; letzter += dt; sperre = maxf(0.0, sperre - dt); satz_cd = maxf(0.0, satz_cd - dt); schutz = maxf(0.0, schutz - dt); rampe = maxf(0.0, rampe - dt * 2.0); var d := S.d
	if fluch > 0.0: fluch -= dt; d.hp = maxf(1.0, d.hp - dt * 1.6)
	if brand > 0.0: brand -= dt; d.hp = maxf(1.0, d.hp - dt * 4.0)
	if st != "tod": d.mp = minf(S.max_mp(), d.mp + dt * (3.2 if fluch <= 0.0 else 0.8) * (1.0 + 0.2 * S.rang("quelle")) * (1.0 + 0.012 * int(S.att.geist)))
	for k in cd: cd[k] = maxf(0.0, cd[k] - dt)
	if st != "tod" and h.ruhig: d.hp = minf(S.max_hp(), d.hp + dt * S.max_hp() * 0.011)
	if fessel > 0.0:
		# gefesselt: jeder Schlag und jede Rolle reißt ein Stück los
		fessel -= dt; if e.schlag or e.rolle: fessel -= 0.32; fig.ruck(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(), 0.7); Ton.spiel("swing", 0.3)
		if st == "rolle" or st == "schlag": st = "frei"; dreh = 0.0
		e = e.duplicate(); e.lauf = Vector2.ZERO; e.schlag = false; e.rolle = false; e.magie = false; e["zauber"] = -1; tempo = 0.0
	_rk = move_toward(_rk, 1.0 if reitet else 0.0, dt * 1.8)
	if reitet and reitet.lenke(dt, e): _im_sattel(dt, e); return
	_wehrt(dt, e); var v: Vector2 = e.lauf; var l := minf(1.0, v.length()); var w := kyaw + PI
	var b := Vector3(sin(w), 0, cos(w)) * v.y + Vector3(-cos(w), 0, sin(w)) * v.x
	var frei := st == "frei"; var tief := W.wasser(position.x, position.z) - position.y; schwimmt = tief > 0.9
	_spk = 0.22 if e.get("sprung", false) else maxf(0.0, _spk - dt)
	if h.zustand != "spiel": l = 0.0; frei = false
	elif st != "tod":
		if _spk > 0.0 and (frei or st == "schlag" and t / dauer > 0.5) and wehr == 0 and W.kerker is Riesenhoehle and W.kerker._st < 0.0 and W.kerker.springe(self, b.normalized() if l > 0.2 else Vector3(sin(yaw), 0, cos(yaw))): _spk = 0.0
		elif e.rolle and (frei or st == "wehr" or (st == "schlag" and t / dauer > 0.45)) and not schwimmt:
			st = "rolle"; t = 0.0; Ton.spiel("roll"); fig.in_zeit("rolle", 0.6)
			if l > 0.15: yaw = atan2(b.x, b.z)
		elif e.schlag and frei and sperre <= 0.0 and l > 0.5 and _satz(): pass
		elif e.schlag and (frei or (st == "schlag" and kombo < 2 and t / dauer > 0.6)) and sperre <= 0.0:
			var wf: Dictionary = S.waffe(); kombo = (kombo + 1) % 3 if letzter < (0.8 if wf.art in ["bogen", "stab"] else 0.6) or st == "schlag" else 0; st = "schlag"; t = 0.0; schlagnr += 1; sturm = kombo == 2 and S.d.wut >= 1.0; dauer = ((1.0 if sturm else 1.3 if wf.art != "bogen" else 1.05) if kombo == 2 else 0.5 if wf.art != "bogen" else 0.58) / (float(wf.t) * (1.0 + 0.004 * int(S.att.geschick))); getroffen = false; gewirkt = false; var weit: bool = wf.art in ["bogen", "stab"]; fig.in_zeit("magie" if weit and kombo < 2 or wf.art == "bogen" else "hieb" if wf.art == "stich" and kombo < 2 else ["hieb", "hieb2", "hieb3"][kombo], dauer, 0.36); var z = h.naechster(position, 28.0 if weit else 5.0, (kyaw + PI if weit else yaw) if l < 0.15 or weit else atan2(b.x, b.z), 0.55 if weit else -0.2)
			if z == null and not weit and l < 0.15: z = h.naechster(position, 3.4, yaw, -1.01)
			if z: yaw = atan2(z.position.x - position.x, z.position.z - position.z)
			elif weit: yaw = kyaw + PI
			elif l > 0.15: yaw = atan2(b.x, b.z)
		elif _zauberwahl(e) != "" and frei:
			var k := _zauberwahl(e)
			if h.zauber.wirke(k):
				wirkt = k; st = "magie"; t = 0.0; gewirkt = false; Ton.spiel("cast")
				if k == "wirbel": fig.in_zeit("hieb3", 0.8)
				elif k == "erdschlag": fig.in_zeit("slam", 0.8, 0.42)
				else: fig.in_zeit("magie", 0.75)
				if k == "schritt": _sprung(b if l > 0.15 else Vector3(sin(yaw), 0, cos(yaw)))
				var z = h.naechster(position, 24.0, kyaw + PI, 0.3); yaw = atan2(z.position.x - position.x, z.position.z - position.z) if z else kyaw + PI
		elif e.trank and frei: trink()
		elif frei and wehr == 0 and l > 0.7 and tempo > 3.0:
			_spt -= dt; if _spt <= 0.0 and absf(angle_difference(yaw, atan2(b.x, b.z))) < 0.45: _spt = 0.05; _huepf(b.normalized())
	var g := 0.0; var laufart := "steh"
	match st:
		"frei":
			if l > 0.08:
				var ziel := 6.8 if l > 0.9 and e.renn else 4.6 * l; ziel *= 0.55 if schwimmt or tief > 0.45 else 1.0; ziel *= 0.8 if fluch > 0.0 else 1.0; ziel *= 1.0 - minf(0.6, zaeh * 0.6); var wend := absf(angle_difference(yaw, atan2(b.x, b.z))); if wend > 1.9 and tempo > 2.0: ziel *= 0.25
				tempo = move_toward(tempo, ziel, dt * (22.0 if tempo < 3.0 else 19.0 if tempo < ziel else 34.0)); yaw = lerp_angle(yaw, atan2(b.x, b.z), 1.0 - exp(-dt * (15.0 if tempo < 3.0 else 11.0))); g = tempo
			else: tempo = move_toward(tempo, 0.0, dt * 36.0); g = tempo
			laufart = "steh" if tempo < 0.35 else "geh" if tempo < 2.6 else "lauf" if tempo < 5.6 else "renn"
			if laufart == "steh": fig.spiel("steh")
			else:
				var neu_: bool = fig.akt != laufart; fig.spiel(laufart, fig.dauer(laufart) / ABLAUF[laufart][0] * tempo / schrittlaenge(tempo))
				if neu_: fig.ap.seek(fposmod(gang + ABLAUF[laufart][1], 1.0) / ABLAUF[laufart][0] * fig.dauer(laufart), false)
		"rolle":
			g = lerpf(9.4, 3.6, t / 0.6)
			if t > 0.6: st = "frei"; tempo = 3.0
		"schlag":
			var q := t / dauer; var ar: String = S.waffe().art; g = 4.4 if q > 0.15 and q < 0.45 and ar in ["hieb", "stich"] else 0.2
			if kombo == 2 and ar != "bogen": dreh = TAU * smoothstep(0.16, 0.72, q); g = 1.6 if q < 0.7 else 0.0
			if h.naechster(position, 1.3, yaw, 0.0): g *= 0.1
			if q > 0.26 and not gewirkt: gewirkt = true; Ton.spiel("swing" if ar != "bogen" else "bogen", 0.8); rampe = [0.7, 1.3, 2.2][kombo]
			if q > 0.36 and not getroffen: getroffen = true; _angriff(ar)
			if q >= 1.0: sperre = 0.28 if kombo == 2 else 0.0; st = "frei"; letzter = 0.0; tempo = 0.0; dreh = 0.0
		"magie":
			if t > 0.32 and not gewirkt: gewirkt = true; h.zauber.loese(wirkt)
			if wirkt == "wirbel": dreh = TAU * 3.0 * smoothstep(0.05, 0.8, t)
			if t > (0.8 if wirkt in ["wirbel", "erdschlag"] else 0.35 if wirkt == "schritt" else 0.75): st = "frei"; dreh = 0.0
		"sprung", "satz":
			if fliegt(): _fliege(e)
			elif t > float(_sp.d) + 0.40: st = "frei"; t = 0.0; letzter = 9.0; sperre = 0.18; tempo = 0.0
		"treffer": if t > 0.4: st = "frei"
		"wank": if t > 0.9: st = "frei"
		"wehr":
			_zuwenden(dt * 9.0); if l > 0.1: position = W.geh(position, b.normalized() * 1.9 * l * dt, 0.38)
			fig.spiel("geh" if l > 0.1 else "steh", (0.9 if b.dot(Vector3(sin(yaw), 0, cos(yaw))) >= 0.0 else -0.9) if l > 0.1 else 1.0)
		"trink":
			if t > 0.9: st = "frei"
		"tod": pass
	var alt := position
	if g > 0.02 and st != "tod" and h.zustand == "spiel": position = W.geh(position, Vector3(sin(yaw), 0, cos(yaw)) * g * dt, 0.38)
	if st != "tod" and h.zustand == "spiel" and not fliegt(): _ausweichen(dt)
	_klemmt(dt, l, b)
	if fliegt(): stoss = Vector3.ZERO
	if stoss.length_squared() > 0.05: position = W.geh(position, stoss * dt, 0.38); stoss = stoss.lerp(Vector3.ZERO, minf(1.0, dt * 6.0))
	if h.kerker is Innen and st != "tod" and not fliegt(): position = h.kerker.drin(position, alt)
	position.y = maxf(W.H(position.x, position.z), W.wasser(position.x, position.z) - 1.15)
	var echt := (position - alt).length() / maxf(dt, 0.001); if st not in ["schlag", "magie"]: dreh = 0.0
	fig.rotation.y = yaw + dreh; fig.position.y = luft
	fig.schritt(dt, 0.0); _flug(); _beine(dt, tempo if echt > tempo * 0.4 else 0.0); _arme(dt)
	var lok := Vector3(sin(yaw), 0, cos(yaw)); zug = zug.lerp(Vector3(sin(Time.get_ticks_msec() * 0.0011) * 0.05, 0, -clampf(echt * 0.13, 0.0, 0.85)), minf(1, dt * 6)); _flieh = lerpf(_flieh, clampf(absf(angle_difference(_yalt, fig.rotation.y)) / maxf(dt, 0.001) * 0.035, 0.0, 0.42), minf(1.0, dt * 7.0)); _yalt = fig.rotation.y; umhang.set_shader_parameter("flieh", _flieh); umhang.set_shader_parameter("zug", zug); umhang.set_shader_parameter("schwung", 0.18 + minf(echt, 7.0) * 0.08); lok = lok
	flamme.set_shader_parameter("kraft", (0.75 if S.waffe().m == "" else 0.5) + rampe * 0.8 + (0.35 if int(d.ruf) < -30 else 0.0))
	_kamera(dt, e)

func _im_sattel(dt: float, e: Dictionary) -> void:
	schwimmt = false; _sitz(dt); zug = zug.lerp(Vector3(0, 0, -clampf(tempo * 0.09, 0.0, 0.85)), minf(1, dt * 6)); umhang.set_shader_parameter("flieh", 0.0); umhang.set_shader_parameter("zug", zug); umhang.set_shader_parameter("schwung", 0.18 + minf(tempo, 9.0) * 0.07); _yalt = fig.rotation.y
	flamme.set_shader_parameter("kraft", 0.75 if S.waffe().m == "" else 0.5); _kamera(dt, e)
func _zauberwahl(e: Dictionary) -> String:
	var n := int(e.get("zauber", -1)); if n < 0 and e.magie: n = 0
	return S.d.zauber[n] if n >= 0 else ""
# Schattenschritt: ein Satz, solange unverwundbar
func _sprung(r: Vector3) -> void:
	r.y = 0; r = r.normalized(); yaw = atan2(r.x, r.z); schutz = maxf(schutz, 0.55); h.fx("schatten", position + Vector3(0, 1, 0)); stoss = Vector3.ZERO
	for i in 14 + 3 * S.rang("schritt"): position = W.geh(position, r * 0.5, 0.38)
	position.y = maxf(W.H(position.x, position.z), W.wasser(position.x, position.z) - 1.15); h.fx("schatten", position + Vector3(0, 1, 0))
func _angriff(ar: String) -> void:
	var v := Vector3(sin(yaw), 0, cos(yaw)); var o := position + v * 0.6 + Vector3(0, 1.42, 0)
	if ar == "bogen":
		var z = h.naechster(position, 28.0, yaw, 0.7); if kombo < 2: h.geschoss(o, yaw, z, S.schaden() * randf_range(0.92, 1.1), true, "pfeil"); return
		if not sturm:
			for i in 3: h.geschoss(o, yaw + (i - 1) * 0.11, z if i == 1 else null, S.schaden() * (1.0 if i == 1 else 0.6), true, "pfeil")
			return
		S.wut_leer()
		for i in 5: h.geschoss(o, yaw + (i - 2) * 0.13, z if i == 2 else null, S.schaden() * (1.7 + 0.15 * S.rang("feuersturm")) * (1.0 if i == 2 else 0.7), true, "feuerpfeil")
		wackel = maxf(wackel, 0.25); return
	if kombo == 2:
		if sturm: S.wut_leer(); h.zauber.sturm(S.schaden())
		else: h.zauber.rundum()
		h.hieb(self, true); return
	if ar == "stab": h.geschoss(o, yaw, h.naechster(position, 24.0, yaw, 0.6), S.zauberkraft() * 0.75, true); return
	h.hieb(self)

# Speerstoß und Bogenspannen: beide Arme gezielt führen (Zweigelenk im Raum der Figur)
var _aw := 0.0
var _bone := {}
func _arme(dt: float) -> void:
	var ar: String = S.waffe().art; var q := t / maxf(0.05, dauer); var an := st == "schlag" and (ar == "bogen" or ar == "stich" and kombo < 2); _aw = move_toward(_aw, 1.0 if an else 0.0, dt * 9.0); _ww = move_toward(_ww, 1.0 if st == "wehr" or wehr == 1 and st == "frei" else 0.0, dt * 11.0)
	if _ww > 0.01:
		# Klinge quer vor der Brust, die zweite Hand stützt sie
		var quer := Basis(Quaternion(Vector3.BACK, Vector3(-0.86, 0.46, 0.20).normalized())); _arm(["b5", "b6", "b7"], Vector3(0.24, 1.22, 0.40), Vector3(1, -0.7, 0), quer, _ww); _arm(["b8", "b9", "b10"], Vector3(-0.20, 1.40, 0.40), Vector3(-1, -0.6, 0), Basis(), _ww)
	if _aw <= 0.01: return
	if ar == "bogen":
		var zieh := smoothstep(0.02, 0.34, q) * (1.0 - smoothstep(0.36, 0.42, q)); _arm(["b5", "b6", "b7"], Vector3(0.10, 1.42, 0.60), Vector3(1, -0.4, 0), Basis(), _aw); _arm(["b8", "b9", "b10"], Vector3(-0.02, 1.42, 0.45 - 0.42 * zieh), Vector3(-1, 0.1, -0.2), Basis(), _aw)
	else:
		var s := smoothstep(0.0, 0.24, q) * (1.0 - smoothstep(0.26, 0.40, q)); var vor := smoothstep(0.26, 0.40, q) * (1.0 - smoothstep(0.62, 1.0, q)); var z := 0.18 - 0.36 * s + 0.44 * vor; var y := 1.22 + 0.06 * kombo; var b := Basis(Vector3.RIGHT, 0.04 + 0.10 * s); _arm(["b5", "b6", "b7"], Vector3(0.17, y, z), Vector3(1, -0.7, -0.5), b, _aw); _arm(["b8", "b9", "b10"], Vector3(0.10, y + 0.02, z + 0.34), Vector3(-1, -0.6, 0), b, _aw)
func _arm(k: Array, ziel: Vector3, knick: Vector3, hand: Basis, g: float) -> void: _glied("b2", k, ziel, knick, hand, g, 0.30, 0.27)
# Zweigelenk: führt das Ende der Kette k zum Ziel (Raum der Figur), Knick zeigt zum Ellbogen oder Knie
func _knochen(n: String) -> int:
	if not _bone.has(n): _bone[n] = fig.sk.find_bone(n)
	return _bone[n]
func _glied(oben: String, k: Array, ziel: Vector3, knick: Vector3, hand: Basis, g: float, l1: float, l2: float) -> void:
	var sk := fig.sk; var a := _knochen(k[0]); var b := _knochen(k[1]); var c := _knochen(k[2]); var eltern := sk.get_bone_global_pose(_knochen(oben)).orthonormalized(); var s := eltern * sk.get_bone_rest(a).origin
	var d := ziel - s; var l := clampf(d.length(), 0.08, l1 + l2 - 0.004); d = d.normalized(); var seite_ := (knick - d * knick.dot(d)).normalized(); var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); var el := s + d * x + seite_ * sqrt(maxf(0.0, l1 * l1 - x * x)); var ha := s + d * l
	var alt := [sk.get_bone_pose_rotation(a), sk.get_bone_pose_rotation(b), sk.get_bone_pose_rotation(c)]
	var u1 := _roll((el - s).normalized(), seite_); var u2 := _roll((ha - el).normalized(), seite_); var r1 := eltern.basis.inverse() * u1; var r2 := u1.inverse() * u2; var r3 := u2.inverse() * hand
	sk.set_bone_pose_rotation(a, alt[0].slerp(r1.get_rotation_quaternion(), g)); sk.set_bone_pose_rotation(b, alt[1].slerp(r2.get_rotation_quaternion(), g)); sk.set_bone_pose_rotation(c, alt[2].slerp(r3.get_rotation_quaternion(), g))
func _roll(ab: Vector3, _s: Vector3) -> Basis: return Basis(Quaternion(Vector3.DOWN, ab))

# ── Gang: Der Standfuß bleibt an der Stelle stehen, an der er aufgesetzt hat; Schrittlänge und Takt folgen dem Tempo ──
var gang := 0.0                          # Zyklus 0..1, linker Fuß setzt bei 0 auf
var fuss := [{"fest": false, "p": Vector3.ZERO, "w": Vector3.ZERO}, {"fest": false, "p": Vector3.ZERO, "w": Vector3.ZERO}]
var _bw := 0.0
const ABLAUF := {"geh": [3.0, 0.64], "lauf": [3.0, 0.80], "renn": [6.0, 0.60]}   # Zyklen je Clip, Versatz beim Aufsetzen links
const KNOECHEL := 0.095
static func schrittlaenge(v: float) -> float: return lerpf(1.10, 1.45, clampf(v / 1.6, 0.0, 1.0)) if v < 1.6 else lerpf(1.45, 2.45, (v - 1.6) / 2.8) if v < 4.4 else lerpf(2.45, 3.35, clampf((v - 4.4) / 2.4, 0.0, 1.2))
static func standanteil(v: float) -> float: return lerpf(0.62, 0.58, v / 1.6) if v < 1.6 else lerpf(0.58, 0.33, (v - 1.6) / 2.8) if v < 4.4 else lerpf(0.33, 0.245, clampf((v - 4.4) / 2.4, 0.0, 1.0))
func _beine(dt: float, v: float) -> void:
	var geht := st == "frei" and not schwimmt; _bw = move_toward(_bw, 1.0 if geht else 0.0, dt * (7.0 if geht else 12.0))
	if _bw <= 0.01: for f in fuss: f.fest = false; return
	var sk := fig.sk; var tr := sk.global_transform; var inv := tr.affine_inverse(); var gr: float = tr.basis.get_scale().y; var lauf := v > 0.35; var L := schrittlaenge(v); var beta := standanteil(v); var vor := Vector3(sin(yaw), 0, cos(yaw)); var re := Vector3(cos(yaw), 0, -sin(yaw)); var senk := 0.0; var ziele := []
	if lauf: gang = fmod(gang + v / L * dt, 1.0)
	for i in 2:
		var f: Dictionary = fuss[i]; var ph := fmod(gang + 0.5 * i, 1.0); var s := 1.0 if i == 0 else -1.0; var halb := beta * L * 0.5; var spur_ := re * s * lerpf(0.115, 0.07, clampf(v / 5.0, 0.0, 1.0)); var hebt := 0.0; var neig := 0.0; var w: Vector3
		if not lauf:
			# Stand: Füße stehen lassen, nur bei großem Abstand nachsetzen
			w = position + re * s * 0.13 + vor * (0.05 if i == 0 else -0.03)
			if f.fest and Vector2(f.p.x - w.x, f.p.z - w.z).length() < 0.20: w = f.p
			else: w = f.w.lerp(w, minf(1.0, dt * 14.0)); f.fest = Vector2(f.w.x - w.x, f.w.z - w.z).length() < 0.012; hebt = 0.0 if f.fest else 0.035; f.p = w
		elif ph < beta:
			if not f.fest: f.fest = true; f.p = position + spur_ + vor * (halb - ph * L); _tritt(f.p, v)
			w = f.p; var q := ph / beta; neig = -0.28 * (1.0 - smoothstep(0.0, 0.18, q)) + 0.75 * smoothstep(0.62, 1.0, q); hebt = 0.10 * smoothstep(0.62, 1.0, q)
			if Vector2(w.x - position.x, w.z - position.z).length() > 0.72: f.fest = false; w = position + spur_ + vor * clampf(vor.dot(w - position), -0.6, 0.6)
		else:
			var q := (ph - beta) / (1.0 - beta); f.fest = false; var e := q * q * (3.0 - 2.0 * q); w = position + spur_ + vor * lerpf(-halb, halb, e); var kick := clampf((v - 1.8) / 4.5, 0.0, 1.0); hebt = 0.10 * (1.0 - smoothstep(0.0, 0.25, q)) + sin(PI * pow(q, 0.75)) * lerpf(0.07, 0.36, kick); neig = lerpf(0.75, -0.28, smoothstep(0.0, 0.8, q)) + 0.5 * kick * sin(PI * minf(1.0, q * 1.5))
		w.y = lerpf(f.w.y, W.H(w.x, w.z), minf(1.0, dt * 22.0)) if f.w != Vector3.ZERO and absf(f.w.y - position.y) < 1.2 else W.H(w.x, w.z); f.w = w
		var z := inv * (w + Vector3(0, KNOECHEL * gr + hebt, 0)); z.y = clampf(z.y, -0.45, 0.75); ziele.append([z, neig, hebt, w])
	# Becken so weit senken, dass das Standbein den Boden erreicht
	var b0 := _knochen("b0"); var bp := sk.get_bone_pose_position(b0)
	for i in 2:
		if not fuss[i].fest: continue
		var hu := sk.get_bone_global_pose(b0) * sk.get_bone_rest(_knochen("b11" if i == 0 else "b14")).origin; var z: Vector3 = ziele[i][0]; var quer := Vector2(z.x - hu.x, z.z - hu.z).length(); senk = minf(senk, z.y + sqrt(maxf(0.09, 0.822 * 0.822 - quer * quer)) - hu.y)
	_senk = lerpf(_senk, clampf(senk, -0.32, 0.0), minf(1.0, dt * 16.0)); sk.set_bone_pose_position(b0, bp + Vector3(0, _senk * _bw, 0))
	for i in 2:
		var n := Vector3.UP if W.kerker else W.nrm(ziele[i][3].x, ziele[i][3].z); var lok := (inv.basis * n).normalized(); var fb := Basis(Quaternion(Vector3.UP, lok.slerp(Vector3.UP, clampf(ziele[i][2] * 6.0, 0.0, 1.0)).normalized())) * Basis(Vector3.RIGHT, ziele[i][1])
		_glied("b0", ["b11", "b12", "b13"] if i == 0 else ["b14", "b15", "b16"], ziele[i][0], Vector3(0.10 * (1 if i == 0 else -1), 0, 1), fb, _bw, 0.42, 0.41)
var _senk := 0.0
# Der Fuß setzt auf: Klang nach Untergrund, dazu Staub, Schnee oder Spritzer
func _tritt(p: Vector3, v: float) -> void:
	var g := Ton.untergrund(p); Ton.schritt(g, v > 4.0)
	if g == "wasser": h.fx("platsch", Vector3(p.x, W.wasser(p.x, p.z) + 0.05, p.z))
	elif v > 4.0 and not W.kerker: _wirbel(p, g)
var _staub := []; var _staubn := 0
const STAUB := {"erde": Color(0.46, 0.38, 0.28, 0.34), "kies": Color(0.50, 0.46, 0.40, 0.34), "stein": Color(0.5, 0.48, 0.45, 0.12), "schnee": Color(0.95, 0.97, 1.0, 0.5), "gras": Color(0.40, 0.42, 0.26, 0.10)}
func _wirbel(p: Vector3, g: String) -> void:
	if _staub.is_empty():
		for i in 4:
			var c := CPUParticles3D.new(); c.emitting = false; c.one_shot = true; c.explosiveness = 1.0; c.amount = 5; c.lifetime = 0.75; c.direction = Vector3.UP; c.spread = 65.0; c.initial_velocity_min = 0.25; c.initial_velocity_max = 0.9; c.gravity = Vector3(0, -0.5, 0); c.damping_min = 0.8; c.damping_max = 1.4; c.angle_max = 360.0; c.scale_amount_min = 0.5; c.scale_amount_max = 1.2
			var k := Curve.new(); k.add_point(Vector2(0, 0.35)); k.add_point(Vector2(1, 1.0)); c.scale_amount_curve = k; var gr := Gradient.new(); gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); c.color_ramp = gr
			var q := QuadMesh.new(); q.size = Vector2(0.42, 0.42); var m := StandardMaterial3D.new(); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = h.wetter._qualm(); m.vertex_color_use_as_albedo = true; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; q.material = m; c.mesh = q; c.cast_shadow = 0; c.layers = 4; c.local_coords = false; h.add_child(c); _staub.append(c)
	if not STAUB.has(g) or h.u.regen > 0.3 and g != "schnee": return
	var c: CPUParticles3D = _staub[_staubn % 4]; _staubn += 1; c.color = STAUB[g]; c.position = p + Vector3(0, 0.05, 0); c.restart()

var seite := 1.0
var leiche: Tod = null
var schulter := 1.0
var stoss := Vector3.ZERO
var fessel := 0.0             # von Ranken, Ketten oder Pranken gehalten
var zaeh := 0.0               # Honig, Eis oder Sand in den Augen bremst
var hoch := 1.8
var rad := 0.4
func lebt() -> bool: return st != "tod"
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
# Will laufen, kommt aber trotz wechselnder Richtung nicht vom Fleck: auf den nächsten freien Platz setzen
var _kl := {"p": Vector3.ZERO, "t": 0.0, "r": Vector3.ZERO, "q": false}
func _klemmt(dt: float, l: float, b: Vector3) -> void:
	if l < 0.3 or st != "frei" or h.zustand != "spiel" or fessel > 0.0: return
	if Vector2(position.x - _kl.p.x, position.z - _kl.p.z).length() > 0.55: _kl.p = position; _kl.t = 0.0; _kl.r = b; _kl.q = false; return
	_kl.t += dt; if b.normalized().dot(_kl.r.normalized()) < 0.4: _kl.q = true
	if _kl.t > (0.9 if _kl.q else 2.2): _kl.t = 0.0; if W.gefangen(position): position = W.befreie(position, 3.0); _kl.p = position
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

var _bl := Vector2.ZERO
func _kamera(dt: float, e: Dictionary) -> void:
	# Fingerbewegungen kommen stoßweise an; über wenige Hundertstel verteilen
	_bl += e.blick; var zieh := _bl * (1.0 - exp(-dt * 32.0)); _bl -= zieh
	kyaw = wrapf(kyaw - zieh.x, -PI, PI); kpitch = clampf(kpitch - zieh.y, -1.1, 0.55); wackel = maxf(0.0, wackel - dt * 1.6)
	if h.zustand == "rede" and h.partner != null and is_instance_valid(h.partner):
		var q: Vector3 = h.partner.position; yaw = lerp_angle(yaw, atan2(q.x - position.x, q.z - position.z), minf(1, dt * 6)); kyaw = lerp_angle(kyaw, yaw + PI + 0.42, minf(1, dt * 4)); kpitch = lerpf(kpitch, -0.02, minf(1, dt * 4))
	var ziel := position + Vector3(0, 1.62 + luft * 0.35 + 0.72 * _rk, 0); var d := Basis(Vector3.UP, kyaw) * (Basis(Vector3.RIGHT, kpitch) * Vector3(0, 0, 1)); var re := Basis(Vector3.UP, kyaw) * Vector3(1, 0, 0); var weit := kdist + 1.7 * _rk if h.zustand != "rede" else 2.3 + _rk
	# über die Schulter schauen, auf der mehr Platz ist
	var fr := W.strahl(ziel, (d * 1.6 + re).normalized(), 2.6); var fl := W.strahl(ziel, (d * 1.6 - re).normalized(), 2.6)
	if fr < 2.3 and fl > fr + 0.3: seite = -1.0
	elif fl < 2.3 and fr > fl + 0.3 or fr >= 2.6: seite = 1.0
	schulter = lerpf(schulter, seite, minf(1.0, dt * 4.0)); var sr := W.strahl(ziel, re * signf(schulter), 0.9); re *= schulter * (0.42 if sr >= 0.9 else clampf(sr - 0.4, 0.0, 0.42))
	var l := W.strahl(ziel + re, d, weit); kd = minf(l, lerpf(kd, l, minf(1.0, dt * 5.0))) if l < kd else lerpf(kd, l, minf(1.0, dt * 4.0))
	var p := ziel + re * minf(1.0, kd / 2.0) + d * kd; p.y = maxf(p.y, maxf(W.H(p.x, p.z), W.wasser(p.x, p.z)) + 0.3)
	var s := wackel * wackel * 0.16; kam.position = p + Vector3(randf_range(-s, s), randf_range(-s, s), 0); kam.look_at(p - d * 5.0 + Vector3(0, 0, 0)); fig.visible = kd > 0.9; _platz_kamera(); _fernrohr(dt, e)
# Fernrohr: enger Blickwinkel schiebt Stadt und Berge zusammen; ein Schritt oder Hieb beendet den Blick
var _fern = null; var _fz := 0.0; var _fo := Vector3.ZERO
func fernblick(z: Vector3) -> void:
	_fern = z; _fz = 0.0; _fo = position; var v := (z - position - Vector3(0, 1.62, 0)).normalized(); kyaw = atan2(-v.x, -v.z); kpitch = clampf(-asin(v.y), -1.1, 0.55); S.sag("Das Fernrohr holt die Berge heran. Geh weiter, um abzusetzen.")
func _fernrohr(dt: float, _e: Dictionary) -> void:
	if _fern == null:
		var fz := 64.0 + (7.0 * clampf((tempo - 6.0) / 6.0, 0.0, 1.0) if reitet else 0.0); if kam.fov != fz: kam.fov = move_toward(kam.fov, fz, dt * (90.0 if kam.fov < 50.0 else 9.0))
		return
	_fz += dt; kam.fov = lerpf(kam.fov, 17.0, minf(1.0, dt * 3.5)); var d := Basis(Vector3.UP, kyaw) * (Basis(Vector3.RIGHT, kpitch) * Vector3(0, 0, 1)); kam.position = position + Vector3(0, 1.75, 0) - d * 0.8; kam.look_at(kam.position - d * 5.0); fig.visible = false
	if h.zustand != "spiel" or position.distance_to(_fo) > 0.5: _fern = null; fig.visible = true
