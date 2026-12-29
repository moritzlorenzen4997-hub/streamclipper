shader_type spatial;
// Wasser, Schlamm, Honig und Lava im Dungeon: zwei wandernde Rauschlagen, Rand über die Blickrichtung
render_mode cull_back, specular_schlick_ggx, shadows_disabled;
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 tief : source_color = vec3(0.05, 0.3, 0.32); uniform vec3 hell : source_color = vec3(0.4, 0.85, 0.85); uniform float deck = 0.6; uniform float tempo = 0.05; uniform float glut = 0.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = w.xz * 0.09; vec4 a = texture(rausch, q + vec2(TIME * tempo, TIME * tempo * 0.6)); vec4 b = texture(rausch, q * 2.3 - vec2(TIME * tempo * 0.8, -TIME * tempo));
	vec3 n = normalize(vec3((a.r + b.g - 1.0) * 0.5, 1.0, (a.g + b.r - 1.0) * 0.5)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float ad = smoothstep(0.10, 0.0, abs(a.r + b.r * 0.5 - 0.75)); float f = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	vec3 c = mix(tief, hell, clamp(ad * 0.75 + f * 0.5, 0.0, 1.0)); ALBEDO = c; EMISSION = c * glut * (0.35 + ad); ROUGHNESS = 0.12; SPECULAR = 0.6; ALPHA = clamp(deck + f * 0.35, 0.0, 1.0);
}
