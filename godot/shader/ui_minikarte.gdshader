shader_type canvas_item;
// Runde Minikarte: Ausschnitt der Weltkarte, gedreht in Blickrichtung, dazu der Suchkreis des Auftrags
uniform sampler2D karte : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 mitte = vec2(0.5);
uniform float weit = 0.05;       // halber Ausschnitt in Kartenanteilen
uniform float dreh = 0.0;
uniform vec3 kreis = vec3(0.0);  // Lage relativ zum Helden und Halbmesser, in Radien der Minikarte; z = 0: keiner
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float l = length(p); float rand = fwidth(l);
	float c = cos(dreh), s = sin(dreh); vec2 q = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	vec3 f = texture(karte, mitte + q * weit).rgb * vec3(1.12, 1.06, 0.95);
	if (kreis.z > 0.0) {
		float d = length(q - kreis.xy) - kreis.z; float w = 0.5 + 0.5 * sin(TIME * 3.0);
		f = mix(f, vec3(1.0, 0.74, 0.25), 0.34 * smoothstep(rand, -rand, d) * (0.8 + 0.2 * w));
		f = mix(f, vec3(1.0, 0.88, 0.5), smoothstep(0.045, 0.012, abs(d)) * (0.75 + 0.25 * w));
	}
	f *= 1.0 - 0.55 * smoothstep(0.6, 1.0, l); COLOR = vec4(f, 0.93 * smoothstep(1.0, 1.0 - 2.0 * rand, l));
}
