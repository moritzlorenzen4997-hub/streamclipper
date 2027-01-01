class_name Buerger extends Node3D
# Dorfbewohner mit Tagesablauf; auch Wachen und die Geister von Grauenfurt
var h: Haupt
var b: Dictionary            # Eintrag aus Leute
var id: String
var fig: Figur
var hp := 60.0
var mhp := 60.0
var st := "frei"             # frei, flucht, kampf, tod, rede
var tun := ""                # Teil des Tages
var ziel := Vector3.ZERO
var pfad := PackedVector2Array()
var pi_ := 0
var yaw := 0.0
var t := 0.0
var cd := 1.0
var phase := 0
var wache := false
var geist := false
var tot := false
var drin := false
var clip := "steh"
var schau = null
var zeug: MeshInstance3D
var zeugn := ""
var ruf_t := 3.0
var opfer = null
var blitzt := 0.0
var stoss := Vector3.ZERO
var art := "mensch"
var redet := 0.0
var leiche: Tod = null
var starr := 0.0
var _suche := 0.0
var getr := 0.0
var liegt := false           # drinnen: schläft im Bett
var decke: Node3D
var _heim := ""              # "", heim oder schenke: hinter dieser Tür ist er gerade
var _kn := []                # Sitzhaltung: [Knochen, Drehung]
var _steht := false          # drinnen: aufgestanden, bleibt auf den Beinen

func _init(haupt: Haupt, e: Dictionary) -> void:
	h = haupt; b = e; id = e.id; fig = Figur.neu("menschen/" + e.m, e.get("gr", 1.0)); add_child(fig); wache = e.get("beruf", "") == "wache"; geist = e.has("geist"); mhp = 130.0 if wache else 45.0; hp = mhp
	if geist: fig.geist()
	if wache: fig.gib("w_langschwert"); fig.gib("schild_%d" % (absi(hash(id)) % 8), "shield")
	if not geist: Tracht.bewohner(fig, String(e.m), String(id), String(e.get("tal", e.get("z", W.ORD[W.zone(h.held.position.x, h.held.position.z)] if h.held else "E"))), wache, h.u)
	yaw = randf() * TAU; plan(true)

func lebt() -> bool: return not tot and not drin and not geist
func boss() -> bool: return false

func _was() -> String:
	if geist: return "arbeit"
	var u: float = h.u.stunde + (absi(hash(id)) % 10) * 0.07
	if wache and u > 6.0 and u < 22.0 and Neben.gebraucht(id): return "arbeit"      # wer einen Auftrag hat, ist tagsüber zu finden
	if wache: return "arbeit" if (absi(hash(id)) % 2 == 0) == (u > 6.0 and u < 20.0) or b.has("fest") else ("schlaf" if u > 8.0 and u < 14.0 or u > 22.0 or u < 4.0 else "abend")
	return "schlaf" if u > 22.0 or u < 6.0 else "arbeit" if u < 12.0 else "mittag" if u < 13.2 else "arbeit" if u < 18.2 else "abend"

func plan(sofort := false) -> void:
	if b.has("innen"): _platz_innen(); return
	tun = _was(); var war := _heim; _heim = Innen.wo(b, tun); var o: Array = h.platz_fuer(b, tun) if _heim == "" else [Innen.tuerort(h, b, _heim), "steh", null]; ziel = o[0]; clip = o[1]; schau = o[2]; _zeug(o[3] if o.size() > 3 else "")
	if sofort or h.held == null or h.held.position.distance_to(position) > 75.0:
		position = ziel; pfad = PackedVector2Array(); _da()
	else:
		if drin: drin = false; visible = true; position = Innen.tuerort(h, b, war)
		pfad = W.weg(position, ziel); pi_ = 0
func _zeug(n: String) -> void:
	if n == zeugn: return
	if zeug: zeug.get_meta("halter").queue_free(); zeug = null
	zeugn = n; if n != "": zeug = fig.gib(n)
func _da() -> void:
	if tun == "schlaf" or _heim != "": drin = true; visible = false
	else: drin = false; visible = true
	position.y = W.H(position.x, position.z)

