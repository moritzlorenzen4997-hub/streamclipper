class_name Zerstoer extends Node3D
# Zerstörbare Welt: Kisten, Zäune und Möbel zerschlagen, Bäume fällen, Häuser sprengen.
# Jedes Modell zerfällt in Stücke seines eigenen Netzes; die Stücke fallen als Jolt-Körper.
#           Stoff, Schläge, zerbricht auch durch Anrempeln (Rolle), Beute, Wert für den Besitzer
const KLEIN := {"well_1_a": ["stein", 9, false, "", 20], "well_1_b": ["stein", 9, false, "", 20], "campfire": ["holz", 2, false, "holz", 0], "standing_stones": ["stein", 12, false, "", 0], "megalith_a": ["stein", 14, false, "", 0], "megalith_b1": ["stein", 14, false, "", 0],"barrel_a": ["holz", 2, false, "fass", 6], "barrel_a_empty_01": ["holz", 2, true, "", 4], "crate_a": ["holz", 2, true, "kiste", 6], "box": ["holz", 1, true, "kiste", 6], "basket_celt_a": ["stroh", 1, true, "korb", 3], "vase": ["ton", 1, true, "vase", 5], "amphorae": ["ton", 1, true, "vase", 8],
	"bench_1": ["holz", 2, false, "holz", 6], "table1_short": ["holz", 3, false, "holz", 8], "table1_long": ["holz", 3, false, "holz", 10], "table_square": ["holz", 2, false, "holz", 8], "handcart_1": ["holz", 3, false, "holz", 15], "handcart_1_broken": ["holz", 2, false, "holz", 0], "wagon_two_wheel_empty": ["holz", 4, false, "holz", 25], "wagon_four_wheel_empty": ["holz", 5, false, "holz", 30], "hay_cart": ["holz", 4, false, "holz", 25],
	"hay_small": ["stroh", 1, false, "", 2], "hay_large": ["stroh", 3, false, "", 5], "produce_bin_a": ["holz", 2, false, "korb", 6], "produce_bins": ["holz", 3, false, "korb", 10], "waterbin_a": ["holz", 2, false, "", 6], "woodcord": ["holz", 2, false, "holz2", 6], "wood_pile": ["holz", 2, false, "holz2", 6], "wood_sm_pile_a": ["holz", 2, false, "holz", 4], "plank_pile_big_01": ["holz", 3, false, "holz2", 8], "sword_rack": ["holz", 2, false, "eisen", 20], "wheel_laying": ["holz", 2, false, "holz", 4],
	"palisade_rocks_short": ["holz", 4, false, "holz", 8], "palisade_rocks_long": ["holz", 5, false, "holz2", 10], "palisade_tall_spikes": ["holz", 4, false, "holz", 8], "palisade_small_spikes": ["holz", 3, false, "holz", 5], "food_sack": ["sack", 2, false, "korb", 5], "sack_1": ["sack", 2, false, "korb", 5], "snowman": ["stroh", 1, true, "schnee", 0], "skeleton": ["knochen", 1, true, "", 0], "skeleton_propped": ["knochen", 1, true, "", 0], "shipwreck_hull": ["holz", 6, false, "holz2", 0],
	"fence_stone_long": ["stein", 5, false, "", 8], "fence_stone_short": ["stein", 4, false, "", 6], "fence_stone_stub": ["stein", 3, false, "", 4], "fence_rock_long": ["stein", 5, false, "", 8], "stone_pile": ["stein", 4, false, "eisen", 0], "column_doric": ["stein", 7, false, "", 0], "column_doric_fallen": ["stein", 5, false, "", 0], "column_doric_fallen_b": ["stein", 5, false, "", 0], "gravestone": ["stein", 4, false, "grab", 10], "statue_aphrodite_small": ["stein", 5, false, "", 40], "statue_aphrodite_huge": ["stein", 9, false, "", 120], "statues_roman": ["stein", 7, false, "", 80],
	"statues_ptol": ["stein", 7, false, "", 80], "ptol_statues_dog_base": ["stein", 5, false, "", 30], "obelisk": ["stein", 8, false, "", 60], "obelisk_b": ["stein", 7, false, "", 40], "block_granite": ["stein", 6, false, "", 0], "dead_bull_head": ["knochen", 1, true, "", 0], "celt_sword_heap_01": ["holz", 2, false, "eisen", 0], "unyoked_chariot_celt": ["holz", 4, false, "holz2", 25],
	"zeug_shovel": ["holz", 1, false, "holz", 3], "zeug_pick": ["holz", 1, false, "eisen", 3], "zeug_axe": ["holz", 1, false, "eisen", 3], "storehouse_tools_heap": ["holz", 2, false, "eisen", 6], "palisade_rocks_gate": ["holz", 6, false, "holz2", 15], "shipwreck_sail_boat": ["holz", 6, false, "holz2", 0], "shipwreck_ram_bow": ["holz", 6, false, "holz2", 0]}
const HAUS := ["mauer", "burg", "tempel", "mausoleum", "boot", "halle", "kaserne", "turm", "haus_", "taverne", "langhaus", "schmiede", "stall", "tent_", "lager", "holzturm", "werkstatt", "gehege", "markt", "hof"]
const HAUSSTUFE := 12                       # ab dieser Stufe bringt der Held Häuser zum Einsturz; beschädigen kann er sie immer
const NACH := {"o": 3, "h": 6, "b": 7}     # nach so vielen Tagen steht es wieder
const PLATZ := 56                           # höchstens so viele fallende Stücke
var h
var stuecke := []            # {n, k: Koerper, t, leg}
var bau := {}                # angeschlagenes oder zerstörtes Haus: Objektnummer -> Bauwerk (siehe _aufbau)
var plan := []               # Teile, die gleich nachgeben: [Objektnummer, Stück, Zeit, Geschwindigkeit]
var _bn := false             # Hindernisse geändert: Jolt-Kacheln neu bauen
var ruinen := {}             # Objektnummer -> Knoten der stehen gebliebenen Reste
var staerke := {}            # Objektnummer oder Stamm -> [erlittene Schläge, Zeit]
var fallend := []            # stürzende Bäume
var baumweg := {}            # Stamm -> [Typ, Stelle, Tag, Baumstumpf]
var koll := {}               # Objektnummer -> Hindernisse
var raster := {}             # 8-m-Feld -> Objektnummern
var _bruch := {}             # Modell -> fertige Stücke
var _auftrag := []           # zerlegte Modelle aus dem Nebenfaden: [Faden, Ergebnis, Aufruf]
var _mat2 := {}
var _t := 0.0
var _pruef := 0.0
var _stumpf: Mesh

func _init(haupt) -> void: h = haupt
func _ready() -> void:
	for z in W.gitter.values(): for k in z:
		if k.size() > 6: var l: Array = koll.get_or_add(int(k[6]), []); if not l.has(k): l.append(k)
	for i in W.info.obj.size():
		var a := art(i); if a == "": continue
		var o: Array = W.info.obj[i]; var q := Vector2i(floori(o[1] / 8.0), floori(o[3] / 8.0))
		if not raster.has(q): raster[q] = []
		raster[q].append(i)
	h.u.ruine = _ruine
# "o" kleiner Gegenstand, "h" Haus, "" unzerstörbar (Burgen, Mauern, Felsen, Kultstätten)
func art(nr: int) -> String:
	var n := String(W.info.obj[nr][0]); var k := n.get_file()
	if KLEIN.has(k): return "o"
	if n.begins_with("orte/") and not k.begins_with("destruct"): for x in HAUS: if x in k: return "h"
	return ""
func maass(nr: int) -> Vector3: var o: Array = W.info.obj[nr]; return h.u.modell(o[0]).get_aabb().size * float(o[5])

# ── Stand sichern und wiederherstellen ──
func stand() -> Dictionary: return S.d.get_or_add("zerst", {"n": W.info.obj.size(), "o": {}, "b": {}})
func laden() -> void:
	leeren(); var s := stand(); if int(s.n) != W.info.obj.size(): S.d.zerst = {"n": W.info.obj.size(), "o": {}, "b": {}}; s = S.d.zerst
	var tag := int(S.d.tag); var te: Dictionary = s.get_or_add("t", {})
	for k in s.o.keys(): if tag - int(s.o[k]) >= _dauer(k): s.o.erase(k); te.erase(k)
	for k in s.b.keys(): if tag - int(s.b[k][2]) >= NACH.b: s.b.erase(k)
	for k in s.o: var nr := int(k); var da: bool = h.u.knoten.has(nr); _nimm(nr); if da: _ruine(nr)
	for k in s.b: _baum_weg(int(k), String(s.b[k][0]), int(s.b[k][1]), int(s.b[k][2]))
