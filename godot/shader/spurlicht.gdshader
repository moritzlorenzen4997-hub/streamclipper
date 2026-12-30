shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Strahlen im Bildraum: ein kurzer zur Sonne (Schatten unter Halmen, Füßen, Balken) und einige rundum (Ecken und Fugen dunkler)
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable; uniform vec3 licht = vec3(0.0, 1.0, 0.0); uniform float sonne = 1.0; uniform float ecken = 1.0;
uniform int schritte = 6; uniform int rundum = 4; uniform float weit = 32.0;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
vec3 ort(vec2 uv, mat4 ip) { vec4 q = ip * vec4(vec3(uv, textureLod(tiefe, uv, 0.0).r) * 2.0 - 1.0, 1.0); return q.xyz / q.w; }
void fragment() {
	vec3 p = ort(SCREEN_UV, INV_PROJECTION_MATRIX); float d = -p.z; float s = 1.0;
	if (d < weit && d > 0.3) {
		vec3 n = normalize(cross(dFdx(p), dFdy(p))); if (dot(n, p) > 0.0) n = -n;
		float r = fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584)))); float nah = smoothstep(weit, weit * 0.55, d); vec3 o = p + n * (0.012 + d * 0.0025);
		if (sonne > 0.01) {
			float lang = 0.30 + d * 0.030; float zu = 0.0; vec3 st = licht * lang / float(schritte); vec3 q = o + st * (0.35 + r * 0.9);
			for (int i = 0; i < schritte; i++) {
				vec4 c = PROJECTION_MATRIX * vec4(q, 1.0); vec2 u = c.xy / c.w * 0.5 + 0.5; if (abs(u.x - 0.5) > 0.499 || abs(u.y - 0.5) > 0.499) break;
				float v = q.z - ort(u, INV_PROJECTION_MATRIX).z; if (v < -0.012 - d * 0.002 && v > -0.22 - d * 0.02) { zu = 1.0 - float(i) / float(schritte) * 0.55; break; }
				q += st;
			}
			s *= 1.0 - zu * 0.42 * sonne * smoothstep(-0.05, 0.25, dot(n, licht));
		}
		float a = 0.0; float w = r * 6.2832; float ra = 0.34 + d * 0.022;
		for (int i = 0; i < rundum; i++) {
			w += 2.39996; vec3 t = vec3(cos(w), sin(w), 0.0); vec3 e = normalize(t - n * dot(t, n) + n * 0.55); vec3 q = o + e * ra * (0.30 + 0.70 * fract(r + float(i) * 0.618));
			vec4 c = PROJECTION_MATRIX * vec4(q, 1.0); vec2 u = clamp(c.xy / c.w * 0.5 + 0.5, 0.002, 0.998); float v = ort(u, INV_PROJECTION_MATRIX).z - q.z; a += step(0.01 + d * 0.0015, v) * smoothstep(ra * 2.6, ra, v);
		}
		s *= 1.0 - a / float(rundum) * 0.50 * ecken; s = mix(1.0, s, nah);
	}
	ALBEDO = vec3(0.0); ALPHA = 1.0 - s;   // schwarz darüberlegen: Multiplizieren würde im Compatibility-Renderer mit durch die Tonwertkurve laufen
}
