extends Node
func _ready():
	GameState.pending_battle = {"target": {"type": "city", "idx": 2}, "faction": "bizans", "faction_name": "x", "outfit": "byzantine", "lang": "el", "enemy": 50, "year": 1760, "biome": "kar",
		"army": {"nizam": 30, "suvari": 10, "sahra_topu": 3}, "hero": {"dmg": 1.0, "hp": 99.0, "speed": 1.0, "block": 0.1}, "title": "", "goal": "", "win_text": "", "lose_text": ""}
	var b = load("res://scenes/battle.tscn").instantiate()
	get_tree().root.add_child.call_deferred(b)
	await get_tree().process_frame
	await get_tree().process_frame
	b.hud.get_child(b.hud.get_child_count() - 1).queue_free()
	b._begin()
	b._cycle_weapon(); b._cycle_weapon()
	b.hero.global_position = b.anchors[1] + Vector3(0, 0, 30)
	b.hero.rotation.y = 0.0
	for i in 30: await get_tree().process_frame
	var n0 := 0; var n1 := 0
	for u in b.units:
		if u.alive: 
			if u.team == 0: n0 += 1
			else: n1 += 1
	for ch in b.world.get_children():
		if ch is MultiMeshInstance3D:
			print("MMI ", ch.multimesh.instance_count, " ", ch.multimesh.get_instance_transform(0).origin, " vis ", ch.visible, " anchor ", b.anchors[0])
	print("AIM ", b.hero_weapon, " vis=", b._aim.visible, " units ", n0, " ", n1, " cannons ", b.cannons.size())
	for cn in b.cannons:
		print("cannon z ", snappedf(cn.global_position.z - b.anchors[cn.team].z, 0.1), " team ", cn.team)
	get_tree().quit()
