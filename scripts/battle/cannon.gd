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
var dead := false              # topçuların hepsi öldü: top susar
var _kill_t := 0.0
var _balls: Array = []         # [node, from, to, t, dur, arc]

const BRONZE := Color(0.62, 0.45, 0.2)
const WOOD := Color(0.32, 0.2, 0.11)


func setup(b: Node, t: int, pw: float, outfit: String, seed_: int, type := "topcu") -> void:
	battle = b
	team = t
	power = pw
	unit_type = type
	mortar = type == "humbaraci" or type == "mancinik"
	_rng.seed = seed_
	_reload = _rng.randf_range(3.0, 7.0)
	_carriage = Node3D.new()
	add_child(_carriage)
	var wood := StandardMaterial3D.new(); wood.albedo_color = WOOD; wood.roughness = 0.9
	var bronze := StandardMaterial3D.new(); bronze.albedo_color = BRONZE; bronze.metallic = 0.7; bronze.roughness = 0.35
	var iron := StandardMaterial3D.new(); iron.albedo_color = Color(0.15, 0.15, 0.15); iron.metallic = 0.6; iron.roughness = 0.5
	if type == "mancinik":
		_build_trebuchet(wood, iron)
		_add_crew(outfit)
		return
	var big: bool = type in ["balyemez", "sahra_topu"]
	var L: float = (2.3 if big else 1.8) if not mortar else 0.9
	# kundak: iki yan tahta ve uzun kuyruk
	for sx in [-0.2, 0.2]:
		var ch := MeshInstance3D.new()
		var cbm := BoxMesh.new(); cbm.size = Vector3(0.09, 0.42, 1.3)
		ch.mesh = cbm
		ch.material_override = wood
		ch.position = Vector3(sx, 0.62, 0.1)
		ch.rotation.x = -0.12
		_carriage.add_child(ch)
	var trail := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.26, 0.16, 1.9)
	trail.mesh = bm
	trail.material_override = wood
	trail.position = Vector3(0, 0.3, 1.25)
	trail.rotation.x = -0.28
	_carriage.add_child(trail)
	var axle := MeshInstance3D.new()
	var am := CylinderMesh.new(); am.top_radius = 0.05; am.bottom_radius = 0.05; am.height = 1.05
	axle.mesh = am
	axle.material_override = iron
	axle.rotation.z = PI * 0.5
	axle.position = Vector3(0, 0.5, -0.1)
	_carriage.add_child(axle)
	# tekerlekler: demir çember, göbek ve parmaklar
	for sx in [-0.46, 0.46]:
		var wheel := Node3D.new()
		wheel.position = Vector3(sx, 0.5, -0.1)
		_carriage.add_child(wheel)
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new(); tm.inner_radius = 0.43; tm.outer_radius = 0.5; tm.rings = 20; tm.ring_segments = 6
		rim.mesh = tm
		rim.material_override = wood
		rim.rotation.z = PI * 0.5
		wheel.add_child(rim)
		var tire := MeshInstance3D.new()
		var tm2 := TorusMesh.new(); tm2.inner_radius = 0.49; tm2.outer_radius = 0.52; tm2.rings = 20; tm2.ring_segments = 4
		tire.mesh = tm2
		tire.material_override = iron
		tire.rotation.z = PI * 0.5
		wheel.add_child(tire)
		var hub := MeshInstance3D.new()
		var hm := CylinderMesh.new(); hm.top_radius = 0.09; hm.bottom_radius = 0.11; hm.height = 0.2
		hub.mesh = hm
		hub.material_override = iron
		hub.rotation.z = PI * 0.5
		wheel.add_child(hub)
		for k in 10:
			var sp := MeshInstance3D.new()
			var sm2 := BoxMesh.new(); sm2.size = Vector3(0.035, 0.44, 0.05)
			sp.mesh = sm2
			sp.material_override = wood
			var ang := TAU * k / 10.0
			sp.position = Vector3(0, cos(ang) * 0.24, sin(ang) * 0.24)
			sp.rotation.x = -ang
			wheel.add_child(sp)
	# namlu: konik gövde, takviye halkaları, ağız kabarıklığı ve kuyruk topuzu
	_barrel = Node3D.new()
	_barrel.position = Vector3(0, 0.86, -0.05)
	_carriage.add_child(_barrel)
	var bmat: Material = bronze if type != "sahra_topu" else iron
	var body := Node3D.new()
	body.rotation.x = -PI * 0.5
	_barrel.add_child(body)
	var bar := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.12 if not mortar else 0.24
	bc.bottom_radius = 0.2 if not mortar else 0.27
	bc.height = L
	bc.radial_segments = 16
	bar.mesh = bc
	bar.material_override = bmat
	bar.position = Vector3(0, L * 0.35, 0)
	body.add_child(bar)
	for k in 3:
		var ring := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		var rt := float(k) / 3.0
		rc.top_radius = lerpf(0.215, 0.14, rt) + 0.025
		rc.bottom_radius = rc.top_radius
		rc.height = 0.07
		rc.radial_segments = 16
		ring.mesh = rc
		ring.material_override = bmat
		ring.position = Vector3(0, L * 0.35 - L * 0.42 + rt * L * 0.75, 0)
		body.add_child(ring)
	var muzzle := MeshInstance3D.new()
	var mc := CylinderMesh.new()
	mc.top_radius = bc.top_radius + 0.05; mc.bottom_radius = bc.top_radius + 0.02; mc.height = 0.16; mc.radial_segments = 16
	muzzle.mesh = mc
	muzzle.material_override = bmat
	muzzle.position = Vector3(0, L * 0.35 + L * 0.5 - 0.08, 0)
	body.add_child(muzzle)
	var knob := MeshInstance3D.new()
	var kn := SphereMesh.new(); kn.radius = 0.1; kn.height = 0.2
	knob.mesh = kn
	knob.material_override = bmat
	knob.position = Vector3(0, L * 0.35 - L * 0.5 - 0.06, 0)
	body.add_child(knob)
	_barrel.rotation.x = 0.1 if not mortar else 0.8
	# yanda cephane sandığı ve gülle yığını
	var box := MeshInstance3D.new()
	var bxm := BoxMesh.new(); bxm.size = Vector3(0.6, 0.35, 0.45)
	box.mesh = bxm
	box.material_override = wood
	box.position = Vector3(1.35, 0.18, 0.9)
	add_child(box)
	var ballm := SphereMesh.new(); ballm.radius = 0.1; ballm.height = 0.2; ballm.radial_segments = 8; ballm.rings = 4
	for k in 4:
		var bl := MeshInstance3D.new()
		bl.mesh = ballm
		bl.material_override = iron
		bl.position = Vector3(1.2 + (k % 2) * 0.2 + (0.1 if k == 3 else 0.0), 0.1 + (0.16 if k == 3 else 0.0), 1.45 + (k / 2) * 0.2 * (0 if k == 3 else 1))
		add_child(bl)
	_add_crew(outfit)


