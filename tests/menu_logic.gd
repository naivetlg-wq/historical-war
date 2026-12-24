extends Node
func _ready():
	var m = load("res://scenes/menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(m)
	for i in 10: await get_tree().process_frame
	m._cycle_t = 99.0
	for i in 200: await get_tree().process_frame
	print("menu cycle ok ", m._nat_lbl.text)
	m._start_story()
	m._open_settings()
	m.queue_free()
	GameState.new_sefer()
	var c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child(c)
	for i in 10: await get_tree().process_frame
	c._choose_nation("fr"); c._close_panel(); c._show_intro()
	print("nation ok ", GameState.sefer.hero.name, " ", GameState.sefer.nation)
	for nn in ["en", "de", "es", "ru", "pl"]:
		c._update_hud()
		c._choose_nation(nn); c._close_panel(); c._show_intro()
		print("nat ", nn, " ", GameState.sefer.hero.name, " ", c.city_index(str(GameData.NATIONS[nn][1])), " ", GameData.player_outfit(nn, "atli", 1300), " ", GameData.player_voice(nn, "bey_1"), " ", c.map.faction("kayi").name)
	c._close_panel()
	var ci = c.city_index("Limasol")
	print("port ", c.is_port(ci)); c._ship_panel(ci); print("ship ok")
	get_tree().quit()
