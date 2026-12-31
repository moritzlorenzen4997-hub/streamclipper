class_name Vorbei
# Schlossgeister: gleiten in Burgen, Grüften und alten Dungeons aus der Wand, schweben vorbei und verschwinden in der nächsten.
# Sie tun nichts. Manche grüßen, manche ziehen zu mehreren, einer nimmt den Weg durch den Helden.
const DUNGEON := ["krypta", "beinhaus", "grab", "thron", "eisgruft", "keller", "verlies", "bibliothek", "bad", "kathedrale"]
const SPUK := ["burg", "kaserne", "gruft", "turm", "kapelle", "ruine"]     # verlassen: hier spukt es ständig
const SCHLOSS := ["burg", "kaserne"]                                         # bewohnt: hin und wieder ein Geist, der höflich bleibt
const WER := ["m_priester", "f_7", "m_alter", "k_4", "f_3", "m_adel", "m_hauptmann", "f_5"]
const SAETZE := ["Abend.", "Nicht hinsehen, ich bin nicht zurechtgemacht.", "Verzeihung, ging hier nicht früher eine Tür ab?", "Vierhundert Jahre, und immer noch zieht es.", "Hast du meinen Kopf gesehen? Ach, da.", "Der Westflügel ist jetzt oben.", "Ich bin spät dran. Seit dem Krieg.", "Schöner Umhang. So einen trug ich beim Sterben.", "Pst. Die Rüstung hört zu.", "Sag dem Koch, die Suppe war es."]
var h
var zug := []                # {n, a, b, seit, t, d, hoch, l, sagt, durch}
var pause := 9.0
func _init(haupt) -> void: h = haupt
var _im = null
# Wie oft? 1 = Spukschloss oder Gruft, 0.3 = bewohntes Schloss, 0 = nie
func dicht() -> float:
	var k = h.kerker; if k == null: return 0.0
	if not k is Innen: return 1.0 if k.id in DUNGEON else 0.0
	if k.typ == "burgkeller": return 1.0
	if k.tot: return 1.0 if k.typ in SPUK or k.typ.begins_with("burg") else 0.0
	return 0.3 if k.typ in SCHLOSS or k.typ.begins_with("burg") else 0.0
func schritt(dt: float) -> void:
	zug = zug.filter(func(g): return is_instance_valid(g.n))
	for g in zug.duplicate(): _zieh(g, dt)
	var di := dicht(); if h.kerker != _im: _im = h.kerker; if di > 0.0: pause = randf_range(4.0, 9.0) if di >= 1.0 else randf_range(12.0, 60.0)
	if not zug.is_empty() or di <= 0.0 or not h.ruhig: return
	pause -= dt; if pause > 0.0: return
	pause = randf_range(14.0, 34.0) / di if ruf() else 2.0
# Weg suchen: vor dem Helden quer durch den Raum, von Wand zu Wand
func ruf() -> bool:
	var p: Vector3 = h.held.position; var k = h.kerker; var y: float = k.boden(p.x, p.z); var vor := Vector3(sin(h.held.kyaw + PI), 0, cos(h.held.kyaw + PI)); var spuk := dicht() >= 1.0; var durch := spuk and randf() < 0.14
	for v in 14:
		var m := p + (Vector3.ZERO if durch else vor.rotated(Vector3.UP, randf_range(-0.3, 0.3)) * randf_range(3.0, 7.5)); m.y = y + 1.0; if k.wand(m): continue
		var q := vor.cross(Vector3.UP).rotated(Vector3.UP, randf_range(-0.45, 0.45)) * (1.0 if randf() < 0.5 else -1.0); var weit := 25 if v < 9 else 42; var a := _bis(m, -q, weit); var b := _bis(m, q, weit); if a < 0.0 or b < 0.0 or a + b < 2.6: continue
		var n := 1 if not spuk else 3 if randf() < 0.14 else 2 if randf() < 0.18 else 1; var gang := randf_range(1.5, 2.3)
		for i in n: _neu(m - q * (a + 1.3), m + q * (b + 1.3), i * 1.25, gang, i == 0, durch)
		Ton.bei("fluester" if randf() < 0.6 else "ghost", m, 0.5); return true
	return false
func _bis(m: Vector3, r: Vector3, weit: int) -> float:
	for i in weit: if h.kerker.wand(m + r * (i * 0.3)): return i * 0.3
	return -1.0
func _neu(a: Vector3, b: Vector3, spaet: float, gang: float, erster: bool, durch: bool) -> void:
	var f: Figur = Figur.neu("menschen/" + WER[randi() % WER.size()]); f.geist(Color(0.52, 0.76, 1.0)); h.kerker.add_child(f); f.spiel("steh"); f.geist_a(0.0); var l: Node3D = h.u.leuchtpunkt(Color(0.45, 0.7, 1.0, 0.5), 1.5); l.position.y = 1.1; f.add_child(l)
	zug.append({"n": f, "a": a - h.kerker.global_position, "b": b - h.kerker.global_position, "t": -spaet, "d": clampf(a.distance_to(b) / gang, 1.5, 9.0), "hoch": randf_range(-0.55, 0.25), "bo": randf_range(-1.0, 1.0) if not durch else 0.0, "l": l, "sagt": erster and randf() < 0.45, "durch": durch, "ph": randf() * TAU}); f.position = a - h.kerker.global_position; f.visible = false
func _zieh(g: Dictionary, dt: float) -> void:
	var f: Figur = g.n; g.t += dt; if g.t < 0.0: return
	var e: float = g.t / g.d; if e >= 1.0: f.queue_free(); zug.erase(g); return
	f.visible = true; var r: Vector3 = g.b - g.a; var q := Vector3(-r.z, 0, r.x).normalized(); var p: Vector3 = g.a.lerp(g.b, e) + q * sin(e * PI) * g.bo; p.y = g.a.y - 0.45 + g.hoch * 0.6 + sin(g.t * 1.7 + g.ph) * 0.13; f.position = p
	var lr: Vector3 = r.normalized() + q * cos(e * PI) * PI * g.bo / maxf(1.0, r.length()); var hd: Vector3 = h.held.position - f.global_position; var nah := hd.length(); var ziel := atan2(lr.x, lr.z)
	# im Vorbeischweben zum Helden hinsehen
	if nah < 4.5 and not g.durch: ziel = lerp_angle(ziel, atan2(hd.x, hd.z), 0.55 * smoothstep(4.5, 2.0, nah))
	f.rotation = Vector3(0.30 + 0.05 * sin(g.t * 1.3), ziel if g.t < dt * 2.0 else lerp_angle(f.rotation.y, ziel, minf(1.0, dt * 4.0)), 0.06 * sin(g.t * 1.1 + g.ph)); f.geist_a(0.85 * minf(smoothstep(0.0, 0.12, e), smoothstep(1.0, 0.88, e))); f.schritt(dt)
	if g.sagt and nah < 5.0: g.sagt = false; h.ui.ruf(f, SAETZE[randi() % SAETZE.size()])
	if g.durch and nah < 0.9: g.durch = false; h.fx("seele", h.held.position + Vector3(0, 1.2, 0)); h.held.wackel = maxf(h.held.wackel, 0.25); Ton.spiel("fluester", 0.8); S.sag("Er ging mitten durch dich hindurch. Es war sehr kalt und ein wenig unhöflich.")
