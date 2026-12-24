extends Node3D
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0,1.1,0)-Vector3(2.2,1.4,2.2), Vector3.UP), Vector3(2.2,1.4,2.2))
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8,0.6,0); add_child(l)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.5,0.6,0.7); env.environment.ambient_light_color=Color(0.6,0.6,0.6); env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; add_child(env)
	var i := 0
	for o in ["turk_medieval", "byzantine+red", "fr_line"]:
		var h := Humanoid.new(); add_child(h)
		var r := RandomNumberGenerator.new(); r.seed = 3
		h.build(o, r, ["sword", "saber", "axe"][i])
		h.position = Vector3(i * 1.1 - 1.1, 0, -i*0.3)
		h.rotation.y = 0.8 + PI
		i += 1
	for k in 20: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/grip.png")
	get_tree().quit()
