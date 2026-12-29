shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D bild : source_color, filter_linear_mipmap; uniform vec3 zug = vec3(0.0); uniform float schwung = 0.2; uniform float flieh = 0.0; uniform vec4 farbe : source_color = vec4(1.0, 1.0, 1.0, 0.0);
#include "res://shader/falten.gdshaderinc"
void vertex() { fp = VERTEX; fw = UV2; VERTEX += faltversatz(NORMAL); float h = smoothstep(1.32, 0.25, UV2.y); float t = TIME; float k = h * h; vec3 v = zug * k; float a = UV2.x * 2.0; v.z -= (0.5 + 0.5 * sin(t * 5.0 + a + UV2.y * 5.0)) * k * schwung * 0.35; v.x += sin(t * 3.7 + UV2.y * 6.0 + a) * k * schwung * 0.16; v.y += length(zug.xz) * k * 0.32; VERTEX += v; VERTEX.xz *= 1.0 + flieh * k; VERTEX.y += flieh * k * 0.22; }
void fragment() {
	mat3 mv = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX); vec3 no = normalize(NORMAL * mv); vec4 fn = faltnorm(fp, FRONT_FACING ? no : -no); NORMAL = normalize(mv * fn.xyz); float gew = 0.92 + 0.08 * sin(UV.x * 1500.0) * sin(UV.y * 1500.0) * smoothstep(5.0, 1.5, length(VERTEX)); vec4 c = texture(bild, UV); float l = dot(c.rgb, vec3(0.3, 0.55, 0.15)); c.rgb = mix(c.rgb, farbe.rgb * (l * 2.6 + 0.05), farbe.a); ALBEDO = c.rgb * COLOR.rgb * (FRONT_FACING ? 1.0 : 0.55) * fn.w * gew; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5; ROUGHNESS = 1.0; }
