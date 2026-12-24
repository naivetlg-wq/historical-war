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
## Birlik birlik emir: grup -> emir (sadece bizim taraf)
const GROUPS := ["atli", "piyade", "mizrak", "okcu"]
const GROUP_NAMES := {"hepsi": "HEPSİ", "atli": "ATLILAR", "piyade": "KILIÇLILAR", "mizrak": "MIZRAKLILAR", "okcu": "OKÇULAR"}
const ORDER_NAMES := {"attack": "saldır", "defend": "savun", "follow": "takip", "fire": "ok at", "melee": "kılıçla", "retreat": "geri çekil"}
var group_orders := {"atli": "defend", "piyade": "defend", "mizrak": "defend", "okcu": "defend"}
var sel_group := "hepsi"
var _group_btns := {}
var _hold := {}                # SAVUN: askerin tutacağı yer
var _attackers := {}           # hedef -> ona saldıran sayısı (herkes tek kişiye yüklenmesin)
var _att_t := 0.0
var _minimap: Control
var cannons: Array = []        # Cannon
var trench := false            # 1700 sonrası: siperden tüfek ateşi, emirle hücum
var siege: Siege               # şehir kuşatması (surlar)
var night := false
var hero_weapon := "kilic"     # kilic (yakın dövüş) / yay / tufek
var hero_melee := "kilic"      # kuşanılan yakın dövüş silahı: kilic / mizrak / balta / gurz / teber
var _wpn_btn: Button
var _hero_cd := 0.0
var _grid := {}                # yakın asker araması için ızgara (yavaşlamayı önler)
var _cover_grid := {}
var _mm_t := 0.0
var _enemy_charge_t := 60.0
var _smoke_mat: StandardMaterial3D
var _smoke_mesh: QuadMesh
var watch := false             # İZLE: kahramanı ve orduyu yapay zekâ yönetir
var _watch_box: Control
var _ai_t := 0.0


func _ready() -> void:
	_rng.seed = 1071
	pb = GameState.pending_battle
	GameState.pending_battle = {}
	field_cap = 60
	if not pb.is_empty():
		enemy_outfit = str(pb.outfit)
		if enemy_outfit == "turk_medieval":
			enemy_outfit = "sipahi"      # karşı Türkmen beyliği bizimkilerle karışmasın
		enemy_name = str(pb.faction_name).split(" ")[0]
		enemy_lang = str(pb.lang)
	world = World.new()
	add_child(world)
	# siper savaşı: siper hatları arazi kurulmadan önce oyulur
	if not pb.is_empty() and int(pb.get("year", 1299)) >= 1700 and not pb.get("siege", false):
		world.trench_lines = [[CENTER + Vector3(0, 0, 32), Vector3(0, 0, -1), 60.0], [CENTER + Vector3(0, 0, -34), Vector3(0, 0, 1), 60.0]]
	world.build(int(GameState.settings.quality), str(pb.get("biome", "sahil")) if not pb.is_empty() else "sahil")
	trench = not pb.is_empty() and int(pb.get("year", 1299)) >= 1700 and not pb.get("siege", false)
	night = bool(pb.get("night", false))
	if night:
		world.set_night()
	if pb.get("siege", false):
		anchors = [CENTER + Vector3(0, 0, 21), CENTER + Vector3(0, 0, -21)]
		rallies = [CENTER + Vector3(0, 0, 50), CENTER + Vector3(0, 0, -46)]
		siege = Siege.new()
		add_child(siege)
		siege.build(self, CENTER + Vector3(0, 0, -12), Vector3(0, 0, 1), 216.0, str(pb.get("wall", "stone")) == "stone", enemy_lang)
	elif trench:
		# cephe savaşı: iki siper hattı, arası açık alan
		anchors = [CENTER + Vector3(0, 0, 32), CENTER + Vector3(0, 0, -34)]
		rallies = [CENTER + Vector3(0, 0, 58), CENTER + Vector3(0, 0, -60)]
		for p in [Vector3(-12, 0, 4), Vector3(10, 0, -3), Vector3(1, 0, 12), Vector3(-3, 0, -13)]:
			world.add_cover_rock(CENTER + p, _rng.randf_range(1.2, 1.8))
	else:
		# savaş alanına siper kayaları
		for p in [Vector3(-8, 0, 6), Vector3(9, 0, 2), Vector3(-15, 0, -10), Vector3(2, 0, -14), Vector3(16, 0, -6), Vector3(-2, 0, 14), Vector3(-20, 0, 4)]:
			world.add_cover_rock(CENTER + p, _rng.randf_range(1.6, 2.6))
		anchors = [CENTER + Vector3(0, 0, 21), CENTER + Vector3(0, 0, -23)]
		rallies = [CENTER + Vector3(0, 0, 50), CENTER + Vector3(0, 0, -46)]
	_smoke_mat = StandardMaterial3D.new()
	_smoke_mat.albedo_color = Color(0.85, 0.85, 0.82, 0.5)
	_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# yumuşak kenarlı duman (kare/pikselli görünmesin)
	_smoke_mat.albedo_texture = Cannon._soft_tex()
	_smoke_mat.albedo_color = Color(1, 1, 1, 1)
	_smoke_mat.vertex_color_use_as_albedo = true
	_smoke_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_smoke_mesh = QuadMesh.new()
	_smoke_mesh.size = Vector2(0.9, 0.9)
	hero = Rider.new()
	add_child(hero)
	var _nat: String = _player_nat()
	hero.setup(world, GameData.player_outfit(_nat, "atli", int(pb.get("year", 1299))) if _nat != "tr" else "turk_medieval")
	hero.battle = self
	hero.dust_scale = 0.06
	if not pb.is_empty() and pb.has("hero"):
		var hs: Dictionary = pb.hero
		hero.max_hp += float(hs.get("hp", 0))
		hero.hp = hero.max_hp
		hero.speed_mul = float(hs.get("speed", 1.0))
		hero_dmg = float(hs.get("dmg", 1.0))
		hero_melee = str(hs.get("melee", "kilic"))
		if not GameData.HERO_WEAPONS.has(hero_melee):
			hero_melee = "kilic"
		hero.block = float(hs.get("block", 0.0))
	# siper savaşında kahraman siperin gerisinde başlar (önünde değil)
	hero.place(anchors[0] + Vector3(0, 0, 7) if trench else CENTER + Vector3(0, 0, 29), 0.0)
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
	var _cult: String = str(GameData.NATIONS.get(_player_nat(), GameData.NATIONS.tr)[5])
	Sfx.music("game")
	_make_hud()
	watch = bool(pb.get("watch", false))
	if watch:
		ai_drive = true
		_make_watch_box()
		_begin()
	else:
		_show_intro()


