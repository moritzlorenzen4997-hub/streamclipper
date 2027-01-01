class_name Innen extends Kerker
# Begehbare Innenräume: dieselbe Schnittstelle wie ein Dungeon (boden, wand, schieb), aber mit Wänden, Möbeln, Licht und Bewohnern
const PRIVAT := ["kate", "kammer", "diele", "winkel", "wohnstall", "rund", "buerger", "stein"]
const HALLEN := ["schenke", "tempel", "kapelle", "gruft", "halle", "burg", "burgkeller", "kaserne", "turm"]
static var alle := []        # Türen aller Häuser
static var _mat_r: ShaderMaterial
static var _mat_l: ShaderMaterial
static var _mat_s: ShaderMaterial
static var _aussen := {}     # die beim Eintreten versteckten Dorfleute
var tr: Dictionary           # Tür, durch die man kam
var typ := ""
var hid := ""
var zone := "E"
var tot := false
var o := Vector3.ZERO        # Ort des Raums in der Welt
var rb: Raumbau
var gem: Dictionary          # was dieses Spiel sich über Häuser merkt
var bau_: Array = []
var erst := true
var neu_yaw := PI
var quellen := []            # Lichtquellen
var pool := []
var _pt := 0.0
var warm := true             # brennt hier Licht?
var wohnt := []              # Bewohner im Raum
var schrank_n: MeshInstance3D
var musik: AudioStreamPlayer
var bier := 0
var gespenst: Figur
var _geist_t := 0.0
var _zt := 0.0
var _sitz := 0
var _feuer_nah := 0.0
var _r := RandomNumberGenerator.new()
var _bauzeit := 0.0          # für die Prüfung
var _bild_max := 0.0
var _z := 0.0
var leben: Schlossleben = null  # Hofstaat, Feste und Spuk in Schlössern

# ── Welche Häuser haben welche Tür? ──
static func art_fuer(n: String, z: String, k: int) -> String:
	if "schmiede" in n or n == "werkstatt": return "schmiede"
	if "taverne" in n: return "schenke"
	if "markt" in n: return "laden"
	if n == "mausoleum": return "gruft"
	if "tempel" in n: return "tempel"
	if "kapelle" in n: return "kapelle"
	if "kaserne" in n: return "kaserne"
	if n.ends_with("burg"): return "burg"
	if n.ends_with("turm"): return "turm"
	if n.ends_with("halle"): return "halle"
	if n.ends_with("hof"): return "wohnstall"
	if n.ends_with("lager"): return "lager"
	if n.ends_with("stall"): return "stallung"
	if n == "destruct_gaul_civic_center" or n == "destruct_brit_cc": return "kapelle"
	if n.begins_with("destruct") or n.begins_with("ruine") or n.begins_with("chaus") and z == "D" or n == "langhaus" and z == "D": return "ruine"
	if n.begins_with("bhaus"): return ["rund", "rund", "kammer", "buerger"][k % 4]
	if n.begins_with("ihaus"): return ["stein", "winkel", "kammer", "stein"][k % 4]
	if n.begins_with("chaus") or n in ["langhaus", "fhaus_0", "fhaus_1"]: return ["diele", "kammer", "wohnstall"][k % 3]
	if n.begins_with("ghaus") or "haus" in n: return ["kate", "kammer", "diele", "winkel", "buerger"][k % 5]
	return ""
static func tal(x: float, z: float) -> String:
	if Vector2(x, z).length() < 60.0: return "H"
	var i := W.zone(x, z); return W.ORD[i]
static func tueren(h: Haupt) -> Array:
	alle = []; var orte := []; var da_ := {}
	for z in W.info.zonen + W.info.get("weiler", []) + Stadt.alle() + W.info.poi:
		var l: Array = z.get("haus", []).duplicate(); var b = z.get("burg"); if z.has("schloss"): l.append(z.schloss)
		for q in z.get("laeden", []): var e: Dictionary = q.h.duplicate(); e["laden"] = q.art; e["schild"] = q.name; l = l.filter(func(x): return Vector2(float(x.x) - float(e.x), float(x.z) - float(e.z)).length() > 1.0); l.append(e)
		if b is Dictionary: l.append(b)
		elif b is Array: l.append_array(b.filter(func(q): return q is Dictionary))
		for q in l:       # Orte stehen teils zweimal in den Kartendaten: jede Tür nur einmal
			if not q.has("n") or not q.has("x"): continue
			var wo := Vector2i(roundi(float(q.x)), roundi(float(q.z))); if da_.has(wo): continue
			da_[wo] = true; orte.append([q, z])
	var nummer := {}; for i in W.info.obj.size(): nummer.get_or_add((W.info.obj[i][0] as String).get_slice("/", 1), []).append(i)
	for q in W.info.obj:
		# Häuser außerhalb der Orte
		var n: String = (q[0] as String).get_slice("/", 1); if not (q[0] as String).begins_with("orte/") or art_fuer(n, "E", 0) == "" or n in ["mauerturm"] or float(q[5]) < 0.55: continue
		if orte.any(func(e): return Vector2(float(e[0].x) - float(q[1]), float(e[0].z) - float(q[3])).length() < 4.0): continue
		var nah := {}; for p in W.info.poi: if p.has("feind") and Vector2(float(p.x) - float(q[1]), float(p.z) - float(q[3])).length() < float(p.r): nah = p
		orte.append([{"n": n, "x": q[1], "z": q[3], "rot": q[4]}, nah])
	for e in orte:
		var q: Dictionary = e[0]; var ort: Dictionary = e[1]; var x := float(q.x); var z := float(q.z); var ta := tal(x, z); var zid: String = ort.get("id", ta) if ort.has("dorf") or ort.has("tal") else ta
		if ort.get("id", "") == "hub": zid = "H"
		var kenn := "%s_%d_%d" % [q.n, roundi(x), roundi(z)]; var k := absi(hash(kenn)); var art := art_fuer(q.n, zid, k); if q.has("laden"): art = Stadt.ART[q.laden].haus
		elif q.has("als"): art = q.als
		elif ort.has("schloss") and q == ort.schloss: art = "burg"
		if art == "": continue
		var tuer := _vorn(q); var mitte := Vector3(x, 0, z); var v := tuer - mitte; v.y = 0; v = v.normalized()
		var vor := h._platz(tuer + v * 0.5, 0.45); if vor.distance_to(Vector3(tuer.x, vor.y, tuer.z)) > 7.0: continue
		var f: String = ort.get("feind", ""); var t := art == "ruine" or art == "gruft" or f in ["skelett"] and (q.has("burg") or not ort.has("haus")) or (q.n as String).begins_with("destruct")
		var d := {"p": Vector3(tuer.x, W.HL(tuer.x, tuer.z), tuer.z), "art": "tuer", "id": kenn, "r": 3.8, "haus": art, "n": q.n, "tal": zid, "tot": t, "feind": f if q.has("burg") or art == "burg" else "", "vor": vor, "yaw": atan2(v.x, v.z), "rot": float(q.get("rot", 0.0)), "mitte": mitte, "t": Vector2(tuer.x, tuer.z)}
		d["txt"] = InnenTexte.RAUM[art][0] + " betreten"; if q.has("laden"): d["laden"] = q.laden; d["schild"] = q.schild; d["txt"] = q.schild + " betreten"
		elif q.has("name") and q.has("burg"): d["schild"] = q.name; d["txt"] = String(q.name) + " betreten"
		if d.p.distance_to(vor) > 1.2: d.p = vor
		var bd := 2.0; d["nr"] = -1
		for i in nummer.get(q.n, []): var ob: Array = W.info.obj[i]; var e_ := Vector2(float(ob[1]) - x, float(ob[3]) - z).length(); if e_ < bd: bd = e_; d["nr"] = i
		alle.append(d)
	return alle
# Gibt es das Haus noch? d.nr ist die Nummer in W.info.obj; zerstörte Häuser stehen in h.u.weg
static func steht(h: Haupt, d: Dictionary) -> bool:
	var weg = h.u.get("weg"); if h.zerst and int(d.get("nr", -1)) >= 0 and h.zerst.bewohnbar(int(d.nr)): return true
	return not (weg is Dictionary and int(d.get("nr", -1)) >= 0 and weg.has(int(d.nr)))
static func _vorn(q: Dictionary) -> Vector3:
	if q.has("tx"): return Vector3(float(q.tx), 0, float(q.tz))
	# Vorderseite aus den Hindernissen am Haus ableiten
	var x := float(q.x); var z := float(q.z); var a := float(q.get("rot", 0.0)); var v := Vector2(sin(a), cos(a)); var weit := 3.0
	for k in W.info.koll:
		if float(k[3]) == 0.0: continue
		var m := Vector2(float(k[0]) - x, float(k[1]) - z); if m.length() > 2.5: continue
		weit = maxf(weit, m.dot(v) + float(k[3]) + 0.6)
	return Vector3(x + v.x * weit, 0, z + v.y * weit)

# ── Anklopfen ──
# Kann man einfach hineinlaufen? Nachts verriegelte Häuser und Gesuchte brauchen weiter den Knopf
static func betretbar(h: Haupt, d: Dictionary) -> bool:
	if not steht(h, d) or not h.ruhig: return false
	if S.sterne(d.tal) >= 3 and not d.tot and d.haus in PRIVAT + ["schenke", "laden", "halle"]: return false
	var spaet: bool = h.u.stunde > 21.8 or h.u.stunde < 6.0
	return not (spaet and not d.tot and d.haus in PRIVAT + ["laden", "schmiede", "halle", "lager"] and int(S.d.get("innen", {}).get("offen", {}).get(d.id, -1)) != int(S.d.tag))
static func klopf(h: Haupt, d: Dictionary) -> void:
	if not steht(h, d): return
	if not h.ruhig: S.sag("Erst die Verfolger, dann die Tür."); return
	if S.sterne(d.tal) >= 3 and not d.tot and d.haus in PRIVAT + ["schenke", "laden", "halle"]: S.sag("Drinnen wird ein Riegel vorgeschoben. Dein Ruf war schneller.", "boese"); return
	var g: Dictionary = S.d.get_or_add("innen", {}); var spaet: bool = h.u.stunde > 21.8 or h.u.stunde < 6.0
	if spaet and not d.tot and d.haus in PRIVAT + ["laden", "schmiede", "halle", "lager"] and int(g.get_or_add("offen", {}).get(d.id, -1)) != int(S.d.tag):
		var kunst := 0.35 + 0.05 * int(S.att.geschick)
		h.partner = null; h.ui.rede(InnenTexte.RAUM[d.haus][0], [["Verriegelt. Drinnen ist es dunkel, und jemand schnarcht mit Überzeugung.", ["Höflich klopfen", func():
			Ton.spiel("hit", 0.4)
			if d.haus in PRIVAT and randf() < 0.3 and int(S.d.ruf) > -10: g.offen[d.id] = int(S.d.tag); S.sag("»Ist ja gut! Komm rein, bevor du die Nachbarn weckst.«"); h._rein("", d)
			else: S.sag(["»Weg da! Hier schlafen Leute!«", "Ein Stiefel trifft die Tür von innen.", "Niemand öffnet. Das Schnarchen wird lauter."][randi() % 3])],
			["Das Schloss knacken", func():
			if randf() < kunst: Ton.spiel("klirr", 0.4); g.offen[d.id] = int(S.d.tag); S.sag("Klick. Leiser, als du verdient hast."); h._rein("", d)
			else:
				Ton.spiel("klirr", 0.9); S.sag("Der Dietrich bricht ab. Sehr laut.", "boese")
				if h.leute.values().any(func(b): return b.lebt() and b.position.distance_to(h.held.position) < 24.0): S.verbrechen(d.tal, 15, "Einbruch")],
			["Weitergehen (ein Lagerfeuer im Freien bringt dich bis zum Morgen)", func(): pass]]]); return
	h._rein("", d)

func _init(haupt: Haupt, d: Dictionary, art := "") -> void:
	super(haupt, "hoehle"); tr = d; typ = art if art != "" else d.haus; hid = d.id if art == "" else d.id + "_" + art; zone = d.tal; tot = d.tot; id = "innen"; fackeln = []; gem = S.d.get_or_add("innen", {})
	var k := absi(hash(hid)); _r.seed = k; var ta := Leute.tal(zone); rb = Raumbau.new(typ, k, ta, tot)
	o = Vector3(d.mitte.x, Y, d.mitte.z); start = o + rb.start; process_priority = 5
	var t: Array = InnenTexte.RAUM[typ]; th = {"n": t[0] if not tot or typ in ["ruine", "gruft"] else "Verlassene " + t[0] if typ != "turm" else "Verlassener Turm", "text": t[1][k % t[1].size()], "g": [], "st": maxi(1, W.stufe(d.mitte.x, d.mitte.z))}; if d.has("schild"): th.n = d.schild if not typ in ["burgoben", "burgkeller"] else "%s: %s" % [d.schild, t[0]]
	if typ.begins_with("burg"): leben = Schlossleben.new(self)
	licht = Color(0.5, 0.45, 0.4); schluessel = true; boss_da = null
	warm = not tot and (typ in HALLEN + ["schenkeoben", "burgoben", "laden", "schmiede"] or h.u.stunde > 16.5 or h.u.stunde < 8.0 or ta == "D"); position = o
func _bau() -> void: pass

# ── Schnittstelle wie Kerker ──
func boden(_x: float, _z: float) -> float: return Y
func wand(p: Vector3) -> bool:
	var x := p.x - o.x; var z := p.z - o.z; var y := p.y - Y
	if rb.rund:
		if Vector2(x, z).length() > rb.b * 0.5 - 0.22 and _weit(p): return true
	elif (absf(x) > rb.b * 0.5 - 0.22 or absf(z) > rb.t * 0.5 - 0.22) and _weit(p): return true
	if y > rb.decke(clampf(x, -rb.b * 0.5, rb.b * 0.5), clampf(z, -rb.t * 0.5, rb.t * 0.5)) - 0.12: return true
	var i := int(floor((x + rb.b * 0.5) / 0.25)); var j := int(floor((z + rb.t * 0.5) / 0.25))
	if i < 0 or j < 0 or i >= rb.nx or j >= rb.nz: return false
	return rb.sperr[j * rb.nx + i] == 1
# Die Kamera darf nur so weit durch die Außenwand, dass der Held ganz ins Bild passt
func _weit(p: Vector3) -> bool: return Vector2(p.x - h.held.position.x, p.z - h.held.position.z).length() > 1.85
func innerhalb(p: Vector3, r: float) -> Vector3:
	var x := p.x - o.x; var z := p.z - o.z
	if rb.rund:
		var l := Vector2(x, z).length(); var m := rb.b * 0.5 - r - 0.06; if l > m: x *= m / l; z *= m / l
	else: x = clampf(x, -rb.b * 0.5 + r + 0.03, rb.b * 0.5 - r - 0.03); z = clampf(z, -rb.t * 0.5 + r + 0.03, rb.t * 0.5 - r - 0.03)
	return Vector3(x + o.x, p.y, z + o.z)
# Hindernisse nach Feldern von 2 m sortiert, damit große Säle nicht mehr kosten als eine Stube
var _feld := {}
var _feld_n := -1
func neu_raster() -> void: _feld_n = -1
# Genaue Umrisse aller Möbel, auch von Stühlen, Bänken und Kleinkram. Gilt nur für den Helden:
# die Bewohner müssen sich ja hinsetzen und hinlegen können.
var genau: Sperre = null
static var _um := {}
func _genau() -> void:
	genau = Sperre.new()
	for i in rb.stuecke.size():
		var s: Array = rb.stuecke[i]; var t: Transform3D = s[3]; if _zu.has(i) or absf(t.origin.y) > 0.3: continue
		var k := "%s|%s|%d|%d" % [s[0], s[1], s[2], roundi(t.basis.x.length() * 20.0)]
		if not _um.has(k): _um[k] = Sperre.umriss(Moebel.hol(s[0], s[1], s[2]).v, Transform3D(Basis.from_scale(Vector3.ONE * t.basis.x.length()), Vector3.ZERO), 0.28)
		genau.dazu(_um[k], Transform3D(t.basis, t.origin + Vector3(o.x, 0, o.z)), i)
