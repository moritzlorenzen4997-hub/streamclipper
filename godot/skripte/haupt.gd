class_name Haupt extends Node3D
# Spielablauf: Welt, Bewohner, Gegner, Aufträge, Ereignisse
var lose: Lose
var zerst: Zerstoer
var vorbei: Vorbei
var ball: Ball
var glanz: Glanz
var zuege: Zuege
var u                        # Umwelt
var ui: Ui
var held: Held
var zustand := "titel"       # titel, spiel, rede, menue, tot, ende
var partner = null
var wesen: Array = []
var leute := {}              # id -> Buerger
var dinge := []              # Interaktionspunkte in der Nähe
var aktion = null
var auftrag := {}
var gebiet := "E"
var gast := false
var ruhig := true
var oben := Vector3.ZERO     # letzte Position in der Oberwelt
var kerker: Kerker = null
var geschosse := []
var ringe := []
var hund: Hund = null
var pferd: Pferd = null
var beg: Begegnungen = null
var ereig: Ereignisse = null
var spukt := 14.0
var spuk = null
var katas := 8.0
var katart := 0
var tornado = null
var _takt := 0.0
var _sich := 0.0
var _alt := Transform3D()
var unsch: ColorRect
var _fpst := 0.0
var _seh := {}
var _zelle := {}
var _fx := {}
var _stueck := {}
var _verh := 0.0
var auto_qual := true
var wetter: Wetter
var stimmung: Stimmung
var zeit := 0.0
var zauber: Zauber
var grenze: Grenznebel
var film                    # Vorspann oder Rundflug, solange einer läuft

func _ready() -> void:
	randomize(); get_tree().set_auto_accept_quit(true); get_tree().quit_on_go_back = false
	S.zuletzt(); S.laden()
	S._da = true
	var q := int(S.d.opt.qual); auto_qual = q < 0
	if q < 0: q = 1
	var cl := CanvasLayer.new(); cl.layer = 0; add_child(cl); unsch = ColorRect.new(); unsch.mouse_filter = Control.MOUSE_FILTER_IGNORE; var um := ShaderMaterial.new(); um.shader = load("res://shader/unschaerfe.gdshader"); unsch.material = um; unsch.visible = false; cl.add_child(unsch); rand = ColorRect.new(); rand.mouse_filter = Control.MOUSE_FILTER_IGNORE; var rm := ShaderMaterial.new(); rm.shader = load("res://shader/rand.gdshader"); rand.material = rm; cl.add_child(rand); rand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); unsch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c2 := CanvasLayer.new(); c2.layer = 1; add_child(c2); ui = Ui.new(self); c2.add_child(ui); set_process(false)
	print("SK lade"); await _laden(c2); print("SK Figuren da"); u = load("res://skripte/umwelt.gd").new(); add_child(u); u.aufbau(q); held = Held.new(self); add_child(held); u.kam = held.kam; lose = Lose.new(self); zerst = Zerstoer.new(self); vorbei = Vorbei.new(self); add_child(lose); held.kam.make_current(); _bereite(); u.stunde = float(S.d.stunde); wetter = Wetter.new(self); add_child(wetter); stimmung = Stimmung.new(self); add_child(stimmung); Tod.boss_ruf = _zeitlupe; beg = Begegnungen.new(self); add_child(beg); ereig = Ereignisse.new(self); add_child(ereig); ereig.vorbereiten(); grenze = Grenznebel.new(self); add_child(grenze); zauber = Zauber.new(self); add_child(zauber); Efk.lade(self); print("SK Erweiterungen: Effekseer ", not Efk.sender.is_empty(), ", Voxel ", Sprengfels.moeglich()); ball = Ball.new(self); add_child(ball); glanz = Glanz.new(self); add_child(glanz); zuege = Zuege.new(self); add_child(zuege); Glanz.ebene(zuege); Glanz.ebene(zauber); Glanz.ebene(ball); Glanz.ebene(wetter); add_child(zerst); print("SK Rundgang"); await _rundgang(); _lade.weg(); Ton.laedt = false; set_process(true); bereit = true; Netz.anbinden(self); titel(); print("SK bereit ", RenderingServer.get_video_adapter_name(), " ", RenderingServer.get_current_rendering_method(), " Stufe ", u.qual)

var bereit := false
var _lade: Control
func _laden(c: Node) -> void:
	# alle Figuren und Klänge vorab laden, damit es unterwegs nicht hakt
	Ton.laedt = true; Ton.lied("L"); _lade = load("res://skripte/ladebild.gd").new(); c.add_child(_lade); await get_tree().process_frame; var b: Range = _lade.balken
	var n := ["alt/held", "alt/golem", "alt/ranke", "alt/rankenmutter", "alt/skelett", "alt/skelett2", "alt/skelett3", "alt/gloeckner"]
	for x in Leute.L: if not ("menschen/" + x.m) in n: n.append("menschen/" + x.m)
	for x in Wesen.ART.values(): for m in x.m: if not m in n: n.append(m)
	n.append("tiere/hund"); await get_tree().process_frame
	for i in n.size():
		if not Figur.lager.has(n[i]): Figur.lager[n[i]] = load("res://assets/" + n[i] + ".gltf")
		Figur.neu(n[i]).free()
		if i % 3 == 0: b.value = 40.0 * i / n.size(); await get_tree().process_frame
	var hand := []; for x in ResourceLoader.list_directory("res://assets/dinge"): var k := x.get_basename(); if x.ends_with(".gltf") and (k.begins_with("w_") or k.begins_with("schild_") or k.begins_with("zeug_")): hand.append(k)
	for i in hand.size(): Figur.ding(hand[i]); if i % 3 == 0: await get_tree().process_frame
	Ton.vorladen()

func _rundgang() -> void:
	# Hinter dem Ladebild einmal alles zeichnen: So übersetzt der Grafiktreiber jeden Shader jetzt und nicht mitten im Kampf
	var ab := Vector2(S.d.pos[0], S.d.pos[1]) if S.d.has("pos") and S.d.pos is Array and S.d.pos.size() > 1 else Vector2(W.dorf("E").v[0], W.dorf("E").v[1])
	for z in W.orte_(): if Vector2(z.v[0], z.v[1]).distance_to(ab) < W.NETZ_AN: W._netz(z); await get_tree().process_frame
	for z in W.orte_(): _umkreis(z)
	Engine.max_fps = 0; var kopf := DisplayServer.get_name() == "headless"; var bal: Range = _lade.balken; var schau := Node3D.new(); add_child(schau); var l := []; var n := Figur.lager.keys()
	if not kopf:
		held.setz(_platz(Vector3(14, 0, 26))); var p := held.position; var i := 0
		for x in n:
			var f := Figur.neu(x); schau.add_child(f); f.position = p + Vector3((i % 9 - 4) * 1.1, 0, 5.0 + i / 9 * 1.6); f.position.y = W.H(f.position.x, f.position.z); f.spiel("steh"); f.schritt(0.1); l.append(f); i += 1
			if i % 6 == 0: bal.value = 45.0 + 30.0 * i / n.size(); await get_tree().process_frame
		# alle Schriftzeichen der Meldungen einmal zeichnen: sonst rechnet sie das Handy erst im Moment des Sieges
		var ab_ := "ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜabcdefghijklmnopqrstuvwxyzäöüß0123456789+-.,:!?/%()„“‘’ "
		var sch := Control.new(); ui.add_child(sch); ui.move_child(sch, 0)
		for g in ui.hud.GROSS: var l0: Label = ui.St.text(sch, ab_, g, Color.WHITE, "grenze-700", false); l0.add_theme_constant_override("outline_size", 10); l0.scale = Vector2.ONE * 0.2
		for g in [[18, 4, ""], [20, 0, ""], [21, 0, ""], [18, 6, "alegreya-700"]]: var l0: Label = ui.St.text(sch, ab_, g[0], Color.WHITE, g[2], false); l0.add_theme_constant_override("outline_size", g[1]); l0.scale = Vector2.ONE * 0.2
		l.append(sch)
		var dn := 0; for k in Figur.dinge: var m := MeshInstance3D.new(); m.mesh = Figur.dinge[k]; schau.add_child(m); m.position = p + Vector3((dn % 12 - 6) * 0.7, 1.0, 4.0 + dn / 12 * 0.6); dn += 1
		var vb := Node3D.new(); schau.add_child(vb); vb.position = p + Vector3(-5, 0, 4); Tod.vorwaermen(vb); var vt := Node3D.new(); schau.add_child(vt); vt.position = p + Vector3(0, 1.6, 9); Tracht.vorwaermen(vt, u)
		for k in _TREFF: k.call(l)
		for a in ["blut", "funken", "saft", "staub", "heil", "platsch", "seele", "schatten", "feuer"]: fx(a, p + Vector3(0, 1, 3))
		for d in [{"art": "truhe", "id": "x"}, {"art": "brett", "id": "x"}, {"art": "eingang", "id": "hoehle"}, {"art": "eingang", "id": "grab"}, {"art": "eingang", "id": "krypta"}, {"art": "eingang", "id": "mine"}, {"art": "mond", "id": "x"}, {"art": "pflanze", "id": "x"}, {"art": "ei", "id": "kreis"}]: d["p"] = p + Vector3(-3, 0, 6); _baue(d); l.append(d.n3)
		var fn := 0; for d in Fundorte.orte():
			if d.id.left(2) in ["ww", "wt", "wm"] and not d.id in ["ww0", "wt0", "wm0"]: continue
			var e: Dictionary = d.duplicate(); e.p = p + Vector3((fn % 9 - 4) * 1.4, 0, 6.0 + fn / 9 * 1.6); _baue(e); l.append(e.n3); fn += 1; if fn % 5 == 0: await get_tree().process_frame
		var to := _tornado(); schau.add_child(to); to.position = p + Vector3(0, 0, 40); held.kyaw = PI; held.kpitch = -0.1; wetter.vorfuehren(p + Vector3(2, 0, 7)); Efk.vorfuehren(p + Vector3(0, 0.5, 6)); zauber.vorfuehren(p + Vector3(-1, 0.5, 6)); ball.vorfuehren(p + Vector3(1, 0.3, 6)); glanz.vorfuehren(p + Vector3(0, 1.0, 6)); stimmung.alles(p + Vector3(0, 1, 5)); var orte := [[Vector3(14, 0, 26), 12.0], [Vector3(14, 0, 26), 23.0]]
		for z in W.ORD: var c = W.dorf(z); orte.append([Vector3(c.v[0] + 8, 0, c.v[1] + 20), 12.0 if z != "D" else 22.0])
		for o in orte:
			held.setz(_platz(o[0]) if o[0].z != 26 else p); held.kyaw = PI if o[0].z == 26 else 0.6; u.stunde = o[1]; u.regen = 0.5; W.flut = 0.0; var leer := {"lauf": Vector2.ZERO, "blick": Vector2.ZERO, "renn": false, "schlag": false, "rolle": false, "magie": false, "trank": false}
			held.kd = 4.0; u.schritt(0.02, held.position); u.sofort(held.position); for k in 4: held.schritt(0.02, leer); u.schritt(0.02, held.position); wetter.schritt(0.03); stimmung.schritt(0.02); unsch.visible = k == 1; await get_tree().process_frame
			bal.value += 3.5
		unsch.visible = false; for f in l: f.queue_free()
		wetter.raeumen(); Efk.raeumen(); zauber.raeumen(); ball.raeumen(); glanz.raeumen(); zuege.raeumen(); for c in stimmung.luft.values(): c.emitting = false
		ringe.clear(); W.kerker = null; u.regen = 0.0; u.blitz = 0.0; held.wackel = 0.0; u.stunde = float(S.d.stunde)
	schau.queue_free(); await get_tree().process_frame; bal.value = 100.0; setz_takt(9 if int(S.d.opt.get("rate", 0)) == 30 else 0)
var _TREFF := [func(l: Array): l[0].blitz(true), func(l: Array): l[1].geist(), func(l: Array): for f in l: if f.mensch: f.gib("w_schwert"); f.gib("schild_0", "shield"); return]

func setz_qual(q: int) -> void: auto_qual = false; u.setz_qual(q)

# ── Titel, Anfang, Ende ──
func titel() -> void:
	zustand = "titel"; var z = W.dorf("E"); held.setz(Vector3(z.v[0] + 6, 0, z.v[1] + 26), 2.6); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Ton.lied("L"); ui.titelbild()
# Zurück zum Titelbild: sichern, Verbindung lösen, Verlies verlassen und alles Lebendige wegräumen
func hauptmenue() -> void:
	if zustand in ["titel", "tot", "ende"]: return
	ui.zu(); Engine.time_scale = 1.0; _punkt_jetzt(); sichern()
	if Netz.offen() or Netz.sucht or Netz.dienst.laeuft(): Netz.suche(false); Netz.trenne()   # auch ein Beitritt, der noch läuft
	if kerker: _raus()
	_leer_alles(); ui.blende(); titel()
func _leer_alles() -> void:
	for k in leute.keys(): leute[k].queue_free()
	leute.clear(); _leere(); Pferd.weg(self); if hund: hund.queue_free(); hund = null
	partner = null; aktion = null; auftrag = {}
# gemacht: Die Charaktererstellung hat den neuen Spielstand schon angelegt
func beginne(neu: bool, gemacht := false) -> void:
	if ui.menue: ui.menue.queue_free(); ui.menue = null
	if kerker: _raus()
	u.stunde = 9.0 if neu else float(S.d.stunde); S.lesbar = true
	held.brand = 0.0; held.fluch = 0.0; held.fessel = 0.0; held.cd.clear(); _punkt = 0.0
	if neu and not gemacht: S.neu()
	if neu: S.d["tore"] = []
	elif not S.d.has("tore"): Grenznebel.alt(S.d)
	Sprengfels.raeumen(); Sprengfels.da.clear()
	for k in leute.keys(): leute[k].queue_free()
	leute.clear(); _leere(); Pferd.weg(self); zustand = "spiel"; ui.los(); held.st = "frei"; held.ruest()
	var p: Array = S.d.pos; var z = W.dorf("E")
	if p.size() == 3: held.setz(Vector3(p[0], 0, p[1]), p[2])
	else: held.setz(Vector3(z.v[0] + 10, 0, z.v[1] + 34), PI + 0.3)
	held.position = _platz(held.position); oben = held.position; zerst.laden(); u.sofort(oben); Lager.stelle(self)
	if S.d.hund or S.neben("funke") == 2: _hund(held.position)
	Netz.los()
	if S.gerettet: S.gerettet = false; S.sag("Dein Spielstand war beschädigt. Es geht am letzten Checkpoint weiter.", "gross")
	if neu and gemacht and DisplayServer.get_name() != "headless": load("res://skripte/vorspann.gd").new(self).auf()
	elif neu: ui.rede("Schattenklinge", [S.g.vorspann, "Unten liegt Eichenbrück. Irgendwer dort hat immer ein Problem, und Probleme sind das Einzige, wovon du je gelebt hast."])
	elif not ui.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
# Beute, Auftrag und Speichern verteilen sich auf mehrere Bilder, statt alle in den Moment des Sieges zu fallen
var _gleich: Array[Callable] = []; var _gleicht := 0.0
func gleich(c: Callable) -> void: _gleich.append(c)
func _alles_gleich() -> void: while _gleich.size(): (_gleich.pop_front() as Callable).call()
func sichern_bald() -> void: if _gleicht <= 0.0: _gleicht = 1.2
func sichern(melde := "") -> void:
	if zustand == "film" and film is Betrachter: return
	_gleicht = 0.0; _alles_gleich()
	var p := oben; S.d.pos = [p.x, p.z, held.yaw]; S.d.stunde = u.stunde; S.speichern(melde)
# Nach jedem geschafften Auftrag: eigener Speicherpunkt. Mehrere im selben Moment zählen einmal
var _punkt := 0.0
func checkpoint() -> void: if _punkt <= 0.0: _punkt = 1.6
func _punkt_takt(dt: float) -> void:
	if _punkt <= 0.0: return
	_punkt -= dt; if _punkt > 0.0: return
	if zustand == "titel": return
	if zustand in ["tot", "film"] or held.st == "tod": _punkt = 0.5; return      # erst wenn der Held wieder steht
	_punkt = 1.0; _punkt_jetzt()
# Ein fälliger Checkpoint sofort, etwa vor dem Wechsel ins Titelbild
func _punkt_jetzt() -> void: if _punkt > 0.0: _punkt = 0.0; sichern_vor(); S.punkt()
func sichern_vor() -> void: _gleicht = 0.0; _alles_gleich(); S.d.pos = [oben.x, oben.z, held.yaw]; S.d.stunde = u.stunde
func punkt_laden() -> void:
	ui.zu(); if S.punkt_stand().is_empty(): S.sag("Der Checkpoint lässt sich nicht lesen. Deine Reise geht weiter wie bisher.", "boese"); return
	if kerker: _raus()
	S.punkt_laden(); ui.blende(); beginne(false); S.sag("Letzter Checkpoint", "gross")
func _notification(w: int) -> void:
	if held == null or not bereit: return
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST:
		if zustand in ["spiel", "menue", "rede"]: _punkt_jetzt(); sichern(); S.warte()
	elif w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if zustand == "spiel": ui.pause()
		elif zustand == "menue": ui.zu()
		elif zustand == "rede": ui.weiter()
		elif zustand == "titel": get_tree().quit()
# Der letzte Schlag gegen einen Boss läuft kurz in Zeitlupe
func _zeitlupe(_w, dauer: float) -> void:
	Engine.time_scale = 0.3; await get_tree().create_timer(dauer * 0.5, true, false, true).timeout; Engine.time_scale = 1.0
