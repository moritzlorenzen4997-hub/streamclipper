class_name Arena extends Kerker
# Kampfplatz unter dem Kreuzweg, eigener Ort wie ein Dungeon. Kämpfe 1v1 bis 4v4 gegen Mitspieler, Schattenkämpfer oder gemischt.
# Niemand stirbt und niemand verliert Gegenstände: Bei 1 Leben ist man raus.
const R := 15.0
const M := Vector3(69, -300, 69)
const FAIR := 0.075              # "fair": ein gewöhnlicher Hieb kostet jeden diesen Anteil des Lebens
const DAUER := 180.0
const ANLAUF := 3.6
# Schattenkämpfer: zehn Ränge
const RAENGE := [
	{"n": "Schattenlehrling Piet", "rolle": "klinge", "wf": "schwert", "st": 2, "q": 0.05, "gold": 40, "s": "Ich mach das erst seit gestern. Sei bitte vorsichtig mit dem Gesicht."},
	{"n": "Die Halbe Hilde", "rolle": "axt", "wf": "axt", "st": 5, "q": 0.15, "gold": 60, "s": "Die andere Hälfte wartet draußen. Falls es länger dauert."},
	{"n": "Pfeil-Paul", "rolle": "schuetze", "wf": "bogen", "st": 8, "q": 0.25, "gold": 85, "s": "Bleib einfach da stehen. Ja. Genau so. Danke."},
	{"n": "Magister Rußbart", "rolle": "hexer", "wf": "stab", "st": 11, "q": 0.35, "gold": 110, "s": "Der Bart war einmal weiß. Und länger. Und an mir befestigt."},
	{"n": "Schwester Nadelstich", "rolle": "heiler", "wf": "hammer", "st": 15, "q": 0.45, "gold": 145, "s": "Das tut jetzt gleich ein bisschen weh. Mir nicht."},
	{"n": "Korbinian Krummsäbel", "rolle": "klinge", "wf": "khopesh", "st": 19, "q": 0.55, "gold": 190, "s": "Der Säbel war gerade, bis er mich kennenlernte."},
	{"n": "Die Stumme Axt", "rolle": "axt", "wf": "grossaxt", "st": 24, "q": 0.65, "gold": 240, "s": "…"},
	{"n": "Mondfinger", "rolle": "schuetze", "wf": "bogen", "st": 30, "q": 0.78, "gold": 310, "s": "Ich habe dich schon getroffen. Du weißt es nur noch nicht."},
	{"n": "Die Aschenfrau", "rolle": "hexer", "wf": "stab", "st": 37, "q": 0.9, "gold": 400, "s": "Alle sagen, ich brenne für meinen Beruf. Alle, die noch reden."},
	{"n": "Dein Schatten", "rolle": "klinge", "wf": "schatten", "st": 45, "q": 1.0, "gold": 600, "s": "Endlich. Ich hatte es satt, dir immer nur hinterherzulaufen."}]
var kampf := {}                  # {id, mo, netz, t: [{e, o, s, n, w, id, k, ki}], z, lauf, raus, rang, von}
var figuren := {}                # eid -> Kaempfer (alle außer dem Helden)
var _aus: Array = []
var _tor: Dictionary
var _meister: Dictionary
var _pub: ShaderMaterial
var _jubel := 0.0
var _liegt := false
var _budget := {}                # eid des Angreifers -> [Zeit, Summe]
var _letzt := {}
var _wart := {}

func _init(haupt) -> void:
	super(haupt, "hoehle"); id = "arena"; licht = Color(0.86, 0.72, 0.60); start = M + Vector3(0, 0, 11.5)
	th = {"n": "Arena am Kreuzweg", "wand": "pflaster", "boden": "sand", "text": "»Verletzte bitte links raustragen, Tote rechts. Tote gab es noch nie. Das Schild war schon da.«", "g": [], "deko": []}
	_bauplatz()
