extends Node
## Yeni sistemlerin hızlı denemesi: konuşmalar, komutanlar, isyan, otomatik savaş, yıllar boyu simülasyon
var c
var t := 0.0
var step := 0

func _ready() -> void:
	GameState.new_sefer()
	GameState.sefer.intro_seen = true
	c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)

func _ci(n: String) -> int:
	return c.city_index(n)

func _process(d: float) -> void:
	t += d
	if c == null or c.world == null or t < 1.0:
		return
	step += 1
	match step:
		2:
			print("lords ", GameState.sefer.lords.size(), " parties ", c.parties.size())
			var by := {}
			for l in GameState.sefer.lords:
				if l.fid == "bizans": print("  ", l.name, " ", l.rank, " onur ", l.honor, " ordu ", l.size)
		3: c._arrive(_ci("Bilecik")); print("arrive ok")
		4: c._arrive(_ci("Söğüt")); print("arrive own ok")
		5: c._diplomacy("bizans", _ci("Konstantinopolis")); print("diplo ok")
		6:
			for mp in c.parties:
				if mp.kind == "kervan": c._encounter(mp); break
			print("kervan ok")
		7:
			for mp in c.parties:
				if mp.kind == "eskiya": c._encounter(mp); break
			print("eskiya ok")
		8:
			for mp in c.parties:
				if not mp.lord.is_empty(): c._encounter(mp); print("lord talk ", mp.title); break
		9: c._close_panel(); c._hero_panel(); print("hero ok")
		10:
			c._close_panel()
			c._confirm_attack_city(_ci("Bilecik")); print("prebattle ok")
		11:
			var sp := {"target": {"type": "city", "idx": _ci("Bilecik")}, "fid": "bizans", "n": 30, "title": "x", "goal": "", "win": "w", "lose": "l", "fname": "", "honor": 40.0, "vet": 1.0, "defend": true}
			sp.enemy_army = GameData.enemy_mix("el", 30, 1300); sp.lang = "el"
			c._auto_resolve(sp); print("auto ok")
		12: c._close_panel(); c.world.start_rebellion("bizans"); print("rebellion ok")
		13:
			c._close_panel()
			for i in 300:
				c._new_day()
				if c.panel: c._close_panel()
				if not c._ticker_items.is_empty():
					var n = {"text": c._ticker_items.pop_front()}
					print("  NEWS day ", GameState.sefer.day, ": ", n.get("text", n.get("type")))
			print("day ", GameState.sefer.day, " year ", GameState.year_of(GameState.sefer.day), " wars ", GameState.sefer.wars, " rebellions ", GameState.sefer.rebellions.size())
		14:
			for i in 400:
				c._update_parties(0.25)
			var own := {}
			for ci in c.map.cities: own[ci.owner] = int(own.get(ci.owner, 0)) + 1
			print("owners ", own)
			print("parties ", c.parties.size())
		16:
			get_tree().quit()
