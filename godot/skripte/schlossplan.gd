class_name Schlossplan extends RefCounted
# Grundrisse der Schlösser: Erdgeschoss mit Sälen, Obergeschoss mit Gemächern, Keller mit Weinlager, Kerker und Geheimgang.
# Rechnet nur auf einem Raumbau (rb); Maße in Metern, x quer, z tief, Süden (+z) ist vorn.

# Farbiger Putz über Holzsockel; jedes Schloss würfelt seinen eigenen Farbkreis
static func _putz(rb: Raumbau, x0: float, z0: float, x1: float, z1: float, ton: float, satt := 0.42, hell := 0.62) -> void:
	var f := Color.from_hsv(fposmod(ton + rb.farbkreis, 1.0), satt * 0.62, hell)
	if rb.verfall: f = f.lerp(Color(0.42, 0.42, 0.42), 0.65) * 0.8
	rb.bunt.append([Rect2(x0, z0, x1 - x0, z1 - z0), f])
static func _reihe(rb: Raumbau, s: Dictionary, name: String, stellen: Array) -> void:
	for u in stellen: rb.an(s, name, float(u))
# Festtafel mit zwölf Stühlen
static func _tafel(rb: Raumbau, x: float, z: float, quer: bool) -> void:
	if rb.verfall:
		rb.mitte("festtafel", x, z, PI / 2 if quer else 0.0, true); return
	rb.tisch("festtafel", x, z, quer, "stuhl", true)
# Gitterreihe längs z (achse "z") oder x mit fester Lage; gibt Kollision und belegte Fläche dazu
static func gitter(rb: Raumbau, achse: String, lage: float, von: float, bis: float) -> void:
	var l := bis - von; var n := maxi(1, roundi(l / 3.0)); var g := l / n / 3.0
	for i in n:
		var m := von + (i + 0.5) * l / n
		if achse == "x": rb.leg("gitter", Vector3(m, 0, lage - 0.05), 0.0, 0, g)
		else: rb.leg("gitter", Vector3(lage - 0.05, 0, m), PI / 2, 0, g)
	var c := (von + bis) * 0.5
	if achse == "x": rb.boxen.append([c, lage, l * 0.5, 0.08, 1.0, 0.0]); rb.belegt.append(Rect2(von, lage - 0.12, l, 0.24))
	else: rb.boxen.append([lage, c, 0.08, l * 0.5, 1.0, 0.0]); rb.belegt.append(Rect2(lage - 0.12, von, 0.24, l))

# ── Erdgeschoss ──
static func unten(rb: Raumbau) -> void:
	rb.mass(44.0, 46.0, 7.0); rb._saal(Moebel.QUADER, Color(0.80, 0.75, 0.69), Moebel.PLATTEN); rb.dach = "balken"; rb.huelle()
	rb.trenn("z", -9.0, -23.0, 23.0, [-15.0, 0.0, 14.0], 1.8); rb.trenn("z", 9.0, -23.0, 23.0, [-18.5, -11.0, -2.5, 8.0, 17.0], 1.8)
	rb.trenn("x", -7.0, -22.0, -9.12, [-15.0], 1.8); rb.trenn("x", 3.0, 9.12, 22.0, [15.0], 1.8); rb.trenn("x", -8.0, 9.12, 22.0, []); rb.trenn("x", -14.5, 9.12, 22.0, [])
	rb.haustuer(0.0)
	for u in [3.0, 7.5, 12.0, 16.5, 21.0, 25.5, 35.0, 43.5]: rb.fenster_an(3, u, 1.5, 2.4, 5.6)
	for u in [4.0, 11.5, 21.6, 29.0, 33.0, 37.5, 42.5]: rb.fenster_an(1, u, 1.5 if u > 24.0 else 1.0, 2.4, 5.6 if u > 24.0 else 4.2)
	for u in [16.2, 27.8]: rb.fenster_an(0, u, 1.4, 2.6, 5.8)
	for u in [5.0, 9.0, 17.0, 27.0, 36.0, 40.0]: rb.fenster_an(2, u, 1.5, 2.4, 5.6)
	rb.farbkreis = [0.0, 0.5, 0.12, 0.92, 0.55][rb.r.randi() % 5]
	_putz(rb, -22, -7, -9, 23, 0.50, 0.34, 0.66); _putz(rb, -22, -23, -9, -7, 0.36, 0.44, 0.44); _putz(rb, 9, 3, 22, 23, 0.02, 0.52, 0.56)
	_thronsaal(rb); _ballsaal(rb); _bibliothek(rb); _festsaal(rb); _kueche(rb); _treppen(rb); _wachstube(rb)
	rb.schutt(-9, -10, 9, 20)
	if rb.verfall: rb.schutt(-21, -5, -10, 22); rb.plaetze = [{"p": Vector3(0, 0, -16.4), "yaw": 0.0, "art": "geist"}]
