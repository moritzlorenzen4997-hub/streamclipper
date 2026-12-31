class_name Fahnen extends Node3D
# Fahnenleinen: Seil und Tücher sind Punkte mit Verlet-Bewegung, vom Wind geschoben und von Längen gehalten.
# Auf „Hoch“ werden die zwei nächsten Leinen gerechnet, alle anderen wiegt der Shader.
const NAH := 46.0; const REIHEN := 3
const FARBEN := {"F": [Color(0.42, 0.62, 0.90), Color(0.96, 0.96, 0.93), Color(0.90, 0.30, 0.24), Color(0.40, 0.72, 0.46), Color(0.97, 0.80, 0.30)], "E": [Color(0.86, 0.32, 0.25), Color(0.96, 0.88, 0.66), Color(0.38, 0.56, 0.36)], "B": [Color(0.95, 0.60, 0.72), Color(0.98, 0.92, 0.80), Color(0.72, 0.56, 0.86), Color(0.97, 0.80, 0.42)], "D": [Color(0.40, 0.36, 0.46), Color(0.58, 0.52, 0.50), Color(0.48, 0.24, 0.30)], "S": [Color(0.90, 0.46, 0.22), Color(0.72, 0.70, 0.68), Color(0.36, 0.44, 0.54)]}
var u; var leinen := []; var stoff: ShaderMaterial; var _takt := 0.0; var _nah := []
class Leine:
	var mi: MeshInstance3D; var ruhe := 1.0; var alt := 0.0166; var m: Vector3; var p: PackedVector3Array; var q: PackedVector3Array; var p0: PackedVector3Array; var paare: PackedInt32Array; var weiten: PackedFloat32Array; var n := 0; var seil := 0; var zeit := 0.0; var wach := false; var netz: ArrayMesh; var halt := []
func _init(umw) -> void: u = umw
func _ready() -> void:
	stoff = ShaderMaterial.new(); stoff.shader = load("res://shader/fahne.gdshader"); pass
	for f in W.info.get("fahnen", []): _neu(Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]), f[6])
func _neu(a: Vector3, b: Vector3, tal: String) -> void:
	var l := Leine.new(); var lang := a.distance_to(b); l.n = clampi(int((lang - 2.2) / 1.05), 3, 26); l.seil = l.n * 2 + 2; l.m = (a + b) * 0.5
	for i in l.seil: var t := 0.0 if i == 0 else 1.0 if i == l.seil - 1 else (1.1 + (i - 1.0) * (lang - 2.2) / (l.seil - 3)) / lang; l.p.append(a.lerp(b, t) - Vector3(0, sin(t * PI) * lang * 0.035, 0) - l.m)
	for i in l.n: for r in range(1, REIHEN): for s in 2: l.p.append(l.p[i * 2 + 1 + s] - Vector3(0, 0.27 * r, 0))
	l.q = l.p.duplicate(); l.p0 = l.p.duplicate(); var bind := func(x: int, y: int, k: float) -> void: l.paare.append(x); l.paare.append(y); l.weiten.append(l.p[x].distance_to(l.p[y]) * k)
	for i in l.seil - 1: bind.call(i, i + 1, 1.0)
	for i in l.n:
		for r in range(1, REIHEN):
			for s in 2: bind.call(_nr(l, i, r - 1, s), _nr(l, i, r, s), 1.0)
			bind.call(_nr(l, i, r, 0), _nr(l, i, r, 1), 1.0); bind.call(_nr(l, i, r - 1, 0), _nr(l, i, r, 1), 1.0)
	var ar := []; ar.resize(Mesh.ARRAY_MAX); var fa := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var pal: Array = FARBEN.get(tal, FARBEN.F)
	for i in l.seil: for s in 2: fa.append(Color(0.42, 0.34, 0.26)); uv.append(Vector2.ZERO)
	for i in l.seil - 1: ix.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	for i in l.n:
		var b0 := l.seil * 2 + i * REIHEN * 2; var c: Color = pal[i % pal.size()]
		for r in REIHEN: for s in 2: fa.append(c * (0.94 + 0.06 * (i % 3))); uv.append(Vector2(s, float(r) / (REIHEN - 1)))
		for r in REIHEN - 1: var o := b0 + r * 2; ix.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
	ar[Mesh.ARRAY_VERTEX] = _ecken(l); ar[Mesh.ARRAY_COLOR] = fa; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_INDEX] = ix
	l.netz = ArrayMesh.new(); l.netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE); l.netz.custom_aabb = AABB(Vector3.ONE * -lang * 0.5 - Vector3.ONE, Vector3.ONE * (lang + 2.0))
	l.mi = MeshInstance3D.new(); l.mi.mesh = l.netz; l.mi.material_override = stoff; l.mi.position = l.m; l.mi.visibility_range_end = 190.0; l.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(l.mi); leinen.append(l)
