extends Node
var m
var n := 0
func _ready() -> void:
	m = load("res://scenes/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(m)
func _process(_d: float) -> void:
	n += 1
	match n:
		30: m._char_screen.refresh(); m._char_screen.visible = true
		50: _shot("c1")
		51: m._char_screen._pick_civ("french")
		70: _shot("c2")
		71: m._char_screen._pick_age(1)
		90: _shot("c3")
		91: m._char_screen.visible = false
		100: print("MENU ERA ", GameState.selected_era, " title ", m._camp_title.text); get_tree().quit()
func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/ch_%s.png" % name)
