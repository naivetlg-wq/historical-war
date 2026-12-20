class_name Portrait
extends SubViewportContainer
## Konuşma ekranında karşındaki kişi: kendi kıyafetiyle, ışıklı küçük bir sahnede (Mount & Blade gibi).

var vp: SubViewport
var body: Humanoid
var _t := 0.0


func build(outfit: String, weapon: String, seed_: int, tint: Color, size_px := Vector2i(400, 520)) -> void:
	stretch = true
	custom_minimum_size = Vector2(size_px)
	vp = SubViewport.new()
	vp.size = size_px
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = tint.darkened(0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.5, 0.45)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-30), deg_to_rad(35), 0)
	key.light_energy = 1.4
	key.light_color = Color(1.0, 0.9, 0.78)
	vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.2, 2.0, -1.4)
	rim.light_color = tint.lightened(0.3)
	rim.light_energy = 2.2
	rim.omni_range = 5.0
	vp.add_child(rim)
	# arkada sancak rengi perde
	var back := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(6, 5)
	back.mesh = q
	var bm := StandardMaterial3D.new()
	bm.albedo_color = tint.darkened(0.55)
	bm.roughness = 1.0
	back.material_override = bm
	back.position = Vector3(0, 1.5, -1.6)
	vp.add_child(back)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	body = Humanoid.new()
	vp.add_child(body)
	body.build(outfit, rng, weapon if weapon != "" else "sword")
	if weapon == "" and body.weapon_node:
		body.weapon_node.visible = false
	body.rotation.y = PI + 0.25
	var cam := Camera3D.new()
	cam.fov = 26.0
	var cp := Vector3(0.1, 1.5, 2.6)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 1.32, 0) - cp, Vector3.UP), cp)
	vp.add_child(cam)


func _process(delta: float) -> void:
	_t += delta
	if body:
		# nefes alır gibi hafif kıpırdar
		body.rotation.y = PI + 0.25 + sin(_t * 0.6) * 0.05
