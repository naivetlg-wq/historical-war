class_name VoiceDirector
extends Node
## Osmanlı savaş nidaları: savaş başlarken "Bismillah! Ya Allah! Hücum!",
## koşarken ara ara savaş sözleri, ordunun "Allah Allah!" naraları,
## top atışında "Topçular, ateş!".

const RUN_LINES := ["voice_ya_allah", "voice_hucum", "voice_vur_ha", "voice_saldirin", "voice_gaza",
	"voice_yuru", "voice_geri_yok", "voice_fetih", "voice_gaziler", "voice_sancak"]

var player: Player
var _timer := 9.0
var _crowd_timer := 14.0
var _recent: Array = []
var _kill_count := 0


func setup(p: Player) -> void:
	player = p


func start_battle() -> void:
	get_tree().create_timer(0.4).timeout.connect(func(): AudioManager.play("crowd_allah_allah", -5.0, 0.0))
	get_tree().create_timer(0.9).timeout.connect(func(): AudioManager.play_voice("voice_start", 1.0, true))
	get_tree().create_timer(4.2).timeout.connect(func(): AudioManager.play("crowd_hucum", -4.0, 0.0))


func on_kill() -> void:
	_kill_count += 1
	if _kill_count % 4 == 0 and randf() < 0.5:
		AudioManager.play_voice("voice_bir_daha", -1.0)


func on_special() -> void:
	AudioManager.play_voice("voice_topcular", 2.0, true)


func on_sword_drawn() -> void:
	if randf() < 0.6:
		AudioManager.play_voice("voice_kilic", -1.0)


func _process(delta: float) -> void:
	if player == null or not player.alive:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = randf_range(7.0, 13.0)
		var choices := RUN_LINES.filter(func(n): return not (n in _recent))
		var line: String = choices[randi() % choices.size()]
		if AudioManager.play_voice(line, 0.0):
			_recent.append(line)
			if _recent.size() > 4:
				_recent.pop_front()
	_crowd_timer -= delta
	if _crowd_timer <= 0.0:
		_crowd_timer = randf_range(18.0, 30.0)
		AudioManager.play("crowd_allah_allah" if randf() < 0.6 else "crowd_hucum", -12.0, 0.04)
