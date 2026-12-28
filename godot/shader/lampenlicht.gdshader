shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
// Streulicht einer Lampe im Dunst: das Integral einer Punktlichtquelle entlang des Sehstrahls, begrenzt durch die Szenentiefe
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable; uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 farbe : source_color = vec3(1.0, 0.55, 0.22);
instance uniform float kraft = 1.0;
varying vec3 mitte;
void vertex() { mitte = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec4 v = vec4(mitte + VERTEX, 1.0); POSITION = PROJECTION_MATRIX * v; VERTEX = v.xyz; }
void fragment() {
	float z = max(textureLod(tiefe, SCREEN_UV, 0.0).r, 0.00002);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float ende = length(q.xyz / q.w); vec3 d = normalize(VERTEX);
	float m = dot(mitte, d); float h = max(length(mitte - d * m), 0.05); float R = 3.4; float x = sqrt(max(R * R - h * h, 0.0)); float a = max(m - x, 0.0), b = min(m + x, ende); if (b <= a) discard;
	float i = (atan((b - m) / h) - atan((a - m) / h)) / h; float rand = 1.0 - smoothstep(0.35, 1.0, h / R); vec3 w = (INV_VIEW_MATRIX * vec4(d * m, 1.0)).xyz;
	float n = 0.55 + 0.9 * texture(rausch, w.xz * 0.06 + vec2(w.y * 0.05 - TIME * 0.012, TIME * 0.008)).r; ALBEDO = farbe * min(i, 9.0) * rand * n * 0.075 * kraft; ALPHA = 1.0;
}
