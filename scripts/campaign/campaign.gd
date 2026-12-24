extends Node3D
## Sefer haritası sahnesi: Kayı obasının beyi (oyuncu) 1299 dünyasında dolaşır.
## Dokun → oraya git (yol bulunur); şehre varınca şehrin sahibi kendi dilinde karşılar.

const UI := preload("res://scripts/ui/ui_style.gd")
const SPEED := 6.5
const UNITS_PER_DAY := 9.0

var map: CampaignMap
var party: Node3D
var horse: Horse
var rider: Humanoid
var cam: Camera3D
var hud: CanvasLayer
var path := PackedVector3Array()
var path_i := 0
var goal_city := -1
var cam_dist := 32.0
var cam_focus := Vector3.ZERO
var follow := true
var panel: Control
var _travel := 0.0
var _toast: Label
var _date: Label
var _stats: Label
var _touches := {}
var _drag_from := Vector2.ZERO
var _dragging := false
var _pinch_d := 0.0
var _speed := 0.0
var _multi: Font
var _snow := 0.0
var _marker: MeshInstance3D
var parties: Array = []          # MapParty
var _next_pid := 1
var _party_t := 0.0
var _encounter_cd := 0.0
var _capital_of := {}            # devlet -> başkent şehir sırası
var world: WorldSim
var _lord_party := {}            # komutan no -> MapParty
var _news_q: Array = []
var _ticker_clip: Control
var _ticker_lbl: Label
var _ticker_items: Array = []     # sırada bekleyen haber yazıları
var _offers: Array = []           # elçi teklifleri: dokununca açılır
var _offer_btn: Button
var _greeted := {}
var _target_pid := -1                # bu ziyarette selam verenler (menüler arası gidip gelince tekrar konuşmasın)
var _war_t := 0.0


static func DejaVu() -> Font:
	return load("res://assets/fonts/DejaVuSans.ttf")


func _ready() -> void:
	_multi = DejaVu()
	if GameState.sefer.is_empty() and not GameState.load_sefer():
		GameState.new_sefer()
	map = CampaignMap.new()
	add_child(map)
	map.build(int(GameState.settings.quality))
	_refresh_player_realm()
	# kaydedilmiş şehir sahipleri
	var owners: Dictionary = GameState.sefer.get("owners", {})
	for i in map.cities.size():
		if owners.has(map.cities[i].name):
			map.cities[i].owner = owners[map.cities[i].name]
	for i in map.cities.size():
		var c: Dictionary = map.cities[i]
		if GameData.CAPITALS.get(c.faction, "") == c.name:
			_capital_of[c.faction] = i
	_init_relations()
	world = WorldSim.new(self)
	_spawn_parties()
	_apply_battle_result()
	map.refresh_owners()
	_make_party()
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 900.0
	add_child(cam)
	_make_marker()
	_make_hud()
	cam_focus = party.position
	_update_camera(0.0)
	# milletine ve çağa göre müzik
	var _nt: String = str(GameData.NATIONS.get(str(GameState.sefer.get("nation", "tr")), GameData.NATIONS.tr)[5])
	var _yr := GameState.year_of(int(GameState.sefer.get("day", 1)))
	Sfx.music("game")
	_update_hud()
	if GameState.sefer.day == 1 and not GameState.sefer.get("intro_seen", false):
		_show_intro()
	else:
		call_deferred("_check_tech")


# ------------------------------------------------------------------ birlik
func _make_party() -> void:
	party = Node3D.new()
	add_child(party)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1299
	horse = Horse.new()
	party.add_child(horse)
	horse.build(Color(0.32, 0.2, 0.11), Color(0.55, 0.12, 0.08), false)
	rider = Humanoid.new()
	party.add_child(rider)
	rider.build("turk_medieval", rng, "saber")
	rider.mounted = true
	rider.position = Vector3(0, 0.72, 0.05)
	party.scale = Vector3.ONE * 0.6
	# sancak
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.03; cm.bottom_radius = 0.03; cm.height = 3.2
	pole.mesh = cm
	pole.position = Vector3(-0.35, 2.4, 0.3)
	party.add_child(pole)
	var flag := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.02, 0.6, 0.9)
	flag.mesh = bm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.75, 0.12, 0.1)
	flag.material_override = fm
	flag.position = Vector3(-0.35, 3.6, 0.75)
	party.add_child(flag)
	var p: Array = GameState.sefer.get("pos", [])
	# eski (küçük) haritadan kalan kayıt: konum yeni haritada geçersiz, milletin şehrinden başla
	if int(GameState.sefer.get("map_ver", 1)) < 2:
		GameState.sefer.map_ver = 2
		var sc := city_index(str(GameData.NATIONS.get(str(GameState.sefer.get("nation", "tr")), GameData.NATIONS.tr)[1]))
		if sc >= 0:
			p = [map.cities[sc].pos.x + 1.6, map.cities[sc].pos.z + 1.2]
	if p.size() == 2:
		party.position = Vector3(p[0], 0, p[1])
	else:
		var s: Vector3 = map.cities[0].pos   # Söğüt
		party.position = s + Vector3(1.6, 0, 1.2)
	party.position.y = map.height_at(party.position.x, party.position.z)


func _make_marker() -> void:
	_marker = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.35; tm.outer_radius = 0.5; tm.rings = 16; tm.ring_segments = 6
	_marker.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.85, 0.35)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.material_override = m
	_marker.visible = false
	add_child(_marker)


func go_to(p: Vector3, city := -1) -> void:
	path = map.find_path(party.position, p)
	path_i = 0
	goal_city = city
	follow = true
	if path.size() < 2:
		if city >= 0 and party.position.distance_to(map.cities[city].pos) < 4.0:
			_arrive(city)
		else:
			toast("Oraya yol yok.")
		return
	_marker.visible = true
	_marker.position = path[path.size() - 1] + Vector3(0, 0.15, 0)


func _process(delta: float) -> void:
	if panel == null:
		_move(delta)
		_update_parties(delta)
	_update_ticker(delta)
	# selam: oradan uzaklaşınca bir sonraki gelişte yeniden selam verilir
	for gk in _greeted.keys():
		if (_greeted[gk] as Vector3).distance_to(party.position) > 4.0:
			_greeted.erase(gk)
	horse.set_run_speed(_speed * 1.6)
	rider.position = Vector3(0, 0.72, 0.05) + horse.saddle_offset()
	_marker.rotation.y += delta * 1.5
	# mevsimle kar yavaşça
	var season := GameState.season_of(int(GameState.sefer.day))
	var want: float = [0.15, 0.0, 0.3, 1.0][season]
	_snow = lerpf(_snow, want, delta * 0.5)
	map.terrain_mat.set_shader_parameter("snow", _snow)
	if follow:
		cam_focus = cam_focus.lerp(party.position, clampf(delta * 3.0, 0.0, 1.0))
	_update_camera(delta)


func _move(delta: float) -> void:
	if path_i >= path.size():
		_speed = move_toward(_speed, 0.0, delta * 20.0)
		return
	var target := path[path_i]
	var to := target - party.position
	to.y = 0.0
	var d := to.length()
	var h := map.height_at(party.position.x, party.position.z)
	var slow := clampf(1.0 - maxf(h - 3.0, 0.0) * 0.08, 0.55, 1.0)
	_speed = move_toward(_speed, SPEED * slow, delta * 20.0)
	var step := _speed * delta
	if d <= step:
		party.position = target
		path_i += 1
		if path_i >= path.size():
			_marker.visible = false
			if goal_city >= 0:
				_arrive(goal_city)
				goal_city = -1
	else:
		party.position += to / d * step
		var yaw := atan2(-to.x, -to.z)
		party.rotation.y = lerp_angle(party.rotation.y, yaw, clampf(delta * 8.0, 0.0, 1.0))
	party.position.y = map.height_at(party.position.x, party.position.z)
	_travel += step
	if _travel >= UNITS_PER_DAY:
		_travel -= UNITS_PER_DAY
		_new_day()


func _new_day() -> void:
	var s: Dictionary = GameState.sefer
	s.day = int(s.day) + 1
	var total := GameData.army_total(s.army)
	var eat := maxi(1, int(total / 10))
	# yaralılar iyileşir: her gün yaklaşık yedide biri orduya döner
	var wd: Dictionary = s.get("wounded", {})
	for k in wd.keys():
		var n: int = int(wd[k])
		var heal: int = maxi(1, int(ceil(n / 7.0))) if n > 0 else 0
		s.army[k] = int(s.army.get(k, 0)) + heal
		wd[k] = n - heal
		if int(wd[k]) <= 0:
			wd.erase(k)
	s.food = maxi(0, int(s.food) - eat)
	if int(s.food) == 0 and int(s.day) % 3 == 0 and total > 4:
		_lose_random(1)
		toast("Erzak bitti! Bir asker obaya döndü.")
	# haftalık ulufe: her 7 günde bir asker başına yarım akçe
	if int(s.day) % 7 == 0:
		var pay := int(ceil(total * 0.5))
		s.gold = int(s.gold) - pay
		if int(s.gold) < 0:
			s.gold = 0
			_lose_random(maxi(1, total / 10))
			toast("Ulufe ödenemedi! Bazı askerler ordudan ayrıldı.")
	# kendi şehirlerinden gelir
	var income := 0
	for c in map.cities:
		if c.owner == "kayi":
			income += 1 + int(c.size)
	# altın kazanmak zor: gelir 4 günde bir, az
	if income > 0 and int(s.day) % 4 == 0:
		s.gold = int(s.gold) + int(income * (1.5 if "akce" in s.tech_seen else 1.0) * 0.6)
	if (int(s.day) - 1) % GameState.DAYS_PER_YEAR == 0:
		toast("Yıl %d" % GameState.year_of(int(s.day)))
	# dünya simülasyonu bir sonraki karede çalışır (aynı karede yük birikip takılmasın)
	if is_inside_tree():
		get_tree().process_frame.connect(func(): world.daily(); _update_hud(), CONNECT_ONE_SHOT)
	else:
		world.daily()
	s.pos = [party.position.x, party.position.z]
	_update_hud()
	_check_tech()
	# otomatik kayıt yolda değil, şehre girince yapılır (yürürken takılma olmasın); yine de 20 günde bir
	if int(s.day) % 20 == 0:
		GameState.save_sefer()


func _lose_random(n: int) -> void:
	var a: Dictionary = GameState.sefer.army
	for i in n:
		var keys: Array = []
		for k in a:
			if int(a[k]) > 0: keys.append(k)
		if keys.is_empty(): return
		var k: String = keys[randi() % keys.size()]
		a[k] = int(a[k]) - 1


# ------------------------------------------------------------------ kamera ve dokunma
func _update_camera(_d: float) -> void:
	var pitch := deg_to_rad(lerpf(48.0, 62.0, clampf((cam_dist - 22.0) / 80.0, 0.0, 1.0)))
	var off := Vector3(0, sin(pitch), cos(pitch)) * cam_dist
	# harita kenarının ötesi görünmesin (kuzeyde beyazlık)
	var hx: float = map.size.x * 0.5
	var hz: float = map.size.y * 0.5
	var mz: float = cam_dist * 0.75 + 8.0
	cam_focus.x = clampf(cam_focus.x, -hx + cam_dist * 0.6, hx - cam_dist * 0.6)
	cam_focus.z = clampf(cam_focus.z, -hz + mz, hz - 6.0)
	cam.position = cam_focus + off
	cam.look_at(cam_focus, Vector3.UP)
	# uzaktan bakınca ülke adları, yakından şehir adları
	map.set_zoom(cam_dist)


func _unhandled_input(e: InputEvent) -> void:
	if panel != null:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
			if _touches.size() == 1:
				_drag_from = e.position
				_dragging = false
			elif _touches.size() == 2:
				var v: Array = _touches.values()
				_pinch_d = (v[0] as Vector2).distance_to(v[1])
		else:
			var was_single := _touches.size() == 1
			_touches.erase(e.index)
			if was_single and not _dragging:
				_tap(e.position)
	elif e is InputEventScreenDrag:
		_touches[e.index] = e.position
		if _touches.size() == 2:
			var v: Array = _touches.values()
			var dd := (v[0] as Vector2).distance_to(v[1])
			if _pinch_d > 0.0:
				cam_dist = clampf(cam_dist * _pinch_d / dd, 20.0, 200.0)
			_pinch_d = dd
			_dragging = true
		elif e.position.distance_to(_drag_from) > 18.0 or _dragging:
			_dragging = true
			follow = false
			var k := cam_dist * 0.0016
			cam_focus -= Vector3(e.relative.x, 0, e.relative.y) * k
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist * 0.9, 20.0, 200.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist * 1.1, 20.0, 200.0)
		elif e.button_index == MOUSE_BUTTON_LEFT and DisplayServer.is_touchscreen_available() == false:
			_tap(e.position)


