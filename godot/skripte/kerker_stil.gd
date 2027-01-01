class_name KerkerStil extends RefCounted
# Eigener Stil je Dungeon: Grundriss, Wände, Decke, Licht, Bauteile, Luft. Alles Feste landet je Raum in einem Netz (Moebel-Atlas).
# form: hoehle halle rund regal kanal; hr Raumhöhe; dk Wölbung (kuppel/gewoelbe); w/b: Bodenbild (Text) oder Kachel des Innenatlas (Zahl)
# lampe [Art, Lichtfarbe, Stärke, Flackern]; nebel [Farbe, Dichte]; um: Umgebungslicht; wand/oben/streu: [Bauteil, Anteil je Fläche]
const FEUER := [Color(1.0, 0.27, 0.04), Color(0.9, 0.62, 0.20)]
const BLAUFEUER := [Color(0.10, 0.45, 1.0), Color(0.55, 0.85, 0.95)]
const GRUENFEUER := [Color(0.12, 0.85, 0.35), Color(0.7, 0.95, 0.55)]
const STIL := {
	"hoehle": {"form": "hoehle", "hr": 5.0, "decke": "kuppel", "dk": 1.0, "wf": Color(1.02, 0.94, 0.86), "wf2": Color(0.80, 0.64, 0.48), "bf": Color(1.0, 0.94, 0.86), "bf2": Color(0.66, 0.56, 0.46), "lampe": ["fackel", Color(1.0, 0.68, 0.36), 9.8, 1.0], "nebel": [Color(0.10, 0.07, 0.05), 0.016], "um": 0.99, "bogen": "holzbogen", "saeule": "tropfsaeule", "wand": [["beute", 0.16], ["steckbrief", 0.10], ["fels", 0.22]], "oben": [["zapfen", 0.30], ["leine", 0.06]], "streu": [["steine", 0.5], ["kiste", 0.10]], "prunk": "raeuberthron", "teil": "staub", "tuecke": "alarm"},
	"keller": {"form": "halle", "hr": 4.6, "decke": "gewoelbe", "dk": 1.2, "w": 11, "wf": Color(0.84, 0.74, 0.66), "wf2": Color(0.60, 0.62, 0.50), "b": 0, "bf": Color(0.80, 0.70, 0.60), "bf2": Color(0.60, 0.50, 0.42), "lampe": ["laterne", Color(1.0, 0.80, 0.44), 9.1, 0.4], "nebel": [Color(0.09, 0.07, 0.04), 0.015], "um": 0.96, "bogen": "ziegelbogen", "saeule": "ziegelpfeiler", "wand": [["fassregal", 0.42], ["flaschen", 0.20], ["preisliste", 0.05]], "oben": [["schinken", 0.12]], "streu": [["kiste", 0.16], ["krug", 0.12]], "nische": [["n_faesser", 0.10]], "prunk": "riesenfass", "teil": "staub", "tuecke": "rollfass"},
	"wolfsbau": {"form": "hoehle", "hr": 4.6, "decke": "kuppel", "dk": 0.8, "wf": Color(1.0, 0.84, 0.66), "wf2": Color(0.62, 0.50, 0.36), "bf": Color(1.0, 0.90, 0.78), "bf2": Color(0.70, 0.60, 0.48), "lampe": ["mondloch", Color(0.66, 0.80, 1.0), 12.2, 0.0], "nebel": [Color(0.06, 0.08, 0.12), 0.017], "um": 1.48, "bogen": "wurzelbogen", "saeule": "wurzelstamm", "wand": [["wurzeln", 0.34], ["kratzer", 0.22]], "oben": [["wurzelh", 0.42]], "streu": [["knochen", 0.30], ["laub", 0.5], ["steine", 0.2]], "prunk": "grossmutterbett", "teil": "staub", "tuecke": "knacken"},
	"suhle": {"form": "hoehle", "hr": 4.8, "decke": "kuppel", "dk": 1.2, "wf": Color(0.92, 0.84, 0.62), "wf2": Color(0.56, 0.66, 0.34), "bf": Color(0.86, 0.76, 0.58), "bf2": Color(0.56, 0.54, 0.34), "lampe": ["irrlicht", Color(0.78, 0.95, 0.40), 11.0, 0.3], "nebel": [Color(0.09, 0.11, 0.05), 0.021], "um": 1.53, "bogen": "hauerbogen", "saeule": "wurzelstamm", "becken": ["schlamm", 0.42], "wand": [["schilf", 0.36], ["wurzeln", 0.22]], "oben": [["wurzelh", 0.22]], "streu": [["schilfb", 0.20], ["steine", 0.25], ["knochen", 0.10]], "prunk": "hauerthron", "teil": "muecken", "tuecke": "blasen"},
	"baerenhoehle": {"form": "hoehle", "hr": 6.0, "decke": "kuppel", "dk": 1.8, "wf": Color(1.10, 1.0, 0.86), "wf2": Color(0.86, 0.70, 0.46), "bf": Color(1.0, 0.92, 0.80), "bf2": Color(0.78, 0.62, 0.42), "lampe": ["glutschale", Color(1.0, 0.60, 0.26), 10.4, 0.7], "nebel": [Color(0.11, 0.07, 0.04), 0.014], "um": 1.06, "bogen": "felsbogen", "saeule": "tropfsaeule", "wand": [["malerei", 0.36], ["fels", 0.26]], "oben": [["zapfen", 0.25]], "streu": [["knochen", 0.16], ["felle", 0.16], ["steine", 0.4]], "prunk": "baerenaltar", "teil": "staub", "tuecke": "fangeisen"},
	"grab": {"form": "rund", "hr": 5.0, "decke": "kuppel", "dk": 1.4, "wf": Color(0.98, 0.96, 0.70), "wf2": Color(0.52, 0.74, 0.36), "bf": Color(0.96, 0.92, 0.78), "bf2": Color(0.52, 0.66, 0.38), "lampe": ["leuchtbluete", Color(1.0, 0.62, 0.72), 11.4, 0.15], "nebel": [Color(0.05, 0.09, 0.05), 0.018], "um": 1.57, "bogen": "wurzelbogen", "saeule": "wurzelstamm", "wand": [["wurzeln", 0.46], ["namensstein", 0.12]], "oben": [["wurzelh", 0.55]], "streu": [["blumen", 0.34], ["steine", 0.2]], "prunk": "wurzelthron", "teil": "pollen", "tuecke": "wurzelgriff"},
	"stock": {"form": "rund", "hr": 5.2, "decke": "kuppel", "dk": 1.6, "wf": Color(1.35, 1.0, 0.46), "wf2": Color(1.05, 0.62, 0.20), "bf": Color(1.25, 0.96, 0.56), "bf2": Color(0.95, 0.60, 0.24), "lampe": ["honigwabe", Color(1.0, 0.70, 0.20), 10.4, 0.1], "nebel": [Color(0.15, 0.09, 0.02), 0.018], "um": 1.15, "bogen": "wachsbogen", "saeule": "wachssaeule", "wand": [["waben", 0.62]], "oben": [["honigtropf", 0.45]], "streu": [["pfropfen", 0.18]], "prunk": "koeniginwabe", "teil": "bienen", "tuecke": "honig"},
	"glashaus": {"form": "halle", "hr": 6.4, "decke": "gewoelbe", "dk": 0.5, "w": 2, "wf": Color(0.86, 0.96, 0.88), "wf2": Color(0.56, 0.74, 0.46), "bf": Color(0.95, 1.0, 0.86), "bf2": Color(0.72, 0.80, 0.56), "lampe": ["tageslicht", Color(0.86, 1.0, 0.76), 8.5, 0.0], "nebel": [Color(0.12, 0.17, 0.11), 0.014], "um": 1.52, "bogen": "eisenbogen", "saeule": "eisensaeule", "wand": [["glasfeld", 0.86]], "oben": [["ampel", 0.28]], "streu": [["beet", 0.12], ["blumen", 0.32], ["farne", 0.26]], "nische": [["n_beet", 0.10]], "prunk": "springbrunnen", "teil": "pollen", "tuecke": "giftwolke"},
	"pilz": {"form": "hoehle", "hr": 5.6, "decke": "kuppel", "dk": 1.6, "wf": Color(0.78, 0.76, 0.96), "wf2": Color(0.40, 0.62, 0.70), "bf": Color(0.82, 0.78, 0.92), "bf2": Color(0.40, 0.60, 0.62), "lampe": ["leuchtpilz", Color(0.32, 0.95, 0.90), 9.8, 0.1], "nebel": [Color(0.04, 0.08, 0.13), 0.018], "um": 1.18, "bogen": "pilzbogen", "saeule": "riesenpilz", "wand": [["porlinge", 0.55]], "oben": [["leuchtfaeden", 0.42]], "streu": [["pilzchen", 0.60], ["steine", 0.15]], "prunk": "sporenthron", "teil": "sporen", "tuecke": "stinkmorchel"},
	"bad": {"form": "kanal", "hr": 6.2, "decke": "gewoelbe", "dk": 1.4, "w": 4, "wf": Color(0.96, 1.0, 0.98), "wf2": Color(0.50, 0.76, 0.68), "b": 5, "bf": Color(1.05, 1.12, 1.10), "bf2": Color(0.55, 0.80, 0.74), "lampe": ["wasserlicht", Color(0.40, 0.90, 0.95), 9.1, 0.25], "nebel": [Color(0.05, 0.12, 0.13), 0.017], "um": 1.22, "bogen": "steinbogen", "saeule": "marmorsaeule", "becken": ["wasser", 0.75], "wand": [["mosaik", 0.46], ["wasserspeier", 0.14]], "oben": [], "streu": [["krug", 0.10], ["muscheln", 0.12]], "prunk": "nixenbecken", "teil": "tropfen", "tuecke": "stroemung"},
	"krypta": {"form": "halle", "hr": 5.6, "decke": "gewoelbe", "dk": 1.5, "wf": Color(1.0, 1.02, 1.12), "wf2": Color(0.70, 0.74, 0.86), "bf": Color(0.95, 0.97, 1.08), "bf2": Color(0.62, 0.66, 0.76), "lampe": ["blaufeuer", Color(0.42, 0.68, 1.0), 9.8, 0.7], "nebel": [Color(0.05, 0.07, 0.13), 0.017], "um": 1.12, "flamme": BLAUFEUER, "bogen": "steinbogen", "saeule": "gotiksaeule", "wand": [["grabplatte", 0.36], ["trauerbanner", 0.14]], "oben": [], "streu": [["kerzenrest", 0.10]], "nische": [["n_sarg", 0.20]], "prunk": "grafengruft", "teil": "staub", "tuecke": "pendel"},
	"beinhaus": {"form": "halle", "hr": 4.6, "decke": "gewoelbe", "dk": 1.0, "wf": Color(1.15, 1.08, 0.92), "wf2": Color(0.86, 0.78, 0.62), "b": 5, "bf": Color(0.98, 0.92, 0.80), "bf2": Color(0.70, 0.64, 0.54), "lampe": ["kerzen", Color(1.0, 0.80, 0.50), 9.1, 0.5], "nebel": [Color(0.09, 0.08, 0.06), 0.016], "um": 1.06, "bogen": "knochenbogen", "saeule": "knochensaeule", "wand": [["schaedelwand", 0.26], ["knochenfach", 0.26]], "oben": [["knochenkette", 0.10]], "streu": [["knochen", 0.22]], "prunk": "knochenaltar", "teil": "staub", "tuecke": "haende"},
	"bibliothek": {"form": "regal", "hr": 6.4, "decke": "gewoelbe", "dk": 0.6, "w": 4, "wf": Color(0.86, 0.78, 0.70), "wf2": Color(0.66, 0.58, 0.54), "b": 0, "bf": Color(0.86, 0.70, 0.58), "bf2": Color(0.66, 0.52, 0.44), "lampe": ["leselampe", Color(0.62, 1.0, 0.66), 8.8, 0.2], "nebel": [Color(0.08, 0.09, 0.06), 0.013], "um": 1.12, "bogen": "holzbogen", "saeule": "buecherturm", "wand": [["regalwand", 0.82]], "oben": [["schwebebuch", 0.24]], "streu": [["buecher", 0.32], ["pult", 0.04]], "prunk": "lesepult", "teil": "seiten", "tuecke": "bissbuch"},
	"verlies": {"form": "halle", "hr": 4.4, "decke": "flach", "dk": 0.0, "w": 3, "wf": Color(0.80, 0.78, 0.74), "wf2": Color(0.52, 0.58, 0.48), "b": 5, "bf": Color(0.82, 0.80, 0.76), "bf2": Color(0.56, 0.58, 0.50), "lampe": ["fackel", Color(1.0, 0.50, 0.24), 13.0, 1.0], "nebel": [Color(0.09, 0.06, 0.04), 0.017], "um": 1.30, "bogen": "fallgitter", "saeule": "pfeiler", "wand": [["ketten", 0.26], ["strichliste", 0.14]], "oben": [["ketteh", 0.14]], "streu": [["strohb", 0.22], ["kugel", 0.08]], "nische": [["n_zelle", 0.5]], "prunk": "richtstuhl", "teil": "staub", "tuecke": "pfeilplatte"},
	"mine": {"form": "hoehle", "hr": 4.8, "decke": "kuppel", "dk": 0.7, "wf": Color(1.25, 1.12, 1.0), "wf2": Color(0.96, 0.72, 0.50), "bf": Color(1.0, 0.90, 0.80), "bf2": Color(0.78, 0.62, 0.50), "lampe": ["grubenlampe", Color(1.0, 0.86, 0.50), 9.8, 0.3], "nebel": [Color(0.09, 0.07, 0.05), 0.018], "um": 0.96, "bogen": "stollen", "saeule": "stempel", "wand": [["erzader", 0.40], ["spitzhacke", 0.10]], "oben": [["balkenh", 0.0]], "streu": [["steine", 0.5], ["erzbrocken", 0.16]], "schiene": 1, "prunk": "bohrturm", "teil": "staub", "tuecke": "steinschlag"},
	"schmelze": {"form": "halle", "hr": 6.6, "decke": "flach", "dk": 0.0, "w": 11, "wf": Color(0.95, 0.80, 0.72), "wf2": Color(0.66, 0.58, 0.56), "b": 9, "bf": Color(1.0, 0.90, 0.84), "bf2": Color(0.74, 0.68, 0.66), "lampe": ["ofenglut", Color(1.0, 0.52, 0.22), 17.0, 0.5], "nebel": [Color(0.17, 0.06, 0.02), 0.017], "um": 1.90, "bogen": "eisentor", "saeule": "schlot", "wand": [["rohre", 0.42], ["esse", 0.14]], "oben": [["ketteh", 0.26]], "streu": [["schlacke", 0.30]], "nische": [["n_lava", 0.26]], "prunk": "hochofen", "teil": "funken", "tuecke": "feuerstoss"},
	"kristall": {"form": "rund", "hr": 6.4, "decke": "kuppel", "dk": 2.0, "wf": Color(0.92, 0.80, 1.18), "wf2": Color(0.56, 0.58, 1.05), "bf": Color(0.86, 0.80, 1.05), "bf2": Color(0.58, 0.58, 0.92), "lampe": ["kristall", Color(0.86, 0.50, 1.0), 10.4, 0.1], "nebel": [Color(0.09, 0.05, 0.15), 0.014], "um": 1.25, "bogen": "kristallbogen", "saeule": "kristallsaeule", "wand": [["drusen", 0.50]], "oben": [["kristallh", 0.40]], "streu": [["splitter", 0.40], ["steine", 0.1]], "prunk": "kristallherz", "teil": "glitzer", "tuecke": "klang"},
	"eisgruft": {"form": "hoehle", "hr": 5.2, "decke": "kuppel", "dk": 1.2, "wf": Color(0.94, 1.0, 1.05), "wf2": Color(0.66, 0.84, 1.0), "bf": Color(0.80, 0.88, 1.0), "bf2": Color(0.60, 0.76, 0.96), "lampe": ["eisglut", Color(0.46, 0.82, 1.0), 9.1, 0.05], "nebel": [Color(0.08, 0.14, 0.21), 0.017], "um": 1.18, "bogen": "eisbogen", "saeule": "eissaeule", "wand": [["eingefroren", 0.30], ["eiszapfwand", 0.30]], "oben": [["eiszapf", 0.62]], "streu": [["eisbrocken", 0.32]], "prunk": "eissarg", "teil": "schnee", "tuecke": "eiszapfen"},
	"thron": {"form": "halle", "hr": 7.0, "decke": "gewoelbe", "dk": 1.4, "wf": Color(0.84, 0.95, 1.18), "wf2": Color(0.98, 1.12, 1.30), "bf": Color(0.78, 0.88, 1.08), "bf2": Color(1.0, 1.1, 1.25), "lampe": ["eisleuchter", Color(0.62, 0.78, 1.0), 9.8, 0.15], "nebel": [Color(0.07, 0.10, 0.18), 0.014], "um": 1.18, "flamme": BLAUFEUER, "bogen": "steinbogen", "saeule": "marmorsaeule", "wand": [["reifbanner", 0.34], ["gast", 0.22]], "oben": [["eiszapf", 0.16]], "streu": [["eisbrocken", 0.10]], "teppich": Color(0.24, 0.36, 0.72), "prunk": "frostthron", "teil": "schnee", "tuecke": "kaltstoss"},
	"kathedrale": {"form": "halle", "hr": 8.2, "decke": "gewoelbe", "dk": 2.4, "w": "eis", "wf": Color(0.92, 0.94, 1.0), "wf2": Color(0.72, 0.76, 1.0), "b": 5, "bf": Color(0.98, 1.06, 1.22), "bf2": Color(0.76, 0.88, 1.10), "lampe": ["buntglas", Color(1.0, 0.62, 0.86), 10.4, 0.0], "nebel": [Color(0.12, 0.11, 0.21), 0.012], "um": 1.28, "bogen": "spitzbogen", "saeule": "gotiksaeule", "wand": [["buntfenster", 0.42], ["heiliger", 0.16]], "oben": [["eiszapf", 0.10]], "streu": [["bank", 0.16]], "prunk": "eisorgel", "teil": "schnee", "tuecke": "winterhauch"}
}
var k: Kerker
var s: Dictionary
var r := RandomNumberGenerator.new()
var teile := {}              # Raumnummer (0 = Gänge je Viertel) -> Moebel
var m: Moebel                # Netz, in das gerade gebaut wird
var strahl := []             # Lichtbahnen und Höfe: [a, b, c, d, Farbe] oder [Ort, Breite, Farbe]
var fl := []
static var _mr: ShaderMaterial
static var _mt := {}

