class_name Player
extends Node3D
## Oyuncu: sürekli ileri koşar, sağa-sola kayar, kafa sallanması, ayak sesleri,
## kamera sarsıntısı, can ve silahlar.
## Kamera: arkadan (üçüncü şahıs, varsayılan – askerin zırhı ve silahı görünür)
## veya birinci şahıs (eski sürüm). Atlı birliklerde asker atın üstündedir.

signal health_changed(hp: float, max_hp: float)
signal died
signal damaged(amount: float)
signal ammo_changed(current: int, magazine: int)
signal reload_changed(is_reloading: bool)
signal weapon_changed(weapon_name: String)

const LANE_HALF_WIDTH := 6.2
const EYE_HEIGHT := 1.62
const EYE_HEIGHT_MOUNTED := 2.4
var MAX_HP := 100.0
var eye_height := EYE_HEIGHT

var base_speed := 6.4
var max_speed := 10.5
var speed := 0.0
var hp := MAX_HP
var alive := true
var distance := 0.0
var steer_input := 0.0          # dokunmatik kaydırmadan gelen (metre)
var invulnerable_t := 0.0

var camera: Camera3D
var head: Node3D
var body: Humanoid           # dışarıdan görünen asker (arkadan kamerada)
var horse: Horse
var mounted := false
var third_person := false
var _cam_lag := 0.0
var _cam_rig: Node3D
var _body_lean := 0.0
var shield_wall_t := 0.0     # kalkan duvarı taktiği: hasar almaz
var speed_mult := 1.0        # sahte geri çekilmede yavaşlama
var weapons: Array[Weapon] = []
var current_weapon := 0

var _target_x := 0.0
var _bob_phase := 0.0
var _last_step := 0
var _trauma := 0.0
var _recoil_pitch := 0.0
var _roll := 0.0
var _shake_noise := FastNoiseLite.new()
var _shake_time := 0.0
var _death_t := 0.0
var _start_z := 0.0


func _ready() -> void:
	var unit := GameState.current_rank()
	MAX_HP = float(unit.get("hp", 100.0))
	hp = MAX_HP
	mounted = bool(unit.get("mounted", false))
	eye_height = EYE_HEIGHT_MOUNTED if mounted else EYE_HEIGHT
	if mounted:
		base_speed = 7.6
		max_speed = 12.0
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, eye_height, 0)
	add_child(head)
	_cam_rig = Node3D.new()
	_cam_rig.name = "CamRig"
	add_child(_cam_rig)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 74.0
	camera.near = 0.03
	camera.far = 420.0
	camera.cull_mask = 0xFFFFF & ~SpecialAttack.PIP_LAYER   # top/mancınık bataryası sadece küçük ekranda
	head.add_child(camera)
	camera.make_current()
	_build_body(unit)
	set_camera_mode(int(GameState.settings.get("camera_mode", 1)) == 0)
	_shake_noise.frequency = 2.5
	_start_z = global_position.z
	_build_ambient_particles()


