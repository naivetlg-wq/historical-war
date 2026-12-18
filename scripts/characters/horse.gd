class_name Horse
extends Node3D
## Kemikli at modeli + dörtnala koşu animasyonu (koddan).
## Atlı oyuncu, atlı düşmanlar ve atlı taktik birlikleri bunu kullanır.
## Önü -Z yönüne bakar. Eyer üstü yüksekliği: SADDLE_Y.

const SADDLE_Y := 1.38

var bones: Dictionary = {}
var run_speed := 0.0
var _phase := 0.0
var _dead := false
var _death_t := 0.0
var _death_side := 1.0
var _rear := 0.0

static var _cache: Dictionary = {}
const REAL_PATH := "res://assets/models/horse/horse.gltf"
static var _real_scene: PackedScene = null
static var _real_tried := false
static var _mat_cache: Dictionary = {}
var _real_root: Node3D
var _skel: Skeleton3D
var _map: Array = []
var _frame: Transform3D


func build(coat: Color, blanket: Color, armored: bool = false) -> void:
	_phase = randf() * TAU
	_bone("body", self, Vector3(0, 1.22, 0))
	_bone("neck", bones.body, Vector3(0, 0.12, -0.72))
	_bone("head", bones.neck, Vector3(0, 0.62, -0.18))
	for leg in [["fl", Vector3(0.2, -0.1, -0.62)], ["fr", Vector3(-0.2, -0.1, -0.62)], ["bl", Vector3(0.2, -0.05, 0.62)], ["br", Vector3(-0.2, -0.05, 0.62)]]:
		var up := _bone("u" + leg[0], bones.body, leg[1])
		_bone("l" + leg[0], up, Vector3(0, -0.5, 0))
	_bone("tail", bones.body, Vector3(0, 0.15, 0.86))
	if _try_real(coat, blanket, armored):
		return
	var key := "%s|%s|%s" % [coat, blanket, armored]
	var parts: Array
	if _cache.has(key):
		parts = _cache[key]
	else:
		parts = _make_meshes(coat, blanket, armored)
		_cache[key] = parts
	for p in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p[1]
		bones[p[0]].add_child(mi)


# ---------------------------------------------------------------- gerçekçi at
func _try_real(coat: Color, blanket: Color, armored: bool) -> bool:
	if not bool(GameState.settings.get("real_models", true)):
		return false
	if not _real_tried:
		_real_tried = true
		if ResourceLoader.exists(REAL_PATH):
			_real_scene = load(REAL_PATH)
	if _real_scene == null:
		return false
	_real_root = _real_scene.instantiate()
	add_child(_real_root)
	_skel = _find_skel(_real_root)
	if _skel == null:
		_real_root.queue_free()
		return false
	_frame = _rel(_skel)
	var gpos := {}
	for n in bones.keys():
		var i := _skel.find_bone(n)
		if i >= 0:
			gpos[n] = _frame * _skel.get_bone_global_rest(i).origin
	for n in gpos.keys():
		var node: Node3D = bones[n]
		var par := node.get_parent() as Node3D
		var ppos: Vector3 = gpos.get(String(par.name), Vector3.ZERO) if par != self else Vector3.ZERO
		node.position = gpos[n] - ppos
	for n in bones.keys():
		var i := _skel.find_bone(n)
		if i < 0:
			continue
		var pi := _skel.get_bone_parent(i)
		var hb: Basis = (_frame.basis * _skel.get_bone_global_rest(i).basis).orthonormalized()
		var hp: Basis = (_frame.basis * (_skel.get_bone_global_rest(pi).basis if pi >= 0 else Basis())).orthonormalized()
		_map.append([i, bones[n], hp.inverse(), hb, pi < 0])
	_skel.reset_bone_poses()
	var mats := _real_mats(coat, blanket)
	for mi in _real_root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(s)
			var nm := src.resource_name if src else ""
			if mats.has(nm):
				m.set_surface_override_material(s, mats[nm])
	if armored:
		# ağır süvari: göğüs ve boyun zırhı (eski parçalar) gövdeye eklenir
		var mm := Mats.metal(Color(0.55, 0.55, 0.58), 0.35)
		var a := MeshMerger.new()
		a.add_part(MeshMerger.sphere(0.36, 12, 8), mm, Vector3(0, -0.02, -0.5), Vector3.ZERO, Vector3(0.95, 0.95, 0.8))
		var ai := MeshInstance3D.new()
		ai.mesh = a.build()
		bones.body.add_child(ai)
	return true


