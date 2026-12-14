class_name WeaponDatabase
extends RefCounted
## Bütün silahların değerleri burada. Yeni silah eklemek için WEAPONS
## sözlüğüne yeni bir kayıt eklemek yeterli.
##
## Not: Tarihî tüfekler tek atımlıktı. Oyun akıcı olsun diye "fişek" sayısı
## şarjör gibi davranır; dolum (reload) animasyonu barut-fişek doldurmayı temsil eder.

const WEAPONS := {
	"yeniceri_kilici": {
		"name": "Yeniçeri Kılıcı (Yatağan)",
		"era": "ottoman",
		"model": "sword",
		"melee": true,
		"damage": 95.0,
		"fire_interval": 0.48,
		"magazine": 0,
		"reload_time": 1.0,
		"range": 3.0,
		"arc_deg": 60.0,
		"spread_deg": 0.0,
		"recoil": 0.0,
		"sound": "sword_swing",
		"price": 0,
		"max_level": 5,
		"base_upgrade_cost": 130,
	},
	"yeniceri_tufegi": {
		"name": "Yeniçeri Tüfeği",
		"era": "ottoman",
		"model": "musket",
		"damage": 75.0,
		"fire_interval": 0.55,
		"magazine": 5,
		"reload_time": 2.0,
		"range": 95.0,
		"spread_deg": 0.6,
		"recoil": 1.0,
		"sound": "musket_shot",
		"price": 0,
		"max_level": 5,
		"base_upgrade_cost": 150,
	},
	"yeniceri_tabancasi": {
		"name": "Kubur Tabanca",
		"era": "ottoman",
		"model": "pistol",
		"damage": 42.0,
		"fire_interval": 0.3,
		"magazine": 6,
		"reload_time": 1.5,
		"range": 60.0,
		"spread_deg": 1.4,
		"recoil": 0.6,
		"sound": "pistol_shot",
		"price": 0,
		"max_level": 5,
		"base_upgrade_cost": 120,
	},
}


static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, {})


static func ids_for_era(era_id: String) -> Array:
	var out: Array = []
	for id in WEAPONS.keys():
		if WEAPONS[id].era == era_id:
			out.append(id)
	return out


static func upgrade_cost(id: String, current_level: int) -> int:
	var w := get_weapon(id)
	return int(w.get("base_upgrade_cost", 150)) * current_level


## Seviyeye göre güncellenmiş değerler (hasar, dolum süresi, fişek sayısı).
static func stats_for_level(id: String, level: int) -> Dictionary:
	var w := get_weapon(id).duplicate()
	var l: int = max(1, level) - 1
	w.damage = float(w.damage) * (1.0 + 0.12 * l)
	w.reload_time = float(w.reload_time) * pow(0.92, l)
	if not w.get("melee", false):
		w.magazine = int(w.magazine) + int(l / 2)
	else:
		w.fire_interval = float(w.fire_interval) * pow(0.95, l)
	w.level = level
	return w
