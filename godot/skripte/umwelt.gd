extends Node3D
# Landschaft, Himmel, Licht, Wetter, Bewuchs und Gebäude
const BODEN := ["gras", "wiese", "tot", "asche", "wald", "fels", "erde", "pflaster", "matsch", "dunkel", "schnee", "eis"]
var kam: Camera3D
var stunde := 9.0
var tempo := 24.0 / 1080.0     # ein Tag dauert 18 Minuten
var himmelslicht: DirectionalLight3D
var sonne: DirectionalLight3D
var umg: Environment
var himmel: ShaderMaterial
var kuppel: SubViewport
var m_wolk: ShaderMaterial
var _wt := 0.0
var _streif := 0
var wolkrect: ColorRect
var m_boden: ShaderMaterial
var m_wasser: ShaderMaterial
var boden: MeshInstance3D
var wasser: MeshInstance3D
var rausch: ImageTexture
var bew: PackedByteArray
var typen := {}
var zellen := {}
var netz := {}                 # Modellname -> Mesh
var warte := []
var letzte := Vector2i(999, 999)
var lampen: Array[Vector3] = []
var lichter: Array[OmniLight3D] = []
var laub_mat := {}
var regen := 0.0
var blitz := 0.0
var nebelplus := 0.0
var zusatznebel := 0.0          # Nebelwand der Ereignisse
var qual := 1                  # 0 niedrig, 1 mittel, 2 hoch
var ausgeblendet := false
var regenp: GPUParticles3D
var schneep: GPUParticles3D
var partikel := {}

func modell(n: String) -> Mesh:
	if not netz.has(n):
		var s: Node = load("res://assets/" + n + ".gltf").instantiate(); var m: Mesh = null
		for c in s.find_children("*", "MeshInstance3D", true, false): m = c.mesh; break
		netz[n] = m; s.free(); if m: Bauwerk.stoffe(m)
	return netz[n]

func aufbau(q: int) -> void:
	qual = q; for f in [_rausch, _himmel, _gelaende, _wasser, _ferne, _halme, _bewuchs, _gebaeude, _lampen, _wetter, _spiegel_bau, _kontakt_bau, _spur_bau]:
		var t := Time.get_ticks_msec(); f.call(); if OS.has_feature("editor"): print(f.get_method(), " ", Time.get_ticks_msec() - t)
	setz_qual(q)

signal detail(q: int)
func setz_qual(q: int) -> void:
	qual = q; var v := get_viewport()
	# Vereinfachte Stufen der Modelle früher nehmen: bei der kleineren Bildschärfe sieht man den Unterschied nicht
	v.mesh_lod_threshold = [5.0, 3.0, 1.2][q]; detail.emit(q)
	v.scaling_3d_scale = clampf([560.0, 760.0, 1080.0][q] / maxf(1.0, get_window().size.y), 0.35, 1.0); v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sonne.shadow_enabled = q > 0; sonne.directional_shadow_max_distance = [0, 42, 80][q]
	umg.ssao_enabled = q > 1; Figur.fleck_an = q == 0; umg.glow_enabled = q > 0; if strahl: strahl.visible = false; strahl.material_override.set_shader_parameter("schritte", [0, 9, 20][q])
	if spur: spur.material_override.set_shader_parameter("schritte", [0, 5, 12][q]); spur.material_override.set_shader_parameter("rundum", [0, 4, 8][q]); spur.material_override.set_shader_parameter("weit", [0.0, 24.0, 40.0][q]); spieg.material_override.set_shader_parameter("schritte", [0, 11, 20][q])
	for x in schein: x.material_override = m_lampe if q > 0 else null; (x.mesh as QuadMesh).size = Vector2(6.8, 6.8) if q > 0 else Vector2(2.6, 2.6)
	if spv: spv.render_target_update_mode = SubViewport.UPDATE_DISABLED; m_wasser.set_shader_parameter("spiegel_an", 0.0); spv.mesh_lod_threshold = [8.0, 6.0, 3.0][q]
	nahweit = [20.0, 30.0, 44.0][q]; for x in get_tree().get_nodes_in_group("bau_nah"): x.visibility_range_end = nahweit
	for x in get_tree().get_nodes_in_group("bau_fern"): x.visibility_range_begin = nahweit
	_halme_qual(q); v.msaa_3d = Viewport.MSAA_2X if q > 1 else Viewport.MSAA_DISABLED
	m_wolk.set_shader_parameter("schritte", [14, 20, 28][q])
	for t in typen.values(): t.mat_weit(float([0.62, 0.85, 1.15][q]))
	letzte = Vector2i(999, 999)   # Bewuchs behutsam nachziehen statt alles wegzuwerfen

func _rausch() -> void:
	# kachelbares Rauschen in drei Kanälen
	var im := Image.create(256, 256, false, Image.FORMAT_RGB8); var ch := []
	for i in 3:
		var n := FastNoiseLite.new(); n.seed = 5 + i; n.frequency = [0.012, 0.016, 0.02][i]; n.fractal_octaves = [5, 4, 4][i]
		ch.append(n.get_seamless_image(256, 256))
	for y in 256: for x in 256: im.set_pixel(x, y, Color(ch[0].get_pixel(x, y).r, ch[1].get_pixel(x, y).r, ch[2].get_pixel(x, y).r))
	im.generate_mipmaps(); rausch = ImageTexture.create_from_image(im)

func _himmel() -> void:
	himmel = ShaderMaterial.new(); himmel.shader = load("res://shader/himmel.gdshader"); 
	kuppel = SubViewport.new(); kuppel.size = Vector2i(512, 512); kuppel.use_hdr_2d = true; kuppel.transparent_bg = true; kuppel.disable_3d = true; kuppel.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(kuppel)
	m_wolk = ShaderMaterial.new(); m_wolk.shader = load("res://shader/wolken.gdshader"); m_wolk.set_shader_parameter("rausch", rausch); kuppel.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER; var cr := ColorRect.new(); cr.size = Vector2(512, 64); wolkrect = cr; cr.material = m_wolk; kuppel.add_child(cr); himmel.set_shader_parameter("wolkbild", kuppel.get_texture())
	var s := Sky.new(); s.sky_material = himmel; s.radiance_size = Sky.RADIANCE_SIZE_32; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	umg = Environment.new(); umg.background_mode = Environment.BG_SKY; umg.sky = s
	umg.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; umg.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	umg.tonemap_mode = Environment.TONE_MAPPER_AGX; umg.tonemap_exposure = 1.25; umg.tonemap_white = 6.0
	umg.fog_enabled = true; umg.fog_mode = Environment.FOG_MODE_EXPONENTIAL; umg.fog_sky_affect = 0.0; umg.fog_aerial_perspective = 0.0; umg.fog_sun_scatter = 0.25
	umg.glow_enabled = true; umg.glow_intensity = 0.75; umg.glow_bloom = 0.03; umg.glow_hdr_threshold = 1.0; umg.glow_hdr_scale = 2.0; for i in 7: umg.set_glow_level(i, [0.0, 0.5, 1.0, 0.8, 0.6, 0.0, 0.0][i])
	umg.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	umg.adjustment_enabled = true
	var we := WorldEnvironment.new(); we.environment = umg; add_child(we)
	sonne = DirectionalLight3D.new(); sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sonne.directional_shadow_split_1 = 0.22; sonne.shadow_bias = 0.06; sonne.shadow_normal_bias = 1.6; sonne.shadow_blur = 1.5; sonne.shadow_opacity = 0.97; sonne.light_angular_distance = 0.0; add_child(sonne)
	# Himmelslicht: schwaches kühles Licht von der sonnenfernen Seite. Es formt die Schattenseiten, die sonst flach wären.
	himmelslicht = DirectionalLight3D.new(); himmelslicht.shadow_enabled = false; himmelslicht.light_specular = 0.0; himmelslicht.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(himmelslicht)
	# Umgebungsverdeckung: dunkelt Ecken, Traufen und den Boden dicht an Gegenständen ab
	umg.ssao_radius = 1.4; umg.ssao_intensity = 1.8