# Alles wieder aufbauen (neues Spiel, anderer Spielstand)
func _dauer(k: String) -> int: return 2 if stand().get_or_add("t", {}).has(k) else NACH.get(art(int(k)), 0)
func leeren() -> void:
	plan.clear()
	for e in stuecke: _los(e)
	stuecke.clear(); for f in fallend: f.n.queue_free()
	fallend.clear(); staerke.clear()
	for nr in h.u.weg.keys(): _heil(nr)
	for i in baumweg.keys(): _baum_heil(i)
func _neuer_tag() -> void:
	# weit weg vom Helden wird aufgeräumt, neu gebaut und nachgepflanzt
	var s := stand(); var tag := int(S.d.tag); var p: Vector3 = h.held.position
	for k in s.o.keys():
		var nr := int(k); var o: Array = W.info.obj[nr]; if tag - int(s.o[k]) >= _dauer(k) and Vector2(o[1] - p.x, o[3] - p.z).length() > 60.0: s.o.erase(k); s.get_or_add("t", {}).erase(k); _heil(nr)
	for k in s.b.keys():
		var i := int(k); if tag - int(s.b[k][2]) >= NACH.b and Vector2(W.stamm[i * 3] - p.x, W.stamm[i * 3 + 1] - p.z).length() > 160.0: s.b.erase(k); _baum_heil(i)
func _nimm(nr: int) -> void:
	h.u.weg[nr] = true; for k in koll.get(nr, []): for z in W.gitter.values(): z.erase(k)
	W.stufen_aus(nr, true); var n = h.u.knoten.get(nr); if n: n.visible = false
	h.u._kort = Vector3(1e9, 0, 0); if h.lose: h.lose.fort(nr, true)
func _heil(nr: int) -> void:
	h.u.weg.erase(nr); for k in koll.get(nr, []): W.hindernis(k)
	W.stufen_aus(nr, false); var n = h.u.knoten.get(nr); if n: n.visible = true
	else: h.u.nachstellen(nr)
	if ruinen.has(nr): ruinen[nr].queue_free(); ruinen.erase(nr)
	if bau.has(nr): _hind_weg(bau[nr].ko.values()); bau.erase(nr)
	if h.lose: h.lose.fort(nr, false)

# ── Zerlegen ──
static func _teile(fl: Array, zelle: Vector3, kante: float, saat: int, masstab := 1.0, stoff := "stein", bilder := []) -> Array:
	# Dreiecke unterteilen, bis sie klein genug sind, und nach Zellen sammeln. Läuft im Nebenfaden.
	var zs := {}; var ra := FastNoiseLite.new(); ra.seed = saat; ra.frequency = 0.8 / kante
	for s in fl.size():
		var a: Array = fl[s]; var V: PackedVector3Array = a[0]; var N: PackedVector3Array = a[1]; var T: PackedFloat32Array = a[2]; var C: PackedColorArray = a[3] if a[3] != null else PackedColorArray(); var U: PackedVector2Array = a[4]; var U2: PackedVector2Array = a[5] if a[5] != null else PackedVector2Array(); var I: PackedInt32Array = a[12]; var sch := Masse.schalen(V, I); var halm: bool = bilder[s] == 2
		for i in range(0, I.size(), 3):
			var st := []; var d := []; var sw: int = sch.von[i / 3]; var zu: bool = not sch.offen.has(sw); var bi := roundi(U2[I[i]].x) if bilder[s] == 1 and U2.size() else -1
			var dick: bool = not halm and (zu or (sch.box[sw] as AABB).size.length() * masstab > (0.9 if bilder[s] == 1 else 0.15))
			for q in 3: var e := I[i + q]; d.append([V[e], N[e], Plane(T[e * 4], T[e * 4 + 1], T[e * 4 + 2], T[e * 4 + 3]) if T.size() else Plane(1, 0, 0, 1), U[e] if U.size() else Vector2.ZERO, C[e] if C.size() else Color.WHITE, U2[e] if U2.size() else Vector2.ZERO])
			st.append(d); var n := 0
			while st.size():
				var t: Array = st.pop_back(); var l := [t[0][0].distance_squared_to(t[1][0]), t[1][0].distance_squared_to(t[2][0]), t[2][0].distance_squared_to(t[0][0])]; var m := 0 if l[0] >= l[1] and l[0] >= l[2] else 1 if l[1] >= l[2] else 2
				if l[m] > kante * kante and n < 900:
					n += 1; var x: Array = t[m]; var y: Array = t[(m + 1) % 3]; var z: Array = t[(m + 2) % 3]; var h_ := [(x[0] + y[0]) * 0.5, (x[1] + y[1]).normalized(), x[2], (x[3] + y[3]) * 0.5, x[4].lerp(y[4], 0.5), x[5]]; st.append([x, h_, z]); st.append([h_, y, z]); continue
				var c: Vector3 = (t[0][0] + t[1][0] + t[2][0]) / 3.0; var w := ra.get_noise_3dv(c) * 0.9; var k := Vector3i(((c + Vector3(w, w * 0.35, -w) * kante) / zelle).floor())
				if not zs.has(k): zs[k] = {}
				if not zs[k].has(s): zs[k][s] = []
				zs[k][s].append(t); if dick: t.append([s * 100000 + sw, not zu, bi])
	var aus := []; var gr := 0.0; for s in fl.size(): gr = maxf(gr, AABB(fl[s][0][0], Vector3.ZERO).merge(_huelle(fl[s][0])).size.length())
	for k in zs:
		# flacher Kasten in der Ebene des Stücks: Wände und Dachteile sind Platten, keine Klötze
		var unten := 1e9; var oben := -1e9; var zahl := 0; var no := Vector3.ZERO
		for s in zs[k]: for t in zs[k][s]:
			zahl += 1; var kr: Vector3 = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0]); no += kr if kr.dot(no) >= 0.0 else -kr
			for e in t.slice(0, 3): unten = minf(unten, e[0].y); oben = maxf(oben, e[0].y)
		no = no.normalized() if no.length() > 1e-6 else Vector3.UP; var qx := (Vector3.UP if absf(no.y) < 0.8 else Vector3.RIGHT).cross(no).normalized(); var ba := Basis(qx, no, qx.cross(no)); var inv := ba.transposed()
		var ke := []; for s in zs[k]: for t in zs[k][s]: if t.size() > 3: ke.append([t, t[3][0], t[3][1], t[3][2]])
		var ker := Masse.kern(ke, masstab, stoff, gr); if ker.size(): zs[k][fl.size()] = ker
		for s in zs[k]: for t in zs[k][s]: t.resize(3)
		var lo := Vector3.ONE * 1e9; var hi := -lo
		for s in zs[k]: for t in zs[k][s]: for e in t: var x: Vector3 = inv * e[0]; lo = lo.min(x); hi = hi.max(x)
		var mi := (lo + hi) * 0.5; var fe := {}
		for s in zs[k]:
			var v := PackedVector3Array(); var n := PackedVector3Array(); var g := PackedFloat32Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var u2 := PackedVector2Array()
			for t in zs[k][s]: for e in t: var tg: Vector3 = inv * Vector3(e[2].x, e[2].y, e[2].z); v.append(inv * e[0] - mi); n.append(inv * e[1]); g.append_array([tg.x, tg.y, tg.z, e[2].d]); u.append(e[3]); c.append(e[4]); u2.append(e[5])
			var kn: bool = s == fl.size(); fe[s] = [v, n, g, u, c if kn or fl[s][3] != null else null, u2 if kn or fl[s][5] != null else null]
		aus.append({"f": fe, "m": ba * mi, "b": ba, "hb": (hi - lo) * 0.5, "y": unten, "o": oben, "z": zahl})
	aus.sort_custom(func(a, b): return a.hb.x * a.hb.y + a.hb.z * a.hb.y + a.hb.x * a.hb.z > b.hb.x * b.hb.y + b.hb.z * b.hb.y + b.hb.x * b.hb.z); return aus
static func _huelle(v: PackedVector3Array) -> AABB:
	var b := AABB(v[0], Vector3.ZERO); for p in v: b = b.expand(p)
	return b
func _beid(m: Material, russ: bool) -> Material:
	if not m is BaseMaterial3D: return Bauwerk.bruch(m)
	if not _mat2.has(m):
		var d: BaseMaterial3D = m.duplicate(); d.cull_mode = BaseMaterial3D.CULL_DISABLED; if russ: d.albedo_color *= Color(0.52, 0.49, 0.47)
		_mat2[m] = d
	return _mat2[m]
