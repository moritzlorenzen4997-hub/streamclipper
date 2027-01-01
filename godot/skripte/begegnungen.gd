class_name Begegnungen extends Node3D
# Begegnungsleiter: Reisende auf den Wegen, Zwischenfälle in der Wildnis, seltene Schreckmomente.
# Er zählt Anspannung und Ruhe und setzt erst dann etwas Neues voraus, wenn der Spieler eine Weile gelaufen ist.
# z Täler, ort weg/wald/frei, g Gewicht, n Figuren, an 1 gefährlich / -1 friedlich, nacht 1 nur nachts / -1 nur tags, kl kleiner Fund, sch Schreckmoment
const ART := {
	"hilfe": {"z": "EBDSF", "ort": "wald", "g": 3.0, "n": 4, "an": 1},
	"holz": {"z": "EBS", "ort": "wald", "g": 2.5, "n": 1, "an": -1, "nacht": -1},
	"kind": {"z": "EBS", "ort": "wald", "g": 2.5, "n": 1, "an": -1},
	"ritter": {"z": "EBDSF", "ort": "weg", "g": 3.0, "n": 4, "an": 1},
	"kraut": {"z": "EBDSF", "ort": "weg", "g": 2.0, "n": 1, "an": -1},
	"zoll": {"z": "EBSD", "ort": "weg", "g": 3.0, "n": 3, "an": 1},
	"trank": {"z": "EBSH", "ort": "weg", "g": 2.0, "n": 1, "an": -1, "nacht": -1},
	"kuh": {"z": "EB", "ort": "weg", "g": 2.5, "n": 3, "an": -1, "nacht": -1},
	"braut": {"z": "D", "ort": "frei", "g": 3.0, "n": 1, "an": 0},
	"irrlicht": {"z": "EBD", "ort": "frei", "g": 3.0, "n": 2, "an": 0, "nacht": 1},
	"imker": {"z": "EB", "ort": "wald", "g": 2.5, "n": 2, "an": 1, "nacht": -1},
	"jaeger": {"z": "EB", "ort": "wald", "g": 2.5, "n": 2, "an": -1, "nacht": -1},
	"schutz": {"z": "S", "ort": "frei", "g": 5.0, "n": 1, "an": -1},
	"bettler": {"z": "EBSH", "ort": "weg", "g": 2.5, "n": 1, "an": -1},
	"bettler2": {"z": "EBSH", "ort": "weg", "g": 9.0, "n": 1, "an": 0},
	"bettler3": {"z": "EBSH", "ort": "weg", "g": 9.0, "n": 3, "an": 1},
	"grabloch": {"z": "EBDSF", "ort": "frei", "g": 2.5, "n": 3, "an": 0},
	"barde": {"z": "EBSH", "ort": "weg", "g": 2.0, "n": 1, "an": -1},
	"falle": {"z": "EBD", "ort": "wald", "g": 2.0, "n": 1, "an": -1, "kl": 1},
	"fuchs2": {"z": "EBD", "ort": "wald", "g": 7.0, "n": 1, "an": -1, "kl": 1},
	"brief": {"z": "EBDSF", "ort": "frei", "g": 1.5, "n": 0, "an": 0, "kl": 1},
	"stein": {"z": "EBS", "ort": "frei", "g": 1.0, "n": 0, "an": 0, "kl": 1},
	"scheuche": {"z": "EBD", "ort": "frei", "g": 2.5, "n": 0, "an": 0, "sch": 1, "nacht": 1},
	"gestalt": {"z": "EBDSF", "ort": "nah", "g": 2.0, "n": 1, "an": 0, "sch": 1, "nacht": 1},
	"hand": {"z": "D", "ort": "frei", "g": 2.5, "n": 1, "an": 0, "sch": 1},
	"kraehen": {"z": "EBD", "ort": "baum", "g": 2.5, "n": 0, "an": 0, "sch": 1},
	"laterne": {"z": "EBD", "ort": "baum", "g": 2.0, "n": 0, "an": 0, "sch": 1, "nacht": 1},
	"gesicht": {"z": "EBD", "ort": "nah", "g": 1.5, "n": 0, "an": 0, "sch": 1, "nacht": 1},
	"kiste": {"z": "EBD", "ort": "frei", "g": 1.5, "n": 0, "an": 0, "sch": 1}
}
const PROPS := ["dinge/sack_1", "dinge/skeleton_propped", "dinge/handcart_1", "dinge/barrel_a", "dinge/hay_small", "orte/gravestone", "baeume/tot_0", "baeume/fels3"]
const ZEUG := ["sack_1", "w_stab", "zeug_basket", "zeug_shovel", "zeug_axe", "w_bogen", "w_langschwert", "w_keule"]
const HIMMEL := ["Norden", "Nordosten", "Osten", "Südosten", "Süden", "Südwesten", "Westen", "Nordwesten"]
const MAX_FIG := 8
var h: Haupt
var texte: Dictionary
var t := 0.0
var faelle: Array[Fall] = []
var reisende: Array[Reisender] = []
var schlange := []           # [Fall oder null, Callable]; je Bild wird höchstens einer abgearbeitet
var ansp := 0.0              # Anspannung 0..1
var pause := 25.0            # Sekunden, in denen nichts Neues kommt
var lauf_t := 0.0            # gelaufene Zeit seit dem letzten Ereignis
var naechst := 35.0
var frist := 0.0            # kurz nach einem Kampf zählen Treffer auf Verbündete nicht
var gewaehlt := ""
var such := 0.0
var letzte := ""
var kalt := {}               # Art -> Zeit, ab der sie wieder darf
var schreckt := 60.0         # frühester nächster Schreck
var stille := 0.0            # 0..1, dämpft Musik und Umgebung vor einem Schreck
var chronik := []            # [Zeit, Art, Abstand] für Prüfläufe
var an := true
var _tk := 0.0
var _suchend := false
var _takte := 0
var _kand := []              # noch ungeprüfte Stellen, eine je Bild
var _gesperrt := {}          # Wegpunkte, auf denen ein Haus steht
var _rt := 4.0
var _nr := 0
var _gitter := {}            # 32-m-Zelle -> [[Weg, Punkt], …]
var _ende := []              # letzter begehbarer Punkt je Weg
var _tonda := {}
var _halt := []              # hält geladene Szenen im Speicher
var _gs: Figur = null
var _gt := 0.0
static var _netz := {}

class Fall:
	var id: String
	var p: Vector3
	var s := 0               # Abschnitt
	var t := 0.0
	var b: Array = []        # Menschen
	var w: Array = []        # Gegner und Tiere
	var n: Array = []        # Gegenstände
	var d: Array = []        # Aktionspunkte
	var x := {}
	var z := "E"
	var fertig := false
	var aus := false
	var frei := false        # zählt nicht mehr als großes Ereignis (z. B. Begleitung)
	var offen := 0           # noch in der Warteschlange

# ── Mensch unterwegs: nutzt Treffer, Tod und Kopfgeld der Dorfbewohner ──
class Reisender extends Buerger:
	var lei: Begegnungen
	var e: Fall = null
	var modus := "steh"      # steh, weg, neben, folge, zu, flieh, ab, kreis
	var halt := "steh"
	var v := 1.3
	var wi := 0
	var pi := 0
	var ri := 1
	var seite := 1.1
	var vor: Reisender = null
	var typ := {}
	var stumm := false
	var reglos := false       # dreht sich nicht zum Helden
	var nach := Callable()
	var feind = null
	var vorher := "weg"
	var mt := 0.0
	var hang := 0.0
	var danke := ""
	var licht: Node3D = null
	var ruhig_ := false      # kein Weglaufen vor dem Helden, wenn ein Tier zubeißt
	var _acc := 0.0
	func _init(l: Begegnungen, d: Dictionary) -> void:
		lei = l; super(l.h, d); ruf_t = randf_range(0.5, 3.0); st = "frei"
	func plan(_sofort := false) -> void: pass
	func setz(p: Vector3, y: float) -> void: position = Vector3(p.x, W.H(p.x, p.z), p.z); yaw = y; fig.rotation.y = y
	func schritt(dt: float) -> void:
		var d := position.distance_to(h.held.position); _acc += dt
		if d > 40.0 and _acc < (0.1 if d < 75.0 else 0.22): return
		var q := minf(_acc, 0.25); _acc = 0.0; visible = d < 105.0; super(q)
	func angst() -> void: if not geist and not ruhig_: super()
	func treffer(n: float, von: Vector3, vom_held := true, wucht := 0.0) -> void:
		# im Getümmel trifft man keine Verbündeten
		if vom_held and (lei.t < lei.frist or not (st == "kampf" and opfer == null) and h.notlage(position, 10.0) or h.wesen.any(func(w): return w.lebt() and not w.a.has("tier") and w.st in ["jagd", "angriff", "getroffen", "wurf"] and w.position.distance_squared_to(position) < 100.0)): return
		var o = opfer; var vt := tot; ruhig_ = not vom_held; super(n, von, vom_held, wucht); ruhig_ = false
		if tot and not vt: S.d.tot.erase(id); lei._gestorben(self, vom_held)
		elif not tot and not vom_held:
			if o != null and is_instance_valid(o) and o.lebt(): opfer = o; st = "kampf"
			elif not wache: st = "frei"
		elif not tot and vom_held: lei._angegriffen(self)
	func _kampf(dt: float, p: Vector3, d: float) -> void:
		if not wache and (opfer == null or not is_instance_valid(opfer) or not opfer.lebt()): opfer = null; st = "frei"; return
		super(dt, p, d)
	func _drehe(q: Vector3, dt: float, k := 5.0) -> void: yaw = lerp_angle(yaw, atan2(q.x - position.x, q.z - position.z), minf(1.0, dt * k))
	func _gang(q: Vector3, dt: float, s: float) -> float:
		var alt := position; var l := _lauf(dt, q, s); hang = hang + dt if position.distance_to(alt) < s * dt * 0.25 and l > 0.5 else maxf(0.0, hang - dt)
		var frau: bool = b.has("frau"); fig.spiel("renn" if s > 5.0 else ("lauff" if frau else "lauf") if s > 2.3 else "wachgeh" if wache else "gehf" if frau else "geh", s / 6.2 if s > 5.0 else s / 3.8 if s > 2.3 else s / 1.35); return l
	func _alltag(dt: float, p: Vector3, d: float) -> void:
		mt += dt
		match modus:
			"weg":
				if d < 1.5 and (p - position).dot(Vector3(sin(yaw), 0, cos(yaw))) > 0.3: fig.spiel("steh"); return
				var z := lei.wegpunkt(self); if typ.has("wankt"): z += Vector3(sin(t * 0.9 + position.z), 0, cos(t * 0.7)) * 1.3
				if _gang(z, dt, v) < 0.9 or hang > 1.4:
					if hang > 1.4: hang = 0.0; seite = -seite
					pi += ri; lei.wegende(self)
			"neben":
				if vor == null or not is_instance_valid(vor) or not vor.lebt(): vor = null; modus = "weg"; return
				var r := Vector3(cos(vor.yaw), 0, -sin(vor.yaw)) * 1.3; var l := Vector2(vor.position.x + r.x - position.x, vor.position.z + r.z - position.z).length(); wi = vor.wi; pi = vor.pi; ri = vor.ri
				if l < 0.5: _drehe(position + Vector3(sin(vor.yaw), 0, cos(vor.yaw)), dt); fig.spiel("steh" if vor.st == "rede" or vor.fig.akt == "steh" else "geh")
				else: _gang(vor.position + r, dt, vor.v if l < 2.0 else vor.v * 1.9)
			"folge":
				if d > 2.6:
					_gang(p, dt, clampf((d - 1.6) * 1.5, 1.2, 6.6)); if hang > 2.5: hang = 0.0; position = h._platz(position + (p - position).normalized() * 3.0)
				else: fig.spiel(halt); _drehe(p, dt)
			"zu":
				if _gang(ziel, dt, v) < 0.7 or hang > 3.0: modus = "steh"; hang = 0.0; if nach.is_valid(): var c := nach; nach = Callable(); c.call()
			"kreis": var a := mt * 0.75; _gang(ziel + Vector3(cos(a), 0, sin(a)) * 7.0, dt, 4.9)
			"flieh":
				if mt > 7.0 or feind == null or not is_instance_valid(feind) or not feind.lebt(): modus = vorher; feind = null; return
				_gang(position + (position - feind.position).normalized() * 7.0 + Vector3(sin(mt), 0, cos(mt)) * 2.0, dt, 4.7)
			"ab": _gang(position + (position - p).normalized() * 9.0 + Vector3(sin(mt * 0.3), 0, cos(mt * 0.2)) * 3.0, dt, v)
			_:
				if halt == "lieg":
					if fig.akt != "tod": fig.spiel("tod"); fig.ap.seek(fig.dauer("tod") - 0.02, true)
				else:
					fig.spiel(halt)
					if schau != null: _drehe(schau, dt)
					elif d < 7.0 and not reglos: _drehe(p, dt, 3.0)

# ── Aufbau ──
func _init(haupt: Haupt) -> void:
	h = haupt; name = "Begegnungen"; texte = JSON.parse_string(FileAccess.get_file_as_string("res://daten/begegnungen.json"))
	for w in W.info.wege.size():
		var l: Array = W.info.wege[w]; var bis := l.size() - 1
		for o in W.info.poi: if o.has("feind") or o.has("boss") or o.has("dungeon"): while bis > 4 and Vector2(l[bis][0] - o.x, l[bis][1] - o.z).length() < float(o.r) + 26.0: bis -= 1
		for i in range(5, bis + 1): if not W.frei(l[i][0], l[i][1], 0.5) and im_ort(Vector3(l[i][0], 0, l[i][1]), 6.0) and i > l.size() / 2: bis = i - 1; break   # Haus auf dem Weg: vorher umkehren
		_ende.append(bis)
		for i in bis + 1:
			var k := Vector2i(floori(l[i][0] / 32.0), floori(l[i][1] / 32.0))
			if not _gitter.has(k): _gitter[k] = []
			_gitter[k].append([w, i]); if not W.frei(l[i][0], l[i][1], 0.6): _gesperrt[w * 1000 + i] = true
	for n in ["schreck1", "schreck2", "kichern", "atmen", "schritte_hinter", "rabe", "stinger_fund", "stinger_gefahr", "wolf_fern", "knarren", "fluester", "howl", "schrei", "ghost", "dig"]:
		_tonda[n] = ResourceLoader.exists("res://assets/ton/" + n + ".ogg"); if _tonda[n]: Ton.lade(n)
	for n in PROPS: h.u.modell(n)
	for n in ZEUG: _halt.append(load("res://assets/dinge/" + n + ".gltf"))
	if not Figur.lager.has("tiere/kraehe"): Figur.lager["tiere/kraehe"] = load("res://assets/tiere/kraehe.gltf")
	_scheuche_netz(); _hand_netz(); _latern_netz()

func bg() -> Dictionary: return S.d.get_or_add("beg", {})
func zaehl(k: String) -> int: return int(bg().get(k, 0))
func ton(n: String, ersatz := "", laut := 1.0, ort = null, hoehe := 0.0) -> void:
	var k := n if _tonda.get(n, false) else ersatz; if k == "": return
	if ort == null: Ton.spiel(k, laut, hoehe)
	else: Ton.bei(k, ort, laut, hoehe)

func leeren() -> void:
	schlange.clear(); for f in faelle: _raeum(f)
	faelle.clear(); for r in reisende: _mensch_weg(r)
	reisende.clear(); stille = 0.0; pause = maxf(pause, 15.0); _suchend = false; gewaehlt = ""; if _gs: _gs.queue_free(); _gs = null
func _mensch_weg(r) -> void:
	if is_instance_valid(r): if h.leute.get(r.id) == r: h.leute.erase(r.id)
	if is_instance_valid(r): if h.partner == r: h.partner = null
	if is_instance_valid(r) and not r.is_queued_for_deletion(): r.queue_free()
