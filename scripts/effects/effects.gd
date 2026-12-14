class_name Effects
extends RefCounted
## Görsel efektler: barut dumanı, toz, kan, patlama, mermi izi, ışık çakması.
## Hepsi kendini belli bir süre sonra otomatik siler.

static var _soft_tex: ImageTexture
static var _smoke_tex: ImageTexture
static var _mat_cache: Dictionary = {}
static var particle_quality := 1.0   # Grafik ayarından gelir (0.5 – 1.0)
static var _active_lights := 0
static var _scorch_mat: StandardMaterial3D
const MAX_FLASH_LIGHTS := 3


# ---------------------------------------------------------------- Dokular
static func soft_texture() -> Texture2D:
	if _soft_tex == null:
		var s := 64
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		for y in s:
			for x in s:
				var d := Vector2(x - s * 0.5 + 0.5, y - s * 0.5 + 0.5).length() / (s * 0.5)
				var a: float = clamp(1.0 - d, 0.0, 1.0)
				a = a * a * (3.0 - 2.0 * a)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_soft_tex = ImageTexture.create_from_image(img)
	return _soft_tex


static func smoke_texture() -> Texture2D:
	if _smoke_tex == null:
		var s := 128
		var n := FastNoiseLite.new()
		n.frequency = 0.06
		n.fractal_octaves = 4
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		for y in s:
			for x in s:
				var d := Vector2(x - s * 0.5, y - s * 0.5).length() / (s * 0.5)
				var fall: float = clamp(1.0 - d, 0.0, 1.0)
				fall = fall * fall
				var nv := n.get_noise_2d(x, y) * 0.5 + 0.5
				var a: float = clamp(fall * (0.45 + nv * 0.9), 0.0, 1.0)
				var c := 0.82 + nv * 0.18
				img.set_pixel(x, y, Color(c, c, c, a))
		_smoke_tex = ImageTexture.create_from_image(img)
	return _smoke_tex


static func particle_material(kind: String) -> StandardMaterial3D:
	if _mat_cache.has(kind):
		return _mat_cache[kind]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.disable_receive_shadows = true
	m.shadow_to_opacity = false
	match kind:
		"smoke":
			m.albedo_texture = smoke_texture()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			m.roughness = 1.0
		"fire":
			m.albedo_texture = soft_texture()
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"spark":
			m.albedo_texture = soft_texture()
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_:
			m.albedo_texture = soft_texture()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_mat_cache[kind] = m
	return m


static func _gradient(cols: Array, offs: Array = []) -> Gradient:
	var g := Gradient.new()
	var pts := PackedFloat32Array()
	var cs := PackedColorArray()
	for i in cols.size():
		pts.append(offs[i] if offs.size() == cols.size() else float(i) / max(1, cols.size() - 1))
		cs.append(cols[i])
	g.offsets = pts
	g.colors = cs
	return g


static func _curve(a: float, b: float, c: float = -1.0) -> Curve:
	var cv := Curve.new()
	cv.add_point(Vector2(0, a))
	if c >= 0.0:
		cv.add_point(Vector2(0.3, b))
		cv.add_point(Vector2(1, c))
	else:
		cv.add_point(Vector2(1, b))
	return cv


static func _auto_free(node: Node, seconds: float) -> void:
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = seconds
	t.autostart = true
	t.timeout.connect(node.queue_free)
	node.add_child(t)


