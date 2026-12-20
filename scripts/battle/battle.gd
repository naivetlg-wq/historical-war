extends Node3D
## Bölüm II – Kumsaldaki Çarpışma: Selçuklu akıncıları Bizans birliğine karşı.
## Kahraman atlıdır; askerlere emir verir, askerler emri kendi akıllarıyla uygular.

const UI := preload("res://scripts/ui/ui_style.gd")
const CENTER := Vector3(-95.0, 0.0, -66.0)

var world: World
var hero: Rider
var rig: CameraRig
var joy: Joystick
var hud: CanvasLayer
var units: Array = []          # tüm Unit'ler
var orders := ["attack", "defend"]
var anchors := [Vector3.ZERO, Vector3.ZERO]
var facings := [Vector3(0, 0, -1), Vector3(0, 0, 1)]
var rallies := [Vector3.ZERO, Vector3.ZERO]
var started := false
var ended := false
var _t := 0.0
var _enemy_t := 0.0
var _voice_cd := {}
var _slot_cache := {}
var _arrows: Array = []        # [node, from, to, t, dur, shooter_team, target, hit_chance]
var _arrow_mesh: Mesh
var _arrow_mat: StandardMaterial3D
var _hp_bar: ProgressBar
var _count_label: Label
var _order_btns := {}
var _hurt_flash: ColorRect
var _start_counts := [0, 0]
var _charge_cd := {}
var _brace_cd := 0.0
var _rng := RandomNumberGenerator.new()
var ai_drive := false          # test: kahramanı betik sürer
var hero_kills := 0


func _ready() -> void:
	_rng.seed = 1071
	world = World.new()
	add_child(world)
	world.build(int(GameState.settings.quality))
	# savaş alanına siper kayaları
	for p in [Vector3(-8, 0, 6), Vector3(9, 0, 2), Vector3(-15, 0, -10), Vector3(2, 0, -14), Vector3(16, 0, -6), Vector3(-2, 0, 14), Vector3(-20, 0, 4)]:
		world.add_cover_rock(CENTER + p, _rng.randf_range(1.6, 2.6))
	anchors = [CENTER + Vector3(0, 0, 26), CENTER + Vector3(0, 0, -30)]
	rallies = [CENTER + Vector3(0, 0, 50), CENTER + Vector3(0, 0, -46)]
	hero = Rider.new()
	add_child(hero)
	hero.setup(world, "turk_medieval")
	hero.battle = self
	hero.dust_scale = 0.55
	hero.place(CENTER + Vector3(0, 0, 34), 0.0)
	hero.died.connect(_on_hero_died)
	hero.hurt.connect(_on_hero_hurt)
	_spawn_armies()
	rig = CameraRig.new()
	add_child(rig)
	rig.target = hero
	rig.distance = 33.0
	rig.snap()
	_make_arrow_assets()
	Sfx.start_world(world, hero)
	Sfx.music("game")
	_make_hud()
	_show_intro()


func _spawn_armies() -> void:
	var ally := [["inf", 8], ["spear", 4], ["archer", 6]]
	var enemy := [["spear", 10], ["inf", 6], ["archer", 6]]
	var seed_ := 10
	for team in 2:
		var list: Array = ally if team == 0 else enemy
		var outfit := "turk_medieval" if team == 0 else "byzantine"
		var n := 0
		for pair in list:
			for i in int(pair[1]):
				var u := Unit.new()
				add_child(u)
				seed_ += 1
				u.setup(self, team, pair[0], outfit, seed_)
				var f: Vector3 = facings[team]
				var side := Vector3(-f.z, 0, f.x)
				var row := 0 if pair[0] != "archer" else 2
				var p: Vector3 = anchors[team] + side * ((n % 9) - 4.0) * 1.9 - f * (row + (n / 9) * 1.5) * 1.8
				if pair[0] == "archer":
					p = anchors[team] + side * ((i % 6) - 2.5) * 2.2 - f * 6.0
				p.y = world.height_at(p.x, p.z)
				u.global_position = p
				u.facing = atan2(-f.x, -f.z)
				u.rotation.y = u.facing
				units.append(u)
				_slot_cache[u] = n
				n += 1
		_start_counts[team] = n


# ------------------------------------------------------------------ Unit'in sorduğu şeyler
func order_of(team: int) -> String:
	return orders[team]


