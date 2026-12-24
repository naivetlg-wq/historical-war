extends Node
func _ready():
	GameState.new_sefer()
	GameState.settings.lang = "en"
	var c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	for i in 12: await get_tree().process_frame
	c._close_panel(); c._show_intro()
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/st_intro.png")
	c._close_panel(); c._chest_panel()
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/st_chest.png")
	c._close_panel(); c.follow = false; c.cam_focus = c.map.to_world(20.0, 42.0); c.cam_dist = 200.0
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/st_map.png")
	get_tree().quit()
