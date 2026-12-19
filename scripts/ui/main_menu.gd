extends Control
## Ana menü: medeniyet → çağ → bölüm seçimi, karakter (rütbe), silah dükkânı,
## ayarlar, deneme modu ve "Savaşa Başla".

const GAME_SCENE := "res://scenes/game/game.tscn"
const GOLD := Color(0.95, 0.78, 0.4)
const CREAM := Color(0.95, 0.88, 0.76)

var _coins_label: Label
var _best_label: Label
var _trial_btn: Button
var _sel_civ := "turks"
var _home: Control
var _civ_screen: Control
var _camp: Control
var _margins: Array = []
var _era_tabs: Array = []
var _map_tex: TextureRect
var _map_layer: Control
var _markers: Array = []          # [Button, chapter_id, index]
var _camp_title: Label
var _pulse := 0.0
## Şimdilik yalnızca Türkler oynanabilir; diğer milletler grafik yenilemesi bitince açılacak.
const ACTIVE_CIVS := ["turks", "french"]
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
var _last_era := ""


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
	_char_screen.civs = ACTIVE_CIVS
	_char_screen.setup(_btn)
	_char_screen.changed.connect(func():
		if GameState.selected_era != _last_era:
			_select_era(GameState.selected_era, false)
		else:
			_refresh())
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_sel_civ = EraDatabase.civ_of(GameState.selected_era)
	if not (_sel_civ in ACTIVE_CIVS):
		GameState.selected_era = "ottoman"
		_sel_civ = "turks"
	_select_era(GameState.selected_era if not EraDatabase.get_era(GameState.selected_era).is_empty() else "ottoman", false)
	_show_screen("home")
	_refresh()
	GameState.coins_changed.connect(func(_c): _refresh())
	AudioManager.play_music("music_menu", -10.0)
	AudioManager.play_ambience("ambience_battle", -14.0)


# ================================================================= Görünüm
func _build_background() -> void:
	var base := ColorRect.new()
	base.color = Color(0.03, 0.02, 0.015)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)


func _cover(path: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _shade(alpha_left: float, alpha_right: float) -> TextureRect:
	var t := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, alpha_left), Color(0, 0, 0, alpha_right)])
	gt.gradient = g
	gt.width = 64
	gt.height = 8
	t.texture = gt
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _screen_margin(parent: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 28)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 16)
	parent.add_child(m)
	_margins.append(m)
	return m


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
	_build_home()
	_build_civ_screen()
	_build_campaign()


# ---------------------------------------------------------------- 1) Karşılama ekranı
func _build_home() -> void:
	_home = Control.new()
	_home.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_home)
	_home.add_child(_cover("res://assets/ui/menu/menu_bg.jpg"))
	_home.add_child(_shade(0.78, 0.0))
	var margin := _screen_margin(_home)
	_margin = margin
	var root := HBoxContainer.new()
	margin.add_child(root)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.custom_minimum_size = Vector2(430, 0)
	root.add_child(col)
	var t := _lbl(tr("HISTORICAL WAR"), 58, GOLD)
	col.add_child(t)
	var st := _lbl(tr("TARİHÎ ASKERLER"), 24, CREAM)
	col.add_child(st)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	col.add_child(gap)
	var items := [
		[tr("KAMPANYA"), func(): _show_screen("civs")],
		[tr("KARAKTER"), func(): _char_screen.refresh(); _char_screen.visible = true],
		[tr("MAĞAZA"), func(): _weapons_panel.visible = true; _rebuild_weapons()],
		[tr("AYARLAR"), func(): _settings_panel.visible = true],
	]
	for it in items:
		var b := _btn(it[0], 28, Vector2(380, 66))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var cb: Callable = it[1]
		b.pressed.connect(func(): _click(); cb.call())
		col.add_child(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(spacer)
	var right := VBoxContainer.new()
	root.add_child(right)
	_coins_label = _lbl(tr("Akçe: 0"), 26, GOLD)
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_best_label = _lbl("Rekor: 0 m", 19)
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_coins_label)
	right.add_child(_best_label)
	var rsp := Control.new()
	rsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(rsp)
	var ver := _lbl(tr("Sürüm 0.5  •  HANAK GAME STUDIOS"), 15, Color(0.75, 0.66, 0.52))
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(ver)


