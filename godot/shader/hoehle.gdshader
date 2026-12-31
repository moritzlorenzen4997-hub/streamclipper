shader_type spatial;
render_mode ambient_light_disabled, diffuse_lambert_wrap;
// Fels der Riesenhöhlen: aus drei Richtungen bemalt, Moos auf allem, was nach oben zeigt. COLOR.rgb = Wurzel des vorberechneten Lichts / 4, COLOR.a = Moos
uniform sampler2D bild : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D moos : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 fels = vec3(1.0); uniform vec3 mton = vec3(1.0); uniform float nass = 0.5;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 n = normalize(wn), fl = normalize(cross(dFdx(wp), dFdy(wp)));   // fl: wahre Fläche, sonst zieht die Bemalung an Kanten Schlieren
	vec3 g = pow(mix(abs(n), abs(fl), 0.75), vec3(5.0)); g /= g.x + g.y + g.z; vec3 p = wp * 0.22;
	vec3 c = texture(bild, p.zy).rgb * g.x + texture(bild, p.xz).rgb * g.y + texture(bild, p.xy).rgb * g.z; vec3 w = wp * 0.041; vec3 c2 = texture(bild, w.zy).rgb * g.x + texture(bild, w.xz).rgb * g.y + texture(bild, w.xy).rgb * g.z;
	c = mix(vec3(dot(c, vec3(0.34))), c, 0.6) * (0.45 + 1.25 * c2.g); float s = sin(wp.y * 0.42 + 1.4 * sin(wp.x * 0.09 + wp.y * 0.05) + 1.7 * sin(wp.z * 0.07) + 5.0 * c2.r); c *= 0.94 + 0.12 * s * (1.0 - g.y);
	vec3 a = texture(normale, p.zy).xyz * 2.0 - 1.0, b = texture(normale, p.xz).xyz * 2.0 - 1.0, d = texture(normale, p.xy).xyz * 2.0 - 1.0;
	vec3 nn = normalize(n + (vec3(0.0, a.y, a.x) * g.x + vec3(b.x, 0.0, b.y) * g.y + vec3(d.x, d.y, 0.0) * g.z) * 1.35);
	vec3 mc = texture(moos, wp.xz * 0.31).rgb; float mo = smoothstep(0.50, 0.80, n.y + 0.55 * (c2.r - 0.35) + 0.45 * (COLOR.a - 0.55)) * smoothstep(0.10, 0.45, COLOR.a) * smoothstep(0.32, 0.60, abs(fl.y));
	vec3 al = mix(c * fels, mc * mton, mo); vec3 e = COLOR.rgb * COLOR.rgb * 4.0; float re = clamp(1.0 + (nn.y - n.y) * 0.9 + (nn.x - n.x) * 0.35, 0.35, 1.7);
	ALBEDO = al; EMISSION = al * e * re; ROUGHNESS = mix(mix(0.85, 0.42, nass * (1.0 - c.g)), 0.95, mo); SPECULAR = 0.4; NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
