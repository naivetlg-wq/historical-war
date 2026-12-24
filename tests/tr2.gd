extends Node
## WARBANNER tanıtım çekimleri: --clip=menu|map|field|siege|trench|night|custom
var clip := ""
var c
var b
var m
var t := 0.0
var dur := 8.0
var charged := false

func _pb(extra: Dictionary) -> Dictionary:
	var d := {"target": {"type": "city", "idx": 2}, "faction": "bizans", "faction_name": "Bizans İmparatorluğu", "outfit": "byzantine", "lang": "el",
		"enemy": 50, "year": 1350, "biome": "yesil", "army": {"atli": 10, "sipahi": 6, "yaya": 12, "mizrakli": 8, "okcu": 10, "atli_okcu": 6},
		"hero": {"dmg": 1.25, "hp": 140.0, "speed": 1.05, "block": 0.2, "melee": "kilic"}, "title": "", "goal": "", "win_text": "", "lose_text": ""}
	d.merge(extra, true)
	return d

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="): clip = a.substr(7)
	GameState.new_sefer()
	GameState.sefer.intro_seen = true
	GameState.sefer.tech_seen = ["baslangic"]
	GameState.sefer.hero.name = "Alptekin"
	match clip:
		"menu":
			dur = 7.0
			m = load("res://scenes/menu.tscn").instantiate()
			get_tree().root.add_child.call_deferred(m)
			return
		"map":
			dur = 10.0
			c = load("res://scenes/campaign.tscn").instantiate()
			get_tree().root.add_child.call_deferred(c)
			await get_tree().process_frame
			await get_tree().process_frame
			c._close_panel()
			c.hud.visible = false
			c.follow = false
			return
		"custom":
			dur = 5.0
			m = load("res://scenes/custom_battle.tscn").instantiate()
			get_tree().root.add_child.call_deferred(m)
			await get_tree().create_timer(0.3).timeout
			m.p1_nat = "en"; m.lang_i = 2; m.year = 1450
			m.army1 = {"okcu": 20, "sipahi": 8, "yaya": 20, "mizrakli": 12, "topcu": 2}
			m.army2 = {"e_knight": 10, "e_xbow": 16, "e_spear": 18, "e_inf": 20}
			m._preview()
			return
		"field":
			dur = 13.0
			GameState.pending_battle = _pb({"enemy_army": {"e_knight": 14, "e_inf": 16, "e_spear": 12, "e_xbow": 10}, "faction_name": "Fransa Krallığı", "lang": "fr", "outfit": "fr_knight", "biome": "yesil", "player_nation": "tr"})
		"siege":
			dur = 14.0
			GameState.pending_battle = _pb({"siege": true, "wall": "stone", "near_town": true, "year": 1460, "enemy": 40, "army": {"yeniceri": 14, "tufekci": 12, "azap": 12, "sipahi": 8, "balyemez": 3, "topcu": 3}})
		"trench":
			dur = 13.0
			GameState.pending_battle = _pb({"year": 1760, "biome": "kar", "enemy": 50, "lang": "de", "faction_name": "Kutsal Roma", "army": {"nizam": 24, "cakmakli": 16, "suvari": 10, "sahra_topu": 3}})
		"night":
			dur = 9.0
			GameState.pending_battle = _pb({"night": true, "biome": "col", "lang": "ar", "faction_name": "Memlük Sultanlığı", "outfit": "umayyad"})
	b = load("res://scenes/battle.tscn").instantiate()
	get_tree().root.add_child.call_deferred(b)
	await get_tree().process_frame
	await get_tree().process_frame
	b.hud.get_child(b.hud.get_child_count() - 1).queue_free()
	b.ai_drive = true
	b._begin()

func _process(delta: float) -> void:
	t += delta
	if t > dur:
		get_tree().quit()
		return
	if c:
		var k := clampf(t / dur, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		var a: Vector3 = c.map.to_world(-1.0, 50.5)
		var mid: Vector3 = c.map.to_world(14.0, 43.0)
		var z: Vector3 = c.map.to_world(29.0, 40.5)
		c.cam_focus = (a.lerp(mid, e * 2.0) if e < 0.5 else mid.lerp(z, e * 2.0 - 1.0))
		c.cam_dist = lerpf(150.0, 45.0, e)
		return
	if b == null or not b.started:
		return
	var h = b.hero
	if h and not h.dead:
		var en = null
		var bd := 1e9
		for u in b.units:
			if u.team == 1 and u.alive:
				var d = h.global_position.distance_to(u.global_position)
				if d < bd: bd = d; en = u
		var go_t: float = float({"field": 3.0, "siege": 99.0, "trench": 99.0, "night": 2.0}.get(clip, 4.0))
		if t > go_t and en:
			var to = en.global_position - h.global_position
			h.steer_dir = Vector2(to.x, to.z).normalized() * (1.0 if bd > 4 else 0.3)
			if bd < 3.5: h.swing()
		else:
			h.steer_dir = Vector2.ZERO
		if clip in ["siege", "trench"]:
			h.hp = h.max_hp
	if t > 1.0 and t < 1.2:
		b.give_order("fire")
	if clip == "field" and t > 2.5 and not charged:
		charged = true; b.sel_group = "hepsi"; b.give_order("attack")
	if clip == "trench" and t > 8.0 and not charged:
		charged = true; b.sel_group = "hepsi"; b.give_order("attack")
	if clip == "night" and t > 1.5 and not charged:
		charged = true; b.sel_group = "hepsi"; b.give_order("attack")
