shader_type spatial;
render_mode blend_add, cull_disabled, depth_draw_never, unshaded, shadows_disabled;
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform float kraft = 1.0; uniform vec3 innen : source_color = vec3(1.0, 0.75, 1.0); uniform vec3 aussen : source_color = vec3(0.45, 0.08, 0.95);
void fragment() { float n = texture(rausch, vec2(UV.x * 0.35, UV.y * 0.30 + TIME * 0.38)).r * 0.65 + texture(rausch, vec2(UV.x * 0.9, UV.y * 0.7 + TIME * 0.9)).g * 0.45; float y = 1.0 - UV.y; float e = smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.82, UV.x); float f = smoothstep(0.30 + y * 0.85, 0.62 + y * 0.85, n + 0.22 * kraft) * e; ALBEDO = mix(aussen, innen, f * f * (1.0 - y)) * f * 0.8 * kraft; ALPHA = f * 0.75; }