func _tap(sp: Vector2) -> void:
	if Time.get_ticks_msec() < _tap_block_until:
		return
	var o := cam.project_ray_origin(sp)
	var d := cam.project_ray_normal(sp)
	var t := 0.0
	var hit := Vector3.ZERO
	var found := false
	while t < 600.0:
		var p := o + d * t
		var h := maxf(map.height_at(p.x, p.z), 0.0)
		if p.y <= h:
			hit = p
			found = true
			break
		t += 0.5
	if not found:
		return
	# bir birliğe dokunduysan onunla görüşmeye gidersin (tüccar ve dostlar sen gitmedikçe yanına gelmez)
	_target_pid = -1
	for mp in parties:
		if is_instance_valid(mp) and Vector2(mp.position.x - hit.x, mp.position.z - hit.z).length() < 2.5 + cam_dist * 0.02:
			_target_pid = mp.pid
			go_to(mp.position)
			return
	var ci := map.city_at(hit, 3.0 + cam_dist * 0.02)
	if ci >= 0:
		go_to(map.cities[ci].pos, ci)
		return
	if not map.is_land(hit.x, hit.z):
		toast("Denize atla gidilmez.")
		return
	go_to(hit)


# ------------------------------------------------------------------ arayüz
func _make_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var top := VBoxContainer.new()
	top.position = Vector2(26, 18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top)
	_date = UI.label("", 26, UI.CREAM, true, true)
	top.add_child(_date)
	_stats = UI.label("", 20, UI.GOLD, true)
	top.add_child(_stats)
	var topr := HBoxContainer.new()
	topr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	topr.position = Vector2(-420, 18)
	topr.add_theme_constant_override("separation", 10)
	hud.add_child(topr)
	for pair in [["KAHRAMAN", _hero_panel], ["MENÜ", _menu]]:
		var b := UI.button(pair[0], 20, Vector2(160 if pair[0] == "KAHRAMAN" else 120, 56))
		b.pressed.connect(pair[1])
		topr.add_child(b)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	col.position = Vector2(-100, -250)
	col.add_theme_constant_override("separation", 10)
	hud.add_child(col)
	for pair in [["+", func(): cam_dist = clampf(cam_dist * 0.8, 20.0, 200.0)], ["−", func(): cam_dist = clampf(cam_dist * 1.25, 20.0, 200.0)], ["◎", func(): follow = true]]:
		var b := UI.button(pair[0], 30, Vector2(72, 64))
		b.pressed.connect(pair[1])
		col.add_child(b)
	_toast = UI.label("", 24, UI.CREAM, true)
	# altta kayan haber şeridi (oyunu durdurmaz)
	var strip := PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.05, 0.04, 0.03, 0.62)
	ssb.set_corner_radius_all(6)
	ssb.content_margin_left = 10; ssb.content_margin_right = 10
	strip.add_theme_stylebox_override("panel", ssb)
	strip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	strip.position = Vector2(16, -50)
	strip.size = Vector2(900, 38)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(strip)
	var shb := HBoxContainer.new()
	shb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(shb)
	var tag := UI.label("HABERLER", 15, UI.GOLD)
	shb.add_child(tag)
	_ticker_clip = Control.new()
	_ticker_clip.clip_contents = true
	_ticker_clip.custom_minimum_size = Vector2(640, 34)
	_ticker_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shb.add_child(_ticker_clip)
	_ticker_lbl = UI.label("", 17, Color(0.96, 0.92, 0.82))
	_ticker_lbl.position = Vector2(640, 5)
	_ticker_clip.add_child(_ticker_lbl)
	_offer_btn = UI.button("TEKLİF", 15, Vector2(150, 34))
	_offer_btn.visible = false
	_offer_btn.pressed.connect(func():
		if panel == null and not _offers.is_empty():
			_show_news(_offers.pop_front())
			_refresh_offer_btn())
	shb.add_child(_offer_btn)
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.position = Vector2(-400, -90)
	_toast.custom_minimum_size = Vector2(800, 0)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	hud.add_child(_toast)


func _update_hud() -> void:
	if GameData.TRIAL_ALL_OPEN and not GameState.sefer.is_empty() and int(GameState.sefer.gold) < 9000000:
		GameState.trial_max()
	_refresh_player_realm()
	var s: Dictionary = GameState.sefer
	_date.text = UI.tr_("%d · %s · Gün %d" % [GameState.year_of(int(s.day)), GameState.season_name(int(s.day)), int(s.day)])
	var wn := 0
	for wk in s.get("wounded", {}):
		wn += int(s.wounded[wk])
	var arm := str(GameData.army_total(s.army)) + ("+%d" % wn if wn > 0 else "")
	_stats.text = UI.tr_("%s   ·   Altın %d   ·   Erzak %d\nOrdu %s/%d: %s" % [_hn(), int(s.gold), int(s.food), arm, GameState.army_cap(), GameData.army_text(s.army)])


func toast(t: String) -> void:
	_toast.text = UI.tr_(t)
	_toast.modulate.a = 1.0
	var tw := _toast.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.6)


func _show_intro() -> void:
	# ekrana sığmayan giriş paneli kaydırılabilir kart içinde (YOLA ÇIK hep ulaşılır)
	var box := _card(UI.GOLD, 940.0)
	var p: Control = panel
	box.add_theme_constant_override("separation", 10)
	var t1 := UI.label("1299 · %s" % str(GameData.NATIONS[str(GameState.sefer.get("nation", "tr"))][1]).to_upper(), 22, UI.GOLD, true, true)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t1)
	var t2 := UI.label("KENDİ DEVLETİNİ KUR", 36, UI.CREAM, true, true)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t2)
	var nat: String = str(GameState.sefer.get("nation", "tr"))
	var t := UI.label(str(GameData.NATIONS[nat][4]) + "\n\nHaritada bir yere dokun, birliğin oraya gitsin. Köylerden asker topla, kervanlarla ticaret yap, hükümdarlarla başkentlerinde görüş.", 17, Color(0.95, 0.92, 0.86), true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	# hangi milletten başlayacaksın
	box.add_child(UI.label("Milletin:", 20, UI.GOLD, true))
	var ng := GridContainer.new()
	ng.columns = 4
	ng.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ng)
	for k in GameData.NATIONS:
		var nb := UI.button(str(GameData.NATIONS[k][0]), 14, Vector2(212, 40))
		if k == nat:
			nb.modulate = Color(1.3, 1.15, 0.8)
		var kk: String = k
		nb.pressed.connect(func():
			Sfx.click()
			_choose_nation(kk)
			p.queue_free()
			panel = null
			_show_intro())
		ng.add_child(nb)
	var nl := UI.label("Adın:", 22, UI.GOLD, true)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(nl)
	var name_edit := LineEdit.new()
	name_edit.text = str(GameState.sefer.hero.name)
	name_edit.max_length = 18
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size = Vector2(380, 52)
	name_edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	name_edit.add_theme_font_size_override("font_size", 28)
	box.add_child(name_edit)
	var go := UI.button("YOLA ÇIK", 28, Vector2(320, 64))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func():
		Sfx.click()
		var n := name_edit.text.strip_edges()
		GameState.sefer.hero.name = n if n != "" else str(GameData.NATIONS[str(GameState.sefer.get("nation", "tr"))][2])
		GameState.sefer.intro_seen = true
		p.queue_free()
		panel = null
		_update_hud()
		_check_tech())
	box.add_child(go)


## Millet seçimi: başlangıç yeri, isim, ilişkiler ve birlik kıyafetleri ona göre
## Oyuncunun devletinin adı ve rengi milletine göre
func _refresh_player_realm() -> void:
	var s: Dictionary = GameState.sefer
	if s.is_empty() or not map.faction_index.has("kayi"):
		return
	var nat: String = str(s.get("nation", "tr"))
	var n := 0
	for c in map.cities:
		if c.owner == "kayi":
			n += 1
	var f: Dictionary = map.faction("kayi")
	f.name = GameData.player_realm_name(nat, str(s.hero.name), n)
	f.lang = nat
	f.color = str(GameData.NATION_COLOR.get(nat, "#c0392b"))


func _choose_nation(nat: String) -> void:
	var s: Dictionary = GameState.sefer
	var old: String = str(s.get("nation", "tr"))
	s.nation = nat
	_refresh_player_realm()
	var info: Array = GameData.NATIONS[nat]
	if str(s.hero.name) == str(GameData.NATIONS[old][2]) or str(s.hero.name) == "":
		s.hero.name = str(info[2])
	var ci := city_index(str(info[1]))
	if ci >= 0:
		party.position = map.cities[ci].pos + Vector3(1.5, 0, 1.0)
		party.position.y = map.height_at(party.position.x, party.position.z)
		cam_focus = party.position
		s.pos = [party.position.x, party.position.z]
	# kendi milletinden devletlerle dost başla
	for f in map.factions:
		if f.id == "kayi":
			continue
		var base := int(f.rel) * 20
		s.rel[f.id] = base + (40 if str(f.lang) == nat else 0)
	Sfx.music("game")


func _menu() -> void:
	Sfx.click()
	if panel:
		return
	var p := UI.dim_panel()
	hud.add_child(p)
	panel = p
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-180, -150)
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 14)
	p.add_child(box)
	for pair in [["DEVAM", func(): p.queue_free(); panel = null],
			["KAYDET VE ANA MENÜ", func():
				GameState.sefer.pos = [party.position.x, party.position.z]
				GameState.save_sefer()
				get_tree().change_scene_to_file("res://scenes/menu.tscn")],
			["YENİ SEFER", func():
				GameState.new_sefer()
				GameState.save_sefer()
				get_tree().reload_current_scene()]]:
		var b := UI.button(pair[0], 24, Vector2(360, 64))
		b.pressed.connect(func(): Sfx.click(); pair[1].call())
		box.add_child(b)


# ------------------------------------------------------------------ ilişkiler
func _init_relations() -> void:
	var r: Dictionary = GameState.sefer.rel
	for f in map.factions:
		if f.id != "kayi" and not r.has(f.id):
			r[f.id] = int(f.rel) * 20


func rel(fid: String) -> int:
	return int(GameState.sefer.rel.get(fid, 0))


func at_war(fid: String) -> bool:
	return fid == "eskiya" or (fid != "kayi" and rel(fid) <= -30)


func add_rel(fid: String, d: int) -> void:
	if fid == "kayi" or fid == "eskiya":
		return
	GameState.sefer.rel[fid] = clampi(rel(fid) + d, -100, 100)


func rel_name(fid: String) -> String:
	if fid == "kayi":
		return "Senin"
	if fid in GameState.sefer.allies:
		return "Müttefik"
	var v := rel(fid)
	if v <= -30: return "Savaşta"
	if v < 10: return "Tarafsız"
	if v < 40: return "Dost"
	return "Yakın dost"


# ------------------------------------------------------------------ panel yardımcıları
func _card(border: Color, width := 980.0) -> VBoxContainer:
	# yeni kart açılırken eskisi ekranda kalmasın (ör. savaş öncesi -> otomatik sonuç)
	if panel and is_instance_valid(panel):
		panel.queue_free()
		panel = null
	var p := UI.dim_panel()
	p.color = Color(0.04, 0.03, 0.02, 0.45)
	hud.add_child(p)
	panel = p
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.065, 0.045, 0.94)
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.border_width_left = 14
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 40; sb.content_margin_right = 36; sb.content_margin_top = 24; sb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(width, 0)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(center)
	center.add_child(card)
	# uzun paneller ekrana sığsın: içerik kaydırılabilir
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(sc)
	TouchScroll.attach(sc, true)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	sc.add_child(box)
	return box


var _tap_block_until := 0
func _close_panel() -> void:
	if panel:
		panel.queue_free()
	panel = null
	# kapatan dokunuş haritaya geçip şehre yeniden girmesin
	_tap_block_until = Time.get_ticks_msec() + 350
	_update_hud()


func _btn(parent: Control, text: String, fn: Callable, w := 290.0) -> Button:
	var b := UI.button(text, 19, Vector2(w, 58))
	b.pressed.connect(func(): Sfx.click(); fn.call())
	parent.add_child(b)
	return b


func _grid(box: Control, cols := 3) -> GridContainer:
	var row := GridContainer.new()
	row.columns = cols
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	box.add_child(row)
	return row