func treffer(n: float, von: Vector3, vom_held := true, wucht := 0.0) -> void:
	if tot or drin: return
	# im Getümmel trifft man keine Unbeteiligten; wer den Helden selbst angreift, bekommt es ab
	if vom_held and not (st == "kampf" and opfer == null) and h.notlage(position, 10.0): return
	if liegt or not _kn.is_empty(): wecke()
	if wucht == 0.0 and vom_held and h.held.st == "schlag" and h.held.kombo == 2 and von.distance_squared_to(h.held.position) < 1.0: wucht = 0.5
	if geist: S.sag("Die Klinge fährt durch kalten Nebel."); return
	# Wachen parieren Hiebe von vorn, wenn sie nicht selbst gerade zuschlagen
	if wache and st == "kampf" and vom_held and wucht < 0.4 and phase == 0 and h.held.st == "schlag" and randf() < 0.38 and Vector3(sin(yaw), 0, cos(yaw)).dot((von - position).normalized()) > 0.3:
		phase = 3; t = 0.0; h.fx("funken", position + Vector3(sin(yaw), 1.3, cos(yaw)) * Vector3(0.6, 1, 0.6)); Ton.bei("klirr", position, 0.9); h.ui.zahl(position + Vector3(0, 1.9, 0), "pariert", Color(0.8, 0.85, 0.95)); return
	hp -= n; blitzt = 0.1; fig.blitz(true); Ton.bei("hit", position); h.fx("blut", position + Vector3(0, 1.1, 0)); h.ui.zahl(position + Vector3(0, 1.9, 0), str(roundi(n)), Color(1, 0.92, 0.6)); var r := position - von; r.y = 0; stoss = r.normalized() * 4.0 * (1.0 + wucht); if hp > 0.0: starr = 0.05 + 0.05 * minf(wucht, 0.6); fig.ruck(r.normalized(), 1.0 + 1.3 * wucht); fig.in_zeit(fig.treffclip(r.normalized()), 0.45); getr = 0.4
	if hp > 0.0 and randf() < 0.6: Ton.bei("schmerz_f" if b.has("frau") else "schmerz_m", position, 0.7)
	if vom_held: h.untat(self, "angriff")
	if hp <= 0.0:
		tot = true; st = "tod"; t = 0.0; fig.blitz(false); fig.redet = false; leiche = Tod.neu(h, self, fig, {"art": "mensch", "yaw": yaw, "von": von, "wucht": wucht, "gr": b.get("gr", 1.0), "frau": b.has("frau"), "liegen": 34.0}); if vom_held: h.untat(self, "mord")
		return
	if wache: st = "kampf"; opfer = null
	else: angst()
# haupt.gd: darf der Tote jetzt gelöscht werden?
func fertig() -> bool: return tot and (leiche == null or leiche.fertig())
func angst() -> void:
	if tot or drin or geist: return
	if wache: st = "kampf"; t = 0.0; return
	if st == "flucht": return
	if b.has("innen"): wecke()
	st = "flucht"; t = 0.0; if randf() < 0.4: h.ui.ruf(self, ["Hilfe!", "Mörder!", "Lauft!", "Wachen! WACHEN!"][randi() % 4])

func _lauf(dt: float, n: Vector3, v: float) -> float:
	var r := n - position; r.y = 0; var l := r.length(); if l < 0.05: return l
	yaw = lerp_angle(yaw, atan2(r.x, r.z), minf(1, dt * 8)); position = W.geh(position, r / l * minf(v * dt, l), 0.3); return l