# Stücke eines Modells besorgen; ist es neu, rechnet ein Nebenfaden und ruft danach auf
func zerlege(name: String, haus: bool, dann: Callable) -> void:
	if _bruch.has(name): dann.call(_bruch[name]); return
	var m: Mesh = h.u.modell(name); var fl := []
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); if a[2] == null: a[2] = PackedFloat32Array()
		if a[4] == null: a[4] = PackedVector2Array()
		fl.append(a)
	var g := m.get_aabb().size; var ze := Vector3(maxf(1.9, g.x / 4.0), 1.55, maxf(1.9, g.z / 4.0)) if haus else (g / 2.0).max(Vector3.ONE * 0.28); var ka := 1.1 if haus else maxf(0.22, g.length() * 0.22); var erg := []; var bi := []; var ma := 1.0
	for s in m.get_surface_count(): var mt := m.surface_get_material(s); bi.append(1 if mt == Bauwerk.fest and mt else 2 if mt == Bauwerk.halme and mt else 0)
	for o in W.info.obj: if o[0] == name: ma = float(o[5]); break
	var stoff: String = KLEIN.get(name.get_file(), ["holz" if name.contains("holz") or name.contains("wood") or name.contains("boot") else "sack" if name.contains("tent") else "stein"])[0]
	_auftrag.append([WorkerThreadPool.add_task(func(): erg.append(_teile(fl, ze, ka, hash(name), ma, stoff, bi))), erg, name, m, dann, haus])
func _fertig() -> void:
	# Netze der Stücke über mehrere Bilder verteilt anlegen
	var ende := Time.get_ticks_usec() + 3000
	for a in _auftrag.duplicate():
		if a[0] >= 0:
			if not WorkerThreadPool.is_task_completed(a[0]): continue
			WorkerThreadPool.wait_for_task_completion(a[0]); a[0] = -1
		if not _bruch.has(a[2]):
			for t in a[1][0]:
				if t.has("mesh"): continue
				if Time.get_ticks_usec() > ende: return
				var am := ArrayMesh.new()
				for s in t.f: var f := []; f.resize(Mesh.ARRAY_MAX); f[0] = t.f[s][0]; f[1] = t.f[s][1]; f[2] = t.f[s][2]; f[4] = t.f[s][3]; f[3] = t.f[s][4]; f[5] = t.f[s][5]; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f); am.surface_set_material(am.get_surface_count() - 1, Bauwerk.kern() if s >= a[3].get_surface_count() else _beid(a[3].surface_get_material(s), a[5]))
				t["mesh"] = am; t.erase("f")
			_bruch[a[2]] = a[1][0]
		_auftrag.erase(a); a[4].call(_bruch[a[2]]); return
func _knoten(t: Dictionary, wo: Transform3D, s: float) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = t.mesh; n.transform = wo * Transform3D(t.b, t.m); n.visibility_range_end = 130.0; return n
func _los(e: Dictionary) -> void:
	if e.k: e.k.frei(); e.k = null
	e.n.queue_free()
# Großes Stück in höchstens acht kleinere zerlegen, nach Lage der Dreiecke; Farben und Material bleiben
func _splitter(t: Dictionary, s: float) -> Array:
	if t.has("klein"): return t.klein
	var m: Mesh = t.mesh; var bau_ := {}; var hb: Vector3 = t.hb; var mitte := m.get_aabb().get_center()
	for f in m.get_surface_count():
		var a := m.surface_get_arrays(f); var ix = a[Mesh.ARRAY_INDEX]; var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var je := {}; var nz: int = ix.size() if ix != null and ix.size() else v.size()
		for i in range(0, nz - 2, 3):
			var d := [ix[i], ix[i + 1], ix[i + 2]] if ix != null and ix.size() else [i, i + 1, i + 2]; var c: Vector3 = (v[d[0]] + v[d[1]] + v[d[2]]) / 3.0 - mitte; var k := int(c.x > 0) + 2 * int(c.y > 0) + 4 * int(c.z > 0); (je.get_or_add(k, []) as Array).append_array(d)
		for k in je: (bau_.get_or_add(k, []) as Array).append([a, je[k], m.surface_get_material(f)])
	var l := []
	for k in bau_:
		var box := AABB(); var erst := true
		for x in bau_[k]:
			for i in x[1]:
				var q: Vector3 = x[0][Mesh.ARRAY_VERTEX][i]
				if erst: box = AABB(q, Vector3.ZERO); erst = false
				else: box = box.expand(q)
		var c := box.get_center(); var am := ArrayMesh.new()
		for x in bau_[k]:
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var a: Array = x[0]
			for i in x[1]:
				if a[Mesh.ARRAY_COLOR] != null: st.set_color(a[Mesh.ARRAY_COLOR][i])
				if a[Mesh.ARRAY_TEX_UV] != null: st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
				if a[Mesh.ARRAY_NORMAL] != null: st.set_normal(a[Mesh.ARRAY_NORMAL][i])
				if a[Mesh.ARRAY_TANGENT] != null: st.set_tangent(Plane(a[Mesh.ARRAY_TANGENT][i * 4], a[Mesh.ARRAY_TANGENT][i * 4 + 1], a[Mesh.ARRAY_TANGENT][i * 4 + 2], a[Mesh.ARRAY_TANGENT][i * 4 + 3]))
				st.add_vertex(a[Mesh.ARRAY_VERTEX][i] - c)
			st.commit(am); am.surface_set_material(am.get_surface_count() - 1, x[2])
		l.append({"mesh": am, "b": t.b, "m": t.m + t.b * c, "hb": (box.size * 0.5).max(Vector3.ONE * 0.04 / s), "teil": true})
	t["klein"] = l; return l
# Stück fliegen lassen
func _flieg(t: Dictionary, wo: Transform3D, s: float, stoff: String, v: Vector3, bleibt: float) -> void:
	# sperrige Stücke zerspringen: ein großer Quader um ein hohles Dachstück bliebe sonst in der Luft stehen
	var g: Vector3 = t.hb * s; if minf(g.x, minf(g.y, g.z)) > 0.42 and not t.has("teil"):
		for x in _splitter(t, s): _flieg(x, wo, s, stoff, v * randf_range(0.8, 1.15) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), bleibt)
		return
	if stuecke.size() >= PLATZ: _los(stuecke.pop_front())
	var n := _knoten(t, wo, s); add_child(n); var hb: Vector3 = t.hb * s; var k := Koerper.new(hb * 0.86, stoff, Transform3D(n.basis.orthonormalized(), n.position), v, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * minf(5.0, 1.6 / maxf(0.15, hb.length())), Vector3.ZERO, 60.0 if hb.length() > 0.9 else 0.0)
	if hb.length() > 0.9: PhysicsServer3D.body_set_collision_mask(k.id, 1)
	stuecke.append({"n": n, "k": k, "t": 0.0, "leg": bleibt, "s": s, "laut": stoff})

# ── Schläge und Explosionen ──
# Klingenhieb: q Mitte, r Reichweite. Gibt true zurück, wenn etwas getroffen wurde
func hieb(q: Vector3, r: float, waffe: String, v := Vector3.ZERO, rund := false, auch_grosses := true) -> bool:
	var traf := false; var f := Vector2i(floori(q.x / 8.0), floori(q.z / 8.0)); var l := []; var hammer: bool = waffe in ["hammer", "zweihammer"]; var axt: bool = waffe in ["axt", "grossaxt"]
	for j in range(-1, 2): for i in range(-1, 2): for nr in raster.get(f + Vector2i(i, j), []):
		if h.u.weg.has(nr) or art(nr) != "o": continue
		var d := _abstand(nr, q); if d < r: l.append([d, nr])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for e in l.slice(0, 6 if rund else 2):
		var bw: int = e[1]
		var a: Array = KLEIN[String(W.info.obj[bw][0]).get_file()]; traf = true
		schlage(bw, (2.0 if hammer else 1.0) if a[0] == "stein" else 2.0 if axt and a[0] == "holz" else 1.0, q, 2.2, true)
	if not traf and auch_grosses:
		var b := _baum_bei(q, minf(1.0, r * 0.9)); if b >= 0: traf = true; _hacke(b, 2.0 if axt else 0.6 if hammer or waffe in ["speer", "stab", "bogen"] else 1.0)
	if not traf and auch_grosses and v != Vector3.ZERO: traf = _wand(q, v, 2.0 if hammer or rund else 1.4 if axt else 1.0)
	return traf
# Klinge gegen etwas Festes: Häuser werden beschädigt, Fels und Burgmauern geben nur Splitter her
func _wand(q: Vector3, v: Vector3, n: float) -> bool:
	if Sprengfels.hieb(h.held.position, v, n): h.held.wackel = maxf(h.held.wackel, 0.2); return true
	var p: Vector3 = h.held.position + Vector3(0, 1.15, 0); var x = null
	for i in range(1, 9): if W.fest(p + v * i * 0.25): x = p + v * i * 0.25; break
	if x == null: x = _stueck_bei(p + v * 1.3)
	if x == null: return false
	h.fx("splitter", x - v * 0.15); h.fx("staub", x - v * 0.15); h.held.wackel = maxf(h.held.wackel, 0.2); var nr := _haus_bei(x)
	if nr < 0: Ton.bei("steinschlag", x, 0.6); h.fx("funken", x - v * 0.15); return true
	Ton.bei("holzstoss", x, 0.9); _haus_treffer(nr, x, 0.1 * n, true); return true
