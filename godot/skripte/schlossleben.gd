class_name Schlossleben extends RefCounted
# Was in den Schlössern geschieht: Hofstaat mit Tagesablauf, Bälle und Maskenbälle, Waffenübung in den bösen Burgen,
# der Kerkermeister im Keller und die lockere Wand vor dem Geheimgang.
const GEISTFARBE := Color(0.5, 0.74, 1.0)
var k: Innen
var h: Haupt
var z := 0.0
var feier := ""              # "", ball oder masken
var uebung := []             # Gegner, die gerade im Takt zuschlagen
var meister: Wesen = null
var wand_n: MeshInstance3D
var tanz_t := 0.0            # so lange tanzt der Held noch
var _sicht := 0.0
var _mana := 0.0
var _paare := 4
var _licht: OmniLight3D

func _init(innen: Innen) -> void:
	k = innen; h = innen.h; feier = fest(k.tr, h.u.stunde) if k.typ == "burg" else ""
	if feier != "": k.rb.dinge.append({"p": k.rb.tanz + Vector3(0, 0, -7.0), "was": "tanzen", "txt": "Zum Tanz bitten", "r": 1.2}); k.rb.dinge.append({"p": Vector3(-20.2, 0, 12.7), "was": "buffet", "txt": "Vom Buffet nehmen", "r": 0.9})
	elif k.typ == "burg" and not k.tot: k.rb.dinge.append({"p": Vector3(13.6, 0, 9.6), "was": "tafel", "txt": "Etwas von der Tafel naschen", "r": 0.5})
	if k.typ == "burgkeller": k.rb.dinge.append({"p": Vector3(6.2, 0, -9.8), "was": "mana", "txt": "Kraft aus der Seelenflamme ziehen", "r": 0.6}); k.rb.dinge.append({"p": Vector3(-6.2, 0, -18.4), "was": "mana", "txt": "Kraft aus der Seelenflamme ziehen", "r": 0.6})

# Wird heute gefeiert? Nur in bewohnten Schlössern, an jedem dritten Abend, abwechselnd mit und ohne Masken
static func fest(tr: Dictionary, stunde: float) -> String:
	if tr.get("tot", false) or tr.get("feind", "") != "" or stunde < 18.0 or stunde > 23.6: return ""
	return heute(tr)
static func heute(tr: Dictionary) -> String:
	var n := int(S.d.tag) + absi(hash(tr.id)) % 3
	if n % 3 != 0: return ""
	return "masken" if n / 3 % 2 == 1 else "ball"
# Draußen vor dem Schloss: einmal am Tag Bescheid geben
static func kunde(haupt: Haupt) -> void:
	if haupt.u.stunde < 15.0 or haupt.u.stunde > 22.5: return
	for d in Innen.alle:
		if d.haus != "burg" or d.tot or d.feind != "" or d.p.distance_to(haupt.held.position) > 75.0: continue
		var g: Dictionary = S.d.get_or_add("innen", {}); var was := heute(d)
		if was == "" or int(g.get("festruf", -1)) == int(S.d.tag): continue
		g["festruf"] = int(S.d.tag)
		var wo: String = d.get("schild", "dem Schloss")
		if haupt.u.stunde < 18.0: S.sag("In %s wird geputzt und gestimmt. Heute Abend ist %s." % [wo, "Maskenball" if was == "masken" else "Ball"])
		else: S.sag("Aus den Fenstern von %s klingt Musik. Dort wird %s." % [wo, "hinter Masken getanzt" if was == "masken" else "getanzt"])
		return