func _init(kerker: Kerker) -> void: k = kerker; s = STIL[k.id]; r.seed = hash(k.id) + 7

# ── Grundriss ──
const N := Kerker.N
const C := Kerker.C
const R4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
# Alle offenen Nachbarn (auch schräg) liegen auf derselben Seite: hier darf ausgebuchtet werden, ohne etwas zu verbinden
func einseitig(c: Vector2i, tabu: Dictionary):
	if c.x < 1 or c.y < 1 or c.x > N - 2 or c.y > N - 2 or k._o(c.x, c.y) or tabu.has(c) or k.nisch.has(c): return null
	var o = null
	for d in R4:
		if not k._o(c.x + d.x, c.y + d.y): continue
		if o != null: return null
		o = d
	if o == null: return null
	for y in range(-1, 2): for x in range(-1, 2): var q := c + Vector2i(x, y); if (k._o(q.x, q.y) and x * o.x + y * o.y != 1) or k.nisch.has(q) or tabu.has(q): return null
	return o
func grundriss(kasten: Dictionary, pfad: Array, seite: Array, arten: Dictionary, tuer: Array, geheim: Array) -> void:
	k.zelle.resize(N * N); var alle := pfad + seite; var nah := {}; var hart := {}
	for c in tuer + geheim: hart[c] = 1; for y in range(-2, 3): for x in range(-2, 3): nah[c + Vector2i(x, y)] = 1
	for i in alle.size(): var a: Array = kasten[alle[i]]; for y in range(a[1], a[1] + a[3]): for x in range(a[0], a[0] + a[2]): k.zelle[y * N + x] = i + 1
	for i in alle.size():
		var q: Vector2i = alle[i]; var a: Array = kasten[q]; var gross := i == 6; var weg := [Vector2i(0, 0)]
		match s.form:
			"hoehle": weg = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)] if gross else [Vector2i(0, 0)]
			"rund": weg = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)] + ([Vector2i(2, 0), Vector2i(0, 2), Vector2i(1, 1)] if gross else [])
			"regal": weg = [Vector2i(1, 1)]
			"kanal": weg = [Vector2i(0, 0)] if gross or i % 2 == 0 else []
			_: weg = []
		for e in 4: for w in weg:
			var x: int = w.x if e & 1 == 0 else a[2] - 1 - w.x; var y: int = w.y if e & 2 == 0 else a[3] - 1 - w.y; var c := Vector2i(a[0] + x, a[1] + y); var g := c - Vector2i(1, 1) - q * 11
			if g.x in [4, 5] or g.y in [4, 5] or (g.x in [3, 6] and g.y in [3, 6]): continue
			if s.form == "hoehle" and w != Vector2i.ZERO and r.randf() < 0.4: continue
			if s.form != "regal" and w != Vector2i.ZERO and a[2 if w.x > 0 else 3] < 7: continue
			k.offen[c.y * N + c.x] = 0
	if s.form == "hoehle":
		# Gänge und Höhlen buchten unregelmäßig aus
		var l := []; for y in range(1, N - 1): for x in range(1, N - 1): l.append(Vector2i(x, y))
		for c in l: if r.randf() < 0.20 and einseitig(c, nah) != null: k.offen[c.y * N + c.x] = 1; k.zelle[c.y * N + c.x] = 0
	for n in s.get("nische", []):
		for y in range(1, N - 1): for x in range(1, N - 1):
			var c := Vector2i(x, y); var o = einseitig(c, hart); if o != null and r.randf() < n[1]: k.nisch[c] = [n[0], o]; k.zelle[y * N + x] = k.zelle[(y + o.y) * N + x + o.x]
	if s.has("becken"):
		for i in range(1, 6):
			if arten.get(pfad[i], "") in ["schatz", "schlaf", "knochen"] or r.randf() > s.becken[1] + 0.25: continue
			var a: Array = kasten[pfad[i]]
			for y in range(a[1] + 1, a[1] + a[3] - 1): for x in range(a[0] + 1, a[0] + a[2] - 1):
				var ok := true
				for d in [-1, 0, 1]: for e in [-1, 0, 1]: ok = ok and k._o(x + d, y + e)
				if ok: k.tiefe[Vector2i(x, y)] = 0.62
		if s.form == "kanal":
			for y in N: for x in N:
				var c := Vector2i(x, y); if not k._o(x, y) or k.zelle[y * N + x] > 0 or nah.has(c): continue
				var g := Vector2i((x - 1) % 11, (y - 1) % 11); if (g.y == 5 and not g.x in [4, 5]) or (g.x == 5 and not g.y in [4, 5]): k.tiefe[c] = 0.55