# Angeschlagene Häuser: auch Bretter, Dachkanten und Vorbauten ohne eigenes Hindernis lassen sich treffen
func _stueck_bei(x: Vector3):
	var nr := _haus_bei(x); if nr < 0 or not bau.has(nr): return null
	var w: Dictionary = bau[nr]; var best = null; var bd := 1.2
	for i in w.st: var t: Dictionary = w.ts[i]; var g: Transform3D = w.wo * Transform3D(t.b, t.m); var l: Vector3 = g.affine_inverse() * x; var z: Vector3 = g * l.clamp(-t.hb, t.hb); var d := z.distance_to(x); if d < bd: bd = d; best = z
	return best
func _haus_bei(x: Vector3) -> int:
	var f := Vector2i(floori(x.x / 8.0), floori(x.z / 8.0)); var bw := -1; var bd := 2.2
	for j in range(-3, 4): for i in range(-3, 4): for nr in raster.get(f + Vector2i(i, j), []):
		if art(nr) != "h" or h.u.weg.has(nr) and (not bau.has(nr) or bau[nr].aus): continue
		var d := _abstand(nr, x); if d < bd: bd = d; bw = nr
	return bw
# Ist das Haus noch heil genug, um hineinzugehen?
func bewohnbar(nr: int) -> bool:
	if bau.has(nr): return not bau[nr].aus and bau[nr].st.size() > bau[nr].max * 0.7
	return stand().get_or_add("t", {}).has(str(nr))
func zerfall(name: String, wo: Transform3D, q: Vector3, stoff: String, wucht: float) -> void:
	zerlege(name, false, func(ts):
		for t in ts.slice(0, 9): var d: Vector3 = wo * t.m - q; d.y = maxf(0.1, d.y); _flieg(t, wo, wo.basis.get_scale().x, stoff, d.normalized() * wucht * randf_range(0.7, 1.3) + Vector3(0, wucht * 0.45, 0), 14.0))
func _abstand(nr: int, q: Vector3) -> float:
	var le = h.lose.ort(nr); if le != null: return maxf(0.0, Vector2(le.x - q.x, le.z - q.z).length() - 0.45)
	var o: Array = W.info.obj[nr]; if absf(float(o[2]) - q.y) > 4.0: return 1e9
	var a: AABB = h.u.modell(o[0]).get_aabb(); var l := (Vector3(q.x - o[1], 0, q.z - o[3])).rotated(Vector3.UP, -o[4]) / float(o[5]); return Vector2(l.x - clampf(l.x, a.position.x, a.end.x), l.z - clampf(l.z, a.position.z, a.end.z)).length() * float(o[5])
func schlage(nr: int, n: float, q: Vector3, wucht: float, vom_held: bool) -> void:
	var name := String(W.info.obj[nr][0]); var hs := art(nr) == "h"; var a: Array = KLEIN.get(name.get_file(), ["holz", 4, false, "", 0]); var e: Array = staerke.get(nr, [0.0, _t]); if _t - e[1] > 300.0: e[0] = 0.0
	e[0] += n; e[1] = _t; staerke[nr] = e; var o: Array = W.info.obj[nr]; var fest: float = clampf(maass(nr).length() * 0.28, 2.0, 5.0) if hs else float(a[1])
	if not hs: _klang(a[0], q, 0.7); h.fx("staub" if a[0] != "holz" else "splitter", q)
	if vom_held and not hs and int(a[4]) > 0 and e[0] == n: _zeuge(o, 0, int(a[4]))
	if hs and vom_held and e[0] == n: _zeuge(o, 1, 40)
	if e[0] >= fest: _brich(nr, q, wucht, vom_held)
func _klang(stoff: String, q: Vector3, l: float) -> void: Ton.bei({"holz": "holzstoss", "stein": "steinschlag", "ton": "klirr", "knochen": "knochen", "stroh": "holzstoss", "sack": "holzstoss", "metall": "klirr"}[stoff], q, l)
func _brich(nr: int, q: Vector3, wucht: float, vom_held: bool) -> void:
	if h.u.weg.has(nr): return
	var o: Array = W.info.obj[nr]; var hs := art(nr) == "h"; var a: Array = KLEIN.get(String(o[0]).get_file(), ["holz", 4, false, "", 0]); var wo := Transform3D(Basis(Vector3.UP, o[4]).scaled(Vector3.ONE * float(o[5])), Vector3(o[1], o[2], o[3])); var la = h.lose.lage(nr); if la != null: wo = la
	staerke.erase(nr); stand().o[str(nr)] = int(S.d.tag); h.u.weg[nr] = true; Boden.neu(wo.origin); Navi.neu(wo.origin)
	if vom_held: S.d["zerstoert"] = int(S.d.get("zerstoert", 0)) + 1
	_klang(a[0], wo.origin, 1.0); if a[0] == "holz": Ton.bei("ast", wo.origin, 0.8)
	h.fx("staub", wo.origin + Vector3(0, 0.4, 0)); if a[0] in ["holz", "stein", "stroh"]: Masse.wirf(h, wo.origin + Vector3(0, 0.4, 0), a[0], wucht * 0.5)
	if vom_held: _beute(String(a[3]), wo.origin)
	zerlege(o[0], false, func(ts):
		_nimm(nr); var z := 0
		for t in ts:
			z += 1; if z > (12 if a[0] == "stein" else 9): break
			var m: Vector3 = wo * t.m; var d := m - q; d.y = maxf(0.1, d.y); _flieg(t, wo, float(o[5]), a[0], d.normalized() * wucht * randf_range(0.7, 1.3) + Vector3(0, wucht * 0.45, 0), 14.0))
# ── Häuser: jedes Stück hängt an seinen Nachbarn ──
# Bauwerk: {ts Stücke, wo Lage, s Größe, st {Stück: Knoten}, na [Nachbarn], c0 [Traglast im heilen Haus], ko {Stück: Hindernis}, warte [Treffer], aus eingestürzt}
func _wo(nr: int) -> Transform3D: var o: Array = W.info.obj[nr]; return Transform3D(Basis(Vector3.UP, o[4]).scaled(Vector3.ONE * float(o[5])), Vector3(o[1], o[2], o[3]))
func _aufbau(nr: int, ts: Array, steht) -> Dictionary:
	# steht: Liste der noch stehenden Stücke oder null für die Reste eines eingestürzten Hauses
	if bau.has(nr): return bau[nr]
	var o: Array = W.info.obj[nr]; var s := float(o[5]); var w := {"ts": ts, "wo": _wo(nr), "s": s, "st": {}, "na": [], "c0": [], "ko": {}, "warte": [], "aus": steht == null}; bau[nr] = w
	var n := Node3D.new(); add_child(n); ruinen[nr] = n; var m: Mesh = h.u.modell(o[0]); var ab := []
	for t in ts:
		var e: Vector3 = Vector3(absf(t.b.x.x), absf(t.b.x.y), absf(t.b.x.z)) * t.hb.x + Vector3(absf(t.b.y.x), absf(t.b.y.y), absf(t.b.y.z)) * t.hb.y + Vector3(absf(t.b.z.x), absf(t.b.z.y), absf(t.b.z.z)) * t.hb.z; ab.append(AABB(t.m - e, e * 2.0).grow(0.13 / s)); w.na.append([])
	for i in ts.size(): for j in range(i + 1, ts.size()): if ab[i].intersects(ab[j]): w.na[i].append(j); w.na[j].append(i)
	for i in ts.size(): w.st[i] = null
	w.c0 = _last(w); w.st.clear(); w["max"] = ts.size(); var gr := 0
	for i in ts.size(): if ts[i].y * s < 0.7: gr += 1
	w["fuss"] = gr
	for i in ts.size():
		if (not _bleibt(ts[i], s)) if steht == null else not steht.has(i): continue
		var k := _knoten(ts[i], w.wo, s); n.add_child(k); w.st[i] = k; _hind_an(w, i)
		if steht != null: _hell(k, m, true)
	if _wohn(o[0]): var di := Masse.dielen(m.get_aabb().size.x * s * 0.36, m.get_aabb().size.z * s * 0.36); di.position = w.wo.origin + Vector3(0, 0.14, 0); di.rotation.y = o[4]; n.add_child(di)
	if steht == null: _schutt(nr, n)
	_bn = true; return w