# ── Hofstaat ──
const HOFREDE := ["Ich warte seit drei Tagen auf eine Audienz. Der Stuhl dort drüben gehört inzwischen mir.", "Man verbeugt sich hier zweimal. Beim dritten Mal wird es verdächtig.", "Mein Anliegen betrifft eine Gans. Es ist kompliziert.", "Haben Sie den Teppich gesehen? Der ist teurer als mein Dorf."]
const KUECHE := [["Köchin Ottilie", "f_5", ["Wer hier nascht, schält Rüben. Alle Rüben.", "Der Herr will es leicht. Also habe ich das Schwein kleiner geschnitten."]], ["Küchenjunge Veit", "m_bauer3", ["Ich darf das Feuer nicht mehr anmachen. Seit dem Feuer.", "Psst. Der zweite Schinken von links ist meiner."]], ["Magd Lisbeth", "f_2", ["Zwölf Gänge. Für neun Leute. Rechne selbst.", "Im Keller hole ich nichts mehr. Dort hat mir jemand den Krug gehalten. Es war niemand da."]]]
const BALLREDE := ["Drei Walzer, zwei Zehen. Mein Schnitt wird besser.", "Du bist nicht eingeladen. Das macht dich interessant.", "Der Harfenist spielt seit einer Stunde dasselbe Stück. Keiner traut sich zu fragen.", "Nimm vom Buffet. Nicht vom blauen."]
const MASKENREDE := ["Ich verrate nicht, wer ich bin. Es fragt auch niemand.", "Unter der Maske schwitzt man. Das ist der ganze Zauber.", "Ich habe eben mit meiner eigenen Frau getanzt. Sie weiß es noch nicht.", "Einer hier trägt gar keine Maske. Man sagt es ihm besser nicht."]
func _da(e: Dictionary, p: Vector3, yaw: float, art: String, mehr := {}) -> Dictionary:
	e["innen"] = {"p": k.o + p, "yaw": yaw, "art": art, "decke": false}; e.innen.merge(mehr); return e
