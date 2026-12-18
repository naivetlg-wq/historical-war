class_name ChargeTactic
extends SpecialAttack
## Atlı veya piyade hücumu.
##  pattern "straight" : arkadan gelen birlik yolu baştan sona süpürür (toplu atlı hücumu)
##  pattern "flank"    : yanlardan çapraz dalan ani baskın
##  pattern "crescent" : iki kanattan hilal gibi dolanıp öndeki düşmanı kuşatma
##  volley_first       : önce tüfek/ok salvosu, sonra hücum (Yeniçeri hücumu, kolon hücumu)

const RANGE := 85.0

var _units: Array = []          # {root, body, horse, path: Callable, t, dur, done}
var _t := 0.0
var _duration := 4.5
var _volley_done := false
var _swept := false
var _rng := RandomNumberGenerator.new()
var _musket := false            # tüfekli hücum: ilerlerken art arda yaylım ateşi
const FIRE_TIMES := [2.0, 4.4, 6.8, 9.0]
var _fire_i := 0
var _last_clash := -1.0


func activate() -> void:
	if active:
		return
	active = true
	_t = 0.0
	_swept = false
	_volley_done = not bool(tactic.get("volley_first", false))
	_musket = bool(tactic.get("musket_charge", false))
	_fire_i = 0
	if _musket:
		_volley_done = true
	_rng.randomize()
	var mounted := bool(tactic.get("mounted", false))
	var pattern := str(tactic.get("pattern", "straight"))
	var count := 8 if mounted else 10
	if int(GameState.quality_profile().level) == 0:
		count = 6
	var tier := 2 if mounted else 1
	if tactic.get("heavy", false):
		tier = 2
	var weapon := "spear" if mounted else ("musket" if _musket else "")
	var p0 := player.global_position
	_duration = 12.0 if mounted else 10.5   # oyuncuya göre yavaş ve görünür ilerleyiş
	var start_delay := 0.0 if _volley_done else 1.3
	if not _volley_done:
		_volley(p0)
	AudioManager.play("war_horn" if not era_gunpowder() else "drum_roll", 0.0 if not era_gunpowder() else 2.0, 0.0)
	AudioManager.play("crowd_charge", -2.0, 0.05)
	if mounted:
		AudioManager.play("cavalry_charge", 0.0, 0.0)

	for i in count:
		var d := AllyFactory.make(get_tree().current_scene, era_id, tier, weapon, mounted, _rng)
		var u := {"root": d.root, "body": d.body, "horse": d.horse, "t0": start_delay + _rng.randf_range(0.0, 0.5), "done": false}
		var lane := -6.0 + 12.0 * (float(i) + 0.5) / float(count) + _rng.randf_range(-0.4, 0.4)
		match pattern:
			"flank":
				var side := -1.0 if i % 2 == 0 else 1.0
				u["a"] = Vector3(side * _rng.randf_range(24.0, 32.0), 0, -_rng.randf_range(14.0, 45.0))
				u["b"] = Vector3(-side * _rng.randf_range(24.0, 32.0), 0, u.a.z - _rng.randf_range(5.0, 20.0))
				u["c"] = (u.a + u.b) * 0.5
			"crescent":
				var side2 := -1.0 if i % 2 == 0 else 1.0
				u["a"] = Vector3(side2 * _rng.randf_range(8.0, 12.0), 0, _rng.randf_range(6.0, 14.0))
				u["c"] = Vector3(side2 * _rng.randf_range(17.0, 22.0), 0, -_rng.randf_range(16.0, 22.0))
				u["b"] = Vector3(side2 * _rng.randf_range(0.5, 3.0), 0, -_rng.randf_range(38.0, 44.0))
			_:
				if mounted:
					u["a"] = Vector3(lane, 0, _rng.randf_range(8.0, 14.0))
					u["b"] = Vector3(lane * 0.8, 0, -44.0)
				else:
					u["a"] = Vector3(lane, 0, _rng.randf_range(2.0, 6.0))
					u["b"] = Vector3(lane * 0.9, 0, -16.0 if _musket else -30.0)
				u["c"] = (u.a + u.b) * 0.5
		u["dur"] = _duration - u.t0
		d.root.global_position = p0 + u.a
		d.root.visible = false
		_units.append(u)


