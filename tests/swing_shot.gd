extends Node3D
var p: Player
var fr := [0.15, 0.35, 0.42, 0.48, 0.56, 0.75]
var i := -20
var dir := 1.0
func _ready() -> void:
	if OS.get_environment("HW_DIR") != "": dir = float(OS.get_environment("HW_DIR"))
	var era := EraDatabase.environment_for("ottoman", EraDatabase.get_chapter("ottoman", "mohac"))
	EnvironmentBuilder.build(self, era)
	p = Player.new(); add_child(p); p.set_process(false)
	var w := WorldGenerator.new(); add_child(w); w.setup(p, era); w.set_process(false)
	p.setup_weapons([OS.get_environment("HW_W") if OS.get_environment("HW_W") != "" else "yeniceri_kilici"])
func _process(_d: float) -> void:
	i += 1
	if i < 0: return
	var k := i / 2
	if k >= fr.size(): get_tree().quit(); return
	var wp = p.get_weapon()
	if i % 2 == 0:
		wp._swing_dir = dir
		wp._swing_t = fr[k] - 0.04
		wp._swing_hit_done = true
	else:
		get_viewport().get_texture().get_image().save_png("/tmp/sw_%d.png" % k)
