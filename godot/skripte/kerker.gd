class_name Kerker extends Node3D
# Dungeon: Räume auf einem Raster, Schlüssel, Fallen, Geheimraum, besondere Räume, Schreckmomente, Endgegner
const Y := -300.0
const C := 3.0
const N := 46
const ALT := {"keller": "hagen", "stock": "wurzel", "beinhaus": "graf", "schmelze": "alter", "wolfsbau": "graumaul", "glashaus": "wurzel", "eisgruft": "graf", "thron": "alter", "suhle": "graumaul", "baerenhoehle": "graumaul", "pilz": "wurzel", "bad": "graf", "bibliothek": "graf", "verlies": "graf", "kristall": "alter", "kathedrale": "graf"}   # falls die eigene Gestalt fehlt
const THEMA := {
	"hoehle": {"n": "Räuberhöhle", "wand": "fels", "boden": "erde", "rau": 0.42, "licht": Color(0.62, 0.57, 0.52), "g": ["gauner", "gauner", "brand"], "boss": "hagen", "lohn": "hagen", "st": 6, "stoff": "silber", "deko": ["crate_a", "barrel_a", "sack_1", "crate_pile"], "text": "Über dem Eingang hat jemand »Privat« in den Fels geritzt. Darunter, kleiner: »Bitte«."},
	"grab": {"n": "Wurzelgrab", "wand": "matsch", "boden": "wald", "rau": 0.38, "licht": Color(0.50, 0.58, 0.48), "g": ["ranke", "skelett", "ranke"], "boss": "wurzel", "lohn": "wurzelspeer", "st": 14, "stoff": "ranke", "deko": ["vase", "column_doric_fallen", "amphorae", "stone_pile"], "text": "Es riecht nach Erde und Honig. Die Wurzeln weichen ein wenig zurück, als wollten sie dich hereinbitten."},
	"krypta": {"n": "Krypta von Grauenfurt", "wand": "mauer", "boden": "pflaster", "rau": 0.0, "licht": Color(0.48, 0.53, 0.64), "g": ["skelett"], "boss": "graf", "lohn": "grafenbogen", "st": 24, "stoff": "essenz", "deko": ["skeleton", "skeleton_propped", "vase", "column_doric_fallen_b"], "text": "Zwölf Namen stehen an der Wand. Elf sind durchgestrichen."},
	"mine": {"n": "Aufgegebene Mine", "wand": "dunkel", "boden": "asche", "rau": 0.4, "licht": Color(0.62, 0.53, 0.48), "g": ["golem", "brand", "skelett"], "boss": "alter", "lohn": "glut", "st": 32, "stoff": "glut", "deko": ["stone_pile", "wood_pile", "handcart_1_broken", "plank_pile_big_01"], "text": "»Wir haben zu tief gegraben«, steht am Balken. Und darunter: »Aber die Pausen waren gut.«"},
	"keller": {"n": "Schmugglerstollen", "wand": "erde", "boden": "matsch", "rau": 0.34, "licht": Color(0.64, 0.55, 0.46), "g": ["gauner", "brand", "gauner"], "boss": "grimbold", "lohn": "schmuggler", "st": 9, "stoff": "silber", "deko": ["barrel_a", "crate_a", "amphorae", "food_sack", "wood_pile"], "text": "Es riecht nach Wein, nassem Hund und Steuerhinterziehung. An der Wand hängt eine Preisliste. Verhandeln sei zwecklos."},
	"stock": {"n": "Honigstollen", "wand": "sand", "boden": "erde", "rau": 0.44, "licht": Color(0.74, 0.60, 0.34), "g": ["ranke", "wolf", "ranke"], "boss": "suesse", "lohn": "honig", "st": 17, "stoff": "sehne", "deko": ["vase", "basket_celt_a", "amphorae", "stone_pile"], "text": "Die Wände kleben. Etwas hat hier sehr lange sehr viel Honig gesammelt und möchte ihn ungern teilen."},
	"beinhaus": {"n": "Beinhaus", "wand": "mauer", "boden": "dunkel", "rau": 0.12, "licht": Color(0.50, 0.56, 0.60), "g": ["skelett"], "boss": "aebtissin", "lohn": "aebtissin", "st": 26, "stoff": "frost", "deko": ["skeleton", "skeleton_propped", "column_doric_fallen", "skeleton", "vase"], "text": "»Bitte nichts anfassen«, steht über den Regalen. »Wir sind sortiert.«"},
	"schmelze": {"n": "Alte Schmelze", "wand": "dunkel", "boden": "asche", "rau": 0.36, "licht": Color(0.72, 0.46, 0.34), "g": ["golem", "brand", "brand"], "boss": "schmelzer", "lohn": "ofen", "st": 35, "stoff": "sturm", "deko": ["stone_pile", "anvil", "woodcord", "barrel_a", "brick_pile_01"], "text": "Der Ofen ist seit achtzig Jahren aus. Trotzdem ist es warm. Trotzdem hämmert jemand."},
	"wolfsbau": {"n": "Der Wolfsbau", "wand": "erde", "boden": "wald", "rau": 0.46, "licht": Color(0.58, 0.55, 0.48), "g": ["wolf", "wolf", "eber"], "boss": "grossmutter", "lohn": "schmuggler", "st": 8, "stoff": "leder", "deko": ["skeleton", "stone_pile", "basket_celt_a", "wood_sm_pile_a"], "text": "Es riecht nach nassem Fell. Vor dem Loch liegt eine rote Kappe. Du beschließt, nicht nachzufragen."},
	"glashaus": {"n": "Das Glashaus", "wand": "sand", "boden": "wiese", "rau": 0.30, "licht": Color(0.62, 0.74, 0.58), "g": ["ranke", "ranke", "wolf"], "boss": "gaertnerin", "lohn": "dornen", "st": 18, "stoff": "ranke", "deko": ["vase", "amphorae", "column_doric_fallen_b", "produce_bin_a"], "text": "Einst zog man hier Orangen. Jetzt zieht hier etwas zurück. Am Eingang: »Bitte nicht gießen.«"},
	"eisgruft": {"n": "Die Eisgruft", "wand": "eis", "boden": "schnee", "rau": 0.34, "licht": Color(0.50, 0.66, 0.84), "g": ["skelett", "wolf", "skelett"], "boss": "aufgeschoben", "lohn": "geist", "st": 42, "stoff": "frost", "deko": ["skeleton_propped", "stone_pile", "column_doric_fallen", "skeleton"], "text": "Hier hat man die Toten aufs Eis gelegt, bis der Boden taut. Er taute nie. Einige haben die Geduld verloren."},
	"thron": {"n": "Der Frostthron", "wand": "mauer", "boden": "pflaster", "rau": 0.10, "licht": Color(0.46, 0.58, 0.82), "g": ["skelett", "golem", "skelett"], "boss": "mundschenk", "lohn": "sturmspeer", "st": 47, "stoff": "drache", "deko": ["column_doric_fallen", "vase", "skeleton_propped", "column_doric_fallen_b"], "text": "Ein Teppich aus Reif führt hinab. Jemand hat sich die Mühe gemacht, Stühle zu stellen. Alle sind besetzt."},
	"suhle": {"n": "Die Suhle", "wand": "matsch", "boden": "matsch", "rau": 0.44, "licht": Color(0.6, 0.62, 0.42), "g": ["eber", "eber", "ranke"], "boss": "borstenkoenig", "lohn": "dornen", "st": 10, "stoff": "leder", "deko": ["stone_pile", "skeleton", "basket_celt_a", "wood_sm_pile_a"], "text": "Es blubbert. Es grunzt. Am Eingang steht ein Schild: »Bitte Füße abtreten.« Darunter: »Hinterher.«"},
	"baerenhoehle": {"n": "Bärenhöhle", "wand": "sand", "boden": "erde", "rau": 0.46, "licht": Color(0.68, 0.58, 0.46), "g": ["wolf", "eber", "wolf"], "boss": "honigtatze", "lohn": "honig", "st": 13, "stoff": "leder", "deko": ["skeleton", "stone_pile", "basket_celt_a", "wood_pile"], "text": "An der Wand hat jemand einen Bären gemalt. Der Bär hat unterschrieben."},
	"pilz": {"n": "Pilzgrotte", "wand": "fels", "boden": "wald", "rau": 0.42, "licht": Color(0.48, 0.56, 0.72), "g": ["ranke", "skelett", "ranke"], "boss": "sporenfuerst", "lohn": "wurzelspeer", "st": 20, "stoff": "ranke", "deko": ["stone_pile", "vase", "skeleton", "amphorae"], "text": "Hier unten leuchtet alles, was man nicht essen sollte. Also leuchtet hier unten alles."},
	"bad": {"n": "Versunkenes Bad", "wand": "mauer", "boden": "pflaster", "rau": 0.0, "licht": Color(0.46, 0.66, 0.68), "g": ["skelett", "ranke", "skelett"], "boss": "ertrunkene", "lohn": "geist", "st": 22, "stoff": "essenz", "deko": ["vase", "amphorae", "column_doric_fallen", "statue_aphrodite_small"], "text": "»Bitte nicht vom Beckenrand springen.« Darunter hat jemand die Namen derer eingeritzt, die es trotzdem taten."},
	"bibliothek": {"n": "Verbotene Bibliothek", "wand": "mauer", "boden": "dielen", "rau": 0.0, "licht": Color(0.58, 0.6, 0.5), "g": ["skelett", "brand", "skelett"], "boss": "leerseite", "lohn": "schmuggler", "st": 29, "stoff": "essenz", "deko": ["crate_a", "vase", "skeleton_propped", "box"], "text": "»Ruhe bitte«, flüstert ein Schild. Es flüstert wirklich."},
	"verlies": {"n": "Das Verlies", "wand": "mauer", "boden": "pflaster", "rau": 0.0, "licht": Color(0.6, 0.5, 0.45), "g": ["skelett", "gauner", "skelett"], "boss": "kerkermeister", "lohn": "grafenbogen", "st": 30, "stoff": "silber", "deko": ["skeleton", "skeleton_propped", "barrel_a", "crate_a"], "text": "Alle Zellen sind abgeschlossen. Von innen."},
	"kristall": {"n": "Kristallhöhle", "wand": "fels", "boden": "dunkel", "rau": 0.4, "licht": Color(0.6, 0.52, 0.8), "g": ["golem", "golem", "skelett"], "boss": "kristall", "lohn": "glut", "st": 38, "stoff": "sturm", "deko": ["stone_pile", "vase", "skeleton", "handcart_1_broken"], "text": "Jeder Schritt klingt hier wie ein Glockenspiel. Es klingt auch, wenn du stehen bleibst."},
	"kathedrale": {"n": "Eiskathedrale", "wand": "mauer", "boden": "pflaster", "rau": 0.0, "licht": Color(0.64, 0.68, 0.88), "g": ["skelett", "golem", "skelett"], "boss": "winterpriester", "lohn": "sturmspeer", "st": 50, "stoff": "drache", "deko": ["column_doric_fallen", "skeleton_propped", "vase", "column_doric_fallen_b"], "text": "Die Messe hat vor dreihundert Jahren begonnen. Man wartet noch auf den Segen."}
}
var h: Haupt
var id: String
var th: Dictionary
var licht: Color
var fackeln := []
var offen := PackedByteArray()
var start: Vector3
var raeume := []
var fallen := []
var tor := []
var tor_n: Array[Node3D] = []
var riss := Vector2i(-1, -1)
var riss_n: MeshInstance3D
var rausch := FastNoiseLite.new()
var schluessel := false
var boss_da = null
var scheine: Array[Node3D] = []     # Lichtflecken der Fackeln
var sp := Sperre.new()      # Einrichtung als Hindernis, aus der sichtbaren Form
var saeulen := {}                   # Rasterzelle -> [[x, z, Radius]]
var ausl := []                      # einmalige Auslöser: {p, r, art}
var schatz := ""                    # Kennung der gesicherten Truhe
var schatz_t := -1.0
# Eigener Stil: Aufbau in KerkerStil/KerkerTeile, Gefahren in KerkerTuecke
var stil: KerkerStil = null
var tuecke: KerkerTuecke = null
var zelle := PackedInt32Array()     # Rasterzelle -> Raumnummer + 1, 0 = Gang
var nisch := {}                     # sichtbare, aber geschlossene Nischen: Zelle -> [Art, Richtung zur Öffnung]
var tiefe := {}                     # Becken und Rinnen: Zelle -> Tiefe
var _still := 0.0
var geheim := {}                    # Zellen des vermauerten Gangs (für den Aufbau)
var leucht := {}                    # Fackelort -> [Farbe, Stärke, Flackern]; leer: gewöhnliche Fackeln
var luft: CPUParticles3D = null
var _kup := {}                      # Zelle -> Raumkasten für die Kuppel

