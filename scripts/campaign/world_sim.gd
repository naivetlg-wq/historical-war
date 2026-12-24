class_name WorldSim
extends RefCounted
## Yaşayan dünya: her devletin hükümdarı ve onura göre sıralanmış komutanları,
## devletler arası savaşlar, kuşatmalar, isyan barajı, tarihî taht kavgaları,
## paralı askerlik teklifleri ve otomatik savaş hesabı.

var c                      # campaign.gd
var s: Dictionary          # GameState.sefer
var rng := RandomNumberGenerator.new()


func _init(campaign) -> void:
	c = campaign
	s = GameState.sefer
	rng.seed = int(s.day) * 977 + 13
	for k in ["lords", "wars", "extra_factions", "events_done", "rebellions"]:
		if not s.has(k): s[k] = []
	for k in ["unrest", "garrison", "merc", "vet"]:
		if not s.has(k): s[k] = {}
	var h: Dictionary = s.hero
	for k in [["onur", 10], ["kilic", 1], ["ikna", 1]]:
		if not h.has(k[0]): h[k[0]] = k[1]
	for f in s.extra_factions:
		c.map.add_faction(f)
	# Osmanlı Beyliği yapay zekâ devleti (yeni seferde): Söğüt'te Osman Gazi
	if s.get("osmanli_ai", false):
		if not c.map.faction_index.has("osmanli"):
			var of := {"id": "osmanli", "name": "Osmanlı Beyliği", "ruler": ruler_of_osmanli(), "color": "#b3262a", "lang": "tr",
				"greet": "", "greet_tr": "", "voice": "", "outfit": "turk_medieval+red", "rel": 3}
			c.map.add_faction(of)
			s.extra_factions.append(of)
			if not s.rel.has("osmanli"):
				s.rel["osmanli"] = 60
		var si: int = c.city_index("Söğüt")
		if si >= 0:
			c._capital_of["osmanli"] = si
	if not s.has("liege"): s.liege = ""
	if not s.has("fiefs"): s.fiefs = []
	if s.lords.is_empty():
		_make_lords()
		s.wars = [["ilhanli", "memluk"], ["venedik", "ceneviz"], ["bizans", "mentese"], ["karaman", "ilhanli"], ["macar", "sirp"],
			["ingiltere", "iskocya"], ["ingiltere", "fransa"], ["kastilya", "girnata"], ["toton", "litvanya"], ["aragon", "napoli"]]


func ruler_of_osmanli() -> String:
	var y := GameState.year_of(int(s.day))
	var nm := "Osman Gazi"
	for r in GameData.OTTOMAN_RULERS:
		if y >= int(r[0]):
			nm = str(r[1])
	return nm


## Tarih kendi akışında: Osmanlı fetihleri, devletlerin çöküşü
func _history_flow(year: int) -> void:
	if s.get("osmanli_ai", false) and _faction_alive("osmanli"):
		var f: Dictionary = c.map.faction("osmanli")
		var rn := ruler_of_osmanli()
		if str(f.ruler) != rn:
			f.ruler = rn
			c.news("Osmanlı tahtına %s çıktı." % rn, "")
			for l in s.lords:
				if str(l.fid) == "osmanli" and str(l.rank) == "hukumdar":
					l.name = rn
					c.refresh_lord(l)
		for cq in GameData.OTTOMAN_CONQUESTS:
			var key := "osm_%s" % cq[1]
			if year >= int(cq[0]) and not (key in s.events_done):
				s.events_done.append(key)
				var ci: int = c.city_index(str(cq[1]))
				if ci >= 0 and c.map.cities[ci].owner != "kayi" and c.map.cities[ci].owner != "osmanli":
					var old: String = c.map.cities[ci].owner
					c.map.cities[ci].owner = "osmanli"
					s.owners[cq[1]] = "osmanli"
					add_unrest(old, 10.0)
					c.map.refresh_owners()
					c.news("Osmanlı %s şehrini aldı! (%d)" % [str(cq[1]), year], "")
					# büyüyen Osmanlı'nın ordusu da büyür
					for l in s.lords:
						if str(l.fid) == "osmanli":
							l.max = mini(260, int(l.max) + 8)
	for col in GameData.COLLAPSES:
		var key2 := "col_%s" % col[1]
		if year >= int(col[0]) and not (key2 in s.events_done):
			s.events_done.append(key2)
			_collapse(str(col[1]))


