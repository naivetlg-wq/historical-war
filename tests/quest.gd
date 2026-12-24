extends Node
func _ready():
	GameState.new_sefer()
	var c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	for i in 10: await get_tree().process_frame
	c._close_panel()
	var ci: int = c.city_index("Bilecik")
	for i in 8:
		GameState.sefer.quest = {}
		print(c._give_quest("bizans", ci), " -> ", GameState.sefer.quest.get("type"))
	GameState.sefer.quest = {"type": "ulak", "faction": "bizans", "target": "Bursa", "reward": 50}
	c._arrive(c.city_index("Bursa"))
	print("done ", GameState.sefer.quest.is_empty(), " offers_open ", c.offers_open(30))
	get_tree().quit()