func held_tot() -> void:
	zustand = "tot"; await get_tree().create_timer(2.6).timeout
	if kerker is Riesenhoehle and kerker.bleibt(): _am_feuer("Du wachst an deinem Lagerfeuer auf." if kerker.lager_da() else "Du kommst in der Tiefe wieder zu dir."); return
	S.d.hp = S.max_hp() * 0.6; var v := int(int(S.d.gold) * 0.1); S.d.gold = int(S.d.gold) - v
	if kerker: _raus()
	# Aufwachen im nächsten Dorf, das der Held schon besucht hat. Eichenbrück kennt er immer
	var b := W.dorf("E"); var bd := 1e9
	for z in W.info.zonen + W.info.get("weiler", []) + W.info.get("staedte", []):
		var d := Vector2(z.v[0] - held.position.x, z.v[1] - held.position.z).length(); if d < bd and (z.id in S.d.orte or z.id == "E"): bd = d; b = z
	var wo: Array = b.markt if b.has("markt") else [b.v[0] + 8, b.v[1] + 20] if b.r > 40 and not b.id == "wHS" else b.v
	_leere(); ui.blende(); held.setz(_platz(Vector3(wo[0], 0, wo[1]))); oben = held.position; u.sofort(oben); held.st = "frei"; held.fluch = 0; zustand = "spiel"; S.sag("Du wachst in %s auf. %d Gold fehlen." % [b.get("dorf", b.get("name", "")), v]); sichern()
# In die Tiefe gestürzt: tot, weiter geht es am letzten Lagerfeuer der Höhle
func sturz() -> void:
	zustand = "tot"; held.visible = false; await get_tree().create_timer(2.2).timeout
	_am_feuer("Du bist in die Tiefe gestürzt.")
func _am_feuer(satz: String) -> void:
	var v := int(int(S.d.gold) * 0.1); S.d.gold = int(S.d.gold) - v; S.d.hp = S.max_hp() * 0.6; ui.blende(); held.visible = true; held.setz(kerker.lager(), 0.0); held.st = "frei"; held.fluch = 0.0; zustand = "spiel"
	for w in wesen: if w.lebt() and w.st == "jagd": w.st = "ruhe"
	S.sag(satz, "boese"); S.sag(("Du kommst am letzten Lagerfeuer zu dir. %d Gold fehlen." if kerker.lager_da() else "Kein Lagerfeuer brennt, also beginnst du von vorn. %d Gold fehlen.") % v); sichern()
func splitter() -> int:
	var n := 0; for z in S.ZID: if int(S.d.q[z]) >= 4: n += 1
	return n

# ── Hilfen ──
func _platz(p: Vector3, r := 0.6) -> Vector3:
	for i in 60: var a := i * 2.4; var d := sqrt(float(i)) * 1.1; var q := Vector3(p.x + cos(a) * d, 0, p.z + sin(a) * d); if W.frei(q.x, q.z, r) and W.steil(q.x, q.z) > 0.8: q.y = W.H(q.x, q.z); return q
	return Vector3(p.x, W.H(p.x, p.z), p.z)
func setze(k: String, p: Vector3, im_kerker := false) -> Wesen:
	var w := Wesen.new(self, k, p); if randf() < 0.05 + 0.0025 * mini(w.stufe, 30) and w.a.has("xp") and w.stufe > 2: w.setz_stufe(w.stufe + 2, true)
	add_child(w); wesen.append(w); w.set_meta("k", im_kerker); return w
func ding(d: Dictionary) -> Dictionary: dinge.append(d); return d
func naechster(p: Vector3, r: float, yaw: float, dot: float):
	var b = null; var bd := 1e9; var v := Vector3(sin(yaw), 0, cos(yaw))
	for w in wesen:
		if not w.lebt() or (w.a.has("tier") and not w.a.has("scheu")): continue
		var q: Vector3 = w.position - p; q.y = 0; var d: float = q.length() - w.rad
		if d < r and (d < 0.6 or q.normalized().dot(v) > dot): var s: float = d * (1.4 - q.normalized().dot(v)) + (4.0 if w.st in ["ruhe", "geh"] else 0.0); if s < bd: bd = s; b = w
	return b
var _klingenrat := -99.0
signal held_getroffen(n: float, von: Vector3)
# Ein Treffer des Helden: Kritisches, Wirkungen der Klinge, Fähigkeiten
func schlag(q, n: float, von: Vector3, wucht := 0.0, klinge := false) -> void:
	var kr := randf() < S.krit(); if kr: n *= 1.8
	if S.rang("hinrichten") > 0 and q.hp < q.mhp * 0.25: n *= 1.0 + 0.15 * S.rang("hinrichten")
	if klinge and q is Wesen and q.a.has("nurzauber"):
		fx("schatten", q.position + Vector3(0, q.hoch * 0.6, 0)); Ton.bei("fluester", q.position, 0.7); ui.zahl(q.position + Vector3(0, q.hoch, 0), "Nur Zauber!", Color(0.6, 0.8, 1.0)); q.zorn = 12.0; if q.st == "ruhe": q.st = "jagd"
		if zeit - _klingenrat > 12.0: _klingenrat = zeit; S.sag("Die Klinge fährt durch ihn hindurch. Nur Zauber treffen einen Geist.", "gross")
		return
	q.krit_ = kr; q.treffer(n, von, true, wucht); q.krit_ = false; if kr: held.wackel = maxf(held.wackel, 0.4)
	if not klinge: return
	for e in S._wirk: match e:
		"brand", "drache": q.zauber("brand")
		"frost": q.zauber("frost")
		"saug": S.d.hp = minf(S.max_hp(), S.d.hp + minf(n * 0.10, S.max_hp() * 0.05))
		"mana": S.d.mp = minf(S.max_mp(), S.d.mp + 5.0)
		"blitz":
			for w in wesen: if w != q and w.lebt() and not w.a.has("tier") and w.position.distance_to(q.position) < 6.0: zauber._bogen(0, q.position + Vector3(0, q.hoch * 0.6, 0), w.position + Vector3(0, w.hoch * 0.6, 0)); w.treffer(n * 0.4, q.position); break
func hieb(hd: Held, rund := false) -> void:
	var satz := hd.st == "satz"; var w: Dictionary = S.waffe(); var v := Vector3(sin(hd.yaw), 0, cos(hd.yaw)); var n: float = S.schaden() * (2.1 if rund else 1.5 if satz else 1.0) * randf_range(0.9, 1.12); var weit := minf(1.3, float(w.r) * 0.5)
	Mini.hieb(self, held.position); var traf := false; var feind := false; var eng := -2.0 if rund else 0.0 if satz else 0.82 if w.art == "stich" else 0.25
	for q in wesen.duplicate():
		if not q.lebt(): continue
		var d: Vector3 = q.position - hd.position; d.y = 0
		if q.st == "jagd" and d.length() < 8: feind = true
		if d.length() < (clampf(float(w.r) * 1.2, 2.9, 4.2) if rund else float(w.r)) + q.rad and (d.normalized().dot(v) > eng or d.length() < 0.9 + q.rad): traf = true; schlag(q, n * (1.7 if hd.gegen > 0.0 else 1.0) * (1.35 if q.art in w.get("gut", []) else 1.0), hd.position, 0.5 if rund else 0.6 if satz else 0.0, true)
	if traf: hd.gegen = 0.0
	if not feind:
		for q in leute.values():
			var d: Vector3 = q.position - hd.position; d.y = 0
			if (q.lebt() or q.geist) and d.length() < minf(4.0, float(w.r)) + 0.3 and d.normalized().dot(v) > maxf(eng, 0.45): q.treffer(n, hd.position); traf = true
	var wt := String(S.waffending().typ); var kraft := 2.0 if rund or satz or wt in ["hammer", "zweihammer", "grossaxt"] else 1.0
	if kerker: kerker.hieb(hd.position); traf = kerker.schlag_an(hd.position + v * weit * (0.4 if rund else 0.8), 1.9 if rund else 1.05, kraft, rund) or traf
	elif w.art != "bogen":
		# erst der Schaden, dann der Stoß: sonst flöge die Kiste davon, bevor die Klinge sie trifft
		if zerst.hieb(hd.position + v * weit, 1.9 if rund else 1.25, wt, v, rund, not traf): traf = true
		if lose.stoss(held.position + v * 1.1, 1.0, 110.0 + 50.0 * hd.kombo, v): Ton.spiel("holzstoss", 0.5)
	if traf: hd.wackel = maxf(hd.wackel, 0.28 if hd.kombo < 2 else 0.45); S.d.mp = minf(S.max_mp(), S.d.mp + 2.0)
func geschoss(p: Vector3, yaw: float, ziel, n: float, vom_held: bool, art := "schatten", zp = null, el := "", rg := 0) -> void:
	if art in ["pfeil", "feuerpfeil"]:
		var pf := MeshInstance3D.new(); pf.mesh = zauber.pfeilmesh; pf.scale = Vector3.ONE * 1.25; var kn := Node3D.new(); kn.add_child(pf); pf.rotation.x = -PI / 2; add_child(kn); kn.position = p; var vv := Vector3(sin(yaw), 0, cos(yaw)) * 34.0
		if art == "feuerpfeil": kn.add_child(u.leuchtpunkt(Zauber.farben()[1], 1.1))
		if ziel: var r: Vector3 = ziel.position + Vector3(0, ziel.hoch * 0.6, 0) - p; vv = r.normalized() * 34.0 if absf(angle_difference(atan2(r.x, r.z), yaw)) < 0.5 else vv
		else: vv.y = clampf(held.kpitch + 0.1, -0.5, 0.5) * 20.0
		kn.look_at(p - vv); geschosse.append({"n": kn, "v": vv, "t": 0.0, "z": null, "d": n, "h": true, "art": art}); return
	if vom_held and art == "schatten":
		var b := ball.neu(el, (0.75 if rg == 0 else 1.0 + 0.10 * rg)); b.position = p; geschosse.append({"n": b, "v": Vector3(sin(yaw), 0, cos(yaw)) * 21.0, "t": 0.0, "z": ziel, "d": n, "h": true, "art": "ball", "el": el, "rg": rg, "w": null}); return
	if art == "fels":
		var fe := MeshInstance3D.new(); fe.mesh = zauber.brocken[0].multimesh.mesh; var kn := Node3D.new(); kn.add_child(fe); fe.position.y = -0.1; kn.scale = Vector3.ONE * 0.75; add_child(kn); kn.position = p; var ziel_: Vector3 = zp if zp != null else p + Vector3(sin(yaw), 0, cos(yaw)) * 9.0; var fz := clampf(p.distance_to(ziel_) / 13.0, 0.45, 1.5); var fv := (ziel_ + Vector3(0, 0.9, 0) - p) / fz; fv.y += 7.0 * fz; geschosse.append({"n": kn, "v": fv, "t": 0.0, "z": null, "d": n, "h": false, "art": art}); return
	if Zuege.DING.has(art):
		# geworfene Dinge fliegen im Bogen und überschlagen sich
		var dg := MeshInstance3D.new(); dg.mesh = Figur.ding(Zuege.DING[art][0]); var kn := Node3D.new(); kn.add_child(dg); kn.scale = Vector3.ONE * float(Zuege.DING[art][1]); dg.position = -dg.mesh.get_aabb().get_center(); add_child(kn); kn.position = p; kn.rotation.y = yaw; var ziel_: Vector3 = (zp if zp != null else p + Vector3(sin(yaw), 0, cos(yaw)) * 9.0) + Vector3(0, 1.0, 0); var fz := clampf(p.distance_to(ziel_) / (19.0 if art == "messer" else 13.0), 0.25, 1.4); var fv := (ziel_ - p) / fz; fv.y += 7.0 * fz; geschosse.append({"n": kn, "v": fv, "t": 0.0, "z": null, "d": n, "h": false, "art": art}); return
	var c: Color = Zuege.FARBE.get(art, Color(0.7, 0.25, 1)); var l: Node3D = u.leuchtpunkt(c, 1.5); add_child(l); l.position = p; var k: Node3D = u.leuchtpunkt(Color(1, 1, 1, 0.9), 0.5); l.add_child(k); var v := Vector3(sin(yaw), 0, cos(yaw)) * (21.0 if vom_held else 11.5)
	if zp != null: v.y = (zp.y + 1.2 - p.y) / maxf(0.3, p.distance_to(zp) / 11.5)
	geschosse.append({"n": l, "v": v, "t": 0.0, "z": ziel, "d": n, "h": vom_held, "art": art})
func ring(dauer: float, ende: Callable) -> void:
	# Zeitgeber eines angekündigten Angriffs. Am Boden ist nichts zu sehen, die Ausholbewegung warnt
	ringe.append({"t": 0.0, "d": dauer, "e": ende})
func fx(art: String, p: Vector3) -> void:
	if p.distance_to(held.position) > 45: return
	if not _fx.has(art):
		var o := {"blut": [Color(0.5, 0.02, 0.02), 10, 0.5, 3.0, 0.06, -9.0], "funken": [Color(1, 0.75, 0.3), 12, 0.4, 5.0, 0.04, -9.0], "saft": [Color(0.3, 0.6, 0.1), 12, 0.5, 3.0, 0.08, -9.0], "splitter": [Color(0.62, 0.45, 0.27), 14, 0.7, 4.5, 0.09, -9.0], "staub": [Color(0.5, 0.45, 0.4, 0.6), 18, 1.1, 2.6, 0.5, -0.6], "heil": [Color(0.5, 1, 0.5), 18, 1.0, 1.0, 0.08, 1.5], "platsch": [Color(0.8, 0.9, 1, 0.7), 8, 0.4, 2.0, 0.07, -9.0], "seele": [Color(0.5, 0.75, 1), 26, 1.6, 1.4, 0.09, 1.6], "schatten": [Color(0.65, 0.2, 1), 20, 0.6, 4.0, 0.12, 0.0], "feuer": [Color(1, 0.45, 0.1), 26, 0.8, 5.0, 0.22, -3.0]}[art] as Array; _fx[art] = [0, []]
		for i in 3:
			var c := CPUParticles3D.new(); c.emitting = false; c.one_shot = true; c.explosiveness = 1.0; c.amount = o[1]; c.lifetime = o[2]; c.direction = Vector3.UP; c.spread = 75; c.initial_velocity_min = o[3] * 0.4; c.initial_velocity_max = o[3]; c.gravity = Vector3(0, o[5], 0); c.scale_amount_min = 0.5; c.scale_amount_max = 1.4; var q := QuadMesh.new(); q.size = Vector2(o[4], o[4]); var m := StandardMaterial3D.new(); m.shading_mode = 0; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = 1; m.albedo_color = o[0]; m.albedo_texture = u._punkt(); if art in ["funken", "heil", "seele", "schatten", "feuer"]: m.blend_mode = 1
			q.material = m; c.mesh = q; c.scale_amount_curve = _kurve(); c.layers = 4; c.cast_shadow = 0; add_child(c); _fx[art][1].append(c)
	var e: Array = _fx[art]; var c: CPUParticles3D = e[1][e[0] % 3]; e[0] += 1; c.position = p; c.restart()
var _ku: Curve
func _kurve() -> Curve:
	if _ku == null: _ku = Curve.new(); _ku.add_point(Vector2(0, 1)); _ku.add_point(Vector2(1, 0))
	return _ku

# ── Bewohner ──
var _stellen := {}
# Gegenstände im Umkreis eines Ortes, beim Laden vorbereitet
var _umk := {}
func _umkreis(z: Dictionary) -> Array:
	if not _umk.has(z.id): var x := float(z.v[0]); var y := float(z.v[1]); _umk[z.id] = W.info.obj.filter(func(q): return absf(q[1] - x) < 95.0 and absf(q[3] - y) < 95.0 and Vector2(q[1] - x, q[3] - y).length() < 95.0)
	return _umk[z.id]
func _finde(z: Dictionary, namen: Array) -> Array:
	var k: String = z.id + str(namen); if _stellen.has(k): return _stellen[k]
	var o := []
	for q in _umkreis(z):
		for n in namen: if (q[0] as String).contains(n): o.append(Vector3(q[1], q[2], q[3])); break
	_stellen[k] = o; return o
func _dorfdaten(k: String) -> Dictionary:
	if k == "H": var p = W.ort("hub"); return {"id": "H", "v": [0, 0], "r": 34, "haus": p.haus, "dorf": "Kreuzweg", "name": "Kreuzweg"}
	for w in W.info.get("weiler", []): if w.id == k: return w
	var st := Stadt.ort(k); return st if not st.is_empty() else W.dorf(k)
func tuer(b: Dictionary) -> Vector3:
	if b.has("tuer"): return Vector3(b.tuer[0], 0, b.tuer[1])
	var z := _dorfdaten(b.z); var hs: Array = z.haus.filter(func(x): return x.has("tx")); var i: Dictionary = hs[absi(hash(b.id)) % hs.size()]; return Vector3(i.tx, 0, i.tz)
func _haus(z: Dictionary, t: String) -> Dictionary:
	for q in z.haus: if (q.n as String).contains(t): return q
	return z.haus[0]
