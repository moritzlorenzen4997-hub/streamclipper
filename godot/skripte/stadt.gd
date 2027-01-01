class_name Stadt
# Städte: Bewohner, Ladenbesitzer, Wachen, Schilder und Dienste. Die Orte selbst stehen in welt.json unter "staedte".
const St := preload("res://skripte/ui_stil.gd")
# Ladenart: Beruf, Sinnbild, Innenraum, was hinter dem Tresen gesagt wird
const ART := {
	"schmied": {"b": "schmied", "i": "z_meister", "haus": "schmiede", "was": "Schmiede", "m": "m_schmied", "rede": ["Der Amboss ist warm, der Kunde ist König, und Könige zahlen bar.", "Mein Vater war Schmied. Sein Vater auch. Dessen Vater war Bäcker, wir reden nicht darüber."]},
	"waffen": {"b": "haendler", "i": "i_s_waffe", "haus": "laden", "was": "Waffen", "m": "m_hauptmann", "rede": ["Alles scharf. Auch der Preis.", "Anfassen erlaubt. Fallenlassen kostet."]},
	"ruestung": {"b": "haendler", "i": "i_s_brust", "haus": "laden", "was": "Rüstungen", "m": "m_bauer6", "rede": ["Der Vorbesitzer war sehr zufrieden. Bis fast zuletzt.", "Drückt es? Gut. Dann sitzt es."]},
	"krauter": {"b": "haendler", "i": "st_trank", "haus": "laden", "was": "Kräuter und Tränke", "m": "f_8", "frau": 1, "rede": ["Rot heilt, Grün riecht. Mehr musst du nicht wissen.", "Nebenwirkungen? Du atmest danach weiter. Das ist die Nebenwirkung."]},
	"kramer": {"b": "haendler", "i": "i_beutel", "haus": "laden", "was": "Krämerei", "m": "m_bauer3", "rede": ["Wenn ich es nicht habe, brauchst du es nicht.", "Drei Dinge zum Preis von vier! Nur heute!"]},
	"schneider": {"b": "haendler", "i": "i_s_stiefel", "haus": "laden", "was": "Schneiderei", "m": "f_4", "frau": 1, "rede": ["Dieser Umhang … hat der dich schon so gefunden?", "Arme hoch. Stillhalten. Nicht atmen. So, siebenundvierzig Gold."]},
	"juwelier": {"b": "haendler", "i": "i_s_ring", "haus": "laden", "was": "Juwelier", "m": "m_adel", "rede": ["Nicht mit den Fingern. Nun ja. Ringe schon.", "Jeder Stein hat eine Geschichte. Die meisten handeln von Diebstahl."]},
	"taverne": {"b": "wirt", "i": "i_haus", "haus": "schenke", "was": "Wirtshaus", "m": "m_bauer4", "rede": ["Bier ist aus. Kleiner Scherz. Ihr hättet eure Gesichter sehen sollen."]},
	"stall": {"b": "kutscher", "i": "i_pfeil", "haus": "stallung", "was": "Postkutsche", "m": "m_bauer2", "rede": ["Die Kutsche fährt pünktlich ab. Wann sie ankommt, entscheidet das linke Hinterrad."]},
	"gilde": {"b": "amt", "i": "i_gilde", "haus": "halle", "was": "Abenteurergilde", "m": "m_ritter", "rede": ["Aufträge hängen an der Wand. Die Helden, die sie nicht gelesen haben, hängen daneben."]},
	"tempel": {"b": "priester", "i": "i_flamme", "haus": "tempel", "was": "Tempel", "m": "m_priester", "rede": ["Jeder darf hier rein. Auch du. Gerade du."]},
	"bank": {"b": "amt", "i": "st_muenze", "haus": "halle", "was": "Bank", "m": "m_alter", "rede": ["Dein Gold ist bei uns sicher. Vor allem vor dir.", "Zwei von hundert am Tag. Fragt bitte nicht, wie wir das machen."]}}
const STAND := {
	"obst": ["Obst und Kräuter", ["blume"], "Äpfel! Birnen! Etwas Grünes!"], "fisch": ["Fischstand", ["fisch"], "Frischer Fisch! Er zuckt noch! Also: hat gezuckt!"], "stoff": ["Tuch und Leder", ["leder", "sehne"], "Leder! Von Tieren, die es nicht mehr brauchen!"],
	"brot": ["Brot und Braten", ["fleisch"], "Heiße Pasteten! Fragt nicht nach der Füllung!"], "trank": ["Tränke vom Karren", ["trank", "blume", "essenz"], "Tränke! Fast alle ungiftig!"], "zeug": ["Allerlei", ["holz", "kohle", "eisen", "sehne"], "Eisen, Kohle, Holz! Und dieser eine Löffel!"]}
