extends Node
func _ready():
	GameState.pending_battle = {"target": {"type": "city", "idx": 2}, "faction": "bizans", "faction_name": "x", "outfit": "byzantine", "lang": "el", "enemy": 40, "year": 1460, "biome": "yesil",
		"siege": true, "wall": "stone", "near_town": true, "army": {"yeniceri": 14, "tufekci": 12, "balyemez": 2, "topcu": 2}, "hero": {"dmg": 1.0, "hp": 999.0, "speed": 1.0, "block": 0.1}, "title": "", "goal": "", "win_text": "", "lose_text": ""}
	var b = load("res://scenes/battle.tscn").instantiate()
	get_tree().root.add_child.call_deferred(b)
	await get_tree().process_frame
	await get_tree().process_frame
	b.hud.get_child(b.hud.get_child_count() - 1).queue_free()
	b._begin()
	b.hud.visible = false
	var cam := Camera3D.new(); b.add_child(cam); cam.current = true
	await get_tree().create_timer(5.0).timeout
	var cn = b.cannons[2]
	cam.global_position = cn.global_position + Vector3(6, 4, 8)
	cam.look_at(cn.global_position + Vector3(0, 0.5, -1), Vector3.UP)
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("/tmp/sg_a.jpg")
	cam.global_position = b.CENTER + Vector3(0, 14, 30)
	cam.look_at(b.CENTER + Vector3(0, 2, -14), Vector3.UP)
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("/tmp/sg_b.jpg")
	cam.global_position = b.CENTER + Vector3(8, 9, -40)
	cam.look_at(b.CENTER + Vector3(0, 3, -12), Vector3.UP)
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("/tmp/sg_c.jpg")
	get_tree().quit()
