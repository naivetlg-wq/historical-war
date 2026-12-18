class_name Crows
extends Node3D
## Into the Dead havası: savaş alanının üstünde ağır ağır dönen kargalar (kanat çırpan siluetler).

const COUNT := 14
var _birds: Array = []      # [MeshInstance3D, merkez açısı, yarıçap, yükseklik, hız, faz]
var _t := 0.0
static var _mat: StandardMaterial3D


static func _bird_texture() -> ImageTexture:
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in 64:
		var dx := absf(x - 31.5) / 31.5
		# kanat: ortada gövde, uçlara doğru incelen hafif kavisli siluet
		var yc := 14.0 + 7.0 * dx * dx - 4.0 * dx
		var th := lerpf(5.0, 1.2, dx)
		for y in 32:
			if absf(y - yc) < th:
				img.set_pixel(x, y, Color(0.02, 0.018, 0.016, 1.0))
	for y in 12:
		for x in range(28, 36):
			if Vector2(x - 31.5, y - 13.0).length() < 3.5 or (y > 12 and absf(x - 31.5) < 1.5):
				img.set_pixel(x, y + 2, Color(0.02, 0.018, 0.016, 1.0))
	return ImageTexture.create_from_image(img)


func _ready() -> void:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mat.alpha_scissor_threshold = 0.4
		_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_mat.albedo_texture = _bird_texture()
		_mat.albedo_color = Color(0.05, 0.04, 0.035)
		_mat.disable_fog = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in COUNT:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.2, 1.1) * rng.randf_range(0.8, 1.3)
		mi.mesh = q
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_birds.append([mi, rng.randf() * TAU, rng.randf_range(10.0, 26.0), rng.randf_range(12.0, 22.0),
			rng.randf_range(0.12, 0.25) * (1.0 if rng.randf() < 0.7 else -1.0), rng.randf() * TAU])


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# sürü oyuncunun önünde, uzakta döner
	var center := cam.global_position + Vector3(-6.0, 0.0, -52.0)
	for b in _birds:
		var mi: MeshInstance3D = b[0]
		var a: float = b[1] + _t * float(b[4])
		mi.global_position = center + Vector3(cos(a) * float(b[2]), float(b[3]) + sin(_t * 0.7 + float(b[5])) * 1.5, sin(a) * float(b[2]) * 0.6)
		var flap := 0.55 + 0.45 * absf(sin(_t * 7.0 + float(b[5])))
		mi.scale = Vector3(1.0, flap, 1.0)