func _bau() -> void: pass
func wand(p: Vector3) -> bool: return Vector2(p.x - M.x, p.z - M.z).length() > R - 0.25 or p.y > Y + 8.0
const SAEULE := [Vector2(6.2, 6.2), Vector2(-6.2, 6.2), Vector2(6.2, -6.2), Vector2(-6.2, -6.2)]
func schieb(p: Vector3, r: float) -> Vector3:
	var v := Vector2(p.x - M.x, p.z - M.z)
	for s in SAEULE: var q: Vector2 = v - s; var l := q.length(); if l < 0.62 + r and l > 0.001: v = s + q / l * (0.62 + r)
	v = v.limit_length(R - r - 0.1); return Vector3(M.x + v.x, p.y, M.z + v.y)
func hieb(_p: Vector3) -> void: pass
func oeffne() -> bool: return false

static func nutze(haupt) -> void:
	if haupt.kerker: GildeUi.new(haupt).arena()
	else: betrete(haupt)
static func betrete(haupt) -> Arena:
	# wie Haupt._rein, nur mit eigenem Ort
	if haupt.kerker is Arena: return haupt.kerker
	if haupt.kerker: haupt._raus()
	haupt.ui.blende(); haupt.oben = haupt.held.position; haupt.sichern(); haupt._leere()
	for d in haupt.fest: if d.has("n3"): d.n3.queue_free(); d.erase("n3")
	for d in haupt.fest: d.erase("da_")
	haupt.dinge.clear(); var a := Arena.new(haupt); haupt.kerker = a; haupt.add_child(a); W.kerker = a; haupt.held.setz(a.start, PI); a._dinge(); if haupt.hund: haupt.hund.position = a.start + Vector3(2, 0, 0)
	Ton.spiel("tuer"); S.sag(a.th.n, "gross"); S.sag(a.th.text); Netz.wach(); return a
func _dinge() -> void:
	_tor = h.ding({"p": M + Vector3(0, 0, R - 1.4), "art": "ausgang", "txt": "Zurück ans Tageslicht", "k": 1, "r": 2.2})
	_meister = h.ding({"p": M + Vector3(-5.5, 0, 12.2), "art": "arena", "id": "meister", "txt": "Arenameisterin Hedwig ansprechen", "k": 1, "r": 2.4})
func _exit_tree() -> void:
	if not kampf.is_empty(): _raeume(); Netz.kampf_weg()

