shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Explosion: zerklüftete Kugel, brennt von Weißglut zu Glut herunter und reißt auf; den Ruß übernimmt der weiche Rauch
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform float t = 0.0; uniform float saat = 0.0;
varying float q; varying vec3 dr;
float nn(vec3 d, float s, float z) { vec3 g = abs(d); g /= g.x + g.y + g.z; return textureLod(rausch, d.yz * s + z, 0.0).g * g.x + textureLod(rausch, d.zx * s + z + 0.3, 0.0).g * g.y + textureLod(rausch, d.xy * s + z + 0.6, 0.0).g * g.z; }
void vertex() { vec3 d = normalize(VERTEX); dr = d; q = nn(d, 0.33, saat - t * 0.09) * 0.62 + nn(d, 0.95, saat + t * 0.12) * 0.38; q = smoothstep(0.30, 0.68, q); float r = 1.0 - pow(1.0 - min(t * 1.7, 1.0), 3.0); VERTEX = d * r * (0.45 + 0.95 * q) + vec3(0.0, t * t * 0.8, 0.0); }
void fragment() { vec3 d = normalize(dr); float f = nn(d, 0.55, saat - t * 0.2) * 0.5 + nn(d, 1.7, saat + t * 0.25) * 0.5; f = smoothstep(0.32, 0.66, f); float ra = max(dot(NORMAL, normalize(VIEW)), 0.0); float w = clamp(1.12 - t * 1.15 + (f - 0.6) * 0.9 + (q - 0.5) * 0.35, 0.0, 1.0);
	vec3 c = mix(vec3(0.05, 0.035, 0.03), vec3(0.85, 0.10, 0.01), smoothstep(0.08, 0.38, w)); c = mix(c, vec3(1.0, 0.42, 0.06) * 1.8, smoothstep(0.35, 0.68, w)); c = mix(c, vec3(1.0, 0.80, 0.45) * 3.2, smoothstep(0.70, 1.0, w)); ALBEDO = c; if (f * 0.75 + ra * 0.30 < t * 1.25 - 0.22) discard; }
