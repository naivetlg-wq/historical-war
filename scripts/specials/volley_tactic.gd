class_name VolleyTactic
extends SpecialAttack
## Salvo: yüzlerce ok / cirit / arbalet oku gökyüzünden düşmanın üstüne iner,
## ya da tüfekli piyade hattı yolun iki yanında dizilip aynı anda ateş eder.
## Oklar tek bir MultiMesh ile çizilir (telefonda yüzlerce ok için tek çizim).

const RANGE := 90.0

var _arrows: Array = []         # {from, to, t0, dur, hit_enemy}
var _mm: MultiMeshInstance3D
var _t := 0.0
var _line: Array = []           # tüfekçi hattı
var _fired := false
var _rng := RandomNumberGenerator.new()


func activate() -> void:
	if active:
		return
	active = true
	_t = 0.0
	_fired = false
	_rng.randomize()
	var proj := str(tactic.get("projectile", "arrow"))
	if proj == "musket":
		_make_line()
	else:
		_make_arrows(proj)
	AudioManager.play("war_horn" if proj != "musket" else "drum_roll", -2.0, 0.0)


func _make_arrows(proj: String) -> void:
	var count := int(tactic.get("count", 60))
	if int(GameState.quality_profile().level) == 0:
		count = int(count * 0.6)
	var p0 := player.global_position
	var targets := _ahead(RANGE)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Projectiles.mesh(proj)
	mm.instance_count = count
	_mm = MultiMeshInstance3D.new()
	_mm.multimesh = mm
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(_mm)
	var speed_mul := 1.0 if proj != "javelin" else 1.25
	for i in count:
		var target_e = null
		var to: Vector3
		if i < targets.size() * 3 and targets.size() > 0:
			target_e = targets[i % targets.size()]
			to = target_e.global_position + Vector3(_rng.randf_range(-0.6, 0.6), 0.9, _rng.randf_range(-0.6, 0.6))
		else:
			to = p0 + Vector3(_rng.randf_range(-9, 9), 0.0, -_rng.randf_range(15.0, RANGE))
		var from := p0 + Vector3(_rng.randf_range(-14, 14), _rng.randf_range(2.0, 4.0), _rng.randf_range(10.0, 26.0))
		var t0 := _rng.randf_range(0.0, 0.9)
		_arrows.append({"from_rel": from - p0, "to": to, "t0": t0, "dur": _rng.randf_range(1.5, 1.9) * speed_mul, "enemy": target_e, "done": false, "proj": proj})
	AudioManager.play("arrow_volley", 2.0, 0.0)


## Tüfekçi hattı: yolun iki yanında nişan alır ve aynı anda ateş eder.
func _make_line() -> void:
	var p0 := player.global_position
	var n := 8 if int(GameState.quality_profile().level) > 0 else 6
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := int(i / 2)
		var d := AllyFactory.make(get_tree().current_scene, era_id, 1, "musket", false, _rng)
		d.root.global_position = Vector3(side * (5.0 + _rng.randf_range(0.0, 0.6)), 0, p0.z - 9.0 - row * 2.2)
		d.root.rotation.y = 0.0
		d.body.aim = 0.0
		_line.append(d)


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	if not _line.is_empty():
		_process_line(delta)
		return
	var p0 := player.global_position
	var mm := _mm.multimesh
	var left := 0
	for i in _arrows.size():
		var a: Dictionary = _arrows[i]
		var tt: float = (_t - float(a.t0)) / float(a.dur)
		if tt < 0.0:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			left += 1
			continue
		if a.done:
			if tt > 1.0 + 1.5:
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			else:
				left += 1
			continue
		left += 1
		var from: Vector3 = a.get("from", p0 + a.from_rel)
		if not a.has("from"):
			a["from"] = from
		var to: Vector3 = a.to
		if a.enemy != null and is_instance_valid(a.enemy) and a.enemy.is_alive():
			to = a.enemy.global_position + Vector3(0, 1.0, 0)
		var h := from.distance_to(to) * 0.22
		var t1: float = min(tt, 1.0)
		var pos := from.lerp(to, t1) + Vector3(0, sin(t1 * PI) * h, 0)
		var t2: float = min(t1 + 0.02, 1.0)
		var nxt := from.lerp(to, t2) + Vector3(0, sin(t2 * PI) * h, 0)
		var fwd := (nxt - pos).normalized() if t1 < 1.0 else (to - from).normalized() + Vector3(0, -0.6, 0)
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP if abs(fwd.normalized().y) < 0.98 else Vector3.RIGHT), pos))
		if tt >= 1.0:
			a.done = true
			a.to = to
			if a.enemy != null and is_instance_valid(a.enemy) and a.enemy.is_alive():
				_kill(a.enemy, (to - from).normalized())
			elif i % 7 == 0:
				AudioManager.play_at("arrow_impact", to, -6.0, 0.15)
	if _t > 2.2 and _t - delta <= 2.2:
		_sweep(RANGE, 10.0, 0.05)
	if left == 0 or _t > 6.0:
		if is_instance_valid(_mm):
			_mm.queue_free()
		_arrows.clear()
		_finish()


func _process_line(delta: float) -> void:
	for d in _line:
		if is_instance_valid(d.body):
			d.body.aim = move_toward(d.body.aim, 1.0, delta * 2.5)
	if not _fired and _t > 0.9:
		_fired = true
		var world := get_tree().current_scene
		AudioManager.play("musket_volley", 3.0, 0.0)
		player.add_trauma(0.25)
		for d in _line:
			if is_instance_valid(d.body) and d.body.muzzle:
				var m: Vector3 = d.body.muzzle.global_position
				Effects.muzzle_smoke(world, m, Vector3(0, 0.08, -1), true)
				d.body.kick = 1.0
		Effects.flash_light(world, player.global_position + Vector3(0, 2, -10), Color(1, 0.7, 0.4), 7.0, 18.0, 0.15)
		_sweep(RANGE * 0.8, 10.0, 0.04)
	if _fired and _t > 1.6:
		for d in _line:
			if is_instance_valid(d.body):
				d.body.reload_t = clamp((_t - 1.6) / 1.8, 0.0, 1.0)
	if _t > 4.2:
		for d in _line:
			if is_instance_valid(d.root):
				d.root.queue_free()
		_line.clear()
		_finish()