# ── Wände, Boden, Decke ──
class Feld:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var x := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	func netz(rau: bool, tang: bool) -> Mesh:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = x; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
		var st := SurfaceTool.new(); st.create_from_arrays(a); if rau: st.generate_normals()
		if tang: st.generate_tangents()
		return st.commit()
func _zu(i: int, j: int) -> bool: return not k._o(i, j) and not k.nisch.has(Vector2i(i, j)) and not k.geheim.has(Vector2i(i, j))
func _ton(p: Vector3, a: Color, b: Color, ao: float) -> Color:
	var t := smoothstep(-0.18, 0.30, k.rausch.get_noise_3d(p.x * 0.55 + 300, p.y * 0.8, p.z * 0.55)); var c := a.lerp(b, t); return Color(c.r, c.g, c.b, ao)
# Gitterfläche von o über a und b; no zeigt in den Raum
func _flaeche(f: Feld, o: Vector3, a: Vector3, b: Vector3, na: int, hb: Array, no: Vector3, art: int, bild, fa: Color, fb: Color, ao: Callable, form := Callable()) -> void:
	var z := f.v.size(); var g := na + 1; var ms: float = 0.28 if bild is String else 1.0 / Moebel.MASS[bild]; var at: bool = not bild is String
	for t in hb: for i in g:
		var p: Vector3 = o + a * (float(i) / na) + b * float(t); if form.is_valid(): p = form.call(p)
		var ao_: float = ao.call(p, float(i) / na, t); var q: Vector3 = k._v(p); f.v.append(q); f.n.append(no)
		f.u.append(Vector2(p.x, p.z) * ms if art == 0 else Vector2(p.x + p.z, -p.y) * ms); f.x.append(Vector2(0.0 if not at else float(bild), 0.0)); var c := _ton(p, fa, fb, ao_)
		if at: f.c.append(Color(sqrt(c.r * 0.72), sqrt(c.g * 0.72), sqrt(c.b * 0.72), ao_))
		else: f.c.append(Color(c.r * ao_, c.g * ao_, c.b * ao_, 1.0))
	var dre := b.cross(a).dot(no) > 0.0
	for j in hb.size() - 1: for i in na:
		var q0 := z + j * g + i; var l := [q0, q0 + 1, q0 + g + 1, q0, q0 + g + 1, q0 + g] if dre else [q0, q0 + g + 1, q0 + 1, q0, q0 + g, q0 + g + 1]; f.ix.append_array(l)