## Devlet çöker: şehirleri komşu devletlere ve isyancılara dağılır
func _collapse(fid: String) -> void:
	if not _faction_alive(fid):
		return
	var nm: String = str(c.map.faction(fid).name)
	var heirs: Array = []
	for r in s.rebellions:
		if str(r.parent) == fid and _faction_alive(str(r.fid)):
			heirs.append(str(r.fid))
	for i in c.map.cities.size():
		var city: Dictionary = c.map.cities[i]
		if city.owner != fid:
			continue
		var best := ""
		var bd := 1e9
		for j in c.map.cities.size():
			var o: String = c.map.cities[j].owner
			if o == fid or o == "kayi" or o == "":
				continue
			var d: float = city.pos.distance_to(c.map.cities[j].pos)
			if d < bd:
				bd = d
				best = o
		if not heirs.is_empty() and rng.randf() < 0.5:
			best = heirs[rng.randi() % heirs.size()]
		if best != "":
			city.owner = best
			s.owners[city.name] = best
	for l in s.lords:
		if str(l.fid) == fid:
			l.size = 0
			l.dead = 999999
			c.refresh_lord(l)
	c.map.refresh_owners()
	c.news("%s yıkıldı! Toprakları komşular arasında paylaşıldı." % nm, "")


## Bağlı olduğun hükümdar seni sefere çağırır (ulak gelir)
func _liege_summons() -> void:
	var lg: String = s.liege
	if lg == "" or not _faction_alive(lg):
		return
	var ws := wars_of(lg)
	if ws.is_empty() or rng.randf() > 0.25:
		return
	var e: String = ws[rng.randi() % ws.size()]
	var best := -1
	var bd := 1e9
	for i in c.map.cities.size():
		if c.map.cities[i].owner == e:
			var d: float = c.map.cities[i].pos.distance_to(c.party.position)
			if d < bd:
				bd = d
				best = i
	if best >= 0:
		c.summon(lg, best)


# ------------------------------------------------------------------ komutanlar
func _make_lords() -> void:
	var used := {}
	var lid := 1
	for f in c.map.factions:
		var fid: String = f.id
		if fid == "kayi" or not c._capital_of.has(fid):
			continue
		var realm: Array = GameData.REALM.get(fid, GameData.REALM_SMALL)
		var lang: String = f.lang
		var cap_pos: Vector3 = c.map.cities[c._capital_of[fid]].pos
		s.lords.append({"id": lid, "fid": fid, "name": str(f.ruler), "rank": "hukumdar", "honor": 100,
			"size": int(realm[0]), "max": int(realm[0]), "vet": 3, "x": cap_pos.x, "z": cap_pos.z, "dead": 0})
		lid += 1
		var pool: Array = GameData.LORD_NAMES.get(lang, GameData.LORD_NAMES_EXTRA.get(lang, GameData.LORD_NAMES.tr))
		for hon in realm[1]:
			var nm := ""
			for t in 20:
				nm = pool[rng.randi() % pool.size()]
				if not used.has(nm): break
			used[nm] = true
			var mx := int(float(realm[0]) * float(hon) / 100.0 * 0.6)
			var home: Vector3 = _random_city_pos(fid, cap_pos)
			s.lords.append({"id": lid, "fid": fid, "name": nm, "rank": "komutan", "honor": int(hon),
				"size": mx, "max": mx, "vet": int(hon) / 30, "x": home.x, "z": home.z, "dead": 0})
			lid += 1


func _random_city_pos(fid: String, fallback: Vector3) -> Vector3:
	var own: Array = []
	for ci in c.map.cities:
		if ci.owner == fid:
			own.append(ci.pos)
	if own.is_empty():
		return fallback
	return own[rng.randi() % own.size()]


func lord(id: int) -> Dictionary:
	for l in s.lords:
		if int(l.id) == id:
			return l
	return {}


## Haritaya komutan birliklerini koyar (kayıttaki yerlerinde)
func spawn_lord_parties() -> void:
	for l in s.lords:
		if int(l.dead) > int(s.day) or int(l.size) <= 0:
			continue
		if not _faction_alive(str(l.fid)):
			continue
		c._spawn_lord(l)


