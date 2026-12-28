class_name NetzDienst extends RefCounted
# Transport zwischen Spielgeräten. Netz (netz.gd) kennt nur diese Schnittstelle; heute gibt es NetzDienst.Lan (selbes WLAN),
# später kann hier ein Online-Dienst eingesetzt werden (siehe MEHRSPIELER.md). Teilnehmer haben Nummern: 1 = Wirt, 2..8 = Gäste.
signal bereit(ich: int)                          # Sitzung steht, eigene Nummer bekannt
signal dazu(pid: int)
signal fort(pid: int, grund: int)
signal ende(grund: int)                          # die ganze Sitzung ist vorbei
signal paket(von: int, daten: PackedByteArray)   # "von" ist vom Dienst geprüft und nicht fälschbar
signal gefunden
const PROTOKOLL := 0x534B3201                    # Kennung und Fassung; ungleiche Fassungen werden abgewiesen
const PLAETZE := 8
const ALLE := 0
const ALLE_ECHO := 254                           # an alle einschließlich Absender, in der Reihenfolge des Wirts
const MAX_PAKET := 12000
enum {GRUND_WEG, GRUND_VERSION, GRUND_VOLL, GRUND_RAUS, GRUND_FLUT, GRUND_ENDE, GRUND_STUMM}
const GRUNDTEXT := ["Die Verbindung ist abgerissen.", "Die Spielfassungen passen nicht zusammen. Bitte beide Geräte aktualisieren.", "Die Runde ist voll. Acht Leute sind acht Leute.", "Der Wirt hat dich hinausgebeten.", "Zu viele Daten auf einmal, der Wirt hat aufgelegt.", "Der Wirt hat die Runde beendet.", "Keine Antwort. Falsche Adresse, anderes WLAN, oder der Router lässt Geräte nicht miteinander reden."]
var funde := {}                                  # Kennung -> {ip, port, n, g, s, zeit}

func titel() -> String: return ""
func eroeffne(_schild: Dictionary) -> String: return "Nicht verfügbar"      # "" = geklappt, sonst Fehlertext
func beitreten(_ziel: String) -> String: return "Nicht verfügbar"
func suche(_an: bool) -> String: return ""
func sende(_an: int, _d: PackedByteArray, _sicher := true) -> void: pass
func takt(_dt: float) -> void: pass
func trenne() -> void: pass
func wirf_raus(_pid: int, _grund := GRUND_RAUS) -> void: pass
func wirt() -> bool: return false
func laeuft() -> bool: return false              # Sitzung offen oder im Aufbau
func adressen() -> Array: return []

