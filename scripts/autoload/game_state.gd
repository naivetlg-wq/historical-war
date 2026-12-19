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


func current_rank() -> Dictionary:
	return {}
