shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// Umhang der Vorschaufigur: wie umhang.gdshader, dazu Färbung (farbe.a = Stärke)
uniform sampler2D bild : source_color, filter_linear_mipmap; uniform vec4 farbe : source_color = vec4(1.0, 1.0, 1.0, 0.0);
#include "res://shader/falten.gdshaderinc"
void vertex() { fp = VERTEX; fw = UV2; VERTEX += faltversatz(NORMAL); float h = smoothstep(1.32, 0.25, VERTEX.y); float k = h * h; float a = VERTEX.x * 5.0; VERTEX.z -= (0.5 + 0.5 * sin(TIME * 2.2 + a + VERTEX.y * 5.0)) * k * 0.05; VERTEX.x += sin(TIME * 1.7 + VERTEX.y * 6.0 + a) * k * 0.03; }
void fragment() {
	mat3 mv = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX); vec3 no = normalize(NORMAL * mv); vec4 fn = faltnorm(fp, FRONT_FACING ? no : -no); NORMAL = normalize(mv * fn.xyz); float gew = 0.92 + 0.08 * sin(UV.x * 1500.0) * sin(UV.y * 1500.0) * smoothstep(5.0, 1.5, length(VERTEX)); vec4 c = texture(bild, UV); vec3 b = c.rgb * COLOR.rgb; float l = dot(b, vec3(0.3, 0.55, 0.15)); ALBEDO = mix(b, farbe.rgb * (l * 2.6 + 0.05), farbe.a) * (FRONT_FACING ? 1.0 : 0.55) * fn.w * gew; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5; ROUGHNESS = 1.0; }
