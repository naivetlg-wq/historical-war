class_name CampaignData
## Kampanya haritaları: her çağın bölge haritası ve savaşların gerçek konumları (boylam, enlem).
## Haritalar Natural Earth (kamu malı) verisinden tools/maps/render_maps.py ile üretildi.

const MAPS := {
	"turk_ancient": {"image": "res://assets/ui/maps/turk_ancient.jpg", "lon0": 54.0000, "lon1": 122.0000, "lat0": 25.9572, "lat1": 55.0428},
	"turk_medieval": {"image": "res://assets/ui/maps/turk_medieval.jpg", "lon0": 23.5000, "lon1": 67.5000, "lat0": 28.8152, "lat1": 48.1848},
	"ottoman": {"image": "res://assets/ui/maps/ottoman.jpg", "lon0": 11.0000, "lon1": 51.0000, "lat0": 33.6396, "lat1": 50.3604},
	"fr_ancient": {"image": "res://assets/ui/maps/fr_ancient.jpg", "lon0": -6.5000, "lon1": 12.5000, "lat0": 42.9284, "lat1": 50.2716},
	"fr_medieval": {"image": "res://assets/ui/maps/fr_medieval.jpg", "lon0": -6.5000, "lon1": 12.5000, "lat0": 43.3556, "lat1": 50.6444},
	"fr_modern": {"image": "res://assets/ui/maps/fr_modern.jpg", "lon0": -6.5000, "lon1": 20.5000, "lat0": 43.4682, "lat1": 53.5318},
}

const COORDS := {
	"baideng": Vector2(113.30, 40.10),
	"herat": Vector2(62.20, 34.35),
	"talas": Vector2(72.20, 42.50),
	"dandanakan": Vector2(61.90, 37.40),
	"malazgirt": Vector2(42.50, 39.15),
	"miryokefalon": Vector2(31.00, 38.10),
	"mohac": Vector2(18.68, 45.99),
	"nigbolu": Vector2(24.90, 43.70),
	"caldiran": Vector2(44.00, 39.13),
	"gergovia": Vector2(3.12, 45.71),
	"alesia_g": Vector2(4.50, 47.54),
	"poitiers": Vector2(0.40, 46.70),
	"bouvines": Vector2(3.18, 50.58),
	"orleans": Vector2(1.90, 47.90),
	"rocroi": Vector2(4.52, 49.93),
	"fontenoy": Vector2(3.48, 50.57),
	"austerlitz": Vector2(16.76, 49.13),
}


static func has_map(era_id: String) -> bool:
	return MAPS.has(era_id)


## Haritadaki konum: 0..1 aralığında (sol üst 0,0)
static func uv(era_id: String, chapter_id: String) -> Vector2:
	var m: Dictionary = MAPS[era_id]
	var c: Vector2 = COORDS.get(chapter_id, Vector2((m.lon0 + m.lon1) * 0.5, (m.lat0 + m.lat1) * 0.5))
	return Vector2((c.x - m.lon0) / (m.lon1 - m.lon0), (m.lat1 - c.y) / (m.lat1 - m.lat0))
