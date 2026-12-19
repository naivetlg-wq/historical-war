extends Node
## GameState: oyuncunun kalıcı verileri (para, rekorlar, silah seviyeleri,
## açılan dönemler) ve grafik ayarları. Veriler user://save.json dosyasına yazılır.

signal coins_changed(value: int)
signal settings_changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 2

# Kalıcı veriler
var coins: int = 0
var best_distance: int = 0
var total_kills: int = 0
var unlocked_eras: Array = ["ottoman"]
var weapon_levels: Dictionary = {}          # "weapon_id": seviye (1'den başlar)
var special_level: int = 1
var rank: int = 0                          # 0 = Sipahi
var selected_era: String = "ottoman"
var selected_weapon: String = "yeniceri_tufegi"
var owned_weapons: Array = ["yeniceri_kilici", "yeniceri_tufegi", "yeniceri_tabancasi"]
var equipped: Dictionary = {"melee": "yeniceri_kilici", "gun": "yeniceri_tufegi", "pistol": "yeniceri_tabancasi"}
# Sürüm 2: medeniyet / çağ / bölüm sistemi
var selected_civ: String = "turks"
var selected_chapter: Dictionary = {}       # "era_id": "chapter_id"
var era_ranks: Dictionary = {}              # "era_id": rütbe sırası (Osmanlı için yukarıdaki rank kullanılır)
var era_equipped: Dictionary = {}           # "era_id": {"melee": id, "gun": id, "pistol": id}
var completed_chapters: Array = []          # "era_id/chapter_id"
var selected_tactic: Dictionary = {}        # "era_id": taktik sırası
# Deneme modu (kaydedilmez): her şey açık, ilerleme ve akçe kaydedilmez
var trial_mode := false
var trial_unit: Dictionary = {}             # "era_id": deneme modunda seçilen birlik sırası
var trial_equipped: Dictionary = {}

# Ayarlar
var settings: Dictionary = {
	"quality": 1,            # 0 = Düşük, 1 = Orta, 2 = Yüksek
	"performance_mode": false,
	"sfx_volume": 1.0,
	"music_volume": 0.8,
	"steer_sensitivity": 1.0,
	"camera_mode": 1,        # 1 = birinci şahıs (varsayılan, Into the Dead tarzı), 0 = arkadan
	"camera_v3": true,
	"lang_v4": true,
	"language": "",          # "tr" Türkçe, "en" English ("" = telefonun diline göre)
}

# Son oyun sonucu (oyun bitti ekranı için)
var last_run: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input_map()
	load_game()
	apply_settings()


# ---------------------------------------------------------------- Girdi haritası
func _setup_input_map() -> void:
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("fire", [KEY_SPACE, KEY_F])
	_add_key_action("reload", [KEY_R])
	_add_key_action("special", [KEY_Q, KEY_E])
	_add_key_action("switch_weapon", [KEY_TAB, KEY_1])
	_add_key_action("pause", [KEY_ESCAPE, KEY_P])
	_add_key_action("tactic", [KEY_T])
	_add_key_action("fullscreen", [KEY_F11])
	if is_desktop():
		# Bilgisayar: sol tık saldırı, sağ tık özel saldırı, tekerlek silah değiştirir
		_add_mouse_action("fire", MOUSE_BUTTON_LEFT)
		_add_mouse_action("special", MOUSE_BUTTON_RIGHT)
		_add_mouse_action("switch_weapon", MOUSE_BUTTON_WHEEL_UP)
		_add_mouse_action("switch_weapon", MOUSE_BUTTON_WHEEL_DOWN)


## Bilgisayar sürümü mü (Windows/Linux/macOS)? Telefonda dokunmatik arayüz kullanılır.
static func is_desktop() -> bool:
	return not OS.has_feature("mobile") and not OS.has_feature("web_android") and not OS.has_feature("web_ios")


func _add_mouse_action(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("fullscreen"):
		var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- Para
func add_coins(amount: int) -> void:
	coins = max(0, coins + amount)
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins)
	save_game()
	return true


# ---------------------------------------------------------------- Silah seviyeleri
func get_weapon_level(weapon_id: String) -> int:
	return int(weapon_levels.get(weapon_id, 1))


func upgrade_weapon(weapon_id: String) -> bool:
	var lvl := get_weapon_level(weapon_id)
	var data: Dictionary = WeaponDatabase.get_weapon(weapon_id)
	if data.is_empty() or lvl >= int(data.get("max_level", 5)):
		return false
	var cost := WeaponDatabase.upgrade_cost(weapon_id, lvl)
	if not spend_coins(cost):
		return false
	weapon_levels[weapon_id] = lvl + 1
	save_game()
	return true


# ---------------------------------------------------------------- Rütbe
## Seçili dönemin rütbe sırası. Osmanlı için eski "rank" değeri kullanılır.
func era_rank(era_id: String = "") -> int:
	if era_id == "":
		era_id = selected_era
	if trial_mode and trial_unit.has(era_id):
		return int(trial_unit[era_id])
	if era_id == "ottoman":
		return rank
	return int(era_ranks.get(era_id, 0))


