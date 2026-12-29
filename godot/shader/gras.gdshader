shader_type spatial;
#include "res://shader/maasse.gdshaderinc"
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled, shadows_disabled;
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable; uniform float weit = 46.0; uniform vec3 ton : source_color = vec3(1.0);
global uniform vec4 fels0; global uniform vec4 fels1; global uniform vec4 windf; global uniform vec4 sonnr; global uniform vec3 heldpos;
varying float hoch; varying float vari;
float ha(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
varying float trist; varying float schnee;
void vertex() { vec2 wo = MODEL_MATRIX[3].xz; trist = smoothstep(20.0, -60.0, wo.x) * smoothstep(20.0, -60.0, wo.y) * (1.0 - frost(wo.y)); schnee = frost(wo.y);
	vec3 o = MODEL_MATRIX[3].xyz; float d = distance(o.xz, CAMERA_POSITION_WORLD.xz); vari = ha(floor(o.xz * 3.0)); float s = 1.0 - smoothstep(weit * (0.55 + 0.4 * vari), weit, d);
	s *= step(fels1.z, min(length(o.xz - fels0.xy), min(length(o.xz - fels0.zw), length(o.xz - fels1.xy)))); VERTEX *= s; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = max(0.0, w.y - o.y); hoch = h; float t = TIME * windf.z;
	float g = sin(t * 1.6 + o.x * 0.35 + o.z * 0.28) * 0.5 + 0.5; vec3 v = vec3(windf.x, 0.0, windf.y) * (0.05 + 0.16 * g) * h * windf.w + vec3(sin(t * 4.0 + w.x * 3.0), 0.0, cos(t * 3.6 + w.z * 3.0)) * 0.03 * h;
	vec3 k = w - heldpos; float q = smoothstep(1.1, 0.2, length(k.xz)); v += vec3(normalize(k.xz + 0.001).x, -0.7, normalize(k.xz + 0.001).y) * q * h * 0.8;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * v; NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}
void fragment() { vec4 c = texture(bild, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.35; if (!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = c.rgb * ton * (0.7 + 0.45 * vari) * smoothstep(-0.25, 0.45, hoch); float durch = pow(max(dot(-VIEW, (VIEW_MATRIX * vec4(sonnr.xyz, 0.0)).xyz), 0.0), 3.0) * sonnr.w; BACKLIGHT = c.rgb * (0.3 + 1.2 * durch); ROUGHNESS = 1.0;  ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.34))) * vec3(0.66, 0.62, 0.56), trist * 0.85); ALBEDO = mix(ALBEDO, vec3(0.70, 0.74, 0.80), schnee * 0.6); }