func _gelaende() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ecken := {}
	var idx := 0
	for k in 6:
		var c := 1.5 * pow(2, k); var h: int = [32, 36, 48][qual]     # feineres Netz: runde Hügel und Berge auch in der Ferne
		for j in range(-h, h + 1): for i in range(-h, h + 1):
			if k > 0 and absi(i) < h / 2 and absi(j) < h / 2: continue
			var o := Vector2.ZERO
			if absi(i) == h and j % 2 != 0: o = Vector2(0, c)
			elif absi(j) == h and i % 2 != 0: o = Vector2(c, 0)
			st.set_uv2(o); st.add_vertex(Vector3(i * c, 0, j * c)); ecken[Vector3i(k, i, j)] = idx; idx += 1
		for j in range(-h, h): for i in range(-h, h):
			if k > 0 and i >= -h / 2 and i < h / 2 and j >= -h / 2 and j < h / 2: continue
			var a: int = ecken[Vector3i(k, i, j)]; var b: int = ecken[Vector3i(k, i + 1, j)]; var d: int = ecken[Vector3i(k, i, j + 1)]; var e: int = ecken[Vector3i(k, i + 1, j + 1)]
			if (i + j) & 1: for q in [a, b, d, b, e, d]: st.add_index(q)
			else: for q in [a, b, e, a, e, d]: st.add_index(q)
	m_boden = ShaderMaterial.new(); m_boden.shader = load("res://shader/boden.gdshader")
	var fa: Array[Image] = []; var na: Array[Image] = []
	for n in BODEN:
		for q in 2:
			var im: Image = load("res://assets/boden/" + n + ["", "_n"][q] + ".webp").get_image(); if im.is_compressed() and not RenderingServer.has_os_feature("etc2"): im.decompress()
			if not im.is_compressed(): im.convert(Image.FORMAT_RGBA8 if q == 0 else Image.FORMAT_RGB8)
			if not im.has_mipmaps(): im.generate_mipmaps()
			[fa, na][q].append(im)
	var tf := Texture2DArray.new(); tf.create_from_images(fa); var tn := Texture2DArray.new(); tn.create_from_images(na)
	var ht := ImageTexture.create_from_image(Image.create_from_data(W.N, W.N, false, Image.FORMAT_RF, W.hoehe.to_byte_array()))
	var mi := Image.create_from_data(W.N, W.N, false, Image.FORMAT_RGBA8, W.maske); mi.generate_mipmaps(); var ni := Image.create_from_data(W.N, W.N, false, Image.FORMAT_RGBA8, W.normal); ni.generate_mipmaps()
	for p in [["farbe", tf], ["norm", tn], ["hoehe", ht], ["maske", ImageTexture.create_from_image(mi)], ["normalen", ImageTexture.create_from_image(ni)], ["rausch", rausch]]: m_boden.set_shader_parameter(p[0], p[1])
	boden = MeshInstance3D.new(); boden.mesh = st.commit(); boden.material_override = m_boden; boden.custom_aabb = AABB(Vector3(-3000, -60, -3000), Vector3(6000, 300, 6000)); boden.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(boden)

var halme: MultiMeshInstance3D
var m_halme: ShaderMaterial
func _halme() -> void:
	# drei gekreuzte Karten je Staude, unten eng, oben nach außen geneigt
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := i * PI / 3.0 + 0.2; var q := Vector3(cos(a), 0, sin(a)) * 0.40; var n := Vector3(-sin(a), 0, cos(a)) * (0.10 if i % 2 else -0.10); var o := Vector3(0, 0.50, 0) + n; var k := [[-q - n * 0.5, 0.0, 0.0], [q - n * 0.5, 1.0, 0.0], [q * 1.1 + o, 1.0, 1.0], [-q * 1.1 + o, 0.0, 1.0]]
		for v in [0, 1, 2, 0, 2, 3]: st.set_uv(Vector2(k[v][1], k[v][2])); st.set_uv2(Vector2(i, 0)); st.add_vertex(k[v][0])
	m_halme = ShaderMaterial.new(); m_halme.shader = load("res://shader/halme.gdshader"); m_halme.set_shader_parameter("bild", load("res://assets/boden/halmbild.webp"))
	for k in ["hoehe", "maske", "normalen", "rausch"]: m_halme.set_shader_parameter(k, m_boden.get_shader_parameter(k))
	halme = MultiMeshInstance3D.new(); halme.material_override = m_halme; halme.cast_shadow = 0; halme.custom_aabb = AABB(Vector3(-3000, -60, -3000), Vector3(6000, 300, 6000)); halme.multimesh = MultiMesh.new(); halme.multimesh.transform_format = MultiMesh.TRANSFORM_3D; halme.multimesh.mesh = st.commit(); halme.layers = 2; add_child(halme)
func _halme_qual(q: int) -> void:
	var n: int = [44, 72, 108][q]; var ab: float = [0.56, 0.45, 0.37][q]; var mm := halme.multimesh; mm.instance_count = n * n; var r := RandomNumberGenerator.new(); r.seed = 7
	for i in n * n: mm.set_instance_transform(i, Transform3D(Basis(), Vector3((i % n + r.randf() * 0.9) * ab, 0, (i / n + r.randf() * 0.9) * ab)))
	m_halme.set_shader_parameter("feld", n * ab)

var spv: SubViewport          # planare Spiegelung: zweite Kamera unter dem Wasserspiegel
var spk: Camera3D
var spu: Environment
var strahl: MeshInstance3D
var m_lampe: ShaderMaterial
var _wn := 0.0
var _wsicht := false
var _bild := 0
func _spiegel_bau() -> void:
	spv = SubViewport.new(); spv.size = Vector2i(512, 230); spv.use_hdr_2d = true; spv.render_target_update_mode = SubViewport.UPDATE_DISABLED; spv.msaa_3d = Viewport.MSAA_DISABLED; spv.positional_shadow_atlas_size = 0; add_child(spv)
	spk = Camera3D.new(); spk.cull_mask = 1 | 4;   # 4 = selbstleuchtende Effekte
	spk.far = 800; spk.near = 0.2; spu = umg.duplicate(); spu.glow_enabled = false; spu.adjustment_enabled = false; spu.tonemap_mode = Environment.TONE_MAPPER_LINEAR; spu.tonemap_exposure = 1.0; spk.environment = spu; spv.add_child(spk); spk.current = true
	m_wasser.set_shader_parameter("spiegel", spv.get_texture())
	strahl = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1, 1); strahl.mesh = q; var m := ShaderMaterial.new(); m.shader = load("res://shader/strahlen.gdshader"); m.render_priority = 20; strahl.material_override = m; strahl.layers = 2; strahl.cast_shadow = 0; strahl.extra_cull_margin = 16000.0; strahl.visible = false; add_child(strahl)
	m_lampe = ShaderMaterial.new(); m_lampe.shader = load("res://shader/lampenlicht.gdshader"); m_lampe.set_shader_parameter("rausch", rausch); m_lampe.render_priority = 10
func _spiegel(dt: float, kerk: bool) -> void:
	_wn -= dt; _bild += 1; var k: Transform3D = kam.global_transform
	if _wn <= 0.0:
		_wn = 0.3; _wsicht = false
		if not kerk and qual > 0 and not W.info.get("staedte", []).any(func(s): return Vector2(s.v[0], s.v[1]).distance_to(Vector2(k.origin.x, k.origin.z)) < s.r):   # hinter Stadtmauern sieht man kein Wasser
			for a in [-0.75, -0.4, 0.0, 0.4, 0.75]:
				var v := -k.basis.z; v.y = 0; v = v.normalized().rotated(Vector3.UP, a)
				for d: float in [4.0, 9.0, 18.0, 32.0, 55.0, 85.0, 130.0]:
					var p: Vector3 = k.origin + v * d; if W.HL(p.x, p.z) < W.wasser(p.x, p.z) - 0.05: _wsicht = true
	var an: float = m_wasser.get_shader_parameter("spiegel_an") if m_wasser.get_shader_parameter("spiegel_an") != null else 0.0
	m_wasser.set_shader_parameter("spiegel_an", move_toward(an, 1.0 if _wsicht else 0.0, dt * 2.5))
	if not _wsicht: return
	if qual == 1 and _bild % 2 == 1: return
	var gr := get_viewport().get_visible_rect().size; var b := 384 if qual == 1 else 640; var neu := Vector2i(b, int(b * gr.y / gr.x)); if spv.size != neu: spv.size = neu
	var y: float = W.wasser(k.origin.x, k.origin.z); var f := -k.basis.z; f.y = -f.y; spk.fov = kam.fov; spk.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), Vector3(k.origin.x, 2.0 * y - k.origin.y, k.origin.z))
	for e in ["ambient_light_color", "ambient_light_energy", "fog_light_color", "fog_density", "fog_sun_scatter", "background_mode"]: spu.set(e, umg.get(e))
	spv.render_target_update_mode = SubViewport.UPDATE_ONCE