## Ordu: tür adı -> sayı (bizim için GameData.UNITS, düşman için e_* türleri)
func _army(team: int) -> Dictionary:
	if pb.is_empty():
		return {"mizrakli": 4, "yaya": 8, "okcu": 6, "atli": 4} if team == 0 else {"e_spear": 10, "e_inf": 6, "e_archer": 6, "e_cav": 2}
	if team == 0:
		return pb.army
	if pb.has("enemy_army"):
		return pb.enemy_army
	return GameData.enemy_mix(enemy_lang, int(pb.enemy), int(pb.get("year", 1299)))


## tür adı -> [savaştaki tür, kıyafet, güç]
func _type_info(team: int, t: String) -> Array:
	if team == 0:
		var u: Array = GameData.UNITS.get(t.trim_prefix("m_"), GameData.UNITS["yaya"])
		var vet: int = int(pb.get("vet", {}).get(t, 0)) if not pb.is_empty() else 0
		var nat: String = _player_nat()
		var of0: String = GameData.player_outfit(nat, t.trim_prefix("m_"), int(pb.get("year", 1299)))
		var wpn: String = str(u[6])
		if nat != "tr" and str(u[0]) in ["inf", "cav"] and wpn in ["saber", "sword"]:
			wpn = "sword"
		return [u[0], of0, float(u[2]) * (1.0 + 0.07 * vet), wpn]
	var e: Array = GameData.ENEMY_UNITS.get(t, GameData.ENEMY_UNITS["e_inf"])
	var of: String = enemy_outfit
	if not pb.is_empty() and enemy_name != "Eşkıyalar":
		of = GameData.enemy_outfit(enemy_lang, t, enemy_outfit, int(pb.get("year", 1299)))
	return [e[0], of, float(e[1]), str(e[2])]


const SPAWN_ORDER := ["mizrakli", "teberdar", "e_spear", "yaya", "baltaci", "gurzlu", "yeniceri", "e_inf", "e_axe",
	"atli", "sipahi", "atli_okcu", "e_cav", "e_knight", "e_hbow", "okcu", "azap", "tufekci", "e_archer", "e_xbow"]

## Ordudaki bütün türler, saf sırasına göre (listede olmayan yeni türler de dahil)
func _spawn_list(team: int, army: Dictionary) -> Array:
	var pri := {"spear": 0, "inf": 1, "cav": 2, "hbow": 3, "musket": 4, "archer": 5, "cannon": 9}
	if trench:
		pri = {"musket": 0, "archer": 1, "spear": 2, "inf": 3, "cav": 4, "hbow": 5, "cannon": 9}
	var keys: Array = army.keys()
	keys.sort_custom(func(a, b):
		var pa: int = pri.get(str(_type_info(team, a)[0]), 6)
		var pb2: int = pri.get(str(_type_info(team, b)[0]), 6)
		if pa != pb2:
			return pa < pb2
		var ia := SPAWN_ORDER.find(a)
		var ib := SPAWN_ORDER.find(b)
		return (ia if ia >= 0 else 99) < (ib if ib >= 0 else 99))
	return keys


func _spawn_armies() -> void:
	# ön safta mızrakçılar, arkasında kılıçlılar, kanatta atlılar, en arkada okçular; sığmayanlar takviye olarak bekler
	for team in 2:
		var army := _army(team)
		var total := 0
		for k in army:
			total += int(army[k])
		var ratio: float = minf(1.0, float(field_cap) / maxf(1.0, float(total)))
		var n := 0
		for t in _spawn_list(team, army):
			var cnt: int = int(army.get(t, 0))
			if cnt <= 0:
				continue
			if str(_type_info(team, t)[0]) == "cannon":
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
		_spawn_cannons(team, army)
	if trench:
		for t in 2:
			var w: float = maxf(maxf(_archer_count[t], 12) * FILE_W * 1.25 + 8.0, 76.0)
			world.add_trench(anchors[t], facings[t], 120.0)
	if siege:
		_place_wall_archers()
	elif not pb.is_empty() and pb.get("near_town", false):
		var deco := Siege.new()
		add_child(deco)
		deco.town_only(self, CENTER + Vector3(0, 0, -58), Vector3(0, 0, 1), 90.0, enemy_lang)
	if night:
		_give_torches()
	_build_cover_grid()


## Toplar ordunun kanatlarına (kahramanın sağına ve soluna) dizilir
func _spawn_cannons(team: int, army: Dictionary) -> void:
	# toplar ve mancınıklar sadece şehir kuşatmasında
	# toplar: harita oyununda sadece kuşatmada; Savaş Modu'nda (arkadaşla) alınırsa her iki tarafta
	var custom: bool = not pb.is_empty() and pb.get("custom", false)
	# siper savaşında (1700 sonrası) toplar iki tarafta da ordunun gerisinde
	if not custom and not trench and (siege == null or team == 1):
		return
	var list: Array = ["mancinik", "mancinik"] if siege != null and team == 0 else []
	for t in army:
		if str(_type_info(team, t)[0]) == "cannon":
			for i in mini(int(army[t]), 6):
				list.append(t)
	list = list.slice(0, 7)
	var f: Vector3 = facings[team]
	var side := Vector3(-f.z, 0, f.x)
	var base: Vector3 = (CENTER + Vector3(0, 0, 27)) if team == 0 else anchors[team] - f * 7.0
	var w: float = maxf(6.0, clampi(_melee_count[team], 1, 8) * FILE_W * 0.5) + 6.0
	var behind: bool = siege == null
	if behind:
		# saha ve siper savaşında toplar ordunun arkasında, tek hat
		base = anchors[team] - f * 17.0
	for i in list.size():
		var c := Cannon.new()
		add_child(c)
		var info := _type_info(team, list[i])
		_next_seed += 1
		c.setup(self, team, float(info[2]), str(info[1]), _next_seed, str(list[i]))
		var sg := -1.0 if i % 2 == 0 else 1.0
		var p: Vector3 = base + side * sg * (w + (i / 2) * 4.5) - f * ((i / 2) * 1.5)
		if behind:
			p = base + side * (float(i) - float(list.size() - 1) * 0.5) * 6.0
		p.y = world.height_at(p.x, p.z)
		c.global_position = p
		c.rotation.y = atan2(-f.x, -f.z)
		cannons.append(c)


## Gülle düştü: yakındaki düşmanlar yaralanır, kendi tarafımıza zarar yok
func cannon_impact(c: Cannon, at: Vector3, r: float, dmg: float) -> void:
	for oc in cannons:
		if oc.team != c.team and not oc.dead and oc.global_position.distance_to(at) < r + 1.0:
			oc.kill_crew(at)
	for u in units:
		if u.team == c.team or not u.alive:
			continue
		var d: float = u.global_position.distance_to(at)
		if d < r:
			u.morale -= 6.0 if not trench else 2.5
			var k: float = 1.1 - d / r
			# siperde çömelen asker toprağın arkasında daha az yaralanır
			if trench and u.body.position.y > 0.1:
				k *= 0.45
			u.take_hit(dmg * k, at)
		elif d < r * 2.5:
			u.morale -= 2.5 if not trench else 0.8
	if hero_alive():
		var dh := hero.global_position.distance_to(at)
		if c.team == 1 and dh < r:
			hero.take_hit(dmg * 0.55 * (1.1 - dh / r), at)
		if dh < 30.0:
			rig.shake = maxf(rig.shake, 0.9 * (1.0 - dh / 30.0))


