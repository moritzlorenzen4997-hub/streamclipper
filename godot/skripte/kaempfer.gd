class_name Kaempfer extends Wesen
# Heldenartige Figur: Mitspieler (steuer "netz"), Arenagegner und Mitstreiter ("ki"), Begleiter in der Welt ("begleiter").
# Als Wesen eingereiht, treffen Hiebe, Pfeile und Zauber des Helden sie ohne Sonderfall.
const ROLLE := {
	"klinge": {"n": "Klinge", "d": 1.0, "hp": 1.0, "v": 4.7, "r": 2.5, "takt": 1.0},
	"axt": {"n": "Axt", "d": 1.45, "hp": 1.25, "v": 4.0, "r": 2.7, "takt": 1.35, "slam": 1},
	"schuetze": {"n": "Schütze", "d": 0.85, "hp": 0.85, "v": 4.8, "r": 2.2, "takt": 1.1, "fern": 11.0},
	"hexer": {"n": "Hexer", "d": 1.0, "hp": 0.9, "v": 4.3, "r": 2.2, "takt": 1.3, "fern": 9.0, "nova": 1},
	"heiler": {"n": "Heiler", "d": 0.75, "hp": 1.1, "v": 4.2, "r": 2.3, "takt": 1.3, "fern": 6.5, "heilt": 1}}
# Bewegungen, die übers Netz gehen; die Nummer ist der Platz in der Liste, darum nur hinten anfügen
const ANI := ["steh", "geh", "lauf", "renn", "hieb", "hieb2", "hieb3", "rolle", "magie", "treffer", "trink", "rede", "slam", "tod", "tod2", "tod3", "schleuder", "stich", "stoss", "schuss", "bogen", "stab", "wirbel", "zauber", "jubel", "bet", "kampf", "kampflauf", "zwei", "zwei2", "axthieb", "dolch"]
const ERSATZ := {"rolle": "kampflauf", "magie": "zwei2", "slam": "axthieb", "trink": "bet", "renn": "kampflauf", "steh": "kampf", "lauf": "kampflauf", "tod2": "tod"}
var steuer := "ki"
var eid := 0
var besitzer := 0
var seite := 1
var rolle := "klinge"
var ro: Dictionary
var guete := 0.5                 # 0 Anfänger, 1 Meister: Reaktion, Kombos, Ausweichen
var kst := 1                     # Stufe
var kkraft := 14.0
var spur: Spur
var arena                        # Arena oder null
var tun := "frei"
var tt := 0.0
var folge := 0
var laenge := 1
var dauer := 0.6
var gewirkt := false
var roll_cd := 0.0
var fest := 0.0
var traenke := 1
var quer := 1.0
var ko := false
var weich := Vector3.ZERO
var zug := Vector3.ZERO
var tuch: MeshInstance3D
var schild_l: Label3D
var opt: Dictionary
var _zahl := -1
var _hieb_alt := 9.0
var _denk := 0.0
var _z = null
var _npc := false
static var _tuecher := {}
static var _klinge: StandardMaterial3D
static var _dunkel := {}

