shader_type spatial;
#include "res://shader/maasse.gdshaderinc"
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D hoehe : filter_nearest, repeat_disable;
uniform sampler2D normalen : filter_linear_mipmap, repeat_disable;
uniform sampler2D maske : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray norm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
uniform vec2 mitte;
uniform float nass = 0.0;
uniform float qual = 1.0;
uniform sampler2D krater : filter_nearest, repeat_disable; // je Spalte: Ort, Radius, Tiefe / Hitze, Ruß
uniform int kraterzahl = 0;
uniform vec4 gluehen = vec4(0.0); global uniform vec4 sonnr; // Alpenglühen: Farbe, Höhe der Schattengrenze
varying vec2 wp; varying vec4 zw; varying float zf; varying float hh;
float form(float d) { return d < 1.0 ? -0.40 * (1.0 - d * d) + 0.13 * d * d * d * d : 0.13 * exp(-(d - 1.0) * 3.2) * step(d, 3.0); }
float H(vec2 p) { ivec2 q = clamp(ivec2(round((p + HALB) / ZELLE)), ivec2(0), ivec2(LETZT)); return texelFetch(hoehe, q, 0).r; }
void vertex() {
	vec2 p = VERTEX.xz + mitte; vec2 o = UV2;
	float h = (abs(o.x) + abs(o.y) > 0.0) ? 0.5 * (H(p + o) + H(p - o)) : H(p);
	for (int i = 0; i < kraterzahl; i++) { vec4 k = texelFetch(krater, ivec2(i, 0), 0); float e = length(p - k.xy) / k.z; if (e < 3.0) h += form(e) * k.z * k.w; }
	VERTEX = vec3(p.x, h, p.y); NORMAL = vec3(0.0, 1.0, 0.0); wp = p; hh = h;
	float w = texture(rausch, p / 260.0).r * 60.0 - 30.0;
	float a = smoothstep(-60.0, 60.0, p.x + w), b = smoothstep(-60.0, 60.0, p.y + w);
	zf = frost(p.y + w * 0.8); zw = vec4((1.0 - a) * b, a * b, (1.0 - a) * (1.0 - b), a * (1.0 - b)) * (1.0 - zf);
}
// Ebenen: 0 gras 1 wiese 2 tot 3 asche 4 wald 5 fels 6 erde 7 pflaster 8 matsch 9 dunkel 10 schnee 11 eis
const float RAU[12] = float[](0.96, 0.95, 0.97, 0.90, 0.97, 0.84, 0.95, 0.66, 0.62, 0.88, 0.55, 0.30);
void misch(inout vec4 c, inout vec3 n, inout float rau, float l, vec2 uv, float g, float k) {
	if (g < 0.01) return;
	vec4 t = texture(farbe, vec3(uv, l)); vec3 m = texture(norm, vec3(uv, l)).xyz * 2.0 - 1.0;
	float w = clamp((g - 0.5) * k + (t.a - c.a) * 1.6 + 0.5, 0.0, 1.0) * smoothstep(0.0, 0.12, g); w = max(w, smoothstep(0.92, 1.0, g));
	c = mix(c, t, w); n = mix(n, m, w); rau = mix(rau, RAU[int(l)], w);
}
void fragment() {
	vec2 u = (wp + HALB + 0.5 * ZELLE) / KANTE; vec4 nn = texture(normalen, u), m = texture(maske, u);
	vec3 N = vec3(nn.x * 2.0 - 1.0, 0.0, nn.y * 2.0 - 1.0); N.y = sqrt(max(0.02, 1.0 - dot(N.xz, N.xz)));
	vec3 r = texture(rausch, wp / 47.0).rgb; float gross = texture(rausch, wp / 190.0).g;
	float d = length(VERTEX); vec2 uv = wp * 0.23;
	vec4 c = vec4(0.0); vec3 n = vec3(0.0, 0.0, 1.0); float g = -1.0; float best = 0.0; float l1 = 2.0, l2 = 0.0; float w2 = 0.0;
	for (int i = 0; i < 4; i++) { if (zw[i] > best) { l2 = l1; w2 = best; best = zw[i]; l1 = float(i); } else if (zw[i] > w2) { w2 = zw[i]; l2 = float(i); } }
	c = texture(farbe, vec3(uv, l1)); n = texture(norm, vec3(uv, l1)).xyz * 2.0 - 1.0;
	{ vec2 u2 = mat2(vec2(0.68, 0.735), vec2(-0.735, 0.68)) * uv * 0.61 + 3.7; float v = smoothstep(0.38, 0.62, texture(rausch, wp / 23.0).b); v = max(v * 0.85, 0.5 * smoothstep(18.0, 70.0, d)); vec4 c2 = texture(farbe, vec3(u2, l1)); float w = clamp((v - 0.5) * 2.4 + (c2.a - c.a) * 1.2 + 0.5, 0.0, 1.0); c = mix(c, c2, w); n = normalize(mix(n, texture(norm, vec3(u2, l1)).xyz * 2.0 - 1.0, w)); }
	float rau = RAU[int(l1)]; misch(c, n, rau, l2, uv, w2, 3.0);
	float eis = nn.a * step(0.5, zf); float acker = nn.a - eis; float st = 1.0 - N.y;
	misch(c, n, rau, 4.0, uv * 0.9, m.b * (1.0 - zw.z) * (1.0 - zf * 0.7) * 0.95, 2.0);
	c.rgb *= mix(vec3(0.62, 0.78, 0.58), vec3(0.82, 0.94, 0.74), r.r) * (0.78 + 0.36 * gross); c.rgb = mix(c.rgb, vec3(0.115, 0.150, 0.036) * (0.45 + 2.4 * dot(c.rgb, vec3(0.33))), 0.62 * zw.x + 0.45 * zw.y); c.rgb = mix(c.rgb, vec3(dot(c.rgb, vec3(0.33))) * vec3(0.72, 0.70, 0.66), zw.z * 0.65); c.rgb = mix(c.rgb, vec3(dot(c.rgb, vec3(0.33))) * vec3(1.02, 0.94, 0.84), zw.w * 0.6);
	if (acker > 0.01) { misch(c, n, rau, 6.0, uv, acker, 2.0); c.rgb *= 1.0 - 0.35 * acker * smoothstep(-0.2, 0.9, sin(wp.x * 5.0)); }
	float ho = smoothstep(0.30, 0.62, nn.b); float halt = st + (r.r - 0.5) * 0.15 + (ho - 0.7) * 0.10; // Schnee hält auf Flachem und in Mulden
	float sw = zf * smoothstep(0.41, 0.27, halt);
	if (sw > 0.01) { float dr = 0.93 + 0.16 * (gross - 0.5) - 0.30 * smoothstep(0.55, 0.80, r.g) * (1.0 - m.b * 0.5); vec3 vor = c.rgb; misch(c, n, rau, 10.0, uv * 0.62, sw * dr + 0.10, 2.6); c.rgb = mix(c.rgb, vec3(0.62, 0.70, 0.84) * (0.68 + 0.55 * gross) * (0.86 + 0.22 * dot(c.rgb, vec3(0.33))), clamp(sw * dr - 0.25, 0.0, 0.75)); }
	{ float gw = (m.r * 0.97 + (r.g - 0.5) * 0.4 * step(0.02, m.r)) * (1.0 - 0.42 * zf); if (gw > 0.01) { vec4 e = texture(farbe, vec3(uv, 6.0)); vec3 en = texture(norm, vec3(uv, 6.0)).xyz * 2.0 - 1.0; float w = clamp((gw - 0.5) * 2.4 + (e.a - c.a) * 1.2 + 0.5, 0.0, 1.0) * smoothstep(0.0, 0.12, gw); float gl = dot(e.rgb, vec3(0.33)); vec3 sa = mix(e.rgb, vec3(0.40, 0.315, 0.215) * (0.55 + 1.9 * gl), 0.62 * (1.0 - zw.z * 0.6)) * (0.86 + 0.35 * r.b); c = mix(c, vec4(sa, e.a), w); n = mix(n, en * vec3(0.5, 0.5, 1.0), w); rau = mix(rau, 0.96, w); } }
	float pf = m.g * (1.0 - zf * (0.18 + 0.5 * r.r)); { float sand = smoothstep(0.38, 0.60, texture(rausch, wp / 17.0).g * 0.6 + r.b * 0.4); vec4 e = texture(farbe, vec3(uv, 6.0)); vec3 en = texture(norm, vec3(uv, 6.0)).xyz * 2.0 - 1.0; vec4 s = texture(farbe, vec3(uv * 1.7, 7.0)); vec3 sn7 = texture(norm, vec3(uv * 1.7, 7.0)).xyz * 2.0 - 1.0; float hof = smoothstep(0.55, 0.9, m.r) * smoothstep(0.55, 0.9, m.g); float w = clamp((0.62 - sand) * mix(2.2, 0.7, hof) + (s.a - 0.5) * 2.0 + hof * 0.75, 0.0, 1.0); vec4 q = mix(vec4(e.rgb * 1.35, 0.5), s, w); en.xy *= 0.55; float g7 = clamp((pf - 0.5) * 3.0 + 0.5 + (r.g - 0.5) * 0.8, 0.0, 1.0) * smoothstep(0.0, 0.12, pf); c = mix(c, q, g7); n = mix(n, mix(en, sn7 * vec3(0.75, 0.75, 1.0), w), g7); rau = mix(rau, mix(0.95, 0.78, w), g7); } c.rgb = mix(c.rgb, c.rgb * mix(vec3(0.50, 0.46, 0.41), vec3(0.72, 0.67, 0.60), r.b * gross * 1.6), pf);
	float nahw = smoothstep(1.3, 0.35, hh + (r.b - 0.5) * 0.9); misch(c, n, rau, 8.0, uv, nahw, 2.0);
	float fe = smoothstep(0.17, 0.30, st + (r.g - 0.5) * 0.10);
	if (fe > 0.01) {
		vec2 a = abs(N.x) > abs(N.z) ? vec2(wp.y, -hh) : vec2(wp.x, -hh); float l = mix(5.0, 9.0, step(0.5, zw.z + zw.w * 0.0)); vec4 t = texture(farbe, vec3(a * 0.11, l)); vec4 t2 = texture(farbe, vec3(a * 0.027, l)); vec3 mn = texture(norm, vec3(a * 0.11, l)).xyz * 2.0 - 1.0;
		t.rgb = mix(t.rgb, t2.rgb, 0.45) * mix(0.8, 1.1, r.r); float w = clamp((fe - 0.5) * 3.0 + (t.a - 0.5) * 1.2 + 0.5, 0.0, 1.0); c = mix(c, t, w); n = mix(n, mn, w); rau = mix(rau, 0.86, w);
	}
	float glatt = 0.0;
	if (eis > 0.01) { float dunkel = smoothstep(0.18, 0.36, eis) * smoothstep(0.72, 0.56, eis); float wehe = smoothstep(0.52, 0.72, r.g * 0.6 + gross * 0.45); glatt = smoothstep(0.55, 0.8, eis) * (1.0 - 0.8 * wehe); vec4 e = texture(farbe, vec3(uv * 0.42, 11.0)); vec3 en = texture(norm, vec3(uv * 0.42, 11.0)).xyz * 2.0 - 1.0; e.rgb = mix(e.rgb, vec3(0.78, 0.85, 0.93), wehe * 0.8); float w = smoothstep(0.5, 0.75, eis); c = mix(c, e, w); n = mix(n, en, w); c.rgb = mix(c.rgb, vec3(0.012, 0.035, 0.05), dunkel); glatt = max(glatt, dunkel); }
	float sn = smoothstep(50.0, 68.0, hh + (r.r - 0.5) * 30.0 + (0.7 - ho) * 14.0) * smoothstep(0.35, 0.25, halt) * (1.0 - zw.w); sn = max(sn, zf * fe * smoothstep(0.50, 0.27, st + (r.r - 0.5) * 0.16) * 0.9); c.rgb = mix(c.rgb, vec3(0.80, 0.84, 0.90), sn);
	rau = mix(rau, 0.6, sn); float ao = smoothstep(0.15, 0.55, nn.b); c.rgb *= 0.50 + 0.50 * ao; c.rgb *= mix(1.0, 0.66 + 0.62 * c.a, smoothstep(45.0, 6.0, d)); 
	float la = m.a; float glut = 0.0;
	if (la > 0.02) { vec2 f = wp * 0.12; float q = texture(rausch, f + vec2(0.0, TIME * 0.010)).r, q2 = texture(rausch, f * 2.7 - vec2(TIME * 0.016, 0.0)).g; float kr = smoothstep(0.34, 0.62, q * 0.6 + q2 * 0.45); glut = smoothstep(0.25, 0.6, la) * (0.25 + 1.6 * (1.0 - kr)); c.rgb = mix(c.rgb, vec3(0.03, 0.02, 0.02), smoothstep(0.02, 0.4, la)); }
	for (int i = 0; i < kraterzahl; i++) { vec4 k = texelFetch(krater, ivec2(i, 0), 0), k2 = texelFetch(krater, ivec2(i, 1), 0); vec2 v = (wp - k.xy) / k.z; float e = length(v); if (e > 3.2) continue;
		float ri = r.r * 0.5 + texture(rausch, wp * 0.21).g * 0.5; float ra = smoothstep(2.9, 0.7, e + (ri - 0.5) * 2.2 + 0.25 * sin(atan(v.y, v.x) * 9.0) * step(0.9, e)) * k2.y; c.rgb = mix(c.rgb, vec3(0.050, 0.043, 0.038) * (0.6 + ri), ra * 0.94);
		float gr = (form(e + 0.05) - form(e - 0.05)) * 10.0 * k.w; N = normalize(N - vec3(v.x, 0.0, v.y) / max(e, 0.05) * gr * 0.9); float sp = smoothstep(0.10, 0.0, abs(texture(rausch, wp * 0.17).r - 0.5)) + 0.5 * smoothstep(0.45, 0.0, e); glut = max(glut, k2.x * sp * smoothstep(1.35, 0.2, e)); }
	n.xy *= mix(1.65, 0.45, smoothstep(12.0, 90.0, d));
	vec3 T = normalize(vec3(N.y, -N.x, 0.0)), B = cross(T, N); vec3 W = normalize(T * n.x + B * n.y + N * max(n.z, 0.3));
	NORMAL = normalize((VIEW_MATRIX * vec4(W, 0.0)).xyz);
	ALBEDO = c.rgb * 0.82 * mix(1.0, 0.62, nass); ROUGHNESS = mix(clamp(rau + (0.5 - c.a) * 0.18, 0.3, 1.0), mix(0.45, 0.8, c.a), max(nass, nahw * 0.8)); ROUGHNESS = mix(ROUGHNESS, 0.16, glatt); SPECULAR = 0.35 + 0.35 * glatt; EMISSION = vec3(1.0, 0.26, 0.04) * glut * 3.2;
	if (gluehen.r > 0.004) EMISSION += gluehen.rgb * smoothstep(gluehen.a, gluehen.a + 34.0, hh + (r.r - 0.5) * 10.0) * smoothstep(-0.05, 0.6, dot(W, normalize(vec3(sonnr.x, 0.15, sonnr.z)))) * (0.22 + 0.78 * max(sn, sw)) * (0.6 + 0.4 * ao);
}
