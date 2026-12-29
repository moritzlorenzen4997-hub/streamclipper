shader_type spatial;
#include "res://shader/maasse.gdshaderinc"
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Dichtes Gras um die Kamera: das Feld wandert mit, jede Staude findet Höhe und Boden selbst
uniform sampler2D hoehe : filter_nearest, repeat_disable; uniform sampler2D maske : filter_linear, repeat_disable; uniform sampler2D normalen : filter_linear, repeat_disable; uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
uniform float feld = 36.0; uniform vec2 mitte;
global uniform vec4 fels0; global uniform vec4 fels1; global uniform vec4 windf; global uniform vec4 sonnr; global uniform vec3 heldpos;
uniform sampler2D krater : filter_nearest, repeat_disable; uniform int kraterzahl = 0;
varying vec3 fa; varying vec3 vn;
float H(vec2 p) { vec2 a = clamp((p + HALB) / ZELLE, vec2(0.0), vec2(float(LETZT) - 1.0)); ivec2 q = ivec2(a); vec2 f = a - vec2(q); return mix(mix(texelFetch(hoehe, q, 0).r, texelFetch(hoehe, q + ivec2(1, 0), 0).r, f.x), mix(texelFetch(hoehe, q + ivec2(0, 1), 0).r, texelFetch(hoehe, q + ivec2(1, 1), 0).r, f.x), f.y); }
float ha(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	vec2 g = MODEL_MATRIX[3].xz; vec2 w = g + round((mitte - g) / feld) * feld; float z = ha(floor(w * 7.0)), z2 = ha(floor(w * 5.0) + 9.0); float d = length(w - mitte);
	vec2 u = (w + HALB + 0.5 * ZELLE) / KANTE; vec4 m = textureLod(maske, u, 0.0), n = textureLod(normalen, u, 0.0); vec2 ns = n.xy * 2.0 - 1.0; float h = H(w); float ra = textureLod(rausch, w / 31.0, 0.0).g;
	float gr = smoothstep(feld * 0.5, feld * 0.5 - 7.0, d) * step(m.r * 0.6 + m.g + m.a * 4.0, 0.12 + 0.25 * z) * step(0.6, h) * step(dot(ns, ns), 0.22) * step(h, 74.0) * step(n.a, 0.55);
	float a = smoothstep(-60.0, 60.0, w.x), b = smoothstep(-60.0, 60.0, w.y); vec4 zw = vec4((1.0 - a) * b, a * b, (1.0 - a) * (1.0 - b), a * (1.0 - b)); float zf = frost(w.y); zw *= 1.0 - zf;
	gr *= mix(1.0, 0.45, m.b) * (0.55 + 0.75 * ra) * (0.75 + 0.5 * z2) * (dot(zw, vec4(1.0, 1.15, 0.62, 0.62)) + zf * 0.55) * step(z, dot(zw, vec4(1.0, 1.0, 0.55, 0.5)) + zf * 0.10);
	for (int i = 0; i < kraterzahl; i++) { vec4 k = texelFetch(krater, ivec2(i, 0), 0); gr *= smoothstep(1.2, 1.9, length(w - k.xy) / k.z); }
	gr *= smoothstep(fels1.z - 0.6, fels1.z, min(length(w - fels0.xy), min(length(w - fels0.zw), length(w - fels1.xy))));
	float wi = z * 6.283; mat2 R = mat2(vec2(cos(wi), sin(wi)), vec2(-sin(wi), cos(wi))); vec3 v = VERTEX * gr; v.xz = R * v.xz; float t = TIME; float y = max(v.y, 0.0);
	float bo = sin(t * 1.5 + w.x * 0.33 + w.y * 0.27) * 0.5 + 0.5; v.xz += normalize(windf.xy) * y * (0.12 + 0.35 * bo) * windf.w * 0.6 + vec2(sin(t * 4.3 + w.x * 4.0), cos(t * 3.9 + w.y * 4.0)) * y * 0.06;
	vec2 k = w + v.xz - heldpos.xz; float q = smoothstep(0.95, 0.2, length(k)); v.xz += normalize(k + 0.001) * q * y * 0.9; v.y *= 1.0 - 0.6 * q;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w.x + v.x, h + v.y - 0.02, w.y + v.z, 1.0)).xyz; NORMAL = normalize(vec3(ns.x, 1.6, ns.y)); vn = (VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 un = zw.x * vec3(0.060, 0.105, 0.022) + zw.y * vec3(0.060, 0.120, 0.024) + zw.z * vec3(0.058, 0.054, 0.040) + zw.w * vec3(0.060, 0.062, 0.042) + zf * vec3(0.30, 0.30, 0.28), ob = zw.x * vec3(0.235, 0.27, 0.080) + zw.y * vec3(0.25, 0.32, 0.095) + zw.z * vec3(0.17, 0.155, 0.115) + zw.w * vec3(0.21, 0.19, 0.115) + zf * vec3(0.62, 0.62, 0.58);
	fa = mix(un, ob, UV.y) * (0.72 + 0.5 * ra + 0.2 * (z2 - 0.5)); fa = mix(fa, fa * vec3(1.35, 1.12, 0.7), step(0.86, z)); float bl = step(0.62, UV.y) * step(0.80, z2) * step(0.35, zw.y) * step(0.42, ra); fa = mix(fa, mix(mix(vec3(0.75, 0.30, 0.42), vec3(0.80, 0.55, 0.16), step(0.88, z2)), vec3(0.55, 0.36, 0.72), step(0.94, z2)), bl);
}
void fragment() { ALBEDO = fa; ROUGHNESS = 1.0; NORMAL = normalize(vn); float durch = pow(max(dot(-VIEW, (VIEW_MATRIX * vec4(sonnr.xyz, 0.0)).xyz), 0.0), 3.0) * sonnr.w; BACKLIGHT = fa * (0.5 + 1.4 * durch); }
