class_name Riesenhoehle extends Kerker
# Riesenhöhlen: jede ist ein langes Level, das zwei Landstriche verbindet. Grundriss, Licht und Bewuchs kommen aus tools/riesenhoehlen.py.
# Unterwegs: Gegner, Säulen und Brücken über Abgründen, Rastplätze, Verirrte, Schrecken, Geheimwände, am Ende ein Wächter.
const HOEHLEN := {
	"moosdom": {"n": "Moosdom", "st": 20, "z": "D", "hin": "Dunkeltal", "ein": Vector2(-34, -54), "aus": Vector2(-340, -330), "boden": "erde", "boss": "moosvater", "stoff": "essenz", "text": "Vor dir liegt ein Berg, der innen hohl ist. Ganz hinten fällt Tageslicht herein.",
		"g": [["wolf", "wolf"], ["ranke", "gauner"], ["golem"], ["gauner", "gauner", "brand"], ["skelett", "skelett"], ["ranke", "ranke"], ["baer"]], "klein": [[148, "altzahn"], [282, "pilzhirte"]], "rast": [104, 246, 468], "nebel": Color(0.20, 0.42, 0.45), "dichte": 0.0066, "fels": Color(1.0, 0.97, 0.88), "moos": Color(0.86, 0.92, 0.66), "musik": "R",
		"wer": [[84, "geleit", "Flechtensammlerin Odila", "f_4", ["Ich wollte nur eine Flechte. Eine! Das war am Dienstag.", "Bring mich bis zum nächsten Lagerfeuer. Von da finde ich den Weg, ich habe ihn mir schlecht gemerkt, aber mit Mühe."]], [292, "trank", "Wegmesser Kuno", "m_bauer4", ["Achthundertvierzig Schritte. Dann kam der Bär, und ich habe mich verzählt.", "Hast du einen Heiltrank? Ich zahle in Gold und in Schrittzahlen."]], [486, "falle", "Weinende Frau", "f_7", ["Hilf mir. Mir ist so kalt.", "Komm näher. Näher.", "*Ihre Füße berühren den Boden nicht.*"]]],
		"ei": [[150, 12, "massstab", "Der Mann für den Maßstab", "Winziger Mann auf dem Hügel", "m_bauer7", ["Bleib bitte nicht so nah stehen. Aus der Ferne sieht man besser, wie groß alles ist.", "Seit elf Jahren stehe ich hier. Jemand malt mich. Glaube ich."]], [402, -9, "kletterer", "Der Aufwärtsfaller", "Seil, das nach oben hängt", "", ["Ein Seil hängt von unten nach oben. Oben zieht jemand kurz daran und ruft: »Besetzt!«"]]]},
	"nebelgrund": {"n": "Nebelgrund", "st": 30, "z": "S", "hin": "Tal der Naturgewalten", "ein": Vector2(-90, -326), "aus": Vector2(114, -300), "boden": "stein", "boss": "nebelmutter", "stoff": "glut", "text": "Unten liegt Nebel wie Milch. Etwas darin atmet in deinem Takt.",
		"g": [["skelett", "skelett", "skelett"], ["golem"], ["brand", "gauner"], ["skelett", "jaeger"], ["golem", "skelett"], ["wolf", "wolf", "wolf"], ["gauner", "gauner", "jaeger"]], "klein": [[214, "laternendieb"], [462, "tuermer"]], "rast": [102, 202, 372, 560], "nebel": Color(0.30, 0.42, 0.36), "dichte": 0.0105, "fels": Color(1.12, 0.94, 0.74), "moos": Color(0.95, 0.88, 0.55), "musik": "G",
		"wer": [[66, "falle", "Kind am Wegrand", "k_4", ["Spielst du mit mir?", "Ich zähle. Du versteckst dich.", "*Es zählt rückwärts. Mit deiner Stimme.*"]], [232, "geleit", "Laternenträger Wenzel", "m_alter", ["Meine Laterne ist aus. Mein Mut auch. In der Reihenfolge.", "Nimm mich mit bis zum nächsten Feuer, ja? Ich erzähle auch keine Witze."]], [448, "trank", "Kartenzeichnerin Berthild", "f_5", ["Auf meiner Karte ist hier ein Wirtshaus. Ich habe es selbst eingezeichnet. Aus Hoffnung.", "Ein Heiltrank wäre jetzt auch gut."]]],
		"ei": [[128, -10, "klopftuer", "Bitte klopfen", "Einzelne Tür", "", ["Mitten in der Höhle steht eine Tür. Ohne Wand.", "Du klopfst. Von der anderen Seite klopft es zurück. Dann hörst du, wie jemand abschließt."]], [410, 11, "echo", "Das verspätete Echo", "In den Nebel rufen", "", ["Du rufst: »Hallo?«", "Lange nichts. Dann, sehr weit weg: »Ich hab dich schon beim ersten Mal gehört.«"]]]},
	"himmelsbruch": {"n": "Himmelsbruch", "st": 40, "z": "F", "hin": "Frostkrone", "ein": Vector2(60, -722), "aus": Vector2(84, -850), "boden": "schnee", "boss": "himmelswaechter", "stoff": "drache", "text": "Durch die Decke fällt der Winter. Darunter wächst trotzdem ein Garten.",
		"g": [["skelett", "skelett", "golem"], ["wolf", "wolf", "wolf"], ["golem", "golem"], ["jaeger", "jaeger"], ["skelett", "skelett", "brand"], ["baer", "wolf"], ["golem", "skelett", "skelett"]], "klein": [[355, "reifpranke"], [446, "zapfen"]], "rast": [112, 216, 406, 576], "nebel": Color(0.26, 0.44, 0.64), "dichte": 0.0066, "fels": Color(0.86, 0.96, 1.12), "moos": Color(1.0, 1.0, 1.0), "musik": "R",
		"wer": [[72, "trank", "Bergführer Alois", "m_bauer1", ["Ich kenne hier jeden Stein. Der da ist mir auf den Fuß gefallen.", "Hast du einen Heiltrank übrig?"]], [348, "geleit", "Glaziologin Runhild", "f_1", ["Das Eis hier ist achttausend Jahre alt. Es hat mich trotzdem geduzt.", "Begleite mich zum nächsten Feuer. Ich notiere, du kämpfst."]], [430, "falle", "Erfrorener Ritter", "m_ritter", ["…", "*Er steht da, wie du dastehst.*", "*Er hebt die Hand, wie du sie hebst. Einen Moment zu früh.*"]]],
		"ei": [[592, 12, "sonnenbank", "Die Bank im Licht", "Bank mit Aussicht", "", ["Auf der Lehne steht: »Für alle, die es bis hierher geschafft haben. Setz dich. Der Wächter wartet auch noch.«", "Du setzt dich. Es ist der beste Moment seit Wochen."]], [500, -9, "hoehlenmalerei", "Der Held an der Wand", "Höhlenmalerei betrachten", "", ["Uralte Striche: eine Figur mit Umhang, ein krummes Schwert, neun Hühner. Die Figur läuft weg.", "Daneben hat jemand geschrieben: »So wird es enden.«"]]]}}
# Unter dem Moosdom: hierher führt nur der Sturz von der Brücke, hinaus nur das Seil am anderen Ende
const GRUND := {"n": "Moosgrund", "st": 21, "z": "D", "hin": "Moosdom", "boden": "erde", "boss": "", "stoff": "essenz", "text": "Es ist still. Zu still für einen Ort, in den so viel gefallen ist.", "stil": "moosdom", "bis": 304.0,
	"g": [["skelett", "skelett"], ["wolf"], ["ranke", "ranke"], ["skelett", "wolf"], ["golem"]], "klein": [], "rast": [36, 254], "nebel": Color(0.14, 0.32, 0.36), "dichte": 0.013, "fels": Color(0.92, 0.95, 0.92), "moos": Color(0.80, 0.92, 0.70), "musik": "G",
	"wer": [[92, "trank", "Brückenbauer Ottokar", "m_bauer2", ["Die Brücke hielt vierhundert Jahre. Ich habe sie letzte Woche geprüft. Von unten, wie du siehst.", "Hast du einen Heiltrank? Ich falle nur beruflich."]]],
	"ei": [[24, -5, "strichliste", "Die Strichliste", "Striche an der Wand", "", ["Siebenundvierzig Striche. Darüber steht: »Leute, die heute heruntergefallen sind.«", "Daneben liegt ein Stück Kreide. Du machst den achtundvierzigsten."]]]}
static func daten(k: String) -> Dictionary: return GRUND if k == "moosgrund" else HOEHLEN[k]
const X := 151
const Z := 661
var hd_: Dictionary
var plan: Dictionary
var hoehe := PackedFloat32Array(); var luecke := PackedFloat32Array(); var frei_ := PackedFloat32Array(); var hell := PackedByteArray()
var saeul := []                  # [x, y, z, r, art, Knoten, Zeit, Absenkung]
var teile := []                  # Brücke: [x, y, z, hb, hl, Kluft, Knoten, Zeit]
var fest_ := {}                  # Streifen von 8 m -> [[x, z, r]]: Laternen, Bögen, Schreine
var boegen := []                 # {z, p, da}: Torbögen, durch die manchmal jemand geht
var schreine := []
var zu := []                     # geschlossene Geheimwände: {p, n: Knoten, nr}
var trupps := []                 # {z, l, da}
var leute := []                  # Verirrte und Figuren
var schrecken := []
var sicher := Vector3.ZERO
var hinten := false
var _st := -1.0                  # läuft, solange der Held fällt
var _sy := 0.0
var _t := 0.0
var _wasser: AudioStreamPlayer3D
var _weiter := false

static func ort(id: String, hint := false) -> Vector3: var q: Vector2 = HOEHLEN[id]["aus" if hint else "ein"]; return Vector3(q.x, 0, q.y)
static func offen_(z: String) -> bool: return not z in ["D", "S", "F"] or z in S.d.get("tore", ["D", "S", "F"])
static func nach(z: String) -> String:
	for k in HOEHLEN: if HOEHLEN[k].z == z: return k
	return ""
static func betrete(haupt, k: String, von_hinten := false) -> void:
	var t: Dictionary = daten(k)
	var schau: bool = haupt.zustand == "film"      # Rundflug: überall hinein
	if not schau and von_hinten and not t.z in S.d.get("tore", []): S.sag("Von dieser Seite liegt Geröll vor dem Ausgang. Dahinter tropft es."); return
	if not schau and int(S.d.stufe) < int(t.st) and not t.z in S.d.get("tore", []): haupt.ui.rede(t.n, ["Aus der Tiefe kommt ein Wind, der nach Zähnen riecht. Hier kommst du nicht lebend durch.", "Ab Stufe %d ist der Weg zu schaffen. Du bist Stufe %d. Nebenaufträge und Dungeons in der Gegend helfen dir weiter." % [t.st, S.d.stufe]]); return
	haupt.ui.blende(); haupt.oben = haupt.held.position; haupt.sichern(); haupt._leere()
	for d in haupt.fest: if d.has("n3"): d.n3.queue_free(); d.erase("n3")
	for d in haupt.fest: d.erase("da_")
	haupt.dinge.clear(); var a := Riesenhoehle.new(haupt, k, von_hinten); haupt.kerker = a; W.kerker = a; haupt.add_child(a); Glanz.ebene(a); a.einrichten()
	haupt.held.setz(a.start, PI if von_hinten else 0.0); if haupt.hund: haupt.hund.position = a.schieb(a.start + Vector3(1, 0, 1), 0.4)
	Ton.spiel("tuer"); S.sag(t.n, "gross"); S.sag("Dein Lager am Feuer. Weiter geht's." if a._weiter else t.text)

# Von einer Höhle in die andere, ohne nach draußen zu kommen
static func wechsle(haupt, k: String, z: float) -> Riesenhoehle:
	var o: Vector3 = haupt.oben; haupt._leere(); for d in haupt.dinge.duplicate(): haupt._weg(d)
	haupt.dinge.clear(); haupt.kerker.queue_free(); var a := Riesenhoehle.new(haupt, k, false, z); haupt.kerker = a; W.kerker = a; haupt.add_child(a); Glanz.ebene(a); a.einrichten(); haupt.held.setz(a.start, 0.0); haupt.oben = o; Navi.neu(a.start); Boden.neu(a.start)
	if haupt.hund: haupt.hund.position = a.schieb(a.start + Vector3(1.2, 0, 1), 0.4)
	return a

var bis := 660.0                 # Länge
var gst := ""
func _init(haupt, k: String, von_hinten := false, z0 := -1.0) -> void:
	hinten = von_hinten; hd_ = daten(k); bis = hd_.get("bis", 660.0); gst = hd_.get("stil", k); super(haupt, "hoehle"); id = k; th = {"n": hd_.n, "st": hd_.st, "z": hd_.z, "g": [], "deko": [], "boden": hd_.boden, "stoff": hd_.stoff, "text": hd_.text, "boss": hd_.boss, "lohn": "", "licht": Color(0.3, 0.3, 0.3)}; licht = th.licht; schluessel = true
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://assets/hoehlen/%s.json" % k)); var b := FileAccess.get_file_as_bytes("res://assets/hoehlen/%s.bin" % k); var n := X * Z * 4
	hoehe = b.slice(16, 16 + n).to_float32_array(); luecke = b.slice(16 + n, 16 + 2 * n).to_float32_array(); frei_ = b.slice(16 + 2 * n, 16 + 3 * n).to_float32_array(); hell = b.slice(16 + 3 * n)
	for s in plan.saeulen: saeul.append(s + [null, 0.0, 0.0])
	for s in plan.bruecke: teile.append(s + [null, -1.0 if plan.kluft[int(s[5])][2] == "steg" or not k + "_bruecke" in S.d.get("hohl", []) else 99.0])
	var rz := int(S.d.get("rast", {}).get(k, 0)); start = weg_(8.0)
	if hinten: start = weg_(650.0)
	elif rz > 0 and not hd_.z in S.d.get("tore", []): start = _seit(float(rz) + 3.0, 1.5); _weiter = true
	if z0 >= 0.0: start = weg_(z0); _weiter = false
	sicher = start
func _bau() -> void: pass

# ── Karte ──
func _lies(a: PackedFloat32Array, x: float, z: float) -> float:
	x = clampf(x, 0.0, X - 1.001); z = clampf(z, 0.0, Z - 1.001); var i := int(x); var j := int(z); var u := x - i; var v := z - j; var k := j * X + i
	return (a[k] * (1 - u) + a[k + 1] * u) * (1 - v) + (a[k + X] * (1 - u) + a[k + X + 1] * u) * v
func grund(x: float, z: float) -> float: return Y + _lies(hoehe, x, z)
func boden(x: float, z: float) -> float:
	if _st >= 0.0 and absf(x - h.held.position.x) < 1.5 and absf(z - h.held.position.z) < 1.5: return _sy
	var g := grund(x, z); if g > Y - 9.0 and z < 200.0 and teile.is_empty(): return g
	for s in saeul: if absf(z - s[2]) < s[3] and absf(x - s[0]) < s[3] and Vector2(x - s[0], z - s[2]).length() < s[3]: return Y + s[1] - s[7]
	for s in teile: if s[7] < 0.1 and absf(z - s[2]) <= s[4] + 0.01 and absf(x - s[0]) < s[3]: g = maxf(g, _bh(z, s[5]))
	return g
# Höhe der Brücke fortlaufend, damit die Platten keine Stufen machen
func _bh(z: float, kl: float) -> float:
	var v = null
	for s in teile:
		if s[5] != kl: continue
		if z <= s[2]: return Y + (s[1] if v == null else lerpf(v[1], s[1], (z - v[2]) / (s[2] - v[2])))
		v = s
	return Y + v[1]
