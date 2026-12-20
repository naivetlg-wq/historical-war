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
var _jitter := {}
var _melee_count := [0, 0]
var _archer_count := [0, 0]
var _cav_count := [0, 0]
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
var pb := {}                   # haritadan gelen savaş bilgisi (boşsa hikâye bölümü)
var reserve := [{}, {}]        # takviye: tür -> kalan sayı
var field_cap := 30
var enemy_outfit := "byzantine"
var enemy_name := "Bizans"
var enemy_lang := "el"
var _next_seed := 10
var _reinf_t := 0.0
var ai_drive := false          # test: kahramanı betik sürer
var hero_kills := 0
var hero_dmg := 1.0
var _marked := {}              # can çubuğu görünen askerler
var _bars: Control
var _kill_label: Label
var _hit_label: Label
var _blood_mat: StandardMaterial3D
var _blood_mesh: QuadMesh
var _slash_mat: StandardMaterial3D


func _ready() -> void:
	_rng.seed = 1071
	pb = GameState.pending_battle
	GameState.pending_battle = {}
	field_cap = [20, 30, 40][clampi(int(GameState.settings.quality), 0, 2)]
	if not pb.is_empty():
		enemy_outfit = str(pb.outfit)
		if enemy_outfit == "turk_medieval":
			enemy_outfit = "sipahi"      # karşı Türkmen beyliği bizimkilerle karışmasın
		enemy_name = str(pb.faction_name).split(" ")[0]
		enemy_lang = str(pb.lang)
	world = World.new()
	add_child(world)
	world.build(int(GameState.settings.quality))
	# savaş alanına siper kayaları
	for p in [Vector3(-8, 0, 6), Vector3(9, 0, 2), Vector3(-15, 0, -10), Vector3(2, 0, -14), Vector3(16, 0, -6), Vector3(-2, 0, 14), Vector3(-20, 0, 4)]:
		world.add_cover_rock(CENTER + p, _rng.randf_range(1.6, 2.6))
	anchors = [CENTER + Vector3(0, 0, 21), CENTER + Vector3(0, 0, -23)]
	rallies = [CENTER + Vector3(0, 0, 50), CENTER + Vector3(0, 0, -46)]
	hero = Rider.new()
	add_child(hero)
	hero.setup(world, "turk_medieval")
	hero.battle = self
	hero.dust_scale = 0.55
	if not pb.is_empty() and pb.has("hero"):
		var hs: Dictionary = pb.hero
		hero.max_hp += float(hs.get("hp", 0))
		hero.hp = hero.max_hp
		hero.speed_mul = float(hs.get("speed", 1.0))
		hero_dmg = float(hs.get("dmg", 1.0))
		hero.block = float(hs.get("block", 0.0))
	hero.place(CENTER + Vector3(0, 0, 29), 0.0)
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
	Sfx.nature_boost = 4.0
	Sfx.music("game")
	_make_hud()
	_show_intro()


## Ordu: tür adı -> sayı (bizim için GameData.UNITS, düşman için e_* türleri)
func _army(team: int) -> Dictionary:
	if pb.is_empty():
		return {"mizrakli": 4, "yaya": 8, "okcu": 6, "atli": 4} if team == 0 else {"e_spear": 10, "e_inf": 6, "e_archer": 6, "e_cav": 2}
	if team == 0:
		return pb.army
	return GameData.enemy_mix(enemy_lang, int(pb.enemy))


## tür adı -> [savaştaki tür, kıyafet, güç]
func _type_info(team: int, t: String) -> Array:
	if team == 0:
		var u: Array = GameData.UNITS.get(t, GameData.UNITS["yaya"])
		return [u[0], u[1], float(u[2])]
	var k: String = {"e_cav": "cav", "e_archer": "archer", "e_spear": "spear", "e_inf": "inf"}.get(t, "inf")
	return [k, enemy_outfit, 1.0]


const SPAWN_ORDER := ["mizrakli", "e_spear", "yaya", "yeniceri", "e_inf", "atli", "sipahi", "e_cav", "okcu", "azap", "tufekci", "e_archer"]