func hero_alive() -> bool:
	return hero and not hero.dead


func hero_pos() -> Vector3:
	return hero.global_position


func anchor(team: int) -> Vector3:
	return anchors[team]


func facing_dir(team: int) -> Vector3:
	return facings[team]


func rally_point(team: int) -> Vector3:
	return rallies[team]


func slot_index(u: Unit) -> int:
	return _slot_cache.get(u, 0)


func strength_ratio(team: int) -> float:
	var a := 0
	var b := 0
	for u in units:
		if u.alive and u.state != Unit.S.FLEE:
			if u.team == team: a += 1
			else: b += 1
	if team == 0 and hero_alive():
		a += 3
	return float(a) / max(1.0, float(b))


func enemy_center(team: int) -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for u in units:
		if u.team != team and u.alive:
			c += u.global_position
			n += 1
	return c / n if n > 0 else anchors[1 - team]


func nearest_enemy(u: Unit, radius: float) -> Node3D:
	var best: Node3D = null
	var bd := radius
	for o in units:
		if o.team == u.team or not o.alive:
			continue
		var d: float = u.global_position.distance_to(o.global_position)
		if o.state == Unit.S.FLEE:
			d += 6.0
		if d < bd:
			bd = d
			best = o
	if u.team == 1 and hero_alive():
		var dh := u.global_position.distance_to(hero.global_position) - 2.0
		if dh < bd:
			best = hero
	return best


func find_wounded(u: Unit, radius: float) -> Unit:
	for o in units:
		if o.team == u.team and o.state == Unit.S.WOUNDED and o.dragged_by == null and o.recover_t < 0.0 and u.global_position.distance_to(o.global_position) < radius:
			var busy := false
			for h in units:
				if h != u and h.drag_target == o:
					busy = true
			if not busy:
				return o
	return null


func spot_taken(p: Vector3, me: Unit) -> bool:
	for o in units:
		if o != me and o.state == Unit.S.COVER and o.cover_pos.distance_to(p) < 1.2:
			return true
	return false


func separation(u: Unit) -> Vector3:
	var push := Vector3.ZERO
	for o in units:
		if o == u or o.state == Unit.S.DEAD:
			continue
		var d: Vector3 = u.global_position - o.global_position
		d.y = 0.0
		var l: float = d.length()
		if l < 1.1 and l > 0.001:
			push += d / l * (1.1 - l)
	if hero:
		var dh := u.global_position - hero.global_position
		dh.y = 0.0
		if dh.length() < 2.0 and dh.length() > 0.01:
			push += dh.normalized() * (2.0 - dh.length())
	return push


func push_out_of_cover(p: Vector3) -> Vector3:
	for c in world.covers:
		var cp: Vector3 = c[0]
		var r: float = c[1] * 0.8
		var d: Vector2 = Vector2(p.x - cp.x, p.z - cp.z)
		if d.length() < r:
			var n := d.normalized() * r
			p.x = cp.x + n.x
			p.z = cp.z + n.y
	return p


# ------------------------------------------------------------------ oklar
func _make_arrow_assets() -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.012; cm.bottom_radius = 0.012; cm.height = 0.85; cm.radial_segments = 4
	_arrow_mesh = cm
	_arrow_mat = StandardMaterial3D.new()
	_arrow_mat.albedo_color = Color(0.35, 0.25, 0.15)


func fire_arrow(shooter: Unit, from: Vector3, target: Node3D) -> void:
	var to := target.global_position + Vector3(_rng.randf_range(-0.7, 0.7), 1.1, _rng.randf_range(-0.7, 0.7))
	var dist := from.distance_to(to)
	var chance: float = clamp(0.62 - dist * 0.006, 0.25, 0.6)
	if _behind_cover(shooter.global_position, target.global_position):
		chance *= 0.3
	if target is Unit and (target as Unit).state == Unit.S.COVER:
		chance *= 0.6
	var mi := MeshInstance3D.new()
	mi.mesh = _arrow_mesh
	mi.material_override = _arrow_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_arrows.append([mi, from, to, 0.0, dist / 38.0, shooter.team, target, chance])
	sfx_at("w_turk_yayi" if shooter.team == 0 else "w_ta_yay", from, -10.0, _rng.randf_range(0.92, 1.08))
	if shooter.team == 1 and _rng.randf() < 0.15:
		voice(1, "biz_2", shooter.global_position, 6.0)


