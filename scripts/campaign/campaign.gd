extends Node3D
## Sefer haritası sahnesi: Kayı obasının beyi (oyuncu) 1299 dünyasında dolaşır.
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
var parties: Array = []          # MapParty
var _next_pid := 1
var _party_t := 0.0
var _encounter_cd := 0.0
var _capital_of := {}            # devlet -> başkent şehir sırası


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
	for i in map.cities.size():
		var c: Dictionary = map.cities[i]
		if GameData.CAPITALS.get(c.faction, "") == c.name:
			_capital_of[c.faction] = i
	_init_relations()
	_spawn_parties()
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
	else:
		call_deferred("_check_tech")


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
		_update_parties(delta)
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
	var total := GameData.army_total(s.army)
	var eat := maxi(1, int(total / 10))
	s.food = maxi(0, int(s.food) - eat)
	if int(s.food) == 0 and int(s.day) % 3 == 0 and total > 4:
		_lose_random(1)
		toast("Erzak bitti! Bir asker obaya döndü.")
	# haftalık ulufe: her 7 günde bir asker başına yarım akçe
	if int(s.day) % 7 == 0:
		var pay := int(ceil(total * 0.5))
		s.gold = int(s.gold) - pay
		if int(s.gold) < 0:
			s.gold = 0
			_lose_random(maxi(1, total / 10))
			toast("Ulufe ödenemedi! Bazı askerler ordudan ayrıldı.")
	# kendi şehirlerinden gelir
	var income := 0
	for c in map.cities:
		if c.owner == "kayi":
			income += 1 + int(c.size)
	if income > 0 and int(s.day) % 3 == 0:
		s.gold = int(s.gold) + income * (2 if "akce" in s.tech_seen else 1)
	if (int(s.day) - 1) % 15 == 0:
		toast("%s geldi." % GameState.season_name(int(s.day)))
	s.pos = [party.position.x, party.position.z]
	_update_hud()
	_check_tech()
	if int(s.day) % 5 == 0:
		GameState.save_sefer()


func _lose_random(n: int) -> void:
	var a: Dictionary = GameState.sefer.army
	for i in n:
		var keys: Array = []
		for k in a:
			if int(a[k]) > 0: keys.append(k)
		if keys.is_empty(): return
		var k: String = keys[randi() % keys.size()]
		a[k] = int(a[k]) - 1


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
	var topr := HBoxContainer.new()
	topr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	topr.position = Vector2(-420, 18)
	topr.add_theme_constant_override("separation", 10)
	hud.add_child(topr)
	for pair in [["KAHRAMAN", _hero_panel], ["MENÜ", _menu]]:
		var b := UI.button(pair[0], 20, Vector2(160 if pair[0] == "KAHRAMAN" else 120, 56))
		b.pressed.connect(pair[1])
		topr.add_child(b)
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
	_stats.text = "%s Bey   ·   Altın %d   ·   Erzak %d\nOrdu %d/%d: %s" % [str(s.hero.name), int(s.gold), int(s.food), GameData.army_total(s.army), GameState.army_cap(), GameData.army_text(s.army)]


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
	box.position = Vector2(-450, -260)
	box.add_theme_constant_override("separation", 14)
	p.add_child(box)
	var t1 := UI.label("1299 · SÖĞÜT", 22, UI.GOLD, true, true)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t1)
	var t2 := UI.label("BİR OBADAN BİR DEVLETE", 46, UI.CREAM, true, true)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t2)
	var t := UI.label("Kayı obası; Bizans tekfurlarının hisarları, güçlü Türkmen beylikleri ve Moğol valileri arasında sıkışmış küçük bir topluluktur. Sen obanın genç beyisin.\n\nHaritada bir yere dokun, birliğin oraya gitsin. Köylerden asker topla, kervanlarla ticaret yap, hükümdarlarla başkentlerinde görüş. Zaman ilerledikçe yeni silahlar ve birlikler ortaya çıkacak.", 21, Color(0.95, 0.92, 0.86), true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var nl := UI.label("Beyin adı:", 22, UI.GOLD, true)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(nl)
	var name_edit := LineEdit.new()
	name_edit.text = str(GameState.sefer.hero.name)
	name_edit.max_length = 18
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size = Vector2(380, 60)
	name_edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	name_edit.add_theme_font_size_override("font_size", 28)
	box.add_child(name_edit)
	var go := UI.button("YOLA ÇIK", 30, Vector2(320, 74))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func():
		Sfx.click()
		var n := name_edit.text.strip_edges()
		GameState.sefer.hero.name = n if n != "" else "Alptekin"
		GameState.sefer.intro_seen = true
		p.queue_free()
		panel = null
		_update_hud()
		_check_tech())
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