func schritt(dt: float) -> void:
	t += dt; cd -= dt; ruf_t -= dt; var p: Vector3 = h.held.position; var d := position.distance_to(p)
	if blitzt > 0.0: blitzt -= dt; if blitzt <= 0.0: fig.blitz(false)
	if tot:
		if leiche: leiche.schritt(dt)
		return
	if starr > 0.0: starr -= dt; return
	if getr > 0.0: getr -= dt; position = W.geh(position, stoss * dt, 0.3); stoss = stoss.lerp(Vector3.ZERO, minf(1, dt * 9)); fig.schritt(dt, d); return
	if drin:
		if fmod(t, 2.0) < dt and _was() != tun: plan()
		return
	if stoss.length_squared() > 0.05: position = W.geh(position, stoss * dt, 0.3); stoss = stoss.lerp(Vector3.ZERO, minf(1, dt * 9))
	if b.has("innen") and st in ["frei", "rede", "flucht"]: _drinnen(dt, p, d); return
	match st:
		"flucht":
			_lauf(dt, position + (position - p).normalized() * 8.0 + Vector3(sin(t * 1.7), 0, cos(t * 1.3)) * 3.0, 4.6); fig.spiel("renn"); if t > 9.0 and d > 16.0: st = "frei"; plan()
		"kampf": _kampf(dt, p, d)
		"rede":
			yaw = lerp_angle(yaw, atan2(p.x - position.x, p.z - position.z), minf(1, dt * 6)); fig.spiel(b.get("steh", "steh")); if h.zustand != "rede" and t > 1.0: st = "frei"
		_: _alltag(dt, p, d)
	fig.redet = (redet > 0.0) or (h.zustand == "rede" and h.partner == self); redet -= dt
	if geist: fig.geist_a((0.75 + 0.25 * sin(t * 1.3 + position.x)) * smoothstep(60.0, 22.0, d)); position.y = W.H(position.x, position.z) + 0.10 + sin(t * 1.1) * 0.06
	else: position.y = W.H(position.x, position.z)
	fig.rotation.y = yaw; _sch += dt; fig.schritt(dt, d); if clip == "schmied" and st == "frei" and pi_ >= pfad.size(): _schmiede(d)
# Der Hammer geht im Takt auf die glühende Klinge nieder
var _sch := 0.0
var amboss: Schmiedekunst
func _schmiede(d: float) -> void:
	if fig._acc != 0.0 or d > 48.0: return
	var a = amboss if amboss else Schmiedekunst.orte.get(id, [null])[0]; if a and is_instance_valid(a) and a.global_position.distance_to(position) < 1.1: a.schlage(h, self, fig, minf(_sch, 0.3), d)
	_sch = 0.0

func _alltag(dt: float, p: Vector3, d: float) -> void:
	if fmod(t, 3.0) < dt and _was() != tun: plan()
	if pi_ < pfad.size():
		var n := Vector3(pfad[pi_].x, 0, pfad[pi_].y); var alt := position; var v: float = b.get("v", 1.35)
		if d < 1.3 and (p - position).dot(Vector3(sin(yaw), 0, cos(yaw))) > 0.3: fig.spiel("steh"); return
		if _lauf(dt, n, v) < 0.4: pi_ += 1
		elif position.distance_to(alt) < v * dt * 0.2 and randf() < dt * 1.5: pi_ += 1
		fig.spiel("lauf" if v > 2.5 else "wachgeh" if wache else ("gehf" if b.has("frau") and fig.hat("gehf") else "geh") if zeugn == "" else "gehaxt" if zeugn == "dinge/zeug_axe" else "geh", v / 1.35 if v < 2.5 else 1.0)
		if pi_ >= pfad.size(): t = 0.0; _da()
		return
	if clip == "schmied": position = position.move_toward(Vector3(ziel.x, position.y, ziel.z), dt * 0.8)
	fig.spiel("steh" if clip == "schmied" else clip)
	if schau: yaw = lerp_angle(yaw, atan2(schau.x - position.x, schau.z - position.z), minf(1, dt * 4))
	elif d < 4.0 and not geist: yaw = lerp_angle(yaw, atan2(p.x - position.x, p.z - position.z), minf(1, dt * 3))
	if t > b.get("bleib", 22.0) and randf() < dt * 0.2 and (b.get("beruf", "") in ["wache", "kind", "magd", "bummel", "laterne", "haendler2"] or tun in ["mittag", "abend"]): plan(); t = 0.0
	if d < 6.0 and ruf_t < 0.0 and h.zustand == "spiel" and not geist:
		ruf_t = randf_range(14, 30); var r := int(S.d.ruf); var l = S.g.rufe.evil if r < -20 else S.g.rufe.good if r > 45 and randf() < 0.5 else S.g.rufe[b.get("rufe", "folk")]; h.ui.ruf(self, l[randi() % l.size()]); redet = 2.2
		if r < -55 and not wache: st = "flucht"; t = 5.0