func _spawn_unit(team: int, t: String) -> Unit:
	var info := _type_info(team, t)
	var u := Unit.new()
	add_child(u)
	_next_seed += 1
	u.setup(self, team, info[0], info[1], _next_seed, info[2], info[3])
	u.unit_type = t
	if u.is_cavalry():
		_slot_cache[u] = _cav_count[team]
		_cav_count[team] += 1
	elif u.is_ranged():
		_slot_cache[u] = _archer_count[team]
		_archer_count[team] += 1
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
		for kind in _spawn_list(team, reserve[team]):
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
	if trench:
		if u.is_cavalry():
			# süvari yedekte: ekranın dışında, kanatlarda bekler; hücumda gelir
			var sg := 1.0 if idx % 2 == 0 else -1.0
			return side * sg * (58.0 + (idx / 2 % 5) * 2.2 + jit.x) - f * (16.0 + (idx / 10) * 2.5)
		if u.is_ranged():
			var tot: int = _archer_count[u.team]
			var per := maxi(tot, 1)   # bütün tüfekliler siperde yan yana tek hat
			var r := idx / per
			var in_r: int = mini(per, tot - r * per)
			return side * ((idx % per - (in_r - 1) * 0.5) * FILE_W * 1.25 + jit.x * 0.3) - f * (r * 1.5 + jit.y * 0.2)
		var mt: int = _melee_count[u.team]
		var pm := 14
		var rm := idx / pm
		var in_m: int = mini(pm, mt - rm * pm)
		return side * ((idx % pm - (in_m - 1) * 0.5) * FILE_W * 1.1 + jit.x) - f * (3.8 + rm * RANK_D + jit.y)
	if u.is_cavalry():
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


func order_for(u: Unit) -> String:
	var o: String = orders[1] if u.team == 1 else str(group_orders.get(u.cmd_group(), orders[0]))
	# siper savaşında HÜCUM: tüfekliler siperden çıkıp süngüyle saldırır
	if trench and o == "attack" and u.kind == "musket":
		return "melee"
	return o


## SAVUN: asker emri aldığı yerde (ya da birliğinin safında) durur
func hold_point(u: Unit) -> Vector3:
	if u.wall_pos != Vector3.ZERO:
		return u.wall_pos
	if u.team == 0 and _hold.has(u):
		return _hold[u]
	return anchors[u.team] + formation_offset(u)


## Hedef seçimi: yakın olan ama başkalarının zaten sardığı düşmanı daha az tercih eder
func pick_target(u: Unit, radius: float) -> Node3D:
	var best: Node3D = null
	var bs := radius
	for o in units:
		if o.team == u.team or not o.alive:
			continue
		var d: float = u.global_position.distance_to(o.global_position)
		if d > radius:
			continue
		var sc: float = d + 2.4 * float(_attackers.get(o, 0)) * (0.0 if u.target == o else 1.0)
		if o.state == Unit.S.FLEE:
			sc += 6.0
		if sc < bs:
			bs = sc
			best = o
	if u.team == 1 and hero_alive():
		var dh := u.global_position.distance_to(hero.global_position) - 2.0 + 2.0 * float(_attackers.get(hero, 0)) * (0.0 if u.target == hero else 1.0)
		if dh < bs:
			best = hero
	return best


func _count_attackers() -> void:
	_attackers.clear()
	for u in units:
		if u.alive and u.target and is_instance_valid(u.target) and u.state in [Unit.S.MELEE, Unit.S.MOVE]:
			if u.global_position.distance_to(u.target.global_position) < 9.0:
				_attackers[u.target] = int(_attackers.get(u.target, 0)) + 1


## Yerdeki yaralının iniltisi (bazen kendi dilinde "yaralandım")
func groan(u: Unit) -> void:
	if _rng.randf() < 0.25:
		if u.team == 0:
			voice(0, "asker_3", u.global_position, 9.0)
		else:
			voice(1, ev(4), u.global_position, 11.0)
	else:
		sfx_at("player_hurt", u.global_position, -9.0, _rng.randf_range(0.72, 0.92))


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


## Takımın gerisi (kaçanlar bu yöne çekilir)
func retreat_dir(team: int) -> Vector3:
	var d: Vector3 = rallies[team] - CENTER
	d.y = 0.0
	return d.normalized() if d.length() > 0.1 else Vector3(0, 0, 1)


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


func _build_grid() -> void:
	_grid.clear()
	for o in units:
		if o.state == Unit.S.DEAD:
			continue
		var k := Vector2i(floori(o.global_position.x / 2.0), floori(o.global_position.z / 2.0))
		if _grid.has(k):
			_grid[k].append(o)
		else:
			_grid[k] = [o]


func _build_cover_grid() -> void:
	_cover_grid.clear()
	for c in world.covers:
		var cp: Vector3 = c[0]
		var r: float = c[1]
		for gx in range(floori((cp.x - r) / 4.0), floori((cp.x + r) / 4.0) + 1):
			for gz in range(floori((cp.z - r) / 4.0), floori((cp.z + r) / 4.0) + 1):
				var k := Vector2i(gx, gz)
				if _cover_grid.has(k):
					_cover_grid[k].append(c)
				else:
					_cover_grid[k] = [c]


func separation(u: Unit) -> Vector3:
	var push := Vector3.ZERO
	var gx := floori(u.global_position.x / 2.0)
	var gz := floori(u.global_position.z / 2.0)
	var near: Array = []
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var cell = _grid.get(Vector2i(gx + dx, gz + dz))
			if cell:
				near.append_array(cell)
	for o in near:
		if o == u or o.state == Unit.S.DEAD:
			continue
		var d: Vector3 = u.global_position - o.global_position
		d.y = 0.0
		var l: float = d.length()
		var r: float = 1.7 if (u.horse or o.horse) else 0.95
		if l < r and l > 0.001:
			push += d / l * (r - l) * 1.4
	if hero:
		var dh := u.global_position - hero.global_position
		dh.y = 0.0
		if dh.length() < 2.0 and dh.length() > 0.01:
			push += dh.normalized() * (2.0 - dh.length())
	return push


