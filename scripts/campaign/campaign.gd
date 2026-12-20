extends Node3D
## Sefer haritası sahnesi: Osman Bey'in birliği 1299 dünyasında dolaşır.
## Dokun → oraya git (yol bulunur); şehre varınca şehrin sahibi kendi dilinde karşılar.

const UI := preload("res://scripts/ui/ui_style.gd")
const SPEED := 6.5
const UNITS_PER_DAY := 9.0

var map: CampaignMap
var party: Node3D
var horse: Horse
var rider: Humanoid
var cam: Camera3D
var hud: CanvasLayer
var path := PackedVector3Array()
var path_i := 0
var goal_city := -1
var cam_dist := 32.0
var cam_focus := Vector3.ZERO
var follow := true
var panel: Control
var _travel := 0.0
var _toast: Label
var _date: Label
var _stats: Label
var _touches := {}
var _drag_from := Vector2.ZERO
var _dragging := false
var _pinch_d := 0.0
var _speed := 0.0
var _multi: Font
var _snow := 0.0
var _marker: MeshInstance3D


static func DejaVu() -> Font:
	return load("res://assets/fonts/DejaVuSans.ttf")


func _ready() -> void:
	_multi = DejaVu()
	if GameState.sefer.is_empty() and not GameState.load_sefer():
		GameState.new_sefer()
	map = CampaignMap.new()
	add_child(map)
	map.build(int(GameState.settings.quality))
	# kaydedilmiş şehir sahipleri
	var owners: Dictionary = GameState.sefer.get("owners", {})
	for i in map.cities.size():
		if owners.has(map.cities[i].name):
			map.cities[i].owner = owners[map.cities[i].name]
	_apply_battle_result()
	map.refresh_owners()
	_make_party()
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 900.0
	add_child(cam)
	_make_marker()
	_make_hud()
	cam_focus = party.position
	_update_camera(0.0)
	Sfx.music("game")
	_update_hud()
	if GameState.sefer.day == 1 and not GameState.sefer.get("intro_seen", false):
		_show_intro()


# ------------------------------------------------------------------ birlik
func _make_party() -> void:
	party = Node3D.new()
	add_child(party)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1299
	horse = Horse.new()
	party.add_child(horse)
	horse.build(Color(0.32, 0.2, 0.11), Color(0.55, 0.12, 0.08), false)
	rider = Humanoid.new()
	party.add_child(rider)
	rider.build("turk_medieval", rng, "saber")
	rider.mounted = true
	rider.position = Vector3(0, 0.72, 0.05)
	party.scale = Vector3.ONE * 0.6
	# sancak
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.03; cm.bottom_radius = 0.03; cm.height = 3.2
	pole.mesh = cm
	pole.position = Vector3(-0.35, 2.4, 0.3)
	party.add_child(pole)
	var flag := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.02, 0.6, 0.9)
	flag.mesh = bm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.75, 0.12, 0.1)
	flag.material_override = fm
	flag.position = Vector3(-0.35, 3.6, 0.75)
	party.add_child(flag)
	var p: Array = GameState.sefer.get("pos", [])
	if p.size() == 2:
		party.position = Vector3(p[0], 0, p[1])
	else:
		var s: Vector3 = map.cities[0].pos   # Söğüt
		party.position = s + Vector3(1.6, 0, 1.2)
	party.position.y = map.height_at(party.position.x, party.position.z)


func _make_marker() -> void:
	_marker = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.35; tm.outer_radius = 0.5; tm.rings = 16; tm.ring_segments = 6
	_marker.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.85, 0.35)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.material_override = m
	_marker.visible = false
	add_child(_marker)


func go_to(p: Vector3, city := -1) -> void:
	path = map.find_path(party.position, p)
	path_i = 0
	goal_city = city
	follow = true
	if path.size() < 2:
		if city >= 0 and party.position.distance_to(map.cities[city].pos) < 4.0:
			_arrive(city)
		else:
			toast("Oraya yol yok.")
		return
	_marker.visible = true
	_marker.position = path[path.size() - 1] + Vector3(0, 0.15, 0)