## Genel parçacık patlaması (tek seferlik).
static func burst(parent: Node, pos: Vector3, cfg: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * float(cfg.get("size", 0.5))
	q.material = particle_material(cfg.get("kind", "smoke"))
	p.mesh = q
	p.amount = max(2, int(float(cfg.get("amount", 12)) * particle_quality))
	p.lifetime = float(cfg.get("life", 1.0))
	p.one_shot = true
	p.explosiveness = float(cfg.get("explosive", 0.9))
	p.local_coords = false
	p.direction = cfg.get("dir", Vector3.UP)
	p.spread = float(cfg.get("spread", 45.0))
	p.initial_velocity_min = float(cfg.get("vmin", 1.0))
	p.initial_velocity_max = float(cfg.get("vmax", 3.0))
	p.gravity = cfg.get("gravity", Vector3(0, 0.4, 0))
	p.damping_min = float(cfg.get("damp", 1.0))
	p.damping_max = float(cfg.get("damp", 1.0)) * 1.5
	p.scale_amount_min = float(cfg.get("smin", 0.6))
	p.scale_amount_max = float(cfg.get("smax", 1.2))
	p.scale_amount_curve = cfg.get("scurve", _curve(0.4, 1.0))
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -30.0
	p.angular_velocity_max = 30.0
	p.color_ramp = cfg.get("colors", _gradient([Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)]))
	if cfg.has("box"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = cfg.box
	elif cfg.has("radius"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = float(cfg.radius)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	_auto_free(p, p.lifetime + 0.5)
	return p


# ---------------------------------------------------------------- Hazır efektler
static func muzzle_smoke(parent: Node, pos: Vector3, dir: Vector3, big: bool = true) -> void:
	burst(parent, pos, {
		"kind": "smoke", "amount": 16 if big else 9, "life": 2.6, "size": 0.7,
		"dir": dir, "spread": 14.0, "vmin": 2.0, "vmax": 6.5, "damp": 3.2,
		"gravity": Vector3(0.25, 0.35, 0), "smin": 0.5, "smax": 1.1,
		"scurve": _curve(0.25, 1.0, 1.9), "explosive": 0.95,
		"colors": _gradient([Color(0.95, 0.93, 0.9, 0.0), Color(0.92, 0.9, 0.87, 0.55), Color(0.8, 0.8, 0.8, 0.0)], [0.0, 0.08, 1.0]),
	})


static func dust(parent: Node, pos: Vector3, normal: Vector3 = Vector3.UP) -> void:
	burst(parent, pos, {
		"kind": "smoke", "amount": 10, "life": 1.2, "size": 0.45,
		"dir": normal, "spread": 40.0, "vmin": 1.0, "vmax": 3.0, "damp": 3.0,
		"gravity": Vector3(0, -1.0, 0), "smin": 0.5, "smax": 1.2,
		"colors": _gradient([Color(0.45, 0.36, 0.26, 0.7), Color(0.4, 0.33, 0.25, 0.0)]),
	})
	burst(parent, pos, {
		"kind": "spark", "amount": 8, "life": 0.5, "size": 0.05,
		"dir": normal, "spread": 50.0, "vmin": 2.0, "vmax": 6.0, "damp": 0.5,
		"gravity": Vector3(0, -9.8, 0),
		"colors": _gradient([Color(0.35, 0.27, 0.18, 1), Color(0.3, 0.24, 0.18, 0)]),
	})


static func blood(parent: Node, pos: Vector3, dir: Vector3) -> void:
	burst(parent, pos, {
		"kind": "smoke", "amount": 8, "life": 0.6, "size": 0.32,
		"dir": dir, "spread": 25.0, "vmin": 0.6, "vmax": 2.0, "damp": 3.0,
		"gravity": Vector3(0, -1.5, 0),
		"colors": _gradient([Color(0.45, 0.03, 0.02, 0.75), Color(0.3, 0.02, 0.02, 0.0)]),
	})
	burst(parent, pos, {
		"kind": "default", "amount": 10, "life": 0.7, "size": 0.05,
		"dir": dir, "spread": 30.0, "vmin": 2.0, "vmax": 5.0, "damp": 0.3,
		"gravity": Vector3(0, -9.8, 0),
		"colors": _gradient([Color(0.4, 0.02, 0.02, 1), Color(0.3, 0.02, 0.02, 0.8)]),
	})


static func metal_sparks(parent: Node, pos: Vector3, dir: Vector3) -> void:
	burst(parent, pos, {
		"kind": "spark", "amount": 14, "life": 0.45, "size": 0.06,
		"dir": dir, "spread": 60.0, "vmin": 3.0, "vmax": 8.0, "damp": 0.5,
		"gravity": Vector3(0, -9.8, 0),
		"colors": _gradient([Color(1.0, 0.85, 0.5, 1), Color(1.0, 0.4, 0.1, 0)]),
	})


static func flash_light(parent: Node, pos: Vector3, color: Color, energy: float, light_range: float, duration: float) -> void:
	# Aynı anda çok fazla ışık telefonda takılmaya yol açar: en fazla 3
	if _active_lights >= MAX_FLASH_LIGHTS:
		return
	_active_lights += 1
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, duration).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_active_lights = max(0, _active_lights - 1)
		l.queue_free())


