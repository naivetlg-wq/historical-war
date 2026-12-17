class_name BarrageTactic
extends SpecialAttack
## Topçu / mancınık atışı. Yolun iki yanında (biraz ileride) batarya kurulur:
## topçular topu doldurur (tokmakla iter), top ateşlenir ve geri teper; gülleler
## ya da mancınık taşları düşmanın üstüne düşer.

const RANGE := 95.0
const BLAST := 6.5

var _guns: Array = []           # {node, barrel/arm, crew, muzzle, base_z}
var _shots: Array = []          # {t_fire, gun, target, node, start, flight, done}
var _t := 0.0
var _stone := false
var _rng := RandomNumberGenerator.new()


func activate() -> void:
	if active:
		return
	active = true
	_t = 0.0
	_rng.randomize()
	_stone = str(tactic.get("projectile", "cannon")) == "stone"
	var p0 := player.global_position
	var world := get_tree().current_scene
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	for i in 2:
		var g := _make_gun(world, battery_spot(i, side), side)
		_guns.append(g)
	open_pip((_guns[0].node.global_position + _guns[1].node.global_position) * 0.5, side,
		tr(str(tactic.get("name", "TOPÇU"))), 1.0 + 6 * 0.42 + 2.2)
	var targets := _ahead(RANGE)
	targets.sort_custom(func(a, b): return a.global_position.z > b.global_position.z)
	var n := 6
	for i in n:
		var tgt = targets[i] if i < targets.size() else null
		var pt := p0 + Vector3(_rng.randf_range(-7, 7), 0, -_rng.randf_range(35.0, 80.0))
		_shots.append({"t_fire": 0.9 + i * 0.42, "gun": _guns[i % 2], "target": tgt, "point": pt, "node": null, "flight": _rng.randf_range(1.5, 1.8), "done": false})
	AudioManager.play("special_ready", -4.0, 0.0)


func _make_gun(world: Node, pos: Vector3, side: float) -> Dictionary:
	var root := Node3D.new()
	world.add_child(root)
	root.global_position = pos
	var aim := Vector3(0, 0, player.global_position.z - 60.0) - pos
	root.rotation.y = atan2(-aim.x, -aim.z)
	var d := {"node": root, "side": side}
	if _stone:
		# Mancınık: çerçeve + dönen kol + karşı ağırlık
		var g := MeshMerger.new()
		var w := Mats.wood(Color(0.38, 0.26, 0.15))
		g.add_part(MeshMerger.box(Vector3(2.2, 0.25, 3.6)), w, Vector3(0, 0.3, 0))
		for sx in [-0.9, 0.9]:
			g.add_part(MeshMerger.box(Vector3(0.18, 3.2, 0.18)), w, Vector3(sx, 1.8, -0.4), Vector3(14, 0, 0))
			g.add_part(MeshMerger.box(Vector3(0.18, 3.2, 0.18)), w, Vector3(sx, 1.8, 0.4), Vector3(-14, 0, 0))
		g.add_part(MeshMerger.cyl(0.08, 0.08, 2.0, 8), Mats.metal(Color(0.3, 0.3, 0.3)), Vector3(0, 3.3, 0), Vector3(0, 0, 90))
		var mi := MeshInstance3D.new()
		mi.mesh = g.build()
		root.add_child(mi)
		var arm := Node3D.new()
		arm.position = Vector3(0, 3.3, 0)
		root.add_child(arm)
		var ag := MeshMerger.new()
		ag.add_part(MeshMerger.box(Vector3(0.22, 0.22, 5.0)), w, Vector3(0, 0, 0.8))
		ag.add_part(MeshMerger.box(Vector3(1.0, 1.0, 1.0)), Mats.plain(Color(0.35, 0.33, 0.3)), Vector3(0, -0.4, -1.5))
		var ami := MeshInstance3D.new()
		ami.mesh = ag.build()
		arm.add_child(ami)
		arm.rotation.x = 0.9
		d["arm"] = arm
		d["muzzle_local"] = Vector3(0, 6.0, -1.0)
	else:
		var mi2 := MeshInstance3D.new()
		mi2.mesh = PropLibrary.get_mesh("cannon")
		root.add_child(mi2)
		d["barrel"] = mi2
		d["muzzle_local"] = Vector3(0, 1.1, -1.75)
	# Topçu: tokmakla (harbi) topu doldurur
	var crew := AllyFactory.make(root, era_id, 0, "spear", false, _rng)
	crew.root.position = Vector3(-side * 1.1, 0, -1.6 if not _stone else 1.6)
	crew.root.rotation.y = side * PI * 0.5
	d["crew"] = crew
	hide_from_main(root)
	return d


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	# Topçuların doldurma hareketi
	for g in _guns:
		if is_instance_valid(g.node) and is_instance_valid(g.crew.body):
			if fmod(_t, 0.84) < delta:
				g.crew.body.play_attack()
			if g.has("barrel"):
				g.barrel.position.z = move_toward(g.barrel.position.z, 0.0, delta * 1.2)
			if g.has("arm"):
				g.arm.rotation.x = move_toward(g.arm.rotation.x, 0.9, delta * 1.5)
	var all_done := true
	for s in _shots:
		if s.done:
			continue
		all_done = false
		if s.node == null:
			if _t >= s.t_fire:
				_fire(s)
			continue
		var tt: float = (_t - float(s.t_fire)) / float(s.flight)
		var end := _target_pos(s)
		if tt >= 1.0:
			s.done = true
			if is_instance_valid(s.node):
				s.node.queue_free()
			_impact(end)
			continue
		var start: Vector3 = s.start
		var mid := (start + end) * 0.5 + Vector3(0, 18.0 if not _stone else 24.0, 0)
		s.node.global_position = start.lerp(mid, tt).lerp(mid.lerp(end, tt), tt)
		if _stone:
			s.node.rotate_x(delta * 6.0)
		if not s.get("whistled", false) and tt > 0.5:
			s["whistled"] = true
			AudioManager.play_at("shell_whistle" if not _stone else "stone_whoosh", end + Vector3(0, 6, 0), 0.0, 0.1)
	if all_done and _t > 1.0:
		_sweep(RANGE, 10.0, 0.08)
		for g in _guns:
			if is_instance_valid(g.node):
				var n: Node3D = g.node
				get_tree().create_timer(4.0).timeout.connect(func(): if is_instance_valid(n): n.queue_free())
		_guns.clear()
		_shots.clear()
		_finish()


