extends Node
var m
var n := 0
func _ready() -> void:
	m = load("res://scenes/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(m)
func _process(_d: float) -> void:
	n += 1
	match n:
		30: _shot("home")
		31: m._show_screen("civs")
		45: _shot("civs")
		46: m._select_civ("turks"); m._show_screen("campaign")
		60: _shot("camp_turks")
		61: m._select_age(2)
		75: _shot("camp_ottoman")
		76: m._select_civ("french"); m._select_age(2)
		90: _shot("camp_fr")
		91: get_tree().quit()
func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/menu_%s.png" % name)