func _behind_cover(a: Vector3, b: Vector3) -> bool:
	for c in world.covers:
		var cp: Vector3 = c[0]
		if cp.distance_to(b) > float(c[1]) + 3.0:
			continue
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ac := Vector2(cp.x - a.x, cp.z - a.z)
		var t: float = clamp(ac.dot(ab) / max(ab.length_squared(), 0.001), 0.0, 1.0)
		if (ac - ab * t).length() < float(c[1]):
			return true
	return false


func _update_arrows(delta: float) -> void:
	for i in range(_arrows.size() - 1, -1, -1):
		var a: Array = _arrows[i]
		a[3] += delta
		var t: float = clamp(a[3] / a[4], 0.0, 1.0)
		var from: Vector3 = a[1]
		var to: Vector3 = a[2]
		var arc: float = from.distance_to(to) * 0.18
		var p := from.lerp(to, t) + Vector3(0, sin(t * PI) * arc, 0)
		var p2 := from.lerp(to, min(t + 0.02, 1.0)) + Vector3(0, sin(min(t + 0.02, 1.0) * PI) * arc, 0)
		var mi: MeshInstance3D = a[0]
		mi.global_position = p
		if p2.distance_to(p) > 0.001:
			mi.look_at(p2, Vector3.UP)
			mi.rotate_object_local(Vector3.RIGHT, PI / 2)
		if t >= 1.0:
			var target: Node3D = a[6]
			var hit := false
			if is_instance_valid(target) and target.alive and target.global_position.distance_to(to - Vector3(0, 1.1, 0)) < 1.8 and _rng.randf() < float(a[7]):
				target.take_hit(_rng.randf_range(22.0, 32.0), from)
				hit = true
			if not hit:
				sfx_at("arrow_impact", to, -12.0, _rng.randf_range(0.9, 1.1))
				# okun çakıldığı yerdeki askerler ateş altında hisseder
				for u in units:
					if u.team != int(a[5]) and u.alive and u.global_position.distance_to(to) < 6.0:
						u.under_fire = 3.5
						if u.team == 0 and _rng.randf() < 0.25:
							voice(0, "asker_2", u.global_position, 7.0)
				mi.global_position = Vector3(to.x, world.height_at(to.x, to.z) + 0.3, to.z)
				get_tree().create_timer(8.0, false).timeout.connect(mi.queue_free)
			else:
				mi.queue_free()
			_arrows.remove_at(i)


# ------------------------------------------------------------------ kahraman
func hero_swing(r: Rider) -> void:
	sfx_at("sword_swing", r.global_position, -2.0, _rng.randf_range(0.9, 1.05))
	var fwd := -r.global_transform.basis.z
	get_tree().create_timer(0.25, false).timeout.connect(func():
		var hit_any := false
		for u in units:
			if u.team == 1 and u.alive:
				var d: Vector3 = u.global_position - r.global_position
				d.y = 0.0
				if d.length() < 3.4 and fwd.dot(d.normalized()) > -0.2:
					u.take_hit(_rng.randf_range(38.0, 52.0), r.global_position)
					hit_any = true
					if not u.alive:
						hero_kills += 1
		if hit_any:
			sfx_at("sword_hit", r.global_position, -2.0, _rng.randf_range(0.9, 1.1)))


func _hero_contact(delta: float) -> void:
	if not hero_alive():
		return
	_brace_cd -= delta
	var fwd := -hero.global_transform.basis.z
	for u in units:
		if u.team != 1 or not u.alive:
			continue
		var d: Vector3 = u.global_position - hero.global_position
		d.y = 0.0
		var l: float = d.length()
		# mızrak duvarına dalarsan at durur, sen yaralanırsın
		if u.braced and l < 2.6 and hero.speed > 5.0 and _brace_cd <= 0.0:
			var spear_face: Vector3 = -u.global_transform.basis.z
			if spear_face.dot(-d.normalized()) > 0.4:
				_brace_cd = 1.4
				hero.take_hit(28.0, u.global_position)
				hero.speed = 0.0
				hero.horse.rear()
				sfx_at("shield_hit", u.global_position, 0.0)
				continue
		# atla çarpma
		if l < 1.9 and hero.speed > 7.0 and fwd.dot(d.normalized()) > 0.3:
			var cd: float = _charge_cd.get(u, 0.0)
			if _t > cd:
				_charge_cd[u] = _t + 1.5
				u.take_hit(_rng.randf_range(30.0, 45.0), hero.global_position)
				u.morale -= 15.0
				hero.speed *= 0.8
		# itme: içinden geçmesin
		if l < 1.4 and l > 0.01:
			u.global_position += d.normalized() * (1.4 - l) * 0.5