static func _thronsaal(rb: Raumbau) -> void:
	var a := rb._zimmer(-8.88, -23.0, 8.88, 23.0)
	rb.mitte("thron", 0, -21.0, 0.0, true); rb.frei_.append(Rect2(-1.4, -20.4, 2.8, 3.0)); rb.dinge.append({"p": Vector3(0, 0, -20.2), "was": "thron", "txt": "Auf den Thron setzen", "r": 0.4}); rb.plaetze.append({"p": Vector3(0, 0.62, -21.05), "yaw": 0.0, "art": "herr"})
	for k in 5: rb.teppich(0, -16.6 + k * 7.0, "grossteppich")
	rb.frei_.append(Rect2(-2.0, -20.0, 4.0, 43.0))
	for s in [-1.0, 1.0]:
		for z in [-17.0, -10.5, -5.2, 5.2, 10.5, 17.6]: rb.mitte("hochsaeule", s * 5.2, z, 0.0, true)
		rb.mitte("kerzenstaender", s * 1.9, -21.2, 0.0, true); rb.mitte("kerzenstaender", s * 3.4, -21.6, 0.0, true)
		rb.an(a.n, "grossbanner", 8.88 + s * 3.0); rb.an(a.n, "ruestung", 8.88 + s * 7.4)
		rb.plaetze.append({"p": Vector3(s * 2.8, 0, -18.8), "yaw": 0.0, "art": "wache"}); rb.plaetze.append({"p": Vector3(s * 3.0, 0, 20.6), "yaw": PI - s * 0.7, "art": "wache"})
		var w: Dictionary = a.w if s < 0 else a.o
		for u in ([3.4, 13.0, 19.0, 28.0, 33.0, 42.0] if s < 0 else [2.0, 8.4, 16.4, 25.0, 35.6, 43.4]): rb.an(w, "grossbanner", u)
		for u in ([1.6, 11.2, 20.8, 26.0, 30.4, 40.0] if s < 0 else [6.4, 10.0, 18.6, 27.2, 33.6, 42.0]): rb.an(w, "fackel", u)
		for u in ([4.8, 17.6, 29.4, 40.6] if s < 0 else [15.4, 24.0, 26.6, 44.6]): rb.an(w, "ruestung", u)
	rb.herdfeuer(a.w, "prunkkamin", 15.6)
	for u in [12.0, 32.0]: rb.an(a.w, "bank", u)
	for u in [23.0, 36.6]: rb.an(a.o, "bank", u)
	rb.kram(a.s, "truhe", 2.4); rb.an(a.s, "blumentopf", 6.0); rb.an(a.s, "blumentopf", 11.8); rb.an(a.s, "gobelin", 3.2); rb.an(a.s, "gobelin", 14.6)
	for z in [-13.5, 0.0, 13.0]: rb.leg("grossluester", Vector3(0, 6.6, z))
	rb.plaetze.append({"p": Vector3(-3.0, 0, 6.0), "yaw": 1.2, "art": "steh"}); rb.plaetze.append({"p": Vector3(3.4, 0, -8.0), "yaw": 3.4, "art": "steh"}); rb.plaetze.append({"p": Vector3(-1.6, 0, -15.6), "yaw": PI, "art": "steh"})
static func _ballsaal(rb: Raumbau) -> void:
	var a := rb.zimmer(-22.0, -6.88, -9.12, 23.0); rb.tanz = Vector3(-15.5, 0, 7.6)
	rb.teppich(-15.5, 7.6, "parkett"); rb.frei_.append(Rect2(-20.0, -0.6, 9.0, 16.4))
	for z in [1.6, 13.4]: rb.leg("grossluester", Vector3(-15.5, 6.6, z))
	# Kapelle an der Südwand
	rb.mitte("harfe", -18.6, 20.6, PI - 0.4, true); rb.mitte("trommel", -12.6, 21.0, PI, true); rb.an(a.s, "instrument", 6.4)
	for q in [[-18.0, 21.4, -0.4], [-15.4, 20.6, 0.0], [-12.6, 21.9, 0.2]]: rb.mitte_ohne("hocker", Vector2(q[0], q[1] + 0.2), PI); rb.plaetze.append({"p": Vector3(q[0], 0.46, q[1]), "yaw": PI + q[2], "art": "musik"})
	rb.an(a.w, "buffet", 19.6); rb.an(a.w, "spiegel", 3.4); rb.an(a.w, "diwan", 8.0); rb.an(a.w, "diwan", 14.0); rb.an(a.o, "diwan", 11.8); rb.an(a.o, "diwan", 17.0); rb.an(a.o, "spiegel", 24.0); rb.an(a.n, "diwan", 10.6); rb.an(a.n, "gobelin", 3.0); rb.an(a.o, "gobelin", 13.6); rb.an(a.o, "grossbanner", 26.0); rb.an(a.o, "grossbanner", 3.4)
	for u in [1.4, 5.6, 11.0, 17.0, 23.6]: rb.an(a.w, "blumentopf", u)
	for u in [10.0, 15.0, 25.6]: rb.an(a.o, "blumentopf", u)
	for u in [5.8, 11.0, 26.4]: rb.an(a.w, "wandkerze", u)
	for u in [9.4, 18.0, 28.6]: rb.an(a.o, "fackel", u)
	for q in [[-20.6, -5.2], [-10.6, 19.6], [-20.8, 17.6]]: rb.mitte("kerzenstaender", q[0], q[1])
	for q in [[-20.4, 3.0, 1.2], [-10.8, 6.6, -1.6], [-20.2, 10.2, 1.6], [-10.6, 16.0, -1.9], [-17.8, -4.4, 0.4], [-19.8, 14.6, 2.2]]: rb.plaetze.append({"p": Vector3(q[0], 0, q[1]), "yaw": q[2], "art": "ballgast"})
