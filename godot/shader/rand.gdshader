shader_type canvas_item;
render_mode unshaded;
// Randabdunklung mit leichter Tönung der Schatten; liest das Bild nicht und kostet deshalb fast nichts
uniform float staerke = 0.4; uniform vec3 ton : source_color = vec3(0.02, 0.015, 0.03);
void fragment() { vec2 q = (UV - 0.5) * vec2(1.0, 0.86); float d = smoothstep(0.26, 0.78, length(q)); COLOR = vec4(ton, d * staerke); }
