class_name Koerper
# Kleiner starrer Körper (Quader) für Bruchstücke, Waffen, Kisten und Fässer.
# Eckkontakte mit Impulsen, Coulomb-Reibung, Rückprall, Schwerpunkt außerhalb der Mitte, Ruhezustand.
# Schnelle Körper laufen in Teilschritten von höchstens der halben kleinsten Kante (CCD), damit sie durch keine dünne Wand rutschen.
const G := 9.81
# Stoff: Dichte kg/m³ (Hohlkörper schon verrechnet), Haft/Gleitreibung, Rückprall
const STOFFE := {"holz": [320.0, 0.55, 0.22], "metall": [2600.0, 0.50, 0.30], "stein": [2300.0, 0.72, 0.08], "knochen": [900.0, 0.66, 0.34], "sack": [650.0, 0.85, 0.02], "ton": [900.0, 0.50, 0.12], "stroh": [70.0, 0.90, 0.05]}
var p: Vector3               # Schwerpunkt in der Welt
var q := Quaternion.IDENTITY
var v := Vector3.ZERO
var w := Vector3.ZERO
var hb := Vector3.ONE        # halbe Kanten
var sp := Vector3.ZERO       # Schwerpunkt, von der Mitte des Quaders aus (körperfest)
var masse := 10.0
var reib := 0.5
var prall := 0.2
var ruht := false
var ruhe := 0.0
var rund := false            # Fass: rollt um die Längsachse (y)
var stoss := 0.0             # stärkster Aufprall im letzten Schritt (m/s), für Klang und Staub
var _ii := Vector3.ONE       # Kehrwerte der Hauptträgheit

func stell(halb: Vector3, stoff: String, schwerpunkt := Vector3.ZERO) -> void:
	hb = halb.max(Vector3.ONE * 0.01); sp = schwerpunkt; var s: Array = STOFFE[stoff]; masse = clampf(8.0 * hb.x * hb.y * hb.z * float(s[0]), 0.15, 900.0); reib = s[1]; prall = s[2]
	var a := hb * hb * 4.0; var i := Vector3(a.y + a.z, a.x + a.z, a.x + a.y) / 12.0 * masse + Vector3(sp.y * sp.y + sp.z * sp.z, sp.x * sp.x + sp.z * sp.z, sp.x * sp.x + sp.y * sp.y) * masse; _ii = Vector3(1.0 / i.x, 1.0 / i.y, 1.0 / i.z)
func mitte() -> Vector3: return p - q * sp
func wecke() -> void: ruht = false; ruhe = 0.0
func impuls(j: Vector3, ort: Vector3) -> void: wecke(); v += j / masse; w += _dreh((ort - p).cross(j))
func _dreh(m: Vector3) -> Vector3: var l := q.inverse() * m; return q * Vector3(l.x * _ii.x, l.y * _ii.y, l.z * _ii.z)

func schritt(dt: float) -> void:
	if ruht: return
	stoss = 0.0; var kl := minf(hb.x, minf(hb.y, hb.z)); var n := clampi(maxi(ceili(dt / 0.012), ceili(v.length() * dt / maxf(0.03, kl))), 1, 8); var h := dt / n
	for i in n: _teil(h)
	if v.length_squared() < 0.012 and w.length_squared() < 0.05: ruhe += dt; ruht = ruhe > 0.35
	else: ruhe = 0.0
func _teil(h: float) -> void:
	v.y -= G * h; var alt := p; p += v * h; var l := w.length(); if l > 0.001: q = (Quaternion(w / l, l * h) * q).normalized()
	# Wände
	var b := Basis(q); var weit := minf(0.6, maxf(absf(b.x.x) * hb.x + absf(b.y.x) * hb.y + absf(b.z.x) * hb.z, absf(b.x.z) * hb.x + absf(b.y.z) * hb.y + absf(b.z.z) * hb.z)); var s := W.schieb(p, weit * 0.8); var d := s - p; d.y = 0.0
	if d.length_squared() > 1e-7:
		var wn := d.normalized(); p.x = s.x; p.z = s.z; if p.distance_to(alt) > 1.0: p = Vector3(alt.x, p.y, alt.z)
		var vn := v.dot(wn); if vn < 0.0: v -= wn * vn * (1.0 + prall); w += _dreh((-wn * weit).cross(-(v - wn * v.dot(wn)) * masse * reib * 0.15)); stoss = maxf(stoss, -vn)
	# Boden: Ebene unter dem Körper, dagegen alle acht Ecken
	var g := W.H(p.x, p.z); var c := q * -sp; if p.y + c.y - hb.length() > g + 0.1: return
	var nr := Vector3.UP if W.kerker else W.nrm(p.x, p.z); var e := g * nr.y + p.x * nr.x + p.z * nr.z; var tief := 0.0; var k := []; var soll := []
	var ax := b.x * hb.x; var ay := b.y * hb.y; var az := b.z * hb.z
	for i in 8:
		var r := c + (ax if i & 1 else -ax) + (ay if i & 2 else -ay) + (az if i & 4 else -az); var pen := e - (p + r).dot(nr)
		if pen > -0.004: var v0: float = (v + w.cross(r)).dot(nr); k.append(r); soll.append(-v0 * prall if v0 < -0.7 else 0.0); stoss = maxf(stoss, -v0); tief = maxf(tief, pen)
	if k.is_empty(): return
	for runde in 3:
		for i in k.size():
			var r: Vector3 = k[i]; var vp: Vector3 = v + w.cross(r); var vn := vp.dot(nr); if vn >= soll[i]: continue
			var rn: Vector3 = r.cross(nr); var jn: float = (soll[i] - vn) / (1.0 / masse + _dreh(rn).cross(r).dot(nr)); v += nr * jn / masse; w += _dreh(rn * jn)
			var vt: Vector3 = v + w.cross(r); vt -= nr * vt.dot(nr); var tl := vt.length(); if tl < 0.002: continue
			var tn := vt / tl; var rt: Vector3 = r.cross(tn); var jt := minf(tl / (1.0 / masse + _dreh(rt).cross(r).dot(tn)), reib * jn); v -= tn * jt / masse; w -= _dreh(rt * jt)
	if tief > 0.002: p += nr * (tief - 0.002) * 0.7
	w *= exp(-h * (1.6 if not rund else 0.5)); v *= exp(-h * 0.25)
