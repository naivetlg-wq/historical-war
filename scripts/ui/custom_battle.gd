extends Control
## SAVAŞ MODU: sen ve arkadaşın aynı altınla ordu kurarsınız, sonra karşı karşıya savaşırsınız.
## Bütün birlikler açık. Savaşta senin kahramanını sen yönetirsin, arkadaşının ordusunu yapay zekâ komuta eder.

const UI := preload("res://scripts/ui/ui_style.gd")
const LANGS := [["en", "İngiliz"], ["de", "Alman"], ["es", "İspanyol"], ["ru", "Rus"], ["pl", "Leh"], ["el", "Bizans"], ["fr", "Fransız"], ["it", "Venedik"], ["ar", "Arap"], ["fa", "İran"],
	["hu", "Macar"], ["sr", "Sırp"], ["bg", "Bulgar"], ["hy", "Ermeni"], ["ka", "Gürcü"], ["tr", "Türk"]]
const ENEMY_NAMES := {"e_inf": "Kılıçlı", "e_axe": "Baltacı", "e_spear": "Mızraklı", "e_archer": "Okçu", "e_xbow": "Arbaletçi",
	"e_cav": "Atlı", "e_knight": "Ağır atlı (şövalye)", "e_hbow": "Atlı okçu", "e_musket": "Tüfekli", "e_cannon": "Top"}
const ENEMY_PRICE := {"e_inf": 8, "e_axe": 10, "e_spear": 9, "e_archer": 10, "e_xbow": 14, "e_cav": 18, "e_knight": 34, "e_hbow": 22, "e_musket": 32, "e_cannon": 120}

var budget := 2000
var year := 1450
var biome := "yesil"
var night := false
var lang_i := 5
var army1 := {}
var army2 := {}
var _box: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.05, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_settings()


var _last_p := -1
var vs_ai := false
var p1_nat := "tr"


## Bilgisayar aynı bütçeyle karışık, dengeli bir ordu kurar
func _ai_army() -> void:
	army2.clear()
	var keys: Array = ENEMY_PRICE.keys()
	if year < 1450:
		keys.erase("e_musket"); keys.erase("e_cannon")
	var w := {"e_inf": 3.0, "e_spear": 2.5, "e_archer": 2.5, "e_axe": 1.2, "e_xbow": 1.2, "e_cav": 2.0, "e_knight": 1.0, "e_hbow": 1.0, "e_musket": 3.0, "e_cannon": 0.4}
	var left := budget
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var guard := 0
	while left > 0 and guard < 4000:
		guard += 1
		var tot := 0.0
		for k in keys: tot += float(w.get(k, 1.0))
		var r := rng.randf() * tot
		var pick: String = keys[0]
		for k in keys:
			r -= float(w.get(k, 1.0))
			if r <= 0.0:
				pick = k
				break
		var pr := int(ENEMY_PRICE[pick])
		if pr > left:
			if left < 8:
				break
			continue
		army2[pick] = int(army2.get(pick, 0)) + 1
		left -= pr