func platz_fuer(b: Dictionary, tun: String) -> Array:
	# -> [Ort, Bewegung, Blickziel, Werkzeug]
	if tun == "arbeit" and zerst: var he: Array = zerst.helfer(b, b.z); if he.size(): return he
	if b.has("anker"): var sp := Stadt.platz(self, b, tun); if sp.size(): return sp
	var z := _dorfdaten(b.z); var c := Vector3(z.v[0], 0, z.v[1]); var hh: int = absi(hash(b.id)); var be: String = b.get("beruf", "")
	if tun == "schlaf": return [tuer(b), "steh", null]
	if tun == "arbeit" and b.has("tu") and be != "schmied": return [_platz(c + Vector3(b.tu[0], 0, b.tu[1])), b.tu[2], null, b.tu[3]]
	if tun == "mittag" and be != "wache": var a := hh % 12 / 12.0 * TAU; var q := c + Vector3(cos(a), 0, sin(a)) * (3.6 + hh % 3); return [_platz(q, 0.35), ["steh2", "steh3", "steh"][hh % 3] if not b.has("frau") else ["stehf", "stehf2"][hh % 2], c]
	if tun == "abend" and be not in ["wache", "wirt", "priester"]:
		var t := _haus(z, "taverne" if b.z in ["E", "H", "F"] else "tempel" if b.z == "B" else "bhalle" if b.z == "S" else "chaus"); var m := Vector3(t.tx, 0, t.tz); var v := (m - Vector3(t.x, 0, t.z)).normalized(); var a := hh % 9 / 9.0 * TAU; var q := m + v * 5.0 + Vector3(cos(a), 0, sin(a)) * 2.6; return [_platz(q, 0.35), ["jubel", "steh2", "steh3", "steh2"][hh % 4] if not b.has("frau") else ["stehf2", "jubel", "stehf"][hh % 3], m + v * 5.0]
	match be:
		"amt": var t := _haus(z, "halle" if b.z != "B" else "tempel"); var m := Vector3(t.tx, 0, t.tz) + (Vector3(t.tx - t.x, 0, t.tz - t.z)).normalized() * 2.5; return [_platz(m), "stehf" if b.has("frau") else "bet" if b.has("geist") else "steh", null]
		"wache":
			if b.has("uebt"): return [_platz(c + Vector3(b.steht[0], 0, b.steht[1])), ["hieb", "hieb2", "zwei"][hh % 3] if tun in ["arbeit", "abend"] else "wache", Vector3(b.uebt[0], 0, b.uebt[1])]
			if b.has("fest"): return [_platz(c + Vector3(b.steht[0], 0, b.steht[1])), "wache", null]
			var a := randf() * TAU; return [_platz(c + Vector3(cos(a), 0, sin(a)) * z.r * randf_range(0.35, 0.95)), "wache", null]
		"haendler": var t := _haus(z, "markt" if b.z != "D" else "chaus_2"); var m := Vector3(t.tx, 0, t.tz) + Vector3(t.tx - t.x, 0, t.tz - t.z).normalized() * 1.2; return [_platz(m), "stehf2" if b.has("frau") else "steh2", null]
		"wirt": var t := _haus(z, "taverne"); return [_platz(Vector3(t.tx, 0, t.tz) + Vector3(t.tx - t.x, 0, t.tz - t.z).normalized() * 1.5), "steh2", null]
		"schmied": var t := _haus(z, "schmiede"); var m := _platz(Vector3(t.tx, 0, t.tz) + Vector3(t.tx - t.x, 0, t.tz - t.z).normalized() * 2.2); var am := Schmiedekunst.platz(self, b.id, Vector2(t.tx, t.tz), Vector2(t.x, t.z), m); return [am[1], "schmied", am[2], "zeug_hammer"] if am.size() else [m, "steh2", null]
		"bauer", "saat", "beeren":
			var f: Array = W.info.felder.filter(func(q): return Vector2(q[0] - c.x, q[1] - c.z).length() < 100); var m := c + Vector3(30, 0, 30)
			if f.size(): var q = f[hh % f.size()]; m = Vector3(q[0], 0, q[1])
			m += Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)); return [_platz(m), {"bauer": "ernte", "saat": "saat", "beeren": "beeren"}[be], null, "zeug_hoe" if be == "bauer" else ""]
		"holz": var l := _finde(z, ["woodcord", "wood_pile", "plank"]); var m: Vector3 = l[hh % l.size()] if l.size() else c + Vector3(20, 0, 0); return [_platz(m), "holz", m, "zeug_axe"]
		"erz": var l := _finde(z, ["stone_pile", "blocks"]); var m: Vector3 = l[hh % l.size()] if l.size() else c + Vector3(24, 0, 0); return [_platz(m), "erz", m, "zeug_pick"]
		"bau": var l := _finde(z, ["wheel", "handcart", "wagon", "crate"]); var m: Vector3 = l[hh % l.size()] if l.size() else c + Vector3(-14, 0, 9); return [_platz(m), "bau", m, "zeug_hammer"]
		"fischer":
			var s = W.ort("see" if b.z == "E" else "teich")
			if b.z == "S": return [_platz(c + Vector3(14, 0, 12)), "steh2", null]
			var m := c + (Vector3(s.x, 0, s.z) - c).normalized() * 60.0; return [_platz(m), "steh2", null]
		"magd": var l := _finde(z, ["well", "waterbin", "basket", "hay", "food"]); var m: Vector3 = l[randi() % l.size()] if l.size() else c; return [_platz(m), ["stehf", "beeren", "stehf2"][randi() % 3], m, "zeug_basket" if randf() < 0.0 else ""]
		"priester": var t := _haus(z, "tempel" if b.z == "B" else "kaserne"); return [_platz(Vector3(t.tx, 0, t.tz) + Vector3(t.tx - t.x, 0, t.tz - t.z).normalized() * 2.0), "bet", null]
		"laterne":
			var l: Array = u.lampen.filter(func(q): return Vector2(q.x - c.x, q.z - c.z).length() < 70); return [_platz(l[randi() % l.size()] if l.size() else c), "steh", null]
	var a2 := randf() * TAU; return [_platz(c + Vector3(cos(a2), 0, sin(a2)) * z.r * randf_range(0.1, 0.75)), "stehf" if b.has("frau") else "steh2", null]
func _bewohner() -> void:
	# Städter erscheinen einzeln rund um den Helden, nicht die ganze Stadt auf einmal
	if kerker == null: Stadt.schilder(self, held.position)
	for b in Stadt.volk():
		var p := Vector2(held.position.x, held.position.z); var da := leute.has(b.id)
		if da:
			var n = leute[b.id]; if n.b.has("innen"): continue
			if kerker != null or p.distance_to(Vector2(n.position.x, n.position.z)) > 135.0: n.queue_free(); leute.erase(b.id)
		elif kerker == null and p.distance_to(Stadt.anker(b)) < 72.0:
			if S.d.tot.has(b.id) and (int(S.d.tot[b.id]) < 0 or int(S.d.tag) < int(S.d.tot[b.id])): continue
			var n := Buerger.new(self, b); add_child(n); leute[b.id] = n; return
	for b in Leute.L:
		var z := _dorfdaten(b.z); var d := Vector2(z.v[0] - held.position.x, z.v[1] - held.position.z).length(); var da := leute.has(b.id)
		if kerker == null and d < 125 and not da:
			if S.d.tot.has(b.id) and (int(S.d.tot[b.id]) < 0 or int(S.d.tag) < int(S.d.tot[b.id])): continue
			var n := Buerger.new(self, b); add_child(n); leute[b.id] = n; return
		elif da and (d > 150 or kerker != null): leute[b.id].queue_free(); leute.erase(b.id)
# Zeugen holen die Wachen: eine Zeit lang kommen sie aus dem ganzen Dorf
var _alarm := -1.0
func untat(b: Buerger, was: String) -> void:
	# Ärger gibt es nur, wenn es jemand gesehen hat. Überlebt das Opfer, zeigt es die Tat später selbst an.
	var z = zeuge(b.position, b); if z != null: _alarm = zeit + 75.0
	if was == "mord":
		b.remove_meta("anzeige")
		if z != null:
			S.verbrechen(b.b.z, 130 if not b.wache else 180, "Mord")
			if z.b.get("beruf", "") != "kind": ui.ruf(z, ["Mord! MORD!", "Ich hab alles gesehen!", "Wachen! Hierher!"].pick_random())
		else: S.sag("Niemand hat etwas gesehen.", "boese")
		S.d.getoetet = int(S.d.getoetet) + 1; S.d.unschuldig = int(S.d.unschuldig) + 1; var einzig: bool = not b.wache
		S.d.tot[b.id] = -1 if einzig else int(S.d.tag) + 2; S.fund(randi_range(4, 16)); S.erfahrung(5)
		if einzig: S.sag("%s ist tot und kommt nicht zurück." % b.b.n, "boese"); if b.id in S.ZID.map(func(z): return S.g.auftrag[z].giver): S.sag("Der Auftrag steht jetzt am Aushang.", "auftrag")
		sichern()
	elif z == null:
		if not b.has_meta("anzeige"): b.set_meta("anzeige", zeit + 30.0)
	elif b.st != "flucht" and not b.wache or was == "angriff" and randf() < 0.3: b.remove_meta("anzeige"); S.verbrechen(b.b.z, 25, "Angriff")
	if z == null: return
	for q in leute.values(): if q != b and q.position.distance_to(b.position) < 26 and sieht(q, b.position): q.angst()
# Kann diese Person die Stelle sehen? Schlafende, Geister und Leute hinter Wänden nicht; was im Rücken passiert, nur aus der Nähe
func sieht(b: Buerger, p: Vector3) -> bool:
	if not b.lebt() or b.geist or b.liegt or not b.visible: return false
	var d := p - b.position; if absf(d.y) > 6.0: return false
	d.y = 0; var l := d.length(); var weit := 9.0 if kerker != null else lerpf(16.0, 28.0, u.tag()); if l > weit: return false
	if l > 7.0 and d.normalized().dot(Vector3(sin(b.yaw), 0, cos(b.yaw))) < -0.2: return false
	if kerker is Innen: return kerker._frei_linie(Vector2(b.position.x - kerker.o.x, b.position.z - kerker.o.z), Vector2(p.x - kerker.o.x, p.z - kerker.o.z))
	var a := b.position + Vector3(0, 1.55, 0); var e := p + Vector3(0, 1.2, 0); var n := int(l / 0.4)
	for i in range(2, n - 1): if W.fest(a.lerp(e, float(i) / n)): return false
	return true
func zeuge(p: Vector3, ausser = null):
	var best = null; var bd := 1e9
	for b in leute.values(): if b != ausser: var d: float = b.position.distance_squared_to(p); if d < bd and sieht(b, p): bd = d; best = b
	return best
# Kampf gegen Räuber und Monster: Was dabei zu Bruch geht oder wer dabei einen Streifhieb abbekommt, ist kein Verbrechen.
var _not_p := Vector3(1e6, 0, 0); var _not_t := -99.0; var _not_sag := -999.0
func feind_nah(p: Vector3, r: float) -> bool:
	for w in wesen: if w.lebt() and not w.a.has("zahm") and w.art != "jaeger" and w.st in ["jagd", "angriff", "wurf", "aus", "block", "getroffen"] and w.position.distance_squared_to(p) < r * r: return true
	return false
func notlage(p: Vector3, r := 20.0) -> bool:
	if ereig and ereig.id == "ueberfall" and ereig.s == 1 and ereig.x.has("m") and Vector2(ereig.x.m.x - p.x, ereig.x.m.z - p.z).length() < 75.0: return true
	return feind_nah(p, r) or zeit - _not_t < 10.0 and _not_p.distance_to(p) < r * 1.5
func verziehen() -> void:
	if zeit - _not_sag > 180.0: _not_sag = zeit; S.sag("Im Kampf geht etwas zu Bruch. Das nimmt dir hier niemand übel.")
func anzeige(b: Buerger) -> void:
	b.remove_meta("anzeige"); _alarm = zeit + 75.0; S.verbrechen(b.b.z, 25, "Angriff"); S.sag("%s hat dich angezeigt." % b.b.n, "boese")
func verhaftung(b: Buerger, d: float) -> bool:
	if zeit < _verh or d > 3.4 or held.st == "schlag" or zustand != "spiel" or b.hp < b.mhp: return false
	var k := int(S.d.kopfgeld[Leute.tal(b.b.z)]); if k <= 0: return false
	_verh = zeit + 40.0; partner = b
	ui.rede(b.b.n, [["Halt! Auf dich sind %d Gold ausgesetzt. Kommst du freiwillig mit?" % k, ["%d Gold zahlen" % k if int(S.d.gold) >= k else "Alles geben, was ich habe (%d Gold)" % S.d.gold, func():
		var g := mini(k, int(S.d.gold)); S.d.gold = int(S.d.gold) - g; S.d.kopfgeld[Leute.tal(b.b.z)] = 0 if g >= k * 0.6 else k - g; S.sag("Du hast %d Gold gezahlt." % g); _beruhige()], ["Ins Gefängnis gehen (zwei Tage, die Hälfte der Beute weg)", func():
		for s in S.d.stoff: S.d.stoff[s] = int(int(S.d.stoff[s]) * 0.5)
		S.d.tag = int(S.d.tag) + 2; S.d.kopfgeld[Leute.tal(b.b.z)] = 0; S.ruf(4); u.stunde = 8.0; S.sag("Zwei Tage später. Die Suppe war dünn.", "gross"); _beruhige()], ["Dann hol mich doch.", func(): pass]]]); return true
func _beruhige() -> void:
	for q in leute.values(): if q.lebt(): q.st = "frei"; q.hp = q.mhp; q.plan()

# ── Gespräche ──
func sprich(b: Buerger) -> void:
	if beg.sprich(b) or kerker is Innen and kerker.sprich(b): return
	partner = b; b.st = "rede"; b.t = 0.0; var id := b.id; var d := S.d; var wer := {"id": id, "seed": absi(hash(id)), "hoehe": 1.6 if b.b.beruf == "kind" else 1.25 if b.b.has("frau") else 0.85}; var n: String = b.b.n
	if int(d.ruf) < -45 and not b.wache and not b.geist and not b.b.has("suehne") and randf() < 0.5: ui.rede(n, ["Bitte. Nimm, was du willst, aber geh."], Callable(), wer); return
	for z in S.ZID: if S.g.auftrag[z].giver == id: _haupt_rede(z, n, wer); return
	if id == "mina":
		var pu := int(d.puppe); ui.rede(n, S.g.rede.mina["0"] if pu == 0 else S.g.rede.mina1 if pu == 1 else S.g.rede.mina2, func(_a): if pu == 1: d.puppe = 2; S.ruf(15); S.erfahrung(60); Ton.spiel("quest"); S.sag("Lotte ist wieder zu Hause.", "gross"), wer); return
	for k in S.g.neben:
		var q: Dictionary = S.g.neben[k]
		if q.giver != id or S.neben(k) == 3: continue
		var s := S.neben(k); ui.rede(n, [q.ask, q.wait, q.end][s], func(a): _neben_rede(k, s, a), wer); return
	if Neben.sprich(self, b, wer): return
	var z: Array = []; if S.g.rede.has(id): z = S.g.rede[id]["0"]
	elif Leute.REDE.has(id): z = Leute.REDE[id]
	elif b.b.has("spruch"): z = [b.b.spruch[randi() % b.b.spruch.size()]]
	else: z = Leute.REDE.wache if b.wache else [S.g.rufe[b.b.get("rufe", "folk")][randi() % 3]]
	z = z.duplicate(); var w := []
	if id == "e3" and "kuchen" in d.eier and not "kuchen2" in d.eier: ui.rede(n, ["Du hast ihn GEFUNDEN! Und … angebissen. Na gut. Ein Stück Kuchen ist ein Stück Vertrauen."], func(_a): _ei("kuchen2", "Kuchenfrieden"); S.nimm("trank", 2), wer); return
	if b.b.has("laden") and Stadt.handelt(b.b): w.append(["Was hast du zu verkaufen?", func(): ui.laden(n, b.b.laden if b.b.laden is String else id)])
	w.append_array(Stadt.dienste(self, b.b))
	if b.b.has("schmiede"): w.append(["Ich will etwas schmieden.", func(): ui.schmiede()])
	if b.b.has("suehne"):
		var k := 0; for q in d.kopfgeld: k += int(d.kopfgeld[q])
		var p := maxi(30, k); w.append(["Ich will Buße tun (%d Gold)" % p, func(): _busse(p)])
	if b.b.beruf == "wirt": w.append(["Ein Zimmer bis zum Morgen (8 Gold)", func(): _zimmer()])
	if w.size(): w.append(["Bis bald.", func(): pass]); var l = z.pop_back(); z.append([l] + w)
	ui.rede(n, z, Callable(), wer)
func _busse(p: int) -> void:
	if int(S.d.gold) < p: S.sag("So viel Gold hast du nicht."); return
	S.d.gold = int(S.d.gold) - p
	for q in S.d.kopfgeld: S.d.kopfgeld[q] = 0
	S.ruf(12); S.sag("Eine Last weniger.", "gross"); _beruhige()
func _zimmer() -> void:
	if int(S.d.gold) < 8: S.sag("Zu wenig Gold"); return
	S.d.gold = int(S.d.gold) - 8; _schlafen()
func _schlafen() -> void:
	ui.blende()
	if u.stunde > 7.0: S.d.tag = int(S.d.tag) + 1
	u.stunde = 7.0; S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); held.fluch = 0; S.sag("Ein neuer Morgen", "gross"); sichern(); _beruhige()
func _haupt_rede(z: String, n: String, wer: Dictionary) -> void:
	if z == "F" and int(S.d.q[z]) == 0 and splitter() < 4: ui.rede(n, S.g.rede[S.g.auftrag[z].giver].vor, Callable(), wer); return   # letztes Kapitel erst nach den vier Tälern
	var s := int(S.d.q[z]); ui.rede(n, S.g.rede[S.g.auftrag[z].giver][str(s)], func(a): if s == 0 and str(a) in ["accept", "accept2"] or s == 3: haupt_schritt(z, str(a) == "accept2"), wer)
func haupt_schritt(z: String, gierig := false) -> void:
	var d := S.d
	if int(d.q[z]) == 0:
		d.q[z] = 1
		if gierig: S.ruf(-3); S.fund(20)
		else: S.ruf(2)
		Ton.spiel("quest"); S.sag(S.g.auftrag[z].name, "gross")
	elif int(d.q[z]) == 3: checkpoint(); d.q[z] = 4; S.fund(120); S.ruf(8); S.erfahrung(80); d.hp = S.max_hp(); Ton.spiel("level"); fx("schatten", held.position + Vector3(0, 1.4, 0)); S.sag("Herzsplitter erhalten: %d von %d" % [splitter(), S.ZID.size()], "gross"); if S.g.auftrag[z].has("weiter"): S.sag(S.g.auftrag[z].weiter, "auftrag")
	sichern()
func _neben_rede(k: String, s: int, a) -> void:
	if s == 0 and a != null and int(a) == 1: S.d.s[k] = 1; S.d["folge"] = k; Ton.spiel("quest"); S.sag(S.g.neben[k].n, "gross")
	elif s == 2:
		S.d.s[k] = 3; if S.d.get("folge", "") == k: S.d["folge"] = ""
		S.fund(45); S.ruf(6); S.erfahrung(50); Ton.spiel("level"); var t = S.g.neben[k].get("tal")
		if t: S.d.tal.append(t); S.sag("Talisman: %s" % S.g.talisman[t][0], "gross")
		if k == "funke": S.d.hund = true; _hund(held.position); S.sag("Funke folgt dir jetzt", "gross")
		checkpoint()
	sichern()