func drin(p: Vector3, alt: Vector3) -> Vector3:
	if genau == null: _genau()
	var r := 0.27; var q := p
	for i in 4:
		var a := schieb(genau.schieb(q, r), r); var gut := a.distance_squared_to(q) < 1e-7; q = a; if gut: return Vector3(q.x, p.y, q.z)
	# eingeklemmt zwischen zwei Möbeln: stehen bleiben
	return Vector3(alt.x, p.y, alt.z) if Vector2(q.x - p.x, q.z - p.z).length() > 0.3 or genau.schieb(alt, r * 0.9).distance_squared_to(alt) < 1e-6 else Vector3(q.x, p.y, q.z)
func _felder() -> void:
	_feld.clear(); _feld_n = rb.boxen.size()
	for k in rb.boxen:
		var g: float = k[2] + k[3] + 0.4 if absf(k[5]) > 0.001 else 0.0; var gx: float = maxf(g, k[2] + 0.4) if g > 0.0 else k[2] + 0.4; var gz: float = maxf(g, k[3] + 0.4) if g > 0.0 else k[3] + 0.4
		for i in range(int(floor((k[0] - gx) / 2.0)), int(floor((k[0] + gx) / 2.0)) + 1):
			for j in range(int(floor((k[1] - gz) / 2.0)), int(floor((k[1] + gz) / 2.0)) + 1): (_feld.get_or_add(Vector2i(i, j), []) as Array).append(k)
func schieb(p: Vector3, r: float) -> Vector3:
	r = minf(r, 0.34)
	if _feld_n != rb.boxen.size(): _felder()
	for lauf in 2:
		p = innerhalb(p, r)
		for k in _feld.get(Vector2i(int(floor((p.x - o.x) / 2.0)), int(floor((p.z - o.z) / 2.0))), []):
			var dx: float = p.x - o.x - k[0]; var dz: float = p.z - o.z - k[1]; var g: float = k[2] + k[3] + r; if absf(dx) > g or absf(dz) > g: continue
			var c: float = k[4]; var s: float = k[5]; var u := dx * c - dz * s; var v := dx * s + dz * c; var a: float = k[2] + r; var b: float = k[3] + r
			if absf(u) < a and absf(v) < b:
				if a - absf(u) < b - absf(v): u = a * (1.0 if u > 0 else -1.0)
				else: v = b * (1.0 if v > 0 else -1.0)
				p.x = o.x + k[0] + u * c + v * s; p.z = o.z + k[1] - u * s + v * c
	return innerhalb(p, r)
# Weg durch die Zwischentüren: kürzeste Folge von Türen, die einander sehen
var _tuernetz := []
func weg(a: Vector3, b: Vector3) -> PackedVector2Array:
	var n := PackedVector2Array(); var za := Vector2(a.x - o.x, a.z - o.z); var zb := Vector2(b.x - o.x, b.z - o.z); var m := rb.tueren.size()
	if m > 0 and not _frei_linie(za, zb):
		if _tuernetz.is_empty():
			for i in m: var l := []; for j in m: l.append(rb.tueren[i][0].distance_to(rb.tueren[j][0]) if i != j and _frei_linie(rb.tueren[i][0], rb.tueren[j][0]) else -1.0); _tuernetz.append(l)
		var kost := []; var vor := []; var fertig := []
		for i in m: kost.append(zb.distance_to(rb.tueren[i][0]) if _frei_linie(rb.tueren[i][0], zb) else 1e9); vor.append(-1); fertig.append(false)
		for lauf in m:
			var x := -1; for i in m: if not fertig[i] and kost[i] < 1e8 and (x < 0 or kost[i] < kost[x]): x = i
			if x < 0: break
			fertig[x] = true; for i in m: if _tuernetz[x][i] > 0.0 and kost[x] + _tuernetz[x][i] < kost[i]: kost[i] = kost[x] + _tuernetz[x][i]; vor[i] = x
		var best := -1; var bl := 1e8
		for i in m: var l: float = kost[i] + za.distance_to(rb.tueren[i][0]); if l < bl and (za.distance_to(rb.tueren[i][0]) < 0.7 or _frei_linie(za, rb.tueren[i][0])): bl = l; best = i
		if best >= 0 and za.distance_to(rb.tueren[best][0]) < 0.7:
			# steht in der Tür: gerade hindurch zum nächsten Punkt
			best = vor[best]
		var von := za
		while best >= 0: var w: Vector2 = rb.tueren[best][0]; var dr := (w - von).normalized() * 0.5; dr = Vector2(0, dr.y) if rb.tueren[best][1] == "x" else Vector2(dr.x, 0); n.append(w + Vector2(o.x, o.z) + dr); von = w; best = vor[best]
	n.append(Vector2(b.x, b.z)); return n
func _frei_linie(a: Vector2, b: Vector2) -> bool:
	var l := a.distance_to(b); var n := int(l / 0.12)
	for k in n: var q := a.lerp(b, float(k) / n); var i := int(floor((q.x + rb.b * 0.5) / 0.25)); var j := int(floor((q.y + rb.t * 0.5) / 0.25)); if i >= 0 and j >= 0 and i < rb.nx and j < rb.nz and rb.sperr[j * rb.nx + i] == 1: return false
	return true
func hieb(_p: Vector3) -> void: pass

# ── Möbel zerschlagen ── alles steckt in einem Netz: ein zerstörtes Stück wird darin ausgelöscht und fliegt in Teilen davon
const HART := ["treppe", "steintreppe", "luke", "leiter", "pfosten", "saeule", "kamin", "prunkkamin", "herd", "esse", "feuerstelle", "amboss", "gitter", "altar", "opferstock", "hochsaeule", "kellerpfeiler", "gurtbogen", "losewand", "seelenkerze", "badewanne"]
const ZERSTOFF := {"strohhaufen": "stroh", "heuballen": "stroh", "korb": "stroh", "strohbett": "stroh", "sack": "sack", "krugreihe": "ton", "blumentopf": "ton", "ruestung": "metall", "truemmer": "stein", "ketten": "metall", "schildwand": "metall", "pfannen": "metall"}
var _netz_r: MeshInstance3D
var _flammen: Moebel
var _ab := {}                # Stück -> [erste Ecke, Zahl, erste Flamme, Zahl]
var _zu := {}                # zerstörte Stücke
var _wund := {}
var _lichter: Array[Node] = []
func _alt_kaputt() -> void:
	var k: Dictionary = gem.get_or_add("kaputt", {})
	for a in k.keys(): if int(S.d.tag) - int(k[a][0]) >= 2: k.erase(a)
	if k.has(hid): for i in k[hid][1]: if int(i) < rb.stuecke.size(): _zu[int(i)] = true; _raeum(int(i))
func _mass(i: int) -> Array: return Moebelmasse.M[rb.stuecke[i][0]]
func _raeum(i: int) -> void:
	# Hindernis und Bedienpunkte des Stücks entfernen
	var m := _mass(i); var inv: Transform3D = rb.stuecke[i][3].affine_inverse()
	for k in rb.boxen.duplicate():
		if k.size() > 6 or maxf(k[2], k[3]) > maxf(m[0], m[1]) + 0.35: continue
		var q: Vector3 = inv * Vector3(k[0], 0, k[1]); if absf(q.x) < 0.25 and q.z > -0.15 and q.z < m[1] + 0.15: rb.boxen.erase(k)
	for d in rb.dinge: if d.was in ["such", "lies", "laute", "pferd", "bild"]: var q: Vector3 = inv * d.p; if absf(q.x) < m[0] + 0.3 and q.z > -0.4 and q.z < m[1] + 0.9: d.txt = "Trümmer durchsuchen" if d.was == "such" else ""
func schlag_an(q: Vector3, r: float, n: float, viele := false, vom_held := true) -> bool:
	if bau_.size() or _netz_r == null: return false
	var p := q - o; var l := []
	for i in rb.stuecke.size():
		if _zu.has(i): continue
		var s: Array = rb.stuecke[i]; var m := _mass(i); if m[2] < 0.03 and m[1] > 0.3 or s[0] == "schlafdecke" or absf(s[3].origin.y) > 0.4 and not viele: continue
		var x: Vector3 = s[3].affine_inverse() * Vector3(p.x, 0, p.z); var d := Vector2(maxf(0.0, absf(x.x) - m[0]), x.z - clampf(x.z, 0.0, m[1])).length(); if d < r: l.append([d, i])
	if l.is_empty(): return false
	l.sort_custom(func(a, b): return a[0] < b[0]); var z := 0; var weich := false
	for e in l:
		var i: int = e[1]; var s: Array = rb.stuecke[i]; var m := _mass(i); var stoff: String = ZERSTOFF.get(s[0], "holz"); var ort: Vector3 = o + s[3] * Vector3(0, clampf(m[2] * 0.6, 0.2, 1.4), m[1] * 0.6)
		if s[0] in HART or _lose.any(func(d): return d.p.distance_to(s[3] * Vector3(0, 0, m[1] * 0.5)) < 0.45):
			if not weich and z == 0: h.zerst._klang("stein", ort, 0.6); h.fx("staub", ort)
			continue
		z += 1; weich = true; if z > (7 if viele else 2): break
		var fest := 1.0 if m[3] == 0 or m[2] < 0.35 else 3.0 if m[0] * m[1] * m[2] > 0.75 else 2.0; _wund[i] = float(_wund.get(i, 0.0)) + n; h.zerst._klang(stoff, ort, 0.7); h.fx("staub" if stoff != "holz" else "splitter", ort)
		if _wund[i] >= fest: _brich(i, q, 2.0 if not viele else 4.5)
		else: h.held.wackel = maxf(h.held.wackel, 0.15)
	if z > 0 and vom_held and not tot: _empoert(q)
	return true
func _brich(i: int, q: Vector3, wucht: float) -> void:
	var s: Array = rb.stuecke[i]; var m := _mass(i); var a: Array = _ab.get(i, [0, 0, 0, 0]); _zu[i] = true; if genau: genau.weg(i)
	_wund.erase(i); var k: Dictionary = gem.get_or_add("kaputt", {}); if not k.has(hid): k[hid] = [int(S.d.tag), []]
	k[hid][0] = int(S.d.tag); k[hid][1].append(i); _raeum(i); for d in h.dinge: if d.art == "innen" and d.get("lose") is Dictionary and d.txt != "" and d.was in ["such", "lies", "laute", "pferd", "bild"]: d.txt = d.lose.txt if d.was != "such" or "Trümmer" in d.lose.txt else d.txt
	if a[1] > 0: var leer := PackedByteArray(); leer.resize(a[1] * 12); (_netz_r.mesh as ArrayMesh).surface_update_vertex_region(0, a[0] * 12, leer)
	# wer darauf sitzt oder liegt, steht auf
	var mi: Vector3 = o + s[3] * Vector3(0, 0, m[1] * 0.5); for b in h.leute.values(): if b.lebt() and b.b.has("innen") and b.position.distance_to(mi) < maxf(m[0], m[1] * 0.5) + 0.6: b.wecke()
	var stoff: String = ZERSTOFF.get(s[0], "holz"); var mo := Moebel.hol(s[0], s[1], s[2]); var lo := Vector3.ONE * 1e9; var hi := -lo; for e in mo.v: lo = lo.min(e); hi = hi.max(e)
	var g := hi - lo; var ze := Vector3(maxf(0.3, g.x / 2.4), maxf(0.3, g.y / 2.4), maxf(0.3, g.z / 1.9)); var teile := {}
	for t in range(0, mo.v.size() - 2, 3): var c := Vector3i((((mo.v[t] + mo.v[t + 1] + mo.v[t + 2]) / 3.0 - lo) / ze).floor()); (teile.get_or_add(c, []) as Array).append(t)
	var l := teile.values(); l.sort_custom(func(x, y): return x.size() > y.size()); var wo: Transform3D = Transform3D(s[3].basis, o + s[3].origin)
	for x in l.slice(0, 9):
		var t := Moebel.new(); var a0 := Vector3.ONE * 1e9; var a1 := -a0; for f in x: for e in 3: a0 = a0.min(mo.v[f + e]); a1 = a1.max(mo.v[f + e])
		var c := (a0 + a1) * 0.5; for f in x: for e in 3: t.v.append(mo.v[f + e] - c); t.n.append(mo.n[f + e]); t.uv.append(mo.uv[f + e]); t.ex.append(Vector2(mo.ex[f + e].x, 0)); t.c.append(mo.c[f + e])
		var v := wo * c - q; v.y = maxf(0.1, v.y); h.zerst._flieg({"mesh": t.netz(_mat_r), "b": Basis(), "m": c, "hb": ((a1 - a0) * 0.5).max(Vector3.ONE * 0.025)}, wo, wo.basis.get_scale().x, stoff, v.normalized() * wucht * randf_range(0.6, 1.2) + Vector3(0, wucht * 0.4, 0), 14.0)
	h.zerst._klang(stoff, mi, 1.0); if stoff == "holz": Ton.bei("ast", mi, 0.6)
	h.fx("staub", mi + Vector3(0, 0.5, 0)); if not tot or randf() < 0.5: h.zerst._beute("kiste" if s[0] in ["kiste", "kistenstapel", "fass", "faesser", "truhe"] else "korb" if s[0] in ["korb", "sack"] else "vase" if stoff == "ton" else "holz" if stoff == "holz" and randf() < 0.4 else "", mi)
	_schatten(); if a[3] > 0: _leuchten()
var _schimpf := 0.0
func _empoert(q: Vector3) -> void:
	var b = h.zeuge(q); if b == null: return
	if _z < _schimpf: return
	_schimpf = _z + 6.0; if h.notlage(h.held.position, 10.0): return
	S.verbrechen(zone, 6, "Sachbeschädigung"); h.ui.ruf(b, ["Meine Einrichtung!", "Das war ein Erbstück!", "Hast du sie noch alle?", "Das bezahlst du!", "RAUS HIER!"].pick_random())
	for w in h.leute.values(): if w.wache and w.lebt() and w.position.distance_to(q) < 12.0: w.st = "kampf"; w.opfer = null
func _leuchten() -> void:
	# Flammen, Lichthöfe und Lichtquellen neu bestimmen (nach jedem zerbrochenen Leuchter)
	for n in _lichter: n.queue_free()
	_lichter.clear(); var m := _flammen; if m.fl.is_empty() and rb.fenster.is_empty(): return
	var weg := {}; for i in _zu: if _ab.has(i): for k in _ab[i][3]: weg[_ab[i][2] + k] = true
	quellen.clear(); for x in pool: x.q = null
	_pt = 0.0; var r := _r.state; _r.seed = hash(hid) + 5; _lichtnetz(m, weg); _r.state = r
func oeffne() -> bool: return false
func lohn() -> void: pass
func auftrag() -> Dictionary:
	for k in gem.get("auf", {}): var a: Dictionary = gem.auf[k]; if int(a.s) in [1, 2]: return {"n": InnenTexte.AUFGABE[k].n, "t": InnenTexte.AUFGABE[k].auf if int(a.s) == 1 else InnenTexte.AUFGABE[k].zur}
	return {"n": th.n, "t": "Durch die Tür geht es wieder hinaus"}

# ── Aufbau in kleinen Schritten hinter der Blende ──
func _ready() -> void:
	if _mat_r == null:
		_mat_r = ShaderMaterial.new(); _mat_r.shader = load("res://shader/innen.gdshader"); _mat_r.set_shader_parameter("farbe", load("res://assets/innen/farbe.webp")); _mat_r.set_shader_parameter("relief", load("res://assets/innen/relief.webp"))
		_mat_l = ShaderMaterial.new(); _mat_l.shader = load("res://shader/innenlicht.gdshader"); _mat_l.set_shader_parameter("rausch", h.u.rausch); _mat_s = ShaderMaterial.new(); _mat_s.shader = load("res://shader/innenschleier.gdshader")
	if _aussen.is_empty():
		_aussen = {"_": 1}
		for k in h.leute: _aussen[k] = h.leute[k]; h.leute[k].visible = false
	h.leute.clear(); _dingliste(); var m := Moebel.new(); m.ao = false
	_alt_kaputt(); bau_ = [_huelle.bind(m), _dach.bind(m)]
	for i in range(0, rb.stuecke.size(), 4): bau_.append(_moebel.bind(m, i))
	bau_.append_array([func(): _netz_r = _stell_netz(m.netz(_mat_r)); m.v.clear(); m.n.clear(); m.uv.clear(); m.ex.clear(); m.c.clear(); _flammen = m, _leuchten, _schatten, _regal_beweglich, _lampen])
	for x in rb.extra: bau_.append(func(): var e := _stell(x[0], Vector3.ZERO); e.transform = x[1])
	for b in _wer(): bau_.append(_einzug.bind(b))
	bau_.append(_feinde)
