class_name Weapon
extends Node3D
## Birinci şahıs silah: ateş etme, fişek (şarjör) sayısı, dolum,
## geri tepme, namlu alevi, barut dumanı, mermi izi ve isabet.

signal ammo_changed(current: int, magazine: int)
signal reload_changed(is_reloading: bool)
signal shot_fired

const RAY_MASK := 0b11   # 1: çevre, 2: düşmanlar

var weapon_id := ""
var stats: Dictionary = {}
var ammo := 0
var player: Player

var _model: Node3D
var _muzzle: Marker3D
var _glow: Node3D
var _flash: MeshInstance3D
var _flash_light: OmniLight3D
var _cooldown := 0.0
var _reloading := false
var _reload_t := 0.0
var _kick := 0.0
var _kick_side := 0.0
var _flash_t := 0.0
var _draw_t := 1.0
var _auto_reload_delay := -1.0
var _swing_t := -1.0
var _swing_hit_done := false
var _swing_dir := 1.0
var _base_pos := Vector3.ZERO
var _base_rot := Vector3.ZERO

## Kafa sallanmasından gelen silah salınımı (Player ayarlar)
var sway := Vector2.ZERO
var bob := Vector2.ZERO


func setup(id: String, level: int, owner_player: Player) -> void:
	weapon_id = id
	player = owner_player
	stats = WeaponDatabase.stats_for_level(id, level)
	stats.damage = float(stats.damage) * float(GameState.current_rank().get("dmg", 1.0))
	ammo = int(stats.magazine)
	var built := WeaponModelBuilder.build(stats.model, int(stats.get("variant", 0)))
	_model = built.root
	_muzzle = built.muzzle
	_glow = built.match_glow
	add_child(_model)
	if stats.model == "kargi":
		_base_pos = Vector3(0.2, -0.26, -0.15)
		_base_rot = Vector3(deg_to_rad(-82.0), deg_to_rad(4.0), deg_to_rad(-8.0))
	elif stats.model == "bow":
		_base_pos = Vector3(-0.2, -0.12, -0.85)
		_base_rot = Vector3(deg_to_rad(4.0), deg_to_rad(-6.0), deg_to_rad(28.0))
	elif is_melee():
		_base_pos = Vector3(0.24, -0.3, -0.42)
		_base_rot = Vector3(deg_to_rad(-55.0), deg_to_rad(10.0), deg_to_rad(-25.0))
	elif stats.model == "pistol":
		_base_pos = Vector3(0.2, -0.2, -0.42)
		_base_rot = Vector3(deg_to_rad(2.0), deg_to_rad(4.0), 0)
	else:
		_base_pos = Vector3(0.16, -0.2, -0.27)
		_base_rot = Vector3(deg_to_rad(0.8), deg_to_rad(1.2), deg_to_rad(-3.0))
	position = _base_pos
	rotation = _base_rot
	_build_flash()


func _build_flash() -> void:
	_flash = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 0.42)
	_flash.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = WeaponModelBuilder.flash_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1, 0.9, 0.7, 1)
	_flash.material_override = m
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_muzzle.add_child(_flash)
	_flash.position = Vector3(0, 0, -0.08)

	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.7, 0.4)
	_flash_light.omni_range = 7.0
	_flash_light.light_energy = 0.0
	_flash_light.shadow_enabled = false
	_muzzle.add_child(_flash_light)


func is_melee() -> bool:
	return bool(stats.get("melee", false))


func is_reloading() -> bool:
	return _reloading


func magazine() -> int:
	return int(stats.magazine)


## Silah eline alınırken aşağıdan yukarı kalkar.
func draw() -> void:
	_draw_t = 0.0
	visible = true
	if is_melee():
		AudioManager.play("sword_draw", -3.0)
		ammo_changed.emit(-1, -1)
	else:
		ammo_changed.emit(ammo, magazine())


func try_fire() -> bool:
	if _cooldown > 0.0 or _reloading or _draw_t < 0.8:
		return false
	if is_melee():
		_cooldown = float(stats.fire_interval)
		_swing_t = 0.0
		_swing_hit_done = false
		_swing_dir = -_swing_dir
		AudioManager.play("sword_swing", -2.0, 0.12)
		shot_fired.emit()
		return true
	if ammo <= 0:
		AudioManager.play("dry_fire", -4.0)
		_cooldown = 0.35
		start_reload()
		return false
	ammo -= 1
	_cooldown = float(stats.fire_interval)
	_do_shot()
	ammo_changed.emit(ammo, magazine())
	if ammo <= 0:
		_auto_reload_delay = 0.35
	return true