func _init(haupt, o: Dictionary, p: Vector3) -> void:
	super(haupt, "jaeger", p); remove_child(fig); fig.free(); opt = o; steuer = o.get("steuer", "ki"); eid = o.get("e", 0); besitzer = o.get("o", 0); seite = o.get("s", 1); rolle = o.get("rolle", "klinge"); ro = ROLLE[rolle]; guete = o.get("guete", 0.5); kst = o.get("st", 1); _npc = o.get("npc", "") != ""
	var gr: float = clampf(o.get("gr", 1.0), 0.85, 1.15); var wf: String = o.get("wf", "schatten")
	if _npc: var l: Dictionary = Gilde.LEUTE[o.npc]; modell = "menschen/" + l.m; fig = Figur.neu(modell, gr); fig.gib(l.wf)
	else: modell = "alt/held"; fig = Figur.neu(modell, gr); _kleide(wf)
	add_child(fig); rad = 0.4; hoch = 1.85 * gr; yaw = o.get("yaw", 0.0); fig.rotation.y = yaw; a = a.duplicate(); a.n = o.get("n", "Schatten"); a.erase("boss"); a.beute = {}; a.xp = 0
	# Leben in Hieben eines gleich starken Helden (12 bis 30), Kraft als Anteil an dessen Leben (7 bis 12 % nach Rüstung)
	mhp = 16.0 * Rpg.faktor(kst) * (1.0 + 0.016 * (3 + kst)) * lerpf(12.0, 30.0, guete) * ro.hp; hp = mhp; kkraft = (101.0 + 13.0 * kst) * lerpf(0.07, 0.12, guete) / 0.65 * ro.d; st = "ruhe"; cd = randf_range(0.5, 1.2); traenke = 1 if guete > 0.3 else 0
	if "stufe" in self: set("stufe", kst)
	schild_l = Label3D.new(); schild_l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; schild_l.font = h.ui.f2; schild_l.font_size = 44; schild_l.outline_size = 12; schild_l.pixel_size = 0.0052; schild_l.position.y = hoch + 0.42; schild_l.visibility_range_end = 38.0; schild_l.cast_shadow = 0; add_child(schild_l); _schrift(); fig.spiel(_an("steh"))
