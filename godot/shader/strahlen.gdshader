shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Volumetrische Lichtstrahlen: vom Bildpunkt zur Sonne wandern und zählen, wie viel freier Himmel auf dem Weg liegt
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable; uniform vec2 sonne; uniform vec3 farbe = vec3(1.0); uniform float kraft = 0.0; uniform int schritte = 14;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
	vec2 a = VIEWPORT_SIZE / VIEWPORT_SIZE.y; vec2 d = (sonne - SCREEN_UV); float l = length(d * a); d *= min(1.0, 0.62 / max(l, 0.001)) / float(schritte);
	vec2 p = SCREEN_UV + d * fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584)))); float s = 0.0, w = 1.0, g = 0.0;
	for (int i = 0; i < schritte; i++) { vec2 r = abs(p - 0.5); float frei = step(textureLod(tiefe, clamp(p, 0.002, 0.998), 0.0).r, 0.00006); s += frei * w * smoothstep(0.62, 0.5, max(r.x, r.y)); g += w; w *= 0.93; p += d; }
	s /= g; float hier = step(textureLod(tiefe, SCREEN_UV, 0.0).r, 0.00006);
	ALBEDO = farbe * s * s * kraft * exp(-l * 1.9) * mix(1.0, 0.25, hier); ALPHA = 1.0;
}
