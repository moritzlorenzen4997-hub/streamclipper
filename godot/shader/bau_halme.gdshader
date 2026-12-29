shader_type spatial;
// Halmkanten an Traufe und First, Blumen in den Fensterkästen
#include "res://shader/maasse.gdshaderinc"
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D farbe : source_color, filter_linear_mipmap, repeat_disable;
uniform float nass = 0.0;
global uniform vec4 windf;
varying float wz;
void vertex() { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wz = w.z; float f = UV.y < 0.5 ? UV.y * 2.0 : (1.0 - UV.y) * 2.0; VERTEX.xz += windf.xy * sin(TIME * 2.3 + w.x * 1.7 + w.z * 1.3) * 0.018 * f; }
void fragment() { vec4 t = texture(farbe, UV); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42; vec3 c = t.rgb * COLOR.rgb * 1.613; c = mix(c, vec3(0.78, 0.83, 0.90), frost(wz) * 0.6); ALBEDO = c * (1.0 - 0.35 * nass) * mix(0.6, 1.0, COLOR.a); AO = COLOR.a; ROUGHNESS = 0.95; if (!FRONT_FACING) NORMAL = -NORMAL; }