func _stell_netz(m: Mesh, mat: Material = null) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = m; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
func _moebel(m: Moebel, i: int) -> void:
	for j in range(i, mini(i + 4, rb.stuecke.size())): var s: Array = rb.stuecke[j]; var a := m.v.size(); var fa := m.fl.size(); if not _zu.has(j): m.dazu(Moebel.hol(s[0], s[1], s[2]), s[3]); _ab[j] = [a, m.v.size() - a, fa, m.fl.size() - fa]
	if Moebel.lager.size() > 110: Moebel.lager.clear()
func _eck(w: Dictionary, u: float, y: float, tief := 0.0) -> Vector3: var p: Vector2 = w.o + w.d * u - w.n * tief; return Vector3(p.x, y, p.y)
func _huelle(m: Moebel) -> void:
	var gm: float = 1.0 / Moebel.MASS[rb.wb]; var dicke := 0.34 if rb.wb != Moebel.QUADER else 0.55
	for w in rb.waende:
		var us := [0.0, w.l]; var vs := [0.0, 0.45, w.h if not w.innen else rb.h]; if vs[2] > 1.6: vs.append(vs[2] - 0.5)
		if w.l > 0.9: us.append_array([0.35, w.l - 0.35])
		for q in w.loch: us.append_array([q[0], q[1]]); vs.append_array([q[2], q[3]])
		var gipfel := false
		if rb.dach == "stuhl":
			var fd := Vector2(1, 0) if rb.first else Vector2(0, 1)
			if absf(w.d.dot(fd)) < 0.5: gipfel = true; us.append(absf(w.o.dot(Vector2(fd.y, fd.x))))
			elif w.innen: gipfel = true
		if not rb.bunt.is_empty():
			vs.append(1.2)
			for q in rb.bunt: for e in [q[0].position, q[0].end]: var pu: float = (e - w.o).dot(w.d); if pu > 0.4 and pu < w.l - 0.4: us.append(pu)
		us.sort(); vs.sort(); var ul := _dicht(us, 1.7); var vl := _dicht(vs, 1.5); var no := Vector3(w.n.x, 0, w.n.y); var hw_: float = vl[-1]
		var ad := func(u: float, y: float, oben: float) -> float: return lerpf(0.62, 1.0, smoothstep(-0.1, 0.45, y)) * lerpf(0.70, 1.0, smoothstep(0.0, 0.5, oben - y)) * (lerpf(0.72, 1.0, smoothstep(0.0, 0.36, minf(u, w.l - u))) if not rb.rund else 1.0)
		var ov := float(absi(hash(w.o)) % 97) * 0.13
		for i in ul.size() - 1:
			var u0: float = ul[i]; var u1: float = ul[i + 1]; if u1 - u0 < 0.004: continue
			var h0 := hw_; var h1 := hw_; if gipfel: var a: Vector2 = w.o + w.d * u0; var b: Vector2 = w.o + w.d * u1; h0 = rb.decke(a.x, a.y); h1 = rb.decke(b.x, b.y)
			for j in vl.size() - 1:
				var v0: float = vl[j]; var v1: float = vl[j + 1]; if v1 - v0 < 0.004: continue
				var mu := (u0 + u1) * 0.5; var mv := (v0 + v1) * 0.5; if w.loch.any(func(q): return mu > q[0] and mu < q[1] and mv > q[2] and mv < q[3]): continue
				if not rb.bunt.is_empty():
					var mp: Vector2 = w.o + w.d * mu + w.n * 0.3; var zone_: Variant = null
					for q in rb.bunt: if q[0].has_point(mp): zone_ = q[1]
					if zone_ != null:
						var holz := mv < 1.2; var st := Moebel.DIELEN if holz else Moebel.PUTZ; var fa: Color = Moebel.TOENE["dunkel"] * 0.72 if holz else zone_; var g: float = 1.0 / Moebel.MASS[st]
						m.q4(_eck(w, u0, v0), _eck(w, u1, v0), _eck(w, u1, v1), _eck(w, u0, v1), no, [Vector2(-v0, u0 + ov) * g, Vector2(-v0, u1 + ov) * g, Vector2(-v1, u1 + ov) * g, Vector2(-v1, u0 + ov) * g] if holz else [Vector2(u0 + ov, -v0) * g, Vector2(u1 + ov, -v0) * g, Vector2(u1 + ov, -v1) * g, Vector2(u0 + ov, -v1) * g], st, fa, [ad.call(u0, v0, h0), ad.call(u1, v0, h1), ad.call(u1, v1, h1), ad.call(u0, v1, h0)])
						if absf(v1 - 1.2) < 0.01 or v0 < 0.01:
							var lh: float = 1.2 if v0 > 0.01 or v1 > 1.19 else 0.08; var lp: Vector2 = w.o + w.d * mu + w.n * 0.02; m.k(Vector3(u1 - u0, 0.07 if lh > 1.0 else 0.16, 0.06), Vector3(lp.x, lh, lp.y), Vector3(0, atan2(w.n.x, w.n.y), 0), Moebel.HOLZ, fa * 1.05)
						continue
				m.q4(_eck(w, u0, v0), _eck(w, u1, v0), _eck(w, u1, v1), _eck(w, u0, v1), no, [Vector2(u0 + ov, -v0) * gm, Vector2(u1 + ov, -v0) * gm, Vector2(u1 + ov, -v1) * gm, Vector2(u0 + ov, -v1) * gm], rb.wb, rb.wf, [ad.call(u0, v0, h0), ad.call(u1, v0, h1), ad.call(u1, v1, h1), ad.call(u0, v1, h0)])
			if gipfel: m.q4(_eck(w, u0, hw_), _eck(w, u1, hw_), _eck(w, u1, h1), _eck(w, u0, h0), no, [Vector2(u0 + ov, -hw_) * gm, Vector2(u1 + ov, -hw_) * gm, Vector2(u1 + ov, -h1) * gm, Vector2(u0 + ov, -h0) * gm], rb.wb, rb.wf, [ad.call(u0, hw_, h0), ad.call(u1, hw_, h1), 0.6, 0.6])
		for q in w.loch: _loch(m, w, q, dicke, gm)
		if rb.fach and rb.wb == Moebel.PUTZ and not rb.rund: _fachwerk(m, w)
	# Zwischentüren: Zargen
	for t in rb.tueren:
		var c: Vector2 = t[0]; var x: bool = t[1] == "x"; var br: float = t[2]; var hh: float = t[3]; var farbe: Color = Moebel.TOENE[rb.ton] * 0.95; var stein := rb.wb == Moebel.QUADER; var bi := Moebel.QUADER if stein else Moebel.HOLZ; if stein: farbe = rb.wf * 0.92
		for s in [-1.0, 1.0]: var q := c + (Vector2(s * (br * 0.5 - 0.03), 0) if x else Vector2(0, s * (br * 0.5 - 0.03))); m.k(Vector3(0.13, hh, 0.32) if x else Vector3(0.32, hh, 0.13), Vector3(q.x, hh * 0.5, q.y), Vector3.ZERO, bi, farbe)
		m.k(Vector3(br + 0.22, 0.17, 0.33) if x else Vector3(0.33, 0.17, br + 0.22), Vector3(c.x, hh + 0.02, c.y), Vector3.ZERO, bi, farbe); m.k(Vector3(br, 0.03, 0.30) if x else Vector3(0.30, 0.03, br), Vector3(c.x, 0.008, c.y), Vector3.ZERO, bi, farbe * 0.9)
	# Fußboden
	_saum(m, -0.004, Vector3.UP, rb.bb, rb.bf)
	if not rb.rund:
		for w in rb.aussen:
			var gw: float = 1.0 / Moebel.MASS[rb.wb]
			for q in [[-2.4, 0.0], [w.l, w.l + 2.4]]:
				var am: Vector2 = w.o + w.d * (q[0] + q[1]) * 0.5; if absf(am.x) < rb.b * 0.5 - 0.1 and absf(am.y) < rb.t * 0.5 - 0.1 or (absf(am.x) < rb.b * 0.5 + 0.1 and absf(am.y) < rb.t * 0.5 + 0.1): continue
				m.q4(_eck(w, q[0], 0.0), _eck(w, q[1], 0.0), _eck(w, q[1], rb.h), _eck(w, q[0], rb.h), Vector3(w.n.x, 0, w.n.y), [Vector2(q[0], 0) * gw, Vector2(q[1], 0) * gw, Vector2(q[1], -rb.h) * gw, Vector2(q[0], -rb.h) * gw], rb.wb, rb.wf, [0.5, 0.5, 0.45, 0.45])
	var bm: float = 1.0 / Moebel.MASS[rb.bb]
	if rb.rund:
		var n := 24; var ra := rb.b * 0.5 + 0.02
		for i in n:
			for q in [[0.0, ra - 0.7, 1.0, 1.0], [ra - 0.7, ra, 1.0, 0.6]]:
				var a := i * TAU / n; var e := (i + 1) * TAU / n; var l := [Vector2(cos(a), sin(a)) * q[0], Vector2(cos(e), sin(e)) * q[0], Vector2(cos(e), sin(e)) * q[1], Vector2(cos(a), sin(a)) * q[1]]
				if q[0] == 0.0: l[1] = l[0]
				_bodenstueck(m, l, bm, [q[2], q[2], q[3], q[3]])
	else:
		var xs := _dicht([-rb.b / 2, -rb.b / 2 + 0.6, rb.b / 2 - 0.6, rb.b / 2], 2.2); var zs := _dicht([-rb.t / 2, -rb.t / 2 + 0.6, rb.t / 2 - 0.6, rb.t / 2], 2.2); var nx := xs.size(); var nz := zs.size()
		for i in nx - 1: for j in nz - 1:
			var d := []; for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]: d.append((0.62 if q[0] in [0, nx - 1] else 1.0) * (0.62 if q[1] in [0, nz - 1] else 1.0))
			_bodenstueck(m, [Vector2(xs[i], zs[j]), Vector2(xs[i + 1], zs[j]), Vector2(xs[i + 1], zs[j + 1]), Vector2(xs[i], zs[j + 1])], bm, d)
# Boden und Decke reichen ein Stück über die Wände hinaus, falls die Kamera dahinter steht
func _saum(m: Moebel, y: float, no: Vector3, bild: int, f: Color, nur_traufe := false) -> void:
	var g: float = 1.0 / Moebel.MASS[bild]; var w := 2.6; var x := rb.b * 0.5; var z := rb.t * 0.5; var l := [[-x - w, -z - w, x + w, -z], [-x - w, z, x + w, z + w], [-x - w, -z, -x, z], [x, -z, x + w, z]]
	if rb.rund: var a := x * 0.93; l = [[-a - w, -a - w, a + w, -a], [-a - w, a, a + w, a + w], [-a - w, -a, -a, a], [a, -a, a + w, a]]
	for i in 4:
		if nur_traufe and (i < 2) != rb.first: continue
		var q: Array = l[i]; m.q4(Vector3(q[0], y, q[1]), Vector3(q[2], y, q[1]), Vector3(q[2], y, q[3]), Vector3(q[0], y, q[3]), no, [Vector2(q[0], q[1]) * g, Vector2(q[2], q[1]) * g, Vector2(q[2], q[3]) * g, Vector2(q[0], q[3]) * g], bild, f, [0.62, 0.62, 0.62, 0.62])
func _bodenstueck(m: Moebel, l: Array, bm: float, d: Array) -> void:
	var p := []; var u := []; for q in l: p.append(Vector3(q.x, 0, q.y)); u.append((q if rb.b >= rb.t or rb.bb != Moebel.DIELEN else Vector2(q.y, q.x)) * bm)
	if l[0] == l[1]:
		var f := [0, 2, 3] if (p[3] - p[0]).cross(p[2] - p[0]).y > 0.0 else [0, 3, 2]
		for i in f: m.v.append(p[i]); m.n.append(Vector3.UP); m.ex.append(Vector2(rb.bb, 0)); m.c.append(Color(rb.bf, 1.0)); m.uv.append(u[i])
	else: m.q4(p[0], p[1], p[2], p[3], Vector3.UP, u, rb.bb, rb.bf, d)
func _dicht(l: Array, weit: float) -> Array:
	var a := [l[0]]
	for i in range(1, l.size()):
		var n := maxi(1, int(ceil((l[i] - l[i - 1]) / weit))); for k in n: a.append(lerpf(l[i - 1], l[i], float(k + 1) / n))
	return a