func _text(box: Control, t: String, size := 20, col := Color(0.95, 0.92, 0.86)) -> Label:
	var l := UI.label(t, size, col, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(880, 0)
	box.add_child(l)
	return l


# ------------------------------------------------------------------ konuşma ekranı (Mount & Blade gibi)
## İlişkiye göre ilk söz: g dost, n tarafsız, h düşman
func _tier(fid: String) -> String:
	if fid == "kayi" or fid in GameState.sefer.allies:
		return "g"
	var r := rel(fid)
	if r <= -30:
		return "h"
	return "g" if r >= 20 else "n"


func _greet_voice(lang: String, tier: String, fid: String) -> String:
	var key := "rel_%s_%s" % [lang, tier]
	if ResourceLoader.exists("res://assets/audio/%s.wav" % key) or ResourceLoader.exists("res://assets/audio/%s.ogg" % key):
		return key
	# yeni sesler yoksa eski karşılama
	if tier != "h" and fid != "" and str(map.faction(fid).voice) != "":
		return str(map.faction(fid).voice)
	# o dilde kaydedilmiş herhangi bir karşılama
	for i in 3:
		var k2 := "sel_%s_%d" % [lang, i]
		if ResourceLoader.exists("res://assets/audio/%s.wav" % k2) or ResourceLoader.exists("res://assets/audio/%s.ogg" % k2):
			return k2
	return ""


func _person_name(lang: String, seed_: int) -> String:
	var pool: Array = GameData.FIRST_NAMES.get(lang, GameData.FIRST_NAMES.tr)
	return pool[absi(seed_) % pool.size()]


## Konuşma ekranını açar. person: name, title, fid, outfit, weapon, seed, lang, greet(opsiyonel)
## Dönen sözlük: say (Türkçe devam), stat, opts (düğmeler), box
func _talk(person: Dictionary) -> Dictionary:
	_close_panel()
	_speed = 0.0
	var fid: String = person.get("fid", "kayi")
	var f: Dictionary = map.faction(fid) if fid != "eskiya" else {"color": "#555555", "lang": "tr", "outfit": "turk_medieval"}
	var tint := Color.html(f.color)
	var p := UI.dim_panel()
	p.color = Color(0.03, 0.02, 0.01, 0.55)
	hud.add_child(p)
	panel = p
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.04, 0.96)
	sb.border_color = tint
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18; sb.content_margin_right = 28; sb.content_margin_top = 18; sb.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", sb)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(center)
	center.add_child(card)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 26)
	card.add_child(hb)
	var por := Portrait.new()
	por.build(str(person.get("outfit", f.outfit)), str(person.get("weapon", "")), int(person.get("seed", 1)), tint)
	hb.add_child(por)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(760, 0)
	box.add_theme_constant_override("separation", 8)
	var tsc := ScrollContainer.new()
	tsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(tsc)
	TouchScroll.attach(tsc, true)
	tsc.add_child(box)
	box.add_child(UI.label(str(person.name).to_upper(), 38, UI.CREAM, true, true))
	box.add_child(UI.label(str(person.get("title", "")), 19, UI.GOLD, true))
	var lang: String = str(person.get("lang", f.get("lang", "tr")))
	var tier: String = str(person.get("tier", _tier(fid)))
	var g: Array = GameData.GREET.get(lang, GameData.GREET.tr)[tier]
	var greet_text: String = str(person.get("greet", g[0]))
	var gl := Label.new()
	gl.text = UI.tr_("“%s”" % greet_text)
	gl.add_theme_font_override("font", _multi)
	gl.add_theme_font_size_override("font_size", 27)
	gl.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gl.custom_minimum_size = Vector2(740, 0)
	box.add_child(gl)
	if lang != "tr" and str(g[1]) != "" and not person.has("greet"):
		var tl := _text(box, "(%s)" % g[1], 18, Color(0.8, 0.76, 0.66))
		tl.custom_minimum_size = Vector2(740, 0)
	var say := _text(box, str(person.get("say", "")), 21)
	say.custom_minimum_size = Vector2(740, 0)
	var stat := _text(box, "", 17, Color(0.88, 0.83, 0.72))
	stat.custom_minimum_size = Vector2(740, 0)
	if fid != "eskiya":
		stat.text = UI.tr_("İlişki: %s (%d)   ·   Onurun: %d   ·   İkna: %d   ·   Altın: %d" % [rel_name(fid), rel(fid), int(GameState.sefer.hero.onur), int(GameState.sefer.hero.ikna), int(GameState.sefer.gold)])
	var opts := GridContainer.new()
	opts.columns = 2
	opts.add_theme_constant_override("h_separation", 10)
	opts.add_theme_constant_override("v_separation", 10)
	box.add_child(opts)
	var gkey: String = str(person.get("greet_key", ""))
	if gkey != "" and _greeted.has(gkey):
		person.silent = true
	elif gkey != "":
		_greeted[gkey] = party.position
	var v := _greet_voice(lang, tier, fid) if not person.get("silent", false) else ""
	if v != "":
		Sfx.play(v, 0.0)
	return {"say": say, "stat": stat, "opts": opts, "box": box}


func _opt(t: Dictionary, text: String, fn: Callable) -> Button:
	var b := UI.button(text, 17, Vector2(368, 54))
	b.pressed.connect(func(): Sfx.click(); fn.call())
	(t.opts as GridContainer).add_child(b)
	return b


## İkna şansı: ikna becerisi, onur, ilişki ve duruma göre
func _chance(base: float) -> int:
	var h: Dictionary = GameState.sefer.hero
	return clampi(int(base + int(h.ikna) * 7 + int(h.onur) / 5.0), 5, 95)


func _roll(ch: int) -> bool:
	return randi() % 100 < ch


func _honor(d: int, why := "") -> void:
	var h: Dictionary = GameState.sefer.hero
	h.onur = clampi(int(h.onur) + d, -100, 100)
	if why != "":
		toast("%s (onur %s%d)" % [why, "+" if d >= 0 else "", d])


# ------------------------------------------------------------------ şehir: karşına şehrin sahibi/yöneticisi çıkar
func _arrive(ci: int) -> void:
	_check_quest_arrive(ci)
	GameState.save_sefer()
	var c: Dictionary = map.cities[ci]
	var f: Dictionary = map.faction(c.owner)
	GameState.sefer.pos = [party.position.x, party.position.z]
	var own: bool = c.owner == "kayi"
	var is_cap: bool = _capital_of.get(c.owner, -1) == ci
	var lang: String = str(f.lang)
	var kind_name: String = {"sehir": "Şehir", "hisar": "Hisar", "koy": "Köy", "oba": "Oba"}.get(c.kind, "")
	var role := ""
	match str(c.kind):
		"koy": role = "Köy kethüdası"
		"oba": role = "Oba ağası"
		"hisar": role = "Hisar komutanı" if lang == "tr" else ("Tekfur" if lang == "el" else str(GameData.GOVERNOR.get(lang, "Komutan")))
		_: role = str(GameData.GOVERNOR.get(lang, "Vali"))
	var pname: String = "%s %s" % [role, _person_name(lang, c.name.hash())]
	if is_cap:
		pname = str(f.ruler)
		role = "Hükümdar"
	var person := {"name": pname, "fid": c.owner, "seed": c.name.hash(), "lang": lang, "greet_key": "city%d" % ci,
		"title": "%s · %s · %s%s" % [role, c.name, kind_name, "" if own else " · " + str(f.name)],
		"weapon": "" if c.kind in ["koy", "oba"] else "sword"}
	if own:
		person.greet = "Hoş geldin %s! Halkın seni bekliyordu." % _lordw()
		person.name = "Kethüda %s" % _person_name("tr", c.name.hash())
	var gar := world.garrison(ci)
	var gw0: int = world.garrison_wounded(ci)
	person.say = "Burada %s asker var. %s" % [str(gar) + ("+%d" % gw0 if gw0 > 0 else ""), "Emrindeyiz." if own else ("Ne istiyorsun?" if at_war(c.owner) else "Ne için geldin?")]
	var t := _talk(person)
	var hostile := at_war(c.owner)
	if not hostile:
		_opt(t, "ASKER TOPLA", func(): _recruit_panel(ci))
		_opt(t, "PAZAR", func(): _market_panel(ci))
		_opt(t, "DİNLEN (3 gün)", func():
			for i in 3:
				_new_day()
			toast("Ordu dinlendi."))
		if not own and is_cap:
			_opt(t, "HÜKÜMDARLA GÖRÜŞ", func(): _diplomacy(c.owner, ci))
		if is_port(ci):
			_opt(t, "LİMAN: GEMİ KİRALA", func(): _ship_panel(ci))
		if not own and c.kind in ["koy", "oba"]:
			var ch := _chance(25 + rel(c.owner) / 3.0)
			_opt(t, "İKNA: Gençleri ordumuza ver (%%%d)" % ch, func():
				if _roll(ch):
					var n: int = mini(5, GameState.army_cap() - GameData.army_total(GameState.sefer.army))
					var tp: String = "atli_okcu" if c.kind == "oba" else "yaya"
					if n > 0:
						GameState.sefer.army[tp] = int(GameState.sefer.army.get(tp, 0)) + n
					t.say.text = UI.tr_("“Peki %s. %d yiğidimiz seninle gelsin, kılıçları sana emanet.”" % [_lordw(), n])
					_update_hud()
				else:
					add_rel(c.owner, -3)
					t.say.text = UI.tr_("“Gençlerimizi tanımadığımız bir beye veremeyiz. Önce adını duyur.”"))
			_opt(t, "Haraca bağla (+40 altın, onur -3)", func():
				GameState.sefer.gold = int(GameState.sefer.gold) + 40
				add_rel(c.owner, -15)
				world.add_unrest(c.owner, 2.0)
				_honor(-3)
				t.say.text = UI.tr_("“Al altınını... Ama bunu unutmayacağız.”")
				_update_hud())
	else:
		var my := GameData.army_total(GameState.sefer.army)
		var ch2 := _chance(-25 + (float(my) / maxf(gar, 1.0)) * 25.0 + (10 if c.kind in ["koy", "oba"] else -10))
		_opt(t, "İKNA: Kapıları aç, kan dökülmesin (%%%d)" % ch2, func():
			if _roll(ch2):
				_close_panel()
				_honor(2, "%s savaşmadan teslim oldu" % c.name)
				GameState.battle_result = {"win": true, "target": {"type": "city", "idx": ci}, "lost": {}, "prisoners": {}, "kills": 0, "hero_kills": 0, "prisoner_action": "birak", "plunder": false, "peaceful": true}
				_apply_battle_result()
				map.refresh_owners()
			else:
				t.say.text = UI.tr_("“Surlarımız sağlam, okçularımız hazır. Gel de al!”"))
	if not own:
		_opt(t, "Haber sor", func(): t.say.text = UI.tr_(_news_text(c.owner)))
		if not own:
			_opt(t, "GÖREV İSTE", func(): t.say.text = UI.tr_("“%s”" % _give_quest(c.owner, ci)))
		var mine := GameData.army_total(GameState.sefer.army) + _ally_strength()
		var need := 0
		if c.kind == "sehir" or (c.kind == "hisar" and int(c.size) >= 2):
			need = int(gar * 0.6)
		var big: bool = c.kind == "sehir" and int(c.size) >= 3
		if mine < need:
			var nb := _opt(t, "SALDIR (en az %d asker gerekli)" % need, func(): pass)
			nb.disabled = true
		elif big and _followers().is_empty():
			var nb2 := _opt(t, "SALDIR (büyük şehir: müttefik ordusu çağır)", func(): pass)
			nb2.disabled = true
		else:
			_opt(t, "SALDIR (%d asker)" % gar, func(): _confirm_attack_city(ci))
	_opt(t, "AYRIL", _close_panel)


## Dünyadan haberler: savaşlar ve isyanlar
func _news_text(fid: String) -> String:
	var parts: Array = []
	var ws: Array = world.wars_of(fid)
	if ws.size() > 0:
		var names: Array = []
		for w in ws:
			names.append(str(map.faction(w).name))
		parts.append("%s şu an %s ile savaşta." % [str(map.faction(fid).name), ", ".join(names)])
	var u := world.unrest(fid)
	if u > 55.0:
		parts.append("Halk huzursuz; isyan kokusu var.")
	for r in GameState.sefer.rebellions:
		if world._faction_alive(str(r.fid)):
			parts.append("%s ayaklanmış (karşı oldukları: %s)." % [str(map.faction(r.fid).name), str(map.faction(r.parent).name)])
	if parts.is_empty():
		return "“Bu ara yollar sakin, %s.”" % _lordw()
	return "“" + " ".join(parts.slice(0, 4)) + "”"


