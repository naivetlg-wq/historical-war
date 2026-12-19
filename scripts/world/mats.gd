class_name Mats
extends RefCounted
## Paylaşılan malzeme (material) kütüphanesi. Aynı renkteki malzemeler bir kez
## oluşturulur ve yeniden kullanılır; bu mobilde çizim maliyetini düşürür.

static var _cache: Dictionary = {}
static var _detail_tex: NoiseTexture2D
static var _rough_tex: NoiseTexture2D


static func detail_texture() -> Texture2D:
	if _detail_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.035
		n.fractal_octaves = 4
		_detail_tex = NoiseTexture2D.new()
		_detail_tex.width = 256
		_detail_tex.height = 256
		_detail_tex.seamless = true
		_detail_tex.noise = n
		var g := Gradient.new()
		g.set_color(0, Color(0.62, 0.62, 0.62))
		g.set_color(1, Color(1.0, 1.0, 1.0))
		_detail_tex.color_ramp = g
	return _detail_tex


static func _key(parts: Array) -> String:
	return str(parts)


static func _base(color: Color, rough: float, metal: float, tex_scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.albedo_texture = detail_texture()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * tex_scale
	return m


static func cloth(color: Color) -> StandardMaterial3D:
	var k := _key(["cloth", color])
	if not _cache.has(k):
		var m := _base(color, 0.93, 0.0, 6.0)
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
		_cache[k] = m
	return _cache[k]


static func leather(color: Color) -> StandardMaterial3D:
	var k := _key(["leather", color])
	if not _cache.has(k):
		_cache[k] = _base(color, 0.7, 0.0, 4.0)
	return _cache[k]


static func metal(color: Color, rough: float = 0.38) -> StandardMaterial3D:
	var k := _key(["metal", color, rough])
	if not _cache.has(k):
		var m := _base(color, rough, 0.85, 3.0)
		_cache[k] = m
	return _cache[k]


static func wood(color: Color) -> StandardMaterial3D:
	var k := _key(["wood", color])
	if not _cache.has(k):
		_cache[k] = _base(color, 0.78, 0.0, 9.0)
	return _cache[k]


static func skin(color: Color) -> StandardMaterial3D:
	var k := _key(["skin", color])
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.62
		m.rim_enabled = true
		m.rim = 0.25
		m.rim_tint = 0.6
		_cache[k] = m
	return _cache[k]


static func plain(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var k := _key(["plain", color, rough])
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		_cache[k] = m
	return _cache[k]


static func emissive(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var k := _key(["emit", color, energy])
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cache[k] = m
	return _cache[k]
