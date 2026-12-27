shader_type sky;
uniform sampler2D wolkbild : filter_linear, repeat_disable; uniform vec3 zenit : source_color; uniform vec3 horizont : source_color; uniform vec3 sonne : source_color; uniform float sterne = 0.0; uniform float blitz = 0.0;
void sky() {
	vec3 d = EYEDIR; vec3 L = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0); float mu = max(dot(d, L), 0.0); float y = max(d.y, 0.0);
	// Rayleigh- und Mie-Streuung: optische Weglaenge waechst zum Horizont
	float weg = 1.0 / (y + 0.11); float ray = 0.75 * (1.0 + mu * mu); vec3 ext = exp(-vec3(0.045, 0.10, 0.22) * weg); float mie = pow(mu, 64.0) * 0.5 + pow(mu, 9.0) * 0.18;
	vec3 c = mix(horizont, zenit, pow(y, 0.52)) * mix(1.0, ray, 0.35); c += sonne * mie * mix(vec3(1.0), ext * 1.6, 0.6); c += sonne * smoothstep(0.9994, 0.9998, mu) * 14.0; if (d.y < 0.0) c = mix(c, horizont * 0.55, smoothstep(0.0, -0.25, d.y));
	if (sterne > 0.01 && d.y > 0.0) { vec2 q = d.xz / (d.y + 0.35) * 70.0; vec2 g = floor(q); float r = fract(sin(dot(g, vec2(41.3, 289.1))) * 43758.5); vec2 z = fract(q) - 0.5 - (vec2(fract(r * 91.0), fract(r * 57.0)) - 0.5) * 0.7; c += sterne * step(0.86, r) * smoothstep(0.09, 0.0, length(z)) * (0.6 + 0.4 * sin(TIME * 2.0 + r * 90.0)) * vec3(0.9, 0.95, 1.1); }
	if (d.y > 0.02) { vec4 w = texture(wolkbild, d.xz / (1.0 + d.y) * 0.5 + 0.5); w *= smoothstep(0.02, 0.14, d.y); c = c * (1.0 - w.a) + w.rgb * (1.0 + blitz * 2.0); }
	COLOR = c;
}