# ------------------------------------------------------------------ ilişkiler
func _init_relations() -> void:
	var r: Dictionary = GameState.sefer.rel
	for f in map.factions:
		if f.id != "kayi" and not r.has(f.id):
			r[f.id] = int(f.rel) * 20


func rel(fid: String) -> int:
	return int(GameState.sefer.rel.get(fid, 0))


func at_war(fid: String) -> bool:
	return fid == "eskiya" or (fid != "kayi" and rel(fid) <= -30)


func add_rel(fid: String, d: int) -> void:
	if fid == "kayi" or fid == "eskiya":
		return
	GameState.sefer.rel[fid] = clampi(rel(fid) + d, -100, 100)


func rel_name(fid: String) -> String:
	if fid == "kayi":
		return "Senin"
	if fid in GameState.sefer.allies:
		return "Müttefik"
	var v := rel(fid)
	if v <= -30: return "Savaşta"
	if v < 10: return "Tarafsız"
	if v < 40: return "Dost"
	return "Yakın dost"


# ------------------------------------------------------------------ panel yardımcıları
func _card(border: Color, width := 980.0) -> VBoxContainer:
	var p := UI.dim_panel()
	p.color = Color(0.04, 0.03, 0.02, 0.45)
	hud.add_child(p)
	panel = p
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.065, 0.045, 0.94)
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.border_width_left = 14
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 40; sb.content_margin_right = 36; sb.content_margin_top = 24; sb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(width, 0)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(center)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	return box


func _close_panel() -> void:
	if panel:
		panel.queue_free()
	panel = null
	_update_hud()


func _btn(parent: Control, text: String, fn: Callable, w := 290.0) -> Button:
	var b := UI.button(text, 19, Vector2(w, 58))
	b.pressed.connect(func(): Sfx.click(); fn.call())
	parent.add_child(b)
	return b


func _grid(box: Control, cols := 3) -> GridContainer:
	var row := GridContainer.new()
	row.columns = cols
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	box.add_child(row)
	return row


