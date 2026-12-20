shader_type spatial;
render_mode cull_disabled;
// Sefer haritası denizi: kıyıya uzaklık dokusundan yumuşak sığlık, ince köpük ve kıyıya vuran dalga çizgileri

uniform sampler2D coast_tex : filter_linear, repeat_disable;   // 0.5 kıyı, <0.5 deniz (±0.5 derece)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size = vec2(560.0, 280.0);
uniform vec3 sand_water : source_color = vec3(0.36, 0.6, 0.58);
uniform vec3 shallow : source_color = vec3(0.16, 0.42, 0.52);
uniform vec3 deep : source_color = vec3(0.05, 0.17, 0.3);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (wpos.xz + map_size * 0.5) / map_size;
	float sd = texture(coast_tex, uv).r - 0.5;       // derece, denizde negatif
	float d = max(-sd, 0.0);
	float n = texture(noise_tex, wpos.xz * 0.05 + vec2(TIME * 0.005, TIME * 0.003)).r;
	float n2 = texture(noise_tex, wpos.xz * 0.17 - vec2(TIME * 0.012, 0.0)).r;
	float dd = d + (n - 0.5) * 0.04;
	vec3 col = mix(sand_water, shallow, smoothstep(0.0, 0.06, dd));
	col = mix(col, deep, smoothstep(0.05, 0.45, dd));
	// kıyı köpüğü: ince çizgi + kıyıya gelen dalgalar
	float shore = 1.0 - smoothstep(0.0, 0.008, d);
	float waves = smoothstep(0.85, 1.0, sin(d * 520.0 - TIME * 1.6 + n * 6.0)) * (1.0 - smoothstep(0.005, 0.035, d));
	float foam = clamp(shore * (0.6 + 0.4 * n2) + waves * 0.45 * n2, 0.0, 1.0);
	col = mix(col, vec3(0.9, 0.94, 0.92), foam * 0.75);
	// açıkta hafif renk dalgalanması (lekesiz)
	col *= 0.94 + 0.12 * n;
	ALBEDO = col;
	ROUGHNESS = 0.6;
	SPECULAR = 0.25;
}