func gnade(w: Wesen) -> void:
	await get_tree().create_timer(0.7).timeout
	# Der Held kann in dem Moment gefallen sein: dann steht Rolf wieder auf
	if not is_instance_valid(w): return
	if zustand != "spiel": w.knie = false; return
	partner = null; ui.rede("Einauge Rolf", ["Schon gut! Schon GUT! Ich hab nur das eine Auge, lass mir wenigstens den Rest.", ["*Rolf kniet im Staub. Die Schattenklinge flüstert.*", ["Verschwinde aus dem Tal.", _gnade_wahl.bind(w, true)], ["Die Klinge hat Hunger.", _gnade_wahl.bind(w, false)]]])
func _gnade_wahl(w, frei: bool) -> void:
	S.d.gnade = 1 if frei else 2; S.ruf(12 if frei else -10); if frei: S.sag("Rolf rennt, ohne sich umzusehen.")
	if not is_instance_valid(w): _boss_tat("einauge"); return
	w.knie = false; if not frei: w.sterben(true); return
	w.hp = 0; w.tot = true; w.t = 3.4; fx("staub", w.position + Vector3(0, 1, 0)); wesen_tot(w, true); w.visible = false

# ── Tod und Beute ──
func _boss_tat(art: String) -> void:
	for q in S.ZID: if S.g.auftrag[q].boss[0] == art and int(S.d.q[q]) == 2: S.d.q[q] = 3; Ton.spiel("level"); S.sag(S.g.auftrag[q].ret, "auftrag"); S.sag({"E": "Die Bande ist zerschlagen", "B": "Die Wurzeln schweigen", "D": "Die Glocke schweigt", "S": "Der Koloss ist Stein", "F": "Die Krone ist zerbrochen"}[q], "gross"); checkpoint()
func wesen_tot(w: Wesen, vom_held: bool) -> void:
	var z: String = W.ORD[W.zone(oben.x, oben.z)]
	if w.platz != null: S.d.get_or_add("weg", {})[w.platz] = int(S.d.tag) + 1
	Neben.tot(self, w)
	if not vom_held: return
	if not w.a.has("tier"): S.wut_plus(1.0 if w.boss() else 0.5 if w.elite else 0.2)
	var mitte := w.position + Vector3(0, 1, 0); _beute(w); gleich(S.erlegt.bind(w.art)); if not w.a.has("tier"): Gilde.tat("boss" if w.boss() else "jagd", 1, w.art)
	if w.a.has("tier"):
		if w.a.has("zahm") and not notlage(w.position) and zeuge(w.position) != null: S.verbrechen(z, 12, "Viehdiebstahl")
		if w.a.has("zahm"): if w.art == "huhn": _huehner()
		return
	# Tiere tragen keinen Geldbeutel, und nicht jeder Gauner hat etwas dabei
	if w.boss() or w.elite or (w.a.has("mensch") or w.art == "skelett") and randf() < 0.55: gleich(S.gold.bind(roundi(randi_range(3, 9) * (1.0 + 0.09 * w.stufe) * (2.5 if w.elite else 1.0) * (1.0 + 0.01 * int(S.att.glueck)) * (12.0 if w.boss() else 1.3) * (1.5 if S.hat("klee") else 1.0))))
	if w.art in ["gauner", "brand"]: S.haupt_plus("E")
	if w.art == "skelett": S.neben_plus("wache"); gleich(fx.bind("seele", mitte))
	if w.art == "graumaul" and S.neben("grau") == 1: S.neben_plus("grau")
	gleich(_boss_tat.bind(w.art))
	if kerker and w == kerker.boss_da:
		S.d.kerker.append(kerker.id); S.erfahrung(60); S.sag("%s bezwungen" % (kerker.th.n if not kerker is Riesenhoehle else w.a.n), "gross"); Ton.spiel("level")
		if kerker is Riesenhoehle: kerker.beute()
		checkpoint()
	if w.has_meta("hoehlenboss"): S.d.get_or_add("hohl", []).append(w.get_meta("hoehlenboss")); S.sag("%s ist besiegt" % w.a.n, "gross"); Ton.spiel("level"); checkpoint()
	if w.has_meta("ueberfall"): _ueberfall_pruef()
# Erfahrung, Stoffe und Fundstücke. Wer weit unter der eigenen Stufe jagt, lernt kaum noch etwas
func _beute(w: Wesen) -> void:
	var u_ := w.stufe - int(S.d.stufe); var x: float = int(w.a.get("xp", 2)) * (1.0 + 0.10 * (w.stufe - 1)) * (2.4 if w.elite else 1.0) * (0.12 if u_ <= -8 else 0.45 if u_ <= -5 else 1.0 + 0.06 * clampi(u_, 0, 5)) * (1.0 + Gilde.bonus("xp")); gleich(S.erfahrung.bind(maxi(1, roundi(x)), true))
	if S.rang("blutdurst") > 0 and not w.a.has("tier"): S.d.hp = minf(S.max_hp(), S.d.hp + S.max_hp() * 0.03 * S.rang("blutdurst"))
	for k in w.a.get("beute", {}): if randf() < float(w.a.beute[k]) * (1.0 if w.boss() or w.a.has("tier") else 0.5) * (1.0 + 0.01 * int(S.att.glueck)): gleich(S.nimm.bind(k, 1 if not w.boss() else 3))
	if w.a.has("tier") or not w.a.has("xp"): return
	var gl := int(S.att.glueck); if randf() < 0.05: gleich(S.nimm.bind(_erz(w.stufe), 1))
	if w.boss():
		gleich(_ding.bind(w.stufe, gl, 2, 1))
		if randf() < 0.35: gleich(S.finde_relikt.bind(w.stufe))
	elif randf() < (0.35 if w.elite else (0.035 if w.a.has("mensch") or w.art == "skelett" else 0.0) + 0.001 * gl): gleich(_ding.bind(w.stufe, gl, 1 if w.elite else 0, 0))
	if w.boss() and w.stufe >= 16: gleich(S.nimm.bind("rune", 1))
	if w.boss() and w.stufe >= 24 and randf() < 0.03 + 0.006 * w.stufe: gleich(S.nimm.bind("drache", 1))
func _ding(st: int, gl: int, q: int, mehr := 0) -> void: S.gib_item(Rpg.zufall(st, gl, q, mehr))
func _erz(st: int) -> String:
	var x := st + randi_range(-5, 3); return "stern" if x > 32 else "schwarz" if x > 21 else "silber" if x > 11 else "eisen"
var _hz := 0
func _huehner() -> void:
	_hz += 1; if _hz == 5: _ei("huehner", "Die Rache der Hühner"); ui.ruf(held, "Ein Gackern. Dann viele."); for i in 9: var w := setze("huhn", _platz(held.position + Vector3(cos(i * 0.7) * 9, 0, sin(i * 0.7) * 9))); w.set_meta("rache", 1); w.fig.scale = Vector3.ONE * 1.5
func _hund(p: Vector3) -> void:
	if hund == null: hund = Hund.new(self); add_child(hund)
	hund.komm(p)

# ── Fundstellen der Welt ──
var fest := []
func _bereite() -> void:
	# feste Fundstellen: Aufträge, Geheimnisse, Truhen, Eingänge
	var f := func(p: Vector3, d: Dictionary) -> void: d["p"] = p; fest.append(d)
	var o := func(id: String, dx := 0.0, dz := 0.0) -> Vector3: var q = W.ort(id); return _platz(Vector3(q.x + dx, 0, q.z + dz))
	for k in Kerker.THEMA: if not W.ort(k).is_empty(): f.call(o.call(k, 0, 3), {"art": "eingang", "id": k, "txt": Kerker.THEMA[k].n + " betreten", "r": 5.0, "bau": 1})
	for k in Riesenhoehle.HOEHLEN: for hint in [0, 1]:
		var t: Dictionary = Riesenhoehle.HOEHLEN[k]; var q := Riesenhoehle.ort(k, hint == 1); q.y = W.HL(q.x, q.z); f.call(q, {"art": "eingang", "id": k + ("_aus" if hint else ""), "txt": "Hinab in den %s" % t.n + (", ab Stufe %d" % t.st if not hint else ""), "r": 5.5, "bau": 1}); for w in [[-5.2, -3.4, 2.5], [5.2, -3.4, 2.5], [0.0, -7.0, 4.6]]: W.hindernis([q.x + w[0], q.z + w[1], w[2], 0, 0, 7.0])
	for z in W.ORD + ["H"]: var c := _dorfdaten(z); f.call(_platz(Vector3(c.v[0] + 5, 0, c.v[1] + 3)), {"art": "brett", "id": z, "txt": "Aushang lesen", "bau": 1})
	for q in W.info.get("fernrohr", []): f.call(Vector3(q.x, W.H(q.x, q.z), q.z), {"art": "fernrohr", "id": "fernrohr_" + str(q.name), "txt": "Durchs Fernrohr blicken", "bau": 1, "r": 3.0, "ziel": Vector3(q.zx, q.zy, q.zz)})
	if W.info.has("himmelstieg"): var hs: Dictionary = W.info.himmelstieg; f.call(_platz(Vector3(hs.x, 0, hs.z + 8.5)), {"art": "truhe", "id": "himmelsburg", "txt": "Truhe des Himmelsburgvogts öffnen"})
	for g in W.info.get("schlossgarten", []): for i in g.truhen.size(): var q: Array = g.truhen[i]; f.call(Vector3(q[0], W.HL(q[0], q[1]), q[1]), {"art": "truhe", "id": "%s_%d" % [g.id, i], "txt": "Truhe im Labyrinth öffnen"}); if i == 0: fest[-1]["geheim"] = 1
	fest.append_array(Fundorte.orte()); fest.append_array(Mini.orte())
	var r := RandomNumberGenerator.new(); r.seed = 11; var m = W.dorf("B")
	for i in 9: var a := i * 0.7 + 0.2; f.call(_platz(Vector3(430 + cos(a) * 120, 0, 440 + sin(a) * 110)), {"art": "mond", "id": "m%d" % i, "txt": "Mondblüte pflücken"})
	for i in 3: f.call([o.call("hain", 6, 4), o.call("gehoeft", 8, 0), o.call("friedhof", 26, 8)][i], {"art": "laterne", "id": "l%d" % i, "txt": "Seelenlaterne entzünden", "bau": 1})
	for i in 3: f.call([o.call("blitz", 5, 6), o.call("burg", 0, 32), _platz(Vector3(455, 0, -395))][i], {"art": "sturm", "id": "s%d" % i, "txt": "Sturmstein wecken", "bau": 1})
	for i in 3: f.call([o.call("mf_kreis", 4, 14), o.call("mf_mann2", 6, 11), o.call("mf_blick", 7, 7)][i], {"art": "feuer", "id": "ff%d" % i, "txt": "Wachfeuer entzünden", "bau": 1})
	f.call(o.call("gburg", 9, 14), {"art": "puppe", "id": "puppe", "txt": "Puppe aufheben"}); f.call(_platz(Vector3(-225, 0, 372)), {"art": "funke", "id": "funke", "txt": "Funke rufen"}); f.call(_platz(Vector3(250, 0, 250)), {"art": "strauss", "id": "strauss", "txt": "Weißen Strauß aufheben"})
	for e in [["kreis", "Das Schwert im Stein", "Klinge aus dem Stein ziehen"], ["schnee", "Der einsame Schneemann", "Schneemann ansprechen"], ["wunder", "Der Rat der Steine", "Den Steinen zuhören"], ["blitz", "Blitzaltar", "Hand auf den Altar legen"], ["muehle", "kuchen", "Krümeln folgen"], ["theater", "Freilichtbühne", "Auf die Bühne treten"], ["bucht", "Flaschenpost", "Flasche öffnen"], ["imker", "Bienenkorb", "Am Korb lauschen"], ["hof", "Alter Brunnen", "Münze in den Brunnen werfen"], ["gal", "Letzte Worte", "Inschrift lesen"]]: f.call(o.call(e[0], 2, 2), {"art": "ei", "id": e[0], "n": e[1], "txt": e[2], "bau": 1 if e[0] == "kreis" else 0})
	if Sprengfels.moeglich(): for i in Sprengfels.ORTE.size(): f.call(Vector3(Sprengfels.ORTE[i][0], W.HL(Sprengfels.ORTE[i][0], Sprengfels.ORTE[i][1]) + 0.1, Sprengfels.ORTE[i][1]), {"art": "truhe", "id": "fels%d" % i, "txt": "Kristalltruhe öffnen"})
	for s in ["see", "teich", "moor"]:
		var q = W.ort(s); var l := Vector3(q.x, 0, q.z); var zd = W.dorf(W.ORD[W.zone(q.x, q.z)])
		for i in 60:
			if W.HL(l.x, l.z) > 0.35: break
			l += (Vector3(zd.v[0], 0, zd.v[1]) - l).normalized()
		f.call(_platz(l, 0.3), {"art": "angel", "id": s, "txt": "Angeln"})
	for i in 46:
		for v in 30:
			var p := Vector3(r.randf_range(-700, 700), 0, r.randf_range(-700, 700)); if W.HL(p.x, p.z) > 0.8 and W.steil(p.x, p.z) > 0.85 and W.frei(p.x, p.z, 1.0) and W.mask(p.x, p.z, 0) < 0.1: f.call(p, {"art": "truhe" if i < 30 else "grab", "id": "w%d" % i, "txt": "Truhe öffnen" if i < 30 else "Graben"}); break
	# zweiter Ring: früher gewürfelt; die Plätze stehen jetzt fest in welt.json, damit kein Umbau der Landschaft sie verschiebt
	var alt: Array = W.info.innen.truhen; for i in alt.size(): f.call(Vector3(alt[i][0], 0, alt[i][1]), {"art": "truhe" if i < 28 else "grab", "id": "r%d" % i, "txt": "Truhe öffnen" if i < 28 else "Graben"})
	alt = W.info.innen.ereignisse; for i in alt.size(): f.call(Vector3(alt[i][0], W.HL(alt[i][0], alt[i][1]), alt[i][1]), {"art": "ereignis", "id": "e%d" % i, "was": ["ueberfall", "verletzt", "haendler"][i % 3], "txt": ""})
	r.seed = 23   # der Außenring: eigener Zufall und eigene Kennungen
	for i in 46:
		for v in 60:
			var p := Vector3(r.randf_range(-W.HALF + 90, W.HALF - 90), 0, r.randf_range(-W.HALF + 90, W.HALF - 90)); if maxf(absf(p.x), absf(p.z)) > 1110 and W.HL(p.x, p.z) > 0.8 and W.steil(p.x, p.z) > 0.85 and W.frei(p.x, p.z, 1.0) and W.mask(p.x, p.z, 0) < 0.1: f.call(p, {"art": "truhe" if i < 32 else "grab", "id": "a%d" % i, "txt": "Truhe öffnen" if i < 32 else "Graben"}); break
	for i in range(16, 26):
		for v in 60:
			var w: Array = W.info.wege[r.randi_range(24, W.info.wege.size() - 1)]; var q: Array = w[r.randi() % w.size()]; var p := Vector3(q[0], 0, q[1]); var gut := W.steil(p.x, p.z) > 0.85
			for z in Stadt.alle(): if Vector2(z.v[0] - p.x, z.v[1] - p.z).length() < float(z.r) + 40.0: gut = false
			for x in fest: if x.art == "ereignis" and x.p.distance_to(p) < 110: gut = false
			for z in W.info.weiler: if Vector2(z.v[0] - p.x, z.v[1] - p.z).length() < 60: gut = false
			if gut: f.call(_platz(p + Vector3(3, 0, 2)), {"art": "ereignis", "id": "e%d" % i, "was": ["ueberfall", "verletzt", "haendler"][i % 3], "txt": ""}); break
	fest.append_array(Innen.tueren(self)); Neben.bereite(self)
func _da(d: Dictionary) -> bool:
	# ist die Stelle gerade zu haben?
	match d.art:
		"mond": return int(S.d.q.B) == 1 and not d.id in S.d.bluete
		"laterne": return int(S.d.q.D) >= 1
		"sturm": return int(S.d.q.S) >= 1
		"feuer": return int(S.d.q.F) >= 1
		"puppe": return int(S.d.puppe) == 0
		"fund": return Fundorte.da(d)
		"neben": return Neben.da(self, d)
		"mini": return Mini.da(d)
		"tuer": return Innen.steht(self, d)
		"funke": return S.neben("funke") == 1
		"strauss": return S.neben("strauss") == 1
		"truhe", "grab": return not d.id in S.d.truhen
		"ei": return not (d.id if d.id != "muehle" else "kuchen") in S.d.eier or d.id in ["hof"]
		"ereignis": return int(S.d.get("weg", {}).get(d.id, 0)) <= int(S.d.tag)
		"pflanze", "erz", "holz": return int(S.d.get("weg", {}).get(d.id, 0)) <= int(S.d.tag)
	return true
# Messingrohr auf drei Beinen, auf das Ziel gerichtet
func _fernrohr(n: Node3D, ziel: Vector3) -> void:
	var mess := StandardMaterial3D.new(); mess.albedo_color = Color(0.78, 0.55, 0.24); mess.metallic = 0.85; mess.roughness = 0.32; var holz := StandardMaterial3D.new(); holz.albedo_color = Color(0.24, 0.15, 0.09); holz.roughness = 0.85; var k := Vector3(0, 1.42, 0); var d := (ziel - n.global_position - k).normalized()
	var stab := func(a: Vector3, b: Vector3, r0: float, r1: float, m: Material) -> void: var c := CylinderMesh.new(); c.bottom_radius = r0; c.top_radius = r1; c.height = a.distance_to(b); c.radial_segments = 18; c.material = m; var x := MeshInstance3D.new(); x.mesh = c; var y := (b - a).normalized(); var s := y.cross(Vector3(0.3, 0.1, 1)).normalized(); x.transform = Transform3D(Basis(s, y, s.cross(y)), (a + b) * 0.5); x.visibility_range_end = 90.0; n.add_child(x)
	for i in 3: var a := i * TAU / 3.0; stab.call(Vector3(cos(a) * 0.55, -0.1, sin(a) * 0.55), k - Vector3(0, 0.08, 0), 0.028, 0.034, holz)
	stab.call(k - d * 0.55, k + d * 0.10, 0.045, 0.055, mess); stab.call(k + d * 0.10, k + d * 0.60, 0.060, 0.072, mess); stab.call(k + d * 0.57, k + d * 0.64, 0.084, 0.084, mess); stab.call(k - d * 0.62, k - d * 0.53, 0.040, 0.062, mess)
