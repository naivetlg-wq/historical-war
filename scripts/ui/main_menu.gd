extends Control
## Ana menü: dönem seçimi, silah geliştirme, ayarlar ve "Savaşa Başla".

const GAME_SCENE := "res://scenes/game/game.tscn"
const GOLD := Color(0.95, 0.78, 0.4)
const CREAM := Color(0.95, 0.88, 0.76)

var _coins_label: Label
var _best_label: Label
var _era_buttons: Dictionary = {}
var _info_title: Label
var _info_body: Label
var _start_btn: Button
var _weapons_panel: PanelContainer
var _weapons_box: VBoxContainer
var _settings_panel: PanelContainer
var _reset_confirm := false
var _reset_btn: Button
var _char_screen: CharacterScreen
var _margin: MarginContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Engine.time_scale = 1.0
	get_tree().paused = false
	_build_background()
	_build_layout()
	_build_weapons_panel()
	_build_settings_panel()
	_char_screen = CharacterScreen.new()
	_char_screen.visible = false
	add_child(_char_screen)
	_char_screen.setup(_btn)
	_char_screen.changed.connect(_refresh)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_select_era(GameState.selected_era if EraDatabase.get_era(GameState.selected_era).get("implemented", false) else "ottoman")
	_refresh()
	GameState.coins_changed.connect(func(_c): _refresh())
	AudioManager.play_music("war_drums", -10.0)
	AudioManager.play_ambience("ambience_battle", -14.0)


# ================================================================= Görünüm
func _build_background() -> void:
	var bg := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.42, 0.22, 0.1), Color(0.14, 0.08, 0.05), Color(0.03, 0.02, 0.02)])
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.15)
	gt.fill_to = Vector2(1.1, 1.1)
	gt.width = 256
	gt.height = 256
	bg.texture = gt
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(bg)


func _lbl(text: String, size: int, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", max(3, size / 7))
	return l


func _btn(text: String, size: int = 24, min_size: Vector2 = Vector2(0, 58)) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = min_size
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.16, 0.1, 0.06, 0.9)
	normal.border_color = Color(0.7, 0.52, 0.28)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)
	normal.set_content_margin_all(10)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.3, 0.18, 0.08, 0.95)
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.45, 0.25, 0.1, 1)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.1, 0.08, 0.07, 0.8)
	disabled.border_color = Color(0.3, 0.25, 0.2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.45, 0.4))
	return b


func _card() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.04, 0.03, 0.82)
	sb.border_color = Color(0.6, 0.45, 0.25, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(22)
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _build_layout() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	_margin = margin
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	# Başlık satırı
	var top := HBoxContainer.new()
	root.add_child(top)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", -6)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_box)
	title_box.add_child(_lbl("HISTORICAL WAR", 56, GOLD))
	title_box.add_child(_lbl("TARİHÎ ASKERLER", 26, CREAM))
	var stats := VBoxContainer.new()
	top.add_child(stats)
	_coins_label = _lbl("Akçe: 0", 28, GOLD)
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_best_label = _lbl("Rekor: 0 m", 22)
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats.add_child(_coins_label)
	stats.add_child(_best_label)

	# Orta: dönem listesi + bilgi kartı
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 20)
	root.add_child(mid)

	var era_card := _card()
	era_card.custom_minimum_size = Vector2(440, 0)
	mid.add_child(era_card)
	var era_scroll := ScrollContainer.new()
	era_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	era_card.add_child(era_scroll)
	var era_list := VBoxContainer.new()
	era_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	era_list.add_theme_constant_override("separation", 8)
	era_scroll.add_child(era_list)
	era_list.add_child(_lbl("TARİHÎ DÖNEMLER", 22, GOLD))
	for id in EraDatabase.ERA_ORDER:
		var b := _btn("", 21, Vector2(0, 54))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_select_era.bind(id))
		era_list.add_child(b)
		_era_buttons[id] = b

	var info := _card()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(info)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 12)
	info.add_child(ivb)
	_info_title = _lbl("", 36, GOLD)
	ivb.add_child(_info_title)
	_info_body = _lbl("", 21)
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ivb.add_child(_info_body)
	_start_btn = _btn("SAVAŞA BAŞLA", 34, Vector2(0, 84))
	_start_btn.pressed.connect(_start_game)
	ivb.add_child(_start_btn)

	# Alt düğmeler
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	root.add_child(bottom)
	var cb := _btn("KARAKTER", 24, Vector2(220, 58))
	cb.pressed.connect(func():
		_click()
		_char_screen.refresh()
		_char_screen.visible = true)
	bottom.add_child(cb)
	var wb := _btn("SİLAHLAR", 24, Vector2(220, 58))
	wb.pressed.connect(func(): _click(); _weapons_panel.visible = true; _rebuild_weapons())
	bottom.add_child(wb)
	var sbtn := _btn("AYARLAR", 24, Vector2(220, 58))
	sbtn.pressed.connect(func(): _click(); _settings_panel.visible = true)
	bottom.add_child(sbtn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(spacer)
	bottom.add_child(_lbl("Prototip sürüm 0.1", 16, Color(0.7, 0.62, 0.5)))


func _overlay_panel(title: String) -> Array:
	var shade := PanelContainer.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0, 0, 0, 0.7)
	shade.add_theme_stylebox_override("panel", ssb)
	shade.visible = false
	add_child(shade)
	var center := CenterContainer.new()
	shade.add_child(center)
	var card := _card()
	card.custom_minimum_size = Vector2(820, 0)
	center.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)
	vb.add_child(_lbl(title, 30, GOLD))
	# İçerik kaydırılabilir: telefonda ekrana sığmazsa parmakla aşağı kaydırılır
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(780, 0)
	scroll.set_meta("overlay_scroll", true)
	vb.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	var close := _btn("KAPAT", 24, Vector2(0, 56))
	close.pressed.connect(func(): _click(); shade.visible = false)
	vb.add_child(close)
	return [shade, content]


