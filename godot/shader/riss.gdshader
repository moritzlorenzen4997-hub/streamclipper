shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, diffuse_lambert, specular_disabled;
// Bodenrisse: gezackte Spalten, die vom Mittelpunkt aus aufreißen
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform float auf = 0.0; uniform float aus = 0.0; uniform float saat = 0.0;
void fragment() { vec2 p = UV - 0.5; float r = length(p) * 2.0; float a = atan(p.y, p.x) / 6.2832; float n = texture(rausch, p * 0.9 + saat).r - 0.5; float n2 = texture(rausch, p * 2.7 + saat * 2.0).g - 0.5; float k = abs(fract((a + n * 0.55 + n2 * 0.08 + saat) * 5.0) - 0.5) * 2.0; float b = (1.0 - k) * r * 0.65; float s = smoothstep(0.055, 0.015, b - 0.03 * (1.0 - r)) * smoothstep(auf, auf - 0.18, r); ALBEDO = vec3(0.012, 0.010, 0.009); ALPHA = s * (1.0 - aus) * 0.95; }
