extends Node
func _ready():
	var c = load("res://scenes/custom_battle.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	await get_tree().create_timer(1.0).timeout
	c.p1_nat = "en"; c._settings(); c.army1 = {"yaya": 10, "okcu": 5, "sipahi": 3}; c.army2 = {"e_inf": 10, "e_archer": 5}
	c._buy(1); c._buy(2); c._preview(); c.vs_ai = true; c._ai_army(); c._preview(); print("ai ", c.army2)
	print("custom ok")
	get_tree().quit()
