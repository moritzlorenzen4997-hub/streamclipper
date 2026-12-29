class_name Efk extends RefCounted
# Zaubereffekte aus Effekseer. Je Effekt ein kleiner Vorrat an Sendern, reihum benutzt; fehlt die Erweiterung oder steht
# die Grafik auf „Niedrig“, bleiben einfach die eigenen Effekte allein.
const N := {"feuer": ["fire02", 3], "saeule": ["fire03", 1], "licht": ["holy01", 2], "eis": ["ice01", 3], "eisdorn": ["ice03", 1], "schatten": ["lightning01", 3], "blitz": ["lightning02", 3], "erde": ["wind01", 3]}
static var sender := {}
static var _nr := {}
static var _haupt
static func lade(h) -> void:
	_haupt = h; sender = {}; _nr = {}
	if not ClassDB.class_exists("EffekseerEmitter3D"): return
	for k in N:
		var r = load("res://assets/efk/ef_%s.efkefc" % N[k][0]); if r == null: continue
		var l := []; for i in N[k][1]: var e = ClassDB.instantiate("EffekseerEmitter3D"); e.effect = r; e.autoplay = false; h.add_child(e); l.append(e)
		sender[k] = l; _nr[k] = 0
static func spiel(k: String, p: Vector3, gr := 1.0, farbe := Color.WHITE, tempo := 1.0, yaw := 0.0) -> void:
	if not sender.has(k) or _haupt.u.qual < 1 or p.distance_to(_haupt.held.position) > 45.0: return
	var l: Array = sender[k]; _nr[k] = (_nr[k] + 1) % l.size(); var e = l[_nr[k]]; e.stop(); e.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * gr), p); e.color = farbe; e.speed = tempo; e.play()
static func halt(k: String) -> void: for e in sender.get(k, []): e.stop()
static func vorfuehren(p: Vector3) -> void: for k in sender: spiel(k, p)
static func raeumen() -> void: for l in sender.values(): for e in l: e.stop()