func current_rank() -> Dictionary:
	var u: Array = EraDatabase.units(selected_era)
	return u[clampi(era_rank(selected_era), 0, u.size() - 1)]


func upgrade_rank() -> bool:
	var u: Array = EraDatabase.units(selected_era)
	var r := era_rank(selected_era)
	if r >= u.size() - 1:
		return false
	var next: Dictionary = u[r + 1]
	if not spend_coins(int(next.price)):
		return false
	if selected_era == "ottoman":
		rank += 1
	else:
		era_ranks[selected_era] = r + 1
	save_game()
	return true


# ---------------------------------------------------------------- Silah dükkânı
## Bedava (fiyatı 0) silahlar her zaman sahiplenilmiş sayılır.
func owns(weapon_id: String) -> bool:
	if trial_mode:
		return WeaponDatabase.has(weapon_id)
	if weapon_id in owned_weapons:
		return true
	var w := WeaponDatabase.get_weapon(weapon_id)
	return not w.is_empty() and int(w.get("price", 1)) == 0


func buy_weapon(weapon_id: String) -> bool:
	if owns(weapon_id):
		return false
	var w := WeaponDatabase.get_weapon(weapon_id)
	if w.is_empty() or not spend_coins(int(w.price)):
		return false
	owned_weapons.append(weapon_id)
	equip(weapon_id)
	return true


## Dönemin kuşanılmış silahları sözlüğü (Osmanlı: eski "equipped").
func _equip_dict(era_id: String) -> Dictionary:
	if trial_mode:
		if not trial_equipped.has(era_id):
			trial_equipped[era_id] = {}
		return trial_equipped[era_id]
	if era_id == "ottoman":
		return equipped
	if not era_equipped.has(era_id):
		era_equipped[era_id] = {}
	return era_equipped[era_id]


func equip(weapon_id: String) -> void:
	var w := WeaponDatabase.get_weapon(weapon_id)
	if w.is_empty() or not owns(weapon_id):
		return
	_equip_dict(str(w.era))[w.category] = weapon_id
	if not trial_mode:
		save_game()


func is_equipped(weapon_id: String) -> bool:
	var w := WeaponDatabase.get_weapon(weapon_id)
	if w.is_empty():
		return false
	return _equipped_id(str(w.era), str(w.category)) == weapon_id


## Kategoride kuşanılan silah; yoksa dönemin bedava silahı.
func _equipped_id(era_id: String, cat: String) -> String:
	var id: String = str(_equip_dict(era_id).get(cat, ""))
	if id != "" and owns(id) and WeaponDatabase.get_weapon(id).get("era", "") == era_id:
		return id
	for wid in WeaponDatabase.ids_for_era(era_id, cat):
		if owns(wid):
			return wid
	return ""


## Oyuna girerken kuşanılan silahlar: yakın dövüş, uzak menzil, yardımcı sırasıyla.
func equipped_list(era_id: String = "") -> Array:
	if era_id == "":
		era_id = selected_era
	var out: Array = []
	for c in WeaponDatabase.CATEGORY_ORDER:
		var id := _equipped_id(era_id, c)
		if id != "":
			out.append(id)
	return out


# ---------------------------------------------------------------- Bölümler
func chapter_id(era_id: String = "") -> String:
	if era_id == "":
		era_id = selected_era
	var ch: Array = EraDatabase.chapters(era_id)
	var id: String = str(selected_chapter.get(era_id, ""))
	for c in ch:
		if c.id == id:
			return id
	return ch[0].id if ch.size() > 0 else ""


func is_chapter_done(era_id: String, ch_id: String) -> bool:
	return ("%s/%s" % [era_id, ch_id]) in completed_chapters


func chapters_done(era_id: String) -> int:
	var n := 0
	for c in EraDatabase.chapters(era_id):
		if is_chapter_done(era_id, c.id):
			n += 1
	return n


## Bölüm hedefi geçildi. Dönüş: ilk kez mi kazanıldı?
func complete_chapter(era_id: String, ch_id: String) -> bool:
	if trial_mode:
		return false
	var key := "%s/%s" % [era_id, ch_id]
	if key in completed_chapters:
		return false
	completed_chapters.append(key)
	save_game()
	return true


# ---------------------------------------------------------------- Oyun sonu
func register_run(distance: int, kills: int, earned: int, era_id: String) -> void:
	if trial_mode:
		# Deneme modunda kazanç ve rekor kaydedilmez
		last_run = {"distance": distance, "kills": kills, "coins": 0, "era": era_id, "new_record": false, "trial": true}
		return
	var new_record := distance > best_distance
	best_distance = max(best_distance, distance)
	total_kills += kills
	add_coins(earned)
	last_run = {
		"distance": distance,
		"kills": kills,
		"coins": earned,
		"era": era_id,
		"new_record": new_record,
	}
	save_game()


