extends Node3D
## Hikâye modu – Bölüm 1 (deneme): Selçuklu akıncısı sahildeki gözcü kulesine haber götürür.

const UI := preload("res://scripts/ui/ui_style.gd")

var world: World
var rider: Rider
var rig: CameraRig
var joy: Joystick
var hud: CanvasLayer
var _goal_label: Label
var _arrow: Control
var _dist_label: Label
var _story: Control
var _pause: Control
var _done := false
var _started := false
var _t := 0.0


func _ready() -> void:
	var q := int(GameState.settings.quality)
	world = World.new()
	add_child(world)
	world.build(q)
	rider = Rider.new()
	add_child(rider)
	rider.setup(world, "turk_medieval")
	rider.place(Vector3(-150, 0, 40), 0.6)
	rig = CameraRig.new()
	add_child(rig)
	rig.target = rider
	rig.snap()
	Sfx.start_world(world, rider)
	rider.hoof_step.connect(func(_p, s): Sfx.hoof(s))
	_make_hud()
	_show_story()


# ------------------------------------------------------------------ arayüz
func _make_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	joy = Joystick.new()
	hud.add_child(joy)
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-300, 26)
	top.custom_minimum_size = Vector2(600, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top)
	_goal_label = UI.label("Gözcü kulesine ulaş", 26, UI.CREAM, true)
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_goal_label)
	_dist_label = UI.label("", 20, UI.GOLD, true)
	_dist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_dist_label)
	_arrow = Control.new()
	_arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(_draw_arrow)
	hud.add_child(_arrow)
	var pb := UI.button("II", 26, Vector2(64, 64))
	pb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pb.position = Vector2(-88, 22)
	pb.pressed.connect(_toggle_pause)
	hud.add_child(pb)
	var hint := UI.label("Ekranın soluna dokunup sürükle: atı yönlendir  •  ne kadar uzağa çekersen o kadar hızlı", 18, Color(1, 1, 1, 0.8), true)
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-420, -56)
	hint.custom_minimum_size = Vector2(840, 0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.name = "Hint"
	hud.add_child(hint)


func _draw_arrow() -> void:
	if _done or rig == null or rig.cam == null:
		return
	var cam := rig.cam
	var target := world.tower_pos + Vector3(0, 6, 0)
	var vp := _arrow.get_viewport_rect().size
	var sp := cam.unproject_position(target)
	var behind := cam.is_position_behind(target)
	var margin := 70.0
	var inside := not behind and sp.x > margin and sp.x < vp.x - margin and sp.y > margin and sp.y < vp.y - margin
	if inside:
		# kulenin üstünde altın işaret
		var p := sp + Vector2(0, -30 + sin(_t * 3.0) * 6.0)
		_arrow.draw_colored_polygon(PackedVector2Array([p + Vector2(-14, -20), p + Vector2(14, -20), p + Vector2(0, 4)]), UI.GOLD)
		return
	var c := vp * 0.5
	var dir := (sp - c) * (-1.0 if behind else 1.0)
	dir = dir.normalized()
	var edge := Vector2(clamp(c.x + dir.x * (vp.x * 0.5 - margin), margin, vp.x - margin), clamp(c.y + dir.y * (vp.y * 0.5 - margin), margin, vp.y - margin))
	var n := Vector2(-dir.y, dir.x)
	_arrow.draw_colored_polygon(PackedVector2Array([edge + dir * 22.0, edge - dir * 10.0 + n * 16.0, edge - dir * 10.0 - n * 16.0]), UI.GOLD)


func _show_story() -> void:
	get_tree().paused = false
	_story = UI.dim_panel()
	hud.add_child(_story)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(820, 0)
	box.position = Vector2(-410, -190)
	box.add_theme_constant_override("separation", 18)
	_story.add_child(box)
	box.add_child(UI.label("BÖLÜM I", 22, UI.GOLD, true, true))
	box.add_child(UI.label("SAHİL GÖZCÜSÜ", 52, UI.CREAM, true, true))
	var txt := UI.label("1075. Anadolu'nun güney kıyıları.\nBizans gemileri koylarda görüldü. Selçuklu akıncısı Alp, haberi kıyıdaki gözcü kulesine yetiştirmeli.\nAtını sür, kumları aş, kuleye ulaş.", 22, Color(0.95, 0.92, 0.86), true)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(txt)
	var go := UI.button("YOLA ÇIK", 28, Vector2(320, 72))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func():
		Sfx.click()
		Sfx.neigh()
		_story.queue_free()
		_started = true)
	box.add_child(go)
	for c in box.get_children():
		if c is Label:
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _toggle_pause() -> void:
	Sfx.click()
	if _pause and is_instance_valid(_pause):
		_pause.queue_free()
		_pause = null
		get_tree().paused = false
		return
	_pause = UI.dim_panel()
	_pause.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(_pause)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-170, -130)
	box.custom_minimum_size = Vector2(340, 0)
	box.add_theme_constant_override("separation", 14)
	_pause.add_child(box)
	box.add_child(UI.label("DURAKLATILDI", 40, UI.CREAM, true, true))
	var r := UI.button("DEVAM", 26, Vector2(340, 64))
	r.pressed.connect(_toggle_pause)
	box.add_child(r)
	var m := UI.button("ANA MENÜ", 26, Vector2(340, 64))
	m.pressed.connect(_to_menu)
	box.add_child(m)
	get_tree().paused = true
	hud.process_mode = Node.PROCESS_MODE_ALWAYS


func _to_menu() -> void:
	Sfx.click()
	get_tree().paused = false
	Sfx.stop_world()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _finish() -> void:
	_done = true
	Sfx.neigh()
	var p := UI.dim_panel()
	hud.add_child(p)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-380, -150)
	box.custom_minimum_size = Vector2(760, 0)
	box.add_theme_constant_override("separation", 16)
	p.add_child(box)
	box.add_child(UI.label("HABER ULAŞTI", 46, UI.CREAM, true, true))
	var t := UI.label("Gözcüler işaret ateşini yaktı. Kıyı boyunca bütün beyler uyarıldı.\n\nDeneme bölümünün sonu – hikâye devam edecek.", 22, Color(0.95, 0.92, 0.86), true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(t)
	var m := UI.button("ANA MENÜ", 26, Vector2(320, 64))
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m.pressed.connect(_to_menu)
	box.add_child(m)
	var c := UI.button("SERBEST GEZ", 22, Vector2(320, 56))
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.pressed.connect(func(): Sfx.click(); p.queue_free())
	box.add_child(c)
	for ch in box.get_children():
		if ch is Label:
			ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# ------------------------------------------------------------------ döngü
func _process(delta: float) -> void:
	_t += delta
	rider.steer_dir = Vector2.ZERO
	if _started and joy:
		# kol yönü kameraya göre: yukarı = kameranın baktığı yön
		var v := joy.value
		var yaw := rig.yaw
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var right := Vector2(cos(yaw), -sin(yaw))
		rider.steer_dir = (fwd * -v.y + right * v.x)
		if v.length() > 0.2 and hud.has_node("Hint"):
			var h: Control = hud.get_node("Hint")
			h.modulate.a = max(0.0, h.modulate.a - delta * 0.5)
	var d := Vector2(world.tower_pos.x - rider.position.x, world.tower_pos.z - rider.position.z).length()
	if not _done:
		_dist_label.text = "%d m" % int(d)
		if d < 12.0 and _started:
			_goal_label.text = "Gözcü kulesine ulaştın"
			_dist_label.text = ""
			_finish()
	_arrow.queue_redraw()
	Sfx.update_world(rider)
