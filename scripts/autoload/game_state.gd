extends Node
## GameState: oyuncunun kalıcı verileri (para, rekorlar, silah seviyeleri,
## açılan dönemler) ve grafik ayarları. Veriler user://save.json dosyasına yazılır.

signal coins_changed(value: int)
signal settings_changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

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

# Ayarlar
var settings: Dictionary = {
	"quality": 1,            # 0 = Düşük, 1 = Orta, 2 = Yüksek
	"performance_mode": false,
	"sfx_volume": 1.0,
	"music_volume": 0.8,
	"steer_sensitivity": 1.0,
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
func current_rank() -> Dictionary:
	return RankDatabase.get_rank(rank)


func upgrade_rank() -> bool:
	if rank >= RankDatabase.RANKS.size() - 1:
		return false
	var next: Dictionary = RankDatabase.RANKS[rank + 1]
	if not spend_coins(int(next.price)):
		return false
	rank += 1
	save_game()
	return true


# ---------------------------------------------------------------- Silah dükkânı
func owns(weapon_id: String) -> bool:
	return weapon_id in owned_weapons


func buy_weapon(weapon_id: String) -> bool:
	if owns(weapon_id):
		return false
	var w := WeaponDatabase.get_weapon(weapon_id)
	if w.is_empty() or not spend_coins(int(w.price)):
		return false
	owned_weapons.append(weapon_id)
	equip(weapon_id)
	return true


func equip(weapon_id: String) -> void:
	var w := WeaponDatabase.get_weapon(weapon_id)
	if w.is_empty() or not owns(weapon_id):
		return
	equipped[w.category] = weapon_id
	save_game()


func is_equipped(weapon_id: String) -> bool:
	return weapon_id in equipped.values()


## Oyuna girerken kuşanılan silahlar: kılıç, tüfek, tabanca sırasıyla.
func equipped_list() -> Array:
	var out: Array = []
	for c in WeaponDatabase.CATEGORY_ORDER:
		var id: String = equipped.get(c, "")
		if id != "" and owns(id):
			out.append(id)
	return out


# ---------------------------------------------------------------- Oyun sonu
func register_run(distance: int, kills: int, earned: int, era_id: String) -> void:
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
			if not (id in owned_weapons) and WeaponDatabase.WEAPONS.has(id):
				owned_weapons.append(id)
	var eq = parsed.get("equipped", null)
	if typeof(eq) == TYPE_DICTIONARY:
		for k in eq.keys():
			if WeaponDatabase.WEAPONS.has(eq[k]):
				equipped[k] = eq[k]
	var s = parsed.get("settings", {})
	if typeof(s) == TYPE_DICTIONARY:
		for k in s.keys():
			settings[k] = s[k]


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
