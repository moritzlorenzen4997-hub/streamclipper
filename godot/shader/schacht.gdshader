shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Lichtbündel aus einem Deckenloch
uniform vec3 farbe = vec3(1.0); uniform float kraft = 0.3;
varying float d; varying vec3 lp;
void vertex() { lp = VERTEX; d = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD); }
void fragment() { float r = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.7); float w = atan(lp.z, lp.x); float s = 0.62 + 0.22 * sin(w * 7.0 + TIME * 0.05) + 0.16 * sin(w * 17.0 - TIME * 0.08) + 0.12 * sin(w * 31.0 + 2.0); ALBEDO = farbe; ALPHA = clamp(r * s * kraft * UV.x * smoothstep(3.0, 26.0, d), 0.0, 1.0); }
