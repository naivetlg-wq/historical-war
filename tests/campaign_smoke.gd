extends Node
var c
var t := 0.0
func _ready() -> void:
	GameState.new_sefer()
	GameState.sefer.intro_seen = true
	c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
func _process(d: float) -> void:
	t += d
	if c and c.map and t > 1.0 and t < 1.1:
		c.go_to(c.map.cities[2].pos, 2)
	if t > 40.0:
		print("parties ", c.parties.size(), " day ", GameState.sefer.day, " panel ", c.panel != null)
		get_tree().quit()
