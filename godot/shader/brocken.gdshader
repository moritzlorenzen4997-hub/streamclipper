shader_type spatial;
// Trümmer: jede Instanz fliegt ihre eigene Wurfbahn, INSTANCE_CUSTOM = Startgeschwindigkeit und Drall
uniform float t = 9.0; uniform float g = 13.0; uniform float glut = 0.0; uniform vec3 farbe : source_color = vec3(0.16, 0.14, 0.12);
varying float w;
void vertex() { vec3 v = INSTANCE_CUSTOM.xyz; float te = 2.0 * v.y / g; float s = min(t, te); float nach = max(0.0, t - te); float a = INSTANCE_CUSTOM.w * min(t, te * 1.15); vec3 ax = normalize(v.zxy + 0.01); vec3 p = VERTEX; p = p * cos(a) + cross(ax, p) * sin(a) + ax * dot(ax, p) * (1.0 - cos(a)); vec3 n = NORMAL; NORMAL = normalize(n * cos(a) + cross(ax, n) * sin(a) + ax * dot(ax, n) * (1.0 - cos(a))); float gr = smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(4.0, 5.5, t)); vec3 o = v * s; o.y -= 0.5 * g * s * s; o.xz += v.xz * (1.0 - exp(-nach * 5.0)) * 0.10; VERTEX = p * gr + (inverse(mat3(MODEL_MATRIX)) * o); w = glut * exp(-t * 1.1); }
void fragment() { ALBEDO = farbe; ROUGHNESS = 0.95; EMISSION = vec3(1.0, 0.28, 0.05) * w * 1.1 * smoothstep(0.2, -0.6, NORMAL.y); }
