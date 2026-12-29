shader_type spatial;
render_mode blend_add, cull_disabled, depth_draw_never, unshaded, shadows_disabled;
// Liegt als Schlauch eng um die Klinge (klingenfeuer.gd): COLOR.r = Schale 0 innen .. 1 außen, UV.y = Griff .. Spitze
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform float kraft = 1.0; uniform vec3 innen : source_color = vec3(1.0, 0.75, 1.0); uniform vec3 aussen : source_color = vec3(0.45, 0.08, 0.95);
void vertex() {
	float k = min(kraft, 1.6); float n = textureLod(rausch, vec2(UV.x * 1.0, UV.y * 0.8 - TIME * 0.55), 0.0).r;
	VERTEX += NORMAL * COLOR.r * (n - 0.35) * 0.030 * k;
	// die äußere Schale züngelt ein Stück nach oben, bleibt aber an der Klinge
	vec3 hoch = normalize(transpose(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0)); VERTEX += hoch * COLOR.r * n * n * 0.034 * k;
}
void fragment() {
	float n = texture(rausch, vec2(UV.x * 1.0, UV.y * 1.3 - TIME * 0.60)).r * 0.6 + texture(rausch, vec2(UV.x * 2.0 + 0.3, UV.y * 2.6 - TIME * 1.15)).g * 0.5;
	float ende = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.94, UV.y); float rand = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.8);
	float f = smoothstep(0.40 + COLOR.r * 0.08, 0.78 + COLOR.r * 0.0, n + 0.14 * min(kraft, 1.6)) * ende * mix(0.55, 1.0, rand);
	ALBEDO = mix(innen, aussen, 0.45 + 0.55 * COLOR.r) * f * (0.35 + 0.42 * min(kraft, 2.2)); ALPHA = f * mix(0.62, 0.42, COLOR.r);
}