func push_out_of_cover(p: Vector3) -> Vector3:
	var cell = _cover_grid.get(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)))
	if cell == null:
		return p
	for c in cell:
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
	# o dilde kayıt yoksa susar (İngiliz askeri Türkçe/Arapça bağırmasın)
	if not GameData.BATTLE_VOICE.has(enemy_lang):
		return ""
	var pre: String = GameData.BATTLE_VOICE[enemy_lang]
	return "%s_%d" % [pre, [0, 1, 2, 0, 3, 4][i]]


## Tüfek: anında isabet ya da ıska, duman ve sert ses
func fire_bullet(shooter: Unit, from: Vector3, target: Node3D) -> void:
	sfx_at("w_dn_tufek", from, -2.0, _rng.randf_range(0.95, 1.05))
	var d := from.distance_to(target.global_position)
	var chance: float = clampf(0.6 - d * 0.008, 0.18 if trench else 0.25, 0.55)
	if _behind_cover(shooter.global_position, target.global_position):
		chance *= 0.4
	if _rng.randf() < chance and is_instance_valid(target) and target.alive:
		target.take_hit(_rng.randf_range(40.0, 55.0), from)
	# barut dumanı
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 14
	p.lifetime = 2.4
	p.mesh = _smoke_mesh
	p.material_override = _smoke_mat
	p.direction = (target.global_position - from).normalized()
	p.spread = 16.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.2
	p.damping_min = 0.8
	p.damping_max = 1.4
	p.gravity = Vector3(0, 0.25, 0)
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.35)); sc.add_point(Vector2(0.4, 1.0)); sc.add_point(Vector2(1, 1.8))
	p.scale_amount_curve = sc
	var gr := Gradient.new()
	gr.set_color(0, Color(0.95, 0.94, 0.9, 0.0))
	gr.set_color(1, Color(0.8, 0.8, 0.78, 0.0))
	gr.add_point(0.08, Color(0.97, 0.96, 0.92, 0.55))
	gr.add_point(0.5, Color(0.88, 0.87, 0.84, 0.32))
	p.color_ramp = gr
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
	Sfx.play("sword_swing", -20.0, _rng.randf_range(0.9, 1.05))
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
				if d.length() < float(GameData.HERO_WEAPONS[hero_melee][4]) and fwd.dot(d.normalized()) > -0.35:
					cands.append([d.length(), u])
		cands.sort_custom(func(a, b): return a[0] < b[0])
		var wi: Array = GameData.HERO_WEAPONS[hero_melee]
		# kahramanın kılıcı düşman topçularına da değer
		for cn in cannons:
			if cn.team == 1 and not cn.dead and cn.global_position.distance_to(r.global_position) < float(wi[4]) + 2.2:
				cn.kill_crew(r.global_position)
				hits += 1
		for i in min(int(wi[5]), cands.size()):
			var u: Unit = cands[i][1]
			u.take_hit(_rng.randf_range(38.0, 52.0) * (1.0 if i == 0 else 0.6) * hero_dmg * float(wi[3]), r.global_position)
			hits += 1
			if not u.alive:
				kills += 1
		if hits > 0:
			Sfx.play("sword_hit", -18.0, _rng.randf_range(0.92, 1.08))
			Sfx.play("hit_flesh", -13.0, _rng.randf_range(0.9, 1.1))
			rig.shake = 0.55 if kills > 0 else 0.35
			_pop(_hit_label, "İSABET!" if kills == 0 else "DÜŞMAN DÜŞTÜ!", Color(1.0, 0.85, 0.4) if kills == 0 else Color(1.0, 0.45, 0.3))
			if kills > 0:
				hero_kills += kills
				_kill_label.text = UI.tr_("Kılıcınla düşen: %d" % hero_kills)
				_pop(_kill_label, "", Color.WHITE)
				if _rng.randf() < 0.3:
					voice(0, "v_turk_old_kill", hero.global_position, 25.0)
		else:
			_pop(_hit_label, "ISKA", Color(0.85, 0.85, 0.85, 0.9)))


func _pop(l: Label, text: String, col: Color) -> void:
	if text != "":
		l.text = UI.tr_(text)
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


# ------------------------------------------------------------------ ayak izleri ve kan izi (tek çizimde yüzlercesi)
var _fp: MultiMeshInstance3D
var _fp_i := 0
var _fp_n := 0
var _bl: MultiMeshInstance3D
var _bl_i := 0
var _bl_n := 0

func _decal_mm(col: Color, size: Vector2, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new(); q.size = size; q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Cannon._soft_tex()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
	add_child(mi)
	return mi


## Silik ayak/nal izi: herkes bırakır
func footprint(at: Vector3, yaw: float, horse: bool) -> void:
	if _fp == null:
		_fp = _decal_mm(Color(0.28, 0.2, 0.12, 0.3), Vector2(0.24, 0.36), 1500)
	var b := Basis(Vector3.UP, yaw)
	if horse:
		b = b.scaled(Vector3(1.4, 1, 1.4))
	_fp.multimesh.set_instance_transform(_fp_i, Transform3D(b, Vector3(at.x, world.height_at(at.x, at.z) + 0.03, at.z)))
	_fp_i = (_fp_i + 1) % 1500
	_fp_n = mini(_fp_n + 1, 1500)
	_fp.multimesh.visible_instance_count = _fp_n


## Koşan askerin ayağından hafif toz (havuzlu, ucuz)
var _puff: MultiMeshInstance3D
var _puffs: Array = []      # [konum, yaş]
var _puff_i := 0
const PUFF_N := 90

func dust_puff(at: Vector3, big: bool) -> void:
	if world == null or world.biome == "kar" or night:
		return
	if _puff == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var q := QuadMesh.new(); q.size = Vector2(1, 1)
		mm.mesh = q
		mm.instance_count = PUFF_N
		_puff = MultiMeshInstance3D.new()
		_puff.multimesh = mm
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = Cannon._soft_tex()
		m.vertex_color_use_as_albedo = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		_puff.material_override = m
		_puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_puff.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
		add_child(_puff)
		for i in PUFF_N:
			_puffs.append([Vector3.ZERO, 9.0, 1.0])
			mm.set_instance_color(i, Color(0, 0, 0, 0))
	_puffs[_puff_i] = [at + Vector3(_rng.randf_range(-0.2, 0.2), 0.25, _rng.randf_range(-0.2, 0.2)), 0.0, 1.6 if big else 1.0]
	_puff_i = (_puff_i + 1) % PUFF_N


func _update_puffs(delta: float) -> void:
	if _puff == null:
		return
	var mm := _puff.multimesh
	var col: Color = Color(0.72, 0.62, 0.46) if world.biome in ["col", "bozkir", "sahil"] else Color(0.6, 0.55, 0.45)
	for i in PUFF_N:
		var p: Array = _puffs[i]
		if float(p[1]) > 1.6:
			continue
		p[1] = float(p[1]) + delta
		var k: float = float(p[1]) / 1.6
		var sz: float = (0.5 + k * 1.3) * float(p[2])
		var pos: Vector3 = p[0] + Vector3(0, k * 0.5, 0)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sz, sz, sz)), pos))
		mm.set_instance_color(i, Color(col.r, col.g, col.b, 0.22 * (1.0 - k)))