func _raeum(f: Fall) -> void:
	f.aus = true; for r in f.b: _mensch_weg(r)
	for x in f.w: if is_instance_valid(x) and not x.is_queued_for_deletion(): h.wesen.erase(x); x.queue_free()
	for x in f.n: if is_instance_valid(x): x.queue_free()
	for x in f.d: h._weg(x)

# ── Takt ──
func schritt(dt: float) -> void:
	if h.kerker or h.zustand != "spiel": return
	t += dt; _tk += dt
	_takte += 1
	while schlange.size() and _takte % 3 == 0:
		var a: Array = schlange.pop_front(); if a[0] != null and a[0].aus: continue
		if a[0] != null: a[0].offen -= 1
		a[1].call(); break
	for f in faelle.duplicate():
		if f.aus: continue
		f.t += dt; if f.offen == 0 and not f.fertig and has_method("_s_" + f.id): call("_s_" + f.id, f, dt)
	if _tk > 0.5: _takt(_tk); _tk = 0.0
	elif _suchend: _suche(dt)
	if _gs: _gesicht(dt)
	if stille > 0.0: _daempfe()
func _daempfe() -> void:
	# Stille vor dem Schreck: vorhandene Musik- und Umgebungsspieler leiser drehen, Ton holt sie danach von selbst zurück
	var g := linear_to_db(maxf(0.001, 1.0 - stille)) - 8.0 * stille; var m = Ton.get("musik"); if m is Array: for p in m: if p is AudioStreamPlayer: p.volume_db = minf(p.volume_db, g)
	var q = Ton.get("umg"); if q is Dictionary: for p in q.values(): if p is AudioStreamPlayer: p.volume_db = minf(p.volume_db, g)

func _takt(dt: float) -> void:
	var p := h.held.position
	for f in faelle.duplicate():
		var fern: float = f.p.distance_to(p); if f.frei: for b in f.b: if is_instance_valid(b): fern = minf(fern, b.position.distance_to(p))
		if fern > (115.0 if not f.x.has("weit") else float(f.x.weit)): _raeum(f); faelle.erase(f)
	for i in range(reisende.size() - 1, -1, -1): if not is_instance_valid(reisende[i]): reisende.remove_at(i)
	for r in reisende.duplicate():
		if r.is_queued_for_deletion() or h.leute.get(r.id) != r: reisende.erase(r); continue
		var d: float = r.position.distance_to(p)
		if d > 135.0 or (r.modus == "ab" and d > 60.0): _mensch_weg(r); reisende.erase(r); continue
		if r.licht: r.licht.visible = r.lebt() and h.u.tag() < 0.35
		if r.lebt() and d < 90.0: _umsicht(r, d)
	for f in faelle: for b in f.b: if is_instance_valid(b) and b.licht: b.licht.visible = b.lebt() and h.u.tag() < 0.35
	_suchend = false; if not h.ruhig: frist = t + 1.6
	if not an: return
	_rt -= dt; if _rt <= 0.0: _rt = 1.0; _reisende_neu(p)
	# Leiter
	if not h.ruhig: ansp = minf(1.0, ansp + dt * 0.08); pause = maxf(pause, 18.0); return
	ansp = maxf(0.0, ansp - dt / 90.0); pause -= dt
	if h.held.tempo > 1.5: lauf_t += dt
	if pause > 0.0 or lauf_t < naechst or h.spuk != null or im_ort(p, 30.0): return
	var gross := faelle.any(func(f): return not f.fertig and not f.frei)
	if gross: return
	if gewaehlt == "":
		gewaehlt = _waehle(); such = 0.0; _kand.clear()
		if gewaehlt == "": lauf_t -= 8.0; return
	_suchend = true
func _suche(dt: float) -> void:
	such += dt; if such > 16.0: gewaehlt = ""; lauf_t -= 5.0; _suchend = false; return
	var o: String = ART[gewaehlt].ort; var d := such > 8.0
	if _kand.is_empty(): _kand = _stellen(o, d); return
	var q: Vector3 = _kand.pop_back(); if _passt(q, o, d): _suchend = false; var id := gewaehlt; gewaehlt = ""; _start(id, Vector3(q.x, W.HL(q.x, q.z), q.z))

func figuren() -> int:
	var n := 0; for r in reisende: if is_instance_valid(r) and r.lebt(): n += 1
	for f in faelle:
		for b in f.b: if is_instance_valid(b) and b.lebt() and not b in reisende: n += 1
		for w in f.w: if is_instance_valid(w) and not w.tot: n += 1
	return n
func _darf(id: String) -> bool:
	match id:
		"bettler": return zaehl("bettler") == 0 or zaehl("bettler_ruhe") > 0
		"bettler2": return zaehl("bettler") >= 20 and zaehl("bettler_ruhe") == 0 and int(S.d.tag) > zaehl("bettler_tag")
		"bettler3": return zaehl("bettler") < 0 and zaehl("bettler_ruhe") == 0 and int(S.d.tag) > zaehl("bettler_tag")
		"fuchs2": return zaehl("fuchs") == 1
		"zoll": return zaehl("zoll_tag") < int(S.d.tag)
		"braut": return zaehl("braut") == 0
		"schutz": return h.u.regen > 0.15 or h.u.nacht()
	return true
func _waehle() -> String:
	var z := h.gebiet; var nacht: bool = h.u.nacht(); var wald := im_wald(h.held.position); var platz := MAX_FIG - figuren(); var l := []; var su := 0.0
	for id in ART:
		var a: Dictionary = ART[id]; if not z in a.z or id == letzte or float(kalt.get(id, 0.0)) > t or int(a.n) > platz or not _darf(id): continue
		if a.has("nacht") and (int(a.nacht) == 1) != nacht and not (z == "D" and int(a.nacht) == 1): continue
		var g: float = a.g
		if a.has("sch"):
			if not S.d.opt.schreck or t < schreckt or not (z == "D" or nacht or wald): continue
			g *= (1.6 if z == "D" else 1.0) * (1.6 if nacht else 0.6) * (1.0 - ansp * 0.7)
		elif int(a.an) == 1: g *= lerpf(1.5, 0.4, ansp)
		elif int(a.an) == -1: g *= lerpf(0.8, 1.6, ansp) * (0.6 if nacht else 1.0)
		if a.ort == "wald" and not wald: g *= 0.6
		if id in ["zoll", "hilfe"] and int(S.d.ruf) < -30: g *= 1.3
		l.append([id, g]); su += g
	var r := randf() * su; for q in l: r -= q[1]; if r <= 0.0: return q[0]
	return ""

# ── Ortswahl ──
func im_ort(p: Vector3, rand := 45.0) -> bool:
	if Vector2(p.x, p.z).length() < 34.0 + rand: return true
	for z in W.info.zonen + Stadt.alle(): if Vector2(p.x - z.v[0], p.z - z.v[1]).length() < float(z.r) + rand: return true
	return false
func ort_nah(p: Vector3, rand := 12.0) -> Dictionary:
	if Vector2(p.x, p.z).length() < 34.0 + rand: return {"id": "H", "dorf": "Kreuzweg"}
	for z in W.info.zonen + Stadt.alle(): if Vector2(p.x - z.v[0], p.z - z.v[1]).length() < float(z.r) + rand: return z
	return {}
func im_wald(p: Vector3) -> bool: return W.mask(p.x, p.z, 2) > 0.35 or _staemme(p) > 5
func _staemme(p: Vector3) -> int:
	var c := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0)); var n := 0
	for j in range(-1, 2): for i in range(-1, 2): for k in W.hind(c + Vector2i(i, j)): if k[3] == 0 and k[5] > 8.0: n += 1
	return n
func _taugt(p: Vector3) -> bool:
	if absf(p.x) > W.HALF - 60.0 or absf(p.z) > W.HALF - 60.0 or W.HL(p.x, p.z) < 0.7 or W.steil(p.x, p.z) < 0.86 or not W.frei(p.x, p.z, 1.2) or im_ort(p, 40.0): return false
	for o in W.info.poi: if (o.has("feind") or o.has("boss") or o.has("dungeon")) and Vector2(o.x - p.x, o.z - p.z).length() < float(o.r) + 26.0: return false
	for d in h.fest: if d.art in ["ereignis", "eingang", "brett"] and d.p.distance_squared_to(p) < 1600.0: return false
	for f in faelle: if f.p.distance_squared_to(p) < 900.0: return false
	for w in h.wesen: if w.lebt() and not w.a.has("tier") and w.position.distance_squared_to(p) < 500.0: return false
	return true
func verdeckt(p: Vector3) -> bool:
	# außerhalb des Bildes, hinter einer Kuppe, einem Haus oder mehreren Bäumen?
	var k := h.held.kam; var o := k.global_position; var v := p + Vector3(0, 1.3, 0) - o; var l := v.length(); var f := -k.global_basis.z
	if absf(angle_difference(atan2(f.x, f.z), atan2(v.x, v.z))) > 1.08: return true
	var s := 4.0; var n := 0; var alt = null
	while s < l - 3.0:
		var q := o + v * (s / l); s += 2.5; if q.y < W.HL(q.x, q.z): return true
		for g in W.hind(Vector2i(floori(q.x / 8.0), floori(q.z / 8.0))):
			if Vector2(g[0] - q.x, g[1] - q.z).length_squared() > (2.2 if g[3] == 0 else maxf(g[2], g[3]) ** 2): continue
			if g[3] != 0: if q.y < W.HL(g[0], g[1]) + g[5]: return true
			elif not is_same(g, alt): n += 1; alt = g
	return n >= 3 or (l > 44.0 and h.u.nacht())
func _stellen(art: String, dringend: bool) -> Array:
	var p := h.held.position; var y := h.held.yaw; var l := []
	if art == "nah": return [p]
	if art == "baum":
		var c := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
		for j in range(-3, 4): for i in range(-3, 4): for k in W.hind(c + Vector2i(i, j)):
			if k[3] == 0 and k[5] > 8.0: var v := Vector2(k[0] - p.x, k[1] - p.z); var d := v.length(); if d > 13.0 and d < 25.0 and absf(angle_difference(y, atan2(v.x, v.y))) < 0.8: l.append(Vector3(k[0], 0, k[1]))
	else:
		var weit := Vector2(36, 55) if not dringend else Vector2(50, 66)
		if art == "weg": for g in wegpunkte(p, weit.x, weit.y): var q := punkt(g[0], g[1]); if absf(angle_difference(y, atan2(q.x - p.x, q.z - p.z))) < 1.4: l.append(q)
		if art != "weg": for i in 30: var a := y + randf_range(-1.35, 1.35); l.append(p + Vector3(sin(a), 0, cos(a)) * randf_range(weit.x, weit.y))
	l.shuffle(); return l.slice(0, 30)
func _passt(q: Vector3, art: String, dringend: bool) -> bool:
	if art in ["nah", "baum"]: return true
	if art == "wald" and not dringend and not im_wald(q): return false
	if art != "weg" and W.mask(q.x, q.z, 0) > 0.3: return false
	return _taugt(q) and (dringend or verdeckt(q))
func _stelle(art: String, dringend := false):
	for q in _stellen(art, dringend): if _passt(q, art, dringend): return Vector3(q.x, W.HL(q.x, q.z), q.z)
	return null

# ── Wege ──
func punkt(w: int, i: int) -> Vector3: var q: Array = W.info.wege[w][i]; return Vector3(q[0], 0, q[1])
func wegpunkte(p: Vector3, von: float, bis: float) -> Array:
	var o := []; var c := Vector2i(floori(p.x / 32.0), floori(p.z / 32.0)); var n := ceili(bis / 32.0)
	for j in range(-n, n + 1): for i in range(-n, n + 1):
		for g in _gitter.get(c + Vector2i(i, j), []): var q := punkt(g[0], g[1]); var d := Vector2(q.x - p.x, q.z - p.z).length(); if d >= von and d <= bis: o.append(g)
	return o
func wegpunkt(r: Reisender) -> Vector3:
	var l: Array = W.info.wege[r.wi]; var i := clampi(r.pi, 0, l.size() - 1); var a := punkt(r.wi, clampi(i - 1, 0, l.size() - 1)); var b := punkt(r.wi, clampi(i + 1, 0, l.size() - 1)); var v := (b - a).normalized() * r.ri
	return punkt(r.wi, i) + Vector3(-v.z, 0, v.x) * r.seite
func wegende(r: Reisender) -> void:
	while r.pi >= 0 and r.pi <= _ende[r.wi] and _gesperrt.has(r.wi * 1000 + r.pi): r.pi += r.ri
	if r.pi >= 0 and r.pi <= _ende[r.wi]: return
	# am Ziel: anderen Weg nehmen, der hier beginnt, sonst umkehren
	var p := punkt(r.wi, clampi(r.pi, 0, _ende[r.wi])); var l := []
	for w in W.info.wege.size():
		if w == r.wi: continue
		if punkt(w, 0).distance_to(p) < 14.0: l.append([w, 0, 1])
		if punkt(w, _ende[w]).distance_to(p) < 14.0: l.append([w, _ende[w], -1])
	if l.size(): var q: Array = l[randi() % l.size()]; r.wi = q[0]; r.pi = q[1]; r.ri = q[2]
	else: r.pi = clampi(r.pi, 0, _ende[r.wi]); r.ri = -r.ri
func _reisende_neu(p: Vector3) -> void:
	var soll := 3 if h.gebiet in ["E", "B", "H"] else 2
	if h.u.nacht(): soll -= 1
	if h.u.regen > 0.4: soll = mini(soll, 2)
	if reisende.size() >= soll or figuren() >= MAX_FIG - 1 or schlange.size(): return
	var l := wegpunkte(p, 62.0, 105.0); if l.is_empty(): return
	for v in 2:
		var g: Array = l[randi() % l.size()]; var q := punkt(g[0], g[1]); if im_ort(q, 4.0) or not W.frei(q.x, q.z, 0.5) or (q.distance_to(p) < 84.0 and not verdeckt(q)): continue
		if reisende.any(func(r): return is_instance_valid(r) and r.position.distance_to(q) < 25.0): continue
		var ri := 1 if randf() < 0.5 else -1
		# lieber auf den Spieler zu, sonst trifft man sich nie
		var n := punkt(g[0], clampi(g[1] + 4, 0, _ende[g[0]])); var m := punkt(g[0], clampi(g[1] - 4, 0, _ende[g[0]])); if randf() < 0.75: ri = 1 if n.distance_to(p) < m.distance_to(p) else -1
		var k := _typ(); if k == "": return
		schlange.append([null, func(): wanderer(k, g[0], g[1], ri)]); return
func _typ() -> String:
	var l := []; var su := 0.0; var nacht: bool = h.u.nacht()
	for k in texte.typen:
		var y: Dictionary = texte.typen[k]; if not h.gebiet in y.zonen or (nacht and y.has("tag")) or reisende.any(func(r): return is_instance_valid(r) and r.typ.get("k") == k): continue
		l.append([k, y.g]); su += float(y.g)
	var r := randf() * su; for q in l: r -= float(q[1]); if r <= 0.0: return q[0]
	return ""
func wanderer(k: String, w: int, i: int, ri := 1) -> Reisender:
	var y: Dictionary = texte.typen[k]; y["k"] = k; var a: int = randi() % (y.m as Array).size(); var r := _reisender(y.n[a], y.m[a], punkt(w, i), y); r.wi = w; r.pi = i; r.ri = ri; r.modus = "weg"; r.vorher = "weg"; r.setz(h._platz(wegpunkt(r)), 0.0); r.yaw = atan2(wegpunkt(r).x - r.position.x, wegpunkt(r).z - r.position.z)
	if y.has("paar"): schlange.append([null, func():
		if not is_instance_valid(r) or not r.lebt(): return
		var c: int = (a + 1) % (y.m as Array).size(); var s := _reisender(y.n[c], y.m[c], r.position, y); s.vor = r; s.modus = "neben"; s.vorher = "neben"; s.wi = w; s.pi = i; s.ri = ri; s.setz(h._platz(r.position + Vector3(1.2, 0, 0)), r.yaw)])
	return r