func _bauplatz() -> void:
	# Sand, Mauer und drei Ränge als wenige zusammengefasste Netze
	var sand := SurfaceTool.new(); var stein := SurfaceTool.new(); sand.begin(Mesh.PRIMITIVE_TRIANGLES); stein.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 40
	var viereck := func(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, uc: Vector2) -> void:
		for e in [[a, ua], [b, Vector2(uc.x, ua.y)], [c, uc], [a, ua], [c, uc], [d, Vector2(ua.x, uc.y)]]: s.set_uv(e[1]); s.add_vertex(e[0])
	var ring_ := [[R, 0.0, R, 2.6], [R, 2.6, R + 1.0, 2.6], [R + 1.0, 2.6, R + 1.0, 2.2], [R + 1.0, 2.2, R + 2.6, 2.2], [R + 2.6, 2.2, R + 2.6, 3.4], [R + 2.6, 3.4, R + 4.4, 3.4], [R + 4.4, 3.4, R + 4.4, 4.7], [R + 4.4, 4.7, R + 6.4, 4.7], [R + 6.4, 4.7, R + 6.4, 9.5]]
	for i in n:
		var a := i / float(n) * TAU; var b := (i + 1) / float(n) * TAU; var va := Vector3(sin(a), 0, cos(a)); var vb := Vector3(sin(b), 0, cos(b)); sand.set_uv(Vector2.ZERO)
		for j in 3:
			var r0 := R * j / 3.0; var r1 := R * (j + 1) / 3.0
			for p in ([va * r0, va * r1, vb * r1, va * r0, vb * r1, vb * r0] if j > 0 else [Vector3.ZERO, va * r1, vb * r1]): sand.set_uv(Vector2(p.x, p.z)); sand.add_vertex(p)
		for q in ring_: viereck.call(stein, va * q[0] + Vector3(0, q[1], 0), va * q[2] + Vector3(0, q[3], 0), vb * q[2] + Vector3(0, q[3], 0), vb * q[0] + Vector3(0, q[1], 0), Vector2(a * R, q[1] + q[0]), Vector2(b * R, q[3] + q[2]))
	for e in [[sand, "sand", Color(0.95, 0.86, 0.72)], [stein, "pflaster", Color(0.92, 0.86, 0.80)]]:
		e[0].index(); e[0].generate_normals(); e[0].generate_tangents(); var m := MeshInstance3D.new(); m.mesh = e[0].commit(); var mt := _mat(e[1]); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.albedo_color = e[2]; m.material_override = mt; m.position = M; add_child(m)
	for s in SAEULE: _stell("dinge/column_doric", M + Vector3(s.x, 0, s.y), 0.0, 1.0)
	for i in 8:
		var a := i / 8.0 * TAU + PI / 8; var v := Vector3(sin(a), 0, cos(a)); var f := M + v * (R - 0.15) + Vector3(0, 2.3, 0); fackeln.append(f); var s: Node3D = h.u.leuchtpunkt(Color(1, 0.55, 0.2, 0.9), 1.1); s.position = f; add_child(s); scheine.append(s)
		var b := MeshInstance3D.new(); b.mesh = Gilde.wappennetz(Gilde.g().w if Gilde.da() and i % 2 == 0 else [4, [6, 0, 8, 4][i / 2], 5, 3] if i % 2 == 0 else [4, 7, 0, 6]); var a2 := a + PI / 8; b.position = M + Vector3(sin(a2), 0, cos(a2)) * (R - 0.12) + Vector3(0, 1.55, 0); b.rotation.y = a2 + PI; b.scale = Vector3(0.75, 0.85, 1); b.visible = i != 7; add_child(b)
	_stell("dinge/sword_rack", M + Vector3(-8.0, 0, 11.4), 2.4); _stell("dinge/bench_1", M + Vector3(8.2, 0, 11.2), -2.4)
	var gm := Figur.neu("menschen/f_4"); add_child(gm); gm.position = M + Vector3(-5.9, 0, 12.6); gm.rotation.y = 2.5; gm.spiel("stehf"); _aus.append(gm)
	# Publikum: 230 Kopien eines Netzes, ein Zeichenaufruf
	var st := []; var haut := Color(0.42, 0.30, 0.22); st.append(["k2", Color(0.20, 0.15, 0.13), Vector3(0.52, 0.72, 0.36), Vector3(0, 0.40, 0)]); st.append(["k2", haut, Vector3(0.27, 0.32, 0.27), Vector3(0, 0.93, 0)]); var pn := Fundorte.netz("publikum", st); _pub = ShaderMaterial.new(); _pub.shader = load("res://shader/netz_publikum.gdshader")
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = pn; mm.instance_count = 230; var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 230:
		var k := i % 3; var a := r.randf() * TAU; var ra: float = [R + 1.8, R + 3.5, R + 5.4][k]; var y: float = [2.2, 3.4, 4.7][k]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a + PI).scaled(Vector3.ONE * r.randf_range(0.85, 1.1)), Vector3(sin(a) * ra, y, cos(a) * ra))); mm.set_instance_color(i, Color.from_hsv(r.randf(), r.randf_range(0.1, 0.5), r.randf_range(0.5, 1.5)))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _pub; mi.position = M; mi.cast_shadow = 0; add_child(mi)

# ── Kampf ──
func laeuft() -> bool: return kampf.get("lauf", false)
func fair() -> bool: return kampf.get("mo", "") == "fair"
func im_kampf() -> bool: return not kampf.is_empty()
func auftragstext() -> String: return "Kampf läuft: noch %d Sekunden" % maxi(0, int(DAUER - kampf.z)) if laeuft() else "Sprich mit Hedwig oder fordere jemanden heraus"
func mein_e() -> int: return kampf.ich
func _eintrag(e: int) -> Dictionary:
	for t in kampf.t: if t.e == e: return t
	return {}
