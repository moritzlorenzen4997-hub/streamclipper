// Faltenwurf: läuft von den Schultern nach unten auseinander; Form in den Ecken, Feinheit je Bildpunkt
varying vec3 fp;
float falte(float w, float y) {
	float u = smoothstep(1.42, 0.55, y); float q = w + 0.16 * sin(y * 3.1 + w * 2.0) * (1.0 - u); float a = sin(q * 8.0 + 0.9 * sin(q * 3.0 + 0.6) + 0.5 * sin(y * 2.3)); a = 1.0 - pow(abs(a), 0.75) * 2.0 + 0.4;
	float b = sin(q * 17.0 + 1.7 * sin(q * 5.0) + y * 1.6); return a * (0.10 + 0.90 * u) * 0.030 + b * u * 0.008;
}
vec3 faltversatz(vec3 v, vec3 n) { return n * falte(atan(v.x, v.z), v.y) * 1.15; }
// Neigung der Oberfläche: gibt die gestörte Normale (Objektraum) und die Verschattung in den Tälern
vec4 faltnorm(vec3 p, vec3 n) {
	float w = atan(p.x, p.z); float r = max(length(p.xz), 0.12); float e = 0.02; float f = falte(w, p.y); vec3 t = normalize(vec3(p.z, 0.0, -p.x)); float du = (falte(w + e, p.y) - f) / (e * r); float dy = (falte(w, p.y + e) - f) / e;
	return vec4(normalize(n - (t * du + vec3(0.0, dy, 0.0)) * 1.25), 0.62 + 0.38 * smoothstep(-0.028, 0.022, f));
}
