extends Node
var c
var t := 0.0
var step := 0
func _ready() -> void:
	GameState.new_sefer()
	GameState.sefer.intro_seen = true
	c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
func _process(delta: float) -> void:
	if c == null or not c.is_inside_tree() or c.map == null:
		return
	t += delta
	if step == 0 and t > 0.3:
		step = 1
		c.cam_dist = 95.0
	if step == 1:
		c.cam_dist = lerpf(c.cam_dist, 30.0, delta * 0.9)
		if t > 3.0:
			step = 2
			var ci := -1
			for i in c.map.cities.size():
				if c.map.cities[i].name == "Karacahisar": ci = i
			c.go_to(c.map.cities[ci].pos, ci)
	if step == 2 and c.panel != null:
		step = 3
		t = 0.0
	if step == 3 and t > 3.5:
		c.panel.queue_free(); c.panel = null
		step = 4; t = 0.0
		c.follow = false
	if step == 4:
		c.cam_dist = lerpf(c.cam_dist, 115.0, delta * 0.6)
		c.cam_focus = c.cam_focus.lerp(c.map.to_world(31.0, 38.5), delta * 0.5)
		if t > 5.0: get_tree().quit()
