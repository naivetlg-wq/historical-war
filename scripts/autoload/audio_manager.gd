extends Node
## AudioManager: bütün ses efektlerini çalar.
## Sesler res://assets/audio/<isim>.wav dosyalarından yüklenir.
## Daha kaliteli gerçek kayıtlarla değiştirmek için aynı isimle yeni .wav
## dosyasını assets/audio klasörüne koymak yeterlidir.

const AUDIO_DIR := "res://assets/audio/"
const POOL_2D := 14
const POOL_3D := 12

var _cache: Dictionary = {}
var _players_2d: Array[AudioStreamPlayer] = []
var _players_3d: Array[AudioStreamPlayer3D] = []
var _ambience: AudioStreamPlayer
var _music: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _next_2d := 0
var _next_3d := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players_2d.append(p)
	for i in POOL_3D:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 12.0
		p3.max_distance = 140.0
		p3.attenuation_filter_cutoff_hz = 9000.0
		add_child(p3)
		_players_3d.append(p3)
	_ambience = AudioStreamPlayer.new()
	add_child(_ambience)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)


func get_stream(sound_name: String) -> AudioStream:
	if _cache.has(sound_name):
		return _cache[sound_name]
	var s: AudioStream = null
	for ext in [".wav", ".ogg"]:
		var path: String = AUDIO_DIR + sound_name + ext
		if ResourceLoader.exists(path):
			s = load(path)
			break
	if s == null:
		push_warning("Ses bulunamadı: " + sound_name)
	_cache[sound_name] = s
	return s


## Ses dosyası var mı? (uyarı yazmadan)
func has_sound(sound_name: String) -> bool:
	if _cache.has(sound_name):
		return _cache[sound_name] != null
	return ResourceLoader.exists(AUDIO_DIR + sound_name + ".wav") or ResourceLoader.exists(AUDIO_DIR + sound_name + ".ogg")


## Oyun başında sesleri önceden yükler: ilk atışta/ilk okta diskten okuma
## yüzünden oluşan takılmayı önler.
func preload_sounds(names: Array) -> void:
	for n in names:
		if has_sound(n):
			get_stream(n)


func _sfx_db(volume_db: float) -> float:
	var v: float = clamp(float(GameState.settings.get("sfx_volume", 1.0)), 0.0, 1.0)
	if v <= 0.001:
		return -80.0
	return volume_db + linear_to_db(v)


## 2D (her yerden aynı duyulan) ses çalar.
func play(sound_name: String, volume_db: float = 0.0, pitch_variation: float = 0.05) -> void:
	var s := get_stream(sound_name)
	if s == null:
		return
	var p := _players_2d[_next_2d]
	_next_2d = (_next_2d + 1) % POOL_2D
	p.stream = s
	p.volume_db = _sfx_db(volume_db)
	p.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	p.play()


## 3D konumlu ses çalar (uzaktaki top atışları, düşman sesleri).
func play_at(sound_name: String, pos: Vector3, volume_db: float = 0.0, pitch_variation: float = 0.06) -> void:
	var s := get_stream(sound_name)
	if s == null:
		return
	var p := _players_3d[_next_3d]
	_next_3d = (_next_3d + 1) % POOL_3D
	p.stream = s
	p.global_position = pos
	p.volume_db = _sfx_db(volume_db)
	p.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	p.play()


func _make_loop(s: AudioStream) -> AudioStream:
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	return s


func play_ambience(sound_name: String, volume_db: float = -6.0) -> void:
	var s := get_stream(sound_name)
	if s == null:
		return
	_ambience.stream = _make_loop(s)
	_ambience.volume_db = _sfx_db(volume_db)
	_ambience.play()


func play_music(sound_name: String, volume_db: float = -8.0) -> void:
	var s := get_stream(sound_name)
	if s == null:
		return
	_music.stream = _make_loop(s)
	var mv: float = clamp(float(GameState.settings.get("music_volume", 0.8)), 0.0, 1.0)
	_music.volume_db = -80.0 if mv <= 0.001 else volume_db + linear_to_db(mv)
	_music.play()


func stop_loops() -> void:
	_ambience.stop()
	_music.stop()
	_voice.stop()


## Oyuncu karakterinin nidaları: aynı anda tek ses (üst üste binmez).
func play_voice(sound_name: String, volume_db: float = 0.0, interrupt: bool = false) -> bool:
	if _voice.playing and not interrupt:
		return false
	var s := get_stream(sound_name)
	if s == null:
		return false
	_voice.stream = s
	_voice.volume_db = _sfx_db(volume_db)
	_voice.pitch_scale = randf_range(0.97, 1.03)
	_voice.play()
	return true


func voice_playing() -> bool:
	return _voice.playing