func _process(delta: float) -> void:
	if panel == null:
		_move(delta)
	horse.set_run_speed(_speed * 1.6)
	rider.position = Vector3(0, 0.72, 0.05) + horse.saddle_offset()
	_marker.rotation.y += delta * 1.5
	# mevsimle kar yavaşça
	var season := GameState.season_of(int(GameState.sefer.day))
	var want: float = [0.15, 0.0, 0.3, 1.0][season]
	_snow = lerpf(_snow, want, delta * 0.5)
	map.terrain_mat.set_shader_parameter("snow", _snow)
	if follow:
		cam_focus = cam_focus.lerp(party.position, clampf(delta * 3.0, 0.0, 1.0))
	_update_camera(delta)


func _move(delta: float) -> void:
	if path_i >= path.size():
		_speed = move_toward(_speed, 0.0, delta * 20.0)
		return
	var target := path[path_i]
	var to := target - party.position
	to.y = 0.0
	var d := to.length()
	var h := map.height_at(party.position.x, party.position.z)
	var slow := clampf(1.0 - maxf(h - 3.0, 0.0) * 0.08, 0.55, 1.0)
	_speed = move_toward(_speed, SPEED * slow, delta * 20.0)
	var step := _speed * delta
	if d <= step:
		party.position = target
		path_i += 1
		if path_i >= path.size():
			_marker.visible = false
			if goal_city >= 0:
				_arrive(goal_city)
				goal_city = -1
	else:
		party.position += to / d * step
		var yaw := atan2(-to.x, -to.z)
		party.rotation.y = lerp_angle(party.rotation.y, yaw, clampf(delta * 8.0, 0.0, 1.0))
	party.position.y = map.height_at(party.position.x, party.position.z)
	_travel += step
	if _travel >= UNITS_PER_DAY:
		_travel -= UNITS_PER_DAY
		_new_day()


func _new_day() -> void:
	var s: Dictionary = GameState.sefer
	s.day = int(s.day) + 1
	var eat := maxi(1, int((int(s.troops) + int(s.archers)) / 10))
	s.food = maxi(0, int(s.food) - eat)
	if int(s.food) == 0 and int(s.day) % 3 == 0 and int(s.troops) > 4:
		s.troops = int(s.troops) - 1
		toast("Erzak bitti! Bir asker obaya döndü.")
	if (int(s.day) - 1) % 30 == 0:
		toast("%s geldi." % GameState.season_name(int(s.day)))
	s.pos = [party.position.x, party.position.z]
	_update_hud()
	if int(s.day) % 5 == 0:
		GameState.save_sefer()


# ------------------------------------------------------------------ kamera ve dokunma
func _update_camera(_d: float) -> void:
	var pitch := deg_to_rad(lerpf(48.0, 62.0, clampf((cam_dist - 22.0) / 80.0, 0.0, 1.0)))
	var off := Vector3(0, sin(pitch), cos(pitch)) * cam_dist
	cam.position = cam_focus + off
	cam.look_at(cam_focus, Vector3.UP)
	# uzaktan bakınca küçük köylerin adı gizlenir
	for c in map.cities:
		var sz := int(c.size)
		var lim: float = 300.0 if sz >= 3 else (95.0 if sz == 2 else (26.0 if c.kind == "koy" or c.name == "Galata" else 36.0))
		(c.label as Label3D).visible = cam_dist < lim
	if map.has_method("set_cam"):
		pass


