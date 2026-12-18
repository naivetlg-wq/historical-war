class_name Weapon
extends Node3D
## Oyuncunun silahı: ateş etme, fişek (şarjör) sayısı, dolum, geri tepme,
## namlu alevi, barut dumanı, mermi izi, ok/cirit/arbalet oku uçuşu ve isabet.
##
## İki kamera modu desteklenir:
##  - Birinci şahıs: silah + eller ekranda görünür (eski sürüm).
##  - Arkadan (üçüncü şahıs): bu modelin yerine askerin elindeki silah görünür;
##    namlu alevi ve mermi izi oradan çıkar. Pozları Humanoid çizer (sync_body).

signal ammo_changed(current: int, magazine: int)
signal reload_changed(is_reloading: bool)
signal shot_fired

const RAY_MASK := 0b11   # 1: çevre, 2: düşmanlar

var weapon_id := ""
var stats: Dictionary = {}
var ammo := 0
var player: Player
var third_person := false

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
const SWING_TIME := 0.72
var _swing_t := -1.0
var _swing_hit_done := false
var _swing_dir := 1.0
var _base_pos := Vector3.ZERO
var _base_rot := Vector3.ZERO
# Animasyonlu parçalar
var _bow: Dictionary = {}
var _ammo_node: Node3D
var _ramrod: Node3D
var bow_off := Vector3.ZERO
var bow_rot := Vector3.ZERO
var _release_t := 1.0         # yay: ok bırakıldıktan sonra yeniden germe (0→1)
var _throw_t := 1.0           # cirit/balta: atış hareketi (0→1)
var _reload_sfx_done := {}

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
	_bow = built.get("bow", {})
	_ammo_node = built.get("ammo", null)
	_ramrod = built.get("ramrod", null)
	add_child(_model)
	match str(stats.model):
		"kargi":
			_base_pos = Vector3(0.2, -0.26, -0.15)
			_base_rot = Vector3(deg_to_rad(-82.0), deg_to_rad(4.0), deg_to_rad(-8.0))
		"bow", "longbow":
			_base_pos = Vector3(-0.2, -0.12, -0.85)
			_base_rot = Vector3(deg_to_rad(4.0), deg_to_rad(-6.0), deg_to_rad(28.0))
		"crossbow":
			_base_pos = Vector3(0.14, -0.2, -0.3)
			_base_rot = Vector3(deg_to_rad(0.8), deg_to_rad(1.2), deg_to_rad(-2.0))
		"javelin", "throwaxe":
			_base_pos = Vector3(0.3, -0.02, -0.25)
			_base_rot = Vector3(deg_to_rad(4.0), deg_to_rad(4.0), deg_to_rad(-6.0))
		"pistol":
			_base_pos = Vector3(0.2, -0.2, -0.42)
			_base_rot = Vector3(deg_to_rad(2.0), deg_to_rad(4.0), 0)
		_:
			if is_melee():
				_base_pos = Vector3(0.24, -0.3, -0.42)
				_base_rot = Vector3(deg_to_rad(-55.0), deg_to_rad(10.0), deg_to_rad(-25.0))
			else:
				_base_pos = Vector3(0.16, -0.2, -0.27)
				_base_rot = Vector3(deg_to_rad(0.8), deg_to_rad(1.2), deg_to_rad(-3.0))
	if _model.name.begins_with("Real_"):
		# Detaylı modeller: Into the Dead gibi alt-ortada, iki el görünür, büyük
		match str(stats.model):
			"musket":
				_base_pos = Vector3(0.13, -0.12, -0.38)
				_base_rot = Vector3(deg_to_rad(-3.0), deg_to_rad(2.0), deg_to_rad(-6.0))
			"crossbow":
				_base_pos = Vector3(0.1, -0.15, -0.2)
				_base_rot = Vector3(deg_to_rad(-2.0), deg_to_rad(2.0), deg_to_rad(-4.0))
			"pistol":
				_base_pos = Vector3(0.16, -0.1, -0.42)
				_base_rot = Vector3(deg_to_rad(-4.0), deg_to_rad(2.0), deg_to_rad(-5.0))
			_:
				_base_pos = Vector3(0.22, -0.16, -0.5)
				_base_rot = Vector3(deg_to_rad(15.0), deg_to_rad(25.0), deg_to_rad(45.0))
				if _model.name in ["Real_gaul_sword", "Real_knight_sword"]:
					# uzun Galya kılıcı: sağ alta, daha dik tutulur; yol görünür kalır
					_base_pos = Vector3(0.26, -0.26, -0.52)
					_base_rot = Vector3(deg_to_rad(38.0), deg_to_rad(18.0), deg_to_rad(20.0))
		var tune := OS.get_environment("HW_VM")
		if tune != "":
			var v := tune.split(",")
			_base_pos = Vector3(float(v[0]), float(v[1]), float(v[2]))
			_base_rot = Vector3(deg_to_rad(float(v[3])), deg_to_rad(float(v[4])), deg_to_rad(float(v[5])))
	position = _base_pos
	rotation = _base_rot
	_build_flash()
	_update_bow(1.0)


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