func _init(haupt: Haupt, k: String) -> void:
	h = haupt; id = k; th = THEMA[k]; licht = th.licht; offen.resize(N * N); rausch.frequency = 0.23; _bau()

func _o(i: int, j: int) -> bool: return i >= 0 and j >= 0 and i < N and j < N and offen[j * N + i] == 1
func _auf(i: int, j: int, w: int, t: int) -> void:
	for b in range(j, j + t): for a in range(i, i + w): offen[b * N + a] = 1
func welt(i: float, j: float) -> Vector3: return Vector3((i + 0.5) * C, Y, (j + 0.5) * C)
func boden(x: float, z: float) -> float:
	if tiefe.is_empty(): return Y
	var c := Vector2i(int(floor(x / C)), int(floor(z / C))); if not tiefe.has(c): return Y
	# am Rand eines Beckens fällt der Boden als Rampe ab
	var fx := x - c.x * C; var fz := z - c.y * C; var t := 9.0
	if not tiefe.has(c + Vector2i(-1, 0)): t = minf(t, fx)
	if not tiefe.has(c + Vector2i(1, 0)): t = minf(t, C - fx)
	if not tiefe.has(c + Vector2i(0, -1)): t = minf(t, fz)
	if not tiefe.has(c + Vector2i(0, 1)): t = minf(t, C - fz)
	for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]: if not tiefe.has(c + d): t = minf(t, Vector2(fx if d.x < 0 else C - fx, fz if d.y < 0 else C - fz).length())
	return Y - float(tiefe[c]) * smoothstep(0.0, 1.3, t)