# ---------------------------------------------------------------- Kayıt / Yükleme
func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"coins": coins,
		"best_distance": best_distance,
		"total_kills": total_kills,
		"unlocked_eras": unlocked_eras,
		"weapon_levels": weapon_levels,
		"special_level": special_level,
		"selected_era": selected_era,
		"selected_weapon": selected_weapon,
		"owned_weapons": owned_weapons,
		"rank": rank,
		"equipped": equipped,
		"settings": settings,
		"selected_civ": selected_civ,
		"selected_chapter": selected_chapter,
		"era_ranks": era_ranks,
		"era_equipped": era_equipped,
		"completed_chapters": completed_chapters,
		"selected_tactic": selected_tactic,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Kayıt dosyası yazılamadı: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Kayıt dosyası bozuk, varsayılanlar kullanılıyor.")
		return
	coins = int(parsed.get("coins", 0))
	best_distance = int(parsed.get("best_distance", 0))
	total_kills = int(parsed.get("total_kills", 0))
	unlocked_eras = parsed.get("unlocked_eras", ["ottoman"])
	weapon_levels = parsed.get("weapon_levels", {})
	special_level = int(parsed.get("special_level", 1))
	selected_era = str(parsed.get("selected_era", "ottoman"))
	selected_weapon = str(parsed.get("selected_weapon", "yeniceri_tufegi"))
	rank = int(parsed.get("rank", 0))
	var ow = parsed.get("owned_weapons", null)
	if typeof(ow) == TYPE_ARRAY:
		for id in ow:
			if not (id in owned_weapons) and WeaponDatabase.has(id):
				owned_weapons.append(id)
	var eq = parsed.get("equipped", null)
	if typeof(eq) == TYPE_DICTIONARY:
		for k in eq.keys():
			if WeaponDatabase.has(str(eq[k])):
				equipped[k] = eq[k]
	selected_civ = str(parsed.get("selected_civ", "turks"))
	if not EraDatabase.CIVS.has(selected_civ):
		selected_civ = "turks"
	if EraDatabase.get_era(selected_era).is_empty():
		selected_era = "ottoman"
	for key in ["selected_chapter", "era_ranks", "era_equipped", "selected_tactic"]:
		var v = parsed.get(key, {})
		if typeof(v) == TYPE_DICTIONARY:
			set(key, v)
	var cc = parsed.get("completed_chapters", [])
	if typeof(cc) == TYPE_ARRAY:
		completed_chapters = cc
	var s = parsed.get("settings", {})
	if typeof(s) == TYPE_DICTIONARY:
		for k in s.keys():
			settings[k] = s[k]
		# Sürüm 0.3: varsayılan kamera tekrar birinci şahıs
		if not s.has("camera_v3"):
			settings["camera_mode"] = 1
			settings["camera_v3"] = true
		# Grafik yenileme: varsayılan kamera arkadan (tam boy asker görünür); birinci şahıs Ayarlar'da
		if not s.has("camera_v6"):
			settings["camera_mode"] = 1
			settings["camera_v6"] = true
		# Sürüm 0.4: 0.3'te telefon diline göre İngilizce seçilmiş olabilir → Türkçeye dön
		if not s.has("lang_v4"):
			settings["language"] = "en" if is_desktop() else "tr"
			settings["lang_v4"] = true


func reset_save() -> void:
	coins = 0
	best_distance = 0
	total_kills = 0
	unlocked_eras = ["ottoman"]
	weapon_levels = {}
	special_level = 1
	owned_weapons = ["yeniceri_kilici", "yeniceri_tufegi", "yeniceri_tabancasi"]
	equipped = {"melee": "yeniceri_kilici", "gun": "yeniceri_tufegi", "pistol": "yeniceri_tabancasi"}
	rank = 0
	era_ranks = {}
	era_equipped = {}
	completed_chapters = []
	selected_chapter = {}
	selected_tactic = {}
	save_game()


# ---------------------------------------------------------------- Grafik ayarları
## Oyun içinde kullanılan kalite değerleri. Diğer scriptler bunu okur.
func quality_profile() -> Dictionary:
	var q: int = int(settings.get("quality", 1))
	if settings.get("performance_mode", false):
		q = 0
	match q:
		0:
			return {"level": 0, "render_scale": 0.65, "shadows": false, "grass": 350,
				"props": 0.6, "particles": 0.5, "max_enemies": 9, "fps": 30, "msaa": false}
		2:
			return {"level": 2, "render_scale": 1.0, "shadows": true, "grass": 1800,
				"props": 1.0, "particles": 1.0, "max_enemies": 16, "fps": 60, "msaa": true}
		_:
			return {"level": 1, "render_scale": 0.85, "shadows": true, "grass": 1000,
				"props": 0.85, "particles": 0.8, "max_enemies": 12, "fps": 60, "msaa": false}


func apply_settings() -> void:
	var p := quality_profile()
	Engine.max_fps = int(p.fps)
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_scale = float(p.render_scale)
		vp.msaa_3d = Viewport.MSAA_2X if p.msaa else Viewport.MSAA_DISABLED
	settings_changed.emit()


func set_setting(key: String, value) -> void:
	settings[key] = value
	apply_settings()
	save_game()