func _text(box: Control, t: String, size := 20, col := Color(0.95, 0.92, 0.86)) -> Label:
	var l := UI.label(t, size, col, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(880, 0)
	box.add_child(l)
	return l


# ------------------------------------------------------------------ şehir ekranı
func _arrive(ci: int) -> void:
	var c: Dictionary = map.cities[ci]
	var f: Dictionary = map.faction(c.owner)
	_speed = 0.0
	GameState.sefer.pos = [party.position.x, party.position.z]
	var box := _card(Color.html(f.color))
	var kind_name: String = {"sehir": "Şehir", "hisar": "Hisar", "koy": "Köy", "oba": "Oba"}.get(c.kind, "")
	box.add_child(UI.label(c.name.to_upper(), 44, UI.CREAM, true, true))
	var own: bool = c.owner == "kayi"
	var is_cap: bool = _capital_of.get(c.owner, -1) == ci
	var who := ""
	if own:
		who = "Senin toprağın"
	elif is_cap:
		who = "Başkent · Hükümdar: %s" % f.ruler
	else:
		var cap_i: int = _capital_of.get(c.owner, -1)
		who = "Hükümdar %s'da oturur" % (map.cities[cap_i].name if cap_i >= 0 else "uzakta")
	box.add_child(UI.label("%s  ·  %s  ·  %s" % [kind_name, f.name, who], 20, UI.GOLD, true))
	var greet := "Hoş geldin beyim! Oba seni bekliyordu." if own else str(f.greet)
	var g := Label.new()
	g.text = "“%s”" % greet
	g.add_theme_font_override("font", _multi)
	g.add_theme_font_size_override("font_size", 30)
	g.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.custom_minimum_size = Vector2(880, 0)
	box.add_child(g)
	if not own and str(f.greet_tr) != "":
		_text(box, "(%s)" % f.greet_tr, 19, Color(0.85, 0.8, 0.7))
	if not own and str(f.voice) != "" and not at_war(c.owner):
		Sfx.play(f.voice, 0.0)
	_text(box, "İlişki: %s (%d)" % [rel_name(c.owner), rel(c.owner)], 18, Color(0.9, 0.85, 0.75))
	var row := _grid(box)
	var hostile := at_war(c.owner)
	if not hostile:
		_btn(row, "ASKER TOPLA", func(): _recruit_panel(ci))
		_btn(row, "PAZAR", func(): _market_panel(ci))
	_btn(row, "DİNLEN (3 gün)", func():
		for i in 3:
			_new_day()
		toast("Ordu dinlendi."))
	if not own and is_cap:
		_btn(row, "HÜKÜMDARLA GÖRÜŞ", func(): _diplomacy(c.owner, ci))
	if not own:
		_btn(row, "SALDIR (%d asker)" % _garrison(c), func(): _confirm_attack_city(ci))
	_btn(row, "AYRIL", _close_panel)


func _garrison(c: Dictionary) -> int:
	var base: int = {"sehir": 22, "hisar": 18, "koy": 10, "oba": 12}.get(c.kind, 14)
	return base + int(c.size) * 7


# ------------------------------------------------------------------ asker toplama
## Köyler yaya/mızraklı/okçu, obalar atlı/okçu, şehirler her türü verir; yeni birlikler zamanla açılır
func _recruit_panel(ci: int) -> void:
	var c: Dictionary = map.cities[ci]
	_close_panel()
	var s: Dictionary = GameState.sefer
	var box := _card(UI.GOLD)
	box.add_child(UI.label("ASKER TOPLA · %s" % c.name, 36, UI.CREAM, true, true))
	var year := GameState.year_of(int(s.day))
	var types: Array = []
	match str(c.kind):
		"koy": types = ["yaya", "mizrakli", "okcu"]
		"oba": types = ["atli", "okcu"]
		"hisar": types = ["mizrakli", "okcu", "yaya"]
		_: types = ["yaya", "mizrakli", "okcu", "atli"]
	if c.owner == "kayi":
		for t in ["azap", "yeniceri", "sipahi", "tufekci"]:
			if GameData.unlocked(t, year):
				types.append(t)
	# gönüllü havuzu: zamanla dolar
	var key: String = c.name
	var last: Dictionary = s.visited.get(key, {}) if s.visited.get(key, {}) is Dictionary else {}
	var pool_max: int = 4 + int(c.size) * 3 + int(s.fame) / 15
	var pool: int = pool_max
	if last.has("day"):
		pool = mini(pool_max, int(last.pool) + (int(s.day) - int(last.day)) / 3)
	var willing: bool = c.owner == "kayi" or rel(c.owner) >= (20 if str(map.faction(c.owner).lang) == "tr" else 40) or c.kind in ["koy", "oba"]
	var info := _text(box, "")
	var refresh := func():
		info.text = "Gönüllü: %d kişi   ·   Altın: %d   ·   Ordu %d/%d" % [pool, int(s.gold), GameData.army_total(s.army), GameState.army_cap()]
	refresh.call()
	if not willing:
		_text(box, "Bu şehrin halkı sana henüz güvenmiyor. İlişkini düzelt (hediye, görev) ya da kendi topraklarından asker topla.", 19, Color(1, 0.75, 0.6))
	var row := _grid(box, 2)
	for t in types:
		var u: Array = GameData.UNITS[t]
		var price: int = int(u[4])
		var tt: String = t
		_btn(row, "%s  +3   (%d altın)" % [u[3], price * 3], func():
			if not willing:
				toast("Halk sana katılmak istemiyor.")
				return
			var n := mini(3, pool)
			n = mini(n, GameState.army_cap() - GameData.army_total(s.army))
			if n <= 0:
				toast("Gönüllü kalmadı ya da ordun dolu.")
				return
			if int(s.gold) < price * n:
				toast("Altının yetmiyor.")
				return
			s.gold = int(s.gold) - price * n
			s.army[tt] = int(s.army.get(tt, 0)) + n
			pool -= n
			s.visited[key] = {"day": int(s.day), "pool": pool}
			toast("%d %s orduna katıldı." % [n, u[3]])
			refresh.call()
			_update_hud(), 420.0)
	_btn(box, "GERİ", func(): _close_panel(); _arrive(ci), 200.0)


# ------------------------------------------------------------------ pazar (erzak ve kahraman teçhizatı)
func _market_panel(ci: int) -> void:
	var c: Dictionary = map.cities[ci]
	_close_panel()
	var s: Dictionary = GameState.sefer
	var box := _card(UI.GOLD)
	box.add_child(UI.label("PAZAR · %s" % c.name, 36, UI.CREAM, true, true))
	var info := _text(box, "")
	var refresh := func(): info.text = "Altın: %d   ·   Erzak: %d gün" % [int(s.gold), int(s.food)]
	refresh.call()
	var row := _grid(box, 2)
	_btn(row, "15 günlük erzak (20 altın)", func():
		if int(s.gold) < 20:
			toast("Altının yetmiyor."); return
		s.gold = int(s.gold) - 20
		s.food = int(s.food) + 15
		refresh.call(); _update_hud(), 420.0)
	if s.prisoners > 0:
		_btn(row, "Esirleri sat (%d kişi)" % int(s.prisoners), func():
			s.gold = int(s.gold) + int(s.prisoners) * 6
			toast("Esirler için %d altın alındı." % (int(s.prisoners) * 6))
			s.prisoners = 0
			refresh.call(); _update_hud(), 420.0)
	if int(c.size) >= 2 or c.kind == "sehir":
		var year := GameState.year_of(int(s.day))
		box.add_child(UI.label("Silah ve zırh ustaları", 22, UI.GOLD, true))
		var row2 := _grid(box, 2)
		for slot in ["silah", "zirh", "kalkan", "at"]:
			var cur: int = int(s.hero.gear[slot])
			var list: Array = GameData.GEAR[slot]
			if cur + 1 < list.size():
				var nx: Array = list[cur + 1]
				var sl: String = slot
				var avail: bool = year >= int(nx[2])
				var txt := ("%s (%d altın)" % [nx[0], int(nx[1])]) if avail else ("%s · %d'de" % [nx[0], int(nx[2])])
				var b := _btn(row2, txt, func():
					if int(s.gold) < int(nx[1]):
						toast("Altının yetmiyor."); return
					s.gold = int(s.gold) - int(nx[1])
					s.hero.gear[sl] = cur + 1
					toast("%s alındı." % nx[0])
					_close_panel(); _market_panel(ci), 420.0)
				b.disabled = not avail
	_btn(box, "GERİ", func(): _close_panel(); _arrive(ci), 200.0)


# ------------------------------------------------------------------ hükümdarla görüşme (başkentte)
func _diplomacy(fid: String, ci: int) -> void:
	_close_panel()
	var f: Dictionary = map.faction(fid)
	var s: Dictionary = GameState.sefer
	var box := _card(Color.html(f.color))
	box.add_child(UI.label(str(f.ruler).to_upper(), 40, UI.CREAM, true, true))
	box.add_child(UI.label("%s hükümdarı · %s" % [f.name, map.cities[ci].name], 20, UI.GOLD, true))
	var say := _text(box, "", 22)
	var stat := _text(box, "", 18, Color(0.9, 0.85, 0.75))
	var refresh := func(msg: String):
		say.text = "“%s”" % msg
		stat.text = "İlişki: %s (%d)   ·   Şöhretin: %d   ·   Altın: %d" % [rel_name(fid), rel(fid), int(s.fame), int(s.gold)]
		_update_hud()
	var hero_name: String = str(s.hero.name)
	var opening := "%s Bey, huzuruma neden geldin?" % hero_name
	if at_war(fid):
		opening = "Topraklarımı yakan %s Bey cesaret edip karşıma çıkmış. Söyle bakalım." % hero_name
	elif fid in s.allies:
		opening = "Müttefikim %s Bey, hoş geldin. Sözümüz geçerli." % hero_name
	refresh.call(opening)
	var row := _grid(box, 2)
	_btn(row, "HEDİYE SUN (50 altın)", func():
		if int(s.gold) < 50:
			refresh.call("Eli boş gelen elçiyi dinlemem."); return
		s.gold = int(s.gold) - 50
		add_rel(fid, 12)
		refresh.call("Cömertliğin hatırlanacak."), 420.0)
	if at_war(fid):
		_btn(row, "BARIŞ İSTE", func():
			if rel(fid) + int(s.fame) / 2 > -45 or int(s.gold) >= 120:
				if rel(fid) + int(s.fame) / 2 <= -45:
					s.gold = int(s.gold) - 120
				s.rel[fid] = -10
				refresh.call("Kılıçlar kınına girsin. Barış olsun.")
			else:
				refresh.call("Barış mı? Önce ettiğinin bedelini öde. (120 altın ya da daha çok şöhret gerekir)"), 420.0)
	else:
		_btn(row, "İTTİFAK ÖNER", func():
			if fid in s.allies:
				refresh.call("Zaten dostuz."); return
			if rel(fid) >= 40 and int(s.fame) >= 15:
				s.allies.append(fid)
				s.rel[fid] = maxi(rel(fid), 70)
				refresh.call("Kabul. Düşmanın düşmanımdır.")
			else:
				refresh.call("Henüz sana o kadar güvenmiyorum. (İlişki 40, şöhret 15 gerekir)"), 420.0)
		_btn(row, "GÖREV İSTE", func():
			if not s.quest.is_empty():
				refresh.call("Önce verdiğim işi bitir."); return
			var pid := _spawn_party("eskiya", "eskiya", 10 + randi() % 8, map.cities[ci].pos + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)))
			s.quest = {"faction": fid, "party": pid, "reward": 90}
			refresh.call("Yollarımı eşkıyalar kesiyor. Onları yok et, 90 altın ve dostluğumu kazan."), 420.0)
		_btn(row, "SAVAŞ İLAN ET", func():
			s.rel[fid] = -60
			s.allies.erase(fid)
			refresh.call("Demek öyle... Ordularım seni bulacak."), 420.0)
	_btn(box, "GERİ", func(): _close_panel(); _arrive(ci), 200.0)