# ---------------------------------------------------------------- 2) Millet seçimi
func _build_civ_screen() -> void:
	_civ_screen = Control.new()
	_civ_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_civ_screen)
	_civ_screen.add_child(_cover("res://assets/ui/menu/menu_bg.jpg"))
	_civ_screen.add_child(_shade(0.85, 0.7))
	var margin := _screen_margin(_civ_screen)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vb.add_child(top)
	var back := _btn(tr("◄ GERİ"), 22, Vector2(150, 54))
	back.pressed.connect(func(): _click(); _show_screen("home"))
	top.add_child(back)
	top.add_child(_lbl(tr("MİLLETİNİ SEÇ"), 36, GOLD))
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	center.add_child(grid)
	for id in EraDatabase.CIV_ORDER:
		grid.add_child(_civ_card(id))


func _civ_card(id: String) -> Control:
	var open_civ: bool = id in ACTIVE_CIVS
	var b := Button.new()
	b.custom_minimum_size = Vector2(340, 205)
	b.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(0.75, 0.56, 0.3) if open_civ else Color(0.35, 0.3, 0.25)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	var sh := sb.duplicate()
	sh.border_color = GOLD
	sh.set_border_width_all(4)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sh)
	b.add_theme_stylebox_override("pressed", sh)
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var img := "res://assets/ui/menu/civ_%s.jpg" % id
	b.add_child(_cover(img if ResourceLoader.exists(img) else "res://assets/ui/menu/civ_locked.jpg"))
	var sh2 := _shade(0.15, 0.75)
	sh2.rotation_degrees = 0
	b.add_child(sh2)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_END
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.offset_left = 16
	vb.offset_bottom = -12
	b.add_child(vb)
	vb.add_child(_lbl(tr(EraDatabase.CIVS[id].name).to_upper(), 30, GOLD if open_civ else Color(0.6, 0.55, 0.5)))
	var eras: Array = EraDatabase.CIVS[id].eras
	var names: Array = []
	for e in eras:
		names.append(str(tr(EraDatabase.get_era(e).get("name", ""))))
	var sub := _lbl(" • ".join(names) if open_civ else tr("Yakında"), 15, CREAM if open_civ else Color(0.55, 0.5, 0.45))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(270, 0)
	vb.add_child(sub)
	b.disabled = not open_civ
	if open_civ:
		b.pressed.connect(func(): _select_civ(id); _show_screen("campaign"))
	return b


# ---------------------------------------------------------------- 3) Kampanya haritası
func _build_campaign() -> void:
	_camp = Control.new()
	_camp.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_camp)
	var margin := _screen_margin(_camp)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)
	var back := _btn(tr("◄ GERİ"), 20, Vector2(130, 56))
	back.pressed.connect(func(): _click(); _show_screen("civs"))
	top.add_child(back)
	_camp_title = _lbl("", 28, GOLD)
	_camp_title.custom_minimum_size = Vector2(190, 0)
	top.add_child(_camp_title)
	for i in 3:
		var ab := _btn("", 15, Vector2(0, 56))
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.pressed.connect(_select_age.bind(i))
		top.add_child(ab)
		_era_tabs.append(ab)
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 12)
	vb.add_child(mid)
	# Harita alanı
	var frame := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.05, 0.035, 0.025)
	fsb.border_color = Color(0.6, 0.45, 0.25)
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", fsb)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_stretch_ratio = 1.9
	mid.add_child(frame)
	var holder := Control.new()
	holder.clip_contents = true
	frame.add_child(holder)
	_map_tex = TextureRect.new()
	_map_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_map_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_map_tex)
	_map_layer = Control.new()
	_map_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_map_layer)
	_map_layer.draw.connect(_draw_routes)
	holder.resized.connect(_layout_markers)
	# Bilgi kartı
	var info := _card()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(info)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 8)
	info.add_child(ivb)
	_info_title = _lbl("", 24, GOLD)
	_info_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ivb.add_child(_info_title)
	var iscroll := ScrollContainer.new()
	iscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	iscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ivb.add_child(iscroll)
	_info_body = _lbl("", 16)
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iscroll.add_child(_info_body)
	_trial_btn = _btn(tr("DENEME MODU: KAPALI"), 15, Vector2(0, 42))
	_trial_btn.pressed.connect(_toggle_trial)
	ivb.add_child(_trial_btn)
	if GameState.is_desktop():
		# Bilgisayar sürümü tam oyundur: deneme (demo) modu yok
		_trial_btn.visible = false
		GameState.trial_mode = false
	_start_btn = _btn(tr("SAVAŞA BAŞLA"), 26, Vector2(0, 62))
	_start_btn.pressed.connect(_start_game)
	ivb.add_child(_start_btn)


