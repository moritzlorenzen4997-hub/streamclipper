extends Node
# Landschaftsdaten: Höhe, Masken, Hindernisse, Wegsuche
# Diese Maße gehören zu tools/welt_aussen.py; Shader bekommen sie über shader/maasse.gdshaderinc
const N := 2049
const CELL := 1.5
const HALF := 1536.0
const ZELLE := 64.0          # Kantenlänge einer Bewuchszelle
const NZ := 48               # Bewuchszellen je Kante
const GRENZE := HALF - 13.0  # weiter hinaus geht niemand
const FELD := 8.0            # Raster der Hindernisse
const NF := 384
const FROST := -768.0        # nördlich davon liegt die Frostkrone
const RS := 24.0             # Raster der Gegnerstufe
const NS := 129
var hoehe: PackedFloat32Array
var maske: PackedByteArray
var normal: PackedByteArray
var info: Dictionary
var gitter := {}            # Rasterzelle -> Hindernisse (ohne Baumstämme, die liegen in stamm)
var stamm_ab: PackedInt32Array   # Anfang je Feld
var stamm: PackedFloat32Array    # x, z, Radius
var stufen: PackedByteArray
var kerker = null           # aktiver Dungeon mit eigener Höhe und Wänden
var flut := 0.0
var krater := []             # frische Einschläge: [x, z, Radius, Tiefe, Hitze, Ruß, Alter]
var netze := {}

func _init() -> void:
	hoehe = _lies("hoehe.bin").to_float32_array()
	maske = _lies("maske.bin")
	normal = _lies("normal.bin")
	info = JSON.parse_string(_lies("welt.json").get_string_from_utf8())
	for k in info.koll: hindernis(k)
	for k in info.get("tritte", []): _tritt(k)
	var st := _lies("stamm.bin"); stamm_ab = st.slice(0, (NF * NF + 1) * 4).to_int32_array(); stamm = st.slice((NF * NF + 1) * 4).to_float32_array()
	stufen = _lies("stufe.bin")

