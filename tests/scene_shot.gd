extends Node
## Bir sahneyi açar, verilen saniyelerde ekran görüntüsü alır: --scene=res://... --at=1,3,5 --out=/tmp/x --press=story
var scene := "res://scenes/menu.tscn"
var at: Array = [2.0]
var out := "/tmp/scene"
var t := 0.0
var i := 0
var inst: Node
var actions: Array = []
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="): scene = a.split("=")[1]
		if a.begins_with("--at="): at = Array(a.split("=")[1].split(",")).map(func(x): return float(x))
		if a.begins_with("--out="): out = a.split("=")[1]
		if a.begins_with("--do="): actions = Array(a.split("=")[1].split(","))
	DirAccess.make_dir_recursive_absolute(out)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	inst = load(scene).instantiate()
	get_tree().root.add_child.call_deferred(inst)
func _process(d: float) -> void:
	t += d
	for a in actions:
		var parts: PackedStringArray = str(a).split("@")
		if parts.size() == 2 and absf(t - float(parts[1])) < d * 0.5 + 0.001:
			_do(parts[0])
	if i < at.size() and t >= at[i]:
		get_viewport().get_texture().get_image().save_png("%s/%d.png" % [out, i]); i += 1
		if i >= at.size(): get_tree().quit()
func _do(n: String) -> void:
	match n:
		"settings": inst._open_settings()
		"go":
			if inst.get("_story") and is_instance_valid(inst._story): inst._story.queue_free(); inst._started = true
		"run": inst.joy.value = Vector2(0.15, -1.0)