func _loch(m: Moebel, w: Dictionary, q: Array, dicke: float, gm: float) -> void:
	if q[4] == "gang": return
	var no := Vector3(w.n.x, 0, w.n.y); var d := Vector3(w.d.x, 0, w.d.y); var yaw := atan2(w.n.x, w.n.y); var ti := dicke if q[4] == "fenster" else 0.22 if q[4] == "tuer" else 0.62; var u0: float = q[0]; var u1: float = q[1]; var v0: float = q[2]; var v1: float = q[3]; var mu := (u0 + u1) * 0.5; var br := u1 - u0; var hh := v1 - v0
	var he := [1.0, 1.0, 0.72, 0.72] if q[4] != "nische" else [0.8, 0.8, 0.35, 0.35]; var sch := 0.09 if q[4] == "fenster" and dicke > 0.3 else 0.0      # Laibung läuft nach außen zu
	for s in [[u0, u0 + sch, d], [u1, u1 - sch, -d]]: m.q4(_eck(w, s[0], v0), _eck(w, s[0], v1), _eck(w, s[1], v1, ti), _eck(w, s[1], v0, ti), s[2], [Vector2(0, -v0) * gm, Vector2(0, -v1) * gm, Vector2(ti, -v1) * gm, Vector2(ti, -v0) * gm], rb.wb, rb.wf, he)
	m.q4(_eck(w, u0, v1), _eck(w, u1, v1), _eck(w, u1 - sch, v1, ti), _eck(w, u0 + sch, v1, ti), Vector3.DOWN, [Vector2(u0, 0) * gm, Vector2(u1, 0) * gm, Vector2(u1, ti) * gm, Vector2(u0, ti) * gm], rb.wb, rb.wf, he)
	m.q4(_eck(w, u0, v0), _eck(w, u1, v0), _eck(w, u1 - sch, v0, ti), _eck(w, u0 + sch, v0, ti), Vector3.UP, [Vector2(u0, 0) * gm, Vector2(u1, 0) * gm, Vector2(u1, ti) * gm, Vector2(u0, ti) * gm], rb.wb if v0 > 0.1 else rb.bb, rb.wf if v0 > 0.1 else rb.bf, he)
	var alt := m.t0; var hz: Color = Moebel.TOENE[rb.ton]; m.t0 = Transform3D(Basis(Vector3.UP, yaw), _eck(w, mu, 0.0))
	match q[4]:
		"fenster":
			var f: float = 1.0 / Moebel.MASS[Moebel.GLAS]; var b2 := br * 0.5 - sch; m.hell = -1.25 if not tot else -0.8; _glas(m, b2, v0, v1, ti, f); m.hell = 0.0
			for s in [-1.0, 1.0]: m.k(Vector3(0.07, hh, 0.08), Vector3(s * (b2 - 0.03), (v0 + v1) * 0.5, -ti + 0.05), Vector3.ZERO, Moebel.HOLZ, hz); m.k(Vector3(b2 * 2, 0.07, 0.08), Vector3(0, v0 + 0.03 if s < 0 else v1 - 0.03, -ti + 0.05), Vector3.ZERO, Moebel.HOLZ, hz)
			m.k(Vector3(0.045, hh, 0.06), Vector3(0, (v0 + v1) * 0.5, -ti + 0.05), Vector3.ZERO, Moebel.HOLZ, hz)
			for i in (1 if hh < 1.4 else 3): m.k(Vector3(b2 * 2, 0.045, 0.06), Vector3(0, v0 + hh * ((i + 1.0) / (2.0 if hh < 1.4 else 4.0)), -ti + 0.05), Vector3.ZERO, Moebel.HOLZ, hz)
			m.k(Vector3(br + 0.16, 0.05, 0.16), Vector3(0, v0 - 0.02, 0.0), Vector3.ZERO, Moebel.HOLZ if rb.wb != Moebel.QUADER else Moebel.QUADER, hz)
			if rb.wb == Moebel.PUTZ: for s in [-1.0, 1.0]: m.k(Vector3(0.11, hh + 0.2, 0.07), Vector3(s * (br * 0.5 + 0.05), (v0 + v1) * 0.5, 0.0), Vector3.ZERO, Moebel.HOLZ, hz)
			if rb.wb == Moebel.PUTZ: m.k(Vector3(br + 0.34, 0.12, 0.08), Vector3(0, v1 + 0.05, 0.0), Vector3.ZERO, Moebel.HOLZ, hz)
			if rb.reich and not tot and hh < 1.4: for s in [-1.0, 1.0]: _vorhang(m, s, br, v0, v1)
		"tuer":
			var fl := 2 if br > 1.4 else 1; var n := 4 * fl
			for i in n: m.k(Vector3(br / n - 0.008, hh - 0.02, 0.06), Vector3(-br * 0.5 + (i + 0.5) * br / n, hh * 0.5, -0.15), Vector3.ZERO, Moebel.DIELEN, hz * _r.randf_range(0.8, 0.95), 0.006)
			for y in [0.35, hh - 0.4]: m.k(Vector3(br - 0.12, 0.13, 0.05), Vector3(0, y, -0.11), Vector3.ZERO, Moebel.HOLZ, hz * 0.85); m.k(Vector3(br * 0.42, 0.045, 0.015), Vector3(-br * 0.27, y, -0.08), Vector3.ZERO, Moebel.EISEN, Color(0.8, 0.8, 0.8), 0.004)
			for s in [-1.0, 1.0]: m.k(Vector3(0.14, hh + 0.12, 0.30), Vector3(s * (br * 0.5 + 0.04), (hh + 0.12) * 0.5, -0.08), Vector3.ZERO, Moebel.HOLZ, hz)
			m.k(Vector3(br + 0.36, 0.17, 0.32), Vector3(0, hh + 0.08, -0.08), Vector3.ZERO, Moebel.HOLZ, hz); m.dreh([[0.045, 0.0], [0.05, 0.012], [0.035, 0.02], [0.03, 0.01]], Vector3(br * 0.5 - 0.14 if fl == 1 else 0.10, 1.05, -0.115), 12, Moebel.EISEN, Color.WHITE, Vector3(PI / 2, 0, 0)); m.k(Vector3(br * 0.6, 0.07, 0.05), Vector3(0, 1.3, -0.09), Vector3(0, 0, 0.02), Moebel.HOLZ, hz * 0.8)
		"nische":
			m.t0 = alt; m.q4(_eck(w, u0, v0, ti), _eck(w, u1, v0, ti), _eck(w, u1, v1, ti), _eck(w, u0, v1, ti), no, [Vector2(0, 0), Vector2(br, 0) * 0.45, Vector2(br, -hh) * 0.45, Vector2(0, -hh) * 0.45], Moebel.BRUCH, Color(0.7, 0.68, 0.66), [0.35, 0.35, 0.3, 0.3]); m.dazu(Moebel.hol("truhe", "dunkel", 1), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 0.72), _eck(w, mu, 0.0, 0.58))); m.dazu(Moebel.hol("wandkerze", "dunkel", 0), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 0.7), _eck(w, mu, 0.2, 0.6)))
	m.t0 = alt
func _glas(m: Moebel, b2: float, v0: float, v1: float, ti: float, f: float) -> void: m.q4(Vector3(-b2, v0, -ti), Vector3(b2, v0, -ti), Vector3(b2, v1, -ti), Vector3(-b2, v1, -ti), Vector3(0, 0, 1), [Vector2(-b2, -v0) * f, Vector2(b2, -v0) * f, Vector2(b2, -v1) * f, Vector2(-b2, -v1) * f], Moebel.GLAS, Color.WHITE, [1, 1, 1, 1])
var _stofff := Color(0.5, 0.2, 0.18)
func _vorhang(m: Moebel, s: float, br: float, v0: float, v1: float) -> void:
	if s < 0: _stofff = Moebel.KISSEN[1 + _r.randi() % 5] * 0.9; _stofff.a = 1.0; m.rohr([Vector3(-br * 0.5 - 0.25, v1 + 0.16, 0.10), Vector3(br * 0.5 + 0.25, v1 + 0.16, 0.10)], 0.014, 0.014, Moebel.EISEN, Color.WHITE, 6)
	m.tuch(func(a: float, t: float): return Vector3(s * (br * 0.5 + 0.18 - 0.17 * a * (1.0 - 0.35 * sin(t * PI))) if s < 0 else br * 0.5 + 0.01 + 0.17 * a * (1.0 - 0.35 * sin(t * PI)) + 0.0, v1 + 0.15 - t * (v1 - v0 + 0.32), 0.10 + 0.028 * sin(a * 19.0)), 9, 5, Moebel.LEINEN, _stofff, Vector2(1, 5))
func _fachwerk(m: Moebel, w: Dictionary) -> void:
	var hz: Color = Moebel.TOENE[rb.ton] * 0.95; var yaw := atan2(w.n.x, w.n.y); var alt := m.t0; var hh := rb.h; var frei := func(u: float) -> bool: return not w.loch.any(func(q): return u > q[0] - 0.2 and u < q[1] + 0.2)
	m.t0 = Transform3D(Basis(Vector3.UP, yaw), Vector3(w.o.x, 0, w.o.y)); var a: float = 1.0 if Vector3(w.d.x, 0, w.d.y).dot(m.t0.basis.x) > 0 else -1.0; var n := maxi(1, roundi(w.l / 1.55))
	for i in n + 1:
		var u: float = clampf(w.l * i / n, 0.07, w.l - 0.07); if not frei.call(u): continue
		var oben: float = minf(rb.decke(w.o.x + w.d.x * u, w.o.y + w.d.y * u), w.h if w.innen else 99.0); m.k(Vector3(0.15, oben, 0.09), Vector3(a * u, oben * 0.5, 0.0), Vector3.ZERO, Moebel.HOLZ, hz * _r.randf_range(0.9, 1.05))
	m.k(Vector3(w.l, 0.16, 0.11), Vector3(a * w.l * 0.5, hh - 0.06, 0.0), Vector3.ZERO, Moebel.HOLZ, hz)
	var u0 := 0.0
	for q in w.loch + [[w.l, w.l, 0, 0, "x"]]:
		if q[4] in ["tuer", "gang", "nische", "x"] and q[0] - u0 > 0.3: m.k(Vector3(q[0] - u0, 0.14, 0.05), Vector3(a * (q[0] + u0) * 0.5, 0.07, 0.0), Vector3.ZERO, Moebel.HOLZ, hz * 0.9)
		if q[4] in ["tuer", "gang", "nische"]: u0 = q[1]
	m.t0 = alt
func _dach(m: Moebel) -> void:
	var hz: Color = Moebel.TOENE[rb.ton]; var dk := hz * 0.72; dk.a = 1.0; var b := rb.b; var t := rb.t; var hh := rb.h; var gr: bool = b * t > 160.0
	if rb.dach != "stuhl": _saum(m, hh + 0.02, Vector3.DOWN, Moebel.DIELEN if rb.dach == "balken" else Moebel.BRUCH if rb.dach == "gewoelbe" else Moebel.STROH, dk if rb.dach != "gewoelbe" else rb.wf * 0.8)
	else: _saum(m, hh + 0.02, Vector3.DOWN, Moebel.DIELEN, dk, true)
	if rb.dach == "kegel":
		var n := 20; var ra := b * 0.5 + 0.03; var sp := hh + ra * 0.85
		for i in n:
			var a := i * TAU / n; var e := (i + 1) * TAU / n
			for q in [[ra, ra * 0.5, 0.95, 0.7], [ra * 0.5, 0.25, 0.7, 0.35]]: m.q4(Vector3(cos(a) * q[0], sp - q[0] * 0.85, sin(a) * q[0]), Vector3(cos(e) * q[0], sp - q[0] * 0.85, sin(e) * q[0]), Vector3(cos(e) * q[1], sp - q[1] * 0.85, sin(e) * q[1]), Vector3(cos(a) * q[1], sp - q[1] * 0.85, sin(a) * q[1]), Vector3(0, -1, 0), [Vector2(i * 0.9, q[0]) * 0.6, Vector2((i + 1) * 0.9, q[0]) * 0.6, Vector2((i + 1) * 0.9, q[1]) * 0.6, Vector2(i * 0.9, q[1]) * 0.6], Moebel.STROH, Color(0.66, 0.58, 0.46), [q[2], q[2], q[3], q[3]])
			if i % 2 == 0: var p := Vector3(cos(a) * ra, hh - 0.05, sin(a) * ra); m.rohr([p, Vector3(cos(a) * 0.2, sp - 0.28, sin(a) * 0.2)], 0.075, 0.05, Moebel.HOLZ, hz * 0.85, 7)
		for i in n: var a := i * TAU / n; var e := (i + 1) * TAU / n; m.rohr([Vector3(cos(a), 0, sin(a)) * ra * 0.55 + Vector3(0, sp - ra * 0.55 * 0.85 - 0.12, 0), Vector3(cos(e), 0, sin(e)) * ra * 0.55 + Vector3(0, sp - ra * 0.55 * 0.85 - 0.12, 0)], 0.04, 0.04, Moebel.HOLZ, hz * 0.8, 6); m.rohr([Vector3(cos(a), 0, sin(a)) * (ra - 0.06) + Vector3(0, hh, 0), Vector3(cos(e), 0, sin(e)) * (ra - 0.06) + Vector3(0, hh, 0)], 0.07, 0.07, Moebel.HOLZ, hz * 0.8, 6)
		m.k(Vector3(b * 0.99, 0.12, 0.12), Vector3(0, hh + 0.1, -0.2), Vector3.ZERO, Moebel.HOLZ, hz * 0.8); return
	if rb.dach == "gewoelbe":
		var xs := _dicht([-b / 2, b / 2], 3.0); var zs := _dicht([-t / 2, t / 2], 3.0); var fa: Color = rb.wf * 0.82
		for i in xs.size() - 1: for j in zs.size() - 1: var l := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]].map(func(q): return Vector3(xs[q[0]], hh, zs[q[1]])); m.q4(l[0], l[1], l[2], l[3], Vector3.DOWN, l.map(func(p): return Vector2(p.x, p.z) * 0.45), Moebel.BRUCH, fa, [0.7, 0.7, 0.7, 0.7])
		return
	if rb.dach == "balken":
		var xs := _dicht([-b / 2, b / 2], 3.2); var zs := _dicht([-t / 2, t / 2], 3.2); var ma := 1.0 / 2.0
		for i in xs.size() - 1: for j in zs.size() - 1:
			var l := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]].map(func(q): return Vector3(xs[q[0]], hh, zs[q[1]])); m.q4(l[0], l[1], l[2], l[3], Vector3.DOWN, l.map(func(p): return (Vector2(p.x, p.z) if b < t else Vector2(p.z, p.x)) * ma), Moebel.DIELEN, dk, [0.8, 0.8, 0.8, 0.8])
		var quer := b <= t; var lang := t if quer else b; var sp := b if quer else t; var st := 0.24 if hh < 4.0 else 0.38; var n := int(lang / (1.25 if hh < 4.0 else 2.4))
		for i in n: var q := -lang / 2 + (i + 0.5) * lang / n; m.k(Vector3(sp, st, st * 0.85) if quer else Vector3(st * 0.85, st, sp), Vector3(0, hh - st * 0.5, q) if quer else Vector3(q, hh - st * 0.5, 0), Vector3.ZERO, Moebel.HOLZ, hz * 0.85, 0.02)
		if minf(b, t) > 7.4: m.k(Vector3(st * 1.2, st * 1.15, lang) if quer else Vector3(lang, st * 1.15, st * 1.2), Vector3(0, hh - st * 1.5, 0), Vector3.ZERO, Moebel.HOLZ, hz * 0.8, 0.02)
		return
	var s := (t if rb.first else b) * 0.5; var lg := b if rb.first else t; var ho_ := s * 0.78; var w := atan(0.78); var len_ := s / cos(w); var stroh: bool = typ in ["kate", "stallung", "wohnstall"] and _r.randf() < 0.7
	var pk := func(a: float, q: float, y: float) -> Vector3: return Vector3(a, y, q) if rb.first else Vector3(q, y, a)
	for sg in [-1.0, 1.0]:
		var ls := [-lg / 2 - 2.6] + _dicht([-lg / 2, lg / 2], 3.0) + [lg / 2 + 2.6]
		for i in ls.size() - 1:
			for q in [[1.0, 0.5, 0.9, 0.75], [0.5, 0.0, 0.75, 0.42]]: m.q4(pk.call(ls[i], sg * s * q[0], hh + ho_ * (1.0 - q[0])), pk.call(ls[i + 1], sg * s * q[0], hh + ho_ * (1.0 - q[0])), pk.call(ls[i + 1], sg * s * q[1], hh + ho_ * (1.0 - q[1])), pk.call(ls[i], sg * s * q[1], hh + ho_ * (1.0 - q[1])), Vector3.DOWN, [Vector2(ls[i], len_ * q[0]) * 0.55, Vector2(ls[i + 1], len_ * q[0]) * 0.55, Vector2(ls[i + 1], len_ * q[1]) * 0.55, Vector2(ls[i], len_ * q[1]) * 0.55], Moebel.STROH if stroh else Moebel.DIELEN, Color(0.62, 0.55, 0.44) if stroh else dk, [q[2], q[2], q[3], q[3]])
		var n := int(lg / 1.15)
		for i in n + 1: var a := clampf(-lg / 2 + i * lg / n, -lg / 2 + 0.08, lg / 2 - 0.08); m.k(Vector3(0.12, 0.17, len_) if rb.first else Vector3(len_, 0.17, 0.12), pk.call(a, sg * s * 0.5, hh + ho_ * 0.5 - 0.06), Vector3(sg * w, 0, 0) if rb.first else Vector3(0, 0, -sg * w), Moebel.HOLZ, hz * 0.85)
		for q in [0.5]: m.k(Vector3(lg, 0.16, 0.14) if rb.first else Vector3(0.14, 0.16, lg), pk.call(0.0, sg * s * q, hh + ho_ * (1.0 - q) - 0.2), Vector3.ZERO, Moebel.HOLZ, hz * 0.8)
	m.k(Vector3(lg, 0.2, 0.16) if rb.first else Vector3(0.16, 0.2, lg), pk.call(0.0, 0.0, hh + ho_ - 0.14), Vector3.ZERO, Moebel.HOLZ, hz * 0.75)
	var nb := maxi(2, roundi(lg / (2.9 if not gr else 3.6))); var d := 0.2 if not gr else 0.28
	for i in nb:
		var a := -lg / 2 + (i + 0.5) * lg / nb; if rb.waende.any(func(q): return q.innen and absf((q.o.x if rb.first else q.o.y) - a) < 0.3 and absf(q.d.x if rb.first else q.d.y) < 0.5): a += 0.45
		m.k(Vector3(d, d * 1.1, s * 2) if rb.first else Vector3(s * 2, d * 1.1, d), pk.call(a, 0.0, hh + 0.04), Vector3.ZERO, Moebel.HOLZ, hz * 0.85, 0.02); m.k(Vector3(d * 0.85, ho_ - 0.2, d * 0.85), pk.call(a, 0.0, hh + ho_ * 0.5), Vector3.ZERO, Moebel.HOLZ, hz * 0.85)
		for sg in [-1.0, 1.0]: var l2 := s * 0.52; m.k(Vector3(d * 0.6, d * 0.7, l2) if rb.first else Vector3(l2, d * 0.7, d * 0.6), pk.call(a, sg * s * 0.21, hh + ho_ * 0.30), Vector3(-sg * 0.78, 0, 0) if rb.first else Vector3(0, 0, sg * 0.78), Moebel.HOLZ, hz * 0.8)

