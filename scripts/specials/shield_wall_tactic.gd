class_name ShieldWallTactic
extends SpecialAttack
## Kalkan duvarı / Testudo / Kare düzeni / Mızrak duvarı:
## Oyuncunun önünde dost askerlerden bir duvar oluşur ve onunla birlikte ilerler.
## Süre boyunca oyuncu hasar almaz; duvara çarpan düşmanlar mızrak/kılıçla düşürülür.

const DURATION := 7.0

var _t := 0.0
var _wall: Array = []
var _rng := RandomNumberGenerator.new()


func activate() -> void:
	if active:
		return
	active = true
	_t = 0.0
	_rng.randomize()
	player.shield_wall_t = DURATION
	var n := 9 if int(GameState.quality_profile().level) > 0 else 7
	var gun := bool(EraDatabase.get_era(era_id).get("gunpowder", false))
	var weapon := "pike" if tactic_id in ["mizrak_duvari"] else ("musket" if gun and tactic_id == "kare_duzeni" else "spear")
	for i in n:
		var d := AllyFactory.make(get_tree().current_scene, era_id, 1, weapon, false, _rng)
		d["x"] = -6.4 + 12.8 * (float(i) + 0.5) / float(n)
		_wall.append(d)
	AudioManager.play("shield_wall", 0.0, 0.0)
	AudioManager.play("crowd_charge", -6.0, 0.05)
	_place(0.0)


func _place(delta: float) -> void:
	var p0 := player.global_position
	for d in _wall:
		if not is_instance_valid(d.root):
			continue
		d.root.global_position = Vector3(d.x, 0, p0.z - 3.2)
		d.root.rotation.y = 0.0
		d.body.set_run_speed(player.speed * 0.6)
		if d.body.upper_mode == "musket":
			d.body.aim = move_toward(d.body.aim, 1.0, delta * 3.0)


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	_place(delta)
	# Duvara çarpan düşmanlar düşer
	var wall_z := player.global_position.z - 3.2
	for e in get_tree().get_nodes_in_group("enemies"):
		var dz: float = wall_z - e.global_position.z
		if dz < 1.6 and dz > -2.0 and abs(e.global_position.x) < 7.5:
			var best = null
			var bd := 99.0
			for d in _wall:
				var dd: float = abs(d.x - e.global_position.x)
				if dd < bd:
					bd = dd
					best = d
			if best and is_instance_valid(best.body):
				best.body.play_attack()
				if best.body.upper_mode == "musket":
					best.body.kick = 1.0
			AudioManager.play_at("shield_hit", e.global_position, 0.0, 0.1)
			_kill(e, Vector3(0, 0, -1))
	if _t >= DURATION:
		for d in _wall:
			if is_instance_valid(d.root):
				d.root.queue_free()
		_wall.clear()
		_finish()
