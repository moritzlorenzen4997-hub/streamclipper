shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Wasserfall: lange fallende Strähnen, unten zerstäubt; UV.x quer, UV.y = Meter von oben. COLOR.rgb = Licht
uniform vec3 farbe = vec3(0.55, 0.95, 1.0); uniform float lang = 40.0;
varying float d;
float h(float p) { return fract(sin(p * 127.1) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = h(i.x + i.y * 57.0), b = h(i.x + 1.0 + i.y * 57.0), c = h(i.x + (i.y + 1.0) * 57.0), e = h(i.x + 1.0 + (i.y + 1.0) * 57.0); return mix(mix(a, b, f.x), mix(c, e, f.x), f.y); }
void vertex() { d = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD); }
void fragment() { float y = UV.y, x = UV.x * COLOR.a * 9.0; float t = TIME * 1.0; float s = n(vec2(x * 1.7, y * 0.10 - t * 1.5)) * 0.55 + n(vec2(x * 4.3 + 9.0, y * 0.22 - t * 2.6)) * 0.45; float rand = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float un = smoothstep(lang, lang * 0.55, y); float a = smoothstep(0.30, 0.78, s) * rand * smoothstep(0.0, 1.2, y); ALBEDO = mix(farbe, vec3(1.0), 0.25 + 0.6 * smoothstep(0.45, 0.85, s)) * (0.35 + 0.95 * s) * (COLOR.rgb * 0.9 + 0.22 + 0.55 * (1.0 - un)); ALPHA = clamp(a * mix(0.55, 0.90, un) * smoothstep(1.0, 5.0, d), 0.0, 1.0); }