const BAU := {"brett": ["dinge/bench_1", 1.0], "laterne": ["dinge/obelisk_b", 0.7], "sturm": ["dinge/obelisk", 0.8], "feuer": ["dinge/campfire", 1.3], "truhe": ["dinge/crate_a", 0.8], "erz": ["dinge/stone_pile", 0.7], "holz": ["dinge/wood_sm_pile_a", 1.0], "pflanze": ["", 1], "grab": ["dinge/block_granite", 0.6], "strauss": ["dinge/basket_celt_a", 1.0], "puppe": ["dinge/sack_1", 0.6]}
const LEICHT := ["pflanze", "mond", "strauss", "puppe", "funke", "holz", "erz", "ausgang"]
func _baue(d: Dictionary) -> void:
	if d.has("n3"): return
	_baue_(d); if not d.art in LEICHT: fest_machen(d)
# Aufgestelltes steht im Weg; ist es groß, reicht die Hand vom Rand aus bis hin
func fest_machen(d: Dictionary) -> void:
	var sp: Sperre = kerker.sp if kerker else W.dyn; var p: Vector3 = d.p
	if Sperre.an(sp, d.n3, W.H(p.x, p.z)) == 0 or d.get("txt", "") == "": return
	var nah := 9.0
	for i in 16:
		var v := Vector3(sin(i * TAU / 16.0), 0, cos(i * TAU / 16.0))
		for k in 22: var q := p + v * (k * 0.2); if W.schieb(q, 0.38).distance_squared_to(q) < 1e-4: nah = minf(nah, k * 0.2); break
	if nah < 8.0 and nah - 1.2 > float(d.get("r", 2.6)) - 0.5: d["r"] = nah - 0.7
func _baue_(d: Dictionary) -> void:
	var n := Node3D.new(); add_child(n); n.position = d.p; d["n3"] = n; var b: Array = BAU.get(d.art, ["", 1])
	if d.art == "fund": Fundorte.baue(self, n, d); return
	if d.art == "arena": Arena.baue_tor(self, n, d.id); return
	if d.art == "funke": n.add_child(Hund.Wartet.new(self)); return
	if d.art == "eingang": Fundorte.eingang(self, n, d.id); return
	if d.art == "truhe": _truhe(n, d.has("gross"))
	elif d.art == "brett": _brett(n)
	elif d.art == "fernrohr": _fernrohr(n, d.ziel)
	elif b[0] != "": var m := MeshInstance3D.new(); m.mesh = u.modell(b[0]); m.scale = Vector3.ONE * b[1]; m.rotation.y = hash(d.id) % 6; m.visibility_range_end = 90; n.add_child(m)
	var c = {"mond": Color(0.3, 0.6, 1), "laterne": Color(0.4, 0.7, 1), "sturm": Color(0.4, 0.8, 1), "feuer": Color(1, 0.55, 0.2, 0.9 if d.get("id", "") in S.d.feuer else 0.12), "strauss": Color(1, 1, 1), "puppe": Color(1, 0.3, 0.3), "pflanze": Color(0.5, 1, 0.5, 0.5), "ei": Color(1, 0.85, 0.4, 0.4), "truhe": Color(1, 0.8, 0.4, 0.35), "eingang": Color(1, 0.5, 0.2, 0.5), "ausgang": null}.get(d.art)
	if d.art in ["laterne", "sturm"] and not d.id in S.d.lampen + S.d.steine: c = Color(c.r, c.g, c.b, 0.15)
	if c != null: var l: Node3D = u.leuchtpunkt(c, 1.6 if d.art != "pflanze" else 0.9); l.position.y = {"laterne": 2.2, "sturm": 2.6, "feuer": 0.9, "eingang": 3.4}.get(d.art, 0.6); n.add_child(l); d["l"] = l
	if d.art in ["pflanze", "mond"]: var m := MeshInstance3D.new(); m.mesh = _blume(d.art == "mond"); n.add_child(m)
	if d.art == "ei" and d.id == "kreis": var m := MeshInstance3D.new(); m.mesh = u.modell("dinge/w_langschwert"); m.rotation = Vector3(PI / 2, 0, 0.15); m.position.y = 1.2; m.scale = Vector3.ONE * 1.3; n.add_child(m)
var _bl := {}
func _blume(blau: bool) -> Mesh:
	if not _bl.has(blau):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c := CylinderMesh.new(); c.top_radius = 0.012; c.bottom_radius = 0.016; c.height = 0.5; c.radial_segments = 7; c.rings = 0; st.set_color(Color(0.2, 0.4, 0.12)); st.append_from(c, 0, Transform3D(Basis(), Vector3(0, 0.25, 0))); var a := st.commit(); var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.2, 0.42, 0.14); a.surface_set_material(0, sm)
		var s2 := SurfaceTool.new(); s2.begin(Mesh.PRIMITIVE_TRIANGLES); var k := SphereMesh.new(); k.radius = 0.09; k.height = 0.05; k.radial_segments = 14; k.rings = 6
		for i in 6: var w := i / 6.0 * TAU; s2.append_from(k, 0, Transform3D(Basis(Vector3.UP, w) * Basis(Vector3.BACK, 0.5), Vector3(cos(w) * 0.09, 0.53, -sin(w) * 0.09)))
		var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.35, 0.6, 1) if blau else Color(0.95, 0.85, 0.4); bm.emission_enabled = blau; bm.emission = Color(0.2, 0.5, 1); bm.emission_energy_multiplier = 1.6; s2.commit(a); a.surface_set_material(1, bm); _bl[blau] = a
	return _bl[blau]
func _kasten(n: Node3D, s: Vector3, p: Vector3, c: Color, me := 0.0, r := Vector3.ZERO) -> void: var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; var t := StandardMaterial3D.new(); t.albedo_color = c; t.metallic = me; t.roughness = 0.45 if me > 0 else 0.85; b.material = t; m.mesh = b; m.position = p; m.rotation = r; m.visibility_range_end = 70; n.add_child(m)
func _truhe(n: Node3D, gross: bool) -> void:
	var h := Color(0.27, 0.16, 0.08); _kasten(n, Vector3(1.0, 0.5, 0.6), Vector3(0, 0.25, 0), h); _kasten(n, Vector3(1.02, 0.2, 0.62), Vector3(0, 0.6, 0), h * 1.2); for x in [-0.4, 0.0, 0.4]: _kasten(n, Vector3(0.07, 0.74, 0.65), Vector3(x, 0.36, 0), Color(0.7, 0.55, 0.25), 0.8)
	_kasten(n, Vector3(0.16, 0.18, 0.06), Vector3(0, 0.48, 0.33), Color(0.9, 0.75, 0.35), 0.9); if gross: n.scale = Vector3.ONE * 1.5
func _brett(n: Node3D) -> void:
	for x in [-0.8, 0.8]: _kasten(n, Vector3(0.12, 2.1, 0.12), Vector3(x, 1.05, 0), Color(0.22, 0.15, 0.09))
	_kasten(n, Vector3(1.8, 1.0, 0.07), Vector3(0, 1.45, 0), Color(0.32, 0.22, 0.13)); _kasten(n, Vector3(2.1, 0.08, 0.5), Vector3(0, 2.1, 0), Color(0.2, 0.14, 0.09), 0, Vector3(0.2, 0, 0)); for i in 4: _kasten(n, Vector3(0.34, 0.42, 0.02), Vector3(-0.6 + i * 0.4, 1.42 + 0.08 * (i % 2), 0.05), Color(0.85, 0.78, 0.62), 0, Vector3(0, 0, 0.08 * (i - 1.5)))

# Gegner und Tiere werden vorgemerkt und einzeln erzeugt, höchstens eine Figur je Bild
var _plan := []
func _plane(k: String, p: Vector3, m := {}) -> void: _plan.append([k, p, m])
func _spawn_takt() -> void:
	if _plan.is_empty() or kerker != null: return
	var e: Array = _plan.pop_front(); if Vector2(e[1].x - held.position.x, e[1].z - held.position.z).length() > 170.0: return
	var w := setze(e[0], _platz(e[1])); for k in e[2]: if k == "platz": w.platz = e[2][k]
	if e[2].has("z"): w.set_meta("z", e[2].z)
func _streue() -> void:
	# Gegner, Tiere und Sammelstellen je 64-m-Zelle, überall in der Welt
	var c := Vector2i(int(floor(held.position.x / 64.0)), int(floor(held.position.z / 64.0)))
	var neu := 0
	for j in range(-2, 3): for i in range(-2, 3):
		var k := c + Vector2i(i, j); if _zelle.has(k) or neu > 1: continue
		var m := Vector2(k.x * 64.0 + 32, k.y * 64.0 + 32); if m.distance_to(Vector2(held.position.x, held.position.z)) > 128: continue
		neu += 1; _zelle[k] = true; var r := RandomNumberGenerator.new(); r.seed = hash(k) + 3; var weg: Dictionary = S.d.get_or_add("weg", {}); var im_dorf := false; var dorf := ""
		for z in W.ORD + ["H"]: var q := _dorfdaten(z); if Vector2(q.v[0], q.v[1]).distance_to(m) < float(q.r) + 34: im_dorf = true; dorf = z
		for w in W.info.get("weiler", []) + Stadt.alle(): if Vector2(w.v[0], w.v[1]).distance_to(m) < float(w.r) + 34: im_dorf = true; dorf = w.tal
		var p := Vector3.ZERO; var ok := false; var zo := W.zone(m.x, m.y)
		for v in 12: p = Vector3(k.x * 64 + r.randf() * 64, 0, k.y * 64 + r.randf() * 64); if absf(p.x) < W.HALF - 50 and absf(p.z) < W.HALF - 50 and W.HL(p.x, p.z) > 0.7 and W.steil(p.x, p.z) > 0.82 and W.frei(p.x, p.z, 0.8): ok = true; break
		if not ok: continue
		for n in 2: var q := _platz(p + Vector3(r.randf_range(-26, 26), 0, r.randf_range(-26, 26))); if W.HL(q.x, q.z) > 0.4 and not im_dorf: var a: String = [["pflanze", "holz", "erz"], ["pflanze", "pflanze", "holz"], ["holz", "erz", "pflanze"], ["erz", "erz", "holz"], ["holz", "erz", "holz"]][zo][r.randi() % 3]; ding({"p": q, "art": a, "id": "%s%d_%d_%d" % [a, k.x, k.y, n], "txt": {"pflanze": "Heilkraut pflücken", "holz": "Holz sammeln", "erz": "Erz schlagen"}[a], "z": k})
		if im_dorf:
			if dorf in ["E", "B"]: for n in 3: _plane(["huhn", "schaf", "kuh", "huhn", "schwein", "ziege", "pferd"][r.randi() % 7], p + Vector3(r.randf_range(-9, 9), 0, r.randf_range(-9, 9)), {"z": k})
			continue
		var wuerfel := r.randf(); var art := ""; var anz := 1
		if wuerfel < 0.52: var l: Array = [["gauner", "wolf", "eber", "gauner", "baer", "brand"], ["ranke", "ranke", "eber", "wolf", "baer"], ["skelett", "skelett", "wolf", "skelett"], ["golem", "brand", "skelett", "wolf", "golem"], ["wolf", "skelett", "baer", "wolf", "skelett"]][zo]; art = l[r.randi() % l.size()]; anz = {"gauner": r.randi_range(1, 3), "wolf": r.randi_range(2, 3), "skelett": r.randi_range(1, 3), "ranke": r.randi_range(1, 2), "eber": r.randi_range(1, 2)}.get(art, 1); if W.stufe(m.x, m.y) >= 10 and r.randf() < 0.4: anz += 1
		elif wuerfel < 0.85: art = [["reh", "hase", "fuchs", "reh"], ["reh", "hase", "hase"], ["fuchs", "hase"], ["ziege", "fuchs"], ["reh", "hase"]][zo][r.randi() % 2]; anz = r.randi_range(1, 3) if art in ["reh", "hase"] else 1
		for n in anz: var pl := "f%d_%d_%d" % [k.x, k.y, n]; if art != "" and int(weg.get(pl, 0)) <= int(S.d.tag): _plane(art, p + Vector3(r.randf_range(-6, 6), 0, r.randf_range(-6, 6)), {"z": k, "platz": pl})
	for o in W.info.poi:
		var nah := Vector2(o.x - held.position.x, o.z - held.position.z).length()
		if nah < 105 and not _seh.has(o.id):
			_seh[o.id] = true
			if o.has("feind"): for n in int(o.n): var pl := "p%s%d" % [o.id, n]; if int(S.d.get("weg", {}).get(pl, 0)) <= int(S.d.tag): var a := n * 1.1; _plane(o.feind, Vector3(o.x + cos(a) * o.r * 0.55, 0, o.z + sin(a) * o.r * 0.55), {"platz": pl})
		elif nah > 160 and _seh.has(o.id): _seh.erase(o.id)
	Schlossleben.kunde(self)
	for g in W.info.get("schlossgarten", []):
		# kleine Gegner in den Irrgärten hinter den Schlössern
		var nah := Vector2(g.x - held.position.x, g.z - held.position.z).length()
		if nah < 85 and not _seh.has(g.id):
			_seh[g.id] = true; var l: Array = [["gauner", "eber"], ["ranke", "ranke"], ["skelett", "skelett"], ["gauner", "wolf"], ["wolf", "skelett"]][W.zone(g.x, g.z)]
			for n in g.feinde.size(): var pl := "%s_f%d" % [g.id, n]; if n % 2 == 0 or n == 1: if int(S.d.get("weg", {}).get(pl, 0)) <= int(S.d.tag): _plane(l[n % 2], Vector3(g.feinde[n][1], 0, g.feinde[n][2]), {"platz": pl})
		elif nah > 150 and _seh.has(g.id): _seh.erase(g.id)
	for z in S.ZID:
		if int(S.d.q[z]) != 2: continue
		var a: String = S.g.auftrag[z].boss[0]; var o = null
		for q in W.info.poi: if q.get("boss", "") == a: o = q
		if o == null or not Wesen.ART.has(a): continue
		if Vector2(o.x - held.position.x, o.z - held.position.z).length() < 90 and not wesen.any(func(w): return w.art == a): setze(a, _platz(Vector3(o.x, 0, o.z + (6 if a != "rankenmutter" else 14)), 1.2))
	if S.neben("grau") == 1 and held.position.distance_to(GRAU) < 90 and not wesen.any(func(w): return w.art == "graumaul"): setze("graumaul", _platz(GRAU, 1.0)); for i in 3: setze("wolf", _platz(GRAU + Vector3(4 + i * 2, 0, 3)))
	for w in wesen.duplicate(): if not w.get_meta("k", false) and w.position.distance_to(held.position) > (150.0 if w.art not in ["huhn"] else 110.0): wesen.erase(w); w.queue_free()
	for k in _zelle.keys():
		if Vector2(k.x * 64.0 + 32, k.y * 64.0 + 32).distance_to(Vector2(held.position.x, held.position.z)) > 190: _zelle.erase(k); for d in dinge.duplicate(): if d.get("z") == k: _weg(d)
const GRAU := Vector3(-560, 0, 130)
func _weg(d: Dictionary) -> void:
	if d.has("n3"): d.n3.queue_free(); d.erase("n3")
	for i in dinge.size(): if is_same(dinge[i], d): dinge.remove_at(i); break
	d.erase("da_")
func _leere() -> void:
	if zuege: zuege.raeumen()
	if beg: beg.leeren()
	if ereig: ereig.leeren()
	Neben.leeren(self)
	for w in wesen: w.queue_free()
	wesen.clear(); _plan.clear(); for d in dinge.duplicate(): if not d in fest: _weg(d)
	for g in geschosse: g.n.queue_free()
	geschosse.clear()
	ringe.clear(); _zelle.clear(); _seh.clear(); if spuk: spuk.n.queue_free(); spuk = null

# ── Aktionen ──
# Wer auf eine Haustür zuläuft, geht hinein, und drinnen genauso wieder hinaus. Verschlossene Türen fragen weiter über den Knopf.
var _tuer_t := 0.0
func _durch_tuer(dt: float, e: Dictionary) -> void:
	if zustand != "spiel" or held.st != "frei" or held.tempo < 1.0 or e.lauf.length() < 0.35 or zeit < _tuer_sperre: _tuer_t = 0.0; return
	var p := held.position; var r := Vector3(sin(held.yaw), 0, cos(held.yaw))
	if kerker == null:
		if not ruhig: return
		for d in dinge:
			if d.art != "tuer" or absf(d.t.x - p.x) > 5.0 or absf(d.t.y - p.z) > 5.0: continue
			var v := Vector3(sin(d.yaw), 0, cos(d.yaw)); var q := Vector3(p.x - d.t.x, 0, p.z - d.t.y); var quer := absf(q.dot(Vector3(v.z, 0, -v.x)))
			var vn := Vector3(d.vor.x - d.t.x, 0, d.vor.z - d.t.y).dot(v); if quer > 1.0 or q.dot(v) > maxf(1.35, vn + 0.05) or r.dot(-v) < 0.6 or not _da(d): continue
			_tuer_t += dt; if _tuer_t > 0.12: _tuer_t = -1.5; if Innen.betretbar(self, d): _tuer_sperre = zeit + 1.2; _rein("", d)
			return
	elif kerker is Innen and not kerker is Arena:
		for d in dinge:
			if d.art != "ausgang" or absf(d.p.x - p.x) > 0.85 or absf(d.p.z - p.z) > 1.0: continue
			var v: Vector3 = d.p - p; v.y = 0; if r.dot(v.normalized()) < 0.5 and v.length() > 0.35: continue
			_tuer_t += dt; if _tuer_t > 0.10: _tuer_t = 0.0; _tuer_sperre = zeit + 1.2; _raus()
			return
	_tuer_t = minf(0.0, _tuer_t + dt)