func _unhandled_input(e: InputEvent) -> void:
	if panel != null:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
			if _touches.size() == 1:
				_drag_from = e.position
				_dragging = false
			elif _touches.size() == 2:
				var v: Array = _touches.values()
				_pinch_d = (v[0] as Vector2).distance_to(v[1])
		else:
			var was_single := _touches.size() == 1
			_touches.erase(e.index)
			if was_single and not _dragging:
				_tap(e.position)
	elif e is InputEventScreenDrag:
		_touches[e.index] = e.position
		if _touches.size() == 2:
			var v: Array = _touches.values()
			var dd := (v[0] as Vector2).distance_to(v[1])
			if _pinch_d > 0.0:
				cam_dist = clampf(cam_dist * _pinch_d / dd, 20.0, 120.0)
			_pinch_d = dd
			_dragging = true
		elif e.position.distance_to(_drag_from) > 18.0 or _dragging:
			_dragging = true
			follow = false
			var k := cam_dist * 0.0016
			cam_focus -= Vector3(e.relative.x, 0, e.relative.y) * k
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist * 0.9, 20.0, 120.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist * 1.1, 20.0, 120.0)
		elif e.button_index == MOUSE_BUTTON_LEFT and DisplayServer.is_touchscreen_available() == false:
			_tap(e.position)


func _tap(sp: Vector2) -> void:
	var o := cam.project_ray_origin(sp)
	var d := cam.project_ray_normal(sp)
	var t := 0.0
	var hit := Vector3.ZERO
	var found := false
	while t < 600.0:
		var p := o + d * t
		var h := maxf(map.height_at(p.x, p.z), 0.0)
		if p.y <= h:
			hit = p
			found = true
			break
		t += 0.5
	if not found:
		return
	var ci := map.city_at(hit, 3.0 + cam_dist * 0.02)
	if ci >= 0:
		go_to(map.cities[ci].pos, ci)
		return
	if not map.is_land(hit.x, hit.z):
		toast("Denize atla gidilmez.")
		return
	go_to(hit)


# ------------------------------------------------------------------ arayüz
func _make_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var top := VBoxContainer.new()
	top.position = Vector2(26, 18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top)
	_date = UI.label("", 26, UI.CREAM, true, true)
	top.add_child(_date)
	_stats = UI.label("", 20, UI.GOLD, true)
	top.add_child(_stats)
	var mb := UI.button("MENÜ", 20, Vector2(120, 56))
	mb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mb.position = Vector2(-146, 18)
	mb.pressed.connect(_menu)
	hud.add_child(mb)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	col.position = Vector2(-100, -250)
	col.add_theme_constant_override("separation", 10)
	hud.add_child(col)
	for pair in [["+", func(): cam_dist = clampf(cam_dist * 0.8, 20.0, 120.0)], ["−", func(): cam_dist = clampf(cam_dist * 1.25, 20.0, 120.0)], ["◎", func(): follow = true]]:
		var b := UI.button(pair[0], 30, Vector2(72, 64))
		b.pressed.connect(pair[1])
		col.add_child(b)
	_toast = UI.label("", 24, UI.CREAM, true)
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.position = Vector2(-400, -90)
	_toast.custom_minimum_size = Vector2(800, 0)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	hud.add_child(_toast)


func _update_hud() -> void:
	var s: Dictionary = GameState.sefer
	_date.text = "%d · %s · Gün %d" % [GameState.year_of(int(s.day)), GameState.season_name(int(s.day)), int(s.day)]
	_stats.text = "Altın %d    Asker %d (+%d okçu)    Erzak %d" % [int(s.gold), int(s.troops), int(s.archers), int(s.food)]


func toast(t: String) -> void:
	_toast.text = t
	_toast.modulate.a = 1.0
	var tw := _toast.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.6)