var _home: Array = []          # topçuların bekleme yerleri

func _add_crew(outfit: String) -> void:
	# topçular: biri doldurur (tokmakçı), biri fitille ateşler; mancınıkta ikisi taş taşır
	var tre := unit_type == "mancinik"
	for i in 2:
		var h := Humanoid.new()
		add_child(h)
		h.build(outfit, _rng, "sword")
		var hp := Vector3(-0.9 if i == 0 else 0.9, 0, 0.9 + i * 0.4) if not tre else Vector3(-1.4 + i * 2.8, 0, 2.6)
		h.position = hp
		h.rotation.y = 0.3 if i == 0 else -0.3
		if h.weapon_node:
			h.weapon_node.visible = false
		_crew.append(h)
		_home.append(hp)
	_props(tre)


## Yanındaki aletler: gülle yığını, barut fıçısı, tokmak; mancınıkta taş yığını
func _props(tre: bool) -> void:
	var iron := StandardMaterial3D.new(); iron.albedo_color = Color(0.12, 0.12, 0.12); iron.metallic = 0.5
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color(0.4, 0.27, 0.15)
	var stone_m := StandardMaterial3D.new(); stone_m.albedo_color = Color(0.55, 0.52, 0.48)
	if tre:
		for k in 7:
			var r := MeshInstance3D.new()
			var sm := SphereMesh.new(); sm.radius = 0.32; sm.height = 0.55; sm.radial_segments = 6; sm.rings = 3
			r.mesh = sm; r.material_override = stone_m
			r.position = Vector3(2.6 + (k % 3) * 0.55 - 0.5, 0.25 + (k / 3) * 0.4, 1.6 + (k % 2) * 0.4)
			add_child(r)
		return
	# gülle piramidi
	var bi := 0
	for layer in 3:
		for x in 3 - layer:
			for z in 3 - layer:
				var b := MeshInstance3D.new()
				var sm2 := SphereMesh.new(); sm2.radius = 0.11; sm2.height = 0.22; sm2.radial_segments = 6; sm2.rings = 3
				b.mesh = sm2; b.material_override = iron
				b.position = Vector3(1.3 + x * 0.22 + layer * 0.11, 0.11 + layer * 0.18, 1.7 + z * 0.22 + layer * 0.11)
				add_child(b)
				bi += 1
	# barut fıçıları
	for k in 2:
		var f := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.22; cm.bottom_radius = 0.22; cm.height = 0.55; cm.radial_segments = 8
		f.mesh = cm; f.material_override = wood
		f.position = Vector3(-1.5 - k * 0.5, 0.28, 2.0)
		add_child(f)
	# yere yaslı tokmak
	var rm := MeshInstance3D.new()
	var rcm := CylinderMesh.new(); rcm.top_radius = 0.03; rcm.bottom_radius = 0.03; rcm.height = 2.4; rcm.radial_segments = 5
	rm.mesh = rcm; rm.material_override = wood
	rm.position = Vector3(-1.1, 0.5, 1.6); rm.rotation = Vector3(0.0, 0.0, 1.25)
	add_child(rm)