# ------------------------------------------------------------------ kahraman ve ordu
func _hero_panel() -> void:
	Sfx.click()
	if panel:
		return
	var s: Dictionary = GameState.sefer
	var h: Dictionary = s.hero
	var box := _card(UI.GOLD, 1040.0)
	box.add_child(UI.label("%s BEY" % str(h.name).to_upper(), 40, UI.CREAM, true, true))
	var need := 100 * int(h.level)
	box.add_child(UI.label("Seviye %d   ·   Tecrübe %d/%d   ·   Şöhret %d   ·   Dağıtılacak puan: %d" % [int(h.level), int(h.xp), need, int(s.fame), int(h.points)], 20, UI.GOLD, true))
	var row := _grid(box, 3)
	for pair in [["guc", "Güç", "kılıç hasarı ve can"], ["liderlik", "Liderlik", "ordu büyüklüğü"], ["binicilik", "Binicilik", "at hızı"]]:
		var k: String = pair[0]
		var b := _btn(row, "%s %d  +" % [pair[1], int(h[k])], func():
			if int(h.points) <= 0:
				toast("Puan yok. Savaşlarda tecrübe kazan."); return
			h.points = int(h.points) - 1
			h[k] = int(h[k]) + 1
			_close_panel(); _hero_panel(), 320.0)
		b.tooltip_text = pair[2]
	var g: Dictionary = h.gear
	_text(box, "Teçhizat: %s · %s · %s · %s" % [GameData.GEAR.silah[int(g.silah)][0], GameData.GEAR.zirh[int(g.zirh)][0], GameData.GEAR.kalkan[int(g.kalkan)][0], GameData.GEAR.at[int(g.at)][0]], 19)
	_text(box, "Ordu (%d/%d): %s" % [GameData.army_total(s.army), GameState.army_cap(), GameData.army_text(s.army)], 19)
	var year := GameState.year_of(int(s.day))
	var next := ""
	for t in GameData.TECH:
		if int(t.year) > year:
			next = "Sıradaki gelişme: %s (%d)" % [t.title, int(t.year)]
			break
	_text(box, "Yıl %d.  %s" % [year, next], 19, Color(0.85, 0.8, 0.7))
	_btn(box, "KAPAT", _close_panel, 200.0)


