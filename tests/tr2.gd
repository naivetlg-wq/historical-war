extends Node
## WARBANNER tanıtım çekimleri: --clip=menu|map|field|siege|trench|night|custom
var clip := ""
var c
var b
var m
var t := 0.0
var dur := 8.0
var charged := false
var cine: Camera3D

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
			GameState.pending_battle = _pb({"year": 1760, "biome": "yesil", "enemy": 50, "lang": "de", "faction_name": "Kutsal Roma", "army": {"nizam": 24, "cakmakli": 16, "suvari": 10, "sahra_topu": 3}})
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
	b.hud.visible = false
	cine = Camera3D.new()
	cine.fov = 50.0
	b.add_child(cine)
	cine.current = true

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
	_cine(delta)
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


func _center(team: int) -> Vector3:
	var c0 := Vector3.ZERO
	var n := 0
	for u in b.units:
		if u.team == team and u.alive:
			c0 += u.global_position; n += 1
	return c0 / n if n > 0 else b.anchors[team]

## Sinematik kamera: her çekime göre yavaş kayan geniş açı
func _cine(_d: float) -> void:
	var f: Vector3 = b.facings[0]
	var side := Vector3(-f.z, 0, f.x)
	var k := clampf(t / dur, 0.0, 1.0)
	var pos: Vector3
	var look: Vector3
	match clip:
		"trench":
			# siper hattının arkasından çapraz, siperin içi ve torba duvarı görünsün
			var a: Vector3 = b.anchors[0]
			if t < 8.0:
				# önden çapraz: torba duvarı ve arkasından ateş eden askerler
				var c0: Vector3 = _musket_center()
				c0 = Vector3(c0.x, a.y, c0.z) - side * 0.0
				pos = a + side * side.dot(c0 - a) + f * 9.0 + side * lerpf(-12.0, -2.0, t / 8.0) + Vector3(0, 5.0, 0)
				look = a + side * side.dot(c0 - a) + side * lerpf(-3.0, 3.0, t / 8.0) + Vector3(0, 1.0, 0)
			else:
				var mid: Vector3 = _center(0)
				pos = mid - f * 14.0 + side * 10.0 + Vector3(0, 9.0, 0)
				look = mid + f * 8.0
		"siege":
			var a2: Vector3 = b.anchors[0]
			pos = a2 - f * 26.0 + side * lerpf(-18.0, 14.0, k) + Vector3(0, 11.0, 0)
			look = b.CENTER + Vector3(0, 3.0, -10.0)
		"field":
			var m0: Vector3 = (_center(0) + _center(1)) * 0.5
			pos = m0 - f * 22.0 + side * lerpf(-20.0, 16.0, k) + Vector3(0, 10.0, 0)
			look = m0 + f * 2.0
		"night":
			var hp: Vector3 = b.hero.global_position if b.hero_alive() else _center(0)
			pos = hp - f * 10.0 + side * 6.0 + Vector3(0, 5.5, 0)
			look = hp + f * 8.0
	pos.y = maxf(pos.y, b.world.height_at(pos.x, pos.z) + 2.0)
	if not cine.has_meta("init"):
		cine.set_meta("init", true)
		cine.global_position = pos
	else:
		cine.global_position = cine.global_position.lerp(pos, 0.08)
	cine.look_at(look, Vector3.UP)


func _musket_center() -> Vector3:
	var c0 := Vector3.ZERO
	var n := 0
	for u in b.units:
		if u.team == 0 and u.alive and u.kind == "musket":
			c0 += u.global_position; n += 1
	return c0 / n if n > 0 else b.anchors[0]