## Arkadan kamera modunda: ekrandaki silah modeli gizlenir, alev/ışık
## askerin elindeki silahın namlusuna taşınır.
func set_third_person(tp: bool) -> void:
	third_person = tp
	_model.visible = not tp
	if not tp:
		detach_flash()


## Alev ve ışığı silahın kendi namlusuna geri alır (vücuttaki silah değişmeden önce).
func detach_flash() -> void:
	for n in [_flash, _flash_light]:
		if is_instance_valid(n) and n.get_parent() != _muzzle:
			n.get_parent().remove_child(n)
			_muzzle.add_child(n)
	_flash.position = Vector3(0, 0, -0.08)


func _attach_flash_to_body() -> void:
	if not third_person or player.body == null or player.body.muzzle == null:
		return
	for n in [_flash, _flash_light]:
		if n.get_parent() != player.body.muzzle:
			n.get_parent().remove_child(n)
			player.body.muzzle.add_child(n)
	_flash.position = Vector3(0, 0, -0.08) if not is_melee() else Vector3.ZERO


func muzzle_position() -> Vector3:
	if third_person and player.body and is_instance_valid(player.body.muzzle):
		return player.body.muzzle.global_position
	return _muzzle.global_position


func is_melee() -> bool:
	return bool(stats.get("melee", false))


func is_reloading() -> bool:
	return _reloading


func magazine() -> int:
	return int(stats.magazine)


func projectile() -> String:
	return str(stats.get("projectile", ""))


## Silah eline alınırken aşağıdan yukarı kalkar.
func draw() -> void:
	_draw_t = 0.0
	visible = true
	if third_person and player.body:
		for w in player.weapons:
			w.detach_flash()
		player.body.set_weapon(Humanoid.kind_for_model(str(stats.model)))
		_attach_flash_to_body()
	if is_melee():
		AudioManager.play("sword_draw", -3.0)
		ammo_changed.emit(-1, -1)
	else:
		ammo_changed.emit(ammo, magazine())


func try_fire() -> bool:
	if _cooldown > 0.0 or _reloading or _draw_t < 0.8:
		return false
	if is_melee():
		# Ağır, okunaklı savuruş: bir vuruş bitmeden yenisi başlamaz
		_cooldown = maxf(float(stats.fire_interval), SWING_TIME * 0.95)
		_swing_t = 0.0
		_swing_hit_done = false
		_swing_dir = -_swing_dir
		AudioManager.play("sword_swing", -7.0, 0.08)
		if third_person and player.body:
			player.body.play_attack()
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
		_auto_reload_delay = 0.3 if projectile() in ["bolt", "javelin", "axe"] else 0.35
	return true


func start_reload() -> void:
	if is_melee():
		return
	if _reloading or ammo >= magazine():
		return
	_reloading = true
	_reload_t = 0.0
	_reload_sfx_done = {}
	match projectile():
		"bolt":
			AudioManager.play("crossbow_reload", -3.0, 0.03)
		"arrow", "javelin", "axe":
			AudioManager.play("bow_draw", -6.0, 0.05)
		_:
			AudioManager.play("reload", -3.0, 0.0)
	reload_changed.emit(true)


