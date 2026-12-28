shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// Umhang eines Mitspielers: wie umhang.gdshader, aber einfärbbar und mit Zug je Figur statt je Material
uniform sampler2D bild : source_color, filter_linear_mipmap; uniform vec3 farbe : source_color = vec3(0.3, 0.1, 0.4); instance uniform vec4 zug = vec4(0.0, 0.0, 0.0, 0.2);
void vertex() { float h = smoothstep(1.32, 0.25, VERTEX.y); float t = TIME; float k = h * h; vec3 v = zug.xyz * k; float a = VERTEX.x * 5.0; v.z -= (0.5 + 0.5 * sin(t * 5.0 + a + VERTEX.y * 5.0)) * k * zug.w * 0.35; v.x += sin(t * 3.7 + VERTEX.y * 6.0 + a) * k * zug.w * 0.16; v.y += length(zug.xz) * k * 0.32; VERTEX += v; }
void fragment() { vec4 c = texture(bild, UV); float g = dot(c.rgb, vec3(0.35, 0.5, 0.15)); ALBEDO = farbe * clamp(0.35 + g * 2.6, 0.0, 1.5) * (FRONT_FACING ? 1.0 : 0.5); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5; ROUGHNESS = 1.0; if (!FRONT_FACING) NORMAL = -NORMAL; }
