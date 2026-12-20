extends Node
var c
var dir := "/tmp/v5"
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	GameState.new_sefer()
	GameState.sefer.intro_seen = true
	c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	for i in 40: await get_tree().process_frame
	c._arrive(c.city_index("Bilecik"))
	await _shot("01_talk_city")
	c._diplomacy("bizans", c.city_index("Konstantinopolis"))
	await _shot("02_talk_ruler")
	for mp in c.parties:
		if not mp.lord.is_empty() and mp.faction == "germiyan":
			c._encounter(mp); break
	await _shot("03_talk_lord")
	c._close_panel()
	c._confirm_attack_city(c.city_index("Bilecik"))
	await _shot("04_prebattle")
	c._close_panel()
	c._recruit_panel(c.city_index("Söğüt"))
	await _shot("05_recruit")
	c._close_panel()
	c._hero_panel()
	await _shot("06_hero")
	c._close_panel()
	c.cam_dist = 150.0
	for i in 20: await get_tree().process_frame
	await _shot("07_map_far")
	c.cam_dist = 60.0
	for i in 20: await get_tree().process_frame
	await _shot("08_map_mid")
	get_tree().quit()

func _shot(n: String) -> void:
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