func _faction_alive(fid: String) -> bool:
	for ci in c.map.cities:
		if ci.owner == fid:
			return true
	for l in s.lords:
		if str(l.fid) == fid and str(l.rank) == "asi" and int(l.size) > 0:
			return true
	return false


# ------------------------------------------------------------------ kim kime düşman
func hostile(a: String, b: String) -> bool:
	if a == b:
		return false
	if a == "eskiya" or b == "eskiya":
		return true
	if a == "kayi":
		return c.at_war(b)
	if b == "kayi":
		return c.at_war(a)
	var fa: Dictionary = c.map.faction(a)
	var fb: Dictionary = c.map.faction(b)
	if str(fa.get("parent", "")) == b or str(fb.get("parent", "")) == a:
		return true
	for w in s.wars:
		if (w[0] == a and w[1] == b) or (w[0] == b and w[1] == a):
			return true
	return false


func wars_of(fid: String) -> Array:
	var out: Array = []
	for f in c.map.factions:
		if f.id != fid and f.id != "kayi" and hostile(fid, f.id) and _faction_alive(f.id):
			out.append(f.id)
	return out


# ------------------------------------------------------------------ garnizon
func garrison_default(ci: int) -> int:
	var city: Dictionary = c.map.cities[ci]
	var sz := int(city.size)
	# tarihî büyüklük: köy küçük, hisar orta, büyük şehirler kalabalık; başkentler daha da güçlü
	var n: int = {"koy": 15 + 6 * sz, "oba": 18 + 6 * sz, "hisar": 40 + 20 * sz, "sehir": 60 + 45 * sz}.get(str(city.kind), 20)
	if c._capital_of.get(city.owner, -1) == ci:
		n = int(n * 1.6)
	if str(city.name) in ["Konstantinopolis", "Kahire", "Tebriz", "Venedik", "Budin"]:
		n = int(n * 1.6)
	return n


func garrison(ci: int) -> int:
	var nm: String = c.map.cities[ci].name
	return int(s.garrison.get(nm, garrison_default(ci)))


func garrison_wounded(ci: int) -> int:
	return int(s.get("garrison_w", {}).get(c.map.cities[ci].name, 0))


func add_garrison_wounded(ci: int, n: int) -> void:
	var gw: Dictionary = s.get("garrison_w", {})
	gw[c.map.cities[ci].name] = maxi(0, int(gw.get(c.map.cities[ci].name, 0)) + n)
	s.garrison_w = gw


func set_garrison(ci: int, n: int) -> void:
	s.garrison[c.map.cities[ci].name] = maxi(0, n)


# ------------------------------------------------------------------ otomatik savaş hesabı
## Güç: asker sayısı × birlik gücü × kıdem × komutanın onuru
static func strength(n: int, avg_power: float, vet: float, honor: float) -> float:
	return float(n) * avg_power * (1.0 + 0.07 * vet) * (1.0 + honor / 400.0)


## a kazanırsa true; kayıp oranlarını da döndürür
func clash(sa: float, sb: float) -> Dictionary:
	var pa := pow(sa, 1.3)
	var pb := pow(sb, 1.3)
	var win: bool = rng.randf() < pa / maxf(pa + pb, 0.001)
	var ratio := sb / maxf(sa, 0.01) if win else sa / maxf(sb, 0.01)
	var winner_loss := clampf(0.12 + 0.35 * ratio, 0.08, 0.6) * rng.randf_range(0.8, 1.1)
	var loser_loss := clampf(0.55 + rng.randf() * 0.3, 0.4, 0.95)
	return {"a_win": win, "a_loss": winner_loss if win else loser_loss, "b_loss": loser_loss if win else winner_loss}


# ------------------------------------------------------------------ isyan barajı
func add_unrest(fid: String, v: float) -> void:
	if fid == "kayi" or fid == "eskiya":
		return
	s.unrest[fid] = clampf(float(s.unrest.get(fid, 0.0)) + v, 0.0, 100.0)


func unrest(fid: String) -> float:
	return float(s.unrest.get(fid, 0.0))


