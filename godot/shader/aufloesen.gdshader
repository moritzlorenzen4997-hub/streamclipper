shader_type spatial;
// Ersatz für die Figurenmaterialien im Tod: auflösen (weg), welken (welk), Glut löschen (glut)
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 farbe : source_color = vec4(1.0);
uniform float vfarbe = 0.0; uniform float metall = 0.0; uniform float rauh = 0.9; uniform float schnitt = 0.0; uniform float tiefe = 1.0;
uniform vec3 leucht : source_color = vec3(0.0); uniform float leuchtk = 0.0;
instance uniform float weg = 0.0;
instance uniform float welk = 0.0;
instance uniform float glut = 1.0;
instance uniform float hoch = 0.0;      // > 0: löst sich von unten nach oben auf, Wert = Höhe der Figur
instance uniform vec4 kante : source_color = vec4(0.0);
varying vec3 o; varying float oy;
float zufall(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rausch(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(zufall(i), zufall(i + vec3(1, 0, 0)), f.x), mix(zufall(i + vec3(0, 1, 0)), zufall(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(zufall(i + vec3(0, 0, 1)), zufall(i + vec3(1, 0, 1)), f.x), mix(zufall(i + vec3(0, 1, 1)), zufall(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { o = VERTEX; oy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y; }
void fragment() {
	vec4 c = texture(bild, UV) * farbe; c.rgb *= mix(vec3(1.0), COLOR.rgb, vfarbe);
	if (c.a < schnitt) discard;
	vec3 glueh = vec3(0.0);
	if (weg > 0.0) {
		float n = rausch(o * 7.0) * 0.62 + rausch(o * 23.0) * 0.38; n = clamp((n - 0.18) / 0.64, 0.0, 1.0);
		if (hoch > 0.0) n = n * 0.5 + clamp(oy / hoch, 0.0, 1.0) * 0.5;
		float w = weg * 1.04; if (n < w) discard;
		float k = 1.0 - smoothstep(0.0, 0.10, n - w); glueh = kante.rgb * (k * k * 5.0 * kante.a); c.rgb *= 1.0 - k * 0.85;
	}
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11)); c.rgb = mix(c.rgb, vec3(0.34, 0.22, 0.10) * (0.25 + l * 1.9), welk);
	vec4 r = texture(orm, UV);
	if (leuchtk > 0.0) c.rgb = mix(vec3(l * 0.10 + 0.012), c.rgb, clamp(glut, 0.0, 1.0));
	ALBEDO = c.rgb; NORMAL_MAP = texture(relief, UV).rgb; NORMAL_MAP_DEPTH = tiefe; ROUGHNESS = clamp(r.g * rauh, 0.05, 1.0); METALLIC = r.b * metall; EMISSION = leucht * leuchtk * glut + glueh;
}
