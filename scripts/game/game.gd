extends Node3D
## Oyun sahnesinin yöneticisi: dünyayı, oyuncuyu, düşmanları, arayüzü ve
## özel saldırıyı kurar; skor, akçe, özel saldırı göstergesi ve oyun sonunu yönetir.

const METER_MAX := 100.0
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"

var era_id := "ottoman"
var era: Dictionary
var player: Player
var world: WorldGenerator
var spawner: EnemySpawner
var hud: HUD
var special: SpecialAttack
var voices: VoiceDirector
var _last_level := 0

var kills := 0
var headshots := 0
var coins_run := 0
var meter := 0.0
var over := false
var _last_dist_coin := 0


func _ready() -> void:
	era_id = GameState.selected_era
	era = EraDatabase.get_era(era_id)
	if era.is_empty() or not era.get("implemented", false):
		era_id = "ottoman"
		era = EraDatabase.get_era(era_id)
	var q := GameState.quality_profile()
	Effects.particle_quality = float(q.particles)
	GameState.apply_settings()

	EnvironmentBuilder.build(self, era)

	player = Player.new()
	player.name = "Player"
	add_child(player)

	world = WorldGenerator.new()
	world.name = "World"
	add_child(world)
	world.setup(player, era)

	spawner = EnemySpawner.new()
	spawner.name = "Enemies"
	add_child(spawner)
	spawner.setup(player, era)
	spawner.enemy_killed.connect(_on_enemy_killed)

	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.steer.connect(func(m: float): player.steer_input += m)
	hud.restart_pressed.connect(_restart)
	hud.menu_pressed.connect(_to_menu)
	hud.pause_toggled.connect(_toggle_pause)
	hud.set_special_name(era.get("special_name", "ÖZEL"))

	player.health_changed.connect(hud.set_health)
	player.damaged.connect(func(_a): hud.show_damage())
	player.ammo_changed.connect(hud.set_ammo)
	player.reload_changed.connect(hud.set_reloading)
	player.weapon_changed.connect(hud.set_weapon)
	player.died.connect(_on_player_died)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--equip="):   # sadece otomatik test için
			for id in a.split("=")[1].split(","):
				if not GameState.owns(id):
					GameState.owned_weapons.append(id)
				GameState.equipped[WeaponDatabase.get_weapon(id).category] = id
	player.setup_weapons(GameState.equipped_list())
	hud.set_health(player.hp, player.MAX_HP)
	for w in player.weapons:
		w.shot_fired.connect(_on_shot)

	special = SpecialAttack.create(era.get("special", ""))
	if special:
		add_child(special)
		special.setup(self, player, spawner)

	voices = VoiceDirector.new()
	voices.name = "Voices"
	add_child(voices)
	voices.setup(player)
	voices.start_battle()
	player.weapon_changed.connect(_on_weapon_changed)

	AudioManager.play_ambience("ambience_battle", -5.0)
	AudioManager.play_music("war_drums", -13.0)

	get_tree().create_timer(0.3).timeout.connect(_prewarm_effects)

	if "--autotest" in OS.get_cmdline_user_args():
		var drv = load("res://tests/test_driver.gd").new()
		add_child(drv)


func _process(delta: float) -> void:
	if over:
		return
	# Gösterge ilerledikçe de yavaşça dolar
	meter = min(METER_MAX, meter + delta * 0.8)
	var dist := int(player.distance)
	if dist - _last_dist_coin >= 25:
		_last_dist_coin = dist
		coins_run += 1
	hud.set_stats(dist, kills, coins_run)
	var lvl := int(spawner.difficulty())
	if lvl > _last_level:
		_last_level = lvl
		hud.show_popup("DÜŞMAN GÜÇLENİYOR!  Seviye %d" % (lvl + 1), Color(1.0, 0.45, 0.35))
	hud.set_meter(meter, meter >= METER_MAX)
	if Input.is_action_just_pressed("special"):
		try_special()


## Patlama/duman/ışık efektlerini oyunun başında uzakta bir kez çalıştırır;
## böylece telefonda ilk top atışında grafik derlemesi yüzünden takılma olmaz.
func _prewarm_effects() -> void:
	var p := player.global_position + Vector3(0, -3.0, -60.0)
	Effects.explosion(self, p, 0.3)
	Effects.blood(self, p, Vector3.UP)
	Effects.metal_sparks(self, p, Vector3.UP)


func try_special() -> bool:
	if special == null or special.active or meter < METER_MAX or over:
		return false
	meter = 0.0
	special.activate()
	voices.on_special()
	return true


func _on_weapon_changed(_n: String) -> void:
	var w := player.get_weapon()
	if w and w.is_melee() and player.distance > 5.0:
		voices.on_sword_drawn()


func _on_shot() -> void:
	pass


func _on_enemy_killed(e: Enemy, headshot: bool) -> void:
	kills += 1
	var gain := int(e.data.get("coins", 5))
	var m := float(e.data.get("meter", 9.0))
	if headshot:
		headshots += 1
		gain += 3
		m *= 1.5
		hud.show_popup("KAFADAN!  +%d akçe" % gain)
	elif e.type_id == "kumandan":
		hud.show_popup("KUMANDAN DÜŞTÜ!  +%d akçe" % gain)
	coins_run += gain
	voices.on_kill()
	if not (special and special.active):
		meter = min(METER_MAX, meter + m)
	hud.hit_marker(true)


func _on_player_died() -> void:
	over = true
	spawner.enabled = false
	Engine.time_scale = 0.35
	get_tree().create_timer(1.0, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	GameState.register_run(int(player.distance), kills, coins_run, era_id)
	get_tree().create_timer(1.8, true, false, true).timeout.connect(func(): hud.show_game_over(GameState.last_run))


func _toggle_pause() -> void:
	if over:
		return
	var p := not get_tree().paused
	get_tree().paused = p
	hud.set_paused(p)


func _restart() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()


func _to_menu() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if not over and player.distance > 5.0:
		# Yarıda bırakılan koşunun kazancı da kaydedilir
		GameState.register_run(int(player.distance), kills, coins_run, era_id)
	AudioManager.stop_loops()
	get_tree().change_scene_to_file(MAIN_MENU)
