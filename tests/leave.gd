extends Node
func _find(n: Node, txt: String) -> Button:
	if n is Button and (n as Button).text == txt:
		return n
	for ch in n.get_children():
		var r := _find(ch, txt)
		if r: return r
	return null
func _ready():
	GameState.new_sefer()
	var c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	for i in 10: await get_tree().process_frame
	c._close_panel()
	for nm in ["Söğüt", "Bilecik"]:
		var ci: int = c.city_index(nm)
		c._arrive(ci)
		await get_tree().process_frame
		var b := _find(c.panel, "AYRIL") if c.panel else null
		print(nm, " panel=", c.panel != null, " btn=", b != null, " disabled=", b.disabled if b else "-")
		if b:
			b.pressed.emit()
		for i in 60: await get_tree().process_frame
		print(nm, " after leave panel=", c.panel != null, " ", c.panel.get_child_count() if c.panel else 0)
	get_tree().quit()
