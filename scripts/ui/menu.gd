extends Node3D
## Ana menü: arka planda canlı sahil (atlı kıyı boyunca koşar, kamera yavaşça döner).
## Butonlar: HİKÂYE, AYARLAR.

const UI := preload("res://scripts/ui/ui_style.gd")

var world: World
var rider: Rider
var rig: CameraRig
var _root: Control
var _settings: Control
var _main_box: VBoxContainer
var _quality_btns: Array = []


func _ready() -> void:
	world = World.new()
	add_child(world)
	world.build(int(GameState.settings.quality))
	rider = Rider.new()
	add_child(rider)
	rider.setup(world, "turk_medieval")
	rider.place(Vector3(60, 0, -60), -1.4)
	rider.auto_path = true
	rig = CameraRig.new()
	add_child(rig)
	rig.target = rider
	rig.distance = 34.0
	rig.auto_orbit = true
	rig.snap()
	rig.yaw = 0.3
	Sfx.start_world(world, rider)
	Sfx.music("menu")
	_build_ui()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_root)
	# solda yumuşak karartma: yazılar okunur kalsın
	var grad := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.06, 0.04, 0.02, 0.62), Color(0.06, 0.04, 0.02, 0.0)])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 256; gt.height = 8
	grad.texture = gt
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	grad.custom_minimum_size = Vector2(620, 0)
	grad.size = Vector2(620, 720)
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(grad)
	_main_box = VBoxContainer.new()
	_main_box.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_main_box.position = Vector2(90, -200)
	_main_box.add_theme_constant_override("separation", 14)
	_root.add_child(_main_box)
	var title := UI.label("AKINCI", 96, UI.CREAM, true, true)
	_main_box.add_child(title)
	var sub := UI.label("KUM, KILIÇ VE RÜZGÂR", 22, UI.GOLD, true, true)
	_main_box.add_child(sub)
	var sp := Control.new(); sp.custom_minimum_size = Vector2(0, 34)
	_main_box.add_child(sp)
	var story := UI.button("HİKÂYE", 32, Vector2(380, 76))
	story.pressed.connect(_start_story)
	_main_box.add_child(story)
	var war := UI.button("SAVAŞ MODU", 32, Vector2(380, 76))
	war.pressed.connect(func(): Sfx.click(); get_tree().change_scene_to_file("res://scenes/custom_battle.tscn"))
	_main_box.add_child(war)
	var settings := UI.button("AYARLAR", 32, Vector2(380, 76))
	settings.pressed.connect(_open_settings)
	_main_box.add_child(settings)
	var ver := UI.label("Deneme sürümü 0.9  •  HANAK GAME STUDIOS", 15, Color(1, 1, 1, 0.6), true)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(90, -46)
	_root.add_child(ver)
	# giriş: yazılar yavaşça belirir
	_main_box.modulate.a = 0.0
	create_tween().tween_property(_main_box, "modulate:a", 1.0, 1.6).set_delay(0.4)