static func _real_mats(coat: Color, blanket: Color) -> Dictionary:
	var key := "%s|%s" % [coat, blanket]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var det: Texture2D = load("res://assets/models/horse/coat_detail.png") if ResourceLoader.exists("res://assets/models/horse/coat_detail.png") else null
	var c := StandardMaterial3D.new()
	c.albedo_color = coat
	c.vertex_color_use_as_albedo = true
	c.roughness = 0.62
	c.metallic_specular = 0.35
	if det:
		c.albedo_texture = det
		c.uv1_triplanar = true
		c.uv1_scale = Vector3(5, 5, 5)
	c.rim_enabled = true
	c.rim = 0.25
	c.rim_tint = 0.6
	var h := StandardMaterial3D.new()
	h.albedo_color = Color(0.06, 0.045, 0.035) if coat.get_luminance() < 0.55 else coat.lightened(0.25)
	h.roughness = 0.55
	if det:
		h.albedo_texture = det
		h.uv1_triplanar = true
		h.uv1_scale = Vector3(14, 3, 14)
	var hf := StandardMaterial3D.new()
	hf.albedo_color = Color(0.07, 0.065, 0.06)
	hf.roughness = 0.4
	var bl := StandardMaterial3D.new()
	bl.albedo_color = blanket
	bl.roughness = 0.85
	if det:
		bl.albedo_texture = det
		bl.uv1_triplanar = true
		bl.uv1_scale = Vector3(9, 9, 9)
	bl.cull_mode = BaseMaterial3D.CULL_DISABLED
	var le := StandardMaterial3D.new()
	le.albedo_color = Color(0.2, 0.11, 0.05)
	le.roughness = 0.5
	var d := {"coat": c, "hair": h, "hoof": hf, "blanket": bl, "leather": le}
	_mat_cache[key] = d
	return d


static func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for ch in n.get_children():
		var r := _find_skel(ch)
		if r:
			return r
	return null