# Raumhöhe je Zelle und die Wölbung der Decke darüber
func hoch(i: int, j: int) -> float: return 4.2 if stil == null or i < 0 or j < 0 or i >= N or j >= N or zelle[j * N + i] == 0 else float(stil.s.hr)
func decke(x: float, z: float, i: int, j: int) -> float:
	var n: int = zelle[j * N + i]; if n == 0 or stil.s.dk == 0.0: return 0.0
	if stil.s.decke == "gewoelbe": return float(stil.s.dk) * sqrt(maxf(0.0, minf(sin(PI * clampf(x / C - i, 0, 1)), sin(PI * clampf(z / C - j, 0, 1)))))
	var a: Array = _kup[n]; return float(stil.s.dk) * sqrt(maxf(0.0, sin(PI * clampf((x / C - a[0]) / a[2], 0, 1)) * sin(PI * clampf((z / C - a[1]) / a[3], 0, 1))))
func wand(p: Vector3) -> bool: return p.y > Y + (4.0 if stil == null else hoch(int(floor(p.x / C)), int(floor(p.z / C))) - 0.2) or not _o(int(floor(p.x / C)), int(floor(p.z / C)))
func schieb(p: Vector3, r: float) -> Vector3:
	r += 0.12
	var i := int(floor(p.x / C)); var j := int(floor(p.z / C))
	for b in range(j - 1, j + 2):
		for a in range(i - 1, i + 2):
			if saeulen.has(Vector2i(a, b)):
				for s in saeulen[Vector2i(a, b)]:
					var v := Vector2(p.x - s[0], p.z - s[1]); var m: float = s[2] + r; var e := v.length()
					if e > 0.0001 and e < m: p.x = s[0] + v.x / e * m; p.z = s[1] + v.y / e * m
			if _o(a, b): continue
			var qx := clampf(p.x, a * C, (a + 1) * C); var qz := clampf(p.z, b * C, (b + 1) * C); var d := Vector2(p.x - qx, p.z - qz); var l := d.length()
			if l > 0.0001 and l < r: p.x = qx + d.x / l * r; p.z = qz + d.y / l * r
	return p