static func _wohn(n: String) -> bool: return n.contains("haus_") or n.contains("langhaus") or n.contains("taverne") or n.contains("halle")
# solange nichts gebrannt hat, tragen die Stücke die Farben des Hauses
func _hell(k: MeshInstance3D, m: Mesh, an: bool) -> void:
	for i in k.mesh.get_surface_count():
		var x = null; if k.mesh.surface_get_material(i) == Bauwerk.kaputt: k.set_surface_override_material(i, Bauwerk.heil if an else null); continue
		if an: for q in m.get_surface_count(): if _mat2.get(m.surface_get_material(q)) == k.mesh.surface_get_material(i): x = _sauber(m.surface_get_material(q)); break
		k.set_surface_override_material(i, x)
var _mat3 := {}
func _sauber(m: Material) -> Material:
	if not m is BaseMaterial3D: return Bauwerk.heil if m == Bauwerk.fest else m
	if not _mat3.has(m): var d: BaseMaterial3D = m.duplicate(); d.cull_mode = BaseMaterial3D.CULL_DISABLED; _mat3[m] = d
	return _mat3[m]
# Hindernis für stehende Wandstücke am Boden, damit man durch die Bresche, aber nicht durch die Wand kommt
func _hind_an(w: Dictionary, i: int) -> void:
	var t: Dictionary = w.ts[i]; var s: float = w.s; if t.y * s > 1.3 or (t.o - t.y) * s < 0.55 or absf(t.b.y.y) > 0.6: return
	var m: Vector3 = w.wo * t.m; var x: Vector3 = (w.wo.basis * t.b.x).normalized(); var k := [m.x, m.z, maxf(0.15, t.hb.x * s * 0.94), clampf(t.hb.y * s, 0.16, 0.6), atan2(-x.z, x.x), maxf(0.6, t.o * s)]; w.ko[i] = k; W.hindernis(k); _bn = true
func _hind_weg(l: Array) -> void:
	for k in l: for z in W.gitter.values(): z.erase(k)
	if l.size(): _bn = true
# Wie weit muss die Last jedes Stücks wandern, bis sie den Boden erreicht? Senkrecht nach unten zählt wenig, seitwärts viel.
func _last(w: Dictionary) -> Array:
	var c := []; c.resize(w.ts.size()); c.fill(1e6); var l := []; var s: float = w.s
	for i in w.st: if w.ts[i].y * s < 0.7: c[i] = 0.0; l.append(i)
	while l.size():
		var i: int = l.pop_front(); var a: Dictionary = w.ts[i]
		for j in w.na[i]:
			if not w.st.has(j): continue
			var b: Dictionary = w.ts[j]; var d: Vector3 = (b.m - a.m) * s; var k: float = c[i] + Vector2(d.x, d.z).length() + (absf(d.y) * 0.25 if d.y >= 0.0 else -d.y * 1.6)
			if k < c[j] - 0.01: c[j] = k; if not l.has(j): l.append(j)
	return c
# Ein Treffer reißt heraus, was im Umkreis liegt; danach gibt nach, was keine Stütze mehr hat
func _haus_treffer(nr: int, q: Vector3, kraft: float, vom_held: bool) -> void:
	var o: Array = W.info.obj[nr]; if bau.has(nr) and bau[nr].aus: return
	if vom_held and _t > _anz: _anz = _t + 2.5; _zeuge(o, 1 if kraft >= 0.3 else 0, (40 if not bau.has(nr) else 15) if kraft >= 0.3 else 10)
	if bau.has(nr): _reiss(nr, q, kraft, vom_held); return
	var da: bool = _bruch.has(o[0]); staerke[nr] = (staerke.get(nr, []) if staerke.get(nr) is Array else []) + [[q, kraft, vom_held]]; if staerke[nr].size() > 1 and not da: return
	zerlege(o[0], true, func(ts):
		if h.u.weg.has(nr): return
		var l := []; for i in ts.size(): l.append(i)
		_nimm(nr); _aufbau(nr, ts, l); stand().o[str(nr)] = int(S.d.tag); stand().get_or_add("t", {})[str(nr)] = l
		var tr: Array = staerke.get(nr, []); staerke.erase(nr); for x in tr: _reiss(nr, x[0], x[1], x[2]))
func _reiss(nr: int, q: Vector3, kraft: float, vom_held: bool) -> void:
	var w: Dictionary = bau[nr]; if w.aus: return
	if kraft < 0.3 or vom_held and int(S.d.stufe) < HAUSSTUFE: _lockern(nr, w, q, kraft, vom_held); return
	var rb := 1.1 + 2.1 * kraft; var z := 0; var m: Mesh = h.u.modell(W.info.obj[nr][0]); q.y = maxf(q.y, w.wo.origin.y + 0.8)
	for i in w.st.keys():
		var t: Dictionary = w.ts[i]; var x: Vector3 = (w.wo * Transform3D(t.b, t.m)).affine_inverse() * q; var u: Vector3 = (x - x.clamp(-t.hb, t.hb)) * float(w.s); var d := u.length(); if d > rb * 1.8: continue
		if d > rb: _hell(w.st[i], m, false); continue
		var c: Vector3 = w.wo * t.m; var v := c - q; v.y = maxf(0.0, v.y) + 0.5; z += 1; plan.append([nr, i, _t + d * 0.02, v.normalized() * (2.0 + 6.5 * kraft * (1.0 - d / rb))])
	var mi := q; Ton.bei("stein_zerfall", mi, 0.8); h.wetter._an(h.wetter._naechst("s", h.wetter.staub), mi); Masse.wirf(h, q, "stein", 2.0 + 2.0 * kraft); Masse.wirf(h, q, "holz", 2.0 + 2.0 * kraft); w["held"] = vom_held; w["mitte"] = q; w["pruef"] = _t + 0.12
# Leichter Schaden: das getroffene Stück sitzt schief in der Wand, bekommt Ruß ab und fällt nach mehreren Treffern heraus.
# Unter der nötigen Stufe bleiben alle tragenden Teile an ihrem Platz, das Haus stürzt also nie ein.
var _anz := 0.0
var _hinw := -99.0
func _lockern(nr: int, w: Dictionary, q: Vector3, kraft: float, vom_held: bool) -> void:
	var m: Mesh = h.u.modell(W.info.obj[nr][0]); var frei: bool = not vom_held or int(S.d.stufe) >= HAUSSTUFE; var l := []; var we: Dictionary = w.get_or_add("weh", {})
	for i in w.st.keys():
		var t: Dictionary = w.ts[i]; var x: Vector3 = (w.wo * Transform3D(t.b, t.m)).affine_inverse() * q; l.append([((x - x.clamp(-t.hb, t.hb)) * float(w.s)).length(), i])
	l.sort_custom(func(a, b): return a[0] < b[0]); var viele := 1 if kraft < 0.3 else 3 if kraft < 0.5 else 5; var raus := 0
	# was schon lose ist und tragen muss, bleibt: der nächste Hieb trifft daneben
	var wo_ := l.filter(func(e): return float(we.get(e[1], 0.0)) < 4.0); if wo_.is_empty(): wo_ = l
	for e in wo_.slice(0, viele):
		if e[0] > (2.4 if kraft < 0.3 else 3.2): break
		var i: int = e[1]; var t: Dictionary = w.ts[i]; var k: MeshInstance3D = w.st[i]; if k == null: continue
		we[i] = float(we.get(i, 0.0)) + kraft * 10.0; var c: Vector3 = w.wo * t.m; var a := c - (w.wo.origin as Vector3); a.y = 0; a = a.normalized() if a.length() > 0.1 else Vector3.FORWARD
		if kraft >= 0.28: _hell(k, m, false)
		var g := minf(1.0, we[i] / 4.0); k.transform = Transform3D(Basis(Vector3(sin(i * 7.0), 0.4, cos(i * 5.0)).normalized(), 0.055 * g) * (w.wo * Transform3D(t.b, t.m)).basis, c - a * 0.09 * g - Vector3(0, 0.03 * g, 0)); h.fx("staub", q)
		if we[i] >= 4.0 and raus < 2 and (frei or _entbehrlich(w, i)): raus += 1; plan.append([nr, i, _t + 0.03, a * (1.2 + 3.0 * kraft) + Vector3(0, 0.6, 0)])
	Ton.bei("holzstoss" if kraft < 0.3 else "stein_zerfall", q, 0.8); if kraft >= 0.3: h.wetter._an(h.wetter._naechst("s", h.wetter.staub), q)
	if raus > 0: w["held"] = vom_held; w["mitte"] = q; w["sanft"] = not frei; w["pruef"] = _t + 0.15
	if not frei and raus == 0 and w.st.size() < w.max and _t > _hinw: _hinw = _t + 45.0; S.sag("Das Haus hält noch stand. Zum Einsturz bringst du es ab Stufe %d." % HAUSSTUFE)
