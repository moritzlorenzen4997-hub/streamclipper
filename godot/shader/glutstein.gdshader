shader_type spatial;
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
void vertex() { vec3 d = normalize(VERTEX); VERTEX *= 0.75 + 0.6 * textureLod(rausch, d.xy * 0.4 + d.z * 0.23, 0.0).g; }
void fragment() { float n = texture(rausch, UV * vec2(1.6, 0.9)).r; ALBEDO = vec3(0.03, 0.02, 0.02); ROUGHNESS = 1.0; EMISSION = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.75, 0.3), smoothstep(0.55, 0.35, n)) * mix(0.7, 7.0, smoothstep(0.60, 0.42, n)); }