func _bau() -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(id) + 5; var belegt := {}; var pos := Vector2i(0, r.randi_range(1, 2)); var pfad := [pos]; belegt[pos] = true
	while pfad.size() < 7:
		var o := []
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0)]: var q: Vector2i = pos + d; if q.x >= 0 and q.y >= 0 and q.x < 4 and q.y < 4 and not belegt.has(q): o.append(q)
		if o.is_empty(): belegt = {}; pos = Vector2i(0, r.randi_range(1, 2)); pfad = [pos]; belegt[pos] = true; continue
		pos = o[r.randi() % o.size()]; belegt[pos] = true; pfad.append(pos)
	var kanten := []
	for i in range(1, pfad.size()): kanten.append([pfad[i - 1], pfad[i]])
	var seite := []
	for q in pfad.slice(1, 6):
		for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var s: Vector2i = q + d
			if seite.size() < 3 and s.x >= 0 and s.y >= 0 and s.x < 4 and s.y < 4 and not belegt.has(s): belegt[s] = true; seite.append(s); kanten.append([q, s])
	var kasten := {}
	for q in pfad + seite:
		var gross: bool = q == pfad[6]; var w := 9 if gross else r.randi_range(5, 7); var t := 9 if gross else r.randi_range(5, 7); var a: int = 1 + q.x * 11 + (10 - w) / 2; var b: int = 1 + q.y * 11 + (10 - t) / 2; _auf(a, b, w, t); kasten[q] = [a, b, w, t]
	var tuer := []
	for k in kanten:
		var a: Vector2i = k[0]; var b: Vector2i = k[1]; var ca := Vector2i(1 + a.x * 11 + 4, 1 + a.y * 11 + 4); var cb := Vector2i(1 + b.x * 11 + 4, 1 + b.y * 11 + 4); var lo := ca.min(cb); var hi := ca.max(cb)
		var vor := offen.duplicate(); _auf(lo.x, lo.y, hi.x - lo.x + 2, hi.y - lo.y + 2); var neu := []
		for j in range(lo.y, hi.y + 2): for i in range(lo.x, hi.x + 2): if vor[j * N + i] == 0: neu.append(Vector2i(i, j))
		if k == kanten[5]: tuer = neu
		elif k[1] in seite and k[1] == seite[-1] and seite.size() > 1:
			riss = neu[0]
			for q in neu: offen[q.y * N + q.x] = 0
			var e := neu.duplicate(); riss_n = null; set_meta("rissw", e)
		else: for q in neu: if r.randf() < 0.2: fallen.append({"c": q, "t": r.randf() * 3.0})
	# Tor zum Endgegner: erste Reihe des Gangs
	var k5: Array = kanten[5]; var dx: bool = k5[0].x != k5[1].x; var mitte: Vector2i = tuer[tuer.size() / 2]
	for q in tuer: if (q.x == mitte.x if dx else q.y == mitte.y): tor.append(q)
	var schon: bool = id in S.d.kerker; var r2 := RandomNumberGenerator.new(); r2.seed = hash(id) + 99; var arten := _raumarten(pfad, seite, r2)
	if riss.x >= 0: for q in get_meta("rissw"): geheim[q] = 1
	stil = KerkerTeile.new(self); stil.grundriss(kasten, pfad, seite, arten, tuer, geheim.keys()); var ia := 0
	for q in pfad + seite: ia += 1; _kup[ia] = kasten[q]
	fallen = fallen.filter(func(f): return not tiefe.has(f.c)); stil.huelle()
	for q in tor:
		offen[q.y * N + q.x] = 0; var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.35, 4.2, C) if dx else Vector3(C, 4.2, 0.35); b.material = _mat("holz"); m.mesh = b; m.position = welt(q.x, q.y) + Vector3(0, 2.1, 0); add_child(m); tor_n.append(m)
		for i in 3: var g := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = b.size * Vector3(1.25, 0.06, 1.0) if dx else b.size * Vector3(1.0, 0.06, 1.25); var em := StandardMaterial3D.new(); em.albedo_color = Color(0.16, 0.15, 0.15); em.metallic = 0.7; em.roughness = 0.5; bb.material = em; g.mesh = bb; g.position.y = -1.4 + i * 1.4; m.add_child(g)
	if riss.x >= 0:
		var ew: Array = get_meta("rissw")
		for q in ew:
			var nb := 0
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if _o(q.x + d.x, q.y + d.y): nb += 1
			if nb > 0:
				var l: Node3D = h.u.leuchtpunkt(Color(0.5, 0.7, 1.0, 0.25), 1.6); l.position = welt(q.x, q.y) + Vector3(0, 1.4, 0); add_child(l); l.add_to_group("riss")
	var e0: Array = kasten[pfad[0]]; start = welt(e0[0] + e0[2] * 0.5 - 0.5, e0[1] + e0[3] * 0.5 - 0.5)
	h.ding({"p": start + Vector3(0, 0, 0), "art": "ausgang", "txt": "Zurück ans Tageslicht", "k": 1, "r": 2.2}); var al: Node3D = h.u.leuchtpunkt(Color(0.7, 0.85, 1.0, 0.8), 5.0); al.position = start + Vector3(0, 2.4, 0); add_child(al)
	start += Vector3(1.6, 0, 0)
	for q in pfad + seite:
		var k: Array = kasten[q]; raeume.append(k); var m := welt(k[0] + k[2] * 0.5 - 0.5, k[1] + k[3] * 0.5 - 0.5)
		for i in 3:
			var dn: String = th.deko[r.randi() % th.deko.size()]; var dp := Vector3((k[0] + (0.35 if r.randf() < 0.5 else k[2] - 0.35)) * C, Y, (k[1] + 0.6 + r.randf() * (k[3] - 1.2)) * C); var dr := r.randf() * TAU
			if _o(int(dp.x / C), int(dp.z / C)): _stell("dinge/" + dn, dp, dr).visibility_range_end = 50.0
		if q == pfad[6]:
			if not schon:
				boss_da = h.setze(th.boss if Wesen.ART.has(th.boss) else ALT.get(id, "graf"), m, true)
				if id == "hoehle": boss_da.setz_stufe(maxi(1, boss_da.stufe - 2)); boss_da.mhp *= 0.46; boss_da.hp = boss_da.mhp   # der erste Dungeon verzeiht noch
			h.ding({"p": m + Vector3(0, 0, -9), "art": "truhe", "id": id + "_boss", "txt": "Große Truhe öffnen", "gross": 1, "k": 1})
		elif q != pfad[0]:
			var anz := r.randi_range(1, 3) if q in pfad else 1
			if arten.has(q): _raum(arten[q], k, m, r2); if arten[q] == "knochen": anz = 1
			if id == "hoehle": anz = mini(anz, 2)
			for i in anz:
				var w = h.setze(th.g[r.randi() % th.g.size()], m + Vector3(r.randf_range(-4, 4), 0, r.randf_range(-4, 4)), true)
				if id == "hoehle": w.setz_stufe(maxi(1, w.stufe - 1)); w.mhp *= 0.85; w.hp = w.mhp
			if q in seite:
				var ge := 1 if riss.x >= 0 and q == seite[-1] else 0; var tr: Dictionary = h.ding({"p": m, "art": "truhe", "id": id + str(q), "txt": "Truhe öffnen", "key": 1 if q == seite[0] else 0, "geheim": ge, "k": 1})
				if ge == 1 and not tr.id in S.d.truhen: Riesenhoehle.summ(self, tr)   # man hört sie durch die Wand
	if seite.is_empty(): schluessel = true
	elif (id + str(seite[0])) in S.d.truhen: schluessel = true
	if schatz in S.d.truhen: set_meta("ruhe", 1)
	stil.einrichten(kasten, pfad, seite, arten, tuer)
	for f in fackeln: var s: Node3D = h.u.leuchtpunkt(Color(leucht[f][0], 0.55) if leucht.has(f) else Color(1, 0.55, 0.2, 0.9), 0.9); s.position = f; add_child(s); scheine.append(s)
	_schreckpunkte(pfad, kasten)
	for f in fallen:
		var m := MeshInstance3D.new(); var st := SurfaceTool.new(); var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.09; c.height = 1.1; c.radial_segments = 10; c.rings = 0
		for a in 5: for b in 5: st.append_from(c, 0, Transform3D(Basis(), Vector3(-1.1 + a * 0.55, 0, -1.1 + b * 0.55)))
		m.mesh = st.commit(); var em := StandardMaterial3D.new(); em.albedo_color = Color(0.35, 0.33, 0.32); em.metallic = 0.6; em.roughness = 0.45; m.material_override = em; m.position = welt(f.c.x, f.c.y) + Vector3(0, -0.62, 0); add_child(m); f["n"] = m; f["hit"] = false
	luft = stil.luft(); add_child(luft); luft.position = start + Vector3(0, 1.8, 0); tuecke = KerkerTuecke.new(self, kasten, pfad, arten, tuer)