# ── Flammen, Lichthöfe, Fensterlicht, Staub ──
func _lichtnetz(m: Moebel, weg: Dictionary) -> void:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var x := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	var tafel := func(p: Vector3, b: float, art: float, f: Color) -> void:
		var k := v.size(); for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: v.append(p); u.append(q); x.append(Vector2(b, art)); c.append(f)
		ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var gr := []            # Kerzen zu Gruppen zusammenfassen
	for fi in m.fl.size():
		if weg.has(fi): continue
		var f: Array = m.fl[fi]; if tot and _r.randf() < (0.30 if leben else 0.86): continue
		if f[2] >= 0.4 and tot and not leben: continue
		tafel.call(f[0], f[1], 0.0, Color(1, 1, 1, f[2])); var da := false
		if f[2] >= 0.4: tafel.call(f[0] + Vector3(0, f[1] * 0.5, 0), f[1] * 3.4, 1.0, Color(1.0, 0.45, 0.14, 0.42)); if leben: quellen.append({"p": f[0] + Vector3(0, 0.25, 0), "f": Color(1.0, 0.60, 0.30), "st": 2.0, "rw": 9.0, "art": 1})
		if f[2] >= 0.4: continue
		for g in gr: if g[0].distance_to(f[0]) < 1.1: g[0] = (g[0] * g[1] + f[0]) / (g[1] + 1.0); g[1] += 1.0; da = true; break
		if not da: gr.append([f[0], 1.0])
	for g in gr: tafel.call(g[0] + Vector3(0, 0.05, 0), 0.55 + 0.25 * sqrt(g[1]), 1.0, Color(1.0, 0.62, 0.28, 0.34)); quellen.append({"p": g[0] + Vector3(0, 0.12, 0), "f": Color(1.0, 0.70, 0.42), "st": 0.95 + 0.30 * minf(4.0, g[1]), "rw": 7.5 if rb.h < 4.0 else 10.0, "art": 1})
	if not tot: for f in rb.feuer: quellen.append({"p": f.p + Vector3(f.n.x, 0, f.n.y) * 0.75 + Vector3(0, 0.45, 0), "f": Color(1.0, 0.63, 0.34), "st": 3.4 * f.st, "rw": 10.0 if rb.h < 4.0 else 13.0, "art": 0})
	for si in rb.stuecke.size(): if rb.stuecke[si][0] == "seelenkerze" and not _zu.has(si): var sp: Vector3 = rb.stuecke[si][3] * Vector3(0, 1.15, 0.30); tafel.call(sp, 0.95, 1.0, Color(0.35, 0.62, 1.0, 0.5)); quellen.append({"p": sp + Vector3(0, 0.3, 0), "f": Color(0.42, 0.68, 1.0), "st": 1.9, "rw": 8.0, "art": 0})
	# Fenster: Lichtfleck am Boden, Strahl, Staub
	var fl := 0
	for f in rb.fenster:
		var n := Vector3(f.n.x, 0, f.n.y); var d := Vector3(f.n.y, 0, -f.n.x); var p := Vector3(f.p.x, 0, f.p.z) - n * 0.2; quellen.append({"p": f.p + n * 0.7, "f": Color.WHITE, "st": 1.5 * minf(1.6, f.b * (f.y1 - f.y0)), "rw": 6.0 if rb.h < 4.0 else 10.0, "art": 2})
		if fl >= 5 or absi(hash(f.p)) % 5 < 2: continue
		var schr := d * _r.randf_range(-0.4, 0.4); var a0: Vector3 = p + (n + schr) * f.y0 / 0.85; var a1: Vector3 = p + (n + schr) * f.y1 / 0.85; var e0 := Vector2(a1.x, a1.z); if rb.sperr.size() and not _frei_linie(Vector2(f.p.x, f.p.z) + f.n * 0.2, e0) or rb.innen_fern(e0): continue
		fl += 1; var b2: float = f.b * 0.42; var l := [a0 - d * b2, a0 + d * b2, a1 + d * b2, a1 - d * b2]; var mi: Vector3 = (a0 + a1) * 0.5; var an := Color(1, 0.96, 0.88, 0.42); var aus := Color(1, 0.96, 0.88, 0.0); var k := v.size()
		for q in l: v.append(Vector3(q.x, 0.02, q.z)); c.append(an)
		for q in l: var e: Vector3 = q + (q - mi).normalized() * 0.28; v.append(Vector3(e.x, 0.02, e.z)); c.append(aus)
		for i in 8: u.append(Vector2(0.5, 0.5)); x.append(Vector2(0, 2))
		ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3]); for i in 4: var j := (i + 1) % 4; ix.append_array([k + i, k + j, k + 4 + j, k + i, k + 4 + j, k + 4 + i])
		var fe := [p - d * b2 + Vector3(0, f.y0, 0), p + d * b2 + Vector3(0, f.y0, 0), p + d * b2 + Vector3(0, f.y1, 0), p - d * b2 + Vector3(0, f.y1, 0)]
		for i in 4:
			var j := (i + 1) % 4; k = v.size(); for q in [fe[i], fe[j]]: v.append(q); c.append(Color(1, 0.96, 0.88, 0.075))
			for q in [l[j], l[i]]: v.append(q); c.append(Color(1, 0.96, 0.88, 0.004))
			for q in 4: u.append(Vector2(0.5, 0.5)); x.append(Vector2(0, 2))
			ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
		for i in 7: tafel.call(p + (n + schr) * _r.randf_range(0.5, 2.2) + d * _r.randf_range(-0.5, 0.5) + Vector3(0, _r.randf_range(0.5, 1.8), 0), _r.randf_range(0.012, 0.028), 3.0, Color(1, 1, 1, 0.5))
	if v.is_empty(): return
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = x; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var ms := ArrayMesh.new(); ms.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi2 := _stell_netz(ms, _mat_l); mi2.extra_cull_margin = 3.0; _lichter.append(mi2)
# ── Bodenschatten unter Möbeln, Spinnweben ──
func _schatten() -> void:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var x := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	if _schattennetz: _schattennetz.queue_free(); _schattennetz = null
	var rs := _r.state; _r.seed = hash(hid) + 6
	for si in rb.stuecke.size():
		if _zu.has(si): continue
		var s: Array = rb.stuecke[si]; var m: Array = Moebelmasse.M[s[0]]; var t: Transform3D = s[3]; if absf(t.origin.y) > 0.05 or m[2] < 0.15 or m[3] == 0 and m[2] > 1.5: continue
		var k := v.size(); var hb: float = m[0]; var tf: float = m[1]; var st := 0.62 if m[3] == 1 else 0.42; var ra := 0.30 if m[3] == 1 else 0.16
		for q in [[0.03, st], [-ra, 0.0]]:
			for e in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]: v.append(t * Vector3(e.x * (hb - q[0]), 0, (q[0] if e.y == 0 else tf - q[0])) + Vector3(0, 0.014, 0)); u.append(Vector2.ZERO); x.append(Vector2.ZERO); c.append(Color(0, 0, 0, q[1]))
		ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3]); for i in 4: var j := (i + 1) % 4; ix.append_array([k + i, k + j, k + 4 + j, k + i, k + 4 + j, k + 4 + i])
	if tot or typ in ["lager", "stallung", "turm"]:
		var ecken := []; var bx := rb.b / 2 - 0.02; var tz := rb.t / 2 - 0.02; if not rb.rund: ecken = [[-bx, -tz, 1, 1], [bx, -tz, -1, 1], [bx, tz, -1, -1], [-bx, tz, 1, -1]]
		for q in rb.tueren: ecken.append([q[0].x + (0.5 if q[1] == "x" else 0.16), q[0].y + (0.16 if q[1] == "x" else 0.5), -1, 1])
		for e in ecken:
			for i in (3 if tot else 1):
				var g := _r.randf_range(0.7, 1.5); var y := rb.h - 0.04 if i == 0 else _r.randf_range(1.2, rb.h); var k := v.size(); var p := Vector3(e[0], y, e[1]); var a := Vector3(e[2] * g, -0.05 * g, 0.1 * e[3]); var b := Vector3(0.1 * e[2], -g * 0.55, e[3] * g * 0.75)
				for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: v.append(p + a * q.x + b * q.y); u.append(q); x.append(Vector2(1, 0)); c.append(Color(1, 1, 1, 1))
				ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	if v.is_empty(): return
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = x; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var ms := ArrayMesh.new(); ms.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _schattennetz = _stell_netz(ms, _mat_s); _r.state = rs
var _schattennetz: MeshInstance3D
func _regal_beweglich() -> void:
	if rb.geheim.is_empty(): return
	var s: Array = rb.geheim.stueck; schrank_n = _stell_netz(Moebel.hol(s[0], s[1], s[2]).netz(_mat_r)); schrank_n.transform = s[3]
	if hid in gem.get("geheim", []): _regal_auf(true); neu_raster()
func _lampen() -> void:
	for i in 6: var l := OmniLight3D.new(); l.shadow_enabled = false; l.omni_attenuation = 1.15; l.light_energy = 0.0; l.light_specular = 0.4; l.visible = false; add_child(l); pool.append({"l": l, "q": null, "e": 0.0})
	if typ == "schenke" and not tot or leben and leben.feier != "": musik = AudioStreamPlayer.new(); var st: AudioStreamOggVorbis = load("res://assets/ton/%s.ogg" % ("schenke" if typ == "schenke" else "ball")); st.loop = true; musik.stream = st; musik.volume_db = -60; add_child(musik); musik.play(randf() * st.get_length())

# ── Licht je Bild ──
func _fensterfarbe() -> Color:
	var u: float = h.u.stunde; var t: float = h.u.tag(); var daem := (smoothstep(16.8, 19.2, u) * (1.0 - smoothstep(19.8, 20.8, u))) + smoothstep(5.0, 6.0, u) * (1.0 - smoothstep(6.6, 8.2, u)); var f := Color(0.86, 0.93, 1.0).lerp(Color(1.0, 0.62, 0.34), minf(1.0, daem)); var ta := Leute.tal(zone)
	if ta == "D": f = Color(0.55, 0.68, 0.86); t *= 0.55
	elif ta == "S": t *= 0.75
	return Color(0.045, 0.065, 0.14).lerp(f, t) + Color(0.5, 0.55, 0.8) * h.u.blitz
func _process(dt: float) -> void:
	if erst:
		erst = false; if h.u.umg.sky: _sky = h.u.umg.sky
		h.u.umg.sky = null; h.held.setz(start, neu_yaw); h.held.kpitch = -0.16; h.held.kd = 2.4; h.oben = tr.vor; Figur.fleck_an = true; h.gebiet = Leute.tal(zone) if Leute.tal(zone) in ["E", "B", "D", "S", "H"] else h.gebiet; if h.hund: h.hund.position = W.geh(start, Vector3(0.7, 0, 0.3), 0.3)
	_z += dt
	if bau_.size():
		var a := Time.get_ticks_usec()
		while bau_.size() and Time.get_ticks_usec() - a < 7000: var b: int = Time.get_ticks_usec(); (bau_.pop_front() as Callable).call(); _bild_max = maxf(_bild_max, (Time.get_ticks_usec() - b) * 0.001)
		_bauzeit += (Time.get_ticks_usec() - a) * 0.001; h.ui.schwarz = maxf(h.ui.schwarz, 1.12)
	var e: Environment = h.u.umg; var ff := _fensterfarbe(); var hell := ff.get_luminance(); var kalt := Color(0.40, 0.47, 0.60); var ta := Leute.tal(zone)
	h.u.kuppel.render_target_update_mode = SubViewport.UPDATE_DISABLED; var nacht := 1.0 - smoothstep(0.05, 0.55, hell); if h.u.traglicht: h.u.traglicht.visible = true; h.u.traglicht.light_energy = 0.55 + 0.15 * nacht; h.u.traglicht.light_color = Color(1.0, 0.86, 0.72) if not tot else Color(0.7, 0.82, 1.0); h.u.traglicht.position = h.held.kam.global_position.lerp(h.held.position + Vector3(0, 2.0, 0), 0.6)
	for l in h.u.lichter: l.visible = false
	var gross := rb.h > 4.0; e.background_color = Color(0.006, 0.006, 0.008); e.fog_sky_affect = 0.0; e.ambient_light_color = Color(1.0, 0.84, 0.66).lerp(Color(0.92, 0.93, 0.96), minf(1.0, hell * 0.85)) if not tot else kalt.lerp(Color(0.70, 0.78, 0.88), hell); e.ambient_light_energy = 0.40 + 0.06 * nacht + (0.10 if gross else 0.0) + (0.25 if tot else 0.0)
	e.fog_height_density = 0.0; e.fog_density = 0.004 if not tot else 0.012; e.fog_light_color = (Color(0.10, 0.075, 0.05) if not tot else Color(0.09, 0.11, 0.14)) * (0.4 + hell); e.tonemap_exposure = 1.05; e.adjustment_contrast = 1.06; e.adjustment_saturation = 1.04 if ta != "D" else 0.86
	_mat_r.set_shader_parameter("fenster", ff * 1.5); _mat_l.set_shader_parameter("fenster", ff * smoothstep(0.12, 0.6, hell)); _mat_l.set_shader_parameter("feuer", 0.95 + 0.08 * sin(_z * 8.0))
	_licht(dt, ff, hell); _kamera_nah()
	if musik: musik.volume_db = linear_to_db(maxf(0.0002, float(S.d.opt.musik) * (0.55 if h.zustand != "rede" else 0.2) * minf(1.0, _z * 0.7) * (leben.laut() if leben else 1.0) * (0.0 if not h.ruhig else 1.0)))
func _licht(dt: float, ff: Color, hell: float) -> void:
	var p := h.held.position - o; _pt -= dt
	if _pt < 0.0 and pool.size():
		_pt = 0.35; var l := []
		for q in quellen: if q.art != 2 or hell > 0.12: var w: float = q.st * (hell if q.art == 2 else 1.0); l.append([p.distance_to(q.p) - w * 1.6, q])
		l.sort_custom(func(a, b): return a[0] < b[0]); l = l.slice(0, pool.size()).map(func(a): return a[1])
		for x in pool:
			if x.q != null and not l.any(func(q): return is_same(q, x.q)): x["weg"] = true
			else: x["weg"] = false
		for q in l: if not pool.any(func(x): return x.q != null and is_same(q, x.q)): for x in pool: if x.q == null: x.q = q; x.l.position = q.p; x.l.omni_range = q.rw; x.e = 0.0 if _z > 1.5 else 1.0; break
	for x in pool:
		if x.q == null: x.l.visible = false; continue
		x.e = move_toward(x.e, 0.0 if x.get("weg", false) else 1.0, dt * 2.5); if x.e <= 0.0 and x.get("weg", false): x.q = null; continue
		var q: Dictionary = x.q; var s: float = q.p.x * 3.0; var fl: float = [0.82 + 0.13 * sin(_z * 9.0 + s) + 0.09 * sin(_z * 23.0 + s * 2.0), 0.94 + 0.05 * sin(_z * 7.0 + s), 1.0][q.art]
		x.l.visible = true; x.l.light_color = q.f if q.art != 2 else ff / maxf(0.01, maxf(ff.r, maxf(ff.g, ff.b))); x.l.light_energy = q.st * fl * x.e * (0.75 * hell if q.art == 2 else 1.0)
