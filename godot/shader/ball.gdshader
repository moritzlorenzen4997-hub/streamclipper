shader_type spatial;
// Zauberball: brodelnder Kern mit leuchtendem Rand. welle > 0 macht daraus die Druckwelle beim Einschlag
render_mode blend_premul_alpha, cull_back, depth_draw_never, unshaded, shadows_disabled, fog_disabled;
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 innen = vec3(1.0, 0.72, 1.0); uniform vec3 aussen = vec3(0.42, 0.06, 0.95);
uniform float kraft = 1.0; uniform float welle = 0.0; uniform float zack = 0.0;
varying vec3 l;
void vertex() { l = normalize(VERTEX); float n = textureLod(rausch, l.xy * 0.6 + l.z * 0.3 + TIME * 0.9, 0.0).r; VERTEX *= 1.0 + (n - 0.5) * (0.55 + 0.5 * zack) * (1.0 - welle); }
void fragment() {
	float d = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); float r = 1.0 - d;
	float n = texture(rausch, l.xy * 0.55 + vec2(TIME * 0.55, -TIME * 0.8) + l.z * 0.4).r * 0.6 + texture(rausch, l.zy * 1.3 - TIME * 0.9).g * 0.5;
	float ader = smoothstep(0.10, 0.0, abs(n - 0.52)); vec3 kern = mix(aussen * 0.7, innen * 1.5, smoothstep(0.40, 0.72, n)) + innen * ader * (0.6 + 1.6 * zack) + innen * pow(d, 5.0) * 0.8;
	// Druckwelle: zerfetzte Flammenschale, die mit abnehmender Kraft aufreißt
	float fetz = smoothstep(1.05 - kraft * 0.72, 1.28 - kraft * 0.66, n + 0.25 * r); vec3 druck = mix(aussen, innen, smoothstep(0.62, 0.95, n) * kraft) * fetz * (0.6 + 0.9 * pow(r, 1.5)) * 1.25;
	float a = mix(0.92 * smoothstep(1.0, 0.55, r) + 0.25, fetz * 0.6, welle) * kraft;
	ALBEDO = mix(kern * smoothstep(1.05, 0.5, r) + aussen * pow(r, 2.0), druck, welle) * kraft; ALPHA = clamp(a, 0.0, 1.0);
}
