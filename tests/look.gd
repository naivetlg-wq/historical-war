extends Node3D
## Görünüm testi: --shots=dir, --sec=N, --x,z başlangıç, --mode=menu
var world: World
var rider: Rider
var rig: CameraRig
var t := 0.0
var shots := "/tmp/atli_shots"
var sec := 6.0
var n := 0
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.split("=")[1]
		if a.begins_with("--sec="): sec = float(a.split("=")[1])
	DirAccess.make_dir_recursive_absolute(shots)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	world = World.new(); add_child(world); world.build(int(GameState.settings.quality))
	rider = Rider.new(); add_child(rider); rider.setup(world)
	rider.place(Vector3(-40, 0, -50), 1.9)
	rig = CameraRig.new(); add_child(rig); rig.target = rider; rig.snap()
func _process(d: float) -> void:
	t += d
	rider.steer_dir = Vector2(-1.0, sin(t * 0.6) * 0.5).normalized() * (0.5 if t < 0.8 else 1.0)
	if t > 1.0 and fmod(t, sec / 3.0) < d:
		get_viewport().get_texture().get_image().save_png("%s/s%d.png" % [shots, n]); n += 1
	if t > sec: get_tree().quit()