func _lies(n: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes("res://assets/welt/" + n)

func hindernis(k: Array) -> void:
	# [x, z, halbe Breite, halbe Tiefe (0 = Kreis), Drehung, Höhe]
	var r: float = k[2] if k[3] == 0 else Vector2(k[2], k[3]).length()
	for a in range(int(floor((k[0] - r) / 8.0)), int(floor((k[0] + r) / 8.0)) + 1):
		for b in range(int(floor((k[1] - r) / 8.0)), int(floor((k[1] + r) / 8.0)) + 1):
			var q := Vector2i(a, b)
			if not gitter.has(q): gitter[q] = []
			gitter[q].append(k)

# Begehbare Stufen und Sockel: [x, z, halbe Breite, halbe Tiefe, Drehung, Höhe über Null], eigenes 4-m-Raster
var tritte := {}
func _tritt(k: Array) -> void:
	var r := Vector2(k[2], k[3]).length() + 0.5
	for a in range(floori((k[0] - r) / 4.0), floori((k[0] + r) / 4.0) + 1): for b in range(floori((k[1] - r) / 4.0), floori((k[1] + r) / 4.0) + 1):
		var q := Vector2i(a, b); if not tritte.has(q): tritte[q] = []
		tritte[q].append(k)
# Alle Hindernisse eines Feldes, Bäume eingeschlossen. Baut ein Array, also nichts für jedes Bild.
func stufen_aus(nr: int, aus: bool) -> void:
	for k in info.get("tritte", []): if int(k[6]) == nr:
		if aus: for z in tritte.values(): z.erase(k)
		else: _tritt(k)
func hind(q: Vector2i) -> Array:
	var o: Array = gitter.get(q, []).duplicate(); var a := _feld(q)
	if a >= 0: for i in range(stamm_ab[a], stamm_ab[a + 1]): if stamm[i * 3 + 2] > 0.0: o.append([stamm[i * 3], stamm[i * 3 + 1], stamm[i * 3 + 2], 0.0, 0.0, 12.0])
	return o
func _feld(q: Vector2i) -> int:
	var i := q.x + NF / 2; var j := q.y + NF / 2
	return j * NF + i if i >= 0 and j >= 0 and i < NF and j < NF else -1

func H(x: float, z: float) -> float:
	if kerker: return kerker.boden(x, z)
	var h := HL(x, z); var l = tritte.get(Vector2i(floori(x / 4.0), floori(z / 4.0))); if l == null: return h
	var o := h
	for k in l:
		if k[5] <= o or k[5] > h + 0.75: continue
		# Die letzten 45 cm vor der Kante steigen an, damit die Figur hinaufgleitet statt zu springen
		var dx: float = x - k[0]; var dz: float = z - k[1]; var c := cos(k[4]); var s := sin(k[4]); var u := maxf(0.0, absf(dx * c - dz * s) - k[2]); var v := maxf(0.0, absf(dx * s + dz * c) - k[3])
		var d := sqrt(u * u + v * v); if d < 0.45: o = maxf(o, lerpf(k[5], h, smoothstep(0.0, 1.0, d / 0.45)))
	return o

func HL(x: float, z: float) -> float:
	var a := clampf((x + HALF) / CELL, 0, N - 1.001)
	var b := clampf((z + HALF) / CELL, 0, N - 1.001)
	var i := int(a); var j := int(b); var u := a - i; var v := b - j; var k := j * N + i
	var h := (hoehe[k] * (1 - u) + hoehe[k + 1] * u) * (1 - v) + (hoehe[k + N] * (1 - u) + hoehe[k + N + 1] * u) * v
	for q in krater:
		var d := Vector2(x - q[0], z - q[1]).length() / float(q[2])
		if d < 3.0: h += (-0.40 * (1.0 - d * d) + 0.13 * d * d * d * d if d < 1.0 else 0.13 * exp(-(d - 1.0) * 3.2)) * float(q[2]) * float(q[3])
	return h

func _k(x: float, z: float) -> int:
	return clampi(roundi((z + HALF) / CELL), 0, N - 1) * N + clampi(roundi((x + HALF) / CELL), 0, N - 1)

func mask(x: float, z: float, c: int) -> float:
	return maske[_k(x, z) * 4 + c] / 255.0

func steil(x: float, z: float) -> float:
	if kerker: return 1.0
	var k := _k(x, z) * 4
	var a := normal[k] / 127.5 - 1.0; var b := normal[k + 1] / 127.5 - 1.0
	return sqrt(maxf(0.0, 1.0 - a * a - b * b))

func nrm(x: float, z: float) -> Vector3:
	if kerker: return Vector3.UP
	var e := 0.8
	return Vector3(HL(x - e, z) - HL(x + e, z), 2 * e, HL(x, z - e) - HL(x, z + e)).normalized()

func wasser(_x: float, _z: float) -> float:
	return -999.0 if kerker else flut * smoothstep(-380.0, -560.0, _z) * smoothstep(-770.0, -715.0, _z) * smoothstep(60.0, 150.0, _x)

func zone(x: float, z: float) -> int:
	if z < FROST: return 4
	return (0 if z > 0 else 2) + (1 if x > 0 else 0)

# Gegnerstufe am Ort: steigt entlang der Königsstraße E -> B -> D -> S -> F, abseits etwas höher, um die Dörfer ruhiger.
# Vorberechnet in stufe.bin (24-m-Raster, Fünftelstufen), hier nur vier Werte mitteln.
func stufe(x: float, z: float) -> int: return roundi(stufe_fein(x, z))
func stufe_fein(x: float, z: float) -> float:
	var a := clampf((x + HALF) / RS, 0, NS - 1.001); var b := clampf((z + HALF) / RS, 0, NS - 1.001); var i := int(a); var j := int(b); var u := a - i; var v := b - j; var k := j * NS + i
	return ((stufen[k] * (1 - u) + stufen[k + 1] * u) * (1 - v) + (stufen[k + NS] * (1 - u) + stufen[k + NS + 1] * u) * v) * 0.2
const ORD := ["E", "B", "D", "S", "F"]

func gewichte(x: float, z: float) -> Array:
	var a := smoothstep(-60, 60, x); var b := smoothstep(-60, 60, z); var f := smoothstep(-745, -830, z); var r := 1.0 - f
	return [(1 - a) * b * r, a * b * r, (1 - a) * (1 - b) * r, a * (1 - b) * r, f]

# Aus Hindernissen herausschieben. Gibt true bei Berührung.
var dyn := Sperre.new()      # zur Laufzeit aufgestellte Dinge im Freien
func schieb(p: Vector3, r: float) -> Vector3:
	if kerker: return kerker.sp.schieb(kerker.schieb(p, r), r)
	p = _schieb(p, r); return p if dyn.feld.is_empty() else dyn.schieb(p, r)
func _schieb(p: Vector3, r: float) -> Vector3:
	var fe := Vector2i(int(floor(p.x / FELD)), int(floor(p.z / FELD))); var fi := _feld(fe)
	if fi >= 0:
		for i in range(stamm_ab[fi], stamm_ab[fi + 1]):
			var ax := p.x - stamm[i * 3]; var az := p.z - stamm[i * 3 + 1]; var am := stamm[i * 3 + 2] + r; var ad := ax * ax + az * az; if stamm[i * 3 + 2] <= 0.0: continue     # gefällt
			if ad < am * am and ad > 1e-6: var aq := am / sqrt(ad); p.x = stamm[i * 3] + ax * aq; p.z = stamm[i * 3 + 1] + az * aq
	var l = gitter.get(fe)
	if l == null: return p if Sprengfels.da.is_empty() else Sprengfels.schieb(p, r)
	for k in l:
		var dx: float = p.x - k[0]; var dz: float = p.z - k[1]
		if k[3] == 0:
			var m: float = k[2] + r; var d := dx * dx + dz * dz
			if d < m * m and d > 1e-6:
				var q := m / sqrt(d); p.x = k[0] + dx * q; p.z = k[1] + dz * q
		else:
			var c := cos(k[4]); var s := sin(k[4])
			var u := dx * c - dz * s; var v := dx * s + dz * c
			# Nächster Punkt des Kastens: Ecken wirken rund, die Figur gleitet um sie herum statt hängen zu bleiben
			var eu := clampf(u, -k[2], k[2]); var ev := clampf(v, -k[3], k[3]); var du := u - eu; var dv := v - ev; var d2 := du * du + dv * dv
			if d2 >= r * r: continue
			if d2 > 1e-8: var f := r / sqrt(d2); u = eu + du * f; v = ev + dv * f
			elif k[2] - absf(u) < k[3] - absf(v): u = (k[2] + r) * (1.0 if u > 0 else -1.0)
			else: v = (k[3] + r) * (1.0 if v > 0 else -1.0)
			p.x = k[0] + u * c + v * s; p.z = k[1] - u * s + v * c
	return p if Sprengfels.da.is_empty() else Sprengfels.schieb(p, r)

# Was steht hier im Weg? 0 = nichts, sonst die Höhe eines überspringbaren Dings, 99 = kein Durchkommen
const UEBER := ["fence_", "palisade_", "bench", "stone_pile", "wood", "gravestone", "column_doric_fallen", "brick_pile", "plank_pile", "fels", "hay_large", "campfire"]
var _ueber := {}
func hoch_hier(x: float, z: float, r: float) -> float:
	var fe := Vector2i(floori(x / FELD), floori(z / FELD)); var fi := _feld(fe); var o := 0.0
	if fi >= 0: for i in range(stamm_ab[fi], stamm_ab[fi + 1]): if stamm[i * 3 + 2] > 0.0 and Vector2(x - stamm[i * 3], z - stamm[i * 3 + 1]).length() < stamm[i * 3 + 2] + r: return 99.0
	var l = gitter.get(fe)
	if l: for k in l:
		var dx: float = x - k[0]; var dz: float = z - k[1]; var c := cos(k[4]); var s := sin(k[4]); var a := maxf(0.0, absf(dx * c - dz * s) - k[2]); var b := maxf(0.0, absf(dx * s + dz * c) - k[3])
		if (Vector2(dx, dz).length() - k[2] if k[3] == 0 else sqrt(a * a + b * b)) >= r: continue
		var geht: bool = k[5] <= 1.0 and k[5] > 0.0
		if k.size() > 6:
			var nr := int(k[6]); if not _ueber.has(nr): var n := String(info.obj[nr][0]).get_file() if nr >= 0 and nr < info.obj.size() else ""; _ueber[nr] = UEBER.any(func(q): return n.begins_with(q))
			geht = _ueber[nr] and k[5] <= 1.6
		if not geht: return 99.0
		o = maxf(o, k[5])
	return o if Sprengfels.da.is_empty() or Sprengfels.schieb(Vector3(x, 0, z), r).distance_squared_to(Vector3(x, 0, z)) < 1e-5 else 99.0

func frei(x: float, z: float, r := 0.5) -> bool:
	var p := Vector3(x, 0, z); return schieb(p, r).distance_squared_to(p) < 1e-5 and (kerker != null or HL(x, z) > 0.3)

# Schritt mit Rutschen an Hindernissen und steilen Hängen
func geh(p: Vector3, d: Vector3, r: float, tief := -1.1) -> Vector3:
	var q := p + d
	if not kerker:
		q.x = clampf(q.x, -GRENZE, GRENZE); q.z = clampf(q.z, -GRENZE, GRENZE)
		var y := HL(p.x, p.z)
		if _wand(q, y, tief):
			var a := Vector3(q.x, 0, p.z); var b := Vector3(p.x, 0, q.z)
			if not _wand(a, y, tief): q = a
			elif not _wand(b, y, tief): q = b
			else: q = p
	# In Innenecken schieben mehrere Kästen nacheinander; bleibt die Figur stecken, gilt der alte Ort
	for i in 3: var a := schieb(q, r); var fertig := a.distance_squared_to(q) < 1e-8; q = a; if fertig: break
	if q.distance_squared_to(p) > 1.0 and d.length() < 0.6: q = p
	# Kantenhilfe: Wer an einem Stamm, Pfosten oder einer Hausecke hängt und daneben Platz hat, wird sanft herumgeführt.
	# Erst die Seite, zu der man ohnehin rutscht, und erst knapp, dann weiter ausholen.
	var l := d.length()
	if l > 0.001 and Vector2(q.x - p.x, q.z - p.z).length_squared() < l * l * 0.16:
		var v := d / l; var quer := Vector3(v.z, 0, -v.x); if quer.dot(q - p) < 0.0: quer = -quer
		var hy := HL(p.x, p.z)
		for m in [0.45, 0.85, 1.25]:
			var gut := false
			for w in [quer, -quer]:
				var a: Vector3 = p + w * m; var b: Vector3 = a + v * 0.6
				if _leer(a, r * 0.95) and _leer(b, r * 0.95) and _leer(p + w * m * 0.5, r * 0.6) and not _wand(b, hy, tief) and not _wand(a, hy, tief): var c := schieb(p + w * l * 0.85, r); if c.distance_squared_to(p) < l * l * 4.0: q = c; gut = true; break
			if gut: break
	q.y = H(q.x, q.z); return q
func _leer(p: Vector3, r: float) -> bool: return schieb(p, r).distance_squared_to(p) < 1e-4
# Kommt man von hier in irgendeine Richtung weg?
func gefangen(p: Vector3, r := 0.38, weit := 0.9) -> bool:
	for k in 12:
		var q := p; var d := Vector3(sin(k * TAU / 12.0), 0, cos(k * TAU / 12.0)) * 0.1
		for i in 16: q = geh(q, d, r)
		if Vector2(q.x - p.x, q.z - p.z).length() > weit: return false
	return true
# Nächster freier Platz im Umkreis, von dem aus man weiterlaufen kann. ab = Mindestabstand.
# Ist der jetzige Ort nicht völlig eingeschlossen, bleibt das Ziel im selben zusammenhängenden Bereich (nicht durch Tore und Wände).
func befreie(p: Vector3, weit := 5.0, ab := 0.0) -> Vector3:
	const E := 0.4
	var n := int(weit / E); var da := {}; var offen: Array[Vector2i] = []; var y0 := H(p.x, p.z)
	for a in range(-2, 3): for b in range(-2, 3): var c := Vector2i(a, b); if _leer(p + Vector3(a * E, 0, b * E), 0.24): da[c] = 1; offen.append(c)
	var i := 0
	while i < offen.size():
		var c := offen[i]; i += 1
		for s in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var e: Vector2i = c + s; if da.has(e) or absi(e.x) > n or absi(e.y) > n: continue
			var q := p + Vector3(e.x * E, 0, e.y * E); if _leer(q, 0.24) and (kerker != null or absf(H(q.x, q.z) - H(q.x - s.x * E, q.z - s.y * E)) < 0.7): da[e] = 1; offen.append(e)
	# Erst im selben Bereich suchen; nur wer in einer Tasche oder Grube sitzt, darf darüber hinaus
	for lauf in 3 if kerker == null else 1:
		var weiter := weit * (1.0 if lauf < 2 else 1.8); var m := int(weiter / E); var l := []
		for a in range(-m, m + 1): for b in range(-m, m + 1): if lauf > 0 or da.has(Vector2i(a, b)): l.append(Vector2(a, b) * E)
		l.sort_custom(func(x, y): return x.length_squared() < y.length_squared())
		for v in l:
			if v.length() < ab or v.length() > weiter: continue
			var q := p + Vector3(v.x, 0, v.y); if not frei(q.x, q.z, 0.45) or (kerker == null and (steil(q.x, q.z) < 0.72 or absf(H(q.x, q.z) - y0) > 4.0 + 3.0 * lauf)) or gefangen(q, 0.38, 1.3): continue
			q.y = H(q.x, q.z); return q
	return p
func _wand(q: Vector3, y: float, tief: float) -> bool:
	var h := HL(q.x, q.z)
	return (steil(q.x, q.z) < 0.70 and h > y + 0.005) or (h < tief and h < y)

# Sichtlinie der Kamera: wie weit reicht der Strahl?
func strahl(o: Vector3, d: Vector3, l: float) -> float:
	var t := 0.4
	while t < l:
		var p := o + d * t
		if p.y < H(p.x, p.z) + 0.25: return maxf(0.6, t - 0.3)
		if kerker:
			if kerker.wand(p): return maxf(0.6, t - 0.3)
		else:
			if not Sprengfels.da.is_empty() and Sprengfels.innen(p): return maxf(0.6, t - 0.5)
			var g = gitter.get(Vector2i(int(floor(p.x / 8.0)), int(floor(p.z / 8.0))))
			if g != null:
				for k in g:
					if k[3] == 0 or p.y > HL(k[0], k[1]) + k[5] * 0.85: continue
					var dx: float = p.x - k[0]; var dz: float = p.z - k[1]; var c := cos(k[4]); var s := sin(k[4])
					if absf(dx * c - dz * s) < k[2] + 0.15 and absf(dx * s + dz * c) < k[3] + 0.15: return maxf(0.6, t - 0.35)
		t += 0.35
	return l

# Wegsuche im Umkreis der Dörfer. Ein Netz entsteht zeilenweise, sobald man sich einem Ort nähert, und verschwindet wieder, wenn er weit weg ist.
# Nicht in einem Nebenfaden: gelesen werden Hindernisse, die das Spiel gleichzeitig ändert.
const NETZ_AN := 340.0
var _bau := []               # [Ort, Netz, Mitte, Größe, nächste Zeile]
var _netz_t := 0
func orte_() -> Array: return info.zonen + info.get("weiler", []) + info.get("staedte", []) + [{"id": "H", "v": [0, 0], "r": 40}]
func _netz_an(z: Dictionary) -> void:
	var c := Vector2(z.v[0], z.v[1]); var n := 140 if z.has("tal") == false else 90 if not z.has("laeden") else ceili((float(z.r) + 14.0) * 2.0 / 1.5); var g := AStarGrid2D.new(); g.region = Rect2i(0, 0, n, n); g.cell_size = Vector2(1.5, 1.5); g.offset = c - Vector2.ONE * n * 0.75; g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; g.update()
	_bau = [z, g, c, n, 0]
func _netz_weiter(zeilen: int) -> void:
	var g: AStarGrid2D = _bau[1]; var n: int = _bau[3]; var bis := mini(n, int(_bau[4]) + zeilen)
	for j in range(_bau[4], bis): for i in n:
		var x: float = g.offset.x + i * 1.5; var y: float = g.offset.y + j * 1.5
		if not frei(x, y, 0.35) or steil(x, y) < 0.75: g.set_point_solid(Vector2i(i, j))
		elif mask(x, y, 0) < 0.3: g.set_point_weight_scale(Vector2i(i, j), 1.7)
	_bau[4] = bis
	if bis == n: _netz_da(_bau[0].id, g, _bau[2], n * 0.75 - 1.0); _bau = []
func _netz(z: Dictionary) -> void: _netz_an(z); _netz_weiter(999)
func netz_schritt(p: Vector3) -> void:
	# je Bild ein paar Zeilen; mitten im Ort (Schnellreise, Laden) mehr auf einmal
	if _bau.size(): _netz_weiter(24 if Vector2(p.x, p.z).distance_to(_bau[2]) < 130.0 else 3); return
	_netz_t -= 1; if _netz_t > 0: return
	_netz_t = 20; var best = null; var bd := NETZ_AN
	for z in orte_():
		var d := Vector2(p.x - z.v[0], p.z - z.v[1]).length()
		if netze.has(z.id):
			if d > NETZ_AN + 160.0: netze.erase(z.id)
		elif d < bd: bd = d; best = z
	if best: _netz_an(best); _netz_t = 0
func _netz_da(id: String, g: AStarGrid2D, c: Vector2, r: float) -> void: netze[id] = [g, c, r, g.region.size.x]
func weg(a: Vector3, b: Vector3) -> PackedVector2Array:
	if kerker: return PackedVector2Array([Vector2(b.x, b.z)])
	for q in netze.values():
		var c: Vector2 = q[1]; var R: float = q[2]
		if absf(a.x - c.x) < R and absf(a.z - c.y) < R and absf(b.x - c.x) < R and absf(b.z - c.y) < R:
			var n: AStarGrid2D = q[0]; var m: int = q[3]
			var f := func(v: Vector3) -> Vector2i:
				var p := Vector2i(((Vector2(v.x, v.z) - n.offset) / 1.5).round())
				for r in 6: for j in range(-r, r + 1): for i in range(-r, r + 1):
					var e := p + Vector2i(i, j)
					if n.is_in_boundsv(e) and not n.is_point_solid(e): return e
				return p.clampi(0, m - 1)
			var w := n.get_point_path(f.call(a), f.call(b), true); w.append(Vector2(b.x, b.z)); return w
	return PackedVector2Array([Vector2(b.x, b.z)])

func ort(id: String) -> Dictionary:
	for p in info.poi: if p.id == id: return p
	return {}
func dorf(id: String) -> Dictionary:
	for p in info.zonen + info.get("weiler", []) + info.get("staedte", []): if p.id == id: return p
	return {}

# Steckt der Punkt in einem Hindernis? Für Pfeile und Zauber (auch runde Stämme)
# staemme: auch Baumstämme zählen (für Geschosse; Blicke und Wegsuche gehen daran vorbei)
func fest(p: Vector3, staemme := false) -> bool:
	if kerker: return kerker.wand(p) or not kerker.sp.feld.is_empty() and kerker.sp.belegt(p, p.y - H(p.x, p.z))
	if staemme:
		var fi := _feld(Vector2i(int(floor(p.x / FELD)), int(floor(p.z / FELD))))
		if fi >= 0:
			for i in range(stamm_ab[fi], stamm_ab[fi + 1]):
				var r := stamm[i * 3 + 2]; if r <= 0.0: continue
				var ax := p.x - stamm[i * 3]; var az := p.z - stamm[i * 3 + 1]; var y := p.y - HL(stamm[i * 3], stamm[i * 3 + 1]); if y > clampf(r * 16.0, 2.5, 9.0): continue
				var m := maxf(0.22, r * (1.15 if y < 1.0 else 1.0)) + 0.12; if ax * ax + az * az < m * m: return true
	if not Sprengfels.da.is_empty() and Sprengfels.innen(p): return true
	var l = gitter.get(Vector2i(int(floor(p.x / 8.0)), int(floor(p.z / 8.0))))
	if l == null: return false
	for k in l:
		if p.y > HL(k[0], k[1]) + k[5]: continue
		var dx: float = p.x - k[0]; var dz: float = p.z - k[1]
		if k[3] == 0:
			if dx * dx + dz * dz < k[2] * k[2]: return true
		else:
			var c := cos(k[4]); var s := sin(k[4]); if absf(dx * c - dz * s) < k[2] and absf(dx * s + dz * c) < k[3]: return true
	return false