func _name(i: int, frau: bool) -> String: return Innen.NAMEN[0 if frau else 1][(absi(hash(k.hid)) + i * 3) % 10]
func leute(rein: Callable, aus: Array, tt: String) -> void:
	var nacht := tt == "schlaf"; var kn := absi(hash(k.tr.id)); var gd := Leute.tal(k.zone) == "D"
	var bh: Array = InnenTexte.BURGHERR[kn % InnenTexte.BURGHERR.size()]; var frau: bool = "frau" in bh[0]
	var herr := k._neu(bh[0], "f_4" if frau else "m_hauptmann" if "vogt" in bh[0] else "m_adel", "herr", 0, bh[1]); if frau: herr["frau"] = 1
	var dazu := func(e: Dictionary) -> void: if not k._tot_(e.id): aus.append(e)
	match k.typ:
		"burg":
			if not nacht or feier != "": rein.call(herr, ["herr"])
			for i in 5: rein.call(k._neu("Burgwache", "m_wache%d" % (1 + i % 2), "wache", 10 + i, ["Der Herr empfängt. Er empfängt nicht gern, aber er empfängt.", "Hände, wo ich sie sehe. Beide."]), ["wache"])
			rein.call(k._neu("Gefangener " + _name(1, false), "m_gauner2", "gefangen", 20), ["gefangen"])
			dazu.call(_da(k._neu("Burgwache " + _name(2, false), "m_wache2", "wache", 16, ["Runde achthundertzwölf. Alles unverändert."]), Vector3(-3.0, 0, 18.0), PI, "wache", {"runde": [Vector3(-3.4, 0, 18.0), Vector3(-3.4, 0, -14.0), Vector3(-15.5, 0, -12.0), Vector3(-15.0, 0, -4.8), Vector3(-10.6, 0, 14.0), Vector3(3.2, 0, 14.0), Vector3(12.0, 0, -11.4), Vector3(3.2, 0, 0.0)]}))
			if feier != "": _feiern(dazu, rein, gd); return
			if nacht: return
			for i in 3: var q: Array = KUECHE[i]; var e := k._neu(q[0], q[1], "magd", 40 + i, q[2]); if q[1].begins_with("f"): e["frau"] = 1; rein.call(e, ["kueche"])
			for i in 2: var e := k._neu(["Diener ", "Zofe "][i] + _name(5 + i, i == 1), ["m_bauer4", "f_6"][i], "magd", 45 + i, ["Ich trage das von hier nach dort. Später trage ich es zurück.", "Nicht auf den Teppich. Bitte. Ich flehe."]); if i == 1: e["frau"] = 1; dazu.call(_da(e, Vector3(12.0, 0, 1.4 - i * 3.0), 0.0, "steh", {"runde": [Vector3(12.4, 0, -1.0), Vector3(12.0, 0, 8.0), Vector3(3.4, 0, 8.2), Vector3(3.4, 0, -14.0)] if i == 0 else [Vector3(-12.0, 0, 14.0), Vector3(-3.4, 0, 14.0), Vector3(-3.4, 0, -15.0), Vector3(-13.4, 0, -15.0)]}))
			var bi := k._neu("Bibliothekar " + _name(7, false), "m_alter", "gast", 48, ["Leise. Die Bücher schlafen.", "Ein Buch fehlt. Es heißt »Wer hat das Buch gestohlen?«."]); bi.beruf = "bewohner"; rein.call(bi, ["lesen"])
			for i in (5 if tt in ["mittag", "abend"] else 2): rein.call(k._person(i + 1), ["sitz"])
			for i in 3: var e := k._person(i + 11); e.rede = [HOFREDE[(kn + i) % 4]]; rein.call(e, ["steh"])
		"burgoben":
			if nacht:
				herr.rede = ["Raus. RAUS. Ich bin im Nachthemd."]; rein.call(herr, ["schlaf"]); for i in 2: rein.call(k._person(i + 21), ["schlaf"])
			else:
				var ge := k._neu("Die Dame des Hauses" if not frau else "Der Gemahl", "f_4" if not frau else "m_adel", "bewohner", 60, ["Ich führe hier die Bücher. Er führt die Reden.", "Klopfen ist eine schöne Sitte. Übe sie."]); if not frau: ge["frau"] = 1
				rein.call(ge, ["lesen"]); rein.call(k._neu("Klein-" + _name(3, true), "k_4", "kind", 61, ["Mein Pferd kann schneller als deins. Meins ist aus Holz.", "Nachts redet einer unter dem Boden. Der hat Schlüssel."]), ["kind"])
				var ma := k._neu("Malerin " + _name(8, true), "f_8", "bewohner", 62, ["Halt still. Nein, das Bild ist nicht von dir. Du stehst im Licht."]); ma["frau"] = 1; rein.call(ma, ["steh"])
				var zo := k._neu("Zofe " + _name(9, true), "f_2", "magd", 63, ["Neun Zimmer, ein Besen."]); zo["frau"] = 1; dazu.call(_da(zo, Vector3(-8.0, 0, 0.3), PI / 2, "steh", {"runde": [Vector3(-8.0, 0, 0.3), Vector3(-10.6, 0, -4.4), Vector3(10.4, 0, 0.3), Vector3(10.6, 0, 4.8), Vector3(3.6, 0, 3.6)]}))
		"burgkeller":
			if not nacht: rein.call(k._neu("Kellermeister " + _name(4, false), "m_bauer6", "bewohner", 70, ["Bis zu den Fässern gehe ich. Keinen Schritt weiter. Hinter dem Gang geht der Alte um.", "Stahl hilft gegen den Alten nicht. Ich habe es mit einer Pfanne versucht. Durch ihn durch.", "In der ersten Zelle klingt eine Wand hohl. Es summt dahinter. Ich trinke dann etwas."]), ["steh"])
func _feiern(dazu: Callable, rein: Callable, gd: bool) -> void:
	var rede: Array = MASKENREDE if feier == "masken" else BALLREDE; var ma: bool = feier == "masken"; var kn := absi(hash(k.hid + str(int(S.d.tag))))
	for i in _paare:
		for s in 2:
			var fr := s == 1; var e := k._neu(("Maskierte Gestalt" if ma else ("Dame " if fr else "Herr ") + _name(i + s, fr)), "f_%d" % (1 + (kn + i) % 8) if fr else ["m_adel", "m_hauptmann", "m_bauer4", "m_alter"][i % 4], "bewohner", 100 + i * 2 + s, [rede[(kn + i + s) % 4]])
			if fr: e["frau"] = 1
			if gd: e["geist"] = 1
			dazu.call(_da(e, k.rb.tanz, 0.0, "tanz", {"bahn": i, "seite": -1.0 if fr else 1.0, "maske": ma, "nr": i}))
	for i in 3: var e := k._neu(["Harfenist ", "Lautenist ", "Trommler "][i] + _name(i, false), ["m_adel", "m_bauer1", "m_bauer5"][i], "bewohner", 120 + i, ["Wir können sechs Stücke. Heute hören Sie eines."]); e.merge({"geist": 1} if gd else {}); rein.call(e, ["musik"])
	for i in 6: var fr := i % 2 == 0; var e := k._neu("Maskierter Gast" if ma else "Gast", "f_%d" % (1 + (kn + i + 3) % 8) if fr else ["m_adel", "m_bauer6", "m_alter"][i / 2], "bewohner", 130 + i, [rede[(kn + i + 1) % 4]]); e.merge({"frau": 1} if fr else {}); rein.call(e, ["ballgast"])
	for i in 2: var q: Array = KUECHE[i]; var e := k._neu(q[0], q[1], "magd", 40 + i, q[2]); if i == 0: e["frau"] = 1; rein.call(e, ["kueche"])
