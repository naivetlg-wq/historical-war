extends Node
func _ready() -> void:
	var real: Dictionary = Humanoid.REAL_MODELS
	var alias: Dictionary = Humanoid.REAL_ALIAS
	var rows := {}
	for e in ["turk_ancient", "turk_medieval", "ottoman", "fr_ancient", "fr_medieval", "fr_modern"]:
		for u in EraDatabase.units(e):
			rows["%s|oyuncu|%s" % [e, u.outfit]] = true
		var era := EraDatabase.get_era(e)
		for k in era.keys():
			if str(k).find("all") >= 0:
				rows["%s|müttefik-alan:%s|%s" % [e, k, str(era[k]).left(80)]] = true
		for ch in EraDatabase.chapters(e):
			var fac := str(ch.get("enemy", ""))
			for t in EraDatabase.enemy_types_for(fac):
				var et := EraDatabase.get_enemy_type(t)
				rows["%s|düşman %s/%s|%s" % [e, fac, t, str(et.get("outfit", et.get("style", "?")))]] = true
	for r in rows.keys():
		var parts: PackedStringArray = r.split("|")
		var k := parts[2].split(":")[0]
		var kk = alias.get(k, k)
		print("%-14s %-40s %-28s %s" % [parts[0], parts[1], parts[2], ("GERÇEK→" + str(kk)) if real.has(kk) else "ESKİ"])
	get_tree().quit()