func _spawn_armies() -> void:
	# ön safta mızrakçılar, arkasında kılıçlılar, kanatta atlılar, en arkada okçular; sığmayanlar takviye olarak bekler
	for team in 2:
		var army := _army(team)
		var total := 0
		for k in army:
			total += int(army[k])
		var ratio: float = minf(1.0, float(field_cap) / maxf(1.0, float(total)))
		var n := 0
		for t in SPAWN_ORDER:
			var cnt: int = int(army.get(t, 0))
			if cnt <= 0:
				continue
			var now: int = cnt if ratio >= 1.0 else int(ceil(cnt * ratio))
			reserve[team][t] = cnt - now
			for i in now:
				var u := _spawn_unit(team, t)
				var f: Vector3 = facings[team]
				var p: Vector3 = anchors[team] + formation_offset(u)
				p.y = world.height_at(p.x, p.z)
				u.global_position = p
				u.facing = atan2(-f.x, -f.z) + _rng.randf_range(-0.12, 0.12)
				u.rotation.y = u.facing
				n += 1
		_start_counts[team] = n


func _spawn_unit(team: int, t: String) -> Unit:
	var info := _type_info(team, t)
	var u := Unit.new()
	add_child(u)
	_next_seed += 1
	u.setup(self, team, info[0], info[1], _next_seed, info[2])
	u.unit_type = t
	if u.is_ranged():
		_slot_cache[u] = _archer_count[team]
		_archer_count[team] += 1
	elif u.kind == "cav":
		_slot_cache[u] = _cav_count[team]
		_cav_count[team] += 1
	else:
		_slot_cache[u] = _melee_count[team]
		_melee_count[team] += 1
	# her askerin saftaki küçük, doğal kayması (cetvelle dizilmiş gibi durmasın)
	_jitter[u] = Vector2(_rng.randf_range(-0.1, 0.1), _rng.randf_range(-0.14, 0.14))
	units.append(u)
	return u


func reserve_left(team: int) -> int:
	var t := 0
	for k in reserve[team]:
		t += int(reserve[team][k])
	return t


## Sahada asker azalınca yedekler kendi kenarından birlik halinde gelir
func _reinforce(delta: float) -> void:
	_reinf_t -= delta
	if _reinf_t > 0.0:
		return
	_reinf_t = 1.0
	for team in 2:
		if reserve_left(team) == 0:
			continue
		var active := 0
		for u in units:
			if u.team == team and u.alive and u.state != Unit.S.FLEE:
				active += 1
		if active >= int(field_cap * 0.6):
			continue
		var want: int = mini(8, field_cap - active)
		var came := 0
		var back: Vector3 = rallies[team]
		var f: Vector3 = (anchors[team] - back)
		f.y = 0.0
		f = f.normalized() if f.length() > 0.1 else facings[team]
		var side := Vector3(-f.z, 0, f.x)
		for kind in SPAWN_ORDER:
			while came < want and int(reserve[team].get(kind, 0)) > 0:
				reserve[team][kind] = int(reserve[team][kind]) - 1
				var u := _spawn_unit(team, kind)
				var p: Vector3 = back + side * ((came % 4) - 1.5) * 0.9 - f * (came / 4) * 1.2
				p.y = world.height_at(p.x, p.z)
				u.global_position = p
				u.facing = atan2(-f.x, -f.z)
				u.rotation.y = u.facing
				u.morale = 85.0
				came += 1
		if came > 0:
			if team == 0:
				Sfx.play("war_horn", -10.0)
				_pop(_hit_label, "TAKVİYE GELDİ (+%d)" % came, Color(0.6, 1.0, 0.6))
			else:
				_pop(_hit_label, "DÜŞMANA TAKVİYE GELDİ", Color(1.0, 0.6, 0.5))


## Sıkı, doğal saf düzeni: omuz omuza (~0.86 m), saflar arası ~1.2 m,
## arka saf yarım adım kaydırılmış; okçular ayrı blok halinde 6 m geride.
const FILE_W := 0.86
const RANK_D := 1.2

