shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Bodennebel: treibende Schwaden, weich an Gelände und Kamera
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 farbe = vec3(0.5); uniform float dichte = 0.0;
varying float d; varying vec2 wo; varying float blass;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; vec3 k = CAMERA_POSITION_WORLD - o; k.y = 0.0; float l = length(k); vec3 r = normalize(vec3(k.z, 0.0, -k.x)); float s = INSTANCE_CUSTOM.x; vec3 w = o + r * VERTEX.x * s + vec3(0.0, VERTEX.y * s * 0.26, 0.0); VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; wo = vec2(dot(w, r), w.y); d = l; blass = INSTANCE_CUSTOM.y * smoothstep(5.0, 16.0, l) * smoothstep(70.0, 45.0, l); }
void fragment() { vec2 q = UV * 2.0 - 1.0; float f = smoothstep(1.0, 0.15, length(q)); float n = texture(rausch, wo * vec2(0.022, 0.05) + vec2(TIME * 0.007, 0.0)).r * 0.6 + texture(rausch, wo * vec2(0.06, 0.11) - vec2(TIME * 0.011, 0.0)).g * 0.4; ALBEDO = farbe; ALPHA = f * smoothstep(0.28, 0.75, n + 0.12 * (1.0 - UV.y)) * blass * dichte; }
