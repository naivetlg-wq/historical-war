extends Control
## Açılış jeneriği: "HANAK GAME STUDIOS sunar" + HISTORICAL WAR başlığı. Dokununca geçer.
const MENU := "res://scenes/ui/main_menu.tscn"
var _done := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var stream: VideoStream = load("res://assets/video/intro.ogv") if ResourceLoader.exists("res://assets/video/intro.ogv") else null
	if stream == null:
		_go.call_deferred()
		return
	var vp := VideoStreamPlayer.new()
	vp.stream = stream
	vp.expand = true
	vp.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp.volume_db = -2.0
	add_child(vp)
	vp.finished.connect(_go)
	vp.play()
	var skip := Label.new()
	skip.text = tr("Geçmek için dokun")
	skip.add_theme_font_size_override("font_size", 18)
	skip.add_theme_color_override("font_color", Color(0.85, 0.78, 0.65, 0.7))
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.position = Vector2(-240, -50)
	add_child(skip)
	# yedek: video oynamazsa 9 sn sonra menüye geç
	get_tree().create_timer(9.0).timeout.connect(_go)


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed):
		_go()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		_go()


func _go() -> void:
	if _done:
		return
	_done = true
	get_tree().change_scene_to_file(MENU)
