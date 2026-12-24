class_name Siege
extends Node3D
## Şehir kuşatması: düşmanın önünde ahşap ya da taş sur hattı, kuleler, arkada şehrin evleri.
## Mancınık ve toplar sur parçalarını döver; parça yıkılınca gedik açılır ve hücum başlar.
## Sur yıkılmadan piyade saldıramaz; okçular surlara yanaşıp ok atabilir.

var battle
var stone := true
var segments: Array = []      # {node, pos, hp, max, alive, covers:[], archers:[]}
var wall_dir := Vector3.RIGHT
var line_z := 0.0
var culture := "el"
var _rng := RandomNumberGenerator.new()
var _fires: Array = []

const SEG_W := 6.0
var stairs: Array = []     # [sur üstü, yer] çiftleri: surdan iniş merdivenleri


func build(b, center: Vector3, facing: Vector3, width: float, stone_: bool, cult: String) -> void:
	battle = b
	stone = stone_
	culture = cult
	_rng.seed = 77
	wall_dir = Vector3(-facing.z, 0, facing.x)
	var wall_col := Color(0.62, 0.57, 0.5) if stone else Color(0.42, 0.3, 0.18)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = wall_col
	mat.roughness = 0.95
	var dark := StandardMaterial3D.new()
	dark.albedo_color = wall_col.darkened(0.3)
	dark.roughness = 1.0
	var h := 5.2 if stone else 3.6
	var n := int(width / SEG_W)
	for i in n:
		var t := (float(i) - (n - 1) * 0.5) * SEG_W
		var p: Vector3 = center + wall_dir * t
		p.y = battle.world.height_at(p.x, p.z)
		var seg := Node3D.new()
		add_child(seg)
		seg.global_position = p
		seg.rotation.y = atan2(wall_dir.x, wall_dir.z) + PI * 0.5
		if stone:
			var w := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(SEG_W + 0.05, h, 1.8)
			w.mesh = bm; w.material_override = mat; w.position.y = h * 0.5 - 0.3
			seg.add_child(w)
			# mazgallar
			for k in 4:
				var m := MeshInstance3D.new()
				var mm := BoxMesh.new(); mm.size = Vector3(0.8, 0.8, 0.5)
				m.mesh = mm; m.material_override = mat
				m.position = Vector3(-SEG_W * 0.5 + 0.75 + k * 1.5, h - 0.3 + 0.4, 0.65)
				seg.add_child(m)
			# her üç parçada bir kule
			if i % 3 == 1:
				var tw := MeshInstance3D.new()
				var tm := CylinderMesh.new(); tm.top_radius = 1.9; tm.bottom_radius = 2.2; tm.height = h + 3.0; tm.radial_segments = 12
				tw.mesh = tm; tw.material_override = mat; tw.position = Vector3(0, (h + 3.0) * 0.5 - 0.3, 0.3)
				seg.add_child(tw)
				var roof := MeshInstance3D.new()
				var rm := CylinderMesh.new(); rm.top_radius = 0.0; rm.bottom_radius = 2.4; rm.height = 2.0; rm.radial_segments = 12
				roof.mesh = rm; roof.material_override = _roof_mat(); roof.position = Vector3(0, h + 3.0 + 0.7, 0.3)
				seg.add_child(roof)
		else:
			# ahşap kazık sur: sivri kütükler
			for k in 14:
				var lg := MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = 0.18; cm.bottom_radius = 0.22; cm.height = h + _rng.randf_range(-0.3, 0.3); cm.radial_segments = 6
				lg.mesh = cm; lg.material_override = mat if k % 2 == 0 else dark
				lg.position = Vector3(-SEG_W * 0.5 + 0.22 + k * 0.43, cm.height * 0.5 - 0.2, 0)
				seg.add_child(lg)
				var tip := MeshInstance3D.new()
				var tp := CylinderMesh.new(); tp.top_radius = 0.0; tp.bottom_radius = 0.2; tp.height = 0.5; tp.radial_segments = 6
				tip.mesh = tp; tip.material_override = dark
				tip.position = Vector3(lg.position.x, cm.height - 0.2 + 0.2, 0)
				seg.add_child(tip)
			var walk := MeshInstance3D.new()
			var wb := BoxMesh.new(); wb.size = Vector3(SEG_W, 0.15, 1.0)
			walk.mesh = wb; walk.material_override = dark; walk.position = Vector3(0, h - 1.1, -0.7)
			seg.add_child(walk)
		var maxhp := 260.0 if stone else 140.0
		var rec := {"node": seg, "pos": p, "hp": maxhp, "max": maxhp, "alive": true, "covers": [], "top": p + Vector3(0, h - 0.6 if stone else h - 1.0, 0) - facing * 0.4}
		# sur geçilmez: parça boyunca engel noktaları
		for k in 5:
			var cp: Vector3 = p + wall_dir * (-SEG_W * 0.5 + 0.6 + k * 1.2)
			var c := [cp, 0.9]
			battle.world.covers.append(c)
			rec.covers.append(c)
		segments.append(rec)
		# her 5 parçada bir surun iç yüzüne taş merdiven
		if i % 5 == 2:
			_make_stair(p, facing, h)
	_make_town(center, facing, width)