# ── Selbes WLAN: ENet über UDP, der Wirt reicht Pakete weiter ──
class Lan extends NetzDienst:
	const PORT := 47772
	const RUFPORT := 47771
	const FRAGE := "SK2?"
	var netz: ENetConnection
	var zumwirt: ENetPacketPeer
	var ohr: PacketPeerUDP                       # Wirt: hört auf Suchrufe
	var rufer: PacketPeerUDP                     # Suchender
	var gaeste := {}                             # pid -> {p, b, n, zuviel}
	var ich := 0
	var port := 0
	var schild := {}
	var _rt := 0.0
	var _at := 0.0
	var _antw := 0
	var _kenn := ""

	func titel() -> String: return "Selbes WLAN"
	func wirt() -> bool: return ich == 1
	func laeuft() -> bool: return netz != null
	func adressen() -> Array:
		var o := []
		for a in IP.get_local_addresses(): if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."): o.append(a)
		o.sort_custom(func(a, b): return a.begins_with("192.168.") and not b.begins_with("192.168.")); return o
	func eroeffne(s: Dictionary) -> String:
		trenne(); schild = s; netz = ENetConnection.new(); var f := ERR_CANT_CREATE
		for i in 4: f = netz.create_host_bound("*", PORT + i, PLAETZE + 2, 3); port = PORT + i; if f == OK: break
		if f != OK: netz = null; return "Der Netzanschluss lässt sich nicht öffnen (Fehler %d)." % f
		_kenn = "%08x" % (randi() & 0x7fffffff); ohr = PacketPeerUDP.new()
		# Rundrufe einschalten hält auf Android zugleich die Empfangssperre des WLAN-Chips offen
		if ohr.bind(RUFPORT, "0.0.0.0") == OK: ohr.set_broadcast_enabled(true)
		else: ohr = null
		ich = 1; bereit.emit(1); return ""
	func beitreten(z: String) -> String:
		var ip := z.strip_edges(); var p := PORT
		if ip.count(":") == 1: p = clampi(ip.get_slice(":", 1).to_int(), 1, 65535); ip = ip.get_slice(":", 0)
		if not ip.is_valid_ip_address(): return "Das ist keine IP-Adresse. Sie sieht etwa so aus: 192.168.178.23"
		trenne(); netz = ENetConnection.new(); if netz.create_host(1, 3) != OK: netz = null; return "Der Netzanschluss lässt sich nicht öffnen."
		zumwirt = netz.connect_to_host(ip, p, 3, PROTOKOLL); if zumwirt == null: netz = null; return "Diese Adresse ist nicht erreichbar."
		zumwirt.set_timeout(8, 3000, 6000); return ""
	func suche(an: bool) -> String:
		if rufer: rufer.close(); rufer = null
		funde.clear()
		if not an: return ""
		rufer = PacketPeerUDP.new(); if rufer.bind(0, "0.0.0.0") != OK: rufer = null; return "Suchen geht hier nicht. Tritt über die IP-Adresse bei."
		rufer.set_broadcast_enabled(true); _rt = 0.0; return ""
	func _ruf() -> void:
		var z := {"255.255.255.255": 1, "127.0.0.1": 1}
		for a in adressen(): z[a.get_slice(".", 0) + "." + a.get_slice(".", 1) + "." + a.get_slice(".", 2) + ".255"] = 1
		var d := FRAGE.to_utf8_buffer(); d.append(PROTOKOLL & 255)
		for a in z: rufer.set_dest_address(a, RUFPORT); rufer.put_packet(d)
	func sende(an: int, d: PackedByteArray, sicher := true) -> void:
		if netz == null or ich == 0 or d.size() > MAX_PAKET: return
		var p := PackedByteArray([an, ich]); p.append_array(d)
		if ich == 1: _verteile(an, 1, p, sicher)
		elif zumwirt: zumwirt.send(0 if sicher else 1, p, ENetPacketPeer.FLAG_RELIABLE if sicher else ENetPacketPeer.FLAG_UNSEQUENCED)
	func _verteile(an: int, von: int, p: PackedByteArray, sicher: bool) -> void:
		# nur beim Wirt: Absender eintragen, weiterreichen, selbst lesen
		p[1] = von; var fl := ENetPacketPeer.FLAG_RELIABLE if sicher else ENetPacketPeer.FLAG_UNSEQUENCED; var alle := an == ALLE or an == ALLE_ECHO
		for g in gaeste: if (alle and (g != von or an == ALLE_ECHO)) or g == an: gaeste[g].p.send(0 if sicher else 1, p, fl)
		if (alle and (von != 1 or an == ALLE_ECHO)) or (an == 1 and von != 1): paket.emit(von, p.slice(2))
	func _steuer(p: ENetPacketPeer, d: Array) -> void: p.send(2, PackedByteArray(d), ENetPacketPeer.FLAG_RELIABLE)
	func takt(dt: float) -> void:
		if rufer:
			_rt -= dt; if _rt <= 0.0: _rt = 1.5; _ruf()
			for i in 24:
				if rufer == null or rufer.get_available_packet_count() == 0: break
				_fund(rufer.get_packet(), rufer.get_packet_ip())
		if ohr:
			_at -= dt; if _at <= 0.0: _at = 1.0; _antw = 0
			for i in 12:
				if ohr.get_available_packet_count() == 0: break
				var q := ohr.get_packet(); if q.size() != 5 or q.slice(0, 4).get_string_from_ascii() != FRAGE or _antw > 20: continue
				_antw += 1; ohr.set_dest_address(ohr.get_packet_ip(), ohr.get_packet_port()); ohr.put_packet(JSON.stringify({"t": "SK2!", "v": PROTOKOLL, "k": _kenn, "n": schild.get("n", ""), "g": schild.get("g", ""), "s": gaeste.size() + 1, "p": port}).to_utf8_buffer())
		if netz == null: return
		for i in 256:
			if netz == null: return
			var e := netz.service(0); if e[0] == ENetConnection.EVENT_NONE: break
			if e[0] == ENetConnection.EVENT_ERROR: _aus(GRUND_WEG); return
			if ich == 1: _wirt_ereignis(e)
			else: _gast_ereignis(e)
		if netz: for g in gaeste.values(): g.b = minf(30000.0, g.b + dt * 30000.0); g.n = minf(120.0, g.n + dt * 120.0)
	func _fund(d: PackedByteArray, ip: String) -> void:
		if d.size() > 400 or funde.size() > 20: return
		var x := Netz.lies(d); if x.get("t") is not String or x.t != "SK2!" or not Netz.zahl(x.get("p")): return
		var k := Netz.saeubere(str(x.get("k", "")), 12); if funde.has(k) and funde[k].ip != "127.0.0.1" and ip == "127.0.0.1": return
		funde[k] = {"ip": ip, "port": clampi(int(x.p), 1, 65535), "n": Netz.saeubere(str(x.get("n", "")), 16), "g": Netz.saeubere(str(x.get("g", "")), 4), "s": clampi(int(x.s), 1, 9) if Netz.zahl(x.get("s")) else 1, "passt": Netz.zahl(x.get("v")) and int(x.v) == PROTOKOLL, "zeit": Time.get_ticks_msec()}; gefunden.emit()
	func _wer(p: ENetPacketPeer) -> int:
		for g in gaeste: if gaeste[g].p == p: return g
		return 0
	func _wirt_ereignis(e: Array) -> void:
		var p: ENetPacketPeer = e[1]
		match e[0]:
			ENetConnection.EVENT_CONNECT:
				if int(e[2]) != PROTOKOLL: p.peer_disconnect_later(GRUND_VERSION); return
				var n := 0
				for i in range(2, PLAETZE + 1): if not gaeste.has(i): n = i; break
				if n == 0: p.peer_disconnect_later(GRUND_VOLL); return
				p.set_timeout(16, 5000, 9000); p.ping_interval(1000); _steuer(p, [1, n])
				for g in gaeste: _steuer(p, [2, g, 0]); _steuer(gaeste[g].p, [2, n, 0])
				gaeste[n] = {"p": p, "b": 30000.0, "n": 120.0, "zuviel": 0}; dazu.emit(n)
			ENetConnection.EVENT_DISCONNECT: _gast_fort(_wer(p), GRUND_WEG)
			ENetConnection.EVENT_RECEIVE:
				var d := p.get_packet(); var g := _wer(p); if g == 0: return
				var q: Dictionary = gaeste[g]; q.b -= d.size(); q.n -= 1.0
				if d.size() < 3 or d.size() > MAX_PAKET + 2 or q.b < 0.0 or q.n < 0.0 or int(e[3]) > 1:
					q.zuviel += 1; if q.zuviel > 300: wirf_raus(g, GRUND_FLUT)
				else: _verteile(d[0], g, d, int(e[3]) == 0)
	func _gast_fort(g: int, grund: int) -> void:
		if g == 0: return
		gaeste.erase(g)
		for x in gaeste.values(): _steuer(x.p, [3, g, grund])
		fort.emit(g, grund)
	func _gast_ereignis(e: Array) -> void:
		match e[0]:
			ENetConnection.EVENT_CONNECT: zumwirt.set_timeout(16, 5000, 9000); zumwirt.ping_interval(1000)
			ENetConnection.EVENT_DISCONNECT: _aus(int(e[2]) if int(e[2]) > 0 and int(e[2]) <= GRUND_STUMM else GRUND_WEG if ich > 0 else GRUND_STUMM)
			ENetConnection.EVENT_RECEIVE:
				var d := zumwirt.get_packet(); if d.size() < 2 or d.size() > MAX_PAKET + 2: return
				if int(e[3]) == 2:
					if d[1] < 1 or d[1] > PLAETZE: return
					match d[0]:
						1: if ich == 0: ich = d[1]; bereit.emit(ich); dazu.emit(1)
						2: if ich > 0 and d[1] != ich: dazu.emit(d[1])
						3: if ich > 0 and d.size() > 2: fort.emit(d[1], d[2])
				elif ich > 0 and d.size() > 2 and d[1] >= 1 and d[1] <= PLAETZE and (d[1] != ich or d[0] == ALLE_ECHO): paket.emit(d[1], d.slice(2))
	func wirf_raus(g: int, grund := GRUND_RAUS) -> void:
		if not gaeste.has(g): return
		gaeste[g].p.peer_disconnect_later(grund); _gast_fort(g, grund)
	func _aus(grund: int) -> void: _zu(); ende.emit(grund)
	func _zu() -> void:
		if ohr: ohr.close(); ohr = null
		if netz: netz.flush(); netz.destroy()
		netz = null; zumwirt = null; gaeste.clear(); ich = 0
	func trenne() -> void:
		if netz == null: return
		if zumwirt: zumwirt.peer_disconnect_now(GRUND_WEG)
		for g in gaeste.values(): g.p.peer_disconnect_now(GRUND_ENDE)
		_zu()