func _kampf(dt: float, p: Vector3, d: float) -> void:
	var o = opfer if opfer != null and is_instance_valid(opfer) and opfer.lebt() else null
	if o == null and S.sterne(b.z) == 0: st = "frei"; plan(); return
	var zp: Vector3 = o.position if o else p; var dz := position.distance_to(zp)
	if o == null and (S.d.hp <= 0.0 or d > 95.0): st = "frei"; plan(); return
	if o == null and h.verhaftung(self, d): fig.spiel("kampf"); return
	if phase == 3:                               # Deckung, danach sofort der Gegenstoß
		yaw = lerp_angle(yaw, atan2(zp.x - position.x, zp.z - position.z), minf(1, dt * 9)); fig.spiel("wache" if fig.hat("wache") else "kampf"); if t > 0.45: _kunst("konter", dz)
	elif phase > 0: _schwertkunst(dt, zp, o)
	elif cd < 0.0 and dz < 7.5 and dz > 2.6 and randf() < dt * 0.9: _kunst(["durchlauf", "stiche", "umlauf"][randi() % 3], dz)
	elif dz < 2.6:
		yaw = lerp_angle(yaw, atan2(zp.x - position.x, zp.z - position.z), minf(1, dt * 8))
		if cd < 0.0: _kunst(["kreuz", "dreier", "finte", "stiche", "ueberkopf", "schildstoss", "rueckzug", "sichel"][randi() % 8], dz)
		else:
			# zwischen den Hieben umkreist die Wache ihren Gegner
			fig.spiel("kampfgeh" if fig.hat("kampfgeh") else "kampf"); var q := Vector3(sin(yaw), 0, cos(yaw)); position = W.geh(position, (q.cross(Vector3.UP) * _seite * 1.1 - q * (0.9 if dz < 1.7 else 0.0)) * dt, 0.38)
	else:
		# weite Wege um die Häuser herum, das letzte Stück geradeaus
		var nz := zp; _suche -= dt
		if dz > 6.0 or h.kerker is Innen and dz > 2.4:
			if _suche < 0.0: _suche = 1.5; pfad = h.kerker.weg(position, zp) if h.kerker is Innen else _jagdweg(zp); pi_ = 0
			while pi_ < pfad.size() and Vector2(position.x, position.z).distance_to(pfad[pi_]) < 1.2: pi_ += 1
			if pi_ < pfad.size(): nz = Vector3(pfad[pi_].x, position.y, pfad[pi_].y)
		_lauf(dt, nz, 4.5 if dz < 14.0 else 5.4); fig.spiel("kampflauf")

# Schwertfolgen aus derselben Tabelle wie bei den Gegnern
var _seq: Array = []
var _si := 0
var _seite := 1.0
func _kunst(k: String, _dz: float) -> void: _seq = Zuege.SEQ[k]; _si = -1; _naechster()
func pariert(p: Vector3) -> void: phase = 0; t = 0.0; cd = 1.5; var r := (position - p).normalized(); fig.in_zeit(fig.treffclip(r), 0.8); fig.ruck(r, 1.2)
func _naechster() -> void:
	_si += 1; if _si >= _seq.size(): phase = 0; cd = randf_range(0.8, 1.7); _seite = -_seite; return
	phase = 1; t = 0.0; var e: Dictionary = _seq[_si]; for c in e.c: if fig.hat(c): fig.in_zeit(c, e.t, e.get("h", 0.5) if e.get("h", 0.5) < 1.0 else 0.0); break
func _schwertkunst(dt: float, zp: Vector3, o) -> void:
	var e: Dictionary = _seq[_si]; var q: float = t / e.t; var tr: float = e.get("h", 0.5); var v := zp - position; v.y = 0; var vor: float = e.get("v", 0.0); var s: float = e.get("s", 0.0)
	if q < minf(tr, 0.6) * 0.85 and not e.has("g"): yaw = lerp_angle(yaw, atan2(v.x, v.z), minf(1.0, dt * 8.0))
	if vor > 0.0 and not e.has("g") and v.length() < 1.3: vor = 0.0
	var r := Vector3(sin(yaw), 0, cos(yaw)); if vor != 0.0 or s != 0.0: position = W.geh(position, (r * vor + r.cross(Vector3.UP) * s * _seite) * smoothstep(0.1, 0.3, q) * (1.0 - smoothstep(minf(tr, 0.85), 1.0, q)) * dt, 0.38)
	if phase == 1 and q >= tr:
		phase = 2; Ton.bei("swing", position, 0.6); if e.has("b"): h.fx("staub", position + r * 1.5)
		if v.length() < 2.3 + e.get("r", 0.0) and r.dot(v.normalized()) > e.get("e", 0.35):
			if o: o.treffer(15.0 * e.f * (1.0 + 0.2 * (o.stufe - 1) if o is Wesen else 1.0), position, false)
			else: h.held.schaden(12.0 * e.f * (1.0 + 0.13 * (int(S.d.stufe) - 1)), position, "", 1, self); if e.get("w", 0.0) > 0.0 and h.held.stoss.length() < 1.0 and h.held.st != "rolle": h.held.stoss = v.normalized() * float(e.w) * 0.7
	if q >= 1.0: _naechster()

