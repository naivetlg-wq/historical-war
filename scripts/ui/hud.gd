class_name HUD
extends CanvasLayer
## Oyun içi arayüz: can, fişek, özel saldırı göstergesi, mesafe, akçe,
## dokunmatik düğmeler (ATEŞ, DOLDUR, SİLAH, ÖZEL, DURAKLAT), sol yarıda
## parmakla kaydırarak sağa-sola hareket, hasar efekti, oyun sonu ekranı.

signal steer(meters: float)
signal restart_pressed
signal menu_pressed
signal pause_toggled
signal tactic_switch
signal camera_toggle

const GOLD := Color(0.95, 0.78, 0.4)

var _vp_size := Vector2(1280, 720)
var _root: Control
var _health_bar: ProgressBar
var _dist_label: Label
var _kills_label: Label
var _coins_label: Label
var _ammo_label: Label
var _weapon_label: Label
var _reload_label: Label
var _special_bar: TextureProgressBar
var _special_label: Label
var _special_btn: TouchScreenButton
var _fire_btn: TouchScreenButton
var _reload_btn: TouchScreenButton
var _switch_btn: TouchScreenButton
var _pause_btn: TouchScreenButton
var _btn_labels: Dictionary = {}
var _tactic_btn: Button
var _camera_btn: Button
var _victory: Label
# Sağ alttaki küçük taktik ekranı (top / mancınık atışları burada izlenir)
var _pip: PanelContainer
var _pip_vp: SubViewport
var _pip_cam: Camera3D
var _pip_title: Label
var _pip_t := 0.0
var _crosshair: Control
var _vignette: ColorRect
var _vignette_mat: ShaderMaterial
var _popup: Label
var _hint: Label
var _game_over: PanelContainer
var _pause_panel: PanelContainer
var _go_stats: Label
var _top_bar: HBoxContainer
var _steer_index := -1
var _damage_flash := 0.0
var _low_health := 0.0
var _hit_flash := 0.0
var _special_ready := false
var _pulse_t := 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_vignette()
	_build_top_bar()
	_build_crosshair()
	_build_buttons()
	_build_popup()
	_build_panels()
	get_viewport().size_changed.connect(_layout)
	_layout()


