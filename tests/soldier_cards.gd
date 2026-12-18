extends Node3D
## Asker yakın plan kartları: --outfits=a,b,c --out=/tmp/cards
var outfits: PackedStringArray = ["sipahi"]
var out := "/tmp/cards"
var i := 0
var t := 0
var h: Humanoid
var cam: Camera3D
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--outfits="): outfits = a.split("=")[1].split(",")
		if a.begins_with("--out="): out = a.split("=")[1]
	DirAccess.make_dir_recursive_absolute(out)
	EnvironmentBuilder.build(self, EraDatabase.get_era("ottoman"))
	cam = Camera3D.new(); add_child(cam); cam.fov = 30; cam.make_current()
	cam.position = Vector3(0.35, 1.62, -1.25); cam.look_at(Vector3(0, 1.5, 0))
	var l := OmniLight3D.new(); add_child(l); l.position = cam.position + Vector3(0.3, 0.4, 0); l.omni_range = 6; l.light_energy = 2.5
	_next()
func _next() -> void:
	if h: h.queue_free()
	if i >= outfits.size():
		get_tree().quit(); return
	h = Humanoid.new(); add_child(h)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	h.build(outfits[i], rng, "sword")
	h.rotation.y = float(OS.get_environment("ROT")) if OS.get_environment("ROT") != "" else 0.0
	t = 0
func _process(_d: float) -> void:
	t += 1
	if t == 12:
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, outfits[i].replace(":", "_")])
		i += 1
		_next()