func _reisender(n: String, m: String, p: Vector3, y: Dictionary) -> Reisender:
	var r := _mensch(n, m, p, {"wache": y.has("wache"), "kind": y.has("kind")}); r.typ = y; r.v = float(y.get("v", 1.3)); reisende.append(r)
	if y.has("last"): r.fig.gib(y.last, "chest", Vector3(PI / 2, 0, 0), Vector3(0, 0.0, -0.24), 0.75)
	if y.has("zeug"): r.fig.gib(y.zeug)
	_laterne_an(r); return r
func _mensch(n: String, m: String, p: Vector3, o := {}) -> Reisender:
	_nr += 1; var e := {"id": "beg%d" % _nr, "n": n, "z": h.gebiet, "m": m, "beruf": "wache" if o.get("wache", false) else "kind" if o.get("kind", false) or m.begins_with("k_") else "beg", "rufe": "folk"}
	if m.begins_with("f_"): e["frau"] = 1
	if o.has("geist"): e["geist"] = 1
	if o.has("gr"): e["gr"] = o.gr
	var r := Reisender.new(self, e); h.add_child(r); r.setz(p, randf() * TAU); h.leute[r.id] = r; return r
func _laterne_an(r: Reisender) -> void:
	var b := BoneAttachment3D.new(); b.bone_name = "hand_L"; r.fig.sk.add_child(b); var l := Node3D.new(); b.add_child(l); r.licht = l; l.visible = h.u.tag() < 0.35
	for k in ["latern", "schein"]: var m := MeshInstance3D.new(); m.mesh = _netz[k]; m.cast_shadow = 0; m.visibility_range_end = 40.0 if k == "latern" else 0.0; m.position = Vector3(0, -0.1, 0); l.add_child(m)

func _umsicht(r: Reisender, d: float) -> void:
	# grüßen, Gefahr bemerken, sich bedanken
	if r.feind != null and (not is_instance_valid(r.feind) or r.feind.tot):
		var nah: bool = is_instance_valid(r.feind) and r.feind.position.distance_to(h.held.position) < 14.0; r.feind = null
		if nah and d < 40.0: r.modus = r.vorher; r.st = "frei"; h.ui.ruf(r, texte.dank[randi() % texte.dank.size()]); S.ruf(3); S.fund(randi_range(8, 18)); return
	if r.st == "frei" and r.modus in ["weg", "neben", "steh", "ab"]:
		for w in h.wesen:
			if not w.lebt() or w.a.has("tier") or w.a.has("friedlich") or w.position.distance_squared_to(r.position) > (196.0 if r.wache else 121.0): continue
			r.feind = w; if w.opfer == null and w.st in ["ruhe", "geh"]: w.opfer = r; w.st = "jagd"; w.zorn = 8.0
			if r.wache: r.st = "kampf"; r.opfer = w; r.t = 0.0
			else: if r.modus != "flieh": r.vorher = r.modus; r.modus = "flieh"; r.mt = 0.0; if d < 26.0: h.ui.ruf(r, ["Hilfe!", "Nicht mich! Nimm den Korb!", "Zu Hilfe! Schnell! Bitte!"][randi() % 3])
			return
		if d < 7.0 and r.ruf_t < 0.0 and r.typ.has("gruss"):
			r.ruf_t = randf_range(25, 45); r.redet = 2.2; var f := int(S.d.ruf); var l: Array = texte.gefuerchtet if f < -30 else texte.verehrt if f > 45 and randf() < 0.5 else r.typ.gruss; h.ui.ruf(r, l[randi() % l.size()]); if f < -55 and not r.wache: r.angst()

# ── Gespräche ──
func sprich(b) -> bool:
	# wird am Anfang von Haupt.sprich gefragt; true = erledigt
	if not b is Reisender: return false
	h.partner = b; if b.e != null and b.e.id != "" and not b.e.aus and has_method("_r_" + b.e.id) and b.danke == "":
		if not b.reglos: b.st = "rede"; b.t = 0.0
		call("_r_" + b.e.id, b.e, b); return true
	b.st = "rede"; b.t = 0.0; if b.danke != "": sag(b, [b.danke]); return true
	_plausch(b); return true
func wer(b) -> Dictionary: return {"id": b.id, "seed": absi(hash(b.b.n)), "hoehe": 1.6 if b.b.beruf == "kind" else 1.25 if b.b.has("frau") else 0.85}
func sag(b, zeilen: Array, ende := Callable()) -> void:
	h.partner = b; h.ui.rede(b.b.n, zeilen, func(_a): if ende.is_valid(): ende.call(), wer(b))
func frag(b, zeilen: Array, frage: String, wahl: Array) -> void:
	var l := [frage]; l.append_array(wahl.filter(func(x): return x != null)); h.partner = b; h.ui.rede(b.b.n, zeilen + [l], Callable(), wer(b))
func text(n: String, zeilen: Array, ende := Callable()) -> void: h.partner = null; h.ui.rede(n, zeilen, func(_a): if ende.is_valid(): ende.call())
func _plausch(b: Reisender) -> void:
	var y := b.typ; if y.is_empty(): sag(b, ["Ein andermal. Mir zittern noch die Knie."]); return
	var f := int(S.d.ruf); if f < -45 and not b.wache: sag(b, [texte.gefuerchtet[randi() % texte.gefuerchtet.size()]]); return
	var z: Array = [y.nacht[randi() % y.nacht.size()]] if h.u.nacht() and randf() < 0.6 else (y.rede[randi() % y.rede.size()] as Array).duplicate(); var l: String = z.pop_back()
	frag(b, z, l, [["Was erzählt man sich so?", func(): sag(b, [geruecht()])], ["Zeig mir deine Ware.", func(): h.ui.laden(b.b.n, "h2")] if y.has("laden") else null,
		["Sing mir was. (3 Gold)", func(): _lied(b)] if y.k == "barde" and int(S.d.gold) >= 3 else null,
		["Hier, ein Stück Wegzehrung. (1 Fleisch)", func(): S.nimm("fleisch", -1); S.ruf(1); sag(b, ["Fleisch! Ich nehme alles zurück, was ich über dich gedacht habe."])] if S.hab("fleisch") > 0 and randf() < 0.5 and not b.wache else null,
		["Gold her. Sofort.", func(): _raub(b)] if not b.wache and b.b.beruf != "kind" else null, ["Gute Reise.", func(): pass]])
func _raub(b: Reisender) -> void:
	S.fund(randi_range(6, 18)); S.verbrechen(b.b.z, 30, "Straßenraub"); b.typ = b.typ.duplicate(); b.typ.erase("gruss"); b.danke = "Ich habe nichts mehr. Das warst DU."; b.st = "frei"; b.angst(); for q in h.leute.values(): if q != b and q.position.distance_to(b.position) < 24.0: q.angst()
func _lied(b: Reisender) -> void:
	S.d.gold = int(S.d.gold) - 3; var f := int(S.d.ruf); sag(b, ["♪ Es zog ein Held durch vier der Täler, die Schuhe schmutzig, der Beutel schmäler … ♪" if f > 12 else "♪ Es zog ein Schatten durch das Land, und wer ihn sah, der ward verbrannt … ♪ Zu ehrlich?" if f < -12 else "♪ Es zog ein Mensch, ich weiß nicht wer, die Straße hin, die Straße her … ♪ Werde berühmter, dann wird das Lied besser."])
func geruecht() -> String:
	var g: Array = bg().get_or_add("gehoert", []); var l := []; var p := h.held.position
	for k in texte.geheim: if not k in S.d.eier and not k in g: l.append(k)
	var o := []; for q in W.info.poi: if not q.id in S.d.orte and not q.id in ["schnee", "wunder", "kreis", "blitz"]: o.append(q)
	if l.size() and (o.is_empty() or randf() < 0.45): var k: String = l[randi() % l.size()]; g.append(k); return texte.geheim[k]
	if o.is_empty(): return "Du kennst hier inzwischen mehr Ecken als ich. Erzähl DU mir etwas."
	o.sort_custom(func(a, b): return Vector2(a.x - p.x, a.z - p.z).length() < Vector2(b.x - p.x, b.z - p.z).length()); var q: Dictionary = o[randi() % mini(3, o.size())]; var d := Vector2(q.x - p.x, q.z - p.z)
	return "%s? Von hier nach %s, gut %d Schritt. %s" % [q.name, HIMMEL[posmod(roundi(atan2(d.x, -d.y) / (TAU / 8.0)), 8)], roundi(d.length() / 50.0) * 50 + 50, texte.orte.get(q.id, "Ich war nie dort. Ich lebe gern.")]

func _gestorben(b: Reisender, vom_held: bool) -> void:
	if vom_held: bg()["morde"] = zaehl("morde") + 1; ansp = minf(1.0, ansp + 0.3)
	if b.e != null and not b.e.aus and not b.e.fertig: b.e.x["tot"] = true; if vom_held: _los(b.e); b.e.fertig = true
func _angegriffen(b: Reisender) -> void:
	if b.e != null and not b.e.aus and not b.e.fertig and not b.geist: _los(b.e); _entlass(b.e)

# ── Bausteine der Zwischenfälle ──
func _start(id: String, p: Vector3) -> Fall:
	var f := Fall.new(); f.id = id; f.p = p; f.z = h.gebiet; faelle.append(f); letzte = id; lauf_t = 0.0; naechst = randf_range(40, 70); kalt[id] = t + (600.0 if not ART[id].has("sch") else 900.0)
	if ART[id].has("sch"): schreckt = t + randf_range(200, 320)
	if ART[id].has("kl"): f.frei = true
	chronik.append([t, id, p.distance_to(h.held.position)]); call("_b_" + id, f); return f
func ausloesen(id: String, p = null) -> Fall:
	# für Prüfläufe und Kommandos: Ereignis sofort an einer Stelle erzeugen
	if p == null: p = _stelle(ART[id].ort, true)
	if p == null: p = _stelle("frei", true)
	if p == null: p = h._platz(h.held.position + Vector3(sin(h.held.yaw), 0, cos(h.held.yaw)) * 16.0)
	return _start(id, p)
func _bau(f: Fall, c: Callable) -> void: f.offen += 1; schlange.append([f, c])
func _m(f: Fall, n: String, m: String, off := Vector3.ZERO, halt := "steh", o := {}) -> void:
	_bau(f, func():
		var r := _mensch(n, m, h._platz(f.p + off, 0.4), o); r.e = f; r.halt = halt; r.yaw = atan2(h.held.position.x - r.position.x, h.held.position.z - r.position.z); f.b.append(r); if o.has("zeug"): r.fig.gib(o.zeug, o.get("kn", "weapon_R"))
		if not o.has("geist"): _laterne_an(r)
		if o.has("hp"): r.hp = o.hp; r.mhp = o.hp)
func _w(f: Fall, art: String, off: Vector3, still := true, opfer := -1) -> void:
	# still: kniet im Sinn von Wesen, also reglos und unangreifbar, bis _los ruft
	_bau(f, func():
		var w := h.setze(art, h._platz(f.p + off)); f.w.append(w); w.set_meta("beg", 1); w.yaw = atan2(h.held.position.x - w.position.x, h.held.position.z - w.position.z); w.fig.rotation.y = w.yaw
		if still: w.knie = true; w.fig.spiel("steh2" if w.fig.hat("steh2") else "steh")
		else: w.st = "jagd"; w.zorn = 20.0
		if opfer >= 0 and opfer < f.b.size(): w.opfer = f.b[opfer])
func _prop(f: Fall, netz, p: Vector3, y := 0.0, gr := 1.0, dreh := Vector3.ZERO, heb := 0.0) -> MeshInstance3D:   # heb: Höhe über dem Boden
	var m := MeshInstance3D.new(); m.mesh = h.u.modell(netz) if netz is String else netz; m.scale = Vector3.ONE * gr; m.rotation = dreh + Vector3(0, y, 0); m.visibility_range_end = 95.0; h.add_child(m); m.position = Vector3(p.x, W.H(p.x, p.z) + heb, p.z); f.n.append(m); return m
func _ding(f: Fall, p: Vector3, txt: String, r := 2.8) -> Dictionary: var d := h.ding({"p": Vector3(p.x, W.H(p.x, p.z), p.z), "art": "begegnung", "id": "beg_" + f.id, "txt": txt, "r": r, "e": f}); f.d.append(d); return d
func nutze(d: Dictionary) -> void: if d.has("e") and not d.e.aus and has_method("_n_" + d.e.id): call("_n_" + d.e.id, d.e, d)
func _los(f: Fall, opfer = null) -> void:
	for w in f.w: if is_instance_valid(w) and w.knie and not w.tot and not w.a.has("tier"): w.knie = false; w.opfer = opfer; w.st = "jagd"; w.t = 0.0; w.zorn = 25.0; w.heim = w.position; w.cd = randf_range(0.2, 0.9)
func _alle_tot(f: Fall) -> bool: return not f.w.any(func(w): return is_instance_valid(w) and not w.tot)
func _fern(f: Fall) -> float: return f.p.distance_to(h.held.position)
func _lohn(gold: int, ruf: int, xp: int) -> void:
	if gold > 0: S.fund(gold)
	if ruf != 0: S.ruf(ruf)
	if xp > 0: S.erfahrung(xp)
func _zahl(n: int) -> bool:
	if int(S.d.gold) < n: S.sag("So viel Gold hast du nicht."); return false
	S.d.gold = int(S.d.gold) - n; Ton.spiel("gold"); S.geaendert.emit(); return true
func _furcht() -> bool: return int(S.d.ruf) <= -25 or int(S.d.ruf) >= 40 or int(S.d.stufe) >= 8
func _entlass(f: Fall, dank := "") -> void:
	# Beteiligte gehen als gewöhnliche Reisende ihres Weges
	f.fertig = true
	for b in f.b: if is_instance_valid(b) and b.lebt() and not b in reisende:
		b.e = null; b.danke = dank; b.reglos = false; b.schau = null; reisende.append(b); b.v = 2.0 if b.b.beruf == "kind" else 1.35; var l := wegpunkte(b.position, 0.0, 30.0); b.halt = "steh"
		if l.size():
			var g: Array = l[0]
			for q in l: if punkt(q[0], q[1]).distance_squared_to(b.position) < punkt(g[0], g[1]).distance_squared_to(b.position): g = q
			b.wi = g[0]; b.pi = g[1]; b.ri = 1 if randf() < 0.5 else -1; b.modus = "weg"
		else: b.modus = "ab"
		b.vorher = b.modus
	f.b.clear()
func _puppe(w, dt: float, ziel: Vector3, v: float, clip: String) -> float:
	# führt ein ruhiggestelltes Wesen von Hand
	var l: float = w._geh(dt, ziel, v); w.position.y = W.H(w.position.x, w.position.z); w.fig.rotation.y = w.yaw; w.fig.spiel(clip); return l
func _schlag(f: Fall) -> bool: return h.held.st in ["schlag", "satz", "magie"] and _fern(f) < 9.0

# 1 Hilferuf im Wald: Wölfe, oder die Frau ist der Köder
func _b_hilfe(f: Fall) -> void:
	f.x["falle"] = randf() < 0.42; var a := randf() * TAU; _m(f, "Verängstigte Frau" if not f.x.falle else "Hilfsbedürftige Frau", ["f_5", "f_7", "f_1"][randi() % 3], Vector3.ZERO, "bet" if not f.x.falle else "stehf", {"hp": 170.0})
	if not f.x.falle: for i in 2 + int(int(S.d.stufe) > 3): _w(f, "wolf", Vector3(cos(a + i * 2.1), 0, sin(a + i * 2.1)) * 6.0)