## Yeni isyancı devleti doğar ve 90-100 kişilik ordusuyla bağlı olduğu kralın topraklarına saldırır
func start_rebellion(parent: String, name := "", leader := "", text := "", invite := false) -> void:
	var pf: Dictionary = c.map.faction(parent)
	var n := 1
	while c.map.faction_index.has("asi_%s_%d" % [parent, n]):
		n += 1
	var fid := "asi_%s_%d" % [parent, n]
	if name == "":
		name = "%s İsyancıları" % str(pf.name).split(" ")[0]
	var lang: String = str(pf.lang)
	if leader == "":
		var pool: Array = GameData.LORD_NAMES.get(lang, GameData.LORD_NAMES_EXTRA.get(lang, GameData.LORD_NAMES.tr))
		leader = pool[rng.randi() % pool.size()]
	var col := Color.html(pf.color).darkened(0.35)
	col = Color.from_hsv(fmod(col.h + 0.06, 1.0), minf(col.s + 0.1, 1.0), col.v)
	var f := {"id": fid, "name": name, "ruler": leader, "color": "#" + col.to_html(false), "lang": lang,
		"greet": "", "greet_tr": "", "voice": "", "outfit": str(pf.outfit), "rel": 0, "parent": parent, "rebel": true}
	c.map.add_faction(f)
	s.extra_factions.append(f)
	s.rel[fid] = 0 if c.rel(parent) > -20 else 30
	# isyan ordusu: kralın şehirlerinden birinin yanında
	var at: Vector3 = _random_city_pos(parent, c.party.position)
	var size := rng.randi_range(90, 100)
	var lid := _next_lord_id()
	var l := {"id": lid, "fid": fid, "name": leader, "rank": "asi", "honor": 70, "size": size, "max": size,
		"vet": 2, "x": at.x + rng.randf_range(-3, 3), "z": at.z + rng.randf_range(-3, 3), "dead": 0}
	s.lords.append(l)
	s.rebellions.append({"fid": fid, "parent": parent, "day": int(s.day)})
	s.unrest[parent] = maxf(0.0, unrest(parent) - 45.0)
	c._spawn_lord(l)
	c.map.refresh_owners()
	if text == "":
		text = "%s içinde isyan çıktı! %s, %d kişilik ordusuyla krala karşı ayaklandı." % [str(pf.name), leader, size]
	c.news(text, fid if invite or c.rel(parent) < 0 else "")


func _next_lord_id() -> int:
	var m := 0
	for l in s.lords:
		m = maxi(m, int(l.id))
	return m + 1


# ------------------------------------------------------------------ her gün
func daily() -> void:
	var day := int(s.day)
	var year := GameState.year_of(day)
	# komutan orduları kendi topraklarında toparlanır, ölenler bir süre sonra başkentte yeniden kurulur
	for l in s.lords:
		if str(l.rank) == "asi":
			continue
		if int(l.size) <= 0 and int(l.dead) > 0 and day >= int(l.dead) and c._capital_of.has(l.fid) and c.map.cities[c._capital_of[l.fid]].owner == l.fid:
			l.size = int(int(l.max) * 0.4)
			l.dead = 0
			var cp: Vector3 = c.map.cities[c._capital_of[l.fid]].pos
			l.x = cp.x; l.z = cp.z
			c._spawn_lord(l)
		elif int(l.size) > 0 and int(l.size) < int(l.max):
			l.size = mini(int(l.max), int(l.size) + 2)
			c.refresh_lord(l)
	# şehirdeki yaralılar iyileşip garnizona katılır
	var gw: Dictionary = s.get("garrison_w", {})
	for nm in gw.keys():
		var ci2: int = c.city_index(nm)
		var n: int = int(gw[nm])
		var heal: int = maxi(1, int(ceil(n / 6.0)))
		if ci2 >= 0:
			s.garrison[nm] = int(s.garrison.get(nm, garrison_default(ci2))) + heal
		gw[nm] = n - heal
		if int(gw[nm]) <= 0:
			gw.erase(nm)
	# garnizonlar dolar (yaralısı olan şehir yeni asker almaz, yaralılarını bekler)
	for nm in s.garrison.keys():
		if gw.has(nm):
			continue
		var ci: int = c.city_index(nm)
		if ci >= 0:
			var d := garrison_default(ci)
			if int(s.garrison[nm]) < d:
				s.garrison[nm] = mini(d, int(s.garrison[nm]) + 2)
			else:
				s.garrison.erase(nm)
	# isyan barajı: savaştaki devlette yavaş yükselir, barışta düşer
	for f in c.map.factions:
		var fid: String = f.id
		if fid == "kayi" or f.get("rebel", false):
			continue
		if wars_of(fid).size() > 0:
			add_unrest(fid, 0.25)
		else:
			add_unrest(fid, -0.35)
	_history_flow(year)
	if day % 4 == 0:
		_liege_summons()
	# tarihî olaylar
	for ev in GameData.HISTORY:
		var key: String = "%s_%d" % [ev.fid, int(ev.year)]
		if year >= int(ev.year) and not (key in s.events_done):
			s.events_done.append(key)
			if _faction_alive(str(ev.fid)) and year - int(ev.year) < 6:
				start_rebellion(str(ev.fid), str(ev.name), str(ev.leader), str(ev.text), ev.get("invite", false))
				return
	# isyan barajı dolan devlette isyan (nadiren)
	for f in c.map.factions:
		var fid2: String = f.id
		if fid2 == "kayi" or f.get("rebel", false):
			continue
		if unrest(fid2) > 70.0 and rng.randf() < 0.05 and _active_rebels(fid2) == 0 and _faction_alive(fid2):
			start_rebellion(fid2)
			return
	# devletler arası savaş ve barış (yılda bir)
	if day % (GameState.DAYS_PER_YEAR * 2) == 0:
		_war_and_peace()
	# paralı askerlik teklifi
	if s.merc.is_empty() and day % 4 == 0 and rng.randf() < 0.1:
		_merc_offer()
	elif not s.merc.is_empty():
		if day % GameState.DAYS_PER_YEAR == 0:
			s.gold = int(s.gold) + int(s.merc.pay)
			c.toast("%s ulufeni ödedi: %d altın." % [str(c.map.faction(s.merc.fid).name), int(s.merc.pay)])
		if day >= int(s.merc.until):
			c.toast("%s ile paralı askerlik anlaşman bitti." % str(c.map.faction(s.merc.fid).name))
			for e in s.merc.get("enemies", []):
				if c.rel(e) <= -30:
					s.rel[e] = -10
			s.merc = {}


