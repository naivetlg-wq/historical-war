extends Node
## Savaşı kendi kendine oynatır: kahraman düşmana sürer ve kılıç sallar.
var b
var t := 0.0
var last := -1
var shots := []
var shot_dir := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			for x in a.substr(8).split(","):
				shots.append(float(x))
		if a.begins_with("--dir="):
			shot_dir = a.substr(6)
	if OS.get_environment("PB") != "":
		GameState.pending_battle = {"target": {"type": "city", "idx": 2}, "faction": "bizans", "faction_name": "Bizans İmparatorluğu", "outfit": OS.get_environment("OUTFIT") if OS.get_environment("OUTFIT") != "" else "byzantine", "lang": OS.get_environment("LANG2") if OS.get_environment("LANG2") != "" else "el", "enemy": 45, "year": int(OS.get_environment("YEAR")) if OS.get_environment("YEAR") != "" else 1500, "siege": OS.get_environment("SIEGE") != "", "wall": "stone", "night": OS.get_environment("NIGHT") != "", "near_town": true, "biome": OS.get_environment("BIOME") if OS.get_environment("BIOME") != "" else "sahil", "army": {"nizam": 14, "suvari": 6, "sahra_topu": 2, "topcu": 2, "balyemez": 1, "atli": 6, "atli_okcu": 5, "yaya": 6, "baltaci": 4, "gurzlu": 3, "mizrakli": 5, "teberdar": 3, "okcu": 6, "tufekci": 3, "yeniceri": 3}, "hero": {"dmg": 1.15, "hp": 60.0, "speed": 1.0, "block": 0.1}, "title": "Karacahisar önünde", "goal": "", "win_text": "Kazandık", "lose_text": "Kaybettik"}
	b = load("res://scenes/battle.tscn").instantiate()
	get_tree().root.add_child.call_deferred(b)
	await get_tree().process_frame
	await get_tree().process_frame
	for c in b.hud.get_children():
		if c is Control and c.get_child_count() > 0 and c != b._hurt_flash and not (c is Joystick):
			pass
	# giriş panelini kapat
	var p = b.hud.get_child(b.hud.get_child_count() - 1)
	p.queue_free()
	b.ai_drive = true
	b._begin()

func _process(delta: float) -> void:
	if b == null or not b.started:
		return
	t += delta
	var h = b.hero
	if h and not h.dead:
		var e = null
		var bd := 1e9
		for u in b.units:
			if u.team == 1 and u.alive:
				var d = h.global_position.distance_to(u.global_position)
				if d < bd: bd = d; e = u
		if t > float(OS.get_environment("HERO_T") if OS.get_environment("HERO_T") != "" else "6") and e:
			var to = e.global_position - h.global_position
			h.steer_dir = Vector2(to.x, to.z).normalized() * (1.0 if bd > 4 else 0.3)
			if bd < 3.5: h.swing()
		else:
			h.steer_dir = Vector2.ZERO
	if t > 4.0 and b.orders[0] != "attack" and int(t) == 4:
		b.give_order("fire")
	var s := int(t)
	if s != last and (s % 3 == 0 or s >= 10):
		last = s
		var st := {}
		for u in b.units:
			var k = "%d_%s" % [u.team, Unit.S.keys()[u.state]]
			st[k] = st.get(k, 0) + 1
		print("ms=%.2f " % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0), "AD=%.1f " % b.anchors[0].distance_to(b.anchors[1]), "t=%d hk=%d hero=%d ord=%s/%s %s" % [s, b.hero_kills, int(h.hp), b.orders[0], b.orders[1], str(st)])
	if shots.size() > 0 and t >= shots[0]:
		shots.pop_front()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/b_%03d.jpg" % [shot_dir, int(t * 10)], 0.88)
	if OS.get_environment("CHARGE_T") != "" and t > float(OS.get_environment("CHARGE_T")) and not has_meta("charged"):
		set_meta("charged", true)
		b.sel_group = "hepsi"
		b.give_order("attack")
		print("CHARGE!")
	if b.ended and t > 3.0 or t > 120.0 or (t > float(OS.get_environment("SIM_MAX")) if OS.get_environment("SIM_MAX") != "" else false):
		print("END t=%d ended=%s" % [int(t), str(b.ended)])
		get_tree().quit()
