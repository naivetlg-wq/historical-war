extends Node
## Menü önizlemesi: karakter ekranı ve silah dükkânının ekran görüntüleri.
var menu: Control
var t := 0.0
var step: float = 0
var out := "/tmp"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.split("=")[1]
	GameState.coins = 3000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			I18n.set_language(a.split("=")[1])
	menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)

func _process(delta: float) -> void:
	t += delta
	if step == 0 and t > 0.8:
		_shot("menu_main")
		menu._select_civ("italians")
		step = 10
	elif step == 10 and t > 1.4:
		_shot("menu_italians")
		menu._toggle_trial()
		menu._select_civ("turks")
		menu._select_age(0)
		step = 11
	elif step == 11 and t > 2.0:
		_shot("menu_trial")
		menu._char_screen.refresh()
		menu._char_screen.visible = true
		step = 12
	elif step == 12 and t > 2.8:
		_shot("menu_char_trial")
		menu._char_screen._browse(1)
		step = 13
	elif step == 13 and t > 3.6:
		_shot("menu_char_trial2")
		menu._char_screen.visible = false
		GameState.trial_mode = false
		menu._select_era("ottoman")
		t = 0.0
		step = 0.5
	elif step == 0.5 and t > 0.5:
		menu._char_screen.refresh()
		menu._char_screen.visible = true
		step = 1
	elif step == 1 and t > 2.0:
		_shot("menu_char")
		GameState.rank = 1
		menu._char_screen.refresh()
		menu._char_screen._yaw = 2.4
		step = 2
	elif step == 2 and t > 3.2:
		_shot("menu_char2")
		menu._char_screen.visible = false
		menu._weapons_panel.visible = true
		menu._rebuild_weapons()
		step = 3
	elif step == 3 and t > 4.2:
		_shot("menu_shop")
		menu._weapons_panel.visible = false
		menu._settings_panel.visible = true
		step = 4
	elif step == 4 and t > 5.0:
		_shot("menu_settings")
		get_tree().quit()

func _shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("[MENU] ", n)