func start_reload() -> void:
	if is_melee():
		return
	if _reloading or ammo >= magazine():
		return
	_reloading = true
	_reload_t = 0.0
	AudioManager.play("reload", -3.0, 0.0)
	reload_changed.emit(true)


func _do_shot() -> void:
	var cam: Camera3D = player.camera
	var origin := cam.global_position
	var dir: Vector3 = player.get_aim_direction(float(stats.range))
	# Hafif sapma
	var spread := deg_to_rad(float(stats.spread_deg))
	dir = dir.rotated(cam.global_transform.basis.x, randf_range(-spread, spread))
	dir = dir.rotated(Vector3.UP, randf_range(-spread, spread)).normalized()
	var to := origin + dir * float(stats.range)

	var world := get_tree().current_scene
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, to, RAY_MASK)
	var res := space.intersect_ray(q)
	var hit_pos := to
	var hit_something := false
	if not res.is_empty():
		hit_pos = res.position
		hit_something = true
		var col = res.collider
		if col != null and col.has_method("take_hit"):
			var is_head: bool = int(res.get("shape", 0)) == 1
			col.take_hit(float(stats.damage), hit_pos, dir, is_head)
		else:
			Effects.dust(world, hit_pos, res.normal)
	elif dir.y < -0.001:
		# Zemine isabet (y = 0 düzlemi)
		var t := -origin.y / dir.y
		if t < float(stats.range):
			hit_pos = origin + dir * t
			hit_something = true
			Effects.dust(world, hit_pos, Vector3.UP)

	var muzzle_pos := _muzzle.global_position
	if stats.get("projectile", "") == "arrow":
		_fly_arrow(world, muzzle_pos, hit_pos if hit_something else to)
	else:
		Effects.tracer(world, muzzle_pos + dir * 0.6, hit_pos if hit_something else to)
		Effects.muzzle_smoke(world, muzzle_pos + dir * 0.15, (dir + Vector3(0, 0.08, 0)).normalized(), stats.model != "pistol")
		# Namlu alevi + ışık
		_flash.visible = true
		_flash.rotation.z = randf() * TAU
		_flash.scale = Vector3.ONE * randf_range(0.85, 1.25)
		_flash_t = 0.055
		_flash_light.light_energy = 4.0

	# Geri tepme
	_kick = float(stats.recoil)
	_kick_side = randf_range(-1.0, 1.0)
	player.add_trauma(0.22 * float(stats.recoil))
	player.add_recoil(float(stats.recoil))
	AudioManager.play(stats.sound, 0.0, 0.06)
	shot_fired.emit()


static var _arrow_mesh: ArrayMesh


## Ok: kısa bir an havada uçarak hedefe gider (isabet hesabı anında yapılır).
func _fly_arrow(world: Node, from: Vector3, to: Vector3) -> void:
	if _arrow_mesh == null:
		var g := MeshMerger.new()
		g.add_part(MeshMerger.cyl(0.006, 0.006, 0.8, 5), Mats.wood(Color(0.6, 0.45, 0.25)), Vector3.ZERO, Vector3(-90, 0, 0))
		g.add_part(MeshMerger.cyl(0.0, 0.012, 0.06, 4), Mats.metal(Color(0.5, 0.5, 0.52)), Vector3(0, 0, -0.43), Vector3(-90, 0, 0))
		g.add_part(MeshMerger.box(Vector3(0.003, 0.03, 0.09)), Mats.cloth(Color(0.85, 0.82, 0.75)), Vector3(0, 0, 0.36))
		_arrow_mesh = g.build()
	var a := MeshInstance3D.new()
	a.mesh = _arrow_mesh
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(a)
	a.global_position = from
	if from.distance_to(to) > 0.5:
		a.look_at(to, Vector3.UP)
	var t := from.distance_to(to) / 90.0
	var tw := a.create_tween()
	tw.tween_property(a, "global_position", to, t)
	tw.tween_interval(2.5)
	tw.tween_callback(a.queue_free)