var _tuer_sperre := 0.0
func _suche_aktion() -> void:
	aktion = null; if zustand != "spiel" or held.st == "tod": return
	if held.reitet: aktion = {"art": "pferd", "txt": "Absitzen"}; return
	var p := held.position; var bd := 1e9
	for d in dinge: if d.get("txt", "") != "" and _da(d) and not d.get("id", "") in S.d.lampen and not d.get("id", "") in S.d.steine and not d.get("id", "") in S.d.feuer: var l: float = d.p.distance_to(p) - (0.0 if d.art in ["holz", "pflanze", "erz"] else -0.6 if d.art == "tuer" else 1.2); if l < d.get("r", 2.6) and l < bd: bd = l; aktion = d
	for b in leute.values(): if (b.lebt() or b.geist) and b.st in ["frei", "rede"]: var l: float = b.position.distance_to(p) - 0.4; if l < 2.6 and l < bd: bd = l; aktion = {"art": "mensch", "b": b, "txt": b.b.n}
	if kerker == null and Vector2(p.x, p.z).length() < 5 and splitter() == S.ZID.size() and int(S.d.ende) == 0: aktion = {"art": "altar", "txt": "Herzsplitter zusammenlegen"}
	if aktion == null: aktion = Netz.aktion(p)
	if aktion and wesen.any(func(w): return w.lebt() and w.st == "jagd" and w.position.distance_to(p) < 6.0) and aktion.art != "ausgang": aktion = null
	if aktion == null and pferd and kerker == null and pferd.nah(p): aktion = {"art": "pferd", "txt": "Auf %s aufsitzen" % Pferd.name_()}
func handle(d: Dictionary) -> void:
	var s := S.d; Ton.spiel("ui"); var weg: Dictionary = s.get_or_add("weg", {})
	match d.art:
		"begegnung": beg.nutze(d)
		"pferd": if held.reitet: pferd.ab(1)
		else: pferd.auf()
		"arena": Arena.nutze(self)
		"spieler": GildeUi.new(self).spieler(d.pid)
		"mensch": sprich(d.b)
		"brett": ui.brett(d.id)
		"fernrohr": held.fernblick(d.ziel)
		"fund": Fundorte.nutze(self, d)
		"neben": Neben.nutze(self, d)
		"mini": Mini.nutze(self, d)
		"eingang":
			if Riesenhoehle.HOEHLEN.has(d.id.trim_suffix("_aus")): Riesenhoehle.betrete(self, d.id.trim_suffix("_aus"), d.id.ends_with("_aus"))
			else: _rein(d.id)
		"ausgang":
			if kerker is Riesenhoehle: kerker.ausgang(d)
			else: _raus()
		"hohl": kerker.nutze(d)
		"tuer": Innen.klopf(self, d)
		"innen": kerker.nutze(d)
		"lager": d.n3.nutze()
		"mond": s.bluete.append(d.id); _weg(d); fx("heil", d.p); S.haupt_plus("B"); if randf() < 0.6: var w := setze("ranke", _platz(d.p + Vector3(4, 0, 2))); w.st = "jagd"; w.zorn = 9
		"laterne": if not d.id in s.lampen: s.lampen.append(d.id); d.l.queue_free(); d.n3.queue_free(); d.erase("n3"); fx("seele", d.p + Vector3(0, 2, 0)); Ton.spiel("bell", 0.5); S.haupt_plus("D"); for i in 2: var w := setze("skelett", _platz(d.p + Vector3(6 - i * 11, 0, 5))); w.st = "jagd"; w.zorn = 14
		"sturm": if not d.id in s.steine: s.steine.append(d.id); d.n3.queue_free(); d.erase("n3"); u.blitz = 1.0; Ton.spiel("thunder"); held.wackel = 1.0; S.haupt_plus("S")
		"feuer": if not d.id in s.feuer: s.feuer.append(d.id); d.n3.queue_free(); d.erase("n3"); _baue(d); fx("feuer", d.p + Vector3(0, 0.8, 0)); Ton.spiel("cast"); S.haupt_plus("F"); for i in 3: var w := setze("wolf" if i else "skelett", _platz(d.p + Vector3(8 - i * 8, 0, 7))); w.st = "jagd"; w.zorn = 14
		"puppe": s.puppe = 1; _weg(d); Ton.spiel("quest"); S.sag("Eine Puppe mit rotem Kleid. Auf dem Fuß steht »Mina«.", "auftrag")
		"funke": _weg(d); Ton.spiel("bark"); S.neben_plus("funke"); _hund(d.p); S.sag("Funke wedelt mit dem ganzen Hund und läuft dir nach.")
		"strauss": _weg(d); S.neben_plus("strauss"); S.sag("Im Gras daneben liegt ein alter Mantel.")
		"pflanze": weg[d.id] = int(s.tag) + 1; _weg(d); S.nimm("blume", randi_range(1, 2) + S.rang("sammler")); Ton.spiel("dig", 0.5)
		"holz":
			weg[d.id] = int(s.tag) + 1; _weg(d); S.nimm("holz", randi_range(1, 3))
			if randf() < 0.3: S.nimm("kohle")
			Ton.spiel("hit", 0.6)
		"erz":
			weg[d.id] = int(s.tag) + 1; _weg(d); S.nimm(_erz(W.stufe(d.p.x, d.p.z)), randi_range(1, 2) + S.rang("sammler"))
			if randf() < 0.25: S.nimm("kohle")
			if randf() < 0.05: S.nimm("silber")
			Ton.spiel("amboss", 0.7)
		"truhe": _oeffne_truhe(d)
		"ereig": d.f.call()
		"grab":
			s.truhen.append(d.id); _weg(d); Ton.spiel("dig"); S.fund(randi_range(20, 60)); S.nimm("silber" if randf() < 0.5 else "essenz")
			if not S.hat("klee") and s.truhen.size() > 6: s.tal.append("klee"); S.sag("Talisman: Vierblättriges Kleeblatt", "gross")
			if randf() < 0.3: var w := setze("skelett", _platz(d.p + Vector3(2, 0, 2))); w.st = "jagd"; w.zorn = 9
		"angel": _angeln(d.id)
		"ei": _easter(d)
		"altar": finale()
		"verletzt":
			if S.hab("trank") > 0: S.nimm("trank", -1); S.ruf(8); S.fund(30); S.erfahrung(30); weg[d.id] = int(s.tag) + 2; ui.rede("Verletzter Reisender", ["Das war dein letzter? Nein? Gut. Sonst hätte ich ein schlechtes Gewissen. Hier, mein Gold. Ich hab noch mein Leben."]); _ereignis_ende(d.id)
			else: S.sag("Er bräuchte einen Heiltrank.")
		"haendler": ui.laden("Fahrender Händler", "h2")
	aktion = null
func _oeffne_truhe(d: Dictionary) -> void:
	var ts := int(kerker.th.st) if kerker and "th" in kerker else W.stufe(d.p.x, d.p.z); var tief: bool = d.id.begins_with("fels") or d.id == "himmelsburg" or d.get("geheim", 0) == 1
	# Versteckte Kisten lohnen die Suche: ein seltenes Stück und ein magischer Gegenstand. Offene Kisten geben meist nur Kleinkram
	if tief:
		S.gib_item(Rpg.zufall(ts, S.att.glueck, 2, 1))
		if not S.finde_relikt(ts): S.nimm("rune" if ts > 20 else "silber", 2)
	elif d.has("gold"): S.gib_item(Rpg.zufall(ts, S.att.glueck, 1, 1))
	elif randf() < 0.16: S.gib_item(Rpg.zufall(ts, S.att.glueck, 0))
	S.d.truhen.append(d.id); _weg(d); Ton.spiel("tuer"); fx("funken", d.p + Vector3(0, 0.7, 0)); S.fund(roundi(randi_range(15, 45) * (1.0 + 0.06 * ts)) * (4 if d.has("gross") or d.has("gold") else 1)); S.erfahrung(12)
	if d.get("key", 0) == 1 and kerker: kerker.schluessel = true; S.sag("Ein schwerer Schlüssel!", "gross"); Ton.spiel("quest")
	if d.get("geheim", 0) == 1: S.nimm("silber", 2); S.nimm("essenz", 2)
	if d.has("gross"): kerker.lohn()
	for i in randi_range(1, 2): S.nimm(["eisen", "leder", "kohle", "trank", "holz", "essenz" if ts > 7 else "sehne"][randi() % 6])
	sichern()
func _ei(k: String, n: String) -> void: if not k in S.d.eier: S.d.eier.append(k); S.erfahrung(35); Ton.stinger("fund"); S.sag("Geheimnis entdeckt: " + n, "gross")
func _easter(d: Dictionary) -> void:
	match d.id:
		"kreis":
			if splitter() >= 3:
				S.gib_einzig("koenig"); _ei("kreis", "Das Schwert im Stein"); u.blitz = 1.0; Ton.spiel("thunder"); if S.anlegen(S.d.inv[-1].u): held.ruest()
			else: ui.rede("Der Stein", ["*Die Klinge rührt sich nicht. Im Fels steht:* »Erst wer drei Herzen heimgebracht hat, darf mich heben.« *Du trägst %d von 3 Herzsplittern.*" % splitter()])
		"schnee": ui.rede("Der einsame Schneemann", ["…", "*Er steht hier oben, wo sonst nichts steht. Jemand hat ihm einen Schal umgelegt. Er ist noch warm.*", ["Der Schneemann schweigt sehr freundlich.", ["Eine Weile bei ihm bleiben", func(): _ei("schnee", "Nicht mehr ganz so einsam"); S.d.hp = S.max_hp(); S.ruf(3)], ["Weitergehen", func(): pass]]])
		"wunder": ui.rede("Der Rat der Steine", ["*Du lauschst. Sehr lange passiert nichts.*", "*Dann, ganz leise, sagt der siebte Stein:* »Dagegen.«", "*Die übrigen brauchen vermutlich noch ein Jahrhundert.*"], func(_a): _ei("wunder", "Protokoll der Steine"))
		"blitz": u.blitz = 1.0; Ton.spiel("thunder"); held.wackel = 1.0; S.d.mp = S.max_mp(); _ei("blitz", "Vom Himmel geküsst"); S.nimm("essenz", 3)
		"muehle": ui.rede("Ein Fensterbrett", ["*Krümel. Noch mehr Krümel. Und dahinter: ein ganzer Kuchen, an dem jemand sehr klein abgebissen hat.*", "*Auf einem Zettel steht in Kinderschrift:* »Der Kuchen war eine Lüge. Er schmeckt nach Rüben.«"], func(_a): _ei("kuchen", "Der verschwundene Kuchen"))
		"theater": ui.rede("Leere Ränge", ["*Du verbeugst dich. Irgendwo klatscht jemand. Einmal.*"], func(_a): _ei("theater", "Applaus"); S.gold(1))
		"bucht": ui.rede("Flaschenpost", ["»Lieber Finder! Falls du das liest, ist die Welle mit mir fertig. Mein Schatz liegt genau da, wo ich ihn vergessen habe.«"], func(_a): _ei("bucht", "Flaschenpost"); S.nimm("silber", 2))
		"imker": ui.rede("Bienenkorb", ["*Es summt eine Melodie. Du kennst sie. Die Klinge summt mit, eine Terz zu tief.*"], func(_a): _ei("imker", "Zweistimmig"))
		"hof":
			if int(S.d.gold) < 1: return
			S.d.gold = int(S.d.gold) - 1; Ton.spiel("gold"); S.d["wunsch"] = int(S.d.get("wunsch", 0)) + 1
			if int(S.d.wunsch) == 7: S.fund(77); _ei("hof", "Beim siebten Mal")
			else: S.sag("Plumps.")
		"gal": ui.rede("Verwitterte Inschrift", ["»Hier hing Kasimir der Unschuldige. Er war es wirklich nicht.«", "*Darunter, in anderer Handschrift:* »Ups.«"], func(_a): _ei("gal", "Kasimir"))
func _angeln(ort: String) -> void:
	held.st = "trink"; held.t = -1.6; S.sag("Du wirfst die Leine aus …"); Ton.spiel("roll", 0.5); await get_tree().create_timer(2.0).timeout
	if zustand != "spiel": return
	if ort == "see" and randf() < 0.15 and not "karpfen" in S.d.eier: ui.rede("Der alte Karpfen", ["*Er sieht dich an. Du siehst ihn an.*", "*Ohne zu wissen warum, sagst du: Entschuldigung.*"], func(_a): _ei("karpfen", "Der alte Karpfen")); return
	if randf() < 0.72: S.nimm("fisch"); S.erfahrung(4)
	else: S.sag(["Ein Stiefel. Er passt nicht.", "Nichts.", "Er war SO groß."][randi() % 3])
# Zeitsprung, der ganze Tage mitzählt
func vergeht(stunden: float) -> void: var n: float = u.stunde + stunden; S.d.tag = int(S.d.tag) + int(n / 24.0); u.stunde = fmod(n, 24.0)
# true, wenn es losging. Bezahlt wird erst dann
func reise(o: Dictionary, preis := 0) -> bool:
	if not ruhig or kerker: S.sag("Jetzt nicht."); ui.zu(); return false
	if Grenznebel.zu(o.x, o.z): S.sag("Dorthin kommst du erst, wenn du die Riesenhöhle davor durchquert hast."); ui.zu(); return false
	if preis > 0: S.gold(-preis)
	ui.zu(); _leere(); ui.blende(); held.setz(_platz(Vector3(o.x + 7, 0, o.z + o.get("r", 6) * 0.6 + 6))); oben = held.position; vergeht(1.0); u.sofort(oben); S.sag(o.name, "gross"); sichern()
	if hund: hund.komm(held.position)
	return true
func _rein(k: String, tuer := {}) -> void:
	ui.blende(); oben = held.position; sichern(); _leere(); for d in fest: if d.has("n3"): d.n3.queue_free(); d.erase("n3")
	for d in fest: d.erase("da_")
	dinge.clear(); kerker = Kerker.new(self, k) if tuer.is_empty() else Innen.new(self, tuer); add_child(kerker); W.kerker = kerker; Glanz.ebene(kerker)
	# Die Bewohner entstehen, bevor der Dungeon seine Höhe meldet: jetzt auf seinen Boden stellen
	for w in wesen: if w.get_meta("k", false): w.position.y = W.H(w.position.x, w.position.z); w.heim = w.position; w.ziel = w.position
	held.setz(kerker.start, 0.0); if hund: hund.position = kerker.start + Vector3(1, 0, 1)
	Ton.spiel("tuer"); S.sag(kerker.th.n, "gross"); S.sag(kerker.th.text)
func _raus() -> void:
	var drin = kerker if kerker is Innen else null
	ui.blende(); _leere(); for d in dinge.duplicate(): _weg(d)
	W.kerker = null; if drin: drin.ende()
	kerker.queue_free(); kerker = null; held.setz(oben, drin.tr.yaw if drin else 0.0); u.sofort(oben); Ton.spiel("tuer")
	if hund: hund.komm(held.position)
# Knopf im Menü: höchstens 5 m daneben neu hinstellen, ohne dass sich sonst etwas ändert
func befreien() -> void:
	if zustand != "spiel" or held.st == "tod": S.sag("Jetzt nicht."); return
	if zeit < _frei_t: S.sag("Einen Moment noch."); return
	var q: Vector3 = W.befreie(held.position, 5.0, 1.2)
	if Vector2(q.x - held.position.x, q.z - held.position.z).length() < 0.3: q = W.befreie(held.position, 5.0, 0.0)
	_frei_t = zeit + 4.0; var y: float = held.yaw; held.setz(q, y); held.st = "frei"; held.stoss = Vector3.ZERO; held.fessel = 0.0; if kerker == null: oben = held.position
	ui.blende(); fx("schatten", held.position + Vector3(0, 1, 0)); S.sag("Du stehst wieder frei.")
var _frei_t := 0.0
func finale() -> void:
	partner = null; ui.rede("Die Schattenklinge", ["Endlich. Fünf Splitter, ein Herz. MEIN Herz.", "Du hast mich weit getragen, Wanderer. Leg es zusammen, und ich zahle dir jede Meile zurück.", ["Der Altar bebt. Fünf Lichter kreisen um dich.", ["Das Herz zerschlagen und die Täler befreien", 1], ["Das Herz in die Klinge legen und ihre Macht nehmen", 2]]], func(a):
		S.d.ende = int(a); u.blitz = 1.0; held.wackel = 1.2; Ton.spiel("thunder"); for i in 3: fx("schatten", held.position + Vector3(0, 1.5, 0))
		if int(a) == 1: S.ruf(60)
		else:
			S.ruf(-80)
			for i in S.d.inv: if i.get("id", "") == "schatten": i.plus = 10; i.q = 4; i.e = "drache"
			S.rechne()
		sichern(); await get_tree().create_timer(2.5).timeout
		ui.rede("Das Herz ist frei" if int(a) == 1 else "Der Schatten hat einen Namen: deinen", ["Das Flüstern verstummt. Die Klinge brennt weiter, doch zum ersten Mal wärmt sie. In Grauenfurt singt jemand, in Honighag summen die Bienen." if int(a) == 1 else "Die Klinge lacht mit deiner Stimme. Die Laternen im Dunkeltal neigen sich, wenn du vorbeigehst, und in Eichenbrück schließen sie die Läden.", "Die Täler bleiben offen. Es gibt noch genug zu entdecken."]))

