class_name WeaponDatabase
extends RefCounted
## Bütün silahların değerleri. Silahlar üç gruba ayrılır:
##   "melee"  = yakın dövüş (kılıç, pala, teber, topuz)
##   "gun"    = tüfek
##   "pistol" = tabanca
## Oyuncu her gruptan birini kuşanır; oyunda SİLAH düğmesi bunlar arasında geçer.
## İsimler Osmanlı ordusunda kullanılmış gerçek silah türlerinden alınmıştır.
## Not: Tarihî tüfekler tek atımlıktı; oyun akıcı olsun diye "fişek" sayısı şarjör gibi çalışır.

const CATEGORY_NAMES := {"melee": "Yakın Dövüş", "gun": "Ok ve Tüfekler", "pistol": "Tabancalar"}
const CATEGORY_ORDER := ["melee", "gun", "pistol"]

const WEAPONS := {
	# ------------------------------------------------------------ YAKIN DÖVÜŞ
	"yeniceri_kilici": {
		"name": "Yatağan", "desc": "Yeniçerinin ünlü kısa, öne kıvrık kılıcı.",
		"category": "melee", "era": "ottoman", "model": "sword", "melee": true,
		"damage": 80.0, "fire_interval": 0.48, "magazine": 0, "reload_time": 1.0,
		"range": 3.0, "arc_deg": 60.0, "cleave": 2, "armor_pierce": 0.0,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 0, "max_level": 5, "base_upgrade_cost": 130,
	},
	"kargi": {
		"name": "Kargı", "desc": "Uzun savaş mızrağı: düşmana herkesten önce ulaşır.",
		"category": "melee", "era": "ottoman", "model": "kargi", "melee": true,
		"damage": 90.0, "fire_interval": 0.6, "magazine": 0, "reload_time": 1.0,
		"range": 4.3, "arc_deg": 35.0, "cleave": 2, "armor_pierce": 0.2,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 450, "max_level": 5, "base_upgrade_cost": 150,
	},
	"gurz": {
		"name": "Gürz", "desc": "Yuvarlak başlı ağır demir gürz. Zırhlıya karşı etkili.",
		"category": "melee", "era": "ottoman", "model": "gurz", "melee": true,
		"damage": 125.0, "fire_interval": 0.62, "magazine": 0, "reload_time": 1.0,
		"range": 2.9, "arc_deg": 55.0, "cleave": 1, "armor_pierce": 0.7,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 950, "max_level": 5, "base_upgrade_cost": 200,
	},
	"pala": {
		"name": "Pala", "desc": "Geniş ve ağır ağızlı, güçlü kesişli Osmanlı palası.",
		"category": "melee", "era": "ottoman", "model": "pala", "melee": true,
		"damage": 115.0, "fire_interval": 0.55, "magazine": 0, "reload_time": 1.0,
		"range": 3.1, "arc_deg": 65.0, "cleave": 2, "armor_pierce": 0.15,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 600, "max_level": 5, "base_upgrade_cost": 180,
	},
	"teber": {
		"name": "Teber", "desc": "Uzun saplı Osmanlı savaş baltası. Yavaş ama 3 düşmanı birden biçer.",
		"category": "melee", "era": "ottoman", "model": "teber", "melee": true,
		"damage": 150.0, "fire_interval": 0.8, "magazine": 0, "reload_time": 1.0,
		"range": 3.5, "arc_deg": 75.0, "cleave": 3, "armor_pierce": 0.3,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 1200, "max_level": 5, "base_upgrade_cost": 240,
	},
	"sesper": {
		"name": "Şeşper Topuz", "desc": "Altı kanatlı demir topuz. Zırhı ezer geçer.",
		"category": "melee", "era": "ottoman", "model": "sesper", "melee": true,
		"damage": 135.0, "fire_interval": 0.65, "magazine": 0, "reload_time": 1.0,
		"range": 2.9, "arc_deg": 55.0, "cleave": 1, "armor_pierce": 1.0,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 1800, "max_level": 5, "base_upgrade_cost": 300,
	},
	# ------------------------------------------------------------ OK VE TÜFEKLER
	"turk_yayi": {
		"name": "Türk Yayı (Ok)", "desc": "Kemikli Türk yayı: sessiz, seri ve uzun menzilli.",
		"category": "gun", "era": "ottoman", "model": "bow", "projectile": "arrow",
		"damage": 62.0, "fire_interval": 0.38, "magazine": 12, "reload_time": 1.6,
		"range": 110.0, "spread_deg": 0.4, "recoil": 0.2, "sound": "bow_shot",
		"price": 500, "max_level": 5, "base_upgrade_cost": 140,
	},
	"yeniceri_tufegi": {
		"name": "Yeniçeri Tüfeği", "desc": "Fitilli, uzun namlulu standart yeniçeri tüfeği.",
		"category": "gun", "era": "ottoman", "model": "musket", "variant": 0,
		"damage": 75.0, "fire_interval": 0.55, "magazine": 5, "reload_time": 2.0,
		"range": 95.0, "spread_deg": 0.6, "recoil": 1.0, "sound": "musket_shot",
		"price": 0, "max_level": 5, "base_upgrade_cost": 150,
	},
	"cakmakli": {
		"name": "Çakmaklı Tüfek", "desc": "Çakmak taşlı yeni mekanizma: daha hızlı doldurulur.",
		"category": "gun", "era": "ottoman", "model": "musket", "variant": 1,
		"damage": 85.0, "fire_interval": 0.45, "magazine": 6, "reload_time": 1.4,
		"range": 100.0, "spread_deg": 0.5, "recoil": 1.0, "sound": "musket_shot",
		"price": 900, "max_level": 5, "base_upgrade_cost": 200,
	},
	"seshane": {
		"name": "Şeşhane Tüfeği", "desc": "Yivli namlu: çok isabetli, uzaktan bile ağır vurur.",
		"category": "gun", "era": "ottoman", "model": "musket", "variant": 2,
		"damage": 120.0, "fire_interval": 0.7, "magazine": 4, "reload_time": 2.2,
		"range": 140.0, "spread_deg": 0.15, "recoil": 1.3, "sound": "musket_shot",
		"price": 1600, "max_level": 5, "base_upgrade_cost": 280,
	},
	# ------------------------------------------------------------ TABANCALAR
	"yeniceri_tabancasi": {
		"name": "Kubur Tabanca", "desc": "Belde kuburda taşınan kısa tabanca.",
		"category": "pistol", "era": "ottoman", "model": "pistol", "variant": 0,
		"damage": 42.0, "fire_interval": 0.3, "magazine": 6, "reload_time": 1.5,
		"range": 60.0, "spread_deg": 1.4, "recoil": 0.6, "sound": "pistol_shot",
		"price": 0, "max_level": 5, "base_upgrade_cost": 120,
	},
	"cifte_kubur": {
		"name": "Çifte Kubur", "desc": "İki namlulu tabanca: art arda hızlı atış.",
		"category": "pistol", "era": "ottoman", "model": "pistol", "variant": 1,
		"damage": 50.0, "fire_interval": 0.18, "magazine": 8, "reload_time": 1.6,
		"range": 60.0, "spread_deg": 1.6, "recoil": 0.7, "sound": "pistol_shot",
		"price": 700, "max_level": 5, "base_upgrade_cost": 160,
	},
	"gumus_kakmali": {
		"name": "Gümüş Kakmalı Tabanca", "desc": "Saray ustalarının işlediği isabetli tabanca.",
		"category": "pistol", "era": "ottoman", "model": "pistol", "variant": 2,
		"damage": 70.0, "fire_interval": 0.28, "magazine": 7, "reload_time": 1.3,
		"range": 75.0, "spread_deg": 0.8, "recoil": 0.7, "sound": "pistol_shot",
		"price": 1300, "max_level": 5, "base_upgrade_cost": 220,
	},
}


static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, {})


static func ids_for_era(era_id: String, category: String = "") -> Array:
	var out: Array = []
	for id in WEAPONS.keys():
		if WEAPONS[id].era == era_id and (category == "" or WEAPONS[id].category == category):
			out.append(id)
	out.sort_custom(func(a, b): return int(WEAPONS[a].price) < int(WEAPONS[b].price))
	return out


static func upgrade_cost(id: String, current_level: int) -> int:
	var w := get_weapon(id)
	return int(w.get("base_upgrade_cost", 150)) * current_level


## Seviyeye göre güncellenmiş değerler.
static func stats_for_level(id: String, level: int) -> Dictionary:
	var w := get_weapon(id).duplicate()
	var l: int = max(1, level) - 1
	w.damage = float(w.damage) * (1.0 + 0.18 * l)
	w.reload_time = float(w.reload_time) * pow(0.92, l)
	if not w.get("melee", false):
		w.magazine = int(w.magazine) + int(l / 2)
	else:
		w.fire_interval = float(w.fire_interval) * pow(0.95, l)
	w.level = level
	return w