## Yerde kan lekesi (yaralı sürünürken iz bırakır)
func blood_stain(at: Vector3, s := 1.0) -> void:
	if _bl == null:
		_bl = _decal_mm(Color(0.35, 0.02, 0.02, 0.6), Vector2(0.55, 0.55), 600)
	var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, 1, s))
	_bl.multimesh.set_instance_transform(_bl_i, Transform3D(b, Vector3(at.x, world.height_at(at.x, at.z) + 0.035, at.z)))
	_bl_i = (_bl_i + 1) % 600
	_bl_n = mini(_bl_n + 1, 600)
	_bl.multimesh.visible_instance_count = _bl_n


## Savaş alanının dışına çıkılmaz
func clamp_to_field(p: Vector3) -> Vector3:
	var d := Vector2(p.x - CENTER.x, p.z - CENTER.z)
	if d.length() > 92.0:
		d = d.normalized() * 92.0
		p.x = CENTER.x + d.x
		p.z = CENTER.z + d.y
	return p


## Vurulan yerde kan/toz sıçrar
func blood(at: Vector3, from: Vector3) -> void:
	blood_stain(at, 0.7)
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
				sfx_at("shield_hit", u.global_position, -8.0)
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
	if name == "" or (ended and name != "bey_7"):
		return
	# başka milletten oynuyorsan askerlerin kendi dilinde bağırır (tarihî savaş nidaları)
	if team == 0 and not pb.is_empty() and _player_nat() != "tr":
		var nat: String = _player_nat()
		if nat != "tr":
			name = GameData.player_voice(nat, name)
			if name == "":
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
	if siege and not siege.breached() and o in ["attack", "melee"]:
		Sfx.click()
		_pop(_hit_label, "ÖNCE SURDA GEDİK AÇILMALI!", Color(1.0, 0.6, 0.3))
		return
	Sfx.click()
	orders[0] = o
	var f: Vector3 = Vector3(-sin(hero.rotation.y), 0, -cos(hero.rotation.y))
	var to_enemy := enemy_center(0) - hero.global_position
	to_enemy.y = 0.0
	if to_enemy.length() > 1.0:
		f = to_enemy.normalized()
	# hangi gruplar bu emri alıyor
	var gs: Array = GROUPS if sel_group == "hepsi" else [sel_group]
	for g in gs:
		var go := o
		if g != "okcu" and o == "fire":
			go = "defend" if sel_group == "hepsi" else str(group_orders[g])
		elif g != "okcu" and o == "melee":
			go = "attack"
		group_orders[g] = go
		if go == "defend" and trench:
			# SİPERDE KAL: herkes siperdeki kendi yerine döner
			for u in units:
				if u.team == 0 and u.cmd_group() == g:
					_hold.erase(u)
		elif go == "defend":
			for u in units:
				if u.team == 0 and u.alive and u.cmd_group() == g:
					_hold[u] = u.global_position + f * 0.8
		else:
			for u in units:
				if u.team == 0 and u.cmd_group() == g:
					_hold.erase(u)
	# piyade/mızraklı ilk kez saldırıyorsa birlik merkezi askerlerin şu anki ortası olur
	if o in ["attack", "melee"] and ("piyade" in gs or "mizrak" in gs):
		facings[0] = f
		var c := Vector3.ZERO
		var n := 0
		for u in units:
			if u.team == 0 and u.alive and not u.is_ranged() and not u.is_cavalry():
				c += u.global_position
				n += 1
		anchors[0] = c / n + f * 1.5 if n > 0 else hero.global_position + f * 4.0
	var line: String = {"attack": "bey_1", "defend": "bey_2", "follow": "bey_3", "fire": "bey_4", "melee": "bey_1", "retreat": "bey_5"}[o]
	_voice_cd["team0"] = -100.0
	voice(0, line, hero.global_position, 0.5)
	get_tree().create_timer(1.3, false).timeout.connect(func():
		_voice_cd["team0"] = -100.0
		voice(0, "asker_0" if o != "attack" else "asker_1", hero.global_position + f * 6.0, 2.0))
	if o == "attack" and sel_group in ["hepsi", "piyade", "atli"]:
		_crowd_cry( -9.0)
		if trench:
			Sfx.play("war_horn", -6.0)
			if sel_group in ["hepsi", "atli"]:
				_pop(_hit_label, "SÜVARİLER GELİYOR!", UI.GOLD)
	_refresh_group_btns()


func select_group(g: String) -> void:
	Sfx.click()
	sel_group = g
	_refresh_group_btns()


func _refresh_group_btns() -> void:
	for g in _group_btns:
		var b: Button = _group_btns[g]
		var cnt := 0
		for u in units:
			if u.team == 0 and u.alive and (g == "hepsi" or u.cmd_group() == g):
				cnt += 1
		var sub: String = "" if g == "hepsi" else str(ORDER_NAMES.get(group_orders[g], ""))
		b.text = "%s (%d)\n%s" % [UI.tr_(GROUP_NAMES[g]), cnt, sub] if sub != "" else "%s (%d)" % [UI.tr_(GROUP_NAMES[g]), cnt]
		b.add_theme_color_override("font_color", UI.GOLD if g == sel_group else UI.CREAM)
		b.modulate = Color(1.15, 1.05, 0.85) if g == sel_group else Color(1, 1, 1)
	# okçu emirleri yalnız okçular (ya da hepsi) seçiliyken anlamlı
	for k in ["fire", "melee"]:
		if _order_btns.has(k):
			(_order_btns[k] as Button).disabled = not (sel_group in ["hepsi", "okcu"])