func _node(e: int): return h.held if e == mein_e() else figuren.get(e)
func drin(e: int) -> bool: return not kampf.is_empty() and not kampf.raus.has(e) and not _eintrag(e).is_empty()
func starte(k: Dictionary) -> void:
	if im_kampf(): _raeume()
	kampf = k; k.merge({"z": -ANLAUF, "lauf": false, "raus": {}, "rang": -1, "netz": false, "vorbei": false}); k["ich"] = Netz.ich if k.netz else 1; _liegt = false; _budget.clear(); _letzt.clear(); _wart.clear(); _tor.txt = ""; _meister.txt = ""; h.aktion = null; Netz.begleiter_weg(true); var z := [0, 0]; var ich_s := int(_eintrag(mein_e()).s)
	# Der Trank gehört zum Kampf, nicht zum Gepäck: danach ist alles wieder da
	Gilde.duell()["vorher"] = S.hab("trank"); S.d.stoff["trank"] = 1 if fair() else mini(2, S.hab("trank")); S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); h.held.fluch = 0.0; h.held.brand = 0.0
	for t in k.t:
		var n: int = k.t.filter(func(x): return x.s == t.s).size(); var i: int = z[t.s]; z[t.s] += 1; var vorn := -1.0 if t.s == 0 else 1.0; var p := M + Vector3((i - (n - 1) * 0.5) * 3.0, 0, vorn * 8.5)
		if t.e == mein_e(): h.held.setz(p, 0.0 if t.s == 0 else PI); continue
		var o: Dictionary = t.ki.duplicate() if t.has("ki") else Netz.aussehen(t.o); o.merge({"e": t.e, "o": t.o, "s": 1 if t.s != ich_s else 0, "n": t.n, "k": t.get("k", ""), "steuer": "ki" if t.has("ki") and t.o == mein_e() else "netz", "yaw": 0.0 if t.s == 0 else PI}, true)
		var f := Kaempfer.new(h, o, p); f.arena = self; h.add_child(f); f._schrift(); figuren[t.e] = f; if f.steuer == "netz": f.spur = Netz.spur(t.e)
		if t.s != ich_s: h.wesen.append(f); f.set_meta("k", true)
	h.held.kpitch = -0.12; S.sag("Mach dich bereit", "gross"); Ton.spiel("bell", 0.7); Netz.wach(); Netz.hud.wach()
func gegner(s: int) -> Array:
	# s aus Sicht der Figuren: 0 = meine Seite, 1 = Gegner
	var o := []; if s == 1 and drin(mein_e()): o.append(h.held)
	for f in figuren.values(): if f.seite != s and not f.ko: o.append(f)
	return o
func ziel_fuer(f: Kaempfer):
	var b = null; var bd := 1e9
	for q in gegner(f.seite): var l: float = q.position.distance_to(f.position) * (0.8 if q == f._z else 1.0); if l < bd: bd = l; b = q
	return b
func wund(s: int):
	for f in figuren.values(): if f.seite == s and not f.ko and f.steuer != "netz" and f.hp < f.mhp * 0.6: return f
	return h.held if s == 0 and drin(mein_e()) and S.d.hp < S.max_hp() * 0.6 else null
# von: null = der Held, sonst eine selbst gesteuerte Figur
func schlag(von, ziel, n: float, f: float, wucht: float, art: String) -> void:
	if not laeuft() or not drin(von.eid if von else mein_e()): return
	var vp: Vector3 = von.position if von else h.held.position
	if ziel is Held: _mich(n, f, vp, art)
	elif ziel.steuer == "netz": Netz.sende(ziel.besitzer, {"k": "T", "m": kampf.id, "a": ziel.eid, "b": von.eid if von else mein_e(), "n": snappedf(n, 0.1), "f": snappedf(f, 0.01), "w": snappedf(wucht, 0.1), "x": art})
	else: ziel.nimm(n, f, vp, wucht); if art == "brand": ziel.brennt = 2.0
func _mich(n: float, f: float, von: Vector3, art: String) -> void:
	if _liegt or S.d.hp <= 1.0: return
	var v := float(S.d.hp); var soll := f * FAIR * S.max_hp() if fair() else n * (1.0 - S.abwehr()); if kampf.netz: soll = minf(soll, S.max_hp() * 0.45)       # niemand fällt vom ersten Treffer
	if h.zustand == "spiel":
		# Held.schaden prüft Rolle und Schonzeit und zeigt den Treffer; das Leben rechnet die Arena selbst, damit hier niemand stirbt
		S.d.hp = 1000000.0; h.held.schaden(soll / maxf(0.05, 1.0 - S.abwehr()), von, art, 1); var ab := 1000000.0 - float(S.d.hp); S.d.hp = v if ab < 0.1 else maxf(1.0, v - ab); return
	S.d.hp = maxf(1.0, v - soll)
