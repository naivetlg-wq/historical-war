class_name Cannon
extends Node3D
## Sahra topu: kanatta durur, kendi başına düşman kalabalığına ateş eder.
## Gülle yay çizerek uçar, düştüğü yerde patlar (toz, ateş, duman).
## Kendi topumuzun güllesi bize (kahramana ve askerlerimize) zarar vermez.

var battle: Node
var team := 0
var power := 1.0
var mortar := false            # humbaracı: yüksek yaylı atış
var unit_type := "topcu"
var _reload := 0.0
var _rng := RandomNumberGenerator.new()
var _barrel: Node3D
var _carriage: Node3D
var _recoil := 0.0
var _crew: Array = []
var _balls: Array = []         # [node, from, to, t, dur, arc]

const BRONZE := Color(0.62, 0.45, 0.2)
const WOOD := Color(0.32, 0.2, 0.11)


func setup(b: Node, t: int, pw: float, outfit: String, seed_: int, type := "topcu") -> void:
	battle = b
	team = t
	power = pw
	unit_type = type
	mortar = type == "humbaraci"
	_rng.seed = seed_
	_reload = _rng.randf_range(3.0, 7.0)
	_carriage = Node3D.new()
	add_child(_carriage)
	var wood := StandardMaterial3D.new(); wood.albedo_color = WOOD; wood.roughness = 0.9
	var bronze := StandardMaterial3D.new(); bronze.albedo_color = BRONZE; bronze.metallic = 0.7; bronze.roughness = 0.35
	var iron := StandardMaterial3D.new(); iron.albedo_color = Color(0.15, 0.15, 0.15); iron.metallic = 0.6; iron.roughness = 0.5
	# kundak
	var trail := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.45, 0.22, 2.2)
	trail.mesh = bm
	trail.material_override = wood
	trail.position = Vector3(0, 0.35, 0.55)
	trail.rotation.x = -0.18
	_carriage.add_child(trail)
	# tekerlekler
	for sx in [-0.42, 0.42]:
		var w := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.48; cm.bottom_radius = 0.48; cm.height = 0.1; cm.radial_segments = 14
		w.mesh = cm
		w.material_override = wood
		w.rotation.z = PI * 0.5
		w.position = Vector3(sx, 0.48, -0.1)
		_carriage.add_child(w)
		var hub := MeshInstance3D.new()
		var hm := CylinderMesh.new(); hm.top_radius = 0.09; hm.bottom_radius = 0.09; hm.height = 0.16
		hub.mesh = hm
		hub.material_override = iron
		hub.rotation.z = PI * 0.5
		hub.position = Vector3(sx * 1.08, 0.48, -0.1)
		_carriage.add_child(hub)
	# namlu
	_barrel = Node3D.new()
	_barrel.position = Vector3(0, 0.78, -0.1)
	_carriage.add_child(_barrel)
	var bar := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	var big: bool = type in ["balyemez", "sahra_topu"]
	bc.top_radius = 0.11 if not mortar else 0.22
	bc.bottom_radius = 0.2 if not mortar else 0.26
	bc.height = (2.1 if big else 1.6) if not mortar else 0.8
	bc.radial_segments = 14
	bar.mesh = bc
	bar.material_override = bronze if type != "sahra_topu" else iron
	bar.rotation.x = -PI * 0.5
	bar.position = Vector3(0, 0, -bc.height * 0.35)
	_barrel.add_child(bar)
	_barrel.rotation.x = 0.12 if not mortar else 0.8
	# topçular
	for i in 2:
		var h := Humanoid.new()
		add_child(h)
		h.build(outfit, _rng, "sword")
		h.position = Vector3(-0.9 if i == 0 else 0.9, 0, 0.9 + i * 0.4)
		h.rotation.y = 0.3 if i == 0 else -0.3
		if h.weapon_node:
			h.weapon_node.visible = false
		_crew.append(h)


func _process(delta: float) -> void:
	if battle == null:
		return
	_recoil = move_toward(_recoil, 0.0, delta * 0.6)
	_carriage.position.z = _recoil
	_update_balls(delta)
	if not battle.started or battle.ended:
		return
	_reload -= delta
	if _reload > 0.0:
		return
	var tgt := _pick_target()
	if tgt == Vector3.INF:
		_reload = 1.0
		return
	_reload = _rng.randf_range(6.0, 9.0) if unit_type != "sahra_topu" else _rng.randf_range(4.0, 5.5)
	_fire(tgt)


## Düşmanın en kalabalık yerine nişan alır
func _pick_target() -> Vector3:
	var best := Vector3.INF
	var bs := -1.0
	for u in battle.units:
		if u.team == team or not u.alive:
			continue
		var d: float = global_position.distance_to(u.global_position)
		if d < 14.0 or d > (130.0 if not mortar else 90.0):
			continue
		var n := 0
		for o in battle.units:
			if o.team != team and o.alive and o.global_position.distance_to(u.global_position) < 4.0:
				n += 1
		var sc := float(n) - d * 0.01 + _rng.randf() * 0.8
		if sc > bs:
			bs = sc
			best = u.global_position
	return best