# Darf dieses Stück heraus, ohne dass etwas anderes nachgibt?
func _entbehrlich(w: Dictionary, i: int) -> bool:
	if w.st.size() - 1 < w.max * 0.72: return false
	for x in plan: if bau.get(x[0]) == w: return false
	var k = w.st[i]; w.st.erase(i); var c := _last(w); var gut := true
	for j in w.st: if c[j] > w.c0[j] * 1.45 + 1.3 and not (w.c0[j] >= 1e6): gut = false; break
	w.st[i] = k; return gut
# Statik: wer keine oder eine viel zu lange Stütze hat, fällt, von unten nach oben und mit kleiner Verzögerung
func _statik(nr: int, w: Dictionary) -> void:
	if w.get("sanft", false): w.sanft = false; stand().get_or_add("t", {})[str(nr)] = w.st.keys(); return
	var c := _last(w); var raus := 0; var fuss := 0; var los := {}; for x in plan: if x[0] == nr: los[x[1]] = true
	for i in w.st.keys():
		if w.ts[i].y * w.s < 0.7: fuss += 1
		var c0: float = w.c0[i]; if los.has(i) or c0 >= 1e6 and w.na[i].any(func(j): return w.st.has(j)): continue
		if c[i] > c0 * 1.45 + 1.3 or c0 >= 1e6: raus += 1; plan.append([nr, i, _t + 0.05 + randf() * 0.30 + w.ts[i].y * w.s * 0.05, Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4))])
	if raus > 0: h.fx("staub", w.mitte + Vector3(0, 1.5, 0)); Ton.bei("knarren", w.mitte, 1.0); w["pruef"] = _t + 0.45
	if w.st.size() < w.max * 0.5 or fuss < w.fuss * 0.5: _einsturz(nr, w)
	else: stand().get_or_add("t", {})[str(nr)] = w.st.keys()
func _einsturz(nr: int, w: Dictionary) -> void:
	w.aus = true; w.erase("pruef"); stand().get_or_add("t", {}).erase(str(nr)); stand().o[str(nr)] = int(S.d.tag); var o: Array = W.info.obj[nr]; var g := maass(nr); var mi: Vector3 = w.wo.origin + Vector3(0, g.y * 0.35, 0); var we = h.wetter; var vom_held: bool = w.get("held", false)
	Ton.bei("explosion1", mi, 0.8); Ton.bei("stein_zerfall", mi, 1.0); h.held.wackel = maxf(h.held.wackel, clampf(1.5 - h.held.position.distance_to(mi) / 30.0, 0.0, 1.2)); for i in 3: we._an(we._naechst("s", we.staub), w.wo * (Vector3([-g.x, g.x, 0.0][i] * 0.3, 0.6, 0.0) / float(w.s)))
	we._an(we._naechst("r", we.rauch), mi); we._an(we._naechst("g", we.glut), mi)
	# wer dicht dran steht, bekommt es ab
	var r := maxf(g.x, g.z) * 0.55 + 0.6
	for x in h.wesen.duplicate(): if x.lebt() and x.position.distance_to(w.wo.origin) < r: x.treffer(90.0, w.wo.origin, vom_held, 1.0)
	for b in h.leute.values(): if b.lebt() and b.position.distance_to(w.wo.origin) < r: b.treffer(60.0, w.wo.origin, vom_held, 1.0)
	if vom_held: S.d["zerstoert"] = int(S.d.get("zerstoert", 0)) + 1; _zeuge(o, 2, 220 if g.length() > 14.0 else 140)
	var los := {}; for x in plan: if x[0] == nr: los[x[1]] = true
	for i in w.st.keys():
		if los.has(i): continue
		var t: Dictionary = w.ts[i]
		if _bleibt(t, w.s): _hell(w.st[i], null, false); continue
		var a: Vector3 = w.wo.basis * Vector3(t.m.x, 0, t.m.z); plan.append([nr, i, _t + 0.05 + randf() * 0.22 + maxf(0.0, g.y - t.o * w.s) * 0.03, -a.normalized() * randf_range(0.2, 1.4)])
	_schutt.call_deferred(nr, ruinen[nr])
# fällige Teile loslassen, höchstens ein paar je Bild
func _nachgeben() -> void:
	var z := 0
	for x in plan.duplicate():
		if x[2] > _t: continue
		plan.erase(x); if not bau.has(x[0]): continue
		var w: Dictionary = bau[x[0]]; var i: int = x[1]; if not w.st.has(i): continue
		var t: Dictionary = w.ts[i]; w.st[i].queue_free(); w.st.erase(i); if w.ko.has(i): _hind_weg([w.ko[i]]); w.ko.erase(i)
		if t.hb.length() * w.s > 0.35: _flieg(t, w.wo, w.s, "stein" if i % 3 == 0 else "holz", x[3], 1e9)
		z += 1; if z > 7: break
	for nr in bau: var w: Dictionary = bau[nr]; if w.has("pruef") and _t > w.pruef: w.erase("pruef"); _statik(nr, w)
	if _bn:
		_bn = false; h.u._kort = Vector3(1e9, 0, 0); for nr in bau: if bau[nr].wo.origin.distance_squared_to(h.held.position) < 14400.0: Boden.neu(bau[nr].wo.origin); Navi.neu(bau[nr].wo.origin)
		for k in Koerper.wach: Boden.um(k.lage().origin)
# untere Mauerreste bleiben stehen: bei jedem Haus dieselben
func _bleibt(t: Dictionary, s: float) -> bool: return t.o * s < 2.3 and (t.o - t.y) * s > 0.5 and t.y * s < 0.8 and absi(hash(Vector3i(t.m * 10.0))) % 10 < 7
func _schutt(nr: int, n: Node3D) -> void:
	var na: String = W.info.obj[nr][0]; var gg := maass(nr); Masse.schutt(n, _wo(nr), gg, ["stein", "stein", "ziegel"] if na.contains("mauer") or na.contains("burg") or na.contains("turm") else ["stein", "lehm", "holz", "stroh"], clampi(int(gg.x * gg.z * 1.6), 60, 220), nr, W.H)
	var s := float(W.info.obj[nr][5]); var r := RandomNumberGenerator.new(); r.seed = nr; var wo := _wo(nr)
	for i in 14:
		# große Brocken zwischen den kleinen
		var p := wo * (Vector3(r.randf_range(-0.42, 0.42) * gg.x, 0, r.randf_range(-0.42, 0.42) * gg.z) / s); var ar: String = ["stein", "stein", "holz", "lehm"][i % 4]; var k := r.randf_range(2.0, 3.4) * (0.55 if ar == "lehm" else 1.0); p.y = W.H(p.x, p.z) + 0.06 * k; var m := MeshInstance3D.new(); m.mesh = Masse.brocken(ar, i % 5); m.position = p; m.rotation = Vector3(r.randf_range(-0.35, 0.35), r.randf() * TAU, r.randf_range(-0.35, 0.35)); m.scale = Vector3.ONE * k * (Vector3(1.6, 1.4, 1.0) if ar == "holz" else Vector3.ONE); m.visibility_range_end = 90.0; n.add_child(m)
	# Qualm und Glut, solange es frisch ist
	if int(stand().o.get(str(nr), -9)) >= int(S.d.tag) - 1:
		var c: CPUParticles3D = h.wetter._wolke(14, 5.0, Color(0.13, 0.12, 0.12, 0.42), 3.6, 0.6, 1.6, 0.5, 20.0, 0.0); h.wetter.remove_child(c); n.add_child(c); c.one_shot = false; c.position = wo.origin + Vector3(0, 0.6, 0); c.emission_sphere_radius = 1.8; c.emitting = true; c.visibility_range_end = 120.0
func _ruine(nr: int) -> void:
	if art(nr) != "h" or ruinen.has(nr): return
	zerlege(W.info.obj[nr][0], true, func(ts):
		if not h.u.weg.has(nr): return
		var l = stand().get_or_add("t", {}).get(str(nr)); if l != null: l = l.map(func(i): return int(i))
		_aufbau(nr, ts, l))

