shader_type spatial;
render_mode ambient_light_disabled, diffuse_lambert_wrap;
// Kleine Bauteile in den Riesenhöhlen: COLOR = Farbe, Licht des Ortes als Wert je Knoten
instance uniform vec3 li = vec3(0.4);
varying vec3 wn;
void vertex() { wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() { ALBEDO = COLOR.rgb; EMISSION = COLOR.rgb * li * (0.62 + 0.30 * wn.y + 0.16 * wn.x); ROUGHNESS = 0.7; SPECULAR = 0.35; }
