shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float kraft = 0.9; varying vec3 wp;
float ha(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ra(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(ha(i), ha(i + vec2(1, 0)), f.x), mix(ha(i + vec2(0, 1)), ha(i + vec2(1, 1)), f.x), f.y); }
void vertex() { VERTEX.z += sin(VERTEX.x * 0.07 + TIME * 0.3) * 2.2; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec2 q = vec2(wp.x + wp.z, wp.y) * 0.085; float n = ra(q + vec2(TIME * 0.09, -TIME * 0.05)) * 0.55 + ra(q * 2.3 + vec2(-TIME * 0.13, TIME * 0.04)) * 0.30 + ra(q * 5.1 + TIME * 0.1) * 0.15; float o = smoothstep(1.0, 0.45, 1.0 - UV.y + (n - 0.5) * 0.7); float s = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	ALBEDO = mix(vec3(0.17, 0.13, 0.24), vec3(0.62, 0.62, 0.74), n * 0.8 + 0.12); ALPHA = clamp(o * s * kraft * smoothstep(0.12, 0.42, n + 0.18), 0.0, 1.0); }
