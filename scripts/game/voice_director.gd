class_name VoiceDirector
extends Node
## Oyuncunun askerlerinin seslendirmesi (düşmanlar konuşmaz).
## Osmanlı: eski sürümün nidaları ("Bismillah! Ya Allah! Hücum!", "Allah Allah!" ...).
## Diğer medeniyetler kendi dillerinde konuşur. Dosya adları:
##   v_<ses_seti>_start, v_<ses_seti>_run1..run8, v_<ses_seti>_kill,
##   v_<ses_seti>_<taktik sesi> (hilal, atli, baskin, ricat, ok, kalkan, salvo, topcu, piyade, yeniceri)
##   v_<ses_seti>_crowd (ordunun toplu narası)
## Ses setleri: ottoman, turk_old, arab, french, english, latin, italian, german.
## Bir ses dosyası yoksa o satır sessizce atlanır.

const OTTOMAN_RUN := ["voice_ya_allah", "voice_hucum", "voice_vur_ha", "voice_saldirin", "voice_gaza",
	"voice_yuru", "voice_geri_yok", "voice_fetih", "voice_gaziler", "voice_sancak"]

var player: Player
var voice_set := "ottoman"
var _run_lines: Array = []
var _timer := 9.0
var _crowd_timer := 14.0
var _recent: Array = []
var _kill_count := 0


func setup(p: Player, set_name: String = "ottoman") -> void:
	player = p
	voice_set = set_name
	if voice_set == "ottoman":
		_run_lines = OTTOMAN_RUN.duplicate()
		for i in range(1, 9):
			var n := "v_ottoman_run%d" % i
			if AudioManager.has_sound(n):
				_run_lines.append(n)
	else:
		for i in range(1, 9):
			var n2 := "v_%s_run%d" % [voice_set, i]
			if AudioManager.has_sound(n2):
				_run_lines.append(n2)
	AudioManager.preload_sounds(_run_lines)


func _line(key: String) -> String:
	if voice_set == "ottoman":
		var legacy := {"start": "voice_start", "topcu": "voice_topcular", "kill": "voice_bir_daha", "kilic": "voice_kilic"}
		var n := "v_ottoman_" + key
		if AudioManager.has_sound(n):
			return n
		return legacy.get(key, "")
	return "v_%s_%s" % [voice_set, key]


func _say(key: String, vol: float = 0.0, interrupt: bool = false) -> void:
	var n := _line(key)
	if n != "" and AudioManager.has_sound(n):
		AudioManager.play_voice(n, vol, interrupt)


func _crowd(vol: float) -> void:
	if voice_set == "ottoman":
		AudioManager.play("crowd_allah_allah" if randf() < 0.6 else "crowd_hucum", vol, 0.04)
	elif AudioManager.has_sound("v_%s_crowd" % voice_set):
		AudioManager.play("v_%s_crowd" % voice_set, vol, 0.04)
	else:
		AudioManager.play("crowd_charge", vol - 2.0, 0.04)


func start_battle() -> void:
	get_tree().create_timer(0.4).timeout.connect(func(): _crowd(-5.0))
	get_tree().create_timer(0.9).timeout.connect(func(): _say("start", 1.0, true))
	if voice_set == "ottoman":
		get_tree().create_timer(4.2).timeout.connect(func(): AudioManager.play("crowd_hucum", -4.0, 0.0))


func on_kill() -> void:
	_kill_count += 1
	if _kill_count % 4 == 0 and randf() < 0.5:
		_say("kill", -1.0)


## Taktik kullanılınca komutanın emri (ör. "Hilal düzenine geçin!", "Topçular, ateş!").
func on_tactic(voice_key: String) -> void:
	if voice_key == "":
		voice_key = "topcu"
	_say(voice_key, 2.0, true)
	get_tree().create_timer(1.2).timeout.connect(func(): _crowd(-6.0))


## Eski sürümle uyum
func on_special() -> void:
	on_tactic("topcu")


func on_sword_drawn() -> void:
	if randf() < 0.6:
		_say("kilic", -1.0)


func _process(delta: float) -> void:
	if player == null or not player.alive:
		return
	_timer -= delta
	if _timer <= 0.0 and _run_lines.size() > 0:
		_timer = randf_range(7.0, 13.0)
		var choices := _run_lines.filter(func(n): return not (n in _recent))
		if choices.is_empty():
			choices = _run_lines
		var line: String = choices[randi() % choices.size()]
		if AudioManager.play_voice(line, 0.0):
			_recent.append(line)
			if _recent.size() > 4:
				_recent.pop_front()
	_crowd_timer -= delta
	if _crowd_timer <= 0.0:
		_crowd_timer = randf_range(18.0, 30.0)
		_crowd(-12.0)
