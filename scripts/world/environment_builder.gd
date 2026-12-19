class_name EnvironmentBuilder
extends RefCounted
## Gökyüzü, güneş ışığı, sis, parlama (glow) ve renk ayarları.
## Dönemin "era" verisindeki renklere göre sinematik bir atmosfer kurar.


const HDRI_BY_BIOME := {
	"Bozkır": "syferfontein_1d_clear_puresky", "Yayla": "kloofendal_48d_partly_cloudy_puresky",
	"Irmak vadisi": "kloofendal_48d_partly_cloudy_puresky", "Kurak tepeler": "syferfontein_1d_clear_puresky",
	"Çöl": "syferfontein_1d_clear_puresky", "Dağ geçidi": "kloofendal_overcast_puresky",
	"Yeşil ova": "kloofendal_48d_partly_cloudy_puresky", "Sonbahar ovası": "kloofendal_overcast_puresky",
}


static func _hdri_for(era: Dictionary) -> String:
	if str(era.get("civ", "turks")) != "turks" or not bool(GameState.settings.get("photo_sky", true)):
		return ""
	var b: Dictionary = era.get("biome_data", {})
	var id: String = HDRI_BY_BIOME.get(str(b.get("name", "")), "kloofendal_48d_partly_cloudy_puresky")
	return "res://assets/textures/sky/%s_1k.hdr" % id


static func build(parent: Node, era: Dictionary) -> DirectionalLight3D:
	var q := GameState.quality_profile()

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = era.get("sky_top", Color(0.22, 0.25, 0.32))
	sky_mat.sky_horizon_color = era.get("sky_horizon", Color(0.78, 0.55, 0.38))
	sky_mat.ground_horizon_color = era.get("ground_horizon", Color(0.32, 0.27, 0.22))
	sky_mat.ground_bottom_color = Color(0.12, 0.1, 0.08)
	sky_mat.sky_curve = 0.12
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.1
	var sky := Sky.new()
	sky.sky_material = sky_mat
	# Türk haritaları: gerçek gökyüzü fotoğrafı (Poly Haven HDRI, CC0)
	var hdri := _hdri_for(era)
	if hdri != "" and ResourceLoader.exists(hdri):
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = load(hdri)
		pano.energy_multiplier = float(era.get("sky_energy", 0.55))
		sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_64

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if hdri != "" else Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	# Sis: savaş alanının tozu ve barut dumanı
	env.fog_enabled = true
	env.fog_light_color = era.get("fog_color", Color(0.58, 0.47, 0.38))
	env.fog_light_energy = 1.0
	env.fog_density = float(era.get("fog_density", 0.011))
	env.fog_sky_affect = 0.35
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.4
	# Parlama
	env.glow_enabled = int(q.level) > 0
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Renk düzeltme: hafif soluk, sıcak, sinematik
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.85

	if hdri != "":
		# Into the Dead tarzı: sıcak, tozlu gün batımı havası; yoğun sis ufku yutar
		env.fog_light_color = Color(0.84, 0.56, 0.32).lerp(era.get("fog_color", Color(0.6, 0.5, 0.4)), 0.25)
		env.fog_density = max(float(era.get("fog_density", 0.011)), 0.02)
		env.fog_sky_affect = 0.72
		env.fog_sun_scatter = 0.6
		env.fog_aerial_perspective = 0.65
		env.adjustment_contrast = 1.14
		env.adjustment_saturation = 0.9
		env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = era.get("sun_color", Color(1.0, 0.66, 0.42))
	sun.light_energy = float(era.get("sun_energy", 1.35))
	var ang: Vector3 = era.get("sun_angle", Vector3(-14, -35, 0))
	if hdri != "":
		sun.light_color = Color(1.0, 0.64, 0.38).lerp(sun.light_color, 0.3)
		ang.x = clamp(ang.x, -18.0, -10.0)        # alçak güneş: uzun gölgeler, kontra ışık
	sun.rotation_degrees = ang
	sun.shadow_enabled = bool(q.shadows)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55.0 if int(q.level) < 2 else 80.0
	sun.shadow_blur = 1.5
	sun.light_angular_distance = 1.0
	parent.add_child(sun)
	return sun
