shader_type canvas_item;
// Flüssigkeit im Glasrohr: Füllstand, nachlaufender Rest, Strömung, Bläschen
uniform sampler2D rausch : filter_linear, repeat_enable; uniform float anteil = 1.0; uniform float nach = 1.0; uniform float puls = 0.0; uniform vec3 tief : source_color; uniform vec3 hell : source_color; uniform vec2 mass = vec2(200.0, 16.0);
void fragment() {
	vec2 p = UV * mass / 90.0; float t = TIME;
	float n = texture(rausch, p * vec2(0.9, 1.5) + vec2(-t * 0.10, sin(t * 0.7) * 0.04)).r * 0.6 + texture(rausch, p * vec2(2.1, 2.6) + vec2(-t * 0.17, t * 0.03)).r * 0.4;
	float rand = anteil + (texture(rausch, vec2(t * 0.11, UV.y * 0.22)).r - 0.5) * 6.0 / mass.x * step(0.002, anteil) * step(anteil, 0.998);
	float px = (rand - UV.x) * mass.x; float in_ = smoothstep(-0.7, 0.7, px); float y = UV.y * 2.0 - 1.0; float rund = sqrt(max(0.0, 1.0 - y * y * 0.86));
	vec3 c = mix(tief, hell, smoothstep(0.30, 0.78, n)) * (0.42 + 0.72 * rund); c += hell * exp(-max(px, 0.0) * 0.45) * 0.75 * step(anteil, 0.998); c += hell * smoothstep(0.80, 0.90, texture(rausch, p * 3.4 + vec2(-t * 0.05, t * 0.22)).r) * 0.55; c *= 1.0 + puls * (0.5 + 0.5 * sin(t * 7.0));
	vec3 rest = vec3(0.95, 0.80, 0.62) * (0.35 + 0.5 * rund); float r = step(UV.x, nach) * (1.0 - in_); vec3 leer = vec3(0.028, 0.020, 0.030) * (0.6 + rund);
	COLOR = vec4(mix(mix(leer, rest, r * 0.8), c, in_), 0.94);
}