func huelle() -> void:
	var fw := Feld.new(); var fb := Feld.new(); var bw = s.get("w", k.th.wand); var bb = s.get("b", k.th.boden); var rau: bool = k.th.rau > 0.0; var Y := Kerker.Y; var gew: bool = s.decke == "gewoelbe"
	var geh := {}; var kein := Callable()
	for j in N: for i in N:
		var c := Vector2i(i, j); if _zu(i, j): continue
		var o := Vector3(i * C, Y, j * C); var H := k.hoch(i, j); var ge: bool = k.geheim.has(c)
		var frei := func(x: int, y: int) -> bool: return not _zu(i + x, j + y)
		var bao := func(_p: Vector3, u: float, w: float) -> float:
			var a := 1.0
			if u < 0.01 and not frei.call(-1, 0) or u > 0.99 and not frei.call(1, 0) or w < 0.01 and not frei.call(0, -1) or w > 0.99 and not frei.call(0, 1): a = 0.55
			elif (u < 0.01 or u > 0.99) and (w < 0.01 or w > 0.99) and not frei.call(-1 if u < 0.01 else 1, -1 if w < 0.01 else 1): a = 0.65
			return a
		var tf: bool = k.tiefe.has(c); var n := 6 if tf else 2; var hb := []; for z in n + 1: hb.append(float(z) / n)
		_flaeche(fb, o, Vector3(C, 0, 0), Vector3(0, 0, C), n, hb, Vector3.UP, 0, bb, s.bf, s.bf2, bao, (func(p: Vector3) -> Vector3: p.y = k.boden(clampf(p.x, i * C + 0.001, (i + 1) * C - 0.001), clampf(p.z, j * C + 0.001, (j + 1) * C - 0.001)); return p) if tf else kein)
		# Decke mit Wölbung
		var dn := 4 if gew and k.zelle[j * N + i] > 0 else 2; hb = []; for z in dn + 1: hb.append(float(z) / dn)
		_flaeche(fw, o + Vector3(0, H, 0), Vector3(C, 0, 0), Vector3(0, 0, C), dn, hb, Vector3.DOWN, 0, bw, s.wf, s.wf2, func(_p, u, w): return bao.call(_p, u, w) * 0.86, func(p: Vector3) -> Vector3: p.y += k.decke(p.x, p.z, i, j); return p)
		# feste Höhen, damit aneinanderstoßende Wände verschiedener Höhe dieselben Kanten haben
		var ho := [0.0, 1.2 / H, 2.6 / H]; if H > 4.4: ho.append(4.2 / H)
		ho.append(1.0)
		for d in R4:
			var q: Vector2i = c + d; var no := Vector3(-d.x, 0, -d.y); var e := o + Vector3(C if d.x > 0 else 0.0, 0, C if d.y > 0 else 0.0); var a := Vector3(0, 0, C) if d.x != 0 else Vector3(C, 0, 0); var qu := Vector2i(absi(d.y), absi(d.x))
			var wao := func(p: Vector3, u: float, _t: float) -> float: var y := p.y - Y; var x := lerpf(0.52, 1.0, smoothstep(0.0, 1.3, y)) * lerpf(1.0, 0.80, smoothstep(H - 1.2, H, y)); return x * (0.72 if (u < 0.01 and not frei.call(-qu.x, -qu.y)) or (u > 0.99 and not frei.call(qu.x, qu.y)) else 1.0)
			var oben := func(p: Vector3) -> Vector3: return p + Vector3(0, k.decke(p.x, p.z, i, j) if p.y > Y + H - 0.01 else 0.0, 0)
			if _zu(q.x, q.y): _flaeche(fw, e, a, Vector3(0, H, 0), dn, ho, no, 1, bw, s.wf, s.wf2, wao, oben)
			else:
				var h2 := k.hoch(q.x, q.y); if h2 < H - 0.01: _flaeche(fw, e + Vector3(0, h2, 0), a, Vector3(0, H - h2, 0), dn, [0.0, 1.0], no, 1, bw, s.wf, s.wf2, wao, oben)
				if k.geheim.has(q) and not ge: var fr := Feld.new(); _flaeche(fr, e, a, Vector3(0, minf(H, h2), 0), 2, [0.0, 0.18, 0.5, 1.0], no, 1, bw, Color(0.66, 0.72, 0.86), Color(0.5, 0.56, 0.7), wao); var rm := _stelle(fr, rau, bw, true); rm.add_to_group("riss")
	_stelle(fw, rau, bw); _stelle(fb, rau or not k.tiefe.is_empty(), bb); _wasser()