func _build_weapons_panel() -> void:
	var r := _overlay_panel("SİLAH DÜKKÂNI")
	_weapons_panel = r[0]
	_weapons_box = r[1]


func _rebuild_weapons() -> void:
	for c in _weapons_box.get_children():
		c.queue_free()
	_weapons_box.add_child(_lbl("Akçe: %d" % GameState.coins, 22, GOLD))
	for cat in WeaponDatabase.CATEGORY_ORDER:
		_weapons_box.add_child(_lbl("— %s —" % WeaponDatabase.CATEGORY_NAMES[cat], 22, GOLD))
		for id in WeaponDatabase.ids_for_era("ottoman", cat):
			_weapons_box.add_child(_weapon_row(id))
	_weapons_box.add_child(_lbl("Her gruptan kuşandığın silah oyuna girer; oyunda SİLAH düğmesiyle aralarında geçersin.", 16, Color(0.75, 0.68, 0.58)))
	_resize_overlays()


func _weapon_row(id: String) -> Control:
	var w := WeaponDatabase.get_weapon(id)
	var owned := GameState.owns(id)
	var lvl := GameState.get_weapon_level(id)
	var st := WeaponDatabase.stats_for_level(id, lvl)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var info := "%s%s\n%s\n" % [w.name, ("   (Seviye %d/%d)" % [lvl, int(w.max_level)]) if owned else "", w.desc]
	if w.get("melee", false):
		info += "Hasar %d  •  Menzil %.1f m  •  Aynı anda %d düşman" % [int(st.damage), float(st.range), int(w.get("cleave", 1))]
	else:
		info += "Hasar %d  •  %s %d  •  Dolum %.1f sn" % [int(st.damage), "Ok" if w.model == "bow" else "Fişek", int(st.magazine), float(st.reload_time)]
	var txt := _lbl(info, 17)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(txt)
	var b: Button
	if not owned:
		b = _btn("SATIN AL\n%d akçe" % int(w.price), 16, Vector2(170, 62))
		b.disabled = GameState.coins < int(w.price)
		b.pressed.connect(func():
			if GameState.buy_weapon(id):
				AudioManager.play("sword_draw", -4.0, 0.0)
			_rebuild_weapons()
			_refresh())
	elif not GameState.is_equipped(id):
		b = _btn("KUŞAN", 18, Vector2(170, 62))
		b.pressed.connect(func():
			GameState.equip(id)
			_click()
			_rebuild_weapons())
	else:
		b = _btn("KUŞANILDI", 16, Vector2(170, 62))
		b.disabled = true
	row.add_child(b)
	if owned:
		var u: Button
		if lvl >= int(w.max_level):
			u = _btn("EN ÜST", 16, Vector2(150, 62))
			u.disabled = true
		else:
			var cost := WeaponDatabase.upgrade_cost(id, lvl)
			u = _btn("GELİŞTİR\n%d akçe" % cost, 16, Vector2(150, 62))
			u.disabled = GameState.coins < cost
			u.pressed.connect(func():
				if GameState.upgrade_weapon(id):
					AudioManager.play("reload", -6.0, 0.0)
				_rebuild_weapons()
				_refresh())
		row.add_child(u)
	return row


## Ayarlar/Silahlar pencereleri ekran yüksekliğini aşmasın.
func _resize_overlays() -> void:
	var h := get_viewport_rect().size.y
	for n in find_children("*", "ScrollContainer", true, false):
		if n.has_meta("overlay_scroll"):
			n.custom_minimum_size.y = max(200.0, h - 230.0)


## iPhone çentiği ve kenar boşlukları (güvenli alan).
func _apply_safe_area() -> void:
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	var vp := get_viewport_rect().size
	var left := 28.0
	var right := 28.0
	if win.x > 0 and safe.size.x > 0 and safe.size.x < win.x:
		var k := vp.x / float(win.x)
		left = max(28.0, safe.position.x * k + 8.0)
		right = max(28.0, (win.x - safe.end.x) * k + 8.0)
	_margin.add_theme_constant_override("margin_left", int(left))
	_margin.add_theme_constant_override("margin_right", int(right))
	_resize_overlays()


