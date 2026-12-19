shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, specular_schlick_ggx;
// Sığda turkuaz, derinde lacivert; kıyıda köpük şeritleri, güneş parıltısı.
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform sampler2D wave_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.42, 0.86, 0.78);
uniform vec3 mid : source_color = vec3(0.13, 0.62, 0.66);
uniform vec3 deep : source_color = vec3(0.05, 0.27, 0.42);
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wpos.x * 0.08 + TIME * 0.9) * 0.05 + sin(wpos.z * 0.11 + TIME * 1.1) * 0.05;
}
void fragment() {
	float raw = texture(depth_tex, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	vec4 world = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX * ndc;
	world.xyz /= world.w;
	float depth = clamp(wpos.y - world.y, 0.0, 40.0);     // su yüzeyi ile taban arası dikey derinlik
	vec3 col = mix(shallow, mid, smoothstep(0.0, 2.5, depth));
	col = mix(col, deep, smoothstep(2.5, 9.0, depth));
	// dalga normalleri
	vec2 uv = wpos.xz;
	vec3 na = texture(wave_a, uv * 0.025 + vec2(TIME * 0.012, TIME * 0.008)).rgb;
	vec3 nb = texture(wave_b, uv * 0.06 - vec2(TIME * 0.02, -TIME * 0.015)).rgb;
	NORMAL_MAP = normalize(na + nb - 1.0);
	NORMAL_MAP_DEPTH = 0.7;
	// kıyı köpüğü: kıyıya koşan şeritler + sığ su kenarı
	float fn = texture(foam_noise, uv * 0.05 + vec2(TIME * 0.01)).r;
	float band = sin(depth * 4.0 - TIME * 1.6 + fn * 6.0) * 0.5 + 0.5;
	float foam = smoothstep(0.82, 0.95, band) * (1.0 - smoothstep(0.2, 1.6, depth));
	foam += (1.0 - smoothstep(0.0, 0.22, depth)) * smoothstep(0.35, 0.65, fn + 0.25);
	float fn2 = texture(foam_noise, uv * 0.18 - vec2(TIME * 0.03)).r;
	foam = clamp(foam * smoothstep(0.3, 0.6, fn2 + 0.2), 0.0, 1.0);
	ALBEDO = mix(col, vec3(0.97, 0.98, 0.96), foam);
	ROUGHNESS = mix(0.06, 0.6, foam);
	SPECULAR = 0.55;
	METALLIC = 0.0;
	ALPHA = clamp(0.38 + depth * 0.35, 0.0, 0.96);
	ALPHA = max(ALPHA, foam * 0.95);
}