func _on_hero_hurt(_a: float) -> void:
	_hurt_flash.color.a = 0.35
	sfx_at("player_hurt", hero.global_position, -4.0)


func _on_hero_died() -> void:
	_end(false)


# ------------------------------------------------------------------ olaylar ve sesler
func on_unit_down(u: Unit, dead: bool) -> void:
	for o in units:
		if o != u and o.alive and o.team == u.team and o.global_position.distance_to(u.global_position) < 10.0:
			o.morale -= 9.0 if dead else 5.0
	if u.team == 0:
		if not dead:
			voice(0, "asker_3", u.global_position, 5.0)
			get_tree().create_timer(1.2, false).timeout.connect(func(): voice(0, "asker_4", u.global_position, 8.0))
	else:
		if dead and _rng.randf() < 0.3:
			voice(1, "biz_5", u.global_position, 7.0)
		elif _rng.randf() < 0.5:
			voice(0, "v_turk_old_kill", hero.global_position, 6.0)


func on_unit_back(u: Unit) -> void:
	if u.team == 0:
		voice(0, "asker_0", u.global_position, 10.0)


func voice_rally(u: Unit) -> void:
	if u.team == 0:
		voice(0, "asker_1", u.global_position, 8.0)


func voice_flee(u: Unit) -> void:
	if u.team == 0:
		voice(0, "asker_6", u.global_position, 9.0)
		if hero_alive():
			get_tree().create_timer(1.6, false).timeout.connect(func():
				_voice_cd["team0"] = -100.0
				voice(0, "bey_6", hero.global_position, 15.0))
	else:
		voice(1, "biz_4", u.global_position, 9.0)
		get_tree().create_timer(1.5, false).timeout.connect(func(): voice(0, "asker_9", hero.global_position, 10.0))


func voice_brace(u: Unit) -> void:
	if u.team == 1:
		voice(1, "biz_1", u.global_position, 8.0)
	else:
		voice(0, "asker_5", u.global_position, 10.0)


func voice_drag(u: Unit) -> void:
	if u.team == 0:
		voice(0, "asker_8", u.global_position, 9.0)


## Bir sesi çalar (kategori bekleme süresiyle; aynı ses arka arkaya tekrarlanmaz)
func voice(team: int, name: String, at: Vector3, cooldown: float) -> void:
	if ended and name != "bey_7":
		return
	var key := name
	if _voice_cd.get(key, -100.0) > _t:
		return
	if _voice_cd.get("team%d" % team, -100.0) > _t:
		return
	_voice_cd[key] = _t + cooldown
	_voice_cd["team%d" % team] = _t + 1.4
	var d: float = at.distance_to(hero.global_position) if hero else 0.0
	var db := -1.0 - d * 0.12 + (0.0 if team == 0 else -2.0)
	Sfx.play(name, db, _rng.randf_range(0.94, 1.06))


