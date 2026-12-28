shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Blitz: weißer Kern, blauer Schein; UV2.x = Helligkeit des Astes, UV2.y = Lage auf dem Weg nach unten
uniform float kraft = 1.0; uniform float weg = 1.0;
varying vec2 a;
void vertex() { a = UV2; }
void fragment() { float x = (UV.x - 0.5) * 2.0; float r = x * x; float k = (exp(-r * 130.0) * 7.0 + exp(-r * 9.0) * 0.55) * (1.0 - smoothstep(0.7, 1.0, abs(x))); ALBEDO = mix(vec3(0.35, 0.45, 1.0), vec3(0.95, 0.97, 1.0), exp(-r * 60.0)) * k * a.x * kraft * step(a.y, weg); ALPHA = 1.0; }