const NAME := [["Adela", "Brunhild", "Cordula", "Elsbeth", "Frida", "Gisela", "Heilwig", "Irmgard", "Jutta", "Kunigund", "Lioba", "Marthe", "Notburga", "Ottilie", "Roswitha", "Sieglind", "Theda", "Ursel", "Walpurga", "Wiebke"], ["Albrecht", "Bertram", "Corvin", "Detlef", "Eckhart", "Falk", "Gernot", "Hagen", "Ingolf", "Jörg", "Konrad", "Leopold", "Meinhard", "Norbert", "Ortwin", "Pankraz", "Reinald", "Sigmar", "Tilo", "Volkmar"]]
const BEI := ["Achtfinger", "Bohnenstroh", "Dreizopf", "Eisenhut", "Fassbinder", "Goldzahn", "Hinkelstein", "Immerspät", "Krummnagel", "Lautermund", "Morgenrot", "Nasskopf", "Pfennigfuchs", "Querkopf", "Rübenzahl", "Schnellschuh", "Taubenschlag", "Vierkant", "Wackelzahn", "Zwirnstern"]
const SPRUCH := ["In der Stadt kostet alles das Doppelte. Dafür ist es halb so gut.", "Ich wohne seit dreißig Jahren in dieser Gasse. Ich habe sie noch nie gefunden.", "Die im Schloss haben Fenster aus Glas. Wir haben Fenster aus Hoffnung.", "Früher war hier alles Wiese. Da war auch nichts los.", "Pass auf deinen Beutel auf. Nicht wegen der Diebe. Wegen der Händler.", "Der Marktplatz ist da, wo es am lautesten ist.", "Man sagt, unter der Stadt liegt noch eine Stadt. Mit besseren Mieten.", "Wenn die Glocke läutet, ist es zu spät. Wofür, weiß keiner.", "Mein Nachbar baut an. Seit elf Jahren. Nach innen.", "Vom Dorf, was? Man sieht es an den Augen. Und am Schlamm."]
const HOFSPRUCH := ["Die Herrschaft will frische Blumen im Irrgarten. Der letzte Gärtner sucht noch den Ausgang.", "Der Haushofmeister zählt die Löffel. Schon wieder. Stell dich lieber nicht neben die Löffel.", "Unten im Keller geht nachts jemand auf und ab. Mit Schlüsseln. Wir haben dort niemanden angestellt.", "An manchen Abenden wird oben getanzt. Mit Masken, wenn die Verwandtschaft kommt.", "Der Wein ist hervorragend. Man muss ihn nur holen gehen. Das macht keiner mehr freiwillig.", "Im Labyrinth liegt eine Truhe. Und ein Schuh. Der Schuh ist neuer."]
static var _volk := []
static var _tal := {}
static func alle() -> Array: return W.info.get("staedte", [])
static func ist(z: String) -> bool: return tal(z) != ""
static func tal(z: String) -> String:
	if _tal.is_empty(): _tal["?"] = ""; for s in alle(): _tal[s.id] = s.tal
	return _tal.get(z, "")
static func ort(z: String) -> Dictionary:
	for s in alle(): if s.id == z: return s
	return {}
static func laden(s: Dictionary, art: String) -> Dictionary:
	for l in s.laeden: if l.art == art: return l
	return {}

