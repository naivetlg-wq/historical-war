extends Node
var b
var t := 0.0
func _ready():
	GameState.pending_battle = {"target": {"type": "city", "idx": 2}, "faction": "bizans", "faction_name": "x", "outfit": "byzantine", "lang": "de", "enemy": 50, "year": 1760, "biome": "yesil",
		"army": {"nizam": 34, "suvari": 10, "sahra_topu": 3}, "hero": {"dmg": 1.0, "hp": 999.0, "speed": 1.0, "block": 0.1}, "title": "", "goal": "", "win_text": "", "lose_text": ""}
	b = load("res://scenes/battle.tscn").instantiate()
	get_tree().root.add_child.call_deferred(b)
	await get_tree().process_frame
	await get_tree().process_frame
	b.hud.get_child(b.hud.get_child_count() - 1).queue_free()
	b._begin()
	var a: Vector3 = b.anchors[0]
	print("ground at anchor ", snappedf(b.world.height_at(a.x, a.z), 0.01), " 6m behind ", snappedf(b.world.height_at(a.x, a.z + 6), 0.01))
	await get_tree().create_timer(4.0).timeout
	_rep("start")
	b.sel_group = "hepsi"; b.give_order("attack")
	await get_tree().create_timer(6.0).timeout
	_rep("charge")
	b.give_order("defend")
	await get_tree().create_timer(12.0).timeout
	_rep("back")
	get_tree().quit()
func _rep(tag):
	var n := 0; var inside := 0
	for u in b.units:
		if u.team == 0 and u.alive and u.kind == "musket":
			n += 1
			if absf(u.global_position.z - b.anchors[0].z) < 1.3: inside += 1
	print(tag, " muskets ", n, " in trench ", inside)
	var st := {}
	for u in b.units:
		if u.team == 0 and u.alive and u.kind == "musket":
			var k = Unit.S.keys()[u.state] + "/" + b.order_for(u) + "/" + str(snappedf(u.global_position.z - b.anchors[0].z, 1.0))
			st[k] = st.get(k, 0) + 1
	print(st)