# ── Ereignisse am Weg ──
func _ereignis(d: Dictionary) -> void:
	if _stueck.has(d.id): return
	var l := []; _stueck[d.id] = l; var p: Vector3 = d.p
	if d.was != "verletzt": var w := MeshInstance3D.new(); w.mesh = u.modell("dinge/wagon_four_wheel_empty" if d.was == "haendler" else "dinge/handcart_1"); add_child(w); w.position = _platz(p + Vector3(3, 0, 1)); l.append(w)
	var f := Figur.neu("menschen/" + ["m_bauer4", "m_adel", "m_bauer7"][absi(hash(d.id)) % 3]); add_child(f); f.position = p; f.rotation.y = randf() * TAU; f.spiel({"ueberfall": "bet", "verletzt": "bet", "haendler": "steh2"}[d.was]); l.append(f)
	if d.was == "ueberfall": for i in 3: var w := setze("gauner", _platz(p + Vector3(cos(i * 2.1) * 4, 0, sin(i * 2.1) * 4))); w.set_meta("ueberfall", d.id); w.heim = p
	else: ding({"p": p, "art": d.was, "id": d.id, "txt": "Dem Verletzten helfen" if d.was == "verletzt" else "Mit dem fahrenden Händler handeln", "ev": 1})
	ui.ruf(f, {"ueberfall": "Hilfe! Räuber!", "verletzt": "Hast du … einen Trank?", "haendler": "Ware! Beste Ware!"}[d.was])
func _ereignis_ende(id: String) -> void:
	S.d.get_or_add("weg", {})[id] = int(S.d.tag) + 2; for d in dinge.duplicate(): if d.has("ev") and d.id == id: _weg(d)
func _ueberfall_pruef() -> void:
	for d in fest: if d.art == "ereignis" and d.was == "ueberfall" and _stueck.has(d.id) and int(S.d.get("weg", {}).get(d.id, 0)) <= int(S.d.tag) and not wesen.any(func(w): return w.lebt() and w.get_meta("ueberfall", "") == d.id):
		_ereignis_ende(d.id); S.fund(45); S.ruf(6); S.erfahrung(35); ui.ruf(_stueck[d.id][-1], "Du hast mich gerettet! Nimm das."); _stueck[d.id][-1].spiel("jubel"); S.sag("Überfall vereitelt", "gross")
var _evteil := 0; var _evort := Vector3(1e6, 0, 0)
func _ev_takt() -> void:
	# Wörterbücher zu vergleichen ist teuer, darum trägt jede Fundstelle ein Kennzeichen; geprüft wird reihum in vier Teilen
	_evteil = (_evteil + 1) % 4; var weit := _evort.distance_to(held.position) > 25.0; _evort = held.position      # nach einem Sprung alles auf einmal
	for i in range(0 if weit else _evteil, fest.size(), 1 if weit else 4):
		var d: Dictionary = fest[i]; var n: float = d.p.distance_to(held.position); var hier: bool = d.has("da_"); if n > 100.0 and not hier and d.art != "ereignis": continue
		var da := _da(d)
		if d.art == "ereignis":
			if n < 60 and da: _ereignis(d)
			elif n > 90 and _stueck.has(d.id):
				for x in _stueck[d.id]: x.queue_free()
				_stueck.erase(d.id); for q in dinge.duplicate(): if q.has("ev") and q.id == d.id: _weg(q)
			continue
		if n < 80 and da and not hier: d["da_"] = true; dinge.append(d)
		elif (n > 100 or not da) and hier: _weg(d)
	for l in _stueck.values(): for x in l: if x is Figur: x.schritt(0.0, 0.0)
	var neu := 0; for d in dinge: if (neu < 2 or weit) and not d.has("n3") and _da(d): _baue(d); neu += 1

# ── Geister im Dunkeltal ──
func _spuk(dt: float) -> void:
	var p := held.position
	if spuk == null:
		if gebiet != "D" or kerker or zustand != "spiel" or not ruhig: return
		spukt -= dt * (2.0 if u.nacht() else 1.0); if spukt > 0: return
		spukt = randf_range(16, 38); var kand := []
		for i in range(int(floor((p.x - 28) / 8)), int(floor((p.x + 28) / 8)) + 1): for j in range(int(floor((p.z - 28) / 8)), int(floor((p.z + 28) / 8)) + 1): for k in W.hind(Vector2i(i, j)): var v := Vector3(k[0] - p.x, 0, k[1] - p.z); if v.length() > 9 and v.length() < 27 and v.normalized().dot(Vector3(sin(held.kyaw + PI), 0, cos(held.kyaw + PI))) > 0.45 and (k[2] > 0.35): kand.append(k)
		if kand.is_empty(): return
		var k = kand[randi() % kand.size()]; var m := Vector3(k[0], 0, k[1]); var v := (m - p).normalized(); var r: float = maxf(k[2], k[3]) + 0.5; var s := 1.0 if randf() < 0.5 else -1.0; var f := Figur.neu("menschen/" + ["f_7", "k_4", "m_priester", "f_3", "m_alter"][randi() % 5]); f.geist(Color(0.55, 0.75, 1)); add_child(f); f.spiel("steh"); f.geist_a(0)
		var jagd: bool = S.d.opt.schreck and randf() < 0.24; spuk = {"n": f, "a": m + v * r * 0.6, "b": m + v * r * 0.2 + v.cross(Vector3.UP) * s * r * 1.15, "t": 0.0, "jagd": jagd, "x": 0}; Ton.bei("fluester", m, 0.9); return
	var f: Figur = spuk.n; spuk.t += dt; var t: float = spuk.t
	if spuk.x == 0:
		var e := smoothstep(0.3, 1.8, t); var q: Vector3 = spuk.a.lerp(spuk.b, e); f.position = Vector3(q.x, W.H(q.x, q.z) + 0.15, q.z); f.rotation.y = atan2(p.x - q.x, p.z - q.z); f.geist_a(e * 0.9); f.schritt(dt)
		if spuk.jagd and t > 2.6: spuk.x = 2; spuk.t = 0.0; Ton.stinger("schreck1"); f.spiel("renn", 1.6)
		elif not spuk.jagd and (t > 4.6 or p.distance_to(q) < 6.5): spuk.x = 1; spuk.t = 0.0; Ton.bei("ghost", q, 0.6)
	elif spuk.x == 1:
		f.geist_a(maxf(0, 0.9 - t * 1.6)); f.position.y += dt * 0.5; f.schritt(dt); if t > 0.7: f.queue_free(); spuk = null
	elif spuk.x == 3:
		# das Gesicht direkt vor der Kamera
		var k := held.kam.global_transform; var w := maxf(0.42, 0.75 - t * 0.6); f.position = k.origin - k.basis.z * w - Vector3(0, 1.66, 0) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.025; f.rotation.y = atan2(k.basis.z.x, k.basis.z.z); f.geist_a(2.0 * clampf(1.6 - t * 2.0, 0, 1)); f.redet = true; f.schritt(dt)
		if t > 0.8: f.queue_free(); spuk = null
	else:
		var v := p - f.position; v.y = 0; f.position += v.normalized() * dt * (12.0 + t * 14.0); f.position.y = W.H(f.position.x, f.position.z) + 0.25; f.rotation.y = atan2(v.x, v.z); f.geist_a(1.3); f.schritt(dt)
		if v.length() < 1.6: ui.schreck = 1.0; held.wackel = 1.3; held.fluch = 4.0; Ton.stinger("schreck2"); Ton.spiel("schrei", 0.7, 0.3); spuk.x = 3; spuk.t = 0.0; f.spiel("steh"); Input.vibrate_handheld(350)
		elif t > 5.0: f.queue_free(); spuk = null

# ── Naturgewalten ──
func _kata(dt: float) -> void:
	W.flut = move_toward(W.flut, 0.0 if katart != 4 or gebiet != "S" else 5.2 * maxf(0.0, sin(clampf((30.0 - katas) / 24.0, 0, 1) * PI)), dt * 0.7)
	if gebiet != "S" or kerker:
		u.regen = move_toward(u.regen, 0.45 if gebiet == "D" and int(S.d.tag) % 3 == 0 else 0.55 if gebiet == "F" and int(S.d.tag) % 3 != 1 else 0.0, dt * 0.1)
		if tornado: tornado.queue_free(); tornado = null
		return
	u.regen = move_toward(u.regen, 0.6 if katart in [0, 3] else 0.1, dt * 0.15); katas -= dt; var p := held.position; if zustand != "spiel": return
	# In Dörfern und Städten bleiben die Naturgewalten draußen
	var dorf := false
	for z in W.orte_(): if Vector2(p.x - z.v[0], p.z - z.v[1]).length() < maxf(50.0, float(z.get("r", 40.0)) + 8.0): dorf = true
	if katas <= 0.0:
		katart = (katart + 1) % 5; katas = [22.0, 20.0, 9.0, 26.0, 30.0][katart]; if not dorf: S.sag(["Gewitter! Bleib in Bewegung, der Blitz sucht sich, was stillsteht.", "Der Vulkan spuckt Glut! Nicht stehen bleiben.", "Die Erde bebt!", "Ein Tornado! Lauf.", "Das Meer zieht sich zurück. Bergauf, schnell!"][katart], "auftrag"); if katart in [1, 2]: Ton.spiel(["vulkan", "beben"][katart - 1], 1.0)
	if (katart != 3 or dorf) and tornado: tornado.queue_free(); tornado = null
	match katart:
		0: if not dorf: wetter.gewitter(dt)
		1: if not dorf: wetter.vulkan(dt)
		2: if not dorf: wetter.beben(dt)
		3:
			if dorf: return
			if tornado == null: tornado = _tornado(); add_child(tornado); tornado.position = _platz(p + Vector3(60, 0, 30))
			var v: Vector3 = p + Vector3(sin(zeit * 0.4) * 22, 0, cos(zeit * 0.33) * 22) - tornado.position; v.y = 0; tornado.position += v.limit_length(1.0) * dt * 5.2; tornado.position.y = W.H(tornado.position.x, tornado.position.z); var d: Vector3 = tornado.position - p; d.y = 0; if d.length() < 15: held.position = W.geh(held.position, d.normalized() * dt * (15 - d.length()) * 0.42, 0.4)
			if d.length() < 2.6: held.schaden(12, tornado.position); held.position = W.geh(held.position, -d.normalized() * 1.5, 0.4)
		4: if W.wasser(p.x, p.z) - W.HL(p.x, p.z) > 1.3 and randf() < dt: held.schaden(9, p)
func _wirkung(q: Vector3, r: float, n: float, art: String) -> void:
	if n <= 0.0: return
	n *= S.max_hp() / 130.0; if kerker == null and lose: lose.stoss(q, r * 1.3, 55.0 * n); zerst.knall(q, r, 0.5, false, false)
	var v := Vector3(held.position.x - q.x, 0, held.position.z - q.z)
	if v.length() < r: held.schaden(n, q, art); held.stoss = (v.normalized() if v.length() > 0.2 else -Vector3(sin(held.yaw), 0, cos(held.yaw))) * 7.0
	for w in wesen: if w.lebt() and w.position.distance_to(q) < r: w.treffer(n * 2, q, false, 1.0)
	for b in leute.values(): if b.lebt() and b.position.distance_to(q) < r: b.treffer(n * 2, q, false, 1.0)
func _tornado() -> Node3D:
	var n := Node3D.new(); for i in 3: var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 9.0 - i * 2.2; c.bottom_radius = 0.9 - i * 0.2; c.height = 34; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 24; c.rings = 8; var s := ShaderMaterial.new(); s.shader = load("res://shader/tornado.gdshader"); s.set_shader_parameter("rausch", u.rausch); s.set_shader_parameter("v", 0.5 + i * 0.35); c.material = s; m.mesh = c; m.position.y = 16.5; m.cast_shadow = 0; n.add_child(m)
	# aufgewirbelter Staub am Fuß und kreisende Trümmer
	var st := wetter._wolke(26, 2.4, Color(0.30, 0.26, 0.22, 0.5), 5.0, 2.0, 5.0, 0.8, 85.0); wetter.remove_child(st); st.one_shot = false; st.explosiveness = 0.0; st.emission_sphere_radius = 2.5; n.add_child(st); st.set_deferred("emitting", true)
	var t := CPUParticles3D.new(); t.emitting = false; t.set_deferred("emitting", true); t.amount = 30; t.lifetime = 3.2; t.preprocess = 3.0; t.local_coords = true; t.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; t.emission_ring_axis = Vector3.UP; t.emission_ring_radius = 4.5; t.emission_ring_inner_radius = 2.0; t.emission_ring_height = 2.0; t.direction = Vector3.UP; t.spread = 10; t.initial_velocity_min = 2; t.initial_velocity_max = 7; t.gravity = Vector3.ZERO; t.orbit_velocity_min = 0.35; t.orbit_velocity_max = 0.6; t.particle_flag_disable_z = false; t.tangential_accel_min = 9; t.tangential_accel_max = 16; t.radial_accel_min = -9; t.radial_accel_max = -5; t.angular_velocity_max = 300; t.scale_amount_min = 0.08; t.scale_amount_max = 0.3; t.mesh = wetter.brocken[0].n.multimesh.mesh; var hm := StandardMaterial3D.new(); hm.albedo_color = Color(0.22, 0.16, 0.10); t.material_override = hm; t.cast_shadow = 0; n.add_child(t)
	return n

# ── Auftragsanzeige ──
func _auftrag() -> void:
	var d := S.d; var best := {}; var bd := 1e9
	if kerker is Arena: auftrag = {"n": kerker.th.n, "t": kerker.auftragstext()}; return
	if kerker is Riesenhoehle: auftrag = {"n": kerker.th.n, "t": kerker.aufgabe()}; return
	if kerker is Innen: auftrag = kerker.auftrag(); return
	if kerker: auftrag = {"n": kerker.th.n, "t": "Finde den Schlüssel zum Tor" if kerker.boss_da and is_instance_valid(kerker.boss_da) and not kerker.schluessel else "Besiege den Herrn dieses Ortes" if not kerker.id in d.kerker else "Geschafft. Zurück ans Tageslicht"}; return
	if splitter() == S.ZID.size() and int(d.ende) == 0: auftrag = {"n": "Kreuzweg", "p": Vector3.ZERO, "r": 14.0, "t": "Bring die fünf Herzsplitter zum Kreuzweg in der Mitte"}; return
	# Selbst gewählter Auftrag zuerst, sonst der nächste Hauptauftrag. p und r beschreiben den Umkreis, in dem es etwas zu tun gibt
	var folge: String = str(d.get("folge", ""))
	if folge != "" and not folge.begins_with("haupt_"):
		for e in Neben.ziele(self): if e.id == folge: auftrag = _bereich(_umleit(e)); return
		d["folge"] = ""; folge = ""
	for z in S.ZID:
		if folge.begins_with("haupt_") and folge != "haupt_" + z and int(d.q.get(folge.trim_prefix("haupt_"), 4)) < 4: continue
		var s := int(d.q[z]); if s >= 4 or (z == "F" and s == 0 and splitter() < 4): continue
		var ziele := []; var q: Dictionary = S.g.auftrag[z]
		if s in [0, 3]: ziele = [leute[q.giver].position if leute.has(q.giver) else Vector3(W.dorf(z).v[0], 0, W.dorf(z).v[1])]
		elif s == 1: match z:
			"E": ziele = [Vector3(W.ort("rolf").x, 0, W.ort("rolf").z), Vector3(W.ort("gal").x, 0, W.ort("gal").z)]
			"B": ziele = fest.filter(func(x): return x.art == "mond" and _da(x)).map(func(x): return x.p)
			"D": ziele = fest.filter(func(x): return x.art == "laterne" and not x.id in d.lampen).map(func(x): return x.p)
			"S": ziele = fest.filter(func(x): return x.art == "sturm" and not x.id in d.steine).map(func(x): return x.p)
			"F": ziele = fest.filter(func(x): return x.art == "feuer" and not x.id in d.feuer).map(func(x): return x.p)
		else: for o in W.info.poi: if o.get("boss", "") == q.boss[0]: ziele = [Vector3(o.x, 0, o.z)]
		for v in ziele: var l := Vector2(v.x - held.position.x, v.z - held.position.z).length() + (0 if s > 0 else 3000 * int(q.get("kapitel", 1))); if l < bd: bd = l; best = {"id": "haupt_" + z, "n": q.name, "p": _suchkreis(v, z) if s == 1 else v, "t": S.haupt_text(z), "r": 10.0 if s in [0, 3] else 40.0 if s == 1 else 32.0}
	auftrag = _bereich(_umleit(best)) if not best.is_empty() else best
# Liegt das Ziel hinter der Nebelgrenze, führt der Auftrag zuerst zur Riesenhöhle davor
func _umleit(e: Dictionary) -> Dictionary:
	if not e.has("p") or not Grenznebel.zu(e.p.x, e.p.z): return e
	var l := Grenznebel.land(e.p.x, e.p.z)
	for z in ["D", "S", "F"]:
		if Riesenhoehle.offen_(z): if z == l: break
		if Riesenhoehle.offen_(z): continue
		var k: String = Riesenhoehle.nach(z); var t: Dictionary = Riesenhoehle.HOEHLEN[k]; var a := e.duplicate(); a["p"] = Riesenhoehle.ort(k); a["r"] = 14.0; a["id"] = str(e.get("id", "")) + k
		a["t"] = "Der Weg dorthin führt durch den %s%s" % [t.n, "" if int(S.d.stufe) >= int(t.st) else ". Du brauchst Stufe %d (jetzt %d)" % [t.st, S.d.stufe]]; return a
	return e
# Mitte des Suchkreises liegt neben der gesuchten Stelle, damit noch etwas zu suchen bleibt
func _suchkreis(v: Vector3, k: String) -> Vector3: var w := fposmod(hash(k + str(int(v.x)) + str(int(v.z))) * 0.001, TAU); return v + Vector3(cos(w), 0, sin(w)) * 19.0
var _drin := ""
func _bereich(e: Dictionary) -> Dictionary:
	if not e.has("p"): return e
	var l := Vector2(e.p.x - held.position.x, e.p.z - held.position.z).length(); var k := "%s %d %d" % [e.get("id", ""), int(e.p.x), int(e.p.z)]; var r: float = e.get("r", 20.0); var war := _drin == k
	e["drin"] = l < r + (6.0 if war else 0.0)
	if e.drin and not war:
		_drin = k; if r > 15.0 and zustand == "spiel": S.sag("Hier irgendwo muss es sein. Der Kreis auf der Minikarte zeigt dir das Gebiet.", "auftrag"); Ton.spiel("quest", 0.5)
	elif not e.drin and war: _drin = ""
	return e