# ── Wer wohnt hier? Immer dieselben Leute, aus der Kennung der Stadt gewürfelt ──
static func volk() -> Array:
	if not _volk.is_empty() or alle().is_empty(): return _volk
	for s in alle():
		var r := RandomNumberGenerator.new(); r.seed = hash(s.id); var c := Vector2(s.v[0], s.v[1]); var ruf: String = {"B": "flower", "S": "storm", "F": "frost"}.get(s.tal, "folk"); var vn := [NAME[0].duplicate(), NAME[1].duplicate()]; var bn := BEI.duplicate()
		var mensch := func(k: String, m: String, frau: bool, be: String, anker: Vector2, mehr := {}) -> void:
			var l: Array = vn[0 if frau else 1]; if l.is_empty(): l.append_array(NAME[0 if frau else 1])
			var n: String = l.pop_at(r.randi() % l.size()); if be != "kind": if bn.is_empty(): bn = BEI.duplicate()
			if be != "kind": n += " " + bn.pop_at(r.randi() % bn.size())
			var e := {"id": "%s_%s" % [s.id, k], "n": n, "z": s.id, "m": m, "beruf": be, "rufe": ruf, "anker": [anker.x, anker.y]}; if frau: e["frau"] = 1
			e.merge(mehr, true); _volk.append(e)
		for l in s.laeden:
			# neben der Tür stehen, nicht davor: sonst versperrt der Händler den Eingang
			var st := Vector2(l.stand[0], l.stand[1]); var vt := (st - Vector2(l.h.tx, l.h.tz)).normalized().orthogonal() * 1.75; for w: Vector2 in [st + vt, st - vt]: if W.frei(w.x, w.y, 0.4): st = w; break
			var a: Dictionary = ART[l.art]; var e := {"laden": "stadt_" + l.art, "art": l.art, "ort": [st.x, st.y], "tuer": [l.h.tx, l.h.tz], "spruch": a.rede}; if l.art == "tempel": e["suehne"] = 1
			if l.art == "schmied": e["schmiede"] = 1
			mensch.call("l_" + l.art + ("_hof" if l.has("hof") else ""), a.m, a.has("frau"), a.b, st, e)
		var i := 0
		for q in s.get("staende", []):
			# hinter dem Stand stehen, Blick zur Kundschaft
			var v := Vector2(sin(float(q.rot)), cos(float(q.rot))); var p := Vector2(q.x, q.z) - v * 1.5; i += 1; var fr := i % 2 == 0; mensch.call("m_%d" % i, "f_%d" % (1 + i % 8) if fr else "m_bauer%d" % (1 + i % 7), fr, "haendler", p, {"laden": "stand_" + q.art, "ort": [p.x, p.y], "blick": [q.x + v.x * 6.0, q.z + v.y * 6.0], "spruch": [STAND[q.art][2]]})
		i = 0
		var posten := []
		for t in s.get("tore", []).slice(0, 4): var v: Vector2 = (c - Vector2(t[0], t[1])).normalized(); for d in [-2.6, 2.6]: posten.append(Vector2(t[0], t[1]) + v * 4.0 + v.orthogonal() * d)
		if s.get("schloss", {}).has("tx"): for d in [-2.4, 2.4]: var v := Vector2(s.schloss.tx - s.schloss.x, s.schloss.tz - s.schloss.z).normalized(); posten.append(Vector2(s.schloss.tx, s.schloss.tz) + v * 2.5 + v.orthogonal() * d)
		for p in posten: i += 1; mensch.call("w_%d" % i, "m_wache%d" % (1 + i % 2), false, "wache", p, {"fest": 1, "steht": [p.x - c.x, p.y - c.y]})
		for n in 4: i += 1; mensch.call("w_%d" % i, "m_wache%d" % (1 + i % 2), false, "wache", _strasse(s, r))
		if s.has("hof"):
			# Burghof: Torwachen, ein Übungsplatz mit Fechtern und ein paar Leute, die dort arbeiten
			var o := Vector2(s.hof.x, s.hof.z); var g := Vector2(s.hof.g[0], s.hof.g[1]); var hin := (o - g).normalized()
			for d in [-2.6, 2.6]: var q: Vector2 = g + hin * 4.0 + hin.orthogonal() * d; mensch.call("hw_%d" % int(d), "m_wache1", false, "wache", q, {"fest": 1, "steht": [q.x - c.x, q.y - c.y]})
			for n in s.hof.uebung.size(): var q := Vector2(s.hof.uebung[n][0], s.hof.uebung[n][1]); var z: Array = s.hof.uebung[(n + 1) % s.hof.uebung.size()]; mensch.call("hu_%d" % n, "m_wache%d" % (1 + n % 2), false, "wache", q, {"fest": 1, "steht": [q.x - c.x, q.y - c.y], "uebt": [z[0], z[1]] if n < 2 else [s.hof.uebung[0][0], s.hof.uebung[0][1]]})
			for n in 6: var fr := n % 2 == 0; mensch.call("hb_%d" % n, "f_%d" % (1 + (n + r.randi() % 3) % 8) if fr else ["m_adel", "m_bauer4", "m_bauer6"][n / 2], fr, "magd" if n in [0, 4] else "bummel", o + Vector2.from_angle(n * 1.05) * 13.0, {"hof": 1, "spruch": [HOFSPRUCH[n]], "v": r.randf_range(1.15, 1.5), "bleib": r.randf_range(6, 20)})
		for n in 22:
			var fr := r.randf() < 0.5; var be: String = "kind" if n < 4 else "magd" if n < 6 else "laterne" if n == 6 else "bummel"; var m: String = "k_%d" % (1 + n) if be == "kind" else "f_%d" % r.randi_range(1, 8) if fr or be == "magd" else ["m_bauer1", "m_bauer2", "m_bauer3", "m_bauer4", "m_bauer5", "m_bauer6", "m_bauer7", "m_alter", "m_adel"][r.randi() % 9]
			mensch.call("b_%d" % n, m, m.begins_with("f"), be, _strasse(s, r), {"spruch": [SPRUCH[(n * 3 + r.randi() % 3) % SPRUCH.size()]], "v": 3.0 if be == "kind" else r.randf_range(1.15, 1.6), "bleib": r.randf_range(4, 20)})
	return _volk
