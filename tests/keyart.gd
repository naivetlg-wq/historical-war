extends Node3D
## Ana menü ve açılış jeneriği için kahraman görseli: alacakaranlıkta Türk ordusu.
## --out=dosya.png  --era=ottoman|fr_modern ...
var _n := 0
var _out := "/tmp/keyart.png"
var _cam: Camera3D


func _ready() -> void:
	var era_id := "ottoman"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.split("=")[1]
		if a.begins_with("--era="): era_id = a.split("=")[1]
	var ch: Dictionary = EraDatabase.chapters(era_id)[0]
	var era := EraDatabase.environment_for(era_id, ch)
	EnvironmentBuilder.build(self, era)
	var p := Player.new(); add_child(p); p.set_process(false); p.visible = false
	var w := WorldGenerator.new(); add_child(w); w.setup(p, era); w.set_process(false)
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var units: Array = EraDatabase.units(era_id)
	var foot: Array = []
	var horse_outfit := ""
	for u in units:
		if u.get("mounted", false):
			horse_outfit = u.outfit
		else:
			foot.append(u.outfit)
	if foot.is_empty():
		foot = ["yeniceri"]
	# ön sıra piyade, arkada atlı
	var spots := [Vector3(-1.6, 0, -4.2), Vector3(0.2, 0, -5.4), Vector3(1.9, 0, -4.6), Vector3(-3.4, 0, -6.8), Vector3(3.6, 0, -7.2),
		Vector3(-0.9, 0, -8.4), Vector3(1.2, 0, -9.6), Vector3(-2.4, 0, -10.8), Vector3(2.8, 0, -11.5)]
	var weapons := ["musket", "sword", "musket", "spear", "musket", "sword", "musket", "spear", "musket"]
	for i in spots.size():
		var h := Humanoid.new()
		add_child(h)
		h.build(foot[i % foot.size()], rng, weapons[i] if EraDatabase.get_era(era_id).get("gunpowder", false) else ["sword", "spear", "sword"][i % 3])
		h.position = spots[i] + Vector3(0, 0, p.global_position.z)
		h.rotation.y = PI + rng.randf_range(-0.35, 0.35)
		h.set_run_speed(0.0)
		h.aim = 1.0 if i % 2 == 0 else 0.0
	if horse_outfit != "":
		var hs := Horse.new(); add_child(hs)
		hs.build(Color(0.2, 0.12, 0.07), Color(0.5, 0.08, 0.06), false)
		hs.position = Vector3(4.6, 0, -6.0 + p.global_position.z); hs.rotation.y = PI * 0.82
		hs.set_run_speed(0.0)
		var r := Humanoid.new(); hs.add_child(r); r.build(horse_outfit, rng, "sword"); r.mounted = true; r.position = Vector3(0, 0.72, 0.05)
	_cam = Camera3D.new(); add_child(_cam); _cam.fov = 48.0; _cam.make_current()
	_cam.position = Vector3(1.4, 0.75, 0.8 + p.global_position.z)
	_cam.look_at(Vector3(0.2, 1.45, -7.0 + p.global_position.z))


func _process(_d: float) -> void:
	_n += 1
	if _n == 40:
		get_viewport().get_texture().get_image().save_png(_out)
		get_tree().quit()
