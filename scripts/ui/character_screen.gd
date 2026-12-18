class_name CharacterScreen
extends PanelContainer
## KARAKTER bölümü: askerini dışarıdan, 360 derece döndürülebilir sahnede gösterir.
## Parmağınla sağa-sola sürükleyerek çevirebilirsin. Sağ tarafta rütbe yükseltme.

signal closed
signal changed

const GOLD := Color(0.95, 0.78, 0.4)
const CREAM := Color(0.95, 0.88, 0.76)

var _vp: SubViewport
var _pivot: Node3D
var _model: Humanoid
var _horse: Horse
var _prev_btn: Button
var _next_btn: Button
var _view_index := -1
var _yaw := 0.0
var _dragging := false
var _idle_spin := true
var _info: Label
var _title: Label
var _btn: Button
var _make_btn: Callable
var _margin: MarginContainer
## Karakter ekranında seçilebilen milletler (ana menü ayarlar).
var civs: Array = ["turks", "french"]
var _civ_btns: Dictionary = {}
var _era_btns: Array = []


## iPhone çentiği için sol/sağ boşluk.
func apply_insets(left: float, right: float) -> void:
	if _margin:
		_margin.add_theme_constant_override("margin_left", int(max(18.0, left)))
		_margin.add_theme_constant_override("margin_right", int(max(18.0, right)))


func setup(make_button: Callable) -> void:
	_make_btn = make_button
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.03, 0.02, 0.96)
	add_theme_stylebox_override("panel", sb)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)
	_margin = margin
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	margin.add_child(outer)
	# Üst şerit: millet ve dönem burada seçilir, asker anında değişir
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	outer.add_child(bar)
	for cid in civs:
		var cb: Button = _make_btn.call(tr(EraDatabase.CIVS[cid].name).to_upper(), 19, Vector2(150, 50))
		cb.pressed.connect(_pick_civ.bind(cid))
		bar.add_child(cb)
		_civ_btns[cid] = cb
	var sep := VSeparator.new()
	sep.custom_minimum_size = Vector2(14, 0)
	bar.add_child(sep)
	for i in 3:
		var eb: Button = _make_btn.call("", 15, Vector2(0, 50))
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.clip_text = true
		eb.pressed.connect(_pick_age.bind(i))
		bar.add_child(eb)
		_era_btns.append(eb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(hb)

	# 3D sahne
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.custom_minimum_size = Vector2(380, 300)
	svc.gui_input.connect(_on_drag)
	hb.add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(_vp)
	_build_stage()

	# Sağ panel
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(430, 0)
	right.add_theme_constant_override("separation", 8)
	hb.add_child(right)
	_title = _lbl("", 30, GOLD)
	right.add_child(_title)
	# Açıklama kaydırılabilir: düğmeler her ekranda görünür kalır
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(sc)
	_info = _lbl("", 18, CREAM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_info)
	right.add_child(_lbl(tr("◄ Sürükleyerek askerini çevir ►"), 16, Color(0.7, 0.62, 0.5)))
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	right.add_child(nav)
	_prev_btn = _make_btn.call(tr("◄ ÖNCEKİ"), 18, Vector2(0, 50))
	_prev_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prev_btn.pressed.connect(func(): _browse(-1))
	nav.add_child(_prev_btn)
	_next_btn = _make_btn.call(tr("SONRAKİ ►"), 18, Vector2(0, 50))
	_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_btn.pressed.connect(func(): _browse(1))
	nav.add_child(_next_btn)
	_btn = _make_btn.call(tr("YÜKSEL"), 22, Vector2(0, 58))
	_btn.pressed.connect(_on_upgrade)
	right.add_child(_btn)
	var close: Button = _make_btn.call(tr("KAPAT"), 21, Vector2(0, 50))
	close.pressed.connect(func():
		visible = false
		_view_index = -1
		closed.emit())
	right.add_child(close)
	refresh()


func _lbl(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.05, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.45, 0.38)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.07, 0.05)
	env.fog_density = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.78, 0.55)
	key.light_energy = 1.4
	key.rotation_degrees = Vector3(-35, -40, 0)
	key.shadow_enabled = true
	_vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.light_color = Color(1.0, 0.5, 0.2)
	rim.light_energy = 3.0
	rim.omni_range = 6.0
	rim.position = Vector3(-1.2, 2.0, -1.6)
	_vp.add_child(rim)
	var floor_mi := MeshInstance3D.new()
	floor_mi.mesh = MeshMerger.cyl(1.4, 1.5, 0.12, 32)
	floor_mi.material_override = Mats.wood(Color(0.25, 0.17, 0.1))
	floor_mi.position = Vector3(0, -0.06, 0)
	_vp.add_child(floor_mi)
	var rug := MeshInstance3D.new()
	rug.mesh = MeshMerger.cyl(1.1, 1.1, 0.01, 32)
	rug.material_override = Mats.cloth(Color(0.5, 0.08, 0.07))
	rug.position = Vector3(0, 0.005, 0)
	_vp.add_child(rug)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0, 1.25, 4.2)
	_vp.add_child(cam)
	cam.look_at(Vector3(0, 0.95, 0), Vector3.UP)


