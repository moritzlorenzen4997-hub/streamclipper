shader_type spatial;
render_mode unshaded, shadows_disabled;
// Leuchtendes Wasser am Grund der Abgründe
uniform vec3 farbe = vec3(0.2, 0.9, 0.9); uniform sampler2D normale : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec2 a = texture(normale, wp.xz * 0.035 + TIME * vec2(0.008, 0.013)).xy + texture(normale, wp.xz * 0.061 - TIME * vec2(0.012, 0.006)).xy - 1.0; float k = 1.0 - abs(a.x + a.y) * 1.4; ALBEDO = farbe * (0.16 + 0.70 * pow(clamp(k, 0.0, 1.0), 7.0)); }
