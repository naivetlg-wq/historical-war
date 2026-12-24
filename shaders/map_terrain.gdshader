shader_type spatial;
// Sefer haritası arazisi: uydu renginden stilize zemin, devlet renkleri ve sınır çizgileri, mevsimle kar

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D region_tex : filter_nearest, repeat_disable;     // R: en yakın şehir bölgesi, G: ikinci en yakın
uniform sampler2D edge_tex : filter_linear, repeat_disable;        // iki bölge arasındaki sınıra uzaklık
uniform sampler2D palette_tex : filter_nearest, repeat_disable;    // bölge -> devlet rengi (a: sahipli mi)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D coast_tex : filter_linear, repeat_disable;       // kıyı çizgisi (kademesiz kesim)
uniform vec2 map_size = vec2(560.0, 280.0);
uniform float snow = 0.0;          // 0 yaz ... 1 kış
uniform float tint_amount = 0.32;
uniform vec2 region_px = vec2(1920.0, 960.0);

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 pal(float r) {
	return texture(palette_tex, vec2((r + 0.5) / 512.0, 0.5));
}

void fragment() {
	vec2 uv = (wpos.xz + map_size * 0.5) / map_size;
	float sd = texture(coast_tex, uv).r - 0.5;
	if (sd < 0.0) {
		discard;     // kıyıyı ızgara yerine düzgün çizgiden kes
	}
	vec3 col = texture(albedo_tex, uv).rgb;
	// kıyı şeridi: ıslak kum
	col = mix(col, vec3(0.78, 0.7, 0.55), (1.0 - smoothstep(0.004, 0.03, sd)) * 0.55);
	col = mix(col, col * 0.75, 1.0 - smoothstep(0.0, 0.006, sd));
	// boya dokusu: hafif lekeler
	float n = texture(noise_tex, wpos.xz * 0.045).r;
	float n2 = texture(noise_tex, wpos.xz * 0.21).r;
	col *= 0.9 + 0.18 * n + 0.08 * (n2 - 0.5);
	// eğim: yamaçlar daha koyu ve taşlı
	float slope = 1.0 - clamp(wnorm.y, 0.0, 1.0);
	col = mix(col, col * vec3(0.78, 0.72, 0.66), smoothstep(0.25, 0.7, slope));
	// kar: yükseklik ve enleme göre (kuzey daha erken karlanır)
	float north = 1.0 - uv.y;
	float line = mix(7.0, 3.3, snow) - north * 1.2 * snow;
	float s = smoothstep(line, line + 0.8, wpos.y + (n2 - 0.5) * 0.9) * smoothstep(0.85, 0.35, slope);
	s = max(s, snow * snow * smoothstep(0.72, 0.95, north) * 0.6 * step(0.5, wpos.y));
	col = mix(col, vec3(0.93, 0.95, 0.98), clamp(s, 0.0, 1.0));
	// devlet rengi ve sınır (sınır çizgisi önceden hesaplanmış uzaklıktan: yumuşak ve ince)
	// R: en yakın bölge (alt bayt), G: ikinci bölge (alt bayt), B: üst bitler (1: birinci, 2: ikinci)
	vec3 rt = texture(region_tex, uv).rgb * 255.0;
	float hb = floor(rt.b + 0.5);
	float id1 = floor(rt.r + 0.5) + 256.0 * mod(hb, 2.0);
	float id2 = floor(rt.g + 0.5) + 256.0 * floor(hb / 2.0);
	vec4 f = pal(id1);
	vec4 f2 = pal(id2);
	float ed = texture(edge_tex, uv).r;
	float differ = step(0.02, distance(f, f2));
	float owned = max(f.a, f2.a);
	float line_w = fwidth(ed) * 1.2 + 0.012;
	float border = differ * owned * (1.0 - smoothstep(line_w * 0.4, line_w * 1.6, ed));
	col = mix(col, mix(col, f.rgb, tint_amount), f.a);
	// belirgin sınır: iç tarafta devlet renginde şerit, ortada koyu çizgi, dışında ince açık hare
	float band = differ * f.a * (1.0 - smoothstep(0.003, 0.04, ed));
	col = mix(col, mix(col, f.rgb * 1.05, 0.62), band);
	float core = differ * owned * (1.0 - smoothstep(line_w * 0.3, line_w * 0.85, ed));
	float halo = clamp(differ * owned * (1.0 - smoothstep(line_w * 0.85, line_w * 1.9, ed)) - core, 0.0, 1.0);
	col = mix(col, vec3(0.97, 0.93, 0.8), halo * 0.4);
	col = mix(col, vec3(0.09, 0.07, 0.05), core * 0.88);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