# Nach dem Einzug: Masken und Festkleidung
const MASKEN := [Color(0.72, 0.58, 0.26), Color(0.80, 0.78, 0.74), Color(0.42, 0.10, 0.14), Color(0.14, 0.20, 0.36)]
func kleide(b: Buerger) -> void:
	var i: Dictionary = b.b.innen; if feier != "masken" or b.geist or not (i.get("maske", false) or i.art == "ballgast"): return
	var n := absi(hash(b.id)); Tracht.gib(b.fig, "maske", MASKEN[n % 4], Color(0.92, 0.74, 0.36), 0.0)

# Bewegung derer, die nicht auf ihrem Platz bleiben. true = ist versorgt
func fuehre(b: Buerger, dt: float) -> bool:
	var i: Dictionary = b.b.innen
	if i.has("bahn"):
		var phi: float = z * 0.30 + int(i.bahn) * TAU / _paare; var dreh: float = z * 1.7 + int(i.bahn) * 1.3; var p := k.o + k.rb.tanz + Vector3(cos(phi) * 2.7, 0, sin(phi) * 5.4); var v := Vector3(cos(dreh), 0, sin(dreh)) * float(i.seite) * 0.34
		b.position = Vector3(p.x + v.x, Innen.Y, p.z + v.z); b.yaw = atan2(-v.x, -v.z); b.fig.spiel("gehf" if b.b.has("frau") else "geh", 0.9); return true
	if not i.has("runde"): return false
	var w: float = i.get("warte", 0.0)
	if w > 0.0: i["warte"] = w - dt; b.fig.spiel("stehf" if b.b.has("frau") else "wache" if b.wache else "steh"); return true
	var ziel: Vector3 = k.o + i.runde[int(i.get("ri", 0))]; i["such"] = float(i.get("such", 0.0)) - dt; i["lang"] = float(i.get("lang", 0.0)) + dt
	if b.pfad.is_empty() or i.such < 0.0: b.pfad = k.weg(b.position, ziel); i["such"] = 2.5
	var n := Vector3(b.pfad[0].x, 0, b.pfad[0].y); var rest := b._lauf(dt, n, 1.25); b.position.y = Innen.Y; b.fig.spiel("wachgeh" if b.wache else "gehf" if b.b.has("frau") else "geh", 0.95)
	if rest < 0.5: b.pfad.remove_at(0)
	if b.position.distance_to(Vector3(ziel.x, Innen.Y, ziel.z)) < 0.9 or i.lang > 40.0: i["ri"] = (int(i.get("ri", 0)) + 1) % i.runde.size(); i["warte"] = randf_range(2.0, 7.0); i["lang"] = 0.0; b.pfad = PackedVector2Array()
	return true