func _orte() -> void:
	var p := held.position; var neu := ""
	for z in W.info.zonen + W.info.poi:
		var x: float = z.v[0] if z.has("v") else z.x; var y: float = z.v[1] if z.has("v") else z.z
		if not z.id in S.d.orte and Vector2(p.x - x, p.z - y).length() < maxf(28.0, float(z.r) * 1.1): S.d.orte.append(z.id); neu = z.get("dorf", z.name)
	if neu != "": S.sag(neu, "gross"); S.erfahrung(10); Ton.stinger("fund"); sichern()
	gebiet = W.ORD[W.zone(p.x, p.z)] if Vector2(p.x, p.z).length() > 60 else "H"
	if S.sterne(gebiet) >= 3 and ruhig and randf() < 0.012 and not wesen.any(func(w): return w.art == "jaeger"): for i in 2: var w := setze("jaeger", _platz(p + Vector3(20, 0, i * 3 - 14))); w.st = "jagd"; w.zorn = 60
	for b in leute.values(): if b.lebt() and b.has_meta("anzeige") and zeit > float(b.get_meta("anzeige")): anzeige(b)
	for b in leute.values(): if b.wache and b.st == "frei" and b.lebt() and S.sterne(b.b.z) >= 1 and not (b is Begegnungen.Reisender and b.e != null) and not feind_nah(b.position, 20.0) and b.position.distance_to(p) < (80.0 if zeit < _alarm else 18.0): b.st = "kampf"; b.opfer = null

# ── Takt ──
func _process(dt: float) -> void:
	if zustand == "film": film.takt(minf(dt, 0.05)); return
	if zustand == "spiel": S.d.zeit = float(S.d.get("zeit", 0.0)) + dt
	_punkt_takt(dt)
	dt = _glatt(dt); zeit += dt; var leer := {"lauf": Vector2.ZERO, "blick": Vector2.ZERO, "renn": false, "schlag": false, "rolle": false, "magie": false, "trank": false, "aktion": false, "pause": false, "karte": false}
	if zustand == "titel": held.kyaw += dt * 0.04; held.kdist = 6.5; var hm := [S.d.hp, S.d.mp]; held.schritt(dt, leer); S.d.hp = hm[0]; S.d.mp = hm[1]; u.schritt(dt, held.position); Ton.lage({"titel": true}, dt); stimmung.schritt(dt); return
	held.kdist = 4.0; if zustand == "menue": u.schritt(0.0, held.position); return
	var e := ui.eingabe() if zustand == "spiel" else leer; var st: float = u.stunde
	if e.pause: ui.pause(); return
	if e.karte and kerker == null: ui.kartenbild(); return
	if e.get("lager", false): Lager.bau(self)
	if e.get("pferd", false): Pferd.ruf(self)
	if kerker == null and _evort.distance_squared_to(held.position) > 625.0: _ev_takt()      # nach einem Sprung sofort wissen, was hier steht
	if _gleich.size(): (_gleich.pop_front() as Callable).call()
	elif _gleicht > 0.0: _gleicht -= dt; if _gleicht <= 0.0: sichern()
	vorbei.schritt(dt)
	held.schritt(dt, e); grenze.takt(dt); _durch_tuer(dt, e); Navi.schritt(held.position); Sprengfels.takt(self, dt); if kerker == null: oben = held.position; lose.schritt(dt); zerst.schritt(dt); Mini.schritt(self, dt); W.netz_schritt(oben)
	else: zerst.truemmer(dt)
	u.schritt(dt, held.position); if u.stunde < st: S.d.tag = int(S.d.tag) + 1
	if e.aktion and aktion: partner = null; handle(aktion)
	for w in wesen.duplicate():
		if w.position.distance_squared_to(held.position) < 8100.0: if zustand != "rede": w.schritt(dt)
		w.visible = w.position.distance_squared_to(held.position) < 7225.0
		if w.fertig(): wesen.erase(w); w.queue_free()
		elif w.has_meta("rache") and w.lebt() and zustand == "spiel": w._geh(dt, held.position, 4.6); w.rotation.y = 0; if w.position.distance_to(held.position) < 1.0 and w.cd < 0: w.cd = 1.0; held.schaden(2, w.position)
	for b in leute.values(): b.schritt(dt); if b.fertig(): leute.erase(b.id); b.queue_free()
	if hund: hund.schritt(dt)
	Pferd.takt(self, dt)
	if kerker and zustand == "spiel": kerker.schritt(dt)
	_flieg(dt); zuege.schritt(dt); zauber.schritt(dt); ball.schritt(dt); glanz.schritt(dt); _spuk(dt); _kata(dt); wetter.schritt(dt); stimmung.schritt(dt); beg.schritt(dt); ereig.schritt(dt); Neben.takt(self, dt); _spawn_takt(); _takt += dt; _sich += dt
	# Die Rundgänge verteilen sich reihum auf einzelne Bilder, statt alle in dasselbe zu fallen
	if _takt > 0.04:
		_takt = 0.0; _reihe_ = (_reihe_ + 1) % 8; _runde(_reihe_)
	elif aktion and aktion.art == "mensch" and not is_instance_valid(aktion.b): aktion = null
	for l in _stueck.values(): for x in l: if x is Figur: x.schritt(dt, x.position.distance_to(held.position))
	if _sich > 45.0 and ruhig and zustand == "spiel": _sich = 0.0; _was = "sichern"; sichern()
	_klang(dt); _kamwisch(dt); _leistung(dt)
var _reihe_ := 0
func _runde(n: int) -> void:
	match n:
		0:
			if feind_nah(held.position, 18.0): _not_p = held.position; _not_t = zeit
			ruhig = not wesen.any(func(w): return w.lebt() and w.st in ["jagd", "angriff", "wurf", "aus", "block"] and w.position.distance_to(held.position) < 30); _suche_aktion()
		1, 5: _auftrag(); if n == 5: _suche_aktion()
		2:
			if kerker == null: _was = "bewohner"; _bewohner()
			else: for d in dinge: if not d.has("n3"): _baue(d)
		3: if kerker == null: _was = "streuen"; _streue()
		4: if kerker == null: _ev_takt()
		6: if kerker == null: _was = "orte"; _orte()
		7: if kerker == null: Fundorte.takt(self)

# Gleichmäßige Zeitschritte: Das Betriebssystem meldet Bilder mal etwas früher, mal später. Ungeglättet zittert jede Bewegung.
var _dtg := 0.0167
var _rest := 0.0
var _was := ""
var haker_n := 0
var haker := []             # letzte lange Bilder: [Spielzeit, ms, womit]
func _glatt(roh: float) -> float:
	if roh > maxf(0.030, _dtg * 1.9) and zeit > 3.0 and zustand == "spiel": haker.append([zeit, roi(roh * 1000.0), _was]); haker_n += 1; if haker.size() > 40: haker.pop_front()
	_was = ""; var x := minf(roh, 0.06); _dtg = lerpf(_dtg, x, 0.10 if x < _dtg * 1.6 else 0.03); _rest += x - _dtg; var zug := clampf(_rest * 0.12, -_dtg * 0.12, _dtg * 0.12); _rest = clampf(_rest - zug, -0.05, 0.05); return _dtg + zug
func roi(x: float) -> int: return roundi(x)
func hakbericht() -> String:
	if haker.is_empty(): return "Keine langen Bilder in dieser Sitzung."
	var o := []; for k in haker.slice(-8): o.append("%d ms%s" % [k[1], " (%s)" % k[2] if k[2] != "" else ""])
	return "%d lange Bilder in %d Minuten. Zuletzt: %s. Bildtakt %d, Bildschirm %d Hz, %s, Grafik %d, Schärfe %d %%" % [haker_n, ceili(zeit / 60.0), ", ".join(o), Engine.max_fps, roundi(hz()), RenderingServer.get_video_adapter_name(), u.qual, roundi(get_viewport().scaling_3d_scale * 100)]
# Bildtakte, die glatt in die Bildschirmfrequenz passen. 60 Bilder auf einem 90-Hz-Bildschirm ruckeln immer.
func hz() -> float: var r := DisplayServer.screen_get_refresh_rate(); return r if r > 20.0 else 60.0
func takte() -> Array:
	var o := []; for t in 5: var f := hz() / (t + 1.0); if f < 62.0 and f > 27.0: o.append(f)
	return o if o.size() else [60.0]
func setz_takt(n: int) -> void: var l := takte(); _takt_hz = hz(); _taktn = clampi(n, 0, l.size() - 1); Engine.max_fps = ceili(l[_taktn]) + 1
var _takt_hz := 0.0
var _taktn := 0
func _trifft(g: Dictionary, p: Vector3) -> bool:
	if p.y < W.H(p.x, p.z) + 0.05 or (kerker != null and kerker.wand(p)): return true
	if g.t > 0.05 and W.fest(p, true): return true
	if g.h:
		for w in wesen:
			if absf(w.position.x - p.x) > 3.0 or absf(w.position.z - p.z) > 3.0 or not w.lebt(): continue
			if Vector2(w.position.x - p.x, w.position.z - p.z).length() < w.rad + (0.45 if g.v.length_squared() > 900.0 else 0.6) and absf(p.y - w.position.y - w.hoch * 0.5) < w.hoch * 0.7 + 0.2:
				if g.art == "ball": g.w = w
				if g.art == "feuerpfeil": w.zauber("feuer")
				schlag(w, g.d, p, 0.0, g.art == "pfeil" or g.art == "feuerpfeil"); return true
		for b in leute.values(): if b.lebt() and b.position.distance_to(p - Vector3(0, 1, 0)) < 0.9: b.treffer(g.d, p); return true
	elif Vector2(held.position.x - p.x, held.position.z - p.z).length() < 0.7 and absf(p.y - held.position.y - 1.0) < 1.3: held.schaden(g.d, p - g.v.normalized(), "brand" if g.art == "feuer" and randf() < 0.4 and held.wehr == 0 else "", 2 if g.art == "fels" else 1); return true
	return false
func _flieg(dt: float) -> void:
	for g in geschosse.duplicate():
		g.t += dt; var n: Node3D = g.n
		if g.z != null and is_instance_valid(g.z) and g.z.lebt(): var r: Vector3 = g.z.position + Vector3(0, g.z.hoch * 0.55, 0) - n.position; g.v = g.v.lerp(r.normalized() * (21.0 if g.h else 11.5), minf(1, dt * 7))
		if g.art == "pfeil" or g.art == "feuerpfeil": g.v.y -= 6.0 * dt; n.look_at(n.position - g.v)
		elif Zuege.DING.has(g.art): g.v.y -= 14.0 * dt; n.rotate_object_local(Vector3.RIGHT, dt * (16.0 if g.art == "messer" else 10.0))
		elif g.art == "fels": g.v.y -= 14.0 * dt; n.rotation += Vector3(5, 3, 0) * dt
		# schnelle Geschosse in Teilschritten von höchstens 35 cm prüfen, damit sie nichts Dünnes durchdringen
		var aus: bool = g.t > 2.6; var weg: Vector3 = g.v * dt; var teile := maxi(1, ceili(weg.length() / 0.35))
		for i in teile:
			if aus: break
			n.position += weg / teile; aus = _trifft(g, n.position)
		if aus and g.art == "ball": var o_: Vector3 = n.position; n.queue_free(); geschosse.erase(g); ball.einschlag(o_, g.el, g.rg, g.w, g.d); continue
		if aus and g.art == "fels":
			var o_: Vector3 = n.position; n.queue_free(); geschosse.erase(g); fx("staub", o_); fx("splitter", o_); Ton.bei("boom", o_, 0.6); held.wackel = maxf(held.wackel, clampf(0.5 - o_.distance_to(held.position) / 20.0, 0.0, 0.5));
			if kerker == null: zerst.knall(o_, 1.4, 0.3, false, false)
			continue
		if aus: fx({"schatten": "schatten", "feuer": "feuer", "gift": "saft", "pfeil": "funken", "feuerpfeil": "schatten", "sporen": "saft", "honig": "saft", "wasser": "platsch", "messer": "funken", "axt": "funken", "knochen": "staub"}.get(g.art, "funken"), n.position); if g.art in ["fass", "kelch"]: fx("splitter", n.position); Ton.bei("klirr" if g.art == "kelch" else "holzstoss", n.position, 1.0); zuege._trifft(Vector3(n.position.x, W.H(n.position.x, n.position.z), n.position.z), 1.9, "feuer" if g.art == "fass" else "eis", g.d)
		if aus: n.queue_free(); geschosse.erase(g)
	for r in ringe.duplicate():
		r.t += dt; if r.t >= r.d: ringe.erase(r); if r.e.is_valid(): r.e.call()
func _klang(dt: float) -> void:
	Ton.raumart("frei" if kerker == null else "hoehle" if not kerker is Innen else "halle" if kerker.typ in ["burg", "burgoben", "tempel", "halle", "gruft", "kapelle"] else "hoehle" if kerker.typ == "burgkeller" else "haus")
	if kerker is Innen: kerker.klang(dt); return
	var nah := 0.0; for l in u._nah: nah = maxf(nah, 1.0 - l[0] / 90.0)
	_ufer_t -= dt
	var p := held.position
	if _ufer_t < 0.0:
		_ufer_t = 0.5; _ufer = 0.0; _lava = 0.0; _indorf = false
		for z in W.orte_(): if Vector2(p.x - z.v[0], p.z - z.v[1]).length() < (55.0 if not z.has("laeden") else float(z.r)): _indorf = true
		if kerker == null:
			for o in [Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9)]:
				if W.HL(p.x + o.x, p.z + o.y) < W.wasser(p.x + o.x, p.z + o.y): _ufer += 0.34
				_lava += W.mask(p.x + o.x, p.z + o.y, 3) * 0.3
	var leben: float = float(S.d.hp) / S.max_hp()
	Ton.lage({"stueck": kerker.musikstueck() if kerker != null and not kerker is Innen else ereig.musik() if kerker == null and ereig else "", "gebiet": gebiet, "tag": u.tag(), "kerker": kerker != null, "kampf": not ruhig and zustand == "spiel", "dorf": _indorf and kerker == null, "gefahr": 1.0 if spuk != null and spuk.x == 2 else clampf((0.5 - leben) / 0.4, 0.0, 1.0), "regen": u.regen if kerker == null and gebiet != "F" else 0.0, "sturm": (1.0 if katart == 3 else 0.7) if gebiet == "S" and kerker == null and katart in [0, 3] else 0.0, "feuer": nah, "wasser": minf(_ufer, 1.0), "lava": minf(_lava, 1.0), "tornado": clampf(1.0 - p.distance_to(tornado.position) / 70.0, 0.0, 1.0) if tornado else 0.0, "pos": p}, dt)
var _ufer := 0.0
var _ufer_t := 0.0
var _lava := 0.0
var _indorf := false
var rand: ColorRect
func _kamwisch(dt: float) -> void:
	rand.material.set_shader_parameter("staerke", u.mix4(W.gewichte(held.position.x, held.position.z), [0.48, 0.45, 0.85, 0.70, 0.60]))
	var k := held.kam; var n := k.global_transform; if not S.d.opt.unschaerfe or u.qual == 0 or zustand != "spiel": unsch.visible = false; _alt = n; return
	var d := _alt.basis.inverse() * n.basis; var e := d.get_euler(); var f := 0.55 * minf(1.0, 0.0167 / maxf(dt, 0.004)); var v := Vector2(e.y / 1.9, e.x / 1.1) * f * 1.5; var z := clampf((n.origin - _alt.origin).dot(-n.basis.z) * f * 0.55, 0.0, 0.10); if held.st == "rolle": z += 0.05
	v = v.limit_length(0.06); if held.reitet: z = minf(z, 0.048)
	unsch.visible = v.length() > 0.003 or z > 0.045; unsch.material.set_shader_parameter("dreh", v); unsch.material.set_shader_parameter("vor", z); _alt = n
func _leistung(dt: float) -> void:
	# Automatik: selten und in kleinen Schritten regeln. Ein gleichmäßiger Takt wirkt flüssiger als ein schwankender,
	# darum lieber feste 30 Bilder als ein ständiges Springen zwischen 35 und 60.
	if DisplayServer.get_name() == "headless" or zustand != "spiel": return
	if absf(hz() - _takt_hz) > 1.0: setz_takt(_taktn)      # der Bildschirm hat die Frequenz gewechselt
	var wahl := int(S.d.opt.get("rate", 0)); _fpst += dt; _fpsn += 1
	if wahl == 30 and _taktn != takte().size() - 1: setz_takt(9)
	elif wahl == 60 and _taktn != 0: setz_takt(0)
	if _fpst < 5.0: return
	var f := _fpsn / _fpst; _fpst = 0.0; _fpsn = 0; if not auto_qual or zeit < 6.0: return
	var v := get_viewport(); var ziel: float = minf(1.0, [560.0, 760.0, 1080.0][u.qual] / maxf(1.0, get_window().size.y)); var s := v.scaling_3d_scale; var soll: float = takte()[_taktn]
	if f < soll * 0.88:
		_tief += 1; if _tief < 2: return
		_tief = 0
		if u.umg.ssao_enabled and s <= ziel * 0.91: u.umg.ssao_enabled = false
		elif s > ziel * 0.80: v.scaling_3d_scale = maxf(0.3, s - ziel * 0.10)
		elif _taktn < takte().size() - 1 and wahl == 0: setz_takt(_taktn + 1); v.scaling_3d_scale = ziel
		elif u.qual > 0: u.setz_qual(u.qual - 1)
	else: _tief = 0
var _fpsn := 0
var _tief := 0