## Hücum eden yeniçerilerin hepsi aynı anda ateş eder: namlu alevi, duman, öldürme.
func _musket_volley() -> void:
	var world := get_tree().current_scene
	AudioManager.play("musket_volley", 3.0, 0.03)
	player.add_trauma(0.18)
	var shooters := 0
	for u in _units:
		if u.done or not is_instance_valid(u.root) or not u.root.visible:
			continue
		var b: Humanoid = u.body
		shooters += 1
		if b.muzzle:
			Effects.muzzle_smoke(world, b.muzzle.global_position, -u.root.global_transform.basis.z * 0.1 + Vector3(0, 0.05, 0), true)
		b.kick = 1.0
		var bb := b
		get_tree().create_timer(0.35).timeout.connect(func():
			if is_instance_valid(bb):
				bb.reload_t = 0.0)
	if shooters > 0:
		Effects.flash_light(world, player.global_position + Vector3(0, 2, -6), Color(1, 0.7, 0.4), 7.0, 18.0, 0.15)
	var targets := _ahead(70.0)
	targets.shuffle()
	var delay := 0.05
	for e in targets.slice(0, mini(targets.size(), maxi(3, shooters))):
		delay += 0.04
		var en = e
		get_tree().create_timer(delay).timeout.connect(func():
			if is_instance_valid(en) and en.is_alive():
				_kill(en, Vector3(0, 0, -1)))


func era_gunpowder() -> bool:
	return bool(EraDatabase.get_era(era_id).get("gunpowder", false))


## Hücumdan önce salvo: piyade hattı ateş eder (tüfekli çağlarda duman ve gürültü).
func _volley(p0: Vector3) -> void:
	var world := get_tree().current_scene
	if era_gunpowder():
		AudioManager.play("musket_volley", 2.0, 0.0)
		for i in 6:
			var pos := p0 + Vector3(-6.0 + i * 2.4, 1.5, 2.0)
			Effects.muzzle_smoke(world, pos, Vector3(0, 0.1, -1), true)
		Effects.flash_light(world, p0 + Vector3(0, 2, -2), Color(1, 0.7, 0.4), 6.0, 15.0, 0.15)
	else:
		AudioManager.play("arrow_volley", 0.0, 0.0)
	var targets := _ahead(70.0)
	targets.shuffle()
	var delay := 0.15
	for e in targets.slice(0, mini(targets.size(), 7)):
		delay += 0.06
		var en = e
		get_tree().create_timer(delay).timeout.connect(func():
			if is_instance_valid(en) and en.is_alive():
				_kill(en, Vector3(0, 0, -1)))


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	var p0 := player.global_position
	var all_done := true
	for u in _units:
		if u.done:
			continue
		all_done = false
		var root: Node3D = u.root
		if not is_instance_valid(root):
			u.done = true
			continue
		var tt: float = (_t - u.t0) / max(0.5, float(u.dur))
		if tt < 0.0:
			continue
		root.visible = true
		if tt >= 1.0:
			u.done = true
			root.queue_free()
			continue
		# Oyuncuyla birlikte ilerleyen yol (karesel Bezier)
		var a: Vector3 = u.a
		var b: Vector3 = u.b
		var c: Vector3 = u.c
		var e := tt
		var pos := a.lerp(c, e).lerp(c.lerp(b, e), e)
		var nxt_e: float = min(1.0, tt + 0.02)
		var nxt := a.lerp(c, nxt_e).lerp(c.lerp(b, nxt_e), nxt_e)
		var world_pos := Vector3(pos.x, 0.0, p0.z + pos.z)
		var dir := (nxt - pos)
		dir.y = 0.0
		root.global_position = world_pos
		if dir.length_squared() > 0.0001:
			root.rotation.y = atan2(-dir.x, -dir.z)
		var spd := 7.0 if u.horse else 4.5
		if _musket:
			# tüfekli yeniçeri: yürüyerek ilerler, ateş öncesi durup nişan alır
			var next_fire: float = FIRE_TIMES[_fire_i] if _fire_i < FIRE_TIMES.size() else 99.0
			var aiming := _t > next_fire - 0.7
			u.body.aim = move_toward(u.body.aim, 1.0 if aiming else 0.0, delta * 3.0)
			spd = 1.2 if aiming else 3.2
			if u.body.reload_t >= 0.0:
				u.body.reload_t += delta / 1.6
				if u.body.reload_t >= 1.0:
					u.body.reload_t = -1.0
		if u.horse:
			u.horse.set_run_speed(spd)
			u.body.set_run_speed(0.0)
		else:
			u.body.set_run_speed(spd)
		# Yolundaki düşmanları biçer
		var reach := 2.3 if u.horse else 1.6
		for en in get_tree().get_nodes_in_group("enemies"):
			if en.global_position.distance_squared_to(world_pos) < reach * reach:
				if randf() < 0.5:
					u.body.play_attack()
				_kill(en, Vector3(dir.x, 0, dir.z) if dir.length() > 0.01 else Vector3.FORWARD)
				if _t - _last_clash > 0.45:
					_last_clash = _t
					AudioManager.play_at("sword_hit", world_pos, -5.0, 0.1)
	if _musket and _fire_i < FIRE_TIMES.size() and _t >= FIRE_TIMES[_fire_i]:
		_fire_i += 1
		_musket_volley()
	if _t > 1.0 and not _swept and _t > _duration * 0.7:
		_swept = true
		_sweep(RANGE, 12.0, 0.07)
	if all_done and _t > 1.0:
		_units.clear()
		_finish()