# Abstand zur nächsten Kante des Begehbaren, innen positiv
func abst(x: float, z: float) -> float:
	var a := _lies(luecke, x, z)
	for d in zu: if absf(z - d.p.z) < 4.6 and absf(x - d.p.x) < 3.2: a = minf(a, maxf(absf(x - d.p.x) - 1.3, absf(z - d.p.z) - 4.0))
	for d in fest_.get(int(z / 8.0), []): if absf(z - d[1]) < 5.0 and absf(x - d[0]) < 5.0: a = minf(a, Vector2(x - d[0], z - d[1]).length() - d[2])
	if a > 2.0: return a
	for s in saeul: if s[7] < 2.4 and absf(z - s[2]) < 9.0 and absf(x - s[0]) < 9.0: a = maxf(a, s[3] - Vector2(x - s[0], z - s[2]).length() + 0.15)
	for s in teile: if s[7] < 0.1 and absf(z - s[2]) < s[4] + 4.0: a = maxf(a, minf(s[3] - absf(x - s[0]), s[4] + 0.75 - absf(z - s[2])))
	return a
func tief(x: float, z: float) -> bool: return _lies(hoehe, x, z) < -8.0
func wand(p: Vector3) -> bool:
	if p.z < 1.0 or p.z > Z - 1.0 or p.x < 1.0 or p.x > X - 2.0: return true
	if tief(p.x, p.z): return false
	if _lies(frei_, p.x, p.z) < 0.25: return true
	for d in zu: if absf(p.z - d.p.z) < 4.0 and absf(p.x - d.p.x) < 1.3: return true
	return p.y < grund(p.x, p.z) + 3.0 and _lies(luecke, p.x, p.z) < -0.3
func schieb(p: Vector3, r: float) -> Vector3:
	if _st >= 0.0 and p.distance_squared_to(h.held.position) < 4.0: return p
	for i in 5:
		var a := abst(p.x, p.z); if a >= r: return p
		var g := Vector2(abst(p.x + 0.3, p.z) - abst(p.x - 0.3, p.z), abst(p.x, p.z + 0.3) - abst(p.x, p.z - 0.3)); var l := g.length(); if l < 0.0001: return p
		p.x += g.x / l * minf(r - a + 0.01, 1.2); p.z += g.y / l * minf(r - a + 0.01, 1.2)
	return p
func weg_(z: float) -> Vector3:
	var w: Array = plan.weg; var q := clampf((z - 4.0) / 4.0, 0.0, w.size() - 1.001); var i := int(q); var x := lerpf(w[i][0], w[i + 1][0], q - i); return Vector3(x, grund(x, z), z)
# freier Fleck seitlich vom Weg
func _seit(z: float, s: float, r := 1.0) -> Vector3:
	var p := weg_(z); p.x += s; p = schieb(p, r)
	if abst(p.x, p.z) < r * 0.6: p = weg_(z)
	p.y = boden(p.x, p.z); return p
func tritt(p: Vector3) -> String:
	for s in saeul: if Vector2(p.x - s[0], p.z - s[2]).length() < s[3]: return "stein"
	if tief(p.x, p.z): return "stein"
	return "gras" if hd_.boden == "erde" and _helle(p) > 0.5 else hd_.boden
func musikstueck() -> String:
	if _fz > 0.0: return "J"
	return hd_.musik if hd_.musik != "R" or _helle(h.held.position) > 0.55 or not boss_da == null else "G"
func _helle(p: Vector3) -> float: var c := _licht(p); return (c.r + c.g + c.b) / 3.0
func _licht(p: Vector3) -> Color:
	var i := clampi(roundi(p.x / 2.0), 0, 75); var j := clampi(roundi(p.z / 2.0), 0, 330); var k := (j * 76 + i) * 3; var r := hell[k] / 255.0; var g := hell[k + 1] / 255.0; var b := hell[k + 2] / 255.0; return Color(r * r * 4.0, g * g * 4.0, b * b * 4.0)

# ── Aufbau ──
static var _glb := {}
func einrichten() -> void:
	var sz: Node3D = (load("res://assets/hoehlen/%s.glb" % id) as PackedScene).instantiate(); add_child(sz); sz.position.y = Y; var m := ShaderMaterial.new(); m.shader = load("res://shader/hoehle.gdshader"); m.set_shader_parameter("bild", load("res://assets/boden/fels.webp")); m.set_shader_parameter("normale", load("res://assets/boden/fels_n.webp")); m.set_shader_parameter("moos", load("res://assets/boden/%s.webp" % ("schnee" if id == "himmelsbruch" else "wiese"))); m.set_shader_parameter("fels", Vector3(hd_.fels.r, hd_.fels.g, hd_.fels.b)); m.set_shader_parameter("mton", Vector3(hd_.moos.r, hd_.moos.g, hd_.moos.b) * (0.8 if id == "himmelsbruch" else 1.0))
	for n in sz.find_children("*", "MeshInstance3D", true, false):
		n.material_override = m; n.cast_shadow = 0; var t: PackedStringArray = String(n.name).split("_")
		if t[0] == "eis":
			var em := ShaderMaterial.new(); em.shader = load("res://shader/seeeis.gdshader"); em.set_shader_parameter("normale", load("res://assets/boden/fels_n.webp")); em.set_shader_parameter("schnee", load("res://assets/boden/schnee.webp")); n.material_override = em; _em = em; if "himmelsbruch_eis" in S.d.get("hohl", []): front_(900.0); em.set_shader_parameter("zu", 1.0)
		elif t[0] == "saeule":
			var s: Array = saeul[int(t[1])]; s[5] = n
			if s[4] == 1.0: n.position = Vector3(s[0], s[1], s[2])
		elif t[0] == "bruecke":
			var s: Array = teile[int(t[1])]; s[6] = n; n.position = Vector3(s[0], s[1], s[2]); if s[7] > 50.0: n.visible = false
		elif t[0] == "geheim":
			var g: Dictionary = plan.geheim[int(t[1])]; var q: Array = g.tuer[int(t[2])]; n.position = Vector3(q[0], q[1], q[2])
			if "%s_g%s" % [id, t[1]] in S.d.get("hohl", []): n.queue_free()
			else: zu.append({"p": Vector3(q[0], Y + q[1], q[2]), "n": n, "nr": int(t[1])})
	_pflanzen(); _wasserlauf(); _schaechte(); _stoff = m; _laternen(); _stege(); _faelle(); _funde(); _heiligtum(); _besetze()
	luft = CPUParticles3D.new(); luft.amount = 60; luft.lifetime = 7.0; luft.preprocess = 7.0; luft.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; luft.emission_box_extents = Vector3(14, 5, 14); luft.gravity = Vector3(0, -0.02 if id != "himmelsbruch" else -0.25, 0); luft.initial_velocity_min = 0.05; luft.initial_velocity_max = 0.25; luft.spread = 180; var qm := QuadMesh.new(); qm.size = Vector2(0.05, 0.05) * (1.0 if id != "himmelsbruch" else 1.6); qm.material = (h.u.leuchtpunkt(Color(1, 1, 0.9, 0.5), 0.05) as MeshInstance3D).mesh.surface_get_material(0); luft.mesh = qm; add_child(luft)
func _laubstoff(a: Material, ton: Color, weit: float, glut := 0.0, wind := 0.05) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shader/hoehlenlaub.gdshader"); var t = null
	if a is BaseMaterial3D: t = a.albedo_texture
	elif a is ShaderMaterial: for n in ["bild", "tex", "albedo"]: if t == null: t = a.get_shader_parameter(n)
	m.set_shader_parameter("bild", t if t else _weiss()); if t == null and a is BaseMaterial3D: ton = ton * a.albedo_color
	m.set_shader_parameter("ton", Vector3(ton.r, ton.g, ton.b)); m.set_shader_parameter("weit", weit); m.set_shader_parameter("glut", glut); m.set_shader_parameter("wind", wind); return m
static var _w: ImageTexture
static var _pn: ArrayMesh
# Leuchtpilz: schlanker Stiel, weicher Hut mit Unterseite
static func _pilznetz() -> Mesh:
	if _pn: return _pn
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pr := [[0.030, 0.0, 0.55], [0.022, 0.10, 0.5], [0.020, 0.20, 0.55], [0.024, 0.25, 0.7], [0.115, 0.235, 0.9], [0.130, 0.245, 1.0], [0.118, 0.285, 0.95], [0.080, 0.325, 0.8], [0.035, 0.345, 0.7], [0.0, 0.350, 0.65]]; var n := 14
	for i in pr.size() - 1: for k in n:
		var q := func(a: Array, w: int) -> void: var t := TAU * w / n; st.set_color(Color(a[2], a[2], a[2])); st.set_uv(Vector2(0.5, 0.5)); st.set_smooth_group(0); st.add_vertex(Vector3(cos(t) * a[0], a[1], sin(t) * a[0]))
		for e in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]: q.call(pr[i + e[0]], k + e[1])
	st.generate_normals(); st.index(); _pn = st.commit(); return _pn
static func _weiss() -> Texture2D:
	if _w == null: var i := Image.create(4, 4, false, Image.FORMAT_RGBA8); i.fill(Color.WHITE); _w = ImageTexture.create_from_image(i)
	return _w
func _streu(l: Array, me: Mesh, st: Array, gr: float, weit: float, quer := false, sink := 0.05) -> void:
	# in Stücken von 60 m, damit nur gezeichnet wird, was nah ist
	var f := {}; for p in l: f.get_or_add(int(p[2] / 60.0), []).append(p)
	var nm: Mesh = me.duplicate(); for i in nm.get_surface_count(): nm.surface_set_material(i, st[mini(i, st.size() - 1)])
	for k in f:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = nm; mm.instance_count = f[k].size(); var i := 0
		for p in f[k]:
			var b := Basis(Vector3.UP, p[3]); b = b.scaled_local(Vector3(1.0, p[4], 1.0) if quer else Vector3.ONE * p[4] * gr); mm.set_instance_transform(i, Transform3D(b, Vector3(p[0], p[1] - (0.0 if quer else sink), p[2]))); mm.set_instance_color(i, Color(p[5], p[6], p[7])); i += 1
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = 0; mi.visibility_range_end = weit + 42.0; mi.position.y = Y; add_child(mi)
func _pflanzen() -> void:
	var u = h.u; var fr := [0.45, 0.75, 1.0][clampi(int(u.qual), 0, 2)] as float; var weit: float = [42.0, 58.0, 78.0][clampi(int(u.qual), 0, 2)]; var kalt := id == "himmelsbruch"; var ton := Color(1.05, 1.15, 0.85) if not kalt else Color(0.85, 1.05, 1.05); if id == "nebelgrund": ton = Color(1.1, 0.95, 0.6)
	var mach := func(k: String, n: Array, gr: float, w: float, t: Color, glut := 0.0, wind := 0.05, anteil := 1.0) -> void:
		var l: Array = plan.pflanzen[k]; l = l.slice(0, int(l.size() * anteil))
		for i in n.size():
			var me: Mesh = u.modell(n[i]) if n[i] != "pilz" else _pilznetz(); if me == null: continue
			var st := []; for s in me.get_surface_count(): st.append(_laubstoff(me.surface_get_material(s), t, w, glut, wind)); if n[i] == "pilz": st[-1].set_shader_parameter("pilz", 1.0 if gr < 5.0 else gr)
			_streu(l.filter(func(p): return int(p[3] * 100) % n.size() == i), me, st, gr, w)
	mach.call("gras", ["baeume/gras3", "baeume/gras5"], 1.0, weit, ton, 0.0, 0.05, fr); mach.call("farn", ["baeume/farn"], 1.0, weit * 1.2, ton, 0.0, 0.04, fr); mach.call("blume", ["baeume/blume"], 1.0, weit * 1.1, Color(1.25, 1.2, 1.25), 0.05, 0.05, fr); mach.call("stein", ["baeume/fels3", "baeume/fels5"], 0.35, weit * 1.2, Color(hd_.fels), 0.0, 0.0)
	mach.call("pilz", ["pilz"], 1.0, weit, Color(0.22, 0.62, 0.72) if gst == "moosdom" else Color(0.85, 0.42, 0.16) if id == "nebelgrund" else Color(0.30, 0.45, 0.85), 0.55, 0.0)
	mach.call("baum", ["baeume/tanne_1", "baeume/tanne_2"] if kalt else ["pilz"] if id == "nebelgrund" else ["baeume/birke_1", "baeume/buche_0", "baeume/weide_0"], 1.0 if id != "nebelgrund" else 21.0, 420.0, ton if id != "nebelgrund" else Color(0.95, 0.42, 0.20), 0.0 if id != "nebelgrund" else 0.42, 0.012)
	# Ranken: Schnüre mit Blättern, die von Decke und Wänden hängen (Länge 1, je Ranke gestreckt)
	var st_ := SurfaceTool.new(); st_.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 4
	for s in 5:
		var o := Vector3(r.randf_range(-0.7, 0.7), 0, r.randf_range(-0.25, 0.25)); var lg := r.randf_range(0.5, 1.0)
		for i in 9:
			var y0 := -lg * i / 9.0; var y1 := -lg * (i + 1) / 9.0; var q := func(y: float) -> Vector3: return o + Vector3(sin(y * 6.0 + s) * 0.10, y, cos(y * 5.0 + s) * 0.08)
			var a: Vector3 = q.call(y0); var b: Vector3 = q.call(y1); var dx := Vector3(0.022, 0, 0.012); for v in [a - dx, a + dx, b + dx, a - dx, b + dx, b - dx]: st_.set_color(Color.WHITE); st_.set_normal(Vector3(0, 0.3, 1).normalized()); st_.set_uv(Vector2(0.5, 0.5)); st_.add_vertex(v)
			for bl in 2: var w := r.randf() * TAU; var g := r.randf_range(0.10, 0.20); var e := Vector3(cos(w), 0, sin(w)) * g; var hh := Vector3(0, -0.028, 0); var c := a.lerp(b, r.randf()); for v in [c, c + e * 0.6 + hh + e.cross(Vector3.UP) * 0.45, c + e * 1.5 + hh * 1.8, c, c + e * 1.5 + hh * 1.8, c + e * 0.6 + hh - e.cross(Vector3.UP) * 0.45]: st_.set_normal((e + Vector3(0, 0.12, 0)).normalized()); st_.set_uv(Vector2(0.5, 0.5)); st_.add_vertex(v)
	var ra: ArrayMesh = st_.commit(); _streu(plan.pflanzen.ranke, ra, [_laubstoff(null, Color(0.16, 0.26, 0.08) if not kalt else Color(0.20, 0.30, 0.24), 130.0, 0.0, 0.0)], 1.0, 130.0, true)
func _wasserlauf() -> void:
	if plan.fluss == null: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var l: Array = plan.fluss; var auf := false; var laeuft := 0.0
	for i in l.size():
		var q := Vector3(l[i][0], l[i][1], l[i][2]); var v := (Vector3(l[mini(i + 1, l.size() - 1)][0], 0, l[mini(i + 1, l.size() - 1)][2]) - Vector3(l[maxi(i - 1, 0)][0], 0, l[maxi(i - 1, 0)][2])).normalized(); var s := Vector3(v.z, 0, -v.x) * 4.4; var da := _lies(hoehe, q.x, q.z) < q.y - 0.15 and not tief(q.x, q.z); laeuft += 4.0
		if not da: if auf: _bachnetz(st); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); auf = false
		if not da: continue
		auf = true; var c := _licht(q); var fc := Color(sqrt(c.r / 4.0), sqrt(c.g / 4.0), sqrt(c.b / 4.0)); for k in 2: st.set_color(fc); st.set_normal(Vector3.UP); st.set_uv(Vector2(k, laeuft / 9.0)); st.add_vertex(q + s * (1.0 if k else -1.0))
	if auf: _bachnetz(st)
	_wasser = AudioStreamPlayer3D.new(); _wasser.stream = Ton.lade("wasser", true); _wasser.unit_size = 9.0; _wasser.max_distance = 60.0; _wasser.volume_db = -9.0; _wasser.bus = "Umgebung"; add_child(_wasser); _wasser.play.call_deferred()
