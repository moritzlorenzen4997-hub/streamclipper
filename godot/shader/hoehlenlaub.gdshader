shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, diffuse_lambert_wrap, specular_disabled;
// Bewuchs der Riesenhöhlen: Licht steckt in der Farbe der Instanz (Wurzel / 4)
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable; uniform vec3 ton = vec3(1.0); uniform float glut = 0.0; uniform float weit = 70.0; uniform float wind = 0.05; uniform float pilz = 0.0; // Pilze: Hut mit Tupfen, unten Lamellen, Stiel mit Fasern
varying vec3 li; varying float ho; varying float aus; varying vec3 lo; varying vec3 ln;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float tupf(vec2 x) { vec2 n = floor(x), f = fract(x); float m = 9.0; for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)), o = h2(n + g); m = min(m, length(g + 0.2 + 0.6 * o - f) / (0.14 + 0.26 * o.y)); } return m; }
void vertex() { lo = VERTEX; ln = -NORMAL; li = COLOR.rgb * COLOR.rgb * 4.0; li *= 1.15 / (1.0 + 0.45 * max(li.r, max(li.g, li.b))); vec3 o = MODEL_MATRIX[3].xyz; ho = VERTEX.y; float t = TIME * 0.8; VERTEX.xz += vec2(sin(t + o.x + VERTEX.y * 1.3), cos(t * 0.8 + o.z)) * wind * clamp(VERTEX.y, 0.0, 3.0); aus = smoothstep(weit * 0.8, weit, distance(o, CAMERA_POSITION_WORLD)); if (aus > 0.99) VERTEX = vec3(0.0); }
void fragment() { vec4 c = texture(bild, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.42; if (aus > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < aus) discard; if (!FRONT_FACING) NORMAL = -NORMAL; vec3 cc = c.rgb * ton;
	if (pilz > 0.0) { vec3 n = normalize(ln); float w = atan(lo.z, lo.x), r = length(lo.xz); float hut = smoothstep(0.238, 0.25, lo.y) * step(0.04, r + smoothstep(0.30, 0.33, lo.y)); float unten = step(n.y, -0.15) * step(0.026, r) * step(0.2, lo.y);
		float t = tupf(lo.xz * 34.0); cc *= mix(0.55 + 0.35 * sin(w * 17.0 + sin(lo.y * 40.0)) * 0.5 + 0.25, 1.0, hut); cc = mix(cc, vec3(0.95, 0.88, 0.74) * (0.7 + 0.3 * n.y), hut * (1.0 - unten) * smoothstep(1.0, 0.86, t) * 0.85);
		cc = mix(cc, vec3(0.95, 0.80, 0.58) * (0.45 + 0.35 * smoothstep(-0.5, 0.6, sin(w * 56.0))), unten); cc = mix(cc, vec3(0.80, 0.72, 0.58) * (0.66 + 0.09 * sin(w * 13.0 + lo.y * 14.0) + 0.06 * sin(w * 31.0 - lo.y * 25.0) + 0.05 * sin(lo.y * 90.0 + 2.0 * sin(w * 3.0))), (1.0 - hut) * (1.0 - unten) * step(pilz, 99.0) * step(1.5, pilz)); cc *= 0.60 + 0.50 * smoothstep(-0.6, 1.0, n.y); }
	ALBEDO = cc; EMISSION = ALBEDO * li * (0.75 + 0.35 * clamp(ho, 0.0, 1.0)) + ALBEDO * glut; ROUGHNESS = 1.0; }