# Explosion: zerbricht Kleines, fällt Bäume und beschädigt Häuser. kraft 1 = ein Meteor
func knall(q: Vector3, r: float, kraft: float, vom_held: bool, haeuser := true) -> void:
	if W.kerker: W.kerker.schlag_an(q, r, kraft * 6.0, r > 1.5, vom_held); return
	Sprengfels.spreng(q, 0.9 if kraft < 0.28 else clampf(r * 0.8, 1.7, 3.2))
	var f := Vector2i(floori(q.x / 8.0), floori(q.z / 8.0)); var n := ceili(r / 8.0) + 1; var klein := 0
	for j in range(-n, n + 1): for i in range(-n, n + 1): for nr in raster.get(f + Vector2i(i, j), []):
		var hs := art(nr) == "h"; if h.u.weg.has(nr) and not (hs and bau.has(nr)): continue
		if (hs and not haeuser) or (not hs and klein > 5) or _abstand(nr, q) > r: continue
		if hs: _haus_treffer(nr, q, kraft, vom_held)
		if not hs: klein += 1; schlage(nr, kraft * 6.0, q, 5.0, vom_held)
	for i in 3:
		var b := _baum_bei(q, r); if b < 0: break
		_hacke(b, kraft * 9.0, q)

# ── Folgen ──
var _ruf := 0.0
func _zeuge(o: Array, stufe: int, wert: int) -> void:
	# nur wer gesehen wird, bekommt Ärger; ein gesprengtes Haus hört jeder
	var p := Vector3(o[1], o[2], o[3]); var weit: float = [16.0, 45.0, 90.0][stufe]; var b = null; var bd := weit
	if stufe == 0: b = h.zeuge(p)
	else: for x in h.leute.values(): if x.lebt() and not x.geist: var d: float = x.position.distance_to(p); if d < bd: bd = d; b = x
	if b == null: return
	S.verbrechen(b.b.z, wert, ["Sachbeschädigung", "Angriff auf das Dorf", "Haus zerstört"][stufe])
	if stufe > 0:
		h._alarm = h.zeit + [0.0, 60.0, 150.0][stufe]; Ton.bei("glocke_dorf", b.position, 1.0); for x in h.leute.values(): if x.lebt() and x.position.distance_to(p) < 50.0: x.angst()
	elif _t > _ruf: _ruf = _t + 9.0; S.sag("%s: »%s«" % [b.b.n, ["He! Das gehört jemandem!", "Lass das stehen!", "Wache! Hier wird randaliert!", "Hast du sie noch alle?"].pick_random()], "boese")
func _beute(was: String, p: Vector3) -> void:
	var g := randf()
	match was:
		"holz": S.nimm("holz", 1)
		"holz2": S.nimm("holz", 3)
		"eisen": S.nimm("eisen", 1)
		"kiste", "fass":
			if g < 0.34: S.gold(randi_range(2, 9))
			elif g < 0.62: S.nimm(["leder", "kohle", "eisen", "sehne"].pick_random(), 1)
			elif g < 0.70: S.nimm("trank", 1); S.sag("In den Trümmern: ein Heiltrank", "fund")
			else: S.nimm("holz", 1)
			if randf() < 0.03: h.setze("huhn", p); S.sag("Darin war ein Huhn. Es wirkt gekränkt.", "fund")
		"korb": if g < 0.5: S.nimm(["fleisch", "fisch", "blume"].pick_random(), 1)
		"vase":
			if g < 0.45: S.gold(randi_range(1, 6))
		"grab": S.ruf(-3); S.sag("Aus der Erde seufzt jemand: »Schon wieder umziehen.«", "boese"); if randf() < 0.35: var w = h.setze("skelett", p + Vector3(1, 0, 1)); w.st = "jagd"; w.zorn = 20.0
		"schnee": S.sag("Der Schneemann hat dir nichts getan.", "boese"); S.ruf(-1)

# ── Bäume ──
func _baum_bei(q: Vector3, r: float) -> int:
	var b := -1; var bd := r
	for j in range(-1, 2): for i in range(-1, 2):
		var f := W._feld(Vector2i(floori(q.x / 8.0) + i, floori(q.z / 8.0) + j)); if f < 0: continue
		for s in range(W.stamm_ab[f], W.stamm_ab[f + 1]):
			if W.stamm[s * 3 + 2] <= 0.0: continue
			var d := Vector2(W.stamm[s * 3] - q.x, W.stamm[s * 3 + 1] - q.z).length() - W.stamm[s * 3 + 2]; if d < bd and _baum_typ(s) != null: bd = d; b = s
	return b
var _typ := {}
# Welche Pflanze steht auf diesem Stamm? [Art, Stelle in ihrer Liste, Zelle]
func _baum_typ(s: int):
	if _typ.has(s): return _typ[s]
	var x := W.stamm[s * 3]; var z := W.stamm[s * 3 + 1]; var k := clampi(int((z + W.HALF) / W.ZELLE), 0, W.NZ - 1) * W.NZ + clampi(int((x + W.HALF) / W.ZELLE), 0, W.NZ - 1); _typ[s] = null
	for t in h.u.zelltyp.get(k, []):
		if not W.info.bewuchs.baum.has(t.name): continue
		var a: Array = t.z[k]
		for i in a[1]: var o: int = t.off + (a[0] + i) * 48; if absf(h.u.bew.decode_float(o + 12) - x) < 0.06 and absf(h.u.bew.decode_float(o + 44) - z) < 0.06: _typ[s] = [t.name, a[0] + i, k]; return _typ[s]
	return null
func _lage(t, i: int) -> Transform3D:
	var o: int = t.off + i * 48; var f := []; for q in 12: f.append(h.u.bew.decode_float(o + q * 4))
	return Transform3D(Basis(Vector3(f[0], f[4], f[8]), Vector3(f[1], f[5], f[9]), Vector3(f[2], f[6], f[10])), Vector3(f[3], f[7], f[11]))
func _hacke(s: int, n: float, von = null) -> void:
	var e: Array = staerke.get(-1 - s, [0.0, _t]); if _t - e[1] > 300.0: e[0] = 0.0
	e[0] += n; e[1] = _t; staerke[-1 - s] = e; var x := W.stamm[s * 3]; var z := W.stamm[s * 3 + 1]; var r := W.stamm[s * 3 + 2]; var p := Vector3(x, W.H(x, z) + 1.0, z); var v: Vector3 = (p - (von if von != null else h.held.position)); v.y = 0; v = v.normalized() if v.length() > 0.05 else Vector3.FORWARD
	Ton.bei("holzstoss", p, 1.0); h.fx("splitter", p - v * (r + 0.05)); h.held.wackel = maxf(h.held.wackel, 0.2)
	if e[0] < clampf(r * 12.0, 3.0, 7.0): return
	staerke.erase(-1 - s); var ty: Array = _typ[s]; var t = h.u.typen[ty[0]]; var la := _lage(t, ty[1]); stand().b[str(s)] = [ty[0], ty[1], int(S.d.tag)]; _baum_weg(s, ty[0], ty[1], int(S.d.tag)); Boden.neu(p)
	var a: AABB = t.mesh.get_aabb(); var m := MeshInstance3D.new(); m.mesh = t.mesh; m.transform = la; add_child(m); S.nimm("holz", clampi(roundi(r * 9.0), 2, 5)); Ton.bei("knarren", p, 1.0); Ton.bei("ast", p, 1.0)
	fallend.append({"n": m, "la": la, "ax": Vector3.UP.cross(v).normalized(), "v": v, "w": 0.0, "g": 0.35, "h": a.end.y * la.basis.get_scale().y, "t": 0.0, "da": false})
func _baum_zeig(name: String, i: int, la: Transform3D, z: int) -> void:
	# im geladenen Feld und in der Fernansicht ein- oder ausblenden
	var t = h.u.typen[name]; if h.u.zellen.has(z) and h.u.zellen[z].has(name): h.u.zellen[z][name].multimesh.set_instance_transform(i - t.z[z][0], la)
	h.u.fernbaum(_lage(t, i).origin if la.basis.x != Vector3.ZERO else _vorher.origin, la)
var _vorher: Transform3D
func _baum_weg(s: int, name: String, i: int, tag: int) -> void:
	if baumweg.has(s) or not h.u.typen.has(name): return
	var t = h.u.typen[name]; var la := _lage(t, i); if absf(la.origin.x - W.stamm[s * 3]) > 0.1: return
	var tx = _baum_typ(s); if tx == null: return
	var ty: Array = tx
	_vorher = la; var r := W.stamm[s * 3 + 2]; W.stamm[s * 3 + 2] = -9.0; var o: int = t.off + i * 48; for q in 12: if q % 4 != 3: h.u.bew.encode_float(o + q * 4, 0.0)
	_baum_zeig(name, i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), la.origin), ty[2])
	if _stumpf == null: _stumpfbau()
	var m := MeshInstance3D.new(); m.mesh = _stumpf; m.position = Vector3(la.origin.x, W.H(la.origin.x, la.origin.z) - 0.15, la.origin.z); m.scale = Vector3(r * 1.15, clampf(r * 1.6, 0.45, 0.9), r * 1.15); m.rotation.y = i; m.visibility_range_end = 90.0; m.set_surface_override_material(0, _rinde(t)); add_child(m); baumweg[s] = [name, i, la, ty[2], m, r]; h.u._kort = Vector3(1e9, 0, 0)