func _bachnetz(st: SurfaceTool) -> ArrayMesh:
	var me := st.commit(); if me.get_surface_count() == 0: return me
	var m := ShaderMaterial.new(); m.shader = load("res://shader/bach.gdshader"); m.set_shader_parameter("normale", load("res://assets/boden/matsch_n.webp")); if id == "himmelsbruch": m.set_shader_parameter("farbe", Vector3(0.10, 0.24, 0.30))
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; mi.cast_shadow = 0; mi.position.y = Y; add_child(mi); return ArrayMesh.new()
func _schaechte() -> void:
	var f: Array = plan.himmel
	for l in plan.loch:
		if l[1] > bis: continue
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var u := Vector3(l[0], l[4] - 2.0, l[1]); var o: Vector3 = Vector3(l[0], 84, l[1]) + Vector3(0.16, 0, -0.22) * (84.0 - l[4]) * 0.35; var n := 40
		for s in [1.0, 0.62]:
			for i in n:
				var a := TAU * i / n; var b := TAU * (i + 1) / n; var p := func(w: float, oben: bool) -> Vector3: return (o if oben else u) + Vector3(cos(w) * l[2], 0, sin(w) * l[3]) * s * (0.80 if oben else 1.0)
				for q in [[a, true], [b, true], [b, false], [a, true], [b, false], [a, false]]: st.set_normal(Vector3(cos(q[0]), 0, sin(q[0]))); st.set_uv(Vector2(1.0 if q[1] else 0.12, 0)); st.add_vertex(p.call(q[0], q[1]) - Vector3(l[0], 0, l[1]))
		var m := ShaderMaterial.new(); m.shader = load("res://shader/schacht.gdshader"); m.set_shader_parameter("farbe", Vector3(f[0], f[1], f[2]) * 0.5); m.set_shader_parameter("kraft", 0.17); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.cast_shadow = 0; mi.position = Vector3(l[0], Y, l[1]); add_child(mi)
	if id == "moosgrund": return
	# Ausgang: helles Tageslicht am fernen Ende
	var e := weg_(657.0); var q := QuadMesh.new(); q.size = Vector2(70, 60); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(0.92, 0.97, 1.0); m.disable_fog = true; q.material = m; var mi := MeshInstance3D.new(); mi.mesh = q; mi.position = e + Vector3(0, 20, 4.5); add_child(mi); var ls: Node3D = h.u.leuchtpunkt(Color(0.85, 0.95, 1.0, 0.6), 34.0); ls.position = e + Vector3(0, 6, 0); add_child(ls)

func _lampe(p: Vector3, c: Color, st := 7.0, fl := 0.1, schein := 1.6) -> void:
	fackeln.append(p); leucht[p] = [c, st, fl]; var s: Node3D = h.u.leuchtpunkt(Color(c, 0.6), schein); s.position = p; add_child(s); scheine.append(s)
func _besetze() -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(id); var hohl: Array = S.d.get_or_add("hohl", [])
	if id == "moosgrund": _grund_bau()
	else: h.ding({"p": weg_(5.0), "art": "ausgang", "txt": "Zurück nach draußen", "k": 1, "r": 3.4, "ende": 0}); if id == "moosdom": _seile()
	if id != "moosgrund": h.ding({"p": weg_(654.0), "art": "ausgang", "txt": "Hinaus ins Freie: " + hd_.hin, "k": 1, "r": 4.2, "ende": 1})
	for z in hd_.rast:
		var p := _seit(z, 3.2); _stell("dinge/campfire", p, 0.0, 0.7); _rastplatz(z, p); for i in 3: var q := schieb(p + Vector3(cos(i * 2.1 + 0.6), 0, sin(i * 2.1 + 0.6)) * 2.1, 0.4); q.y = boden(q.x, q.z); _stell("dinge/sack_1", q, i * 2.0, 1.2)
	var gz := 42.0; var i := 0
	while gz < bis - 70.0:
		var nah: bool = hd_.rast.any(func(q): return absf(q - gz) < 11.0) or not _platz_ok(gz) or hd_.klein.any(func(q): return absf(q[0] - gz) < 14.0) or id == "himmelsbruch" and gz > 224.0 and gz < 346.0
		if not nah: trupps.append({"z": gz, "l": hd_.g[i % hd_.g.size()], "da": false}); i += 1; gz += r.randf_range(24.0, 31.0)
		else: gz += 6.0
	# Leuchtpilze und Kristalle geben den dunklen Strecken Halt
	var lz := 30.0
	while lz < bis - 20.0:
		if _platz_ok(lz):
			var p := _seit(lz, r.randf_range(5.0, 9.0) * (1.0 if r.randf() < 0.5 else -1.0), 0.8); if _helle(p) < 0.62: var c := (Color(0.35, 0.85, 1.0) if id != "nebelgrund" else Color(1.0, 0.55, 0.25)) if r.randf() < 0.7 else Color(0.6, 0.5, 1.0); _pilzgruppe(p, c, r); _lampe(p + Vector3(0, 1.0, 0), c, 5.0, 0.1, 1.8)
		lz += 17.0
	for g in plan.geheim.size():
		var q: Dictionary = plan.geheim[g]; var m := Vector3(q.raum[0], 0, q.raum[2]); m.y = grund(m.x, m.z); _lampe(m + Vector3(0, 2.4, 0), Color(1.0, 0.8, 0.45), 6.0, 0.2, 2.0); _pilzgruppe(m + Vector3(2.5, 0, 1.5), Color(1.0, 0.7, 0.3), r); var kid := "%s_kiste%d" % [id, g]
		if not kid in S.d.truhen: summ(self, h.ding({"p": m, "art": "truhe", "id": kid, "txt": "Summende Truhe öffnen", "geheim": 1, "k": 1}))
	for s in saeul: if s[4] == 2.0: var kid := "%s_saeule%d" % [id, int(s[2])]; if not kid in S.d.truhen: h.ding({"p": Vector3(s[0], Y + s[1], s[2]), "art": "truhe", "id": kid, "txt": "Truhe öffnen", "gold": 1, "k": 1})
	for z in {"moosdom": [138, 322, 536], "moosgrund": [120, 210]}.get(id, [138, 322, 470]):
		var kid := "%s_weg%d" % [id, z]; if not kid in S.d.truhen: h.ding({"p": _seit(z, 11.0 if z % 4 == 2 else -11.0, 0.9), "art": "truhe", "id": kid, "txt": "Truhe öffnen", "k": 1})
	for q in hd_.klein:
		var kid := "%s_%s" % [id, q[1]]; if kid in hohl: continue
		var w = h.setze(q[1], _seit(float(q[0]), 1.5), true); w.set_meta("hoehlenboss", kid)
	if hd_.boss != "" and not id in S.d.kerker: boss_da = h.setze(hd_.boss, _seit(604.0, 0.0), true)
	for e in hd_.wer:
		var k := "%s_wer%d" % [id, e[0]]; if k in hohl: continue
		var f := Figur.neu("menschen/" + e[3]); add_child(f); var p := _seit(e[0], 5.0 if int(e[0]) % 4 == 0 else -5.0); f.position = p; f.rotation.y = PI; f.spiel("bet" if e[1] != "falle" else "steh"); if e[1] == "falle" and id == "nebelgrund": f.geist(Color(0.7, 0.8, 1.0)); f.geist_a(0.92)
		var d: Dictionary = h.ding({"p": p, "art": "hohl", "id": k, "txt": e[2], "k": 1, "was": e, "f": f}); leute.append({"f": f, "d": d, "was": e, "st": "wartet", "yaw": PI})
	for e in hd_.ei:
		var p := _seit(e[0], e[1], 0.9); h.ding({"p": p, "art": "hohl", "id": "ei_" + e[2], "txt": e[4], "k": 1, "ei": e, "r": 3.0}); _zierde(e[2], p, e[5])
	for q in ([[62, "atem"], [140, "wand"], [228, "huscht"]] if id == "moosgrund" else [[122, "huscht"], [214, "wand"], [272, "atem"], [366, "schwarm"], [476, "augen"], [540, "schlag"]] if id == "moosdom" else [[54, "augen"], [132, "huscht"], [216, "schwarm"], [284, "atem"], [388, "schlag"], [466, "wand"], [572, "huscht"]] if id == "nebelgrund" else [[84, "schlag"], [150, "schwarm"], [352, "wand"], [418, "atem"], [452, "huscht"], [584, "schlag"]]): schrecken.append({"z": float(q[0]), "art": q[1]})
# Rastplatz: kalte Feuerstelle, Vorräte ringsum. Erst wer das Feuer entzündet, wacht nach dem Tod hier wieder auf
var _brennt := {}
func _rastplatz(z: float, p: Vector3) -> void:
	_pfost(p.x, p.z, 0.5); var s := signf(p.x - weg_(z).x); var kr := ["dinge/crate_a", "dinge/barrel_a", "dinge/crate_a", "dinge/basket_celt_a"]
	for i in 4:
		var q := p + Vector3(s * (1.9 + 0.5 * (i % 2)), 0, -1.7 + i * 1.05); q = schieb(q, 0.5); if Vector2(q.x - p.x, q.z - p.z).length() < 1.3: continue
		q.y = boden(q.x, q.z); _stell(kr[i], q, i * 1.3, 0.85); _pfost(q.x, q.z, 0.45)
	var kid := "%s_rast%d" % [id, int(z)]; if not kid in S.d.truhen: var t := schieb(p + Vector3(-s * 0.6, 0, 2.3), 0.7); t.y = boden(t.x, t.z); h.ding({"p": t, "art": "truhe", "id": kid, "txt": "Vorratskiste öffnen", "gold": 1, "k": 1})
	h.ding({"p": p, "art": "hohl", "id": "%s_feuer%d" % [id, int(z)], "txt": "Lagerfeuer entzünden", "k": 1, "feuer": z, "r": 3.0}); if int(z) in _feuer(): _flamme(z, p)
func _feuer() -> Array: return (S.d.get_or_add("rastfeuer", {}) as Dictionary).get(id, []).map(func(q): return int(q))
func lager_da() -> bool: return int(S.d.get("rast", {}).get(id, 0)) > 0
func _flamme(z: float, p: Vector3) -> void:
	if _brennt.has(z): return
	_brennt[z] = 1; _lampe(p + Vector3(0, 0.9, 0), Color(1.0, 0.6, 0.26), 9.0, 1.0, 2.6)
	for k in 3:
		var c := CPUParticles3D.new(); c.amount = [24, 7, 8][k]; c.lifetime = [0.75, 1.7, 3.2][k]; c.preprocess = 1.0; c.direction = Vector3.UP; c.spread = 9.0; c.initial_velocity_min = 0.9; c.initial_velocity_max = [1.5, 1.9, 1.0][k]; c.gravity = Vector3(0, 0.5, 0); c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = 0.17; c.cast_shadow = 0; c.layers = 4; c.visibility_range_end = 70.0
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0]); g.colors = PackedColorArray([[Color(1, 0.75, 0.35, 0), Color(1, 0.62, 0.22, 0.75), Color(1, 0.28, 0.06, 0.5), Color(0.4, 0.05, 0, 0)], [Color(1.6, 0.9, 0.4), Color(1.5, 0.7, 0.3), Color(1, 0.4, 0.1, 0.8), Color(0.6, 0.1, 0, 0)], [Color(0.3, 0.3, 0.3, 0), Color(0.12, 0.11, 0.10, 0.10), Color(0.1, 0.1, 0.1, 0.05), Color(0, 0, 0, 0)]][k]); c.color_ramp = g
		var mi: MeshInstance3D = h.u.leuchtpunkt(Color.WHITE, [0.42, 0.035, 0.9][k]); var m: StandardMaterial3D = mi.mesh.surface_get_material(0).duplicate(); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; var q := QuadMesh.new(); q.size = Vector2.ONE * [0.42, 0.035, 0.9][k]; q.material = m; c.mesh = q; mi.free(); add_child(c); c.position = p + Vector3(0, [0.28, 0.5, 1.1][k], 0)
func _entzuende(d: Dictionary) -> void:
	if not h.ruhig: S.sag("Nicht, solange dich jemand jagt."); return
	var z: float = d.feuer; var neu: bool = not int(z) in _feuer(); if neu: S.d.rastfeuer.get_or_add(id, []).append(z)
	S.d.get_or_add("rast", {})[id] = z; S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); h.held.fluch = 0.0; _flamme(z, d.p); d.txt = "Am Feuer ausruhen"; Ton.bei("feuer" if ResourceLoader.exists("res://assets/ton/feuer.ogg") else "cast", d.p, 0.9); Ton.spiel("quest", 0.7); h.glanz.glueh(d.p + Vector3(0, 0.9, 0), Color(1.0, 0.6, 0.26), 9.0, 1.2, 12.0)
	S.sag("Das Feuer brennt. Wenn du stirbst, wachst du hier wieder auf." if neu else "Du ruhst dich aus.", "auftrag"); h.checkpoint()
func _platz_ok(z: float) -> bool:
	for k in plan.kluft: if z > float(k[0]) - 8.0 and z < float(k[1]) + 8.0: return false
	return not _schmal(z, 5.0)
func _schmal(z: float, m := 0.0) -> bool: return plan.grat.any(func(g): return z > float(g[0]) - m and z < float(g[1]) + m)
func _pilzgruppe(p: Vector3, c: Color, r: RandomNumberGenerator) -> void:
	var me: Mesh = _pilznetz(); var l := []; for i in 6: var a := i * 2.4; var q := Vector3(p.x + cos(a) * sqrt(i) * 0.45, 0, p.z + sin(a) * sqrt(i) * 0.45); l.append([q.x, grund(q.x, q.z) - Y, q.z, a, r.randf_range(1.5, 4.2), 0.2, 0.2, 0.2])
	var st := []; for s in me.get_surface_count(): st.append(_laubstoff(me.surface_get_material(s), c * 0.8, 90.0, 0.8, 0.0))
	_streu(l, me, st, 1.0, 90.0)
