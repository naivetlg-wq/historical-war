extends Node3D
## Geliştirme önizlemesi: kıyafet kitlerini (4 kademe + atlı) yan yana dizer ve
## ekran görüntüsü alır. Kullanım:
## godot --path . res://tests/gallery.tscn -- --out=/klasör --kits=roman,gaul,... [--pose=musket]

var out_dir := "/tmp"
var kits: Array = ["turk_ancient", "roman"]
var pose := ""
var side := false
var t := 0.0
var _i := 0
var _models: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.split("=")[1]
		elif a.begins_with("--kits="):
			kits = Array(a.split("=")[1].split(","))
		elif a.begins_with("--pose="):
			pose = a.split("=")[1]
		elif a == "--side":
			side = true
	var era := EraDatabase.environment_for("fr_modern", {"biome": "farmland"})
	EnvironmentBuilder.build(self, era)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.5, 6.2)
	cam.fov = 45
	add_child(cam)
	cam.look_at(Vector3(0, 1.1, 0))
	if side:
		cam.position = Vector3(5.5, 1.6, 0.8)
		cam.look_at(Vector3(-0.5, 1.2, 0))
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor_mi.mesh = pm
	floor_mi.material_override = Mats.plain(Color(0.3, 0.28, 0.22))
	add_child(floor_mi)
	_show(0)


func _show(k: int) -> void:
	for m in _models:
		m.queue_free()
	_models.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var kit: String = kits[k]
	for tier in 4:
		var h := Humanoid.new()
		add_child(h)
		h.build("%s:%d" % [kit, tier] if StyleDatabase.has(kit + ":0") else kit, rng, pose if pose != "" else "")
		h.position = Vector3(-3.3 + tier * 1.45, 0, 0)
		h.rotation.y = PI + 0.35 if not side else 0.0
		if pose != "":
			h.aim = 1.0
			h.draw_amt = 0.8
		_models.append(h)
	var horse := Horse.new()
	add_child(horse)
	horse.build(Color(0.35, 0.22, 0.12), Color(0.5, 0.1, 0.08))
	horse.position = Vector3(2.9, 0, -1.2)
	horse.rotation.y = PI * 0.62
	horse.set_run_speed(9.0)
	var r := Humanoid.new()
	horse.add_child(r)
	r.build("%s:2" % kit if StyleDatabase.has(kit + ":0") else kit, rng, "spear")
	r.mounted = true
	r.position = Vector3(0, 0.72, 0.05)
	r.scale = Vector3.ONE
	_models.append(horse)


func _process(delta: float) -> void:
	t += delta
	if t > 1.0:
		get_viewport().get_texture().get_image().save_png("%s/gallery_%s%s.png" % [out_dir, kits[_i], ("_" + pose) if pose != "" else ""])
		print("[GALLERY] ", kits[_i])
		_i += 1
		t = 0.0
		if _i >= kits.size():
			get_tree().quit()
		else:
			_show(_i)
