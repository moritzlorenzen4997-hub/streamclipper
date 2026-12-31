shader_type spatial;
render_mode ambient_light_disabled;
// Zugefrorener See: dunkles, klares Eis mit Rissen und Luftblasen, dünner Schnee in Flecken. COLOR.rgb = Wurzel des eingerechneten Lichts / 4
uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D schnee : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// Abstand zur nächsten Zellkante: gibt lange, gezackte Risse
float riss(vec2 x) { vec2 n = floor(x), f = fract(x), mg = vec2(0.0), mr = vec2(0.0); float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)), r = g + h2(n + g) - f; float d = dot(r, r); if (d < md) { md = d; mr = r; mg = g; } }
	md = 8.0; for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = mg + vec2(float(i), float(j)), r = g + h2(n + g) - f; if (dot(mr - r, mr - r) > 0.0001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr))); }
	return md; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 no = texture(normale, wp.xz * 0.11).xyz * 2.0 - 1.0; vec2 q = wp.xz + no.xy * 0.9; float r1 = riss(q * 0.13), r2 = riss(q * 0.42 + 7.0); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 t = wp.xz - v.xz / max(v.y, 0.15) * 0.5; float r3 = riss((t + no.xy) * 0.2 + 3.0);      // Risse in der Tiefe
	vec3 c = mix(vec3(0.05, 0.16, 0.22), vec3(0.16, 0.38, 0.46), texture(normale, t * 0.03).y); c += vec3(0.30, 0.42, 0.46) * smoothstep(0.035, 0.0, r3) * 0.5; c = mix(c, vec3(0.72, 0.86, 0.92), smoothstep(0.022, 0.004, r1) * 0.85 + smoothstep(0.018, 0.0, r2) * 0.30);
	vec3 s = texture(schnee, wp.xz * 0.27).rgb; float de = smoothstep(0.60, 0.74, texture(normale, wp.xz * 0.013).x + (texture(normale, wp.xz * 0.09).x - 0.5) * 0.25); c = mix(c, s * 0.95, de * 0.85);
	vec3 e = COLOR.rgb * COLOR.rgb * 4.0; float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * (1.0 - de);
	ALBEDO = c * 0.6; EMISSION = c * e + vec3(0.55, 0.78, 0.95) * fr * 0.55 * (0.5 + 0.5 * e); ROUGHNESS = mix(0.10, 0.9, de); SPECULAR = 0.6; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(no.x, 0.0, no.y, 0.0)).xyz * 0.06);
}