## Dışarıdan görünen asker (ve atı). Birinci şahısta gizlidir.
func _build_body(unit: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1071
	body = Humanoid.new()
	body.name = "Body"
	add_child(body)
	body.build(str(unit.get("outfit", "sipahi")), rng, "sword")
	body.scale = Vector3.ONE
	body.rotation.y = 0.0
	if mounted:
		horse = Horse.new()
		horse.name = "Horse"
		add_child(horse)
		var hc: Array = body.style.get("horse", [Color(0.35, 0.22, 0.12)])
		horse.build(hc[0], Color(unit.get("sleeve", Color(0.5, 0.1, 0.08))), int(body.style.get("tier", 0)) >= 2 and str(body.style.get("torso", "")) == "plate")
		body.mounted = true
		body.position = Vector3(0, 0.72, 0.05)


## true = arkadan kamera, false = birinci şahıs
func set_camera_mode(tp: bool) -> void:
	third_person = tp
	if tp:
		camera.reparent(_cam_rig, false)
		# Arkadan ve biraz yukarıdan: askerin tamamı (bacaklar, silah, zırh) ve önündeki savaş alanı görünür
		camera.position = Vector3(0.25, 3.15, 4.4) if mounted else Vector3(0.2, 2.2, 3.25)
		camera.rotation = Vector3(deg_to_rad(-15.0 if mounted else -14.0), deg_to_rad(2.0), 0)
		camera.fov = 62.0
	else:
		camera.reparent(head, false)
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO
		camera.fov = 74.0
	body.visible = tp
	if horse:
		horse.visible = true   # birinci şahısta da atın başı ve boynu görünür
	for w in weapons:
		w.set_third_person(tp)
	var cw := get_weapon()
	if cw:
		cw.draw()


func setup_weapons(ids: Array) -> void:
	for id in ids:
		var w := Weapon.new()
		w.name = "Weapon_" + str(id)
		camera.add_child(w)
		w.setup(id, GameState.get_weapon_level(id), self)
		w.set_third_person(third_person)
		w.visible = false
		w.ammo_changed.connect(func(c, m): ammo_changed.emit(c, m))
		w.reload_changed.connect(func(r): reload_changed.emit(r))
		weapons.append(w)
	if weapons.size() > 0:
		_equip(0)


func _equip(index: int) -> void:
	for i in weapons.size():
		weapons[i].visible = i == index
	current_weapon = index
	weapons[index].draw()
	weapon_changed.emit(weapons[index].stats.name)


func switch_weapon() -> void:
	if weapons.size() < 2 or not alive:
		return
	if weapons[current_weapon].is_reloading():
		return
	AudioManager.play("weapon_switch", -4.0)
	_equip((current_weapon + 1) % weapons.size())


func get_weapon() -> Weapon:
	return weapons[current_weapon] if weapons.size() > 0 else null


# ================================================================= Döngü
func _process(delta: float) -> void:
	if not alive:
		_process_death(delta)
		return

	# Hız: ilerledikçe artar
	var target_speed: float = min(max_speed, base_speed + distance / 450.0) * speed_mult
	speed = move_toward(speed, target_speed, delta * 4.0)
	global_position.z -= speed * delta
	distance = _start_z - global_position.z

	# Sağa-sola hareket
	var axis := Input.get_axis("move_left", "move_right")
	_target_x += axis * 13.0 * delta
	_target_x += steer_input
	steer_input = 0.0
	_target_x = clamp(_target_x, -LANE_HALF_WIDTH, LANE_HALF_WIDTH)
	var prev_x := global_position.x
	global_position.x = lerp(global_position.x, _target_x, 1.0 - exp(-delta * 20.0))
	var lateral_v: float = (global_position.x - prev_x) / max(delta, 0.0001)

	# Girdi
	if Input.is_action_pressed("fire"):
		var w := get_weapon()
		if w:
			w.try_fire()
	if Input.is_action_just_pressed("reload"):
		var w2 := get_weapon()
		if w2:
			w2.start_reload()
	if Input.is_action_just_pressed("switch_weapon"):
		switch_weapon()

	invulnerable_t = max(0.0, invulnerable_t - delta)
	shield_wall_t = max(0.0, shield_wall_t - delta)
	_update_camera(delta, lateral_v)
	_update_body(delta, lateral_v)


func _update_body(delta: float, lateral_v: float) -> void:
	if body == null:
		return
	body.set_run_speed(speed * (0.0 if mounted else 0.62))
	if not mounted:
		# Adımlar ayak sesiyle aynı anda yere bassın (koşu döngüsü kamera sallanmasına bağlı)
		body.external_phase = _bob_phase + PI * 0.5
	_body_lean = lerp(_body_lean, clamp(-lateral_v * 0.02, -0.25, 0.25), 1.0 - exp(-delta * 8.0))
	if horse:
		horse.set_run_speed(speed)
		horse.rotation = Vector3(0, -_body_lean * 0.8, _body_lean * 0.3)
		body.position = Vector3(0, 0.72, 0.05) + horse.saddle_offset()
		body.rotation = Vector3(horse.saddle_pitch(), -_body_lean * 0.6, _body_lean * 0.5)
	else:
		body.rotation = Vector3(0, -_body_lean * 0.8, _body_lean * 0.4)


func _update_camera(delta: float, lateral_v: float) -> void:
	# Kafa sallanması (koşu)
	_bob_phase += delta * speed * 1.12
	var bob_y: float = -abs(sin(_bob_phase)) * 0.055 + 0.03
	var bob_x := sin(_bob_phase * 0.5) * 0.035
	# Ayak sesi her adımda (atlıda nal sesi)
	var step := int(floor(_bob_phase / PI))
	if step != _last_step:
		_last_step = step
		if mounted:
			AudioManager.play("hoof_%d" % (1 + randi() % 3), -7.0, 0.08)
		else:
			AudioManager.play("footstep_%d" % (1 + randi() % 3), -9.0, 0.1)
	if third_person:
		bob_y *= 0.35
		bob_x *= 0.3

	# Yana kayarken kamera yatması
	_roll = lerp(_roll, clamp(-lateral_v * 0.006, -0.06, 0.06), 1.0 - exp(-delta * 10.0))

	# Sarsıntı (trauma²)
	_trauma = max(0.0, _trauma - delta * 1.4)
	_shake_time += delta * 30.0
	var sh := _trauma * _trauma
	var shake := Vector3(
		_shake_noise.get_noise_2d(_shake_time, 0.0),
		_shake_noise.get_noise_2d(0.0, _shake_time),
		_shake_noise.get_noise_2d(_shake_time, _shake_time)) * sh

	_recoil_pitch = lerp(_recoil_pitch, 0.0, 1.0 - exp(-delta * 7.0))

	head.position = Vector3(bob_x, eye_height + bob_y, 0)
	head.rotation = Vector3(shake.x * 0.12 + _recoil_pitch, shake.y * 0.12 + lateral_v * -0.004, _roll + shake.z * 0.1)
	if third_person:
		# Kamera askeri yumuşakça takip eder; sarsıntı ve yana yatma daha hafif
		# Kamera yana kaçışı biraz geriden, yumuşak takip eder (sinematik his)
		_cam_lag = lerp(_cam_lag, clamp(-lateral_v * 0.035, -0.45, 0.45), 1.0 - exp(-delta * 5.0))
		_cam_rig.position = Vector3(bob_x + _cam_lag, bob_y, 0)
		_cam_rig.rotation = Vector3(shake.x * 0.08 + _recoil_pitch * 0.4, shake.y * 0.08 + lateral_v * -0.0025, _roll * 0.5 + shake.z * 0.06)

	var w := get_weapon()
	if w:
		w.bob = Vector2(bob_x * 0.35, bob_y * 0.45)
		w.sway = Vector2(clamp(-lateral_v * 0.002, -0.02, 0.02), 0.0)


func _process_death(delta: float) -> void:
	_death_t += delta
	var t: float = clamp(_death_t / 1.1, 0.0, 1.0)
	var e := ease(t, 0.4)
	if third_person:
		# Kamera geri ve yukarı çekilir, asker düşer
		_cam_rig.position = _cam_rig.position.lerp(Vector3(0, 1.6, 2.5), delta * 1.5)
		_cam_rig.rotation.x = lerp(_cam_rig.rotation.x, -0.35, delta * 1.5)
		return
	head.position.y = lerp(eye_height, 0.25, e)
	head.rotation.z = lerp(0.0, 1.25, e)
	head.rotation.x = lerp(0.0, 0.35, e)
	for w in weapons:
		w.position.y -= delta * 0.6


func add_trauma(amount: float) -> void:
	_trauma = min(1.0, _trauma + amount)


func add_recoil(amount: float) -> void:
	_recoil_pitch += 0.035 * amount


# ================================================================= Nişan yardımı
## Atışın çıktığı nokta: birinci şahısta göz, arkadan kamerada askerin omzu.
func aim_origin() -> Vector3:
	if third_person:
		return global_position + Vector3(0.15, eye_height - 0.15, -0.5)
	return camera.global_position


## Into the Dead tarzı: ekranın ortasına yakın en yakın düşmana kilitlenir.
func get_aim_direction(weapon_range: float) -> Vector3:
	var origin := aim_origin()
	var forward := -camera.global_transform.basis.z
	if third_person:
		forward = Vector3(0, -0.02, -1).normalized()
	var best: Node3D = null
	var best_score := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var to: Vector3 = e.aim_point() - origin
		var dist := to.length()
		if dist > weapon_range or dist < 0.5:
			continue
		var ang := forward.angle_to(to)
		var max_ang: float = deg_to_rad(11.0) + deg_to_rad(10.0) * clamp(1.0 - dist / 25.0, 0.0, 1.0)
		if ang > max_ang:
			continue
		var score := dist * (1.0 + ang * 3.0)
		if score < best_score:
			best_score = score
			best = e
	if best:
		return (best.aim_point() - origin).normalized()
	return forward


# ================================================================= Hasar
func take_damage(amount: float, from_pos: Vector3) -> void:
	if not alive or invulnerable_t > 0.0:
		return
	if shield_wall_t > 0.0:
		AudioManager.play("hit_armor", -2.0, 0.1)
		add_trauma(0.15)
		return
	hp = max(0.0, hp - amount)
	invulnerable_t = 0.6
	add_trauma(0.65)
	var side := signf(from_pos.x - global_position.x)
	_roll += side * 0.12
	AudioManager.play("player_hurt", 0.0, 0.05)
	health_changed.emit(hp, MAX_HP)
	damaged.emit(amount)
	if hp <= 0.0:
		alive = false
		_death_t = 0.0
		if body:
			body.die(true, side * 0.5)
		if horse:
			horse.die(side)
		died.emit()


func heal(amount: float) -> void:
	hp = min(MAX_HP, hp + amount)
	health_changed.emit(hp, MAX_HP)


# ================================================================= Atmosfer
func _build_ambient_particles() -> void:
	var q := GameState.quality_profile()
	# Havada uçuşan közler
	var embers := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.05, 0.05)
	qm.material = Effects.particle_material("spark")
	embers.mesh = qm
	embers.amount = int(90 * float(q.particles))
	embers.lifetime = 5.0
	embers.local_coords = false
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(14, 3, 18)
	embers.position = Vector3(0, 2.5, -20)
	embers.direction = Vector3(0.3, 1, 0)
	embers.spread = 60.0
	embers.initial_velocity_min = 0.2
	embers.initial_velocity_max = 0.8
	embers.gravity = Vector3(0.6, 0.15, 0)
	embers.scale_amount_min = 0.5
	embers.scale_amount_max = 1.4
	embers.color_ramp = Effects._gradient([Color(1, 0.55, 0.2, 0), Color(1, 0.5, 0.15, 1), Color(1, 0.3, 0.1, 0)], [0.0, 0.2, 1.0])
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(embers)
	# Kül / toz
	var ash := CPUParticles3D.new()
	var qa := QuadMesh.new()
	qa.size = Vector2(0.04, 0.04)
	qa.material = Effects.particle_material("default")
	ash.mesh = qa
	ash.amount = int(60 * float(q.particles))
	ash.lifetime = 6.0
	ash.local_coords = false
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(12, 4, 20)
	ash.position = Vector3(0, 3.0, -18)
	ash.direction = Vector3(1, -0.3, 0)
	ash.spread = 40.0
	ash.initial_velocity_min = 0.3
	ash.initial_velocity_max = 1.0
	ash.gravity = Vector3(0.4, -0.25, 0)
	ash.color_ramp = Effects._gradient([Color(0.6, 0.58, 0.55, 0), Color(0.6, 0.58, 0.55, 0.8), Color(0.5, 0.5, 0.5, 0)], [0.0, 0.2, 1.0])
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ash)