func _make_stair(p: Vector3, facing: Vector3, h: float) -> void:
	var top: Vector3 = p + Vector3(0, (h - 0.6) if stone else (h - 1.0), 0) - facing * 0.4
	var run := h * 1.3
	var bottom: Vector3 = p - facing * 0.9 + wall_dir * run
	bottom.y = battle.world.height_at(bottom.x, bottom.z)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.5, 0.44) if stone else Color(0.36, 0.25, 0.15)
	m.roughness = 0.95
	var steps := int(h / 0.35)
	for k in steps:
		var f := float(k) / float(steps)
		var st := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(run / steps + 0.05, 0.35, 1.1)
		st.mesh = bm; st.material_override = m
		var sp: Vector3 = (p - facing * 1.45 + wall_dir * (run * (1.0 - f))) 
		sp.y = bottom.y + h * f * 0.95 + 0.17
		st.global_position = sp
		st.rotation.y = atan2(wall_dir.x, wall_dir.z) + PI * 0.5
		add_child(st)
		# basamağın altı dolu taş
		if stone and k % 2 == 0:
			var fill := MeshInstance3D.new()
			var fb := BoxMesh.new(); fb.size = Vector3(run / steps * 2.0, maxf(0.1, h * f * 0.95), 1.1)
			fill.mesh = fb; fill.material_override = m
			fill.global_position = Vector3(sp.x, bottom.y + h * f * 0.95 * 0.5, sp.z)
			fill.rotation.y = st.rotation.y
			add_child(fill)
	stairs.append([top + wall_dir * 0.5, bottom - facing * 1.0])


## En yakın merdiven (sur üstü -> yer)
func stair_for(at: Vector3) -> Array:
	var best: Array = []
	var bd := 1e9
	for st in stairs:
		var d: float = at.distance_to(st[0])
		if d < bd:
			bd = d; best = st
	return best


func _roof_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	match culture:
		"ar", "fa":
			m.albedo_color = Color(0.78, 0.68, 0.52)     # düz toprak dam
		"tr":
			m.albedo_color = Color(0.4, 0.28, 0.18)      # ahşap
		_:
			m.albedo_color = Color(0.6, 0.27, 0.18)      # kiremit
	m.roughness = 0.9
	return m


## Surların arkasında şehrin evleri (milletin mimarisine göre)
func _make_town(center: Vector3, facing: Vector3, width: float) -> void:
	var wallm := StandardMaterial3D.new()
	wallm.albedo_color = Color(0.86, 0.8, 0.68) if culture in ["ar", "fa", "el", "it"] else Color(0.7, 0.6, 0.48)
	var roof := _roof_mat()
	var flat: bool = culture in ["ar", "fa"]
	var nh := int(width / 2.6)
	for i in nh:
		var t := _rng.randf_range(-width * 0.5, width * 0.5)
		var back := _rng.randf_range(6.0, 34.0)
		var p: Vector3 = center + wall_dir * t - facing * back
		p.y = battle.world.height_at(p.x, p.z)
		var house := Node3D.new()
		add_child(house)
		house.global_position = p
		house.rotation.y = atan2(wall_dir.x, wall_dir.z) + _rng.randf_range(-0.2, 0.2)
		var sx := _rng.randf_range(3.0, 5.0)
		var sz := _rng.randf_range(3.0, 4.5)
		var hh := _rng.randf_range(2.8, 4.5) * (1.6 if i % 4 == 0 else 1.0)   # bazıları iki katlı
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(sx, hh, sz)
		b.mesh = bm; b.material_override = wallm; b.position.y = hh * 0.5
		house.add_child(b)
		var r := MeshInstance3D.new()
		if flat:
			var rb := BoxMesh.new(); rb.size = Vector3(sx + 0.3, 0.3, sz + 0.3)
			r.mesh = rb; r.position.y = hh + 0.15
		else:
			var pm := PrismMesh.new(); pm.size = Vector3(sx + 0.4, 1.6, sz + 0.4)
			r.mesh = pm; r.position.y = hh + 0.8
		r.material_override = roof
		house.add_child(r)
		# pencereler
		for wi in 2:
			var wn := MeshInstance3D.new()
			var wm := BoxMesh.new(); wm.size = Vector3(0.6, 0.8, 0.06)
			wn.mesh = wm
			var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.12, 0.08, 0.05)
			wn.material_override = dm
			wn.position = Vector3(-sx * 0.25 + wi * sx * 0.5, hh * 0.6, sz * 0.5 + 0.02)
			house.add_child(wn)
		# minare ya da çan kulesi
		if i % 23 == 5:
			var tw := MeshInstance3D.new()
			var tcm := CylinderMesh.new(); tcm.top_radius = 0.5; tcm.bottom_radius = 0.6; tcm.height = hh + 9.0; tcm.radial_segments = 8
			tw.mesh = tcm; tw.material_override = wallm; tw.position = Vector3(sx * 0.6, (hh + 9.0) * 0.5, 0)
			house.add_child(tw)
			var cap := MeshInstance3D.new()
			var ccm := CylinderMesh.new(); ccm.top_radius = 0.0; ccm.bottom_radius = 0.7; ccm.height = 2.0; ccm.radial_segments = 8
			cap.mesh = ccm; cap.material_override = roof; cap.position = Vector3(sx * 0.6, hh + 10.0, 0)
			house.add_child(cap)
		# kubbe ya da kilise kulesi
		if i % 9 == 0:
			var d := MeshInstance3D.new()
			var sm := SphereMesh.new(); sm.radius = 2.0; sm.height = 2.4
			d.mesh = sm; d.material_override = roof; d.position.y = hh + 1.2
			house.add_child(d)


