shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Nasser Boden: Spiegelstrahl durch das Tiefenbild verfolgen, bis er etwas trifft; Pfützen liegen in flachen Mulden
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable; uniform sampler2D bild : hint_screen_texture, filter_linear, repeat_disable; uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
uniform float nass = 0.0; uniform vec3 himmel_f = vec3(0.4, 0.45, 0.5); uniform int schritte = 18; uniform float innen = 0.0;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
vec3 ort(vec2 uv, mat4 ip) { vec4 q = ip * vec4(vec3(uv, textureLod(tiefe, uv, 0.0).r) * 2.0 - 1.0, 1.0); return q.xyz / q.w; }
void fragment() {
	vec3 p = ort(SCREEN_UV, INV_PROJECTION_MATRIX); float d = -p.z; ALPHA = 0.0; ALBEDO = vec3(0.0);
	if (d < 26.0 && d > 0.4) {
		vec3 n = normalize(cross(dFdx(p), dFdy(p))); if (dot(n, p) > 0.0) n = -n; vec3 auf = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; float eben = smoothstep(0.955, 0.995, dot(n, auf));
		vec3 w = (INV_VIEW_MATRIX * vec4(p, 1.0)).xyz; float pf = smoothstep(0.56, 0.64, textureLod(rausch, w.xz * 0.045, 0.0).r) * 0.88 + 0.12; float k = eben * pf * nass * smoothstep(26.0, 14.0, d);
		if (k > 0.02) {
			float ku = (textureLod(rausch, w.xz * 0.6 + TIME * 0.05, 0.0).g - 0.5) * 0.035; vec3 v = normalize(p); vec3 rn = normalize(auf + vec3(ku, 0.0, ku)); vec3 r = reflect(v, rn); float fr = 0.10 + 0.90 * pow(1.0 - max(0.0, dot(-v, rn)), 4.0);
			float j = fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584)))); float t = 0.10 + 0.10 * j; vec3 f = himmel_f; vec3 q; float g = 0.0;
			for (int i = 0; i < schritte; i++) {
				q = p + r * t; vec4 c = PROJECTION_MATRIX * vec4(q, 1.0); vec2 u = c.xy / c.w * 0.5 + 0.5; if (c.w <= 0.0 || abs(u.x - 0.5) > 0.498 || abs(u.y - 0.5) > 0.498) break;
				float z = ort(u, INV_PROJECTION_MATRIX).z; float df = z - q.z; if (df > 0.0 && df < 0.25 + t * 0.35) { vec2 ra = abs(u - 0.5) * 2.0; g = 1.0 - smoothstep(0.8, 1.0, max(ra.x, ra.y)); f = mix(f, textureLod(bild, u, 0.0).rgb, g); break; }
				t *= 1.32;
			}
			ALBEDO = f; ALPHA = clamp(k * fr * mix(0.9, max(0.12, g), innen), 0.0, 0.85);
		}
	}
}