func _do_shot() -> void:
	var origin: Vector3 = player.aim_origin()
	var dir: Vector3 = player.get_aim_direction(float(stats.range))
	# Hafif sapma
	var spread := deg_to_rad(float(stats.spread_deg))
	var right := dir.cross(Vector3.UP).normalized()
	dir = dir.rotated(right, randf_range(-spread, spread))
	dir = dir.rotated(Vector3.UP, randf_range(-spread, spread)).normalized()
	var to := origin + dir * float(stats.range)

	var world := get_tree().current_scene
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, to, RAY_MASK)
	var res := space.intersect_ray(q)
	var hit_pos := to
	var hit_something := false
	var hit_enemy: Node = null
	var is_head := false
	if not res.is_empty():
		hit_pos = res.position
		hit_something = true
		var col = res.collider
		if col != null and col.has_method("take_hit"):
			hit_enemy = col
			is_head = int(res.get("shape", 0)) == 1
	elif dir.y < -0.001:
		# Zemine isabet (y = 0 düzlemi)
		var t := -origin.y / dir.y
		if t < float(stats.range):
			hit_pos = origin + dir * t
			hit_something = true

	var muzzle_pos := muzzle_position()
	var proj := projectile()
	var end := hit_pos if hit_something else to
	if proj != "":
		# Ok / cirit / balta: havada uçar, hedefe varınca isabet eder
		var speed: float = {"arrow": 90.0, "bolt": 110.0, "javelin": 45.0, "axe": 38.0}.get(proj, 90.0)
		var flight := muzzle_pos.distance_to(end) / speed
		Projectiles.fly(world, proj, muzzle_pos, end, flight, true)
		var dmg := float(stats.damage)
		var ap := float(stats.get("armor_pierce", 0.0))
		var en = hit_enemy
		var hp := hit_pos
		var ground := hit_something and hit_enemy == null
		get_tree().create_timer(flight, false).timeout.connect(func():
			if is_instance_valid(en):
				en.take_hit(dmg, hp, dir, is_head, ap)
			elif ground:
				Effects.dust(world, hp, Vector3.UP))
		_release_t = 0.0
		_throw_t = 0.0
		if third_person and player.body:
			player.body.play_throw()
	else:
		if hit_enemy:
			hit_enemy.take_hit(float(stats.damage), hit_pos, dir, is_head, float(stats.get("armor_pierce", 0.0)))
		elif hit_something:
			Effects.dust(world, hit_pos, res.normal if not res.is_empty() else Vector3.UP)
		Effects.tracer(world, muzzle_pos + dir * 0.6, end)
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
	# Her silahın kendine özgü gerçek kaydı varsa onu çal (w_<silah_id>)
	var own := "w_" + weapon_id
	AudioManager.play(own if AudioManager.has_sound(own) else str(stats.sound), 0.0, 0.03)
	shot_fired.emit()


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

	# Dolum (gerçekçi ama biraz hızlı)
	var reload_off := Vector3.ZERO
	var reload_rot := Vector3.ZERO
	if _reloading:
		_reload_t += delta / float(stats.reload_time)
		var rt: float = clamp(_reload_t, 0.0, 1.0)
		var r: float = clamp(sin(rt * PI) * 1.5, 0.0, 1.0)
		match str(stats.model):
			"musket":
				# Namlu yukarı kalkar, harbi iki kez sokulup çıkarılır, sonra nişana döner
				reload_off = Vector3(-0.05 * r, -0.22 * r, 0.12 * r)
				reload_rot = Vector3(0.95 * r, 0.15 * r, 0.35 * r)
				if _ramrod:
					_ramrod.visible = rt > 0.18 and rt < 0.82
					var stroke := 0.5 + 0.5 * cos((rt - 0.18) / 0.64 * TAU * 2.0)
					_ramrod.position = Vector3(0, 0.03, -0.92 - 0.38 + stroke * 0.34)
				_reload_click(rt, [0.3, 0.55], "ramrod")
			"crossbow":
				# Uç aşağı, kiriş geri çekilir (kol çevirme), okluk yerleşir
				reload_off = Vector3(0.02 * r, -0.08 * r, 0.04 * r)
				reload_rot = Vector3(-0.42 * r, 0.12 * r, 0.3 * r + sin(rt * TAU * 3.0) * 0.05 * r)
				if _ammo_node:
					_ammo_node.visible = rt > 0.75
			"bow", "longbow":
				# Sadakten yeni oklar alınır
				reload_off = Vector3(0.05 * r, -0.12 * r, 0.1 * r)
				reload_rot = Vector3(-0.2 * r, 0.25 * r, -0.35 * r)
			"javelin", "throwaxe":
				reload_off = Vector3(0.0, -0.3 * r, 0.1 * r)
				reload_rot = Vector3(0.3 * r, 0.0, 0.0)
				if _ammo_node:
					_ammo_node.visible = rt > 0.55
			_:
				reload_off = Vector3(-0.03 * r, -0.26 * r, 0.05 * r)
				reload_rot = Vector3(-0.3 * r, 0.2 * r, 0.5 * r)
		if _reload_t >= 1.0:
			_reloading = false
			ammo = magazine()
			if _ramrod:
				_ramrod.visible = false
			if _ammo_node:
				_ammo_node.visible = true
			_release_t = 1.0
			_throw_t = 1.0
			ammo_changed.emit(ammo, magazine())
			reload_changed.emit(false)
	elif _ammo_node and not str(stats.model) in ["javelin", "throwaxe"]:
		_ammo_node.visible = ammo > 0

	# Yay: ok bırakılınca kiriş öne fırlar, sonra yeni ok takılıp yeniden gerilir
	var bow_draw := 1.0
	bow_off = Vector3.ZERO
	bow_rot = Vector3.ZERO
	if not _bow.is_empty():
		if _release_t < 1.0:
			_release_t = min(1.0, _release_t + delta / max(0.12, float(stats.fire_interval) * 0.95))
		if _reloading or ammo <= 0:
			bow_draw = 0.0
		elif _release_t < 1.0:
			# 0-0.5: kiriş boş, el sadaktan ok alıp takar; 0.55-1: yavaş, güçlü germe
			var g: float = clampf((_release_t - 0.55) / 0.45, 0.0, 1.0)
			bow_draw = g * g * (3.0 - 2.0 * g)
		_update_bow(bow_draw)
		_bow.arrow.visible = not _reloading and ammo > 0 and _release_t > 0.42
		if _release_t < 1.0 and not _reloading:
			var rt := _release_t
			if rt < 0.18:
				# bırakış: yay öne sıçrar ve hafif döner (takip hareketi)
				var k := sin(rt / 0.18 * PI)
				bow_off = Vector3(0.0, 0.01 * k, -0.05 * k)
				bow_rot = Vector3(-0.06 * k, 0.0, -0.12 * k)
			elif rt < 0.6:
				# yeni ok takılırken yay yana yatırılır ve biraz alçalır
				var k2 := sin((rt - 0.18) / 0.42 * PI)
				bow_off = Vector3(-0.02 * k2, -0.05 * k2, 0.03 * k2)
				bow_rot = Vector3(0.08 * k2, 0.05 * k2, 0.32 * k2)
	if not _bow.is_empty() and bow_draw > 0.97 and not _reloading:
		# tam gerilişte kolda hafif titreme
		bow_off += Vector3(sin(Time.get_ticks_msec() * 0.031) * 0.0015, cos(Time.get_ticks_msec() * 0.027) * 0.0015, 0)

	# Cirit / balta atış hareketi (kol öne savrulur, silah elden çıkar)
	var throw_off := Vector3.ZERO
	var throw_rot := Vector3.ZERO
	if str(stats.model) in ["javelin", "throwaxe"] and not _reloading:
		if _throw_t < 1.0:
			_throw_t = min(1.0, _throw_t + delta / max(0.2, float(stats.fire_interval)))
			var k := sin(clampf(_throw_t / 0.3, 0.0, 1.0) * PI * 0.5)
			var back := clampf((_throw_t - 0.3) / 0.7, 0.0, 1.0)
			throw_off = Vector3(-0.1, -0.1, -0.35) * k * (1.0 - back) + Vector3(0, -0.35, 0.1) * (1.0 - ease(back, 0.5)) * float(_throw_t > 0.3)
			throw_rot = Vector3(-0.6, 0, 0) * k * (1.0 - back)
			if _ammo_node:
				_ammo_node.visible = _throw_t > 0.75 and ammo > 0
		elif _ammo_node:
			_ammo_node.visible = ammo > 0

	# Kılıç savurma
	var swing_off := Vector3.ZERO
	var swing_rot := Vector3.ZERO
	if _swing_t >= 0.0:
		_swing_t += delta / SWING_TIME
		var st := clampf(_swing_t, 0.0, 1.0)
		if stats.model == "kargi":
			var th := sin(st * PI)
			swing_off = Vector3(-0.05 * th, 0.04 * th, -0.55 * th)
			swing_rot = Vector3(0.05 * th, 0.0, 0.0)
			if not _swing_hit_done and st > 0.4:
				_swing_hit_done = true
				_melee_hit()
		elif _real_melee():
			# Gerçek el modeli: kol omuzdan döner (aşağıda uygulanır); vuruş anı
			if not _swing_hit_done and st > 0.42:
				_swing_hit_done = true
				_melee_hit()
		elif st < 0.25:
			var k1 := st / 0.25
			k1 = k1 * k1
			swing_off = Vector3(0.06, 0.08, 0.04) * k1
			swing_rot = Vector3(0.45, 0.0, -0.5 * _swing_dir) * k1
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

	position = _base_pos + reload_off + draw_off + kick_off + swing_off + throw_off + bow_off + Vector3(bob.x + sway.x, bob.y + sway.y, 0)
	rotation = _base_rot + reload_rot + kick_rot + swing_rot + throw_rot + bow_rot + Vector3(sway.y * 1.5, -sway.x * 1.5, 0)
	if _swing_t >= 0.0 and _real_melee():
		_apply_shoulder_swing(clampf(_swing_t, 0.0, 1.0))

	if third_person and player.body and visible:
		_sync_body(bow_draw)


