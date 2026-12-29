shader_type spatial;
#include "res://shader/maasse.gdshaderinc"
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Wolkenmeer im Tal: gestapelte Schichten, die an den Hängen ausfransen; nur von oben zu sehen
uniform sampler2D hoehe : filter_nearest, repeat_disable; uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 hell; uniform vec3 dunkel; uniform vec3 horizont; uniform vec2 mitte; uniform float dichte = 0.0; uniform float unten = 15.0; uniform float dicke = 14.0; uniform float lagen = 5.0;
varying vec3 w; varying float k; varying float bo;
float H(vec2 p) { ivec2 q = clamp(ivec2(round((p + HALB) / ZELLE)), ivec2(0), ivec2(LETZT)); return texelFetch(hoehe, q, 0).r; }
void vertex() { k = float(INSTANCE_ID) / max(1.0, lagen - 1.0); vec2 p = VERTEX.xz + mitte; float b = texture(rausch, p / 900.0 + TIME * 0.0006).r; w = vec3(p.x, unten + dicke * k + (b - 0.5) * 9.0, p.y); VERTEX = w; bo = H(p); }
void fragment() {
	vec2 t = vec2(TIME * 0.0011, TIME * 0.0004); float n = texture(rausch, w.xz / 640.0 + t).r * 0.55 + texture(rausch, w.xz / 210.0 - t * 1.7).g * 0.30 + texture(rausch, w.xz / 62.0 + t * 3.0).b * 0.15;
	vec3 v = CAMERA_POSITION_WORLD - w; float d = length(v); float steil = abs(v.y) / d;
	float f = smoothstep(0.36 + 0.20 * k, 0.50 + 0.20 * k, n + (dichte - 0.6) * 0.42); float hang = smoothstep(-1.0, 9.0, w.y - bo + (n - 0.5) * 16.0);
	float a = f * hang * smoothstep(6.0, 22.0, v.y) * smoothstep(0.03, 0.12, steil) * smoothstep(20.0, 90.0, d) * smoothstep(1900.0, 1300.0, d);
	vec3 c = mix(dunkel, hell, clamp(0.25 + 0.55 * k + (n - 0.45) * 1.3, 0.0, 1.0)); ALBEDO = mix(c, horizont, 1.0 - exp(-d * 0.0010)); ALPHA = a * (0.86 - 0.16 * k) * min(1.0, dichte * 1.4);
}
