extends Node
func _ready():
	var m = load("res://scenes/menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(m)
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/m1.png")
	m._cycle_t = 99.0
	await get_tree().create_timer(2.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/m2.png")
	m.queue_free()
	GameState.new_sefer()
	var c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child(c)
	await get_tree().create_timer(2.0).timeout
	c._choose_nation("fr"); c._close_panel(); c._show_intro()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/m3.png")
	get_tree().quit()