## Atıştan sonra doldurma: tokmakçı namlunun ağzına gider, üç kez tokmaklar, döner.
## Mancınıkta iki kişi taş yığınından taşı alıp sapana koyar.
func _crew_cycle() -> void:
	if _crew.size() < 2:
		return
	var tre := unit_type == "mancinik"
	var L: float = 2.3 if unit_type in ["balyemez", "sahra_topu"] else 1.8
	for i in _crew.size():
		var h: Humanoid = _crew[i]
		if h.get_meta("dead", false):
			continue
		var tw := create_tween()
		h.set_meta("tw", tw)
		if tre:
			var pile := Vector3(2.4 - i * 0.4, 0, 1.9)
			var sling := Vector3(-0.3 + i * 0.6, 0, -3.6)
			tw.tween_callback(func(): h.set_run_speed(1.4))
			tw.tween_property(h, "position", pile, 1.6)
			tw.tween_callback(func(): h.set_run_speed(0.0); h.play_attack())
			tw.tween_interval(0.8)
			tw.tween_callback(func(): h.set_run_speed(1.0))
			tw.tween_property(h, "position", sling, 2.6)
			tw.tween_callback(func(): h.set_run_speed(0.0); h.play_attack())
			tw.tween_interval(0.9)
			tw.tween_callback(func(): h.set_run_speed(1.2))
			tw.tween_property(h, "position", _home[i], 2.0)
			tw.tween_callback(func(): h.set_run_speed(0.0))
		elif i == 0:
			var front := Vector3(-0.55, 0, -L - 0.45)
			tw.tween_interval(0.6)
			tw.tween_callback(func(): h.set_run_speed(1.3))
			tw.tween_property(h, "position", front, 1.4)
			tw.tween_callback(func(): h.set_run_speed(0.0))
			for k in 3:
				tw.tween_callback(func(): h.play_attack())
				tw.tween_property(h, "position", front + Vector3(0, 0, 0.35), 0.35)
				tw.tween_property(h, "position", front, 0.35)
			tw.tween_callback(func(): h.set_run_speed(1.2))
			tw.tween_property(h, "position", _home[i], 1.4)
			tw.tween_callback(func(): h.set_run_speed(0.0))
		else:
			# ateşçi: kenara çekilir, sonra fitille falya deliğine eğilir
			tw.tween_property(h, "position", _home[i] + Vector3(0.5, 0, 0.6), 0.8)
			tw.tween_interval(maxf(0.5, _reload - 2.0))
			tw.tween_property(h, "position", Vector3(0.45, 0, 0.55), 0.9)


func _process(delta: float) -> void:
	if battle == null:
		return
	_recoil = move_toward(_recoil, 0.0, delta * 0.6)
	_carriage.position.z = _recoil
	_update_balls(delta)
	if not battle.started or battle.ended or dead:
		return
	_check_attackers(delta)
	if dead:
		return
	_reload -= delta
	if _reload > 0.0:
		return
	var tgt := _pick_target()
	if tgt == Vector3.INF:
		_reload = 1.0
		return
	# ağır, gerçekçi atış: doldurma zaman alır
	_reload = _rng.randf_range(9.0, 12.0) if unit_type != "sahra_topu" else _rng.randf_range(6.0, 7.5)
	if unit_type == "mancinik":
		_reload = _rng.randf_range(12.0, 15.0)
	_fire(tgt)
	_crew_cycle()


## Düşman topun yanına gelirse topçuları keser (kahraman ya da askerler)
func _check_attackers(delta: float) -> void:
	var near := 0
	if team == 1 and battle.hero_alive() and battle.hero.global_position.distance_to(global_position) < 5.0:
		near += 2
	for u in battle.units:
		if u.team != team and u.alive and u.horse == null and u.global_position.distance_to(global_position) < 3.6:
			near += 1
		elif u.team != team and u.alive and u.horse != null and u.global_position.distance_to(global_position) < 4.6:
			near += 2
	if near == 0:
		_kill_t = maxf(0.0, _kill_t - delta)
		return
	_kill_t += delta * float(near)
	if _kill_t >= 1.4:
		_kill_t = 0.0
		kill_crew(battle.hero.global_position if team == 1 and battle.hero_alive() else global_position + Vector3(1, 0, 0))


