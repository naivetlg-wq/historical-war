class_name AllyFactory
extends RefCounted
## Taktiklerde oyuncunun yanında savaşan dost askerler (piyade / atlı / topçu).
## Modeller Humanoid önbelleğinden gelir; gölge kapalıdır (telefonda hafif).


## Dönemin dost askeri kıyafeti. tier: 0 hafif, 1 piyade, 2 ağır/atlı, 3 komutan.
static func outfit_for(era_id: String, tier: int) -> String:
	if era_id == "ottoman":
		return ["yeniceri", "yeniceri", "sipahi", "corbaci"][clampi(tier, 0, 3)]
	var units: Array = EraDatabase.units(era_id)
	var o: String = str(units[0].get("outfit", "turk_ancient:0"))
	return "%s:%d" % [o.split(":")[0], clampi(tier, 0, 3)]


## Dönüş: {"root": Node3D, "body": Humanoid, "horse": Horse veya null}
static func make(parent: Node, era_id: String, tier: int, weapon: String, mounted: bool, rng: RandomNumberGenerator) -> Dictionary:
	var root := Node3D.new()
	root.name = "Ally"
	parent.add_child(root)
	var h := Humanoid.new()
	root.add_child(h)
	h.build(outfit_for(era_id, tier), rng, weapon)
	var horse: Horse = null
	if mounted:
		horse = Horse.new()
		root.add_child(horse)
		var hc: Array = h.style.get("horse", [Color(0.35, 0.22, 0.12), Color(0.2, 0.15, 0.1)])
		var blanket := Color(0.5, 0.1, 0.08)
		var mains = h.style.get("main", null)
		if typeof(mains) == TYPE_ARRAY and mains.size() > 0:
			blanket = mains[0]
		horse.build(hc[rng.randi() % hc.size()], blanket, int(h.style.get("tier", 0)) >= 2 and str(h.style.get("torso", "")) == "plate")
		h.mounted = true
		h.position = Vector3(0, 0.72, 0.05)
		h.scale = Vector3.ONE
	_no_shadows(root)
	return {"root": root, "body": h, "horse": horse}


static func _no_shadows(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_no_shadows(c)


## Oyun başında modelleri bir kez kurup siler: ilk taktikte takılma olmaz.
static func prewarm(parent: Node, era_id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for tier in [0, 1, 2]:
		for v in 10:
			var d := make(parent, era_id, tier, "", tier == 2, rng)
			d.root.queue_free()