static func _strasse(s: Dictionary, r: RandomNumberGenerator) -> Vector2:
	var l: Array = s.strassen; if l.is_empty(): return Vector2(s.v[0], s.v[1])
	var w: Array = l[r.randi() % l.size()]; if w.size() < 2: return Vector2(w[0][0], w[0][1])
	var i := r.randi() % (w.size() - 1); return Vector2(w[i][0], w[i][1]).lerp(Vector2(w[i + 1][0], w[i + 1][1]), r.randf())
static func anker(b: Dictionary) -> Vector2: return Vector2(b.anker[0], b.anker[1])
# Tagesablauf in der Stadt. [] = die Regeln der Dörfer gelten
static func platz(h: Haupt, b: Dictionary, tun: String) -> Array:
	var s := ort(b.z); var st := "stehf" if b.has("frau") else "steh2"
	if tun == "schlaf": return [h.tuer(b), "steh", null]
	if b.get("beruf", "") == "wache": return []
	if b.has("ort") and (tun != "abend" or b.beruf in ["wirt", "priester"]):
		var p := h._platz(Vector3(b.ort[0], 0, b.ort[1]), 0.35); var bl = b.get("blick"); 
		if b.beruf == "schmied":
			var t := Vector2(b.tuer[0], b.tuer[1]); var hm := t - (Vector2(p.x, p.z) - t); for q in h._dorfdaten(b.z).get("haus", []): if q.has("tx") and Vector2(q.tx, q.tz).distance_to(t) < 0.5: hm = Vector2(q.x, q.z)
			var am := Schmiedekunst.platz(h, b.id, t, hm, p); return [am[1], "schmied", am[2], "zeug_hammer"] if am.size() else [p, "steh2", null]
		return [p, "bet" if b.beruf == "priester" else "stehf2" if b.has("frau") else ["steh2", "steh3"][absi(hash(b.id)) % 2], null if bl == null else Vector3(bl[0], 0, bl[1])]
	var a := anker(b); var ziel := a
	if b.has("hof"): var hf: Dictionary = s.hof; ziel = Vector2(hf.x, hf.z) + Vector2.from_angle(randf() * TAU) * randf_range(5.0, 24.0); return [h._platz(Vector3(ziel.x, 0, ziel.y), 0.35), "beeren" if b.beruf == "magd" and randf() < 0.4 else st, null]
	if tun == "abend" and absi(hash(b.id)) % 2 and b.beruf != "kind":
		var t := laden(s, "taverne"); if not t.is_empty(): ziel = Vector2(t.stand[0], t.stand[1]) + Vector2.from_angle(randf() * TAU) * randf_range(1.5, 4.0); return [h._platz(Vector3(ziel.x, 0, ziel.y), 0.35), ["steh2", "steh3", "jubel"].pick_random() if not b.has("frau") else ["stehf", "stehf2"].pick_random(), null]
	# schlendern: an einen Marktstand oder ein Stück die Straße hinunter
	var g := RandomNumberGenerator.new(); g.randomize(); var staende: Array = s.get("staende", []).filter(func(q): return Vector2(q.x, q.z).distance_to(a) < 70.0)
	if staende.size() and randf() < 0.35:
		var q: Dictionary = staende.pick_random(); var v := Vector2(sin(float(q.rot)), cos(float(q.rot))); ziel = Vector2(q.x, q.z) + v * randf_range(1.8, 2.8) + v.orthogonal() * randf_range(-1.2, 1.2); return [h._platz(Vector3(ziel.x, 0, ziel.y), 0.35), st, Vector3(q.x, 0, q.z)]
	for v in 6: ziel = _strasse(s, g); if ziel.distance_to(a) < 55.0: break
	if ziel.distance_to(a) > 60.0: ziel = a
	ziel += Vector2(randf_range(-1.6, 1.6), randf_range(-1.6, 1.6)); return [h._platz(Vector3(ziel.x, 0, ziel.y), 0.35), "beeren" if b.beruf == "magd" and randf() < 0.4 else st, null]