func _show_intro() -> void:
	var p := UI.dim_panel()
	hud.add_child(p)
	panel = p
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(900, 0)
	box.position = Vector2(-450, -230)
	box.add_theme_constant_override("separation", 16)
	p.add_child(box)
	var t1 := UI.label("1299 · SÖĞÜT", 22, UI.GOLD, true, true)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t1)
	var t2 := UI.label("BİR OBADAN BİR DEVLETE", 46, UI.CREAM, true, true)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t2)
	var t := UI.label("Babası Ertuğrul Gazi'den kalan Kayı obası, Bizans tekfurlarının hisarları ile güçlü Türkmen beylikleri arasında sıkışmış küçük bir topluluktur. Sen Osman Bey'sin.\n\nHaritada bir yere dokun, birliğin oraya gitsin. Şehirlere, hisarlara ve obalara uğra; sahipleri seni kendi dillerinde karşılar. Kayı'nın ilk hedefi yakındaki Bizans hisarı Karacahisar'dır.", 21, Color(0.95, 0.92, 0.86), true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var go := UI.button("YOLA ÇIK", 30, Vector2(320, 74))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func():
		Sfx.click()
		GameState.sefer.intro_seen = true
		p.queue_free()
		panel = null)
	box.add_child(go)


func _menu() -> void:
	Sfx.click()
	if panel:
		return
	var p := UI.dim_panel()
	hud.add_child(p)
	panel = p
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-180, -150)
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 14)
	p.add_child(box)
	for pair in [["DEVAM", func(): p.queue_free(); panel = null],
			["KAYDET VE ANA MENÜ", func():
				GameState.sefer.pos = [party.position.x, party.position.z]
				GameState.save_sefer()
				get_tree().change_scene_to_file("res://scenes/menu.tscn")],
			["YENİ SEFER", func():
				GameState.new_sefer()
				GameState.save_sefer()
				get_tree().reload_current_scene()]]:
		var b := UI.button(pair[0], 24, Vector2(360, 64))
		b.pressed.connect(func(): Sfx.click(); pair[1].call())
		box.add_child(b)


# ------------------------------------------------------------------ şehir ekranı
func _arrive(ci: int) -> void:
	var c: Dictionary = map.cities[ci]
	var f: Dictionary = map.faction(c.owner)
	_speed = 0.0
	GameState.sefer.pos = [party.position.x, party.position.z]
	var p := UI.dim_panel()
	p.color = Color(0.04, 0.03, 0.02, 0.45)
	hud.add_child(p)
	panel = p
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.065, 0.045, 0.93)
	sb.border_color = Color.html(f.color)
	sb.set_border_width_all(3)
	sb.border_width_left = 14
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 40; sb.content_margin_right = 36; sb.content_margin_top = 26; sb.content_margin_bottom = 26
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(980, 0)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(center)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var kind_name: String = {"sehir": "Şehir", "hisar": "Hisar", "koy": "Köy", "oba": "Oba"}.get(c.kind, "")
	box.add_child(UI.label(c.name.to_upper(), 44, UI.CREAM, true, true))
	var own: bool = c.owner == "kayi"
	box.add_child(UI.label("%s  ·  %s  ·  %s" % [kind_name, f.name, ("Hükümdar: " + f.ruler) if not own else "Senin toprağın"], 20, UI.GOLD, true))
	# karşılama: kendi dilinde
	var greet := ""
	var greet_tr := ""
	if own:
		greet = "Hoş geldin beyim! Oba seni bekliyordu."
	else:
		greet = f.greet
		greet_tr = f.greet_tr
	var g := Label.new()
	g.text = "“%s”" % greet
	g.add_theme_font_override("font", _multi)
	g.add_theme_font_size_override("font_size", 30)
	g.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.custom_minimum_size = Vector2(880, 0)
	box.add_child(g)
	if greet_tr != "":
		var gt := UI.label("(%s)" % greet_tr, 20, Color(0.85, 0.8, 0.7), false)
		gt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(gt)
	if not own and str(f.voice) != "":
		Sfx.play(f.voice, 0.0)
	var rel: int = int(f.rel)
	var rel_name: String = {-1: "Düşman", 0: "Tarafsız", 1: "Dost", 2: "Senin"}.get(rel, "Tarafsız")
	box.add_child(UI.label("İlişki: %s" % rel_name, 18, Color(0.9, 0.85, 0.75), false))
	var sp := Control.new(); sp.custom_minimum_size = Vector2(0, 6)
	box.add_child(sp)
	var row := GridContainer.new()
	row.columns = 3
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	box.add_child(row)
	var s: Dictionary = GameState.sefer
	var turkmen: bool = f.lang == "tr" and c.owner != "altinorda"
	if own or (turkmen and rel >= 1):
		_btn(row, "GÖNÜLLÜ TOPLA", func():
			var last: int = int(s.visited.get(c.name, -99))
			if int(s.day) - last < 10:
				toast("Burada gönüllü kalmadı. Biraz zaman geçsin.")
				return
			var n := randi_range(2, 4) + int(c.size) + int(int(s.fame) / 20)
			s.troops = int(s.troops) + n
			if randf() < 0.5:
				s.archers = int(s.archers) + 1
			s.visited[c.name] = int(s.day)
			toast("%d yiğit sana katıldı." % n)
			_update_hud())
	_btn(row, "ERZAK AL (20 altın)", func():
		if int(s.gold) < 20:
			toast("Altının yetmiyor.")
			return
		s.gold = int(s.gold) - 20
		s.food = int(s.food) + 15
		toast("15 günlük erzak alındı.")
		_update_hud())
	_btn(row, "DİNLEN (3 gün)", func():
		for i in 3:
			_new_day()
		toast("Ordu dinlendi."))
	if not own:
		_btn(row, "HÜKÜMDARLA GÖRÜŞ", func(): toast("Diplomasi ve görevler bir sonraki aşamada açılacak."))
		var enemy_n := _garrison(c)
		_btn(row, "SALDIR (%d asker)" % enemy_n, func(): _attack(ci, enemy_n))
	_btn(row, "AYRIL", func():
		Sfx.click()
		p.queue_free()
		panel = null)


