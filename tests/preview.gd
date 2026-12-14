extends Node3D
## Geliştirme önizlemesi: her düşman türünü kameranın önüne dizer, ekran
## görüntüsü alır ve çıkar. Kullanım:
## godot --path . res://tests/preview.tscn -- --out=/klasör

var out_dir := "/tmp"
var t := 0.0
var _shot := 0
var player: Player
var enemies: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.split("=")[1]
	var era := EraDatabase.get_era("ottoman")
	EnvironmentBuilder.build(self, era)
	player = Player.new()
	add_child(player)
	player.set_process(false)
	var world := WorldGenerator.new()
	add_child(world)
	world.setup(player, era)
	world.set_process(false)
	var wid := "yeniceri_tufegi"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weapon="):
			wid = a.split("=")[1]
	player.setup_weapons([wid])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var types := ["piyade", "hafif", "dayanikli", "zirhli", "kumandan", "piyade"]
	for i in types.size():
		var e := Enemy.new()
		add_child(e)
		e.position = Vector3(-3.6 + i * 1.45, 0, -5.5 - (i % 2) * 1.2)
		e.setup(types[i], player, rng, 0.0)
		e.set_physics_process(false)
		e.rotation.y = PI + (i - 2.5) * 0.12
		e.humanoid.set_run_speed(4.5 if i % 2 == 0 else 0.0)
		enemies.append(e)


func _process(delta: float) -> void:
	t += delta
	if t > 1.2 and _shot == 0:
		_save()
		# İkinci görüntü: yakın plan, saldırı ve vurulma
		for i in enemies.size():
			enemies[i].position.z += 2.6
		enemies[1].humanoid.play_attack()
		enemies[3].humanoid.flinch(1.0)
		player.get_weapon().try_fire()
	if t > 1.6 and _shot == 1:
		_save()
	if t > 2.4 and _shot == 2:
		_save()
		get_tree().quit()


func _save() -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/preview_%s_%d.png" % [out_dir, player.get_weapon().weapon_id, _shot])
	print("[PREVIEW] ", _shot)
	_shot += 1
