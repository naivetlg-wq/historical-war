class_name OttomanCannon
extends SpecialAttack
## OSMANLI ÖZEL SALDIRISI: TOP ATIŞI
## Arkadaki Osmanlı topçu bataryası art arda ateş eder, gülleler havada
## ıslık çalarak düşmanların üzerine düşer ve patlar. Sonunda ekranda
## (önde) hayatta kalan düşman bırakılmaz.

const RANGE := 95.0
const BLAST_RADIUS := 7.5
const MAX_SHELLS := 6

var _shells: Array = []
var _t := 0.0
var _salvo_times: Array = []
var _sweep_done := false


func activate() -> void:
	if active:
		return
	active = true
	_t = 0.0
	_sweep_done = false
	_shells.clear()

	var targets: Array = spawner.enemies_ahead(RANGE)
	targets.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	var points: Array = []
	for e in targets:
		if points.size() >= MAX_SHELLS:
			break
		points.append(e)
	# En az 5 gülle: boş kalan yerlere yolun ilerisine düşer
	while points.size() < 5:
		points.append(player.global_position + Vector3(randf_range(-7, 7), 0, -randf_range(18.0, 70.0)))

	for i in points.size():
		var fire_at := 0.15 + i * 0.22
		_salvo_times.append(fire_at)
		_shells.append({
			"target": points[i],
			"fire_at": fire_at,
			"flight": randf_range(1.05, 1.35),
			"node": null,
			"start": Vector3.ZERO,
			"done": false,
			"whistled": false,
		})
	AudioManager.play("special_ready", -4.0, 0.0)


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	var all_done := true
	for s in _shells:
		if s.done:
			continue
		all_done = false
		if s.node == null:
			if _t >= s.fire_at:
				_launch(s)
			continue
		var tt: float = (_t - s.fire_at) / s.flight
		var end := _target_pos(s)
		if not s.whistled and tt > 0.45:
			s.whistled = true
			AudioManager.play_at("shell_whistle", end + Vector3(0, 8, 0), 2.0, 0.1)
		if tt >= 1.0:
			_impact(s, end)
			continue
		# Parabolik yörünge
		var start: Vector3 = s.start
		var mid := (start + end) * 0.5 + Vector3(0, 22.0, 0)
		var p := start.lerp(mid, tt).lerp(mid.lerp(end, tt), tt)
		s.node.global_position = p
	if all_done and not _sweep_done:
		_sweep_done = true
		_final_sweep()
		_finish()


func _target_pos(s: Dictionary) -> Vector3:
	var t = s.target
	if t is Vector3:
		return t
	if is_instance_valid(t):
		var p: Vector3 = t.global_position
		p.y = 0.0
		s["last"] = p
		return p
	return s.get("last", player.global_position + Vector3(0, 0, -30))


func _launch(s: Dictionary) -> void:
	var world := get_tree().current_scene
	# Batarya oyuncunun arkasında, sol ve sağ tepelerde
	var side := -1.0 if randf() < 0.5 else 1.0
	var start := player.global_position + Vector3(side * randf_range(10, 22), 6.0, randf_range(25, 40))
	s.start = start
	AudioManager.play("cannon_fire", -2.0, 0.12)
	player.add_trauma(0.18)
	Effects.flash_light(world, start, Color(1, 0.6, 0.3), 8.0, 40.0, 0.3)

	var ball := MeshInstance3D.new()
	ball.mesh = MeshMerger.sphere(0.2, 10, 6)
	ball.material_override = Mats.metal(Color(0.12, 0.12, 0.12), 0.5)
	world.add_child(ball)
	ball.global_position = start
	var trail := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	q.material = Effects.particle_material("smoke")
	trail.mesh = q
	trail.amount = 24
	trail.lifetime = 0.9
	trail.local_coords = false
	trail.spread = 10.0
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 0.3
	trail.gravity = Vector3(0, 0.4, 0)
	trail.scale_amount_curve = Effects._curve(0.4, 1.0, 1.8)
	trail.color_ramp = Effects._gradient([Color(1, 0.7, 0.3, 0.8), Color(0.4, 0.38, 0.36, 0.5), Color(0.5, 0.5, 0.5, 0.0)], [0.0, 0.15, 1.0])
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.add_child(trail)
	s.node = ball


func _impact(s: Dictionary, pos: Vector3) -> void:
	s.done = true
	if is_instance_valid(s.node):
		s.node.queue_free()
	_explode(pos)


func _explode(pos: Vector3) -> void:
	var world := get_tree().current_scene
	Effects.explosion(world, pos, 1.0)
	AudioManager.play_at("explosion", pos, 6.0, 0.12)
	var d := pos.distance_to(player.global_position)
	player.add_trauma(clamp(1.0 - d / 60.0, 0.15, 0.7))
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(pos) <= BLAST_RADIUS:
			e.kill_by_explosion(pos)


## Gülleler bittikten sonra önde kalan düşmanları da temizler.
## Telefon donmasın diye her düşmana ayrı büyük patlama yerine en fazla 2
## ek patlama + kalanlar için zaman içine yayılmış küçük toz/kan efekti.
func _final_sweep() -> void:
	var left: Array = spawner.enemies_ahead(RANGE).filter(func(e): return is_instance_valid(e) and e.is_alive())
	var big := 0
	var delay := 0.0
	for e in left:
		if not (is_instance_valid(e) and e.is_alive()):
			continue
		if big < 2:
			big += 1
			_explode(e.global_position)
		else:
			delay += 0.09
			var en = e
			get_tree().create_timer(delay).timeout.connect(func():
				if is_instance_valid(en) and en.is_alive():
					var w := get_tree().current_scene
					Effects.dust(w, en.global_position + Vector3(0, 0.3, 0))
					en.kill_by_explosion(en.global_position + Vector3(randf_range(-1, 1), 0, -1.5)))
