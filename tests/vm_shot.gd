extends Node3D
## Birinci şahıs silah görünümünü tek kare çeker. --weapon=id --out=dosya.png
func _ready() -> void:
	var wid := "yeniceri_tufegi"; var out := "/tmp/vm.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weapon="): wid = a.split("=")[1]
		if a.begins_with("--out="): out = a.split("=")[1]
	var era := EraDatabase.environment_for("ottoman", EraDatabase.get_chapter("ottoman", "mohac"))
	EnvironmentBuilder.build(self, era)
	var p := Player.new(); add_child(p); p.set_process(false)
	var w := WorldGenerator.new(); add_child(w); w.setup(p, era); w.set_process(false)
	p.setup_weapons([wid])
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