# Treffer aus dem Netz: nur glauben, was möglich ist
func treffer_an(von: int, d: Dictionary) -> void:
	if not laeuft() or not kampf.netz: return
	var b := int(d.b); var a := int(d.a); var tb := _eintrag(b); var ta := _eintrag(a); if tb.is_empty() or ta.is_empty() or tb.o != von or ta.o != mein_e() or tb.s == ta.s or not drin(a) or not drin(b): return
	var wer: Kaempfer = figuren.get(b); var ziel = _node(a); if wer == null or ziel == null: return
	if wer.position.distance_to(ziel.position) > 27.0: return
	var gr := Netz.grenze(wer.kst, wer.opt.get("wf", "schwert")); var n := clampf(d.n, 0.0, gr); var f := clampf(d.f, 0.0, 3.5); var t := Time.get_ticks_msec(); var bu: Array = _budget.get_or_add(b, [t, 0.0]); if t - bu[0] > 1000: bu[0] = t; bu[1] = 0.0
	if bu[1] > 5.5: return                       # mehr als gut fünf Hiebe je Sekunde schafft keiner
	bu[1] += maxf(f, 0.3 if n <= 0.0 else n / gr * 3.0); var art: String = d.x if d.x in ["brand", "fluch"] else ""
	if n <= 0.0:
		if art == "brand" and ziel is Held: h.held.brand = 2.0
		elif art == "brand": ziel.brennt = 2.0
	elif ziel is Held: _mich(n, f, wer.position, art)
	else: ziel.nimm(n, f, wer.position, clampf(d.w, 0.0, 1.0))
func melde_ko(e: int) -> void:
	if not drin(e): return
	if not kampf.netz: ist_raus(e)
	elif not _wart.has(e): _wart[e] = true; Netz.sende(NetzDienst.ALLE_ECHO, {"k": "X", "m": kampf.id, "e": e})      # erst das Echo des Wirts zählt, damit alle dieselbe Reihenfolge sehen
func ko_an(von: int, e: int) -> void: if im_kampf() and kampf.netz and _eintrag(e).get("o", -1) == von: ist_raus(e)
func ist_raus(e: int) -> void:
	if not drin(e): return
	kampf.raus[e] = true; _jubel = 2.5; var t := _eintrag(e)
	if e == mein_e(): _lege()
	elif figuren.has(e): figuren[e].raus()
	if kampf.t.size() > 2: S.sag("%s ist raus." % t.n)
	_pruef()
func geht(pid: int) -> void:
	# Mitspieler (und seine Schatten) sind weg
	if not im_kampf() or not kampf.netz or kampf.vorbei: return
	var zu_zweit: bool = kampf.t.size() == 2
	if zu_zweit and not _eintrag(pid).is_empty(): beende(-2); return
	for t in kampf.t: if t.o == pid and drin(t.e): kampf.raus[t.e] = true; if figuren.has(t.e): figuren[t.e].raus()
	_pruef()
func _pruef() -> void:
	if kampf.vorbei: return
	var l := [0, 0]
	for t in kampf.t: if not kampf.raus.has(t.e): l[t.s] += 1
	if l[0] == 0 or l[1] == 0: beende(0 if l[0] > 0 else 1)
