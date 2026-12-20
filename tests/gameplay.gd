extends Node
## Oynanış videosu çekimleri (gerçek oyun ekranı, arayüz açık, anlatım yok): --clip=map|talks|battle
var clip := ""
var c
var b
var t := 0.0
var dur := 10.0
var ev := []        # [zaman, Callable]
var ei := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="): clip = a.substr(7)
	GameState.new_sefer()
	GameState.sefer.intro_seen = true
	GameState.sefer.tech_seen = ["baslangic"]
	GameState.sefer.hero.name = "Alptekin"
	GameState.sefer.gold = 420
	if clip == "battle":
		GameState.pending_battle = {"target": {"type": "city", "idx": 2}, "faction": "bizans", "faction_name": "Bizans İmparatorluğu", "outfit": "byzantine", "lang": "el", "enemy": 50, "army": {"atli": 10, "yaya": 14, "mizrakli": 8, "okcu": 10}, "hero": {"dmg": 1.25, "hp": 90.0, "speed": 1.05, "block": 0.15}, "title": "Karacahisar önünde", "goal": "Kazanırsan Karacahisar senin olur.", "win_text": "Karacahisar düştü! Sancağımız surlarda dalgalanıyor.", "lose_text": "Bozgun."}
		b = load("res://scenes/battle.tscn").instantiate()
		get_tree().root.add_child.call_deferred(b)
		await get_tree().process_frame
		await get_tree().process_frame
		b.ai_drive = true
		dur = 40.0
		ev = [
			[1.6, func(): b.hud.get_child(b.hud.get_child_count() - 1).queue_free(); b._begin()],
			[2.2, func(): _shift_enemy()],
			[6.0, func(): b.give_order("fire")],
			[10.0, func(): b.give_order("attack")],
		]
		return
	c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	await get_tree().process_frame
	await get_tree().process_frame
	c.cam_dist = 32.0
	if clip == "map":
		dur = 9.0
		c.party.position = _pos("Söğüt") + Vector3(1.5, 0, 1.0)
		c.party.position.y = c.map.height_at(c.party.position.x, c.party.position.z)
		c.cam_focus = c.party.position
		ev = [[0.8, func(): c.go_to(_pos("Domaniç Yaylası") + Vector3(-1, 0, 1))],
			[3.2, func(): c.go_to(_pos("İnegöl") + Vector3(1, 0, 1))],
			[5.6, func(): c.go_to(_pos("Bursa") + Vector3(1.5, 0, 1.5))]]
	else:
		dur = 28.5
		ev = [
			[0.3, func(): _go("Bilecik")],
			[4.3, func(): c._close_panel(); _go("Kütahya")],
			[7.6, func(): c._diplomacy("germiyan", _ci("Kütahya"))],
			[9.6, func(): _press("HEDİYE SUN")],
			[11.8, func(): c._close_panel(); _go("Tebriz")],
			[15.4, func(): c._close_panel(); _go("Söğüt"); c._close_panel(); c._recruit_panel(0)],
			[17.2, func(): _press("Akıncı")],
			[19.4, func(): c._close_panel(); _meet("kervan")],
			[22.2, func(): c._close_panel(); c._hero_panel()],
			[25.0, func(): c._close_panel(); GameState.sefer.tech_seen = ["baslangic", "akce", "zincir", "azap"]; GameState.sefer.day = 60 * 64 + 1; c._check_tech()],
		]

func _ci(n: String) -> int:
	for i in c.map.cities.size():
		if c.map.cities[i].name == n: return i
	return -1

func _pos(n: String) -> Vector3:
	return c.map.cities[_ci(n)].pos

## Şehre varış: birlik şehrin yanına konur, kamera oraya geçer, ekran açılır (karşılama sesi çalar)
func _go(n: String) -> void:
	var i := _ci(n)
	c.party.position = c.map.cities[i].pos + Vector3(1.2, 0, 0.8)
	c.party.position.y = c.map.height_at(c.party.position.x, c.party.position.z)
	c.cam_focus = c.party.position
	c.follow = true
	c._arrive(i)

func _meet(kind: String) -> void:
	for mp in c.parties:
		if mp.kind == kind:
			c.party.position = mp.position + Vector3(1.5, 0, 0)
			c.cam_focus = c.party.position
			c._encounter(mp)
			return

## Ekrandaki düğmeye basılmış gibi: düğme parlar, sonra işlevi çalışır
func _press(txt: String) -> void:
	var btn := _find_btn(c.hud, txt)
	if btn:
		btn.modulate = Color(1.4, 1.2, 0.8)
		btn.emit_signal("pressed")

func _find_btn(n: Node, txt: String) -> Button:
	for ch in n.get_children():
		if ch is Button and (ch as Button).text.begins_with(txt):
			return ch
		var r := _find_btn(ch, txt)
		if r: return r
	return null

func _shift_enemy() -> void:
	var shift := Vector3(0, 0, 18.0)
	for u in b.units:
		if u.team == 1:
			u.global_position += shift
	b.anchors[1] += shift
	b.orders[1] = "attack"

func _process(delta: float) -> void:
	t += delta
	while ei < ev.size() and t >= ev[ei][0]:
		ev[ei][1].call()
		ei += 1
	if b and is_instance_valid(b.hero) and b.started:
		var h = b.hero
		var e = null
		var bd := 1e9
		for u in b.units:
			if u.team == 1 and u.alive:
				var d = h.global_position.distance_to(u.global_position)
				if d < bd: bd = d; e = u
		if e and t > 8.0:
			var to = e.global_position - h.global_position
			h.steer_dir = Vector2(to.x, to.z).normalized() * (1.0 if bd > 4 else 0.35)
			if bd < 3.6: h.swing()
		else:
			h.steer_dir = Vector2.ZERO
		if b.ended and t < dur - 5.0:
			dur = t + 5.0
	if t >= dur:
		get_tree().quit()
