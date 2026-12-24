extends Node
func _ready():
	GameState.pending_battle = {"target": {"type": "city", "idx": 2}, "faction": "bizans", "faction_name": "x", "outfit": "byzantine", "lang": "de", "enemy": 50, "year": 1760, "biome": "yesil",
		"army": {"nizam": 30, "suvari": 10, "sahra_topu": 3}, "hero": {"dmg": 1.0, "hp": 99.0, "speed": 1.0, "block": 0.1}, "title": "", "goal": "", "win_text": "", "lose_text": ""}
	var b = load("res://scenes/battle.tscn").instantiate()
	get_tree().root.add_child.call_deferred(b)
	await get_tree().process_frame
	await get_tree().process_frame
	b.hud.get_child(b.hud.get_child_count() - 1).queue_free()
	b._begin()
	b.hud.visible = false
	var cam := Camera3D.new(); b.add_child(cam); cam.current = true
	var f: Vector3 = b.facings[0]; var side := Vector3(-f.z, 0, f.x); var a: Vector3 = b.anchors[0]
	for i in 40: await get_tree().process_frame
	cam.global_position = a - f * 6.0 + side * -10.0 + Vector3(0, 5.0, 0)
	cam.look_at(a + f * 4.0 + side * 3.0, Vector3.UP)
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("/tmp/tr_a.jpg")
	cam.global_position = a + f * 11.0 + side * 6.0 + Vector3(0, 4.0, 0)
	cam.look_at(a + Vector3(0, 0.5, 0), Vector3.UP)
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("/tmp/tr_b.jpg")
	get_tree().quit()
