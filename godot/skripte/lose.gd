class_name Lose
extends Node
# Lose Gegenstände der Welt: Fässer, Kisten, Körbe, Vasen und Säcke lassen sich schieben, umstoßen und zerstreuen.
# Solange niemand sie berührt, sind sie gewöhnliche Hindernisse und kosten nichts.
#              Stoff, Dichte (leer/voll), Schwerpunkt über der Mitte (Anteil der halben Höhe), rund
const ART := {"barrel_a": ["holz", 150.0, -0.12, true], "barrel_a_empty_01": ["holz", 60.0, 0.0, true], "crate_a": ["holz", 130.0, -0.10, false], "basket_celt_a": ["stroh", 60.0, -0.20, true],
	"vase": ["ton", 260.0, 0.05, true], "sack_1": ["sack", 380.0, -0.25, false], "food_sack": ["sack", 380.0, -0.25, false], "hay_small": ["stroh", 60.0, 0.0, false], "produce_bin_a": ["holz", 170.0, -0.2, false]}
const SCHUB := 520.0        # Newton: so stark schiebt der Held
var h
var alle := []               # {n: Knoten, ab: Ausgangslage, k: Hindernis, art, r, hb, mi, ko: Körper oder null}
var nah := []
var _t := 0.0
var _alt := Vector3.ZERO

func _init(haupt) -> void:
	h = haupt
	# Knoten gibt es nur in Sichtweite (umwelt.gd), deshalb zählt hier die Objektnummer
	for nr in W.info.obj.size():
		var o: Array = W.info.obj[nr]; var n := String(o[0]).get_file(); if not ART.has(n): continue
		var a: AABB = h.u.modell(o[0]).get_aabb(); var hb: Vector3 = a.size * 0.5 * float(o[5]); if hb.length() > 1.3: continue
		var ab := Transform3D(Basis(Vector3.UP, o[4]).scaled(Vector3.ONE * float(o[5])), Vector3(o[1], o[2], o[3])); var m := ab * a.get_center(); var hin = null
		for k in W.gitter.get(Vector2i(floori(m.x / 8.0), floori(m.z / 8.0)), []): if Vector2(k[0] - m.x, k[1] - m.z).length() < 0.35 and maxf(k[2], k[3]) < 1.0: hin = k; break
		var e := {"nr": nr, "ab": ab, "k": hin, "art": ART[n], "hb": hb, "r": minf(maxf(hb.x, hb.z), 0.75), "mi": a.get_center(), "ko": null, "weg": false}; alle.append(e); _nr[nr] = e
var _nr := {}
# zerstört oder wieder da
func fort(nr: int, weg: bool) -> void:
	if not _nr.has(nr): return
	var e: Dictionary = _nr[nr]; if e.ko: e.ko.frei(); e.ko = null
	e.weg = weg; nah.erase(e)
func ort(nr: int): return _nr[nr].ko.lage().origin if _nr.has(nr) and _nr[nr].ko else null
func lage(nr: int): 
	if not _nr.has(nr) or _nr[nr].ko == null: return null
	return _lage(_nr[nr])
func _lage(e: Dictionary) -> Transform3D: var sk: Vector3 = e.ab.basis.get_scale(); return e.ko.lage() * Transform3D(Basis.from_scale(sk), -(e.mi * sk))
func _raus(e: Dictionary) -> void:
	if e.k == null: return
	for g in W.gitter.values(): g.erase(e.k)
func _wach(e: Dictionary) -> Koerper:
	if e.ko: return e.ko
	_raus(e); var a: Array = e.art; Boden.neu(e.ab.origin); var k := Koerper.new(e.hb * Vector3(0.95, 1.0, 0.95), a[0], Transform3D(e.ab.basis.orthonormalized(), e.ab * e.mi + Vector3(0, 0.02, 0)), Vector3.ZERO, Vector3.ZERO, Vector3(0, a[2] * e.hb.y, 0), a[1], a[3]); e.ko = k; return k
func _heim(e: Dictionary) -> void:
	var n = h.u.knoten.get(e.nr); if n: n.transform = e.ab
	e.ko.frei(); e.ko = null
	if e.k: W.hindernis(e.k)