func _lege() -> void: _liegt = true; S.d.hp = 1.0; h.held.brand = 0.0; h.held.fig.in_zeit("tod", 1.2); Ton.spiel("fall", 0.8); h.held.wackel = 0.6
# sieger: 0/1 Seite, -1 unentschieden, -2 abgebrochen (zählt nicht)
func beende(sieger: int) -> void:
	if not im_kampf() or kampf.vorbei: return
	kampf.vorbei = true; kampf.lauf = false; kampf["ende"] = 3.2; var s := int(_eintrag(mein_e()).s); var d := Gilde.duell(); _jubel = 4.0
	for f in figuren.values(): if not f.ko: f._z = null; f.st = "ruhe"
	if sieger == -2: S.sag("Kampf abgebrochen", "gross"); S.sag("Dein Gegenüber hat sich in Luft aufgelöst. Es zählt nicht, fühlt sich aber nach Sieg an."); return
	if sieger == -1: S.sag("Unentschieden", "gross"); S.sag("Das Publikum verlangt sein Geld zurück."); return
	var sieg := sieger == s; S.sag("Sieg!" if sieg else "Niederlage", "gross"); Ton.spiel("level" if sieg else "bell")
	if kampf.netz: _wertung(sieg, s, d)
	else: _lohn(sieg, d)
	S.geaendert.emit()
func _wertung(sieg: bool, s: int, d: Dictionary) -> void:
	d["s" if sieg else "n"] = int(d["s" if sieg else "n"]) + 1; var w := 0; var n := 0
	for t in kampf.t: if t.s != s and not t.has("ki"): w += int(t.w); n += 1; Gilde.merke(t.id, t.n, t.k, t.w)
	if n > 0: var p := Gilde.wertung(w / n, sieg); S.sag("Wertung %s%d, jetzt %d" % ["+" if p >= 0 else "", p, d.w], "auftrag"); Netz.steck_neu()
	if sieg: Gilde.tat("arena"); S.erfahrung(25)
	else: S.sag(["Blaue Flecken stehen dir.", "Der Sand schmeckt nach Sand.", "Du hast mit dem Gesicht gewonnen. An Erfahrung."].pick_random())
func _lohn(sieg: bool, d: Dictionary) -> void:
	var r := int(kampf.rang); var gr: int = kampf.t.size() / 2; d["as" if sieg else "an"] = int(d["as" if sieg else "an"]) + 1
	if not sieg: S.sag("Hedwig hilft dir hoch. »Nochmal? Der Sand ist jetzt weich.«"); return
	if r < 0: S.erfahrung(10); return                # Übungskampf
	var q: Dictionary = RAENGE[r]; var erst: bool = gr == 1 and r >= int(d.rang); Gilde.tat("arena")
	if erst:
		d.rang = r + 1; S.gold(int(q.gold)); S.erfahrung(60 + r * 12); S.gib_item(Rpg.zufall(int(q.st) + 1, S.att.glueck, 1 if r < 4 else 2 if r < 8 else 3)); S.sag("Arenarang %d von %d erreicht" % [r + 1, RAENGE.size()], "gross"); Gilde.wertung(820 + r * 110, true)
	else:
		# Wiederholungen lohnen sich nur einmal je Spieltag richtig
		var voll: bool = int(d.get("tag%d" % gr, -1)) != int(S.d.tag); d["tag%d" % gr] = int(S.d.tag); S.gold(roundi(int(q.gold) * (0.5 * gr if voll else 0.08))); S.erfahrung(25 * gr if voll else 5)
func aufgeben() -> void:
	if not im_kampf() or kampf.vorbei: return
	if kampf.netz: S.d.hp = 1.0; melde_ko(mein_e())
	else: ist_raus(mein_e()); if not kampf.vorbei: beende(1)
func _raeume() -> void:
	if kampf.is_empty(): return
	kampf = {}; for f in figuren.values(): if is_instance_valid(f): h.wesen.erase(f); f.queue_free()
	figuren.clear(); _tor.txt = "Zurück ans Tageslicht"; _meister.txt = "Arenameisterin Hedwig ansprechen"; trank_zurueck(); S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); h.held.brand = 0.0; h.held.fluch = 0.0
	if h.held.st == "trink": h.held.t = 2.0
	_liegt = false
static func trank_zurueck() -> void:
	var d := Gilde.duell(); if d.has("vorher"): S.d.stoff["trank"] = int(d.vorher); d.erase("vorher")
func _fest() -> void:
	if _liegt: S.d.hp = 1.0
	h.held.st = "trink"; h.held.t = 0.0; h.held.stoss = Vector3.ZERO

