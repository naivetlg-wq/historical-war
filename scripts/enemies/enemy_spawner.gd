class_name EnemySpawner
extends Node3D
## Düşmanları oyuncunun önünde üretir. İlerledikçe:
## - daha sık ve daha kalabalık gruplar gelir,
## - yeni düşman türleri açılır (zırhlı, kumandan...),
## - düşmanlar biraz daha dayanıklı ve hızlı olur.

signal enemy_killed(enemy: Enemy, headshot: bool)

const SPAWN_MIN_AHEAD := 55.0
const SPAWN_MAX_AHEAD := 85.0
const DESPAWN_BEHIND := 10.0
const LEVEL_DISTANCE := 120.0    # her 120 m'de zorluk 1 artar

var player: Player
var era: Dictionary
var max_alive := 12
var enabled := true
var _timer := 2.0
var _rng := RandomNumberGenerator.new()
var _queue: Array = []        # telefonda takılma olmasın diye her karede en fazla bir asker doğar


func setup(p: Player, era_data: Dictionary) -> void:
	player = p
	era = era_data
	max_alive = int(GameState.quality_profile().max_enemies)
	_rng.randomize()


func difficulty() -> float:
	return player.distance / LEVEL_DISTANCE


func _process(delta: float) -> void:
	if player == null:
		return
	_despawn_behind()
	if not enabled or not player.alive:
		_queue.clear()
		return
	if not _queue.is_empty():
		var q: Array = _queue.pop_front()
		var p: Vector3 = q[1]
		p.z = min(p.z, player.global_position.z - SPAWN_MIN_AHEAD + 8.0)
		spawn(q[0], p, q[2])
	_timer -= delta
	if _timer > 0.0:
		return
	var lvl := difficulty()
	_timer = max(0.4, 2.1 - lvl * 0.17) * _rng.randf_range(0.7, 1.3)
	var alive := get_tree().get_nodes_in_group("enemies").size() + _queue.size()
	var cap: int = max_alive + mini(6, int(lvl))
	if alive >= cap:
		return
	var group_size := 1
	var r := _rng.randf()
	if r < 0.12 + lvl * 0.06:
		group_size = _rng.randi_range(3, 4 + int(lvl / 2.0))
	elif r < 0.45 + lvl * 0.03:
		group_size = 2
	group_size = min(group_size, cap - alive)
	var center_x := _rng.randf_range(-6.0, 6.0)
	var z := player.global_position.z - _rng.randf_range(SPAWN_MIN_AHEAD, SPAWN_MAX_AHEAD)
	for n in group_size:
		var pos := Vector3(clamp(center_x + _rng.randf_range(-3.0, 3.0), -8.0, 8.0), 0.0, z - _rng.randf_range(0.0, 6.0))
		_queue.append([_pick_type(lvl), pos, lvl])


func _pick_type(lvl: float) -> String:
	var ids: Array = era.get("enemy_types", ["piyade"])
	var total := 0.0
	var weights := []
	for id in ids:
		var d := EraDatabase.get_enemy_type(id)
		var w := 0.0
		if lvl >= float(d.min_level):
			w = float(d.weight)
			# Zor türlerin oranı ilerledikçe artar
			if float(d.min_level) > 0:
				w *= 1.0 + (lvl - float(d.min_level)) * 0.4
		weights.append(w)
		total += w
	var pick := _rng.randf() * total
	for i in ids.size():
		pick -= weights[i]
		if pick <= 0.0:
			return ids[i]
	return ids[0]


func spawn(type_id: String, pos: Vector3, lvl: float) -> Enemy:
	var e := Enemy.new()
	e.name = "Enemy_%s_%d" % [type_id, Time.get_ticks_msec()]
	add_child(e)
	e.global_position = pos
	e.setup(type_id, player, _rng, lvl)
	e.rotation.y = PI
	e.killed.connect(func(en, hs): enemy_killed.emit(en, hs))
	return e


func _despawn_behind() -> void:
	for e in get_children():
		if e is Enemy and e.global_position.z > player.global_position.z + DESPAWN_BEHIND:
			e.queue_free()


## Ekrandaki (önündeki) canlı düşmanlar – özel saldırılar için.
func enemies_ahead(max_dist: float) -> Array:
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		var dz: float = player.global_position.z - e.global_position.z
		if dz > -3.0 and dz < max_dist:
			out.append(e)
	return out