func _rel(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c: Node = n
	while c != null and c != self:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


func _sync() -> void:
	if _skel == null:
		return
	for e in _map:
		var node: Node3D = e[1]
		var q: Basis = e[2] * node.transform.basis * e[3]
		_skel.set_bone_pose_rotation(e[0], q.get_rotation_quaternion())
		if e[4]:
			_skel.set_bone_pose_position(e[0], _frame.affine_inverse() * node.position)
		else:
			_skel.set_bone_pose_position(e[0], e[2] * node.position)


func _bone(n: String, parent: Node3D, pos: Vector3) -> Node3D:
	var b := Node3D.new()
	b.name = n
	b.position = pos
	parent.add_child(b)
	bones[n] = b
	return b


static func _make_meshes(coat: Color, blanket: Color, armored: bool) -> Array:
	var out: Array = []
	var m_coat := Mats.leather(coat)
	var m_dark := Mats.plain(coat * 0.45, 0.8)
	var m_hoof := Mats.plain(Color(0.08, 0.07, 0.06), 0.6)
	var m_blanket := Mats.cloth(blanket)
	var m_leather := Mats.leather(Color(0.22, 0.13, 0.07))
	var m_metal := Mats.metal(Color(0.55, 0.55, 0.58), 0.35)
	# Gövde
	var b := MeshMerger.new()
	b.add_part(MeshMerger.capsule(0.34, 1.75, 12), m_coat, Vector3(0, 0, 0), Vector3(90, 0, 0), Vector3(0.82, 1.0, 1.0))
	b.add_part(MeshMerger.sphere(0.36, 12, 8), m_coat, Vector3(0, 0.04, 0.55), Vector3.ZERO, Vector3(0.95, 0.95, 1.1))
	b.add_part(MeshMerger.sphere(0.34, 12, 8), m_coat, Vector3(0, 0.02, -0.55), Vector3.ZERO, Vector3(0.9, 1.0, 1.05))
	# Eyer + örtü
	b.add_part(MeshMerger.box(Vector3(0.78, 0.04, 0.85)), m_blanket, Vector3(0, 0.3, 0.02), Vector3(0, 0, 0))
	b.add_part(MeshMerger.box(Vector3(0.05, 0.42, 0.8)), m_blanket, Vector3(0.38, 0.12, 0.02))
	b.add_part(MeshMerger.box(Vector3(0.05, 0.42, 0.8)), m_blanket, Vector3(-0.38, 0.12, 0.02))
	b.add_part(MeshMerger.box(Vector3(0.36, 0.1, 0.5)), m_leather, Vector3(0, 0.36, 0.02))
	b.add_part(MeshMerger.box(Vector3(0.3, 0.12, 0.06)), m_leather, Vector3(0, 0.42, -0.22))
	b.add_part(MeshMerger.box(Vector3(0.3, 0.1, 0.06)), m_leather, Vector3(0, 0.41, 0.25))
	# Üzengiler
	for sx in [1.0, -1.0]:
		b.add_part(MeshMerger.box(Vector3(0.015, 0.5, 0.03)), m_leather, Vector3(0.24 * sx, 0.05, 0.0))
		b.add_part(MeshMerger.box(Vector3(0.06, 0.02, 0.09)), m_metal, Vector3(0.25 * sx, -0.2, 0.0))
	if armored:
		b.add_part(MeshMerger.cyl(0.4, 0.42, 1.5, 12), m_metal, Vector3(0, 0.0, 0.0), Vector3(90, 0, 0), Vector3(0.9, 1.0, 1.0))
	out.append(["body", b.build()])
	# Boyun
	var n := MeshMerger.new()
	n.add_part(MeshMerger.cyl(0.17, 0.28, 0.85, 10), m_coat, Vector3(0, 0.3, -0.1), Vector3(-32, 0, 0), Vector3(0.75, 1.0, 1.0))
	n.add_part(MeshMerger.box(Vector3(0.06, 0.7, 0.16)), m_dark, Vector3(0, 0.38, 0.06), Vector3(-30, 0, 0))
	if armored:
		n.add_part(MeshMerger.cyl(0.2, 0.3, 0.6, 10), m_metal, Vector3(0, 0.3, -0.12), Vector3(-32, 0, 0), Vector3(0.8, 1.0, 1.0))
	out.append(["neck", n.build()])
	# Kafa
	var h := MeshMerger.new()
	h.add_part(MeshMerger.cyl(0.075, 0.125, 0.6, 10), m_coat, Vector3(0, -0.1, -0.2), Vector3(-62, 0, 0), Vector3(0.8, 1.0, 1.0))
	h.add_part(MeshMerger.sphere(0.13, 10, 7), m_coat, Vector3(0, 0.02, -0.02), Vector3.ZERO, Vector3(0.75, 0.9, 1.1))
	h.add_part(MeshMerger.sphere(0.08, 8, 6), m_dark, Vector3(0, -0.24, -0.42), Vector3(-62, 0, 0), Vector3(0.85, 1.3, 0.8))
	for sx in [1.0, -1.0]:
		h.add_part(MeshMerger.cyl(0.0, 0.035, 0.13, 5), m_coat, Vector3(0.06 * sx, 0.13, -0.02), Vector3(-10, 0, -10 * sx))
		h.add_part(MeshMerger.sphere(0.022, 6, 4), Mats.plain(Color(0.03, 0.03, 0.03), 0.3), Vector3(0.1 * sx, 0.0, -0.17))
	h.add_part(MeshMerger.box(Vector3(0.2, 0.025, 0.025)), m_leather, Vector3(0, -0.16, -0.34))
	h.add_part(MeshMerger.box(Vector3(0.025, 0.025, 0.5)), m_leather, Vector3(0.1, -0.12, -0.15), Vector3(-30, 0, 0))
	if armored:
		h.add_part(MeshMerger.box(Vector3(0.2, 0.08, 0.5)), m_metal, Vector3(0, 0.02, -0.25), Vector3(-62, 0, 0))
	out.append(["head", h.build()])
	# Bacaklar
	for leg in ["fl", "fr", "bl", "br"]:
		var front: bool = str(leg).begins_with("f")
		var u := MeshMerger.new()
		u.add_part(MeshMerger.capsule(0.1 if front else 0.13, 0.62, 8), m_coat, Vector3(0, -0.22, 0.02 if front else -0.02))
		out.append(["u" + leg, u.build()])
		var l := MeshMerger.new()
		l.add_part(MeshMerger.capsule(0.055, 0.5, 6), m_coat, Vector3(0, -0.2, 0))
		l.add_part(MeshMerger.cyl(0.075, 0.065, 0.12, 8), m_dark, Vector3(0, -0.44, 0))
		l.add_part(MeshMerger.cyl(0.07, 0.075, 0.08, 8), m_hoof, Vector3(0, -0.53, -0.01))
		out.append(["l" + leg, l.build()])
	var t := MeshMerger.new()
	t.add_part(MeshMerger.cyl(0.03, 0.09, 0.8, 6), m_dark, Vector3(0, -0.35, 0.08), Vector3(20, 0, 0))
	out.append(["tail", t.build()])
	return out


func set_run_speed(v: float) -> void:
	run_speed = v


## Ölüm: at yana devrilir.
func die(side: float) -> void:
	_dead = true
	_death_t = 0.0
	_death_side = 1.0 if side >= 0.0 else -1.0


## Şaha kalkma (hücum başlangıcı için).
func rear() -> void:
	_rear = 1.0


func _process(delta: float) -> void:
	_anim(delta)
	_sync()


func _anim(delta: float) -> void:
	var b := bones
	if _dead:
		_death_t += delta
		var t: float = clamp(_death_t / 0.7, 0.0, 1.0)
		var e := t * t * (3.0 - 2.0 * t)
		b.body.rotation.z = 1.35 * _death_side * e
		b.body.position.y = lerp(1.22, 0.42, e)
		for leg in ["fl", "fr", "bl", "br"]:
			b["u" + leg].rotation.x = lerp(b["u" + leg].rotation.x, 0.4, e * 0.2)
		return
	var spd := run_speed
	var amt: float = clamp(spd / 6.0, 0.0, 1.0)
	# Dörtnala: adım sıklığı hızla artar
	_phase += delta * (2.2 + spd * 0.9)
	var p := _phase
	var gait := {"bl": 0.0, "br": 0.35, "fl": 2.6, "fr": 2.95}
	for leg in gait.keys():
		var ph: float = p + gait[leg]
		var front: bool = str(leg).begins_with("f")
		var swing := sin(ph) * (0.75 if front else 0.65) * amt
		b["u" + leg].rotation.x = swing + (0.0 if front else 0.05)
		var bend: float = max(0.0, sin(ph + (0.9 if front else -0.9)))
		b["l" + leg].rotation.x = (bend * (-1.2 if front else 1.0)) * amt
	b.body.position.y = 1.22 + sin(p * 2.0) * 0.06 * amt
	b.body.rotation.x = sin(p + 0.8) * 0.06 * amt
	b.neck.rotation.x = -sin(p + 0.6) * 0.14 * amt
	b.head.rotation.x = sin(p + 0.3) * 0.1 * amt
	b.tail.rotation.x = 0.4 * amt + sin(p * 2.0) * 0.1
	if _rear > 0.0:
		_rear = max(0.0, _rear - delta * 1.2)
		var r := sin(_rear * PI)
		b.body.rotation.x -= r * 0.5
		b.body.position.y += r * 0.25
		b.ufl.rotation.x -= r * 1.2
		b.ufr.rotation.x -= r * 1.0


## Binicinin eyere oturduğu noktadaki salınım (binici de aynı hareketi yapar).
func saddle_offset() -> Vector3:
	var b: Node3D = bones.body
	return Vector3(0, b.position.y - 1.22, 0)


func saddle_pitch() -> float:
	return bones.body.rotation.x