func _schrift() -> void: schild_l.text = "%s%s  %d" % ["[%s] " % opt.k if opt.get("k", "") != "" else "", a.n, kst]; schild_l.modulate = Color(1, 0.72, 0.62) if arena and seite == 1 else Color(0.80, 0.92, 1.0)
func _kleide(wf: String) -> void:
	# wie Held.ruest(), aber mit geteilten Materialien
	var um := int(opt.get("um", 0)); var schwarz: bool = opt.has("schatten")
	for m in fig.netze:
		m.lod_bias = 0.6
		if m.name == "Umhang":
			tuch = m; var k := "s" if schwarz else str(um)
			if not _tuecher.has(k): var q := ShaderMaterial.new(); q.shader = load("res://shader/netz_umhang.gdshader"); q.set_shader_parameter("bild", (m.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture); q.set_shader_parameter("farbe", Color(0.10, 0.05, 0.16) if schwarz else Netz.umhangfarbe(um)); _tuecher[k] = q
			m.material_override = _tuecher[k]
		elif m.name == "Klinge":
			if _klinge == null: _klinge = m.mesh.surface_get_material(0).duplicate(); _klinge.emission_enabled = true; _klinge.emission = Color(0.30, 0.05, 0.55); _klinge.emission_energy_multiplier = 0.7
			m.set_surface_override_material(0, _klinge); m.visible = Rpg.WAFFE[wf].m == ""
		elif schwarz:
			for s in m.mesh.get_surface_count():
				var q: Material = m.mesh.surface_get_material(s); if not _dunkel.has(q): var d: BaseMaterial3D = q.duplicate(); d.albedo_color = Color(0.34, 0.27, 0.46); d.vertex_color_use_as_albedo = true; _dunkel[q] = d
				m.set_surface_override_material(s, _dunkel[q])
	if Rpg.WAFFE[wf].m != "": fig.gib(Rpg.WAFFE[wf].m, "b7", Vector3(PI / 2, 0, 0), Vector3(0, -0.075, 0.03), 1.2)
func _an(n: String) -> String: return n if fig.hat(n) else ERSATZ.get(n, "hieb") if fig.hat(ERSATZ.get(n, "hieb")) else "steh"

func boss() -> bool: return false
func lebt() -> bool: return not ko and not tot
func fertig() -> bool: return false
func _wach(_dz: float, _sicht: float) -> void: pass
# Der Held (oder ein Wesen der Welt) trifft diese Figur. Weitere Angaben künftiger Angriffsarten werden geduldet.
func treffer(n: float, von: Vector3, vom_held := true, wucht := 0.0, _x = null, _y = null) -> void:
	if ko or tot or not is_finite(n): return
	if vom_held and wucht == 0.0 and h.held.st == "schlag" and h.held.kombo == 2: wucht = 0.5
	if steuer == "netz":
		if arena == null or not arena.laeuft() or not vom_held: return
		arena.schlag(null, self, n, n / maxf(1.0, S.schaden()), wucht, ""); zeig(n, von, wucht)
	elif arena:
		if arena.laeuft(): nimm(n, n / maxf(1.0, S.schaden()), von, wucht)
	else: nimm(n, 1.0, von, wucht)
# Elemente wirken in der Arena abgeschwächt
func element(el: String, e: int, von: Vector3, _z: float) -> void:
	if ko or steuer == "netz" or (arena and not arena.laeuft()): return
	var r := position - von; r.y = 0
	match el:
		"feuer": brennt = 1.5 + 0.5 * e
		"wasser": weich = r.normalized() * (8.0 + 2.0 * e)
		"blitz", "erde": _tu("taumel", 0.5 + 0.12 * e); fig.in_zeit("treffer", dauer); if el == "erde": h.ball.fessle(self, dauer)
func zeig(n: float, von: Vector3, wucht: float) -> void:
	blitzt = 0.09; fig.blitz(true); Ton.bei("hit", position, 0.9); h.ui.zahl(position + Vector3(randf_range(-0.3, 0.3), hoch, 0), str(roundi(n)), Color(1, 0.92, 0.6)); h.fx("blut", position + Vector3(0, hoch * 0.6, 0)); var r := position - von; r.y = 0; fig.ruck(r.normalized(), 1.0 + wucht)
# Schaden an einer selbst gesteuerten Figur; f = Stärke im Verhältnis zu einem gewöhnlichen Hieb
func nimm(n: float, f: float, von: Vector3, wucht := 0.0) -> void:
	if ko: return
	if tun == "rolle" and tt < 0.42: h.ui.zahl(position + Vector3(0, 1.9, 0), "Ausgewichen", Color(0.75, 0.9, 1)); return
	if arena and arena.fair(): n = f * arena.FAIR * mhp
	zeig(n, von, wucht); hp = maxf(0.0, hp - n); var r := position - von; r.y = 0; r = r.normalized()
	if fest <= 0.0 and (wucht >= 0.4 or randf() < 0.40 - 0.3 * guete) and tun != "rolle" and not (tun in ["schlag", "ring"] and randf() < guete): _tu("taumel", 0.38 + 0.2 * wucht); fest = 1.6 + 1.6 * guete; fig.in_zeit(fig.treffclip(r), dauer); weich = r * (3.0 + 4.0 * wucht)
	if hp <= 1.0: raus()
func raus() -> void:
	if ko: return
	hp = 1.0; ko = true; tun = "ko"; tt = 0.0; st = "tod"; fig.ruhe(); fig.blitz(false); fig.in_zeit(_an(["tod", "tod2"][randi() % 2]), 1.3); Ton.bei("fall", position, 0.8); h.fx("staub", position + Vector3(0, 0.3, 0)); if arena and steuer != "netz": arena.melde_ko(eid)
func auf() -> void: ko = false; hp = mhp; tun = "frei"; st = "ruhe"; fig.spiel(_an("steh"))

func _tu(n: String, d: float) -> void: tun = n; tt = 0.0; dauer = d; gewirkt = false
func schritt(dt: float) -> void:
	tt += dt; cd -= dt; roll_cd -= dt; fest -= dt; if blitzt > 0.0: blitzt -= dt; if blitzt <= 0.0: fig.blitz(false)
	var alt := position; var d := position.distance_to(h.held.position)
	if brennt > 0.0:
		if steuer == "netz":
			brennt = 0.0; if arena: arena.schlag(null, self, 0.0, 0.0, 0.0, "brand")
		else: brennt -= dt; hp = maxf(1.0, hp - dt * mhp * 0.02)
	if weich.length_squared() > 0.05: position = W.geh(position, weich * dt, rad); weich = weich.lerp(Vector3.ZERO, minf(1, dt * 8))
	if steuer == "netz": _netz(dt)
	elif not ko: _ki(dt)
	position.y = maxf(W.H(position.x, position.z), W.wasser(position.x, position.z) - 1.15); fig.rotation.y = yaw; var echt := minf(9.0, Vector2(position.x - alt.x, position.z - alt.z).length() / maxf(dt, 0.001)); tempo = echt
	if tuch and d < 30.0: zug = zug.lerp(Vector3(0, 0, -clampf(echt * 0.13, 0.0, 0.85)), minf(1, dt * 6)); tuch.set_instance_shader_parameter("zug", Vector4(zug.x, 0, zug.z, 0.18 + echt * 0.07))
	fig.schritt(dt, d)

# ── Fernsteuerung: Zwischenbilder aus den empfangenen Lagen ──
class Spur:
	const VERZUG := 130.0        # ms, so weit läuft die Darstellung hinterher
	var l: Array = []            # [Zeit des Senders in ms, x, z, Blick]
	var ab := 1e18               # kleinster Abstand unserer Uhr zu der des Senders
	var ani := 0; var tempo := 1.0; var zahl := 0; var hp := 1.0; var ort := 0; var kampf := 0; var roh := 0; var da := -100000
	func rein(ts: int, x: float, z: float, y: float) -> bool:
		var t := float(ts); var dl := (ts - roh) & 0xffff
		if not l.is_empty():
			if dl == 0 or dl > 32768: return false
			t = l[-1][0] + dl
		roh = ts; var jetzt := float(Time.get_ticks_msec()); ab = minf(ab + 0.4, jetzt - t); da = int(jetzt); l.append([t, x, z, y]); if l.size() > 8: l.pop_front()
		return true
	func lage() -> Vector3:
		var t := Time.get_ticks_msec() - ab - VERZUG; var n := l.size(); if n == 0: return Vector3.ZERO
		for i in range(n - 1, 0, -1):
			if t >= l[i - 1][0]:
				var p: Array = l[i - 1]; var q: Array = l[i]; if absf(p[1] - q[1]) + absf(p[2] - q[2]) > 12.0: return Vector3(q[1], q[2], q[3])
				var k := clampf((t - p[0]) / maxf(1.0, q[0] - p[0]), 0.0, 1.25); return Vector3(lerpf(p[1], q[1], k), lerpf(p[2], q[2], k), lerp_angle(p[3], q[3], minf(k, 1.0)))
		return Vector3(l[0][1], l[0][2], l[0][3])
func _netz(_dt: float) -> void:
	if spur == null or spur.l.is_empty() or (arena and spur.ort != 1):
		if not ko: fig.spiel(_an("steh"))
	else:
		st = "jagd" if arena and arena.laeuft() and not ko and seite == 1 else "ruhe"; var v := spur.lage(); position.x = v.x; position.z = v.y; yaw = v.z; if arena: hp = maxf(1.0, spur.hp * mhp)
		if ko: return
		var n := _an(ANI[spur.ani])
		if spur.zahl != _zahl:
			if _zahl >= 0: fig.spiel(n, spur.tempo, true); if ANI[spur.ani] in ["magie", "schuss", "bogen", "stab", "zauber"]: Netz.schuss(self, null, 0.0, 0.0, 0.25)
			_zahl = spur.zahl
		elif fig.akt != n: fig.spiel(n, spur.tempo)
		else: fig.ap.speed_scale = spur.tempo

# ── Eigener Kopf ──
func _ki(dt: float) -> void:
	_denk -= dt; var begl := steuer == "begleiter"
	if _denk <= 0.0 or (_z != null and not is_instance_valid(_z)): _denk = 0.3; _z = Netz.ziel_fuer(self) if begl else arena.ziel_fuer(self) if arena else null
	if _z != null and not (begl or arena.laeuft()): _z = null
	if _z == null:
		st = "ruhe"; if tun != "frei" and tt < dauer: return
		tun = "frei"; if begl: _folge(dt)
		else: fig.spiel(_an("steh"))
		return
	st = "jagd"; var zp: Vector3 = _z.position; var v := zp - position; v.y = 0; var l := v.length(); var r := v / maxf(l, 0.01); var schau := atan2(v.x, v.z); var vor := Vector3(sin(yaw), 0, cos(yaw)); var zrad: float = _z.rad if "rad" in _z else 0.4
	match tun:
		"frei":
			yaw = lerp_angle(yaw, schau, minf(1, dt * (6.0 + 5.0 * guete))); if _ausweichen(l, r): return
			if traenke > 0 and hp < mhp * 0.33 and l > 4.5: traenke -= 1; _tu("trink", 1.0); fig.in_zeit(_an("trink"), 1.0); return
			if ro.has("heilt") and cd <= 0.0: var q = arena.wund(seite) if arena else h.held if S.d.hp < S.max_hp() * 0.6 else null; if q: _z = q; _denk = 1.0; _tu("heil", 0.9); fig.in_zeit(_an("magie"), 0.9); return
			var nah: bool = l < float(ro.r) + zrad * 0.5
			if cd <= 0.0 and nah:
				if (ro.has("slam") and randf() < 0.35) or (ro.has("nova") and randf() < 0.6): _tu("ring", 1.1 - 0.25 * guete); fig.in_zeit(_an("slam"), dauer); h.ring(position, 3.6, dauer * 0.62, Color(1, 0.3, 0.1) if seite == 1 else Color(0.3, 0.6, 1)); return
				folge = 0; laenge = 1 + int(randf() < 0.3 + 0.7 * guete) + int(randf() < guete); _hieb(schau); return
			if cd <= 0.0 and ro.has("fern") and l < 22.0 and l > 3.0: yaw = schau; _tu("schuss", 0.85); fig.in_zeit(_an("magie") if not _npc or rolle != "schuetze" else "bogen", 0.85); Ton.bei("cast", position, 0.5); return
			# Stellung: nahe heran, fern auf Abstand, dabei seitlich kreisen
			var soll: float = float(ro.get("fern", float(ro.r) * 0.8)) if cd > -2.0 or ro.has("fern") else 1.5; var g := 0.0; if randf() < dt * 0.5: quer = -quer
			if l > soll + (0.4 if cd <= 0.0 else 1.5): g = 1.0
			elif l < soll - 2.0 and ro.has("fern"): g = -0.8
			elif cd > 0.35 and not ro.has("fern") and l < 3.4: g = -0.45
			var w := (r * g + r.cross(Vector3.UP) * quer * (0.55 if absf(g) < 0.9 else 0.15)); var alt := position; var tp: float = ro.v * (1.0 + 0.12 * guete) * minf(1.0, w.length())
			position = W.geh(position, w.normalized() * tp * dt, rad); if position.distance_to(alt) < tp * dt * 0.3: quer = -quer; position = W.geh(position, r.cross(Vector3.UP) * quer * tp * dt, rad)
			fig.spiel(_an("lauf" if tp > 2.2 else "geh"), clampf(tp / (4.4 if tp > 2.2 else 1.5), 0.6, 1.4))
		"schlag":
			var q := tt / dauer; if q < 0.38: yaw = lerp_angle(yaw, schau, dt * 5.0)
			if q > 0.12 and q < 0.42 and l > 1.3 + zrad: position = W.geh(position, vor * 4.0 * dt, rad)
			if q > 0.42 and not gewirkt:
				gewirkt = true; Ton.bei("swing", position, 0.6); if l < float(ro.r) + 0.45 + zrad * 0.5 and (r.dot(vor) > 0.35 or l < 1.0): Netz.trifft(self, _z, kkraft * (1.45 if folge == 2 else 1.0), 1.45 if folge == 2 else 1.0, 0.5 if folge == 2 else 0.0, "")
			if q >= 0.82:
				if folge + 1 < laenge and l < float(ro.r) + 1.6: folge += 1; _hieb(schau)
				elif q >= 1.0: _frei(randf_range(0.5, 1.3))
		"ring":
			if tt > dauer * 0.62 and not gewirkt:
				gewirkt = true; Ton.bei("boom", position, 0.7); h.fx("feuer" if ro.has("nova") else "staub", position + Vector3(0, 0.4, 0)); for q in (Netz.feinde_nah(position, 3.6) if begl else arena.gegner(seite)): if q.position.distance_to(position) < 3.6 + (q.rad if "rad" in q else 0.4): Netz.trifft(self, q, kkraft * 1.6, 1.6, 0.8, "brand" if ro.has("nova") else "")
			if tt > dauer: _frei(randf_range(1.0, 1.8))
		"schuss":
			if tt < 0.4: yaw = lerp_angle(yaw, schau, dt * 9.0)
			elif not gewirkt: gewirkt = true; Netz.schuss(self, _z, kkraft * 0.95, 0.95, 0.0)
			if tt > dauer: _frei(randf_range(0.9, 1.9) * (1.35 - 0.6 * guete))
		"heil":
			if tt > 0.5 and not gewirkt:
				gewirkt = true; h.fx("heil", zp + Vector3(0, 1, 0)); Ton.bei("potion", zp, 0.6)
				if _z is Held: S.d.hp = minf(S.max_hp(), S.d.hp + S.max_hp() * 0.12)
				else: _z.hp = minf(_z.mhp, _z.hp + _z.mhp * 0.12)
			if tt > dauer: _denk = 0.0; _frei(3.0)
		"rolle":
			position = W.geh(position, Vector3(sin(yaw), 0, cos(yaw)) * lerpf(8.6, 3.6, tt / 0.55) * dt, rad); if tt > 0.55: _frei(0.15)
		"trink": if tt > dauer: hp = minf(mhp, hp + mhp * 0.3); h.fx("heil", position + Vector3(0, 1, 0)); _frei(0.3)
		_: if tt > dauer: _frei(0.25)
func _frei(c: float) -> void: tun = "frei"; tt = 0.0; cd = c * ro.takt * (1.3 - 0.6 * guete)
func _hieb(schau: float) -> void: _tu("schlag", (0.98 if folge == 2 else 0.86) - 0.26 * guete); yaw = lerp_angle(yaw, schau, 0.6); fig.in_zeit(_an(["hieb", "hieb2", "hieb3"][folge]), dauer)
func _ausweichen(l: float, r: Vector3) -> bool:
	# einmal je gegnerischem Schlag würfeln, nicht jedes Bild
	var hieb: bool = _z is Held and _z.st == "schlag"; var zt: float = _z.t if hieb else 9.0; var neu := hieb and zt < _hieb_alt; _hieb_alt = zt; if not neu or l > 3.6 or roll_cd > 0.0 or randf() > 0.12 + 0.55 * guete: return false
	roll_cd = 3.4 - 1.8 * guete; _tu("rolle", 0.55); var w := r.cross(Vector3.UP) * quer * 1.2 - r * 0.6; yaw = atan2(w.x, w.z); fig.in_zeit(_an("rolle"), 0.58); Ton.bei("roll", position, 0.5); return true
func _folge(dt: float) -> void:
	var p: Vector3 = h.held.position; var ziel := p + Vector3(sin(h.held.yaw - 2.3), 0, cos(h.held.yaw - 2.3)) * 2.3; var v := ziel - position; v.y = 0; var l := v.length()
	if l > 30.0: position = h._platz(p) if W.kerker == null else p; return
	if l < 0.7 or (l < 1.8 and fig.akt == _an("steh")): fig.spiel(_an("steh")); return
	var tp := minf(7.4, 1.4 + l * 1.5); yaw = lerp_angle(yaw, atan2(v.x, v.z), minf(1, dt * 9)); position = W.geh(position, v / l * minf(tp * dt, l), rad); fig.spiel(_an("renn" if tp > 5.4 else "lauf" if tp > 2.4 else "geh"), clampf(tp / (6.6 if tp > 5.4 else 4.4 if tp > 2.4 else 1.5), 0.7, 1.5))
