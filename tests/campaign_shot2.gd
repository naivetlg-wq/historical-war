extends Node
var c
var dir := "/tmp/cshots"
func _ready() -> void:
	GameState.new_sefer()
	c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("10_intro")
	c._close_panel()
	GameState.sefer.intro_seen = true
	for i in 30: await get_tree().process_frame
	await _shot("11_map_parties")
	c._recruit_panel(0)
	await _shot("12_recruit")
	c._close_panel()
	var ki := -1
	for i in c.map.cities.size():
		if c.map.cities[i].name == "Kütahya": ki = i
	c._diplomacy("germiyan", ki)
	await _shot("13_diplomacy")
	c._close_panel()
	c._hero_panel()
	await _shot("14_hero")
	c._close_panel()
	c._market_panel(ki)
	await _shot("15_market")
	c._close_panel()
	c._encounter(c.parties[c.parties.size() - 1])
	await _shot("16_encounter")
	c._close_panel()
	GameState.sefer.day = 60 * 64 + 1
	c._check_tech()
	await _shot("17_tech")
	get_tree().quit()

func _shot(n: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, n], 0.85)