func _zierde(k: String, p: Vector3, figur: String) -> void:
	if figur != "": var f := Figur.neu("menschen/" + figur); add_child(f); f.position = p; f.spiel("steh"); leute.append({"f": f, "st": "zierde", "yaw": 0.4}); return
	var t := []; var holz := Color(0.30, 0.20, 0.12)
	match k:
		"klopftuer": t = [["k", holz * 0.8, Vector3(0.16, 2.3, 0.2), Vector3(-0.6, 1.15, 0)], ["k", holz * 0.8, Vector3(0.16, 2.3, 0.2), Vector3(0.6, 1.15, 0)], ["k", holz * 0.8, Vector3(1.36, 0.16, 0.2), Vector3(0, 2.3, 0)], ["k", holz * 1.3, Vector3(1.04, 2.15, 0.08), Vector3(0, 1.1, 0)], ["s", Color(0.8, 0.6, 0.25), Vector3(0.1, 0.1, 0.1), Vector3(0.4, 1.05, 0.08)]]
		"sonnenbank": t = [["k", holz * 1.3, Vector3(1.9, 0.09, 0.5), Vector3(0, 0.48, 0)], ["k", holz * 1.2, Vector3(1.9, 0.34, 0.07), Vector3(0, 0.88, -0.24), Vector3(-0.15, 0, 0)], ["k", holz, Vector3(0.12, 0.48, 0.45), Vector3(-0.75, 0.24, 0)], ["k", holz, Vector3(0.12, 0.48, 0.45), Vector3(0.75, 0.24, 0)]]
		"kletterer": t = [["z", Color(0.62, 0.52, 0.34), Vector3(0.05, 22.0, 0.05), Vector3(0, 11.0, 0)]]
		"echo": t = [["k", holz, Vector3(0.12, 1.3, 0.12), Vector3(0, 0.65, 0)], ["k", holz * 1.4, Vector3(1.1, 0.42, 0.07), Vector3(0, 1.35, 0.05), Vector3(0, 0, 0.06)]]
		"hoehlenmalerei": t = [["s", Color(0.42, 0.40, 0.38), Vector3(2.6, 3.0, 0.9), Vector3(0, 1.2, 0)], ["k", Color(0.45, 0.12, 0.07), Vector3(0.09, 0.8, 0.03), Vector3(-0.3, 1.5, 0.46)], ["s", Color(0.45, 0.12, 0.07), Vector3(0.24, 0.24, 0.05), Vector3(-0.3, 2.0, 0.44)], ["k", Color(0.45, 0.12, 0.07), Vector3(0.6, 0.06, 0.03), Vector3(0.05, 1.7, 0.47), Vector3(0, 0, 0.5)], ["k", Color(0.45, 0.12, 0.07), Vector3(0.07, 0.5, 0.03), Vector3(-0.42, 0.95, 0.44), Vector3(0, 0, -0.4)], ["k", Color(0.45, 0.12, 0.07), Vector3(0.07, 0.5, 0.03), Vector3(-0.18, 0.95, 0.44), Vector3(0, 0, 0.4)]]
	if t.is_empty(): return
	var n := MeshInstance3D.new(); n.mesh = Fundorte.netz("hoehlenei_" + k, t); n.position = p; add_child(n); Sperre.an(sp, n, boden(p.x, p.z))
	if k == "echo": var l := Label3D.new(); l.text = "Bitte nicht rufen."; l.font = h.ui.f2; l.font_size = 44; l.pixel_size = 0.0042; l.modulate = Color(0.12, 0.08, 0.05); l.outline_size = 0; l.position = p + Vector3(0, 1.35, 0.10); l.rotation.z = 0.06; add_child(l)

# ── Laternen, Torbögen, Schreine ──
# Der Schein der Laternen ist schon im Fels eingerechnet, hier stehen nur Pfosten, Glas und Leuchten
var _stoff: ShaderMaterial
const BOGEN := {"moosdom": [52, 160, 356, 540], "nebelgrund": [44, 222, 296, 438, 580], "himmelsbruch": [40, 118, 440, 578]}
const SCHREIN := {
	"moosdom": [[70, -1, "Mora, die Langsame", "Göttin des Mooses", "Sie nimmt nichts, was schnell gegeben wird."], [274, 1, "Uhl, der Zuhörer", "Gott der Eulen und Geheimnisse", "Er hat alles gehört. Auch das von neulich."], [508, 1, "Die Kleine Göttin", "zuständig für Krümel und Hoffnung", "Der Altar ist sehr klein. Daneben liegt ein halbes Butterbrot."]],
	"nebelgrund": [[90, 1, "Vael, die Laternenfrau", "Göttin aller, die sich verlaufen", "In ihrer Hand brennt etwas, das kein Feuer ist."], [276, -1, "Der Namenlose", "Gott dessen, was hinter dir steht", "Man soll sich hier nicht umdrehen. Das steht zumindest da."], [466, 1, "Grom Hohlbauch", "Gott der Berge und der Brotzeit", "Sein steinerner Bauch ist blank gerieben."]],
	"himmelsbruch": [[84, -1, "Ysra Winterkind", "Göttin des ersten Schnees", "Ihr Gesicht ist unter Reif verborgen. Es sieht freundlich aus."], [350, 1, "Der Fischer im Eis", "Gott der Geduld", "Er angelt. Seit tausend Jahren. Bitte nicht stören."], [452, -1, "Ohl, der Aufwärts", "Gott aller Treppen", "»Es ist nicht mehr weit«, steht am Sockel. Darunter: »Doch.«"]]}
func _pfost(x: float, z: float, r: float) -> void:
	for k in range(int((z - 5.0) / 8.0), int((z + 5.0) / 8.0) + 1): fest_.get_or_add(k, []).append([x, z, r])
# Teile in Fels gekleidet: die Eckfarbe trägt das Licht am Ort, die Bemalung kommt vom Höhlenstoff
func _steinwerk(name: String, t: Array, p: Vector3, rot: float, moos := 0.5, he := 1.0) -> MeshInstance3D:
	var me: ArrayMesh = Fundorte.netz(name, t); var a := me.surface_get_arrays(0).duplicate(true); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c := PackedColorArray(); var b := Basis(Vector3.UP, rot); var e := _licht(p) ; var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in v.size(): var w := p + b * v[i]; var q := _licht(w).lerp(e, 0.4); var s := clampf(0.80 + 0.35 * no[i].y, 0.4, 1.2) * he; c.append(Color(sqrt(q.r * s / 4.0), sqrt(q.g * s / 4.0), sqrt(q.b * s / 4.0), moos * (0.6 + 0.4 * no[i].y)))
	a[Mesh.ARRAY_COLOR] = c; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = _stoff; mi.cast_shadow = 0; mi.position = p; mi.rotation.y = rot; mi.visibility_range_end = 260.0; add_child(mi); Sperre.an(sp, mi, boden(p.x, p.z)); return mi
func _laternen() -> void:
	var holz := Color(0.22, 0.15, 0.10); var eisen := Color(0.10, 0.10, 0.12); var glas := Color(1.0, 0.78, 0.42) * 1.6; var t := []
	match gst:
		"moosdom": t = [["z", holz, Vector3(0.13, 2.35, 0.13), Vector3(0, 1.17, 0), Vector3(0, 0, 0.03)], ["k", holz * 1.15, Vector3(0.62, 0.09, 0.09), Vector3(0.24, 2.26, 0)], ["k", holz * 0.9, Vector3(0.42, 0.07, 0.07), Vector3(0.16, 2.05, 0), Vector3(0, 0, 0.75)], ["s", Color(0.34, 0.33, 0.30), Vector3(0.5, 0.3, 0.5), Vector3(0, 0.04, 0)]]
		"nebelgrund": t = [["s", Color(0.30, 0.25, 0.20), Vector3(0.9, 0.42, 0.8), Vector3(0, 0.12, 0)], ["s", Color(0.34, 0.28, 0.22), Vector3(0.68, 0.36, 0.62), Vector3(0.04, 0.42, 0)], ["s", Color(0.30, 0.25, 0.20), Vector3(0.5, 0.3, 0.48), Vector3(-0.03, 0.68, 0)], ["z", eisen * 1.3, Vector3(0.06, 1.7, 0.06), Vector3(0, 1.45, 0)], ["k", eisen * 1.3, Vector3(0.5, 0.05, 0.05), Vector3(0.2, 2.27, 0)]]
		_: t = [["k", Color(0.20, 0.24, 0.30), Vector3(0.36, 0.42, 0.36), Vector3(0, 0.2, 0), Vector3(0, 0.4, 0)], ["z", eisen * 1.6, Vector3(0.08, 2.0, 0.08), Vector3(0, 1.3, 0)], ["k", eisen * 1.6, Vector3(0.5, 0.05, 0.05), Vector3(0.2, 2.27, 0)], ["c", Color(0.7, 0.85, 1.0), Vector3(0.07, 0.24, 0.07), Vector3(0.06, 2.14, 0), Vector3(PI, 0, 0)]]
	t += [["z", eisen, Vector3(0.02, 0.14, 0.02), Vector3(0.42, 2.18, 0)], ["c", eisen, Vector3(0.30, 0.14, 0.30), Vector3(0.42, 2.08, 0)], ["z", eisen, Vector3(0.22, 0.03, 0.22), Vector3(0.42, 1.74, 0)]]
	for i in 4: t.append(["k", eisen, Vector3(0.02, 0.28, 0.02), Vector3(0.42 + cos(i * PI / 2 + PI / 4) * 0.095, 1.88, sin(i * PI / 2 + PI / 4) * 0.095)])
	var me: Mesh = Fundorte.netz("hoehlenlaterne_" + id, t); var gl: Mesh = Fundorte.netz("hoehlenglas", [["z", Color(1, 1, 1), Vector3(0.15, 0.25, 0.15), Vector3(0.42, 1.88, 0)]]); var st := ShaderMaterial.new(); st.shader = load("res://shader/hoehlending.gdshader")
	var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.albedo_color = glas; gm.disable_fog = true
	var hc := Color(1.0, 0.64, 0.28, 0.75) if id != "nebelgrund" else Color(1.0, 0.52, 0.20, 0.75); var kern: Mesh = h.u.leuchtpunkt(hc, 1.5).mesh; var weit: Mesh = h.u.leuchtpunkt(Color(hc, 0.20), 4.6).mesh
	for q in plan.laternen:
		var p := Vector3(q[0], Y + q[1] - 0.05, q[2]); var rot := PI if q[3] > 0 else 0.0; var g := Vector3(q[0] - q[3] * 0.42, Y + q[1] + 1.84, q[2])
		var a := MeshInstance3D.new(); a.mesh = me; a.material_override = st; var lc := _licht(p + Vector3(0, 1.4, 0)); a.set_instance_shader_parameter("li", Vector3(lc.r, lc.g, lc.b) + Vector3(0.25, 0.18, 0.10)); a.position = p; a.rotation.y = rot; a.cast_shadow = 0; a.visibility_range_end = 120.0; add_child(a)
		var b := MeshInstance3D.new(); b.mesh = gl; b.material_override = gm; b.position = p; b.rotation.y = rot; b.cast_shadow = 0; b.visibility_range_end = 260.0; add_child(b)
		for k in 2: var s := MeshInstance3D.new(); s.mesh = [kern, weit][k]; s.cast_shadow = 0; s.layers = 4; s.position = g; s.visibility_range_end = [330.0, 90.0][k]; add_child(s)
		_pfost(q[0], q[2], 0.16)
const TIEFE := {"moosdom": Color(0.16, 0.85, 0.80), "nebelgrund": Color(0.25, 0.80, 0.55), "himmelsbruch": Color(0.20, 0.62, 1.05)}
# Wasserfälle und das leuchtende Wasser ganz unten
func _faelle() -> void:
	var tc: Color = TIEFE[gst]
	for q in plan.faelle:
		var l: float = q[1] - q[3]; var w: float = q[4]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var li := _licht(Vector3(q[0], 0, q[2])); var n := 7
		for lage in 2:
			for i in n: for e in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var y: float = l * (i + e[1]) / n; var br: float = w * (1.0 + 0.35 * y / l) * (1.0 - 0.25 * lage); st.set_color(Color(li.r, li.g, li.b, w / 9.0)); st.set_uv(Vector2(e[0], y + lage * 7.0)); st.add_vertex(Vector3(-q[5] * (1.0 - exp(-y * 0.35)) * 1.3 - q[5] * lage * 0.35, -y, (e[0] - 0.5) * br))
		var m := ShaderMaterial.new(); m.shader = load("res://shader/wasserfall.gdshader"); m.set_shader_parameter("lang", l); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.cast_shadow = 0; mi.position = Vector3(q[0], Y + q[1], q[2]); mi.visibility_range_end = 210.0; add_child(mi)
		for k in 2: var g: Node3D = h.u.leuchtpunkt(Color(tc.lerp(Color.WHITE, 0.45), 0.20), 7.0 + w * 2.0 + k * 6.0); g.position = Vector3(q[0] - q[5] * 1.5, Y + q[3] + 2.0 + k * 3.0, q[2]); g.visibility_range_end = 130.0; add_child(g)
	var wm := ShaderMaterial.new(); wm.shader = load("res://shader/tiefenwasser.gdshader"); wm.set_shader_parameter("farbe", Vector3(tc.r, tc.g, tc.b)); wm.set_shader_parameter("normale", load("res://assets/boden/matsch_n.webp"))
	var pm := PlaneMesh.new(); pm.size = Vector2(150, 660); var p := MeshInstance3D.new(); p.mesh = pm; p.material_override = wm; p.cast_shadow = 0; p.position = Vector3(75, Y - 27.5, 330); add_child(p)
	if _wasser == null: _wasser = AudioStreamPlayer3D.new(); _wasser.stream = Ton.lade("wasser", true); _wasser.unit_size = 9.0; _wasser.max_distance = 60.0; _wasser.volume_db = -7.0; _wasser.bus = "Umgebung"; add_child(_wasser); _wasser.play.call_deferred()
# Fundstücke, die viel zu groß für diesen Ort sind: [Modell, z, seitlich, Höhe, Größe, Drehung, Neigung, Sperrkreise, z des Ausblicks, Titel, Zeilen]
const FUNDE := {
	"moosdom": [["orte/turm", 222, -27, -33.0, 3.1, 0.4, Vector3(0.13, 0, 0.17), [], 200, "Der Turm in der Tiefe", ["Da unten steht ein Turm. Schief, still, mit Fenstern.", "In einem davon brennt Licht. Jetzt nicht mehr."]], ["orte/fboot", 342, 30, 7.0, 4.6, 0.9, Vector3(0.10, 0, 0.22), [], 324, "Das Schiff ohne Meer", ["Ein Schiff. Hundert Schritte unter der Erde, zwei Tagesreisen vom Wasser.", "Am Bug steht ein Name: »Irrtum«."]], ["dinge/statues_ptol", 122, 20, -33.0, 10.5, -1.4, Vector3(0, 0, -0.06), [], 109, "Der Wartende", ["Eine Gestalt, so hoch wie eine Kathedrale, bis zur Brust im Wasser.", "Ihr Gesicht ist abgeschliffen. Trotzdem weißt du, dass sie dich ansieht."]]],
	"nebelgrund": [["dinge/statue_aphrodite_huge", 168, -17, -33.0, 7.0, 1.2, Vector3(0.05, 0, -0.07), [], 146, "Die Versunkene", ["Eine Frau aus Stein, größer als jeder Turm. Das Wasser reicht ihr bis zu den Knien.", "Jemand hat ihr eine Laterne vor die Füße gestellt. Sie brennt noch."]], ["dinge/ptol_statues_dog_base", 602, 27, 16.0, 13.0, -1.5, Vector3.ZERO, [], 566, "Der große Hund", ["Ein steinerner Hund bewacht den Ausgang. Zwischen seinen Pfoten liegt ein Stock.", "Der Stock ist so lang wie ein Fischerboot."]], ["orte/mauertor_auf", 343, 21, -33.0, 2.4, 1.35, Vector3(0.0, 0, 0.12), [], 326, "Das Tor am Grund", ["Unter der Brücke steht ein Stadttor, offen.", "Dahinter führt eine Straße weiter. Dorthin, wo keine Straße sein kann."]]],
	"himmelsbruch": [["orte/fboot", 296, -31, 9.0, 5.0, 0.55, Vector3(-0.16, 0, 0.20), [[-31, 296, 4.2], [-28, 301, 4.2], [-34, 291, 4.2], [-26, 306, 3.4], [-37, 286, 3.4]], 256, "Das Schiff im Eis", ["Der See hat es behalten, mit Mast und Ladung. Im Eis stehen noch die Wellen vom letzten Tag.", "An der Reling hängt ein Mantel. Er ist trocken."]], ["orte/burg", 540, 25, -33.0, 2.3, 0.5, Vector3(0.05, 0, -0.10), [], 516, "Die gefallene Burg", ["Unter dir liegt eine Burg. Sie muss durch die Decke gekommen sein, am Stück.", "Auf dem höchsten Zinnenkranz sitzt jemand und winkt. Nein. Doch nicht."]], ["dinge/statues_ptol", 190, -22, -33.0, 11.0, 1.5, Vector3(0, 0, 0.05), [], 168, "Der Frierende", ["Ein König aus Eis und Stein. Er hält die Arme um sich geschlungen.", "Von seiner Krone tropft es. Seit immer."]]]}
