shader_type spatial;
#include "res://shader/maasse.gdshaderinc"
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always, shadows_disabled;
uniform sampler2D hoehe : filter_nearest, repeat_disable; uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform vec2 mitte; uniform vec3 himmel : source_color = vec3(0.45, 0.6, 0.75); uniform float flut = 0.0; uniform float sturm = 0.0; uniform sampler2D spiegel : filter_linear, repeat_disable; uniform float spiegel_an = 0.0; uniform sampler2D strom : filter_linear_mipmap, repeat_disable; // Fließrichtung um .5, B = Gischt
varying vec2 wp; varying float wh;
float H(vec2 p) { vec2 q = clamp((p + HALB) / ZELLE, 0.0, float(LETZT) - 1.0); ivec2 i = ivec2(q); vec2 f = fract(q); float a = texelFetch(hoehe, i, 0).r, b = texelFetch(hoehe, i + ivec2(1, 0), 0).r, c = texelFetch(hoehe, i + ivec2(0, 1), 0).r, d = texelFetch(hoehe, i + ivec2(1, 1), 0).r; return mix(mix(a, b, f.x), mix(c, d, f.x), f.y); }
void vertex() {
	vec2 p = VERTEX.xz + mitte; wp = p; float t = TIME; float see = smoothstep(HALB - 130.0, HALB - 50.0, max(abs(p.x), abs(p.y))); see = max(see, smoothstep(-500.0, -560.0, p.y) * smoothstep(-770.0, -715.0, p.y) * smoothstep(60.0, 150.0, p.x)); float a = mix(0.02, 0.22 + 0.5 * sturm, see);
	float h = sin(p.x * 0.11 + t * 0.9) * 0.6 + sin(p.y * 0.17 - t * 1.1 + p.x * 0.05) * 0.4 + sin((p.x + p.y) * 0.31 + t * 1.9) * 0.2; wh = h * a;
	VERTEX = vec3(p.x, wh + flut * bucht(p), p.y);
}
void fragment() {
	float t = TIME; vec2 a = texture(rausch, wp * 0.055 + vec2(t * 0.013, t * 0.008)).rg - 0.5, b = texture(rausch, wp * 0.021 - vec2(t * 0.007, -t * 0.005)).gb - 0.5; vec4 st = texture(strom, (wp + HALB + 0.5 * ZELLE) / KANTE); vec2 v = (st.rg - 0.5) * 2.0; float fl = smoothstep(0.03, 0.16, length(v)); float gischt = 0.0;
	if (fl > 0.0) { // zwei versetzte Bilder wandern mit der Strömung und lösen sich ab
		float p0 = fract(t * 0.42 + b.x), p1 = fract(p0 + 0.5), mi = abs(p0 * 2.0 - 1.0); vec2 z = v * 2.6; vec2 q0 = wp - z * p0, q1 = wp - z * p1 + 7.3; vec3 x = mix(texture(rausch, q0 * 0.085).rgb, texture(rausch, q1 * 0.085).rgb, mi), y = mix(texture(rausch, q0 * 0.31).rgb, texture(rausch, q1 * 0.31).rgb, mi);
		vec2 w2 = (x.rg - 0.5) * 0.9 + (y.gb - 0.5) * 0.7; a = mix(a, w2, fl); b *= 1.0 - 0.8 * fl; float fein = mix(texture(rausch, q0 * 0.9).g, texture(rausch, q1 * 0.9).g, mi); gischt = smoothstep(0.55, 1.35, st.b * 1.15 + (y.r - 0.5) * 1.2 + (x.b - 0.5) * 0.6 + (fein - 0.5) * 1.5) * fl; }
	vec3 N = normalize(vec3((a.x + b.x) * 0.55, 1.0, (a.y + b.y) * 0.55));
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; float tief = max(0.0, w.y - (abs(wp.x) < HALB - 1.0 && abs(wp.y) < HALB - 1.0 ? H(wp) : -20.0)); vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float f = 0.03 + 0.97 * pow(1.0 - max(dot(N, V), 0.0), 5.0); float ab = 1.0 - exp(-tief * 0.75); float sch = smoothstep(0.55, 0.0, tief + (a.x + b.y) * 0.9 + sin(t * 1.1 + tief * 6.0) * 0.12) * 0.55; sch = max(sch, gischt * 0.85);
	vec3 c = mix(vec3(0.055, 0.11, 0.095), vec3(0.008, 0.032, 0.042), 1.0 - exp(-tief * 0.3)); ALBEDO = mix(c, vec3(0.85, 0.9, 0.92), sch); vec2 su = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + N.xz * vec2(0.05, 0.09) * (0.35 + 2.0 / (2.0 + length(VERTEX) * 0.2)); vec3 sp = textureLod(spiegel, clamp(su, 0.003, 0.997), 0.0).rgb; f = mix(f, 0.07 + 0.93 * f, spiegel_an); EMISSION = mix(himmel * f * 0.55, min(sp, vec3(4.0)) * f, spiegel_an) * (1.0 - sch); ALPHA = clamp(max(ab * 0.94, sch) + f * 0.5, 0.0, 1.0); ROUGHNESS = 0.08 + sch * 0.7; SPECULAR = 0.6; NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
}
