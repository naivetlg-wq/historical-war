class_name MapParty
extends Node3D
const UI := preload("res://scripts/ui/ui_style.gd")
## Haritada dolaşan birlik: devlet ordusu, tüccar kervanı ya da eşkıya çetesi.

var map: CampaignMap
var kind := "ordu"          # ordu, kervan, eskiya
var faction := ""
var size := 20
var pid := 0
var title := ""
var home := Vector3.ZERO
var path := PackedVector3Array()
var path_i := 0
var speed := 4.2
var chasing := false
var _wait := 0.0
var _horse: Horse
var _body: Humanoid
var _label: Label3D
var _rng := RandomNumberGenerator.new()
var lord: Dictionary = {}        # komutan/hükümdar/isyancı ise kaydı
var goal_fn: Callable            # komutanın hedefini dünya seçer
var siege_city := -1             # yürüdüğü düşman şehri


func setup(m: CampaignMap, k: String, f: String, n: int, at: Vector3, id: int) -> void:
	map = m
	kind = k
	faction = f
	size = n
	pid = id
	home = at
	_rng.seed = id * 7919 + 11
	position = at
	var col := Color(0.35, 0.35, 0.35) if k == "eskiya" else map.faction_color(f)
	_horse = Horse.new()
	add_child(_horse)
	_horse.build(Color(0.3, 0.2, 0.12) if k != "kervan" else Color(0.55, 0.45, 0.3), col, false)
	var body := Humanoid.new()
	_body = body
	add_child(body)
	var outfit: String = "turk_medieval" if k == "eskiya" else str(map.faction(f).outfit)
	body.build(outfit, _rng, "saber" if k != "kervan" else "")
	body.mounted = true
	body.position = Vector3(0, 0.72, 0.05)
	if k == "kervan":
		# yük hayvanları: iki küçük sandık
		for i in 2:
			var bm := BoxMesh.new(); bm.size = Vector3(0.5, 0.4, 0.6)
			var mi := MeshInstance3D.new(); mi.mesh = bm
			var mm := StandardMaterial3D.new(); mm.albedo_color = Color(0.45, 0.3, 0.16)
			mi.material_override = mm
			mi.position = Vector3(0.0, 0.3, 1.2 + i * 0.8)
			add_child(mi)
	# sancak
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.03; cm.bottom_radius = 0.03; cm.height = 3.0
	pole.mesh = cm
	pole.position = Vector3(-0.35, 2.3, 0.3)
	add_child(pole)
	var flag := MeshInstance3D.new()
	var fb := BoxMesh.new(); fb.size = Vector3(0.02, 0.55, 0.8)
	flag.mesh = fb
	var fm := StandardMaterial3D.new(); fm.albedo_color = col
	flag.material_override = fm
	flag.position = Vector3(-0.35, 3.45, 0.7)
	add_child(flag)
	scale = Vector3.ONE * 0.5
	title = _make_title()
	_label = Label3D.new()
	_label.text = UI.tr_("%s (%d)" % [title, size])
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.fixed_size = true
	_label.pixel_size = 0.0011
	_label.font_size = 26
	_label.outline_size = 8
	_label.modulate = Color(1.0, 0.75, 0.7) if k == "eskiya" else Color(0.95, 0.95, 0.88)
	_label.position = Vector3(0, 5.0, 0)
	add_child(_label)


func set_lord(l: Dictionary, fn: Callable) -> void:
	lord = l
	goal_fn = fn
	title = str(l.name)
	speed = 3.6 if str(l.rank) == "hukumdar" else 4.0
	if str(l.rank) == "hukumdar":
		scale = Vector3.ONE * 0.62
	refresh_label()


func _make_title() -> String:
	match kind:
		"kervan":
			return "Tüccar kervanı"
		"eskiya":
			if size >= 45:
				return "Dağ eşkıyası reisi"
			if size >= 25:
				return "Haydut sürüsü"
			return "Eşkıya çetesi"
		_:
			var n: String = str(map.faction(faction).name)
			return n.split(" ")[0] + " ordusu"


## Uzaktayken çizim ve animasyon durur (telefonu yormasın)
func set_near(v: bool) -> void:
	if visible == v:
		return
	visible = v
	var m := Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED
	_horse.process_mode = m
	_body.process_mode = m


func refresh_label() -> void:
	if not lord.is_empty():
		size = int(lord.size)
		var fn: String = str(map.faction(faction).name).split(" ")[0]
		var tag: String = {"hukumdar": "hükümdar", "asi": "isyancı"}.get(str(lord.rank), fn)
		_label.text = UI.tr_("%s · %s (%d)" % [title, tag if str(lord.rank) != "komutan" else fn, size])
		return
	_label.text = UI.tr_("%s (%d)" % [title, size])


static var _path_frame := -1
static var _path_count := 0

func _pick_target() -> void:
	# yol arama pahalı: bir karede en fazla 2 birlik yol arar, diğerleri sonraki karelere kalır (takılma olmasın)
	var fr := Engine.get_process_frames()
	if fr != _path_frame:
		_path_frame = fr
		_path_count = 0
	if _path_count >= 2:
		_wait = 0.05
		return
	_path_count += 1
	var dest := home
	if not lord.is_empty() and goal_fn.is_valid():
		var g: Dictionary = goal_fn.call(lord, position)
		siege_city = int(g.siege)
		path = map.find_path(position, g.pos)
		path_i = 0
		return
	match kind:
		"ordu":
			var own: Array = []
			for c in map.cities:
				if c.owner == faction and Vector2(c.pos.x - position.x, c.pos.z - position.z).length() < 70.0:
					own.append(c.pos)
			if own.size() > 0:
				dest = own[_rng.randi() % own.size()] + Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4))
		"kervan":
			var big: Array = []
			for c in map.cities:
				if int(c.size) >= 2 and Vector2(c.pos.x - position.x, c.pos.z - position.z).length() < 90.0:
					big.append(c.pos)
			if big.size() > 0:
				dest = big[_rng.randi() % big.size()]
		_:
			dest = home + Vector3(_rng.randf_range(-16, 16), 0, _rng.randf_range(-16, 16))
	path = map.find_path(position, dest)
	path_i = 0


func step(delta: float, player_pos: Vector3, chase: bool) -> void:
	_horse.set_run_speed(0.0)
	if chase:
		chasing = true
		var to := player_pos - position
		to.y = 0.0
		if to.length() > 0.3:
			var np := position + to.normalized() * speed * 1.05 * delta
			if map.is_land(np.x, np.z):
				position = np
				rotation.y = atan2(-to.x, -to.z)
				_horse.set_run_speed(speed * 1.6)
		position.y = map.height_at(position.x, position.z)
		return
	chasing = false
	if _wait > 0.0:
		_wait -= delta
		return
	if path_i >= path.size():
		_wait = _rng.randf_range(2.0, 6.0) if siege_city < 0 else 0.5
		_pick_target()
		return
	var target := path[path_i]
	var to2 := target - position
	to2.y = 0.0
	var d := to2.length()
	var st := speed * delta
	if d <= st:
		position = target
		path_i += 1
	else:
		position += to2 / d * st
		rotation.y = lerp_angle(rotation.y, atan2(-to2.x, -to2.z), clampf(delta * 6.0, 0.0, 1.0))
	position.y = map.height_at(position.x, position.z)
	_horse.set_run_speed(speed * 1.3)
	if not lord.is_empty():
		lord.x = position.x
		lord.z = position.z
