shader_type spatial;
#include "res://shader/maasse.gdshaderinc"
// Kahle Bäume: Rinde mit Relief, eingerechnete Schatten, leichter Wind, weiches Ausblenden zum Fernbild
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled;
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D rinde : filter_linear_mipmap, repeat_enable;
uniform float weit = 100.0; uniform float laub = 0.0; global uniform vec4 windf;
varying float aus; varying float vari; varying float trist; varying float schnee; varying vec3 ob;
float ha(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
uniform float schnitt = -1000.0; // gefällt: der Stamm endet hier
void vertex() { VERTEX.y = max(VERTEX.y, schnitt);
	vec3 o = MODEL_MATRIX[3].xyz; trist = smoothstep(20.0, -60.0, o.x) * smoothstep(20.0, -60.0, o.z) * (1.0 - frost(o.z)); schnee = frost(o.z); vari = ha(floor(o.xz)); aus = smoothstep(weit - 12.0, weit, distance(o.xz, CAMERA_POSITION_WORLD.xz));
	if (aus >= 0.999) { VERTEX = vec3(0.0); } else {
	float h = max(0.0, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - o.y); float t = TIME * windf.z; float r = length(VERTEX.xz);
	vec3 s = vec3(windf.x, 0.0, windf.y) * (0.0010 * h * h * (0.7 + 0.5 * sin(t * 0.9 + o.x * 0.13 + o.z * 0.17))) + vec3(0.0, sin(t * 1.9 + r * 0.8 + o.x), 0.0) * 0.012 * r * windf.w; VERTEX += inverse(mat3(MODEL_MATRIX)) * s; }
}
void fragment() {
	if (aus > 0.0) { float b = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))); if (b < aus) discard; }
	vec3 c = texture(bild, UV).rgb * COLOR.rgb * (0.82 + 0.36 * vari); NORMAL_MAP = texture(rinde, UV).rgb; NORMAL_MAP_DEPTH = 1.3; ROUGHNESS = 1.0;
	c = mix(c, vec3(dot(c, vec3(0.34))) * vec3(0.80, 0.77, 0.73), trist * 0.7); vec3 n = NORMAL; if (schnee > 0.01) { float w = schnee * smoothstep(0.25, 0.75, dot(n, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)); c = mix(c, vec3(0.62, 0.69, 0.80), w * 0.9); } ALBEDO = c;
}