func _reload_click(rt: float, at: Array, snd: String) -> void:
	for a in at:
		if rt >= a and not _reload_sfx_done.has(a):
			_reload_sfx_done[a] = true
			AudioManager.play(snd, -6.0, 0.08)


## Yay modelinde kirişi, oku ve sağ eli çekiş miktarına göre yerleştirir.
func _real_melee() -> bool:
	return is_instance_valid(_model) and String(_model.name).begins_with("Real_") and str(stats.model) in ["sword", "pala", "longsword"]


## Gerçekçi kılıç savuruşu: kol omuz ekseninden döner. Hazırlıkta kılıç sağ omuz üstüne
## kalkar (bilek geriye kırılır), vuruşta ekranı sağ üstten sol alta çapraz keser, sonra
## yumuşakça yerine döner. Her vuruşta yön değişir (ters kesik).
func _apply_shoulder_swing(st: float) -> void:
	var d := _swing_dir
	var ang: float
	if st < 0.3:
		var k := st / 0.3
		ang = -0.2 * (1.0 - (1.0 - k) * (1.0 - k))
	elif st < 0.55:
		var k := (st - 0.3) / 0.25
		ang = lerp(-0.2, 0.75, k * k * (3.0 - 2.0 * k) * 0.3 + k * k * 0.7)
	else:
		var k := (st - 0.55) / 0.45
		ang = lerp(0.75, 0.0, k * k * (3.0 - 2.0 * k))
	var shoulder := Vector3(0.3, -0.42, 0.12)
	var arm := (position - shoulder).normalized()
	var move := Vector3(-0.9, -0.3, 0.0) if d > 0 else Vector3(0.9, -0.22, 0.0)
	var axis := arm.cross(move.normalized()).normalized()
	var R := Basis(axis, ang)
	position = shoulder + R * (position - shoulder) + Vector3(0.0, -0.04, -0.28) * sin(st * PI)
	var b := Basis.from_euler(rotation)
	b = Basis(axis, ang * 1.35) * b
	rotation = b.get_euler()


