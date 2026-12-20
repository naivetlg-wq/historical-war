extends Node
## Sesler: rüzgâr ve dalga döngüleri, hıza göre tırıs/dörtnala, kişneme, martılar, müzik.

var _music: AudioStreamPlayer
var _music_name := ""
var _wind: AudioStreamPlayer
var _waves: AudioStreamPlayer
var _trot: AudioStreamPlayer
var _gallop: AudioStreamPlayer
var _world: World
var _gull_t := 6.0
var _snort_t := 9.0
var _cache := {}
## Savaşta tabiat seslerini biraz öne çıkarır (dB)
var nature_boost := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = _player("", "Music")
	_wind = _player("wind", "SFX", true)
	_waves = _player("waves", "SFX", true)
	_trot = _player("trot", "SFX", true)
	_gallop = _player("gallop", "SFX", true)


func _stream(n: String, looped := false) -> AudioStream:
	var key := n + ("|L" if looped else "")
	if _cache.has(key):
		return _cache[key]
	var p := "res://assets/audio/%s.ogg" % n
	if not ResourceLoader.exists(p):
		p = "res://assets/audio/%s.wav" % n
		if not ResourceLoader.exists(p):
			push_warning("ses yok: " + n)
			return null
	var s: AudioStream = load(p)
	if looped and s is AudioStreamOggVorbis:
		s = s.duplicate()
		s.loop = true
	_cache[key] = s
	return s


func _player(n: String, bus: String, looped := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	if n != "":
		p.stream = _stream(n, looped)
	p.volume_db = -80.0
	add_child(p)
	return p


func play(n: String, db := 0.0, pitch := 1.0) -> void:
	var s := _stream(n)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "SFX"
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func click() -> void:
	play("click", -4.0, randf_range(0.95, 1.05))


func neigh() -> void:
	play("neigh" if randf() < 0.6 else "neigh2", -3.0, randf_range(0.95, 1.05))


func hoof(_speed: float) -> void:
	pass   # nal sesi döngülerle veriliyor


func music(n: String) -> void:
	if n == _music_name:
		return
	_music_name = n
	var s := _stream("music_" + n, true)
	if s == null:
		return
	var tw := create_tween()
	if _music.playing:
		tw.tween_property(_music, "volume_db", -40.0, 0.8)
	tw.tween_callback(func():
		_music.stream = s
		_music.volume_db = -40.0
		_music.play())
	tw.tween_property(_music, "volume_db", -6.0 if n == "menu" else -11.0, 2.0)


func start_world(w: World, _r: Node3D) -> void:
	_world = w
	for p in [_wind, _waves, _trot, _gallop]:
		if not p.playing:
			p.play()


func stop_world() -> void:
	_world = null
	nature_boost = 0.0
	for p in [_wind, _waves, _trot, _gallop]:
		p.volume_db = -80.0


func update_world(r: Rider) -> void:
	if _world == null or r == null:
		return
	var d := _world.coast_dist(r.position.x, r.position.z)
	var near_sea: float = clamp(1.0 - (d - 5.0) / 120.0, 0.0, 1.0)
	_wind.volume_db = lerp(_wind.volume_db, lerp(-8.0, -13.0, near_sea) + nature_boost, 0.05)
	_waves.volume_db = lerp(_waves.volume_db, lerp(-40.0, -4.0, near_sea * near_sea) + nature_boost * 1.5, 0.05)
	var s: float = r.speed
	var trot_a: float = clamp(s / 3.0, 0.0, 1.0) * (1.0 - clamp((s - 5.0) / 3.0, 0.0, 1.0))
	var gal_a: float = clamp((s - 5.0) / 3.0, 0.0, 1.0)
	_trot.volume_db = lerp(_trot.volume_db, linear_to_db(max(trot_a, 0.0001)) - 2.0, 0.2)
	_trot.pitch_scale = clamp(0.8 + s * 0.06, 0.8, 1.15)
	_gallop.volume_db = lerp(_gallop.volume_db, linear_to_db(max(gal_a, 0.0001)) - 1.0, 0.2)
	_gallop.pitch_scale = clamp(0.85 + (s - 5.0) * 0.03, 0.85, 1.12)


func _process(delta: float) -> void:
	if _world == null:
		return
	_gull_t -= delta
	if _gull_t <= 0.0:
		_gull_t = randf_range(9.0, 20.0)
		var dv: float = _waves.volume_db
		if dv > -24.0:
			play("gulls2" if randf() < 0.5 else "gulls", randf_range(-12.0, -6.0), randf_range(0.95, 1.05))
	_snort_t -= delta
	if _snort_t <= 0.0:
		_snort_t = randf_range(14.0, 30.0)
		if randf() < 0.5:
			play("snort", -8.0, randf_range(0.95, 1.05))
		else:
			play("neigh2", -10.0, randf_range(0.95, 1.05))
