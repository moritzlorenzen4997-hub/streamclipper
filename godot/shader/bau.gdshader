shader_type spatial;
// Gebäude aus tools/blender/haeuser.py: UV2.x = Bildnummer, UV2.y = Leuchten bei Nacht, COLOR.rgb = Tönung (x 0.62), COLOR.a = Umgebungsschatten
#include "res://shader/maasse.gdshaderinc"
render_mode cull_back, diffuse_burley;
uniform sampler2DArray farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float nacht = 0.0; uniform float alle = 0.0; // blaue Stunde: in jedem Fenster brennt Licht
uniform float nass = 0.0;
uniform float russ = 0.0;
varying flat float bild; varying flat float glut; varying vec4 wo; varying float gz;
void vertex() { bild = floor(UV2.x + 0.5); glut = UV2.y; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wo = vec4(w, (MODEL_NORMAL_MATRIX * NORMAL).y); vec3 h = MODEL_MATRIX[3].xyz + floor(UV2.y * 3.0); gz = fract(sin(dot(h.xz, vec2(12.99, 78.23))) * 437.5); }
void fragment() {
	vec4 t = texture(farbe, vec3(UV, bild)); vec3 r = texture(relief, vec3(UV, bild)).rgb;
	vec3 c = t.rgb * COLOR.rgb * 1.613; float ao = COLOR.a; float d = -VERTEX.z;
	NORMAL_MAP = vec3(r.xy, 1.0); NORMAL_MAP_DEPTH = (bild < 0.5 ? 1.25 : bild == 2.0 ? 1.15 : 1.0) * smoothstep(75.0, 18.0, d);
	float rau = r.z; float sp = 0.3;
	// Regen läuft von oben: nasse Flächen dunkler und glatter
	float n = nass * clamp(wo.w * 0.7 + 0.55, 0.0, 1.0) * smoothstep(0.25, 0.8, ao); c *= 1.0 - 0.38 * n; rau = mix(rau, 0.35, n * 0.75);
	float fz = frost(wo.z) * smoothstep(0.35, 0.75, wo.w) * smoothstep(0.30, 0.65, ao); if (fz > 0.01) { c = mix(c, vec3(0.78, 0.83, 0.90) * (0.85 + 0.3 * t.g), fz * 0.94); rau = mix(rau, 0.75, fz); }
	c *= 1.0 - 0.72 * russ; if (bild == 6.0) sp = 0.6;
	ALBEDO = c * mix(0.74, 1.0, smoothstep(0.05, 0.65, ao)); AO = ao; AO_LIGHT_AFFECT = 0.25; ROUGHNESS = rau; SPECULAR = sp;
	if (glut > 0.0 && russ < 0.5) { float an = glut > 3.5 ? 1.0 : nacht * (glut > 2.0 ? 1.0 : step(0.24 * (1.0 - alle), gz)); vec2 q = UV * vec2(8.0, 6.25); float blei = smoothstep(0.012, 0.05, t.g); EMISSION = vec3(1.0, 0.50, 0.17) * an * blei * (glut > 3.5 ? 1.3 : glut > 2.0 ? 5.0 : 0.55 + 0.9 * t.g * 4.0) * (0.75 + 0.25 * sin(TIME * 1.7 + gz * 40.0) * sin(TIME * 2.9 + gz * 9.0)); }
}