func _active_rebels(parent: String) -> int:
	var n := 0
	for r in s.rebellions:
		if str(r.parent) == parent and _faction_alive(str(r.fid)):
			n += 1
	return n


func _neighbors(a: String, b: String) -> bool:
	for ca in c.map.cities:
		if ca.owner != a:
			continue
		for cb in c.map.cities:
			if cb.owner == b and Vector2(ca.pos.x - cb.pos.x, ca.pos.z - cb.pos.z).length() < 45.0:
				return true
	return false


func _war_and_peace() -> void:
	var ids: Array = []
	for f in c.map.factions:
		if f.id != "kayi" and not f.get("rebel", false) and _faction_alive(f.id):
			ids.append(f.id)
	# barış
	for w in s.wars.duplicate():
		if rng.randf() < 0.3:
			s.wars.erase(w)
			if c.near_player_faction(w[0]) or c.near_player_faction(w[1]):
				c.toast("%s ile %s barış yaptı." % [str(c.map.faction(w[0]).name), str(c.map.faction(w[1]).name)])
	# yeni savaş
	# savaş zor çıkar: komşu olmalı, ikisi de başka savaşta olmamalı ve saldıran güçlü olmalı
	if rng.randf() < 0.2:
		for t in 12:
			var a: String = ids[rng.randi() % ids.size()]
			var b: String = ids[rng.randi() % ids.size()]
			if a != b and not hostile(a, b) and _neighbors(a, b) and wars_of(a).is_empty() and wars_of(b).size() <= 1 and _power(a) > _power(b) * 1.3:
				s.wars.append([a, b])
				c.news("Savaş çıktı: %s ile %s birbirine girdi!" % [str(c.map.faction(a).name), str(c.map.faction(b).name)], "")
				break


## Savaştaki bir devlet seni paralı asker olarak çağırır
func _power(fid: String) -> int:
	var n := 0
	for l in s.lords:
		if str(l.fid) == fid:
			n += int(l.size)
	return n


func _merc_offer() -> void:
	var cands: Array = []
	for f in c.map.factions:
		var fid: String = f.id
		if fid == "kayi" or c.at_war(fid) or c.rel(fid) < -5:
			continue
		var ws := wars_of(fid)
		if ws.is_empty():
			continue
		var ok := true
		for e in ws:
			if e in s.allies:
				ok = false
		if ok:
			cands.append(fid)
	if cands.is_empty():
		return
	var fid2: String = cands[rng.randi() % cands.size()]
	var pay := 40 + GameData.army_total(s.army) + int(s.hero.onur) / 2
	c.offer_mercenary(fid2, pay, wars_of(fid2))


