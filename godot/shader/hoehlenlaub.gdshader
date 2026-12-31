shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, diffuse_lambert_wrap, specular_disabled;
// Bewuchs der Riesenhöhlen: Licht steckt in der Farbe der Instanz (Wurzel / 4)
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable; uniform vec3 ton = vec3(1.0); uniform float glut = 0.0; uniform float weit = 70.0; uniform float wind = 0.05;
varying vec3 li; varying float ho; varying float aus;
void vertex() { li = COLOR.rgb * COLOR.rgb * 4.0; vec3 o = MODEL_MATRIX[3].xyz; ho = VERTEX.y; float t = TIME * 0.8; VERTEX.xz += vec2(sin(t + o.x + VERTEX.y * 1.3), cos(t * 0.8 + o.z)) * wind * clamp(VERTEX.y, 0.0, 3.0); aus = smoothstep(weit * 0.8, weit, distance(o, CAMERA_POSITION_WORLD)); if (aus > 0.99) VERTEX = vec3(0.0); }
void fragment() { vec4 c = texture(bild, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.42; if (aus > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < aus) discard; if (!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = c.rgb * ton; EMISSION = ALBEDO * li * (0.75 + 0.35 * clamp(ho, 0.0, 1.0)) + ALBEDO * glut; ROUGHNESS = 1.0; }
