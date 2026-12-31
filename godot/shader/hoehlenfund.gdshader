shader_type spatial;
render_mode ambient_light_disabled, diffuse_lambert_wrap, cull_disabled;
// Riesige Fundstücke im Dunkel: Steinfarbe mit Bewuchs, heller Saum gegen den Dunst, von unten Schein des Wassers
uniform sampler2D bild : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D belag : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D fels : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 li = vec3(0.4); uniform vec3 tiefe = vec3(0.2, 0.9, 0.9); uniform vec3 mton = vec3(1.0); uniform float boden = -330.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() { vec4 t = texture(bild, UV); if (t.a < 0.35) discard; vec3 n = normalize(wn); vec3 g = abs(n); vec3 f = texture(fels, wp.xz * 0.16).rgb * g.y + texture(fels, wp.xy * 0.16).rgb * g.z + texture(fels, wp.zy * 0.16).rgb * g.x; f /= g.x + g.y + g.z;
	vec3 c = mix(vec3(dot(t.rgb, vec3(0.33))), t.rgb, 0.5) * (0.5 + 1.1 * f.g); c = mix(c, texture(belag, wp.xz * 0.23).rgb * mton, smoothstep(0.42, 0.78, n.y + (f.r - 0.4) * 0.9));
	vec3 l = li * (0.55 + 0.45 * n.y + 0.12 * n.x) + tiefe * exp(-max(wp.y - boden, 0.0) / 12.0) * (0.9 - 0.4 * n.y); float r = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 3.0);
	ALBEDO = c * 0.7; EMISSION = c * l + li * r * 0.12; ROUGHNESS = 0.9; SPECULAR = 0.2; }
