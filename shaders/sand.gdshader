shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Videodaki gibi sıcak, temiz kum: rüzgâr dalgacıkları, ıslak kıyı şeridi.
uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D variation : filter_linear_mipmap, repeat_enable;
uniform vec3 sand_light : source_color = vec3(0.95, 0.80, 0.56);
uniform vec3 sand_dark : source_color = vec3(0.86, 0.68, 0.45);
uniform vec3 wet : source_color = vec3(0.62, 0.48, 0.32);
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = wpos.xz;
	float v = texture(variation, p * 0.004).r;
	float v2 = texture(variation, p * 0.03 + 0.3).r;
	vec3 col = mix(sand_dark, sand_light, smoothstep(0.25, 0.75, v) * 0.7 + v2 * 0.3);
	// eğimli yamaçlar biraz daha koyu ve turuncu
	float slope = 1.0 - wnrm.y;
	col = mix(col, col * vec3(0.93, 0.86, 0.78), clamp(slope * 2.5, 0.0, 1.0));
	// ıslak kum: deniz seviyesine yakın
	float w = 1.0 - smoothstep(0.15, 1.1, wpos.y);
	col = mix(col, wet, w * 0.85);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.6, w);
	SPECULAR = mix(0.25, 0.38, w);
	// rüzgâr dalgacıkları (iki ölçek)
	vec3 n1 = texture(ripple_normal, p * vec2(0.09, 0.22)).rgb;
	vec3 n2 = texture(ripple_normal, p * 0.6).rgb;
	NORMAL_MAP = normalize(mix(n1, n2, 0.3));
	NORMAL_MAP_DEPTH = mix(0.55, 0.15, w);
}
