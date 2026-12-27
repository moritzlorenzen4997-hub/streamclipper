shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, unshaded, shadows_disabled;
uniform vec3 farbe : source_color = vec3(0.45, 0.72, 1.0); uniform float staerke = 1.0; varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = TIME; VERTEX.x += sin(w.y * 5.0 + t * 2.3) * 0.03 * smoothstep(1.1, 0.0, VERTEX.y); }
void fragment() { float f = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))); float n = 0.5 + 0.5 * sin(w.y * 9.0 - TIME * 3.0 + sin(w.x * 7.0 + TIME)); ALBEDO = farbe * (0.35 + 1.9 * f * f) + vec3(0.5, 0.6, 0.7) * pow(f, 5.0); ALPHA = clamp((0.10 + 0.75 * f * f + 0.12 * n * f + max(0.0, staerke - 1.2) * 0.35) * staerke, 0.0, 1.0); }