static func _bibliothek(rb: Raumbau) -> void:
	var a := rb.zimmer(-22.0, -23.0, -9.12, -7.12)
	rb.geheimfach(3, 43.0); rb.herdfeuer(a.w, "prunkkamin", 8.0)
	for u in [0.8, 2.2, 3.6, 9.4, 10.8, 12.0]: rb.buecher(a.n, u)
	for u in [1.0, 2.4, 3.8, 5.2, 11.0, 12.4, 14.4]: rb.an(a.o, "buchregal", u)
	for u in [1.6, 3.0, 9.6, 11.2]: rb.an(a.s, "buchregal", u)
	rb.mitte("schreibtisch", -15.6, -20.2, 0.0, true); rb.mitte_ohne("sessel", Vector2(-15.6, -21.9), 0.0); rb.plaetze.append({"p": Vector3(-15.6, 0.46, -21.5), "yaw": 0.0, "art": "lesen"}); rb.tischort = Vector3(-15.6, 0, -20.2)
	rb.teppich(-15.6, -13.6, "grossteppich", PI / 2); rb.teppich(-15.6, -20.4, "grossteppich", PI / 2); rb.mitte("schachtisch", -17.6, -14.8, 0.0, true); rb.mitte_ohne("sessel", Vector2(-19.0, -14.8), PI / 2); rb.mitte_ohne("sessel", Vector2(-16.2, -14.8), -PI / 2); rb.plaetze.append({"p": Vector3(-18.6, 0.46, -14.8), "yaw": PI / 2, "art": "sitz"}); rb.plaetze.append({"p": Vector3(-16.6, 0.46, -14.8), "yaw": -PI / 2, "art": "sitz"})
	rb.mitte("globus", -12.0, -19.0, 0.0); rb.mitte("lesepult", -12.4, -10.4, -0.6); rb.mitte("kerzenstaender", -18.6, -19.6); rb.an(a.w, "bild", 11.0); rb.leg("grossluester", Vector3(-15.5, 6.6, -15.0), 0.4)
	rb.lesen(rb.tischort + Vector3(0.10, 0.81, 0.10), "Gästeliste lesen"); rb.an(a.w, "sessel", 13.4)
static func _festsaal(rb: Raumbau) -> void:
	var a := rb.zimmer(9.12, 3.12, 22.0, 23.0); rb.teppich(15.4, 13.0, "grossteppich"); _tafel(rb, 15.4, 9.6, true); _tafel(rb, 15.4, 16.6, true)
	rb.herdfeuer(a.o, "prunkkamin", 9.8)
	for z in [8.4, 17.0]: rb.leg("grossluester", Vector3(15.4, 6.6, z))
	rb.an(a.s, "gobelin", 9.0); rb.an(a.s, "gobelin", 3.4); rb.an(a.n, "gobelin", 2.6); rb.an(a.n, "grossbanner", 11.0); rb.an(a.o, "grossbanner", 6.4); rb.an(a.o, "grossbanner", 13.4); rb.an(a.w, "grossbanner", 9.4)
	rb.an(a.o, "buffet", 16.6); rb.kram(a.s, "schrank", 11.6); rb.kram(a.s, "kommode", 6.2); rb.an(a.n, "faesser", 1.6); rb.an(a.w, "ruestung", 8.4); rb.an(a.w, "ruestung", 11.0)
	for u in [2.4, 7.4, 17.0]: rb.an(a.w, "fackel", u)
	for u in [2.6, 4.4, 14.6]: rb.an(a.o, "fackel", u)
	rb.an(a.w, "blumentopf", 18.8); rb.an(a.n, "geweih", 7.8); rb.an(a.o, "sessel", 3.2)