# Raytracing im Bildraum: Kontaktschatten und Ecken (ab Mittel), Spiegelung auf nassem Boden bei Regen und in feuchten Gewölben
var spur: MeshInstance3D; var spieg: MeshInstance3D; var naesse := 0.0
func _spur_bau() -> void:
	for x in [["spurlicht", -100], ["spurspiegel", -99]]:
		var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1, 1); mi.mesh = q; var m := ShaderMaterial.new(); m.shader = load("res://shader/%s.gdshader" % x[0]); m.render_priority = x[1]; mi.material_override = m; mi.layers = 2; mi.cast_shadow = 0; mi.extra_cull_margin = 16000.0; mi.visible = false; add_child(mi)
		if x[0] == "spurlicht": spur = mi
		else: spieg = mi; m.set_shader_parameter("rausch", rausch)
func _spuren(dt: float, dir: Vector3, t: float, trueb: float, eis: float, kerk: bool) -> void:
	naesse = move_toward(naesse, clampf(regen * 1.5, 0.0, 1.0) * (1.0 - eis), dt * (0.12 if regen > 0.1 else 0.012)); var gew: bool = kerk and not W.kerker is Innen
	spur.visible = qual > 0; spieg.visible = qual > 0 and ((naesse > 0.05 and not kerk) or gew)
	if spur.visible: spur.position = kam.global_position; var m: ShaderMaterial = spur.material_override; m.set_shader_parameter("licht", kam.global_basis.inverse() * dir); m.set_shader_parameter("sonne", 0.0 if kerk else lerpf(0.45, 1.0, t) * (1.0 - trueb * 0.7)); m.set_shader_parameter("ecken", 0.75 if kerk else 1.0)
	if spieg.visible: spieg.position = kam.global_position; var m: ShaderMaterial = spieg.material_override; var c: Color = umg.fog_light_color; m.set_shader_parameter("nass", 0.62 if gew else naesse); m.set_shader_parameter("innen", 1.0 if gew else 0.0); c = c * (0.10 if gew else 1.0); m.set_shader_parameter("himmel_f", Vector3(c.r, c.g, c.b))
func _strahlen(dir: Vector3, farbe: Color, st: float) -> void:
	var vor: float = (-kam.global_basis.z).dot(dir); strahl.visible = qual > 0 and st > 0.01 and vor > 0.15; if not strahl.visible: return
	var gr := get_viewport().get_visible_rect().size; var m: ShaderMaterial = strahl.material_override; strahl.position = kam.global_position; m.set_shader_parameter("sonne", kam.unproject_position(kam.global_position + dir * 100.0) / gr); m.set_shader_parameter("farbe", Vector3(farbe.r, farbe.g, farbe.b)); m.set_shader_parameter("kraft", st * smoothstep(0.15, 0.55, vor))
func _wasser() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 56
	for j in n + 1: for i in n + 1:
		var u := i * 2.0 / n - 1.0; var v := j * 2.0 / n - 1.0
		st.add_vertex(Vector3(signf(u) * pow(absf(u), 2.4) * 3600, 0, signf(v) * pow(absf(v), 2.4) * 3600))
	for j in n: for i in n:
		var a := j * (n + 1) + i
		for q in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]: st.add_index(q)
	m_wasser = ShaderMaterial.new(); m_wasser.shader = load("res://shader/wasser.gdshader"); m_wasser.set_shader_parameter("rausch", rausch); m_wasser.set_shader_parameter("hoehe", m_boden.get_shader_parameter("hoehe"))
	m_wasser.set_shader_parameter("strom", load("res://assets/welt/stroemung.png")); wasser = MeshInstance3D.new(); wasser.mesh = st.commit(); wasser.material_override = m_wasser; wasser.custom_aabb = AABB(Vector3(-6000, -20, -6000), Vector3(12000, 60, 12000)); wasser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wasser.layers = 2; add_child(wasser)

# Ferngebirge hinter dem Meer, Felsen in den Flüssen, Wolkenmeer in den Tälern, Fahnenleinen
var m_berge: ShaderMaterial; var m_talw: ShaderMaterial; var talw: MultiMeshInstance3D; var fahnen: Fahnen; var hoch_ := 0.0
func _ferne() -> void:
	m_berge = ShaderMaterial.new(); m_berge.shader = load("res://shader/berge.gdshader"); m_berge.set_shader_parameter("rausch", rausch); var b := MeshInstance3D.new(); b.mesh = modell("welt/gebirge"); b.material_override = m_berge; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.layers = 1; add_child(b)
	var je := {}; for f in W.info.get("flusssteine", []): var k: String = ["baeume/fels", "baeume/fels3", "baeume/fels5"][int(f[4])]; if not je.has(k): je[k] = []
	for f in W.info.get("flusssteine", []): je[["baeume/fels", "baeume/fels3", "baeume/fels5"][int(f[4])]].append(f)
	for k in je:
		var m := modell(k); var ab := m.get_aabb(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = je[k].size(); var i := 0
		for f in je[k]: var g: float = float(f[2]) * 2.2 / maxf(ab.size.x, ab.size.z); var u0 := W.H(f[0], f[1]) - 0.35; var gy := maxf(g * 0.8, (0.42 * float(f[2]) - u0) / ab.size.y); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, f[3]) * Basis.from_scale(Vector3(g, gy, g)), Vector3(f[0], u0 - ab.position.y * gy, f[1]))); i += 1
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; add_child(mi)
	var pm := PlaneMesh.new(); pm.size = Vector2(3800, 3800); pm.subdivide_width = 95; pm.subdivide_depth = 95; m_talw = ShaderMaterial.new(); m_talw.shader = load("res://shader/talwolken.gdshader"); m_talw.render_priority = 3; m_talw.set_shader_parameter("rausch", rausch); m_talw.set_shader_parameter("hoehe", m_boden.get_shader_parameter("hoehe")); pm.material = m_talw
	var tm := MultiMesh.new(); tm.transform_format = MultiMesh.TRANSFORM_3D; tm.mesh = pm; tm.instance_count = 6; for i in 6: tm.set_instance_transform(i, Transform3D())
	talw = MultiMeshInstance3D.new(); talw.multimesh = tm; talw.custom_aabb = AABB(Vector3(-4000, -10, -4000), Vector3(8000, 90, 8000)); talw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; talw.layers = 2; add_child(talw)
	if W.info.has("maste"):
		var c := CylinderMesh.new(); c.bottom_radius = 0.075; c.top_radius = 0.05; c.height = 4.4; c.radial_segments = 10; var hm := StandardMaterial3D.new(); hm.albedo_color = Color(0.20, 0.13, 0.08); hm.roughness = 0.9; c.material = hm; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = c; mm.instance_count = W.info.maste.size()
		for i in mm.instance_count: var q: Array = W.info.maste[i]; mm.set_instance_transform(i, Transform3D(Basis(), Vector3(q[0], float(q[1]) + 1.85, q[2])))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.visibility_range_end = 220.0; add_child(mi)
	fahnen = Fahnen.new(self); add_child(fahnen)