func _check_tech() -> void:
	if panel:
		return
	var s: Dictionary = GameState.sefer
	var year := GameState.year_of(int(s.day))
	for t in GameData.TECH:
		if int(t.year) <= year and not (t.id in s.tech_seen):
			s.tech_seen.append(t.id)
			if t.id == "baslangic":
				continue
			var box := _card(UI.GOLD)
			box.add_child(UI.label("YIL %d · %s" % [int(t.year), str(t.title).to_upper()], 34, UI.CREAM, true, true))
			_text(box, str(t.text), 22)
			_btn(box, "TAMAM", _close_panel, 200.0)
			Sfx.play("war_horn", -10.0)
			return


# ------------------------------------------------------------------ haritadaki birlikler
func _spawn_party(kind: String, fid: String, n: int, at: Vector3) -> int:
	var mp := MapParty.new()
	add_child(mp)
	var c := map.cell_pos(map._nearest_land(map.cell_of(at)))
	mp.setup(map, kind, fid, n, c, _next_pid)
	_next_pid += 1
	parties.append(mp)
	return mp.pid


func _spawn_parties() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(GameState.sefer.day) * 31 + 7
	# devlet orduları: başkentlerin yanında
	for fid in _capital_of:
		if map.cities[_capital_of[fid]].owner != fid:
			continue
		if not fid in ["germiyan", "karesi", "mentese", "hamid", "esref", "karaman", "candar", "inanc", "sahibata", "selcuk", "bizans", "ilhanli", "trabzon", "kilikya", "bulgar", "sirp"]:
			continue
		var big: bool = fid in ["bizans", "ilhanli", "memluk", "macar", "altinorda", "sirp", "bulgar"]
		_spawn_party("ordu", fid, rng.randi_range(30, 50) if big else rng.randi_range(16, 28), map.cities[_capital_of[fid]].pos + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)))
	# yakın tekfur birliği ve kervanlar, eşkıyalar
	_spawn_party("ordu", "bizans", 18, map.to_world(29.8, 40.1))
	for p in [[29.5, 39.4], [31.5, 38.3], [33.5, 39.5], [27.5, 38.5], [24.0, 42.0], [37.5, 37.0]]:
		_spawn_party("kervan", "ceneviz" if p[0] < 28 else "selcuk", rng.randi_range(6, 12), map.to_world(p[0], p[1]))
	for p in [[30.9, 39.9], [28.8, 39.0], [32.2, 38.8], [34.5, 40.4], [26.0, 41.2]]:
		_spawn_party("eskiya", "eskiya", rng.randi_range(8, 16), map.to_world(p[0], p[1]))


