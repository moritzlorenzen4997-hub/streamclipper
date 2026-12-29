shader_type spatial;
#include "res://shader/maasse.gdshaderinc"
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled, shadows_disabled;
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_disable; uniform float nah = 88.0; uniform float raster = 8.0;
global uniform vec4 sonnr;
varying float vari; varying vec2 lage;
float ha(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
varying float trist; varying float schnee;
void vertex() { vec2 wo = MODEL_MATRIX[3].xz; trist = smoothstep(20.0, -60.0, wo.x) * smoothstep(20.0, -60.0, wo.y) * (1.0 - frost(wo.y)); schnee = frost(wo.y);
	vec3 o = MODEL_MATRIX[3].xyz; vec3 k = CAMERA_POSITION_WORLD - o; float d = length(k.xz); vari = ha(floor(o.xz));
	float s = length(MODEL_MATRIX[1].xyz); vec3 r = normalize(vec3(k.z, 0.0, -k.x)); lage = UV * 2.0 - 1.0;
	vec3 w = o + r * VERTEX.x * INSTANCE_CUSTOM.z * s + vec3(0.0, 1.0, 0.0) * (VERTEX.y * INSTANCE_CUSTOM.w - INSTANCE_CUSTOM.w * 0.02) * s; if (d < nah) w = o;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * normalize(vec3(k.x, 0.0, k.z) / max(d, 0.1) + vec3(0.0, 0.9, 0.0)));
	UV = (INSTANCE_CUSTOM.xy + vec2(UV.x * 0.98 + 0.01, UV.y * 0.98 + 0.01)) / raster;
}
void fragment() { vec4 c = texture(bild, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.3; ALBEDO = c.rgb * (0.82 + 0.36 * vari); ROUGHNESS = 1.0; vec3 rr = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; NORMAL = normalize(NORMAL + vec3(1.0, 0.0, 0.0) * lage.x * 0.8 - rr * lage.y * 0.5); float durch = pow(max(dot(-VIEW, (VIEW_MATRIX * vec4(sonnr.xyz, 0.0)).xyz), 0.0), 3.0) * sonnr.w; BACKLIGHT = c.rgb * (0.3 + 1.0 * durch);  ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.34))) * vec3(0.66, 0.62, 0.56), trist * 0.85); ALBEDO = mix(ALBEDO, vec3(0.62, 0.69, 0.80), schnee * clamp(0.10 - lage.y * 0.34 + (dot(c.rgb, vec3(0.6)) - 0.22) * 1.1, 0.0, 0.62)); }