func _build_settings_panel() -> void:
	var r := _overlay_panel("AYARLAR")
	_settings_panel = r[0]
	var box: VBoxContainer = r[1]
	_settings_panel.visibility_changed.connect(_resize_overlays)

	var qrow := HBoxContainer.new()
	box.add_child(qrow)
	var ql := _lbl("Grafik kalitesi", 22)
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qrow.add_child(ql)
	var opt := OptionButton.new()
	opt.add_theme_font_size_override("font_size", 22)
	opt.custom_minimum_size = Vector2(220, 52)
	for t in ["Düşük", "Orta", "Yüksek"]:
		opt.add_item(t)
	opt.selected = int(GameState.settings.quality)
	opt.item_selected.connect(func(i): GameState.set_setting("quality", i))
	qrow.add_child(opt)

	var perf := CheckButton.new()
	perf.text = "Performans modu (zayıf telefonlar için, 30 FPS)"
	perf.add_theme_font_size_override("font_size", 20)
	perf.button_pressed = bool(GameState.settings.performance_mode)
	perf.toggled.connect(func(v): GameState.set_setting("performance_mode", v))
	box.add_child(perf)

	box.add_child(_slider_row("Efekt sesi", "sfx_volume", 0.0, 1.0))
	box.add_child(_slider_row("Müzik", "music_volume", 0.0, 1.0))
	box.add_child(_slider_row("Kaydırma hassasiyeti", "steer_sensitivity", 0.4, 2.0))

	_reset_btn = _btn("İLERLEMEYİ SIFIRLA", 18, Vector2(0, 50))
	_reset_btn.pressed.connect(func():
		if not _reset_confirm:
			_reset_confirm = true
			_reset_btn.text = "EMİN MİSİN? Tekrar bas (geri alınamaz)"
		else:
			GameState.reset_save()
			_reset_confirm = false
			_reset_btn.text = "İLERLEME SIFIRLANDI"
			_refresh())
	box.add_child(_reset_btn)


func _slider_row(title: String, key: String, mn: float, mx: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := _lbl(title, 22)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = 0.05
	s.value = float(GameState.settings.get(key, 1.0))
	s.custom_minimum_size = Vector2(300, 44)
	s.value_changed.connect(func(v): GameState.set_setting(key, v))
	if key == "music_volume":
		s.drag_ended.connect(func(_c): AudioManager.play_music("war_drums", -10.0))
	row.add_child(s)
	return row


# ================================================================= Davranış
func _click() -> void:
	AudioManager.play("ui_click")


func _refresh() -> void:
	_coins_label.text = "Akçe: %d" % GameState.coins
	_best_label.text = "Rekor: %d m" % GameState.best_distance
	for id in _era_buttons:
		var era := EraDatabase.get_era(id)
		var b: Button = _era_buttons[id]
		var status := ""
		if not era.get("implemented", false):
			status = "   (Yakında)"
		elif not EraDatabase.is_unlocked(id):
			status = "   (Kilitli: %d m)" % int(era.unlock_distance)
		b.text = era.name + status
		b.modulate = Color(1, 1, 1) if era.get("implemented", false) else Color(0.7, 0.66, 0.62)


func _select_era(id: String) -> void:
	_click()
	var era := EraDatabase.get_era(id)
	_info_title.text = era.name
	var body: String = str(era.subtitle) + "\n\n"
	if era.get("implemented", false):
		body += "Rütben: %s\nKarşındaki ordu: %s\nÖzel saldırı: %s\n\n" % [GameState.current_rank().name, era.enemy_faction, era.special_name]
		body += "Nasıl oynanır:\n• Ekranın sol yarısında parmağını sağa-sola kaydır.\n• ATEŞ düğmesine bas; nişan yakındaki düşmana kendiliğinden kayar.\n• Gösterge dolunca ŞAHİ TOP düğmesine bas.\n• Akçeyle KARAKTER bölümünden rütbe atla, SİLAHLAR'dan yeni silah al."
		GameState.selected_era = id
		_start_btn.disabled = not EraDatabase.is_unlocked(id)
		_start_btn.text = "SAVAŞA BAŞLA"
	else:
		body += "Bu dönem henüz geliştirilmedi. Osmanlı demosu tamamlandıktan sonra eklenecek.\nPlanlanan özel saldırı: %s" % era.special_name
		_start_btn.disabled = true
		_start_btn.text = "YAKINDA"
	_info_body.text = body
	for k in _era_buttons:
		var b: Button = _era_buttons[k]
		b.add_theme_color_override("font_color", GOLD if k == id else CREAM)


func _start_game() -> void:
	_click()
	GameState.save_game()
	AudioManager.stop_loops()
	get_tree().change_scene_to_file(GAME_SCENE)
