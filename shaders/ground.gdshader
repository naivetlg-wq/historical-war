// Savaş alanı zemini: ortada çamurlu toprak yol (tekerlek izleriyle),
// kenarlarda kuru çimen. Dünya koordinatına göre doku -> parçalar arası dikiş yok.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_color : source_color = vec3(0.36, 0.36, 0.2);
uniform vec3 grass_color2 : source_color = vec3(0.45, 0.4, 0.24);
uniform vec3 dirt_color : source_color = vec3(0.36, 0.28, 0.2);
uniform vec3 mud_color : source_color = vec3(0.2, 0.15, 0.11);
uniform float road_half_width = 5.2;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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

	vec3 grass = mix(grass_color, grass_color2, smoothstep(0.3, 0.7, n2));
	grass = mix(grass, dirt_color * 0.9, smoothstep(0.62, 0.8, n3) * 0.6);
	grass *= 0.85 + 0.3 * n4;

	float rut = smoothstep(0.42, 0.0, abs(abs(wpos.x + wander) - 1.7 + (n2 - 0.5) * 0.5));
	float puddle = smoothstep(0.66, 0.74, n3) * road;
	vec3 dirt = mix(dirt_color, mud_color, clamp(rut * 0.85 + (n2 - 0.45) * 0.8, 0.0, 1.0));
	dirt *= 0.88 + 0.24 * n4;
	dirt = mix(dirt, mud_color * 0.6, puddle);

	ALBEDO = mix(grass, dirt, road);
	ROUGHNESS = mix(0.96, mix(0.88 - rut * 0.25, 0.25, puddle), road);
	SPECULAR = mix(0.3, 0.5, puddle);
	NORMAL_MAP = texture(detail_normal, uv * 0.18).rgb;
	NORMAL_MAP_DEPTH = mix(0.35, 0.6, road) * (1.0 - puddle);
}