static func _kueche(rb: Raumbau) -> void:
	var a := rb._zimmer(9.12, -7.88, 22.0, 2.88)
	for u in [3.0, 7.4]: rb.herdfeuer(a.o, "herd", u)
	rb.mitte("kuechentisch", 14.8, -3.4, PI / 2, true); rb.plaetze.append({"p": Vector3(13.7, 0, -3.4), "yaw": PI / 2, "art": "kueche"}); rb.plaetze.append({"p": Vector3(16.0, 0, -2.7), "yaw": -PI / 2, "art": "kueche"})
	rb.plaetze.append({"p": Vector3(19.6, 0, -4.9), "yaw": PI / 2, "art": "kueche"})
	rb.mitte("kuechentisch", 17.6, 0.6, 0.0, true); rb.mitte("sack", 11.0, -5.6, 0.7); rb.mitte("sack", 11.9, -6.0, 1.9); rb.mitte("fass", 10.6, -4.6, 0.2); rb.mitte("korb", 12.4, -0.2, 0.5); rb.mitte("kistenstapel", 20.6, 0.6, -0.4)
	for x in [13.6, 17.4]: rb.leg("schinken", Vector3(x, 3.6, -5.6))
	rb.an(a.n, "warenregal", 1.8); rb.an(a.n, "pfannen", 4.4); rb.an(a.n, "wandbord", 6.4); rb.an(a.n, "wandbord", 8.4); rb.kram(a.n, "regal", 10.8); rb.an(a.n, "krugreihe", 6.0); rb.an(a.n, "wasserfass", 7.8); rb.an(a.n, "korb", 4.0)
	rb.an(a.s, "faesser", 1.4); rb.an(a.s, "sack", 3.0); rb.an(a.s, "sack", 3.9); rb.an(a.s, "kraeuter", 2.6); rb.an(a.s, "kistenstapel", 9.2); rb.an(a.s, "brennholz", 11.6); rb.an(a.o, "eimer", 5.2); rb.an(a.o, "besen", 9.8); rb.an(a.w, "waschzuber", 8.2); rb.an(a.w, "krugreihe", 2.0); rb.an(a.w, "wandkerze", 9.2); rb.an(a.s, "wandkerze", 8.0)
	for x in [12.4, 16.8, 20.0]: rb.leg("haengelaterne", Vector3(x, 2.9, -1.0))
static func _treppen(rb: Raumbau) -> void:
	var a := rb._zimmer(9.12, -14.38, 22.0, -8.12)
	rb.an(a.o, "steintreppe", 1.6, 0.8); rb._oben(rb.stuecke[-1])
	rb.mitte("luke", 18.6, -9.6, -PI / 2, true); rb.dinge.append({"p": Vector3(17.0, 0, -9.6), "was": "keller", "txt": "In den Keller hinuntersteigen", "r": 0.6}); rb.frei_.append(Rect2(15.4, -10.8, 2.4, 2.4))
	rb.an(a.n, "fackel", 3.0); rb.an(a.n, "fackel", 8.0); rb.an(a.s, "fackel", 4.4); rb.an(a.n, "bild", 5.4); rb.kram(a.s, "kommode", 2.6); rb.an(a.s, "fass", 5.4); rb.an(a.n, "ruestung", 1.0); rb.an(a.n, "ruestung", 6.6); rb.an(a.o, "sack", 4.6)
static func _wachstube(rb: Raumbau) -> void:
	var a := rb._zimmer(9.12, -23.0, 22.0, -14.62)
	gitter(rb, "x", -19.5, 16.0, 22.0); gitter(rb, "z", 16.0, -23.0, -19.5)
	rb.mitte("strohbett", 21.0, -22.0, 0.0, true); rb.an(a.o, "ketten", 1.0); rb.mitte("eimer", 16.9, -22.4, 0.0, true); rb.dinge.append({"p": Vector3(18.6, 0, -19.4), "was": "zelle", "txt": "Durch das Gitter sprechen", "r": 0.5}); rb.plaetze.append({"p": Vector3(18.6, 0, -20.5), "yaw": 0.0, "art": "gefangen"})
	rb.extra.append(["dinge/skeleton_propped", Transform3D(Basis(Vector3.UP, 0.0), Vector3(17.6, 0, -22.5))])
	for u in [1.6, 4.2]: rb.an(a.n, "waffenstaender", u)
	for u in [2.6, 5.4]: rb.an(a.n, "schildwand", u)
	for u in [2.0, 7.6, 10.4]: rb.an(a.s, "waffenstaender" if u < 8 else "ruestung", u)
	rb.an(a.s, "schluesselbrett", 5.2); rb.tisch("tisch", 12.6, -18.6, false); rb.kram(a.w, "truhe", 1.4); rb.kram(a.s, "kiste", 11.8); rb.an(a.w, "fackel", 2.6); rb.an(a.s, "fackel", 9.0); rb.an(a.o, "fackel", 6.4); rb.an(a.n, "fackel", 6.4); rb.an(a.o, "schildwand", 5.2)
	rb.plaetze.append({"p": Vector3(14.6, 0, -16.6), "yaw": -2.2, "art": "wache"})