func formation_offset(u: Unit) -> Vector3:
	var idx: int = _slot_cache.get(u, 0)
	var f: Vector3 = facings[u.team]
	var side := Vector3(-f.z, 0, f.x)
	var jit: Vector2 = _jitter.get(u, Vector2.ZERO)
	if u.kind == "cav":
		# atlılar sağ kanatta, iki sıra halinde
		var mcols: int = clampi(_melee_count[u.team], 1, 8)
		var x0: float = mcols * FILE_W * 0.5 + 3.5
		return side * (x0 + (idx % 6) * 1.5 + jit.x) - f * ((idx / 6) * 2.2 + jit.y)
	var archer := u.is_ranged()
	var total: int = _archer_count[u.team] if archer else _melee_count[u.team]
	var cols: int = 6 if archer else 8
	cols = max(1, min(cols, total))
	var rank := idx / cols
	var c := idx % cols
	var in_rank: int = min(cols, total - rank * cols)
	var w := FILE_W * (1.3 if archer else 1.0)
	var x := (c - (in_rank - 1) * 0.5) * w
	if rank % 2 == 1:
		x += w * 0.5 * (1.0 if c < in_rank - 1 or in_rank == cols else -1.0)
	var depth := rank * RANK_D + (6.0 if archer else 0.0)
	return side * (x + jit.x) - f * (depth + jit.y)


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
		if l < 0.7 and l > 0.001:
			push += d / l * (0.7 - l)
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
	_blood_mesh = QuadMesh.new()
	_blood_mesh.size = Vector2(0.09, 0.09)
	_blood_mat = StandardMaterial3D.new()
	_blood_mat.albedo_color = Color(0.55, 0.04, 0.03)
	_blood_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blood_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# kesik izi: hilal şeklinde, ortası parlak
	var img := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 128:
			var v := Vector2((x - 64.0) / 64.0, (y - 64.0) / 60.0)
			var r := v.length()
			var band: float = clamp(1.0 - absf(r - 0.82) / 0.12, 0.0, 1.0)
			var ends: float = clamp(1.0 - absf(v.x) * 1.1, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 0.97, 0.9, band * ends))
	_slash_mat = StandardMaterial3D.new()
	_slash_mat.albedo_texture = ImageTexture.create_from_image(img)
	_slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_slash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_slash_mat.albedo_color = Color(1, 1, 1, 0.9)


## Düşmanın kendi dilindeki savaş sesi (0 saldır, 1 safı tut, 2 okçular, 3 "geliyorlar", 4 geri çekil, 5 yaralı/dua)
func ev(i: int) -> String:
	if enemy_lang == "el":
		return "biz_%d" % i
	var pre: String = GameData.BATTLE_VOICE.get(enemy_lang, "sav_tr")
	return "%s_%d" % [pre, [0, 1, 2, 0, 3, 4][i]]


## Tüfek: anında isabet ya da ıska, duman ve sert ses
func fire_bullet(shooter: Unit, from: Vector3, target: Node3D) -> void:
	sfx_at("w_dn_tufek", from, -2.0, _rng.randf_range(0.95, 1.05))
	var d := from.distance_to(target.global_position)
	var chance: float = clampf(0.6 - d * 0.008, 0.25, 0.55)
	if _behind_cover(shooter.global_position, target.global_position):
		chance *= 0.4
	if _rng.randf() < chance and is_instance_valid(target) and target.alive:
		target.take_hit(_rng.randf_range(40.0, 55.0), from)
	# barut dumanı
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 10
	p.lifetime = 1.6
	var qm := QuadMesh.new(); qm.size = Vector2(0.5, 0.5)
	p.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.85, 0.82, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	p.material_override = m
	p.direction = (target.global_position - from).normalized()
	p.spread = 20.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.5
	p.gravity = Vector3(0, 0.3, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	add_child(p)
	p.global_position = from
	p.emitting = true
	get_tree().create_timer(2.0, false).timeout.connect(p.queue_free)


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
	sfx_at("w_turk_yayi" if shooter.team == 0 else "w_ta_yay", from, -6.0, _rng.randf_range(0.92, 1.08))
	if shooter.team == 1 and _rng.randf() < 0.15:
		voice(1, ev(2), shooter.global_position, 6.0)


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
	Sfx.play("sword_swing", -9.0, _rng.randf_range(0.9, 1.05))
	_slash(r)
	get_tree().create_timer(0.22, false).timeout.connect(func():
		if not is_instance_valid(r) or r.dead:
			return
		var fwd := -r.global_transform.basis.z
		var hits := 0
		var kills := 0
		# bir savuruş en yakın iki düşmana değer
		var cands: Array = []
		for u in units:
			if u.team == 1 and u.alive:
				var d: Vector3 = u.global_position - r.global_position
				d.y = 0.0
				if d.length() < 3.9 and fwd.dot(d.normalized()) > -0.35:
					cands.append([d.length(), u])
		cands.sort_custom(func(a, b): return a[0] < b[0])
		for i in min(2, cands.size()):
			var u: Unit = cands[i][1]
			u.take_hit(_rng.randf_range(38.0, 52.0) * (1.0 if i == 0 else 0.6) * hero_dmg, r.global_position)
			hits += 1
			if not u.alive:
				kills += 1
		if hits > 0:
			Sfx.play("sword_hit", -6.0, _rng.randf_range(0.92, 1.08))
			Sfx.play("hit_flesh", -9.0, _rng.randf_range(0.9, 1.1))
			rig.shake = 0.55 if kills > 0 else 0.35
			_pop(_hit_label, "İSABET!" if kills == 0 else "DÜŞMAN DÜŞTÜ!", Color(1.0, 0.85, 0.4) if kills == 0 else Color(1.0, 0.45, 0.3))
			if kills > 0:
				hero_kills += kills
				_kill_label.text = "Kılıcınla düşen: %d" % hero_kills
				_pop(_kill_label, "", Color.WHITE)
				voice(0, "v_turk_old_kill", hero.global_position, 5.0)
		else:
			_pop(_hit_label, "ISKA", Color(0.85, 0.85, 0.85, 0.9)))


func _pop(l: Label, text: String, col: Color) -> void:
	if text != "":
		l.text = text
		l.modulate = col
	l.modulate.a = 1.0
	l.scale = Vector2(1.35, 1.35)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.18)
	if l == _hit_label:
		tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.6)


