extends Node3D
## Gerçekçi asker modeli önizlemesi: duruş, koşu, saldırı, ata binmiş.
## godot --path . res://tests/real_preview.tscn -- --out=/klasör --outfit=sipahi

var out_dir := "/tmp"
var outfit := "sipahi"
var t := 0.0
var _shot := 0
var men: Array = []
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.split("=")[1]
		if a.begins_with("--outfit="):
			outfit = a.split("=")[1]
	var era := EraDatabase.get_era("ottoman")
	EnvironmentBuilder.build(self, era)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 4:
		var h := Humanoid.new()
		add_child(h)
		h.build(outfit, rng, "sword")
		h.position = Vector3(-2.4 + i * 1.6, 0, 0)
		h.rotation.y = PI + (i - 1.5) * 0.35
		men.append(h)
	men[1].set_run_speed(5.0)
	men[3].set_run_speed(2.0)
	cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.55, 4.6)
	cam.look_at(Vector3(0, 1.0, 0))
	cam.fov = 50
	cam.make_current()


func _process(delta: float) -> void:
	t += delta
	if t > 0.5 and _shot == 0:
		men[2].play_attack()
	if t > 0.85 and _shot == 0:
		_save()
	if t > 1.3 and _shot == 1:
		men[0].flinch(1.0)
		cam.position = Vector3(1.2, 1.75, -2.2)
		cam.look_at(Vector3(0.4, 1.3, 0))
		_save()
	if t > 1.8 and _shot == 2:
		men[3].die(true, 0.3)
		cam.position = Vector3(0, 2.2, 2.6)
		cam.look_at(Vector3(0, 1.0, 0))
	if t > 2.6 and _shot == 2:
		_save()
		get_tree().quit()


func _save() -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/real_%s_%d.png" % [out_dir, outfit, _shot])
	print("[PREVIEW] ", _shot)
	_shot += 1