func _funde() -> void:
	for f in FUNDE.get(id, []):
		var me: Mesh = h.u.modell(f[0]); if me == null: continue
		var p := weg_(float(f[1])) + Vector3(f[2], 0, 0); p.y = Y + f[3]; var mi := MeshInstance3D.new(); mi.mesh = me; mi.cast_shadow = 0; mi.position = p; mi.basis = Basis.from_euler(f[6]) * Basis(Vector3.UP, f[5]) * Basis.from_scale(Vector3.ONE * f[4]); add_child(mi); var c := _licht(p); var tc: Color = TIEFE[gst]
		for i in me.get_surface_count():
			var a := me.surface_get_material(i); var t = null
			if a is BaseMaterial3D: t = a.albedo_texture
			elif a is ShaderMaterial: for n in ["bild", "tex", "albedo"]: if t == null: t = a.get_shader_parameter(n)
			var m := ShaderMaterial.new(); m.shader = load("res://shader/hoehlenfund.gdshader"); m.set_shader_parameter("bild", t if t else _weiss()); m.set_shader_parameter("fels", load("res://assets/boden/fels.webp")); m.set_shader_parameter("belag", load("res://assets/boden/%s.webp" % ("schnee" if id == "himmelsbruch" else "wiese"))); m.set_shader_parameter("mton", Vector3(hd_.moos.r, hd_.moos.g, hd_.moos.b) * 0.8); m.set_shader_parameter("li", Vector3(c.r, c.g, c.b).max(Vector3(0.3, 0.34, 0.36))); m.set_shader_parameter("tiefe", Vector3(tc.r, tc.g, tc.b)); m.set_shader_parameter("boden", Y - 27.0); mi.set_surface_override_material(i, m)
		for k in f[7]: _pfost(weg_(float(f[1])).x + k[0], float(k[1]), k[2])
		var b := _seit(float(f[8]), 1.2 * signf(f[2]), 0.6); h.ding({"p": b, "art": "hohl", "id": "%s_blick%d" % [id, int(f[1])], "txt": "Hinübersehen", "k": 1, "blick": f, "r": 2.6})
# Irrlichter: schweben dort, wo sich der Umweg lohnt, und verschwinden durch die Wand
var irr := []
func _irrlichter() -> void:
	for i in plan.geheim.size():
		if "%s_g%d" % [id, i] in S.d.get("hohl", []): continue
		var q: Array = plan.geheim[i].tuer[0]; var n: Node3D = h.u.leuchtpunkt(Color(TIEFE[gst].lerp(Color.WHITE, 0.35), 0.95), 0.75); add_child(n); var w := weg_(float(q[2])); irr.append({"n": n, "a": Vector3(w.x, w.y + 1.7, w.z).lerp(Vector3(q[0], Y + q[1] + 0.6, q[2]), 0.25), "b": Vector3(q[0] + plan.geheim[i].s * 1.5, Y + q[1] + 0.4, q[2]), "e": 0.0, "weg": false})
func _irr(p: Vector3, dt: float) -> void:
	for l in irr:
		var n: Node3D = l.n; var d := absf(l.a.z - p.z); n.visible = d < 60.0 and l.e < 1.0; if not n.visible: if l.e >= 1.0 and d > 45.0: l.e = 0.0
		if not n.visible: continue
		if d < 9.0 or l.e > 0.0: if l.e == 0.0: Ton.bei("fluester", l.a, 0.4)
		if d < 9.0 or l.e > 0.0: l.e = minf(1.0, l.e + dt / 5.5)
		var e: float = smoothstep(0.0, 1.0, l.e); n.position = l.a.lerp(l.b, e) + Vector3(sin(_t * 1.3 + l.a.z) * 0.5, sin(_t * 2.1 + l.a.z) * 0.3 + sin(e * PI) * 0.8, cos(_t * 0.9 + l.a.z) * 0.6) * (1.0 - e * 0.7); n.scale = Vector3.ONE * (0.8 + 0.25 * sin(_t * 5.0 + l.a.z)) * smoothstep(1.0, 0.9, l.e)
func _stege() -> void:
	_irrlichter()
	var st := ShaderMaterial.new(); st.shader = load("res://shader/hoehlending.gdshader"); var holz := Color(0.34, 0.24, 0.15); var seil := Color(0.50, 0.42, 0.28)
	for k in plan.kluft.size():
		if plan.kluft[k][2] != "steg": continue
		var l := teile.filter(func(q): return int(q[5]) == k); var o := Vector3(l[0][0], l[0][1], l[0][2]); var e := Vector3(l[-1][0], l[-1][1], l[-1][2]); var rot := atan2(e.x - o.x, e.z - o.z); var t := []; var r := RandomNumberGenerator.new(); r.seed = k + hash(id); var q0 := Vector3(cos(rot), 0, -sin(rot))
		for i in l.size():
			var p := Vector3(l[i][0], l[i][1], l[i][2]) - o; t.append(["k", holz * r.randf_range(0.75, 1.2), Vector3(2.1 * r.randf_range(0.93, 1.04), 0.09, 0.50), p + Vector3(0, -0.05, 0), Vector3(r.randf_range(-0.03, 0.03), rot + r.randf_range(-0.05, 0.05), r.randf_range(-0.025, 0.025))])
			if i + 1 < l.size():
				var n := Vector3(l[i + 1][0], l[i + 1][1], l[i + 1][2]) - o; var d := n - p; var w := Vector3(-asin(d.y / d.length()), rot, 0); var hang := func(a: float) -> float: return 1.05 - 0.10 * absf(sin(a * PI / 5.0))
				for s in [-1.0, 1.0]:
					t.append(["k", seil, Vector3(0.05, 0.05, d.length() + 0.04), (p + n) * 0.5 + q0 * s * 1.05 + Vector3(0, hang.call(i + 0.5), 0), w]); t.append(["k", seil * 0.8, Vector3(0.06, 0.06, d.length() + 0.04), (p + n) * 0.5 + q0 * s * 0.85 + Vector3(0, -0.13, 0), w])
					if i % 5 == 0: t.append(["k", seil * 0.9, Vector3(0.035, 1.15, 0.035), p + q0 * s * 1.05 + Vector3(0, 0.48, 0)])
		for p in [Vector3.ZERO, e - o]: for s in [-1.0, 1.0]: t.append(["z", holz * 0.8, Vector3(0.20, 2.4, 0.20), p + q0 * s * 1.15 + Vector3(0, 0.35, 0), Vector3(0, 0, -s * 0.05)])
		var mi := MeshInstance3D.new(); mi.mesh = Fundorte.netz("hoehlensteg_%s_%d" % [id, k], t); mi.material_override = st; mi.cast_shadow = 0; mi.position = o + Vector3(0, Y, 0); mi.visibility_range_end = 220.0; add_child(mi); var c := _licht(weg_((o.z + e.z) * 0.5)); mi.set_instance_shader_parameter("li", Vector3(c.r, c.g, c.b) + Vector3(0.32, 0.26, 0.2))
func _heiligtum() -> void:
	var c := Color.WHITE
	for z in BOGEN.get(id, []):
		if not _platz_ok(z): continue
		var p := weg_(z); var v := weg_(z + 2.0) - weg_(z - 2.0); var rot := atan2(v.x, v.z); var t := []; var r := RandomNumberGenerator.new(); r.seed = int(z)
		match id:
			"moosdom":   # gemauerter Rundbogen
				for s in [-1.0, 1.0]:
					for i in 6: t.append(["k", c, Vector3(1.15 + r.randf_range(-0.1, 0.1), 0.66, 1.2 + r.randf_range(-0.1, 0.1)), Vector3(s * 3.1 + r.randf_range(-0.05, 0.05), i * 0.64 - 0.1, r.randf_range(-0.05, 0.05)), Vector3(0, r.randf_range(-0.06, 0.06), 0)])
					t.append(["k", c, Vector3(1.55, 0.28, 1.55), Vector3(s * 3.1, 3.62, 0)])
				for i in 11: var w := PI * (i + 0.5) / 11.0; t.append(["k", c, Vector3(1.05, 0.86, 1.05 + r.randf_range(-0.1, 0.1)), Vector3(cos(w) * 3.1, 3.7 + sin(w) * 3.1, 0), Vector3(0, 0, w)])
			"nebelgrund": # zwei schiefe Felszähne mit schwerem Balken, darunter Ketten
				for s in [-1.0, 1.0]: t += [["k", c, Vector3(1.0, 5.4, 1.1), Vector3(s * 3.2, 2.4, 0), Vector3(0, 0.2 * s, s * 0.10)], ["s", c, Vector3(2.0, 1.1, 2.0), Vector3(s * 3.4, 0.1, 0)], ["k", c, Vector3(0.7, 1.0, 0.8), Vector3(s * 3.9, 5.75, 0), Vector3(0, 0, -s * 0.5)]]
				t += [["k", c, Vector3(8.6, 0.75, 1.0), Vector3(0, 5.2, 0), Vector3(0, 0, 0.03)], ["k", c, Vector3(6.6, 0.36, 0.6), Vector3(0, 4.25, 0), Vector3(0, 0, -0.02)]]
			_:            # Tor aus Eiszapfen und Säulen
				for s in [-1.0, 1.0]: t += [["z", c, Vector3(1.0, 5.0, 1.0), Vector3(s * 3.1, 2.4, 0)], ["k", c, Vector3(1.6, 0.4, 1.6), Vector3(s * 3.1, 0.1, 0)], ["k", c, Vector3(1.5, 0.3, 1.5), Vector3(s * 3.1, 4.95, 0)], ["c", c, Vector3(0.9, 2.0, 0.9), Vector3(s * 3.1, 7.0, 0)]]
				t += [["k", c, Vector3(8.0, 0.6, 1.2), Vector3(0, 5.35, 0)], ["k", c, Vector3(5.0, 0.5, 1.1), Vector3(0, 5.85, 0)]]; for i in 9: t.append(["c", c, Vector3(0.24, r.randf_range(0.5, 1.5), 0.24), Vector3(-2.4 + i * 0.6, 4.6, r.randf_range(-0.3, 0.3)), Vector3(PI, 0, 0)])
		_steinwerk("hoehlenbogen_%s_%d" % [id, z], t, p - Vector3(0, 0.12, 0), rot, 0.75)
		for s in [-1.0, 1.0]: var q := p + Vector3(s * 3.15, 0, 0).rotated(Vector3.UP, rot); _pfost(q.x, q.z, 0.85)
		boegen.append({"z": float(z), "p": p, "rot": rot, "da": false})
	var i := 0
	for e in SCHREIN.get(id, []):
		var p := _seit(float(e[0]), 6.2 * e[1], 1.6); if absf(p.x - weg_(e[0]).x) < 3.6: p = _seit(float(e[0]), -6.2 * e[1], 1.6)
		var z := weg_(e[0]) - p; var rot := atan2(z.x, z.z); var t := [["k", c, Vector3(2.7, 0.34, 2.3), Vector3(0, 0.1, 0)], ["k", c, Vector3(2.1, 0.3, 1.7), Vector3(0, 0.38, -0.1)], ["k", c, Vector3(1.1, 0.75, 0.55), Vector3(0, 0.6, 0.55)], ["k", c, Vector3(1.3, 0.12, 0.7), Vector3(0, 1.02, 0.55)]]
		for s in [-1.0, 1.0]: t += [["k", c, Vector3(0.34, 2.9, 0.4), Vector3(s * 0.98, 1.8, -0.5)]]
		t += [["k", c, Vector3(2.7, 0.26, 1.3), Vector3(0, 3.3, -0.4), Vector3(0.05, 0, 0)], ["k", c, Vector3(1.5, 0.3, 1.0), Vector3(0, 3.55, -0.4)], ["s", c, Vector3(0.4, 0.4, 0.4), Vector3(0, 3.85, -0.4)]]
		_steinwerk("hoehlenschrein", t, p, rot, 0.6); _steinwerk("hoehlennische", [["k", c, Vector3(1.8, 2.8, 0.16), Vector3(0, 1.8, -0.82)]], p, rot, 0.0, 0.22); _pfost(p.x, p.z, 1.25); _gott(i, p + Vector3(0, 0.5, 0), rot)
		var k := "%s_gott%d" % [id, i]; for s in 5: var q := p + Vector3(-0.5 + s * 0.25, 1.12, 0.5 + 0.08 * (s % 2)).rotated(Vector3.UP, rot); var kz := MeshInstance3D.new(); kz.mesh = Fundorte.netz("hoehlenkerze", [["z", Color(0.95, 0.88, 0.70), Vector3(0.07, 0.2, 0.07), Vector3(0, 0.06, 0)]]); kz.position = q; kz.visibility_range_end = 40.0; add_child(kz); var fl: Node3D = h.u.leuchtpunkt(Color(1.0, 0.7, 0.3, 0.9), 0.32); fl.position = q + Vector3(0, 0.22, 0); add_child(fl)
		_lampe(p + Vector3(0, 1.9, 1.7).rotated(Vector3.UP, rot), Color(1.0, 0.66, 0.34), 4.5, 0.5, 0.01)
		h.ding({"p": p, "art": "hohl", "id": k, "txt": "Vor %s verneigen" % e[2], "k": 1, "gott": e, "nr": i, "rot": rot, "r": 3.4}); i += 1
# Götterbild: je Schrein eine andere Gestalt aus demselben Stein
func _gott(nr: int, p: Vector3, rot: float) -> void:
	var c := Color.WHITE; var t := [["c", c, Vector3(1.0, 1.5, 0.8), Vector3(0, 0.75, -0.42)], ["s", c, Vector3(0.62, 0.6, 0.5), Vector3(0, 1.3, -0.42)], ["s", c, Vector3(0.36, 0.42, 0.38), Vector3(0, 1.78, -0.40)]]
	match id + str(nr):
		"moosdom0": t += [["s", c, Vector3(1.1, 0.5, 0.7), Vector3(0, 1.5, -0.5)], ["z", c, Vector3(0.07, 0.4, 0.07), Vector3(-0.12, 2.1, -0.4), Vector3(0, 0, 0.3)], ["z", c, Vector3(0.07, 0.4, 0.07), Vector3(0.12, 2.1, -0.4), Vector3(0, 0, -0.3)]]
		"moosdom1": t += [["c", c, Vector3(0.14, 0.3, 0.14), Vector3(-0.13, 2.05, -0.4), Vector3(0, 0, 0.3)], ["c", c, Vector3(0.14, 0.3, 0.14), Vector3(0.13, 2.05, -0.4), Vector3(0, 0, -0.3)], ["s", c, Vector3(0.3, 1.1, 0.55), Vector3(-0.42, 1.0, -0.45), Vector3(0, 0, -0.2)], ["s", c, Vector3(0.3, 1.1, 0.55), Vector3(0.42, 1.0, -0.45), Vector3(0, 0, 0.2)], ["s", c, Vector3(0.16, 0.16, 0.1), Vector3(-0.09, 1.82, -0.23)], ["s", c, Vector3(0.16, 0.16, 0.1), Vector3(0.09, 1.82, -0.23)]]
		"moosdom2": t = [["c", c, Vector3(0.34, 0.5, 0.3), Vector3(0, 0.95, 0.1)], ["s", c, Vector3(0.2, 0.2, 0.2), Vector3(0, 1.22, 0.1)], ["k", Color.WHITE, Vector3(0.5, 0.5, 0.4), Vector3(0, 0.45, 0.0)]]
		"nebelgrund0": t += [["z", c, Vector3(0.1, 0.8, 0.1), Vector3(0.42, 1.35, -0.2), Vector3(0.9, 0, 0)], ["k", c, Vector3(0.22, 0.3, 0.22), Vector3(0.42, 1.45, 0.14)], ["t", c, Vector3(0.7, 0.2, 0.7), Vector3(0, 1.95, -0.45), Vector3(1.3, 0, 0)]]
		"nebelgrund1": t = [["c", c, Vector3(1.2, 2.5, 0.9), Vector3(0, 1.2, -0.45)], ["s", c, Vector3(0.6, 0.7, 0.55), Vector3(0, 1.95, -0.42)], ["k", c, Vector3(0.9, 0.10, 0.5), Vector3(0, 1.55, -0.3)]]
		"nebelgrund2": t = [["s", c, Vector3(1.35, 1.25, 1.05), Vector3(0, 0.65, -0.35)], ["s", c, Vector3(0.5, 0.48, 0.48), Vector3(0, 1.45, -0.38)], ["s", c, Vector3(0.34, 0.8, 0.34), Vector3(-0.62, 0.75, -0.15), Vector3(0.5, 0, 0.35)], ["s", c, Vector3(0.34, 0.8, 0.34), Vector3(0.62, 0.75, -0.15), Vector3(0.5, 0, -0.35)]]
		"himmelsbruch0": t += [["t", c, Vector3(0.62, 0.3, 0.62), Vector3(0, 1.96, -0.4)]] + range(7).map(func(i): return ["c", c, Vector3(0.09, 0.42, 0.09), Vector3(cos(i * TAU / 7) * 0.27, 2.14, -0.4 + sin(i * TAU / 7) * 0.27)])
		"himmelsbruch1": t = [["s", c, Vector3(0.9, 0.7, 0.8), Vector3(0, 0.35, -0.4)], ["s", c, Vector3(0.6, 0.9, 0.5), Vector3(0, 0.95, -0.45), Vector3(0.25, 0, 0)], ["s", c, Vector3(0.36, 0.4, 0.38), Vector3(0, 1.5, -0.3)], ["c", c, Vector3(0.8, 0.22, 0.8), Vector3(0, 1.74, -0.3)], ["z", c, Vector3(0.04, 1.9, 0.04), Vector3(0.3, 1.3, 0.35), Vector3(0.95, 0, 0)]]
		"himmelsbruch2": t += range(6).map(func(i): return ["k", c, Vector3(0.7 - i * 0.05, 0.16, 0.3), Vector3(0, 0.1 + i * 0.16, 0.35 - i * 0.12)]) + [["z", c, Vector3(0.12, 0.9, 0.12), Vector3(0.36, 1.9, -0.4), Vector3(0, 0, -0.35)]]
	_steinwerk("hoehlengott_%s_%d" % [id, nr], t, p, rot, 0.2, 2.0)
