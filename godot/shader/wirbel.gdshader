shader_type spatial;
// Feuerwirbel, Feuerkranz und Frostwelle: spiralige Flammen auf einem Trichter. Vormultipliziertes Alpha: innen Licht, außen dunkler Rauch
render_mode blend_premul_alpha, cull_disabled, depth_draw_never, unshaded, shadows_disabled, fog_disabled;
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 innen = vec3(1.0, 0.72, 1.0); uniform vec3 aussen = vec3(0.42, 0.06, 0.95);
uniform float kraft = 1.0; uniform float dreh = 1.0; uniform float steig = 1.0; uniform float phase = 0.0; uniform float russ = 0.55;
varying float hoch;
void vertex() { hoch = UV.y; float w = sin(TIME * 7.0 + UV.y * 5.0 + phase) * 0.10 * UV.y * dreh; VERTEX.x += w; VERTEX.z += cos(TIME * 6.1 + UV.y * 4.0 + phase) * 0.10 * UV.y * dreh; }
void fragment() {
	float t = TIME * dreh; vec2 p = vec2(UV.x * 2.0 - UV.y * 0.9 - t * 1.5, UV.y * 0.55 - TIME * 0.9 * steig + phase);
	float a = texture(rausch, p).r, b = texture(rausch, vec2(p.x * 2.0 - t * 0.6, p.y * 2.3 - TIME * 0.7 * steig)).g;
	float n = a * 0.62 + b * 0.48; float grenze = 0.40 + hoch * 0.34 + (1.0 - kraft) * 0.55;
	float f = smoothstep(grenze, grenze + 0.20, n) * smoothstep(0.0, 0.05, hoch) * smoothstep(1.0, 0.62, hoch);
	float rand = 1.0 - abs(dot(normalize(NORMAL), VIEW)); f *= 0.35 + 0.65 * smoothstep(1.0, 0.45, rand);
	float kern = smoothstep(grenze + 0.10, grenze + 0.34, n);
	vec3 c = mix(aussen * 0.75, innen * 1.25, kern * (1.0 - hoch * 0.6)) * f; float rauch_ = smoothstep(grenze - 0.12, grenze + 0.04, n) * smoothstep(0.98, 0.6, rand) * (1.0 - f) * russ * smoothstep(0.8, 0.3, hoch) * smoothstep(0.0, 0.1, hoch) * kraft;
	ALBEDO = c + aussen * 0.05 * rauch_; ALPHA = clamp(f * 0.45 + rauch_ * 0.45, 0.0, 1.0);
}