func _s_hilfe(f: Fall, _dt: float) -> void:
	var b = f.b[0]; var d := _fern(f); if not is_instance_valid(b): f.fertig = true; return
	if f.s == 0 and d < 46.0: f.s = 1; S.sag("»Hilfe! Ist da jemand?«", "auftrag"); ton("stinger_gefahr" if randf() < 0.5 else "", "", 0.5)
	elif f.s == 1 and d < 25.0:
		h.ui.ruf(b, "Hier! Hier drüben!" if f.x.falle else "WÖLFE! Mach was!"); f.s = 2; if not f.x.falle: _los(f, b); ton("howl", "howl", 0.8, f.w[0].position)
	elif f.s == 2 and not f.x.falle and _alle_tot(f): f.s = 3; b.halt = "stehf"; h.ui.ruf(b, "Sind sie weg? Sind sie WIRKLICH weg?")
	elif f.s == 4 and _alle_tot(f): f.s = 5; b.halt = "bet"; h.ui.ruf(b, "Ich wurde gezwungen! Von mir selbst, aber trotzdem!")
func _r_hilfe(f: Fall, b: Reisender) -> void:
	if f.x.falle:
		if f.s >= 5:
			frag(b, [], "Gut. Du hast gewonnen. Und was machen wir jetzt mit mir?", [["Den Beutel her, und dann lauf.", func(): _lohn(35, 0, 10); _entlass(f, "Mein Beutel ist leer. Gratuliere.")], ["Such dir ehrliche Arbeit.", func(): _lohn(0, 5, 20); sag(b, ["Ehrliche Arbeit? Mit DIESEN Schuhen? … Na schön. Honighag sucht Imkerinnen."]); _entlass(f, "Ich bin auf dem Weg nach Honighag. Wirklich.")], ["Ich bringe dich zur Wache.", func(): _lohn(20, 3, 20); S.sag("Sie geht voraus. Sie kennt den Weg.", "auftrag"); _entlass(f, "Ja, ja. Zur Wache. Ich weiß, wo das ist.")]]); return
		var rufe := func(): f.s = 4; for i in 3: _w(f, "gauner", Vector3(cos(i * 2.1) * 9.0, 0, sin(i * 2.1) * 9.0), false)
		frag(b, ["Oh, dem Himmel sei Dank! Wölfe! Überall! Du musst mir … Moment. Du bist wirklich allein?"], "*Kein Wolf weit und breit. Ihre Schuhe sind sauber. Im Gebüsch hustet jemand.*", [
			["Drei Mann im Gebüsch. Einer davon erkältet.", func():
				_lohn(0, 0, 15); if _furcht(): sag(b, ["Verdammt, Rudi! … Jungs, das ist DER. Oder DIE. Egal, wir gehen. Hier, für die Umstände."]); _lohn(20, 0, 10); _entlass(f, "Kein Wort über Rudi.")
				else: h.ui.ruf(b, "Rudi, du Trottel! Los jetzt!"); rufe.call()],
			["Was kostet es, wenn wir das überspringen? (30 Gold)", func():
				if _zahl(30): sag(b, ["Ein Vergnügen, mit dir Geschäfte zu machen. Man trifft so selten jemanden mit Manieren."]); _entlass(f, "Beehre uns bald wieder.")
				else: h.ui.ruf(b, "Pleite? Dann eben anders."); rufe.call()],
			["Keine Angst, ich beschütze dich.", func(): h.ui.ruf(b, "Wie süß. JUNGS!"); ton("stinger_gefahr", "", 0.8); rufe.call()]]); return
	if f.s < 3: h.ui.ruf(b, "Nicht reden! WÖLFE!"); return
	frag(b, ["Ich wollte Pilze sammeln. PILZE. Kein Pilz der Welt ist das wert."], "Ich habe nicht viel, aber es gehört dir. Nimm es, bitte.", [["Danke, das nehme ich.", func(): _lohn(28, 4, 25); _entlass(f, "Ich esse nie wieder Pilze.")], ["Behalte es. Geh nach Hause.", func(): _lohn(0, 10, 35); S.nimm("blume", 2); sag(b, ["Dann nimm wenigstens die Kräuter. Die haben nicht gebissen."]); _entlass(f, "Du bist ein guter Mensch. Sag das ruhig weiter, ich tu es auch.")], ["War das alles?", func(): _lohn(40, -3, 15); _entlass(f, "Du hast meinen Beutel. Was willst du noch? Die Pilze?")]])

# 2 Holzfäller unter dem Stamm
func _b_holz(f: Fall) -> void:
	_m(f, "Holzfäller Veit", "m_bauer3", Vector3.ZERO, "lieg", {"wache": false})
	_bau(f, func(): var b: Reisender = f.b[0]; b.reglos = true; b.yaw = 0.0; var m := _prop(f, "baeume/tot_0", b.position + Vector3(-2.6, 0, -0.7), 0.0, 1.15, Vector3(0, 0, -PI / 2 + 0.06), 0.55); f.x["m"] = m)
func _s_holz(f: Fall, _dt: float) -> void:
	if f.s == 0 and _fern(f) < 32.0 and is_instance_valid(f.b[0]): f.s = 1; ton("knarren", "", 0.8, f.p); h.ui.ruf(f.b[0], "Hallo? Hier unten! Unter dem Baum!"); S.sag("Jemand flucht sehr ausführlich im Wald.")
func _r_holz(f: Fall, b: Reisender) -> void:
	var frei := func(gold: int, ruf: int, z: String): Ton.spiel("dig"); h.fx("staub", f.p); h.held.wackel = 0.4; var tw := create_tween(); tw.tween_property(f.x.m, "position", f.x.m.position + Vector3(0, -0.1, 2.2), 0.7); b.halt = "steh"; b.reglos = false; _lohn(gold, ruf, 25); S.nimm("holz", 3); sag(b, [z]); _entlass(f, "Der Baum und ich, wir sind quitt.")
	frag(b, ["Erst sagte ich: Der fällt nach links. Dann sagte der Baum: nein.", "Nichts gebrochen, glaube ich. Außer meinem Stolz."], "Kriegst du das Ding von mir runter?", [
		["Einen Hebel ansetzen (1 Holz)", func(): S.nimm("holz", -1); frei.call(15, 6, "Ein Hebel! Dreißig Jahre im Wald, und nie habe ich an einen Hebel gedacht.")] if S.hab("holz") > 0 else null,
		["Mit bloßen Händen anheben", func():
			if int(S.d.stufe) >= 4 or randf() < 0.5: frei.call(15, 6, "Mit den HÄNDEN! Du bist ja kein Mensch, du bist ein Ochse. Als Lob gemeint.")
			else: S.d.hp = maxf(5.0, S.d.hp - 12.0); h.ui.rot = 0.6; h.held.wackel = 0.4; sag(b, ["Au. AU. Jetzt liegt er wieder da, nur mit Schwung. Nochmal, aber diesmal mit Gefühl."])],
		["Was ist es dir wert?", func(): frei.call(45, -3, "Vierzig Gold. Ich liege unter einem BAUM, und du verhandelst. Meinetwegen, fünfundvierzig.")],
		["Ich hole Hilfe. Bestimmt.", func(): S.ruf(0 if f.x.has("log") else -4); f.x["log"] = 1; h.ui.ruf(b, "Das hat der Letzte auch gesagt!")]])

# 3 Verlaufenes Kind, 13 Wanderer sucht Schutz: Geleit ins nächste Dorf
func _b_kind(f: Fall) -> void: _m(f, "Kleine Jule" if randf() < 0.5 else "Kleiner Bruno", ["k_2", "k_1"][randi() % 2], Vector3.ZERO, "steh", {"kind": true, "hp": 60.0}); f.x["art"] = "kind"
func _s_kind(f: Fall, dt: float) -> void:
	if f.s == 0 and _fern(f) < 34.0: f.s = 1; S.sag("Irgendwo schluchzt ein Kind.", "auftrag"); h.ui.ruf(f.b[0], "Mama? … Papa? … Hund?")
	if f.s == 2: _geleit(f, dt)
func _r_kind(f: Fall, b: Reisender) -> void:
	if f.s == 2: sag(b, [["Sind wir bald da?", "Mein Bein ist müde. Das andere auch.", "Darf ich dein Schwert halten? Nur kurz. Nur am Griff. Nur am spitzen Ende."][randi() % 3]]); return
	frag(b, ["Ich hab mich nicht verlaufen. Das Dorf hat sich verlaufen."], "Bist du ein Ritter? Du riechst wie einer. Bringst du mich heim?", [
		["Komm, wir suchen dein Dorf.", func(): _folg(f, b); S.sag("Das Kind folgt dir. Bring es in ein Dorf.", "auftrag"); h.ui.ruf(b, "Ich führe! Du gehst vor!")],
		["Immer dem Weg nach, dann links.", func(): S.ruf(-2); sag(b, ["Links ist da, wo der Daumen … ach, egal. Ich schaff das."]); _entlass(f, "Ich zähle Bäume. Ich bin bei neun. Nach neun kommt nichts.")],
		["Hier, ein Trank gegen die Angst. (1 Heiltrank)", func(): S.nimm("trank", -1); S.ruf(3); _folg(f, b); S.sag("Das Kind folgt dir. Bring es in ein Dorf.", "auftrag"); h.ui.ruf(b, "Schmeckt nach Socke! Nochmal!")] if S.hab("trank") > 0 else null])
func _folg(f: Fall, b: Reisender) -> void: f.s = 2; f.frei = true; b.modus = "folge"; b.st = "frei"; f.x["weit"] = 130.0; f.x["rt"] = 12.0
func _geleit(f: Fall, dt: float) -> void:
	var b = f.b[0]; if not is_instance_valid(b) or not b.lebt(): f.fertig = true; S.sag("Du hättest besser aufpassen müssen.", "boese"); S.ruf(-6); return
	f.p = b.position; var d: float = b.position.distance_to(h.held.position); f.x.rt = float(f.x.rt) - dt
	if d > 55.0 and not f.x.has("fern"): f.x["fern"] = 1; S.sag("%s kommt nicht mehr hinterher." % b.b.n, "boese")
	elif d < 20.0: f.x.erase("fern")
	if f.x.rt < 0.0: f.x.rt = randf_range(18, 32); h.ui.ruf(b, (["Guck mal, ein Käfer!", "Ich kann rückwärts laufen. Guck! … Au.", "Erzähl mir was Gruseliges. Nein, doch nicht.", "Mein Papa ist stärker als du."] if f.x.art == "kind" else ["Mein Hut ist schon in Honighag. Ohne mich.", "War das der Wind oder ein Haus?", "Ich hasse Wetter. Jedes."])[randi() % 4 if f.x.art == "kind" else randi() % 3])
	var o := ort_nah(b.position, 6.0); if o.is_empty(): return
	if f.x.art == "kind": sag(b, ["DA! Da ist es! Das Dorf war die ganze Zeit HIER!", "*Aus einem Haus stürzt jemand, weint, lacht, schimpft und drückt dir einen Beutel in die Hand. Alles gleichzeitig.*"], func(): _lohn(60, 9, 50); S.nimm("trank", 1); Ton.spiel("quest"); bg()["kinder"] = zaehl("kinder") + 1; S.sag("Heil in %s angekommen" % o.dorf, "gross"))
	else: sag(b, ["Wände! Ein Dach! Ich könnte die Tür küssen. Ich tue es später, wenn keiner schaut.", "Nimm das. Bernstein, vom Sturm angespült. Mir hat er Glück gebracht: dich."], func(): _lohn(35, 7, 45); S.nimm("silber", 1); Ton.spiel("quest"); S.sag("Heil in %s angekommen" % o.dorf, "gross"))
	_entlass(f, "Ich bin wieder zu Hause! Fast." if f.x.art == "kind" else "Drinnen ist das neue Draußen."); b.modus = "ab"; b.vorher = "ab"

func _b_schutz(f: Fall) -> void: _m(f, "Durchnässter Wanderer", ["m_bauer4", "m_bauer7"][randi() % 2], Vector3.ZERO, "bet"); f.x["art"] = "mann"
func _s_schutz(f: Fall, dt: float) -> void:
	if f.s == 0 and _fern(f) < 28.0: f.s = 1; h.ui.ruf(f.b[0], "He! Du da! Bist du ein Dach?")
	if f.s == 2: _geleit(f, dt)
func _r_schutz(f: Fall, b: Reisender) -> void:
	if f.s == 2: sag(b, ["Weitergehen, bitte. Stehen bleiben ist bei diesem Wetter eine Todesart."]); return
	frag(b, ["Vorhin hat ein Blitz neben mir eingeschlagen. Dann noch einer. Ich glaube, er zielt."], "Ich finde das Dorf nicht mehr. Hast du etwas gegen die Kälte, oder wenigstens gegen die Richtung?", [
		["Komm mit, ich bringe dich ins Dorf.", func(): _folg(f, b); S.sag("Der Wanderer folgt dir. Bring ihn in ein Dorf.", "auftrag")],
		["Nimm mein Leder als Regendach. (2 Leder)", func(): S.nimm("leder", -2); _lohn(12, 6, 25); sag(b, ["Trocken! Von oben zumindest. Hier, mein letztes Gold, es war ohnehin nass."]); _entlass(f, "Unter Leder klingt Regen fast freundlich.")] if S.hab("leder") >= 2 else null,
		["Stell dich unter den höchsten Baum.", func(): S.ruf(-3); h.u.blitz = 0.7; Ton.spiel("thunder", 0.7); sag(b, ["Unter den … *Es donnert.* … Weißt du was? Ich glaube, du magst mich nicht."]); _entlass(f, "Ich habe den Baum gesehen. Er brennt jetzt.")]])

# 4 Ritter allein gegen Skelette
func _b_ritter(f: Fall) -> void:
	_m(f, "Ritter Adalbert", "m_ritter", Vector3.ZERO, "kampf", {"wache": true, "hp": 230.0}); for i in 3: _w(f, "skelett", Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 7.0)
func _s_ritter(f: Fall, _dt: float) -> void:
	var b = f.b[0]; if not is_instance_valid(b): f.fertig = true; return
	if f.s == 0 and _fern(f) < 34.0: f.s = 1; _los(f, b); ton("stinger_gefahr", "klirr", 0.6); h.ui.ruf(b, "Drei gegen einen! Das ist unfair! Für EUCH!")
	if f.s == 1:
		if b.lebt() and b.st != "kampf": for w in f.w: if is_instance_valid(w) and w.lebt(): b.opfer = w; b.st = "kampf"; b.t = 0.0; break
		if _alle_tot(f): f.s = 2; b.halt = "steh"; b.st = "frei"; h.ui.ruf(b, "Ha! … Gib mir einen Moment. Oder zehn.")
	if f.s < 3 and not b.lebt() and not b.tot: f.fertig = true
func _r_ritter(f: Fall, b: Reisender) -> void:
	if f.s < 2: h.ui.ruf(b, "Später! Ich bin beschäftigt!"); return
	frag(b, ["Ich hatte sie genau da, wo ich sie haben wollte. Rundherum."], "Trotzdem, ich stehe in deiner Schuld. Was darf es sein?", [
		["Dein Dank genügt.", func(): _lohn(0, 10, 45); sag(b, ["Dann hast du ihn. Und einen Ritter, der gut von dir spricht. Das ist hierzulande mehr wert als Gold."]); _entlass(f, "Ich erzähle jedem davon. In meiner Fassung waren es dreißig.")],
		["Etwas Eisen für meine Klinge.", func(): S.nimm("eisen", 3); S.nimm("kohle", 1); _lohn(0, 3, 35); _entlass(f, "Das war mein Ersatzhelm. Sag nichts.")],
		["Heldenrettung kostet fünfzig.", func(): _lohn(50, -3, 25); _entlass(f, "Fünfzig. Der Drache damals war billiger.")]])
# 5 Verletzter will Heilkraut
func _b_kraut(f: Fall) -> void: _m(f, "Verletzter Jägersmann", "m_bauer4", Vector3.ZERO, "bet"); f.x["w"] = 1
func _s_kraut(f: Fall, _dt: float) -> void:
	if f.s == 0 and _fern(f) < 26.0: f.s = 1; h.ui.ruf(f.b[0], "Kraut! Hast du Kraut? Heilkraut, meine ich.")
