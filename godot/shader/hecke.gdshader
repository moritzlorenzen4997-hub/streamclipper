shader_type spatial;
// Heckenwände der Irrgärten: gemaltes Laub, COLOR.rgb = Tönung (x 0.62), COLOR.a = Umgebungsschatten
#include "res://shader/maasse.gdshaderinc"
render_mode cull_disabled, diffuse_burley;
uniform sampler2D farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float nass = 0.0;
varying vec4 wo; varying vec3 wn;
void vertex() { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; float o = smoothstep(1.2, 2.6, VERTEX.y); VERTEX.xz += vec2(sin(TIME * 1.3 + w.x * 0.8 + w.y * 2.0), cos(TIME * 1.1 + w.z * 0.9)) * 0.018 * o; wo = vec4(VERTEX, w.z); }
void fragment() {
	vec3 a = abs(wn); vec2 u = a.y > 0.6 ? wo.xz : a.x > a.z ? vec2(wo.z, -wo.y) : vec2(wo.x, -wo.y); u *= 0.62;
	vec4 t = texture(farbe, u); vec4 t2 = texture(farbe, u * 0.37 + 0.31); float d = -VERTEX.z; vec3 c = t.rgb * mix(1.0, 0.55 + 1.2 * t2.a, 0.55) * COLOR.rgb * 2.1; c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.82); float ao = COLOR.a;
	NORMAL_MAP = texture(relief, u).xyz; NORMAL_MAP_DEPTH = 1.3 * smoothstep(60.0, 12.0, d);
	float fz = frost(wo.w) * smoothstep(0.55, 0.85, t.a + (a.y > 0.6 ? 0.35 : 0.0)); c = mix(c, vec3(0.78, 0.84, 0.92), fz * 0.9);
	ALBEDO = c * mix(0.62, 1.0, smoothstep(0.05, 0.6, ao)) * (1.0 - 0.3 * nass); ROUGHNESS = mix(0.78, 0.4, nass); SPECULAR = 0.25; AO = ao; AO_LIGHT_AFFECT = 0.25; BACKLIGHT = c * 0.18;
}