# ── Obergeschoss: Gemächer am langen Flur ──
static func oben(rb: Raumbau) -> void:
	rb.mass(30.0, 22.0, 3.7); rb._saal(Moebel.QUADER, Color(0.84, 0.79, 0.73), Moebel.DIELEN); rb.bf = Color(0.80, 0.75, 0.69); rb.dach = "balken"; rb.huelle()
	rb.trenn("x", -1.4, -15.0, 15.0, [-9.5, 0.5, 10.5], 1.4); rb.trenn("x", 1.4, -15.0, 15.0, [-11.0, -3.5, 3.5, 11.0], 1.4)
	for x in [-4.0, 5.0]: rb.trenn("z", x, -11.0, -1.52, [])
	for x in [-7.0, 0.0, 7.0]: rb.trenn("z", x, 1.52, 11.0, [])
	for u in [3.0, 8.4, 13.4, 17.6, 22.2, 27.4]: rb.fenster_an(0, u, 1.1, 0.95, 2.7)
	for u in [3.4, 11.4, 17.0, 24.0, 28.0]: rb.fenster_an(2, u, 1.1, 0.95, 2.6)
	for u in [3.0, 17.6]: rb.fenster_an(1, u, 1.0, 0.95, 2.6); rb.fenster_an(3, u, 1.0, 0.95, 2.6)
	var g := rb._zimmer(-15.0, -1.28, 15.0, 1.28)
	for k in 4: rb.teppich(-10.4 + k * 7.0, 0.0, "laeufer", PI / 2)
	for u in [2.4, 9.6, 17.6, 23.0]: rb.an(g.n, "wandkerze", u)
	for u in [7.6, 14.8, 21.8, 28.6]: rb.an(g.s, "wandkerze", u)
	for u in [3.6, 11.6, 19.8, 28.0]: rb.an(g.n, "bild", u)
	for u in [6.2, 16.4]: rb.an(g.s, "bild", u)
	rb.an(g.w, "ruestung", 1.28); rb.an(g.o, "blumentopf", 0.6); rb.an(g.o, "blumentopf", 2.0)
	rb.farbkreis = [0.0, 0.5, 0.12, 0.92, 0.55][rb.r.randi() % 5]
	for q in [[-15.0, -11.0, -4.0, -1.4, 0.98, 0.42, 0.62], [-4.0, -11.0, 5.0, -1.4, 0.38, 0.38, 0.48], [5.0, -11.0, 15.0, -1.4, 0.58, 0.32, 0.66], [-15.0, 1.4, -7.0, 11.0, 0.12, 0.40, 0.70], [-7.0, 1.4, 0.0, 11.0, 0.52, 0.28, 0.74], [-15.0, -1.4, 15.0, 1.4, 0.08, 0.30, 0.66]]: _putz(rb, q[0], q[1], q[2], q[3], q[4], q[5], q[6])
	# Schlafgemach der Herrschaft
	var a := rb.zimmer(-15.0, -11.0, -4.12, -1.52); rb.bett(a.n, "himmelbett", 5.4); rb.herdfeuer(a.w, "prunkkamin", 5.0); rb.teppich(-8.6, -5.6, "grossteppich", PI / 2); rb.kram(a.n, "kommode", 8.9); rb.kram(a.o, "schrank", 1.4); rb.an(a.o, "spiegel", 3.4); rb.an(a.o, "schminktisch", 5.6); rb.kram(a.s, "truhe", 9.6); rb.an(a.s, "diwan", 2.6); rb.mitte("kleider", -6.6, -8.2, 0.4); rb.an(a.o, "wandteppich", 7.6); rb.leuchter(-9.6, -5.6); rb.an(a.n, "beistelltisch", 3.4); rb.an(a.n, "beistelltisch", 7.4)
	# Arbeitszimmer
	var b := rb.zimmer(-3.88, -11.0, 4.88, -1.52); rb.mitte("schreibtisch", 0.4, -8.0, 0.0, true); rb.mitte_ohne("sessel", Vector2(0.4, -9.8), 0.0); rb.plaetze.append({"p": Vector3(0.4, 0.46, -9.3), "yaw": 0.0, "art": "lesen"}); rb.tischort = Vector3(0.4, 0, -8.0); rb.lesen(rb.tischort + Vector3(0.10, 0.81, 0.10), "Brief der Herrschaft lesen", "offenbuch")
	rb.buecher(b.w, 1.2); rb.an(b.w, "buchregal", 2.6); rb.an(b.w, "buchregal", 4.0); rb.buecher(b.o, 1.2); rb.an(b.o, "buchregal", 2.6); rb.herdfeuer(b.o, "kamin", 5.2); rb.mitte("globus", -2.6, -3.0); rb.teppich(0.4, -6.6, "grossteppich", PI / 2); rb.leuchter(0.4, -5.6); rb.kram(b.s, "truhe", 7.4); rb.an(b.w, "schildwand", 6.4); rb.an(b.s, "sessel", 1.4)
	# Salon mit Staffelei, Harfe und Schach
	var c := rb.zimmer(5.12, -11.0, 15.0, -1.52); rb.herdfeuer(c.o, "prunkkamin", 5.0); rb.mitte("staffelei", 7.0, -8.8, 0.6, true); rb.mitte("harfe", 13.2, -9.4, -0.6, true); rb.an(c.w, "diwan", 5.0); rb.mitte("schachtisch", 10.6, -4.4, 0.0); rb.teppich(10.0, -6.4, "grossteppich"); rb.leuchter(10.0, -6.0); rb.an(c.n, "blumentopf", 0.8); rb.an(c.s, "blumentopf", 8.8); rb.kram(c.s, "kommode", 1.4); rb.plaetze.append({"p": Vector3(7.8, 0, -7.8), "yaw": -2.6, "art": "steh"}); rb.an(c.s, "instrument", 7.4)
	# Zwei Gästezimmer, Kinderzimmer und Bad
	var d := rb.zimmer(-15.0, 1.52, -7.12, 11.0); rb.bett(d.s, "bett", 1.6); rb.bett(d.s, "bett", 6.2); rb.kram(d.w, "schrank", 2.0); rb.kram(d.o, "truhe", 7.0); rb.an(d.o, "schminktisch", 3.0); rb.teppich(-11.0, 6.4, "fellteppich"); rb.mitte("kleider", -9.4, 5.6, 1.0); rb.an(d.w, "wandkerze", 5.0); rb.an(d.o, "bild", 5.0); rb.geheimfach(3, 4.2)
	var e := rb.zimmer(-6.88, 1.52, -0.12, 11.0); rb.bett(e.s, "bett", 1.2); rb.an(e.s, "wiege", 4.8); rb.mitte("schaukelpferd", -4.8, 6.0, 0.7); rb.mitte("spielzeug", -2.6, 6.8, 0.3); rb.an(e.w, "puppe", 3.4); rb.kram(e.o, "truhe", 3.0); rb.kram(e.w, "kommode", 5.4); rb.teppich(-3.5, 5.6, "fellteppich", 0.5); rb.an(e.o, "bild", 5.4); rb.an(e.w, "wandkerze", 2.0); rb.plaetze.append({"p": Vector3(-3.4, 0, 7.6), "yaw": PI, "art": "kind"})
	var f := rb.zimmer(0.12, 1.52, 6.88, 11.0); rb.mitte("badewanne", 3.4, 7.4, 0.0, true); rb.herdfeuer(f.o, "kamin", 6.0); rb.an(f.s, "eimer", 1.0); rb.an(f.s, "waschzuber", 5.4); rb.an(f.w, "spiegel", 4.4); rb.an(f.w, "garderobe", 7.4); rb.mitte("kleider", 1.4, 5.2, 0.5); rb.an(f.w, "wandkerze", 2.4); rb.an(f.o, "krugreihe", 2.4); rb.an(f.s, "bank", 2.6)
	# Treppenzimmer
	var i := rb.zimmer(7.12, 1.52, 15.0, 11.0); rb.mitte("luke", 14.0, 9.6, PI, true); rb.dinge.append({"p": Vector3(14.0, 0, 8.0), "was": "runter", "txt": "Hinuntergehen", "r": 0.6}); rb.start = Vector3(13.0, 0, 7.0); rb.frei_.append(Rect2(11.8, 6.2, 3.2, 3.4)); rb.an(i.w, "waffenstaender", 4.0); rb.kram(i.s, "schrank", 1.6); rb.an(i.s, "ruestung", 4.0); rb.an(i.o, "fackel", 2.0); rb.an(i.w, "fackel", 6.4); rb.an(i.w, "bank", 7.0); rb.an(i.o, "bild", 3.4)
	rb.schutt(-15, -11, -4, -2)

