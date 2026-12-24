extends Node
func _ready():
	GameState.new_sefer()
	var c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	for i in 10: await get_tree().process_frame
	c._close_panel()
	GameState.sefer.gold = 999
	c._market_panel(c.city_index("Bursa"))
	await get_tree().process_frame
	GameState.sefer.hero.chest = ["kilic", "teber", "gurz"]
	c._close_panel(); c._hero_panel(); await get_tree().process_frame
	c._close_panel(); c._chest_panel(); await get_tree().process_frame
	GameState.sefer.hero.melee = "teber"
	print("chest ok ", GameState.hero_stats().melee)
	get_tree().quit()