static func _glocke(x: float, a: float, b: float, c: float, d: float) -> float: return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))
func blaue_stunde() -> float: return maxf(_glocke(stunde, 19.3, 20.0, 20.7, 21.5), _glocke(stunde, 4.3, 4.9, 5.4, 6.1))
func alpengluehen() -> float: return maxf(_glocke(stunde, 18.2, 19.0, 19.6, 20.2), _glocke(stunde, 5.5, 6.0, 6.4, 7.1))
func _fernlicht(dt: float, wg: Vector3, dir: Vector3, zen: Color, hor: Color, sf: Color, t: float, trueb: float, kerk: bool, wind: float) -> void:
	var al: float = alpengluehen() * (1.0 - trueb); var gl := Color(1.0, 0.33, 0.20) * al * 1.75; var gr := lerpf(12.0, 44.0, clampf(smoothstep(18.4, 20.0, stunde) if stunde > 12.0 else 1.0 - smoothstep(5.6, 7.0, stunde), 0.0, 1.0)); var gv := Vector4(gl.r, gl.g, gl.b, gr)
	m_boden.set_shader_parameter("gluehen", gv); m_berge.set_shader_parameter("gluehen", gv); m_berge.set_shader_parameter("horizont", Vector3(hor.r, hor.g, hor.b)); m_berge.set_shader_parameter("L", dir); m_berge.set_shader_parameter("trueb", trueb)
	var li := sf * t * (1.25 - 0.95 * al) * (1.0 - trueb * 0.7) + Color(0.10, 0.13, 0.22) * (1.0 - t); var sc := (zen.lerp(Color(1, 1, 1) * (zen.get_luminance() + 0.05), 0.86) * 0.8 + hor * 0.40) * lerpf(1.2, 0.85, t); m_berge.set_shader_parameter("licht", Vector3(li.r, li.g, li.b)); m_berge.set_shader_parameter("schatten", Vector3(sc.r, sc.g, sc.b))
	# Talwolken: morgens und abends, im Hochland auch am Tag; von unten unsichtbar und dann ohne Kosten
	var di := clampf(maxf(maxf(blaue_stunde(), alpengluehen()) * 0.95, _glocke(stunde, 4.5, 5.5, 8.5, 10.5)) + W.gewichte(wg.x, wg.z)[4] * 0.36 + regen * 0.3, 0.0, 1.0)
	talw.visible = qual > 0 and not kerk and wg.y > 23.0 and di > 0.05; talw.multimesh.visible_instance_count = 6 if qual > 1 else 4
	if talw.visible: m_talw.set_shader_parameter("unten", lerpf(15.0, 27.0, W.gewichte(wg.x, wg.z)[4])); m_talw.set_shader_parameter("lagen", float(talw.multimesh.visible_instance_count)); m_talw.set_shader_parameter("mitte", Vector2(snappedf(wg.x, 40.0), snappedf(wg.z, 40.0))); m_talw.set_shader_parameter("dichte", di); var he := (Color(1, 0.97, 0.94).lerp(Color(1.0, 0.66, 0.55), al)) * lerpf(0.0, 0.92, t) * (1.0 - 0.45 * trueb) + hor * 0.75 * (1.0 - t); m_talw.set_shader_parameter("hell", Vector3(he.r, he.g, he.b)); var du := hor.lerp(zen, 0.45) * 0.85; m_talw.set_shader_parameter("dunkel", Vector3(du.r, du.g, du.b)); m_talw.set_shader_parameter("horizont", Vector3(hor.r, hor.g, hor.b))
	fahnen.visible = not kerk; if not kerk: fahnen.schritt(dt, wg, wind)

const TON := {"gras": Color(0.50, 0.60, 0.38), "gras2": Color(0.5, 0.6, 0.4), "gras6": Color(0.62, 0.72, 0.52), "gras7": Color(0.50, 0.60, 0.38), "gras8": Color(0.62, 0.72, 0.52), "gras3": Color(0.6, 0.68, 0.45), "gras4": Color(0.40, 0.38, 0.31), "gras5": Color(0.42, 0.42, 0.36), "schilf": Color(0.6, 0.7, 0.5), "schilf2": Color(0.7, 0.75, 0.6)}
class Typ:
	var name: String; var mesh: Mesh; var off: int; var z := {}; var weit: float; var schatten: bool; var gras: bool; var mats: Array[ShaderMaterial] = []; var basis: float
	func mat_weit(f: float) -> void:
		weit = basis * f if gras else basis
		for m in mats: m.set_shader_parameter("weit", weit)

func laub(tex: Texture2D, blatt: bool, weit: float, wind := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shader/laub.gdshader"); m.set_shader_parameter("bild", tex); m.set_shader_parameter("laub", 1.0 if blatt else 0.0); m.set_shader_parameter("weit", weit); m.set_shader_parameter("wind", wind); return m

func _bewuchs() -> void:
	bew = W._lies("bewuchs.bin"); 
	var ft := load("res://assets/welt/fernbild.png"); var qm := QuadMesh.new(); qm.size = Vector2(2, 1); qm.center_offset = Vector3(0, 0.5, 0)
	var fm := ShaderMaterial.new(); fm.shader = load("res://shader/fernbaum.gdshader"); fm.set_shader_parameter("bild", ft); qm.material = fm
	for g in ["baum", "klein"]:
		for n in W.info.bewuchs[g]:
			var d: Dictionary = W.info.bewuchs[g][n]; var t := Typ.new(); t.name = n; t.mesh = modell("baeume/" + n); t.off = int(d.off); var fels: bool = n.begins_with("fels")
			t.gras = n.begins_with("gras") or n in ["weizen", "mohn_0", "lavendel_0", "schilf", "schilf2", "seerose"]; t.schatten = g == "baum" or fels
			t.basis = 96.0 if g == "baum" else 130.0 if fels else 62.0 if n in ["mohn_0", "lavendel_0", "weizen", "schilf", "schilf2"] else 44.0 if t.gras else 70.0; t.weit = t.basis
			for c in d.z: t.z[int(c[0])] = [int(c[1]), int(c[2])]
			t.mesh = t.mesh.duplicate()
			for s in t.mesh.get_surface_count():
				var a: BaseMaterial3D = t.mesh.surface_get_material(s); var m: ShaderMaterial
				if t.gras: m = ShaderMaterial.new(); m.shader = load("res://shader/gras.gdshader"); m.set_shader_parameter("bild", a.albedo_texture); m.set_shader_parameter("weit", t.weit); m.set_shader_parameter("ton", TON.get(n, Color.WHITE))
				elif a.resource_name == "TOTHOLZ": m = ShaderMaterial.new(); m.shader = load("res://shader/totholz.gdshader"); m.set_shader_parameter("bild", a.albedo_texture); m.set_shader_parameter("rinde", a.normal_texture); m.set_shader_parameter("weit", t.weit); m.set_shader_parameter("laub", 0.0)
				else: m = laub(a.albedo_texture, a.transparency != 0, t.weit, 0.0 if fels else 1.0)
				if g == "baum" and not t.gras and not fels and a.transparency != 0:
					var k := AABB(); var vs: PackedVector3Array = t.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]; k = AABB(vs[0], Vector3.ZERO)
					for i in range(0, vs.size(), 7): k = k.expand(vs[i])
					var hz: float = k.end.y; var km := Vector3.ZERO; var kn := 0; var r0 := 0.0
					for i in range(0, vs.size(), 3):
						var q := vs[i]; if q.y > hz * 0.3: km += q; kn += 1
						elif q.y < hz * 0.08: r0 = maxf(r0, Vector2(q.x, q.z).length())
					km /= maxf(1.0, kn); var ks := 0.0; var unten := []
					for i in range(0, vs.size(), 3):
						if vs[i].y > hz * 0.3: ks += (vs[i] - km).length()
						if Vector2(vs[i].x, vs[i].z).length() > r0 * 2.2: unten.append(vs[i].y)
					unten.sort(); ks = maxf(0.5, ks / maxf(1.0, kn) * 1.35); m.set_shader_parameter("krone", Vector4(km.x, km.y, km.z, ks)); m.set_shader_parameter("rinde", load("res://assets/boden/rinde.png"))
					m.set_shader_parameter("stamm", Vector2(r0, maxf(hz * 0.06, unten[unten.size() / 50] if unten.size() else hz * 0.3)))
				t.mats.append(m); t.mesh.surface_set_material(s, m)
			typen[n] = t
	# Fernbäume: je Großzelle (256 m) ein Aufruf, die Puffer liegen fertig sortiert in fern.bin
	var fb := W._lies("fern.bin")
	for e in W.info.fern:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = qm; mm.instance_count = int(e[2]); mm.buffer = fb.slice(int(e[1]) * 64, int(e[1] + e[2]) * 64).to_float32_array()
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 14.0; add_child(mi); fernz[int(e[0])] = mi
	for t in typen.values():
		for k in t.z:
			if not zelltyp.has(k): zelltyp[k] = []
			zelltyp[k].append(t)
var fernz := {}               # Großzelle -> Fernbäume
var zelltyp := {}             # Zelle -> dort vorkommende Pflanzen
var _offen: Array[int] = []   # Zellen, die nach einem Schritt noch zu prüfen sind
var _streup := Vector3.ZERO

func _streu(p: Vector3) -> void:
	# Bewuchs rund um die Kamera; die Prüfung verteilt sich auf mehrere Bilder
	var c := Vector2i(int(floor((p.x + W.HALF) / 16.0)), int(floor((p.z + W.HALF) / 16.0)))
	if c != letzte and _offen.is_empty():
		letzte = c; _streup = p; var a := int(floor((p.x + W.HALF) / W.ZELLE)); var b := int(floor((p.z + W.HALF) / W.ZELLE))
		for j in range(maxi(0, b - 3), mini(W.NZ - 1, b + 3) + 1): for i in range(maxi(0, a - 3), mini(W.NZ - 1, a + 3) + 1): _offen.append(j * W.NZ + i)
		for k in zellen: if not k in _offen: _offen.append(k)
		_bau_pruef(p)
	for n in mini(7, _offen.size()): _pruef_zelle(_offen.pop_back())