# Steht die Kamera hinter einer Wand, fängt das Bild erst davor an
func _kamera_nah() -> void:
	var k := h.held.kam; var c := k.global_position - o; var v := -k.global_basis.z; var n := 0.1; var aus := 0.0
	# Blick entlang einer Wand: Kamera seitlich im Raum halten
	if not rb.rund:
		if absf(v.x) <= 0.45: c.x = clampf(c.x, -rb.b * 0.5 + 0.3, rb.b * 0.5 - 0.3)
		if absf(v.z) <= 0.45: c.z = clampf(c.z, -rb.t * 0.5 + 0.3, rb.t * 0.5 - 0.3)
		c.y = minf(c.y, maxf(1.5, rb.decke(clampf(c.x, -rb.b * 0.5, rb.b * 0.5), clampf(c.z, -rb.t * 0.5, rb.t * 0.5)) - 0.3)); k.global_position = c + o
	else: c.y = minf(c.y, rb.h - 0.1); k.global_position = c + o
	if rb.rund:
		aus = Vector2(c.x, c.z).length() - rb.b * 0.5
		if aus > -0.5: n = (aus + 0.5) / maxf(0.35, -(v.x * c.x + v.z * c.z) / maxf(0.1, Vector2(c.x, c.z).length()))
	else:
		for q in [[c.x - rb.b * 0.5, -v.x], [-c.x - rb.b * 0.5, v.x], [c.z - rb.t * 0.5, -v.z], [-c.z - rb.t * 0.5, v.z]]: if q[0] > -0.5 and q[1] > 0.45: n = maxf(n, (q[0] + 0.32) / q[1])
	k.near = clampf(n, 0.1, maxf(0.1, c.distance_to(h.held.position + Vector3(0, 1.3, 0) - o) - 0.6))
	if h.hund: var hv: Vector3 = h.hund.position + Vector3(0, 0.4, 0) - k.global_position; h.hund.visible = hv.dot(v) > k.near + 0.3
func klang(dt: float) -> void:
	var p := h.held.position - o; _feuer_nah = 0.0
	if not tot: for f in rb.feuer: _feuer_nah = maxf(_feuer_nah, 1.0 - p.distance_to(f.p) / 11.0)
	var heil: float = float(S.d.hp) / S.max_hp(); Ton.lage({"gebiet": h.gebiet, "tag": h.u.tag(), "kerker": typ == "burgkeller", "stueck": "V" if typ == "burgkeller" or tot and typ == "burg" else "", "kampf": not h.ruhig and h.zustand == "spiel", "dorf": false, "gefahr": clampf((0.5 - heil) / 0.4, 0.0, 1.0), "regen": 0.0, "sturm": 0.0, "feuer": minf(1.0, _feuer_nah * 1.7), "wasser": 0.0, "lava": 0.0, "pos": h.held.position}, dt)
	for n in Ton.ziel: if not n in ["feuer", "herz", "unheil"]: Ton.ziel[n] *= 0.16
	Ton.ziel.regen = h.u.regen * 0.10; if tot or typ == "burgkeller": Ton.ziel.hoehle = 0.22
	Ton._zt = maxf(Ton._zt, 4.0); if musik: Ton.phase = "ruhe"; Ton.phase_t = 0.0

# ── Verlassen ──
static var _sky: Sky
func ende() -> void:
	# haupt räumt gleich auf; hier alles zurückstellen, was der Raum verändert hat
	if _sky: h.u.umg.sky = _sky  # sonst malt der Himmel trotz BG_COLOR mit
	h.ui.rufe.clear(); h.held.kam.near = 0.1; Figur.fleck_an = h.u.qual == 0; for b in h.leute.values(): b.queue_free()
	h.leute.clear()
	for k in _aussen:
		if k == "_" or not is_instance_valid(_aussen[k]): continue
		var b: Buerger = _aussen[k]; if _tot_(k) and not b.tot: b.queue_free(); continue
		h.leute[k] = b; b.visible = true; if not b.tot: b.plan(true)
	_aussen = {}; h.oben = tr.vor
func nach(art: String, yaw := PI, vom := "hoch") -> void:
	# anderes Stockwerk desselben Hauses
	h.ui.rufe.clear(); h.ui.blende(); Ton.spiel("knarren" if Ton.EINZEL.has("knarren") else "tuer", 0.7); for b in h.leute.values(): b.queue_free()
	h.leute.clear(); h._leere(); for d in h.dinge.duplicate(): h._weg(d)
	var n := Innen.new(h, tr, art); n.neu_yaw = yaw
	if art == "":
		for d in n.rb.dinge: if d.was == vom: n.start = n.o + d.p; n.start = n.schieb(n.start, 0.38)
		n.neu_yaw = 0.0
	h.kerker = n; W.kerker = n; h.add_child(n); n.bier = bier; S.sag(n.th.n, "gross"); queue_free()

# ── Was man tun kann ──
const DIEBSGUT := {"burgkeller": 1.5, "burg": 3.0, "burgoben": 3.5, "buerger": 1.8, "halle": 2.0, "laden": 1.6, "tempel": 1.5, "kate": 0.6, "stallung": 0.5, "lager": 0.8}
func _dingliste() -> void:
	var nr := 0; var such: Dictionary = gem.get_or_add("such", {})
	for x in [["schaukelpferd", "pferd", "Schaukelpferd anstupsen"], ["bild", "bild", "Dem Porträt in die Augen sehen"]]:
		if x[0] == "bild" and not typ in ["buerger", "halle", "burgoben"]: continue
		for s in rb.stuecke: if s[0] == x[0]: var l: Transform3D = s[3]; rb.dinge.append({"p": l.origin + l.basis.z * 0.8, "was": x[1], "txt": x[2], "r": 0.2}); break
	if not rb.geheim.is_empty() and hid in gem.get("geheim", []): for d in rb.dinge: if d.was == "geheim": d.was = "nische"; d.txt = "Verstecktes Fach öffnen"
	_aufgaben(); if typ in PRIVAT and not tot and absi(hash(hid + "k")) % 4 == 0 and not _lose.any(func(q): return q.s == "katze"): _leg_lose("katze", rb.fundplatz(hash(hid) + 5), {"was": "katze", "txt": "Katze kraulen", "r": 0.3})
	for d in rb.dinge + _lose:
		nr += 1; var g := {"p": o + d.p, "art": "innen" if d.was != "tuer" else "ausgang", "was": d.was, "txt": d.txt, "r": d.r, "id": "in_%s_%d" % [hid, nr], "nr": nr, "art2": d.get("art2", ""), "auf": d.get("auf", ""), "lose": d}
		if d.was in ["such", "nische"] and int(S.d.tag) < int(such.get(g.id, -9)): g.txt = ""
		h.ding(g)
var _lose := []              # einzelne Fundstücke: {p, was, txt, r, s (Stück), n (Knoten)}
func _leg_lose(stueck: String, p: Vector3, d: Dictionary, y := 0.0) -> void:
	d["p"] = Vector3(p.x, 0, p.z); d["s"] = stueck; _lose.append(d); bau_nach.append(func(): var n := _stell_netz(Moebel.hol(stueck, rb.ton, 0).netz(_mat_r)); n.position = Vector3(p.x, y, p.z); n.rotation.y = float(absi(hash(stueck + hid)) % 60) * 0.1; d["n"] = n)
var bau_nach: Array = []
func _nimm_lose(d: Dictionary) -> void:
	if d.lose.has("n") and is_instance_valid(d.lose.n): d.lose.n.queue_free()
	d.txt = ""
# Mini-Aufgaben, die in Häusern beginnen
func _aufgaben() -> void:
	var a: Dictionary = gem.get_or_add("auf", {}); var ta := Leute.tal(zone); var frei := true
	for k in InnenTexte.AUFGABE:
		var q: Dictionary = InnenTexte.AUFGABE[k]; if q.tal != ta: continue
		var z: Dictionary = a.get(k, {"s": 0})
		if int(z.s) == 0 and typ in q.a and frei:
			var l := alle.filter(func(d): return Leute.tal(d.tal) == ta and d.haus in q.b and d.id != hid); if l.is_empty(): continue
			l.sort_custom(func(x, y): return x.mitte.distance_to(o) < y.mitte.distance_to(o)); frei = false
			var p := rb.fundplatz(hash(hid + k)); _tischchen(p); _leg_lose("offenbuch" if k == "kapitel" else "brief", p, {"was": "aufg", "txt": q.zeichen, "r": 0.5, "auf": k, "ziel": l[absi(hash(k)) % mini(3, l.size())].id}, 0.47)
		elif int(z.s) == 1 and z.get("ziel", "") == hid:
			var st: String = {"kapitel": "brief", "hammer": "hammer"}.get(k, k); var p := rb.fundplatz(hash(hid + k))
			if k == "katze": _leg_lose(st, p, {"was": "aufz", "txt": q.z, "r": 0.5, "auf": k})
			else: _tischchen(p); _leg_lose(st, p, {"was": "aufz", "txt": q.z, "r": 0.5, "auf": k}, 0.47 if k != "kelle" else -0.72)
		elif int(z.s) == 2 and z.get("a", "") == hid: var p := rb.fundplatz(hash(hid + k)); _tischchen(p); rb.dinge.append({"p": p, "was": "aufe", "txt": q.zur, "r": 0.7, "auf": k})
		elif int(z.s) == 3 and k == "katze" and z.get("a", "") == hid: _leg_lose("katze", rb.fundplatz(hash(hid + k)), {"was": "katze", "txt": "Baron Schnurr kraulen", "r": 0.3})
func _tischchen(p: Vector3) -> void: rb.leg("hocker", p - Vector3(0, 0, 0.2)); rb._box(p.x, p.z, 0.18, 0.18)

func nutze(d: Dictionary) -> void:
	var g := gem; h.partner = null; if leben and leben.nutze(d): return
	match d.was:
		"such": _such(d)
		"lies": _lies()
		"geheim":
			Ton.spiel("knarren", 0.8); _regal_auf(false); g.get_or_add("geheim", []).append(hid); d.was = "nische"; d.txt = "Verstecktes Fach öffnen"; S.sag("Das Regal schwingt zur Seite. Dahinter: noch mehr Haus.", "gross"); S.erfahrung(15); h.sichern()
		"nische": d.txt = ""; g.such[d.id] = 99999; Ton.stinger("fund"); S.fund(30 + _wz(60)); S.nimm(["silber", "essenz", "glut", "trank"][_wz(4)], 2); h.ui.rede("Verstecktes Fach", [["Staub, Gold und ein Zettel: »Wenn du das liest, habe ich vergessen, dass ich es versteckt habe.«", "Gold, ein Spinnennetz und ein Zettel: »Notgroschen. Nicht für Wein.« *Es riecht nach Wein.*", "Ein Beutel und eine Liste aller Verstecke im Haus. Sie hat nur einen Eintrag."][absi(hash(hid)) % 3]])
		"feuer":
			if "rühren" in d.txt:
				var n := int(g.get("suppe", 0)) + 1; g["suppe"] = n; Ton.spiel("wasser" if Ton.EINZEL.has("wasser") else "platsch", 0.4)
				if n == 3: h._ei("suppe", "Die Suppe rührt zurück")
				S.sag(["Du rührst. Etwas rührt sich mit.", "Es blubbert. Vorwurfsvoll.", "Die Suppe hat jetzt eine Meinung zu dir.", "Riecht nach Rübe. Schmeckt vermutlich nach mehr Rübe."][(n - 1) % 4]); S.d.hp = minf(S.max_hp(), S.d.hp + 6)
			elif "schmieden" in d.txt: _schmied()
			else: h.held.fluch = 0.0; h.held.brand = 0.0; S.d.hp = minf(S.max_hp(), S.d.hp + 18); h.fx("heil", h.held.position + Vector3(0, 1, 0)); S.sag(["Warm. Einen Atemzug lang will niemand etwas von dir.", "Das Feuer knackt, als hätte es etwas zu erzählen.", "Du wärmst dir die Hände. Die Klinge friert weiter."][randi() % 3])
		"amboss": _schmied()
		"tresen": _wirt_menue(_wirt())
		"ladentisch":
			var b = _wer_da(["haendler", "amt", "kutscher"]); if b: h.sprich(b)
			else: S.sag(["Im Kassenbuch steht: »Wechselgeld: Vertrauenssache.«", "Letzter Eintrag: »Kunde hat geschaut. Nur geschaut.«"][randi() % 2])
		"beten":
			if int(g.get("gebet", -1)) == int(S.d.tag): S.sag("Du hast heute schon gebetet. Man soll nicht drängeln.")
			else: g["gebet"] = int(S.d.tag); Ton.spiel("bell", 0.4); S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); h.held.fluch = 0.0; h.fx("heil", h.held.position + Vector3(0, 1.2, 0)); S.sag("Es antwortet niemand, aber es fühlt sich an, als hätte jemand genickt." if not tot else "Stille. Dann, sehr leise: »Danke, dass jemand fragt.«")
		"opfer":
			var l := []; if int(S.d.gold) >= 10: l.append(["10 Gold spenden", _spende])
			l.append(["Hineingreifen", func(): _beute(d, 1.6, "Kirchendiebstahl", 45)]); l.append(["Weitergehen", func(): pass]); h.ui.rede("Opferstock", [["»Für die Armen«, steht darauf. Darunter, frischer: »Damit sind nicht Diebe gemeint.«"] + l])
		"thron":
			_sitz += 1; Ton.spiel("knarren" if Ton.EINZEL.has("knarren") else "ui", 0.4); h.held.position = W.geh(h.held.position, Vector3(0, 0, -0.3), 0.3); h.held.yaw = 0.0
			S.sag(["Hart, kalt und zugig. So also fühlt sich Macht an.", "Der Burgherr räuspert sich. Zweimal.", "Du regierst. Kurz. Niemand hat es gemerkt."][mini(_sitz - 1, 2)]); if _sitz == 3: h._ei("thron", "Drei Sekunden König")
		"laute":
			var n := int(g.get("laute", 0)) + 1; g["laute"] = n; Ton.spiel("bell", 0.5, 0.5); Ton.spiel("bell", 0.4, 0.9); S.sag(["Pling.", "Pling, plong. Jemand legt sein Besteck hin.", "Du spielst das Lied vom Eichental. Fast alle Töne sind dabei.", "Applaus! Höflicher, kurzer Applaus."][(n - 1) % 4])
			if n == 4: h._ei("laute", "Verkanntes Genie"); S.fund(6)
		"pferd": g["pferd"] = int(g.get("pferd", 0)) + 1; Ton.spiel("huf", 0.3); S.sag(["Es schaukelt. Von allein weiter als nötig.", "Es wiehert. Nein. Das war der Boden."][int(g.pferd) % 2]); if int(g.pferd) == 5: h._ei("schaukel", "Ross ohne Reiter")
		"bild":
			_blinzel += 1; S.sag(["Das Porträt schaut streng. Du schaust strenger.", "Es blinzelt nicht. Du auch nicht. Noch nicht.", "Deine Augen tränen.", "Es hat geblinzelt. ES HAT GEBLINZELT."][mini(_blinzel - 1, 3)]); if _blinzel == 4: h._ei("bild", "Sieg im Blinzelduell")
		"katze":
			var n := int(g.get("katze", 0)) + 1; g["katze"] = n; Ton.spiel("growl", 0.12, 1.2); S.sag(["Die Katze duldet es.", "Sie schnurrt. Es klingt nach Buchhaltung.", "Sie dreht sich um. Andere Seite bitte.", "Genug. Nein, doch nicht.", "Sie sieht dich an, als hättest du dich verbessert.", "Noch einmal, befiehlt der Blick.", "Du gehörst jetzt ihr."][mini(n - 1, 6)]); if n == 7: h._ei("katze7", "Besitz einer Katze (umgekehrt)")
		"hoch": nach("burgoben" if typ == "burg" else "schenkeoben")
		"runter": nach("")
		"bettruhe":
			if int(g.get("zimmer", -1)) == int(S.d.tag): _schlaf()
			else: h.ui.rede("Gästebett", [["Die Decke ist sauber. Das Zimmer ist nicht bezahlt.", ["8 Gold aufs Kissen legen und schlafen", _miete], ["Aufstehen", func(): pass]]])
		"leiter": S.sag(["Von oben sieht man: Gegend. Viel davon.", "Zwei Krähen, eine Wolke, kein Feind. Du bleibst trotzdem kurz.", "Unten winkt jemand. Oder verscheucht eine Biene."][randi() % 3]); S.erfahrung(1)
		"zelle": _zelle()
		"geist": _geist_rede(d)
		"aufg":
			var k: String = d.auf; var q: Dictionary = InnenTexte.AUFGABE[k]; h.ui.rede(q.n, [q.s, ["*" + q.auf + "?*", ["Ich kümmere mich darum.", func(): g.auf[k] = {"s": 1, "a": hid, "ziel": d.lose.ziel}; d.txt = ""; Ton.spiel("quest"); S.sag(q.n, "gross"); S.sag(q.auf, "auftrag"); h.sichern()], ["Nicht mein Problem.", func(): pass]]])
		"aufz": var k: String = d.auf; var q: Dictionary = InnenTexte.AUFGABE[k]; g.auf[k].s = 2; _nimm_lose(d); Ton.spiel("quest"); h.ui.rede(q.n, [q.f], func(_a): S.sag(q.zur, "auftrag"); h.sichern())
		"aufe":
			var k: String = d.auf; var q: Dictionary = InnenTexte.AUFGABE[k]; g.auf[k].s = 3; d.txt = ""; Ton.spiel("level"); h.ui.rede(q.n, [q.e], func(_a): _lohn_auf(q))