func _jagdweg(zp: Vector3) -> PackedVector2Array:
	var l := Navi.weg(position, zp); if l.is_empty(): return W.weg(position, zp)
	var o := PackedVector2Array(); for p in l: o.append(Vector2(p.x, p.z))
	return o

# ── Drinnen: schlafen, sitzen, am Feuer stehen ──
func _platz_innen() -> void:
	if st != "frei" or _steht: return
	var i: Dictionary = b.innen; position = Vector3(i.p.x, Innen.Y, i.p.z); yaw = i.yaw; clip = "stehf" if b.has("frau") else ["steh", "steh2", "steh3"][absi(hash(id)) % 3]; schau = null
	match i.art:
		"schlaf": liegt = true; var v := Vector3(sin(yaw), 0, cos(yaw)); var g: float = b.get("gr", 1.0); fig.rotation = Vector3(-PI / 2, yaw, 0); fig.position = v * 1.70 * g + Vector3(0, i.p.y + 0.13, 0); clip = "steh"
		"sitz", "herr", "musik", "lesen": _sitzhaltung(i.p.y if i.p.y > 0.0 else 0.46)
		"tanz": _tanzhaltung()
		"kueche": clip = "schlachten" if absi(hash(id)) % 2 else "bau"; schau = null
		"ballgast": clip = ["jubel", "steh2", "steh3", "steh"][absi(hash(id)) % 4] if not b.has("frau") else "stehf2"
		"kind": clip = "jubel"
		"schmied": clip = "schmied"; _zeug("zeug_hammer"); schau = position + Vector3(0, 0, -1)
		"priester": clip = "bet"
		"wache": clip = "wache"
func wecke() -> void:
	if _steht: return
	_steht = true; liegt = false; _kn = []; fig.position = Vector3.ZERO; fig.rotation = Vector3(0, yaw, 0)
	if decke and is_instance_valid(decke): decke.queue_free(); decke = null
	if b.innen.p.y > 0.05: position = W.geh(position + Vector3(sin(yaw), 0, cos(yaw)) * 0.1, Vector3.ZERO, 0.3)
	clip = "stehf" if b.has("frau") else "steh"
func _sitzhaltung(hoehe: float) -> void:
	# Beine anwinkeln, Hände in den Schoß; einmal gerechnet, danach nur noch gesetzt
	if not is_inside_tree():
		tree_entered.connect(func(): _sitzhaltung(hoehe), CONNECT_ONE_SHOT | CONNECT_DEFERRED); return
	var sk := fig.sk; fig.spiel(clip); fig.ap.advance(0.3); var quer := sk.global_basis.orthonormalized().inverse() * (global_basis.orthonormalized() * Basis(Vector3.UP, 0.0)).x
	var hueft := (global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("thigh_L")).origin).y
	for q in [["thigh_L", -1.45], ["thigh_R", -1.38], ["leg_L", 1.42], ["leg_R", 1.30], ["foot_L", 0.05], ["foot_R", 0.05], ["arm_L", -0.55], ["arm_R", -0.62], ["forearm_L", -0.75], ["forearm_R", -0.85]]:
		var k := sk.find_bone(q[0]); if k < 0: continue
		var ax := (sk.get_bone_global_pose(k).basis.orthonormalized().inverse() * quer).normalized(); var d := sk.get_bone_pose_rotation(k) * Quaternion(ax, q[1]); sk.set_bone_pose_rotation(k, d); _kn.append([k, d])
	fig.position = Vector3(0, hoehe + 0.10 - hueft, 0)
