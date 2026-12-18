extends Control
## Ana menü: medeniyet → çağ → bölüm seçimi, karakter (rütbe), silah dükkânı,
## ayarlar, deneme modu ve "Savaşa Başla".

const GAME_SCENE := "res://scenes/game/game.tscn"
const GOLD := Color(0.95, 0.78, 0.4)
const CREAM := Color(0.95, 0.88, 0.76)

var _coins_label: Label
var _best_label: Label
var _civ_buttons: Dictionary = {}
var _age_buttons: Array = []
var _chapter_box: VBoxContainer
var _trial_btn: Button
var _sel_civ := "turks"
## Şimdilik yalnızca Türkler oynanabilir; diğer milletler grafik yenilemesi bitince açılacak.
const ACTIVE_CIVS := ["turks"]
var _sel_chapter := ""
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
	_sel_civ = EraDatabase.civ_of(GameState.selected_era)
	if not (_sel_civ in ACTIVE_CIVS):
		GameState.selected_era = "ottoman"
		_sel_civ = "turks"
	_select_era(GameState.selected_era if not EraDatabase.get_era(GameState.selected_era).is_empty() else "ottoman", false)
	_refresh()
	GameState.coins_changed.connect(func(_c): _refresh())
	AudioManager.play_music("music_menu", -10.0)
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
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	_margin = margin
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# Başlık satırı
	var top := HBoxContainer.new()
	root.add_child(top)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", -6)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_box)
	title_box.add_child(_lbl(tr("HISTORICAL WAR"), 42, GOLD))
	title_box.add_child(_lbl(tr("TARİHÎ ASKERLER"), 20, CREAM))
	var stats := VBoxContainer.new()
	top.add_child(stats)
	_coins_label = _lbl(tr("Akçe: 0"), 24, GOLD)
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_best_label = _lbl("Rekor: 0 m", 19)
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats.add_child(_coins_label)
	stats.add_child(_best_label)

	# Orta: medeniyet listesi + çağ/bölüm/bilgi kartı
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 20)
	root.add_child(mid)

	var civ_card := _card()
	civ_card.custom_minimum_size = Vector2(250, 0)
	mid.add_child(civ_card)
	var civ_scroll := ScrollContainer.new()
	civ_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	civ_card.add_child(civ_scroll)
	var civ_list := VBoxContainer.new()
	civ_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	civ_list.add_theme_constant_override("separation", 8)
	civ_scroll.add_child(civ_list)
	civ_list.add_child(_lbl(tr("MEDENİYETLER"), 22, GOLD))
	for id in EraDatabase.CIV_ORDER:
		var open_civ: bool = id in ACTIVE_CIVS
		var b := _btn(tr(EraDatabase.CIVS[id].name) + ("" if open_civ else "  " + tr("(Yakında)")), 20, Vector2(0, 46))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not open_civ
		if open_civ:
			b.pressed.connect(_select_civ.bind(id))
		civ_list.add_child(b)
		_civ_buttons[id] = b

	var info := _card()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(info)
	var iscroll := ScrollContainer.new()
	iscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	iscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ivb_outer := VBoxContainer.new()
	ivb_outer.add_theme_constant_override("separation", 10)
	info.add_child(ivb_outer)
	var age_row := HBoxContainer.new()
	age_row.add_theme_constant_override("separation", 8)
	ivb_outer.add_child(age_row)
	for i in 3:
		var ab := _btn(tr(EraDatabase.AGE_NAMES[i]), 19, Vector2(0, 46))
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.pressed.connect(_select_age.bind(i))
		age_row.add_child(ab)
		_age_buttons.append(ab)
	_info_title = _lbl("", 23, GOLD)
	ivb_outer.add_child(_info_title)
	# Bölümler solda, açıklama sağda (geniş ekranlarda yan yana sığar)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 14)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ivb_outer.add_child(split)
	var chscroll := ScrollContainer.new()
	chscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chscroll.custom_minimum_size = Vector2(330, 0)
	chscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(chscroll)
	_chapter_box = VBoxContainer.new()
	_chapter_box.add_theme_constant_override("separation", 6)
	_chapter_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chscroll.add_child(_chapter_box)
	iscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(iscroll)
	var ivb := VBoxContainer.new()
	ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ivb.add_theme_constant_override("separation", 8)
	iscroll.add_child(ivb)
	_info_body = _lbl("", 17)
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ivb.add_child(_info_body)
	_start_btn = _btn(tr("SAVAŞA BAŞLA"), 26, Vector2(0, 56))
	_start_btn.pressed.connect(_start_game)
	ivb_outer.add_child(_start_btn)

	# Alt düğmeler
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	root.add_child(bottom)
	var cb := _btn(tr("KARAKTER"), 22, Vector2(190, 50))
	cb.pressed.connect(func():
		_click()
		_char_screen.refresh()
		_char_screen.visible = true)
	bottom.add_child(cb)
	var wb := _btn(tr("SİLAHLAR"), 22, Vector2(190, 50))
	wb.pressed.connect(func(): _click(); _weapons_panel.visible = true; _rebuild_weapons())
	bottom.add_child(wb)
	var sbtn := _btn(tr("AYARLAR"), 22, Vector2(190, 50))
	sbtn.pressed.connect(func(): _click(); _settings_panel.visible = true)
	bottom.add_child(sbtn)
	_trial_btn = _btn(tr("DENEME MODU: KAPALI"), 19, Vector2(260, 50))
	_trial_btn.pressed.connect(_toggle_trial)
	bottom.add_child(_trial_btn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(spacer)
	bottom.add_child(_lbl(tr("Sürüm 0.4"), 16, Color(0.7, 0.62, 0.5)))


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
	var close := _btn(tr("KAPAT"), 24, Vector2(0, 56))
	close.pressed.connect(func(): _click(); shade.visible = false)
	vb.add_child(close)
	return [shade, content]


func _build_weapons_panel() -> void:
	var r := _overlay_panel(tr("SİLAH DÜKKÂNI"))
	_weapons_panel = r[0]
	_weapons_box = r[1]


func _rebuild_weapons() -> void:
	for c in _weapons_box.get_children():
		c.queue_free()
	var era := EraDatabase.get_era(GameState.selected_era)
	_weapons_box.add_child(_lbl(tr("%s  •  Akçe: %d%s") % [tr(era.get("name", "")), GameState.coins, tr("  •  DENEME MODU (hepsi açık)") if GameState.trial_mode else ""], 22, GOLD))
	for cat in WeaponDatabase.CATEGORY_ORDER:
		var ids := WeaponDatabase.ids_for_era(GameState.selected_era, cat)
		if ids.is_empty():
			continue
		_weapons_box.add_child(_lbl(tr("— %s —") % tr(WeaponDatabase.CATEGORY_NAMES[cat]), 22, GOLD))
		for id in ids:
			_weapons_box.add_child(_weapon_row(id))
	_weapons_box.add_child(_lbl(tr("Her gruptan kuşandığın silah oyuna girer; oyunda SİLAH düğmesiyle aralarında geçersin."), 16, Color(0.75, 0.68, 0.58)))
	_resize_overlays()


func _weapon_row(id: String) -> Control:
	var w := WeaponDatabase.get_weapon(id)
	var owned := GameState.owns(id)
	var lvl := GameState.get_weapon_level(id)
	var st := WeaponDatabase.stats_for_level(id, lvl)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var info := tr("%s%s\n%s\n") % [tr(w.name), (tr("   (Seviye %d/%d)") % [lvl, int(w.max_level)]) if owned else "", tr(w.desc)]
	if w.get("melee", false):
		info += tr("Hasar %d  •  Menzil %.1f m  •  Aynı anda %d düşman") % [int(st.damage), float(st.range), int(w.get("cleave", 1))]
	else:
		var ammo_name := tr("Fişek")
		match str(w.model):
			"bow", "longbow":
				ammo_name = tr("Ok")
			"crossbow":
				ammo_name = tr("Okluk")
			"javelin":
				ammo_name = tr("Cirit")
			"throwaxe":
				ammo_name = tr("Balta")
		info += tr("Hasar %d  •  %s %d  •  Dolum %.1f sn") % [int(st.damage), ammo_name, int(st.magazine), float(st.reload_time)]
	var txt := _lbl(info, 17)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(txt)
	var b: Button
	if not owned:
		b = _btn(tr("SATIN AL\n%d akçe") % int(w.price), 16, Vector2(170, 62))
		b.disabled = GameState.coins < int(w.price)
		b.pressed.connect(func():
			if GameState.buy_weapon(id):
				AudioManager.play("sword_draw", -4.0, 0.0)
			_rebuild_weapons()
			_refresh())
	elif not GameState.is_equipped(id):
		b = _btn(tr("KUŞAN"), 18, Vector2(170, 62))
		b.pressed.connect(func():
			GameState.equip(id)
			_click()
			_rebuild_weapons())
	else:
		b = _btn(tr("KUŞANILDI"), 16, Vector2(170, 62))
		b.disabled = true
	row.add_child(b)
	if owned and not GameState.trial_mode:
		var u: Button
		if lvl >= int(w.max_level):
			u = _btn(tr("EN ÜST"), 16, Vector2(150, 62))
			u.disabled = true
		else:
			var cost := WeaponDatabase.upgrade_cost(id, lvl)
			u = _btn(tr("GELİŞTİR\n%d akçe") % cost, 16, Vector2(150, 62))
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
	if win.y > 0 and safe.size.y > 0 and safe.end.y < win.y:
		_margin.add_theme_constant_override("margin_bottom", int(max(16.0, (win.y - safe.end.y) * vp.y / float(win.y) + 6.0)))
	if _char_screen:
		_char_screen.apply_insets(left, right)
	_resize_overlays()


func _build_settings_panel() -> void:
	var r := _overlay_panel(tr("AYARLAR"))
	_settings_panel = r[0]
	var box: VBoxContainer = r[1]
	_settings_panel.visibility_changed.connect(_resize_overlays)

	var qrow := HBoxContainer.new()
	box.add_child(qrow)
	var ql := _lbl(tr("Grafik kalitesi"), 22)
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qrow.add_child(ql)
	var opt := OptionButton.new()
	opt.add_theme_font_size_override("font_size", 22)
	opt.custom_minimum_size = Vector2(220, 52)
	for t in [tr("Düşük"), tr("Orta"), tr("Yüksek")]:
		opt.add_item(t)
	opt.selected = int(GameState.settings.quality)
	opt.item_selected.connect(func(i): GameState.set_setting("quality", i))
	qrow.add_child(opt)

	var lrow := HBoxContainer.new()
	box.add_child(lrow)
	var ll := _lbl("Dil / Language", 22)
	ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lrow.add_child(ll)
	var lopt := OptionButton.new()
	lopt.add_theme_font_size_override("font_size", 22)
	lopt.custom_minimum_size = Vector2(320, 52)
	lopt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for code in I18n.LANGS:
		lopt.add_item(I18n.LANG_NAMES[code])
	lopt.selected = I18n.LANGS.find(I18n.current())
	lopt.item_selected.connect(func(i):
		I18n.set_language(I18n.LANGS[i])
		get_tree().reload_current_scene())
	lrow.add_child(lopt)

	var crow := HBoxContainer.new()
	box.add_child(crow)
	var cl := _lbl("Kamera", 22)
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(cl)
	var copt := OptionButton.new()
	copt.add_theme_font_size_override("font_size", 22)
	copt.custom_minimum_size = Vector2(320, 52)
	for t in [tr("Arkadan (3. şahıs)"), tr("Birinci şahıs")]:
		copt.add_item(t)
	copt.selected = int(GameState.settings.get("camera_mode", 1))
	copt.item_selected.connect(func(i): GameState.set_setting("camera_mode", i))
	crow.add_child(copt)

	var perf := CheckButton.new()
	perf.text = tr("Performans modu (zayıf telefonlar için, 30 FPS)")
	perf.add_theme_font_size_override("font_size", 20)
	perf.button_pressed = bool(GameState.settings.performance_mode)
	perf.toggled.connect(func(v): GameState.set_setting("performance_mode", v))
	box.add_child(perf)

	box.add_child(_slider_row(tr("Efekt sesi"), "sfx_volume", 0.0, 1.0))
	box.add_child(_slider_row(tr("Müzik"), "music_volume", 0.0, 1.0))
	box.add_child(_slider_row(tr("Kaydırma hassasiyeti"), "steer_sensitivity", 0.4, 2.0))

	_reset_btn = _btn(tr("İLERLEMEYİ SIFIRLA"), 18, Vector2(0, 50))
	_reset_btn.pressed.connect(func():
		if not _reset_confirm:
			_reset_confirm = true
			_reset_btn.text = tr("EMİN MİSİN? Tekrar bas (geri alınamaz)")
		else:
			GameState.reset_save()
			_reset_confirm = false
			_reset_btn.text = tr("İLERLEME SIFIRLANDI")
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
		s.drag_ended.connect(func(_c): AudioManager.play_music("music_menu", -10.0))
	row.add_child(s)
	return row


# ================================================================= Davranış
func _click() -> void:
	AudioManager.play("ui_click")


func _refresh() -> void:
	_coins_label.text = tr("Akçe: %d") % GameState.coins
	_best_label.text = tr("Rekor: %d m") % GameState.best_distance
	for id in _civ_buttons:
		var b: Button = _civ_buttons[id]
		b.add_theme_color_override("font_color", GOLD if id == _sel_civ else (CREAM if id in ACTIVE_CIVS else Color(0.5, 0.47, 0.42)))
	var eras: Array = EraDatabase.CIVS[_sel_civ].eras
	for i in 3:
		var ab: Button = _age_buttons[i]
		var e := EraDatabase.get_era(eras[i])
		var locked := not EraDatabase.is_unlocked(eras[i])
		ab.text = tr("%s%s\n%s") % [tr(EraDatabase.AGE_NAMES[i]), tr("  (Kilitli)") if locked else "", tr(e.name)]
		ab.add_theme_font_size_override("font_size", 15)
		ab.add_theme_color_override("font_color", GOLD if eras[i] == GameState.selected_era else (Color(0.6, 0.55, 0.5) if locked else CREAM))
	_trial_btn.text = tr("DENEME MODU: %s") % (tr("AÇIK") if GameState.trial_mode else tr("KAPALI"))
	_trial_btn.add_theme_color_override("font_color", GOLD if GameState.trial_mode else CREAM)
	_update_info()


func _select_civ(id: String) -> void:
	_click()
	_sel_civ = id
	var eras: Array = EraDatabase.CIVS[id].eras
	var pick: String = eras[0]
	if EraDatabase.civ_of(GameState.selected_era) == id:
		pick = GameState.selected_era
	else:
		for e in eras:
			if EraDatabase.is_unlocked(e):
				pick = e
	_select_era(pick, false)


func _select_age(i: int) -> void:
	_select_era(EraDatabase.CIVS[_sel_civ].eras[i])


func _select_era(id: String, click: bool = true) -> void:
	if click:
		_click()
	GameState.selected_era = id
	_sel_civ = EraDatabase.civ_of(id)
	_sel_chapter = GameState.chapter_id(id)
	_rebuild_chapters()
	_refresh()


func _rebuild_chapters() -> void:
	for c in _chapter_box.get_children():
		c.queue_free()
	var id := GameState.selected_era
	var chs := EraDatabase.chapters(id)
	for i in chs.size():
		var ch: Dictionary = chs[i]
		var open := EraDatabase.is_chapter_unlocked(id, i)
		var done := GameState.is_chapter_done(id, ch.id)
		var b := _btn(tr("%s\n%s%s") % [tr(ch.name), tr(ch.year), tr("  • KAZANILDI") if done else ("" if open else tr("  • Kilitli"))], 15, Vector2(0, 50))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not open
		b.add_theme_color_override("font_color", GOLD if ch.id == _sel_chapter else CREAM)
		b.pressed.connect(func():
			_click()
			_sel_chapter = ch.id
			GameState.selected_chapter[id] = ch.id
			_rebuild_chapters()
			_update_info())
		_chapter_box.add_child(b)


func _update_info() -> void:
	var id := GameState.selected_era
	var era := EraDatabase.get_era(id)
	_info_title.text = tr("%s – %s") % [tr(EraDatabase.CIVS[_sel_civ].name), tr(era.name)]
	var ch := EraDatabase.get_chapter(id, _sel_chapter)
	var body := ""
	if not ch.is_empty():
		body += tr("%s\nKarşındaki ordu: %s\nHedef: %d m (zafer)  •  Harita: %s\n\n") % [tr(ch.desc), tr(EraDatabase.faction_name(ch.enemy)), int(ch.goal), tr(EraDatabase.get_biome(ch.biome).name)]
	var unit := GameState.current_rank()
	body += tr("Birliğin: %s%s  •  Asker dili: %s\n") % [tr(unit.name), tr("  (atlı)") if unit.get("mounted", false) else "", tr(EraDatabase.CIVS[_sel_civ].lang)]
	var tnames: Array = []
	var all_t: Array = era.get("tactics", [])
	for i in all_t.size():
		var tn: String = str(tr(EraDatabase.get_tactic(all_t[i]).get("name", "")))
		tnames.append(tn if EraDatabase.tactic_unlocked(id, i) else tn + tr(" (rütbe ile açılır)"))
	body += tr("Taktikler: %s\n") % ", ".join(tnames)
	if GameState.trial_mode:
		body += tr("\nDENEME MODU: Bütün medeniyetler, çağlar, birlikler, silahlar ve taktikler açık. Akçe ve rekor kaydedilmez.")
	else:
		body += tr("\nNasıl oynanır: Sol tarafta parmağını kaydırarak kaç, ATEŞ'e bas, gösterge dolunca taktiği kullan. TAKTİK ► ile taktik değiştir.")
	_info_body.text = body
	var unlocked := EraDatabase.is_unlocked(id)
	_start_btn.disabled = not unlocked
	_start_btn.text = tr("SAVAŞA BAŞLA") if unlocked else tr("KİLİTLİ: %s") % EraDatabase.unlock_hint(id)


func _toggle_trial() -> void:
	_click()
	GameState.trial_mode = not GameState.trial_mode
	_select_era(GameState.selected_era, false)
	if _char_screen.visible:
		_char_screen.refresh()


func _start_game() -> void:
	_click()
	GameState.save_game()
	AudioManager.stop_loops()
	get_tree().change_scene_to_file(GAME_SCENE)
