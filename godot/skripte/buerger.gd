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

func _init(haupt: Haupt, e: Dictionary) -> void:
	h = haupt; b = e; id = e.id; fig = Figur.neu("menschen/" + e.m, e.get("gr", 1.0)); add_child(fig); wache = e.get("beruf", "") == "wache"; geist = e.has("geist"); mhp = 130.0 if wache else 45.0; hp = mhp
	if geist: fig.geist()
	if wache: fig.gib("w_langschwert"); fig.gib("schild_%d" % (absi(hash(id)) % 8), "shield")
	yaw = randf() * TAU; plan(true)

func lebt() -> bool: return not tot and not drin and not geist
func boss() -> bool: return false

func _was() -> String:
	if geist: return "arbeit"
	var u: float = h.u.stunde + (absi(hash(id)) % 10) * 0.07
	if wache: return "arbeit" if (absi(hash(id)) % 2 == 0) == (u > 6.0 and u < 20.0) or b.has("fest") else ("schlaf" if u > 8.0 and u < 14.0 or u > 22.0 or u < 4.0 else "abend")
	return "schlaf" if u > 22.0 or u < 6.0 else "arbeit" if u < 12.0 else "mittag" if u < 13.2 else "arbeit" if u < 18.2 else "abend"

func plan(sofort := false) -> void:
	tun = _was(); var o: Array = h.platz_fuer(b, tun); ziel = o[0]; clip = o[1]; schau = o[2]; _zeug(o[3] if o.size() > 3 else "")
	if sofort or h.held == null or h.held.position.distance_to(position) > 75.0:
		position = ziel; pfad = PackedVector2Array(); _da()
	else:
		if drin: drin = false; visible = true; position = h.tuer(b)
		pfad = W.weg(position, ziel); pi_ = 0
func _zeug(n: String) -> void:
	if n == zeugn: return
	if zeug: zeug.get_meta("halter").queue_free(); zeug = null
	zeugn = n; if n != "": zeug = fig.gib(n)
func _da() -> void:
	if tun == "schlaf": drin = true; visible = false
	else: drin = false; visible = true
	position.y = W.H(position.x, position.z)

func treffer(n: float, von: Vector3, vom_held := true, wucht := 0.0) -> void:
	if tot or drin: return
	if wucht == 0.0 and vom_held and h.held.st == "schlag" and h.held.kombo == 2 and von.distance_squared_to(h.held.position) < 1.0: wucht = 0.5
	if geist: S.sag("Die Klinge fährt durch kalten Nebel."); return
	hp -= n; blitzt = 0.1; fig.blitz(true); Ton.bei("hit", position); h.fx("blut", position + Vector3(0, 1.1, 0)); h.ui.zahl(position + Vector3(0, 1.9, 0), str(roundi(n)), Color(1, 0.92, 0.6)); var r := position - von; r.y = 0; stoss = r.normalized() * 4.0 * (1.0 + wucht); if hp > 0.0: starr = 0.05 + 0.05 * minf(wucht, 0.6); fig.ruck(r.normalized(), 1.0 + 1.3 * wucht); fig.in_zeit(fig.treffclip(r.normalized()), 0.45); getr = 0.4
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
		if fmod(t, 2.0) < dt and _was() != "schlaf": plan()
		return
	if stoss.length_squared() > 0.05: position = W.geh(position, stoss * dt, 0.3); stoss = stoss.lerp(Vector3.ZERO, minf(1, dt * 9))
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
	fig.rotation.y = yaw; fig.schritt(dt, d)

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
	fig.spiel(clip)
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
	if phase > 0:
		if phase == 1 and t > 0.45:
			phase = 2
			if dz < 2.6: if o: o.treffer(16.0 * (1.0 + 0.2 * (o.stufe - 1) if o is Wesen else 1.0), position, false)
			else: h.held.schaden(12.0 * (1.0 + 0.13 * (int(S.d.stufe) - 1)), position)
		if t > 0.9: phase = 0; cd = randf_range(0.6, 1.4)
	elif dz < 2.1:
		yaw = lerp_angle(yaw, atan2(zp.x - position.x, zp.z - position.z), minf(1, dt * 8))
		if cd < 0.0: phase = 1; t = 0.0; fig.in_zeit(["hieb", "hieb2", "hieb3"][randi() % 3], 0.9)
		else: fig.spiel("kampf")
	else:
		# weite Wege um die Häuser herum, das letzte Stück geradeaus
		var nz := zp; _suche -= dt
		if dz > 6.0:
			if _suche < 0.0: _suche = 1.5; pfad = W.weg(position, zp); pi_ = 0
			while pi_ < pfad.size() and Vector2(position.x, position.z).distance_to(pfad[pi_]) < 1.2: pi_ += 1
			if pi_ < pfad.size(): nz = Vector3(pfad[pi_].x, position.y, pfad[pi_].y)
		_lauf(dt, nz, 4.5 if dz < 14.0 else 5.4); fig.spiel("kampflauf")
