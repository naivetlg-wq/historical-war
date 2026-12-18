extends Node3D
## Saldırı animasyonu kareleri: --outfit= --weapon= --mode=melee|bow
var outfit := "yeniceri"
var wkind := "saber"
var mode := "melee"
var h: Humanoid
var cam: Camera3D
var frames := [0.0, 0.2, 0.38, 0.5, 0.6, 0.8]
var i := -3

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--outfit="): outfit = a.split("=")[1]
		if a.begins_with("--weapon="): wkind = a.split("=")[1]
		if a.begins_with("--mode="): mode = a.split("=")[1]
	EnvironmentBuilder.build(self, EraDatabase.get_era("ottoman"))
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); g.mesh = pm
	g.material_override = Mats.plain(Color(0.3, 0.26, 0.2), 0.9); add_child(g)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	h = Humanoid.new(); add_child(h); h.build(outfit, rng, wkind)
	h.set_run_speed(0.0)
	cam = Camera3D.new(); add_child(cam); cam.fov = 50; cam.make_current()
	cam.position = Vector3(0.5, 1.75, 1.9); cam.look_at(Vector3(0, 1.25, -0.3))
	if OS.get_environment("HW_DIR") != "": h._attack_dir = float(OS.get_environment("HW_DIR"))

func _process(_d: float) -> void:
	i += 1
	if i < 0: return
	var k := i / 2
	if i % 2 == 0:
		if k >= frames.size(): get_tree().quit(); return
		if mode == "melee":
			h._attack_t = frames[k] * Humanoid.ATTACK_TIME
		else:
			h.call("_debug_bow", frames[k])
	else:
		get_viewport().get_texture().get_image().save_png("/tmp/atk_%d.png" % k)