func _r_kraut(f: Fall, b: Reisender) -> void:
	frag(b, ["Ein Eber. Er kam von vorn, ich ging nach hinten, und dann waren wir uns doch noch einig."], "Heilkraut würde reichen. Es wächst überall hier, nur nicht in Kriechweite.", [
		["Heilkraut geben (1)", func(): S.nimm("blume", -1); h.fx("heil", b.position + Vector3(0, 1, 0)); _lohn(22, 6, 30); S.nimm("leder", 2); b.halt = "steh"; sag(b, ["Ah. Brennt wie Feuer. Also wirkt es. Nimm das Leder, der Eber braucht es nicht mehr."]); _entlass(f, "Ich gehe jetzt nach Hause und beleidige nie wieder einen Eber.")] if S.hab("blume") > 0 else null,
		["Heiltrank geben (1)", func(): S.nimm("trank", -1); h.fx("heil", b.position + Vector3(0, 1, 0)); _lohn(30, 10, 45); S.nimm("leder", 3); b.halt = "steh"; sag(b, ["Ein ganzer Trank? Für MICH? Meine Frau hätte gefeilscht."]); _entlass(f, "Mir geht es besser als vor dem Eber.")] if S.hab("trank") > 0 else null,
		["Ich suche dir welches.", func(): S.sag("Heilkraut wächst am Wegrand.", "auftrag"); h.ui.ruf(b, "Ich warte hier. Notgedrungen.")],
		["Deinen Beutel brauchst du wohl nicht mehr.", func(): S.fund(26); S.verbrechen(f.z, 35, "Raub an einem Verletzten"); f.fertig = true; b.danke = "Mögen dich alle Eber dieser Welt finden."; h.ui.ruf(b, "Schämst du dich nicht?")]])

# 6 Wegzoll
func _b_zoll(f: Fall) -> void: _bande(f, 3)
func _bande(f: Fall, n: int) -> void:
	var v := (h.held.position - f.p); v.y = 0; v = v.normalized(); var q := Vector3(-v.z, 0, v.x); for i in n: _w(f, "gauner", [v * 1.5, q * 2.6, -q * 2.6][i])
func _s_zoll(f: Fall, _dt: float) -> void:
	if f.s == 0 and _fern(f) < 24.0 and f.w.size(): f.s = 1; h.ui.ruf(f.w[0], "Halt! Wegzoll!")
	if f.s in [1, 2] and _schlag(f): _los(f); f.s = 3
	if f.s == 1 and h.ruhig and f.w.any(func(w): return is_instance_valid(w) and w.position.distance_to(h.held.position) < 4.6): f.s = 2; _zoll_rede(f)
	if f.s == 1 or f.s == 2: _blick(f)
	if f.s == 3 and _alle_tot(f): f.fertig = true; _lohn(20, 4, 20); S.sag("Der Weg ist wieder frei. Und zollfrei.", "auftrag")
	if f.s == 4: _abzug(f, _dt)
func _blick(f: Fall) -> void: for w in f.w: if is_instance_valid(w) and w.knie: var p := h.held.position; w.yaw = lerp_angle(w.yaw, atan2(p.x - w.position.x, p.z - w.position.z), 0.08); w.fig.rotation.y = w.yaw
func _abzug(f: Fall, dt: float) -> void:
	# Bande zieht ab und verschwindet außer Sicht
	var da := false
	for i in f.w.size():
		var w = f.w[i]; if not is_instance_valid(w) or w.tot: continue
		da = true; var p := h.held.position; _puppe(w, dt, w.position + (w.position - p).normalized() * 9.0 + Vector3(sin(i * 2.0), 0, cos(i * 2.0)) * 3.0, 4.4, "lauf"); var d: float = w.position.distance_to(p); if d > 48.0 or (d > 26.0 and verdeckt(w.position)): h.wesen.erase(w); w.queue_free()
	if not da: f.fertig = true
func _zoll_rede(f: Fall) -> void:
	var w0 = f.w[0]; h.partner = w0; var r := int(S.d.ruf); var preis := clampi(15 + int(int(S.d.gold) * 0.12), 15, 90); var we := {"seed": 7, "hoehe": 0.8}; bg()["zoll_tag"] = int(S.d.tag)
	var kampf := func(): f.s = 3; _los(f)
	h.ui.rede("Zöllner Kunz", ["Dieser Weg ist ab heute kostenpflichtig. Instandhaltung. Siehst du die Steine da? Die liegen da nicht von allein.", ["Macht %d Gold. Quittung gibt es keine, unser Schreiber kann nicht schreiben." % preis,
		["%d Gold zahlen" % preis, func():
			if _zahl(preis): h.ui.ruf(w0, "Gute Reise! Empfiehl uns weiter!"); f.fertig = true
			else: h.ui.ruf(w0, "Leere Taschen? Dann nehmen wir die Taschen."); kampf.call()],
		["Weißt du überhaupt, wer ich bin?", func():
			if _furcht(): h.partner = w0; f.s = 4; _lohn(25 if r < 0 else 0, 0 if r < 0 else 4, 25); h.ui.rede("Zöllner Kunz", ["Moment. Umhang. Flüsternde Klinge. … Oh nein." if r < 0 else "Die Leute sagen, du hättest einen Golem verprügelt. Wir sind nur zu dritt und keiner von uns ist ein Golem.", "Der Weg ist heute frei. Morgen auch. Wir ziehen um."], Callable(), we)
			else: h.ui.ruf(w0, "Nö. Los, Jungs!"); kampf.call()],
		["Und wer kontrolliert eure Genehmigung?", func():
			if randf() < 0.4 + 0.03 * int(S.d.stufe): h.partner = w0; f.s = 4; _lohn(0, 2, 30); h.ui.rede("Zöllner Kunz", ["Genehmigung? … Hat einer von euch eine Genehmigung? … Wir kommen wieder. Mit Papieren!"], Callable(), we)
			else: h.ui.ruf(w0, "Die hier. Sie hat eine Klinge."); kampf.call()],
		["Kämpfen", kampf]]], Callable(), we)

# 7 Wundertrank
func _b_trank(f: Fall) -> void:
	_m(f, "Magister Balduin", "m_adel", Vector3.ZERO, "steh2"); _bau(f, func(): _prop(f, "dinge/handcart_1", h._platz(f.p + Vector3(2.2, 0, 0.6), 0.9), 0.8); _prop(f, "dinge/barrel_a", h._platz(f.p + Vector3(-1.6, 0, 1.0), 0.5)))
func _s_trank(f: Fall, _dt: float) -> void:
	if f.s == 0 and _fern(f) < 24.0: f.s = 1; h.ui.ruf(f.b[0], "Balduins Wundertrank! Heilt alles außer Neugier!")
func _r_trank(f: Fall, b: Reisender) -> void:
	frag(b, ["Magister Balduin, Doktor der Alchemie, der Rechte und zweier linker Hände."], "Dieser Trank hier macht unverwundbar. Oder unsichtbar. Auf jeden Fall un-irgendwas. Zwanzig Gold!", [
		["Kaufen und austrinken (20 Gold)", func(): if _zahl(20): _trinke(f, b)],
		["Trink du zuerst.", func(): _lohn(0, 1, 25); S.nimm("trank", 1); sag(b, ["Ich? Äh. Ich hatte heute schon … *Er trinkt. Er wird grün. Er wird sehr grün.* … Siehst du? Farbenfroh.", "Hier, ein echter Trank. Als Schweigegeld. Bitte sag nichts über das Grün."]); _entlass(f, "*hicks* Mir geht es großartig. Welcher von euch dreien fragt?")],
		["Das ist Tümpelwasser. Da schwimmt ein Frosch.", func(): _lohn(18, 3, 20); sag(b, ["Das ist ein BEATMETER Frosch, und er ist die wichtigste Zutat! … Schon gut. Nimm das Gold und sei leise."]); _entlass(f, "Der Frosch heißt Hieronymus. Er ist beteiligt.")],
		["Kein Bedarf.", func(): h.ui.ruf(b, "Das sagen alle, bis sie Wunder brauchen!")]])
func _trinke(f: Fall, b: Reisender) -> void:
	Ton.spiel("potion"); h.fx("heil", h.held.position + Vector3(0, 1, 0)); var w := randi() % 4
	if w == 0: S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); S.erfahrung(30); sag(b, ["*Wärme bis in die Zehen. Du fühlst dich großartig.*", "Er … er wirkt? Er WIRKT! Was war denn da drin? WAS WAR DA DRIN?"])
	elif w == 1: h.held.fluch = 6.0; sag(b, ["*Es schmeckt nach Moos und schlechten Entscheidungen. Die Klinge kichert.*", "Das gehört so! Das ist der Heilschmerz! Ich muss jetzt gehen!"])
	elif w == 2: h.held.wackel = 1.0; S.erfahrung(15); sag(b, ["*Du kannst für einen Moment hören, was die Steine denken. Es ist nicht viel.*", "Und? UND? … Du schaust so komisch auf den Stein."])
	else: sag(b, ["*Wasser. Mit Frosch. Ohne Wunder.*", "Du bist jetzt unverwundbar. Bis dich jemand verwundet."])
	_entlass(f, "Umtausch ausgeschlossen!")

# 8 Streit um eine Kuh
func _b_kuh(f: Fall) -> void:
	_m(f, "Bauer Ruprecht", "m_bauer1", Vector3(1.9, 0, 0), "steh2"); _m(f, "Bäuerin Notburga", "f_6", Vector3(-1.9, 0, 0), "stehf"); _w(f, "kuh", Vector3(0, 0, 2.2))
	_bau(f, func(): for i in 2: f.b[i].schau = f.b[1 - i].position; f.b[i].reglos = true)
func _s_kuh(f: Fall, dt: float) -> void:
	f.x["rt"] = float(f.x.get("rt", 0.0)) - dt
	if f.w.size() and (not is_instance_valid(f.w[0]) or f.w[0].tot): f.fertig = true; return
	if _fern(f) < 22.0 and f.x.rt < 0.0: f.x.rt = 4.2; f.s += 1; h.ui.ruf(f.b[f.s % 2], ["MEINE Kuh!", "Sie hat MEINE Augen!", "Seit wann kannst du überhaupt melken?", "Ich hab sie großgezogen!", "Du hast sie großGEREDET!"][randi() % 5]); if randf() < 0.3: Ton.bei("moo", f.w[0].position, 0.7)
func _r_kuh(f: Fall, _b: Reisender) -> void:
	var a: Reisender = f.b[0]; var b: Reisender = f.b[1]; if not is_instance_valid(a) or not is_instance_valid(b): _entlass(f); return
	var ende := func(x: Reisender, z: Array, d1: String, d2: String): Ton.bei("moo", f.p, 0.8); sag(x, z); var k = f.w[0]; _entlass(f); a.danke = d1; b.danke = d2; if is_instance_valid(k): k.knie = false; k.heim = k.position
	frag(a, ["Gut, dass jemand kommt! Diese Frau behauptet, das sei IHRE Kuh!", "Weil es meine IST. Sie hört auf »Berta«! *Die Kuh hört auf nichts.*"], "Du siehst unparteiisch aus. Und bewaffnet. Entscheide du!", [
		["Die Kuh gehört Ruprecht.", func(): _lohn(20, 1, 20); ende.call(a, ["HA! Hier, zwanzig Gold für dein scharfes Auge. Berta, wir gehen! … Berta? … BERTA!"], "Gerechtigkeit gibt es noch. Man muss sie nur bezahlen.", "Richter! Pah. Ich spucke auf den Boden, auf dem du gehst.")],
		["Die Kuh gehört Notburga.", func(): _lohn(8, 3, 20); S.nimm("fleisch", 2); ende.call(b, ["Siehst du, Ruprecht? Sogar Fremde sehen es. Hier, ein Stück Schinken. Nicht von Berta! Von Bertas … Bekanntem."], "Ich hatte sie nur geliehen. Seit vier Jahren.", "Berta lässt grüßen.")],
		["Dann teilen wir sie. In der Mitte.", func(): _lohn(0, 7, 45); S.nimm("silber", 1); ende.call(b, ["NEIN! Dann soll er sie haben, der Ochse, nur tu ihr nichts!", "*Ruprecht schweigt lange.* … Sie gehört ihr. Ich wollte bloß nicht verlieren. Nimm das hier, das war klug. Unheimlich, aber klug."], "Ich habe heute etwas gelernt. Ich mag es nicht.", "Du hättest es nicht getan. Oder? ODER?")],
		["Lasst die Kuh entscheiden.", func(): _lohn(0, 4, 30); ende.call(a, ["*Beide rufen. Die Kuh sieht beide an. Dann geht sie zu dir.*", "… Das gilt nicht. Das GILT nicht!"], "Von einer Kuh gedemütigt. Das ist neu.", "Berta hat schon immer Fremde gemocht.")],
		["Macht das unter euch aus.", func(): h.ui.ruf(b, "Feigling! Du auch, Ruprecht!")]])

# 9 Die verfluchte Braut
func _b_braut(f: Fall) -> void: _m(f, "Die wartende Braut", "f_4", Vector3.ZERO, "stehf", {"geist": 1})
func _s_braut(f: Fall, dt: float) -> void:
	var b = f.b[0]; if not is_instance_valid(b): f.fertig = true; return
	if f.s == 0 and _fern(f) < 30.0: f.s = 1; ton("fluester", "fluester", 1.0, f.p); S.sag("Jemand summt einen Hochzeitsmarsch. Sehr langsam.")
	if f.s == 9: f.x["a"] = float(f.x.get("a", 0.9)) - dt * 0.6; b.fig.geist_a(maxf(0.0, f.x.a)); if f.x.a <= 0.0: _mensch_weg(b); f.b.clear(); f.fertig = true
func _r_braut(f: Fall, b: Reisender) -> void:
	if f.s == 9: return
	var weg := func(): f.s = 9; b.stumm = true; b.st = "geht"; h.fx("seele", b.position + Vector3(0, 1.2, 0)); Ton.bei("ghost", b.position, 0.7)
	frag(b, ["Er kommt gleich. Er hat nur sein Pferd vergessen. Vor sechzig Jahren.", "Der Kuchen ist inzwischen ein wenig trocken."], "Die Musik spielt schon so lange. Tanzt du mit mir, bis er da ist?", [
		["Tanzen", func(): h.held.wackel = 0.5; h.held.fluch = 5.0; _lohn(0, 4, 50); S.nimm("essenz", 2); sag(b, ["*Ihre Hand ist kalt wie Brunnenwasser. Ihr dreht euch, und einen Takt lang stehen die Ruinen wieder.*", "Du trittst mir auf den Schleier. Das hat er auch immer getan. … Danke. Ich glaube, ich gehe jetzt voraus."], weg)],
		["Ihr einen Ring aus Mondsilber geben (1)", func(): S.nimm("silber", -1); bg()["braut"] = 1; _lohn(80, 10, 90); S.nimm("essenz", 3); Ton.spiel("quest"); sag(b, ["Ein Ring. Er passt. … Er passt!", "*Sie lacht, zum ersten Mal seit sechzig Jahren. Wo sie stand, liegt ein Beutel: die Mitgift.*"], weg); S.sag("Erlöst", "gross")] if S.hab("silber") > 0 else null,
		["Er kommt nicht mehr.", func():
			h.partner = null; if S.d.opt.schreck: _gesicht_an("f_4")
			else: ton("ghost", "ghost", 1.0)
			h.held.fluch = 5.0; S.erfahrung(20); weg.call()],
		["Ich warte ein Stück mit dir.", func(): _lohn(0, 3, 30); S.d.mp = S.max_mp(); sag(b, ["*Ihr schweigt gemeinsam. Es ist das netteste Gespräch der Woche.*", "Ich warte schon noch. Aber heute war es kürzer."], weg)]])

