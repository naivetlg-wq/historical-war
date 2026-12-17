class_name Enemy
extends CharacterBody3D
## Düşman asker: oyuncuya doğru koşar, yakına gelince saldırır,
## vurulunca sarsılır/yavaşlar, ölünce düşer. Kafa vuruşu ekstra hasar verir.
## Okçu / arbaletçi / tüfekçi / ciritçi düşmanlar uzaktan durup atış yapar;
## oyuncu yana kaçarak atıştan kurtulabilir. Atlı düşmanlar at üstündedir.
## Düşmanlar konuşmaz (sadece oyuncunun askerleri seslendirilir).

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
var mounted := false
var horse: Horse
var ranged := ""                # "", "bow", "crossbow", "musket", "javelin"
var _shot_timer := 0.0
var _aiming := -1.0
var _shots_left := 3
var _hoof_t := 0.0
const RANGED_DAMAGE := {"bow": 14.0, "crossbow": 20.0, "musket": 22.0, "javelin": 18.0}
const RANGED_RANGE := {"bow": 34.0, "crossbow": 30.0, "musket": 32.0, "javelin": 20.0}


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
	mounted = bool(data.get("mounted", false))
	ranged = str(data.get("ranged", ""))
	_shot_timer = rng.randf_range(0.3, 1.2)

	humanoid = Humanoid.new()
	humanoid.name = "Model"
	add_child(humanoid)
	humanoid.build(data.outfit, rng, ranged)
	if mounted and ranged == "" and humanoid.weapon_kind in ["pike", "halberd", "zweihander", "ji", "musket"]:
		humanoid.set_weapon("spear" if humanoid.weapon_kind != "musket" else "saber")
	var s := humanoid.scale.y
	if mounted:
		horse = Horse.new()
		horse.name = "Horse"
		add_child(horse)
		var hc: Array = humanoid.style.get("horse", [Color(0.35, 0.22, 0.12)])
		var blanket: Color = humanoid.style.get("main", [Color(0.5, 0.1, 0.08)])[0] if typeof(humanoid.style.get("main", null)) == TYPE_ARRAY else Color(0.5, 0.1, 0.08)
		horse.build(hc[rng.randi() % hc.size()], blanket, str(humanoid.style.get("torso", "")) == "plate")
		humanoid.mounted = true
		humanoid.scale = Vector3.ONE * s
		humanoid.position = Vector3(0, 0.72, 0.05)
		s = 1.0

	# Çarpışma: 0 = gövde, 1 = kafa (kafa vuruşu tespiti için sıra önemli)
	var body_shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3 * s if not mounted else 0.55
	cap.height = 1.5 * s if not mounted else 2.4
	body_shape.shape = cap
	body_shape.position = Vector3(0, 0.8 * s, 0) if not mounted else Vector3(0, 1.3, 0)
	add_child(body_shape)
	var head_shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.15 * s
	head_shape.shape = sph
	head_shape.position = Vector3(0, 1.68 * s, 0) if not mounted else Vector3(0, 2.42, 0.05)
	add_child(head_shape)


func is_alive() -> bool:
	return _alive


## Nişan yardımının hedeflediği nokta (göğüs).
func aim_point() -> Vector3:
	if mounted:
		return global_position + Vector3(0, 2.0, 0)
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
		humanoid.aim = move_toward(humanoid.aim, 0.0, delta * 3.0)
		if horse:
			horse.set_run_speed(0.0)
		_face(to)
		return

	if _idle_time > 0.0 and dist > 25.0:
		_idle_time -= delta
		humanoid.set_run_speed(0.0)
		if horse:
			horse.set_run_speed(0.0)
		_face(to)
		return

	_stagger = max(0.0, _stagger - delta)
	# Uzak menzilli: menzile girince durup nişan alır ve atar
	if ranged != "" and _shots_left > 0 and dist > 7.0 and dist < float(RANGED_RANGE[ranged]) + 6.0:
		_process_ranged(delta, to, dist)
		return
	humanoid.aim = move_toward(humanoid.aim, 0.0, delta * 3.0)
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
	humanoid.set_run_speed(spd if not mounted else 0.0)
	if horse:
		horse.set_run_speed(spd)
		_hoof_t -= delta * spd
		if _hoof_t <= 0.0 and dist < 40.0:
			_hoof_t = 2.2
			AudioManager.play_at("hoof_%d" % (1 + randi() % 3), global_position, -2.0, 0.1)

	# Saldırı
	var reach := ATTACK_RANGE + (0.8 if mounted else 0.0)
	if not _has_attacked and _attack_timer < 0.0 and ahead > 0.2 and dist < reach + target.speed * 0.12:
		_attack_timer = 0.0
		humanoid.play_attack()
	if _attack_timer >= 0.0:
		_attack_timer += delta
		if _attack_timer >= 0.3 and not _has_attacked:
			_has_attacked = true
			# Vuruş anında hâlâ önünde ve dibindeyse hasar verir; kaçtıysan ıskalar
			var now_ahead := target.global_position.z - global_position.z
			var now_dist := Vector2(target.global_position.x - global_position.x, now_ahead).length()
			if now_ahead > -0.3 and now_dist < HIT_RANGE + (0.8 if mounted else 0.0):
				target.take_damage(ATTACK_DAMAGE, global_position)