func _enemy_ai(delta: float) -> void:
	_enemy_t += delta
	if siege:
		# kuşatılan şehir: okçular surdan atar, piyade gediği tutar
		orders[1] = "fire" if not siege.breached() else "defend"
		_chatter(delta)
		if strength_ratio(1) < 0.25:
			orders[1] = "retreat"
		return
	if trench:
		# düşman siperinden ateş eder; bir süre sonra ya da biz yaklaşınca hücuma kalkar
		if orders[1] in ["defend", "fire"]:
			orders[1] = "fire"
			if _enemy_t > _enemy_charge_t or strength_ratio(1) > 1.8:
				orders[1] = "attack"
				voice(1, ev(0), anchors[1], 20.0)
				Sfx.play("war_horn", -8.0)
		_chatter(delta)
		if strength_ratio(1) < 0.2:
			orders[1] = "retreat"
		return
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
	if team == 0:
		if not (group_orders.piyade in ["attack", "melee"] or group_orders.mizrak in ["attack", "melee"]):
			return
	elif orders[team] != "attack":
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
		if u.team == team and u.alive and not u.is_ranged() and not u.is_cavalry() and u.state == Unit.S.MOVE:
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
		if u.is_ranged():
			lines = ["v_turk_old_ok", "asker_1"]
		voice(0, lines[_rng.randi() % lines.size()], u.global_position, 7.0)
	elif _rng.randf() < 0.55:
		var glines := [ev(1), ev(0), ev(3)]
		if u.is_ranged():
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
	sw.button_down.connect(func():
		if hero_weapon == "kilic":
			hero.swing()
		else:
			hero_shoot())
	# silah değiştir: kılıç / yay / tüfek
	_wpn_btn = UI.button(_wpn_text(), 16, Vector2(170, 50))
	if hero and hero.body and hero_melee != "kilic":
		hero.body.set_weapon(str(GameData.HERO_WEAPONS[hero_melee][2]))
	_wpn_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_wpn_btn.position = Vector2(-200, -300)
	_wpn_btn.pressed.connect(_cycle_weapon)
	hud.add_child(_wpn_btn)
	hud.add_child(sw)
	# alt orta: önce birlik seç, sonra emir ver
	var grow := HBoxContainer.new()
	grow.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow.position = Vector2(-360, -160)
	grow.add_theme_constant_override("separation", 6)
	hud.add_child(grow)
	for g in ["hepsi", "atli", "piyade", "mizrak", "okcu"]:
		var gb := UI.button(GROUP_NAMES[g], 15, Vector2(138, 62))
		var gg: String = g
		gb.pressed.connect(func(): select_group(gg))
		grow.add_child(gb)
		_group_btns[g] = gb
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.position = Vector2(-400, -86)
	row.add_theme_constant_override("separation", 6)
	hud.add_child(row)
	var order_labels := [["attack", "SALDIR"], ["defend", "SAVUN"], ["follow", "BENİ TAKİP ET"], ["fire", "OK AT"], ["melee", "KILIÇLA SALDIR"], ["retreat", "GERİ ÇEKİL"]]
	if trench:
		order_labels = [["attack", "HÜCUM!"], ["defend", "SİPERDE KAL"], ["follow", "BENİ TAKİP ET"], ["fire", "ATEŞ SERBEST"], ["melee", "SÜNGÜ HÜCUMU"], ["retreat", "SİPERE DÖN"]]
	for pair in order_labels:
		var b := UI.button(pair[1], 16, Vector2(128, 62))
		var o: String = pair[0]
		b.pressed.connect(func(): give_order(o))
		row.add_child(b)
		_order_btns[o] = b
	# sol alt: küçük savaş haritası (bizimkiler yeşil, düşman kırmızı)
	_minimap = Control.new()
	_minimap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_minimap.position = Vector2(18, -232)
	_minimap.size = Vector2(214, 214)
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.draw.connect(_draw_minimap)
	hud.add_child(_minimap)
	_refresh_group_btns.call_deferred()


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
	var body := "Bizans birliği kıyıya çıktı. Alp, yanındaki akıncılarla onları denize dökmeli.\n\nÖnce birliği seç (atlılar, kılıçlılar, mızraklılar, okçular ya da hepsi), sonra emir ver: SALDIR, SAVUN, BENİ TAKİP ET, OK AT, KILIÇLA SALDIR, GERİ ÇEKİL. Onlar da kendi akıllarıyla siper alır, yaralıyı kurtarır, kanattan dolanır.\nDikkat: Bizans mızrakları atına karşı duvar örer, onları yandan vur."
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
	if siege:
		# kuşatma: mancınıklar surları döverken okçular ateş eder, piyade bekler
		get_tree().create_timer(1.5, false).timeout.connect(func(): give_order("fire"))
		_pop(_hit_label, "MANCINIKLAR SURLARI DÖVÜYOR", UI.GOLD)
	elif trench:
		# siperde mevzilen, ateş serbest; HÜCUM emrini sen verirsin
		_enemy_charge_t = _rng.randf_range(55.0, 80.0)
		orders[1] = "fire"
		get_tree().create_timer(1.5, false).timeout.connect(func(): give_order("fire"))
	if not siege and not trench:
		get_tree().create_timer(2.0, false).timeout.connect(func(): give_order("attack"))
	get_tree().create_timer(3.5, false).timeout.connect(func(): voice(1, ev(3), anchors[1], 20.0))


func _make_watch_box() -> void:
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.position = Vector2(-300, 70)
	box.add_theme_constant_override("separation", 14)
	hud.add_child(box)
	_watch_box = box
	var l := UI.label("İZLİYORSUN · ordunu yapay zekâ yönetiyor", 22, UI.GOLD, true)
	box.add_child(l)
	var b := UI.button("KONTROLÜ AL", 20, Vector2(200, 54))
	b.pressed.connect(func():
		Sfx.click()
		watch = false
		ai_drive = false
		box.queue_free())
	box.add_child(b)