func _zelld(k: int, p: Vector3) -> float:
	var dx := maxf(0.0, absf(p.x - ((k % W.NZ + 0.5) * W.ZELLE - W.HALF)) - 32.0); var dz := maxf(0.0, absf(p.z - ((k / W.NZ + 0.5) * W.ZELLE - W.HALF)) - 32.0); return sqrt(dx * dx + dz * dz)
func _pruef_zelle(k: int) -> void:
	var d := _zelld(k, _streup)
	if d > 150.0:
		if zellen.has(k): for n in zellen[k].values(): n.queue_free()
		zellen.erase(k); return
	if not zellen.has(k): zellen[k] = {}
	var hier: Dictionary = zellen[k]
	for t in zelltyp.get(k, []):
		var da: bool = hier.has(t.name)
		if d < t.weit + 14.0:
			if not da: warte.append([t, k])
			elif t.schatten: hier[t.name].cast_shadow = 1 if d < 24.0 else 0
		elif d > t.weit + 28.0 and da: hier[t.name].queue_free(); hier.erase(t.name)
func _lade(ms: float) -> void:
	# so viel nachladen, wie in die Zeit passt, das Nächste zuerst
	if warte.is_empty(): return
	var ende := Time.get_ticks_usec() + int(ms * 1000.0)
	while warte.size() > 0:
		var bi := 0; var bd := 1e9
		for i in mini(warte.size(), 40): var d := _zelld(warte[i][1], _streup); if d < bd: bd = d; bi = i
		var e: Array = warte[bi]; warte[bi] = warte[-1]; warte.pop_back(); var t: Typ = e[0]; var k: int = e[1]
		if zellen.has(k) and not zellen[k].has(t.name) and bd < t.weit + 28.0:
			var a: Array = t.z[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = t.mesh; mm.instance_count = a[1]
			mm.buffer = bew.slice(t.off + a[0] * 48, t.off + (a[0] + a[1]) * 48).to_float32_array()
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = 1 if t.schatten and bd < 24.0 else 0; add_child(mi); zellen[k][t.name] = mi
		if Time.get_ticks_usec() > ende: return
func sofort(p: Vector3) -> void:
	# nach Reisen: alles auf einmal, solange das Bild noch abgedeckt ist
	_offen.clear(); letzte = Vector2i(999, 999); _streu(p); while _offen.size() > 0: _streu(p)
	_lade(900.0); _bau_lade(900.0)

# Gebäude und Kram: beim Laden entstehen nur Listen je 64-m-Zelle, Knoten gibt es erst in Sichtweite.
# Klasse 0 = Kram, 1 = mittel, 2 = Häuser und Mauern; je Klasse ein eigener Umkreis.
const SICHT := [130.0, 260.0, 520.0]
var bauten := {}               # Klasse * 10000 + Zelle -> Objekte
var bauk := {}                 # dasselbe -> aufgestellte Knoten
var bauw: Array[int] = []      # noch aufzustellen
var baurest := []              # angefangene Zelle: [Schlüssel, nächstes Objekt]
var bauhaus: Node3D
var verschneit := {}
func _gebaeude() -> void:
	bauhaus = Node3D.new(); add_child(bauhaus); var nr := -1
	for o in W.info.obj:
		var m := modell(o[0]); if m == null: nr += 1; continue
		nr += 1; var g := m.get_aabb().size.length() * float(o[5]); var w := g * 26.0; var kl := 0 if w < SICHT[0] else 1 if w < SICHT[1] else 2
		var k := kl * 10000 + clampi(int((o[3] + W.HALF) / W.ZELLE), 0, W.NZ - 1) * W.NZ + clampi(int((o[1] + W.HALF) / W.ZELLE), 0, W.NZ - 1)
		if not bauten.has(k): bauten[k] = []
		bauten[k].append([m, Vector3(o[1], o[2], o[3]), float(o[4]), float(o[5]), clampf(w, 55.0, SICHT[2]), g, o[0], nr])
func _bau_pruef(p: Vector3) -> void:
	var a := int(floor((p.x + W.HALF) / W.ZELLE)); var b := int(floor((p.z + W.HALF) / W.ZELLE)); bauw.clear()
	for kl in 3:
		var n := ceili((SICHT[kl] + 24.0) / W.ZELLE)
		for j in range(maxi(0, b - n), mini(W.NZ - 1, b + n) + 1): for i in range(maxi(0, a - n), mini(W.NZ - 1, a + n) + 1):
			var k: int = kl * 10000 + j * W.NZ + i
			if bauten.has(k) and not bauk.has(k) and _zelld(k % 10000, p) < SICHT[kl] + 24.0: bauw.append(k)
	bauw.sort_custom(func(x, y): return _zelld(x % 10000, p) > _zelld(y % 10000, p))
	for k in bauk.keys():
		if _zelld(k % 10000, p) > SICHT[k / 10000] + 60.0:
			for n in bauk[k]: knoten.erase(n.get_meta("nr")); n.queue_free()
			bauk.erase(k)
			if baurest and baurest[0] == k: baurest = []
func _bau_lade(ms: float) -> void:
	if baurest.is_empty() and bauw.is_empty(): return
	var ende := Time.get_ticks_usec() + int(ms * 1000.0)
	while true:
		if baurest.is_empty():
			if bauw.is_empty(): return
			baurest = [bauw.pop_back(), 0]; bauk[baurest[0]] = []
		var l: Array = bauten[baurest[0]]; var o: Array = l[baurest[1]]; baurest[1] += 1
		if not weg.has(o[7]): _bau_eins(o, baurest[0])
		elif ruine.is_valid(): ruine.call(o[7])
		if baurest[1] >= l.size(): baurest = []
		if Time.get_ticks_usec() > ende: return
var knoten := {}               # Objektnummer (Stelle in W.info.obj) -> aufgestellter Knoten
var weg := {}                  # zerstört: wird nicht mehr aufgestellt
var ruine := Callable()        # stellt die Reste eines zerstörten Hauses hin
func nachstellen(nr: int) -> void:
	for k in bauk: for o in bauten[k]: if o[7] == nr: _bau_eins(o, k); return
# Fernansicht eines Baums am Ort p ändern
func fernbaum(p: Vector3, la: Transform3D) -> void:
	for mi in fernz.values():
		var mm: MultiMesh = mi.multimesh; if not mi.get_aabb().grow(20.0).has_point(Vector3(p.x, mi.get_aabb().get_center().y, p.z)): continue
		var b := mm.buffer
		for i in range(0, b.size(), 16): if absf(b[i + 3] - p.x) < 0.06 and absf(b[i + 11] - p.z) < 0.06: mm.set_instance_transform(i / 16, la); return
func _bau_eins(o: Array, k: int) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = o[0]; mi.set_meta("art", o[6]); mi.set_meta("nr", o[7]); mi.position = o[1]; mi.rotation.y = o[2]; mi.scale = Vector3.ONE * o[3]; mi.visibility_range_end = o[4]; mi.visibility_range_end_margin = 4.0; mi.lod_bias = 0.8
	if o[5] < 0.8: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if o[1].z < W.FROST + 6.0: _schneedecke(mi)
	bauhaus.add_child(mi); bauk[k].append(mi); knoten[o[7]] = mi
	if not Bauwerk.FEIN.has(o[6]):
		Bauwerk.FEIN[o[6]] = modell(o[6] + "_nah") if ResourceLoader.exists("res://assets/" + o[6] + "_nah.gltf") else null
	var fein: Mesh = Bauwerk.FEIN[o[6]]; if fein == null: return
	# Nah alle Einzelheiten, ab NAH Metern die leichte Fassung; den Schatten wirft immer die leichte
	var nah := _bau_kind(mi, fein); nah.visibility_range_end = nahweit; nah.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; nah.add_to_group("bau_nah")
	var sch := _bau_kind(mi, o[0]); sch.visibility_range_end = 95.0; sch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_begin = nahweit; mi.add_to_group("bau_fern")
var nahweit := 34.0
func _bau_kind(mi: MeshInstance3D, m: Mesh) -> MeshInstance3D: var k := MeshInstance3D.new(); k.mesh = m; k.lod_bias = 0.8; mi.add_child(k); return k
func _schneedecke(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_material(s) as BaseMaterial3D; if a == null: continue
		if not verschneit.has(a):
			var m := ShaderMaterial.new(); m.shader = load("res://shader/verschneit.gdshader"); m.set_shader_parameter("bild", a.albedo_texture); m.set_shader_parameter("farbe", a.albedo_color); m.set_shader_parameter("schere", 0.0 if a.transparency == 0 else 0.5); m.set_shader_parameter("rausch", rausch); verschneit[a] = m
		mi.set_surface_override_material(s, verschneit[a])

func stell(n: String, p: Vector3, rot := 0.0, s := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = modell(n); mi.position = p; mi.rotation.y = rot; mi.scale = Vector3.ONE * s; mi.visibility_range_end = 160.0; add_child(mi); return mi

func leuchtpunkt(farbe: Color, gr: float) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(gr, gr); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = farbe; m.albedo_texture = _punkt(); m.disable_fog = true; m.no_depth_test = false; q.material = m
	var mi := MeshInstance3D.new(); mi.mesh = q; mi.cast_shadow = 0; mi.layers = 4; return mi
var _pt: GradientTexture2D
func _punkt() -> Texture2D:
	if _pt == null:
		var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.28), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0, 0.3, 1]); _pt = GradientTexture2D.new(); _pt.gradient = g; _pt.fill = GradientTexture2D.FILL_RADIAL; _pt.fill_from = Vector2(0.5, 0.5); _pt.fill_to = Vector2(0.5, 0.0); _pt.width = 64; _pt.height = 64
	return _pt

