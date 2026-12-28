shader_type canvas_item;
// Kompassband: Ausschnitt eines umlaufenden Streifens, zu den Enden hin gewölbt und dunkler
uniform sampler2D band : source_color, filter_linear_mipmap, repeat_enable; uniform float mitte = 0.0; uniform float breite = 0.43;
void fragment() { float x = UV.x * 2.0 - 1.0; vec4 c = texture(band, vec2(mitte + x * breite * 0.5, UV.y)); float s = 1.0 - x * x * 0.82; COLOR = vec4(c.rgb * s * (0.72 + 0.42 * sin(UV.y * 3.1416)), 0.90); }
