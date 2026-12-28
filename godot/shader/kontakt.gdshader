shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled, ambient_light_disabled;
// Weicher Kontaktschatten: ein Gitter je Gegenstand, das sich an das Gelände schmiegt. Form = Kollisionsform.
uniform sampler2D hoehe : filter_nearest, repeat_disable; uniform float halb = 768.0; uniform float kraft = 0.6; uniform float weit = 46.0; uniform vec3 ton : source_color = vec3(0.02, 0.025, 0.035);
varying vec2 o; varying flat vec2 g; varying flat float rund; varying float fern;
float T(ivec2 q) { return texelFetch(hoehe, clamp(q, ivec2(0), textureSize(hoehe, 0) - 1), 0).r; }
float H(vec2 p) { vec2 a = (p + halb) / 1.5; ivec2 i = ivec2(floor(a)); vec2 f = fract(a); return mix(mix(T(i), T(i + ivec2(1, 0)), f.x), mix(T(i + ivec2(0, 1)), T(i + ivec2(1, 1)), f.x), f.y); }
void vertex() {
	g = INSTANCE_CUSTOM.xy; rund = INSTANCE_CUSTOM.z; float m = INSTANCE_CUSTOM.w; o = VERTEX.xz * (g + vec2(m));
	vec3 w = (MODEL_MATRIX * vec4(o.x, 0.0, o.y, 1.0)).xyz; w.y = H(w.xz) + 0.03; vec4 v = VIEW_MATRIX * vec4(w, 1.0); fern = length(v.xyz);
	v.xyz *= 1.0 - 0.05 / max(fern, 1.0) - 0.002; POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	vec2 q = abs(o) - g; float d = rund > 0.5 ? length(o) - g.x : length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	float r = 0.22 + 0.10 * min(g.x + g.y, 4.0); float a = exp(-max(d, 0.0) / r) - exp(-0.95 / r) * smoothstep(0.0, 0.95, d);
	ALBEDO = ton; ALPHA = clamp(a, 0.0, 1.0) * kraft * smoothstep(weit, weit * 0.6, fern) * smoothstep(0.0, -0.10, max(q.x, q.y) - 0.95);
}