func schritt(dt: float) -> void:
	_jubel = maxf(0.0, _jubel - dt); _pub.set_shader_parameter("jubel", minf(1.0, _jubel) if _jubel > 0.0 else 0.25 if laeuft() else 0.0)
	for f in _aus: f.schritt(dt, f.position.distance_to(h.held.position))
	if im_kampf():
		for f in figuren.values(): if f.seite == 0: f.schritt(dt)
		if not kampf.netz: takt(dt)
# Netzkämpfe treibt Netz an, damit ein offenes Menü die Uhr nicht anhält
func takt(dt: float) -> void:
	if not im_kampf(): return
	if h.zustand == "menue": for f in figuren.values(): if f.steuer == "ki": f.schritt(dt)
	var v: float = kampf.z; kampf.z += dt; var z: float = kampf.z
	if kampf.vorbei:
		if _liegt: _fest()
		kampf.ende -= dt; if kampf.ende <= 0.0: _raeume(); Netz.kampf_weg()
		return
	if z < 0.0:
		_fest(); if h.held.fig.akt != "steh": h.held.fig.spiel("steh")
		if int(-z) != int(-v) and -z < 3.0: S.sag(str(int(-z) + 1), "gross"); Ton.spiel("ui")
		return
	if not kampf.lauf: kampf.lauf = true; h.held.t = 2.0; S.sag("Los!", "gross"); Ton.spiel("bell", 1.0); _jubel = 1.5; h.held.kyaw = h.held.yaw + PI
	if _liegt: _fest()
	elif S.d.hp <= 1.001 and drin(mein_e()): S.d.hp = 1.0; melde_ko(mein_e())
	if z > DAUER and not kampf.netz: beende(-1)
	elif z > DAUER and Netz.ist_wirt(): kampf.z = DAUER - 5.0; Netz.sende(NetzDienst.ALLE_ECHO, {"k": "V", "m": kampf.id})
	elif z > DAUER + 12.0: beende(-1)

# ── Kämpfe ohne Mitspieler ──
static func schatten(i: int, st := 0) -> Dictionary: var q: Dictionary = RAENGE[i]; return {"rolle": q.rolle, "wf": q.wf, "st": st if st > 0 else int(q.st), "guete": q.q, "schatten": 1}
func rangkampf(r: int, groesse := 1) -> void:
	var t := [{"e": 1, "o": 1, "s": 0, "n": Netz.mein_name(), "w": 0, "id": "", "k": Gilde.kuerzel()}]; var npc: Array = Gilde.LEUTE.keys().filter(func(k): return Gilde.angeheuert(k)); npc.shuffle()
	for i in groesse - 1:
		var ki := {"npc": npc[i], "rolle": Gilde.LEUTE[npc[i]].rolle, "st": int(S.d.stufe), "guete": 0.45} if i < npc.size() else {"rolle": ["klinge", "schuetze", "heiler"][i], "wf": ["schwert", "bogen", "hammer"][i], "st": int(S.d.stufe), "guete": 0.35, "um": 6}
		t.append({"e": 20 + i, "o": 1, "s": 0, "n": Gilde.LEUTE[npc[i]].n if i < npc.size() else "Mietklinge %s" % ["Udo", "Ingrid", "Knut"][i], "w": 0, "id": "", "k": Gilde.kuerzel() if i < npc.size() else "", "ki": ki})
	for i in groesse: var j := posmod(r - i, RAENGE.size()) if r >= i else mini(r + i, RAENGE.size() - 1); t.append({"e": 30 + i, "o": 1, "s": 1, "n": RAENGE[j].n, "w": 0, "id": "", "k": "", "ki": schatten(j, int(RAENGE[r].st))})
	starte({"id": "solo", "mo": "echt", "t": t, "rang": r}); S.sag("%s: »%s«" % [RAENGE[r].n, RAENGE[r].s])
func uebung() -> void:
	var i := randi() % 5; starte({"id": "solo", "mo": "fair", "t": [{"e": 1, "o": 1, "s": 0, "n": Netz.mein_name(), "w": 0, "id": "", "k": Gilde.kuerzel()}, {"e": 30, "o": 1, "s": 1, "n": "Strohsack Balduin", "w": 0, "id": "", "k": "", "ki": schatten(i, int(S.d.stufe)).merged({"guete": 0.25}, true)}]})