# 10 Irrlichter
func _b_irrlicht(f: Fall) -> void:
	_bau(f, func():
		var n := Node3D.new(); h.add_child(n); f.n.append(n); f.x["n"] = n; n.position = f.p + Vector3(0, 1.3, 0); for i in 3: var l: Node3D = h.u.leuchtpunkt(Color(0.45, 0.95, 0.75), 1.1 - i * 0.25); n.add_child(l)
		var y := h.held.yaw + randf_range(-0.7, 0.7); f.x["gut"] = randf() < 0.6; f.x["ziel"] = f.p + Vector3(sin(y), 0, cos(y)) * 35.0; f.x["weit"] = 170.0
		for i in 12: var a := y + (i - 6) * 0.35; var q := f.p + Vector3(sin(a), 0, cos(a)) * randf_range(55, 75); if _taugt(q): f.x.ziel = q; break)
func _s_irrlicht(f: Fall, dt: float) -> void:
	var n: Node3D = f.x.n; var p := h.held.position; var d := n.position.distance_to(p)
	for i in 3: n.get_child(i).position = Vector3(sin(f.t * (1.3 + i * 0.4) + i * 2.0) * 0.8, sin(f.t * 1.9 + i) * 0.4, cos(f.t * (1.1 + i * 0.3) + i) * 0.8)
	if f.s == 0 and d < 22.0: f.s = 1; S.sag("Drei Lichter tanzen vor dir. Sie warten.", "auftrag"); ton("kichern", "fluester", 0.4, n.position, 0.3)
	if f.s == 1:
		var v: Vector3 = f.x.ziel - n.position; v.y = 0; var l := v.length()
		if d < 11.0 and l > 1.0: n.position += v / l * minf(l, dt * lerpf(7.2, 2.0, clampf((d - 5.0) / 6.0, 0, 1))) + Vector3(-v.z, 0, v.x) / l * sin(f.t * 1.4) * dt * 1.6
		n.position.y = lerpf(n.position.y, maxf(W.H(n.position.x, n.position.z), 0.3) + 1.3, minf(1.0, dt * 4)); f.p = n.position
		if l < 1.5 and d < 6.0:
			f.s = 2
			if f.x.gut: S.sag("Die Lichter kreisen über einer Stelle im Boden."); f.x["d"] = _ding(f, n.position, "Unter den Lichtern graben")
			else: _irr(f, n)
	elif f.s == 3: if _alle_tot(f): f.fertig = true
func _irr(f: Fall, n: Node3D) -> void:
	f.s = 3; n.visible = false; ton("kichern", "ghost", 1.0); h.held.fluch = 6.0; h.fx("platsch", h.held.position); S.sag("Schlamm bis zu den Knien. Die Lichter waren kein Wegweiser, sondern ein Witz.", "boese"); for i in 2: _w(f, "skelett", Vector3(4 - i * 8, 0, 3), false)
func _n_irrlicht(f: Fall, d: Dictionary) -> void:
	h._weg(d); Ton.spiel("dig"); h.fx("funken", d.p + Vector3(0, 0.6, 0)); _lohn(randi_range(40, 75), 0, 35); S.nimm("silber" if randf() < 0.5 else "essenz", 2); ton("stinger_fund", "quest", 0.8); S.sag("Die Lichter verbeugen sich und gehen aus."); f.x.n.visible = false; f.fertig = true

# 11 Bär jagt Imker
func _b_imker(f: Fall) -> void:
	_m(f, "Imker Balthasar", "m_bauer7", Vector3.ZERO, "steh", {"hp": 150.0}); _w(f, "baer", Vector3(8, 0, 0)); _bau(f, func(): f.b[0].ziel = f.b[0].position; f.b[0].modus = "kreis"; f.w[0].heim = f.p; _prop(f, "dinge/barrel_a", f.p, 0, 0.7))
func _s_imker(f: Fall, dt: float) -> void:
	var b = f.b[0]; if not is_instance_valid(b): f.fertig = true; return
	if f.s < 2 and is_instance_valid(f.w[0]) and f.w[0].knie:
		_puppe(f.w[0], dt, b.position, 4.3, "lauf")
		if f.s == 0 and _fern(f) < 32.0: f.s = 1; f.t = 0.0; h.ui.ruf(b, "Es ist nur HONIG! Du kannst ihn HABEN!"); Ton.bei("roar", f.w[0].position, 0.8)
		if f.s == 1 and (_fern(f) < 14.0 or f.t > 14.0): f.s = 2; _los(f, b if _fern(f) > 14.0 else null)
	if f.s == 2 and _alle_tot(f): f.s = 3; b.modus = "steh"; b.st = "frei"; h.ui.ruf(b, "Ist er … schläft er? Sag, dass er schläft.")
func _r_imker(f: Fall, b: Reisender) -> void:
	if f.s < 3:
		if S.hab("fleisch") > 0 and f.s > 0 and f.w[0].lebt():
			frag(b, [], "Keine Zeit! BÄR! Tu was! Wirf was!", [["Dem Bären Fleisch hinwerfen (1)", func():
				S.nimm("fleisch", -1); _lohn(0, 5, 35); var w = f.w[0]; if is_instance_valid(w): w.knie = true; w.opfer = null
				f.s = 3; f.x["satt"] = 1; b.modus = "steh"; S.sag("Der Bär schnuppert, frisst und vergisst euch beide.")], ["Ich mach das.", func(): pass]])
		else: h.ui.ruf(b, "NICHT JETZT!")
		return
	frag(b, ["Dreißig Jahre halte ich Bienen. Gestochen: viertausendmal. Gebissen: heute fast."], "Hier, Honig! Hilft gegen Wunden, Husten und Bären, die nicht hinsehen.", [["Danke.", func(): S.nimm("trank", 2); _lohn(15, 6, 40); _entlass(f, "Ich pflanze jetzt Rüben. Rüben verfolgt keiner.")], ["Behalt ihn. Nimm lieber stärkere Fässer.", func(): _lohn(0, 10, 45); S.nimm("holz", 3); _entlass(f, "Stärkere Fässer. Dass ich da nicht draufkam.")]])

# 12 Jäger und Reh
func _b_jaeger(f: Fall) -> void:
	_m(f, "Jäger Wieland", "m_bauer5", Vector3.ZERO, "steh3", {"zeug": "w_bogen", "kn": "weapon_bow"}); _bau(f, func(): var b: Reisender = f.b[0]; b.reglos = true; var v := (f.p - h.held.position).normalized(); b.schau = f.p + v * 10.0)
func _s_jaeger(f: Fall, dt: float) -> void:
	var b = f.b[0]; if not is_instance_valid(b): f.fertig = true; return
	if f.s == 0 and _fern(f) < 15.0: f.s = 1; h.ui.ruf(b, "Pssst!")
	if f.s != 2: return
	if f.w.is_empty() or not is_instance_valid(f.w[0]): return
	var w = f.w[0]; f.x["r"] = float(f.x.r) + dt; if w.tot: return
	var l := _puppe(w, dt, f.x.ziel, 1.1, "geh"); if l < 0.8: w.fig.spiel("steh2")
	if f.x.r > 2.5 and h.held.tempo > 0.8 and w.position.distance_to(h.held.position) < 26.0:
		w.knie = false; w.st = "flucht"; w.t = 0.0; f.s = 3; f.x["ergebnis"] = "weg"; h.ui.ruf(b, "… Da läuft es. Danke. Vielen Dank."); b.schau = null; b.reglos = false; return
	if f.x.r > 11.0 or (l < 0.8 and f.x.r > 6.0):
		f.s = 3; f.x["ergebnis"] = "da"; b.schau = w.position; b.fig.in_zeit("schuss", 0.9); b.halt = "steh"; Ton.bei("swing", b.position, 0.8); w.knie = false; w.treffer(9999.0, b.position, false); h.ui.ruf(b, "Hab dich."); b.reglos = false; b.schau = null
func _r_jaeger(f: Fall, b: Reisender) -> void:
	if f.s < 2:
		frag(b, [], "Leise! Da vorn kommt gleich ein Reh. Steh still wie ein Baum, dann teilen wir.", [
			["*still stehen wie ein Baum*", func(): f.s = 2; f.x["r"] = 0.0; var v: Vector3 = (b.schau - f.p).normalized(); var q := Vector3(-v.z, 0, v.x); f.x["ziel"] = h._platz(f.p + v * 9.0); _w(f, "reh", v * 14.0 + q * 11.0); S.sag("Nicht bewegen …", "auftrag")],
			["LAUF, REH, LAUF!", func(): _lohn(0, 2, 15); f.s = 3; sag(b, ["…", "Drei Stunden. Drei STUNDEN lag ich hier. Weißt du, was in meinem Stiefel wohnt? Ich auch nicht."]); _entlass(f, "Sprich mich nicht an.")],
			["Weitermachen.", func(): pass]]); return
	if f.s == 2: h.ui.ruf(b, "Pssst!!"); return
	if f.x.get("ergebnis", "") == "da": S.nimm("fleisch", 2); S.nimm("leder", 2); _lohn(0, 3, 30); sag(b, ["Du warst ein sehr guter Baum. Ich habe kurz überlegt, dich zu fällen.", "Hier ist deine Hälfte. Die schwerere, ich habe noch einen Weg."]); _entlass(f, "Falls du einmal als Baum arbeiten willst: Ich kenne Leute.")
	else: S.erfahrung(5); sag(b, ["Bäume husten nicht. Bäume gehen nicht spazieren. Du warst ein miserabler Baum."]); _entlass(f, "Geh weg, Baum.")

# 14 Bettler, der sich erinnert
func _b_bettler(f: Fall) -> void: _m(f, "Bettler Krispin", "m_alter", Vector3.ZERO, "bet")
func _s_bettler(f: Fall, _dt: float) -> void:
	if f.s == 0 and _fern(f) < 14.0: f.s = 1; h.ui.ruf(f.b[0], "Eine milde Gabe? Auch eine strenge nehme ich.")
func _r_bettler(f: Fall, b: Reisender) -> void:
	var m := func(n: int): bg()["bettler"] = n; bg()["bettler_tag"] = int(S.d.tag); bg()["bettler_ruhe"] = 0
	frag(b, ["Ich war einmal ein reicher Mann. Dann kam ein Würfelbecher, und dann noch einer."], "Hast du etwas übrig? Ich vergesse keinen, der gibt. Und keinen, der tritt.", [
		["5 Gold geben", func(): if _zahl(5): m.call(5); _lohn(0, 2, 8); sag(b, ["Fünf! Damit komme ich bis zum nächsten Wirtshaus. Und nicht daran vorbei."]); _entlass(f, "Fünf Gold. Ich hab sie noch. Fast.")],
		["25 Gold geben", func(): if _zahl(25): m.call(25); _lohn(0, 7, 25); sag(b, ["Fünfundzwanzig? Das ist … Warte. Dein Gesicht. Ich merke es mir. Ich habe einen Plan, weißt du. Diesmal ohne Würfel."]); _entlass(f, "Du wirst noch von mir hören. Im guten Sinn.")] if int(S.d.gold) >= 25 else null,
		["Nichts geben", func(): h.ui.ruf(b, "Auch gut. Der Regen gibt wenigstens Wasser."); f.fertig = true],
		["Nach dem Napf treten", func(): m.call(-1); S.ruf(-8); Ton.spiel("klirr"); S.fund(2); sag(b, ["*Zwei Münzen rollen dir vor die Füße. Er sammelt den Rest auf, ohne dich anzusehen.*", "Dein Gesicht. Ich merke es mir."]); _entlass(f, "Wir sehen uns wieder.")]])
func _b_bettler2(f: Fall) -> void: _m(f, "Kaufmann Krispin", "m_adel", Vector3.ZERO, "steh2"); _bau(f, func(): _prop(f, "dinge/handcart_1", h._platz(f.p + Vector3(2.4, 0, 0), 0.9), 0.4))
func _s_bettler2(f: Fall, _dt: float) -> void: if f.s == 0 and _fern(f) < 20.0: f.s = 1; h.ui.ruf(f.b[0], "DU! Bleib stehen! Im guten Sinn!")
func _r_bettler2(f: Fall, b: Reisender) -> void:
	bg()["bettler_ruhe"] = 1; sag(b, ["Du erkennst mich nicht? Krispin! Der mit dem Napf! Ich habe jetzt einen Karren. Und Zähne!", "Deine fünfundzwanzig Gold habe ich in Zwiebeln gesteckt. Zwiebeln! Niemand hat je an Zwiebeln geglaubt.", "Hier. Dein Anteil. Sag nicht nein, sonst weine ich, und diesmal liegt es nicht an der Ware."], func(): _lohn(130, 5, 60); S.nimm("silber", 2); S.nimm("trank", 2); ton("stinger_fund", "level", 0.9); S.sag("Krispin hat dich nicht vergessen", "gross")); _entlass(f, "Zwiebeln! Merk dir das: Zwiebeln.")
func _b_bettler3(f: Fall) -> void: _m(f, "Krispin", "m_alter", Vector3.ZERO, "steh", {"hp": 60.0}); for i in 2: _w(f, "gauner", Vector3(2.2 - i * 4.4, 0, 0.8))
func _s_bettler3(f: Fall, _dt: float) -> void:
	if f.s < 2: _blick(f); if _schlag(f): _los(f); f.s = 2
	if f.s == 0 and _fern(f) < 8.0 and h.ruhig and is_instance_valid(f.b[0]) and f.b[0].lebt():
		f.s = 1; bg()["bettler_ruhe"] = 1; var b: Reisender = f.b[0]; frag(b, ["Dein Gesicht. Ich sagte doch, ich merke es mir. Das hier sind meine neuen Freunde."], "Sie hatten auch mal einen Napf. Möchtest du dich entschuldigen?", [
			["Es tut mir leid. (40 Gold)", func():
				if _zahl(40): S.ruf(6); f.s = 4; sag(b, ["Hm. Du meinst es sogar ernst. Das verdirbt mir jetzt den ganzen Tag."]); _entlass_nur(f, "Wir sind quitt.")
				else: _los(f); f.s = 2],
			["Der Napf stand im Weg.", func(): h.ui.ruf(b, "Falsche Antwort."); _los(f); f.s = 2; b.modus = "ab"; b.v = 3.5]])
	if f.s == 2 and _alle_tot(f): f.fertig = true; _lohn(15, 0, 20)
	if f.s == 4: _abzug(f, _dt)
func _entlass_nur(f: Fall, dank: String) -> void: _entlass(f, dank); f.fertig = false

# 15 Schatzsucher am Grabloch
func _b_grabloch(f: Fall) -> void:
	_m(f, "Schatzsucher Ignaz", "m_bauer6", Vector3(0, 0, 1.3), "ernte", {"zeug": "zeug_shovel"})
	_bau(f, func(): _grube(f, f.p, 0.9); f.b[0].reglos = true; f.b[0].schau = f.p; f.x["gut"] = randf() < 0.55)
func _grube(f: Fall, p: Vector3, r: float) -> void:
	if not _netz.has("grube"):
		var c := CylinderMesh.new(); c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 0.02; c.radial_segments = 14; c.rings = 0; c.material = _farbe(Color(0.035, 0.025, 0.02), 1.0); _netz["grube"] = c; var s := SphereMesh.new(); s.radius = 0.6; s.height = 0.55; s.radial_segments = 10; s.rings = 5; s.material = _farbe(Color(0.17, 0.115, 0.075), 1.0); _netz["haufen"] = s
	var m := _prop(f, _netz.grube, p, 0, r, Vector3.ZERO, 0.05); m.basis = Basis(Quaternion(Vector3.UP, W.nrm(p.x, p.z))) * Basis().scaled(Vector3(r * 1.3, 1, r * 0.8)); m.cast_shadow = 0; for i in 3: _prop(f, _netz.haufen, p + Vector3(cos(i * 1.9 + 2.5) * r * 1.6, 0, sin(i * 1.9 + 2.5) * r * 1.3), i, r * (1.0 - i * 0.15), Vector3.ZERO, -0.05)
