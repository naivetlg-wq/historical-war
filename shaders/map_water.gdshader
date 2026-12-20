shader_type spatial;
render_mode cull_disabled;
// Sefer haritası denizi: kıyıda turkuaz, açıkta lacivert, kıyı köpüğü

uniform sampler2D height_tex : filter_linear, repeat_disable;   // R: yükseklik (deniz negatif)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size = vec2(560.0, 280.0);
uniform vec3 shallow : source_color = vec3(0.24, 0.62, 0.66);
uniform vec3 deep : source_color = vec3(0.06, 0.2, 0.36);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (wpos.xz + map_size * 0.5) / map_size;
	float h = texture(height_tex, uv).r;
	float depth = clamp(-h, 0.0, 3.0);
	float n = texture(noise_tex, wpos.xz * 0.06 + vec2(TIME * 0.006, TIME * 0.004)).r;
	float n2 = texture(noise_tex, wpos.xz * 0.15 - vec2(TIME * 0.01, 0.0)).r;
	vec3 col = mix(shallow, deep, smoothstep(0.1, 1.6, depth + (n - 0.5) * 0.3));
	float foam = (1.0 - smoothstep(0.02, 0.22, depth)) * smoothstep(0.35, 0.7, n2 + 0.2);
	col = mix(col, vec3(0.92, 0.95, 0.94), foam * 0.8);
	ALBEDO = col;
	ROUGHNESS = 0.55;
	SPECULAR = 0.2;
}