func _show_screen(name: String) -> void:
	_home.visible = name == "home"
	_civ_screen.visible = name == "civs"
	_camp.visible = name == "campaign"
	if name == "campaign":
		_rebuild_chapters()
		_refresh()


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
	var r := _overlay_panel(tr("MAĞAZA – SİLAH DÜKKÂNI"))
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
	for mg in _margins:
		mg.add_theme_constant_override("margin_left", int(left))
		mg.add_theme_constant_override("margin_right", int(right))
		if win.y > 0 and safe.size.y > 0 and safe.end.y < win.y:
			mg.add_theme_constant_override("margin_bottom", int(max(16.0, (win.y - safe.end.y) * vp.y / float(win.y) + 6.0)))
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
	_camp_title.text = tr(EraDatabase.CIVS[_sel_civ].name).to_upper()
	var eras: Array = EraDatabase.CIVS[_sel_civ].eras
	for i in 3:
		var ab: Button = _era_tabs[i]
		var e := EraDatabase.get_era(eras[i])
		var locked := not EraDatabase.is_unlocked(eras[i])
		ab.text = "%s%s\n%s" % [tr(EraDatabase.AGE_NAMES[i]), ("  🔒" if locked else ""), tr(e.name)]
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
	_last_era = id
	_sel_civ = EraDatabase.civ_of(id)
	_sel_chapter = GameState.chapter_id(id)
	_rebuild_chapters()
	_refresh()


## Haritadaki savaş noktaları: kazanılan (altın ✓), açık (kırmızı, nabız gibi atar), kilitli (gri).
func _rebuild_chapters() -> void:
	if _map_layer == null:
		return
	for m in _markers:
		(m[0] as Control).queue_free()
	_markers.clear()
	var id := GameState.selected_era
	if CampaignData.has_map(id):
		# seçili savaşın yılındaki devlet sınırlarıyla harita
		var chp := "res://assets/ui/maps/ch_%s.jpg" % _sel_chapter
		_map_tex.texture = load(chp) if ResourceLoader.exists(chp) else load(CampaignData.MAPS[id].image)
	var chs := EraDatabase.chapters(id)
	for i in chs.size():
		var ch: Dictionary = chs[i]
		var open := EraDatabase.is_chapter_unlocked(id, i)
		var done := GameState.is_chapter_done(id, ch.id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(54, 54)
		b.size = Vector2(54, 54)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(27)
		sb.set_border_width_all(4)
		if done:
			sb.bg_color = Color(0.85, 0.65, 0.2)
			sb.border_color = Color(0.3, 0.18, 0.05)
			b.text = "✓"
		elif open:
			sb.bg_color = Color(0.7, 0.08, 0.05)
			sb.border_color = Color(1.0, 0.85, 0.5)
			b.text = str(i + 1)
		else:
			sb.bg_color = Color(0.25, 0.22, 0.2)
			sb.border_color = Color(0.5, 0.45, 0.4)
			b.text = "🔒"
		if ch.id == _sel_chapter:
			sb.border_color = Color(1, 0.95, 0.7)
			sb.set_border_width_all(6)
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, sb)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_font_size_override("font_size", 22)
		b.add_theme_color_override("font_color", Color(1, 0.96, 0.85))
		b.add_theme_color_override("font_disabled_color", Color(0.8, 0.75, 0.7))
		b.disabled = not open
		b.pivot_offset = Vector2(27, 27)
		var tag := PanelContainer.new()
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color(0.08, 0.05, 0.03, 0.78)
		tsb.set_corner_radius_all(6)
		tsb.set_content_margin_all(5)
		tag.add_theme_stylebox_override("panel", tsb)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := _lbl("%s\n%s" % [tr(ch.name), tr(ch.year)], 15, CREAM if open else Color(0.75, 0.7, 0.62))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_child(lbl)
		b.add_child(tag)
		# yazı: tek sıradakiler noktanın altında, çift sıradakiler üstünde (yakın savaşlar çakışmasın)
		tag.resized.connect(func():
			tag.position = Vector2(27 - tag.size.x * 0.5, 58 if i % 2 == 0 else -tag.size.y - 4))
		b.pressed.connect(func():
			_click()
			_sel_chapter = ch.id
			GameState.selected_chapter[id] = ch.id
			_rebuild_chapters()
			_update_info())
		_map_layer.add_child(b)
		_markers.append([b, ch.id, i])
	_map_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	_layout_markers.call_deferred()


