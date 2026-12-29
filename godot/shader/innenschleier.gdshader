shader_type spatial;
// weiche Bodenschatten (UV2.x = 0) und Spinnweben (UV2.x = 1)
render_mode blend_mix, cull_disabled, depth_draw_never, unshaded, shadows_disabled;
varying flat float art;
void vertex() { art = UV2.x; }
void fragment() {
	if (art < 0.5) { ALBEDO = vec3(0.012, 0.009, 0.007); ALPHA = COLOR.a * COLOR.a * (3.0 - 2.0 * COLOR.a); }
	else {
		vec2 p = UV; float r = length(p); float a = atan(p.y, p.x) / 1.5708 * 6.0; float s = abs(fract(a) - 0.5); float durch = 0.10 * sin(fract(a) * 3.1416); float g = abs(fract((r + durch) * 8.0) - 0.5);
		float ws = fwidth(a) * 1.1; float wr = fwidth(r * 8.0) * 1.1; float l = max(smoothstep(0.5 - ws - 0.015, 0.5, s) , smoothstep(0.5 - wr - 0.03, 0.5, g) * 0.8); ALBEDO = vec3(0.62, 0.62, 0.60); ALPHA = (l * 0.42 + 0.035) * smoothstep(1.0, 0.75, r) * COLOR.a;
	}
}