var glas: StandardMaterial3D
var schein: Array[MeshInstance3D] = []
func _lampen() -> void:
	# Öllampen entlang der Wege: im Dunkeltal überall, sonst in den Dörfern
	for w in W.info.wege:
		var l := 0.0
		for i in range(1, w.size()):
			var a := Vector2(w[i - 1][0], w[i - 1][1]); var b := Vector2(w[i][0], w[i][1]); l += a.distance_to(b); var dunkel := b.x < -40 and b.y < -40 and b.y > W.FROST; var nah := false
			for z in W.info.zonen: if b.distance_to(Vector2(z.v[0], z.v[1])) < z.r: nah = true
			if l > (27.0 if dunkel else 21.0) and (dunkel or nah or b.length() < 34):
				var n := (b - a).normalized().orthogonal() * (2.9 if lampen.size() % 2 else -2.9); var p := b + n
				if W.frei(p.x, p.y, 0.3): lampen.append(Vector3(p.x, W.HL(p.x, p.y), p.y)); l = 0.0
	var sl := 0.0; var str: Array = W.info.strasse   # Königsstraße: alle 54 m eine Laterne, auch weitab der Dörfer
	for i in range(1, str.size()):
		var a := Vector2(str[i - 1][0], str[i - 1][1]); var b := Vector2(str[i][0], str[i][1]); sl += a.distance_to(b)
		if sl < 54.0 or (b.x < -40 and b.y < -40 and b.y > W.FROST): continue
		var p := b + (b - a).normalized().orthogonal() * (4.3 if lampen.size() % 2 else -4.3)
		if W.frei(p.x, p.y, 0.3) and not lampen.any(func(q): return Vector2(q.x, q.z).distance_to(b) < 24.0): lampen.append(Vector3(p.x, W.HL(p.x, p.y), p.y)); sl = 0.0
	for st in W.info.get("staedte", []): for q in st.laternen: lampen.append(Vector3(q[0], W.HL(q[0], q[1]), q[1]))
	var it := SurfaceTool.new(); it.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kasten := func(s: Vector3, p: Vector3, r := Vector3.ZERO) -> void:
		var b := BoxMesh.new(); b.size = s; it.append_from(b, 0, Transform3D(Basis.from_euler(r), p))
	kasten.call(Vector3(0.11, 2.7, 0.11), Vector3(0, 1.35, 0)); kasten.call(Vector3(0.75, 0.08, 0.08), Vector3(0.3, 2.62, 0)); kasten.call(Vector3(0.5, 0.06, 0.06), Vector3(0.17, 2.4, 0), Vector3(0, 0, 0.8))
	for q in [[0.24, 2.44], [0.26, 2.02]]: kasten.call(Vector3(q[0], 0.04, q[0]), Vector3(0.6, q[1], 0))
	for q in [Vector2(0.1, 0.1), Vector2(-0.1, 0.1), Vector2(0.1, -0.1), Vector2(-0.1, -0.1)]: kasten.call(Vector3(0.022, 0.4, 0.022), Vector3(0.6 + q.x, 2.23, q.y))
	kasten.call(Vector3(0.14, 0.09, 0.14), Vector3(0.6, 2.5, 0), Vector3(0, 0.78, 0)); var pm := it.commit(); var hm := StandardMaterial3D.new(); hm.albedo_color = Color(0.13, 0.10, 0.08); hm.roughness = 0.9; pm.surface_set_material(0, hm)
	glas = StandardMaterial3D.new(); glas.albedo_color = Color(0.4, 0.3, 0.15); glas.emission_enabled = true; glas.emission = Color(1.0, 0.55, 0.18); glas.emission_energy_multiplier = 0.0; var gm := BoxMesh.new(); gm.size = Vector3(0.15, 0.3, 0.15); gm.material = glas
	for m in [[pm, Vector3.ZERO], [gm, Vector3(0.6, 2.22, 0)]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m[0]; mm.instance_count = lampen.size()
		for i in lampen.size(): var bs := Basis(Vector3.UP, i * 2.4); mm.set_instance_transform(i, Transform3D(bs, lampen[i] + bs * m[1]))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; add_child(mi); mi.cast_shadow = 0
	for i in lampen.size(): lampen[i] += Basis(Vector3.UP, i * 2.4) * Vector3(0.6, 2.2, 0)
	for i in 5:
		var o := OmniLight3D.new(); o.omni_range = 13.0; o.light_color = Color(1.0, 0.66, 0.36); o.light_energy = 0; o.shadow_enabled = false; o.omni_attenuation = 1.2; add_child(o); lichter.append(o)
	for i in 14: var s := leuchtpunkt(Color(1.0, 0.55, 0.2, 0.8), 2.6); s.layers = 2; s.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8)); add_child(s); s.visible = false; schein.append(s)

func _wetter() -> void:
	regenp = GPUParticles3D.new(); regenp.amount = 700; regenp.lifetime = 0.7; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(14, 1, 14); pm.direction = Vector3(0.12, -1, 0.05); pm.spread = 1; pm.initial_velocity_min = 19; pm.initial_velocity_max = 23; pm.gravity = Vector3.ZERO; regenp.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.014, 0.62); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.75, 0.82, 0.95, 0.28); m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; q.material = m; regenp.draw_pass_1 = q; regenp.emitting = false; regenp.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40)); add_child(regenp)
	schneep = GPUParticles3D.new(); schneep.amount = 420; schneep.lifetime = 5.0; schneep.preprocess = 4.0; var sm := ParticleProcessMaterial.new(); sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; sm.emission_box_extents = Vector3(17, 1, 17); sm.direction = Vector3(0.45, -1, 0.2); sm.spread = 14; sm.initial_velocity_min = 1.7; sm.initial_velocity_max = 2.9; sm.gravity = Vector3.ZERO; sm.scale_min = 0.6; sm.scale_max = 1.5; schneep.process_material = sm
	var sq := QuadMesh.new(); sq.size = Vector2(0.055, 0.055); var sf := StandardMaterial3D.new(); sf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sf.albedo_color = Color(0.92, 0.95, 1.0, 0.85); sf.albedo_texture = _punkt(); sf.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sq.material = sf; schneep.draw_pass_1 = sq; schneep.emitting = false; schneep.visibility_aabb = AABB(Vector3(-22, -22, -22), Vector3(44, 44, 44)); add_child(schneep)

func tag() -> float: return smoothstep(5.2, 7.2, stunde) * (1.0 - smoothstep(18.6, 20.6, stunde))
func nacht() -> bool: return stunde > 20.2 or stunde < 5.6

func mix4(g: Array, a: Array) -> Variant:
	var s = a[0] * g[0]
	for i in range(1, mini(a.size(), g.size())): s += a[i] * g[i]
	return s