# ── Schilder über den Ladentüren, nur in der Nähe vorhanden ──
static var _schild := {}
static func schilder(h: Haupt, p: Vector3) -> void:
	for s in alle():
		var d := Vector2(p.x - s.v[0], p.z - s.v[1]).length(); var da: bool = _schild.has(s.id) and is_instance_valid(_schild[s.id])
		if d < float(s.r) + 170.0 and not da:
			var n := Node3D.new(); h.add_child(n); _schild[s.id] = n
			for l in s.laeden: _tafel(n, l)
		elif da and d > float(s.r) + 220.0: _schild[s.id].queue_free(); _schild.erase(s.id)
static func _tafel(n: Node3D, l: Dictionary) -> void:
	var a := Vector3(l.h.tx - l.h.x, 0, l.h.tz - l.h.z).normalized(); var t := Node3D.new(); n.add_child(t); t.position = Vector3(l.h.tx, W.H(l.h.tx, l.h.tz), l.h.tz) + a.cross(Vector3.UP) * 1.7 + a * 0.35; t.rotation.y = atan2(a.x, a.z)
	var holz := StandardMaterial3D.new(); holz.albedo_color = Color(0.20, 0.12, 0.07); holz.roughness = 0.85; var eisen := StandardMaterial3D.new(); eisen.albedo_color = Color(0.09, 0.09, 0.10); eisen.metallic = 0.8; eisen.roughness = 0.5
	var k := func(g: Vector3, o: Vector3, m: Material) -> void: var b := BoxMesh.new(); b.size = g; var q := MeshInstance3D.new(); q.mesh = b; q.material_override = m; q.position = o; q.visibility_range_end = 90.0; q.cast_shadow = 1; t.add_child(q)
	k.call(Vector3(0.14, 3.3, 0.14), Vector3(0, 1.65, 0), holz); k.call(Vector3(0.05, 0.05, 1.25), Vector3(0, 3.1, 0.58), eisen)
	for z in [0.28, 0.98]: k.call(Vector3(0.025, 0.16, 0.025), Vector3(0, 3.0, z), eisen)
	k.call(Vector3(0.07, 0.86, 0.92), Vector3(0, 2.5, 0.63), holz)
	for sx in [-1.0, 1.0]:
		var i := Sprite3D.new(); i.texture = St.tex(ART[l.art].i); i.pixel_size = 0.56 / maxf(1.0, i.texture.get_width()); i.position = Vector3(0.045 * sx, 2.56, 0.63); i.rotation.y = PI * 0.5 * sx; i.shaded = true; i.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; i.double_sided = false; i.visibility_range_end = 60.0; i.modulate = Color(1.25, 1.15, 0.95); t.add_child(i)
		var x := Label3D.new(); x.text = ART[l.art].was; x.font = St.schrift("grenze-500"); x.font_size = 40; x.pixel_size = 0.82 / maxf(150.0, St.schrift("grenze-500").get_string_size(x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x) ; x.pixel_size = minf(x.pixel_size, 0.004); x.position = Vector3(0.045 * sx, 2.17, 0.63); x.rotation.y = PI * 0.5 * sx; x.shaded = true; x.double_sided = false; x.modulate = Color(0.95, 0.80, 0.50); x.outline_size = 6; x.outline_modulate = Color(0.05, 0.03, 0.02); x.visibility_range_end = 40.0; t.add_child(x)

# ── Was der Laden außer Waren bietet ──
static func dienste(h: Haupt, b: Dictionary) -> Array:
	var o := []; var u := h.ui
	match b.get("art", ""):
		"schneider": o.append(["Ich brauche eine andere Farbe.", func(): faerben(h)])
		"bank": o.append(["Mein Gold, bitte.", func(): bank(h)])
		"gilde": o.append(["Welche Aufträge gibt es?", func(): u.brett(b.z)])
		"stall": o.append(["Wohin fährt die Kutsche?", func(): kutsche(h, b.z)])
		"tempel": o.append(["Ein Segen, bitte (15 Gold)", func():
			if int(S.d.gold) < 15: S.sag("Der Opferstock klingt hohl. Dein Beutel auch."); return
			S.gold(-15); S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); h.held.fluch = 0.0; Ton.spiel("bell", 0.5); h.fx("heil", h.held.position + Vector3(0, 1.2, 0)); S.sag("Du fühlst dich leichter. Dein Beutel auch.")])
	return o
