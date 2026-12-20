extends Node
var c
var dir := "/tmp/cshots"
func _ready() -> void:
	GameState.new_sefer()
	var t0 := Time.get_ticks_msec()
	c = load("res://scenes/campaign.tscn").instantiate()
	get_tree().root.add_child.call_deferred(c)
	await get_tree().process_frame
	await get_tree().process_frame
	print("load ms ", Time.get_ticks_msec() - t0)
	await _shot("00_intro")
	c.panel.queue_free(); c.panel = null
	await get_tree().process_frame
	await _shot("01_sogut")
	c.cam_dist = 110.0
	await _shot("02_far")
	c.follow = false
	c.cam_focus = c.map.to_world(28.5, 40.5); c.cam_dist = 70.0
	await _shot("03_marmara")
	c.cam_focus = c.map.to_world(35.0, 37.5); c.cam_dist = 110.0
	await _shot("04_east")
	c.follow = true; c.cam_dist = 46.0
	# Karacahisar'a git ve ekranı aç
	var ci := -1
	for i in c.map.cities.size():
		if c.map.cities[i].name == "Karacahisar": ci = i
	c.party.position = c.map.cities[ci].pos + Vector3(1, 0, 0)
	c._arrive(ci)
	await _shot("05_city")
	c.panel.queue_free(); c.panel = null
	for i in c.map.cities.size():
		if c.map.cities[i].name == "Konstantinopolis": ci = i
	c.party.position = c.map.cities[ci].pos + Vector3(1, 0, 0)
	c._arrive(ci)
	await _shot("06_city_el")
	c.panel.queue_free(); c.panel = null
	for i in c.map.cities.size():
		if c.map.cities[i].name == "Tebriz": ci = i
	c._arrive(ci)
	await _shot("07_city_fa")
	c.panel.queue_free(); c.panel = null
	GameState.sefer.day = 100
	for i in 40: await get_tree().process_frame
	c.cam_dist = 110.0
	c.party.position = c.map.cities[0].pos
	await _shot("08_winter")
	# yol bulma
	var p = c.map.find_path(c.map.cities[0].pos, c.map.to_world(32.49, 37.87))
	print("path len ", p.size())
	get_tree().quit()

func _shot(n: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, n], 0.85)