func _weapon_kind() -> String:
	var ids := GameState.equipped_list(GameState.selected_era)
	if ids.is_empty():
		return "sword"
	return Humanoid.kind_for_model(str(WeaponDatabase.get_weapon(ids[0]).get("model", "sword")))


func _pick_civ(cid: String) -> void:
	AudioManager.play("ui_click")
	var eras: Array = EraDatabase.CIVS[cid].eras
	if EraDatabase.civ_of(GameState.selected_era) == cid:
		return
	var pick: String = eras[0]
	for e in eras:
		if EraDatabase.is_unlocked(e):
			pick = e
	_set_era(pick)


func _pick_age(i: int) -> void:
	AudioManager.play("ui_click")
	_set_era(EraDatabase.CIVS[EraDatabase.civ_of(GameState.selected_era)].eras[i])


func _set_era(id: String) -> void:
	if id == GameState.selected_era:
		return
	GameState.selected_era = id
	_view_index = -1
	refresh()
	changed.emit()


func _refresh_bar() -> void:
	var cur_civ := EraDatabase.civ_of(GameState.selected_era)
	for cid in _civ_btns:
		(_civ_btns[cid] as Button).add_theme_color_override("font_color", GOLD if cid == cur_civ else Color(0.7, 0.64, 0.56))
	var eras: Array = EraDatabase.CIVS[cur_civ].eras
	for i in _era_btns.size():
		var b: Button = _era_btns[i]
		var e := EraDatabase.get_era(eras[i])
		var locked := not EraDatabase.is_unlocked(eras[i])
		b.text = "%s%s\n%s" % [tr(EraDatabase.AGE_NAMES[i]), ("  🔒" if locked else ""), tr(e.name)]
		b.add_theme_color_override("font_color", GOLD if eras[i] == GameState.selected_era else (Color(0.6, 0.55, 0.5) if locked else CREAM))


## Rütbeler arasında gezinme (önizleme). Deneme modunda seçilen birlik oyuna girer.
func _browse(d: int) -> void:
	var units := EraDatabase.units(GameState.selected_era)
	if _view_index < 0:
		_view_index = GameState.era_rank()
	_view_index = clampi(_view_index + d, 0, units.size() - 1)
	if GameState.trial_mode:
		GameState.trial_unit[GameState.selected_era] = _view_index
		_view_index = -1
		changed.emit()
	refresh()