func _update_parties(delta: float) -> void:
	_encounter_cd -= delta
	var my := GameData.army_total(GameState.sefer.army)
	for mp in parties.duplicate():
		if not is_instance_valid(mp):
			parties.erase(mp)
			continue
		var d := Vector2(mp.position.x - party.position.x, mp.position.z - party.position.z).length()
		var hostile: bool = mp.kind == "eskiya" or (mp.kind == "ordu" and at_war(mp.faction))
		var chase: bool = hostile and d < 14.0 and mp.size >= my * 0.7 and _encounter_cd <= 0.0
		mp.step(delta, party.position, chase)
		mp.set_near(d < 70.0 and cam_dist < 100.0 or d < 25.0)
		if d < 1.8 and _encounter_cd <= 0.0:
			_encounter_cd = 4.0
			_encounter(mp)
			return


func _encounter(mp: MapParty) -> void:
	_speed = 0.0
	path_i = path.size()
	_marker.visible = false
	var s: Dictionary = GameState.sefer
	var col := Color(0.4, 0.4, 0.4) if mp.kind == "eskiya" else map.faction_color(mp.faction)
	var box := _card(col)
	box.add_child(UI.label(mp.title.to_upper(), 40, UI.CREAM, true, true))
	box.add_child(UI.label("%d asker   ·   Senin ordun: %d" % [mp.size, GameData.army_total(s.army)], 20, UI.GOLD, true))
	var say := ""
	match mp.kind:
		"kervan": say = "“Selam beyim. Malımız bol, yolumuz uzun. Alışveriş edelim mi?”"
		"eskiya": say = "“Malını bırak, canını al git!”"
		_: say = "Düşman ordusu yolunu kesti!" if at_war(mp.faction) else "“Selam %s Bey. Yolun açık olsun.”" % str(s.hero.name)
	_text(box, say, 22)
	var row := _grid(box, 2)
	match mp.kind:
		"kervan":
			_btn(row, "ERZAK AL (15 gün · 14 altın)", func():
				if int(s.gold) < 14:
					toast("Altının yetmiyor."); return
				s.gold = int(s.gold) - 14
				s.food = int(s.food) + 15
				toast("Ucuz erzak aldın."), 420.0)
			_btn(row, "KERVANI YAĞMALA", func(): _battle_party(mp, true), 420.0)
		"eskiya":
			_btn(row, "SAVAŞ", func(): _battle_party(mp, false), 420.0)
			_btn(row, "HARAÇ VER (40 altın)", func():
				if int(s.gold) < 40:
					toast("Altının yetmiyor."); return
				s.gold = int(s.gold) - 40
				_encounter_cd = 15.0
				toast("Eşkıyalar altını alıp çekildi.")
				_close_panel(), 420.0)
		_:
			if at_war(mp.faction):
				_btn(row, "SAVAŞ", func(): _battle_party(mp, false), 420.0)
			else:
				_btn(row, "SALDIR (savaş ilanı)", func(): _battle_party(mp, false), 420.0)
	_btn(row, "UZAKLAŞ", func():
		_encounter_cd = 6.0
		if mp.chasing:
			s.food = maxi(0, int(s.food) - 3)
			toast("Kaçarken erzağın bir kısmını bıraktın.")
		_close_panel(), 420.0)