func breached() -> bool:
	for s in segments:
		if not s.alive:
			return true
	return false


## Mancınık/top için hedef: en yakın ayakta sur parçası
func target_for(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := 1e9
	for s in segments:
		if s.alive:
			var d: float = from.distance_to(s.pos)
			if d < bd:
				bd = d
				best = s.pos + Vector3(0, 2.0, 0)
	return best


## Gülle ya da taş sur parçasına çarptı
func hit(at: Vector3, dmg: float) -> bool:
	for s in segments:
		if s.alive and Vector2(at.x - s.pos.x, at.z - s.pos.z).length() < SEG_W * 0.7:
			s.hp -= dmg * (0.7 if stone else 1.2)
			_dust(at)
			if not stone and _rng.randf() < 0.35:
				_fire(s.pos + Vector3(_rng.randf_range(-2, 2), 1.0, 0))
			if s.hp <= 0.0:
				_collapse(s)
			return true
	return false


func _collapse(s: Dictionary) -> void:
	s.alive = false
	for c in s.covers:
		battle.world.covers.erase(c)
	battle._build_cover_grid()
	var n: Node3D = s.node
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", n.position.y - 4.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "rotation:x", 0.35, 1.4)
	for k in 3:
		_dust(s.pos + wall_dir * _rng.randf_range(-2.5, 2.5) + Vector3(0, 1.5, 0))
	_fire(s.pos + Vector3(0, 0.5, 0))
	# moloz yığını
	var rub := MeshInstance3D.new()
	var rm := SphereMesh.new(); rm.radius = 3.0; rm.height = 1.6
	rub.mesh = rm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.5, 0.46, 0.4) if stone else Color(0.25, 0.18, 0.12)
	rub.material_override = m
	add_child(rub)
	rub.global_position = s.pos
	battle.sfx_at("cannon_fire", s.pos, 6.0, 0.45)
	battle.on_breach(s)


func _dust(at: Vector3) -> void:
	Cannon._particles(battle, at, 26, 2.2, Color(0.66, 0.6, 0.52, 0.9), Color(0.6, 0.56, 0.5), Vector2(2.0, 6.0), 60.0, -2.0, Vector2(1.2, 2.6), false)


## Yangın: alev ve dumanla yanmaya devam eder
func _fire(at: Vector3) -> void:
	if _fires.size() > 10:
		return
	var f := Cannon._particles(battle, at, 18, 1.0, Color(1.0, 0.7, 0.25, 1.0), Color(0.9, 0.25, 0.05), Vector2(0.5, 1.6), 20.0, 2.0, Vector2(0.8, 1.6), true, false)
	f.one_shot = false
	f.explosiveness = 0.0
	var sm := Cannon._particles(battle, at + Vector3(0, 1.5, 0), 14, 4.0, Color(0.2, 0.18, 0.16, 0.7), Color(0.4, 0.38, 0.36), Vector2(0.6, 1.4), 15.0, 1.0, Vector2(1.5, 3.0), false, false)
	sm.one_shot = false
	sm.explosiveness = 0.0
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 2.5
	l.omni_range = 9.0
	battle.add_child(l)
	l.global_position = at + Vector3(0, 1.5, 0)
	_fires.append(l)


## Kuşatma değil ama şehir/köy yakınındaki meydan savaşı: kenarda birkaç ev
func town_only(b, center: Vector3, facing: Vector3, width: float, cult: String) -> void:
	battle = b
	culture = cult
	_rng.seed = 91
	wall_dir = Vector3(-facing.z, 0, facing.x)
	_make_town(center, facing, width)
