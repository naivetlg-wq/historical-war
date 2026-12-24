extends Node
func _ready():
	for y in [1300, 1550, 1700, 1800]:
		print(y, " tr atli ", GameData.player_outfit("tr", "atli", y), " | en sipahi ", GameData.player_outfit("en", "sipahi", y), " | enemy fr knight ", GameData.enemy_outfit("fr", "e_knight", "x", y), " | enemy de cav ", GameData.enemy_outfit("de", "e_cav", "x", y))
	get_tree().quit()