# Stürzt ein Haus ein, fallen auch die Leinen, die daran hingen
func haus(o: Vector3, r: float, weg: bool) -> void:
	for l in leinen: for e in [l.p0[0], l.p0[l.seil - 1]]: var q: Vector3 = l.m + e; if Vector2(q.x - o.x, q.z - o.z).length() < r: l.mi.visible = not weg
func _nr(l: Leine, i: int, r: int, s: int) -> int: return i * 2 + 1 + s if r == 0 else l.seil + i * (REIHEN - 1) * 2 + (r - 1) * 2 + s
func _ecken(l: Leine) -> PackedVector3Array:
	var v := PackedVector3Array(); for i in l.seil: v.append(l.p[i] + Vector3(0, 0.016, 0)); v.append(l.p[i] - Vector3(0, 0.016, 0))
	for i in l.n: for r in REIHEN: for s in 2: v.append(l.p[_nr(l, i, r, s)])
	return v
var _weg := []
func schritt(dt: float, ort: Vector3, wind: float) -> void:
	_takt -= dt
	if _takt < 0.0:
		_takt = 0.6; var alt := _nah; _nah = []; for l in leinen: if l.m.distance_to(ort) < NAH: _nah.append(l)
		_nah.sort_custom(func(x, y): return x.m.distance_squared_to(ort) < y.m.distance_squared_to(ort)); _nah = _nah.slice(0, [0, 0, 2][u.qual])
		for l in alt: if not l in _nah: _weg.append(l)
		for l in _nah: _weg.erase(l)
	# Übergang zwischen gerechnetem Stoff und Wiegen im Shader läuft weich über eine Sekunde
	for l in _nah:
		if l.ruhe > 0.0: l.ruhe = maxf(0.0, l.ruhe - dt); l.mi.set_instance_shader_parameter("ruhe", l.ruhe)
		_rechne(l, wind, dt)
	for l in _weg.duplicate():
		l.ruhe = minf(1.0, l.ruhe + dt); l.mi.set_instance_shader_parameter("ruhe", l.ruhe)
		for i in l.p.size(): l.p[i] = l.p[i].lerp(l.p0[i], minf(1.0, dt * 4.0))
		if l.ruhe >= 1.0: l.p = l.p0.duplicate(); l.q = l.p0.duplicate(); _weg.erase(l)
		l.netz.surface_update_vertex_region(0, 0, _ecken(l).to_byte_array())
func _rechne(l: Leine, wind: float, dt: float) -> void:
	# Schwung auf die neue Bildlänge umrechnen, sonst zuckt der Stoff bei schwankender Bildrate
	dt = clampf(dt, 0.008, 0.034); var sw := 0.965 * dt / l.alt; l.alt = dt; var t := Time.get_ticks_msec() * 0.001; var p := l.p; var q := l.q; var n := p.size(); var fall := Vector3(0, -9.8, 0) * dt * dt
	var boe := 0.55 + 0.45 * sin(t * 0.7 + l.m.x) * sin(t * 1.3 + l.m.z * 0.3)
	for i in range(1, n):
		if i == l.seil - 1: continue
		var a := p[i]; var stark := (0.35 if i < l.seil else 1.0) * wind * boe * (0.7 + 0.5 * sin(t * 5.0 + a.x * 1.9 + a.z * 1.4 + a.y))
		p[i] = a + (a - q[i]) * sw + fall + Vector3(1.0, 0.16 * sin(t * 3.1 + i), 0.4) * stark * 4.2 * dt * dt; q[i] = a
	# das Seil zuerst und öfter, abwechselnd von beiden Enden, damit es nicht durchhängt wie Gummi
	var m := l.seil - 1
	for runde in 14:
		for k0 in m:
			var k := k0 if runde % 2 == 0 else m - 1 - k0; var d := p[k + 1] - p[k]; var e := d.length(); if e < l.weiten[k]: continue
			var c := d * ((e - l.weiten[k]) / e)
			if k == 0: p[1] -= c
			elif k == m - 1: p[k] += c
			else: p[k] += c * 0.5; p[k + 1] -= c * 0.5
	for runde in 2:
		for k in range(m, l.weiten.size()):
			var i := l.paare[k * 2]; var j := l.paare[k * 2 + 1]; var d := p[j] - p[i]; var e := d.length(); if e < 0.0001: continue
			var c := d * ((e - l.weiten[k]) / e); var fi := i == 0 or i == l.seil - 1; var fj := j == 0 or j == l.seil - 1
			if j >= l.seil and i < l.seil: p[j] -= c
			elif fi and not fj: p[j] -= c
			elif fj and not fi: p[i] += c
			elif not fi: p[i] += c * 0.5; p[j] -= c * 0.5
	l.p = p; l.q = q; l.netz.surface_update_vertex_region(0, 0, _ecken(l).to_byte_array())