# ── Keller: Weinlager, Kerker, Wächterhalle, zwei Spukkammern und ein Geheimgang ──
static func keller(rb: Raumbau) -> void:
	rb.mass(46.0, 44.0, 3.95); rb._saal(Moebel.QUADER, Color(0.86, 0.82, 0.78), Moebel.PLATTEN); rb.bf = Color(0.74, 0.72, 0.70); rb.dach = "gewoelbe"; rb.ton = "dunkel"; rb.huelle()
	rb.trenn("z", -6.0, -5.88, 22.0, [2.0, 16.0], 1.8); rb.trenn("z", 6.0, -5.88, 22.0, [2.0, 16.0], 1.8); rb.trenn("x", 10.0, -5.88, 5.88, [0.0], 1.8)
	rb.trenn("x", -6.0, -23.0, 23.0, [-16.0, 0.0, 19.4], 1.8); rb.tueren.pop_back(); rb.frei_.pop_back()
	rb.trenn("z", -9.0, -22.0, -6.12, []); rb.trenn("z", 9.0, -22.0, -6.12, []); rb.trenn("x", -14.0, -23.0, -9.12, [-12.0], 1.6); rb.trenn("z", 18.0, -22.0, -9.6, []); rb.trenn("z", 13.5, -18.4, -6.12, [])
	# Ankunft
	var a := rb._zimmer(-5.88, 10.12, 5.88, 22.0); rb.an(a.s, "steintreppe", 5.9, 0.8); var tr: Transform3D = rb.stuecke[-1][3]; rb.dinge.append({"p": tr.origin + tr.basis.z * 3.4, "was": "hinauf", "txt": "Nach oben gehen", "r": 0.6}); rb.start = tr.origin + tr.basis.z * 4.0
	rb.an(a.w, "fackel", 3.0); rb.an(a.o, "fackel", 3.0); rb.an(a.s, "fackel", 2.4); rb.an(a.s, "fackel", 9.4); rb.kram(a.w, "kiste", 9.6); rb.an(a.o, "kistenstapel", 9.8); rb.an(a.o, "besen", 8.0); rb.an(a.n, "schluesselbrett", 2.4); rb.an(a.n, "faesser", 9.6); rb.mitte("gurtbogen", 0.0, 13.0, 0.0, true)
	# Gewölbegang
	var g := rb._zimmer(-5.88, -5.88, 5.88, 9.88); for s in [-1.0, 1.0]: for z in [-3.4, 6.2]: rb.mitte("kellerpfeiler", s * 2.3, z, 0.0, true)
	for z in [-3.4, 6.2]: rb.mitte("gurtbogen", 0.0, z, 0.0, true)
	rb.an(g.w, "fackel", 4.6); rb.an(g.o, "fackel", 4.6); rb.an(g.w, "fackel", 11.8); rb.an(g.o, "fackel", 11.8); rb.an(g.w, "truemmer", 2.2); rb.an(g.o, "faesser", 13.6); rb.an(g.w, "krugreihe", 13.0); rb.an(g.o, "ketten", 2.2); rb.an(g.n, "fackel", 3.6); rb.an(g.n, "fackel", 8.2)
	_weinkeller(rb); _kerker(rb); _halle(rb); _spuk(rb); _geheimgang(rb)