# ------------------------------------------------------------------ asker toplama
## Köyler yaya/mızraklı/okçu, obalar atlı/okçu, şehirler her türü verir; yeni birlikler zamanla açılır
func _recruit_panel(ci: int) -> void:
	var c: Dictionary = map.cities[ci]
	_close_panel()
	var s: Dictionary = GameState.sefer
	var box := _card(UI.GOLD)
	box.add_child(UI.label("ASKER TOPLA · %s" % c.name, 36, UI.CREAM, true, true))
	var year := GameState.year_of(int(s.day))
	var types: Array = []
	match str(c.kind):
		"koy": types = ["yaya", "baltaci", "mizrakli", "okcu"]
		"oba": types = ["atli", "atli_okcu", "okcu"]
		"hisar": types = ["mizrakli", "okcu", "yaya", "baltaci"]
		_: types = ["yaya", "baltaci", "mizrakli", "okcu", "atli", "atli_okcu"]
	# şehirlerde ve kendi toprağında zamanla açılan bütün birlikler (deneme sürümünde hepsi açık)
	if c.owner == "kayi" or c.kind == "sehir":
		for t in GameData.ORDER:
			if not t in types and GameData.unlocked(t, year):
				types.append(t)
	# gönüllü havuzu: zamanla dolar
	var key: String = c.name
	var last: Dictionary = s.visited.get(key, {}) if s.visited.get(key, {}) is Dictionary else {}
	var pool_max: int = 4 + int(c.size) * 3 + int(s.fame) / 15
	var pool: int = pool_max
	if last.has("day"):
		pool = mini(pool_max, int(last.pool) + (int(s.day) - int(last.day)) / 3)
	var willing: bool = c.owner == "kayi" or rel(c.owner) >= (20 if str(map.faction(c.owner).lang) == "tr" else 40) or c.kind in ["koy", "oba"]
	var info := _text(box, "")
	var refresh := func():
		info.text = UI.tr_("Gönüllü: %d kişi   ·   Altın: %d   ·   Ordu %d/%d" % [pool, int(s.gold), GameData.army_total(s.army), GameState.army_cap()])
	refresh.call()
	if not willing:
		_text(box, "Bu şehrin halkı sana henüz güvenmiyor. İlişkini düzelt (hediye, görev) ya da kendi topraklarından asker topla.", 19, Color(1, 0.75, 0.6))
	# liste uzun: parmakla yukarı aşağı kaydırılır, düğmeler ekrana sığar
	var row := _grid(box, 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for t in types:
		var u: Array = GameData.UNITS[t]
		var price: int = int(u[4])
		var tt: String = t
		var per: int = 1 if str(u[0]) == "cannon" else 3
		var rb: Button = _btn(row, "%s +%d  (%d altın)" % [u[3], per, price * per], func():
			if not willing:
				toast("Halk sana katılmak istemiyor.")
				return
			var n := mini(per, pool)
			n = mini(n, GameState.army_cap() - GameData.army_total(s.army))
			if n <= 0:
				toast("Gönüllü kalmadı ya da ordun dolu.")
				return
			if int(s.gold) < price * n:
				toast("Altının yetmiyor.")
				return
			s.gold = int(s.gold) - price * n
			s.army[tt] = int(s.army.get(tt, 0)) + n
			pool -= n
			s.visited[key] = {"day": int(s.day), "pool": pool}
			toast("%d %s orduna katıldı." % [n, u[3]])
			refresh.call()
			_update_hud(), 420.0)
		rb.add_theme_font_size_override("font_size", 16)
		rb.clip_text = true
		rb.mouse_filter = Control.MOUSE_FILTER_PASS   # parmakla kaydırma düğmenin üstünden de çalışsın
		rb.custom_minimum_size = Vector2(420, 54)
	_btn(box, "GERİ", func(): _close_panel(); _arrive(ci), 200.0)


# ------------------------------------------------------------------ pazar (erzak ve kahraman teçhizatı)
func _market_panel(ci: int) -> void:
	var c: Dictionary = map.cities[ci]
	_close_panel()
	var s: Dictionary = GameState.sefer
	var box := _card(UI.GOLD)
	box.add_child(UI.label("PAZAR · %s" % c.name, 36, UI.CREAM, true, true))
	var info := _text(box, "")
	var refresh := func(): info.text = UI.tr_("Altın: %d   ·   Erzak: %d gün" % [int(s.gold), int(s.food)])
	refresh.call()
	var row := _grid(box, 2)
	_btn(row, "15 günlük erzak (20 altın)", func():
		if int(s.gold) < 20:
			toast("Altının yetmiyor."); return
		s.gold = int(s.gold) - 20
		s.food = int(s.food) + 15
		refresh.call(); _update_hud(), 420.0)
	if s.prisoners > 0:
		_btn(row, "Esirleri sat (%d kişi)" % int(s.prisoners), func():
			s.gold = int(s.gold) + int(s.prisoners) * 6
			toast("Esirler için %d altın alındı." % (int(s.prisoners) * 6))
			s.prisoners = 0
			refresh.call(); _update_hud(), 420.0)
	if int(c.size) >= 2 or c.kind == "sehir":
		var year := GameState.year_of(int(s.day))
		box.add_child(UI.label("Silah ve zırh ustaları", 22, UI.GOLD, true))
		var row2 := _grid(box, 2)
		for slot in ["silah", "zirh", "kalkan", "at"]:
			var cur: int = int(s.hero.gear[slot])
			var list: Array = GameData.GEAR[slot]
			if cur + 1 < list.size():
				var nx: Array = list[cur + 1]
				var sl: String = slot
				var avail: bool = GameData.gear_open(nx, year)
				var txt := ("%s (%d altın)" % [nx[0], int(nx[1])]) if avail else ("%s · yıl %d" % [nx[0], int(nx[2])])
				var b := _btn(row2, txt, func():
					if int(s.gold) < int(nx[1]):
						toast("Altının yetmiyor."); return
					s.gold = int(s.gold) - int(nx[1])
					s.hero.gear[sl] = cur + 1
					toast("%s alındı." % nx[0])
					_close_panel(); _market_panel(ci), 420.0)
				b.disabled = not avail
	# silah tüccarı: kahramanın sandığına yeni yakın dövüş silahları
	if int(c.size) >= 2 or c.kind in ["sehir", "hisar"]:
		box.add_child(UI.label("Silah tüccarı (sandığına konur, kahraman ekranından kuşanırsın)", 20, UI.GOLD, true))
		var row3 := _grid(box, 2)
		var chest: Array = s.hero.get("chest", ["kilic"])
		for wk in GameData.HERO_WEAPONS:
			if wk in chest:
				continue
			var wi: Array = GameData.HERO_WEAPONS[wk]
			var wkk: String = wk
			_btn(row3, "%s (%d altın)" % [wi[0], int(wi[1])], func():
				if int(s.gold) < int(wi[1]):
					toast("Altının yetmiyor."); return
				s.gold = int(s.gold) - int(wi[1])
				var ch: Array = s.hero.get("chest", ["kilic"])
				ch.append(wkk)
				s.hero.chest = ch
				toast("%s sandığına kondu." % wi[0])
				_close_panel(); _market_panel(ci), 420.0)
	_btn(box, "GERİ", func(): _close_panel(); _arrive(ci), 200.0)


## Sandık: alınan silahlar burada durur, biri kuşanılır
func _chest_panel() -> void:
	var s: Dictionary = GameState.sefer
	var box := _card(UI.GOLD, 900.0)
	box.add_child(UI.label("SANDIK · SİLAHLARIN", 34, UI.CREAM, true, true))
	var chest: Array = s.hero.get("chest", ["kilic"])
	var cur: String = str(s.hero.get("melee", "kilic"))
	for wk in chest:
		if not GameData.HERO_WEAPONS.has(wk):
			continue
		var wi: Array = GameData.HERO_WEAPONS[wk]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var l := UI.label("%s   ·   hasar ×%.2f · menzil %.1f · %d düşmana değer" % [wi[0], float(wi[3]), float(wi[4]), int(wi[5])], 18, UI.GOLD if wk == cur else Color(0.95, 0.92, 0.85))
		l.custom_minimum_size = Vector2(600, 0)
		row.add_child(l)
		if wk == cur:
			row.add_child(UI.label("KUŞANILDI", 18, UI.GOLD, true))
		else:
			var wkk: String = wk
			_btn(row, "KUŞAN", func():
				s.hero.melee = wkk
				toast("%s kuşanıldı." % wi[0])
				_chest_panel(), 180.0)
	if chest.size() <= 1:
		_text(box, "Sandığında sadece kılıcın var. Şehir pazarlarındaki silah tüccarından teber, gürz, mızrak ve balta alabilirsin.", 18)
	_btn(box, "GERİ", func(): _close_panel(); _hero_panel(), 200.0)


# ------------------------------------------------------------------ hükümdarla görüşme
func _diplomacy(fid: String, ci: int) -> void:
	var f: Dictionary = map.faction(fid)
	var s: Dictionary = GameState.sefer
	var hero_name: String = str(s.hero.name)
	var say := "%s, huzuruma neden geldin?" % _hn()
	if at_war(fid):
		say = "Topraklarımı yakan %s cesaret edip karşıma çıkmış. Söyle bakalım." % _hn()
	elif fid in s.allies:
		say = "Müttefikim %s, hoş geldin. Sözümüz geçerli." % _hn()
	var t := _talk({"name": str(f.ruler), "fid": fid, "seed": str(f.ruler).hash(), "weapon": "sword", "greet_key": "ruler_" + fid,
		"title": "%s hükümdarı · %s" % [str(f.name), map.cities[ci].name], "say": say})
	var refresh := func(msg: String):
		t.say.text = UI.tr_("“%s”" % msg)
		t.stat.text = UI.tr_("İlişki: %s (%d)   ·   Onurun: %d   ·   Şöhretin: %d   ·   Altın: %d" % [rel_name(fid), rel(fid), int(s.hero.onur), int(s.fame), int(s.gold)])
		_update_hud()
	_opt(t, "HEDİYE SUN (50 altın)", func():
		if int(s.gold) < 50:
			refresh.call("Eli boş gelen elçiyi dinlemem."); return
		s.gold = int(s.gold) - 50
		add_rel(fid, 12)
		refresh.call("Cömertliğin hatırlanacak."))
	if at_war(fid):
		var ch := _chance(10 + rel(fid) / 4.0 + int(s.fame) / 3.0)
		_opt(t, "İKNA: Barış iste (%%%d)" % ch, func():
			if _roll(ch):
				s.rel[fid] = -10
				_honor(1)
				refresh.call("Kılıçlar kınına girsin. Barış olsun.")
			else:
				refresh.call("Barış mı? Önce ettiğinin bedelini öde."))
		_opt(t, "Barışı satın al (150 altın)", func():
			if int(s.gold) < 150:
				refresh.call("O kadar altının yok."); return
			s.gold = int(s.gold) - 150
			s.rel[fid] = -10
			refresh.call("Altının sesi kılıçtan güzel. Barış olsun."))
	else:
		var ch2 := _chance(-15 + rel(fid) / 2.0 + int(s.fame) / 4.0)
		_opt(t, "İKNA: İttifak öner (%%%d)" % ch2, func():
			if fid in s.allies:
				refresh.call("Zaten dostuz."); return
			if _roll(ch2):
				s.allies.append(fid)
				s.rel[fid] = maxi(rel(fid), 70)
				refresh.call("Kabul. Düşmanın düşmanımdır.")
			else:
				add_rel(fid, -2)
				refresh.call("Henüz sana o kadar güvenmiyorum."))
		_opt(t, "GÖREV İSTE", func(): refresh.call(_give_quest(fid, ci)))
		var ws: Array = world.wars_of(fid)
		if ws.size() > 0 and s.merc.is_empty():
			var pay := 40 + GameData.army_total(s.army) + int(s.hero.onur) / 2
			_opt(t, "Paralı asker olarak hizmet et", func():
				_accept_merc(fid, pay, ws)
				refresh.call("Kılıcın bizim için kalksın; her yıl %d altın senin." % pay))
		if s.liege == fid:
			_opt(t, "İSYAN ET (bağlılığı boz, onur -5)", func():
				s.liege = ""
				s.allies.erase(fid)
				s.rel[fid] = -60
				_honor(-5)
				world.add_unrest(fid, 10.0)
				refresh.call("Hain! Ekmeğimi yiyip kılıcını bana mı çekiyorsun? Cezanı bulacaksın."))
		elif s.liege == "" and not fid.begins_with("asi_"):
			var chb := _chance(-20 + rel(fid) / 2.0 + int(s.fame) / 3.0)
			_opt(t, "İKNA: Biat et, adamın olayım (%%%d)" % chb, func():
				if _roll(chb):
					s.liege = fid
					if not fid in s.allies:
						s.allies.append(fid)
					s.rel[fid] = maxi(rel(fid), 80)
					for e in world.wars_of(fid):
						if not e in s.allies:
							s.rel[e] = mini(rel(e), -40)
					refresh.call("Biatını kabul ediyorum %s. Seferlerimde yanımda ol; sadakatin toprakla ödüllendirilecek." % _hn())
				else:
					refresh.call("Sana henüz güvenmiyorum. Önce kılıcını ve sadakatini göster."))
		_opt(t, "SAVAŞ İLAN ET (onur -2)", func():
			s.rel[fid] = -60
			s.allies.erase(fid)
			_honor(-2)
			refresh.call("Demek öyle... Ordularım seni bulacak."))
	_opt(t, "GERİ", func(): _arrive(ci))


func _accept_merc(fid: String, pay: int, enemies: Array) -> void:
	var s: Dictionary = GameState.sefer
	s.merc = {"fid": fid, "pay": pay, "until": int(s.day) + 40, "enemies": enemies}
	for e in enemies:
		if not e in s.allies:
			s.rel[e] = mini(rel(e), -40)
	add_rel(fid, 15)
	toast("%s için paralı askersin: %s ile savaştasın." % [str(map.faction(fid).name), ", ".join(enemies.map(func(e): return str(map.faction(e).name).split(" ")[0]))])


## Savaştaki bir devletin elçisi seni yardıma çağırır: haber şeridinde görünür, TEKLİF düğmesine basınca açılır
## Teklifler hemen gelmez: belli bir gün ve onurdan sonra (o zamana kadar görevlerle altın kazanılır)
func offers_open(min_onur: int) -> bool:
	var s: Dictionary = GameState.sefer
	return int(s.day) >= 12 and int(s.hero.get("onur", 0)) >= min_onur and int(s.get("fame", 0)) >= min_onur / 2


func offer_mercenary(fid: String, pay: int, enemies: Array) -> void:
	if not offers_open(30):
		return
	_offers.append({"type": "merc", "fid": fid, "pay": pay, "enemies": enemies, "day": int(GameState.sefer.day)})
	_ticker_items.append("%s elçisi seni paralı asker olarak çağırıyor (TEKLİF)" % str(map.faction(fid).name))
	_refresh_offer_btn()


## Haberler altta kayar; isyancılar seni çağırırsa teklif olarak saklanır
func news(text: String, invite_fid: String) -> void:
	_ticker_items.append(text)
	if invite_fid != "" and offers_open(50):
		_offers.append({"type": "news", "text": text, "invite": invite_fid, "day": int(GameState.sefer.day)})
		_ticker_items.append("%s seni yanına çağırıyor (TEKLİF)" % str(map.faction(invite_fid).name))
		_refresh_offer_btn()


func _refresh_offer_btn() -> void:
	# eski teklifler 10 günde düşer
	_offers = _offers.filter(func(o): return int(GameState.sefer.day) - int(o.get("day", 0)) <= 10)
	_offer_btn.visible = not _offers.is_empty()
	_offer_btn.text = UI.tr_("TEKLİF (%d)" % _offers.size())


func _update_ticker(delta: float) -> void:
	if _ticker_lbl == null:
		return
	if _ticker_lbl.text == "" or _ticker_lbl.position.x < -_ticker_lbl.size.x:
		if _ticker_items.is_empty():
			_ticker_lbl.text = ""
			return
		_ticker_lbl.text = UI.tr_(str(_ticker_items.pop_front()))
		_ticker_lbl.reset_size()
		_ticker_lbl.position.x = _ticker_clip.size.x
	_ticker_lbl.position.x -= delta * (95.0 + 12.0 * _ticker_items.size())


func _show_news(n: Dictionary) -> void:
	var s: Dictionary = GameState.sefer
	if str(n.type) == "summon":
		var lf: Dictionary = map.faction(n.fid)
		var cname: String = map.cities[int(n.ci)].name
		var t0 := _talk({"name": "Ulak %s" % _person_name("tr" if str(lf.lang) == "tr" else str(lf.lang), int(n.ci) * 7), "fid": n.fid, "seed": int(n.ci) * 7, "weapon": "",
			"title": "%s ulağı" % str(lf.name), "silent": true,
			"say": "%s seni seferine çağırıyor: %s üzerine yürüyoruz. Ordunla gel; zaferden sonra hizmetin karşılıksız kalmayacak." % [str(lf.ruler), cname]})
		_opt(t0, "EMRİNİZE AMADEYİM (sefere katıl)", func():
			s.summon = {"fid": n.fid, "ci": int(n.ci)}
			add_rel(n.fid, 5)
			_close_panel()
			go_to(map.cities[int(n.ci)].pos, int(n.ci))
			toast("%s seferine katıldın. Hedef: %s" % [str(lf.name), cname]))
		_opt(t0, "ŞİMDİ GELEMEM (ilişki -6)", func():
			add_rel(n.fid, -6)
			_close_panel())
		return
	if str(n.type) == "merc":
		var fid: String = n.fid
		if not s.merc.is_empty() or at_war(fid):
			return
		var f: Dictionary = map.faction(fid)
		var names: String = ", ".join(n.enemies.map(func(e): return str(map.faction(e).name)))
		var t := _talk({"name": "Elçi %s" % _person_name(str(f.lang), fid.hash() + int(s.day)), "fid": fid, "seed": fid.hash() + 7, "weapon": "",
			"title": "%s elçisi" % str(f.name),
			"say": "Efendim %s seni yardıma çağırıyor. %s ile savaştayız. Kılıcını bize kirala: her yıl %d altın ve aldığın ganimet senin. Ne dersin?" % [str(f.ruler), names, int(n.pay)]})
		_opt(t, "KABUL ET (paralı asker ol)", func():
			_accept_merc(fid, int(n.pay), n.enemies)
			_close_panel())
		_opt(t, "REDDET", func():
			add_rel(fid, -2)
			_close_panel())
		return
	var inv: String = n.get("invite", "")
	var box := _card(UI.GOLD)
	box.add_child(UI.label("HABER", 34, UI.CREAM, true, true))
	_text(box, str(n.text), 22)
	Sfx.play("war_horn", -12.0)
	var row := _grid(box, 2)
	if inv != "" and world._faction_alive(inv):
		var rf: Dictionary = map.faction(inv)
		_btn(row, "İSYANA KATIL (%s)" % str(rf.name), func():
			_join_rebels(inv)
			_close_panel(), 420.0)
	_btn(row, "TAMAM", _close_panel, 200.0)


func _join_rebels(fid: String) -> void:
	var s: Dictionary = GameState.sefer
	var parent: String = str(map.faction(fid).get("parent", ""))
	if not fid in s.allies:
		s.allies.append(fid)
	s.rel[fid] = 80
	if parent != "":
		s.rel[parent] = -60
		s.allies.erase(parent)
	s.fame = int(s.fame) + 5
	toast("%s ile birliktesin. %s artık düşmanın." % [str(map.faction(fid).name), str(map.faction(parent).name)])


# ------------------------------------------------------------------ kahraman ve ordu
func _hero_panel() -> void:
	Sfx.click()
	if panel:
		return
	var s: Dictionary = GameState.sefer
	var h: Dictionary = s.hero
	var box := _card(UI.GOLD, 1040.0)
	box.add_child(UI.label(("%s %s" % [str(h.name), str(GameData.NATIONS.get(str(s.get("nation", "tr")), GameData.NATIONS.tr)[3])]).strip_edges().to_upper(), 40, UI.CREAM, true, true))
	var need := 100 * int(h.level)
	box.add_child(UI.label("Seviye %d   ·   Tecrübe %d/%d   ·   Şöhret %d   ·   Dağıtılacak puan: %d" % [int(h.level), int(h.xp), need, int(s.fame), int(h.points)], 20, UI.GOLD, true))
	box.add_child(UI.label("Onur %d   ·   (onurun arttıkça ordun büyür; yağma, haraç ve ihanet onuru düşürür)" % int(h.get("onur", 10)), 18, Color(0.9, 0.85, 0.72), true))
	if str(s.get("liege", "")) != "":
		box.add_child(UI.label("Biat ettiğin hükümdar: %s (%s)" % [str(map.faction(s.liege).ruler), str(map.faction(s.liege).name)], 18, UI.GOLD, true))
	var fl := _followers()
	var arow := _grid(box, 2)
	if fl.is_empty():
		_btn(arow, "MÜTTEFİK ORDULARINI ÇAĞIR", func():
			var n := _call_allies()
			toast("%d müttefik ordusu yanına geliyor." % n if n > 0 else "Yakında çağırabileceğin müttefik ordusu yok (dost ya da biat ettiğin devletin komutanları).")
			_close_panel(), 470.0)
	else:
		_btn(arow, "MÜTTEFİKLERİ SERBEST BIRAK (%d ordu, %d asker)" % [fl.size(), _ally_strength()], func():
			for l in fl:
				l.follow = false
			toast("Müttefik orduları kendi yollarına gitti.")
			_close_panel(), 470.0)
	var row := _grid(box, 3)
	for pair in [["guc", "Güç", "hasar ve can"], ["kilic", "Kılıç (savaş)", "vuruş ve savunma"], ["liderlik", "Liderlik", "ordu büyüklüğü"], ["binicilik", "Binicilik", "at hızı"], ["ikna", "İkna", "konuşmalarda ikna"]]:
		var k: String = pair[0]
		var b := _btn(row, "%s %d  +" % [pair[1], int(h[k])], func():
			if int(h.points) <= 0:
				toast("Puan yok. Savaşlarda tecrübe kazan."); return
			h.points = int(h.points) - 1
			h[k] = int(h[k]) + 1
			_close_panel(); _hero_panel(), 320.0)
		b.tooltip_text = pair[2]
	var g: Dictionary = h.gear
	_text(box, "Teçhizat: %s · %s · %s · %s" % [GameData.GEAR.silah[int(g.silah)][0], GameData.GEAR.zirh[int(g.zirh)][0], GameData.GEAR.kalkan[int(g.kalkan)][0], GameData.GEAR.at[int(g.at)][0]], 19)
	_text(box, "Ordu (%d/%d): %s" % [GameData.army_total(s.army), GameState.army_cap(), GameData.army_text(s.army)], 19)
	var vl := _vet_levels()
	var vt: Array = []
	for k in GameData.ORDER:
		if int(s.army.get(k, 0)) > 0:
			vt.append("%s %s" % [str(GameData.UNITS[k][3]).split(" ")[0], "★".repeat(int(vl.get(k, 0))) if int(vl.get(k, 0)) > 0 else "acemi"])
	_text(box, "Kıdem: " + " · ".join(vt), 17, Color(0.85, 0.8, 0.7))
	if not s.merc.is_empty():
		_text(box, "Paralı askerlik: %s (bitiş: gün %d, yılda %d altın)" % [str(map.faction(s.merc.fid).name), int(s.merc.until), int(s.merc.pay)], 17, UI.GOLD)
	var year := GameState.year_of(int(s.day))
	var next := ""
	for t in GameData.TECH:
		if int(t.year) > year:
			next = "Sıradaki gelişme: %s (%d)" % [t.title, int(t.year)]
			break
	_text(box, "Yıl %d.  %s" % [year, next], 19, Color(0.85, 0.8, 0.7))
	var crow := _grid(box, 2)
	_btn(crow, "SANDIK / SİLAHLARIM", func(): _close_panel(); _chest_panel(), 300.0)
	var mk: String = str(h.get("melee", "kilic"))
	crow.add_child(UI.label("Kuşanılan: %s" % str(GameData.HERO_WEAPONS.get(mk, GameData.HERO_WEAPONS.kilic)[0]), 18, UI.GOLD))
	_btn(box, "KAPAT", _close_panel, 200.0)


func _check_tech() -> void:
	if panel:
		return
	var s: Dictionary = GameState.sefer
	var year := GameState.year_of(int(s.day))
	for t in GameData.TECH:
		if int(t.year) <= year and not (t.id in s.tech_seen):
			s.tech_seen.append(t.id)
			if t.id == "baslangic":
				continue
			var box := _card(UI.GOLD)
			box.add_child(UI.label("YIL %d · %s" % [int(t.year), str(t.title).to_upper()], 34, UI.CREAM, true, true))
			_text(box, str(t.text), 22)
			_btn(box, "TAMAM", _close_panel, 200.0)
			Sfx.play("war_horn", -10.0)
			return


# ------------------------------------------------------------------ haritadaki birlikler
func _spawn_party(kind: String, fid: String, n: int, at: Vector3) -> int:
	var mp := MapParty.new()
	add_child(mp)
	var c := map.cell_pos(map._nearest_land(map.cell_of(at)))
	mp.setup(map, kind, fid, n, c, _next_pid)
	_next_pid += 1
	parties.append(mp)
	return mp.pid


func _spawn_parties() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(GameState.sefer.day) * 31 + 7
	# her devletin hükümdarı ve komutanları (onura göre ordu büyüklüğü)
	world.spawn_lord_parties()
	# kervanlar ve büyüklü küçüklü eşkıyalar
	for p in [[29.5, 39.4], [31.5, 38.3], [33.5, 39.5], [27.5, 38.5], [24.0, 42.0], [37.5, 37.0], [35.5, 41.0], [22.5, 39.5]]:
		_spawn_party("kervan", "ceneviz" if p[0] < 28 else "selcuk", rng.randi_range(6, 14), map.to_world(p[0], p[1]))
	for p in [[30.9, 39.9, 12], [28.8, 39.0, 18], [32.2, 38.8, 30], [34.5, 40.4, 14], [26.0, 41.2, 35], [36.5, 38.5, 50], [23.0, 41.5, 22], [40.0, 39.0, 55], [33.0, 37.2, 16]]:
		_spawn_party("eskiya", "eskiya", rng.randi_range(int(p[2] * 0.8), int(p[2] * 1.2)), map.to_world(p[0], p[1]))


func _spawn_lord(l: Dictionary) -> void:
	if _lord_party.has(int(l.id)) and is_instance_valid(_lord_party[int(l.id)]):
		return
	var at := Vector3(float(l.x), 0, float(l.z))
	var pid := _spawn_party("ordu", str(l.fid), int(l.size), at)
	for mp in parties:
		if mp.pid == pid:
			mp.set_lord(l, world.pick_lord_goal)
			_lord_party[int(l.id)] = mp


func refresh_lord(l: Dictionary) -> void:
	var mp = _lord_party.get(int(l.id))
	if mp == null or not is_instance_valid(mp):
		return
	if int(l.size) <= 0:
		parties.erase(mp)
		mp.queue_free()
		_lord_party.erase(int(l.id))
		return
	mp.refresh_label()


func city_index(nm: String) -> int:
	for i in map.cities.size():
		if map.cities[i].name == nm:
			return i
	return -1


func near_player_faction(fid: String) -> bool:
	for c in map.cities:
		if c.owner == fid and c.pos.distance_to(party.position) < 120.0:
			return true
	return false


var _pframe := 0

func _update_parties(delta: float) -> void:
	_encounter_cd -= delta
	var my := GameData.army_total(GameState.sefer.army)
	_pframe += 1
	for mp in parties.duplicate():
		if not is_instance_valid(mp):
			parties.erase(mp)
			continue
		var d := Vector2(mp.position.x - party.position.x, mp.position.z - party.position.z).length()
		# uzaktaki birlikler 4 karede bir (4 kat adımla) güncellenir: görünmezler, ama hareket ederler
		var far: bool = d > 60.0 and Vector2(mp.position.x - cam_focus.x, mp.position.z - cam_focus.z).length() > cam_dist * 1.2
		if far and (int(mp.pid) + _pframe) % 4 != 0:
			continue
		var hostile: bool = world.hostile(mp.faction, "kayi") and mp.kind != "kervan"
		var chase: bool = hostile and d < 14.0 and mp.size >= my * 1.25 and _encounter_cd <= 0.0
		mp.step(delta * (4.0 if far else 1.0), party.position, chase)
		mp.set_near(d < 70.0 and cam_dist < 100.0 or d < 25.0)
		mp._label.visible = cam_dist < 55.0 or d < 6.0
		# kuşatma: komutan düşman şehre vardı
		if mp.siege_city >= 0 and mp.path_i >= mp.path.size() and not mp.lord.is_empty():
			var ci: int = mp.siege_city
			mp.siege_city = -1
			if mp.position.distance_to(map.cities[ci].pos) < 4.0:
				world.siege(mp.lord, ci)
		# sadece düşmanlar kendiliğinden üstüne gelir; tüccar ve dostlarla ancak sen gidersen görüşürsün
		if d < 2.2 and _target_pid == mp.pid and not hostile:
			path_i = path.size()
		if d < 1.8 and _encounter_cd <= 0.0 and (hostile or _target_pid == mp.pid):
			_target_pid = -1
			_encounter_cd = 4.0
			_encounter(mp)
			return
	# ordular arası çarpışmalar (yarım saniyede bir)
	_war_t -= delta
	if _war_t > 0.0:
		return
	_war_t = 0.5
	var ps: Array = parties.filter(func(m): return is_instance_valid(m) and m.kind != "kervan")
	# yakın çiftleri ızgarayla bul (herkesi herkesle karşılaştırmak yerine)
	var grid := {}
	for m in ps:
		var key := Vector2i(int(floor(m.position.x / 2.0)), int(floor(m.position.z / 2.0)))
		if not grid.has(key):
			grid[key] = []
		grid[key].append(m)
	var pairs: Array = []
	for key in grid:
		for ox in [0, 1]:
			for oz in [-1, 0, 1]:
				if ox == 0 and oz == -1:
					continue
				var k2: Vector2i = key + Vector2i(ox, oz)
				if not grid.has(k2):
					continue
				var A: Array = grid[key]
				var B: Array = grid[k2]
				for ia in A.size():
					for ib in B.size():
						if k2 == key and ib <= ia:
							continue
						pairs.append([A[ia], B[ib]])
	for pr in pairs:
		var a: MapParty = pr[0]
		var b: MapParty = pr[1]
		if true:
			if not is_instance_valid(a) or not is_instance_valid(b):
				continue
			if absf(a.position.x - b.position.x) > 2.0 or absf(a.position.z - b.position.z) > 2.0:
				continue
			if not world.hostile(a.faction, b.faction):
				continue
			if not a.lord.is_empty() and not b.lord.is_empty():
				world.lord_battle(a.lord, b.lord)
			elif a.kind == "eskiya" and b.kind == "eskiya":
				continue
			else:
				# komutan eşkıyayı dağıtır
				var bandit: MapParty = a if a.kind == "eskiya" else b
				var other: MapParty = b if bandit == a else a
				if other.size > bandit.size:
					if not other.lord.is_empty():
						other.lord.size = maxi(1, int(other.lord.size) - bandit.size / 4)
						refresh_lord(other.lord)
					parties.erase(bandit)
					bandit.queue_free()


## Haritada biriyle karşılaşma: karşına komutan, tüccar ya da eşkıya reisi çıkar
func _encounter(mp: MapParty) -> void:
	path_i = path.size()
	_marker.visible = false
	var s: Dictionary = GameState.sefer
	var my := GameData.army_total(s.army)
	var ratio := float(my) / maxf(float(mp.size), 1.0)
	match mp.kind:
		"kervan":
			var ft: Dictionary = map.faction(mp.faction)
			var t := _talk({"name": "Tüccar %s" % _person_name(str(ft.lang), mp.pid * 13), "fid": mp.faction, "seed": mp.pid * 13, "weapon": "",
				"title": "Tüccar kervanı · %d muhafız" % mp.size, "say": "Malımız bol, yolumuz uzun. Alışveriş edelim mi?"})
			var price := [14]
			var ch := _chance(20 + rel(mp.faction) / 4.0)
			_opt(t, "ERZAK AL (15 gün · %d altın)" % price[0], func():
				if int(s.gold) < price[0]:
					toast("Altının yetmiyor."); return
				s.gold = int(s.gold) - price[0]
				s.food = int(s.food) + 15
				_update_hud()
				t.say.text = UI.tr_("“Hayırlı olsun %s.”" % _lordw()))
			_opt(t, "İKNA: Pazarlık et (%%%d)" % ch, func():
				if _roll(ch):
					price[0] = 7
					t.say.text = UI.tr_("“Peki peki... Senin hatırına yarı fiyatına.”")
				else:
					t.say.text = UI.tr_("“Bu fiyatın altına inersem ben aç kalırım.”"))
			_opt(t, "KERVANI YAĞMALA (onur -5)", func():
				_honor(-5)
				_battle_party(mp, true))
			_opt(t, "UZAKLAŞ", func(): _encounter_cd = 6.0; _close_panel())
		"eskiya":
			var t2 := _talk({"name": "%s · reis %s" % [mp.title, _person_name("tr", mp.pid * 7)], "fid": "eskiya", "seed": mp.pid * 7, "lang": "tr", "tier": "h",
				"outfit": "turk_medieval", "weapon": "axe", "title": "%d eşkıya   ·   Senin ordun: %d" % [mp.size, my],
				"greet": "Malını bırak, canını al git!", "say": ""})
			_opt(t2, "SAVAŞ", func(): _battle_party(mp, false))
			_opt(t2, "HARAÇ VER (40 altın)", func():
				if int(s.gold) < 40:
					toast("Altının yetmiyor."); return
				s.gold = int(s.gold) - 40
				_encounter_cd = 15.0
				toast("Eşkıyalar altını alıp çekildi.")
				_close_panel())
			var ch3 := _chance(-10 + ratio * 15.0)
			_opt(t2, "İKNA: Bana katılın (%%%d)" % ch3, func():
				if _roll(ch3):
					var n: int = mini(mp.size / 2, GameState.army_cap() - GameData.army_total(s.army))
					s.army.yaya = int(s.army.get("yaya", 0)) + maxi(0, n)
					_honor(-1)
					parties.erase(mp)
					mp.queue_free()
					t2.say.text = UI.tr_("“Senin sancağın altında yağma daha bereketli olur. Peki, %d adamım seninle.”" % maxi(0, n))
					_update_hud()
				else:
					t2.say.text = UI.tr_("“Bize emir veren tek kişi reisimizdir!”"))
			_opt(t2, "UZAKLAŞ", func():
				_encounter_cd = 6.0
				if mp.chasing:
					s.food = maxi(0, int(s.food) - 3)
					toast("Kaçarken erzağın bir kısmını bıraktın.")
				_close_panel())
		_:
			_lord_talk(mp)


func _lord_talk(mp: MapParty) -> void:
	var s: Dictionary = GameState.sefer
	var l: Dictionary = mp.lord
	var f: Dictionary = map.faction(mp.faction)
	var my := GameData.army_total(s.army)
	var hostile := world.hostile(mp.faction, "kayi")
	var rank: String = {"hukumdar": "%s hükümdarı" % str(f.name), "asi": "%s lideri" % str(f.name)}.get(str(l.get("rank", "")), "%s komutanı" % str(f.name))
	var say := "Düşman sancağı! Kılıcını çek %s!" % str(s.hero.name) if hostile else "Selam %s. Yolun açık olsun." % _hn()
	if str(l.get("rank", "")) == "asi" and not hostile:
		say = "Zalim efendimize karşı ayaklandık. Yanımızda savaşacak yiğitlere kapımız açık, %s." % _hn()
	var t := _talk({"name": str(mp.title), "fid": mp.faction, "seed": int(l.get("id", mp.pid)) * 31, "weapon": "sword",
		"title": "%s · Onur %d · %d asker · Kıdem %d   ·   Senin ordun: %d" % [rank, int(l.get("honor", 50)), mp.size, int(l.get("vet", 1)), my], "say": say})
	if hostile:
		_opt(t, "SAVAŞ", func(): _battle_party(mp, false))
		var ch := _chance(-5 + (float(my) / maxf(mp.size, 1.0) - 1.0) * 30.0 - int(l.get("honor", 50)) / 5.0)
		_opt(t, "İKNA: Savaşmadan çekil (%%%d)" % ch, func():
			if _roll(ch):
				_encounter_cd = 20.0
				mp._wait = 0.0
				mp.path = map.find_path(mp.position, mp.position + (mp.position - party.position).normalized() * 25.0)
				mp.path_i = 0
				_honor(1)
				t.say.text = UI.tr_("“Bugün kan dökülmesin. Ama yollarımız yine kesişecek.”")
			else:
				t.say.text = UI.tr_("“Sözlerin beni korkutmaz. Kılıçlar konuşsun!”"))
		_opt(t, "UZAKLAŞ", func():
			_encounter_cd = 6.0
			if mp.chasing:
				s.food = maxi(0, int(s.food) - 3)
				toast("Kaçarken erzağın bir kısmını bıraktın.")
			_close_panel())
	else:
		if str(l.get("rank", "")) == "asi" and not mp.faction in s.allies:
			_opt(t, "İSYANA KATIL (onur -2)", func():
				_join_rebels(mp.faction)
				_honor(-2)
				t.say.text = UI.tr_("“Kılıcın bizimle! Taht bizim olacak.”"))
		_opt(t, "Haber sor", func(): t.say.text = UI.tr_(_news_text(mp.faction)))
		_opt(t, "SALDIR (savaş ilanı, onur -3)", func():
			_honor(-3)
			_battle_party(mp, false))
		_opt(t, "AYRIL", func(): _encounter_cd = 6.0; _close_panel())


# ------------------------------------------------------------------ savaşa geçiş
func _confirm_attack_city(ci: int) -> void:
	var c: Dictionary = map.cities[ci]
	if not at_war(c.owner):
		add_rel(c.owner, -200)
		GameState.sefer.allies.erase(c.owner)
		_honor(-3)
	_prebattle({"target": {"type": "city", "idx": ci}, "fid": c.owner, "n": world.garrison(ci), "title": "%s önünde" % c.name,
		"goal": "Kazanırsan %s senin olur." % c.name, "win": "%s düştü! Sancağımız surlarda dalgalanıyor." % c.name,
		"lose": "%s önünde bozguna uğradık." % c.name, "fname": "", "honor": 40.0, "vet": 1.0, "defend": true})


func _battle_party(mp: MapParty, plunder_caravan: bool) -> void:
	var fid: String = mp.faction
	if fid != "eskiya" and not at_war(fid):
		add_rel(fid, -200 if not plunder_caravan else -40)
		world.add_unrest(fid, 2.0)
	var fac := "bizans" if fid == "eskiya" else fid
	var hon := float(mp.lord.get("honor", 30)) if not mp.lord.is_empty() else (20.0 if fid == "eskiya" else 25.0)
	var vet := float(mp.lord.get("vet", 1)) if not mp.lord.is_empty() else 0.5
	_prebattle({"target": {"type": "party", "pid": mp.pid, "caravan": plunder_caravan}, "fid": fac, "n": mp.size, "title": mp.title,
		"goal": "Kazanırsan ganimet senin.", "win": "%s dağıtıldı!" % mp.title, "lose": "%s bizi geri püskürttü." % mp.title,
		"fname": "Eşkıyalar" if fid == "eskiya" else "", "honor": hon, "vet": vet, "defend": false})


## Savaştan önce: katıl, izle ya da sonucu hesapla
func _prebattle(sp: Dictionary) -> void:
	var s: Dictionary = GameState.sefer
	var f: Dictionary = map.faction(str(sp.fid))
	var lang: String = "tr" if str(sp.fname) == "Eşkıyalar" else str(f.lang)
	var year := GameState.year_of(int(s.day))
	sp.enemy_army = GameData.enemy_mix(lang, int(sp.n), year)
	sp.lang = lang
	var box := _card(Color.html(f.color) if str(sp.fname) == "" else Color(0.4, 0.4, 0.4), 1040.0)
	box.add_child(UI.label(UI.tr_(str(sp.title)).to_upper(), 40, UI.CREAM, true, true))
	var en_parts: Array = []
	for k in sp.enemy_army:
		if int(sp.enemy_army[k]) > 0:
			var nm: String = {"e_inf": "kılıçlı", "e_axe": "baltacı", "e_spear": "mızraklı", "e_archer": "okçu", "e_xbow": "arbaletçi", "e_cav": "atlı", "e_knight": "ağır atlı", "e_hbow": "atlı okçu", "e_musket": "tüfekli", "e_cannon": "top"}.get(k, k)
			en_parts.append("%s %d" % [nm, int(sp.enemy_army[k])])
	_text(box, "Düşman (%s): %d asker · onur %d · kıdem %d\n%s" % [str(sp.fname) if str(sp.fname) != "" else str(f.name), int(sp.n), int(sp.honor), int(sp.vet), " · ".join(en_parts)], 20, Color(1, 0.8, 0.7))
	_text(box, "Senin ordun (%d): %s" % [GameData.army_total(s.army), GameData.army_text(s.army)], 20)
	if _ally_strength() > 0:
		_text(box, "Yanındaki müttefikler: %d asker" % _ally_strength(), 20, Color(0.7, 1.0, 0.7))
	var est := _auto_strengths(sp)
	# kuşatma mı, huruç mu, gece mi
	sp.night = randf() < 0.2
	sp.siege = false
	sp.near_town = false
	if str(sp.target.get("type", "")) == "city":
		var cc: Dictionary = map.cities[int(sp.target.idx)]
		sp.near_town = true
		if cc.kind in ["sehir", "hisar"]:
			sp.siege = true
			sp.wall = "stone" if (cc.kind == "sehir" or int(cc.size) >= 2) else "wood"
			if est.y >= est.x * 0.95 and randf() < 0.5:
				sp.siege = false
				_text(box, "Düşman huruç yaptı! Surların önünde meydan savaşı olacak.", 20, Color(1, 0.7, 0.4))
			else:
				_text(box, "Kuşatma: %s sur. Mancınık ve topların önce surda gedik açmalı; gedik açılmadan hücum edemezsin." % ("taş" if sp.wall == "stone" else "ahşap"), 19, Color(1, 0.85, 0.6))
	if sp.night:
		_text(box, "Gece savaşı: meşaleler yanıyor, okçular alevli ok atacak.", 19, Color(0.7, 0.8, 1.0))
	var pct := int(100.0 * pow(est.x, 1.3) / maxf(pow(est.x, 1.3) + pow(est.y, 1.3), 0.001))
	_text(box, "Tahmini kazanma şansı: %%%d" % pct, 22, UI.GOLD)
	var row := _grid(box, 2)
	_btn(row, "SAVAŞA KATIL", func(): _start_battle(sp, false), 440.0)
	_btn(row, "İZLE (yapay zekâ savaşsın)", func(): _start_battle(sp, true), 440.0)
	_btn(row, "SONUCU HESAPLA", func(): _auto_resolve(sp), 440.0)
	_btn(row, "GERİ ÇEKİL", func(): _encounter_cd = 6.0; _close_panel(), 440.0)


func _vet_levels() -> Dictionary:
	var out := {}
	var v: Dictionary = GameState.sefer.get("vet", {})
	for k in v:
		out[k] = mini(5, int(v[k]) / 40)
	return out


func _start_battle(sp: Dictionary, watch: bool) -> void:
	var f: Dictionary = map.faction(str(sp.fid))
	var s: Dictionary = GameState.sefer
	s.pos = [party.position.x, party.position.z]
	s.last_enemy = str(sp.fid)
	GameState.save_sefer()
	var eskiya: bool = str(sp.fname) == "Eşkıyalar"
	GameState.pending_battle = {
		"target": sp.target, "faction": sp.fid, "faction_name": str(sp.fname) if eskiya else str(f.name),
		"outfit": "turk_medieval" if eskiya else str(f.outfit), "lang": str(sp.lang),
		"enemy": int(sp.n), "enemy_army": sp.enemy_army, "army": _army_with_allies(), "hero": GameState.hero_stats(),
		"title": sp.title, "goal": sp.goal, "win_text": sp.win, "lose_text": sp.lose,
		"watch": watch, "vet": _vet_levels(), "year": GameState.year_of(int(s.day)),
		"biome": _battle_biome(party.position),
		"siege": sp.get("siege", false), "wall": sp.get("wall", "wood"), "night": sp.get("night", false), "near_town": sp.get("near_town", false),
	}
	Sfx.stop_world()
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


## Savaş alanı: bulunduğun yere ve mevsime göre ova (yeşil, karlı, çöl, kuru bozkır) ya da sahil
func _battle_biome(p: Vector3) -> String:
	var lat: float = map.lat1 - (p.z + map.size.y * 0.5) / map.k
	var ix := clampi(int(p.x + map.size.x * 0.5), 0, map.gw - 1)
	var iz := clampi(int(p.z + map.size.y * 0.5), 0, map.gh - 1)
	var g: float = map.green[iz * map.gw + ix] / 255.0
	var h: float = map.height_at(p.x, p.z)
	var season := GameState.season_of(int(GameState.sefer.day))
	var sea := 0
	for dx in [-3, 0, 3]:
		for dz in [-3, 0, 3]:
			if not map.is_land(p.x + dx, p.z + dz):
				sea += 1
	if g < 0.14 and lat < 36.5:
		return "col"
	if h > 5.0 or (season == 3 and (lat > 37.0 or h > 2.5)):
		return "kar"
	if sea >= 3:
		return "sahil"
	if g >= 0.45:
		return "yesil"
	return "bozkir" if season in [1, 2] or g < 0.3 else "yesil"


## Güçler: x bizim, y düşman
func _auto_strengths(sp: Dictionary) -> Vector2:
	var s: Dictionary = GameState.sefer
	var vl := _vet_levels()
	var a := 0.0
	for k in s.army:
		var u: Array = GameData.UNITS.get(k, GameData.UNITS.yaya)
		var mul: float = 3.0 if str(u[0]) == "cannon" else 1.0
		a += int(s.army[k]) * float(u[2]) * mul * (1.0 + 0.07 * int(vl.get(k, 0)))
	var h: Dictionary = s.hero
	a += 3.0 + int(h.level) * 2.0 + int(h.get("kilic", 1)) * 2.0 + int(h.guc) * 1.5
	a *= 1.0 + int(h.get("onur", 10)) / 400.0 + (int(h.liderlik) - 1) * 0.02
	a += _ally_strength() * 1.1
	var b := 0.0
	for k in sp.enemy_army:
		var e: Array = GameData.ENEMY_UNITS.get(k, GameData.ENEMY_UNITS.e_inf)
		b += int(sp.enemy_army[k]) * float(e[1]) * (3.0 if str(e[0]) == "cannon" else 1.0)
	b *= (1.0 + 0.07 * float(sp.vet)) * (1.0 + float(sp.honor) / 400.0)
	if sp.get("defend", false):
		b *= 1.2
	return Vector2(a, b)


## Otomatik savaş: ordu büyüklüğü, onur ve kıdeme göre sonuç
func _auto_resolve(sp: Dictionary) -> void:
	var s: Dictionary = GameState.sefer
	var st := _auto_strengths(sp)
	var r := world.clash(st.x, st.y)
	GameState.sefer.last_enemy = str(sp.fid)
	var win: bool = r.a_win
	var my_total := GameData.army_total(s.army)
	var lose_n := int(round(my_total * float(r.a_loss)))
	var lost := {}
	var keys: Array = s.army.keys().filter(func(k): return int(s.army[k]) > 0)
	for i in lose_n:
		if keys.is_empty():
			break
		var k: String = keys[randi() % keys.size()]
		lost[k] = int(lost.get(k, 0)) + 1
		if int(lost[k]) >= int(s.army[k]):
			keys.erase(k)
	var kills := int(round(int(sp.n) * float(r.b_loss)))
	var prisoners := {}
	if win:
		for k in sp.enemy_army:
			var e: Array = GameData.ENEMY_UNITS.get(k, GameData.ENEMY_UNITS.e_inf)
			if str(e[0]) == "cannon":
				continue
			var pn := int(int(sp.enemy_army[k]) * 0.2)
			if pn > 0:
				prisoners[str(e[3])] = int(prisoners.get(str(e[3]), 0)) + pn
	var res := {"win": win, "target": sp.target, "lost": lost, "prisoners": prisoners, "kills": kills,
		"hero_kills": 0, "prisoner_action": "fidye", "plunder": false}
	var box := _card(UI.GOLD if win else Color(0.6, 0.2, 0.15))
	box.add_child(UI.label("ZAFER" if win else "BOZGUN", 52, UI.CREAM, true, true))
	var ln: Array = []
	for k in lost:
		ln.append("%s %d" % [str(GameData.UNITS[k][3]).split(" ")[0], int(lost[k])])
	_text(box, "%s\nDüşen düşman: %d   ·   Kaybımız: %d %s" % [str(sp.win) if win else str(sp.lose), kills, lose_n, ("(" + ", ".join(ln) + ")") if ln.size() > 0 else ""], 21)
	var info := _text(box, "", 19, UI.GOLD)
	var refresh := func():
		var a: String = {"kat": "Esirler orduna katılacak.", "fidye": "Esirler fidye için tutulacak.", "birak": "Esirler serbest bırakılacak (+onur)."}[res.prisoner_action]
		var b2 := ""
		if str(res.target.get("type", "")) == "city":
			b2 = "  Şehir yağmalanacak (onur -6)." if res.plunder else "  Şehir korunacak (+onur)."
		info.text = UI.tr_(a + b2)
	if win:
		var pc := 0
		for k in prisoners:
			pc += int(prisoners[k])
		if pc > 0:
			_text(box, "Esir düşen düşman askeri: %d" % pc, 20)
			var row := _grid(box, 3)
			for pair in [["ORDUYA KAT", "kat"], ["FİDYE İSTE", "fidye"], ["SERBEST BIRAK", "birak"]]:
				var v: String = pair[1]
				_btn(row, pair[0], func(): res.prisoner_action = v; refresh.call(), 290.0)
		if str(sp.target.get("type", "")) == "city":
			var row2 := _grid(box, 2)
			_btn(row2, "YAĞMALA", func(): res.plunder = true; refresh.call(), 290.0)
			_btn(row2, "ŞEHRİ KORU", func(): res.plunder = false; refresh.call(), 290.0)
		refresh.call()
	_btn(box, "DEVAM", func():
		_close_panel()
		GameState.battle_result = res
		_apply_battle_result()
		map.refresh_owners()
		_update_hud(), 260.0)


func _apply_battle_result() -> void:
	var r: Dictionary = GameState.battle_result
	if r.is_empty():
		return
	GameState.battle_result = {}
	var s: Dictionary = GameState.sefer
	if r.win:
		_liege_reward(str(s.get("last_enemy", "")))
		var sm: Dictionary = s.get("summon", {})
		if not sm.is_empty() and str(r.target.get("type", "")) == "city" and int(r.target.get("idx", -1)) == int(sm.ci):
			add_rel(str(sm.fid), 15)
			s.fame = int(s.fame) + 6
			s.summon = {}
	var ally_lost := 0
	for k in r.get("lost", {}):
		if str(k).begins_with("m_"):
			ally_lost += int(r.lost[k])
			continue
		var lk: int = mini(int(r.lost[k]), int(s.army.get(k, 0)))
		s.army[k] = maxi(0, int(s.army.get(k, 0)) - lk)
		# M&B gibi: düşenlerin yarısı yaralı, günler içinde iyileşip orduya döner
		var wd: Dictionary = s.get("wounded", {})
		wd[k] = int(wd.get(k, 0)) + int(round(lk * 0.5))
		s.wounded = wd
	# şehir saldırısı: garnizon kayıpları kalıcı, düşenlerin bir kısmı yaralı (25+12 gibi)
	if str(r.target.get("type", "")) == "city" and not r.win:
		var tci: int = int(r.target.idx)
		var kk: int = int(r.get("kills", 0))
		var g0: int = world.garrison(tci)
		world.set_garrison(tci, g0 - kk)
		world.add_garrison_wounded(tci, int(kk * 0.6))
	if ally_lost > 0:
		var fl := _followers()
		for l in fl:
			l.size = maxi(1, int(l.size) - ally_lost / maxi(1, fl.size()))
			refresh_lord(l)
	var msgs: Array = []
	# birliklerin kıdemi: savaştan sağ çıkan türler tecrübe kazanır
	if not s.has("vet"):
		s.vet = {}
	for k in s.army:
		if int(s.army[k]) > 0 and not str(k).begins_with("m_"):
			s.vet[k] = int(s.vet.get(k, 0)) + (15 if r.win else 6)
	# kahraman tecrübesi
	var h: Dictionary = s.hero
	h.xp = int(h.xp) + int(r.get("kills", 0)) * 6 + int(r.get("hero_kills", 0)) * 10 + (60 if r.win else 15)
	while int(h.xp) >= 100 * int(h.level):
		h.xp = int(h.xp) - 100 * int(h.level)
		h.level = int(h.level) + 1
		h.points = int(h.points) + 1
		msgs.append("Seviye atladın! (KAHRAMAN ekranında puan dağıt)")
	if r.win:
		var tg: Dictionary = r.target
		s.fame = int(s.fame) + 6
		if str(tg.get("type", "")) == "city":
			var ci: int = int(tg.idx)
			var c: Dictionary = map.cities[ci]
			var old_owner: String = c.owner
			c.owner = "kayi"
			s.owners[c.name] = "kayi"
			world.add_unrest(old_owner, 12.0)
			world.set_garrison(ci, int(world.garrison_default(ci) * 0.35) + GameData.army_total(s.army) / 6)
			var loot := 40 + int(c.size) * 30
			if r.get("plunder", false):
				loot *= 3
				s.food = int(s.food) + 20
				_honor(-6)
				add_rel(old_owner, -20)
				for f in map.factions:
					if str(f.lang) == "tr" and f.id != "kayi":
						add_rel(f.id, -3)
				msgs.append("%s yağmalandı: %d altın, 20 erzak." % [c.name, loot])
			else:
				s.fame = int(s.fame) + 8 + int(c.size) * 4
				_honor(2)
				msgs.append("%s artık senin! Ganimet: %d altın." % [c.name, loot])
			s.gold = int(s.gold) + loot
		elif str(tg.get("type", "")) == "party":
			var loot2 := 30
			for mp in parties:
				if is_instance_valid(mp) and mp.pid == int(tg.pid):
					loot2 = 8 + mp.size * (4 if mp.kind == "kervan" else 2)
					if not mp.lord.is_empty():
						# komutan yenildi: ordusu dağıldı, bir süre sonra başkentte yeniden toplanır
						mp.lord.size = 0
						mp.lord.dead = int(s.day) + 10
						world.add_unrest(mp.faction, 6.0)
						s.fame = int(s.fame) + 4 + int(mp.lord.honor) / 10
						_honor(1)
						msgs.append("%s yenildi!" % str(mp.lord.name))
						_lord_party.erase(int(mp.lord.id))
					elif mp.kind == "eskiya":
						_honor(1)
					parties.erase(mp)
					mp.queue_free()
			s.gold = int(s.gold) + loot2
			msgs.append("Ganimet: %d altın." % loot2)
			if not s.quest.is_empty() and str(s.quest.get("type", "eskiya")) == "eskiya" and int(s.quest.get("party", -1)) == int(tg.pid):
				s.gold = int(s.gold) + int(s.quest.reward)
				add_rel(str(s.quest.faction), 25)
				s.fame = int(s.fame) + 8
				msgs.append("Görev tamam! %d altın ödül, dostluk arttı." % int(s.quest.reward))
				s.quest = {}
		# esirler
		var pc := 0
		for k in r.get("prisoners", {}):
			pc += int(r.prisoners[k])
		if pc > 0:
			match str(r.get("prisoner_action", "fidye")):
				"kat":
					var room: int = GameState.army_cap() - GameData.army_total(s.army)
					var added := 0
					for k in r.prisoners:
						var n := mini(int(r.prisoners[k]), room - added)
						if n > 0:
							s.army[k] = int(s.army.get(k, 0)) + n
							added += n
					msgs.append("%d esir orduna katıldı." % added)
				"birak":
					s.fame = int(s.fame) + pc / 2
					_honor(3)
					msgs.append("Esirleri serbest bıraktın; adın cömertlikle anılıyor.")
				_:
					s.prisoners = int(s.prisoners) + pc
					msgs.append("%d esir alındı (pazarda fidye karşılığı bırakabilirsin)." % pc)
	else:
		msgs.append("Bozgun... Ordu toparlanmak için geri çekildi.")
	if GameData.army_total(s.army) < 3:
		s.army.yaya = int(s.army.get("yaya", 0)) + 3
	GameState.save_sefer()
	call_deferred("toast", "  ".join(msgs))



# ------------------------------------------------------------------ müttefik orduları ve biat
## Peşine takılan müttefik komutanlar
func _followers() -> Array:
	var out: Array = []
	for l in GameState.sefer.lords:
		if l.get("follow", false) and int(l.size) > 0:
			out.append(l)
	return out


func _ally_strength() -> int:
	var n := 0
	for l in _followers():
		if Vector2(float(l.x) - party.position.x, float(l.z) - party.position.z).length() < 15.0:
			n += int(l.size)
	return n


## Dost (ilişki 40+) ya da biat ettiğin devletlerin yakındaki komutanlarını yanına çağırır
func _call_allies() -> int:
	var s: Dictionary = GameState.sefer
	var n := 0
	for l in s.lords:
		var fid: String = l.fid
		if int(l.size) <= 0 or str(l.rank) == "hukumdar":
			continue
		if not (fid in s.allies or fid == s.get("liege", "")) or rel(fid) < 40:
			continue
		if Vector2(float(l.x) - party.position.x, float(l.z) - party.position.z).length() > 160.0:
			continue
		l.follow = true
		var mp = _lord_party.get(int(l.id))
		if mp and is_instance_valid(mp):
			mp._wait = 0.0
			mp.path = []
			mp.path_i = 0
		n += 1
		if n >= 3:
			break
	return n


## Hükümdarın ulağı: seni bir düşman şehri seferine çağırır
func summon(lg: String, ci: int) -> void:
	_offers.append({"type": "summon", "fid": lg, "ci": ci, "day": int(GameState.sefer.day)})
	_ticker_items.append("%s ulağı geldi: seni %s seferine çağırıyor (TEKLİF)" % [str(map.faction(lg).name), str(map.cities[ci].name)])
	_refresh_offer_btn()


## Biat ettiğin hükümdar zaferden sonra köy ya da şehir bağışlar
func _liege_reward(enemy: String) -> void:
	var s: Dictionary = GameState.sefer
	var lg: String = s.get("liege", "")
	if lg == "" or not world.hostile(lg, enemy) or randf() > 0.4:
		return
	var best := -1
	var bd := 1e9
	for i in map.cities.size():
		var c: Dictionary = map.cities[i]
		if c.owner == lg and c.kind in ["koy", "oba", "hisar"] and _capital_of.get(lg, -1) != i:
			var d: float = c.pos.distance_to(party.position)
			if d < bd:
				bd = d
				best = i
	if best < 0:
		return
	var city: Dictionary = map.cities[best]
	city.owner = "kayi"
	s.owners[city.name] = "kayi"
	s.fiefs.append(city.name)
	map.refresh_owners()
	news("%s sadakatini ödüllendirdi: %s artık senin dirliğin!" % [str(map.faction(lg).ruler), str(city.name)], "")



## Savaşa giden ordu: kendi askerlerin + yanındaki müttefik komutanların askerleri (m_ ile işaretli)
func _army_with_allies() -> Dictionary:
	var a: Dictionary = GameState.sefer.army.duplicate()
	var n := _ally_strength()
	if n > 0:
		a["m_yaya"] = int(n * 0.45)
		a["m_okcu"] = int(n * 0.25)
		a["m_mizrakli"] = int(n * 0.15)
		a["m_atli"] = n - int(n * 0.45) - int(n * 0.25) - int(n * 0.15)
	return a



# ------------------------------------------------------------------ liman ve gemi
var _ports_cache: Array = []

## Kıyıdaki şehir: etrafında deniz var
func is_port(ci: int) -> bool:
	if _ports_cache.is_empty():
		for i in map.cities.size():
			var p: Vector3 = map.cities[i].pos
			var sea := 0
			for dx in [-3, 0, 3]:
				for dz in [-3, 0, 3]:
					if not map.is_land(p.x + dx, p.z + dz):
						sea += 1
			if sea >= 2 and map.cities[i].kind != "oba":
				_ports_cache.append(i)
	return ci in _ports_cache


## Gemi kirala: başka bir limana ya da adaya geç
func _ship_panel(ci: int) -> void:
	var s: Dictionary = GameState.sefer
	var here: Vector3 = map.cities[ci].pos
	var box := _card(Color(0.3, 0.55, 0.8))
	box.add_child(UI.label("LİMAN · %s" % map.cities[ci].name, 36, UI.CREAM, true, true))
	_text(box, "Gemi kiralayıp ordunla başka bir limana ya da adaya geçebilirsin. Ücret ve yolculuk süresi uzaklığa göre. Altın: %d" % int(s.gold), 19)
	var list: Array = []
	for i in map.cities.size():
		if i == ci or not is_port(i):
			continue
		var c: Dictionary = map.cities[i]
		if at_war(c.owner):
			continue
		var d: float = here.distance_to(c.pos)
		if d < 12.0:
			continue
		list.append([d, i])
	list.sort_custom(func(a, b): return a[0] < b[0])
	var row := _grid(box, 2)
	var men := GameData.army_total(s.army)
	for e in list.slice(0, 16):
		var i: int = e[1]
		var d: float = e[0]
		var cost := int(15 + d * 0.5 + men * 0.4)
		var days := maxi(1, int(d / 30.0))
		var b := _btn(row, "%s  (%d altın, %d gün)" % [map.cities[i].name, cost, days], func():
			if int(s.gold) < cost:
				toast("Altının yetmiyor.")
				return
			s.gold = int(s.gold) - cost
			_close_panel()
			for k in days:
				_new_day()
				if panel:
					_close_panel()
			party.position = map.cities[i].pos + Vector3(1.2, 0, 0.8)
			party.position.y = map.height_at(party.position.x, party.position.z)
			cam_focus = party.position
			path = []
			path_i = 0
			s.pos = [party.position.x, party.position.z]
			Sfx.play("wave", -6.0)
			toast("%s limanına vardın." % map.cities[i].name)
			_update_hud(), 420.0)
		b.add_theme_font_size_override("font_size", 16)
	_btn(box, "GERİ", func(): _close_panel(); _arrive(ci), 200.0)



# ------------------------------------------------------------------ görevler
## Şehir ve hükümdarların verdiği çeşitli görevler: eşkıya avı, ulak, erzak, asker, haraç toplama
func _give_quest(fid: String, ci: int) -> String:
	var s: Dictionary = GameState.sefer
	if not s.quest.is_empty():
		return "Önce verdiğim işi bitir."
	var c: Dictionary = map.cities[ci]
	var kinds := ["eskiya", "ulak", "erzak", "asker", "haraç"]
	var k: String = kinds[randi() % kinds.size()]
	var reward := 60 + randi() % 80
	match k:
		"eskiya":
			var pid := _spawn_party("eskiya", "eskiya", 12 + randi() % 14, c.pos + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)))
			s.quest = {"type": "eskiya", "faction": fid, "party": pid, "reward": reward + 30, "from": c.name}
			return "Yollarımı eşkıyalar kesiyor. Onları yok et, %d altın ve dostluğumu kazan." % (reward + 30)
		"ulak":
			var tg := _near_city(ci, 25.0, 70.0)
			s.quest = {"type": "ulak", "faction": fid, "target": map.cities[tg].name, "reward": reward, "from": c.name}
			return "Bu mektubu %s şehrine ulaştır. Karşılığı %d altın." % [map.cities[tg].name, reward]
		"erzak":
			s.quest = {"type": "erzak", "faction": fid, "target": c.name, "need": 20, "reward": reward + 20, "from": c.name}
			return "Ambarlarımız boş. Bana 20 günlük erzak getir, %d altın vereyim." % (reward + 20)
		"asker":
			var need := 6 + randi() % 6
			s.quest = {"type": "asker", "faction": fid, "target": c.name, "need": need, "reward": reward + need * 8, "from": c.name}
			return "Muhafızlarımız az. Bana %d asker bırak, %d altın öderim." % [need, reward + need * 8]
		_:
			var tg2 := _near_city(ci, 10.0, 40.0)
			s.quest = {"type": "harac", "faction": fid, "target": map.cities[tg2].name, "back": c.name, "step": 0, "reward": reward + 40, "from": c.name}
			return "%s köylüleri vergisini ödemedi. Git topla, geri getir; %d altın senin." % [map.cities[tg2].name, reward + 40]