func _bete(d: Dictionary) -> void:
	var e: Array = d.gott; var k: String = d.id; var neu: bool = not k in S.d.get_or_add("hohl", [])
	if not neu: h.ui.rede(e[2], ["Die Kerzen brennen noch. Du hast hier schon gebetet. Die Götter führen Buch."]); return
	h.ui.rede("%s, %s" % [e[2], e[3]], [e[4], "Du verneigst dich."], func(_a = 0):
		S.d.hohl.append(k); S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); h.held.fluch = 0.0; Ton.spiel("bell", 0.6); h.fx("heil", h.held.position + Vector3(0, 1.2, 0)); S.erfahrung(30 + 2 * int(hd_.st))
		if id == "nebelgrund" and int(d.nr) == 1: _umdrehen()
		elif id == "moosdom" and int(d.nr) == 2: S.nimm("trank", 1); S.sag("Du legst einen Krümel dazu. Auf dem Altar steht plötzlich ein Heiltrank."); h._ei("butterbrot", "Das halbe Butterbrot")
		elif id == "himmelsbruch" and int(d.nr) == 1: S.sag("Die Schnur zuckt. Der Gott lächelt. Er hat etwas gefangen: dich, einen Moment lang."); h._ei("eisfischer", "Der geduldigste Angler")
		else: S.sag("Etwas Warmes legt sich auf deine Schultern. Du bist geheilt.")
		_geistzug(d.p, d.rot, 3 if int(d.nr) == 0 else 1); h.sichern())
# »Man soll sich hier nicht umdrehen«: genau dort steht dann jemand
func _umdrehen() -> void:
	var hd = h.held; var p: Vector3 = hd.position + Vector3(sin(hd.yaw), 0, cos(hd.yaw)) * -2.4; p = schieb(p, 0.4); p.y = boden(p.x, p.z); var f := Figur.neu("menschen/m_priester"); f.geist(Color(0.35, 0.40, 0.55)); add_child(f); f.position = p; f.rotation.y = atan2(hd.position.x - p.x, hd.position.z - p.z); f.spiel("steh"); f.geist_a(0.95); Ton.bei("atmen", p, 1.3); S.sag("Nicht umdrehen."); h._ei("nichtumdrehen", "Nicht umdrehen")
	var t := create_tween(); t.tween_interval(6.0); t.tween_callback(func(): if S.d.opt.schreck and h.kerker == self and hd.position.distance_to(p) < 9.0: Ton.bei("fluester", hd.position, 1.4)); t.tween_method(func(a: float): f.geist_a(a), 0.95, 0.0, 1.2); t.tween_callback(f.queue_free)
# Geister ziehen quer am Schrein vorbei und verblassen im Fels
func _geistzug(m: Vector3, rot: float, n: int) -> void:
	var q := Vector3(cos(rot), 0, -sin(rot)); var vor := Vector3(sin(rot), 0, cos(rot)) * 2.6; for i in n: h.vorbei._neu(m + vor - q * 9.0 + Vector3(0, 1.0, 0), m + vor + q * 9.0 + Vector3(0, 1.0, 0), 0.6 + i * 1.3, 1.7, i == 0, false)
	Ton.bei("fluester", m, 0.7)
# Torbögen: beim ersten Mal kommt dir meist jemand daraus entgegen
func _bogentakt(p: Vector3) -> void:
	for b in boegen:
		if b.da or absf(b.z - p.z) > 15.0 or p.z > b.z - 5.0: continue
		b.da = true; if not h.ruhig or randf() > 0.75: continue
		var v := Vector3(sin(b.rot), 0, cos(b.rot)); var n := 1 + int(randf() < 0.3) * 2; for i in n: h.vorbei._neu(b.p + v * 0.4 + Vector3(0, 1.0, 0), p - v * 7.0 + Vector3(1.3 if randf() < 0.7 else 0.0, 1.0, 0), i * 1.5, 1.9, i == 0, false)
		Ton.bei("fluester", b.p, 0.8); return

# Eine verborgene Truhe summt leise, bis sie offen ist
static func summ(n: Node3D, d: Dictionary) -> void:
	var a := AudioStreamPlayer3D.new(); a.stream = Ton.lade("summen", true); a.unit_size = 5.0; a.max_distance = 30.0; a.volume_db = -5.0; a.bus = "Effekte"; n.add_child(a); a.position = d.p + Vector3(0, 0.6, 0); a.play.call_deferred(); a.set_meta("truhe", d.id); a.add_to_group("summ")
static func still(n: Node) -> void: for a in n.get_tree().get_nodes_in_group("summ"): if a.get_meta("truhe") in S.d.truhen: a.queue_free()

# ── Bild ──
func luftbild(e: Environment) -> void:
	var c := _licht(h.held.position + Vector3(0, 0, 0)); licht = licht.lerp(c, 0.06) if licht != th.licht else c; var l := maxf(licht.get_luminance(), 0.001)
	e.ambient_light_color = Color(licht.r, licht.g, licht.b) / maxf(maxf(licht.r, licht.g), licht.b) if l > 0.002 else Color(0.5, 0.6, 0.8); e.ambient_light_energy = clampf(l * 1.15, 0.17, 1.7)
	var n: Color = hd_.nebel; e.fog_light_color = n * lerpf(0.62, 1.25, clampf(l, 0.0, 1.0)); e.fog_density = hd_.dichte; var f: Array = plan.himmel; e.background_color = Color(f[0], f[1], f[2]) * 0.62; e.tonemap_exposure = lerpf(1.55, 1.05, clampf(l * 0.8, 0.0, 1.0)); e.fog_height = Y - 6.0; e.fog_height_density = 0.10 if id == "nebelgrund" else 0.03

# ── Springen: von Kante zu Kante ──
# Hier springt der Spieler selbst: Der Knopf erscheint an Sprungstellen. Je mehr Anlauf, desto weiter; die Landung wird leicht zurechtgerückt
var parkour := false
func _rand_(p: Vector3, v: Vector3, bis: float) -> float:
	var s := 0.0
	while s < bis:
		if _leer_(p + v * (s + 0.5)): return s
		s += 0.2
	return -1.0
# Landestelle jenseits der Lücke in Laufrichtung, sonst null
func _landung(p: Vector3, v: Vector3, weit: float):
	for w in [0.0, 0.14, -0.14, 0.28, -0.28, 0.42, -0.42]:
		var r := v.rotated(Vector3.UP, w); var t := _rand_(p, r, weit - 1.0); if t < 0.0: continue
		t += 0.9
		while t < weit:
			var q := p + r * t; var a := abst(q.x, q.z)
			if a > 0.85 or a > 0.55 and abst(q.x + r.x * 0.25, q.z + r.z * 0.25) < a:
				q.y = boden(q.x, q.z); if absf(q.y - p.y) < 1.9: return q
				break
			t += 0.2
	return null
# Steht der Held an der Absprungkante? (für Prüfläufe und den Hinweis)
func am_rand(p: Vector3, v: Vector3, tempo: float) -> bool:
	var r := 0.2
	while r < 0.75 + tempo * 0.09:
		if abst(p.x + v.x * r, p.z + v.z * r) < 0.45: return _landung(p, v, 6.1 + tempo * 0.28) != null
		r += 0.12
	return false
func springe(hd, v: Vector3) -> bool:
	var p: Vector3 = hd.position; if hd.fluch > 0.0 and hd.tempo < 1.0: return false
	var q = _landung(p, v, 6.1 + hd.tempo * 0.28); if q != null: return hd._ab(q, clampf(0.75 + 0.12 * p.distance_to(q), 0.9, 1.5))
	# nichts in Reichweite: der Satz geht trotzdem los, notfalls ins Leere
	var weit: float = 1.6 + hd.tempo * 0.45; var t := 0.0; var z := p
	while t < weit:
		t += 0.25; var n := p + v * t; if abst(n.x, n.z) < 0.4 and not _leer_(n): break
		z = n
	if z.distance_to(p) < 0.4: z = p + v * 0.05
	z.y = p.y - 0.4 if _leer_(z) else boden(z.x, z.z); return hd._ab(z, 1.0)
var _pt := 0.0
func _parkour_takt(p: Vector3, dt: float) -> void:
	_pt -= dt; if _pt > 0.0: return
	_pt = 0.2; var da := false
	for s in saeul: if s[7] < 2.4 and absf(p.z - s[2]) < 9.0 and absf(p.x - s[0]) < 9.0: da = true; break
	if not da: var hd = h.held; for w in [0.0, 0.5, -0.5]: var v := Vector3(sin(hd.yaw + w), 0, cos(hd.yaw + w)); if _rand_(p, v, 5.0) >= 0.0 and _landung(p + v * maxf(0.0, _rand_(p, v, 5.0) - 0.3), v, 7.0) != null: da = true; break
	parkour = da
	if da and not S.d.has("tipp_sprung"): S.d["tipp_sprung"] = 1; S.sag("Hier musst du selbst springen: Nimm Anlauf und drück kurz vor der Kante den Sprungknopf.", "auftrag")
func _leer_(q: Vector3) -> bool: return tief(q.x, q.z) and abst(q.x, q.z) < 0.4

# ── Ablauf ──
func schritt(dt: float) -> void:
	_t += dt; var hd = h.held; var p: Vector3 = hd.position; if luft: luft.position = p + Vector3(0, 3, 0)
	_stuerz(dt); _bruecke(dt); if h.kerker != self or h.zustand == "film": return
	_saeulen(dt); _see(dt); if h.zustand == "film": return
	p = hd.position
	if _st < 0.0 and not hd.fliegt() and _lies(luecke, p.x, p.z) > 0.6 and not tief(p.x, p.z): sicher = p
	_parkour_takt(p, dt)
	if fmod(_t, 0.3) < dt: _takt(p)
	for l in leute: _figur(l, dt)
	_bogentakt(p); _irr(p, dt)
	if _wasser:
		var b := 1e9; for q in plan.faelle: var d := Vector2(q[0] - p.x, q[2] - p.z).length_squared(); if d < b: b = d; _wasser.position = Vector3(q[0], p.y - 1.0, q[2])
		if plan.fluss: for q in plan.fluss: var d := Vector2(q[0] - p.x, q[2] - p.z).length_squared(); if d < b and not tief(q[0], q[2]): b = d; _wasser.position = Vector3(q[0], Y + q[1], q[2])
func _bild_takt(p: Vector3, dt: float) -> void:
	_t += dt; if luft: luft.position = p + Vector3(0, 3, 0)
	_flug(dt)
	for l in leute: if is_instance_valid(l.f): l.f.schritt(dt)
func _takt(p: Vector3) -> void:
	still(self)
	for t in trupps:
		if not t.da and absf(t.z - p.z) < 52.0:
			t.da = true; for i in t.l.size(): var q := _seit(t.z + (i % 2) * 2.5, (i - (t.l.size() - 1) * 0.5) * 3.4 + 1.0, 0.8); h.setze(t.l[i], q, true)
			break
		elif t.da and t.z < p.z - 95.0 and not t.has("weg"):
			t.weg = 1; for w in h.wesen: if not w.boss() and w.position.z < p.z - 90.0 and w.st != "jagd": w.queue_free()
			h.wesen = h.wesen.filter(func(w): return not w.is_queued_for_deletion())
	for s in schrecken.duplicate():
		if p.z < s.z: continue
		schrecken.erase(s)
		if p.z < s.z + 14.0 and (S.d.opt.schreck or s.art == "schlag"): _schreck(s.art, p)
		break
	if p.z > 656.0 and id != "moosgrund" and h.zustand == "spiel": ausgang({"ende": 1})
func fortschritt() -> int: return clampi(roundi((h.held.position.z - 8.0) / (bis - 20.0) * 100.0), 0, 100)
func aufgabe() -> String:
	if id == "moosgrund": return "Such einen Weg zurück nach oben: %d %%" % fortschritt()
	if _fz > 0.0: return "Das Eis bricht! Lauf ans andere Ufer!"
	if hinten or hd_.z in S.d.get("tore", []): return "%d %% des Weges. Beide Ausgänge sind offen." % fortschritt()
	if boss_da != null and is_instance_valid(boss_da) and h.held.position.z > 575.0: return "Besiege %s. Dahinter liegt der Ausgang." % boss_da.a.n
	return "Schlag dich bis zum Tageslicht am anderen Ende durch: %d %%" % fortschritt()
func ausgang(d: Dictionary) -> void:
	if int(d.ende) == 1:
		if not id in S.d.kerker:
			if not has_meta("sag") or _t - float(get_meta("sag")) > 4.0: set_meta("sag", _t); S.sag("Der Wächter dieses Weges lässt niemanden hinaus. Besiege ihn zuerst.")
			if h.held.position.z > 652.0: h.held.setz(weg_(648.0), PI)
			return
		var neu: bool = not hd_.z in S.d.get_or_add("tore", []); if neu: S.d.tore.append(hd_.z)
		h.oben = h._platz(ort(id, true) + Vector3(0, 0, 7)); h._raus()
		if neu: S.erfahrung(120 + 6 * int(hd_.st)); S.sag(hd_.hin, "gross"); S.sag("Hinter dir reißt der Nebel über der Grenze auf. Ab jetzt kommst du auch über die Straße hierher.", "auftrag"); Ton.stinger("fund"); h.checkpoint()
	else: h.oben = h._platz(ort(id) + Vector3(0, 0, 7)); h._raus()