static func handelt(b: Dictionary) -> bool: return not b.get("art", "") in ["bank", "gilde", "stall", "tempel", "taverne"]
static func faerben(h: Haupt) -> void:
	var v := h.ui.fenster("Umhang färben", 760.0); var l: Array = load("res://skripte/ui_neu.gd").UMHANG; h.ui.text(v, "Vierzig Gold je Farbe. Blut gilt nicht als Farbe.", 20, St.MATT)
	for i in l.size():
		var an: bool = i == int(S.d.figur.get("umhang", 0)); h.ui._reihe(v, l[i][0], "Trägst du" if an else "40 Gold", func(): S.gold(-40); S.d.figur["umhang"] = i; h.held.ruest(); Ton.spiel("gold"); h.sichern(); faerben(h), not an and int(S.d.gold) >= 40)
# Bank: Einlage bringt zwei von hundert am Tag, höchstens 40 Gold; keine Wache kann sie pfänden
static func konto() -> Dictionary:
	var k: Dictionary = S.d.get_or_add("bank", {"g": 0, "tag": int(S.d.tag)}); var t := clampi(int(S.d.tag) - int(k.tag), 0, 60)
	for i in t: k.g = int(k.g) + mini(40, int(int(k.g) * 0.02))
	k.tag = int(S.d.tag); return k
static func bank(h: Haupt) -> void:
	var k := konto(); var v := h.ui.fenster("Bankhaus", 760.0); h.ui.text(v, "Eingelagert: %d Gold. In deinem Beutel: %d Gold." % [k.g, int(S.d.gold)], 24, St.GOLD); h.ui.text(v, "Jeden Tag kommen zwei von hundert dazu, höchstens vierzig Gold. Was hier liegt, kann dir keine Wache abnehmen.", 19, St.MATT)
	var zug := func(n: int) -> void: S.d.gold = int(S.d.gold) - n; k.g = int(k.g) + n; Ton.spiel("gold"); S.geaendert.emit(); h.sichern(); bank(h)
	for n in [50, 500, int(S.d.gold)]: h.ui._reihe(v, "%d Gold einzahlen" % n if n != int(S.d.gold) or n == 0 else "Alles einzahlen (%d Gold)" % n, "Einzahlen", zug.bind(n), n > 0 and int(S.d.gold) >= n)
	for n in [100, int(k.g)]: h.ui._reihe(v, "%d Gold abheben" % n if n != int(k.g) or n == 0 else "Alles abheben (%d Gold)" % n, "Abheben", zug.bind(-n), n > 0 and int(k.g) >= n)
static func kutsche(h: Haupt, z: String) -> void:
	var v := h.ui.fenster("Postkutsche", 860.0); var s := ort(z); h.ui.text(v, "Bezahlt wird vorher. Der Kutscher hat aus Erfahrung gelernt.", 20, St.MATT); var l := []
	for q in alle(): if q.id != z: l.append([q, q.name])
	for q in W.info.zonen: l.append([q, q.dorf])
	for q in l:
		if Grenznebel.zu(q[0].v[0], q[0].v[1]): continue
		var o: Dictionary = q[0]; var d := Vector2(o.v[0] - s.v[0], o.v[1] - s.v[1]).length(); var p := 10 + roundi(d * 0.02)
		h.ui._reihe(v, "%s, Stufe %d%s" % [q[1], W.stufe(o.v[0], o.v[1]), " (Stadt)" if o.has("laeden") else ""], "%d Gold" % p, func():
			if not h.ruhig: S.sag("Nicht, solange jemand hinter dir her ist."); return
			var t: Array = o.markt if o.has("markt") else o.v
			if h.reise({"name": q[1], "x": t[0], "z": t[1]}, p) and not o.id in S.d.orte: S.d.orte.append(o.id), int(S.d.gold) >= p)

