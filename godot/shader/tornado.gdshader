shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never, shadows_disabled;
uniform sampler2D rausch : repeat_enable; uniform float v = 0.6;
void vertex() { float h = UV.y; VERTEX.x += sin(TIME * 1.3 + VERTEX.y * 0.16) * 2.2 * (VERTEX.y / 34.0 + 0.5); VERTEX.z += cos(TIME * 1.1 + VERTEX.y * 0.13) * 2.2 * (VERTEX.y / 34.0 + 0.5); }
void fragment() { float n = texture(rausch, vec2(UV.x * 2.0 + TIME * v, UV.y * 1.5 + TIME * 0.2 + UV.x)).r * 0.6 + texture(rausch, vec2(UV.x * 5.0 + TIME * v * 1.7, UV.y * 4.0)).g * 0.4; ALBEDO = mix(vec3(0.16, 0.15, 0.15), vec3(0.46, 0.44, 0.42), n); ALPHA = smoothstep(0.30, 0.65, n) * 0.7 * smoothstep(0.0, 0.12, UV.y); }