func lohn() -> void: pass
func beute() -> void:   # der Wächter fällt
	var st := int(hd_.st); S.gib_item(Rpg.zufall(st + 2, S.att.glueck, 2, 1)); if not S.finde_relikt(st + 2): S.gib_item(Rpg.zufall(st, S.att.glueck, 1))
	S.nimm(hd_.stoff, 2); S.sag("Der Weg ins Freie ist offen.", "auftrag")

# ── Abgründe ──
# Wo es nach einem Sturz weitergeht: am letzten erreichten Lagerfeuer
func lager() -> Vector3:
	var rz := int(S.d.get("rast", {}).get(id, 0)); return start if hinten or rz <= 0 else _seit(float(rz) + 3.0, 1.5)
# Wer weiter auf eine Kante zuläuft, tritt nach kurzem Zögern ins Leere; Rollen und Stöße gehen schneller
var _kt := 0.0
func _kante(dt: float) -> void:
	var hd = h.held; if h.zustand != "spiel" or hd.fliegt() or hd.st in ["tod", "wehr"]: _kt = 0.0; return
	var p: Vector3 = hd.position; if abst(p.x, p.z) > 0.75: _kt = 0.0; return
	var v := Vector3(sin(hd.yaw), 0, cos(hd.yaw)); var st: float = 1.0
	if hd.stoss.length() > 3.0: v = Vector3(hd.stoss.x, 0, hd.stoss.z).normalized(); st = 3.0
	elif hd.st == "rolle": st = 3.0
	elif hd.tempo < 1.2: _kt = maxf(0.0, _kt - dt); return
	if not (_leer_(p + v * 1.25) and _leer_(p + v * 1.9)): _kt = maxf(0.0, _kt - dt * 2.0); return
	if _kt == 0.0: Ton.bei("knarren", p, 0.5); h.fx("staub", p + v * 0.4)
	_kt += dt * st
	if _kt > 0.38: _kt = 0.0; hd.position = p + v * 1.35; hd.stoss = Vector3.ZERO
func _stuerz(dt: float) -> void:
	var hd = h.held; if _st < 0.0: _kante(dt)
	if _st < 0.0:
		var p: Vector3 = hd.position; if hd.fliegt() or hd.st == "tod" or not tief(p.x, p.z) or abst(p.x, p.z) > -0.1: return
		_st = 0.0; _sy = maxf(p.y, Y - 3.0); Ton.spiel("hurt", 0.8); hd.st = "frei"; return
	_st += dt; hd.luft = -8.0 * _st * _st; hd.tempo = 0.0; hd.stoss = Vector3.ZERO; hd.sperre = 0.2
	if _st > 1.15:
		_st = -1.0; hd.luft = 0.0; h.ui.blende(); hd.setz(sicher, hd.yaw); hd.kyaw = hd.yaw + PI; hd.wackel = 0.8; Ton.spiel("boom", 0.6); S.d.hp = 0.0; hd.st = "tod"; hd.t = 0.0; h.sturz()
func _bruecke(dt: float) -> void:
	var p: Vector3 = h.held.position; var br := teile.filter(func(q): return plan.kluft[int(q[5])][2] != "steg"); var n := br.size()
	for i in n:
		var s: Array = br[i]
		if plan.kluft[int(s[5])][2] != "steg" and s[7] < -0.5 and s[7] > -1.5 and not h.held.fliegt() and absf(p.x - s[0]) < s[3] and absf(p.z - s[2]) < s[4] and (i >= 2 if not hinten else i <= n - 3):
			if id == "moosdom" and not hinten:
				if i < n / 2 - 1: continue
				S.d.get_or_add("hohl", []).append("moosdom_bruecke"); for q in br: q[7] = 99.0
				Hoehlenfilm.new(h).auf(self, "sturz", br); return
			# der alte Weg gibt nach: von hinten nach vorn bricht Platte um Platte weg
			for k in n: br[k][7] = -2.0 - 0.38 * (k if p.z >= br[0][2] and not hinten else n - 1 - k) - 0.55
			S.d.get_or_add("hohl", []).append(id + "_bruecke"); Ton.spiel("bruecke_reisst", 1.0); Ton.spiel("einsturz", 0.6, -0.1); h.held.wackel = 1.2; Input.vibrate_handheld(400); S.sag("Die Brücke bricht! Lauf!", "boese"); break
	for s in br:
		if s[7] >= 50.0 or s[7] >= -1.5 and s[7] < 0.0: continue
		if s[7] < 0.0:
			s[7] += dt; s[6].position = Vector3(s[0], s[1], s[2]) + Vector3(randf_range(-0.03, 0.03), randf_range(-0.03, 0.03), 0); if s[7] < -2.0: continue
			s[7] = 0.1; h.fx("staub", Vector3(s[0], Y + s[1], s[2])); Ton.bei("bruch_stein", Vector3(s[0], Y + s[1], s[2]), 1.1, randf_range(-0.15, 0.1)); h.held.wackel = maxf(h.held.wackel, 0.35)
		s[7] += dt; var t: float = s[7]; s[6].position.y = s[1] - 4.9 * t * t; s[6].rotation = Vector3(t * 0.7 * sin(s[2]), t * 0.2, t * 0.9 * cos(s[2] * 1.7)); if t > 3.2: s[7] = 99.0; s[6].visible = false; Ton.bei("platsch", Vector3(s[0], Y - 20.0, s[2]), 0.7)
func _saeulen(dt: float) -> void:
	var p: Vector3 = h.held.position
	for s in saeul:
		if s[4] != 1.0 or s[5] == null: continue
		var drauf: bool = _st < 0.0 and not h.held.fliegt() and Vector2(p.x - s[0], p.z - s[2]).length() < s[3]
		if drauf or s[6] > 1.5:
			if s[6] == 0.0: Ton.bei("knarren", p, 0.9); h.fx("staub", Vector3(s[0], Y + s[1], s[2]))
			s[6] += dt; if s[6] > 1.5: s[7] += dt * (1.2 + (s[6] - 1.5) * 3.2)
			if s[6] > 8.0: s[6] = -3.0
		elif s[6] < 0.0: s[6] = minf(0.0, s[6] + dt); s[7] = maxf(0.0, s[7] * (1.0 - dt * 1.6)); if s[6] == 0.0: s[7] = 0.0
		else: s[6] = maxf(0.0, s[6] - dt * 0.7)
		s[5].position = Vector3(s[0] + (sin(_t * 41.0) * 0.03 if s[6] > 0.1 else 0.0), s[1] - minf(s[7], 40.0), s[2])
func hieb(p: Vector3) -> void:
	for d in zu:
		if Vector2(p.x - d.p.x, p.z - d.p.z).length() > 5.0: continue
		var nr: int = d.nr; S.d.get_or_add("hohl", []).append("%s_g%d" % [id, nr])
		for e in zu: if e.nr == nr: _truemmer(e.p); h.fx("staub", e.p + Vector3(0, 1.4, 0)); e.n.queue_free()
		zu = zu.filter(func(e): return e.nr != nr); Navi.neu(p); Boden.neu(p); Ton.spiel("einsturz", 0.9); h.held.wackel = 0.8; S.sag("Ein Geheimgang!" if plan.geheim[nr].art == "gang" else "Eine verborgene Kammer!", "gross"); return
func schlag_an(q: Vector3, r: float, n: float, viele := false, vom_held := true) -> bool: return super(q, r, n, viele, vom_held)
func oeffne() -> bool: return false
# Gestein kullert aus der aufgebrochenen Wand und versinkt später
func _truemmer(p: Vector3) -> void:
	for i in 12:
		var m := MeshInstance3D.new(); m.mesh = h.u.modell(["baeume/fels3", "baeume/fels5"][i % 2]); m.scale = Vector3.ONE * randf_range(0.5, 1.15) / maxf(0.1, m.mesh.get_aabb().size.length()); add_child(m); var o := p + Vector3(randf_range(-0.6, 0.6), randf_range(0.4, 3.4), randf_range(-2.4, 2.4)); var q := o + Vector3(randf_range(-1.8, 1.8), 0, randf_range(-1.0, 1.0)); q.y = grund(q.x, q.z) + 0.05; m.position = o
		var t := create_tween(); t.tween_property(m, "position", q, 0.35 + sqrt(maxf(0.1, o.y - q.y) / 4.9) * 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); t.parallel().tween_property(m, "rotation", Vector3(randf_range(-3, 3), randf() * 3.0, randf_range(-3, 3)), 0.8); t.tween_interval(20.0); t.tween_property(m, "position:y", q.y - 1.0, 1.5); t.tween_callback(m.queue_free)

# ── Menschen und anderes ──
func nutze(d: Dictionary) -> void:
	if d.has("gott"): _bete(d); return
	if d.has("feuer"): _entzuende(d); return
	if d.has("seil"): _klettere(d); return
	if d.has("blick"): h.ui.rede(d.blick[9], d.blick[10].duplicate()); return
	if d.has("ei"): var e: Array = d.ei; h.ui.rede(e[4], e[6].duplicate(), func(_a = 0): h._ei(e[2], e[3])); return
	var e: Array = d.was; var l: Dictionary = leute.filter(func(x): return x.get("d") == d)[0]
	if l.st == "folgt": S.sag("%s bleibt dicht hinter dir." % e[2]); return
	match e[1]:
		"geleit": h.ui.rede(e[2], e[4].duplicate(), func(_a = 0): l.st = "folgt"; d.txt = ""; S.sag("%s folgt dir bis zum nächsten Lagerfeuer." % e[2], "auftrag"))
		"trank":
			if S.hab("trank") > 0: S.nimm("trank", -1); h.ui.rede(e[2], [e[4][0], "Danke. Das schmeckt furchtbar. Genau richtig. Hier, das habe ich gefunden, aber nie gewollt."], func(_a = 0): _dank(l))
			else: h.ui.rede(e[2], e[4].duplicate() + ["Du hast keinen Heiltrank dabei."])
		"falle": h.ui.rede(e[2], e[4].duplicate(), func(_a = 0): _falle(l))
func _dank(l: Dictionary) -> void:
	S.d.get_or_add("hohl", []).append(l.d.id); l.d.txt = ""; l.st = "geht"; l.t = 0.0; S.fund(60 + 6 * int(hd_.st)); S.erfahrung(40 + 2 * int(hd_.st)); S.ruf(6)
	if randf() < 0.5: S.nimm("rune", 1)
	else: S.gib_item(Rpg.zufall(int(hd_.st), S.att.glueck, 1))
	Ton.spiel("quest")
func _falle(l: Dictionary) -> void:
	S.d.get_or_add("hohl", []).append(l.d.id); var p: Vector3 = l.f.position; l.f.queue_free(); leute.erase(l); h.dinge.erase(l.d); h.fx("seele", p + Vector3(0, 1, 0)); if S.d.opt.schreck: Ton.stinger("schreck1"); h.ui.schreck = 0.8
	h.held.wackel = 0.9; Ton.bei("schrei", p, 0.8); for i in 3: var w = h.setze("skelett", _seit(p.z + (i - 1) * 2.2, p.x - weg_(p.z).x + (i % 2) * 2.0), true); w.st = "jagd"; w.zorn = 30.0; w.cd = 0.8 + i * 0.4
func _figur(l: Dictionary, dt: float) -> void:
	var f: Figur = l.f; if not is_instance_valid(f): return
	var hp: Vector3 = h.held.position; f.visible = absf(f.position.z - hp.z) < 85.0; if not f.visible and l.st != "folgt": return
	match l.st:
		"wartet", "zierde": var v := hp - f.position; if v.length() < 7.0: l.yaw = atan2(v.x, v.z)
		"folgt":
			var v := hp - f.position; v.y = 0.0; var w := v.length()
			if w > 14.0 and not h.held.fliegt() and _lies(luecke, hp.x, hp.z) > 0.8 or w > 40.0: f.position = schieb(hp - v.normalized() * 2.0, 0.4)      # klettert nach
			elif w > 2.4: l.yaw = atan2(v.x, v.z); var q := schieb(f.position + v / w * minf(6.4, 1.6 + w) * dt, 0.35); f.position = q; f.spiel("renn" if w > 5.0 else "lauf")
			else: f.spiel("steh")
			f.position.y = boden(f.position.x, f.position.z); l.d.p = f.position
			for z in hd_.rast + [650]: if z > float(l.was[0]) + 12.0 and absf(f.position.z - z) < 5.5: l.st = "wartet"; h.ui.ruf(f, "Feuer! Licht! Danke, ab hier schaffe ich es."); _dank(l); break
		"geht": l.t += dt; f.spiel("jubel" if f.ap.has_animation("jubel") and l.t < 2.0 else "steh")
	f.rotation.y = lerp_angle(f.rotation.y, l.yaw, minf(1.0, dt * 6.0)); f.schritt(dt)
func _schreck(art: String, p: Vector3) -> void:
	var hd = h.held; var vor := Vector3(sin(hd.kyaw + PI), 0, cos(hd.kyaw + PI))
	match art:
		"wand": var q := _seit(p.z + 4.0, p.x - weg_(p.z).x + 3.0, 0.6); Fundorte.schreck(h, self, "wand", q)
		"atem":   # die Musik verstummt, hinter dir läuft jemand
			Ton.duck_t = 6.0; Ton.bei("schritte_hinter", p - vor * 3.0, 1.0); await get_tree().create_timer(2.4).timeout; if h.kerker != self: return
			Ton.bei("atmen", hd.position - Vector3(sin(hd.kyaw + PI), 0, cos(hd.kyaw + PI)) * 1.2, 1.3); await get_tree().create_timer(1.8).timeout; if h.kerker == self: Ton.bei("kichern", hd.position - Vector3(sin(hd.kyaw + PI), 0, cos(hd.kyaw + PI)) * 5.0, 0.8)
		"huscht":  # etwas quert vor dir den Weg und ist weg
			var a := _seit(p.z + 11.0, -8.0); var b := _seit(p.z + 12.5, 8.0); var f := Figur.neu("menschen/f_7"); f.geist(Color(0.12, 0.12, 0.18)); add_child(f); f.geist_a(0.95); f.position = a; f.rotation.y = atan2(b.x - a.x, b.z - a.z); f.spiel("renn", 1.6); Ton.bei("fluester", a, 1.0); var t := create_tween(); t.tween_method(func(q: float): var c := a.lerp(b, q); c.y = boden(c.x, c.z) if not tief(c.x, c.z) else a.y; f.position = c; f.schritt(0.016); f.geist_a(0.95 * smoothstep(1.0, 0.8, q)), 0.0, 1.0, 1.15); t.tween_callback(f.queue_free)
		"schwarm":  # Fledermäuse brechen aus dem Dunkel
			var c := CPUParticles3D.new(); c.amount = 70; c.lifetime = 2.6; c.one_shot = true; c.explosiveness = 1.0; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = 3.0; c.direction = -vor + Vector3(0, 0.12, 0); c.spread = 24; c.gravity = Vector3(0, 1.5, 0); c.initial_velocity_min = 9.0; c.initial_velocity_max = 15.0; c.scale_amount_min = 0.6; c.scale_amount_max = 1.3; c.mesh = _fledermaus(); c.position = p + vor * 16.0 + Vector3(0, 4.0, 0); add_child(c); c.emitting = true; Ton.bei("schwarm", p + vor * 5.0, 1.2); hd.wackel = maxf(hd.wackel, 0.4); get_tree().create_timer(4.0).timeout.connect(c.queue_free)
		"augen":  # Augenpaare im Dunkel, die eins nach dem anderen erlöschen
			for i in 7:
				var q := _seit(p.z + 9.0 + i * 1.7, (9.0 + i % 3 * 1.6) * (1.0 if i % 2 else -1.0), 0.2) + Vector3(0, 1.1 + i % 3 * 0.5, 0); var n := Node3D.new(); add_child(n); n.position = q; for s in [-0.09, 0.09]: var l: Node3D = h.u.leuchtpunkt(Color(1.0, 0.75, 0.2, 1.0), 0.16); l.position.x = s; n.add_child(l)
				n.look_at(hd.position + Vector3(0, 1.5, 0)); var t := create_tween(); t.tween_interval(3.0 + i * 0.55); t.tween_property(n, "scale", Vector3(1, 0.05, 1), 0.12); t.tween_callback(n.queue_free)
			Ton.bei("growl", p + vor * 6.0, 0.9)
		"schlag":  # Steinschlag aus der Decke, mit Vorwarnung
			S.sag("Über dir knirscht es."); for i in 4: _stein(schieb(p + vor * (3.0 + i * 3.2) + Vector3(randf_range(-2, 2), 0, 0), 0.5), 0.9 + i * 0.35)