# ── Besondere Räume ──
func _raumarten(pfad: Array, seite: Array, r: RandomNumberGenerator) -> Dictionary:
	# Säulenraum, Lager oder Knochengrube auf dem Hauptweg, Schatzkammer wenn möglich abseits
	var o := {}; var frei := pfad.slice(1, 6); var tot: bool = "skelett" in th.g; o[frei.pop_at(1 + r.randi() % 3)] = "saeulen"
	o[frei.pop_at(r.randi() % frei.size())] = "knochen" if tot else "schlaf"
	if th.boss == "alter" or r.randf() < 0.4: o[frei.pop_at(r.randi() % frei.size())] = "schlaf" if tot else "saeulen"
	if seite.size() > 2: o[seite[1]] = "schatz"
	else: o[frei[-1]] = "schatz"
	return o
func _stell(n: String, p: Vector3, rot := 0.0, s := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = h.u.modell(n); mi.position = p; mi.rotation.y = rot; mi.scale = Vector3.ONE * s; add_child(mi); _merk(mi, n); Sperre.an(sp, mi, boden(p.x, p.z)); return mi
func _saeule(p: Vector3, rad: float) -> void:
	var q := Vector2i(int(floor(p.x / C)), int(floor(p.z / C)))
	if not saeulen.has(q): saeulen[q] = []
	saeulen[q].append([p.x, p.z, rad])
func _raum(art: String, k: Array, m: Vector3, r: RandomNumberGenerator) -> void:
	match art:
		"saeulen": pass   # stellt KerkerStil
		"knochen":
			for i in 9: var a := i * 2.4; var l := 0.9 + 0.55 * sqrt(float(i)) * 1.6; _stell("dinge/" + ["skeleton", "skeleton_propped", "skeleton", "skeleton_propped"][i % 4], m + Vector3(cos(a) * l, 0.02, sin(a) * l), r.randf() * TAU, r.randf_range(0.9, 1.15))
			for i in 2: _stell("dinge/celt_sword_heap_01", m + Vector3(1.6 - i * 3.0, 0.5, 1.2), i * 1.0)
			ausl.append({"p": m, "r": 4.6, "art": "auf"})
		"schlaf":
			var feuer := Vector3(roundf(m.x / C) * C, Y, roundf(m.z / C) * C);   # auf einer Rasterecke, damit die Laufwege frei bleiben
			_stell("dinge/campfire", feuer, 0, 0.5); fackeln.append(feuer + Vector3(0, 0.8, 0)); _saeule(feuer, 0.45)
			for i in 4: var a := i * 1.45 + 0.3; _stell("dinge/sack_1", feuer + Vector3(cos(a), 0, sin(a)) * 2.4, -a + PI / 2, 1.25)
			_stell("dinge/table1_short", m + Vector3(-3.4, 0, -3.2), 0.5); _stell("dinge/barrel_a", m + Vector3(-4.3, 0, -3.6)); _stell("dinge/sword_rack", m + Vector3(3.6, 0, -3.8), 0.1)
			h.ding({"p": m + Vector3(3.6, 0, 3.2), "art": "truhe", "id": id + "_lager", "txt": "Kiste der Bande öffnen" if not "skelett" in th.g else "Vergessene Kiste öffnen", "k": 1})
		"schatz":
			_stell("dinge/treasure_persian_metal_small", m + Vector3(-3.2, 0, -2.6), 0.4); _stell("dinge/treasure_persian_metal_big", m + Vector3(3.0, 0, -3.0), 2.0, 0.8); _stell("dinge/vase", m + Vector3(-3.4, 0, 2.6), 0, 1.6)
			schatz = id + "_schatz"; var tp := m + Vector3(0, 0, -3.2); var c := Vector2i(int(floor(tp.x / C)), int(floor(tp.z / C))); h.ding({"p": tp, "art": "truhe", "id": schatz, "txt": "Funkelnde Truhe öffnen", "gold": 1, "k": 1})
			for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]: if _o(c.x + d.x, c.y + d.y): fallen.append({"c": c + d, "t": 0.9, "still": 1})