# Aufstellung aus dem Netz prüfen
static func geprueft(d: Dictionary, von: int, mo: String, groesse: int) -> Array:
	var x = d.get("t"); if x is not Array or x.size() != groesse * 2: return []
	var o := []; var seen := {}; var z := [0, 0]; var ich_da := false
	for t in x:
		if t is not Dictionary: return []
		for f in ["e", "o", "s", "w"]: if not Netz.zahl(t.get(f)): return []
		var e := int(t.e); var ow := int(t.o); var s := int(t.s); if seen.has(e) or s < 0 or s > 1 or e < 1 or e > 60: return []
		seen[e] = true; z[s] += 1; var q := {"e": e, "o": ow, "s": s, "w": clampi(int(t.w), 100, 3000), "id": "", "k": Gilde.kuerzel_rein(str(t.get("k", "")))}
		if e <= 8:
			if e != ow or not (e == Netz.ich or Netz.leute.has(e)): return []
			var a := Netz.aussehen(e); q.n = a.n; q.k = a.k; q.id = a.id; if e != Netz.ich: q.w = a.w
			ich_da = ich_da or e == Netz.ich
		else:
			var k = t.get("ki"); if ow != von or k is not Dictionary or not Kaempfer.ROLLE.has(k.get("rolle")) or not Netz.zahl(k.get("st")): return []
			var w = k.get("wf", "schatten"); var npc = k.get("npc", ""); q.n = Netz.saeubere(str(t.get("n", "")), 24); q["ki"] = {"rolle": k.rolle, "st": clampi(int(k.st), 1, Rpg.MAXSTUFE), "guete": 0.5, "wf": w if w is String and Rpg.WAFFE.has(w) else "schatten"}
			if npc is String and Gilde.LEUTE.has(npc): q.ki["npc"] = npc
			else: q.ki["schatten"] = 1
		o.append(q)
	return o if ich_da and z[0] == groesse and z[1] == groesse and mo in ["fair", "echt"] else []
# Eingang am Kreuzweg: Steinbogen, Treppe ins Dunkel, zwei Banner
static func baue_tor(haupt, n: Node3D, k: String) -> void:
	if k != "tor": return
	var g := Color(0.46, 0.43, 0.40); var d := Color(0.30, 0.28, 0.27); var t := []
	for s in [-1.0, 1.0]: t.append(["k", g, Vector3(0.75, 3.0, 0.9), Vector3(1.75 * s, 1.5, 0)]); t.append(["k", d, Vector3(0.95, 0.3, 1.1), Vector3(1.75 * s, 0.15, 0)]); t.append(["k", d, Vector3(0.95, 0.25, 1.1), Vector3(1.75 * s, 3.05, 0)])
	for i in 7: var a := lerpf(-1.25, 1.25, i / 6.0); t.append(["k", g * (1.0 if i % 2 else 1.12), Vector3(0.72, 0.62, 0.86), Vector3(sin(a) * 1.75, 2.75 + cos(a) * 1.05, 0), Vector3(0, 0, -a)])
	t.append(["k", Color(0.012, 0.010, 0.014), Vector3(2.9, 3.3, 0.1), Vector3(0, 1.65, -0.42)]); for i in 3: t.append(["k", d * (1.25 - i * 0.25), Vector3(2.7, 0.16, 0.36), Vector3(0, 0.3 - i * 0.11, 0.55 - i * 0.36)])
	var m := MeshInstance3D.new(); m.mesh = Fundorte.netz("arenator", t); m.visibility_range_end = 120.0; n.add_child(m); n.rotation.y = atan2(-n.position.x, -n.position.z)
	for s in [-1.0, 1.0]:
		var b := MeshInstance3D.new(); b.mesh = Gilde.wappennetz([4, 0, 0, 3]); b.scale = Vector3(0.42, 0.72, 1); b.position = Vector3(1.75 * s, 1.75, 0.47); b.visibility_range_end = 60.0; n.add_child(b); var l: Node3D = haupt.u.leuchtpunkt(Color(1, 0.55, 0.2, 0.8), 1.3); l.position = Vector3(1.05 * s, 2.5, 0.3); n.add_child(l)
