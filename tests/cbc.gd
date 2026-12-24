extends Node
func _ready():
	GameState.pending_battle = {"custom": true, "target": {}, "faction": "", "faction_name": "Bizans", "outfit": "", "lang": "el",
		"enemy": 12, "enemy_army": {"e_inf": 10, "e_cannon": 2}, "army": {"okcu": 10, "sipahi": 4, "topcu": 2}, "player_nation": "en",
		"hero": {"dmg": 1.2, "hp": 80.0, "speed": 1.05, "block": 0.15, "melee": "teber"}, "title": "t", "goal": "g", "win_text": "w", "lose_text": "l",
		"watch": false, "vet": {}, "year": 1500, "biome": "yesil", "night": false}
	var b = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	await get_tree().process_frame
	await get_tree().process_frame
	var t0 := 0; var t1 := 0
	for c in b.cannons:
		if c.team == 0: t0 += 1
		else: t1 += 1
	print("CANNONS ", t0, " ", t1)
	b.started = true
	var ec = null
	for c in b.cannons:
		if c.team == 1: ec = c
	b.hero.global_position = ec.global_position + Vector3(1.5, 0, 0)
	for i in 400:
		b.hero.global_position = ec.global_position + Vector3(1.5, 0, 0)
		await get_tree().process_frame
	print("SILENCED ", ec.dead)
	get_tree().quit()
