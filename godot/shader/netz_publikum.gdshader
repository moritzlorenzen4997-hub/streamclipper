shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;
// Zuschauer: ein Netz, viele Kopien, jede wippt in ihrem Takt; jubel hebt alle an
uniform float jubel = 0.0;
varying vec3 f;
void vertex() { float s = float(INSTANCE_ID) * 1.7; f = COLOR.rgb; VERTEX.x += sin(TIME * 1.3 + s) * 0.04 * VERTEX.y; VERTEX.y += abs(sin(TIME * (5.0 + fract(s * 0.37) * 3.0) + s)) * 0.28 * jubel + sin(TIME * 1.1 + s) * 0.015; }
void fragment() { ALBEDO = f; ROUGHNESS = 1.0; }
