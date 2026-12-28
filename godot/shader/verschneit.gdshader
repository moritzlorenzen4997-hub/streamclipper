shader_type spatial;
#include "res://shader/maasse.gdshaderinc"
// Gebäude und Kram in der Frostkrone: gleiche Textur, oben Schnee
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable; uniform float schere = 0.0; uniform vec4 farbe : source_color = vec4(1.0); uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
varying vec3 wn; varying vec3 wp;
void vertex() { wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 c = texture(bild, UV) * farbe; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = schere;
	float r = texture(rausch, wp.xz * 0.11 + wp.y * 0.07).g; float w = smoothstep(0.34, 0.66, wn.y + (r - 0.5) * 0.8 + (dot(c.rgb, vec3(0.33)) - 0.3) * 0.25);
	ALBEDO = mix(c.rgb, vec3(0.68, 0.75, 0.86) * (0.62 + 0.38 * r + 0.35 * dot(c.rgb, vec3(0.33))), w * 0.95); ROUGHNESS = 0.95; SPECULAR = 0.2;
}