# ------------------------------------------------------------------ komutanların hedefleri ve kuşatmalar
## Komutan nereye gitsin: savaştaysa düşmanın en yakın şehrine, değilse kendi topraklarında devriye
func pick_lord_goal(l: Dictionary, from: Vector3) -> Dictionary:
	if l.get("follow", false):
		return {"pos": c.party.position + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), "siege": -1}
	var fid: String = l.fid
	var enemies := wars_of(fid)
	if c.at_war(fid) and not ("kayi" in enemies):
		enemies.append("kayi")
	if str(l.rank) == "asi":
		enemies = [str(c.map.faction(fid).get("parent", ""))]
	var go_war: bool = not enemies.is_empty() and (str(l.rank) != "hukumdar" or rng.randf() < 0.35) and int(l.size) >= int(l.max) * 0.5
	if go_war:
		var best := -1
		var bd := 170.0
		for i in c.map.cities.size():
			var city: Dictionary = c.map.cities[i]
			# sadece gücünün yettiği şehre yürür
			if city.owner in enemies and float(garrison(i)) * 1.4 < float(l.size):
				var d := Vector2(city.pos.x - from.x, city.pos.z - from.z).length()
				d += float(garrison(i)) * 0.25 - (25.0 if city.kind == "koy" else 0.0)
				if d < bd:
					bd = d
					best = i
		if best >= 0:
			return {"pos": c.map.cities[best].pos, "siege": best}
	return {"pos": _random_city_pos(fid, from) + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)), "siege": -1}


## Kuşatma: komutan şehrin garnizonuna karşı (otomatik hesap)
func siege(l: Dictionary, ci: int) -> void:
	var city: Dictionary = c.map.cities[ci]
	var owner: String = city.owner
	if not hostile(str(l.fid), owner):
		return
	var g := garrison(ci)
	var r := clash(strength(int(l.size), 1.1, float(l.vet), float(l.honor)), strength(g, 1.25, 1.0, 40.0))
	l.size = maxi(0, int(int(l.size) * (1.0 - float(r.a_loss))))
	var near: bool = c.party.position.distance_to(city.pos) < 90.0 or owner == "kayi"
	if r.a_win:
		city.owner = str(l.fid)
		GameState.sefer.owners[city.name] = city.owner
		set_garrison(ci, int(garrison_default(ci) * 0.3))
		add_unrest(owner, 12.0)
		c.map.refresh_owners()
		if near or owner == "kayi":
			c.news("%s düştü! Şehri %s (%s) aldı." % [str(city.name), str(l.name), str(c.map.faction(l.fid).name)], "")
	else:
		set_garrison(ci, int(g * (1.0 - float(r.b_loss))))
		if near:
			c.toast("%s kuşatması başarısız: %s geri çekildi." % [str(city.name), str(l.name)])
	c.refresh_lord(l)


## İki düşman ordu karşılaştı
func lord_battle(a: Dictionary, b: Dictionary) -> void:
	var r := clash(strength(int(a.size), 1.1, float(a.vet), float(a.honor)), strength(int(b.size), 1.1, float(b.vet), float(b.honor)))
	a.size = maxi(0, int(int(a.size) * (1.0 - float(r.a_loss))))
	b.size = maxi(0, int(int(b.size) * (1.0 - float(r.b_loss))))
	var loser: Dictionary = b if r.a_win else a
	var winner: Dictionary = a if r.a_win else b
	loser.size = 0
	loser.dead = int(s.day) + 10
	if not str(loser.fid).begins_with("eskiya"):
		add_unrest(str(loser.fid), 6.0)
	winner.honor = mini(100, int(winner.honor) + 2)
	winner.vet = mini(5, int(winner.vet) + 1)
	if c.party.position.distance_to(Vector3(float(a.x), 0, float(a.z))) < 70.0:
		c.toast("%s ile %s çarpıştı: %s kazandı." % [str(winner.name), str(loser.name), str(winner.name)])
	c.refresh_lord(a)
	c.refresh_lord(b)
