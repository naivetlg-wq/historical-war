class_name RankDatabase
extends RefCounted
## Osmanlı askerî rütbeleri. Oyuncu Sipahi olarak başlar, akçeyle yükselir.
## Her rütbe: can, hasar çarpanı, kıyafet (dışarıdan görünüm + ekrandaki kol rengi).

const RANKS := [
	{
		"id": "sipahi", "name": "Sipahi Neferi", "price": 0,
		"hp": 100.0, "dmg": 1.0, "outfit": "sipahi",
		"desc": "Tımarlı sipahi. Kırmızı kaftan, sivri çiçak miğfer.",
		"sleeve": Color(0.5, 0.11, 0.08), "cuff": Color(0.35, 0.33, 0.32),
	},
	{
		"id": "yeniceri", "name": "Yeniçeri", "price": 800,
		"hp": 130.0, "dmg": 1.1, "outfit": "yeniceri",
		"desc": "Kapıkulu piyadesi. Lacivert dolama, beyaz börk, kaşıklık.",
		"sleeve": Color(0.12, 0.15, 0.3), "cuff": Color(0.55, 0.09, 0.07),
	},
	{
		"id": "corbaci", "name": "Yeniçeri Çorbacısı", "price": 2200,
		"hp": 165.0, "dmg": 1.22, "outfit": "corbaci",
		"desc": "Orta komutanı. Yeşil dolama, sorguçlu börk.",
		"sleeve": Color(0.14, 0.28, 0.16), "cuff": Color(0.75, 0.58, 0.25),
	},
	{
		"id": "aga", "name": "Yeniçeri Ağası", "price": 4500,
		"hp": 200.0, "dmg": 1.35, "outfit": "aga",
		"desc": "Ocağın komutanı. Sırmalı kırmızı kaftan, büyük kavuk.",
		"sleeve": Color(0.55, 0.06, 0.08), "cuff": Color(0.85, 0.68, 0.3),
	},
]


static func get_rank(i: int) -> Dictionary:
	return RANKS[clampi(i, 0, RANKS.size() - 1)]
