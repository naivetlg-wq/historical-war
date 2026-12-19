extends Node3D
var world: World
var rider: Rider
var rig: CameraRig
var t := 0.0
func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	world = World.new(); add_child(world); world.build(2)
	rider = Rider.new(); add_child(rider); rider.setup(world)
	rider.place(Vector3(-60, 0, -40), 1.9)
	rig = CameraRig.new(); add_child(rig); rig.target = rider; rig.snap()
	Sfx.start_world(world, rider)
	Sfx.music("game")
func _process(d: float) -> void:
	t += d
	# kıyıya paralel dörtnala, arada denize doğru kıvrıl
	var to := world.tower_pos - rider.position
	var dir := Vector2(to.x, to.z).normalized()
	var wig := Vector2(-dir.y, dir.x) * sin(t * 0.7) * 0.6
	rider.steer_dir = (dir + wig).normalized() * (0.5 if t < 1.0 else 1.0)
	Sfx.update_world(rider)
	if t > 12.0: get_tree().quit()
