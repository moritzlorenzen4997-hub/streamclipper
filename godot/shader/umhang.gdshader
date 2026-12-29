shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D bild : source_color, filter_linear_mipmap; uniform vec3 zug = vec3(0.0); uniform float schwung = 0.2; uniform vec4 farbe : source_color = vec4(1.0, 1.0, 1.0, 0.0);
void vertex() { float h = smoothstep(1.32, 0.25, VERTEX.y); float t = TIME; float k = h * h; vec3 v = zug * k; float a = VERTEX.x * 5.0; v.z -= (0.5 + 0.5 * sin(t * 5.0 + a + VERTEX.y * 5.0)) * k * schwung * 0.35; v.x += sin(t * 3.7 + VERTEX.y * 6.0 + a) * k * schwung * 0.16; v.y += length(zug.xz) * k * 0.32; VERTEX += v; }
void fragment() { vec4 c = texture(bild, UV); float l = dot(c.rgb, vec3(0.3, 0.55, 0.15)); c.rgb = mix(c.rgb, farbe.rgb * (l * 2.6 + 0.05), farbe.a); ALBEDO = c.rgb * COLOR.rgb * (FRONT_FACING ? 1.0 : 0.55); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5; ROUGHNESS = 1.0; if (!FRONT_FACING) NORMAL = -NORMAL; }