func _lohn_auf(q: Dictionary) -> void:
	if int(q.gold) > 0: S.fund(int(q.gold))
	if q.has("essenz"): S.nimm("essenz", int(q.essenz))
	S.erfahrung(45); S.ruf(5); S.sag("%s erledigt" % q.n, "gross"); h.checkpoint()
func _spende() -> void:
	S.gold(-10); Ton.spiel("gold", 0.5)
	if int(gem.get("spende", -1)) == int(S.d.tag): S.sag("Noch eine Spende. Irgendwo macht sich jemand Sorgen um dich."); return
	gem["spende"] = int(S.d.tag); S.ruf(3); S.sag("Es klingt voller, als es ist. Dein Ruf steigt.")
var _blinzel := 0
var _w := 0
func _wz(n: int) -> int: _w += 1; return absi(hash("%s%d%d" % [hid, int(S.d.tag), _w])) % n
func _schmied() -> void:
	if tot: S.sag("Der Amboss ist kalt. Der Schmied vermutlich auch.")
	else: h.ui.schmiede()
func _lies() -> void:
	# immer etwas Ungelesenes, solange es das gibt
	var ge: Array = gem.get_or_add("gelesen", []); var n := InnenTexte.BLATT.size(); var i := absi(hash(hid + str(_w))) % n; _w += 1; var neu := false
	for k in n: var j := (i + k) % n; if not InnenTexte.BLATT[j][0] in ge: i = j; neu = true; break
	var b: Array = InnenTexte.BLATT[i]; Ton.spiel("ui", 0.6); if neu: ge.append(b[0])
	h.ui.rede(b[0], b.slice(1), func(_a):
		if neu: S.erfahrung(3)
		if neu and ge.size() == n: S.fund(120); S.sag("Alles gelesen. Wirklich alles.", "gross"))
func _zeuge(p: Vector3):
	for b in h.leute.values(): if b.lebt() and b.b.get("innen", {}).get("art", "") != "schlaf" and b.position.distance_to(p) < 9.0 and _frei_linie(Vector2(b.position.x - o.x, b.position.z - o.z), Vector2(p.x - o.x, p.z - o.z)): return b
	return null
func _such(d: Dictionary) -> void:
	if tot or tr.feind != "": _beute(d, 0.8, "", 0); return
	if typ == "laden" and d.art2 == "warenregal" or typ in ["schenke", "burg", "halle", "tempel", "kaserne"] or _zeuge(d.p) != null or int(gem.get("skrupel", 0)) == 0: h.ui.rede("Fremdes Eigentum", [["Das gehört dir nicht. %s" % ("Und jemand schaut her." if _zeuge(d.p) != null else "Es schaut gerade niemand."), ["Trotzdem zugreifen", func(): gem["skrupel"] = 1; _beute(d, DIEBSGUT.get(typ, 1.0), "Diebstahl", 25)], ["Finger weg", func(): pass]]])
	else: _beute(d, DIEBSGUT.get(typ, 1.0), "Diebstahl", 25)
func _beute(d: Dictionary, wert: float, was: String, strafe: int) -> void:
	d.txt = ""; if d.was == "such": gem.such[d.id] = int(S.d.tag) + 6
	Ton.spiel("tuer", 0.5); var w := _wz(100); var z = _zeuge(d.p) if was != "" else null
	if w < 24: S.sag(InnenTexte.LEER[_wz(InnenTexte.LEER.size())])
	else:
		S.fund(maxi(1, roundi((3 + _wz(12)) * wert)))
		if w > 62: var l: Array = {"schmiede": ["eisen", "kohle", "eisen"], "laden": ["trank", "leder", "holz"], "lager": ["holz", "leder", "eisen"], "stallung": ["leder", "blume"], "tempel": ["essenz", "trank"], "burg": ["silber", "eisen", "trank"], "burgoben": ["silber", "essenz"], "kaserne": ["eisen", "leder"], "ruine": ["essenz", "silber", "kohle"]}.get(typ, ["trank", "leder", "holz", "blume"]); S.nimm(l[_wz(l.size())])
		if w > 97: S.gib_item(Rpg.zufall(int(S.d.stufe), S.att.glueck, 0)); S.sag("Zwischen Socken: ein richtiges Fundstück.")
	if was == "": S.erfahrung(3); return
	if z != null:
		S.verbrechen(zone, strafe, was); h.ui.ruf(z, InnenTexte.DIEB[randi() % InnenTexte.DIEB.size()]); z.redet = 2.0; h._alarm = h.zeit + 60.0
		for b in h.leute.values():
			if b.wache and b.lebt() and b.position.distance_to(d.p) < 14.0: b.st = "kampf"; b.opfer = null
			elif b == z and not b.wache and randf() < 0.4: b.angst()
	else:
		for b in h.leute.values(): if b.b.get("innen", {}).get("art", "") == "schlaf" and b.lebt() and randf() < 0.3: b.wecke(); h.ui.ruf(b, InnenTexte.WACH[randi() % 3]); break
func _regal_auf(sofort: bool) -> void:
	var g := rb.geheim; var d := Vector3(g.d.x, 0, g.d.y) * 1.38; var k: Array = rb.boxen[g.box]
	# nur zur freien Seite schieben
	var p := Vector2(g.p.x, g.p.z); if not rb._drin(Rect2(p + g.d * 1.38 - Vector2.ONE * 0.7, Vector2.ONE * 1.4)): d = -d
	k[0] += d.x; k[1] += d.z; neu_raster()
	if schrank_n == null: return
	var ziel: Vector3 = schrank_n.position + d + Vector3(g.n.x, 0, g.n.y) * 0.03
	if sofort: schrank_n.position = ziel
	else: create_tween().set_trans(Tween.TRANS_QUAD).tween_property(schrank_n, "position", ziel, 1.4); h.fx("staub", o + g.p + Vector3(0, 0.6, 0))

# ── Wer ist da? ──
const MANN := ["m_bauer1", "m_bauer2", "m_bauer3", "m_bauer4", "m_bauer5", "m_bauer6", "m_bauer7", "m_alter"]
const NAMEN := [["Alrun", "Berta", "Dietlind", "Gerda", "Hedwig", "Ilse", "Kreszenz", "Mathilda", "Oda", "Walburga"], ["Arnulf", "Balduin", "Dankwart", "Egon", "Gerold", "Heiner", "Kunz", "Lampert", "Odo", "Wendelin"]]
const HAUSREDE := ["Setz dich. Aber nicht da, da sitzt sonst die Katze.", "Hast du die Tür zugemacht? Es zieht. Es zieht immer.", "Bei uns gibt es Suppe. Bei uns gibt es seit Montag Suppe.", "Schöner Umhang. Der hängt mir aber den ganzen Raum zu.", "Du bist doch dieser Mensch mit der Klinge. Stell sie bitte in die Ecke.", "Früher kam man hier rein und sagte Guten Tag.", "Wenn du Rüben magst, bist du im Paradies. Sonst eher nicht.", "Der Kamin raucht, der Alte schnarcht, die Kinder schreien. Gemütlich, oder?"]
static func teil(u: float) -> String: return "schlaf" if u > 22.0 or u < 6.0 else "arbeit" if u < 12.0 else "mittag" if u < 13.2 else "arbeit" if u < 18.2 else "abend"
# Wohin geht ein Dorfbewohner, statt draußen zu stehen? "" = draußen
static func wo(b: Dictionary, tun: String) -> String:
	if b.has("geist") or b.has("fest") or b.has("laden") or b.has("schmiede") or b.get("beruf", "") in ["wache", "wirt", "priester", "amt"]: return ""
	if Neben.gebraucht(b.id): return ""
	var q := absi(hash(b.id + "x")) % 6
	if tun == "abend": return "schenke" if q < 2 and b.z in ["E", "H"] and b.get("beruf", "") != "kind" else "heim" if q < 4 else ""
	return "heim" if tun == "mittag" and q in [1, 4] else ""
static func tuerort(h: Haupt, b: Dictionary, w: String) -> Vector3:
	if w == "schenke": var t: Dictionary = h._haus(h._dorfdaten(b.z), "taverne"); return Vector3(t.tx, 0, t.tz)
	return h.tuer(b)
func _tot_(k: String) -> bool: return S.d.tot.has(k) and (int(S.d.tot[k]) < 0 or int(S.d.tag) < int(S.d.tot[k]))
func _wer() -> Array:
	var aus := []; if tot or tr.feind != "" or typ == "gruft": return aus
	var fr := rb.plaetze.duplicate(); var tt := teil(h.u.stunde); var nacht := tt == "schlaf"
	var platz := func(arten: Array):
		for a in arten:
			var l := fr.filter(func(q): return q.art == a); if l.is_empty(): continue
			var q: Dictionary = l[absi(hash(hid + str(aus.size()) + str(int(S.d.tag)))) % l.size()]; fr.erase(q); return q
		return null
	var rein := func(e: Dictionary, arten: Array) -> void:
		if _tot_(e.id) or aus.any(func(q): return q.id == e.id): return
		var q = platz.call(arten); if q == null: return
		e = e.duplicate(); e["innen"] = {"p": o + q.p, "yaw": q.yaw, "art": q.art if q.art != "feuer" else "steh", "decke": q.get("decke", false)}; aus.append(e)
	var volk := (Leute.L + Stadt.volk()).filter(func(b): return b.z == zone and not b.has("geist")); var beruf := func(b: String, arten: Array) -> bool:
		for e in volk: if e.beruf == b and not _tot_(e.id): rein.call(e, arten); return true
		return false
	var hier: bool = W.dorf(zone).size() > 0 or zone == "H"
	if tr.has("laden") and (not nacht or typ == "schenke"): for e in volk: if e.get("art", "") == tr.laden: rein.call(e, ["haendler", "schmied", "wirt", "priester", "amt", "steh", "sitz"])
	match typ:
		"schenke":
			if not beruf.call("wirt", ["wirt"]) or not aus.size(): rein.call(_neu("Wirt " + NAMEN[1][absi(hash(hid)) % 10], "m_bauer6", "wirt", 0), ["wirt"])
			var n: int = {"schlaf": 1, "arbeit": 3, "mittag": 4, "abend": 6}[tt]; var l := GAESTE(); for i in n: rein.call(l[(int(S.d.tag) + i) % l.size()], ["sitz", "feuer"])
			if tt == "abend": for e in volk: if wo(e, tt) == "schenke": rein.call(e, ["sitz", "feuer"])
		"schmiede": if not nacht: if not beruf.call("schmied", ["schmied"]) or not hier: rein.call(_neu("Schmiedegeselle " + NAMEN[1][absi(hash(hid)) % 10], "m_schmied", "schmied", 0), ["schmied"])
		"laden": if not nacht and not tr.has("laden"): beruf.call("haendler", ["haendler"])
		"tempel", "kapelle":
			if not beruf.call("priester", ["priester"]): rein.call(_neu("Küster " + NAMEN[1][absi(hash(hid)) % 10], "m_priester", "bewohner", 0, ["Die Kerzen brennen von selbst. Nein. Ich zünde sie an. Seit dreißig Jahren.", "Leise, bitte. Jemand Wichtiges könnte zuhören."]), ["priester"])
			if not nacht: rein.call(_person(1), ["sitz"]); if tt == "abend": rein.call(_person(2), ["sitz"])
		"kaserne":
			for i in 3: rein.call(_neu("Wachmann " + NAMEN[1][(absi(hash(hid)) + i) % 10], "m_wache%d" % (1 + i % 2), "wache", i, ["Ich hab keinen Dienst. Ich sitze hier dienstlich.", "Rolf schnarcht. Wir nennen es Alarmanlage."]), ["schlaf"] if nacht and i > 0 or i == 2 else ["wache", "sitz"] if i == 0 else ["sitz"])
		"turm": rein.call(_neu("Turmwächter " + NAMEN[1][absi(hash(hid)) % 10], "m_wache1", "wache", 0, ["Von hier oben sehe ich alles. Vor allem Treppen."]), ["wache"])
		"halle":
			if not nacht: beruf.call("amt", ["amt"]); rein.call(_neu("Schreiber " + NAMEN[1][absi(hash(hid)) % 10], "m_adel", "bewohner", 1, ["Ich führe Protokoll. Du hast gerade geatmet. Notiert.", "Der Antrag auf Anträge liegt links."]), ["sitz"]); rein.call(_person(2), ["sitz"])
		"lager", "stallung": if tt == "arbeit" and absi(hash(hid)) % 3: rein.call(_person(1), ["steh"])
		"burg", "burgoben", "burgkeller": leben.leute(rein, aus, tt)
		"schenkeoben": if nacht: rein.call(GAESTE()[int(S.d.tag) % 7], ["schlaf"])
		_:
			var heim := volk.filter(func(b): return b.beruf != "wache" and h.tuer(b).distance_to(Vector3(tr.t.x, 0, tr.t.y)) < 1.0); var i := 0
			var q := absi(hash(hid)) % 10; if heim.is_empty() and q < 8: heim = [_person(q + 1), _person(q + 4)] if q < 5 else [_person(q + 1)]
			for b in heim:
				i += 1; var da: bool = nacht or wo(b, tt) == "heim" or b.id.begins_with("i_") and (tt != "arbeit" or (absi(hash(b.id)) + int(S.d.tag)) % 2 == 0) or tt == "arbeit" and b.get("beruf", "") in ["magd", "bummel", "kind"] and (absi(hash(b.id)) + int(S.d.tag)) % 3 == 0
				if da and i <= 4: rein.call(b, ["schlaf"] if nacht else ["sitz", "feuer", "steh"] if i % 2 else ["feuer", "sitz", "steh"])
	return aus
func _neu(n: String, m: String, be: String, i: int, rede: Array = []) -> Dictionary: return {"id": "i_%s_%d" % [tr.id, i], "n": n, "z": zone, "m": m, "beruf": be, "rufe": "folk", "rede": rede}
func _person(i: int) -> Dictionary:
	var k := absi(hash(tr.id + str(i) + "p")); var fr := k % 2 == 0; var e := _neu(NAMEN[0 if fr else 1][k / 7 % 10], "f_%d" % (1 + k / 3 % 8) if fr else MANN[k / 3 % 8], "bewohner", 30 + i, [HAUSREDE[k / 5 % HAUSREDE.size()], HAUSREDE[k / 11 % HAUSREDE.size()]]); if fr: e["frau"] = 1
	return e
func GAESTE() -> Array:
	var l := []
	for i in InnenTexte.GAST.size():
		var g: Array = InnenTexte.GAST[i]; var e := _neu(g[0], g[1], "gast", 50 + i, g[2]); if (g[1] as String).begins_with("f"): e["frau"] = 1
		l.append(e)
	return l
