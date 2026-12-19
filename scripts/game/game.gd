extends Node3D
## Oyun sahnesinin yöneticisi: dünyayı, oyuncuyu, düşmanları, arayüzü ve
## özel taktikleri kurar; skor, akçe, taktik göstergesi, bölüm hedefi (zafer)
## ve oyun sonunu yönetir.

const METER_MAX := 100.0
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const PRELOAD_SOUNDS := ["musket_shot", "matchlock_shot", "flintlock_shot", "rifle_shot", "pistol_shot2", "pistol_shot", "bow_shot", "crossbow_shot", "crossbow_reload", "javelin_throw",
	"bow_draw", "reload", "ramrod", "dry_fire", "sword_swing", "sword_hit", "sword_draw", "weapon_switch", "hit_flesh",
	"hit_armor", "enemy_fall", "player_hurt", "explosion", "cannon_fire", "shell_whistle", "footstep_1", "footstep_2",
	"footstep_3", "hoof_1", "hoof_2", "hoof_3", "arrow_volley", "arrow_impact", "musket_volley", "war_horn",
	"trumpet_charge", "drum_roll", "crowd_charge", "cavalry_charge", "shield_wall", "shield_hit", "trebuchet",
	"stone_whoosh", "stone_impact", "special_ready", "ui_click"]

var era_id := "ottoman"
var era: Dictionary
var chapter: Dictionary
var player: Player
var world: WorldGenerator
var spawner: EnemySpawner
var hud: HUD
var special: SpecialAttack
var voices: VoiceDirector
var _last_level := 0
var tactics: Array = []          # açık taktiklerin kimlikleri
var tactic_index := 0
var _victory := false

var kills := 0
var headshots := 0
var coins_run := 0
var meter := 0.0
var over := false
var _last_dist_coin := 0


func _ready() -> void:
	# Sadece otomatik test: dönem / bölüm / deneme modu / kamera komut satırından
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--era="):
			GameState.selected_era = a.split("=")[1]
		elif a.begins_with("--chapter="):
			GameState.selected_chapter[GameState.selected_era] = a.split("=")[1]
		elif a == "--nohud":
			set_meta("nohud", true)
		elif a == "--trial":
			GameState.trial_mode = true
		elif a.begins_with("--camera="):
			GameState.settings["camera_mode"] = 1 if a.split("=")[1] == "fp" else 0
			GameState.settings["camera_v3"] = true
		elif a.begins_with("--unit="):
			GameState.trial_unit[GameState.selected_era] = int(a.split("=")[1])
	era_id = GameState.selected_era
	var base := EraDatabase.get_era(era_id)
	if base.is_empty() or not base.get("implemented", false) or not EraDatabase.is_unlocked(era_id):
		era_id = "ottoman"
	GameState.selected_era = era_id
	chapter = EraDatabase.get_chapter(era_id, GameState.chapter_id(era_id))
	era = EraDatabase.environment_for(era_id, chapter)
	era["enemy_types"] = EraDatabase.enemy_types_for(str(chapter.get("enemy", "landsknecht")))
	var q := GameState.quality_profile()
	Effects.particle_quality = float(q.particles)
	GameState.apply_settings()
	AudioManager.preload_sounds(PRELOAD_SOUNDS)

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
	if has_meta("nohud"):
		hud.visible = false
	hud.steer.connect(func(m: float): player.steer_input += m)
	hud.restart_pressed.connect(_restart)
	hud.menu_pressed.connect(_to_menu)
	hud.pause_toggled.connect(_toggle_pause)
	hud.tactic_switch.connect(_next_tactic)
	hud.camera_toggle.connect(_toggle_camera)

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
				GameState._equip_dict(str(WeaponDatabase.get_weapon(id).era))[WeaponDatabase.get_weapon(id).category] = id
	player.setup_weapons(GameState.equipped_list(era_id))
	hud.set_health(player.hp, player.MAX_HP)
	for w in player.weapons:
		w.shot_fired.connect(_on_shot)

	# Taktikler: normal oyunda rütbe yükseldikçe açılır, deneme modunda hepsi açık
	var all_t: Array = era.get("tactics", [era.get("special", "")])
	for i in all_t.size():
		if EraDatabase.tactic_unlocked(era_id, i):
			tactics.append(all_t[i])
	if tactics.is_empty() and all_t.size() > 0:
		tactics.append(all_t[0])
	tactic_index = clampi(int(GameState.selected_tactic.get(era_id, 0)), 0, max(0, tactics.size() - 1))
	_make_special()
	hud.set_tactic_count(tactics.size())

	voices = VoiceDirector.new()
	voices.name = "Voices"
	add_child(voices)
	voices.setup(player, str(era.get("voice", "ottoman")))
	voices.start_battle()
	player.weapon_changed.connect(_on_weapon_changed)

	AudioManager.play_ambience("ambience_battle", -5.0)
	var music := str(era.get("music", "war_drums"))
	# aynı döneme ait birden çok parça varsa (music_x, music_x_2, music_x_3...) rastgele biri çalar
	var pool: Array = [music]
	for k in range(2, 6):
		if AudioManager.has_sound("%s_%d" % [music, k]):
			pool.append("%s_%d" % [music, k])
	music = pool[randi() % pool.size()]
	if not AudioManager.has_sound(music):
		music = "war_drums"
	AudioManager.play_music(music, -13.0 if music == "war_drums" else -9.0)

	if bool(era.get("biome_data", {}).get("snow", false)):
		_add_snowfall()

	var title := tr("%s – %s (%s)") % [tr(era.get("name", "")), tr(chapter.get("name", "")), tr(chapter.get("year", ""))]
	if GameState.trial_mode:
		title += tr("  •  DENEME MODU")
	get_tree().create_timer(0.6).timeout.connect(func(): hud.show_popup(title, Color(0.95, 0.85, 0.6)))
	get_tree().create_timer(0.3).timeout.connect(_prewarm_effects)

	if "--autotest" in OS.get_cmdline_user_args():
		var drv = load("res://tests/test_driver.gd").new()
		add_child(drv)


