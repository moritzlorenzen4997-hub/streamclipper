shader_type spatial;
render_mode ambient_light_disabled;
// Zugefrorener See: dunkles, klares Eis mit Rissen und Luftblasen, dünner Schnee in Flecken. COLOR.rgb = Wurzel des eingerechneten Lichts / 4
uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D schnee : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float front = -900.0; uniform float zu = 0.0; uniform vec4 bestie = vec4(0.0); uniform float bestie_k = 0.0; uniform vec4 loecher[4];      // Bruchkante, wieder zugefroren, Schatten unter dem Eis
varying vec3 wp; varying float bruch_;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// Abstand zur nächsten Zellkante: gibt lange, gezackte Risse
float riss(vec2 x) { vec2 n = floor(x), f = fract(x), mg = vec2(0.0), mr = vec2(0.0); float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)), r = g + h2(n + g) - f; float d = dot(r, r); if (d < md) { md = d; mr = r; mg = g; } }
	md = 8.0; for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = mg + vec2(float(i), float(j)), r = g + h2(n + g) - f; if (dot(mr - r, mr - r) > 0.0001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr))); }
	return md; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; bruch_ = smoothstep(front + 1.5, front - 3.0, wp.z); VERTEX.y += bruch_ * (1.0 - zu) * (sin(TIME * 1.7 + wp.x * 0.5) * cos(TIME * 1.3 + wp.z * 0.6) * 0.16 - 0.10); }
void fragment() {
	vec3 no = texture(normale, wp.xz * 0.11).xyz * 2.0 - 1.0; vec2 q = wp.xz + no.xy * 0.9; float r1 = riss(q * 0.13), r2 = riss(q * 0.42 + 7.0); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 t = wp.xz - v.xz / max(v.y, 0.15) * 0.5; float r3 = riss((t + no.xy) * 0.2 + 3.0);      // Risse in der Tiefe
	vec3 c = mix(vec3(0.05, 0.16, 0.22), vec3(0.16, 0.38, 0.46), texture(normale, t * 0.03).y); c += vec3(0.30, 0.42, 0.46) * smoothstep(0.035, 0.0, r3) * 0.5; c = mix(c, vec3(0.72, 0.86, 0.92), smoothstep(0.022, 0.004, r1) * 0.85 + smoothstep(0.018, 0.0, r2) * 0.30);
	vec3 s = texture(schnee, wp.xz * 0.27).rgb; float de = smoothstep(0.60, 0.74, texture(normale, wp.xz * 0.013).x + (texture(normale, wp.xz * 0.09).x - 0.5) * 0.25); c = mix(c, s * 0.95, de * 0.85);
	float weg = wp.z - front + (no.x + no.y) * 1.6; float br = smoothstep(1.2, -2.5, weg); float lo = 99.0;
	if (front > 0.0 && zu < 0.99) for (int i = 0; i < 4; i++) if (loecher[i].z > 0.0) lo = min(lo, length(wp.xz - loecher[i].xy) - loecher[i].z + no.x * 0.9);
	weg = min(weg, lo * 1.3 + 1.0); br = max(br, smoothstep(0.6, -1.2, lo) * 1.6);
	if (br > 0.0 || weg < 9.0) {
		float r4 = riss(q * 0.30 + 21.0); vec2 zell = floor(q * 0.30 + 21.0); float vorlauf = smoothstep(9.0, 0.0, weg); c = mix(c, vec3(0.85, 0.95, 1.0), smoothstep(0.03 * vorlauf + 0.002, 0.0, r4) * vorlauf * (1.0 - br));
		float gap = 0.15 * br * (1.0 - zu * 0.72); float w = smoothstep(gap + 0.02, gap - 0.02, r4) * step(0.001, br); vec3 tief = mix(vec3(0.012, 0.05, 0.075) + 0.05 * smoothstep(0.55, 0.75, texture(normale, wp.xz * 0.3 + TIME * 0.05).x), vec3(0.42, 0.62, 0.70), zu * 0.8); c = mix(c * (0.88 + 0.24 * h2(zell).x), tief, w); de *= 1.0 - w; c += vec3(0.5, 0.65, 0.7) * smoothstep(0.03, 0.0, abs(r4 - gap - 0.015)) * br * 0.6 * (1.0 - zu * 0.6);
	}
	if (bestie_k > 0.0) {
		vec2 b = t - bestie.xy; vec2 v2 = normalize(bestie.zw + 1e-4); float l = dot(b, v2), s_ = dot(b, vec2(v2.y, -v2.x)); s_ += sin(l * 0.35 - TIME * 4.0) * 0.8 * smoothstep(2.0, -9.0, l); float br2 = 2.6 * smoothstep(-15.0, -3.0, l) * smoothstep(8.5, 3.0, l) + 0.25; float k = smoothstep(br2 + 1.4, br2 - 0.6, abs(s_)) * smoothstep(-16.0, -13.0, l) * smoothstep(8.6, 7.0, l) * bestie_k; float fl = smoothstep(0.8, 0.0, abs(abs(s_) - 3.4 + (l - 1.0) * 0.6)) * smoothstep(3.4, 1.0, abs(l - 1.0)) * bestie_k;
		c = mix(c, vec3(0.004, 0.012, 0.02), max(k, fl * 0.7) * 0.88 * (1.0 - de * 0.7)); c += vec3(0.5, 1.6, 1.9) * smoothstep(0.55, 0.1, length(vec2(l - 5.6, abs(s_) - 1.1))) * bestie_k;
	}
	vec3 e = COLOR.rgb * COLOR.rgb * 4.0; float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * (1.0 - de);
	ALBEDO = c * 0.6; EMISSION = c * e + vec3(0.55, 0.78, 0.95) * fr * 0.55 * (0.5 + 0.5 * e); ROUGHNESS = mix(0.10, 0.9, de); SPECULAR = 0.6; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(no.x, 0.0, no.y, 0.0)).xyz * 0.06);
}