func schritt(dt: float, p: Vector3) -> void:
	stunde = fmod(stunde + dt * tempo, 24.0); var g := W.gewichte(p.x, p.z); var t := tag(); var kerk: bool = W.kerker != null
	t *= 1.0 - 0.90 * g[2]
	var w := (stunde - 6.0) / 13.6 * PI; var hoch := sin(w); var daem := (1.0 - smoothstep(0.02, 0.45, absf(hoch))) if t > 0.01 else 0.0
	var dir := Vector3(cos(w) * 0.9, maxf(0.16, hoch * 0.62), 0.55).normalized() if tag() > 0.03 and g[2] < 0.6 else Vector3(-0.35, 0.60, -0.4).normalized()
	sonne.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP)
	var sf := Color(1.0, 0.88, 0.70).lerp(Color(1.0, 0.56, 0.27), daem); var trueb: float = mix4(g, [0.0, 0.0, 0.62, 0.35, 0.22]) + regen * 0.3
	var mond := Color(0.50, 0.55, 0.95); sonne.light_color = mond.lerp(sf, smoothstep(0.03, 0.3, t)); sonne.light_energy = lerpf(1.5, 2.25, t) * (1.0 - trueb * 0.72 * t) if absf(t - 0.03) > 0.004 else 0.0
	var ztag := Color(0.10, 0.26, 0.62); var htag: Color = mix4(g, [Color(0.58, 0.67, 0.76), Color(0.84, 0.72, 0.70), Color(0.25, 0.29, 0.33), Color(0.44, 0.44, 0.47), Color(0.66, 0.74, 0.86)])
	var hd := htag.lerp(Color(0.95, 0.55, 0.32), daem * 0.75 * (1.0 - trueb)); var hor := (Color(0.050, 0.070, 0.125).lerp(Color(0.17, 0.135, 0.25), g[2])).lerp(hd, t); var zen := (Color(0.012, 0.020, 0.052).lerp(Color(0.026, 0.024, 0.075), g[2])).lerp(ztag.lerp(Color(0.16, 0.18, 0.21), trueb * 0.9), t)
	var bl: float = blaue_stunde() * (1.0 - g[2]) * (1.0 - trueb); hor = hor.lerp(Color(0.27, 0.38, 0.66), bl * 0.88); zen = zen.lerp(Color(0.045, 0.105, 0.33), bl * 0.92); var ag: float = alpengluehen() * (1.0 - trueb)
	if blitz > 0.0: blitz = maxf(0.0, blitz - dt * 3.2); hor += Color(0.3, 0.34, 0.5) * blitz
	himmel.set_shader_parameter("zenit", zen); himmel.set_shader_parameter("horizont", hor); himmel.set_shader_parameter("sonne", sf * t * (1.0 - trueb * 0.8) + Color(0.05, 0.07, 0.12) * (1.0 - t)); himmel.set_shader_parameter("sterne", (1.0 - t) * (1.0 - trueb)); himmel.set_shader_parameter("blitz", blitz)
	_wt += dt
	# Wolken streifenweise rechnen: jedes Bild ein Achtel, damit kein einzelnes Bild länger dauert
	if _streif == 0: m_wolk.set_shader_parameter("zeit", Time.get_ticks_msec() * 0.001); m_wolk.set_shader_parameter("L", dir)
	wolkrect.position.y = _streif * 64.0; m_wolk.set_shader_parameter("ab", _streif / 8.0); kuppel.render_target_update_mode = SubViewport.UPDATE_ONCE; _streif = (_streif + 1) % 8
	m_wolk.set_shader_parameter("sonne", sf * t * (1.0 - trueb * 0.8)); m_wolk.set_shader_parameter("wolken", mix4(g, [0.42, 0.36, 0.88, 0.80, 0.62]) + regen * 0.2); m_wolk.set_shader_parameter("hell", Color(0.05, 0.06, 0.10).lerp(Color(1.0, 0.98, 0.95).lerp(Color(1.0, 0.7, 0.5), daem) * lerpf(1.0, 0.5, trueb), t).lerp(Color(0.30, 0.38, 0.62), bl * 0.8).lerp(Color(1.0, 0.50, 0.42), ag * 0.6)); m_wolk.set_shader_parameter("dunkel", Color(0.012, 0.016, 0.03).lerp(Color(0.50, 0.56, 0.66) * lerpf(1.0, 0.36, trueb), t).lerp(Color(0.10, 0.15, 0.32), bl * 0.8).lerp(Color(0.34, 0.27, 0.38), ag * 0.6))
	if qual > 0 and not kerk: _kontakt(p)
	if kontakt: kontakt.visible = qual > 0 and not kerk; kontakt.material_override.set_shader_parameter("kraft", lerpf(0.40, 0.54, t))
	umg.ambient_light_color = Color(0.30, 0.33, 0.58).lerp(Color(0.78, 0.83, 0.92).lerp(Color(0.95, 0.75, 0.62), daem * 0.6), t); umg.ambient_light_energy = lerpf(1.7, 0.72, t) * lerpf(1.0, 0.8, trueb * t) + blitz * 0.8
	umg.ambient_light_energy *= lerpf(0.80, 0.98, t) * (1.0 + 0.45 * daem); himmelslicht.look_at_from_position(Vector3.ZERO, -Vector3(-dir.x * 0.75, 0.80, -dir.z * 0.75).normalized(), Vector3.UP); himmelslicht.light_color = umg.ambient_light_color.lerp(Color(0.62, 0.76, 1.0), 0.5 * t); himmelslicht.light_energy = lerpf(0.40, 0.66, t) * (1.0 + 0.5 * trueb * t); himmelslicht.visible = not kerk
	himmelslicht.light_color = himmelslicht.light_color.lerp(Color(0.38, 0.54, 1.0), bl * 0.8); umg.ambient_light_color = umg.ambient_light_color.lerp(Color(0.36, 0.50, 0.95), bl * 0.75); umg.ambient_light_energy *= 1.0 + 0.25 * bl; sonne.light_energy *= (1.0 - 0.6 * bl) * (1.0 - 0.45 * alpengluehen())
	umg.fog_light_color = hor.lerp(Color(0.40, 0.58, 0.88) * (0.15 + hor.get_luminance()), 0.42 * (1.0 - trueb) * maxf(t * (1.0 - daem), bl)).lerp(Color(0.30, 0.31, 0.47), 0.72 * ag); umg.fog_light_color = umg.fog_light_color.lerp(Color(0.17, 0.19, 0.26).lerp(Color(0.62, 0.66, 0.70), t), minf(1.0, zusatznebel * 14.0)); umg.fog_light_energy = 1.0; umg.fog_sun_scatter = (0.22 + 0.35 * daem) * t; umg.fog_density = mix4(g, [0.0019, 0.0021, 0.0110, 0.0036, 0.0013]) * (1.0 + 0.9 * daem * t) + regen * 0.002 + nebelplus + zusatznebel; umg.fog_height = 5.0; umg.fog_height_density = mix4(g, [0.010, 0.008, 0.030, 0.012, 0.0]) * (0.35 + 0.65 * maxf(daem, 1.0 - t))
	umg.adjustment_saturation = mix4(g, [1.10, 1.20, 0.86, 1.0, 0.94]); umg.adjustment_contrast = mix4(g, [0.98, 0.98, 1.02, 1.04, 1.03]); umg.adjustment_brightness = 1.0; umg.adjustment_contrast = lerpf(1.04, umg.adjustment_contrast, t); umg.tonemap_exposure = lerpf(1.15 - 0.35 * g[4], 0.84 - 0.06 * g[4], t)
	if kerk:
		sonne.light_energy = 0.0; umg.ambient_light_color = W.kerker.licht; umg.ambient_light_energy = 0.55; umg.fog_light_color = W.kerker.licht * 0.10; umg.fog_density = 0.022; umg.adjustment_contrast = 1.05; umg.adjustment_saturation = 1.0; umg.tonemap_exposure = 1.25; umg.background_mode = Environment.BG_COLOR; umg.fog_sun_scatter = 0.0; umg.background_color = Color(0.008, 0.008, 0.012); if W.kerker.stil: _kerkerluft(W.kerker)
		if W.kerker is Riesenhoehle: W.kerker.luftbild(umg)
	elif umg.background_mode != Environment.BG_SKY: umg.background_mode = Environment.BG_SKY
	if kerk != ausgeblendet:
		ausgeblendet = kerk; bauhaus.visible = not kerk
		for c in get_children(): if c is GeometryInstance3D and not (c is MeshInstance3D and c in schein): c.visible = not kerk
	var wg := p; if kam: wg = kam.global_position
	var m := Vector2(snappedf(wg.x, 12.0), snappedf(wg.z, 12.0)); m_boden.set_shader_parameter("mitte", m); m_halme.set_shader_parameter("mitte", Vector2(wg.x, wg.z) + (Vector2(p.x - wg.x, p.z - wg.z)).normalized() * m_halme.get_shader_parameter("feld") * 0.36); m_wasser.set_shader_parameter("mitte", m); m_boden.set_shader_parameter("nass", regen * (1.0 - g[4])); m_wasser.set_shader_parameter("himmel", hor.lerp(zen, 0.35)); m_wasser.set_shader_parameter("flut", W.flut); m_wasser.set_shader_parameter("sturm", g[3])
	var wi: float = mix4(g, [0.8, 0.7, 1.1, 2.2, 1.5]) + regen * 0.6; RenderingServer.global_shader_parameter_set("windf", Vector4(1, 0.4, 1.0, wi)); RenderingServer.global_shader_parameter_set("heldpos", p); var sr := sonne.global_basis.z; RenderingServer.global_shader_parameter_set("sonnr", Vector4(sr.x, sr.y, sr.z, 0.0 if kerk else t * (1.0 - regen)))
	if not kerk or talw.visible: _fernlicht(dt, wg, dir, zen, umg.fog_light_color if not kerk else hor, sf, t, clampf(trueb, 0.0, 1.0), kerk, wi)
	Bauwerk.wetter(maxf(maxf(smoothstep(0.42, 0.10, t), daem * 0.75), bl), regen * (1.0 - g[4]), 1.0 if bl > 0.3 else 0.0)
	if not kerk: _streu(wg); _lade(1.3); _bau_lade(0.5)
	_licht(p, 1.0 - t, g[2], kerk)
	if kam: _spiegel(dt, kerk); _spuren(dt, dir, t, trueb, g[4], kerk); _strahlen(dir, sf.lerp(mond, 1.0 - smoothstep(0.03, 0.3, t)), 0.0 if kerk else lerpf(0.22, 0.75 + 0.5 * daem, t) * (1.0 - trueb * 0.6 * t))
	var sch := g[4] as float > 0.5   # in der Frostkrone fällt Schnee statt Regen, ein wenig immer
	regenp.emitting = regen > 0.15 and not kerk and not sch; regenp.global_position = wg + Vector3(0, 8, 0)
	schneep.emitting = sch and not kerk; schneep.global_position = wg + Vector3(0, 7, 0); schneep.speed_scale = 1.0 + regen * 1.4; schneep.amount_ratio = clampf(0.45 + regen, 0.0, 1.0)