static func tracer(parent: Node, from: Vector3, to: Vector3) -> void:
	var dist := from.distance_to(to)
	if dist < 0.5:
		return
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.012, 0.012, dist)
	mi.mesh = bx
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.85, 0.55, 0.55)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = (from + to) * 0.5
	mi.look_at(to, Vector3.UP if abs((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.08)
	tw.tween_callback(mi.queue_free)


static func scorch(parent: Node, pos: Vector3, radius: float) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * radius * 2.0
	mi.mesh = pm
	if _scorch_mat == null:
		_scorch_mat = StandardMaterial3D.new()
		_scorch_mat.albedo_texture = soft_texture()
		_scorch_mat.albedo_color = Color(0.05, 0.04, 0.03, 0.85)
		_scorch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_scorch_mat.roughness = 1.0
	mi.material_override = _scorch_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + Vector3(0, 0.03, 0)
	mi.rotation.y = randf() * TAU
	_auto_free(mi, 25.0)


static func explosion(parent: Node, pos: Vector3, size: float = 1.0) -> void:
	flash_light(parent, pos + Vector3(0, 2.0, 0), Color(1.0, 0.6, 0.3), 14.0, 28.0 * size, 0.6)
	# Ateş topu
	burst(parent, pos + Vector3(0, 0.8, 0), {
		"kind": "fire", "amount": 18, "life": 0.75, "size": 2.2 * size,
		"dir": Vector3.UP, "spread": 70.0, "vmin": 3.0, "vmax": 9.0, "damp": 6.0,
		"gravity": Vector3(0, 3.0, 0), "smin": 0.6, "smax": 1.4, "radius": 0.8 * size,
		"scurve": _curve(0.5, 1.0, 0.3),
		"colors": _gradient([Color(1.0, 0.95, 0.7, 1), Color(1.0, 0.55, 0.15, 0.9), Color(0.5, 0.15, 0.05, 0.0)], [0.0, 0.3, 1.0]),
	})
	# Kara duman
	burst(parent, pos + Vector3(0, 1.2, 0), {
		"kind": "smoke", "amount": 12, "life": 4.0, "size": 3.0 * size,
		"dir": Vector3.UP, "spread": 50.0, "vmin": 2.0, "vmax": 6.0, "damp": 2.2,
		"gravity": Vector3(0.6, 1.2, 0), "smin": 0.5, "smax": 1.2, "radius": 1.0 * size,
		"scurve": _curve(0.3, 1.0, 1.6), "explosive": 0.8,
		"colors": _gradient([Color(0.2, 0.17, 0.15, 0.0), Color(0.18, 0.15, 0.13, 0.85), Color(0.3, 0.28, 0.26, 0.0)], [0.0, 0.1, 1.0]),
	})
	# Toprak parçaları
	burst(parent, pos + Vector3(0, 0.3, 0), {
		"kind": "default", "amount": 16, "life": 1.4, "size": 0.14,
		"dir": Vector3.UP, "spread": 35.0, "vmin": 6.0, "vmax": 15.0, "damp": 0.2,
		"gravity": Vector3(0, -12.0, 0), "smin": 0.5, "smax": 1.6,
		"colors": _gradient([Color(0.2, 0.15, 0.1, 1), Color(0.2, 0.15, 0.1, 1)]),
	})
	# Kıvılcımlar
	burst(parent, pos + Vector3(0, 0.6, 0), {
		"kind": "spark", "amount": 12, "life": 1.0, "size": 0.08,
		"dir": Vector3.UP, "spread": 80.0, "vmin": 5.0, "vmax": 14.0, "damp": 0.6,
		"gravity": Vector3(0, -7.0, 0),
		"colors": _gradient([Color(1, 0.8, 0.4, 1), Color(1, 0.35, 0.05, 0)]),
	})
	scorch(parent, pos, 3.2 * size)