## İzleme modunda kahraman ve birlikler kendi kendine savaşır
func _watch_ai(delta: float) -> void:
	if not hero_alive():
		return
	var e: Node3D = null
	var bd := 1e9
	for u in units:
		if u.team == 1 and u.alive:
			var d: float = hero.global_position.distance_to(u.global_position)
			if d < bd:
				bd = d
				e = u
	if e and _t > 7.0:
		var to: Vector3 = e.global_position - hero.global_position
		hero.steer_dir = Vector2(to.x, to.z).normalized() * (1.0 if bd > 4.0 else 0.35)
		if bd < 3.6:
			hero.swing()
	else:
		hero.steer_dir = Vector2.ZERO
	_ai_t -= delta
	if _ai_t <= 0.0:
		_ai_t = 6.0
		if trench:
			if _t > 35.0 and group_orders.piyade != "attack":
				sel_group = "hepsi"
				give_order("attack")
		elif _t < 14.0:
			sel_group = "okcu"
			give_order("fire")
			sel_group = "hepsi"
		elif strength_ratio(0) < 0.35:
			sel_group = "hepsi"
			give_order("retreat")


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
	if not pb.is_empty() and pb.get("custom", false):
		GameState.pending_battle = {}
	elif not pb.is_empty() and not ended:
		# haritadan gelinmişse: geri çekilme sayılır
		GameState.battle_result = _result(false)
		get_tree().change_scene_to_file("res://scenes/campaign.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _end(win: bool) -> void:
	if ended:
		return
	ended = true
	# emir düğmeleri bitiş ekranının üstüne binmesin
	for b in _group_btns.values():
		(b as Control).get_parent().visible = false
		break
	for b in _order_btns.values():
		(b as Control).get_parent().visible = false
		break
	if _minimap:
		_minimap.visible = false
	if win:
		_voice_cd["team0"] = -100.0
		voice(0, "bey_7", hero.global_position, 1.0)
		get_tree().create_timer(1.8, false).timeout.connect(func(): _crowd_cry( -7.0))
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
		if not u.alive and not u.fled:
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
	if not pb.is_empty() and pb.get("custom", false):
		var mb := UI.button("ANA MENÜ", 24, Vector2(320, 66))
		mb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mb.pressed.connect(func():
			Sfx.click()
			Sfx.stop_world()
			GameState.pending_battle = {}
			get_tree().change_scene_to_file("res://scenes/menu.tscn"))
		box.add_child(mb)
		return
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
		if u.fled:
			continue        # kaçan düşman ölmedi; kaçan askerimiz orduya geri döner
		if u.team == 0 and u.state == Unit.S.DEAD:
			lost[u.unit_type] = int(lost.get(u.unit_type, 0)) + 1
		elif u.team == 1:
			if u.state == Unit.S.DEAD:
				kills += 1
			elif u.state == Unit.S.WOUNDED and win:
				var ours: String = str(GameData.ENEMY_UNITS.get(u.unit_type, GameData.ENEMY_UNITS["e_inf"])[3])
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
		info.text = UI.tr_(a + b)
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


const MAP_R := 75.0

func _draw_minimap() -> void:
	var sz := _minimap.size
	var c := sz * 0.5
	var r := sz.x * 0.5
	_minimap.draw_circle(c, r, Color(0.05, 0.05, 0.04, 0.62))
	_minimap.draw_arc(c, r - 1.0, 0, TAU, 48, Color(0.85, 0.7, 0.35, 0.8), 2.0, true)
	var to_px := func(p: Vector3) -> Vector2:
		var v := Vector2(p.x - CENTER.x, p.z - CENTER.z) / MAP_R * (r - 6.0)
		if v.length() > r - 6.0:
			v = v.normalized() * (r - 6.0)
		return c + v
	for cv in world.covers:
		_minimap.draw_circle(to_px.call(cv[0]), 3.0, Color(0.5, 0.48, 0.42, 0.7))
	for u in units:
		if u.state == Unit.S.DEAD:
			continue
		var col := Color(0.35, 0.95, 0.4) if u.team == 0 else Color(1.0, 0.28, 0.22)
		if not u.alive:
			col.a = 0.35
		var pp: Vector2 = to_px.call(u.global_position)
		if u.is_cavalry():
			_minimap.draw_rect(Rect2(pp - Vector2(2.5, 2.5), Vector2(5, 5)), col)
		else:
			_minimap.draw_circle(pp, 2.2, col)
	if siege:
		for sg in siege.segments:
			var sp2: Vector2 = to_px.call(sg.pos)
			var dv := Vector2(siege.wall_dir.x, siege.wall_dir.z) * 3.0 / MAP_R * (r - 6.0)
			_minimap.draw_line(sp2 - dv, sp2 + dv, Color(0.8, 0.78, 0.7) if sg.alive else Color(0.5, 0.3, 0.2, 0.5), 3.0)
	for cn in cannons:
		var cp: Vector2 = to_px.call(cn.global_position)
		var cc := Color(0.35, 0.95, 0.4) if cn.team == 0 else Color(1.0, 0.28, 0.22)
		_minimap.draw_rect(Rect2(cp - Vector2(4, 4), Vector2(8, 8)), cc, false, 2.0)
	if hero_alive():
		var hp: Vector2 = to_px.call(hero.global_position)
		var a := -hero.rotation.y
		var fw := Vector2(sin(a), -cos(a))
		var sd := Vector2(-fw.y, fw.x)
		_minimap.draw_colored_polygon(PackedVector2Array([hp + fw * 8.0, hp - fw * 5.0 + sd * 5.0, hp - fw * 5.0 - sd * 5.0]), Color(1.0, 0.85, 0.3))


# ------------------------------------------------------------------ döngü
func _process(delta: float) -> void:
	_update_aim(delta)
	_update_puffs(delta)
	_t += delta
	_build_grid()
	_hero_cd -= delta
	if hero_alive():
		if siege:
			var hp2 := push_out_of_cover(hero.global_position)
			hero.global_position = Vector3(hp2.x, hero.global_position.y, hp2.z)
		var hc := clamp_to_field(hero.global_position)
		if hc.x != hero.global_position.x or hc.z != hero.global_position.z:
			hero.global_position = Vector3(hc.x, hero.global_position.y, hc.z)
	if hero:
		world.follow_snow(hero.global_position)
	_hurt_flash.color.a = max(0.0, _hurt_flash.color.a - delta * 0.8)
	if watch and started and not ended:
		_watch_ai(delta)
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
		_att_t -= delta
		if _att_t <= 0.0:
			_att_t = 0.2
			_count_attackers()
			_refresh_group_btns()
		_count_label.text = UI.tr_("Akıncılar: %d (+%d)   •   %s: %d (+%d)" % [a, reserve_left(0), enemy_name, b, reserve_left(1)])
		_reinforce(delta)
		if b == 0 and reserve_left(1) == 0:
			_end(true)
		elif a == 0 and not hero_alive():
			_end(false)
	_update_arrows(delta)
	_bars.queue_redraw()
	_mm_t -= delta
	if _minimap and _mm_t <= 0.0:
		_mm_t = 0.12
		_minimap.queue_redraw()



# ------------------------------------------------------------------ kuşatma
## Düşman okçuları sur üstüne çıkar
func _place_wall_archers() -> void:
	var tops: Array = []
	for sg in siege.segments:
		for k in 3:
			tops.append([sg, (sg.top as Vector3) + siege.wall_dir * (k - 1) * 1.8])
	var i := 0
	for u in units:
		if u.team == 1 and u.is_ranged() and i < tops.size():
			u.wall_pos = tops[i][1]
			u.wall_seg = tops[i][0]
			u.elev = u.wall_pos.y - world.height_at(u.wall_pos.x, u.wall_pos.z)
			u.global_position = u.wall_pos
			i += 1


## Sur yıkıldı: üstündeki okçular düşer, düşman gediği tutar
func on_breach(sg: Dictionary) -> void:
	for u in units:
		if u.wall_seg == sg:
			# yıkılan parçanın üstündekiler merdivenden iner (düşmez)
			u.start_descend(siege.stair_for(u.global_position))
	anchors[1] = (sg.pos as Vector3) - Vector3(0, 0, 4)
	_pop(_hit_label, "SURDA GEDİK AÇILDI! HÜCUM!", UI.GOLD)
	Sfx.play("war_horn", -6.0)
	_crowd_cry( -10.0)


# ------------------------------------------------------------------ gece: meşaleler ve alevli oklar
func _give_torches() -> void:
	var n := 0
	for u in units:
		if u.is_ranged() or u.horse != null:
			continue
		n += 1
		if n % 3 != 0:
			continue
		var t := Node3D.new()
		u.body.add_child(t)
		t.position = Vector3(-0.32, 1.25, -0.25)
		var stick := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.025; cm.bottom_radius = 0.03; cm.height = 0.7
		stick.mesh = cm
		var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.3, 0.2, 0.1)
		stick.material_override = wm
		t.add_child(stick)
		var fl := Cannon._particles(t, t.global_position + Vector3(0, 0.4, 0), 10, 0.5, Color(1.0, 0.75, 0.3, 1.0), Color(1.0, 0.3, 0.05), Vector2(0.3, 0.8), 15.0, 1.5, Vector2(0.25, 0.45), true, false)
		fl.one_shot = false
		fl.explosiveness = 0.0
		fl.position = Vector3(0, 0.4, 0)
		if n % 6 == 0:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.6, 0.25)
			l.light_energy = 1.8
			l.omni_range = 7.0
			l.position = Vector3(0, 0.5, 0)
			t.add_child(l)
	if _arrow_mat:
		_arrow_mat.emission_enabled = true
		_arrow_mat.emission = Color(1.0, 0.5, 0.1)
		_arrow_mat.emission_energy_multiplier = 3.0