func _stelle(f: Feld, rau: bool, bild, beid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = f.netz(rau, bild is String); mi.cast_shadow = 0
	if bild is String:
		var key := "%s|%s" % [bild, beid]
		if not _mt.has(key): var mt := k._mat(bild); mt.vertex_color_use_as_albedo = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED if beid else BaseMaterial3D.CULL_BACK; _mt[key] = mt; if bild == "eis": mt.roughness = 0.32; mt.metallic_specular = 0.7
		mi.material_override = _mt[key]
	else: mi.material_override = stoff()
	k.add_child(mi); return mi
static func stoff() -> ShaderMaterial:
	if _mr == null: _mr = ShaderMaterial.new(); _mr.shader = load("res://shader/innen.gdshader"); _mr.set_shader_parameter("farbe", load("res://assets/innen/farbe.webp")); _mr.set_shader_parameter("relief", load("res://assets/innen/relief.webp"))
	return _mr
func fluss(art: String) -> ShaderMaterial:
	var mt := ShaderMaterial.new(); mt.shader = load("res://shader/kerkerfluss.gdshader"); mt.set_shader_parameter("rausch", k.h.u.rausch)
	var w: Array = {"wasser": [Color(0.05, 0.30, 0.32), Color(0.42, 0.86, 0.86), 0.62, 0.05, 0.25], "schlamm": [Color(0.15, 0.10, 0.045), Color(0.36, 0.30, 0.14), 0.94, 0.02, 0.0], "lava": [Color(0.16, 0.03, 0.01), Color(1.0, 0.36, 0.05), 1.0, 0.04, 2.6], "honig": [Color(0.62, 0.27, 0.02), Color(1.0, 0.66, 0.14), 0.88, 0.01, 0.35]}[art]
	mt.set_shader_parameter("tief", w[0]); mt.set_shader_parameter("hell", w[1]); mt.set_shader_parameter("deck", w[2]); mt.set_shader_parameter("tempo", w[3]); mt.set_shader_parameter("glut", w[4]); return mt
func _spiegel(zellen: Array, y: float, art: String) -> void:
	if zellen.is_empty(): return
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	for c in zellen: var z := v.size(); for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: v.append(Vector3((c.x + q.x) * C, Kerker.Y + y, (c.y + q.y) * C)); n.append(Vector3.UP)
	for z in range(0, v.size(), 4): ix.append_array([z, z + 1, z + 2, z, z + 2, z + 3])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = ix; var ms := ArrayMesh.new(); ms.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = ms; mi.material_override = fluss(art); mi.cast_shadow = 0; k.add_child(mi)
func _wasser() -> void:
	if s.has("becken"): _spiegel(k.tiefe.keys(), -0.16, s.becken[0])
	_spiegel(k.nisch.keys().filter(func(c): return k.nisch[c][0] == "n_lava"), 0.12, "lava")

# ── Einrichten ──
func auf(p: Vector3, rot := 0.0, raum := -1) -> void:
	if raum < 0: var i := clampi(int(p.x / C), 0, N - 1); var j := clampi(int(p.z / C), 0, N - 1); raum = k.zelle[j * N + i]; if raum == 0: raum = 100 + i / 12 + 4 * (j / 12)
	if not teile.has(raum): teile[raum] = Moebel.new(); teile[raum].r.seed = raum + 3
	m = teile[raum]; m.t0 = Transform3D(Basis(Vector3.UP, rot), Vector3(p.x, p.y - Kerker.Y, p.z)); m.hell = 0.0; m.ao = true
func ort(q: Vector3) -> Vector3: return m.t0 * q + Vector3(0, Kerker.Y, 0)
func licht(q: Vector3, st := 1.0, f = null) -> void:
	# Lichtquelle an der örtlichen Stelle q
	var p := ort(q); k.fackeln.append(p); var l: Array = s.lampe; k.leucht[p] = [l[1] if f == null else f, float(l[2]) * st, l[3]]
func hof(q: Vector3, b: float, f: Color) -> void: strahl.append([m.t0 * q, b, f])
func bahn(oben: Vector3, unten: Vector3, b0: float, b1: float, f: Color) -> void:
	# schräge Lichtbahn aus zwei gekreuzten Tafeln, unten breiter und verblassend
	for i in 2: var x := Vector3(1, 0, 0) if i == 0 else Vector3(0, 0, 1); strahl.append([m.t0 * (oben - x * b0), m.t0 * (oben + x * b0), m.t0 * (unten + x * b1), m.t0 * (unten - x * b1), f])
# Wiederkehrende Stücke entstehen in vier Spielarten und werden danach nur noch hineinkopiert
var _vor := {}
func _bau(n: String) -> void: call("_" + n)
# Pflanzen, Felle und loses Kleinzeug geben nach
const WEICH := ["schilf", "schilfb", "farne", "laub", "blumen", "felle", "irrlicht", "balkenh"]
# Einzelstück (Lampe, Prunkstück) bauen und seinen Umriss eintragen
func _baus(n: String) -> void:
	var a := m.v.size(); var t := m.t0; var q := m; _bau(n); if n in WEICH: return
	k.sp.dazu(Sperre.umriss(q.v.slice(a), t.affine_inverse()), t)
func _stueck(n: String) -> void:
	var key := "%s|%d|%d|%s" % [n, r.randi() % 4, roundi(float(m.get_meta("h", 0.0)) * 4.0), m.ao]
	if not _vor.has(key):
		var alt := m; var st := strahl; m = Moebel.new(); m.ao = alt.ao; m.r.seed = hash(key); m.set_meta("h", alt.get_meta("h", 4.5)); strahl = []; _bau(n); _vor[key] = [m, strahl]; m = alt; strahl = st
	var v: Array = _vor[key]; m.dazu(v[0], m.t0)
	if m.ao and m.t0.origin.y < 1.5 and not n in WEICH:
		if v.size() < 3: v.append(Sperre.umriss(v[0].v))
		k.sp.dazu(v[2], m.t0)
	for x in v[1]:
		var y: Array = x.duplicate(); for i in (1 if y.size() == 3 else 4): y[i] = m.t0 * (y[i] as Vector3)
		strahl.append(y)
func moebel(n: String, p := Vector3.ZERO, rot := 0.0, g := 1.0, ton := "mittel") -> void: m.dazu(Moebel.hol(n, ton, r.randi() % 3), m.t0 * Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * g), p))
func einrichten(kasten: Dictionary, pfad: Array, seite: Array, arten: Dictionary, tuer: Array) -> void:
	var Y := Kerker.Y; var alle := pfad + seite; var nah := {}
	for c in k.geheim.keys() + tuer: nah[c] = 1
	var flaechen := []      # [Ort am Boden, Drehung, Raum, Zelle]
	for j in N: for i in N:
		if not k._o(i, j): continue
		for d in R4: if _zu(i + d.x, j + d.y): flaechen.append([Vector3((i + 0.5 + d.x * 0.5) * C, Y, (j + 0.5 + d.y * 0.5) * C), atan2(-d.x, -d.y), k.zelle[j * N + i], Vector2i(i, j)])
	# Torbögen, wo ein Gang in einen Raum mündet, und Rippen im Gang
	var bg := {}
	for j in N: for i in N:
		if not k._o(i, j) or k.zelle[j * N + i] > 0: continue
		for d in R4:
			var q: Vector2i = Vector2i(i, j) + d; if not k._o(q.x, q.y) or k.zelle[q.y * N + q.x] == 0: continue
			var g := Vector2i((i - 1) % 11, (j - 1) % 11); var quer := g.y in [4, 5] if d.x != 0 else g.x in [4, 5]; if not quer: continue
			var ur := Vector2i((i - 1) / 11, (j - 1) / 11) * 11 + Vector2i(1, 1); var p := Vector3((i + 0.5 + d.x * 0.5) * C, Y, (ur.y + 5) * C) if d.x != 0 else Vector3((ur.x + 5) * C, Y, (j + 0.5 + d.y * 0.5) * C)
			var key := Vector2i(int(p.x * 2), int(p.z * 2)); if bg.has(key): continue
			bg[key] = 1; auf(p, atan2(d.x, d.y)); _stueck(s.bogen)
	for i in alle.size():
		var a: Array = kasten[alle[i]]; var mi := Vector3((a[0] + a[2] * 0.5) * C, Y, (a[1] + a[3] * 0.5) * C)
		if arten.get(alle[i], "") == "saeulen" or i == 6 or s.form in ["halle", "kanal", "regal"] and i > 0 and not arten.get(alle[i], "") in ["schlaf", "schatz"]: _saeulen(a, mi, alle[i], i == 6)
		if i != 6 and i > 0 and i < 7 and s.has("becken") == false: _mitte(mi, a)
	# Lampen gleichmäßig an den Raumwänden, eine je Gang
	var belegt := {}
	for i in alle.size():
		var l := flaechen.filter(func(f): return f[2] == i + 1 and not nah.has(f[3])); var zahl := 6 if i == 6 else 3 if l.size() > 22 else 2
		if l.is_empty(): continue
		l.sort_custom(func(a, b): return _wi(a, kasten[alle[i]]) < _wi(b, kasten[alle[i]])); var v := r.randi() % l.size()
		for e in zahl: var f: Array = l[(v + e * l.size() / zahl) % l.size()]; belegt[f] = 1; auf(f[0], f[1]); _baus(s.lampe[0])
	var gang := flaechen.filter(func(f): return f[2] == 0 and not nah.has(f[3])); var gl := []
	for f in gang:
		var weit := true; for p in gl: weit = weit and p.distance_to(f[0]) > 11.0
		if weit and _wahl(f) < 0.5: gl.append(f[0]); belegt[f] = 1; auf(f[0], f[1]); _baus(s.lampe[0])
	for f in flaechen:
		if belegt.has(f): continue
		var z := r.randf(); var su := 0.0
		var hin: Vector2i = f[3] + Vector2i(roundi(-sin(f[1])), roundi(-cos(f[1]))); if k.tor.has(hin) or k.geheim.has(hin): continue     # vor Toren und Geheimwänden bleibt es frei
		for w in s.wand: su += w[1]; if z < su: auf(f[0], f[1]); _stueck(w[0]); break
	for j in N: for i in N:
		var c := Vector2i(i, j)
		if k.nisch.has(c): var o: Vector2i = k.nisch[c][1]; auf(k.welt(i, j) + Vector3(o.x, 0, o.y) * 1.5, atan2(o.x, o.y)); _stueck(k.nisch[c][0])
		if not k._o(i, j): continue
		var zi: int = k.zelle[j * N + i]; var p := k.welt(i, j); var bo := zi == 7
		for w in s.oben: if r.randf() < w[1]: auf(p + Vector3(r.randf_range(-1, 1), k.hoch(i, j), r.randf_range(-1, 1))); m.ao = false; m.t0.origin.y += k.decke(m.t0.origin.x, m.t0.origin.z, i, j) - 0.05; _stueck(w[0]); break
		if k.tiefe.has(c): continue
		# Streu nur am Rand der Räume, damit die Mitte frei bleibt
		var rand_ := Vector3.ZERO; for d in R4: if _zu(i + d.x, j + d.y): rand_ += Vector3(d.x, 0, d.y)
		if rand_ == Vector3.ZERO and (zi > 0 or bo): continue
		for w in s.streu: if r.randf() < w[1]: auf(p + Vector3(clampf(rand_.x, -1, 1), 0, clampf(rand_.z, -1, 1)) * 0.85 + Vector3(r.randf_range(-0.45, 0.45), 0, r.randf_range(-0.45, 0.45)), r.randf() * TAU if w[0] != "bank" else 0.0); _stueck(w[0])
	if s.has("schiene") or s.has("teppich"): _laeufer(tuer)
	# Prunkstück an der Wand gegenüber dem Eingang, sonst im Norden
	var a6: Array = kasten[pfad[6]]; var vo: Vector2i = pfad[5] - pfad[6]; var ri := Vector2i(-vo.x, -vo.y); if ri == Vector2i(0, 1) or ri.x != 0: ri = Vector2i(0, -1) if vo != Vector2i(0, -1) else Vector2i(0, 1)
	auf(Vector3((a6[0] + 4.5 + ri.x * 4.5) * C, Y, (a6[1] + 4.5 + ri.y * 4.5) * C), atan2(-ri.x, -ri.y)); k.set_meta("prunk", ort(Vector3(0, 0, 2))); _baus(s.prunk)
	auf(Vector3((a6[0] + 4.5) * C, Y, (a6[1] + 4.5) * C)); if not s.form in ["hoehle"]: _rund_boden()
	_fertig()