func sfx_at(name: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var d: float = at.distance_to(hero.global_position) if hero else 0.0
	Sfx.play(name, db - d * 0.15, pitch)


# ------------------------------------------------------------------ emirler
func give_order(o: String) -> void:
	if not started or ended or not hero_alive():
		return
	Sfx.click()
	orders[0] = o
	var f: Vector3 = Vector3(-sin(hero.rotation.y), 0, -cos(hero.rotation.y))
	var to_enemy := enemy_center(0) - hero.global_position
	to_enemy.y = 0.0
	if to_enemy.length() > 1.0:
		f = to_enemy.normalized()
	facings[0] = f
	anchors[0] = hero.global_position + f * 4.0
	var line: String = {"attack": "bey_1", "defend": "bey_2", "follow": "bey_3", "fire": "bey_4", "retreat": "bey_5"}[o]
	_voice_cd["team0"] = -100.0
	voice(0, line, hero.global_position, 0.5)
	get_tree().create_timer(1.3, false).timeout.connect(func():
		_voice_cd["team0"] = -100.0
		voice(0, "asker_0" if o != "attack" else "asker_1", hero.global_position + f * 6.0, 2.0))
	if o == "attack":
		Sfx.play("crowd_allah_allah", -6.0)
		for u in units:
			if u.team == 0 and u.flank > 0.0:
				get_tree().create_timer(3.0, false).timeout.connect(func(): voice(0, "asker_7", u.global_position, 12.0))
				break
	for b in _order_btns:
		(_order_btns[b] as Button).add_theme_color_override("font_color", UI.GOLD if b == o else UI.CREAM)


func _enemy_ai(delta: float) -> void:
	_enemy_t += delta
	var dh := hero.global_position.distance_to(anchors[1])
	if orders[1] == "defend" and (dh < 40.0 or _enemy_t > 30.0 or orders[0] == "fire"):
		if _enemy_t > 8.0:
			orders[1] = "attack"
			voice(1, "biz_0", anchors[1], 20.0)
	if hero_alive() and hero.speed > 8.0 and dh < 45.0:
		voice(1, "biz_3", anchors[1], 25.0)
	# düşman yönü: bize bakar
	var c := enemy_center(1)
	var f: Vector3 = c - anchors[1]
	f.y = 0.0
	if f.length() > 1.0:
		facings[1] = f.normalized()
	if strength_ratio(1) < 0.3:
		orders[1] = "retreat"


# ------------------------------------------------------------------ arayüz
func _make_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	_hurt_flash = ColorRect.new()
	_hurt_flash.color = Color(0.6, 0.0, 0.0, 0.0)
	_hurt_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_hurt_flash)
	joy = Joystick.new()
	hud.add_child(joy)
	# üst: can ve asker sayıları
	var top := HBoxContainer.new()
	top.position = Vector2(26, 20)
	top.add_theme_constant_override("separation", 18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top)
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(260, 22)
	_hp_bar.max_value = hero.max_hp
	_hp_bar.value = hero.hp
	_hp_bar.show_percentage = false
	var fill := StyleBoxFlat.new(); fill.bg_color = Color(0.72, 0.15, 0.1); fill.set_corner_radius_all(4)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0, 0, 0, 0.45); bg.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("fill", fill)
	_hp_bar.add_theme_stylebox_override("background", bg)
	top.add_child(_hp_bar)
	_count_label = UI.label("", 22, UI.CREAM, true)
	top.add_child(_count_label)
	var pb := UI.button("II", 26, Vector2(64, 64))
	pb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pb.position = Vector2(-88, 18)
	pb.pressed.connect(_pause)
	hud.add_child(pb)
	# sağ alt: kılıç
	var sw := UI.button("KILIÇ", 30, Vector2(150, 150))
	sw.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sw.position = Vector2(-190, -250)
	sw.button_down.connect(func(): hero.swing())
	hud.add_child(sw)
	# alt orta: emirler
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.position = Vector2(-390, -86)
	row.add_theme_constant_override("separation", 8)
	hud.add_child(row)
	for pair in [["attack", "SALDIR"], ["defend", "SAVUN"], ["follow", "TAKİP"], ["fire", "OKÇULAR"], ["retreat", "GERİ ÇEKİL"]]:
		var b := UI.button(pair[1], 19, Vector2(148, 62))
		var o: String = pair[0]
		b.pressed.connect(func(): give_order(o))
		row.add_child(b)
		_order_btns[o] = b


