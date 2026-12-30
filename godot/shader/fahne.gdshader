shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Stoff an den Leinen: Farbe je Ecke, Normale aus der wirklichen Form. Ohne Rechnung hängt jedes Tuch am Seil und schwingt für sich.
instance uniform float ruhe = 1.0;
global uniform vec4 windf;
void vertex() {
	float u = UV.y * ruhe; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = TIME * (1.6 + 0.5 * windf.w); float ph = floor(dot(w.xz, vec2(0.9, 1.1)));
	float zug = windf.w * (0.16 + 0.10 * sin(t + ph * 1.7) + 0.05 * sin(t * 2.3 + ph)); float welle = 0.05 * sin(t * 3.0 + ph - UV.y * 2.6 + UV.x * 2.2) * windf.w;
	VERTEX += vec3(windf.x, 0.0, windf.y) * (u * zug + u * welle); VERTEX.y += u * u * zug * 0.35;
}
void fragment() { vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); if (dot(n, VIEW) < 0.0) n = -n; NORMAL = n; ALBEDO = COLOR.rgb * COLOR.rgb; ROUGHNESS = 0.95; SPECULAR = 0.15; BACKLIGHT = COLOR.rgb * 0.45; }