func _s_grabloch(f: Fall, _dt: float) -> void:
	if f.s == 0 and _fern(f) < 20.0: f.s = 1; Ton.bei("dig", f.p, 0.9); h.ui.ruf(f.b[0], "Noch ein Fuß. Oder zwei. Höchstens neun.")
	if f.s == 2 and _alle_tot(f): f.s = 3; f.b[0].modus = "steh"; h.ui.ruf(f.b[0], "Das stand NICHT auf der Karte!"); _lohn(30, 4, 25); S.nimm("essenz", 1); _entlass(f, "Ab morgen sammle ich Pilze. Pilze stehen nicht auf.")
func _r_grabloch(f: Fall, b: Reisender) -> void:
	if f.s >= 2: h.ui.ruf(b, "Hinter dir! Oder vor dir! ÜBERALL!"); return
	var grab := func(teil: float):
		for i in 3: get_tree().create_timer(i * 0.35).timeout.connect(func(): Ton.spiel("dig", 0.8))
		h.fx("staub", f.p); if f.x.gut: ton("stinger_fund", "quest", 0.8); S.nimm("silber", 1); _lohn(int(70 * teil), 0, 30); sag(b, ["*Klonk.* Hast du das gehört? KLONK! Zwanzig Jahre warte ich auf dieses Klonk!", "Eine Kiste! Mit Gold! Und einem Zettel: »Bitte wieder zumachen.« … Den lesen wir nicht."]); _entlass(f, "Klonk. Das schönste Wort der Welt.")
		else: f.s = 2; h.held.wackel = 0.7; ton("stinger_gefahr", "rumble", 0.8); h.ui.ruf(b, "Das ist kein Schatz! Das hat FINGER!"); b.halt = "steh"; b.modus = "ab"; for i in 2: _w(f, "skelett", Vector3(1.5 - i * 3, 0, -1.5), false)
	frag(b, ["Psst. Schatz. Genau hier. Die Karte habe ich von einem Mann mit sehr ehrlichem Bart."], "Graben ist nur so einsam. Hilfst du mir?", [
		["Halbe-halbe. Rück zur Seite.", func(): grab.call(0.7)], ["Achtzig zu zwanzig. Für mich.", func(): S.ruf(-1); grab.call(1.1)],
		["Das ist ein Grab, Ignaz.", func(): _lohn(0, 5, 25); sag(b, ["Ein … oh. Da steht ja auch ein Name. Ich dachte, das sei die Adresse.", "Ich schaufle es wieder zu. Hier, die Kohle aus meiner Tasche. Ich brauche Licht in meinem Leben, kein dunkles Loch."]); S.nimm("kohle", 2); _entlass(f, "Ich habe mich bei ihm entschuldigt. Er war sehr verständnisvoll.")],
		["Viel Erfolg.", func(): pass]])

# 16 Der Barde sucht einen Helden
func _b_barde(f: Fall) -> void: _m(f, "Barde Leopold", "m_adel", Vector3.ZERO, "jubel")
func _s_barde(f: Fall, _dt: float) -> void: if f.s == 0 and _fern(f) < 18.0: f.s = 1; h.ui.ruf(f.b[0], "♪ … und dann … ♪ Verflixt. Was reimt sich auf Schwert?")
func _r_barde(f: Fall, b: Reisender) -> void:
	var r := int(S.d.ruf); b.halt = "steh2"
	frag(b, ["Ein Held! Oder ein Schurke! Beides verkauft sich. Ich brauche eine Ballade bis morgen Abend."], "Schnell: Was war deine größte Tat?" if r > -20 else "Man sagt ja Schlimmes über dich. Stimmt es? Ich hoffe, es stimmt.", [
		["Die Wahrheit erzählen", func(): _lohn(10 + int(S.d.getoetet) + 5 * (S.d.orte as Array).size(), 2, 20); sag(b, ["Hm. Viel Laufen. Viele Treppen. Ein Huhn. … Ehrlich gesagt, das ist besser als erwartet. Hier, dein Honorar."]); _entlass(f, "Strophe drei ist über deine Schuhe.")],
		["Maßlos übertreiben", func(): _lohn(0, 8 if randf() < 0.65 else -5, 15); sag(b, ["ZWÖLF Drachen? Mit einem LÖFFEL? Das glaubt mir keiner. Das singe ich überall!"]); _entlass(f, "♪ Zwölf Drachen und ein Löffel nur … ♪")],
		["Sing lieber über mein Schweigen.", func(): _lohn(0, 3, 25); sag(b, ["♪ … ♪", "*Er schweigt eine ganze Minute. Es ist sein bestes Lied.*"]); _entlass(f, "Sag nichts. Genau so.")]])

# 17 Fuchs in der Falle, und sein Dank
func _b_falle(f: Fall) -> void: _w(f, "fuchs", Vector3.ZERO); _bau(f, func(): var w = f.w[0]; f.p = w.position; _netz_falle(); _prop(f, _netz.falle, f.p, 0.4); f.x["d"] = _ding(f, f.p, "Nach dem Fuchs sehen"))
func _s_falle(f: Fall, _dt: float) -> void: if f.s == 0 and _fern(f) < 18.0: f.s = 1; S.sag("Etwas winselt im Unterholz."); Ton.bei("bark", f.p, 0.35, 0.6)
func _n_falle(f: Fall, d: Dictionary) -> void:
	var w = f.w[0]; if not is_instance_valid(w): h._weg(d); f.fertig = true; return
	h.partner = null; h.ui.rede("Fuchs in der Falle", [["*Ein Fuchs, die Pfote im Eisen. Er sieht dich an wie jemand, der Schlimmeres erwartet.*", ["Die Falle öffnen", func(): h._weg(d); Ton.spiel("klirr"); w.knie = false; w.st = "flucht"; w.t = 0.0; bg()["fuchs"] = 1; _lohn(0, 3, 20); f.fertig = true; S.sag("Er hinkt drei Schritte, dreht sich um und nickt. Füchse nicken nicht. Dieser schon.")],
		["Das Fell nehmen", func(): h._weg(d); w.knie = false; w.treffer(999.0, h.held.position, false); S.nimm("leder", 1); S.ruf(-2); f.fertig = true], ["Weitergehen", func(): pass]]])
func _b_fuchs2(f: Fall) -> void: _w(f, "fuchs", Vector3.ZERO); _bau(f, func(): f.p = f.w[0].position; _prop(f, "dinge/sack_1", f.p + Vector3(0.6, 0, 0.4), 0.7, 0.7); f.x["d"] = _ding(f, f.p + Vector3(0.6, 0, 0.4), "Das Mitbringsel des Fuchses ansehen"))
func _s_fuchs2(f: Fall, _dt: float) -> void:
	if f.s == 0 and _fern(f) < 13.0: f.s = 1; S.sag("Ein Fuchs sitzt am Wegrand. Er hinkt ein wenig."); if is_instance_valid(f.w[0]): f.w[0].knie = false; f.w[0].st = "flucht"; f.w[0].t = 0.0
func _n_fuchs2(f: Fall, d: Dictionary) -> void: h._weg(d); bg()["fuchs"] = 2; text("Ein Beutel im Laub", ["*Drei Hühnerfedern, ein einzelner Handschuh, etwas Mondsilber. Der Fuchs hat sein Bestes gegeben.*"], func(): S.nimm("silber", 2); _lohn(33, 0, 30); ton("stinger_fund", "quest", 0.8)); f.fertig = true

# 18, 19 kleine Funde
func _b_brief(f: Fall) -> void: _bau(f, func(): _prop(f, "dinge/skeleton_propped", f.p, randf() * TAU); f.x["d"] = _ding(f, f.p, "Den Brief des Toten lesen"))
func _n_brief(f: Fall, d: Dictionary) -> void:
	h._weg(d); var i := zaehl("brief") % 4; bg()["brief"] = i + 1
	text("Vergilbter Brief", [["»Tag 1: Ich warte hier auf die anderen. Tag 2: Ich warte. Tag 9: Ich glaube, WIR waren die anderen.«"], ["»Liebe Mutter, das Abenteuer läuft gut. Bitte schick Socken. Und Verbandszeug. Und jemanden.«"], ["»An den Finder: Mein Gold gehört dir. Mein Fluch leider auch. War nur Spaß. Es gibt gar keinen Fl«"], ["»Merke: Pilze mit Punkten NICHT essen. Merke 2: Auch nicht die ohne. Merke 3:«"]][i] + ["*In der Westentasche klimpert es noch.*"], func(): _lohn(randi_range(18, 40), 0, 20); if randf() < 0.4: S.nimm("essenz", 1)); f.fertig = true
func _b_stein(f: Fall) -> void: _bau(f, func(): _prop(f, "baeume/fels3", f.p, randf() * TAU, 0.6); f.x["d"] = _ding(f, f.p, "Den bemalten Stein ansehen", 3.4))
func _n_stein(f: Fall, d: Dictionary) -> void:
	h.partner = null; h.ui.rede("Ein Stein mit Gesicht", [["*Jemand hat ihm Augen aufgemalt, einen Mund und eine Augenbraue. Nur eine. Er wirkt skeptisch.*", ["Guten Tag sagen", func(): h._weg(d); f.fertig = true; bg()["stein"] = zaehl("stein") + 1; _lohn(0, 1, 25); S.nimm(["eisen", "blume", "silber"][mini(zaehl("stein") - 1, 2)], 1); S.sag("Der Stein sagt nichts. Aber unter ihm liegt etwas.")], ["Die zweite Augenbraue ergänzen (1 Kohle)", func(): h._weg(d); f.fertig = true; S.nimm("kohle", -1); _lohn(25, 2, 35); S.sag("Jetzt sieht er überrascht aus. Unter ihm lag Gold. Er wusste es auch nicht.")] if S.hab("kohle") > 0 else ["Ihn böse ansehen", func(): S.sag("Er gewinnt.")], ["Weitergehen", func(): pass]]])

# ── Schreckmomente ──
func _zuck(laut := 1.0, klang := "schreck1") -> void: h.ui.schreck = 1.0; h.held.wackel = 1.2 * laut; ton(klang, "schrei", laut); Input.vibrate_handheld(int(300 * laut)); ansp = minf(1.0, ansp + 0.45); stille = 0.0; pause = maxf(pause, 30.0)
func im_bild(p: Vector3) -> bool: return h.held.kam.is_position_in_frustum(p)
func hinter(r: float) -> Vector3: var y := h.held.kyaw; return h.held.position + Vector3(sin(y), 0, cos(y)) * r   # kyaw zeigt vom Helden zur Kamera
func _gesicht_an(m := "f_3") -> void:
	if _gs: return
	_gs = Figur.neu("menschen/" + m); _gs.geist(Color(0.55, 0.75, 1)); h.add_child(_gs); _gs.spiel("steh"); _gt = 0.0; h.held.fluch = maxf(h.held.fluch, 3.0); _zuck(1.0, "schreck2")
func _gesicht(dt: float) -> void:
	_gt += dt; var k := h.held.kam.global_transform; var w := maxf(0.42, 0.75 - _gt * 0.6); _gs.position = k.origin - k.basis.z * w - Vector3(0, 1.66, 0) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.025; _gs.rotation.y = atan2(k.basis.z.x, k.basis.z.z); _gs.geist_a(2.0 * clampf(1.6 - _gt * 2.0, 0, 1)); _gs.redet = true; _gs.schritt(dt)
	if _gt > 0.8: _gs.queue_free(); _gs = null

# Vogelscheuche: steht jedes Mal näher, wenn man wegsieht
func _b_scheuche(f: Fall) -> void: _bau(f, func(): var m := _prop(f, _netz.scheuche, f.p); f.x["m"] = m; f.x["w"] = 0.0; _zu(m); m.visibility_range_end = 0.0)
func _zu(m: Node3D) -> void: var p := h.held.position; m.rotation = Vector3(0, atan2(p.x - m.position.x, p.z - m.position.z), 0.06)
func _s_scheuche(f: Fall, dt: float) -> void:
	var m: Node3D = f.x.m; var p := h.held.position; var d := m.position.distance_to(p); var s := im_bild(m.position + Vector3(0, 1.4, 0))
	if s and d < 45.0 and not verdeckt(m.position):
		if f.s == 0 and f.x.w == 0.0: S.sag("Eine Vogelscheuche. Weit und breit kein Feld.")
		f.x["ges"] = float(f.x.get("ges", 0.0)) + dt; f.x.w = 0.01
		if f.s >= 4 and d < 5.0 and f.x.ges > 0.25:
			_zuck(1.0, "schreck1"); _gesicht_weg(f, m); return
	elif f.x.w > 0.0 and float(f.x.get("ges", 0.0)) > 0.35:
		f.x.w += dt
		if f.x.w > 0.9:
			f.s += 1; f.x.w = 0.01; f.x.ges = 0.0; stille = minf(1.0, f.s * 0.25)
			var z: float = [30.0, 21.0, 13.0, 7.0, 2.6, 2.4][mini(f.s, 5)]; var q := p + (m.position - p).normalized() * minf(z, d)
			if f.s >= 4: q = hinter(5.5)
			q = h._platz(q, 0.3); m.position = q; f.p = q; _zu(m); ton("knarren", "tuer" if f.s > 1 else "", 0.35 + f.s * 0.12, q, -0.3)
	if d > 80.0 or f.t > 150.0: stille = 0.0; f.fertig = true
func _gesicht_weg(f: Fall, m: Node3D) -> void:
	h.fx("staub", m.position + Vector3(0, 1, 0)); m.visible = false; f.fertig = true; _ding(f, m.position, "Im Stroh nachsehen"); _prop(f, "dinge/hay_small", m.position, 0.0, 0.5); bg()["scheuche"] = zaehl("scheuche") + 1
func _n_scheuche(f: Fall, d: Dictionary) -> void: h._weg(d); text("Ein Haufen Stroh", ["*Kein Pfosten. Kein Hut. Nur Stroh, eine Handvoll Münzen und das Gefühl, dass der Hut dir gestanden hätte.*"], func(): _lohn(30, 0, 30); S.nimm("essenz", 1)); f.fertig = true

# Gestalt am Weg: verschwindet und steht dann hinter einem
func _b_gestalt(f: Fall) -> void:
	_bau(f, func(): var g := Figur.neu("menschen/" + ["m_priester", "f_7", "m_alter"][randi() % 3]); g.geist(Color(0.45, 0.60, 0.80)); g.geist_a(0.0); h.add_child(g); g.spiel("steh"); f.n.append(g); f.x["g"] = g; var y := h.held.yaw + randf_range(-0.25, 0.25); g.position = h._platz(h.held.position + Vector3(sin(y), 0, cos(y)) * 27.0); f.p = g.position; stille = 0.6; ton("fluester", "fluester", 0.7, g.position))
func _s_gestalt(f: Fall, dt: float) -> void:
	var g: Figur = f.x.g; var p := h.held.position; var d := g.position.distance_to(p); f.x["a"] = float(f.x.get("a", 0.0)); g.rotation.y = atan2(p.x - g.position.x, p.z - g.position.z); g.schritt(dt, d); g.position.y = W.H(g.position.x, g.position.z) + 0.05
	match f.s:
		0:
			f.x.a = minf(0.95, f.x.a + dt * 0.5); if d < 13.0 or f.t > 14.0: f.s = 1; f.t = 0.0; Ton.bei("ghost", g.position, 0.4)
		1:
			f.x.a = maxf(0.0, f.x.a - dt * 2.5); stille = 1.0; if f.t > 3.4: f.s = 2; f.t = 0.0; g.position = h._platz(hinter(6.2), 0.3); ton("atmen", "fluester", 1.0, g.position)
		2:
			f.x.a = 1.15; if not im_bild(g.position + Vector3(0, 1.5, 0)): if d > 7.5 or d < 1.2: g.position = h._platz(hinter(6.2), 0.3)
			f.p = g.position; if im_bild(g.position + Vector3(0, 1.5, 0)) and absf(angle_difference(h.held.kyaw + PI, atan2(g.position.x - p.x, g.position.z - p.z))) < 0.9: f.s = 3; f.t = 0.0; _zuck(0.8, "schreck1")
			elif f.t > 11.0: f.s = 4; f.t = 0.0; ton("atmen", "fluester", 1.0)
		3: g.position += (p - g.position).normalized() * dt * 9.0; f.x.a = 1.4 - f.t * 2.4; if f.t > 0.55: _gestalt_ende(f)
		4: f.x.a = maxf(0.0, f.x.a - dt * 1.5); if f.x.a <= 0.0: _gestalt_ende(f)
	if f.s < 5: g.geist_a(f.x.a)