func _start_story() -> void:
	Sfx.click()
	_main_box.visible = false
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.055, 0.035, 0.82)
	sb.border_color = Color(UI.GOLD, 0.6); sb.set_border_width_all(2); sb.set_corner_radius_all(8)
	sb.content_margin_left = 36; sb.content_margin_right = 36; sb.content_margin_top = 26; sb.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel.position = Vector2(80, -230)
	panel.custom_minimum_size = Vector2(560, 0)
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UI.label("HİKÂYE", 34, UI.CREAM, true, true))
	var has_save := FileAccess.file_exists(GameState.SEFER)
	var sefer := UI.button("SEFERE DEVAM ET" if has_save else "SEFER HARİTASI · 1299", 26, Vector2(488, 80))
	sefer.add_theme_color_override("font_color", UI.GOLD)
	sefer.pressed.connect(func():
		Sfx.click()
		Sfx.stop_world()
		GameState.sefer = {}
		get_tree().change_scene_to_file("res://scenes/campaign.tscn"))
	box.add_child(sefer)
	if has_save:
		var yeni := UI.button("YENİ SEFER", 20, Vector2(488, 56))
		yeni.pressed.connect(func():
			Sfx.click()
			Sfx.stop_world()
			GameState.new_sefer()
			GameState.save_sefer()
			get_tree().change_scene_to_file("res://scenes/campaign.tscn"))
		box.add_child(yeni)
	box.add_child(UI.label("Denemeler", 18, Color(1, 1, 1, 0.6), true))
	for ch in [["BÖLÜM I", "Sahil Gözcüsü", "res://scenes/game.tscn"], ["BÖLÜM II", "Kumsaldaki Çarpışma", "res://scenes/battle.tscn"]]:
		var b := UI.button("%s  –  %s" % [ch[0], ch[1]], 24, Vector2(488, 70))
		var path: String = ch[2]
		b.pressed.connect(func():
			Sfx.click()
			Sfx.music("game")
			Sfx.stop_world()
			get_tree().change_scene_to_file(path))
		box.add_child(b)
	var back := UI.button("GERİ", 22, Vector2(488, 56))
	back.pressed.connect(func():
		Sfx.click()
		panel.queue_free()
		_main_box.visible = true)
	box.add_child(back)


# ------------------------------------------------------------------ ayarlar
func _open_settings() -> void:
	Sfx.click()
	_main_box.visible = false
	_settings = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.055, 0.035, 0.82)
	sb.border_color = Color(UI.GOLD, 0.6); sb.set_border_width_all(2); sb.set_corner_radius_all(8)
	sb.content_margin_left = 36; sb.content_margin_right = 36; sb.content_margin_top = 26; sb.content_margin_bottom = 26
	_settings.add_theme_stylebox_override("panel", sb)
	_settings.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_settings.position = Vector2(80, -250)
	_settings.custom_minimum_size = Vector2(520, 0)
	_root.add_child(_settings)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_settings.add_child(v)
	v.add_child(UI.label("AYARLAR", 40, UI.CREAM, true, true))
	for pair in [["Müzik", "music"], ["Ses efektleri", "sfx"]]:
		v.add_child(UI.label(pair[0], 20, UI.GOLD, true))
		var s := HSlider.new()
		s.min_value = 0.0; s.max_value = 1.0; s.step = 0.05
		s.value = float(GameState.settings[pair[1]])
		s.custom_minimum_size = Vector2(440, 36)
		var key: String = pair[1]
		s.value_changed.connect(func(val):
			GameState.settings[key] = val
			GameState.apply_audio())
		v.add_child(s)
	v.add_child(UI.label("Grafik kalitesi", 20, UI.GOLD, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_quality_btns.clear()
	for i in 3:
		var b := UI.button(["DÜŞÜK", "ORTA", "YÜKSEK"][i], 18, Vector2(140, 52))
		b.pressed.connect(func():
			Sfx.click()
			GameState.settings.quality = i
			_mark_quality())
		row.add_child(b)
		_quality_btns.append(b)
	_mark_quality()
	v.add_child(UI.label("Kalite değişikliği bir sonraki oyunda uygulanır.", 15, Color(1, 1, 1, 0.6)))
	var back := UI.button("KAYDET VE DÖN", 24, Vector2(440, 62))
	back.pressed.connect(func():
		Sfx.click()
		GameState.save()
		rig.apply_quality(int(GameState.settings.quality))
		_settings.queue_free()
		_main_box.visible = true)
	v.add_child(back)


func _mark_quality() -> void:
	for i in _quality_btns.size():
		(_quality_btns[i] as Button).add_theme_color_override("font_color", UI.GOLD if i == int(GameState.settings.quality) else UI.CREAM)


func _process(_d: float) -> void:
	Sfx.update_world(rider)
