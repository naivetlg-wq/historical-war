class_name Rider
extends Node3D
## Atlı savaşçı: at + binici, kumda sürülür. Toz bulutu ve nal izleri bırakır.
## Girdi: steer_dir (dünya XZ yönü, uzunluk 0..1 = hız isteği).

signal hoof_step(pos: Vector3, speed: float)
signal hurt(amount: float)
signal died

## Savaş: kahramanın canı, kılıç ve atlı çarpma
var hp := 220.0
var max_hp := 220.0
var dead := false
var _atk_cd := 0.0
var battle: Node
var alive: bool:
	get: return not dead

const MAX_SPEED := 13.0
var world: World
var horse: Horse
var body: Humanoid
var heading := PI          # -Z'ye bakarken 0 değil: yaw (rotation.y)
var speed := 0.0
var steer_dir := Vector2.ZERO
var auto_path := false     # menüde kendi kendine sahil boyunca gider
var _auto_t := 0.0
var _dust: GPUParticles3D
var dust_scale := 1.0
var _splash: GPUParticles3D
var _tracks: MultiMeshInstance3D
var _track_i := 0
var _placed := 0
var _step_acc := 0.0
var _foot := 0
var _pitch := 0.0
var _roll := 0.0
var _turn_rate := 0.0
const TRACKS := 2400


func setup(w: World, outfit: String = "turk_medieval") -> void:
	world = w
	var rng := RandomNumberGenerator.new()
	rng.seed = 1071
	body = Humanoid.new()
	add_child(body)
	body.build(outfit, rng, "saber")
	horse = Horse.new()
	add_child(horse)
	var hc: Array = body.style.get("horse", [Color(0.35, 0.22, 0.12)])
	horse.build(hc[0], Color(0.55, 0.12, 0.08), false)
	body.mounted = true
	body.position = Vector3(0, 0.72, 0.05)
	_make_dust()
	_make_tracks()


func place(p: Vector3, yaw: float) -> void:
	heading = yaw
	position = Vector3(p.x, world.height_at(p.x, p.z), p.z)
	rotation.y = heading


# ------------------------------------------------------------------ efektler
static func _soft_tex() -> ImageTexture:
	# hacimli toz topağı: yükseklikten sahte normal, güneş üst-soldan, alt-sağ gölgeli
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := FastNoiseLite.new(); fn.frequency = 0.045; fn.fractal_octaves = 4
	var hgt := PackedFloat32Array(); hgt.resize(n * n)
	for y in n:
		for x in n:
			var d := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length() / (n / 2.0)
			var base: float = clamp(1.0 - d * d, 0.0, 1.0)
			hgt[y * n + x] = base * (0.55 + 0.45 * (fn.get_noise_2d(x, y) * 0.5 + 0.5))
	var L := Vector3(-0.55, -0.6, 0.6).normalized()
	for y in n:
		for x in n:
			var h := hgt[y * n + x]
			var hx := hgt[y * n + min(x + 1, n - 1)] - hgt[y * n + max(x - 1, 0)]
			var hy := hgt[min(y + 1, n - 1) * n + x] - hgt[max(y - 1, 0) * n + x]
			var nrm := Vector3(-hx * 6.0, -hy * 6.0, 1.0).normalized()
			var sh: float = clamp(0.62 + 0.5 * nrm.dot(L), 0.35, 1.1)
			var a: float = smoothstep(0.12, 0.5, h)
			img.set_pixel(x, y, Color(min(sh * 1.02, 1.0), min(sh, 1.0), min(sh * 0.96, 1.0), a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_particles(col: Color, amount: int, life: float, size_a: float, size_b: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.6, 1)
	pm.spread = 75.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 3.2
	pm.gravity = Vector3(0.4, 0.25, 0.1)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.2
	pm.turbulence_noise_scale = 3.0
	pm.damping_min = 0.8
	pm.damping_max = 1.6
	pm.scale_min = size_a
	pm.scale_max = size_a * 1.4
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.3)); sc.add_point(Vector2(0.35, 0.85)); sc.add_point(Vector2(1, 1.0))
	var sct := CurveTexture.new(); sct.curve = sc
	pm.scale_curve = sct
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	g.colors = PackedColorArray([Color(col, 0.0), Color(col, 0.7), Color(col, 0.38), Color(col, 0.0)])
	var gt := GradientTexture1D.new(); gt.gradient = g
	pm.color_ramp = gt
	pm.angle_min = -180; pm.angle_max = 180
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.7, 0.15, 1.0)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size_b
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_tex()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 40, 120))
	return p


func _make_dust() -> void:
	var q: int = int(GameState.settings.quality)
	_dust = _make_particles(Color(0.8, 0.6, 0.38), [60, 100, 150][q], 2.3, 2.0, 4.0)
	add_child(_dust)
	_dust.position = Vector3(0, 0.4, 0.8)
	_splash = _make_particles(Color(0.97, 0.98, 0.97), 90, 0.9, 0.6, 1.2)
	var spm: ParticleProcessMaterial = _splash.process_material
	spm.direction = Vector3(0, 1, 0.3); spm.initial_velocity_min = 2.0; spm.initial_velocity_max = 4.0
	spm.gravity = Vector3(0, -9.0, 0)
	add_child(_splash)
	_splash.position = Vector3(0, 0.2, 0)