# Dungeons mit eigenem Stil: Nebel, Umgebungslicht und Farbe des Streulichts
func _kerkerluft(k) -> void:
	var s: Dictionary = k.stil.s; var ab: float = clampf(k.licht.get_luminance() / maxf(0.01, k.th.licht.get_luminance()), 0.0, 1.0)
	umg.ambient_light_energy = float(s.um); umg.fog_light_color = Color(s.nebel[0]) * lerpf(0.2, 1.0, ab); umg.fog_density = s.nebel[1]; umg.background_color = Color(s.nebel[0]) * 0.5 * ab
var _lt := 0.0
var traglicht: OmniLight3D
var _nah := []
var _lampkerk := false
func _licht(p: Vector3, nachtf: float, dunkel: float, kerk: bool) -> void:
	var an := maxf(smoothstep(0.35, 0.8, nachtf), dunkel); var z := Time.get_ticks_msec() * 0.001; glas.emission_energy_multiplier = 5.0 * an
	if z - _lt > 0.5:
		_lt = z; _nah = []; var l: Array = W.kerker.fackeln if kerk else lampen
		for q in l:
			var d := p.distance_squared_to(q)
			if d < 9000.0: _nah.append([d, q])
		_nah.sort_custom(func(a, b): return a[0] < b[0])
	for i in lichter.size():
		if i < _nah.size() and (an > 0.02 or kerk):
			var q: Vector3 = _nah[i][1]; lichter[i].visible = true; lichter[i].position = q; var f := 0.82 + 0.13 * sin(z * 9.0 + q.x * 3.0) + 0.1 * sin(z * 23.0 + q.z)
			if dunkel > 0.5 and sin(z * 0.7 + q.x) > 0.93: f *= 0.25 + 0.5 * absf(sin(z * 31.0))
			lichter[i].light_color = Color(1.0, 0.80, 0.58) if kerk else Color(1.0, 0.66, 0.36); lichter[i].light_energy = (7.0 if kerk else 10.0) * f * (1.0 if kerk else an) * smoothstep(90.0, 45.0, p.distance_to(q))
			if kerk and W.kerker.leucht.has(q): var e: Array = W.kerker.leucht[q]; lichter[i].light_color = e[0]; lichter[i].light_energy = e[1] * lerpf(1.0, f, e[2])
		else: lichter[i].visible = false
	if traglicht == null: traglicht = OmniLight3D.new(); traglicht.omni_range = 9.0; traglicht.omni_attenuation = 1.1; traglicht.light_color = Color(0.86, 0.72, 1.0); traglicht.shadow_enabled = false; add_child(traglicht)
	traglicht.visible = kerk or nachtf > 0.4; traglicht.position = p + Vector3(0, 2.3, 0); traglicht.light_energy = ((2.8 if W.kerker.stil else 2.0) if kerk else 1.0 * nachtf) * (0.95 + 0.05 * sin(z * 7.0))
	if kerk != _lampkerk: _lampkerk = kerk; m_lampe.set_shader_parameter("farbe", W.kerker.stil.s.lampe[1] if kerk and W.kerker.stil else Color(1.0, 0.55, 0.22))
	for i in schein.size():
		schein[i].visible = i < _nah.size() and (an > 0.02 or kerk)
		if schein[i].visible and qual > 0: schein[i].position = _nah[i][1]; schein[i].transparency = 0.0; schein[i].set_instance_shader_parameter("kraft", (1.0 if kerk else an) * lichter[mini(i, lichter.size() - 1)].light_energy / 8.0 if i < lichter.size() else 0.8 * an)
		elif schein[i].visible: schein[i].position = _nah[i][1]; schein[i].transparency = 1.0 - 0.55 * (1.0 if kerk else an) * (0.85 + 0.15 * sin(z * 11.0 + i))

# ── Kontaktschatten: jeder Gegenstand und Stamm in der Nähe dunkelt den Boden an seinem Fuß ab ──
var kontakt: MultiMeshInstance3D
var _kort := Vector3(1e9, 0, 0)
func _kontakt_bau() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 8
	for j in n + 1: for i in n + 1: st.add_vertex(Vector3(i * 2.0 / n - 1.0, 0, j * 2.0 / n - 1.0))
	for j in n: for i in n: var a := j * (n + 1) + i; for q in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]: st.add_index(q)
	var m := ShaderMaterial.new(); m.shader = load("res://shader/kontakt.gdshader"); m.set_shader_parameter("hoehe", m_boden.get_shader_parameter("hoehe")); m.set_shader_parameter("halb", W.HALF); m.render_priority = -2
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = st.commit(); mm.instance_count = 160; mm.visible_instance_count = 0
	kontakt = MultiMeshInstance3D.new(); kontakt.multimesh = mm; kontakt.material_override = m; kontakt.cast_shadow = 0; kontakt.layers = 2; kontakt.custom_aabb = AABB(Vector3(-3000, -60, -3000), Vector3(6000, 300, 6000)); add_child(kontakt)
func _kontakt(p: Vector3) -> void:
	if kontakt == null or p.distance_squared_to(_kort) < 25.0: return
	_kort = p; var mm := kontakt.multimesh; var n := 0; var da := {}; var c := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0)); var ring := []
	for j in range(-5, 6): for i in range(-5, 6): if i * i + j * j < 29: ring.append(Vector2i(i, j))
	ring.sort_custom(func(a, b): return a.length_squared() < b.length_squared())
	for z in ring:
		for k in W.hind(c + z):
			if n >= mm.instance_count: break
			var id := Vector2i(roundi(k[0] * 20.0), roundi(k[1] * 20.0)); if da.has(id) or k[5] < 0.3: continue
			da[id] = true; var kr: bool = k[3] == 0; mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, k[4]), Vector3(k[0], 0, k[1]))); mm.set_instance_custom_data(n, Color(k[2], k[2] if kr else k[3], 1.0 if kr else 0.0, 1.0)); n += 1
	mm.visible_instance_count = n