# Tanzhaltung: Arme angehoben, eine Hand höher
var _arme := []
func _tanzhaltung() -> void:
	if not is_inside_tree():
		tree_entered.connect(_tanzhaltung, CONNECT_ONE_SHOT | CONNECT_DEFERRED); return
	var sk := fig.sk; fig.spiel("steh"); fig.ap.advance(0.3); var quer := sk.global_basis.orthonormalized().inverse() * global_basis.orthonormalized().x; var fr := b.has("frau")
	for q in [["arm_L", -1.15 if not fr else -1.30], ["arm_R", -0.95 if not fr else -1.15], ["forearm_L", -0.35], ["forearm_R", -0.60]]:
		var k := sk.find_bone(q[0]); if k < 0: continue
		var ax := (sk.get_bone_global_pose(k).basis.orthonormalized().inverse() * quer).normalized(); var dr := sk.get_bone_pose_rotation(k) * Quaternion(ax, q[1]); sk.set_bone_pose_rotation(k, dr); _arme.append([k, dr])
func _drinnen(dt: float, p: Vector3, d: float) -> void:
	if st == "flucht":
		# zur Tür, hinaus, Hilfe holen
		var z: Vector3 = h.kerker.o + h.kerker.rb.start if h.kerker is Innen else position; _suche -= dt
		if _suche < 0.0: _suche = 0.8; pfad = h.kerker.weg(position, z)
		_lauf(dt, Vector3(pfad[0].x, 0, pfad[0].y), 4.4); fig.spiel("renn"); position.y = W.H(position.x, position.z); fig.rotation.y = yaw; fig.schritt(dt, d)
		if position.distance_to(z) < 0.7 or t > 12.0: drin = true; visible = false; st = "frei"; Ton.bei("tuer", position); if has_meta("anzeige"): h.anzeige(self)
		return
	if st == "rede": if h.zustand != "rede" and t > 1.0: st = "frei"; t = 0.0
	fig.redet = redet > 0.0 or (h.zustand == "rede" and h.partner == self); redet -= dt
	if liegt:
		fig.schritt(dt, d); if fig.kopf: fig.kopf.set_blend_shape_value(1, 1.0)
		return
	var sitzt := not _kn.is_empty(); var gef: bool = st == "frei" and h.kerker is Innen and h.kerker.leben != null and h.kerker.leben.fuehre(self, dt)
	if not sitzt and not gef:
		if st == "rede" or (d < 3.0 and clip != "bau" and clip != "bet" and clip != "schmied"): yaw = lerp_angle(yaw, atan2(p.x - position.x, p.z - position.z), minf(1, dt * 4))
		elif not _steht: yaw = lerp_angle(yaw, b.innen.yaw, minf(1, dt * 2))
	if not gef: fig.spiel("steh" if clip == "schmied" else clip)
	fig.rotation.y = yaw; _sch += dt; fig.schritt(dt, d); if clip == "schmied" and not gef and st == "frei":
		if amboss == null and h.kerker is Innen and is_inside_tree(): amboss = Schmiedekunst.new(false); h.kerker.add_child(amboss); amboss.position = h.kerker.to_local(Vector3(position.x, W.H(position.x, position.z), position.z) + Vector3(sin(b.innen.yaw), 0, cos(b.innen.yaw)) * Schmiedekunst.STAND); amboss.rotation.y = b.innen.yaw + PI
		_schmiede(d)
	if gef and fig._acc == 0.0: for q in _arme: fig.sk.set_bone_pose_rotation(q[0], q[1])
	if sitzt and fig._acc == 0.0: for q in _kn: fig.sk.set_bone_pose_rotation(q[0], q[1])
	if d < 5.0 and ruf_t < 0.0 and h.zustand == "spiel":
		ruf_t = randf_range(16, 34); var l: Array = InnenTexte.FREMD if h.kerker is Innen and h.kerker.typ in Innen.PRIVAT and not b.has("gast") and randf() < 0.6 else b.rede if b.get("rede", []).size() else S.g.rufe[b.get("rufe", "folk")]; h.ui.ruf(self, l[randi() % l.size()]); redet = 2.2
