// Savaş alanı zemini: ortada çamurlu toprak yol (tekerlek izleriyle),
// kenarlarda çimen/toprak. Poly Haven (CC0) fotoğraf dokuları + eski renk/gürültü sistemi.
// Dünya koordinatına göre doku -> parçalar arası dikiş yok. Doku tekrarını gizlemek için iki ölçek karışır.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_color : source_color = vec3(0.36, 0.36, 0.2);
uniform vec3 grass_color2 : source_color = vec3(0.45, 0.4, 0.24);
uniform vec3 dirt_color : source_color = vec3(0.36, 0.28, 0.2);
uniform vec3 mud_color : source_color = vec3(0.2, 0.15, 0.11);
uniform float road_half_width = 5.2;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;

uniform bool use_photo = false;
uniform sampler2D side_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D side_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D side_arm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_arm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float side_scale = 0.28;     // 1 / metre başına tekrar (≈3.5 m)
uniform float road_scale = 0.33;
uniform float tint_amount = 0.3;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 rot(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

void fragment() {
	vec2 uv = wpos.xz;
	float n1 = texture(noise_tex, uv * 0.015).r;
	float n2 = texture(noise_tex, uv * 0.11).r;
	float n3 = texture(noise_tex, uv * 0.7).r;
	float n4 = texture(noise_tex, uv * 2.9).r;

	float wander = (n1 - 0.5) * 3.0;
	float edge = road_half_width + (n2 - 0.5) * 2.5;
	float road = 1.0 - smoothstep(edge - 1.8, edge + 1.2, abs(wpos.x + wander));
	float rut = smoothstep(0.42, 0.0, abs(abs(wpos.x + wander) - 1.7 + (n2 - 0.5) * 0.5));
	float puddle = smoothstep(0.66, 0.74, n3) * road;

	if (use_photo) {
		// iki ölçek + dönük örnek: tekrar eden desen görünmesin
		float mixk = smoothstep(0.35, 0.65, n1 * 0.6 + n2 * 0.4);
		vec2 su1 = uv * side_scale;
		vec2 su2 = rot(uv, 0.7) * side_scale * 0.43 + vec2(0.37, 0.11);
		vec3 sa = mix(texture(side_albedo, su1).rgb, texture(side_albedo, su2).rgb, mixk);
		vec3 sn = mix(texture(side_normal, su1).rgb, texture(side_normal, su2).rgb, mixk);
		vec3 sm = mix(texture(side_arm, su1).rgb, texture(side_arm, su2).rgb, mixk);
		vec2 ru = vec2(wpos.x + wander, wpos.z) * road_scale;
		vec3 ra = texture(road_albedo, ru).rgb;
		vec3 rn = texture(road_normal, ru).rgb;
		vec3 rm = texture(road_arm, ru).rgb;
		vec3 tint_g = mix(vec3(1.0), mix(grass_color, grass_color2, n2) * 2.6, tint_amount);
		vec3 tint_d = mix(vec3(1.0), dirt_color * 2.6, tint_amount);
		sa *= tint_g * (0.88 + 0.24 * n3);
		ra *= tint_d;
		ra = mix(ra, ra * 0.55, clamp(rut * 0.7, 0.0, 1.0));
		ra = mix(ra, mud_color * 0.55, puddle);
		ALBEDO = mix(sa, ra, road);
		ROUGHNESS = mix(sm.g, mix(rm.g - rut * 0.15, 0.2, puddle), road);
		AO = mix(sm.r, rm.r, road);
		SPECULAR = mix(0.35, 0.5, puddle);
		NORMAL_MAP = mix(sn, rn, road);
		NORMAL_MAP_DEPTH = mix(1.0, 1.1, road) * (1.0 - puddle);
	} else {
		vec3 grass = mix(grass_color, grass_color2, smoothstep(0.3, 0.7, n2));
		grass = mix(grass, dirt_color * 0.9, smoothstep(0.62, 0.8, n3) * 0.6);
		grass *= 0.85 + 0.3 * n4;
		vec3 dirt = mix(dirt_color, mud_color, clamp(rut * 0.85 + (n2 - 0.45) * 0.8, 0.0, 1.0));
		dirt *= 0.88 + 0.24 * n4;
		dirt = mix(dirt, mud_color * 0.6, puddle);
		ALBEDO = mix(grass, dirt, road);
		ROUGHNESS = mix(0.96, mix(0.88 - rut * 0.25, 0.25, puddle), road);
		SPECULAR = mix(0.3, 0.5, puddle);
		NORMAL_MAP = texture(detail_normal, uv * 0.18).rgb;
		NORMAL_MAP_DEPTH = mix(0.35, 0.6, road) * (1.0 - puddle);
	}
}
