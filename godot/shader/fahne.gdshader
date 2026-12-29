shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Stoff an den Leinen: Farbe je Ecke, Normale aus der wirklichen Form
uniform float ruhe = 1.0; varying vec3 lo;
global uniform vec4 windf;
void vertex() { float u = UV.y * ruhe; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = TIME * (2.0 + windf.w); VERTEX += vec3(windf.x, 0.0, windf.y) * u * windf.w * (0.10 + 0.09 * sin(t + w.x * 1.3 + w.z * 1.7 + UV.x * 2.0)); lo = VERTEX; }
void fragment() { vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); if (dot(n, VIEW) < 0.0) n = -n; NORMAL = n; ALBEDO = COLOR.rgb * COLOR.rgb; ROUGHNESS = 0.95; SPECULAR = 0.15; BACKLIGHT = COLOR.rgb * 0.45; }
