extends Node
var c
func _ready() -> void:
	GameState.new_sefer()
	GameState.sefer.intro_seen = true
	c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	for i in 15: await get_tree().process_frame
	c._close_panel()
	var spots := [["Londra", 200.0, "a_london"], ["Paris", 200.0, "b_paris"], ["Tunus", 200.0, "c_tunus"], ["Konya", 200.0, "d_konya"], ["Moskova", 200.0, "e_moskova"]]
	for sp in spots:
		c.follow = false
		c.cam_focus = c.map.cities[c.city_index(sp[0])].pos
		c.cam_dist = sp[1]
		for i in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/ms_%s.png" % sp[2])
		print("shot ", sp[2])
	get_tree().quit()
