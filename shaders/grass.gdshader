shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Kuru ot öbekleri: rüzgârda salınır, at yaklaşınca yana yatar.
uniform vec3 player_pos = vec3(0.0, -100.0, 0.0);
uniform vec3 tint = vec3(1.0);
varying float tip;
void vertex() {
	tip = UV.y;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sway = sin(TIME * 1.7 + root.x * 0.25 + root.z * 0.17) * 0.12 + sin(TIME * 3.1 + root.x) * 0.03;
	vec3 off = vec3(sway, 0.0, sway * 0.5) * tip * tip;
	vec3 away = root - player_pos;
	away.y = 0.0;
	float dd = length(away);
	float push = (1.0 - smoothstep(0.5, 3.2, dd));
	off += normalize(away + vec3(0.001)) * push * 0.75 * tip;
	off.y -= push * 0.35 * tip;
	wp += off;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = clamp(COLOR.rgb * tint, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = vec3(0.35, 0.28, 0.15);
}
