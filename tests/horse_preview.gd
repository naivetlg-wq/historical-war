extends Node3D
var cam: Camera3D
var n := 0
var horses: Array = []
func _ready() -> void:
	EnvironmentBuilder.build(self, EraDatabase.get_era("turk_medieval"))
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); g.mesh = pm
	g.material_override = Mats.plain(Color(0.32, 0.27, 0.2), 0.9); add_child(g)
	var coats := [Color(0.42, 0.22, 0.1), Color(0.12, 0.08, 0.06), Color(0.75, 0.72, 0.68)]
	for i in 3:
		var h := Horse.new(); add_child(h); h.build(coats[i], [Color(0.5, 0.1, 0.08), Color(0.1, 0.3, 0.3), Color(0.2, 0.2, 0.5)][i], false)
		h.position = Vector3(-2.6 + i * 2.6, 0, 0); h.rotation.y = -PI * 0.5 + (0.0 if i != 1 else 0.6)
		h.set_run_speed(0.0 if i == 0 else 7.0)
		horses.append(h)
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	var r := Humanoid.new(); horses[2].add_child(r); r.build("turk_medieval:1", rng, "sword"); r.mounted = true; r.position = Vector3(0, 0.72, 0.05)
	cam = Camera3D.new(); add_child(cam); cam.fov = 45; cam.make_current()
	cam.position = Vector3(0.0, 1.8, 7.5); cam.look_at(Vector3(0, 1.1, 0))
func _process(_d: float) -> void:
	n += 1
	if n == 20: get_viewport().get_texture().get_image().save_png("/tmp/hp_0.png"); cam.position = Vector3(-4.5, 2.2, 3.5); cam.look_at(Vector3(-1, 1.1, 0))
	if n == 32: get_viewport().get_texture().get_image().save_png("/tmp/hp_1.png"); get_tree().quit()