func _show_intro() -> void:
	var p := UI.dim_panel()
	hud.add_child(p)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(860, 0)
	box.position = Vector2(-430, -210)
	box.add_theme_constant_override("separation", 16)
	p.add_child(box)
	for l in [UI.label("BÖLÜM II", 22, UI.GOLD, true, true), UI.label("KUMSALDAKİ ÇARPIŞMA", 48, UI.CREAM, true, true)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var t := UI.label("Bizans birliği kıyıya çıktı. Alp, yanındaki akıncılarla onları denize dökmeli.\n\nAskerlerine emir ver: SALDIR, SAVUN, TAKİP, OKÇULAR, GERİ ÇEKİL. Onlar da kendi akıllarıyla siper alır, yaralıyı kurtarır, kanattan dolanır.\nDikkat: Bizans mızrakları atına karşı duvar örer, onları yandan vur.", 20, Color(0.95, 0.92, 0.86), true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var go := UI.button("SAVAŞA", 30, Vector2(320, 74))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func():
		Sfx.click()
		p.queue_free()
		_begin())
	box.add_child(go)


func _begin() -> void:
	started = true
	Sfx.play("war_horn", -4.0)
	Sfx.neigh()
	_voice_cd["team0"] = -100.0
	voice(0, "bey_0", hero.global_position, 1.0)
	get_tree().create_timer(2.0, false).timeout.connect(func(): give_order("attack"))
	get_tree().create_timer(3.5, false).timeout.connect(func(): voice(1, "biz_3", anchors[1], 20.0))


func _pause() -> void:
	Sfx.click()
	if get_tree().paused:
		return
	var p := UI.dim_panel()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(p)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-170, -130)
	box.custom_minimum_size = Vector2(340, 0)
	box.add_theme_constant_override("separation", 14)
	p.add_child(box)
	box.add_child(UI.label("DURAKLATILDI", 40, UI.CREAM, true, true))
	var r := UI.button("DEVAM", 26, Vector2(340, 64))
	r.pressed.connect(func(): Sfx.click(); get_tree().paused = false; p.queue_free())
	box.add_child(r)
	var m := UI.button("ANA MENÜ", 26, Vector2(340, 64))
	m.pressed.connect(_to_menu)
	box.add_child(m)
	get_tree().paused = true


func _to_menu() -> void:
	Sfx.click()
	get_tree().paused = false
	Sfx.stop_world()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _end(win: bool) -> void:
	if ended:
		return
	ended = true
	if win:
		_voice_cd["team0"] = -100.0
		voice(0, "bey_7", hero.global_position, 1.0)
		get_tree().create_timer(1.8, false).timeout.connect(func(): Sfx.play("crowd_allah_allah", -3.0))
	var p := UI.dim_panel()
	hud.add_child(p)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-380, -150)
	box.custom_minimum_size = Vector2(760, 0)
	box.add_theme_constant_override("separation", 16)
	p.add_child(box)
	var lost := 0
	var kills := 0
	for u in units:
		if not u.alive:
			if u.team == 0: lost += 1
			else: kills += 1
	var title := UI.label("ZAFER" if win else "BOZGUN", 60, UI.CREAM, true, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var t := UI.label(("Bizans birliği kıyıdan atıldı." if win else "Akıncılar dağıldı. Kıyı bu sefer Bizans'ta kaldı.") +
		"\nDüşen düşman: %d   •   Kaybımız: %d\n\nDeneme bölümü – hikâye devam edecek." % [kills, lost], 22, Color(0.95, 0.92, 0.86), true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var again := UI.button("TEKRAR SAVAŞ", 24, Vector2(320, 62))
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(func(): Sfx.click(); Sfx.stop_world(); get_tree().reload_current_scene())
	box.add_child(again)
	var m := UI.button("ANA MENÜ", 24, Vector2(320, 62))
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m.pressed.connect(_to_menu)
	box.add_child(m)


# ------------------------------------------------------------------ döngü
func _process(delta: float) -> void:
	_t += delta
	_hurt_flash.color.a = max(0.0, _hurt_flash.color.a - delta * 0.8)
	if hero and not ai_drive:
		hero.steer_dir = Vector2.ZERO
		if started and not ended and joy:
			var v := joy.value
			var yaw := rig.yaw
			hero.steer_dir = Vector2(-sin(yaw), -cos(yaw)) * -v.y + Vector2(cos(yaw), -sin(yaw)) * v.x
		if Input.is_key_pressed(KEY_SPACE):
			hero.swing()
	if hero:
		_hp_bar.value = hero.hp
		Sfx.update_world(hero)
	if started and not ended:
		_enemy_ai(delta)
		_hero_contact(delta)
		var a := 0
		var b := 0
		for u in units:
			if u.alive and u.state != Unit.S.FLEE:
				if u.team == 0: a += 1
				else: b += 1
		_count_label.text = "Akıncılar: %d   •   Bizans: %d" % [a, b]
		if b == 0:
			_end(true)
		elif a == 0 and not hero_alive():
			_end(false)
	_update_arrows(delta)