## Okçu/tüfekçi: dur, nişan al, at. Oyuncu atış anındaki yerinden kaçarsa ıskalar.
func _process_ranged(delta: float, to: Vector3, dist: float) -> void:
	humanoid.set_run_speed(0.0)
	if horse:
		horse.set_run_speed(0.0)
	_face(to)
	humanoid.aim = move_toward(humanoid.aim, 1.0, delta * 3.0)
	if humanoid.reload_t >= 0.0:
		humanoid.reload_t += delta / 1.8
		if humanoid.reload_t >= 1.0:
			humanoid.reload_t = -1.0
			humanoid.loaded = true
		return
	_shot_timer -= delta * (0.25 if _stagger > 0.0 else 1.0)
	if ranged == "bow":
		humanoid.draw_amt = clamp(1.0 - _shot_timer / 1.0, 0.0, 1.0)
	if _shot_timer > 0.0:
		return
	_fire_at_player(dist)


func _fire_at_player(dist: float) -> void:
	_shots_left -= 1
	_shot_timer = randf_range(1.6, 2.6)
	var world := get_tree().current_scene
	var from: Vector3 = humanoid.muzzle.global_position if humanoid.muzzle else global_position + Vector3(0, 1.5, 0)
	# Oyuncunun şu anki yerine nişan alır (hafif sapma ile)
	var aim_at := target.global_position + Vector3(randf_range(-0.6, 0.6), target.eye_height - 0.3, 0.0)
	var flight := 0.0
	match ranged:
		"musket":
			AudioManager.play_at("flintlock_shot" if randf() < 0.5 else "matchlock_shot", from, 2.0, 0.08)
			Effects.muzzle_smoke(world, from, (aim_at - from).normalized(), true)
			Effects.flash_light(world, from, Color(1, 0.7, 0.4), 3.0, 6.0, 0.08)
			flight = 0.12
			humanoid.kick = 1.0
		"crossbow":
			AudioManager.play_at("crossbow_shot", from, 2.0, 0.08)
			flight = dist / 70.0
			Projectiles.fly(world, "bolt", from, aim_at, flight, true)
		"javelin":
			AudioManager.play_at("javelin_throw", from, 2.0, 0.08)
			humanoid.play_throw()
			flight = dist / 30.0
			Projectiles.fly(world, "javelin", from, aim_at, flight, true)
		_:
			AudioManager.play_at("bow_shot", from, 2.0, 0.08)
			flight = dist / 55.0
			Projectiles.fly(world, "arrow", from, aim_at, flight, true)
	humanoid.loaded = false
	humanoid.draw_amt = 0.0
	humanoid.reload_t = 0.0
	var dmg: float = RANGED_DAMAGE[ranged]
	var tgt := target
	var aim_x := aim_at.x
	get_tree().create_timer(flight, false).timeout.connect(func():
		if is_instance_valid(tgt) and tgt.alive and abs(tgt.global_position.x - aim_x) < 0.95:
			tgt.take_damage(dmg, global_position if is_instance_valid(self) else tgt.global_position + Vector3(0, 0, -10)))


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
	if metal_hit or (is_head and humanoid.helmet != null and (type_id == "zirhli" or type_id.ends_with("/heavy"))):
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
	if horse:
		horse.die(signf(local_dir.x + 0.01))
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