func _gestalt_ende(f: Fall) -> void: f.s = 5; stille = 0.0; f.x.g.visible = false; f.fertig = true; S.erfahrung(15)

# Hand aus dem Grab
func _b_hand(f: Fall) -> void:
	_bau(f, func(): var v := h.held.position - f.p; v.y = 0; v = v.normalized(); _grube(f, f.p, 0.75); _prop(f, "orte/gravestone", f.p - v * 1.3 - Vector3(v.z, 0, -v.x) * 0.4, atan2(v.x, v.z), 1.0); var m := _prop(f, _netz.hand, f.p, 0, 1.6, Vector3.ZERO, -1.45); f.x["m"] = m; f.x["y"] = m.position.y; f.x["d"] = _ding(f, f.p + v * 0.4, "Die Grabinschrift lesen", 2.4))
func _s_hand(f: Fall, dt: float) -> void:
	var d := _fern(f); if d < 12.0 and f.s == 0: stille = 0.8
	elif f.s == 0: stille = 0.0
	if f.s == 1:
		var m: Node3D = f.x.m; m.position.y = minf(f.x.y + 1.4, m.position.y + dt * 9.0); m.rotation.y += sin(f.t * 40.0) * 0.05; if f.t > 1.3 and f.w.is_empty() and f.offen == 0: _w(f, "skelett", Vector3.ZERO, false); f.s = 2
	elif f.s == 2: f.x.m.position.y -= dt * 1.5; if f.w.size() and _alle_tot(f): f.fertig = true; S.sag("Unter dem Stein lag noch etwas."); _lohn(35, 0, 20); S.nimm("silber", 1)
func _n_hand(f: Fall, d: Dictionary) -> void:
	h._weg(d); text("Verwitterter Grabstein", ["»Hier ruht Edeltraud. Sie hat nie gern geteilt.«"], func(): f.s = 1; f.t = 0.0; _zuck(1.0, "schreck2"); h.fx("staub", f.p); h.held.schaden(6.0, f.p, "fluch"))

# Krähenschwarm bricht aus dem Baum
func _b_kraehen(f: Fall) -> void:
	for i in 6: _bau(f, func(): var k := Figur.neu("tiere/kraehe"); h.add_child(k); k.visible = false; k.spiel("flug", 1.3 + i * 0.07); k.position = f.p + Vector3(cos(i * 1.05) * 0.9, 3.4 + (i % 3) * 0.7, sin(i * 1.05) * 0.9); f.n.append(k))
func _s_kraehen(f: Fall, dt: float) -> void:
	if f.s == 0:
		var d := _fern(f); stille = clampf(1.0 - (d - 6.0) / 10.0, 0.0, 0.9)
		if d < 7.0: f.s = 1; f.t = 0.0; stille = 0.0; ton("rabe", "chicken", 1.0, f.p, -0.4 if not _tonda.rabe else 0.0); h.held.wackel = 0.6; ansp += 0.2; h.fx("staub", f.p + Vector3(0, 3.5, 0)); Input.vibrate_handheld(120)
		return
	for i in f.n.size():
		var k: Figur = f.n[i]; k.visible = true; var p := h.held.position; var v := (p - f.p); v.y = 0; v = v.normalized().rotated(Vector3.UP, (i - 2.5) * 0.34); var s := 7.0 + i * 0.7; k.position += (v * s + Vector3(0, (-1.6 if f.t < 0.55 else 4.2), 0)) * dt; k.rotation.y = atan2(v.x, v.z); k.schritt(dt, 0.0)
	if f.t > 6.0: f.fertig = true; for k in f.n: k.visible = false
	if f.t > 0.9 and f.s == 1: f.s = 2; if randf() < 0.5: S.sag("Eine Feder segelt herab. Und ein Knopf."); S.fund(3)

# Kinderlachen und eine schaukelnde Laterne
func _b_laterne(f: Fall) -> void:
	_bau(f, func():
		var v := (h.held.position - f.p).normalized(); var n := Node3D.new(); h.add_child(n); n.position = f.p + v * 0.9 + Vector3(0, 3.1, 0); for k in ["latern", "schein"]: var m := MeshInstance3D.new(); m.mesh = _netz[k]; m.scale = Vector3.ONE * (1.6 if k == "latern" else 2.6); m.position.y = -0.9; m.cast_shadow = 0; n.add_child(m)
		f.n.append(n); f.x["n"] = n; f.x["rt"] = 1.0)
func _s_laterne(f: Fall, dt: float) -> void:
	var n: Node3D = f.x.n; var d := _fern(f); n.rotation.z = sin(f.t * 2.1) * 0.5; n.rotation.x = sin(f.t * 1.3) * 0.15; f.x.rt = float(f.x.rt) - dt
	if f.s == 0:
		stille = 0.7; if f.x.rt < 0.0: f.x.rt = randf_range(3.5, 6.0); ton("knarren", "", 0.5, n.position); ton("kichern", "fluester", 0.8, n.position, 0.25)
		if d < 6.0: f.s = 1; f.t = 0.0; n.visible = false; ton("kichern", "ghost", 1.0, hinter(3.0), 0.3); stille = 1.0
		elif f.t > 60.0: f.fertig = true; stille = 0.0; n.visible = false
	elif f.s == 1 and f.t > 2.2:
		f.s = 2; f.fertig = true; if randf() < 0.45: _gesicht_an("k_4")
		else: stille = 0.0; ton("kichern", "fluester", 0.6, f.p, 0.3)
		_ding(f, f.p + (h.held.position - f.p).normalized(), "Etwas vom Boden aufheben")
func _n_laterne(f: Fall, d: Dictionary) -> void: h._weg(d); text("Ein Kreisel aus Holz", ["*Er dreht sich noch. Du bist seit einer Weile der Einzige hier.*"], func(): _lohn(20, 0, 25); S.nimm("essenz", 1); f.fertig = true)

# Schritte hinter dir, dann das Gesicht
func _b_gesicht(f: Fall) -> void: f.x["y"] = h.held.kyaw; f.x["weit"] = 400.0; f.x["rt"] = 0.5; f.x["g"] = 0.0
func _s_gesicht(f: Fall, dt: float) -> void:
	f.x.rt = float(f.x.rt) - dt; f.x.g = float(f.x.g) + absf(angle_difference(f.x.y, h.held.kyaw)); f.x.y = h.held.kyaw; stille = minf(1.0, f.t * 0.2); f.p = h.held.position
	if f.x.rt < 0.0 and f.s < 3: f.s += 1; f.x.rt = 2.8; f.x.g = 0.0; ton("schritte_hinter" if f.s < 3 else "atmen", "step" if f.s < 3 else "fluester", 1.0, hinter(5.5 - f.s * 1.2), -0.25)
	if f.s >= 2 and f.x.g > 1.3: _gesicht_an(); f.fertig = true; S.erfahrung(15)
	elif f.t > 11.0: f.fertig = true; if randf() < 0.6: _gesicht_an()
	if not h.ruhig: f.fertig = true
	if f.fertig: stille = 0.0

# Die Kiste, die kichert
func _b_kiste(f: Fall) -> void:
	_bau(f, func(): var n := Node3D.new(); h.add_child(n); n.position = f.p; n.rotation.y = atan2(h.held.position.x - f.p.x, h.held.position.z - f.p.z); h._truhe(n, false); f.n.append(n); f.x["n"] = n; f.x["d"] = _ding(f, f.p, "Die Kiste öffnen"))
func _s_kiste(f: Fall, _dt: float) -> void:
	if f.s == 0 and _fern(f) < 9.0: f.s = 1; ton("kichern", "fluester", 0.7, f.p); stille = 0.7
	elif _fern(f) > 16.0 and f.s == 1: f.s = 0; stille = 0.0
	if f.s == 1: f.x.n.rotation.z = sin(f.t * 34.0) * 0.012 * float(fmod(f.t, 2.4) < 0.4)
func _n_kiste(f: Fall, d: Dictionary) -> void: h._weg(d); f.fertig = true; Ton.spiel("tuer"); f.x.n.rotation.z = 0.0; _gesicht_an("k_4"); _lohn(randi_range(45, 80), 0, 25); S.nimm("essenz", 2); S.sag("In der Kiste liegt Gold. Und ein Zettel: »Buh.«", "fund")

# ── Netze, einmal gebaut ──
static func _farbe(c: Color, r := 0.9, leucht := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; if leucht > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = leucht
	return m
static func _fest(teile: Array) -> ArrayMesh:
	# teile: [Mesh, Transform, Material]; gleiche Materialien landen in einer Fläche
	var g := {}; for q in teile:
		if not g.has(q[2]): var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); g[q[2]] = s
		g[q[2]].append_from(q[0], 0, q[1])
	var a := ArrayMesh.new(); for m in g: g[m].commit(a); a.surface_set_material(a.get_surface_count() - 1, m)
	return a
static func _rohr(r0: float, r1: float, l: float, seg := 6) -> CylinderMesh: seg = maxi(10, seg * 2) if maxf(r0, r1) > 0.02 else 6; var c := CylinderMesh.new(); c.bottom_radius = r0; c.top_radius = r1; c.height = l; c.radial_segments = seg; c.rings = 1; return c
static func _kugel(r: float, hh: float) -> SphereMesh: var c := SphereMesh.new(); c.radius = r; c.height = hh; c.radial_segments = 18; c.rings = 10; return c
static func _tr(p: Vector3, e := Vector3.ZERO, s := Vector3.ONE) -> Transform3D: return Transform3D(Basis.from_euler(e) * Basis.from_scale(s), p)
static func _scheuche_netz() -> void:
	if _netz.has("scheuche"): return
	var ho := _farbe(Color(0.16, 0.11, 0.07)); var st := _farbe(Color(0.20, 0.15, 0.10)); var sa := _farbe(Color(0.42, 0.33, 0.21)); var hu := _farbe(Color(0.055, 0.045, 0.045)); var sr := _farbe(Color(0.55, 0.43, 0.18)); var dk := _farbe(Color(0.01, 0.01, 0.01)); var t := []
	t.append([_rohr(0.045, 0.04, 2.0), _tr(Vector3(0, 0.95, 0)), ho]); t.append([_rohr(0.03, 0.03, 1.7), _tr(Vector3(0, 1.42, 0), Vector3(0, 0, PI / 2 + 0.05)), ho])
	t.append([_rohr(0.36, 0.17, 1.0, 9), _tr(Vector3(0, 1.02, 0), Vector3(0, 0, 0.03), Vector3(1, 1, 0.62)), st]); for s in [-1.0, 1.0]: t.append([_rohr(0.13, 0.08, 0.66, 7), _tr(Vector3(s * 0.46, 1.38, 0), Vector3(0.12, 0, s * 1.5)), st]); t.append([_rohr(0.02, 0.12, 0.24, 5), _tr(Vector3(s * 0.86, 1.34, 0.02), Vector3(0, 0, s * 1.75)), sr]); t.append([_rohr(0.10, 0.03, 0.55, 4), _tr(Vector3(s * 0.60, 1.13, 0.02), Vector3(0, 0, s * 0.12)), st])
	for i in 7: var a := i * 0.9; t.append([_rohr(0.01, 0.05, 0.42, 4), _tr(Vector3(cos(a) * 0.24, 0.47, sin(a) * 0.15), Vector3(sin(a) * 0.3, 0, cos(a) * 0.3)), sr])
	t.append([_kugel(0.165, 0.38), _tr(Vector3(0, 1.72, 0.02), Vector3(0.18, 0, 0.12)), sa]); t.append([_rohr(0.10, 0.06, 0.12, 7), _tr(Vector3(0, 1.54, 0)), sa])
	for s in [-1.0, 1.0]: t.append([_kugel(0.036, 0.075), _tr(Vector3(s * 0.062, 1.735, 0.160), Vector3.ZERO, Vector3(1, 1, 0.5)), dk])
	for i in 6: t.append([_rohr(0.007, 0.007, 0.045, 4), _tr(Vector3(-0.07 + i * 0.028, 1.640 + absf(i - 2.5) * 0.010, 0.158), Vector3(0, 0, 0.3 if i % 2 else -0.3)), dk])
	t.append([_rohr(0.34, 0.32, 0.025, 12), _tr(Vector3(0.01, 1.86, 0), Vector3(0.14, 0, 0.12)), hu]); t.append([_rohr(0.19, 0.12, 0.27, 9), _tr(Vector3(-0.01, 1.98, -0.01), Vector3(-0.05, 0, 0.24)), hu]); _netz["scheuche"] = _fest(t)
static func _netz_falle() -> void:
	if _netz.has("falle"): return
	var m := _farbe(Color(0.10, 0.095, 0.09), 0.5); m.metallic = 0.6; var t := [[_rohr(0.12, 0.12, 0.02, 8), _tr(Vector3(0, 0.05, 0)), m]]
	for s in [-1.0, 1.0]: t.append([_rohr(0.02, 0.02, 0.5, 5), _tr(Vector3(0, 0.05, s * 0.2), Vector3(0, 0, PI / 2)), m]); for i in 6: t.append([_rohr(0.022, 0.0, 0.11, 4), _tr(Vector3(-0.2 + i * 0.08, 0.11, s * 0.17), Vector3(-s * 0.5, 0, 0)), m])
	for i in 7: t.append([_rohr(0.012, 0.012, 0.09, 4), _tr(Vector3(0.28 + i * 0.08, 0.03, 0.02 * (i % 2)), Vector3(0, 0, PI / 2)), m])
	_netz["falle"] = _fest(t)
static func _hand_netz() -> void:
	if _netz.has("hand"): return
	var m := _farbe(Color(0.62, 0.64, 0.52), 0.9, 0.12); var t := [[_rohr(0.055, 0.042, 0.62, 7), _tr(Vector3(0, 0.30, 0)), m], [_kugel(0.075, 0.17), _tr(Vector3(0, 0.66, 0), Vector3.ZERO, Vector3(1, 1, 0.55)), m]]
	for i in 5: var a := (i - 2) * 0.34; var k := 0.11 if i in [0, 4] else 0.14; var p := Vector3(sin(a) * 0.09, 0.70 + cos(a) * 0.04, 0); var r := Vector3(sin(a), cos(a), 0); t.append([_rohr(0.017, 0.015, k, 5), _tr(p + r * k * 0.5, Vector3(0, 0, -a)), m]); t.append([_rohr(0.015, 0.007, k * 0.95, 5), _tr(p + r * k + Vector3(r.x * 0.03, r.y * 0.035, 0.04), Vector3(0.85, 0, -a)), m])
	_netz["hand"] = _fest(t)
func _latern_netz() -> void:
	if _netz.has("latern"): return
	var e := _farbe(Color(0.09, 0.08, 0.07), 0.6); var g := _farbe(Color(1.0, 0.72, 0.32), 0.5, 2.2); _netz["latern"] = _fest([[_rohr(0.05, 0.05, 0.11, 6), _tr(Vector3.ZERO), g], [_rohr(0.075, 0.075, 0.02, 6), _tr(Vector3(0, -0.065, 0)), e], [_rohr(0.08, 0.02, 0.05, 6), _tr(Vector3(0, 0.08, 0)), e], [_rohr(0.006, 0.006, 0.8, 4), _tr(Vector3(0, 0.48, 0)), e]])
	var l: MeshInstance3D = h.u.leuchtpunkt(Color(1.0, 0.66, 0.28, 0.8), 1.5); _netz["schein"] = l.mesh; l.free()
