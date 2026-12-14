class_name Enemy
extends CharacterBody3D
## Düşman asker: oyuncuya doğru koşar, yakına gelince saldırır,
## vurulunca sarsılır/yavaşlar, ölünce düşer. Kafa vuruşu ekstra hasar verir.

signal killed(enemy: Enemy, headshot: bool)

const ATTACK_RANGE := 1.7
const HIT_RANGE := 1.9
const ATTACK_DAMAGE := 34.0

var type_id := "piyade"
var data: Dictionary = {}
var hp := 70.0
var speed := 4.0
var armor := 0.0
var target: Player
var humanoid: Humanoid

var _alive := true
var _stagger := 0.0
var _attack_timer := -1.0
var _has_attacked := false
var _wobble_seed := 0.0
var _idle_time := 0.0          # bazı askerler önce bekler
var _side_drift := 0.0
var _passed := false
var _shouted := false
static var _last_shout_ms := 0
const SHOUTS := ["enemy_vorwaerts", "enemy_angriff", "enemy_kaiser", "enemy_toetet", "enemy_haltet", "enemy_los", "enemy_daister"]


## Düşman kendi dilinde (Almanca) bağırır; üst üste binmesin diye aralıklı.
func _shout(line: String) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_shout_ms < 1600:
		return
	if not ResourceLoader.exists("res://assets/audio/%s.wav" % line):
		return
	_last_shout_ms = now
	AudioManager.play_at(line, global_position + Vector3(0, 1.6, 0), 6.0, 0.08)


func setup(enemy_type: String, player: Player, rng: RandomNumberGenerator, difficulty: float) -> void:
	type_id = enemy_type
	data = EraDatabase.get_enemy_type(enemy_type)
	target = player
	hp = float(data.hp) * (1.0 + difficulty * 0.2)
	speed = float(data.speed) * rng.randf_range(0.85, 1.15) * min(1.6, 1.0 + difficulty * 0.06)
	armor = float(data.armor)
	_wobble_seed = rng.randf() * 100.0
	_side_drift = rng.randf_range(-0.6, 0.6)
	if rng.randf() < 0.25:
		_idle_time = rng.randf_range(0.5, 2.5)

	collision_layer = 2
	collision_mask = 0
	add_to_group("enemies")

	humanoid = Humanoid.new()
	humanoid.name = "Model"
	add_child(humanoid)
	humanoid.build(data.outfit, rng)
	var s := humanoid.scale.y

	# Çarpışma: 0 = gövde, 1 = kafa (kafa vuruşu tespiti için sıra önemli)
	var body_shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3 * s
	cap.height = 1.5 * s
	body_shape.shape = cap
	body_shape.position = Vector3(0, 0.8 * s, 0)
	add_child(body_shape)
	var head_shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.15 * s
	head_shape.shape = sph
	head_shape.position = Vector3(0, 1.68 * s, 0)
	add_child(head_shape)


func is_alive() -> bool:
	return _alive


## Nişan yardımının hedeflediği nokta (göğüs).
func aim_point() -> Vector3:
	return global_position + Vector3(0, 1.3 * humanoid.scale.y, 0)


func _physics_process(delta: float) -> void:
	if not _alive or target == null:
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	# Oyuncu düşmanı geçtiyse (düşman arkada kaldıysa) artık saldıramaz
	var ahead := target.global_position.z - global_position.z
	if ahead < -0.5:
		_passed = true
	if _passed:
		humanoid.set_run_speed(0.0)
		_face(to)
		return

	if _idle_time > 0.0 and dist > 25.0:
		_idle_time -= delta
		humanoid.set_run_speed(0.0)
		_face(to)
		return

	if not _shouted and dist < 30.0:
		_shouted = true
		if randf() < 0.45:
			_shout(SHOUTS[randi() % SHOUTS.size()])
	_stagger = max(0.0, _stagger - delta)
	var spd := speed * (0.25 if _stagger > 0.0 else 1.0)
	if _attack_timer >= 0.0:
		spd *= 0.3

	if not _has_attacked and dist > 0.9:
		var dir := to.normalized()
		# Uzaktayken hafif zikzak; yaklaşınca doğrudan
		var wob: float = sin(Time.get_ticks_msec() * 0.0012 + _wobble_seed) * 0.35 * clamp((dist - 8.0) / 20.0, 0.0, 1.0)
		dir = (dir + Vector3(dir.z, 0, -dir.x) * (wob + _side_drift * clamp((dist - 10.0) / 30.0, 0.0, 1.0))).normalized()
		global_position += dir * spd * delta
		_face(dir)
	else:
		spd = 0.0
	humanoid.set_run_speed(spd)

	# Saldırı
	if not _has_attacked and _attack_timer < 0.0 and ahead > 0.2 and dist < ATTACK_RANGE + target.speed * 0.12:
		_attack_timer = 0.0
		humanoid.play_attack()
		if randf() < 0.5:
			_shout("enemy_stirb")
	if _attack_timer >= 0.0:
		_attack_timer += delta
		if _attack_timer >= 0.3 and not _has_attacked:
			_has_attacked = true
			# Vuruş anında hâlâ önünde ve dibindeyse hasar verir; kaçtıysan ıskalar
			var now_ahead := target.global_position.z - global_position.z
			var now_dist := Vector2(target.global_position.x - global_position.x, now_ahead).length()
			if now_ahead > -0.3 and now_dist < HIT_RANGE:
				target.take_damage(ATTACK_DAMAGE, global_position)