# ================================================================= Yardımcılar
static func _circle_tex(radius: int, fill: Color, ring: Color, ring_w: float = 4.0) -> ImageTexture:
	var s := radius * 2
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var d := Vector2(x - radius + 0.5, y - radius + 0.5).length()
			var c := Color(0, 0, 0, 0)
			if d <= radius:
				c = fill
				if d >= radius - ring_w:
					c = ring
				var aa: float = clamp(radius - d, 0.0, 1.0)
				c.a *= aa
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _label(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", max(4, size / 6))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _touch_button(action: String, radius: int, fill: Color, ring: Color, text: String, font: int) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = _circle_tex(radius, fill, ring)
	b.texture_pressed = _circle_tex(radius, fill.lightened(0.25), ring.lightened(0.3))
	var shape := CircleShape2D.new()
	shape.radius = radius
	b.shape = shape
	b.shape_centered = true
	b.action = action
	b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	if GameState.is_desktop():
		b.modulate = Color(1, 1, 1, 0)        # bilgisayarda dokunmatik butonlar görünmez; klavye-fare kullanılır
	add_child(b)
	var l := _label(text, font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(radius * 2, radius * 2)
	b.add_child(l)
	_btn_labels[action] = l
	return b


# ================================================================= Kurulum
func _build_vignette() -> void:
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float damage = 0.0;
uniform float base_dark = 0.45;
void fragment() {
	vec2 p = UV - 0.5;
	float d = length(p * vec2(1.0, 0.8));
	float v = smoothstep(0.3, 0.75, d);
	vec3 col = mix(vec3(0.0), vec3(0.55, 0.0, 0.0), clamp(damage, 0.0, 1.0));
	COLOR = vec4(col, v * (base_dark + damage * 0.8));
}
"""
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = sh
	_vignette.material = _vignette_mat
	_root.add_child(_vignette)


func _build_top_bar() -> void:
	var hb := HBoxContainer.new()
	_top_bar = hb
	hb.position = Vector2(24, 18)
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(hb)
	hb.add_child(_label(tr("CAN"), 22, Color(0.95, 0.85, 0.75)))
	_health_bar = ProgressBar.new()
	_health_bar.custom_minimum_size = Vector2(240, 22)
	_health_bar.max_value = 100
	_health_bar.value = 100
	_health_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(4)
	bg.border_color = Color(0.9, 0.75, 0.45, 0.7)
	bg.set_border_width_all(2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.72, 0.1, 0.08)
	fg.set_corner_radius_all(3)
	_health_bar.add_theme_stylebox_override("background", bg)
	_health_bar.add_theme_stylebox_override("fill", fg)
	_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_health_bar)

	var center := VBoxContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.name = "Center"
	_root.add_child(center)
	_dist_label = _label("0 m", 34, Color.WHITE)
	_dist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_dist_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)
	_kills_label = _label(tr("Öldürme: 0"), 22, Color(0.95, 0.85, 0.75))
	_coins_label = _label(tr("Akçe: 0"), 22, GOLD)
	row.add_child(_kills_label)
	row.add_child(_coins_label)

	_hint = _label(tr("A / D veya ◄ ►: kaç   •   Sol tık / Boşluk: saldır   •   R: doldur   •   Sağ tık / Q: özel saldırı   •   Tekerlek / Tab: silah   •   T: taktik   •   Esc: duraklat")
		if GameState.is_desktop() else tr("◄  Sol tarafta parmağını kaydırarak sağa-sola kaç  ►"), 17 if GameState.is_desktop() else 24, Color(1, 1, 1, 0.85))
	_root.add_child(_hint)


func _build_crosshair() -> void:
	_crosshair = Control.new()
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(_draw_crosshair)
	_root.add_child(_crosshair)


func _draw_crosshair() -> void:
	var c := Color(1, 1, 1, 0.75)
	if _hit_flash > 0.0:
		c = Color(1, 0.3, 0.2, 1.0)
	var g := 7.0 + _hit_flash * 6.0
	var l := 9.0
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		_crosshair.draw_line(d * g, d * (g + l), Color(0, 0, 0, 0.6), 4.0)
		_crosshair.draw_line(d * g, d * (g + l), c, 2.0)
	_crosshair.draw_circle(Vector2.ZERO, 2.0, c)


func _build_buttons() -> void:
	_fire_btn = _touch_button("fire", 82, Color(0.55, 0.08, 0.06, 0.55), Color(0.95, 0.75, 0.4, 0.9), tr("ATEŞ"), 30)
	_reload_btn = _touch_button("reload", 46, Color(0.1, 0.1, 0.1, 0.5), Color(0.9, 0.9, 0.9, 0.7), tr("DOLDUR"), 16)
	_switch_btn = _touch_button("switch_weapon", 42, Color(0.1, 0.1, 0.1, 0.5), Color(0.9, 0.9, 0.9, 0.7), tr("SİLAH"), 16)
	_pause_btn = _touch_button("pause", 32, Color(0.1, 0.1, 0.1, 0.5), Color(0.9, 0.9, 0.9, 0.7), tr("II"), 22)

	# Özel saldırı: dairesel dolum göstergesi + düğme
	_special_bar = TextureProgressBar.new()
	_special_bar.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	_special_bar.texture_under = _circle_tex(62, Color(0, 0, 0, 0.5), Color(0.4, 0.35, 0.3, 0.8), 8.0)
	_special_bar.texture_progress = _circle_tex(62, Color(0, 0, 0, 0), GOLD, 8.0)
	_special_bar.max_value = 100
	_special_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_special_bar)
	_special_btn = _touch_button("special", 54, Color(0.25, 0.18, 0.1, 0.4), Color(0, 0, 0, 0), "", 18)
	_special_label = _label(tr("ŞAHİ\nTOP"), 19, Color(0.9, 0.85, 0.75))
	_special_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_special_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_special_label.size = Vector2(124, 124)
	_special_bar.add_child(_special_label)

	_ammo_label = _label("5 / 5", 36, Color.WHITE)
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_ammo_label)
	_weapon_label = _label("", 20, Color(0.95, 0.85, 0.75))
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_weapon_label)
	_reload_label = _label(tr("DOLDURULUYOR..."), 22, GOLD)
	_reload_label.visible = false
	_root.add_child(_reload_label)

	# Taktik değiştir + kamera düğmeleri (dokunmatik için Button; oyun duraklamaz)
	_tactic_btn = _small_button(tr("TAKTİK ►"))
	_tactic_btn.pressed.connect(func(): tactic_switch.emit())
	_camera_btn = _small_button(tr("KAMERA"))
	_camera_btn.pressed.connect(func(): camera_toggle.emit())
	_camera_btn.visible = false   # yalnızca birinci şahıs
	_victory = _label("", 40, GOLD)
	_victory.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory.modulate.a = 0.0
	_root.add_child(_victory)


## Küçük taktik ekranını açar. Kamera topçu bataryasını izler.
func show_pip(cam_pos: Vector3, look_at_pos: Vector3, title: String, duration: float) -> void:
	if _pip == null:
		_pip = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.04, 0.03, 0.9)
		sb.border_color = Color(0.85, 0.7, 0.45)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(3)
		_pip.add_theme_stylebox_override("panel", sb)
		_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pip.add_child(vb)
		_pip_title = _label("", 15, GOLD)
		_pip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(_pip_title)
		var c := SubViewportContainer.new()
		c.stretch = true
		c.custom_minimum_size = Vector2(320, 180)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(c)
		_pip_vp = SubViewport.new()
		_pip_vp.size = Vector2i(320, 180)
		_pip_vp.world_3d = get_viewport().world_3d
		_pip_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		c.add_child(_pip_vp)
		_pip_cam = Camera3D.new()
		_pip_cam.fov = 50.0
		_pip_cam.far = 400.0
		_pip_cam.cull_mask = 0xFFFFF
		# Sinematik görünüm: hafif sıcak, kontrastlı
		var env := Environment.new()
		env.background_mode = Environment.BG_SKY
		var main_env := get_viewport().get_camera_3d().get_world_3d().environment if get_viewport().get_camera_3d() else null
		if main_env:
			env = main_env.duplicate()
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.15
		env.adjustment_saturation = 0.85
		_pip_cam.environment = env
		_pip_vp.add_child(_pip_cam)
		_root.add_child(_pip)
	_pip_title.text = title
	_pip_cam.position = cam_pos
	_pip_cam.look_at(look_at_pos, Vector3.UP)
	_pip_cam.current = true
	_pip.visible = true
	_pip.modulate.a = 0.0
	create_tween().tween_property(_pip, "modulate:a", 1.0, 0.25)
	_pip_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_pip_t = duration
	_layout_pip()


func hide_pip() -> void:
	if _pip and _pip.visible:
		var tw := create_tween()
		tw.tween_property(_pip, "modulate:a", 0.0, 0.3)
		tw.tween_callback(func():
			_pip.visible = false
			_set_special_ui_visible(true)
			_pip_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED)


func _layout_pip() -> void:
	if _pip == null:
		return
	var ins := _safe_insets()
	var w := _vp_size.x - ins.y
	_pip.reset_size()
	# Sağ alt köşe: ATEŞ ve DOLDUR düğmelerinin hemen solu. Taktik göstergesi bu sırada gizlenir.
	var x := w - 82 * 2 - 36 - 46 * 2 - 24 - 14 - _pip.size.x
	_pip.position = Vector2(max(ins.x + 20.0, x), _vp_size.y - _pip.size.y - 18)
	_set_special_ui_visible(not _pip.visible)


func _set_special_ui_visible(v: bool) -> void:
	for n in [_special_bar, _special_btn, _tactic_btn]:
		if n:
			n.modulate.a = (0.85 if n == _special_bar else 1.0) if v else 0.0


func _small_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	b.custom_minimum_size = Vector2(118, 44)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.05, 0.6)
	sb.border_color = Color(0.85, 0.7, 0.45, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	var sp := sb.duplicate()
	sp.bg_color = Color(0.35, 0.22, 0.1, 0.85)
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(0.95, 0.88, 0.76))
	_root.add_child(b)
	return b


func _build_popup() -> void:
	_popup = _label("", 30, GOLD)
	_popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup.modulate.a = 0.0
	_root.add_child(_popup)


func _panel(title: String) -> Array:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.05, 0.92)
	sb.border_color = Color(0.85, 0.65, 0.35)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(28)
	pc.add_theme_stylebox_override("panel", sb)
	pc.visible = false
	_root.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	pc.add_child(vb)
	var t := _label(title, 44, GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	return [pc, vb]


func _menu_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 70)
	b.add_theme_font_size_override("font_size", 28)
	return b


func _build_panels() -> void:
	var r := _panel(tr("ŞEHİT DÜŞTÜN"))
	_game_over = r[0]
	var vb: VBoxContainer = r[1]
	_go_stats = _label("", 26)
	_go_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_go_stats)
	var again := _menu_button(tr("TEKRAR SAVAŞ"))
	again.pressed.connect(_on_restart)
	vb.add_child(again)
	var menu := _menu_button(tr("ANA MENÜ"))
	menu.pressed.connect(_on_menu)
	vb.add_child(menu)

	var p := _panel(tr("DURAKLATILDI"))
	_pause_panel = p[0]
	var pvb: VBoxContainer = p[1]
	var resume := _menu_button(tr("DEVAM ET"))
	resume.pressed.connect(_on_resume)
	pvb.add_child(resume)
	var pmenu := _menu_button(tr("ANA MENÜ"))
	pmenu.pressed.connect(_on_menu)
	pvb.add_child(pmenu)


func _on_restart() -> void:
	AudioManager.play("ui_click")
	restart_pressed.emit()


func _on_menu() -> void:
	AudioManager.play("ui_click")
	menu_pressed.emit()


func _on_resume() -> void:
	AudioManager.play("ui_click")
	pause_toggled.emit()


func _safe_insets() -> Vector2:
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or safe.size.x <= 0 or safe.size.x >= win.x:
		return Vector2.ZERO
	var k := _vp_size.x / float(win.x)
	return Vector2(safe.position.x * k, (win.x - safe.end.x) * k)


func _layout() -> void:
	_vp_size = get_viewport().get_visible_rect().size
	var ins := _safe_insets()
	_top_bar.position = Vector2(24 + ins.x, 18)
	# Sağ taraftaki düğmeler çentiğe girmesin: genişliği sağ boşluk kadar daralt
	var w := _vp_size.x - ins.y
	var h := _vp_size.y
	var center: Control = _root.get_node("Center")
	center.position = Vector2(_vp_size.x * 0.5 - 160, 10)
	center.size = Vector2(320, 80)
	_crosshair.position = Vector2(_vp_size.x * 0.5, h * 0.5)
	_hint.position = Vector2(30 + ins.x, h - 70)
	_fire_btn.position = Vector2(w - 82 * 2 - 36, h - 82 * 2 - 36)
	_reload_btn.position = Vector2(w - 82 * 2 - 36 - 46 * 2 - 24, h - 46 * 2 - 30)
	_switch_btn.position = Vector2(w - 42 * 2 - 40, h - 82 * 2 - 36 - 42 * 2 - 70)
	_pause_btn.position = Vector2(w - 32 * 2 - 24, 18)
	_special_bar.position = Vector2(w - 82 * 2 - 36 - 62 * 2 - 150, h - 62 * 2 - 40)
	_special_btn.position = _special_bar.position + Vector2(62 - 54, 62 - 54)
	_tactic_btn.position = _special_bar.position + Vector2(3, -52)
	_camera_btn.position = Vector2(w - 32 * 2 - 24 - 130, 18)
	_victory.position = Vector2(w * 0.5 - 300, h * 0.28)
	_victory.size = Vector2(600, 120)
	_ammo_label.position = Vector2(w - 260, h - 82 * 2 - 36 - 60)
	_ammo_label.size = Vector2(150, 40)
	_weapon_label.position = Vector2(w - 360, h - 82 * 2 - 36 - 88)
	_weapon_label.size = Vector2(250, 30)
	_reload_label.position = Vector2(w * 0.5 - 110, h * 0.5 + 40)
	_popup.position = Vector2(w * 0.5 - 200, h * 0.5 - 110)
	_popup.size = Vector2(400, 50)
	for pnl in [_game_over, _pause_panel]:
		pnl.reset_size()
		pnl.position = (_vp_size - pnl.size) * 0.5
	_layout_pip()


# ================================================================= Girdi (kaydırma)
func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and st.position.x < _vp_size.x * 0.55 and _steer_index == -1:
			_steer_index = st.index
		elif not st.pressed and st.index == _steer_index:
			_steer_index = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _steer_index:
			var sens := float(GameState.settings.get("steer_sensitivity", 1.0))
			steer.emit(sd.relative.x / _vp_size.x * 24.0 * sens)
			if _hint.visible:
				_hint.visible = false


# ================================================================= Güncellemeler
func set_health(hp: float, max_hp: float) -> void:
	_health_bar.max_value = max_hp
	_health_bar.value = hp
	_low_health = clamp(1.0 - hp / max_hp - 0.4, 0.0, 0.6)


func show_damage() -> void:
	_damage_flash = 1.0


func set_ammo(cur: int, mag: int) -> void:
	if mag < 0:
		_ammo_label.text = "∞"
		_ammo_label.add_theme_color_override("font_color", Color.WHITE)
		_btn_labels["fire"].text = tr("SALDIR")
		_reload_btn.visible = false
		return
	_btn_labels["fire"].text = tr("ATEŞ")
	_reload_btn.visible = true
	_ammo_label.text = tr("%d / %d") % [cur, mag]
	_ammo_label.add_theme_color_override("font_color", Color(1, 0.35, 0.3) if cur == 0 else Color.WHITE)


func set_reloading(r: bool) -> void:
	_reload_label.visible = r


func set_weapon(n: String) -> void:
	_weapon_label.text = n


func set_special_name(n: String) -> void:
	var words := n.split(" ")
	if words.size() > 2:
		var mid := int(ceil(words.size() / 2.0))
		n = " ".join(words.slice(0, mid)) + "\n" + " ".join(words.slice(mid))
		_special_label.add_theme_font_size_override("font_size", 14)
	else:
		n = n.replace(" ", "\n")
		_special_label.add_theme_font_size_override("font_size", 17 if n.length() > 10 else 19)
	_special_label.text = n


func set_tactic_count(n: int) -> void:
	_tactic_btn.visible = n > 1


## Bölüm hedefi geçilince "ZAFER!" yazısı.
func show_victory(chapter_name: String, bonus: int, first: bool) -> void:
	_victory.text = tr("ZAFER!\n%s  •  +%d akçe%s") % [chapter_name, bonus, tr("\nYeni bölüm açıldı!") if first else ""]
	_victory.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(_victory, "modulate:a", 0.0, 0.8)


func set_meter(v: float, ready: bool) -> void:
	_special_bar.value = v
	if ready and not _special_ready:
		show_popup(tr("ÖZEL SALDIRI HAZIR!"), GOLD)
	_special_ready = ready


func set_stats(distance: int, kills: int, coins: int) -> void:
	_dist_label.text = tr("%d m") % distance
	_kills_label.text = tr("Öldürme: %d") % kills
	_coins_label.text = tr("Akçe: %d") % coins


func hit_marker(kill: bool) -> void:
	_hit_flash = 1.0 if kill else 0.6


func show_popup(text: String, color: Color = GOLD) -> void:
	_popup.text = text
	_popup.size = Vector2(max(400.0, text.length() * 16.0), 50)
	_popup.position.x = _vp_size.x * 0.5 - _popup.size.x * 0.5
	_popup.add_theme_color_override("font_color", color)
	_popup.modulate.a = 1.0
	_popup.scale = Vector2.ONE
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(_popup, "modulate:a", 0.0, 0.5)


func show_game_over(data: Dictionary) -> void:
	for b in [_fire_btn, _reload_btn, _switch_btn, _special_btn, _pause_btn]:
		b.visible = false
	_special_bar.visible = false
	var txt := tr("Mesafe: %d m\nÖldürülen düşman: %d\nKazanılan akçe: %d") % [data.distance, data.kills, data.coins]
	if data.get("new_record", false):
		txt += tr("\n\nYENİ REKOR!")
	if data.get("trial", false):
		txt += tr("\n\n(Deneme modu: akçe ve rekor kaydedilmez)")
	for b in [_tactic_btn, _camera_btn]:
		b.visible = false
	_go_stats.text = txt
	_game_over.visible = true
	_layout()


func set_paused(p: bool) -> void:
	_pause_panel.visible = p
	_layout()


func _process(delta: float) -> void:
	if _pip_t > 0.0:
		_pip_t -= delta
		if _pip_t <= 0.0:
			hide_pip()
	_damage_flash = max(0.0, _damage_flash - delta * 1.6)
	_vignette_mat.set_shader_parameter("damage", max(_damage_flash, _low_health + sin(Time.get_ticks_msec() * 0.006) * 0.08 * _low_health))
	if _hit_flash > 0.0:
		_hit_flash = max(0.0, _hit_flash - delta * 4.0)
		_crosshair.queue_redraw()
	# Özel saldırı hazırken nabız gibi parlar
	_pulse_t += delta
	if _special_ready:
		var k := 0.75 + 0.25 * sin(_pulse_t * 6.0)
		_special_bar.modulate = Color(1.0, k, k * 0.7, _special_bar.modulate.a)
		_special_label.add_theme_color_override("font_color", GOLD)
	else:
		_special_bar.modulate = Color(1, 1, 1, _special_bar.modulate.a)
		_special_label.add_theme_color_override("font_color", Color(0.75, 0.7, 0.62))
	if Input.is_action_just_pressed("pause") and not _game_over.visible:
		pause_toggled.emit()