func _schreckpunkte(pfad: Array, kasten: Dictionary) -> void:
	var k: Array = kasten[pfad[3]]; ausl.append({"p": welt(k[0] + k[2] * 0.5 - 0.5, k[1] + k[3] * 0.5 - 0.5), "r": 3.6, "art": "dunkel"})
	var a: Vector2i = pfad[1]; var b: Vector2i = pfad[2]; var g := Vector3((1 + (a.x + b.x) * 5.5 + 5) * C, Y, (1 + (a.y + b.y) * 5.5 + 5) * C); ausl.append({"p": g, "r": 2.6, "art": "wand"})
func lohn() -> void:
	# große Truhe: neue Waffe oder, wenn schon vorhanden, eine Stufe besser
	var w: String = th.lohn
	var st := int(th.get("st", 1)) + 2
	if not S.hat_einzig(w): S.gib_einzig(w, st); S.sag("%s gefunden!" % Rpg.EINZIG[w].n, "gross")
	else: S.gib_item(Rpg.zufall(st, S.att.glueck, 2, 1))
	if not S.finde_relikt(st): S.gib_item(Rpg.zufall(st, S.att.glueck, 1))
	S.nimm("rune" if st > 14 else "silber", 1); S.nimm(th.get("stoff", "glut"), 2)
	Ton.spiel("level")