## Kılıç savrulunca atın önünde beyaz bir kesik izi belirir
func _slash(r: Rider) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(4.2, 2.4)
	q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q
	mi.material_override = _slash_mat.duplicate()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var fwd := -r.global_transform.basis.z
	mi.global_position = r.global_position + fwd * 1.8 + Vector3(0, 1.7, 0)
	mi.rotation.y = r.rotation.y + (0.4 if _rng.randf() < 0.5 else -0.4)
	var m: StandardMaterial3D = mi.material_override
	var tw := mi.create_tween()
	tw.tween_interval(0.12)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.22)
	tw.tween_callback(mi.queue_free)


## Vurulan yerde kan/toz sıçrar
func blood(at: Vector3, from: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 16
	p.lifetime = 0.7
	p.mesh = _blood_mesh
	p.material_override = _blood_mat
	var dir := at - from
	dir.y = 0.0
	p.direction = (dir.normalized() + Vector3(0, 0.8, 0)).normalized()
	p.spread = 40.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.2, false).timeout.connect(p.queue_free)


func mark(u: Unit) -> void:
	_marked[u] = _t + 3.0


func _draw_bars() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for u in _marked.keys():
		if not is_instance_valid(u) or _marked[u] < _t or u.state == Unit.S.DEAD:
			_marked.erase(u)
			continue
		var wp: Vector3 = u.global_position + Vector3(0, 2.3, 0)
		if cam.is_position_behind(wp):
			continue
		var sp := cam.unproject_position(wp)
		var w := 46.0
		var frac: float = clamp(u.hp / 100.0, 0.0, 1.0)
		var col := Color(0.85, 0.15, 0.1) if u.team == 1 else Color(0.25, 0.7, 0.3)
		_bars.draw_rect(Rect2(sp - Vector2(w / 2 + 1, 1), Vector2(w + 2, 7)), Color(0, 0, 0, 0.6))
		_bars.draw_rect(Rect2(sp - Vector2(w / 2, 0), Vector2(w * frac, 5)), col)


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
	_hurt_flash.color.a = 0.4
	rig.shake = 0.4
	Sfx.play("player_hurt", -5.0, _rng.randf_range(0.95, 1.05))
	Sfx.play("hit_armor", -10.0, _rng.randf_range(0.9, 1.1))


func _on_hero_died() -> void:
	_end(false)


# ------------------------------------------------------------------ olaylar ve sesler
func on_unit_down(u: Unit, dead: bool) -> void:
	for o in units:
		if o != u and o.alive and o.team == u.team and o.global_position.distance_to(u.global_position) < 10.0:
			o.morale -= 5.0 if dead else 3.0
	if u.team == 0:
		if not dead:
			voice(0, "asker_3", u.global_position, 5.0)
			get_tree().create_timer(1.2, false).timeout.connect(func(): voice(0, "asker_4", u.global_position, 8.0))
	else:
		if dead and _rng.randf() < 0.3:
			voice(1, ev(5), u.global_position, 7.0)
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
		voice(1, ev(4), u.global_position, 9.0)
		get_tree().create_timer(1.5, false).timeout.connect(func(): voice(0, "asker_9", hero.global_position, 10.0))