## Bir topçu ölür (kılıç ya da gülle); hepsi ölünce top susar
func kill_crew(from: Vector3) -> void:
	for h in _crew:
		if h.get_meta("dead", false):
			continue
		h.set_meta("dead", true)
		if h.has_meta("tw") and is_instance_valid(h.get_meta("tw")):
			(h.get_meta("tw") as Tween).kill()
		var dir: Vector3 = (h.global_position - from)
		h.die(true, _rng.randf_range(-1.0, 1.0))
		battle.blood(h.global_position + Vector3(0, 1.1, 0), from)
		battle.blood_stain(h.global_position, 0.8)
		battle.sfx_at("hit_flesh", h.global_position, 2.0, _rng.randf_range(0.9, 1.1))
		break
	var alive := 0
	for h in _crew:
		if not h.get_meta("dead", false):
			alive += 1
	if alive == 0:
		dead = true
		if battle.has_method("on_cannon_silenced"):
			battle.on_cannon_silenced(self)


## Mancınık: ahşap çatı, uzun kol, karşı ağırlık sandığı
var _arm: Node3D

func _build_trebuchet(wood: Material, iron: Material) -> void:
	for sx in [-0.8, 0.8]:
		for sz in [-1.2, 1.2]:
			var leg := MeshInstance3D.new()
			var lm := BoxMesh.new(); lm.size = Vector3(0.22, 3.6, 0.22)
			leg.mesh = lm; leg.material_override = wood
			leg.position = Vector3(sx, 1.7, sz * 0.5)
			leg.rotation.x = -sz * 0.28
			_carriage.add_child(leg)
	var base := MeshInstance3D.new()
	var bb := BoxMesh.new(); bb.size = Vector3(2.0, 0.25, 3.2)
	base.mesh = bb; base.material_override = wood; base.position.y = 0.15
	_carriage.add_child(base)
	var ax := MeshInstance3D.new()
	var am := CylinderMesh.new(); am.top_radius = 0.09; am.bottom_radius = 0.09; am.height = 1.9
	ax.mesh = am; ax.material_override = iron; ax.rotation.z = PI * 0.5; ax.position.y = 3.3
	_carriage.add_child(ax)
	_arm = Node3D.new()
	_arm.position = Vector3(0, 3.3, 0)
	_carriage.add_child(_arm)
	var beam := MeshInstance3D.new()
	var bm2 := BoxMesh.new(); bm2.size = Vector3(0.2, 0.2, 6.0)
	beam.mesh = bm2; beam.material_override = wood; beam.position.z = 1.2
	_arm.add_child(beam)
	var cw := MeshInstance3D.new()
	var cm := BoxMesh.new(); cm.size = Vector3(1.0, 1.0, 1.0)
	cw.mesh = cm; cw.material_override = wood; cw.position = Vector3(0, -0.6, -1.6)
	_arm.add_child(cw)
	_arm.rotation.x = -0.5
	_barrel = _arm


## Düşmanın en kalabalık yerine nişan alır (kuşatmada önce surlara)
func _pick_target() -> Vector3:
	if battle.siege and team == 0:
		var wt: Vector3 = battle.siege.target_for(global_position)
		if wt != Vector3.INF:
			return wt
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
	_recoil = 0.45 if unit_type != "mancinik" else 0.0
	if _arm:
		var tw := create_tween()
		tw.tween_property(_arm, "rotation:x", 1.25, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_interval(1.0)
		tw.tween_property(_arm, "rotation:x", -0.5, 6.0).set_trans(Tween.TRANS_SINE)   # adamlar kolu yavaşça geri çeker
	for h in _crew:
		h.flinch(_rng.randf_range(-1.0, 1.0))
	if unit_type != "mancinik":
		_muzzle_fx(muzzle)
		battle.sfx_at("cannon_fire", global_position, 8.0, _rng.randf_range(0.9, 1.05))
	else:
		muzzle = global_position + Vector3(0, 6.0, 0)
		battle.sfx_at("sword_swing", global_position, 4.0, 0.4)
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
	var on_wall: bool = battle.siege != null and team == 0 and battle.siege.hit(at, (90.0 if unit_type == "mancinik" else 70.0) * power)
	if not on_wall:
		battle.cannon_impact(self, at, r, (62.0 if not mortar else 55.0) * power)
	_impact_fx(at)
	battle.sfx_at("cannon_fire", at, 4.0, _rng.randf_range(0.55, 0.7))


# ------------------------------------------------------------------ efektler
static func _particles(parent: Node, at: Vector3, amount: int, life: float, col_a: Color, col_b: Color, vel: Vector2, spread: float,
		grav: float, size: Vector2, unshaded := true, free := true) -> CPUParticles3D:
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
	if free:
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