func _wi(f: Array, a: Array) -> float: return atan2(f[0].x - (a[0] + a[2] * 0.5) * C, f[0].z - (a[1] + a[3] * 0.5) * C)
func _wahl(f: Array) -> float: return fposmod(f[0].x * 0.37 + f[0].z * 0.61, 1.0)
func _saeulen(a: Array, mi: Vector3, q: Vector2i, gross: bool) -> void:
	for y in range(1, a[3]): for x in range(1, a[2]):
		var g := Vector2i(a[0] + x, a[1] + y); var rel := g - Vector2i(1, 1) - q * 11; if rel.x == 5 or rel.y == 5: continue
		if not (x in [1, a[2] - 1] or y in [1, a[3] - 1]) or (x + y) % 2 != 0: continue
		var ok := true; for d in [[0, 0], [-1, 0], [0, -1], [-1, -1]]: ok = ok and k._o(g.x + d[0], g.y + d[1])
		var p := Vector3(g.x * C, Kerker.Y, g.y * C); if not ok or p.distance_to(mi) < (9.8 if gross else 3.4): continue
		auf(p, r.randf() * TAU if s.form in ["hoehle", "rund"] else 0.0); m.t0.origin.y -= 0.7 if k.tiefe.size() else 0.0; m.set_meta("h", k.hoch(g.x, g.y) + k.decke(p.x, p.z, g.x, g.y) + (0.8 if k.tiefe.size() else 0.1)); _stueck(s.saeule); k._saeule(p, 0.55)