func _face(dir: Vector3) -> void:
	if dir.length_squared() < 0.0001:
		return
	var yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, yaw, 0.2)


func take_hit(damage: float, hit_pos: Vector3, dir: Vector3, is_head: bool, armor_pierce: float = 0.0) -> void:
	if not _alive:
		return
	var world := get_tree().current_scene
	var dmg := damage
	if is_head:
		dmg *= 2.6
	else:
		dmg *= (1.0 - armor * (1.0 - armor_pierce))
	var metal_hit := armor > 0.2 and not is_head and randf() < (armor + 0.2) * (1.0 - armor_pierce * 0.5)
	if metal_hit or (is_head and humanoid.helmet != null and type_id == "zirhli"):
		Effects.metal_sparks(world, hit_pos, -dir)
		AudioManager.play_at("hit_armor", hit_pos, 2.0)
	else:
		Effects.blood(world, hit_pos, dir)
		AudioManager.play_at("hit_flesh", hit_pos, 4.0)
	hp -= dmg
	var local_dir := global_transform.basis.inverse() * dir
	if hp <= 0.0:
		_die(dir, is_head)
	else:
		_stagger = 0.35
		humanoid.flinch(signf(local_dir.x))


func _die(dir: Vector3, headshot: bool, slide: bool = true) -> void:
	_alive = false
	remove_from_group("enemies")
	for c in get_children():
		if c is CollisionShape3D:
			c.disabled = true
	# Mermi yönüne göre geriye ya da yana düşer
	var local_dir := global_transform.basis.inverse() * dir
	var backward := local_dir.z > -0.2
	humanoid.die(backward, clamp(local_dir.x, -1.0, 1.0))
	if headshot:
		humanoid.pop_helmet(dir + Vector3(0, 0.3, 0))
	# Darbe ile hafif geri kayma
	if slide:
		var tw := create_tween()
		tw.tween_property(self, "global_position", global_position + Vector3(dir.x, 0, dir.z).normalized() * 0.7, 0.45).set_ease(Tween.EASE_OUT)
	AudioManager.play_at("enemy_fall", global_position, 0.0)
	killed.emit(self, headshot)
	# Bir süre sonra yere gömülüp kaybolur
	var tw2 := create_tween()
	tw2.tween_interval(6.0)
	tw2.tween_property(self, "global_position:y", -0.6, 1.5)
	tw2.tween_callback(queue_free)


## Özel saldırılarla (top, patlama) anında öldürme.
func kill_by_explosion(center: Vector3) -> void:
	if not _alive:
		return
	var dir := global_position - center
	dir.y = 0.0
	if dir.length() < 0.1:
		dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	dir = dir.normalized()
	hp = 0.0
	_die(dir, false, false)
	# Patlamanın itişi: havaya savrulma
	var start := global_position
	var land := start + dir * randf_range(2.0, 4.0)
	var peak := (start + land) * 0.5 + Vector3(0, randf_range(1.0, 2.2), 0)
	var arc := func(t: float) -> void:
		if is_instance_valid(self):
			global_position = start.lerp(peak, t).lerp(peak.lerp(land, t), t)
	var tw := create_tween()
	tw.tween_method(arc, 0.0, 1.0, 0.7)