func leeren() -> void: for e in alle: if e.ko: _heim(e)

# Stoß aus einem Schlag, Zauber oder einer Explosion
func stoss(q: Vector3, r: float, kraft: float, richtung := Vector3.ZERO) -> bool:
	var traf := false
	for e in alle:
		if e.weg: continue
		var m: Vector3 = e.ko.lage().origin if e.ko else e.ab.origin; if m.distance_squared_to(q) > (r + e.r) * (r + e.r): continue
		var d := m - q; d.y = 0; d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
		if richtung != Vector3.ZERO:
			if d.dot(richtung) < 0.2 and m.distance_to(q) > 1.0: continue
			d = (d * 0.4 + richtung * 0.6).normalized()
		var k := _wach(e); var ab := 1.0 - 0.6 * clampf(m.distance_to(q) / (r + e.r), 0.0, 1.0)
		k.impuls((d + Vector3(0, 0.35, 0)) * minf(kraft * ab, k.masse * 6.0), k.lage().origin + Vector3(0, e.hb.y * 0.6, 0) - d * e.r * 0.5); traf = true
		if not nah.has(e): nah.append(e)
	return traf

func schritt(dt: float) -> void:
	var p: Vector3 = h.held.position; var v := (p - _alt) / maxf(dt, 0.001); v.y = 0; if v.length() > 14.0: v = Vector3.ZERO
	_alt = p; _t -= dt
	if _t <= 0.0:
		_t = 0.35; nah.clear()
		for e in alle:
			if e.weg: continue
			var d: float = (e.ko.lage().origin if e.ko else e.ab.origin).distance_squared_to(p)
			if d < 324.0: nah.append(e)
			elif d > 8100.0 and e.ko: _heim(e)
	var soll: Vector3 = Vector3(sin(h.held.yaw), 0, cos(h.held.yaw)) if h.held.tempo > 0.4 and h.held.st in ["frei", "hieb", "rolle"] else Vector3.ZERO
	for e in nah:
		var m: Vector3 = e.ko.lage().origin if e.ko else e.ab.origin; var d := m - p; d.y = 0; var l := d.length(); var r: float = e.r + 0.42
		if l < r and l > 0.01 and absf(m.y - p.y) < 1.6 and h.held.st != "tod":
			var n := d / l; var druck := soll.dot(n)
			if druck > 0.25:
				# Auf Hüfthöhe schieben: hohe, schmale Dinge kippen, schwere rutschen langsam
				var k := _wach(e); var rel: float = maxf(0.0, minf(h.held.tempo, 3.6) * druck - k.tempo().dot(n)); if rel > 0.0: k.impuls(n * minf(SCHUB * druck * dt, rel * k.masse), Vector3(m.x, minf(m.y + e.hb.y * 0.5, p.y + 0.95), m.z) - n * e.r * 0.8)
			if e.ko and e.get("eng", 0.0) <= 0.0:
				var p0 := p; h.held.position = W.geh(p, -n * minf(r - l, 0.10), 0.38); p = h.held.position; _alt = p
				# Zwischen Ding und Wand eingeklemmt: das Ding gibt nach und lässt den Helden kurz durch
				if druck > -0.2 and (p - p0).length() < 0.02 and r - l > 0.05: e["klemm"] = e.get("klemm", 0.0) + dt; if e.klemm > 0.35: e["eng"] = 1.2; e["klemm"] = 0.0
		if e.get("eng", 0.0) > 0.0: e.eng -= dt
		if e.ko and not e.ko.ruht:
			var k: Koerper = e.ko
			# Ruhende Nachbarn wecken, sobald etwas auf sie zurutscht; den Zusammenstoß rechnet Jolt
			for f in nah: if f.ko == null and f.ab.origin.distance_squared_to(m) < pow(e.r + f.r + 0.25, 2.0): _wach(f)
			k.schau(dt); if k.stoss > 1.6: Ton.spiel("klapper_holz", clampf(k.stoss * 0.10, 0.1, 0.6))
			var n = h.u.knoten.get(e.nr); if n: n.transform = _lage(e)