static func _weinkeller(rb: Raumbau) -> void:
	var a := rb.zimmer(-23.0, -5.88, -6.12, 22.0)
	for i in 9: rb.an(a.w, "riesenfass", 1.6 + i * 2.9, 0.6)
	for x in [-17.2, -12.6]: for z in [-1.0, 3.6, 8.2, 12.8, 17.4]: rb.mitte("kellerpfeiler", x, z, 0.0, true)
	for z in [-1.0, 3.6, 8.2, 12.8, 17.4]: rb.mitte("gurtbogen", -14.9, z, 0.0, true)
	for x in [-17.2, -12.6]: for z in [1.3, 5.9, 10.5, 15.1]: rb.mitte("gurtbogen", x, z, PI / 2, true)
	for u in [3.0, 11.0, 13.6, 16.2, 19.0, 25.6]: rb.an(a.o, "flaschenregal", u)
	for z in [-3.4, 5.9, 15.1]: rb.mitte("riesenfass", -14.9, z, PI / 2 if z > 0 else 0.0)
	rb.mitte("probiertisch", -9.6, 11.8, 0.0, true); rb.plaetze.append({"p": Vector3(-9.6, 0, 13.2), "yaw": PI, "art": "steh"})
	for q in [[-10.4, -0.4, 0.3], [-9.2, 5.0, 1.1], [-9.0, 18.0, 2.0], [-15.0, 20.4, 0.2]]: rb.mitte(["faesser", "kistenstapel", "fass"][int(absf(q[0])) % 3], q[0], q[1], q[2])
	for u in [5.0, 9.0, 21.4, 27.0]: rb.an(a.o, "fackel", u)
	for u in [3.05, 8.85, 14.65, 20.45, 26.2]: rb.an(a.w, "wandkerze", u)
	rb.an(a.s, "fackel", 4.0); rb.an(a.s, "fackel", 12.0); rb.kram(a.s, "truhe", 14.6); rb.an(a.n, "fackel", 3.4); rb.kram(a.n, "faesser", 12.6)
	rb.dinge.append({"p": Vector3(-9.6, 0, 12.9), "was": "wein", "txt": "Den Wein kosten", "r": 0.5})
static func _kerker(rb: Raumbau) -> void:
	var a := rb._zimmer(6.12, -5.88, 17.0, 22.0)
	for z in [0.0, 6.0, 12.0, 18.0]: rb.trenn("x", z, 17.08, 23.0, [])
	# Vier Zellen; die nördlichste und die dritte stehen offen
	gitter(rb, "z", 17.0, -5.88, -3.6); gitter(rb, "z", 17.0, -2.0, -0.12); gitter(rb, "z", 17.0, 0.12, 5.88); gitter(rb, "z", 17.0, 6.12, 8.2); gitter(rb, "z", 17.0, 9.8, 11.88); gitter(rb, "z", 17.0, 12.12, 17.88)
	for i in 4:
		var z := -5.88 + i * 6.0 + (0.12 if i > 0 else 0.0); var c := rb._zimmer(17.12, z, 23.0, z + 5.7)
		rb.an(c.o, "strohbett" if i != 0 else "pritsche", 4.4, 0.0); rb.an(c.o, "ketten", 1.6); rb.an(c.s, "eimer", 1.0)
		if i != 0: rb.extra.append(["dinge/skeleton_propped", Transform3D(Basis(Vector3.UP, PI if i % 2 else 0.0), Vector3(19.6, 0, z + (5.2 if i % 2 else 0.5)))])
	var d := rb._zimmer(17.12, 6.12, 23.0, 11.88); rb.kram(d.n, "truhe", 2.2)
	rb.mitte("streckbank", 11.2, 12.4, 0.0, true); rb.an(a.w, "ketten", 5.4); rb.an(a.w, "ketten", 13.4); rb.an(a.w, "werkzeugwand", 16.2); rb.mitte("feuerstelle", 11.0, 6.4, 0.0, true); rb.feuer.append({"p": Vector3(11.0, 0.5, 6.4), "n": Vector2(0, 1), "st": 1.1}); rb.tisch("tisch", 12.4, 18.6, false); rb.lesen(rb.tischort + Vector3(0.45, 0.79, 0.08), "Kerkerbuch lesen"); rb.kram(a.s, "schrank", 3.4); rb.an(a.s, "waffenstaender", 6.4); rb.an(a.s, "schluesselbrett", 9.4); rb.an(a.s, "fass", 14.0)
	for u in [3.0, 10.2, 18.4, 25.0]: rb.an(a.w, "fackel", u)
	rb.an(a.n, "fackel", 3.0); rb.an(a.n, "fackel", 8.4); rb.an(a.n, "kistenstapel", 5.6); rb.an(a.s, "fackel", 11.8)
	for z in [3.0, 15.0]: rb.mitte("kellerpfeiler", 14.4, z, 0.0, true)