# ── Gegner ──
func feinde() -> void:
	var g := k.gem; var frei: bool = int(S.d.tag) >= int(g.get_or_add("feind", {}).get(k.hid, 0))
	if k.typ == "burg" and k.tr.feind != "" and frei:
		k._feinde_da = true; var drill: bool = (int(S.d.tag) + absi(hash(k.hid))) % 2 == 0; var mitte := k.o + Vector3(0, 0, 2.0)
		for i in 8:
			var p := mitte + (Vector3(-2.7 + (i % 4) * 1.8, 0, (i / 4) * 2.6) if drill else Vector3([-3.0, 3.0, -12.0, -17.0, 14.0, 17.0, 3.0, -3.0][i], 0, [-6.0, 4.0, 8.0, -13.0, 13.0, -3.0, -15.0, -12.0][i])); var w := h.setze(k.tr.feind, k.schieb(p, 0.4), true); w.st = "ruhe"
			if drill: w.st = "drill"; w.yaw = PI; w.fig.rotation.y = PI; w.set_meta("platz", w.position); uebung.append(w)
		if drill:
			var c := h.setze(k.tr.feind, mitte + Vector3(0, 0, -4.2), true); c.setz_stufe(c.stufe + 2, true); c.st = "drill"; c.yaw = 0.0; c.fig.rotation.y = 0.0; c.set_meta("platz", c.position); uebung.append(c)
	elif k.typ == "burgkeller":
		if frei:
			k._feinde_da = true; var l := [Vector3(11.0, 0, 9.4), Vector3(13.4, 0, 14.6), Vector3(20.8, 0, 8.6), Vector3(16.0, 0, -20.0)]; if k.tr.feind != "" or k.tot: l.append_array([Vector3(-9.6, 0, 3.6), Vector3(-9.6, 0, 16.0), Vector3(2.0, 0, 1.6)])
			for p in l: var w := h.setze("skelett", k.schieb(k.o + p, 0.4), true); w.st = "ruhe"
		if not k.hid in g.get_or_add("kmeister", []): meister = h.setze("kerkergeist", k.o + k.rb.wacht, true); meister.st = "ruhe"
# Lockere Wand und die Truhe dahinter
func aufbau() -> void:
	if k.rb.wackel.is_empty(): return
	var w: Dictionary = k.rb.wackel; wand_n = k._stell_netz(Moebel.hol("losewand", "dunkel", 0).netz(Innen._mat_r)); wand_n.position = w.p - Vector3(0, 0, 0.27); wand_n.rotation.y = w.yaw
	var kid: String = k.hid + "_schatz"
	if not kid in S.d.truhen: Riesenhoehle.summ(k, h.ding({"p": k.o + w.truhe, "art": "truhe", "id": kid, "txt": "Summende Truhe öffnen", "geheim": 1, "k": 1}))
	if k.hid + "_wand" in k.gem.get("geheim", []): _auf(true)