func _near_city(ci: int, dmin: float, dmax: float) -> int:
	var p: Vector3 = map.cities[ci].pos
	var cand: Array = []
	for i in map.cities.size():
		var d: float = map.cities[i].pos.distance_to(p)
		if i != ci and d > dmin and d < dmax:
			cand.append(i)
	if cand.is_empty():
		return (ci + 1) % map.cities.size()
	return cand[randi() % cand.size()]


func _quest_done(msg: String) -> void:
	var s: Dictionary = GameState.sefer
	s.gold = int(s.gold) + int(s.quest.reward)
	add_rel(str(s.quest.faction), 20)
	_honor(2)
	s.fame = int(s.get("fame", 0)) + 3
	toast(msg + "  " + "Görev tamam! %d altın ödül, dostluk arttı." % int(s.quest.reward))
	s.quest = {}


func _check_quest_arrive(ci: int) -> void:
	var s: Dictionary = GameState.sefer
	if s.quest.is_empty():
		return
	var q: Dictionary = s.quest
	var nm: String = map.cities[ci].name
	match str(q.get("type", "eskiya")):
		"ulak":
			if nm == str(q.target):
				_quest_done("Mektup %s şehrine ulaştı." % nm)
		"erzak":
			if nm == str(q.target) and int(s.food) >= int(q.need):
				s.food = int(s.food) - int(q.need)
				_quest_done("Erzak teslim edildi.")
		"asker":
			if nm == str(q.target) and GameData.army_total(s.army) > int(q.need) + 3:
				var left := int(q.need)
				for kk in s.army.keys():
					var take: int = mini(left, int(s.army[kk]))
					s.army[kk] = int(s.army[kk]) - take
					left -= take
					if left <= 0:
						break
				_quest_done("Askerler şehre bırakıldı.")
		"harac":
			if int(q.step) == 0 and nm == str(q.target):
				q.step = 1
				toast("Vergi toplandı. Şimdi %s şehrine geri götür." % str(q.back))
			elif int(q.step) == 1 and nm == str(q.back):
				_quest_done("Vergi teslim edildi.")



## Kahramanın hitabı: Türk ise "Alptekin Bey", Avrupalıysa "Sir Edward", "Don Rodrigo"...
func _hn() -> String:
	var s: Dictionary = GameState.sefer
	var nat: String = str(s.get("nation", "tr"))
	var nm: String = str(s.hero.name)
	if nat == "tr":
		return nm + " Bey"
	var ttl: String = str(GameData.NATIONS.get(nat, GameData.NATIONS.tr)[3])
	if ttl in ["Emir", "Baron"]:
		return "%s %s" % [ttl, nm]
	return ("%s %s" % [ttl, nm]).strip_edges()


func _lordw() -> String:
	return "beyim" if str(GameState.sefer.get("nation", "tr")) == "tr" else "efendim"
