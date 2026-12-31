class_name Bauwerk
# Stoffe der in Blender gebauten Häuser: ein Shader und ein Bildstapel für alle, dazu die Halmkanten
static var FEIN := {}       # Name -> Netz mit allen Einzelheiten oder null
static var fest: ShaderMaterial; static var halme: ShaderMaterial; static var kaputt: ShaderMaterial; static var heil: ShaderMaterial; static var hecke: ShaderMaterial
static func _mach() -> void:
	fest = ShaderMaterial.new(); fest.shader = load("res://shader/bau.gdshader"); fest.set_shader_parameter("farbe", load("res://assets/bau/farbe.webp")); fest.set_shader_parameter("relief", load("res://assets/bau/relief.webp"))
	kaputt = fest.duplicate(); kaputt.shader = load("res://shader/bau_bruch.gdshader"); kaputt.set_shader_parameter("russ", 0.32); heil = kaputt.duplicate(); heil.set_shader_parameter("russ", 0.0)
	halme = ShaderMaterial.new(); halme.shader = load("res://shader/bau_halme.gdshader"); halme.set_shader_parameter("farbe", load("res://assets/bau/halme.webp"))
	hecke = ShaderMaterial.new(); hecke.shader = load("res://shader/hecke.gdshader"); hecke.set_shader_parameter("farbe", load("res://assets/boden/hecke.webp")); hecke.set_shader_parameter("relief", load("res://assets/boden/hecke_n.webp"))
static func stoffe(m: Mesh) -> void:
	for i in m.get_surface_count():
		var a := m.surface_get_material(i); if a == null or not a.resource_name.begins_with("BAU"): continue
		if fest == null: _mach()
		if m.resource_path.contains("irrgarten_") and not m.resource_path.contains("irrgarten_s"): m.surface_set_material(i, hecke); continue
		m.surface_set_material(i, halme if a.resource_name == "BAU_HALME" else fest)
static func kern() -> Material:
	if fest == null: _mach()
	return heil
static func bruch(m: Material) -> Material: return kaputt if m == fest and fest else m
# Abendlicht in den Fenstern und Regennässe
static func wetter(nacht: float, nass: float, alle := 0.0) -> void:
	if fest == null: return
	fest.set_shader_parameter("nacht", nacht); fest.set_shader_parameter("alle", alle); fest.set_shader_parameter("nass", nass); hecke.set_shader_parameter("nass", nass); kaputt.set_shader_parameter("nass", nass); heil.set_shader_parameter("nass", nass); halme.set_shader_parameter("nass", nass)