func _baum_heil(s: int) -> void:
	var b: Array = baumweg[s]; baumweg.erase(s); W.stamm[s * 3 + 2] = b[5]; var t = h.u.typen[b[0]]; var o: int = t.off + b[1] * 48; var l: Transform3D = b[2]; var f := [l.basis.x.x, l.basis.y.x, l.basis.z.x, l.origin.x, l.basis.x.y, l.basis.y.y, l.basis.z.y, l.origin.y, l.basis.x.z, l.basis.y.z, l.basis.z.z, l.origin.z]
	for q in 12: h.u.bew.encode_float(o + q * 4, f[q])
	_vorher = l; _baum_zeig(b[0], b[1], l, b[3]); b[4].queue_free()
var _rinden := {}
func _rinde(t) -> Material:
	if not _rinden.has(t.name):
		var m := StandardMaterial3D.new(); m.roughness = 1.0; m.vertex_color_use_as_albedo = true
		for x in t.mats: if x.get_shader_parameter("laub") == 0.0: m.albedo_texture = x.get_shader_parameter("bild"); break
		_rinden[t.name] = m
	return _rinden[t.name]
func _stumpfbau() -> void:
	# Mantel in Rinde, oben eine helle, schräg gehackte Schnittfläche mit Jahresringen
	var st := SurfaceTool.new(); var am := ArrayMesh.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14; var ob := []
	for i in n + 1: var a := TAU * (i % n) / n; ob.append(Vector3(cos(a), 1.0 + 0.16 * cos(a) + 0.07 * sin(a * 5.0), sin(a)))
	for i in n:
		var a: Vector3 = ob[i]; var b: Vector3 = ob[i + 1]; var c := Vector3(a.x * 1.35, 0, a.z * 1.35); var d := Vector3(b.x * 1.35, 0, b.z * 1.35)
		for e in [[c, i, 1.0], [a, i, 0.6], [b, i + 1, 0.6], [c, i, 1.0], [b, i + 1, 0.6], [d, i + 1, 1.0]]: st.set_color(Color.WHITE); st.set_normal(Vector3(e[0].x, 0.2, e[0].z).normalized()); st.set_uv(Vector2(float(e[1]) / n, e[2])); st.add_vertex(e[0])
	st.commit(am); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n: for e in [Vector3(0, 1.0, 0), ob[i + 1], ob[i]]: st.set_normal(Vector3.UP); st.set_uv(Vector2(e.x, e.z) * 0.5 + Vector2(0.5, 0.5)); st.add_vertex(e)
	st.commit(am); var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64: for x in 64: var r := Vector2(x - 31.5, y - 31.5).length() / 32.0; var w := 0.82 + 0.13 * sin(r * 46.0 + sin(atan2(y - 31.5, x - 31.5) * 3.0)); im.set_pixel(x, y, Color(0.70, 0.53, 0.34) * w if r < 0.90 else Color(0.30, 0.21, 0.14))
	im.generate_mipmaps(); var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im); m.roughness = 0.9; am.surface_set_material(1, m); _stumpf = am
func _sturz(f: Dictionary, dt: float) -> bool:
	f.t += dt
	if not f.da:
		# umkippender Stab: Drehbeschleunigung = 1,5 g / Länge * sin(Winkel)
		f.w += (1.5 * 9.81 / maxf(4.0, f.h) * sin(f.g * 0.5 + 0.06) + 0.05) * dt; f.g += f.w * dt; var g: float = f.g - 0.35; var sp: Vector3 = f.la.origin + Vector3(f.v.x, 0, f.v.z) * f.h * 0.75; var hang := atan2(W.H(sp.x, sp.z) - f.la.origin.y, f.h * 0.75); var ende := PI / 2.0 - 0.07 - hang
		if g >= ende:
			g = ende; f.da = true; f.t = 0.0; var o: Vector3 = f.la.origin; Ton.bei("fall_schwer", sp, 1.0); Ton.bei("ast", sp, 1.0); h.held.wackel = maxf(h.held.wackel, clampf(0.9 - h.held.position.distance_to(sp) / 26.0, 0.0, 0.7))
			for i in 4: var q: Vector3 = o + f.v * f.h * (0.25 + i * 0.22); q.y = W.H(q.x, q.z); h.fx("staub", q); knall_klein(q, 1.3); h.lose.stoss(q, 1.6, 420.0)
			for w in h.wesen.duplicate(): if w.lebt() and _unter(w.position, o, f): w.treffer(70.0, o, true, 1.0)
			for b in h.leute.values(): if b.lebt() and _unter(b.position, o, f): b.treffer(40.0, o, true, 1.0)
			if _unter(h.held.position, o, f): h.held.schaden(20.0 * S.max_hp() / 130.0, o, "")
		f.n.transform = Transform3D(Basis(f.ax, g) * f.la.basis, f.la.origin + Vector3(0, 0.35 * sin(g), 0)); return false
	# liegt kurz, versinkt dann im Gras
	if f.t > 16.0: f.n.position.y -= dt * 0.5; if f.t > 21.0: f.n.queue_free(); return true
	return false
func _unter(p: Vector3, o: Vector3, f: Dictionary) -> bool: var d := p - o; d.y = 0; var l: float = d.dot(f.v); return l > 0.5 and l < f.h * 0.9 and (d - f.v * l).length() < 1.3
func knall_klein(q: Vector3, r: float) -> void:
	var f := Vector2i(floori(q.x / 8.0), floori(q.z / 8.0)); for j in range(-1, 2): for i in range(-1, 2): for nr in raster.get(f + Vector2i(i, j), []): if not h.u.weg.has(nr) and art(nr) == "o" and _abstand(nr, q) < r: schlage(nr, 3.0, q, 2.5, false)

# Ein schweres Stück schlägt auf: Staub, und wer darunter steht, wird getroffen
func _erschlage(e: Dictionary) -> void:
	var p: Vector3 = e.n.position; var m: float = e.k.masse; h.fx("staub", p); if m < 60.0: return
	knall_klein(p, 0.9); if h.lose: h.lose.stoss(p, 1.2, 160.0)
	for w in h.wesen.duplicate(): if w.lebt() and w.position.distance_to(p) < 1.5: w.treffer(clampf(m * 0.15, 15.0, 70.0), p, true, 0.8)
	for b in h.leute.values(): if b.lebt() and b.position.distance_to(p) < 1.5: b.treffer(clampf(m * 0.1, 10.0, 45.0), p, true, 0.8)
	if h.held.position.distance_to(p) < 1.4: h.held.schaden(10.0 * S.max_hp() / 130.0, p, "")

# ── Takt ──
func schritt(dt: float) -> void:
	_t += dt; _fertig(); _nachgeben()
	for f in fallend.duplicate(): if _sturz(f, dt): fallend.erase(f)
	truemmer(dt)
	# Rolle und Sprint durch Zerbrechliches
	if h.held.st == "rolle":
		var p: Vector3 = h.held.position; var f := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
		for j in range(-1, 2): for i in range(-1, 2): for nr in raster.get(f + Vector2i(i, j), []): if not h.u.weg.has(nr) and art(nr) == "o" and KLEIN[String(W.info.obj[nr][0]).get_file()][2] and _abstand(nr, p) < 0.75: schlage(nr, 9.0, p, 3.0, true)
	_pruef -= dt; if _pruef < 0.0: _pruef = 5.0; if int(S.d.tag) != int(get_meta("tag", -1)): set_meta("tag", int(S.d.tag)); _neuer_tag()
func truemmer(dt: float) -> void:
	if W.kerker: _t += dt; _fertig()
	for e in stuecke.duplicate():
		e.t += dt
		if e.k:
			e.k.schau(dt); if e.k.stoss > 2.5 and e.t > 0.15 and randf() < 0.35: _klang(e.laut, e.n.position, clampf(e.k.stoss * 0.08, 0.1, 0.5))
			if e.k.stoss > 3.0 and e.leg > 1e8 and not e.has("schlug") and e.t > 0.1: e["schlug"] = true; _erschlage(e)
			var la: Transform3D = e.k.lage(); e.n.transform = la * Transform3D(Basis.from_scale(Vector3.ONE * e.s), Vector3.ZERO)
			if la.origin.y < W.H(la.origin.x, la.origin.z) - 4.0: stuecke.erase(e); _los(e); continue
			if e.k.ruht and e.t > 0.6 or e.t > 10.0: e.k.frei(); e.k = null
		elif e.t > e.leg: e.n.position.y -= dt * 0.25; if e.t > e.leg + 4.0: stuecke.erase(e); _los(e)
		if e.leg > 1e8 and e.n.position.distance_squared_to(h.held.position) > 14400.0: stuecke.erase(e); _los(e)