func _make_tracks() -> void:
	# kumda kalan nal izleri (dünyaya sabit, halka tampon)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.38, 0.62)
	q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	mm.instance_count = TRACKS
	mm.visible_instance_count = 0
	_tracks = MultiMeshInstance3D.new()
	_tracks.multimesh = mm
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2((x - 15.5) / 14.0, (y - 15.5) / 16.0).length()
			var a: float = clamp(1.0 - d, 0.0, 1.0)
			var rim: float = clamp(1.0 - absf(d - 0.85) * 6.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.42, 0.3, 0.18, clamp(a * 1.6, 0.0, 0.85)) if d < 0.8 else Color(0.95, 0.88, 0.75, rim * 0.18))
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tracks.material_override = m
	_tracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tracks.top_level = true
	_tracks.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
	add_child(_tracks)


func _print(at: Vector3) -> void:
	var mm := _tracks.multimesh
	var n := world.normal_at(at.x, at.z)
	var b := Basis(Vector3.UP, heading)
	var up := n
	var x := b.x.slide(up).normalized()
	var z := x.cross(up).normalized()
	mm.set_instance_transform(_track_i, Transform3D(Basis(x, up, z), Vector3(at.x, world.height_at(at.x, at.z) + 0.03, at.z)))
	_track_i = (_track_i + 1) % TRACKS
	_placed = min(_placed + 1, TRACKS)
	mm.visible_instance_count = _placed


# ------------------------------------------------------------------ savaş
func is_cavalry() -> bool:
	return true


var _iframe := 0.0
var speed_mul := 1.0
var block := 0.0

func take_hit(dmg: float, _from: Vector3) -> void:
	if dead or _iframe > 0.0:
		return
	_iframe = 0.4
	if randf() < block:
		Sfx.play("shield_hit", -6.0)
		return
	hp -= dmg * 0.75      # pul zırh
	body.flinch(1.0 if randf() < 0.5 else -1.0)
	hurt.emit(dmg)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		speed = 0.0
		horse.die(1.0)
		body.die(true, 0.0)
		_dust.emitting = false
		died.emit()


## Kılıç savurur; önündeki düşmanlara vurur
func swing() -> void:
	if dead or _atk_cd > 0.0:
		return
	_atk_cd = 0.55
	body.play_attack()
	if battle:
		battle.hero_swing(self)


func _process(delta: float) -> void:
	_atk_cd -= delta
	_iframe -= delta


# ------------------------------------------------------------------ sürüş
func _physics_process(delta: float) -> void:
	if world == null or dead:
		return
	var want := steer_dir
	if auto_path:
		_auto_t += delta
		var target := Vector3(cos(_auto_t * 0.05) * 140.0, 0, -60.0 + sin(_auto_t * 0.1) * 12.0)
		var to := Vector2(target.x - position.x, target.z - position.z)
		want = to.normalized() * 0.62
	var mag: float = clamp(want.length(), 0.0, 1.0)
	var target_speed: float = mag * MAX_SPEED * speed_mul
	var depth := -world.height_at(position.x, position.z)
	if depth > 0.15:
		target_speed *= clamp(1.0 - depth * 0.45, 0.25, 1.0)
	speed = move_toward(speed, target_speed, delta * (5.0 if target_speed > speed else 7.0))
	if mag > 0.08:
		var want_yaw := atan2(-want.x, -want.y)
		var diff := wrapf(want_yaw - heading, -PI, PI)
		var rate: float = lerp(2.6, 1.5, clamp(speed / MAX_SPEED, 0.0, 1.0))
		_turn_rate = lerp(_turn_rate, clamp(diff * 3.0, -rate, rate), delta * 6.0)
		heading += _turn_rate * delta
	else:
		_turn_rate = lerp(_turn_rate, 0.0, delta * 6.0)
	var fwd := Vector3(-sin(heading), 0, -cos(heading))
	var np := position + fwd * speed * delta
	# derin suya ve dünya kenarına girme
	var lim := World.SIZE * 0.46
	np.x = clamp(np.x, -lim, lim)
	np.z = clamp(np.z, -lim, lim)
	if world.height_at(np.x, np.z) < -1.3:
		np = position
		speed *= 0.5
	np.y = world.height_at(np.x, np.z)
	position = np
	# eğime uy
	var hf := world.height_at(np.x + fwd.x * 1.2, np.z + fwd.z * 1.2)
	var hb := world.height_at(np.x - fwd.x * 1.2, np.z - fwd.z * 1.2)
	_pitch = lerp(_pitch, atan2(hf - hb, 2.4), delta * 6.0)
	_roll = lerp(_roll, -_turn_rate * speed * 0.02, delta * 4.0)
	rotation = Vector3(_pitch, heading, _roll)
	# animasyon
	horse.set_run_speed(speed)
	body.set_run_speed(0.0)
	body.position = Vector3(0, 0.72, 0.05) + horse.saddle_offset()
	body.rotation = Vector3(horse.saddle_pitch(), 0, _roll * 0.5)
	# toz, su, iz
	var in_water := depth > 0.05
	_dust.emitting = speed > 3.0 and not in_water
	_dust.amount_ratio = clamp((speed - 2.0) / 9.0, 0.15, 1.0) * dust_scale
	_splash.emitting = speed > 1.5 and in_water and depth < 1.2
	_step_acc += speed * delta
	if _step_acc > 0.55 and not in_water:
		_step_acc = 0.0
		var side := Vector3(fwd.z, 0, -fwd.x) * (0.25 if _foot % 2 == 0 else -0.25)
		_print(position + side)
		_foot += 1
		hoof_step.emit(position, speed)
	if world:
		world.set_player_pos(position)
