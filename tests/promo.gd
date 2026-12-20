extends Node
## Tanıtım videosu çekimleri: --clip=<ad>
var clip := ""
var c
var b
var t := 0.0
var dur := 6.0
var step := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="): clip = a.substr(7)
	GameState.new_sefer()
	GameState.sefer.intro_seen = true
	GameState.sefer.tech_seen = ["baslangic"]
	if clip.begins_with("battle"):
		GameState.pending_battle = {"target": {"type": "city", "idx": 2}, "faction": "bizans", "faction_name": "Bizans İmparatorluğu", "outfit": "byzantine", "lang": "el", "enemy": 40, "army": {"atli": 8, "yaya": 12, "mizrakli": 6, "okcu": 8}, "hero": {"dmg": 1.2, "hp": 80.0, "speed": 1.0, "block": 0.1}, "title": "Karacahisar", "goal": "", "win_text": "", "lose_text": ""}
		b = load("res://scenes/battle.tscn").instantiate()
		get_tree().root.add_child.call_deferred(b)
		await get_tree().process_frame
		await get_tree().process_frame
		b.hud.get_child(b.hud.get_child_count() - 1).queue_free()
		b.ai_drive = true
		b._begin()
		b.hud.visible = false
		if clip == "battle_clash":
			var shift := Vector3(0, 0, 24.0)
			for u in b.units:
				if u.team == 1:
					u.global_position += shift
			b.anchors[1] += shift
			b.orders[1] = "attack"
		dur = {"battle_hero": 3.4, "battle_clash": 7.0}[clip]
	else:
		c = load("res://scenes/campaign.tscn").instantiate()
		get_tree().root.add_child.call_deferred(c)
		await get_tree().process_frame
		await get_tree().process_frame
		if not clip.begins_with("city"):
			c.hud.visible = false
		dur = {"map_fly": 7.0, "map_pan": 7.0, "city": 5.4, "conquest": 5.0}[clip]
		_setup_map()

func _city(n: String) -> int:
	for i in c.map.cities.size():
		if c.map.cities[i].name == n: return i
	return -1

func _setup_map() -> void:
	c.follow = false
	match clip:
		"map_fly":
			c.cam_focus = c.map.to_world(32.0, 38.8); c.cam_dist = 125.0
		"map_pan":
			c.cam_focus = c.map.cities[_city("Konstantinopolis")].pos; c.cam_dist = 40.0
		"city":
			c.party.position = c.map.cities[_city("Konstantinopolis")].pos + Vector3(1, 0, 0)
			c.cam_focus = c.party.position; c.cam_dist = 40.0
			c._arrive(_city("Konstantinopolis"))
		"conquest":
			c.cam_focus = c.map.cities[_city("Karacahisar")].pos; c.cam_dist = 26.0

func _process(delta: float) -> void:
	t += delta
	if c:
		match clip:
			"map_fly":
				var k := clampf(t / dur, 0.0, 1.0)
				var e := k * k * (3.0 - 2.0 * k)
				c.cam_dist = lerpf(125.0, 30.0, e)
				c.cam_focus = c.map.to_world(32.0, 38.8).lerp(c.party.position, e)
				if t > 3.5 and step == 0:
					step = 1
					var ki := _city("Karacahisar")
					c.go_to(c.map.cities[ki].pos + Vector3(-2, 0, 0))
			"map_pan":
				var names := ["Konstantinopolis", "Tebriz", "Kahire"]
				var i := mini(int(t / (dur / 3.0)), 2)
				var lt := fmod(t, dur / 3.0)
				c.cam_focus = c.map.cities[_city(names[i])].pos + Vector3(lt * 1.2, 0, 0)
				c.cam_dist = 46.0 - lt * 3.0
			"city":
				if t > 2.7 and step == 0:
					step = 1
					c._close_panel()
					c._arrive(_city("Tebriz"))
			"conquest":
				c.cam_dist = 26.0 - t * 1.2
				if t > 1.5 and step == 0:
					step = 1
					var ci := _city("Karacahisar")
					c.map.cities[ci].owner = "kayi"
					c.map.refresh_owners()
					Sfx.play("crowd_allah_allah", -4.0)
	if b and is_instance_valid(b.hero):
		var h = b.hero
		var e = null
		var bd := 1e9
		for u in b.units:
			if u.team == 1 and u.alive:
				var d = h.global_position.distance_to(u.global_position)
				if d < bd: bd = d; e = u
		if clip == "battle_hero":
			b.rig.distance = 13.0
			h.steer_dir = Vector2(0, -1) * 0.9
		else:
			b.rig.distance = 26.0
			if e and b._t > 1.0:
				var to = e.global_position - h.global_position
				h.steer_dir = Vector2(to.x, to.z).normalized() * (1.0 if bd > 4 else 0.3)
				if bd < 3.5: h.swing()
	if t >= dur:
		get_tree().quit()