## Savaştan önce iki ordu yan yana
func _preview() -> void:
	_clear()
	_box.add_child(UI.label("İKİ ORDU KARŞI KARŞIYA", 30, UI.CREAM, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	_box.add_child(row)
	for side in 2:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(480, 0)
		row.add_child(col)
		var army: Dictionary = army1 if side == 0 else army2
		var who: String = "SEN · %s" % str(GameData.NATIONS[p1_nat][0]) if side == 0 else ("BİLGİSAYAR · %s" if vs_ai else "ARKADAŞIN · %s") % LANGS[lang_i][1]
		col.add_child(UI.label(who, 22, UI.GOLD, true))
		col.add_child(UI.label("Toplam: %d asker" % GameData.army_total(army), 18, Color(0.9, 0.88, 0.8)))
		for k in army:
			if int(army[k]) <= 0:
				continue
			var nm: String = GameData.unit_name(p1_nat, k) if side == 0 else str(ENEMY_NAMES.get(k, k))
			col.add_child(UI.label("%s  ×%d" % [nm, int(army[k])], 17, Color(0.95, 0.92, 0.85)))
	var rr := _row()
	for pair in [["SAVAŞA BAŞLA", false], ["İZLE", true]]:
		var wt: bool = pair[1]
		var b := UI.button(pair[0], 22, Vector2(260, 64))
		b.pressed.connect(func(): _start(wt))
		rr.add_child(b)
	var back := UI.button("GERİ", 20, Vector2(160, 64))
	back.pressed.connect(func(): Sfx.click(); _buy(1) if vs_ai else _buy(2))
	rr.add_child(back)


func _clear() -> VBoxContainer:
	if _box:
		_box.get_parent().queue_free()
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 60; sc.offset_right = -60; sc.offset_top = 30; sc.offset_bottom = -30
	add_child(sc)
	TouchScroll.attach(sc)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 10)
	sc.add_child(_box)
	return _box


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	_box.add_child(r)
	return r


func _choice(title: String, opts: Array, cur, fn: Callable) -> void:
	_box.add_child(UI.label(title, 20, UI.GOLD))
	var r := _row()
	for o in opts:
		var b := UI.button(str(o[1]), 17, Vector2(150, 50))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		if o[0] == cur:
			b.modulate = Color(1.3, 1.15, 0.8)
		var v = o[0]
		b.pressed.connect(func(): Sfx.click(); fn.call(v); _settings())
		r.add_child(b)


func _settings() -> void:
	# millet seçerken liste yukarı zıplamasın
	var keep := 0
	if _box and is_instance_valid(_box) and _box.get_parent() is ScrollContainer and _last_p == 0:
		keep = (_box.get_parent() as ScrollContainer).scroll_vertical
	_last_p = 0
	_clear()
	var sc0 := _box.get_parent() as ScrollContainer
	if keep > 0:
		var tw0 := create_tween()
		tw0.tween_interval(0.05)
		tw0.tween_callback(func():
			if is_instance_valid(sc0):
				sc0.scroll_vertical = keep)
	_box.add_child(UI.label("SAVAŞ MODU", 44, UI.CREAM, true))
	_box.add_child(UI.label("Sen ve arkadaşın aynı altınla ordu kurun, sonra karşı karşıya savaşın. Bütün birlikler açık.\nSavaşta kahramanını sen yönetirsin; arkadaşının kurduğu orduyu yapay zekâ komuta eder.", 17, Color(0.9, 0.86, 0.78)))
	_choice("Altın", [[1000, "1000"], [2000, "2000"], [3000, "3000"], [5000, "5000"]], budget, func(v): budget = v)
	_choice("Çağ", [[1300, "1300"], [1450, "1450"], [1600, "1600"], [1750, "1750 (siper)"]], year, func(v): year = v)
	_choice("Arazi", [["yesil", "Yeşil ova"], ["bozkir", "Bozkır"], ["kar", "Karlı"], ["col", "Çöl"], ["sahil", "Sahil"]], biome, func(v): biome = v)
	_choice("Zaman", [[false, "Gündüz"], [true, "Gece"]], night, func(v): night = v)
	# senin milletin: birliklerin o milletin tarihî askerleri olur
	_box.add_child(UI.label("Senin milletin", 20, UI.GOLD))
	var g1 := GridContainer.new()
	g1.columns = 6
	_box.add_child(g1)
	for nk in GameData.NATIONS:
		var nb := UI.button(str(GameData.NATIONS[nk][0]), 14, Vector2(170, 44))
		nb.mouse_filter = Control.MOUSE_FILTER_PASS
		if nk == p1_nat:
			nb.modulate = Color(1.3, 1.15, 0.8)
		var nv: String = nk
		nb.pressed.connect(func(): Sfx.click(); p1_nat = nv; army1.clear(); _settings())
		g1.add_child(nb)
	_box.add_child(UI.label("Arkadaşının (ya da bilgisayarın) milleti", 20, UI.GOLD))
	var g2 := GridContainer.new()
	g2.columns = 6
	_box.add_child(g2)
	for i in LANGS.size():
		var b := UI.button(str(LANGS[i][1]), 14, Vector2(170, 44))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		if i == lang_i:
			b.modulate = Color(1.3, 1.15, 0.8)
		var v: int = i
		b.pressed.connect(func(): Sfx.click(); lang_i = v; _settings())
		g2.add_child(b)
	var r := _row()
	var go := UI.button("1. OYUNCU: ORDUNU KUR", 22, Vector2(380, 66))
	go.pressed.connect(func(): Sfx.click(); _buy(1))
	r.add_child(go)
	var back := UI.button("ANA MENÜ", 20, Vector2(220, 66))
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	r.add_child(back)


func _spent(p: int) -> int:
	var n := 0
	if p == 1:
		for k in army1:
			n += int(army1[k]) * int(GameData.UNITS[k][4])
	else:
		for k in army2:
			n += int(army2[k]) * int(ENEMY_PRICE[k])
	return n


func _buy(p: int) -> void:
	# alım yaparken liste yukarı zıplamasın: kaydırma yerini koru
	var keep := 0
	if _box and is_instance_valid(_box) and _box.get_parent() is ScrollContainer and _last_p == p:
		keep = (_box.get_parent() as ScrollContainer).scroll_vertical
	_last_p = p
	_clear()
	var sc_new := _box.get_parent() as ScrollContainer
	if keep > 0:
		get_tree().process_frame.connect(func():
			if is_instance_valid(sc_new):
				sc_new.scroll_vertical = keep, CONNECT_ONE_SHOT)
		var tw := create_tween()
		tw.tween_interval(0.05)
		tw.tween_callback(func():
			if is_instance_valid(sc_new):
				sc_new.scroll_vertical = keep)
	var army: Dictionary = army1 if p == 1 else army2
	var left := budget - _spent(p)
	_box.add_child(UI.label("%s ORDUSU" % ("1. OYUNCU (SEN · %s)" % str(GameData.NATIONS[p1_nat][0]) if p == 1 else "2. OYUNCU (ARKADAŞIN · %s)" % LANGS[lang_i][1]), 30, UI.CREAM, true))
	_box.add_child(UI.label("Kalan altın: %d / %d   ·   Asker: %d" % [left, budget, GameData.army_total(army)], 20, UI.GOLD))
	if p == 2:
		_box.add_child(UI.label("Telefonu arkadaşına ver, ordusunu o kursun.", 17, Color(0.85, 0.82, 0.75)))
	var keys: Array = GameData.roster(p1_nat) if p == 1 else ENEMY_PRICE.keys()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	_box.add_child(grid)
	for k in keys:
		var price: int = int(GameData.UNITS[k][4]) if p == 1 else int(ENEMY_PRICE[k])
		var nm: String = GameData.unit_name(p1_nat, k) if p == 1 else str(ENEMY_NAMES[k])
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		grid.add_child(r)
		var l := UI.label("%s (%d)  ×%d" % [nm, price, int(army.get(k, 0))], 16, Color(0.95, 0.92, 0.85))
		l.custom_minimum_size = Vector2(330, 0)
		r.add_child(l)
		var kk: String = k
		for step in [-5, -1, 1, 5]:
			var b := UI.button(("%+d" % step), 15, Vector2(58, 44))
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			var st: int = step
			b.pressed.connect(func():
				Sfx.click()
				var cur := int(army.get(kk, 0))
				var nv := maxi(0, cur + st)
				if (nv - cur) * price > budget - _spent(p):
					nv = cur + (budget - _spent(p)) / price
				army[kk] = nv
				_buy(p))
			r.add_child(b)
	var rr := _row()
	if p == 1:
		var nx := UI.button("SIRA ARKADAŞINDA", 20, Vector2(300, 64))
		nx.disabled = GameData.army_total(army1) == 0
		nx.pressed.connect(func(): Sfx.click(); vs_ai = false; _buy(2))
		rr.add_child(nx)
		var ai := UI.button("BİLGİSAYARA KARŞI", 20, Vector2(300, 64))
		ai.disabled = GameData.army_total(army1) == 0
		ai.pressed.connect(func(): Sfx.click(); vs_ai = true; _ai_army(); _preview())
		rr.add_child(ai)
	else:
		var b2 := UI.button("ORDULARI GÖR", 22, Vector2(300, 64))
		b2.disabled = GameData.army_total(army2) == 0
		b2.pressed.connect(func(): Sfx.click(); _preview())
		rr.add_child(b2)
	var back := UI.button("GERİ", 20, Vector2(160, 64))
	back.pressed.connect(func(): Sfx.click(); _settings() if p == 1 else _buy(1))
	rr.add_child(back)


func _start(watch: bool) -> void:
	Sfx.click()
	var lang: String = LANGS[lang_i][0]
	var outfit: String = GameData.enemy_outfit(lang, "e_inf", "byzantine", year)
	GameState.pending_battle = {
		"custom": true, "target": {}, "faction": "", "faction_name": LANGS[lang_i][1], "outfit": outfit, "lang": lang,
		"enemy": GameData.army_total(army2), "enemy_army": army2.duplicate(), "army": army1.duplicate(),
		"hero": {"dmg": 1.2, "hp": 80.0, "speed": 1.05, "block": 0.15},
		"title": "Savaş Modu", "goal": "Bilgisayarın ordusunu yen!" if vs_ai else "Arkadaşının ordusunu yen!", "win_text": "Zafer senin!", "lose_text": "Bilgisayar kazandı!" if vs_ai else "Arkadaşın kazandı!",
		"watch": watch, "vet": {}, "player_nation": p1_nat, "year": year, "biome": biome, "night": night,
	}
	get_tree().change_scene_to_file("res://scenes/battle.tscn")