func _update_bow(draw_amt: float) -> void:
	if _bow.is_empty():
		return
	var z: float = lerp(float(_bow.rest_z), float(_bow.draw_z), draw_amt)
	var nock := Vector3(0.0, 0.0, z)
	for i in 2:
		var a: Vector3 = _bow.tips[i]
		var dir: Vector3 = nock - a
		var l: float = dir.length()
		var y: Vector3 = dir / max(l, 0.001)
		var x: Vector3 = y.cross(Vector3.RIGHT).normalized()
		var zz: Vector3 = x.cross(y).normalized()
		_bow.strings[i].transform = Transform3D(Basis(x, y * l, zz), (a + nock) * 0.5)
	_bow.arrow.position = Vector3(0.012, 0.0, z)
	_bow.hand.position = Vector3(0.012, 0.0, z)


## Arkadan görünümde askerin vücut pozlarını silah durumuna göre ayarlar.
func _sync_body(bow_draw: float) -> void:
	var h: Humanoid = player.body
	h.aim = move_toward(h.aim, 1.0 if _draw_t >= 0.6 else 0.0, get_process_delta_time() * 6.0)
	h.reload_t = _reload_t if _reloading else -1.0
	h.kick = max(h.kick, _kick * 0.8)
	h.draw_amt = bow_draw
	h.bow_release = _release_t if not _bow.is_empty() and not _reloading else 1.0
	h.loaded = not _reloading and ammo > 0 and (_release_t > 0.42 or _bow.is_empty()) and _throw_t > 0.7


## Kılıç isabeti: önündeki yay içinde menzildeki en yakın düşmanları keser.
func _melee_hit() -> void:
	var origin := player.global_position
	var fwd := Vector3.FORWARD
	var reach := float(stats.range)
	var arc := deg_to_rad(float(stats.get("arc_deg", 60.0)))
	var targets: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var to: Vector3 = e.global_position - origin
		to.y = 0.0
		var d := to.length()
		var r := reach + 0.35 + (0.6 if e.mounted else 0.0) + (0.5 if player.mounted else 0.0)
		if d > r:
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
		# yavaşlayan savuruşta saniyedeki hasar aynı kalsın
		var dmg := float(stats.damage) * maxf(1.0, SWING_TIME * 0.95 / maxf(0.1, float(stats.fire_interval)))
		e.take_hit(dmg, e.aim_point(), dir, false, float(stats.get("armor_pierce", 0.0)))
		hit += 1
	if hit > 0:
		AudioManager.play("sword_hit", -4.0, 0.1)
		player.add_trauma(0.18)
