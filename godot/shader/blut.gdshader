shader_type spatial;
// Blutlache: weicher, unregelmäßiger Fleck, der mit "gross" (0..1) wächst
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
instance uniform float gross = 0.0; instance uniform float saat = 0.0; instance uniform float deck = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float a = atan(p.y, p.x); float r = length(p);
	float rand = 0.66 + 0.13 * sin(a * 2.0 + saat) + 0.09 * sin(a * 3.0 - saat * 1.7) + 0.05 * sin(a * 7.0 + saat * 3.1);
	float d = r / max(0.02, rand * gross); ALBEDO = mix(vec3(0.13, 0.006, 0.005), vec3(0.055, 0.003, 0.003), smoothstep(0.75, 0.2, d));
	ROUGHNESS = 0.28; SPECULAR = 0.35; ALPHA = (1.0 - smoothstep(0.72, 1.0, d)) * 0.86 * deck;
}
