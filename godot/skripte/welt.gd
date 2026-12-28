extends Node
# Landschaftsdaten: Höhe, Masken, Hindernisse, Wegsuche
# Diese Maße gehören zu tools/welt.py; Shader bekommen sie über shader/maasse.gdshaderinc
const N := 1537
const CELL := 1.5
const HALF := 1152.0
const ZELLE := 64.0          # Kantenlänge einer Bewuchszelle
const NZ := 36               # Bewuchszellen je Kante
const GRENZE := HALF - 13.0  # weiter hinaus geht niemand
const FELD := 8.0            # Raster der Hindernisse
const NF := 288
const FROST := -768.0        # nördlich davon liegt die Frostkrone
const RS := 24.0             # Raster der Gegnerstufe
const NS := 97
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

# Alle Hindernisse eines Feldes, Bäume eingeschlossen. Baut ein Array, also nichts für jedes Bild.
func hind(q: Vector2i) -> Array:
	var o: Array = gitter.get(q, []).duplicate(); var a := _feld(q)
	if a >= 0: for i in range(stamm_ab[a], stamm_ab[a + 1]): o.append([stamm[i * 3], stamm[i * 3 + 1], stamm[i * 3 + 2], 0.0, 0.0, 12.0])
	return o
func _feld(q: Vector2i) -> int:
	var i := q.x + NF / 2; var j := q.y + NF / 2
	return j * NF + i if i >= 0 and j >= 0 and i < NF and j < NF else -1

func H(x: float, z: float) -> float:
	if kerker: return kerker.boden(x, z)
	return HL(x, z)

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
func schieb(p: Vector3, r: float) -> Vector3:
	if kerker: return kerker.schieb(p, r)
	var fe := Vector2i(int(floor(p.x / FELD)), int(floor(p.z / FELD))); var fi := _feld(fe)
	if fi >= 0:
		for i in range(stamm_ab[fi], stamm_ab[fi + 1]):
			var ax := p.x - stamm[i * 3]; var az := p.z - stamm[i * 3 + 1]; var am := stamm[i * 3 + 2] + r; var ad := ax * ax + az * az
			if ad < am * am and ad > 1e-6: var aq := am / sqrt(ad); p.x = stamm[i * 3] + ax * aq; p.z = stamm[i * 3 + 1] + az * aq
	var l = gitter.get(fe)
	if l == null: return p
	for k in l:
		var dx: float = p.x - k[0]; var dz: float = p.z - k[1]
		if k[3] == 0:
			var m: float = k[2] + r; var d := dx * dx + dz * dz
			if d < m * m and d > 1e-6:
				var q := m / sqrt(d); p.x = k[0] + dx * q; p.z = k[1] + dz * q
		else:
			var c := cos(k[4]); var s := sin(k[4])
			var u := dx * c - dz * s; var v := dx * s + dz * c
			var a: float = k[2] + r; var b: float = k[3] + r
			if absf(u) < a and absf(v) < b:
				if a - absf(u) < b - absf(v): u = a * (1.0 if u > 0 else -1.0)
				else: v = b * (1.0 if v > 0 else -1.0)
				p.x = k[0] + u * c + v * s; p.z = k[1] - u * s + v * c
	return p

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
	q = schieb(schieb(q, r), r); q.y = H(q.x, q.z); return q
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
			var g = gitter.get(Vector2i(int(floor(p.x / 8.0)), int(floor(p.z / 8.0))))
			if g != null:
				for k in g:
					if k[3] == 0 or p.y > HL(k[0], k[1]) + k[5] * 0.85: continue
					var dx: float = p.x - k[0]; var dz: float = p.z - k[1]; var c := cos(k[4]); var s := sin(k[4])
					if absf(dx * c - dz * s) < k[2] + 0.15 and absf(dx * s + dz * c) < k[3] + 0.15: return maxf(0.6, t - 0.35)
		t += 0.35
	return l

# Wegsuche im Umkreis der Dörfer. Die Netze entstehen beim Laden, eins je Bild, sonst hakt es beim Betreten eines Dorfs.
# Nicht in einem Nebenfaden: _netz liest Hindernisse, die das Laden gleichzeitig ändert.
func orte_() -> Array: return info.zonen + info.get("weiler", []) + [{"id": "H", "v": [0, 0], "r": 40}]
func _netz(z: Dictionary) -> void:
	var c := Vector2(z.v[0], z.v[1]); var n := 140 if z.has("tal") == false else 90; var g := AStarGrid2D.new(); g.region = Rect2i(0, 0, n, n); g.cell_size = Vector2(1.5, 1.5); g.offset = c - Vector2.ONE * n * 0.75; g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; g.update()
	for j in n: for i in n:
		var x: float = g.offset.x + i * 1.5; var y: float = g.offset.y + j * 1.5
		if not frei(x, y, 0.35) or steil(x, y) < 0.75: g.set_point_solid(Vector2i(i, j))
		elif mask(x, y, 0) < 0.3: g.set_point_weight_scale(Vector2i(i, j), 1.7)
	_netz_da(z.id, g, c, n * 0.75 - 1.0)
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
	for p in info.zonen + info.get("weiler", []): if p.id == id: return p
	return {}
