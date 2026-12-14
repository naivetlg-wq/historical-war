// Rüzgârda sallanan çimen öbekleri (MultiMesh ile çizilir -> tek çizim çağrısı).
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform vec3 base_color : source_color = vec3(0.2, 0.22, 0.1);
uniform vec3 tip_color : source_color = vec3(0.55, 0.5, 0.28);
uniform float wind_strength = 0.12;

varying float h;

void vertex() {
	h = UV.y;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(TIME * 1.7 + wp.x * 0.35 + wp.z * 0.25) + 0.5 * sin(TIME * 3.1 + wp.z * 0.9);
	VERTEX.x += w * wind_strength * h * h;
	VERTEX.z += w * wind_strength * 0.5 * h * h;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 c = mix(base_color, tip_color, h) * COLOR.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.95;
	BACKLIGHT = vec3(0.25, 0.22, 0.1);
}
