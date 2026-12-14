extends Node
## EraDatabase: tarihî dönemlerin tanımları.
## Her dönem: ad, ortam renkleri, düşman türleri, özel saldırı ve kilit şartı.
## "implemented": false olan dönemler menüde "Yakında" olarak görünür;
## çalışmayan bir dönem oynanabilir gibi gösterilmez.

const ERAS := {
	"ottoman": {
		"name": "Osmanlı İmparatorluğu",
		"subtitle": "Yeniçeri Ocağı – 16. yüzyıl meydan muharebesi",
		"implemented": true,
		"unlock_distance": 0,
		"player_side": "Yeniçeri",
		"enemy_faction": "Avrupa paralı askerleri (Landsknecht tarzı)",
		"special": "ottoman_cannon",
		"special_name": "TOP ATIŞI",
		"weapons": ["yeniceri_kilici", "yeniceri_tufegi", "yeniceri_tabancasi"],
		# Ortam / ışık
		"sun_color": Color(1.0, 0.66, 0.42),
		"sun_energy": 1.35,
		"sun_angle": Vector3(-16.0, -58.0, 0.0),
		"sky_top": Color(0.22, 0.25, 0.32),
		"sky_horizon": Color(0.74, 0.53, 0.4),
		"ground_horizon": Color(0.32, 0.27, 0.22),
		"fog_color": Color(0.5, 0.45, 0.42),
		"fog_density": 0.013,
		"grass_color": Color(0.27, 0.31, 0.15),
		"dirt_color": Color(0.29, 0.23, 0.17),
		"tree_color": Color(0.22, 0.27, 0.13),
		"enemy_types": ["piyade", "hafif", "dayanikli", "zirhli", "kumandan"],
	},
	"rome": {
		"name": "Roma İmparatorluğu",
		"subtitle": "Lejyonlar – kalkan duvarı ve mızraklar",
		"implemented": false,
		"unlock_distance": 1500,
		"special": "roman_phalanx",
		"special_name": "FALANKS HÜCUMU",
	},
	"egypt": {
		"name": "Eski Mısır",
		"subtitle": "Firavun ordusu – çöl ve piramitler",
		"implemented": false,
		"unlock_distance": 3000,
		"special": "egypt_chariots",
		"special_name": "SAVAŞ ARABALARI",
	},
	"turkic": {
		"name": "Orta Asya Türkleri",
		"subtitle": "Atlı okçular – bozkır",
		"implemented": false,
		"unlock_distance": 4500,
		"special": "turkic_arrow_rain",
		"special_name": "OK YAĞMURU (Hilal taktiği)",
	},
	"arab": {
		"name": "Arap Orduları",
		"subtitle": "Çöl süvarileri – tarihî şehirler",
		"implemented": false,
		"unlock_distance": 6000,
		"special": "arab_cavalry",
		"special_name": "SÜVARİ HÜCUMU",
	},
	"world_wars": {
		"name": "I. ve II. Dünya Savaşı",
		"subtitle": "Siperler, makineli tüfekler, topçu",
		"implemented": false,
		"unlock_distance": 8000,
		"special": "ww_artillery",
		"special_name": "TOPÇU BARAJI",
	},
}

const ERA_ORDER := ["ottoman", "rome", "egypt", "turkic", "arab", "world_wars"]

## Düşman türleri. hp = can, speed = koşu hızı (m/sn), armor = gövde hasar azaltma,
## meter = özel saldırı göstergesine katkı, coins = verdiği para.
const ENEMY_TYPES := {
	"piyade": {"name": "Piyade", "hp": 70.0, "speed": 4.2, "armor": 0.0,
		"meter": 9.0, "coins": 5, "weight": 10.0, "min_level": 0, "outfit": "landsknecht"},
	"hafif": {"name": "Hafif Asker", "hp": 45.0, "speed": 6.6, "armor": 0.0,
		"meter": 8.0, "coins": 6, "weight": 5.0, "min_level": 0, "outfit": "light"},
	"dayanikli": {"name": "Kıdemli Asker", "hp": 130.0, "speed": 3.8, "armor": 0.1,
		"meter": 12.0, "coins": 9, "weight": 4.0, "min_level": 1, "outfit": "veteran"},
	"zirhli": {"name": "Ağır Zırhlı", "hp": 200.0, "speed": 2.9, "armor": 0.45,
		"meter": 16.0, "coins": 14, "weight": 3.0, "min_level": 2, "outfit": "armored"},
	"kumandan": {"name": "Kumandan", "hp": 160.0, "speed": 4.6, "armor": 0.25,
		"meter": 30.0, "coins": 30, "weight": 1.0, "min_level": 3, "outfit": "officer"},
}


func get_era(id: String) -> Dictionary:
	return ERAS.get(id, {})


func is_unlocked(id: String) -> bool:
	var era := get_era(id)
	if era.is_empty():
		return false
	return GameState.best_distance >= int(era.get("unlock_distance", 0)) or id in GameState.unlocked_eras


func get_enemy_type(id: String) -> Dictionary:
	return ENEMY_TYPES.get(id, ENEMY_TYPES["piyade"])