func _hh() -> float: return m.get_meta("h", 4.5)
func _mitte(p: Vector3, a: Array) -> void:
	# schlichte Bodenzier in der Raummitte, nur flach
	if s.form in ["halle", "regal"] and not s.has("teppich"): auf(p); _kreis(minf(a[2], a[3]) * 1.05, 0.012)
func _kreis(ra: float, y: float) -> void:
	var f1 := Color(s.bf2.r, s.bf2.g, s.bf2.b) * 0.8; f1.a = 1.0
	for i in 24: var a0 := i * TAU / 24; var a1 := (i + 1) * TAU / 24; for z in [[ra, ra - 0.22], [ra * 0.55, ra * 0.55 - 0.12]]: var p := [Vector3(cos(a0) * z[0], y, sin(a0) * z[0]), Vector3(cos(a1) * z[0], y, sin(a1) * z[0]), Vector3(cos(a1) * z[1], y, sin(a1) * z[1]), Vector3(cos(a0) * z[1], y, sin(a0) * z[1])]; m.q4(p[0], p[1], p[2], p[3], Vector3.UP, p.map(func(q): return Vector2(q.x, q.z) * 0.7), Moebel.GLATT, f1, [1, 1, 1, 1])
func _rund_boden() -> void: _kreis(9.0, 0.014); _kreis(5.2, 0.014)
func _laeufer(tuer: Array) -> void:
	# Schienen oder Teppich mitten durch die Gänge
	var getan := {}; for c in tuer: getan[c] = 0
	for j in N: for i in N:
		if not k._o(i, j) or k.zelle[j * N + i] > 0: continue
		var g := Vector2i((i - 1) % 11, (j - 1) % 11); var dx := g.y == 4 and not g.x in [4, 5]; var dz := g.x == 4 and not g.y in [4, 5]; if not dx and not dz: continue
		auf(Vector3((i + 0.5) * C, Kerker.Y, (j + 1) * C) if dx else Vector3((i + 1) * C, Kerker.Y, (j + 0.5) * C), PI / 2 if dx else 0.0)
		if s.has("teppich"):
			m.q4(Vector3(-1.1, 0.012, -1.5), Vector3(1.1, 0.012, -1.5), Vector3(1.1, 0.012, 1.5), Vector3(-1.1, 0.012, 1.5), Vector3.UP, [Vector2(0, 0), Vector2(4, 0), Vector2(4, 5.4), Vector2(0, 5.4)], Moebel.LEINEN, s.teppich, [1, 1, 1, 1])
			for x in [-1.0, 1.0]: m.q4(Vector3(x - 0.06, 0.016, -1.5), Vector3(x + 0.06, 0.016, -1.5), Vector3(x + 0.06, 0.016, 1.5), Vector3(x - 0.06, 0.016, 1.5), Vector3.UP, [Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 3), Vector2(0, 3)], Moebel.EISEN, Color(1.1, 0.95, 0.6), [1, 1, 1, 1])
		else:
			for x in [-0.55, 0.55]: m.k(Vector3(0.07, 0.10, 3.0), Vector3(x, 0.08, 0), Vector3.ZERO, Moebel.EISEN, Color(0.9, 0.82, 0.76), 0.0)
			for z in 3: m.k(Vector3(1.7, 0.07, 0.24), Vector3(0, 0.03, z - 1.0), Vector3(0, r.randf_range(-0.05, 0.05), 0), Moebel.HOLZ, Color(0.46, 0.38, 0.32), 0.0)
