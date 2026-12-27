shader_type canvas_item;
render_mode unshaded;
// Bewegungsunschärfe aus der Kamerabewegung: Drehung verschiebt das Bild, Vorwärtsfahrt zieht es vom Fluchtpunkt weg
uniform sampler2D bild : hint_screen_texture, filter_linear, repeat_disable; uniform vec2 dreh = vec2(0.0); uniform float vor = 0.0;
void fragment() { vec2 c = SCREEN_UV - 0.5; vec2 v = dreh + c * vor * smoothstep(0.12, 0.5, length(c)); vec3 s = vec3(0.0); for (int i = 0; i < 7; i++) s += texture(bild, SCREEN_UV + v * (float(i) / 6.0 - 0.5)).rgb; COLOR = vec4(s / 7.0, 1.0); }