func _make_special() -> void:
	if special and is_instance_valid(special):
		if special.active:
			return
		special.queue_free()
	special = null
	if tactics.is_empty():
		return
	var tid: String = tactics[tactic_index]
	if era_id == "ottoman" and tid == "sahi_top":
		special = SpecialAttack.create("ottoman_cannon")
		if special:
			special.tactic = EraDatabase.get_tactic("sahi_top")
			special.tactic_id = "sahi_top"
	else:
		special = SpecialAttack.create(tid)
	if special:
		add_child(special)
		special.setup(self, player, spawner)
	hud.set_special_name(tr(str(EraDatabase.get_tactic(tid).get("name", era.get("special_name", "ÖZEL")))))


func _next_tactic() -> void:
	if tactics.size() < 2 or (special and special.active):
		return
	tactic_index = (tactic_index + 1) % tactics.size()
	GameState.selected_tactic[era_id] = tactic_index
	_make_special()
	AudioManager.play("ui_click")
	hud.show_popup(str(tr(EraDatabase.get_tactic(tactics[tactic_index]).get("name", ""))), Color(0.95, 0.78, 0.4))


func _toggle_camera() -> void:
	pass   # arka kamera kaldırıldı: oyun yalnızca birinci şahıs


func popup(text: String, color: Color = Color(0.95, 0.78, 0.4)) -> void:
	hud.show_popup(text, color)


func _process(delta: float) -> void:
	if over:
		return
	# Gösterge ilerledikçe de yavaşça dolar (deneme modunda hızlı dolar)
	meter = min(METER_MAX, meter + delta * (25.0 if GameState.trial_mode else 0.8))
	var dist := int(player.distance)
	if dist - _last_dist_coin >= 25:
		_last_dist_coin = dist
		coins_run += 1
	hud.set_stats(dist, kills, coins_run)
	var lvl := int(spawner.difficulty())
	if lvl > _last_level:
		_last_level = lvl
		hud.show_popup(tr("DÜŞMAN GÜÇLENİYOR!  Seviye %d") % (lvl + 1), Color(1.0, 0.45, 0.35))
	hud.set_meter(meter, meter >= METER_MAX)
	if Input.is_action_just_pressed("tactic"):
		_next_tactic()
	if Input.is_action_just_pressed("special"):
		try_special()
	# Bölüm hedefi: zafer
	var goal := int(chapter.get("goal", 0))
	if not _victory and goal > 0 and dist >= goal:
		_victory = true
		var first := GameState.complete_chapter(era_id, str(chapter.get("id", "")))
		var bonus := goal / 4
		coins_run += bonus
		hud.show_victory(str(tr(chapter.get("name", ""))), bonus, first)
		AudioManager.play("crowd_charge", -2.0, 0.0)
		voices.on_tactic("kill")


## Patlama/duman/ışık efektlerini ve dost asker modellerini oyunun başında bir
## kez hazırlar; böylece telefonda ilk taktikte takılma olmaz.
func _prewarm_effects() -> void:
	var p := player.global_position + Vector3(0, -3.0, -60.0)
	Effects.explosion(self, p, 0.3)
	Effects.blood(self, p, Vector3.UP)
	Effects.metal_sparks(self, p, Vector3.UP)
	Effects.muzzle_smoke(self, p, Vector3.UP, true)
	Effects.dust(self, p, Vector3.UP)
	Effects.tracer(self, p, p + Vector3(0, 0, -2))
	for k in ["arrow", "bolt", "javelin", "axe", "stone"]:
		Projectiles.fly(self, k, p, p + Vector3(0, 0, -1), 0.05, false)
	AllyFactory.prewarm(self, era_id)


func try_special() -> bool:
	if special == null or special.active or meter < METER_MAX or over:
		return false
	meter = 0.0
	special.activate()
	voices.on_tactic(str(special.tactic.get("voice", "topcu")))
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
		hud.show_popup(tr("KAFADAN!  +%d akçe") % gain)
	elif e.type_id == "kumandan" or e.type_id.ends_with("/officer"):
		hud.show_popup(tr("KUMANDAN DÜŞTÜ!  +%d akçe") % gain)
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


## Karlı haritalarda kar yağışı.
func _add_snowfall() -> void:
	var p := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	qm.material = Effects.particle_material("default")
	p.mesh = qm
	p.amount = int(220 * float(GameState.quality_profile().particles))
	p.lifetime = 4.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(16, 1, 24)
	p.position = Vector3(0, 9.0, -18)
	p.direction = Vector3(0.2, -1, 0)
	p.spread = 15.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0.3, -0.6, 0)
	p.color_ramp = Effects._gradient([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)], [0.0, 0.15, 1.0])
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.add_child(p)
