shader_type spatial;
// Flammen, Lichthöfe und Fensterlicht eines Raums in einem Aufruf. UV2.x > 0: Tafel dieser Breite dreht sich zur Kamera; UV2.y: 0 Flamme, 1 Lichthof, 2 Fensterlicht, 3 Staub
render_mode blend_add, cull_disabled, depth_draw_never, unshaded, shadows_disabled, fog_disabled;
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 fenster = vec3(0.6, 0.7, 0.9); uniform float feuer = 1.0; uniform vec3 rot = vec3(1.0, 0.27, 0.04); uniform vec3 kern = vec3(0.9, 0.62, 0.20);
varying flat float art; varying vec3 w; varying float z;
void vertex() {
	art = UV2.y; z = VERTEX.x * 3.7 + VERTEX.z * 5.1; vec3 re = INV_VIEW_MATRIX[0].xyz; vec3 ho = INV_VIEW_MATRIX[1].xyz;
	if (art > 2.5) { VERTEX += vec3(sin(TIME * 0.23 + z), sin(TIME * 0.17 + z * 1.7) * 0.6, cos(TIME * 0.19 + z * 1.3)) * 0.35; }
	if (UV2.x > 0.0) {
		vec2 e = UV - vec2(0.5, art < 0.5 ? 1.0 : 0.5);
		if (art < 0.5) { re = normalize(vec3(re.x, 0.0, re.z)); ho = vec3(0.0, 1.55, 0.0); }
		VERTEX += re * e.x * UV2.x - ho * e.y * UV2.x;
	}
	w = VERTEX;
}
void fragment() {
	if (art < 0.5) {
		float y = 1.0 - UV.y; float k = COLOR.a; vec2 q = vec2(UV.x * 0.45 + z, UV.y * 0.35 + TIME * 0.75);
		float n = texture(rausch, q).r - 0.5; float m = texture(rausch, q * 2.1 + vec2(0.3, TIME * 0.5)).g - 0.5; float x = (UV.x - 0.5) * 2.0 + (n * 1.5 + m * 0.7) * y * k;
		float br = (k > 0.4 ? sqrt(max(0.0, 1.0 - y)) * smoothstep(-0.05, 0.12, y) * 0.95 : pow(max(0.0, sin(min(1.0, y * 0.9 + 0.12) * PI)), 0.8) * (1.0 - y * 0.55) * 0.52);
		float f = smoothstep(br, br * 0.35, abs(x)) * smoothstep(1.0, 0.55 + n * k, y); float ker = smoothstep(br * 0.75, 0.0, abs(x)) * smoothstep(0.75, 0.0, y);
		ALBEDO = (rot * f + kern * ker) * 1.7 * feuer; ALPHA = f;
	} else if (art < 1.5) { float d = length(UV - 0.5) * 2.0; float f = max(0.0, 1.0 - d); ALBEDO = COLOR.rgb * f * f * COLOR.a * (0.85 + 0.15 * sin(TIME * 9.0 + z) * sin(TIME * 5.3 + z)); }
	else if (art < 2.5) { float n = texture(rausch, w.xz * 0.21 + vec2(TIME * 0.011, w.y * 0.17)).r; ALBEDO = fenster * COLOR.rgb * COLOR.a * (0.55 + 0.9 * n); }
	else { float d = length(UV - 0.5) * 2.0; ALBEDO = (fenster + vec3(0.10, 0.06, 0.03)) * smoothstep(1.0, 0.2, d) * COLOR.a * (0.5 + 0.5 * sin(TIME * 0.9 + z)); }
}