func _fire(tgt: Vector3) -> void:
	var to := tgt - global_position
	to.y = 0.0
	rotation.y = atan2(-to.x, -to.z)
	var d := to.length()
	# isabet sapması: uzaklıkla artar
	var spread := 1.2 + d * 0.035
	tgt += Vector3(_rng.randf_range(-spread, spread), 0, _rng.randf_range(-spread, spread))
	tgt.y = battle.world.height_at(tgt.x, tgt.z)
	var muzzle: Vector3 = _barrel.global_position + (-global_transform.basis.z) * (1.3 if not mortar else 0.5) + Vector3(0, 0.15, 0)
	_recoil = 0.45
	for h in _crew:
		h.flinch(_rng.randf_range(-1.0, 1.0))
	_muzzle_fx(muzzle)
	battle.sfx_at("cannon_fire", global_position, 8.0, _rng.randf_range(0.9, 1.05))
	if battle.hero and global_position.distance_to(battle.hero.global_position) < 25.0:
		battle.rig.shake = maxf(battle.rig.shake, 0.35)
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.14 if not mortar else 0.2; sm.height = sm.radius * 2.0; sm.radial_segments = 8; sm.rings = 4
	ball.mesh = sm
	var mm := StandardMaterial3D.new(); mm.albedo_color = Color(0.08, 0.08, 0.08)
	if mortar:
		mm.emission_enabled = true; mm.emission = Color(1.0, 0.5, 0.1); mm.emission_energy_multiplier = 1.5
	ball.material_override = mm
	battle.add_child(ball)
	ball.global_position = muzzle
	var dur := (d / 55.0 + 0.35) if not mortar else (1.8 + d / 60.0)
	var arc := (d * 0.07) if not mortar else (d * 0.45 + 8.0)
	_balls.append([ball, muzzle, tgt, 0.0, dur, arc])


func _update_balls(delta: float) -> void:
	for b in _balls.duplicate():
		b[3] = float(b[3]) + delta
		var k: float = clampf(float(b[3]) / float(b[4]), 0.0, 1.0)
		var p: Vector3 = (b[1] as Vector3).lerp(b[2], k)
		p.y += float(b[5]) * 4.0 * k * (1.0 - k)
		(b[0] as Node3D).global_position = p
		if k >= 1.0:
			_balls.erase(b)
			(b[0] as Node3D).queue_free()
			_explode(b[2])


func _explode(at: Vector3) -> void:
	var r := 3.0 if not mortar else 3.8
	battle.cannon_impact(self, at, r, (62.0 if not mortar else 55.0) * power)
	_impact_fx(at)
	battle.sfx_at("cannon_fire", at, 4.0, _rng.randf_range(0.55, 0.7))


# ------------------------------------------------------------------ efektler
static func _particles(parent: Node, at: Vector3, amount: int, life: float, col_a: Color, col_b: Color, vel: Vector2, spread: float,
		grav: float, size: Vector2, unshaded := true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = life
	p.direction = Vector3(0, 1, 0)
	p.spread = spread
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.gravity = Vector3(0, grav, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4)); curve.add_point(Vector2(0.3, 1.0)); curve.add_point(Vector2(1, 1.4))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, col_a)
	g.set_color(1, Color(col_b.r, col_b.g, col_b.b, 0.0))
	p.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _soft_tex()
	q.material = m
	p.mesh = q
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(life + 0.5, false).timeout.connect(p.queue_free)
	return p


static var _tex: Texture2D

static func _soft_tex() -> Texture2D:
	if _tex:
		return _tex
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_tex = ImageTexture.create_from_image(img)
	return _tex


static func flash(parent: Node, at: Vector3, col: Color, energy: float, rng: float, time: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	parent.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, time)
	tw.tween_callback(l.queue_free)


func _muzzle_fx(at: Vector3) -> void:
	var fwd := -global_transform.basis.z
	flash(battle, at, Color(1.0, 0.7, 0.35), 6.0, 9.0, 0.25)
	# ateş topu
	var f := _particles(battle, at, 10, 0.25, Color(1.0, 0.85, 0.45, 1.0), Color(1.0, 0.3, 0.05), Vector2(2.0, 5.0), 25.0, 0.0, Vector2(0.6, 1.1))
	f.direction = fwd
	# beyaz barut dumanı (öne doğru yayılır, yavaş kalkar)
	var s := _particles(battle, at, 22, 3.2, Color(0.88, 0.86, 0.82, 0.75), Color(0.8, 0.78, 0.74), Vector2(1.5, 4.5), 30.0, 0.4, Vector2(1.2, 2.4), false)
	s.direction = fwd + Vector3(0, 0.25, 0)


func _impact_fx(at: Vector3) -> void:
	flash(battle, at + Vector3(0, 1, 0), Color(1.0, 0.6, 0.25), 8.0, 12.0, 0.35)
	# alev patlaması
	_particles(battle, at + Vector3(0, 0.4, 0), 16, 0.45, Color(1.0, 0.8, 0.35, 1.0), Color(0.9, 0.25, 0.05), Vector2(3.0, 7.0), 70.0, 0.0, Vector2(1.0, 2.0))
	# toprak ve kum fışkırması
	_particles(battle, at, 34, 1.3, Color(0.55, 0.45, 0.32, 1.0), Color(0.5, 0.42, 0.3), Vector2(5.0, 11.0), 35.0, -14.0, Vector2(0.25, 0.6), false)
	# koyu duman sütunu
	_particles(battle, at + Vector3(0, 0.6, 0), 20, 4.0, Color(0.25, 0.23, 0.21, 0.8), Color(0.45, 0.43, 0.4), Vector2(1.0, 3.0), 20.0, 0.8, Vector2(1.6, 3.2), false)
	# yerde kararmış iz
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(3.0, 3.0); qm.orientation = PlaneMesh.FACE_Y
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft_tex()
	m.albedo_color = Color(0.12, 0.1, 0.08, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material_override = m
	battle.add_child(q)
	q.global_position = at + Vector3(0, 0.05, 0)
