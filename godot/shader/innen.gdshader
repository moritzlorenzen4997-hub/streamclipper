shader_type spatial;
// Innenräume: alles Feste in einem Netz. UV2.x = Bildnummer, UV2.y = Leuchten (>0 eigenes, <0 Tageslicht im Fenster), COLOR.a = Umgebungsschatten
render_mode cull_back;
uniform sampler2DArray farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 fenster = vec3(0.6, 0.7, 0.9);
varying flat float bild; varying flat float glut;
void vertex() { bild = floor(UV2.x + 0.5); glut = UV2.y; }
void fragment() {
	vec3 t = texture(farbe, vec3(UV, bild)).rgb; vec3 r = texture(relief, vec3(UV, bild)).rgb; vec2 q = r.xy * 2.0 - 1.0;
	vec3 n = normalize(NORMAL); vec3 a = dFdx(VERTEX); vec3 b = dFdy(VERTEX); vec2 ua = dFdx(UV); vec2 ub = dFdy(UV);
	vec3 pb = cross(b, n); vec3 pa = cross(n, a); vec3 T = pb * ua.x + pa * ub.x; vec3 B = pb * ua.y + pa * ub.y; float l = max(dot(T, T), dot(B, B));
	if (l > 1e-20) { l = inversesqrt(l); NORMAL = normalize(T * l * q.x + B * l * q.y + n * sqrt(max(0.05, 1.0 - dot(q, q)))); }
	vec3 c = t * COLOR.rgb * COLOR.rgb * 1.55; if (bild < 1.5) c = mix(vec3(dot(c, vec3(0.35, 0.5, 0.15))), c, 0.78) * 1.75 + 0.006; ALBEDO = c * COLOR.a; ROUGHNESS = r.z; SPECULAR = bild == 9.0 ? 0.75 : 0.32; METALLIC = bild == 9.0 ? 0.45 : 0.0;
	if (glut > 0.0) EMISSION = c * glut; else if (glut < 0.0) EMISSION = t * fenster * -glut;
}