func _stein(q: Vector3, spaet: float) -> void:
	if tief(q.x, q.z): return
	q.y = grund(q.x, q.z); Ton.bei("steinschlag", q, 0.9); var m := MeshInstance3D.new(); m.mesh = h.u.modell("baeume/fels5"); var ab: AABB = m.mesh.get_aabb(); m.scale = Vector3.ONE * (1.7 / maxf(0.1, ab.size.length())); m.position = q + Vector3(0, 26, 0); m.visible = false; add_child(m); h.fx("staub", q + Vector3(0, 3, 0))
	var t := create_tween(); t.tween_interval(spaet); t.tween_callback(func(): m.visible = true); t.tween_property(m, "position", q + Vector3(0, 0.1, 0), 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); t.parallel().tween_property(m, "rotation", Vector3(3, 1, 2), 0.75)
	t.tween_callback(func(): h.fx("staub", q + Vector3(0, 0.4, 0)); Ton.bei("bruch_stein", q, 1.2); h.held.wackel = maxf(h.held.wackel, 0.5); if h.held.position.distance_to(q) < 1.7 and not h.held.fliegt(): h.held.schaden(16.0 + 0.5 * float(hd_.st), q, "", 2))
	t.tween_interval(9.0); t.tween_property(m, "scale", Vector3.ONE * 0.01, 0.6); t.tween_callback(m.queue_free)
static func _fledermaus() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_normal(Vector3.UP); for s in [-1.0, 1.0]: for q in [[Vector3(0, 0, -0.10), Vector3(s * 0.26, 0.10, -0.06), Vector3(0, 0, 0.12)], [Vector3(s * 0.26, 0.10, -0.06), Vector3(s * 0.46, 0.02, 0.10), Vector3(s * 0.12, 0.03, 0.08)]]: for v in q: st.add_vertex(v)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.03, 0.025, 0.03); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; var me := st.commit(); me.surface_set_material(0, m); return me

# ── Moosdom: Seile an der gerissenen Brücke, Moosgrund darunter ──
func _grund_bau() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 3; var holz := Color(0.34, 0.24, 0.15); var seil := Color(0.50, 0.42, 0.28); var st := ShaderMaterial.new(); st.shader = load("res://shader/hoehlending.gdshader")
	# Reste der Brücke rund um die Absturzstelle
	var t := []; var o := weg_(13.0)
	for i in 26: var a := i * 2.4; var d := 1.6 + sqrt(i) * 1.25; var q := Vector3(o.x + cos(a) * d, 0, o.z + sin(a) * d * 0.8); q.y = grund(q.x, q.z); t.append(["k", holz * r.randf_range(0.7, 1.2), Vector3(r.randf_range(0.7, 2.1), 0.10, r.randf_range(0.28, 0.5)), q - o + Vector3(0, 0.08, 0), Vector3(r.randf_range(-0.35, 0.35), a, r.randf_range(-0.3, 0.3))])
	for i in 9: var a := i * 0.9; var q := Vector3(o.x + cos(a) * (3.0 + i * 0.3), 0, o.z + sin(a) * 2.6); q.y = grund(q.x, q.z); t.append(["k", seil, Vector3(0.07, 0.06, 1.5), q - o + Vector3(0, 0.04, 0), Vector3(0, a * 2.0, 0)])
	var mi := MeshInstance3D.new(); mi.mesh = Fundorte.netz("moosgrund_reste", t); mi.material_override = st; mi.cast_shadow = 0; mi.position = o; add_child(mi); var c := _licht(o + Vector3(0, 1, 0)); mi.set_instance_shader_parameter("li", Vector3(c.r, c.g, c.b) + Vector3(0.22, 0.20, 0.18)); mi.visibility_range_end = 90.0
	_seil(weg_(7.0), "Am alten Seil zurück hinauf", "moosdom", 540.0); _seil(weg_(bis - 9.0), "Am Seil nach oben klettern", "moosdom", 577.0)
func _seil(p: Vector3, txt: String, ziel: String, z: float, hoch := 24.0) -> void:
	var c := _licht(p + Vector3(0, 1, 0)); var t := []; var seil := Color(0.56, 0.47, 0.31); var n := 12
	for i in n: var y := hoch * i / n; t.append(["k", seil, Vector3(0.075, hoch / n + 0.05, 0.075), Vector3(sin(i * 0.7) * 0.05, y + hoch / n * 0.5, cos(i * 0.9) * 0.05)]); t.append(["s", seil * 0.85, Vector3(0.17, 0.15, 0.17), Vector3(sin(i * 0.7) * 0.05, y + 0.4, 0)])
	var st := ShaderMaterial.new(); st.shader = load("res://shader/hoehlending.gdshader"); var mi := MeshInstance3D.new(); mi.mesh = Fundorte.netz("hoehlenseil", t); mi.material_override = st; mi.cast_shadow = 0; mi.position = p + Vector3(0, 0.3 if hoch > 5.0 else -hoch, 0); add_child(mi); mi.set_instance_shader_parameter("li", Vector3(c.r, c.g, c.b) + Vector3(0.4, 0.34, 0.26)); mi.visibility_range_end = 130.0
	_lampe(p + Vector3(0, 2.6, 0), Color(0.75, 0.95, 1.0), 6.0, 0.05, 2.4); h.ding({"p": p, "art": "hohl", "id": "seil_%s_%d" % [id, int(p.z)], "txt": txt, "k": 1, "r": 3.0, "seil": z, "wohin": ziel})
func _seile() -> void:
	if not "moosdom_bruecke" in S.d.get("hohl", []): return
	if "moosdom_oben" in S.d.hohl or hinten or hd_.z in S.d.get("tore", []): _seil(weg_(541.0), "Am Seil über die Schlucht", "", 577.0); _seil(weg_(576.5), "Am Seil über die Schlucht", "", 540.0)
	else: _seil(weg_(541.0), "Am Seil in die Tiefe klettern", "moosgrund", 13.0)
func _klettere(d: Dictionary) -> void:
	if not h.ruhig: S.sag("Nicht, solange dich jemand jagt."); return
	Ton.spiel("seil", 1.0); h.ui.blende(); var z: float = d.seil
	if d.wohin == "": h.held.setz(weg_(z), 0.0 if z > d.p.z else PI); sicher = h.held.position; return
	if id == "moosgrund" and z > 550.0 and not "moosdom_oben" in S.d.hohl: S.d.hohl.append("moosdom_oben"); S.erfahrung(140); S.sag("Du ziehst dich über die Kante. Auf der anderen Seite der Schlucht.", "auftrag"); Ton.stinger("fund"); h.checkpoint()
	Riesenhoehle.wechsle(h, d.wohin, z)
func bleibt() -> bool: return lager_da() or id == "moosgrund"

# ── Himmelsbruch: das Eis bricht hinter dem Helden, darunter schwimmt etwas ──
var _em: ShaderMaterial
var _fz := -1.0              # Bruchkante, läuft in z voran; unter 0: nichts bricht
var _fw := 0.0
var _fk := 0.0
var _ruecken: MeshInstance3D
var _rt := -1.0
var _rp := Vector3.ZERO
var _stk := []               # fliegende Eisschollen
var _stm: StandardMaterial3D
func front_(z: float) -> void: if _em: _em.set_shader_parameter("front", z)
func bestie_(p: Vector3, v: Vector3, k: float) -> void: if _em: _em.set_shader_parameter("bestie", Vector4(p.x, p.z, v.x, v.z)); _em.set_shader_parameter("bestie_k", k)
func _see(dt: float) -> void:
	_flug(dt); if id != "himmelsbruch": return
	var hd = h.held; var p: Vector3 = hd.position
	if _fz < 0.0:
		if hinten or _st >= 0.0 or p.z < 238.0 or p.z > 262.0 or hd.st == "tod" or "himmelsbruch_eis" in S.d.get("hohl", []) or hd_.z in S.d.get("tore", []): return
		if "eis" in S.d.get_or_add("auftritt", []): flucht_(); S.sag("Es ist noch da. Lauf!", "boese"); Ton.spiel("tiefe_ruft", 0.8)
		else: S.d.auftritt.append("eis"); Hoehlenfilm.new(h).auf(self, "eis")
		return
	if hd.st == "tod" and _st < 0.0: _fz = -1.0; front_(-900.0); bestie_(Vector3.ZERO, Vector3.FORWARD, 0.0); return
	if _st < 0.0:
		_fw += dt; var vor := p.z - _fz; _fz += dt * (0.0 if _fw < 0.7 else clampf(4.9 + (vor - 7.0) * 0.16, 4.3, 6.2)); front_(_fz); hd.wackel = maxf(hd.wackel, clampf(0.42 - vor * 0.02, 0.08, 0.4))
		var s := sin(_fw * 0.8); bestie_(Vector3(p.x + s * 7.0, 0, _fz + 1.0 + 3.0 * sin(_fw * 1.3)), Vector3(cos(_fw * 0.8) * 0.7, 0, 1.0).normalized(), 1.0)
		_fk -= dt
		if _fk < 0.0:
			_fk = randf_range(0.30, 0.65); var q := Vector3(p.x + randf_range(-11, 11), Y + 8.0, _fz - 0.5) if randf() < 0.45 else Vector3(p.x + (1.0 if randf() < 0.5 else -1.0) * randf_range(5.0, 12.0), Y + 8.0, p.z + randf_range(3.0, 15.0)); schollen_(q, 5); Ton.bei("eis_bricht" if randf() < 0.6 else "eis_kracht", q, 1.0, randf_range(-0.12, 0.1))
			if _rt < 0.0 and randf() < 0.55 and p.z < 322.0: _rt = 0.0; var wz := p.z + randf_range(9.0, 15.0); _rp = Vector3(weg_(wz + 2.0).x + (1.0 if fmod(_fw, 2.0) < 1.0 else -1.0) * randf_range(7.0, 10.0), Y + 8.0, wz); _loch(_rp); Ton.bei("tiefe_ruft", _rp, 0.9, 0.2); schollen_(_rp, 9); Input.vibrate_handheld(150)
	_buckel(dt)
	if (p.z < _fz - 0.4 and p.z > 226.0 or _fz > 0.0 and _lo.any(func(l): return Vector2(p.x - l.x, p.z - l.y).length() < l.z - 1.0)) and _st < 0.0 and not hd.fliegt() and absf(_lies(hoehe, p.x, p.z) - 8.0) < 0.6 and hd.st != "tod":
		_st = 0.0; _sy = Y + 5.0; h.fx("platsch", p); schollen_(p, 6); Ton.spiel("platsch", 1.1); Ton.spiel("eis_bricht", 0.9); Ton.spiel("hurt", 0.8); hd.st = "frei"; _fz = -1.0; var alt := _em; get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(self) and _fz < 0.0: alt.set_shader_parameter("front", -900.0); bestie_(Vector3.ZERO, Vector3.FORWARD, 0.0)); return
	if p.z > 341.0:
		_fz = -1.0; S.d.hohl.append("himmelsbruch_eis"); front_(900.0); bestie_(Vector3.ZERO, Vector3.FORWARD, 0.0); create_tween().tween_method(func(k: float): _em.set_shader_parameter("zu", k), 0.0, 1.0, 7.0)
		Ton.spiel("tiefe_ruft", 0.7, -0.2); Ton.stinger("fund"); S.erfahrung(160); S.sag("Entkommen!", "gross"); S.sag("Hinter dir friert das Wasser schon wieder zu. Etwas schwimmt enttäuscht davon.", "auftrag"); h.checkpoint()
# Offenes Loch, wo sie durchgebrochen ist: höchstens vier zugleich
var _lo := []
func _loch(p: Vector3) -> void:
	_lo.push_front(Vector4(p.x, p.z + 2.0, 3.4, 0)); if _lo.size() > 4: _lo.pop_back()
	_lochbild()
func _lochbild() -> void:
	var l := _lo.duplicate(); while l.size() < 4: l.append(Vector4.ZERO)
	if _em: _em.set_shader_parameter("loecher", l)
func flucht_() -> void: _lo.clear(); _lochbild(); _fz = 229.0; _fw = 0.0; _fk = 0.0; front_(_fz); if _em: _em.set_shader_parameter("zu", 0.0)
# Der Rücken der Bestie durchbricht kurz das Eis
func _buckel(dt: float) -> void:
	if _rt < 0.0: return
	if _ruecken == null:
		var c := Color(0.10, 0.15, 0.19); var t := [["s", c, Vector3(3.4, 2.6, 9.0), Vector3.ZERO], ["s", c * 1.2, Vector3(2.4, 2.2, 5.0), Vector3(0, 0.1, 4.4)]]; for i in 7: t.append(["c", Color(0.45, 0.62, 0.70), Vector3(0.45, 1.5 - absf(i - 3) * 0.22, 0.9), Vector3(0, 1.5 - absf(i - 3) * 0.13, -3.4 + i * 1.15), Vector3(-0.5, 0, 0)])
		_ruecken = MeshInstance3D.new(); _ruecken.mesh = Fundorte.netz("eisbestie", t); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.18; m.metallic_specular = 0.7; m.emission_enabled = true; m.emission = Color(0.05, 0.12, 0.16); _ruecken.material_override = m; _ruecken.cast_shadow = 0; add_child(_ruecken)
	_rt += dt / 1.7; var y := sin(_rt * PI); _ruecken.visible = _rt < 1.0; _ruecken.position = _rp + Vector3(0, -2.6 + 2.9 * y, _rt * 4.5); _ruecken.rotation = Vector3(lerpf(-0.35, 0.45, _rt), 0.2, 0); if _rt >= 1.0: _rt = -1.0
func schollen_(p: Vector3, n: int) -> void:
	h.fx("platsch", p + Vector3(0, 0.4, 0)); h.fx("staub", p)
	if _stm == null: _stm = StandardMaterial3D.new(); _stm.albedo_color = Color(0.66, 0.84, 0.92); _stm.roughness = 0.12; _stm.metallic_specular = 0.7; _stm.emission_enabled = true; _stm.emission = Color(0.12, 0.24, 0.30)
	for i in n:
		if _stk.size() > 44: return
		var b := PrismMesh.new(); b.size = Vector3(randf_range(0.5, 1.8), randf_range(0.4, 1.5), randf_range(0.10, 0.25)); b.left_to_right = randf(); var m := MeshInstance3D.new(); m.mesh = b; m.material_override = _stm; m.cast_shadow = 0; m.position = p + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1, 1)); m.rotation = Vector3(randf() * TAU, randf() * TAU, 0); add_child(m); _stk.append([m, Vector3(randf_range(-2.4, 2.4), randf_range(3.0, 7.5), randf_range(-1.5, 2.5)), Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4))])
func _flug(dt: float) -> void:
	for e in _stk.duplicate():
		e[1].y -= 9.81 * dt; e[0].position += e[1] * dt; e[0].rotation += e[2] * dt
		if e[0].position.y < Y + 6.8: e[0].queue_free(); _stk.erase(e)
