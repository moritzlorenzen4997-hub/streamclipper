shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Rüstteile und Tücher der Figuren. COLOR: r Verschattung, g Metall 0..1, b Zierrand, a Rissanfälligkeit (nur Stoff)
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
instance uniform vec4 ton = vec4(0.5, 0.5, 0.5, 0.0);     // Farbe, a = Rost oder Schmutz
instance uniform vec4 rand = vec4(0.5, 0.4, 0.2, 0.0);    // Farbe von Zierrand und Futter, a = wie zerfetzt
instance uniform vec4 zug = vec4(0.0, 0.0, 0.0, 0.0);     // Wehen: Richtung im Körper, w = Tuch 0/1
varying vec3 ob;
void vertex() {
	ob = VERTEX;
	if (zug.w > 0.0) { float h = smoothstep(1.42, 0.30, VERTEX.y); float k = h * h; float t = TIME; float a = VERTEX.x * 6.0;
		VERTEX.z += zug.z * k - (0.5 + 0.5 * sin(t * 2.6 + a + VERTEX.y * 5.0)) * k * (0.05 + abs(zug.z) * 0.22); VERTEX.x += zug.x * k + sin(t * 2.1 + VERTEX.y * 6.0 + a) * k * (0.025 + abs(zug.z) * 0.10); VERTEX.y += abs(zug.z) * k * 0.34; }
}
void fragment() {
	vec3 n1 = texture(rausch, ob.xy * vec2(2.3, 2.0) + ob.z * 1.3).rgb; vec3 n2 = texture(rausch, vec2(ob.x + ob.z, ob.y) * 9.0).rgb; float me = COLOR.g;
	if (COLOR.a > 0.01) { float s = UV.y + (n1.r - 0.5) * 0.55 + (n2.g - 0.5) * 0.22; if (s > 1.30 - COLOR.a * rand.a * 0.62) discard; }
	float zi = COLOR.b; if (rand.a < 0.0) { float x = COLOR.b * 0.3; float hoch = 1.475 - UV.y * 0.9; float aus = mix(0.30, 0.198, smoothstep(1.22, 1.30, hoch)); if (hoch > 1.458 - 0.05 * smoothstep(0.10, 0.02, x) || hoch < 0.845 || x > aus) discard; zi = max(step(abs(hoch - 1.02), 0.024), max(step(hoch, 0.862), step(aus - 0.010, x))); }
	vec3 c = mix(ton.rgb, rand.rgb, zi); float ro;
	if (me > 0.5) {   // Metall: gebürstet, Kratzer, Rost in den Vertiefungen
		float kr = smoothstep(0.66, 0.74, n2.r); float rost = smoothstep(0.78 - ton.a * 0.58, 0.88 - ton.a * 0.48, n1.g + (1.0 - COLOR.r) * 0.3) * step(0.01, ton.a); c *= 0.78 + 0.38 * n1.b; c = mix(c, c * 1.5, kr * 0.5); c = mix(c, vec3(0.20, 0.085, 0.035) * (0.6 + n2.b), rost); ro = mix(0.36 + 0.18 * n2.g, 0.95, rost); METALLIC = mix(0.62, 0.05, rost); SPECULAR = 0.6;
	} else {          // Stoff und Leder: Gewebe, abgewetzte Kanten, Schmutz nach unten hin
		vec2 g = UV * vec2(46.0, 62.0); float w = 0.5 + 0.25 * (sin(g.x * 6.2832) + sin(g.y * 6.2832)); w = mix(w, 0.5, smoothstep(2.0, 5.0, length(VERTEX))); c *= 0.72 + 0.26 * w + 0.34 * (n1.b - 0.25); c = mix(c, vec3(0.13, 0.10, 0.07), ton.a * smoothstep(0.45, 1.0, UV.y) * (0.4 + n1.g)); ro = 0.95; METALLIC = 0.0; SPECULAR = 0.25;
		if (!FRONT_FACING) c = mix(c * 0.55, rand.rgb * 0.5, 0.4);
	}
	ALBEDO = c * COLOR.r; ROUGHNESS = ro; if (!FRONT_FACING) NORMAL = -NORMAL;
}