# ── Auslage im Laden: die Ware hängt auf einer Tafel an der Rückwand ──
const HAENGT := {"waffen": ["w_langschwert", "w_doppelaxt", "w_speer", "w_bogen", "w_khopesh", "w_zweihandaxt", "w_falcata", "w_streitkolben"], "ruestung": ["schild_0", "schild_3", "schild_5", "schild_1", "schild_6"], "schmied": ["zeug_hammer", "w_schwert", "w_breitschwert", "w_axt", "zeug_pick"], "kramer": ["zeug_shovel", "zeug_hoe", "zeug_axe", "zeug_pick", "zeug_hammer"]}
const STEHT := {"waffen": ["sword_rack", "celt_sword_heap_01"], "ruestung": ["blacksmith_armorstand_armor", "blacksmith_armorstand_armor"], "schmied": ["sword_rack"], "krauter": ["vase", "basket_celt_a", "amphorae"], "kramer": ["food_sack", "crate_a", "produce_bin_a"], "juwelier": ["treasure_persian_metal_small", "vase"], "bank": ["treasure_persian_metal_big", "treasure_persian_metal_small"], "schneider": ["basket_celt_a", "basket_celt_a"]}
static func _netz(n: String) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = Figur.ding(n); return m
static func auslage(r: Innen, art: String) -> void:
	var l: Array = HAENGT.get(art, []); var hin: float = r.o.z - r.rb.t * 0.5; var y: float = Innen.Y
	if l.size():
		var weit := minf(r.rb.b * 0.62, l.size() * 0.52); var b := BoxMesh.new(); b.size = Vector3(weit + 0.4, 1.35, 0.05); var m := MeshInstance3D.new(); m.mesh = b; var h := StandardMaterial3D.new(); h.albedo_color = Color(0.52, 0.36, 0.22); h.roughness = 0.8; m.material_override = h; r.add_child(m); m.global_position = Vector3(r.o.x, y + 1.95, hin + 0.12)
		for i in l.size():
			var n := _netz(l[i]); var g := Node3D.new(); r.add_child(g); g.add_child(n); n.transform = Transform3D.IDENTITY; var a: AABB = n.mesh.get_aabb(); var s := a.size
			# längste Seite nach oben, dünnste zur Wand
			var lang := s.max_axis_index(); var duenn := s.min_axis_index(); var quer := 3 - lang - duenn; var ba := Basis(); if lang == duenn: continue
			var sp := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; sp[lang] = Vector3.UP; sp[duenn] = Vector3.BACK; sp[quer] = Vector3.RIGHT; ba = Basis(sp[0], sp[1], sp[2]); if ba.determinant() < 0.0: sp[quer] = Vector3.LEFT; ba = Basis(sp[0], sp[1], sp[2])
			var f := minf(1.15 / s[lang], 0.6 / maxf(0.01, s[quer])); n.transform = Transform3D(ba * f, -(ba * f * a.get_center())); g.global_position = Vector3(r.o.x + (i - (l.size() - 1) * 0.5) * weit / l.size(), y + 1.95, hin + 0.17 + s[duenn] * f * 0.5)
	# Standware auf freien Plätzen an den Wänden
	var k := 0; var st: Array = STEHT.get(art, [])
	for x in [-0.5, 0.5]: for z in [0.10, -0.12, 0.28]:
		if k >= st.size(): return
		var p := Vector3(r.o.x + x * r.rb.b - signf(x) * 0.75, y, r.o.z + z * r.rb.t); if r.wand(p) or p.distance_to(r.start) < 2.0 or r.schieb(p, 0.34).distance_to(p) > 0.05: continue
		var n := _netz(st[k]); k += 1; r.add_child(n); var a: AABB = n.mesh.get_aabb(); var f := minf(1.0, minf(1.5 / maxf(0.01, a.size.y), 1.1 / maxf(a.size.x, a.size.z))); n.scale = Vector3.ONE * f; n.rotation.y = -signf(x) * PI * 0.5; n.global_position = p - Vector3(0, a.position.y * f, 0); r.rb.boxen.append([p.x - r.o.x, p.z - r.o.z, 0.4, 0.4, 1.0, 0.0])
