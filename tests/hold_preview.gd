extends Node3D
## Kılıç tutuşu yakın plan: yan, arka-üst (oyun kamerası) ve saldırı anı.
var out_dir := "/tmp"
var outfit := "sipahi"
var t := 0.0
var shot := 0
var h: Humanoid
var cam: Camera3D

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out_dir = a.split("=")[1]
		if a.begins_with("--outfit="): outfit = a.split("=")[1]
	EnvironmentBuilder.build(self, EraDatabase.get_era("ottoman"))
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); g.mesh = pm
	g.material_override = Mats.plain(Color(0.3, 0.26, 0.2), 0.9); add_child(g)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	h = Humanoid.new(); add_child(h); h.build(outfit, rng, "saber")
	h.set_run_speed(2.5)
	cam = Camera3D.new(); add_child(cam); cam.fov = 45; cam.make_current()
	_cam(Vector3(1.6, 1.3, -0.2), Vector3(0, 1.05, 0))

func _cam(p: Vector3, look: Vector3) -> void:
	cam.position = p; cam.look_at(look)

func _process(d: float) -> void:
	t += d
	if t > 0.6 and shot == 0: _save(); _cam(Vector3(0.25, 2.1, 2.6), Vector3(0, 1.0, -1.0))
	if t > 0.9 and shot == 1: _save(); h.play_attack()
	if t > 1.15 and shot == 2: _save(); _cam(Vector3(-1.2, 1.4, -1.6), Vector3(0, 1.1, 0))
	if t > 1.5 and shot == 3: _save(); get_tree().quit()

func _save() -> void:
	get_viewport().get_texture().get_image().save_png("%s/hold_%d.png" % [out_dir, shot]); shot += 1