func _einzug(e: Dictionary) -> void:
	var n := Buerger.new(h, e); h.add_child(n); h.leute[e.id] = n
	if leben: leben.kleide(n)
	if e.innen.art == "schlaf" and e.innen.decke: var m := _stell_netz(Moebel.hol("schlafdecke", rb.ton, absi(hash(e.id)) % 3).netz(_mat_r)); var y: float = e.innen.yaw; m.rotation.y = y; m.position = Vector3(e.innen.p.x, Y, e.innen.p.z) - o - Vector3(sin(y), 0, cos(y)) * 0.18; n.decke = m
func _wer_da(berufe: Array):
	for b in h.leute.values(): if b.lebt() and b.b.beruf in berufe: return b
	return null
func _wirt(): return _wer_da(["wirt"])
func _feinde() -> void:
	if tr.has("laden") and art_unten(): Stadt.auslage(self, tr.laden)
	bau_.append_array(bau_nach)
	for q in rb.plaetze: if q.art == "geist": _gespenst(q)
	if leben: leben.aufbau(); leben.feinde()
var _feinde_da := false
func art_unten() -> bool: return typ == tr.haus

# ── Geister ──
func _gespenst(q: Dictionary) -> void:
	var k := absi(hash(hid + "g")); if k % 10 < 3 and typ == "ruine": return
	var i := k % InnenTexte.GEIST.size(); var m: String = ["f_7", "m_alter", "m_alter", "k_4", "m_bauer6", "f_5", "m_priester", "f_3", "m_hauptmann", "m_adel"][i]; gespenst = Figur.neu("menschen/" + m); gespenst.geist(Color(0.5, 0.72, 1.0)); add_child(gespenst); gespenst.position = q.p + Vector3(0, 0.08, 0); gespenst.spiel("stehf" if m.begins_with("f") else "steh"); gespenst.geist_a(0.0)
	h.ding({"p": o + q.p, "art": "innen", "was": "geist", "txt": "Der Gestalt zuhören", "r": 1.3, "id": "in_%s_g" % hid, "nr": i, "art2": "", "auf": "", "lose": {}})
func _geist_rede(d: Dictionary) -> void:
	var g: Array = InnenTexte.GEIST[int(d.nr)]; Ton.spiel("fluester", 0.6); h.ui.rede(g[0], g[1], func(_a):
		d.txt = ""; _geist_t = -1.0; var ge: Array = gem.get_or_add("geister", []); if not d.id in ge: ge.append(d.id); S.erfahrung(12); if ge.size() == 5: S.nimm("essenz", 3); S.sag("Fünf Geister angehört. Etwas in der Klinge ist stiller geworden.", "gross"), {"id": "geist", "seed": int(d.nr), "hoehe": 1.0})
var _schreck_t := 0.0
func schritt(dt: float) -> void:
	var p := h.held.position; if leben and bau_.is_empty(): leben.schritt(dt)
	if gespenst:
		var d := p.distance_to(gespenst.global_position); gespenst.schritt(dt, d); gespenst.position.y = 0.08 + sin(_z * 1.1) * 0.05
		_geist_t = move_toward(_geist_t, 1.0 if d < 6.5 else 0.25, dt * 0.6) if _geist_t >= 0.0 else _geist_t - dt; gespenst.geist_a((0.85 if _geist_t >= 0.0 else maxf(0.0, 0.85 + (_geist_t + 1.0) * 0.6)) * (_geist_t if _geist_t >= 0.0 else 1.0)); gespenst.rotation.y = lerp_angle(gespenst.rotation.y, atan2(p.x - gespenst.global_position.x, p.z - gespenst.global_position.z), minf(1.0, dt * 2.0))
		if _geist_t < -2.5: gespenst.queue_free(); gespenst = null
	elif tot and typ == "ruine" and _schreck_t >= 0.0 and bau_.is_empty():
		# leeres Haus: manchmal ist es doch nicht leer
		_schreck_t += dt; if _schreck_t > 7.0 and p.distance_to(start) > 2.2:
			_schreck_t = -1.0; if S.d.opt.schreck and h.spuk == null and randf() < 0.55:
				var v := Vector3(sin(h.held.kyaw + PI), 0, cos(h.held.kyaw + PI)); var a := innerhalb(p + v * 5.0, 0.3); var f := Figur.neu("menschen/" + ["f_7", "k_4", "m_alter"][randi() % 3]); f.geist(Color(0.55, 0.75, 1)); h.add_child(f); f.spiel("steh"); f.geist_a(0); h.spuk = {"n": f, "a": a, "b": a, "t": 0.0, "jagd": true, "x": 0}; Ton.bei("fluester", a, 0.9)
			else: Ton.spiel("knarren" if Ton.EINZEL.has("knarren") else "kichern", 0.8); S.sag(["Oben geht jemand. Es gibt kein Oben.", "Hinter dir fällt ein Löffel um. Von allein, natürlich."][randi() % 2])
	if _feinde_da and not h.wesen.any(func(w): return w.lebt() and w.art != "kerkergeist"): _feinde_da = false; gem.feind[hid] = int(S.d.tag) + 4; S.erfahrung(50); S.fund(60 + _wz(60)); S.sag("Die Halle ist still. Diesmal wirklich." if typ == "burg" else "Nichts klappert mehr. Vorerst.", "gross")

# ── Gespräche ──
func sprich(b: Buerger) -> bool:
	var e: Dictionary = b.b; var wer := {"id": b.id, "seed": absi(hash(b.id)), "hoehe": 1.6 if e.beruf == "kind" else 1.25 if e.has("frau") else 0.85}
	if e.get("innen", {}).get("art", "") == "schlaf" and b.liegt:
		b.wecke(); if typ in PRIVAT and gem.get("offen", {}).has(tr.id): S.verbrechen(zone, 12, "Hausfriedensbruch")
		h.ui.ruf(b, InnenTexte.WACH[randi() % 3]); return true
	h.partner = b; b.st = "rede"; b.t = 0.0
	if e.beruf == "wirt": _wirt_menue(b); return true
	if not e.has("rede"): return false
	if e.beruf == "herr": _herr(b, wer); return true
	if e.beruf == "gefangen": _zelle(); return true
	var r: Array = e.rede.duplicate(); if e.beruf == "schmied": r = ["Der Meister ist aus. Ich darf alles außer Fehler.", ["Was brauchst du?", ["Ich will etwas schmieden.", func(): h.ui.schmiede()], ["Nichts.", func(): pass]]]
	elif e.beruf == "gast": r = [[r[int(b.t * 7 + _wz(9)) % r.size()], ["Ein Spiel um Gold?", func(): _wuerfeln(b)], ["Eine Runde ausgeben (4 Gold)", func(): _runde(b)], ["Bis dann.", func(): pass]]]
	elif r.is_empty(): r = [HAUSREDE[absi(hash(b.id)) % HAUSREDE.size()]]
	else: r = [r[_wz(r.size())]]
	h.ui.rede(e.n, r, Callable(), wer); return true
func _runde(b) -> void:
	if int(S.d.gold) < 4: S.sag("Dein Beutel klingt nach Knöpfen."); return
	S.gold(-4); Ton.spiel("potion", 0.6); if int(gem.get("runde", -1)) != int(S.d.tag): gem["runde"] = int(S.d.tag); S.ruf(2)
	h.ui.rede(b.b.n, ["Auf dich! Und jetzt, wo wir Freunde sind:", InnenTexte.GERUECHT[_geruecht()]])
func _geruecht() -> int: gem["ger"] = int(gem.get("ger", absi(hash(hid)) % 12)) + 1; return int(gem.ger) % InnenTexte.GERUECHT.size()
func _wirt_menue(b) -> void:
	if b == null: S.sag("Du klopfst. Es klopft niemand zurück."); return
	h.partner = b; b.st = "rede"; b.t = 0.0; var l := [["Ein Bier, ein Bett oder ein Gerücht? Wahrheit führen wir nicht.", "Setz dich, trink was, zahl was. Gern in anderer Reihenfolge.", "Wer hier umfällt, zahlt trotzdem."][_wz(3)]]
	for t in InnenTexte.TRUNK: l.append([t[0], func(): _trink(t, b)])
	l.append(["Was erzählt man sich? (2 Gold)", func():
		if int(S.d.gold) < 2: S.sag("Ohne Gold kennt der Wirt niemanden."); return
		S.gold(-2); h.partner = b; h.ui.rede(b.b.n, [InnenTexte.GERUECHT[_geruecht()]])]); l.append(["Ein Zimmer bis zum Morgen (8 Gold)", _miete]); l.append(["Ein Spiel um Gold?", func(): _wuerfeln(b)]); l.append(["Nur schauen.", func(): pass]); h.ui.rede(b.b.n, [l], Callable(), {"seed": absi(hash(b.id)), "hoehe": 1.2 if b.b.has("frau") else 0.85})
func _trink(t: Array, b) -> void:
	if int(S.d.gold) < int(t[1]): S.sag("»Anschreiben? Steht da ›Bank‹ an der Tür?«"); return
	S.gold(-int(t[1])); bier += 1; Ton.spiel("potion", 0.8); h.held.st = "trink"; h.held.t = 0.0; h.held.fig.in_zeit("trink", 0.9); S.d.hp = minf(S.max_hp(), S.d.hp + S.max_hp() * float(t[3])); h.held.wackel = 0.15 * bier; S.sag(t[2])
	if bier == 5: S.sag("%s stellt dir wortlos ein Wasser hin." % b.b.n)
	if bier >= 7: bier = 0; gem["zimmer"] = int(S.d.tag); S.sag("Der Boden kommt. Er ist sehr freundlich.", "gross"); _schlaf()
func _miete() -> void:
	if int(S.d.gold) < 8: S.sag("Zu wenig Gold"); return
	S.gold(-8); gem["zimmer"] = int(S.d.tag); _schlaf()
func _schlaf() -> void:
	h._schlafen(); bier = 0; S.sag(InnenTexte.TRAUM[randi() % InnenTexte.TRAUM.size()]); gem["zimmer"] = -1
	if typ == "schenke": nach("schenkeoben", 0.0)
	else: nach(typ, 0.0)
# Zwei Würfel, die höhere Summe gewinnt; einmal darf man nachwerfen oder nachhelfen
func _wuerfeln(b) -> void:
	h.partner = b; var l := ["Zwei Würfel, die höhere Summe gewinnt. Einen darfst du neu werfen. Wer schummelt, zahlt mit den Zähnen."]
	for n in [5, 15, 40]: if int(S.d.gold) >= n: l.append(["%d Gold setzen" % n, func(): _wurf(b, n)])
	l.append(["Lieber nicht.", func(): pass]); h.ui.rede(b.b.n, [l])
func _wurf(b, n: int) -> void:
	h.partner = b; Ton.spiel("klapper_holz", 0.5, 0.7); var a := [randi() % 6 + 1, randi() % 6 + 1]; var g := [randi() % 6 + 1, randi() % 6 + 1]; if g[0] + g[1] < 6: g[1] = randi() % 6 + 1
	h.ui.rede(b.b.n, [["Du hast eine %d und eine %d. %s zeigt eine %d und lässt die Hand auf dem anderen Würfel." % [a[0], a[1], b.b.n.get_slice(" ", 0) if b.b.n.count(" ") == 0 else b.b.n, g[0]], ["Stehen lassen", func(): _aus(b, n, a, g, false)], ["Den kleineren neu werfen", func(): a[0 if a[0] < a[1] else 1] = randi() % 6 + 1; Ton.spiel("klapper_holz", 0.5, 0.7); _aus(b, n, a, g, false)], ["Unauffällig eine Sechs hindrehen", func(): a[0 if a[0] < a[1] else 1] = 6; _aus(b, n, a, g, true)]]])
func _aus(b, n: int, a: Array, g: Array, falsch: bool) -> void:
	h.partner = b; if falsch and randf() > 0.35 + 0.05 * int(S.att.geschick):
		S.gold(-n); S.ruf(-3); h.ui.rede(b.b.n, ["Diese Sechs lag eben noch auf dem Bauch.", "Leute? LEUTE! Wir haben hier einen Künstler!"], func(_a): _schlaegerei(b)); return
	var x: int = a[0] + a[1]; var y: int = g[0] + g[1]; var t := "Du: %d. Gegenüber: %d. " % [x, y]
	if x > y: S.gold(n); gem["sieg"] = int(gem.get("sieg", 0)) + 1; t += ["»Anfängerglück. Du fängst doch an, oder?«", "»Die Würfel sind neu. Das muss es sein.«"][randi() % 2]
	elif x < y: S.gold(-n); t += ["»Tröste dich: Dem Gold geht es jetzt besser.«", "»Danke. Beehre mich bald wieder.«"][randi() % 2]
	else: t += "»Gleichstand. Das hasst das Haus am meisten.«"
	h.ui.rede(b.b.n, [[t, ["Noch einmal", func(): _wuerfeln(b)], ["Das reicht.", func(): pass]]])
func _schlaegerei(b) -> void:
	Ton.spiel("klirr", 1.0); S.sag("Eine ehrliche Schlägerei!", "gross")
	for i in 2: var w := h.setze("gauner", W.geh(b.position + Vector3(0.8 - i * 1.6, 0, 0.8), Vector3.ZERO, 0.4), true); w.st = "jagd"; w.zorn = 20.0
	for q in h.leute.values(): if q != b and not q.wache and randf() < 0.5: q.angst()
func _herr(b: Buerger, wer: Dictionary) -> void:
	var r: Array = b.b.rede.duplicate(); if b.b.innen.art == "schlaf": h.ui.rede(b.b.n, [r[0]], Callable(), wer); return
	var g := gem; var l := ["Was willst du?", ["Darf ich mich umsehen?", func(): h.ui.rede(b.b.n, ["Umsehen ja. Einstecken nein. Meine Wachen kennen den Unterschied, und sie erklären ihn mit Stangen."])], ["Wer sitzt da unten in der Zelle?", func(): h.ui.rede(b.b.n, ["Jemand, der meinen Wein verdünnt hat. Mit Wasser. WASSER."])]]
	if int(S.d.ruf) >= 25 and not hid in g.get_or_add("gunst", []): l.append(["Man sagt, Ihr belohnt gute Taten.", func(): g.gunst.append(hid); h.ui.rede(b.b.n, ["Sagt man das? Dann muss ich wohl. Hier. Und erzähl es niemandem, sonst kommen die anderen Helden."], func(_a): S.fund(90); S.erfahrung(30); h.sichern())])
	if S.sterne(zone) > 0: l.append(["Ich möchte mein Kopfgeld begleichen.", func(): h._busse(maxi(30, int(S.d.kopfgeld[Leute.tal(zone)])))])
	l.append(["Ihr sitzt auf meinem Stuhl.", func(): S.ruf(-1); h.ui.rede(b.b.n, ["*Lange Stille.* Das hat zuletzt mein Bruder gesagt. Frag ihn, wie es lief. Er ist im Garten. Unter den Rosen."])]); l.append(["Ich gehe schon.", func(): pass]); h.ui.rede(b.b.n, r + [l], Callable(), wer)
func _zelle() -> void:
	var b = _wer_da(["gefangen"]); if b == null: S.sag("Die Zelle ist leer. Jemand hat »Miete bezahlt« in die Wand geritzt."); return
	h.partner = b; h.ui.rede(b.b.n, [["Psst! Ich bin unschuldig. An DIESER Sache.", ["Das Schloss knacken", func():
		if randf() < 0.4 + 0.05 * int(S.att.geschick):
			var z = _zeuge(b.position); Ton.spiel("klirr", 0.7); S.sag("Er rennt, stolpert, bedankt sich, rennt weiter."); S.d.tot[b.id] = int(S.d.tag) + 12; h.ui.rufe.clear(); h.leute.erase(b.id); b.queue_free(); S.nimm("silber", 2); S.erfahrung(25)
			if z != null: S.verbrechen(zone, 60, "Gefangenenbefreiung"); z.angst()
		else: Ton.spiel("klirr", 1.0); S.sag("Das Schloss lacht. Metallisch.")], ["Was hast du getan?", func(): h.ui.rede(b.b.n, ["Den Wein des Burgherrn gestreckt. Er hat es nach drei Jahren gemerkt. DREI JAHRE."])], ["Bleib sitzen.", func(): pass]]])

func tritt(_p: Vector3) -> String: return "holz" if rb != null and rb.bb == Moebel.DIELEN else "stein"