func _auf(sofort: bool) -> void:
	k.rb.wackel.box[0] += 500.0; k.neu_raster()
	for d in h.dinge: if d.get("was", "") == "wand": d.txt = ""
	for d in k.rb.dinge: if d.was == "wand": d.txt = ""
	if sofort: wand_n.position.y = -2.3; return
	h.held.wackel = 0.6; Ton.bei("stein_zerfall", k.o + k.rb.wackel.p, 0.9); h.fx("staub", k.o + k.rb.wackel.p); var tw := k.create_tween(); tw.tween_property(wand_n, "position:y", -2.3, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_callback(func(): h.fx("staub", k.o + k.rb.wackel.p + Vector3(0.5, 0, 0.4))).set_delay(1.2)

# ── Was man tun kann ── true = erledigt
func nutze(d: Dictionary) -> bool:
	match d.was:
		"keller": k.nach("burgkeller", PI); return true
		"hinauf": k.nach("", 0.0, "keller"); return true
		"wand": k.gem.get_or_add("geheim", []).append(k.hid + "_wand"); _auf(false); Ton.stinger("fund"); S.sag("Die Wand gibt nach. Dahinter ist es dunkel, und etwas summt.", "gross"); S.erfahrung(30); h.sichern(); return true
		"wein": k.bier += 1; Ton.spiel("potion", 0.8); h.held.wackel = 0.12 * k.bier; S.d.hp = minf(S.max_hp(), S.d.hp + 10); S.sag(["Kräftig, dunkel, ein wenig Kirsche.", "Noch einer. Rein fachlich.", "Du schmeckst jetzt Farben.", "Das Fass hat deinen Namen gesagt. Freundlich."][mini(k.bier - 1, 3)]); if k.bier == 4: h._ei("weinkeller", "Weinprobe ohne Einladung"); return true
		"mana": if _mana > 0.0: S.sag("Die Flamme muss sich erst sammeln.")
		"tafel", "buffet": _iss(d)
		"tanzen": _tanze()
		_: return false
	if d.was == "mana" and _mana <= 0.0: _mana = 14.0; S.d.mp = S.max_mp(); h.fx("heil", h.held.position + Vector3(0, 1.1, 0)); Ton.spiel("bell", 0.4, 0.7); S.sag("Kaltes Feuer. Deine Schattenkraft kehrt zurück.")
	return true
func _iss(d: Dictionary) -> void:
	if int(k.gem.get(d.was + k.hid, -1)) == int(S.d.tag): S.sag("Man beobachtet dich schon. Und deinen Teller."); return
	k.gem[d.was + k.hid] = int(S.d.tag); S.d.hp = minf(S.max_hp(), S.d.hp + S.max_hp() * 0.4); Ton.spiel("potion", 0.5); S.sag("Trauben, Braten und etwas Blaues. Du fühlst dich adliger." if d.was == "buffet" else "Du nimmst eine Traube. Niemand sagt etwas. Alle haben es gesehen.")
func _tanze() -> void:
	if tanz_t > 0.0: return
	tanz_t = 7.0; h.held.sperre = 7.0; Ton.spiel("bell", 0.3, 1.2)
	if int(k.gem.get("tanz", -1)) != int(S.d.tag): k.gem["tanz"] = int(S.d.tag); S.ruf(4); S.erfahrung(40)
	S.sag(["Eins, zwei, drei. Eins, zwei, Fuß.", "Du führst. Oder wirst geführt. Es geht zu schnell, um das zu klären.", "Jemand lobt deine Schritte. Jemand anderes hinkt davon."][randi() % 3])
	k.gem["taenze"] = int(k.gem.get("taenze", 0)) + 1; if int(k.gem.taenze) == 3: h._ei("tanz", "Drei Tänze, kein Zeh gebrochen")

func laut() -> float: return 1.0 if h.held.position.distance_to(k.o + k.rb.tanz) < 13.0 else 0.35
func schritt(dt: float) -> void:
	z += dt; _mana -= dt; var p := h.held.position
	if tanz_t > 0.0:
		tanz_t -= dt; var a := z * 1.1; var ziel := k.o + k.rb.tanz + Vector3(cos(a) * 1.0, 0, sin(a) * 1.0); ziel.y = p.y; h.held.position = p.lerp(ziel, minf(1.0, dt * 3.0)); h.held.yaw = wrapf(h.held.yaw + dt * 2.6, -PI, PI); h.held.fig.rotation.y = h.held.yaw
	# Waffenübung im Takt, bis einer den Helden bemerkt
	if not uebung.is_empty():
		var wach := uebung.any(func(w): return not is_instance_valid(w) or w.st != "drill")
		if wach:
			for w in uebung: if is_instance_valid(w) and w.st == "drill": w.st = "jagd"; w.zorn = 15.0
			uebung.clear(); S.sag("Sie haben dich gesehen. Ende der Übung.", "boese")
		else:
			var t := fmod(z, 1.8); if t < dt: Ton.bei("swing", uebung[0].position, 0.9); for w in uebung: w.fig.in_zeit(w.tak._clip(["hieb", "angriff", "zwei", "attack"]), 1.1)
			elif t > 1.2: for w in uebung: w.fig.spiel(w._steh())
	if meister != null and (not is_instance_valid(meister) or not meister.lebt()):
		meister = null; k.gem.get_or_add("kmeister", []).append(k.hid); S.sag("Ein Schlüsselbund fällt zu Boden. Dann ist es still.", "gross"); S.nimm("essenz", 3); S.finde_relikt(int(k.th.st)); h.checkpoint()
	_sicht -= dt
	if _sicht < 0.0:
		# Figuren hinter Wänden nicht zeichnen
		_sicht = 0.2; var a := Vector2(p.x - k.o.x, p.z - k.o.z); var c := h.held.kam.global_position - k.o; var kc := Vector2(c.x, c.z)
		for b in h.leute.values() + h.wesen:
			if not is_instance_valid(b) or b is Buerger and b.drin: continue
			var q := Vector2(b.position.x - k.o.x, b.position.z - k.o.z); var d := q.distance_to(a); var quer := (q - a).orthogonal().normalized() * 0.8
			b.visible = d < 4.0 or k._frei_linie(a, q) or k._frei_linie(kc, q) or k._frei_linie(a, q + quer) or k._frei_linie(a, q - quer)
