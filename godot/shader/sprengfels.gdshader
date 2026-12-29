shader_type spatial;
render_mode diffuse_lambert_wrap;
// Gestein aus drei Richtungen bemalt, mit Schichtbändern und Moos auf den Schultern
uniform sampler2D bild : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D moos : source_color, filter_linear_mipmap, repeat_enable;
uniform float boden = 0.0; uniform float schnee = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 n = normalize(wn), g = pow(abs(n), vec3(4.0)); g /= g.x + g.y + g.z; vec3 p = wp * 0.24;
	vec3 c = texture(bild, p.zy).rgb * g.x + texture(bild, p.xz).rgb * g.y + texture(bild, p.xy).rgb * g.z; vec3 c2 = texture(bild, p.zy * 0.23).rgb * g.x + texture(bild, p.xz * 0.23).rgb * g.y + texture(bild, p.xy * 0.23).rgb * g.z;
	c = c * (0.55 + 0.9 * c2.g / 0.5 * 0.5); float s = sin(wp.y * 3.1 + sin(wp.x * 0.4) + sin(wp.z * 0.5)); c *= 0.90 + 0.14 * s; c = mix(vec3(dot(c, vec3(0.34))) * vec3(1.04, 1.0, 0.95), c, 0.45); c *= mix(vec3(1.0), vec3(1.07, 1.0, 0.92), smoothstep(0.2, 0.9, sin(wp.y * 1.1 + 2.0)));
	vec3 a = texture(normale, p.zy).xyz * 2.0 - 1.0, b = texture(normale, p.xz).xyz * 2.0 - 1.0, d = texture(normale, p.xy).xyz * 2.0 - 1.0;
	vec3 nn = normalize(n + (vec3(0.0, a.y, a.x) * g.x + vec3(b.x, 0.0, b.y) * g.y + vec3(d.x, d.y, 0.0) * g.z) * 1.25);
	float mo = smoothstep(0.62, 0.86, n.y + 0.35 * (c2.r - 0.4)) * smoothstep(1.6, 3.2, wp.y - boden + 1.5 * c2.g); vec3 mc = texture(moos, wp.xz * 0.33).rgb * mix(vec3(0.85, 0.95, 0.7), vec3(1.15), schnee); ALBEDO = mix(c * 0.92, mc, mo * mix(0.8, 0.95, schnee)); ROUGHNESS = mix(0.86 - 0.2 * c.g, 0.97, mo); SPECULAR = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? nn : -nn, 0.0)).xyz); AO = clamp(0.65 + 0.35 * s, 0.55, 1.0); AO_LIGHT_AFFECT = 0.25;
}
