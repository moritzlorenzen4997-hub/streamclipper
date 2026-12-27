shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 farbe : source_color = vec3(1.0, 0.2, 0.1); uniform float anteil = 0.0;
void fragment() { float r = length(UV - 0.5) * 2.0; float a = smoothstep(0.90, 0.95, r) * smoothstep(1.0, 0.97, r) + 0.28 * step(r, anteil) + 0.08 * step(r, 1.0); ALBEDO = farbe * a * 1.6; ALPHA = a; }
