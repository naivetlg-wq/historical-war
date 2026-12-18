extends Node
## Tanıtım için menü turu: ekrana "dokunma" halkası çizerek menüyü kendi kendine gezer.
## --mode=full (ana menü, haritalar, mağaza, karakter) | --mode=frchar (Fransız askerleri)
var m
var t := 0.0
var steps: Array = []
var si := 0
var ring_layer: CanvasLayer
var rings: Array = []   # [pos, age]
var mode := "full"
var _scroll: ScrollContainer

class Rings extends Control:
	var owner_tour
	func _draw() -> void:
		for r in owner_tour.rings:
			var a: float = r[1]
			var k: float = clamp(a / 0.55, 0.0, 1.0)
			draw_circle(r[0], 16.0, Color(1, 0.95, 0.8, 0.55 * (1.0 - k)))
			draw_arc(r[0], 18.0 + 34.0 * k, 0, TAU, 48, Color(1, 0.85, 0.5, 0.9 * (1.0 - k)), 4.0, true)

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="): mode = a.split("=")[1]
		if a.begins_with("--lang="): I18n.set_language(a.split("=")[1])
	GameState.coins = 2450
	GameState.best_distance = 1870
	GameState.completed_chapters = ["ottoman/" + EraDatabase.chapters("ottoman")[0].id, "ottoman/" + EraDatabase.chapters("ottoman")[1].id,
		"turk_ancient/" + EraDatabase.chapters("turk_ancient")[0].id, "turk_medieval/" + EraDatabase.chapters("turk_medieval")[0].id,
		"fr_ancient/" + EraDatabase.chapters("fr_ancient")[0].id, "fr_medieval/" + EraDatabase.chapters("fr_medieval")[0].id]
	GameState.selected_era = "ottoman"
	m = load("res://scenes/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(m)
	ring_layer = CanvasLayer.new(); ring_layer.layer = 120
	get_tree().root.add_child.call_deferred(ring_layer)
	var rc := Rings.new(); rc.owner_tour = self; rc.set_anchors_preset(Control.PRESET_FULL_RECT)
	rc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_layer.add_child(rc)
	if mode == "full": _plan_full()
	else: _plan_fr()

func _btn_text(root: Node, txt: String) -> Control:
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(txt) and (b as Control).is_visible_in_tree():
			return b
	return null

func _tap(c: Control, f: Callable) -> void:
	if c:
		rings.append([c.get_global_rect().get_center(), 0.0])
	f.call()

func _civ_card(i: int) -> Control:
	var g: GridContainer = m._civ_screen.find_children("*", "GridContainer", true, false)[0]
	return g.get_child(i)

func _plan_full() -> void:
	steps = [
		[3.5, func(): _tap(_btn_text(m._home, tr("KAMPANYA")), func(): m._show_screen("civs"))],
		[6.8, func(): _tap(_civ_card(0), func(): m._select_civ("turks"); m._show_screen("campaign"))],
		[9.3, func(): _tap(m._markers[1][0], func(): m._markers[1][0].pressed.emit())],
		[11.6, func(): _tap(m._era_tabs[0], func(): m._select_age(0))],
		[14.2, func(): _tap(m._era_tabs[1], func(): m._select_age(1))],
		[16.8, func(): _tap(_btn_text(m._camp, tr("◄ GERİ")), func(): m._show_screen("civs"))],
		[18.0, func(): _tap(_civ_card(1), func(): m._select_civ("french"); m._show_screen("campaign"))],
		[20.6, func(): _tap(m._era_tabs[0], func(): m._select_age(0))],
		[23.0, func(): _tap(m._era_tabs[1], func(): m._select_age(1))],
		[25.6, func(): _tap(_btn_text(m._camp, tr("◄ GERİ")), func(): m._show_screen("civs"))],
		[26.5, func(): _tap(_btn_text(m._civ_screen, tr("◄ GERİ")), func(): m._show_screen("home"))],
		[27.6, func(): _tap(_btn_text(m._home, tr("MAĞAZA")), func(): m._weapons_panel.visible = true; m._rebuild_weapons(); _scroll = m._weapons_panel.find_children("*", "ScrollContainer", true, false)[0])],
		[31.8, func(): _scroll = null; m._weapons_panel.visible = false],
		[32.6, func(): _tap(_btn_text(m._home, tr("KARAKTER")), func(): GameState.selected_era = "ottoman"; m._char_screen.refresh(); m._char_screen.visible = true)],
		[35.0, func(): _tap(m._char_screen._next_btn, func(): m._char_screen._browse(1))],
		[37.2, func(): _tap(m._char_screen._civ_btns["french"], func(): m._char_screen._pick_civ("french"))],
		[39.6, func(): _tap(m._char_screen._era_btns[0], func(): m._char_screen._pick_age(0))],
		[42.0, func(): _tap(m._char_screen._era_btns[1], func(): m._char_screen._pick_age(1))],
		[44.6, func(): _tap(_btn_text(m._char_screen, tr("KAPAT")), func(): m._char_screen.visible = false; m._char_screen.closed.emit())],
		[45.6, func(): _tap(_btn_text(m._home, tr("AYARLAR")), func(): m._settings_panel.visible = true)],
		[48.0, func(): get_tree().quit()],
	]

func _plan_fr() -> void:
	GameState.trial_mode = true
	steps = [[0.3, func(): GameState.selected_era = "fr_ancient"; m._select_era("fr_ancient", false); m._char_screen.refresh(); m._char_screen.visible = true]]
	var tt := 3.0
	for e in ["fr_ancient", "fr_medieval", "fr_modern"]:
		var n: int = EraDatabase.units(e).size()
		for k in n:
			if k == 0 and e != "fr_ancient":
				var ee: String = e
				steps.append([tt, func(): _tap(m._char_screen._era_btns[EraDatabase.CIVS.french.eras.find(ee)], func(): m._char_screen._set_era(ee))])
			elif k > 0:
				steps.append([tt, func(): m._char_screen._view_index = k - 1; _tap(m._char_screen._next_btn, func(): m._char_screen._view_index = k; m._char_screen.refresh())])
			tt += 3.0
	steps.append([tt, func(): get_tree().quit()])

func _process(d: float) -> void:
	t += 1.0 / 30.0
	while si < steps.size() and t >= steps[si][0]:
		steps[si][1].call()
		si += 1
	for r in rings:
		r[1] += 1.0 / 30.0
	rings = rings.filter(func(r): return r[1] < 0.6)
	if _scroll:
		_scroll.scroll_vertical += 3
	if ring_layer.get_child_count() > 0:
		(ring_layer.get_child(0) as Control).queue_redraw()