# ------------------------------------------------------------------ kahramanın yayı ve tüfeği
func _cycle_weapon() -> void:
	Sfx.click()
	var year := int(pb.get("year", 1299)) if not pb.is_empty() else 1299
	var order := ["kilic", "yay"]
	if year >= 1430 or GameData.TRIAL_ALL_OPEN:
		order.append("tufek")
	hero_weapon = order[(order.find(hero_weapon) + 1) % order.size()]
	_wpn_btn.text = _wpn_text()
	if hero and hero.body:
		hero.body.set_weapon({"kilic": str(GameData.HERO_WEAPONS[hero_melee][2]), "yay": "bow", "tufek": "musket"}[hero_weapon])


func _wpn_text() -> String:
	var nm: String = {"kilic": str(GameData.HERO_WEAPONS[hero_melee][0]).split(" (")[0].to_upper(), "yay": "YAY", "tufek": "TÜFEK"}[hero_weapon]
	return UI.tr_("SİLAH: ") + nm


func hero_shoot() -> void:
	if not hero_alive() or _hero_cd > 0.0:
		return
	_hero_cd = 1.1 if hero_weapon == "yay" else 3.0
	var fwd := -hero.global_transform.basis.z
	var best: Unit = _ranged_target()
	var from := hero.global_position + Vector3(0, 2.2, 0)
	if hero_weapon == "tufek":
		sfx_at("w_dn_tufek", from, 2.0, 1.0)
		rig.shake = maxf(rig.shake, 0.3)
		if best and _rng.randf() < clampf(0.85 - from.distance_to(best.global_position) * 0.01, 0.35, 0.85):
			best.take_hit(_rng.randf_range(55.0, 75.0), from)
			_pop(_hit_label, "İSABET!", Color(1.0, 0.85, 0.4))
		Cannon._particles(self, from + fwd * 0.8, 10, 1.4, Color(0.85, 0.85, 0.82, 0.6), Color(0.8, 0.8, 0.78), Vector2(0.5, 1.5), 20.0, 0.3, Vector2(0.5, 1.2), false)
		return
	if best == null:
		return
	var to2 := best.global_position + Vector3(0, 1.1, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = _arrow_mesh
	mi.material_override = _arrow_mat
	add_child(mi)
	_arrows.append([mi, from, to2, 0.0, from.distance_to(to2) / 40.0, 0, best, 0.75])
	sfx_at("w_turk_yayi", from, -2.0, 1.0)



func _crowd_cry(db: float) -> void:
	var nat: String = _player_nat()
	if nat in ["tr", "ar", "fa"]:
		Sfx.play("crowd_allah_allah", db)
	else:
		Sfx.play("crowd_charge", db)
		Sfx.play("war_horn", db - 6.0)



## Oyuncunun milleti (Savaş Modu'nda seçtiği, hikâyede seferinki)
func _player_nat() -> String:
	if not pb.is_empty() and pb.get("custom", false):
		return str(pb.get("player_nation", "tr"))
	if pb.is_empty() or GameState.sefer.is_empty():
		return "tr"
	return str(GameState.sefer.get("nation", "tr"))



func near_enemy_cannon(u: Unit, r: float) -> Node3D:
	var best: Node3D = null
	var bd := r
	for cn in cannons:
		if cn.team != u.team and not cn.dead:
			var d: float = u.global_position.distance_to(cn.global_position)
			if d < bd:
				bd = d; best = cn
	return best


func on_cannon_silenced(c: Cannon) -> void:
	if c.team == 1:
		_pop(_hit_label, UI.tr_("DÜŞMAN TOPU SUSTURULDU!"), UI.GOLD)



## Yay/tüfekte kahramanın vuracağı düşman: önündeki en yakın (nişan işareti de bunu gösterir)
func _ranged_target() -> Unit:
	if not hero_alive():
		return null
	var fwd := -hero.global_transform.basis.z
	var best: Unit = null
	var bs := 1e9
	for u in units:
		if u.team != 1 or not u.alive:
			continue
		var to: Vector3 = u.global_position - hero.global_position
		var d := to.length()
		if d > 55.0 or d < 1.0:
			continue
		var ang := fwd.angle_to(Vector3(to.x, 0, to.z).normalized())
		var sc := d + ang * 30.0
		if ang < 0.7 and sc < bs:
			bs = sc
			best = u
	return best


var _aim: Node3D
var _aim_t := 0.0
var _aim_u: Unit

## Nişan işareti: menzilli silah kuşanılınca hedef düşmanın başı üstünde kırmızı işaret
func _update_aim(delta: float) -> void:
	if _aim == null:
		_aim = Node3D.new()
		add_child(_aim)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.2, 0.12)
		mat.no_depth_test = true
		mat.render_priority = 10
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new(); tm.inner_radius = 0.42; tm.outer_radius = 0.55; tm.rings = 20; tm.ring_segments = 4
		ring.mesh = tm; ring.material_override = mat
		_aim.add_child(ring)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.22; cm.bottom_radius = 0.0; cm.height = 0.45; cm.radial_segments = 8
		cone.mesh = cm; cone.material_override = mat
		cone.position = Vector3(0, 0.75, 0)
		_aim.add_child(cone)
		_aim.visible = false
	var ranged: bool = hero_weapon in ["yay", "tufek"] and hero_alive() and not ended
	_aim_t -= delta
	if _aim_t <= 0.0:
		_aim_t = 0.1
		_aim_u = _ranged_target() if ranged else null
	if _aim_u == null or not is_instance_valid(_aim_u) or not _aim_u.alive:
		_aim.visible = false
		return
	_aim.visible = true
	_aim.global_position = _aim_u.global_position + Vector3(0, 2.6 + sin(Time.get_ticks_msec() * 0.006) * 0.12, 0)
	_aim.rotation.y += delta * 2.5
