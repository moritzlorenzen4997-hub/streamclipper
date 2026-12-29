shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back;
// Ferngebirge: eigenes Licht, Schnee nur auf haltbaren Hängen, blaue Ferne, Alpenglühen auf den Gipfeln
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 horizont; uniform vec3 licht; uniform vec3 schatten; uniform vec4 gluehen = vec4(0.0); uniform vec3 L; uniform float trueb = 0.0;
varying vec3 w; varying vec3 nn;
void vertex() { VERTEX.y *= 0.80; w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nn = NORMAL; }
void fragment() {
	vec3 r = texture(rausch, w.xz / 420.0).rgb, r2 = texture(rausch, vec2(w.x + w.z, w.y * 1.6) / 130.0).rgb; vec3 N = normalize(nn + vec3(r2.r - 0.5, 0.0, r2.g - 0.5) * 1.1);
	float st = N.y; float sn = smoothstep(0.50, 0.66, st + (r.g - 0.5) * 0.30) * smoothstep(70.0, 210.0, w.y + (r.r - 0.5) * 170.0);
	vec3 c = mix(mix(vec3(0.085, 0.11, 0.075), vec3(0.20, 0.185, 0.18) * (0.7 + 0.6 * r2.b), smoothstep(40.0, 170.0, w.y + r.b * 60.0 + (1.0 - st) * 110.0)), vec3(0.86, 0.90, 0.97), sn);
	float li = max(dot(N, L), 0.0); c *= licht * li + schatten * (0.55 + 0.45 * N.y);
	c += gluehen.rgb * smoothstep(gluehen.a * 1.6, gluehen.a * 1.6 + 170.0, w.y) * smoothstep(-0.05, 0.55, dot(N, normalize(vec3(L.x, 0.12, L.z)))) * (0.35 + 0.65 * sn);
	// Lichtstreuung: Blau geht zuerst verloren und kommt als Himmelslicht zurück, unten dichter als oben
	float d = length(w - CAMERA_POSITION_WORLD) * 0.00040 * exp(-max(w.y, 0.0) * 0.0011) * (1.0 + 3.0 * trueb); vec3 a = exp(-vec3(0.62, 0.95, 1.45) * d); c = c * a + horizont * vec3(0.90, 0.97, 1.05) * (1.0 - a);
	ALBEDO = mix(horizont, c, smoothstep(-6.0, 26.0, w.y));
}