func _fertig() -> void:
	for i in teile:
		var x: Moebel = teile[i]; if x.v.is_empty(): continue
		var mi := MeshInstance3D.new(); mi.mesh = x.netz(stoff()); mi.cast_shadow = 0; mi.position.y = Kerker.Y; mi.visibility_range_end = 78.0; k.add_child(mi); fl.append_array(x.fl)
	# alle Flammen, Höfe und Lichtbahnen in einem Aufruf
	var v := PackedVector3Array(); var u := PackedVector2Array(); var x2 := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var EC := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for f in fl: var z := v.size(); for q in EC: v.append(f[0]); u.append(q); x2.append(Vector2(f[1], 0)); c.append(Color(1, 1, 1, f[2]))
	for f in strahl:
		if f.size() == 3: for q in EC: v.append(f[0]); u.append(q); x2.append(Vector2(f[1], 1)); c.append(f[2])
		else: for e in 4: v.append(f[e]); u.append(EC[e]); x2.append(Vector2(0, 2)); c.append(Color(f[4].r, f[4].g, f[4].b, f[4].a if e < 2 else 0.0))
	if v.is_empty(): return
	for z in range(0, v.size(), 4): ix.append_array([z, z + 1, z + 2, z, z + 2, z + 3])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = x2; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var ms := ArrayMesh.new(); ms.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mt := ShaderMaterial.new(); mt.shader = load("res://shader/innenlicht.gdshader"); mt.set_shader_parameter("rausch", k.h.u.rausch); mt.set_shader_parameter("fenster", Vector3.ONE); var ff: Array = s.get("flamme", FEUER); mt.set_shader_parameter("rot", Vector3(ff[0].r, ff[0].g, ff[0].b)); mt.set_shader_parameter("kern", Vector3(ff[1].r, ff[1].g, ff[1].b))
	var n := MeshInstance3D.new(); n.mesh = ms; n.material_override = mt; n.cast_shadow = 0; n.position.y = Kerker.Y; n.layers = 4; k.add_child(n)
# Schwebende Teilchen rund um den Helden
func luft() -> CPUParticles3D:
	# [Farbe, Größe, Anzahl, Dauer, Fallkraft, Tempo, leuchtet]
	var o: Array = {"staub": [Color(1.0, 0.9, 0.75, 0.28), 0.035, 34, 7.0, -0.01, 0.12, 1], "pollen": [Color(1.0, 0.85, 0.45, 0.65), 0.05, 36, 7.0, 0.02, 0.2, 1], "sporen": [Color(0.35, 1.0, 0.85, 0.75), 0.06, 46, 8.0, 0.05, 0.2, 1], "bienen": [Color(1.0, 0.72, 0.15, 0.9), 0.05, 26, 3.0, 0.0, 1.6, 0], "muecken": [Color(0.75, 0.95, 0.35, 0.7), 0.035, 34, 2.6, 0.0, 1.1, 1], "tropfen": [Color(0.65, 0.95, 1.0, 0.6), 0.04, 26, 1.1, -7.0, 0.05, 1], "seiten": [Color(0.96, 0.90, 0.74, 1.0), 0.16, 14, 8.0, -0.06, 0.35, 0], "funken": [Color(1.0, 0.45, 0.10, 0.95), 0.045, 46, 3.4, 0.5, 0.5, 1], "glitzer": [Color(0.90, 0.65, 1.0, 0.8), 0.05, 40, 5.0, 0.0, 0.08, 1], "schnee": [Color(0.92, 0.96, 1.0, 0.8), 0.045, 60, 7.0, -0.12, 0.25, 0]}[s.teil]
	var c := CPUParticles3D.new(); c.amount = o[2]; c.lifetime = o[3]; c.preprocess = o[3]; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; c.emission_box_extents = Vector3(9, 2.2, 9); c.direction = Vector3(0.3, 0.2, 1); c.spread = 180; c.initial_velocity_min = o[5] * 0.3; c.initial_velocity_max = o[5]; c.gravity = Vector3(0, o[4], 0); c.scale_amount_min = 0.5; c.scale_amount_max = 1.3; c.angle_max = 360; c.cast_shadow = 0; c.layers = 4
	var q := QuadMesh.new(); q.size = Vector2(o[1], o[1] * (1.4 if s.teil == "seiten" else 1.0)); var mt := StandardMaterial3D.new(); mt.shading_mode = 0; mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mt.transparency = 1; mt.albedo_color = o[0]; if s.teil != "seiten": mt.albedo_texture = k.h.u._punkt()
	if o[6] == 1: mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = mt; c.mesh = q; return c