static func _halle(rb: Raumbau) -> void:
	var a := rb._zimmer(-8.88, -22.0, 8.88, -6.12); rb.wacht = Vector3(0, 0, -16.6)
	for s in [-1.0, 1.0]:
		for z in [-18.4, -9.8]: rb.mitte("kellerpfeiler", s * 5.4, z, 0.0, true); rb.mitte("seelenkerze", s * 6.9, z, 0.0, true)
		rb.an(a.w if s < 0 else a.o, "ketten", 5.0); rb.an(a.w if s < 0 else a.o, "ketten", 9.4); rb.an(a.w if s < 0 else a.o, "fackel", 7.4); rb.an(a.n, "ketten", 8.88 + s * 3.4)
		rb.an(a.n, "ruestung", 8.88 + s * 5.6)
	rb.an(a.n, "schluesselbrett", 8.88); rb.an(a.w, "truemmer", 13.8); rb.an(a.o, "kistenstapel", 13.8); rb.extra.append(["dinge/skeleton_propped", Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-8.4, 0, -13.0))])
	rb.frei_.append(Rect2(-4.6, -21.0, 9.2, 14.0))
static func _spuk(rb: Raumbau) -> void:
	# Kinderzimmer, das niemand mehr findet, und die Trauerkammer dahinter
	var a := rb._zimmer(-23.0, -13.88, -9.12, -6.12); rb.an(a.w, "wiege", 2.0); rb.mitte("schaukelpferd", -19.4, -10.4, 1.2, true); rb.mitte("spielzeug", -17.6, -11.2, 0.4); rb.an(a.o, "puppe", 5.0); rb.an(a.w, "puppe", 5.2); rb.an(a.n, "kaputtbett", 3.4); rb.an(a.n, "spiegel", 6.4); rb.an(a.o, "bild", 2.4); rb.an(a.s, "bild", 11.6); rb.an(a.s, "kommode", 2.6); rb.mitte("seelenkerze", -14.6, -8.0, 0.0, true); rb.mitte("teppich", -17.0, -10.0, 0.2, true); rb.plaetze.append({"p": Vector3(-20.6, 0, -8.6), "yaw": 1.0, "art": "geist"})
	var b := rb._zimmer(-23.0, -22.0, -9.12, -14.12); rb.mitte("altar", -20.4, -18.2, PI / 2, true)
	for q in [[-16.6, -20.2], [-16.6, -16.6], [-12.6, -20.4]]: rb.mitte("bank", q[0], q[1], -PI / 2)
	for q in [[-21.6, -15.2], [-21.6, -21.0], [-11.0, -21.0]]: rb.mitte("seelenkerze", q[0], q[1], 0.0, true)
	rb.an(b.w, "bannerblau", 1.6); rb.an(b.w, "bannerblau", 6.4); rb.an(b.n, "wandteppich", 6.0); rb.an(b.o, "spiegel", 4.0); rb.kram(b.o, "truhe", 1.4); rb.plaetze.append({"p": Vector3(-17.8, 0, -18.2), "yaw": -PI / 2, "art": "trauer"})
	rb.schutt(-23, -14, -9, -6)
static func _geheimgang(rb: Raumbau) -> void:
	# Hinter der lockeren Wand der ersten Zelle: erst nach Norden, dann zurück und noch einmal herum
	var p := Vector3(19.4, 0, -5.88); rb.boxen.append([19.4, -6.0, 0.9, 0.13, 1.0, 0.0]); rb.wackel = {"p": p, "box": rb.boxen[-1], "yaw": 0.0, "truhe": Vector3(11.2, 0, -8.0)}
	rb.dinge.append({"p": Vector3(19.4, 0, -5.2), "was": "wand", "txt": "Die losen Steine drücken", "r": 0.4})
	rb.mitte("goldhaufen", 11.2, -10.6, 0.0, true); rb.mitte("goldhaufen", 9.9, -7.4, 0.8, true)
	for q in [[21.8, -20.8, 0.2], [20.4, -21.2, 1.4]]: rb.mitte("truemmer", q[0], q[1], q[2], true)
	rb.extra.append(["dinge/skeleton_propped", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(22.4, 0, -14.0))])
	rb.mitte("seelenkerze", 21.6, -9.0, 0.0, true); rb.mitte("seelenkerze", 12.6, -8.2, 0.0, true); rb.mitte("seelenkerze", 16.6, -21.0, 0.0, true)
	var g := rb._zimmer(9.12, -22.0, 13.38, -6.12); rb.an(g.w, "fackel", 9.0); rb.an(g.w, "fackel", 13.6); rb.an(g.n, "ruestung", 2.0)
