shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Volumetrische Wolken: Strahlenmarsch durch eine Schicht, Ergebnis als Himmelskuppel
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 sonne; uniform vec3 L; uniform float wolken = 0.5; uniform vec3 hell; uniform vec3 dunkel; uniform float zeit = 0.0; uniform int schritte = 10; uniform float ab = 0.0;
float dichte(vec3 p, float o) { float a = textureLod(rausch, p.xz * 0.00016 + zeit * vec2(0.0010, 0.0004), 0.0).r, b = textureLod(rausch, p.xz * 0.00062 + p.y * vec2(0.00010, -0.00006) - zeit * 0.0011, 0.0).g, c = textureLod(rausch, p.xz * 0.0024 + p.y * vec2(0.0005, -0.0004), 0.0).b; float d = a * 0.60 + b * 0.27 + c * 0.13; float h = (p.y - 900.0) / 190.0; return clamp((d - o - abs(h - 0.3) * 0.20) * 5.5, 0.0, 1.0); }
void fragment() {
	vec2 q = vec2(UV.x, ab + UV.y / 8.0) * 2.0 - 1.0; float r = dot(q, q); vec4 s = vec4(0.0);
	if (r < 0.98) { vec3 d = vec3(2.0 * q.x, 1.0 - r, 2.0 * q.y) / (1.0 + r); float mu = max(dot(d, L), 0.0);
		float o = mix(0.70, 0.36, wolken); float t0 = 900.0 / max(d.y, 0.01), t1 = min(1090.0 / max(d.y, 0.01), t0 + 720.0); float T = 1.0; vec3 C = vec3(0.0); float j = fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00583))));
		for (int i = 0; i < schritte; i++) { vec3 p = d * mix(t0, t1, (float(i) + 0.3 + j * 0.25) / float(schritte)); float e = dichte(p, o); if (e > 0.01) { float li = exp(-dichte(p + L * 60.0, o) * 1.8 - dichte(p + L * 170.0, o) * 1.0); vec3 f = mix(dunkel, hell, li * (0.65 + 0.35 * float(i) / float(schritte))) + sonne * (pow(mu, 12.0) * 0.5 + 0.06) * li; float a = 1.0 - exp(-e * 10.0 / float(schritte)); C += T * a * f; T *= 1.0 - a; } }
		s = vec4(C, 1.0 - T); }
	COLOR = s;
}