func _map_rect() -> Rect2:
	var area: Vector2 = _map_layer.size
	if _map_tex.texture == null or area.x <= 0:
		return Rect2(Vector2.ZERO, area)
	var ts := _map_tex.texture.get_size()
	var k: float = min(area.x / ts.x, area.y / ts.y)
	var sz := ts * k
	return Rect2((area - sz) * 0.5, sz)


func _layout_markers() -> void:
	if not CampaignData.has_map(GameState.selected_era):
		return
	var r := _map_rect()
	for m in _markers:
		var uv := CampaignData.uv(GameState.selected_era, m[1])
		(m[0] as Control).position = r.position + uv * r.size - Vector2(27, 27)
	_map_layer.queue_redraw()


## Bölümler arası ilerleme yolu (kesik çizgi), kazanılan kısım altın.
func _draw_routes() -> void:
	if _markers.size() < 2:
		return
	var id := GameState.selected_era
	for k in range(1, _markers.size()):
		var a: Vector2 = (_markers[k - 1][0] as Control).position + Vector2(27, 27)
		var c: Vector2 = (_markers[k][0] as Control).position + Vector2(27, 27)
		var done := GameState.is_chapter_done(id, _markers[k - 1][1])
		var col := Color(0.95, 0.75, 0.3, 0.95) if done else Color(0.25, 0.15, 0.08, 0.8)
		var d := a.distance_to(c)
		var n := int(d / 16.0)
		for j in n:
			if j % 2 == 0:
				_map_layer.draw_line(a.lerp(c, float(j) / n), a.lerp(c, float(j + 1) / n), col, 4.0, true)


func _process(delta: float) -> void:
	if _camp == null or not _camp.visible:
		return
	_pulse += delta * 3.0
	var id := GameState.selected_era
	for m in _markers:
		var b: Button = m[0]
		var open := not b.disabled and not GameState.is_chapter_done(id, m[1])
		b.scale = Vector2.ONE * (1.0 + 0.1 * sin(_pulse)) if open else Vector2.ONE


func _update_info() -> void:
	var id := GameState.selected_era
	var era := EraDatabase.get_era(id)
	var ch := EraDatabase.get_chapter(id, _sel_chapter)
	_info_title.text = tr(ch.name) if not ch.is_empty() else tr(era.name)
	var body := ""
	if not ch.is_empty():
		body += tr("%s  •  %s\n\n%s\n\nKarşındaki ordu: %s\nHedef: %d m (zafer)\nHarita: %s\n\n") % [tr(ch.year), tr(era.name), tr(ch.desc), tr(EraDatabase.faction_name(ch.enemy)), int(ch.goal), tr(EraDatabase.get_biome(ch.biome).name)]
	var unit := GameState.current_rank()
	body += tr("Birliğin: %s%s\nAsker dili: %s\n") % [tr(unit.name), tr("  (atlı)") if unit.get("mounted", false) else "", tr(EraDatabase.CIVS[_sel_civ].lang)]
	var tnames: Array = []
	var all_t: Array = era.get("tactics", [])
	for i in all_t.size():
		var tn: String = str(tr(EraDatabase.get_tactic(all_t[i]).get("name", "")))
		tnames.append(tn if EraDatabase.tactic_unlocked(id, i) else tn + tr(" (rütbe ile açılır)"))
	body += tr("Taktikler: %s\n") % ", ".join(tnames)
	if GameState.trial_mode:
		body += tr("\nDENEME MODU: Bütün medeniyetler, çağlar, birlikler, silahlar ve taktikler açık. Akçe ve rekor kaydedilmez.")
	_info_body.text = body
	var unlocked := EraDatabase.is_unlocked(id)
	_start_btn.disabled = not unlocked
	_start_btn.text = tr("SAVAŞA BAŞLA") if unlocked else tr("KİLİTLİ: %s") % EraDatabase.unlock_hint(id)


func _toggle_trial() -> void:
	if GameState.is_desktop():
		return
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
