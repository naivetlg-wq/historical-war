extends Node
func _ready():
	GameState.new_sefer()
	var c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	for i in 10: await get_tree().process_frame
	c._close_panel()
	var ci: int = c.city_index("Bursa")
	var g0: int = c.world.garrison(ci)
	GameState.battle_result = {"win": false, "target": {"type": "city", "idx": ci}, "lost": {"yaya": 4, "okcu": 2}, "prisoners": {}, "kills": 20, "hero_kills": 0, "prisoner_action": "fidye", "plunder": false}
	c._apply_battle_result()
	print("garrison ", g0, " -> ", c.world.garrison(ci), "+", c.world.garrison_wounded(ci), " wounded ", GameState.sefer.get("wounded"))
	for d in 5: c._new_day()
	c._close_panel()
	print("after 5 days ", c.world.garrison(ci), "+", c.world.garrison_wounded(ci), " wounded ", GameState.sefer.get("wounded"))
	get_tree().quit()