func _btn(parent: Control, text: String, fn: Callable) -> void:
	var b := UI.button(text, 19, Vector2(290, 60))
	b.pressed.connect(func(): Sfx.click(); fn.call())
	parent.add_child(b)


func _garrison(c: Dictionary) -> int:
	var base: int = {"sehir": 22, "hisar": 18, "koy": 10, "oba": 12}.get(c.kind, 14)
	return base + int(c.size) * 7


func _attack(ci: int, enemy_n: int) -> void:
	var c: Dictionary = map.cities[ci]
	var f: Dictionary = map.faction(c.owner)
	var s: Dictionary = GameState.sefer
	s.pos = [party.position.x, party.position.z]
	GameState.save_sefer()
	GameState.pending_battle = {
		"city": ci, "city_name": c.name, "faction": c.owner, "faction_name": f.name,
		"outfit": f.outfit, "lang": f.lang, "enemy": enemy_n,
		"ally": int(s.troops), "archers": int(s.archers),
	}
	Sfx.stop_world()
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func _apply_battle_result() -> void:
	var r: Dictionary = GameState.battle_result
	if r.is_empty():
		return
	GameState.battle_result = {}
	var s: Dictionary = GameState.sefer
	s.troops = maxi(3, int(s.troops) - int(r.get("lost_inf", 0)))
	s.archers = maxi(0, int(s.archers) - int(r.get("lost_arch", 0)))
	if r.get("win", false):
		var ci: int = r.city
		var c: Dictionary = map.cities[ci]
		c.owner = "kayi"
		s.owners[c.name] = "kayi"
		s.gold = int(s.gold) + 40 + int(c.size) * 30
		s.fame = int(s.fame) + 10 + int(c.size) * 5
		call_deferred("toast", "%s artık Kayı'nın! Ganimet: %d altın." % [c.name, 40 + int(c.size) * 30])
	else:
		call_deferred("toast", "Bozgun... Ordu toparlanmak için geri çekildi.")
	GameState.save_sefer()