# ------------------------------------------------------------------ savaşa geçiş
func _confirm_attack_city(ci: int) -> void:
	var c: Dictionary = map.cities[ci]
	var f: Dictionary = map.faction(c.owner)
	if not at_war(c.owner):
		add_rel(c.owner, -200)
		GameState.sefer.allies.erase(c.owner)
	_start_battle({"type": "city", "idx": ci}, c.owner, _garrison(c), "%s önünde" % c.name,
		"Kazanırsan %s senin olur." % c.name,
		"%s düştü! Sancağımız surlarda dalgalanıyor." % c.name, "%s önünde bozguna uğradık." % c.name)


func _battle_party(mp: MapParty, plunder_caravan: bool) -> void:
	var fid: String = mp.faction
	if fid != "eskiya" and not at_war(fid):
		add_rel(fid, -200 if not plunder_caravan else -40)
	var fac := "bizans" if fid == "eskiya" else fid
	_start_battle({"type": "party", "pid": mp.pid, "caravan": plunder_caravan}, fac, mp.size, mp.title,
		"Kazanırsan ganimet senin.", "%s dağıtıldı!" % mp.title, "%s bizi geri püskürttü." % mp.title,
		"Eşkıyalar" if fid == "eskiya" else "")


func _start_battle(target: Dictionary, fid: String, enemy_n: int, title: String, goal: String, win_text: String, lose_text: String, fname := "") -> void:
	var f: Dictionary = map.faction(fid)
	var s: Dictionary = GameState.sefer
	s.pos = [party.position.x, party.position.z]
	GameState.save_sefer()
	GameState.pending_battle = {
		"target": target, "faction": fid, "faction_name": fname if fname != "" else str(f.name),
		"outfit": "turk_medieval" if fname == "Eşkıyalar" else str(f.outfit), "lang": "tr" if fname == "Eşkıyalar" else str(f.lang),
		"enemy": enemy_n, "army": s.army.duplicate(), "hero": GameState.hero_stats(),
		"title": title, "goal": goal, "win_text": win_text, "lose_text": lose_text,
	}
	Sfx.stop_world()
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func _apply_battle_result() -> void:
	var r: Dictionary = GameState.battle_result
	if r.is_empty():
		return
	GameState.battle_result = {}
	var s: Dictionary = GameState.sefer
	for k in r.get("lost", {}):
		s.army[k] = maxi(0, int(s.army.get(k, 0)) - int(r.lost[k]))
	var msgs: Array = []
	# kahraman tecrübesi
	var h: Dictionary = s.hero
	h.xp = int(h.xp) + int(r.get("kills", 0)) * 6 + int(r.get("hero_kills", 0)) * 10 + (60 if r.win else 15)
	while int(h.xp) >= 100 * int(h.level):
		h.xp = int(h.xp) - 100 * int(h.level)
		h.level = int(h.level) + 1
		h.points = int(h.points) + 1
		msgs.append("Seviye atladın! (KAHRAMAN ekranında puan dağıt)")
	if r.win:
		var tg: Dictionary = r.target
		s.fame = int(s.fame) + 6
		if str(tg.get("type", "")) == "city":
			var ci: int = int(tg.idx)
			var c: Dictionary = map.cities[ci]
			var old_owner: String = c.owner
			c.owner = "kayi"
			s.owners[c.name] = "kayi"
			var loot := 40 + int(c.size) * 30
			if r.get("plunder", false):
				loot *= 3
				s.food = int(s.food) + 20
				add_rel(old_owner, -20)
				for f in map.factions:
					if str(f.lang) == "tr" and f.id != "kayi":
						add_rel(f.id, -3)
				msgs.append("%s yağmalandı: %d altın, 20 erzak." % [c.name, loot])
			else:
				s.fame = int(s.fame) + 8 + int(c.size) * 4
				msgs.append("%s artık senin! Ganimet: %d altın." % [c.name, loot])
			s.gold = int(s.gold) + loot
		elif str(tg.get("type", "")) == "party":
			var loot2 := 30
			for mp in parties:
				if is_instance_valid(mp) and mp.pid == int(tg.pid):
					loot2 = 15 + mp.size * (6 if mp.kind == "kervan" else 3)
					mp.queue_free()
			s.gold = int(s.gold) + loot2
			msgs.append("Ganimet: %d altın." % loot2)
			if not s.quest.is_empty() and int(s.quest.party) == int(tg.pid):
				s.gold = int(s.gold) + int(s.quest.reward)
				add_rel(str(s.quest.faction), 25)
				s.fame = int(s.fame) + 8
				msgs.append("Görev tamam! %d altın ödül, dostluk arttı." % int(s.quest.reward))
				s.quest = {}
		# esirler
		var pc := 0
		for k in r.get("prisoners", {}):
			pc += int(r.prisoners[k])
		if pc > 0:
			match str(r.get("prisoner_action", "fidye")):
				"kat":
					var room: int = GameState.army_cap() - GameData.army_total(s.army)
					var added := 0
					for k in r.prisoners:
						var n := mini(int(r.prisoners[k]), room - added)
						if n > 0:
							s.army[k] = int(s.army.get(k, 0)) + n
							added += n
					msgs.append("%d esir orduna katıldı." % added)
				"birak":
					s.fame = int(s.fame) + pc / 2
					msgs.append("Esirleri serbest bıraktın; adın cömertlikle anılıyor.")
				_:
					s.prisoners = int(s.prisoners) + pc
					msgs.append("%d esir alındı (pazarda fidye karşılığı bırakabilirsin)." % pc)
	else:
		msgs.append("Bozgun... Ordu toparlanmak için geri çekildi.")
	if GameData.army_total(s.army) < 3:
		s.army.yaya = int(s.army.get("yaya", 0)) + 3
	GameState.save_sefer()
	call_deferred("toast", "  ".join(msgs))