func refresh() -> void:
	if _civ_btns.size() > 0:
		_refresh_bar()
	if is_instance_valid(_model):
		_model.queue_free()
	if is_instance_valid(_horse):
		_horse.queue_free()
	var txt_lock := ""
	var units := EraDatabase.units(GameState.selected_era)
	var cur := GameState.era_rank()
	var idx := cur if _view_index < 0 else _view_index
	var r: Dictionary = units[clampi(idx, 0, units.size() - 1)]
	_model = Humanoid.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	_pivot.add_child(_model)
	_model.build(r.outfit, rng, _weapon_kind())
	_model.scale = Vector3.ONE
	_model.rotation.y = PI
	_model.set_run_speed(0.0)
	if r.get("mounted", false):
		_horse = Horse.new()
		_pivot.add_child(_horse)
		var hc: Array = _model.style.get("horse", [Color(0.35, 0.22, 0.12)])
		_horse.build(hc[0], r.get("sleeve", Color(0.5, 0.1, 0.08)), str(_model.style.get("torso", "")) == "plate")
		_horse.rotation.y = PI
		_model.mounted = true
		_model.position = Vector3(0, 0.72, -0.05)
		_pivot.scale = Vector3.ONE * 0.72
	else:
		_pivot.scale = Vector3.ONE

	var era := EraDatabase.get_era(GameState.selected_era)
	if not EraDatabase.is_unlocked(GameState.selected_era):
		txt_lock = tr("\n🔒 Bu dönem henüz kilitli: %s\n") % tr(EraDatabase.unlock_hint(GameState.selected_era))
	_title.text = tr(r.name)
	var txt := txt_lock + tr("%s\n%s\n\nCan: %d\nHasar gücü: x%.2f%s\n") % [tr(era.name), tr(r.desc), int(r.hp), float(r.dmg), tr("\nAtlı birlik") if r.get("mounted", false) else ""]
	var ids := GameState.equipped_list(GameState.selected_era)
	var names: Array = []
	for wid in ids:
		names.append(tr(WeaponDatabase.get_weapon(wid).get("name", "")))
	txt += tr("Silahların: %s\n") % ", ".join(names)
	_prev_btn.disabled = idx <= 0
	_next_btn.disabled = idx >= units.size() - 1
	if GameState.trial_mode:
		txt += tr("\nDENEME MODU: ◄ ► ile istediğin birliği seç; oyuna o birlikle girersin.")
		_btn.text = tr("SEÇİLİ BİRLİK") if idx == cur else tr("BU BİRLİĞİ SEÇ")
		_btn.disabled = idx == cur
	elif idx != cur:
		txt += tr("\n(Önizleme) Bu rütbe sırayla yükselerek açılır.")
		_btn.text = tr("ÖNİZLEME")
		_btn.disabled = true
	elif cur < units.size() - 1:
		var nx: Dictionary = units[cur + 1]
		txt += tr("\nSonraki rütbe: %s\nCan %d, hasar x%.2f%s") % [tr(nx.name), int(nx.hp), float(nx.dmg), tr(" (yeni taktik açılır)") if cur + 1 < era.get("tactics", []).size() else ""]
		_btn.text = tr("%s OL  (%d akçe)") % [tr(nx.name).to_upper(), int(nx.price)]
		_btn.disabled = GameState.coins < int(nx.price)
	else:
		txt += tr("\nEn yüksek rütbedesin!")
		_btn.text = tr("EN YÜKSEK RÜTBE")
		_btn.disabled = true
	txt += tr("\n\nAkçen: %d") % GameState.coins
	_info.text = txt


func _on_upgrade() -> void:
	if GameState.trial_mode:
		if _view_index >= 0:
			GameState.trial_unit[GameState.selected_era] = _view_index
		_view_index = -1
		refresh()
		changed.emit()
		return
	if GameState.upgrade_rank():
		AudioManager.play("crowd_allah_allah" if GameState.selected_era == "ottoman" else "crowd_charge", -6.0, 0.0)
		_view_index = -1
		refresh()
		changed.emit()


func _on_drag(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		_dragging = e.pressed
		_idle_spin = false
	elif e is InputEventScreenDrag:
		_yaw += e.relative.x * 0.012
	elif e is InputEventMouseMotion and _dragging:
		_yaw += e.relative.x * 0.012


func _process(delta: float) -> void:
	if not visible or _pivot == null:
		return
	if _idle_spin:
		_yaw += delta * 0.5
	_pivot.rotation.y = lerp_angle(_pivot.rotation.y, _yaw, 1.0 - exp(-delta * 12.0))