func _mat(t: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if t == "holz": m.albedo_color = Color(0.20, 0.13, 0.08); m.roughness = 0.9; return m
	m.albedo_texture = load("res://assets/boden/" + t + ".webp"); m.normal_enabled = true; m.normal_texture = load("res://assets/boden/" + t + "_n.webp"); m.roughness = 0.88; m.albedo_color = Color(1, 0.97, 0.94) * (1.35 if t == "mauer" else 1.0); m.uv1_scale = Vector3(0.28, 0.28, 0.28); m.normal_scale = 1.4
	# Mauer und Dielen stammen aus Material Maker und bringen Rauheit und Verdeckung mit
	if ResourceLoader.exists("res://assets/boden/" + t + "_orm.webp"): var o: Texture2D = load("res://assets/boden/" + t + "_orm.webp"); m.roughness = 1.0; m.roughness_texture = o; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.ao_enabled = true; m.ao_texture = o; m.ao_light_affect = 0.4
	return m
func _v(p: Vector3) -> Vector3:
	var r: float = th.rau; if r == 0.0: return p
	var hh := clampf((p.y - Y) / 1.0, 0.0, 1.0); return p + Vector3(rausch.get_noise_3dv(p), rausch.get_noise_3d(p.z, p.x + 40, p.y) * 0.8, rausch.get_noise_3d(p.y + 90, p.z, p.x)) * r * 2.0 * hh

# Zerbrechlicher Zierrat: Knochen, Fässer, Vasen
func schlag_an(q: Vector3, r: float, n: float, _viele := false, vom_held := true) -> bool:
	var traf := false
	for c in get_children():
		if not c.has_meta("bruch") or c.is_queued_for_deletion(): continue
		var a: Array = Zerstoer.KLEIN[c.get_meta("bruch")]; var g: Vector3 = c.mesh.get_aabb().size * c.scale.x; if Vector2(c.global_position.x - q.x, c.global_position.z - q.z).length() > r + minf(1.2, maxf(g.x, g.z) * 0.4): continue
		traf = true; var w: float = float(c.get_meta("wund", 0.0)) + n; c.set_meta("wund", w); h.zerst._klang(a[0], c.global_position, 0.7); h.fx("splitter" if a[0] == "holz" else "staub", c.global_position + Vector3(0, 0.5, 0)); if w < float(a[1]): continue
		h.zerst.zerfall("dinge/" + c.get_meta("bruch"), c.global_transform, q, a[0], 2.4); if vom_held: h.zerst._beute(String(a[3]) if a[3] != "grab" else "", c.global_position)
		for l in saeulen.values(): for s in l.duplicate(): if Vector2(s[0] - c.position.x, s[1] - c.position.z).length() < 0.3: l.erase(s)
		c.queue_free()
	return traf
func _merk(m: MeshInstance3D, n: String) -> void: if Zerstoer.KLEIN.has(n.get_file()): m.set_meta("bruch", n.get_file())
func hieb(p: Vector3) -> void:
	if tuecke: tuecke.hieb(p)
	if riss.x < 0: return
	for q in get_meta("rissw"):
		if p.distance_to(welt(q.x, q.y)) < 3.6:
			for e in get_meta("rissw"): offen[e.y * N + e.x] = 1
			riss = Vector2i(-1, -1); for n in get_tree().get_nodes_in_group("riss"): n.queue_free()
			Ton.spiel("boom"); h.fx("staub", p); h.held.wackel = 0.8; S.sag("Ein verborgener Raum!", "gross"); return
func oeffne() -> bool:
	if not schluessel: return false
	for q in tor: offen[q.y * N + q.x] = 1
	for n in tor_n: n.queue_free()
	tor = []; tor_n = []; Ton.spiel("tuer"); return true
func schritt(dt: float) -> void:
	var p: Vector3 = h.held.position; if luft: luft.position = p + Vector3(0, 1.8, 0)
	_still += dt; if _still > 1.0: _still = 0.0; Riesenhoehle.still(self)
	if tuecke: tuecke.schritt(dt); p = h.held.position
	for x in ausl:
		if p.distance_to(x.p) < x.r:
			ausl.erase(x)
			if x.art == "auf":
				for i in 2: var w := h.setze("skelett", x.p + Vector3(1.8 - i * 3.6, 0, -1.2), true); w.st = "jagd"; w.zorn = 16.0; w.cd = 1.6; h.fx("staub", w.position + Vector3(0, 0.6, 0))
				Ton.bei("klirr", x.p, 1.0, -0.3); S.sag("Der Haufen sortiert sich.")
			else: Fundorte.schreck(h, self, x.art, x.p + (Vector3.ZERO if x.art == "dunkel" else (x.p - p).normalized() * 1.4))
			break
	if schatz != "" and schatz in S.d.truhen and schatz_t < 0.0 and not has_meta("ruhe"): schatz_t = 11.0; Ton.spiel("klirr", 0.8, -0.4); S.sag("Klick. Das war nicht die Truhe.", "boese")
	if schatz_t > 0.0: schatz_t -= dt; if schatz_t <= 0.0: set_meta("ruhe", 1); schatz_t = -1.0
	for q in tor:
		if p.distance_to(welt(q.x, q.y)) < 3.2:
			if oeffne(): S.sag("Der Schlüssel passt. Das Tor geht auf.")
			elif not has_meta("sag"): set_meta("sag", 1); S.sag("Verschlossen. Irgendwo hier liegt ein Schlüssel.")
			return
	for f in fallen:
		if f.has("still") and schatz_t <= 0.0: f.n.position.y = move_toward(f.n.position.y, Y - 1.2, dt); continue
		f.t = fmod(f.t + dt, 3.4); var a: float = smoothstep(1.9, 2.0, f.t) - smoothstep(2.9, 3.3, f.t); var klein := 0.10 if f.t > 1.3 and f.t < 1.9 else 0.0; f.n.position.y = Y - 0.62 + a * 1.1 + klein
		if a > 0.7:
			if not f.hit and p.distance_to(welt(f.c.x, f.c.y)) < 1.5: f.hit = true; h.held.schaden(14.0, p); Ton.spiel("klirr")
		else: f.hit = false

# Musik: Gruftchor bei den Toten, sonst das schleichende Stück
func musikstueck() -> String: return "V" if id in Vorbei.DUNGEON else "G"
func tritt(_p: Vector3) -> String: return _boden_art()
func _boden_art() -> String:
	return {"dielen": "holz", "pflaster": "stein", "dunkel": "stein", "asche": "kies", "wald": "erde", "erde": "erde", "matsch": "erde", "sand": "erde", "wiese": "gras", "schnee": "schnee"}.get(th.get("boden", ""), "stein")
