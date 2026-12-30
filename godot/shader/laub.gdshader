shader_type spatial;
#include "res://shader/maasse.gdshaderinc"
// Bäume und Büsche: Wind, Durchscheinen, weiches Ausblenden zum Fernbild
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled;
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable;
uniform float weit = 100.0; uniform float wind = 1.0; uniform float laub = 1.0; uniform vec3 ton : source_color = vec3(1.0);
global uniform vec4 windf; global uniform vec4 sonnr;
uniform vec4 krone = vec4(0.0, 0.0, 0.0, 1.0); // Mitte und halbe Größe der Krone: innen ist es dunkler, außen wölbt sich das Licht
uniform sampler2D rinde : filter_linear_mipmap, repeat_enable; uniform vec2 stamm = vec2(0.0); // Stammradius, Höhe des Kronenansatzes
varying float bo; varying vec2 bu;
varying float aus; varying vec3 kr; varying float vari;
float ha(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
varying float trist; varying float schnee;
uniform float schnitt = -1000.0; // gefällt: der Stamm endet hier
void vertex() { VERTEX.y = max(VERTEX.y, schnitt); kr = (VERTEX - krone.xyz) / krone.w; bo = stamm.x > 0.0 ? smoothstep(stamm.y * 1.25, stamm.y * 0.95, VERTEX.y) * smoothstep(stamm.x * 1.9, stamm.x * 1.5, length(VERTEX.xz)) : 0.0; float sk = length(MODEL_MATRIX[1].xyz); bu = vec2(atan(VERTEX.z, VERTEX.x) * 0.31831, VERTEX.y * sk * 0.42); vec2 wo = MODEL_MATRIX[3].xz; trist = smoothstep(20.0, -60.0, wo.x) * smoothstep(20.0, -60.0, wo.y) * (1.0 - frost(wo.y)); schnee = frost(wo.y);
	vec3 o = MODEL_MATRIX[3].xyz; float d = distance(o.xz, CAMERA_POSITION_WORLD.xz); aus = smoothstep(weit - 12.0, weit, d); vari = ha(floor(o.xz));
	if (aus >= 0.999) { VERTEX = vec3(0.0); } else {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = max(0.0, w.y - o.y); float t = TIME * windf.z;
	vec3 s = vec3(windf.x, 0.0, windf.y) * (0.0016 * h * h * (0.7 + 0.5 * sin(t * 0.9 + o.x * 0.13 + o.z * 0.17)));
	s += laub * vec3(sin(t * 2.7 + w.x * 0.9 + w.y), sin(t * 3.1 + w.z * 1.3), cos(t * 2.3 + w.z * 0.8)) * 0.045 * windf.w * min(1.0, h * 0.4);
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * s) * wind; }
}
void fragment() {
	vec4 c = texture(bild, UV); float a = c.a; float nr = bo * smoothstep(26.0, 14.0, length(VERTEX)); vec3 ri_ = vec3(0.5, 0.5, 0.62); if (nr > 0.01) { ri_ = texture(rinde, bu).rgb; c.rgb = mix(c.rgb, pow(textureLod(bild, UV, 1.4).rgb, vec3(0.88)) * mix(0.50, 1.62, ri_.b), nr); a = mix(a, 1.0, step(0.5, bo)); } if (aus > 0.0) { float b = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))); if (b < aus) discard; }
	if (laub > 0.5) { vec3 stn = NORMAL; ALPHA = a; ALPHA_SCISSOR_THRESHOLD = 0.42; if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.30)); float ri = length(kr); vec3 ku = (VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * kr, 0.0)).xyz; if (krone.y > 0.0) NORMAL = normalize(mix(NORMAL, ku / max(length(ku), 0.01), 0.42)); float tief = krone.y > 0.0 ? mix(0.42, 1.0, smoothstep(0.15, 0.95, ri + kr.y * 0.30)) : 1.0; tief = mix(tief, 1.0, bo); c.rgb *= tief; NORMAL = normalize(mix(NORMAL, stn, bo)); if (nr > 0.01) { vec3 up = normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[1].xyz, 0.0)).xyz); vec3 tg = normalize(cross(up, NORMAL)); NORMAL = normalize(NORMAL + (tg * (ri_.r - 0.5) - up * (ri_.g - 0.5)) * 2.2 * nr); } vec3 sv = (VIEW_MATRIX * vec4(sonnr.xyz, 0.0)).xyz; float durch = pow(max(dot(-VIEW, sv), 0.0), 3.0) * sonnr.w; BACKLIGHT = c.rgb * (0.35 + 1.5 * durch * tief) * mix(vec3(1.0), vec3(1.15, 1.10, 0.55), durch); }
	ALBEDO = c.rgb * ton * (0.82 + 0.36 * vari); ROUGHNESS = 1.0;
 ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.34))) * vec3(0.66, 0.62, 0.56), trist * 0.85); if (schnee > 0.01) { float o = dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); float w = schnee * smoothstep(0.48, 1.25, o + (dot(c.rgb, vec3(0.6)) - 0.25) * 0.9 + (vari - 0.5) * 0.3); ALBEDO = mix(ALBEDO * mix(1.0, 0.8, schnee), vec3(0.62, 0.69, 0.80), w * 0.85); BACKLIGHT *= 1.0 - w; } }