func voice_brace(u: Unit) -> void:
	if u.team == 1:
		voice(1, ev(1), u.global_position, 8.0)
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
	var db: float = (-2.0 if name.begins_with("bey") else -4.0) - min(d * 0.06, 8.0) + (0.0 if team == 0 else -1.0)
	Sfx.play(name, db, _rng.randf_range(0.94, 1.06))


## Savaş sesi: uzaklıkla kısılır, aynı anda çok fazla çakışmaz (tabiat sesleri duyulsun)
var _sfx_times: Array = []

func sfx_at(name: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var d := at.distance_to(hero.global_position) if hero else 0.0
	var vol: float = db - 8.0 - min(d * 0.22, 18.0)
	if vol < -36.0:
		return
	var now := Time.get_ticks_msec()
	while _sfx_times.size() > 0 and now - int(_sfx_times[0]) > 450:
		_sfx_times.pop_front()
	if _sfx_times.size() >= 5:
		return
	_sfx_times.append(now)
	Sfx.play(name, vol, pitch)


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
	# birlik merkezi: askerlerin şu anki ortası (emirle herkes yerinden fırlamasın)
	var c := Vector3.ZERO
	var n := 0
	for u in units:
		if u.team == 0 and u.alive and u.kind != "archer":
			c += u.global_position
			n += 1
	anchors[0] = c / n + f * 1.5 if n > 0 else hero.global_position + f * 4.0
	var line: String = {"attack": "bey_1", "defend": "bey_2", "follow": "bey_3", "fire": "bey_4", "retreat": "bey_5"}[o]
	_voice_cd["team0"] = -100.0
	voice(0, line, hero.global_position, 0.5)
	get_tree().create_timer(1.3, false).timeout.connect(func():
		_voice_cd["team0"] = -100.0
		voice(0, "asker_0" if o != "attack" else "asker_1", hero.global_position + f * 6.0, 2.0))
	if o == "attack":
		Sfx.play("crowd_allah_allah", -9.0)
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
			voice(1, ev(0), anchors[1], 20.0)
	if hero_alive() and hero.speed > 8.0 and dh < 45.0:
		voice(1, ev(3), anchors[1], 25.0)
	# düşman yönü: bize bakar
	var c := enemy_center(1)
	var f: Vector3 = c - anchors[1]
	f.y = 0.0
	if f.length() > 1.0:
		facings[1] = f.normalized()
	_chatter(delta)
	if strength_ratio(1) < 0.3:
		orders[1] = "retreat"


## Saldırı emrinde birlik merkezi düşmana doğru yürür; askerler bu merkeze göre safta kalır
func _march(team: int, delta: float) -> void:
	if orders[team] != "attack":
		return
	var ec := enemy_center(team)
	var to: Vector3 = ec - anchors[team]
	to.y = 0.0
	var dist := to.length()
	if dist < 9.0:
		return
	var dir := to / dist
	var f: Vector3 = facings[team]
	facings[team] = f.slerp(dir, clamp(delta * 0.6, 0.0, 1.0)).normalized()
	# arkada kalanlar varsa yavaşla (saf dağılmasın)
	var lag := 0.0
	var n := 0
	for u in units:
		if u.team == team and u.alive and u.kind != "archer" and u.state == Unit.S.MOVE:
			var l: float = u.global_position.distance_to(anchors[team] + formation_offset(u))
			if l < 6.0:          # çok geride kalan tek tük askeri bekleme
				lag += l
				n += 1
	if n > 0:
		lag /= n
	var spd: float = 2.8 * clamp(1.5 - lag / 2.5, 0.55, 1.0)
	anchors[team] += dir * spd * delta


## Çarpışma sırasında askerler bağırır: bizimkiler Türkçe, Bizanslılar Rumca (daha seyrek)
var _chat_t := 2.0

func _chatter(delta: float) -> void:
	_chat_t -= delta
	if _chat_t > 0.0:
		return
	_chat_t = _rng.randf_range(2.2, 4.0)
	var pool: Array = []
	for u in units:
		if u.alive and u.state in [Unit.S.MELEE, Unit.S.MOVE, Unit.S.SHOOT] and u.global_position.distance_to(hero.global_position) < 40.0:
			pool.append(u)
	if pool.is_empty():
		return
	var u: Unit = pool[_rng.randi() % pool.size()]
	if u.team == 0:
		var lines := ["asker_1", "v_turk_old_kilic", "v_turk_old_baskin", "v_turk_old_hilal", "asker_7"]
		if u.kind == "archer":
			lines = ["v_turk_old_ok", "asker_1"]
		voice(0, lines[_rng.randi() % lines.size()], u.global_position, 7.0)
	elif _rng.randf() < 0.55:
		var glines := [ev(1), ev(0), ev(3)]
		if u.kind == "archer":
			glines = [ev(2)]
		voice(1, glines[_rng.randi() % glines.size()], u.global_position, 8.0)


# ------------------------------------------------------------------ arayüz
func _make_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	_hurt_flash = ColorRect.new()
	_hurt_flash.color = Color(0.6, 0.0, 0.0, 0.0)
	_hurt_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_hurt_flash)
	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	hud.add_child(_bars)
	joy = Joystick.new()
	hud.add_child(joy)
	_hit_label = UI.label("", 40, UI.CREAM, true, true)
	_hit_label.set_anchors_preset(Control.PRESET_CENTER)
	_hit_label.position = Vector2(-200, -170)
	_hit_label.custom_minimum_size = Vector2(400, 0)
	_hit_label.pivot_offset = Vector2(200, 25)
	_hit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hit_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hit_label.modulate.a = 0.0
	hud.add_child(_hit_label)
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
	_count_label.custom_minimum_size = Vector2(430, 0)
	top.add_child(_count_label)
	_kill_label = UI.label("Kılıcınla düşen: 0", 22, UI.GOLD, true)
	_kill_label.pivot_offset = Vector2(90, 12)
	top.add_child(_kill_label)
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
	var sub := "BÖLÜM II"
	var head := "KUMSALDAKİ ÇARPIŞMA"
	var body := "Bizans birliği kıyıya çıktı. Alp, yanındaki akıncılarla onları denize dökmeli.\n\nAskerlerine emir ver: SALDIR, SAVUN, TAKİP, OKÇULAR, GERİ ÇEKİL. Onlar da kendi akıllarıyla siper alır, yaralıyı kurtarır, kanattan dolanır.\nDikkat: Bizans mızrakları atına karşı duvar örer, onları yandan vur."
	if not pb.is_empty():
		sub = "SEFER"
		head = str(pb.title).to_upper()
		body = "%s: %d asker. Senin ordun: %s.\n\nSahaya aynı anda en fazla %d asker çıkar; düşenlerin yerine yedekler gelir. %s" % [str(pb.faction_name), int(pb.enemy), GameData.army_text(pb.army), field_cap, str(pb.get("goal", ""))]
	for l in [UI.label(sub, 22, UI.GOLD, true, true), UI.label(head, 48, UI.CREAM, true, true)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var t := UI.label(body, 20, Color(0.95, 0.92, 0.86), true)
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
	Sfx.play("war_horn", -7.0)
	Sfx.neigh()
	_voice_cd["team0"] = -100.0
	voice(0, "bey_0", hero.global_position, 1.0)
	get_tree().create_timer(2.0, false).timeout.connect(func(): give_order("attack"))
	get_tree().create_timer(3.5, false).timeout.connect(func(): voice(1, ev(3), anchors[1], 20.0))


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
	if not pb.is_empty() and not ended:
		# haritadan gelinmişse: geri çekilme sayılır
		GameState.battle_result = _result(false)
		get_tree().change_scene_to_file("res://scenes/campaign.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _end(win: bool) -> void:
	if ended:
		return
	ended = true
	if win:
		_voice_cd["team0"] = -100.0
		voice(0, "bey_7", hero.global_position, 1.0)
		get_tree().create_timer(1.8, false).timeout.connect(func(): Sfx.play("crowd_allah_allah", -7.0))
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
	var msg := ("Bizans birliği kıyıdan atıldı." if win else "Akıncılar dağıldı. Kıyı bu sefer Bizans'ta kaldı.")
	if not pb.is_empty():
		msg = str(pb.win_text) if win else str(pb.lose_text)
	var t := UI.label(msg + "\nDüşen düşman: %d   •   Kaybımız: %d" % [kills, lost], 22, Color(0.95, 0.92, 0.86), true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	if not pb.is_empty():
		var res := _result(win)
		GameState.battle_result = res
		if win:
			_after_battle_choices(box, res)
		var back := UI.button("SEFER HARİTASINA DÖN", 24, Vector2(380, 66))
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		back.pressed.connect(func():
			Sfx.click()
			Sfx.stop_world()
			get_tree().change_scene_to_file("res://scenes/campaign.tscn"))
		box.add_child(back)
		return
	var again := UI.button("TEKRAR SAVAŞ", 24, Vector2(320, 62))
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(func(): Sfx.click(); Sfx.stop_world(); get_tree().reload_current_scene())
	box.add_child(again)
	var m := UI.button("ANA MENÜ", 24, Vector2(320, 62))
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m.pressed.connect(_to_menu)
	box.add_child(m)


## Savaş sonucu: türe göre kayıplar, esirler, öldürülenler
func _result(win: bool) -> Dictionary:
	var lost := {}
	var prisoners := {}
	var kills := 0
	for u in units:
		if u.team == 0 and u.state == Unit.S.DEAD:
			lost[u.unit_type] = int(lost.get(u.unit_type, 0)) + 1
		elif u.team == 1:
			if u.state == Unit.S.DEAD:
				kills += 1
			elif u.state == Unit.S.WOUNDED and win:
				var ours: String = {"e_cav": "atli", "e_archer": "okcu", "e_spear": "mizrakli", "e_inf": "yaya"}.get(u.unit_type, "yaya")
				prisoners[ours] = int(prisoners.get(ours, 0)) + 1
	return {"win": win, "target": pb.get("target", {}), "lost": lost, "prisoners": prisoners,
		"kills": kills, "hero_kills": hero_kills, "prisoner_action": "fidye", "plunder": false}


## Zaferden sonra: esirleri ne yapacağız, şehri yağmalayacak mıyız
func _after_battle_choices(box: VBoxContainer, res: Dictionary) -> void:
	var pcount := 0
	for k in res.prisoners:
		pcount += int(res.prisoners[k])
	var info := UI.label("", 19, UI.GOLD, true)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var refresh := func():
		var a: String = {"kat": "Esirler orduna katılacak.", "fidye": "Esirler fidye için tutulacak (+%d altın)." % (pcount * 6), "birak": "Esirler serbest bırakılacak (+şöhret)."}[res.prisoner_action]
		var b: String = ""
		if str(res.target.get("type", "")) == "city":
			b = "  Şehir yağmalanacak (+altın, +erzak; halk ve komşular sana kızar)." if res.plunder else "  Şehir korunacak (+şöhret)."
		info.text = a + b
	if pcount > 0:
		box.add_child(UI.label("Esir düşen düşman askeri: %d" % pcount, 22, UI.CREAM, true))
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		for pair in [["ORDUYA KAT", "kat"], ["FİDYE İSTE", "fidye"], ["SERBEST BIRAK", "birak"]]:
			var b := UI.button(pair[0], 19, Vector2(220, 58))
			var v: String = pair[1]
			b.pressed.connect(func(): Sfx.click(); res.prisoner_action = v; refresh.call())
			row.add_child(b)
	if str(res.target.get("type", "")) == "city":
		var row2 := HBoxContainer.new()
		row2.alignment = BoxContainer.ALIGNMENT_CENTER
		row2.add_theme_constant_override("separation", 10)
		box.add_child(row2)
		for pair in [["YAĞMALA", true], ["ŞEHRİ KORU", false]]:
			var b := UI.button(pair[0], 19, Vector2(220, 58))
			var v: bool = pair[1]
			b.pressed.connect(func(): Sfx.click(); res.plunder = v; refresh.call())
			row2.add_child(b)
	box.add_child(info)
	refresh.call()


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
		_march(0, delta)
		_march(1, delta)
		_enemy_ai(delta)
		_hero_contact(delta)
		var a := 0
		var b := 0
		for u in units:
			if u.alive and u.state != Unit.S.FLEE:
				if u.team == 0: a += 1
				else: b += 1
		_count_label.text = "Akıncılar: %d (+%d)   •   %s: %d (+%d)" % [a, reserve_left(0), enemy_name, b, reserve_left(1)]
		_reinforce(delta)
		if b == 0 and reserve_left(1) == 0:
			_end(true)
		elif a == 0 and not hero_alive():
			_end(false)
	_update_arrows(delta)
	_bars.queue_redraw()
