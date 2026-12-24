extends Node
## Ayarlar ve küçük oyun durumu (kaydedilir).

const SAVE := "user://ayarlar.cfg"
var settings := {
	"music": 0.7,        # 0..1
	"sfx": 0.9,          # 0..1
	"quality": 2,        # 0 düşük, 1 orta, 2 yüksek
	"real_models": true,
	"lang": "tr",        # tr / en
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
		"day": 1, "gold": 100, "food": 40,
		"army": {"atli": 6, "yaya": 8, "mizrakli": 4, "okcu": 6},
		"hero": {"name": "Alptekin", "level": 1, "xp": 0, "points": 0,
			"guc": 1, "liderlik": 1, "binicilik": 1, "kilic": 1, "ikna": 1, "onur": 10,
			"gear": {"silah": 0, "zirh": 1, "kalkan": 1, "at": 0}},
		"pos": [], "map_ver": 2, "owners": {"Söğüt": "osmanli"}, "osmanli_ai": true, "liege": "", "fiefs": [], "fame": 0, "visited": {}, "rel": {}, "allies": [],
		"tech_seen": [], "prisoners": 0, "parties": [], "quest": {},
		"lords": [], "wars": [], "unrest": {}, "garrison": {}, "merc": {}, "vet": {}, "extra_factions": [], "events_done": [], "rebellions": [],
	}
	# deneme sürümü: her şey açık, altın sınırsız, onur ve beceriler en üstte
	if GameData.TRIAL_ALL_OPEN:
		trial_max()


func trial_max() -> void:
	var h: Dictionary = sefer.hero
	sefer.gold = 9999999
	sefer.fame = maxi(int(sefer.get("fame", 0)), 400)
	for k in ["guc", "liderlik", "binicilik", "kilic", "ikna"]:
		h[k] = 10
	h.onur = 100
	h.chest = GameData.HERO_WEAPONS.keys()
	for slot in GameData.GEAR:
		h.gear[slot] = int(GameData.GEAR[slot].size()) - 1


func load_sefer() -> bool:
	if not FileAccess.file_exists(SEFER):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SEFER))
	if d is Dictionary and d.has("day"):
		sefer = d
		_migrate()
		return true
	return false


## Eski kayıtları yeni düzene çevirir
func _migrate() -> void:
	if not sefer.has("army"):
		sefer.army = {"yaya": int(sefer.get("troops", 12)), "okcu": int(sefer.get("archers", 4)), "atli": 4}
	if not sefer.has("hero"):
		sefer.hero = {"name": "Alptekin", "level": 1, "xp": 0, "points": 0, "guc": 1, "liderlik": 1, "binicilik": 1,
			"gear": {"silah": 0, "zirh": 1, "kalkan": 1, "at": 0}}
	for k in ["rel", "quest"]:
		if not sefer.has(k): sefer[k] = {}
	for k in ["allies", "tech_seen", "parties"]:
		if not sefer.has(k): sefer[k] = []
	if not sefer.has("prisoners"): sefer.prisoners = 0


func save_sefer() -> void:
	var f := FileAccess.open(SEFER, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(sefer))


## Zaman sıkıştırılmış: 1299'dan 1850'ye uzanan hikâye. Bir yıl 8 gün, her mevsim 2 gün.
const DAYS_PER_YEAR := 8

func season_of(day: int) -> int:
	# 0 ilkbahar, 1 yaz, 2 sonbahar, 3 kış
	return ((day - 1) / 2) % 4


func season_name(day: int) -> String:
	return ["İlkbahar", "Yaz", "Sonbahar", "Kış"][season_of(day)]


func year_of(day: int) -> int:
	return mini(1850, 1299 + (day - 1) / DAYS_PER_YEAR)


## Kahramanın savaş gücü: teçhizat + özellikler
func hero_stats() -> Dictionary:
	var h: Dictionary = sefer.hero
	var g: Dictionary = h.gear
	var out := {"dmg": 1.0 + 0.06 * (int(h.guc) - 1) + 0.05 * (int(h.get("kilic", 1)) - 1), "hp": 0.0, "speed": 1.0 + 0.03 * (int(h.binicilik) - 1), "block": 0.02 * (int(h.get("kilic", 1)) - 1)}
	out.dmg *= float(GameData.GEAR.silah[int(g.silah)][3].dmg)
	out.hp += float(GameData.GEAR.zirh[int(g.zirh)][3].hp) + 15.0 * (int(h.guc) - 1)
	out.block += float(GameData.GEAR.kalkan[int(g.kalkan)][3].block)
	out.speed *= float(GameData.GEAR.at[int(g.at)][3].speed)
	out.melee = str(h.get("melee", "kilic"))
	return out


## Ordunun alabileceği en çok asker
func army_cap() -> int:
	if GameData.TRIAL_ALL_OPEN:
		return 500
	return 30 + 8 * (int(sefer.hero.liderlik) - 1) + int(sefer.fame) / 4 + maxi(0, int(sefer.hero.get("onur", 10))) / 2


func current_rank() -> Dictionary:
	return {}
