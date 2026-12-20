extends Node
## Ayarlar ve küçük oyun durumu (kaydedilir).

const SAVE := "user://ayarlar.cfg"
var settings := {
	"music": 0.7,        # 0..1
	"sfx": 0.9,          # 0..1
	"quality": 2,        # 0 düşük, 1 orta, 2 yüksek
	"real_models": true,
}
## Karakter kodu (HISTORICAL WAR'dan) bunları sorar
var selected_era := "turk_medieval"


func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE) == OK:
		for k in settings.keys():
			settings[k] = c.get_value("ayar", k, settings[k])
	apply_audio()
	# Modeller dünya kurulmadan önce yüklenir (aksi halde yükleyici kilitlenebiliyor)
	Horse._real_tried = true
	Horse._real_scene = load(Horse.REAL_PATH)


func save() -> void:
	var c := ConfigFile.new()
	for k in settings.keys():
		c.set_value("ayar", k, settings[k])
	c.save(SAVE)
	apply_audio()


func apply_audio() -> void:
	for pair in [["Music", "music"], ["SFX", "sfx"]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i < 0:
			AudioServer.add_bus()
			i = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, pair[0])
			AudioServer.set_bus_send(i, "Master")
		var v: float = settings[pair[1]]
		AudioServer.set_bus_volume_db(i, linear_to_db(max(v, 0.0001)))


# ------------------------------------------------------------------ sefer (büyük harita) durumu
const SEFER := "user://sefer.json"
var sefer := {}            # boşsa yeni oyun
var pending_battle := {}   # haritadan savaşa giderken
var battle_result := {}    # savaştan haritaya dönerken


func new_sefer() -> void:
	sefer = {
		"day": 1, "gold": 120, "troops": 18, "archers": 6, "food": 40,
		"pos": [], "owners": {}, "fame": 0, "visited": {},
	}


func load_sefer() -> bool:
	if not FileAccess.file_exists(SEFER):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SEFER))
	if d is Dictionary and d.has("day"):
		sefer = d
		return true
	return false


func save_sefer() -> void:
	var f := FileAccess.open(SEFER, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(sefer))


func season_of(day: int) -> int:
	# 0 ilkbahar, 1 yaz, 2 sonbahar, 3 kış (her mevsim 30 gün, oyun ilkbaharda başlar)
	return ((day - 1) / 30) % 4


func season_name(day: int) -> String:
	return ["İlkbahar", "Yaz", "Sonbahar", "Kış"][season_of(day)]


func year_of(day: int) -> int:
	return 1299 + (day - 1) / 120


func current_rank() -> Dictionary:
	return {}