func _process(delta: float) -> void:
	_cooldown = max(0.0, _cooldown - delta)

	if _auto_reload_delay >= 0.0:
		_auto_reload_delay -= delta
		if _auto_reload_delay < 0.0:
			start_reload()

	# Namlu alevi
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			_flash.visible = false
	_flash_light.light_energy = move_toward(_flash_light.light_energy, 0.0, delta * 60.0)

	# Fitil koru titreşir
	if _glow:
		_glow.scale = Vector3.ONE * (0.85 + 0.3 * randf())

	# Dolum
	var reload_off := Vector3.ZERO
	var reload_rot := Vector3.ZERO
	if _reloading:
		_reload_t += delta / float(stats.reload_time)
		var r: float = sin(clamp(_reload_t, 0.0, 1.0) * PI)
		reload_off = Vector3(-0.03 * r, -0.26 * r, 0.05 * r)
		reload_rot = Vector3(-0.3 * r, 0.2 * r, 0.5 * r)
		if _reload_t >= 1.0:
			_reloading = false
			ammo = magazine()
			ammo_changed.emit(ammo, magazine())
			reload_changed.emit(false)

	# Kılıç savurma
	var swing_off := Vector3.ZERO
	var swing_rot := Vector3.ZERO
	if _swing_t >= 0.0:
		_swing_t += delta / 0.42
		var st := clampf(_swing_t, 0.0, 1.0)
		if stats.model == "kargi":
			var th := sin(st * PI)
			swing_off = Vector3(-0.05 * th, 0.04 * th, -0.55 * th)
			swing_rot = Vector3(0.05 * th, 0.0, 0.0)
			if not _swing_hit_done and st > 0.4:
				_swing_hit_done = true
				_melee_hit()
		elif st < 0.25:
			var k := st / 0.25
			k = k * k
			swing_off = Vector3(0.06, 0.08, 0.04) * k
			swing_rot = Vector3(0.45, 0.0, -0.5 * _swing_dir) * k
		elif st < 0.55:
			var k2 := (st - 0.25) / 0.3
			swing_off = Vector3(0.06 - 0.42 * k2, 0.08 - 0.14 * k2, 0.04 - 0.1 * k2)
			swing_rot = Vector3(0.45 - 1.35 * k2, 0.0, (-0.5 + 1.9 * k2) * _swing_dir)
			if not _swing_hit_done and k2 > 0.45:
				_swing_hit_done = true
				_melee_hit()
		else:
			var k3 := 1.0 - ease((st - 0.55) / 0.45, 0.5)
			swing_off = Vector3(-0.36, -0.06, -0.06) * k3
			swing_rot = Vector3(-0.9, 0.0, 1.4 * _swing_dir) * k3
		if _swing_t >= 1.0:
			_swing_t = -1.0

	# Kuşanma
	var draw_off := Vector3.ZERO
	if _draw_t < 1.0:
		_draw_t = min(1.0, _draw_t + delta / 0.35)
		var d := 1.0 - ease(_draw_t, 0.4)
		draw_off = Vector3(0, -0.35 * d, 0.1 * d)

	# Geri tepme (yay gibi geri döner)
	_kick = lerp(_kick, 0.0, 1.0 - exp(-delta * 9.0))
	var kick_off := Vector3(0, 0.01 * _kick, 0.11 * _kick)
	var kick_rot := Vector3(0.22 * _kick, 0.03 * _kick * _kick_side, 0.05 * _kick * _kick_side)

	position = _base_pos + reload_off + draw_off + kick_off + swing_off + Vector3(bob.x + sway.x, bob.y + sway.y, 0)
	rotation = _base_rot + reload_rot + kick_rot + swing_rot + Vector3(sway.y * 1.5, -sway.x * 1.5, 0)


## Kılıç isabeti: önündeki yay içinde menzildeki en yakın 2 düşmanı keser.
func _melee_hit() -> void:
	var origin := player.global_position
	var fwd := -player.camera.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var reach := float(stats.range)
	var arc := deg_to_rad(float(stats.get("arc_deg", 60.0)))
	var targets: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var to: Vector3 = e.global_position - origin
		to.y = 0.0
		var d := to.length()
		if d > reach + 0.35:
			continue
		if d > 0.4 and fwd.angle_to(to) > arc:
			continue
		targets.append([d, e])
	targets.sort_custom(func(a, b): return a[0] < b[0])
	var hit := 0
	var cleave := int(stats.get("cleave", 2))
	for pair in targets:
		if hit >= cleave:
			break
		var e = pair[1]
		var dir: Vector3 = (e.global_position - origin)
		dir.y = 0.0
		dir = dir.normalized()
		e.take_hit(float(stats.damage), e.aim_point(), dir, false, float(stats.get("armor_pierce", 0.0)))
		hit += 1
	if hit > 0:
		AudioManager.play("sword_hit", 0.0, 0.1)
		player.add_trauma(0.18)