func _target_pos(s: Dictionary) -> Vector3:
	var t = s.target
	if t != null and is_instance_valid(t):
		var p: Vector3 = t.global_position
		p.y = 0.0
		s["point"] = p
	return s.point


func _fire(s: Dictionary) -> void:
	var g: Dictionary = s.gun
	var world := get_tree().current_scene
	var start: Vector3 = g.node.global_transform * g.muzzle_local if is_instance_valid(g.node) else player.global_position + Vector3(0, 3, -20)
	s.start = start
	var ball := MeshInstance3D.new()
	if _stone:
		ball.mesh = Projectiles.mesh("stone")
		AudioManager.play_at("trebuchet", start, 4.0, 0.1)
		if g.has("arm"):
			g.arm.rotation.x = -1.3
	else:
		ball.mesh = MeshMerger.sphere(0.2, 10, 6)
		ball.material_override = Mats.metal(Color(0.12, 0.12, 0.12), 0.5)
		AudioManager.play_at("cannon_fire", start, 6.0, 0.12)
		Effects.flash_light(world, start, Color(1, 0.6, 0.3), 8.0, 25.0, 0.25)
		Effects.muzzle_smoke(world, start, Vector3(0, 0.15, -1), true)
		Effects.burst(world, start, {"kind": "smoke", "amount": 14, "life": 3.0, "size": 2.0, "dir": Vector3(0, 0.3, -1), "spread": 30.0, "vmin": 2.0, "vmax": 6.0, "damp": 2.0,
			"colors": Effects._gradient([Color(0.9, 0.88, 0.85, 0.0), Color(0.85, 0.83, 0.8, 0.6), Color(0.8, 0.8, 0.8, 0.0)], [0.0, 0.1, 1.0])})
		if g.has("barrel"):
			g.barrel.position.z = 0.7
	player.add_trauma(0.08)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.layers = PIP_LAYER
	world.add_child(ball)
	ball.global_position = start
	s.node = ball


func _impact(pos: Vector3) -> void:
	var world := get_tree().current_scene
	if _stone:
		Effects.dust(world, pos + Vector3(0, 0.3, 0))
		Effects.burst(world, pos + Vector3(0, 0.5, 0), {"kind": "smoke", "amount": 14, "life": 2.0, "size": 2.2, "dir": Vector3.UP, "spread": 70.0, "vmin": 2.0, "vmax": 5.0, "damp": 2.0,
			"colors": Effects._gradient([Color(0.5, 0.42, 0.32, 0.8), Color(0.45, 0.4, 0.32, 0.0)])})
		AudioManager.play_at("stone_impact", pos, 6.0, 0.1)
	else:
		Effects.explosion(world, pos, 1.0)
		AudioManager.play_at("explosion", pos, 6.0, 0.12)
	var d := pos.distance_to(player.global_position)
	player.add_trauma(clamp(1.0 - d / 60.0, 0.12, 0.6))
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(pos) <= BLAST:
			e.kill_by_explosion(pos)
