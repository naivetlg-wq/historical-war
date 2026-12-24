class_name Unit
extends Node3D
## Savaştaki tek bir asker. Emir alır ama kendisi de karar verir (Defilade tarzı):
## siper alır, kanattan dolanır, yaralıyı geri çeker, morali bozulunca kaçar,
## mızraklılar atlıya karşı duvar örer.

enum S { HOLD, MOVE, MELEE, SHOOT, COVER, FLEE, WOUNDED, DRAG, DEAD }

var battle: Node
var team := 0                 # 0 = Selçuklu (bizim), 1 = Bizans
var kind := "inf"             # inf (kılıç), spear (mızrak), archer (okçu)
var body: Humanoid
var hp := 100.0
var morale := 80.0
var state := S.HOLD
var target: Node3D            # Unit ya da kahraman
var slot := Vector3.ZERO      # emirden gelen yer
var has_slot := false
var flank := 0.0              # -1 sol, +1 sağ, 0 düz
var speed := 0.0
var facing := 0.0
var cover_pos := Vector3.ZERO
var under_fire := 0.0         # yakınlara ok düşünce artar
var drag_target: Unit         # sürüklediği yaralı
var dragged_by: Unit
var braced := false
var power := 1.0               # birlik gücü (yeniçeri, sipahi daha güçlü)
var horse: Horse               # atlılar için
var unit_type := ""            # ordudaki tür adı (yaya, atli, e_cav ...)
var recover_t := -1.0          # güvenli yere çekilince iyileşme sayacı
var _bleed := 0.0
var _think := 0.0
var _atk_cd := 0.0
var _shot_t := 0.0
var _rng := RandomNumberGenerator.new()
var _drag_left := 0.0
var _flee_from := Vector3.ZERO
var _circle := 0.0             # yakın dövüşte rakibin etrafında hafif dönme
var _circle_t := 0.0
var _crawl := false            # yaralı: sürünerek geri çekilir mi
var _crawl_left := 0.0
var _groan_t := 0.0
var _melee_mode := false       # okçu kılıçla saldırıyor
var base_weapon := ""
var alive: bool:
	get: return state != S.DEAD and state != S.WOUNDED

const RUN := 4.6
const WALK := 2.2


func setup(b: Node, t: int, k: String, outfit: String, seed_: int, pw := 1.0, weapon := "") -> void:
	battle = b
	team = t
	kind = k
	power = pw
	_rng.seed = seed_
	if k == "cav" or k == "hbow":
		horse = Horse.new()
		add_child(horse)
		var hc: Color = [Color(0.32, 0.2, 0.11), Color(0.45, 0.32, 0.2), Color(0.18, 0.13, 0.1), Color(0.6, 0.55, 0.5)][_rng.randi() % 4]
		horse.build(hc, Color(0.5, 0.1, 0.08) if t == 0 else Color(0.2, 0.2, 0.45), false)
	body = Humanoid.new()
	add_child(body)
	var w: String = {"inf": "sword", "spear": "spear", "archer": "bow", "cav": "saber", "musket": "musket", "hbow": "bow"}[k]
	if weapon != "":
		w = weapon
	base_weapon = w
	body.build(outfit, _rng, w)
	if k == "cav" or k == "hbow":
		body.mounted = true
		body.position = Vector3(0, 0.72, 0.05)
	morale = _rng.randf_range(65.0, 90.0)
	if t == 0:
		hp = 110.0
	if horse:
		hp *= 1.3
	hp *= lerpf(1.0, power, 0.6)
	_think = _rng.randf() * 0.3
	_shot_t = _rng.randf_range(0.5, 2.0)
	if not is_ranged() and _rng.randf() < 0.3:
		flank = -1.0 if _rng.randf() < 0.5 else 1.0


func is_cavalry() -> bool:
	return horse != null


func is_ranged() -> bool:
	return kind == "archer" or kind == "musket" or kind == "hbow"


## Komuta grubu: atlılar, kılıçlı piyade, mızraklılar, okçular
func cmd_group() -> String:
	if kind == "cav" or kind == "hbow":
		return "atli"
	if kind == "spear":
		return "mizrak"
	if kind == "archer" or kind == "musket":
		return "okcu"
	return "piyade"


# ------------------------------------------------------------------ hasar
func take_hit(dmg: float, from: Vector3) -> void:
	if not alive:
		return
	hp -= dmg
	morale -= dmg * 0.18
	battle.blood(global_position + Vector3(0, 1.2, 0), from)
	battle.mark(self)
	body.flinch(signf((from - global_position).cross(Vector3.UP).dot(global_transform.basis.z)))
	battle.sfx_at("hit_flesh" if _rng.randf() < 0.6 else "hit_armor", global_position, -4.0)
	if hp <= 0.0:
		_die(from)
	elif hp < 30.0 and _rng.randf() < 0.55:
		_wound(from)


func _die(from: Vector3) -> void:
	state = S.DEAD
	var back := (global_position - from).normalized().dot(-global_transform.basis.z) < 0.0
	body.die(back, _rng.randf_range(-1.0, 1.0))
	if horse:
		horse.die(1.0 if _rng.randf() < 0.5 else -1.0)
	battle.on_unit_down(self, true)
	if dragged_by:
		dragged_by.drag_target = null
		dragged_by = null


var fled := false
var elev := 0.0                # sur üstünde duran okçunun yüksekliği
var wall_pos := Vector3.ZERO
var wall_seg: Dictionary = {}
var _descend: Array = []         # [sur üstü, yer]: surdan merdivenle iniş
var _desc_step := 0
var _trail := 0.0
var _step_d := 0.0

## Savaş alanından kaçıp gitti: sessizce kaybolur, sayılardan düşer
func _vanish() -> void:
	if fled:
		return
	fled = true
	alive = false
	state = S.DEAD
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.6)
	tw.tween_callback(func(): visible = false)


func _wound(from: Vector3) -> void:
	state = S.WOUNDED
	_bleed = _rng.randf_range(24.0, 34.0)
	recover_t = -1.0
	# yarısı sürünerek geri çekilir, kalanı yerde kıvranır
	_crawl = _rng.randf() < 0.75
	_crawl_left = _rng.randf_range(5.0, 11.0)
	_groan_t = _rng.randf_range(1.0, 3.0)
	battle.blood_stain(global_position, 1.2)
	if horse:
		# attan düşer: at yerinde kalır (askerle birlikte sürüklenmez)
		var ht := horse.global_transform
		horse.get_parent().remove_child(horse)
		battle.add_child(horse)
		horse.global_transform = ht
		horse.die(1.0 if _rng.randf() < 0.5 else -1.0)
		horse = null
		body.position = Vector3(0.0, 0.0, 0.0)
	body.die((global_position - from).normalized().dot(-global_transform.basis.z) < 0.0, _rng.randf_range(-1.0, 1.0))
	battle.on_unit_down(self, false)


# ------------------------------------------------------------------ karar
func _physics_process(delta: float) -> void:
	if battle == null or state == S.DEAD:
		return
	under_fire = max(0.0, under_fire - delta)
	_atk_cd -= delta
	if state == S.WOUNDED:
		if dragged_by and is_instance_valid(dragged_by) and dragged_by.state == S.DRAG:
			# kurtaran askerin arkasından sürüklenir
			var p := dragged_by.global_position - dragged_by.global_transform.basis.z * 1.1
			global_position = global_position.lerp(Vector3(p.x, battle.world.height_at(p.x, p.z), p.z), clamp(delta * 6.0, 0.0, 1.0))
		elif recover_t >= 0.0:
			recover_t -= delta
			if recover_t < 0.0:
				# sarılıp ayağa kalkar, savaşa döner
				state = S.HOLD
				hp = 45.0
				morale = 55.0
				body.revive()
				battle.on_unit_back(self)
		else:
			_bleed -= delta
			_suffer(delta)
			if _bleed <= 0.0:
				state = S.DEAD
		return
	_think -= delta
	if _think <= 0.0:
		_think = 0.25 + _rng.randf() * 0.15
		_decide()
	_act(delta)


func _decide() -> void:
	var order: String = battle.order_for(self)
	var hero_near: bool = team == 0 and battle.hero_alive() and global_position.distance_to(battle.hero_pos()) < 12.0
	# moral
	if hero_near:
		morale = min(100.0, morale + 4.0)
	var ratio: float = battle.strength_ratio(team)
	if ratio < 0.5:
		morale -= 1.5
	# siperdeki asker daha dirençli
	if battle.trench and state in [S.SHOOT, S.HOLD] and body.position.y < -0.2:
		morale = minf(100.0, morale + 1.2)
	if state == S.FLEE:
		# saha kenarına kaçmış olan toparlanmaz: savaş alanından çıkıp kaybolur (köşede bekleyip kaçmasın)
		var far: bool = global_position.distance_to(battle.CENTER) > 50.0
		if not far and (morale > 45.0 or (hero_near and morale > 30.0)):
			state = S.HOLD
			battle.voice_rally(self)
		return
	if morale < 20.0 and wall_pos != Vector3.ZERO and battle.siege:
		start_descend(battle.siege.stair_for(global_position))
	if morale < 20.0:
		state = S.FLEE
		_flee_from = battle.enemy_center(team)
		battle.voice_flee(self)
		return
	if state == S.DRAG:
		return
	# okçu kılıca geçti / yaya geri döndü: silah değişir
	var want_melee := is_ranged() and order == "melee"
	if want_melee != _melee_mode and kind != "hbow":
		_melee_mode = want_melee
		body.set_weapon("sword" if want_melee else base_weapon)
	# yaralı arkadaşını kurtar (yakın dövüşte değilse)
	if state != S.MELEE and horse == null and order != "follow" and _rng.randf() < 0.1:
		var w: Unit = battle.find_wounded(self, 16.0)
		if w:
			drag_target = w
			state = S.DRAG
			_drag_left = 0.0
			w.dragged_by = null
			return
	var enemy: Node3D = battle.pick_target(self, 80.0)
	target = enemy
	var d := 999.0
	if enemy:
		d = global_position.distance_to(enemy.global_position)
	# mızrak duvarı: düşman atlı yaklaşınca
	braced = false
	if kind == "spear" and order != "follow" and enemy and enemy.has_method("is_cavalry") and enemy.is_cavalry() and d < 16.0:
		braced = true
		state = S.HOLD
		battle.voice_brace(self)
		return
	if is_ranged() and not _melee_mode:
		_decide_archer(order, enemy, d)
		return
	# yakın dövüş birlikleri
	if enemy and d < (3.2 if horse else 2.6):
		state = S.MELEE
		return
	match order:
		"retreat":
			slot = battle.rally_point(team) + battle.formation_offset(self)
			state = S.MOVE
		"defend", "fire":
			slot = battle.hold_point(self)
			state = S.MELEE if (enemy and d < 7.0) else S.MOVE
		"follow":
			if team == 0 and battle.hero_alive():
				slot = battle.hero_pos() + _wedge_offset()
			state = S.MELEE if (enemy and d < 5.0) else S.MOVE
		_:  # attack / melee
			# yakında susturulmamış düşman topu varsa topçuları kesmeye git
			var cn: Node3D = battle.near_enemy_cannon(self, 14.0)
			if cn and (enemy == null or global_position.distance_to(cn.global_position) < d):
				slot = cn.global_position
				state = S.MOVE
				return
			if enemy:
				var near_front: bool = battle.anchor(team).distance_to(enemy.global_position) < 15.0
				# atlılar safı beklemez, doğrudan hücum eder
				if horse or _melee_mode or d < 12.0 or near_front:
					var side := Vector3(enemy.global_position.z - global_position.z, 0, -(enemy.global_position.x - global_position.x)).normalized()
					var off: Vector3 = side * flank * clamp((d - 4.0) * 0.5, 0.0, 6.0)
					slot = enemy.global_position + off
					state = S.MOVE if d > 2.6 else S.MELEE
				else:
					# safı bozmadan ilerle
					slot = battle.anchor(team) + battle.formation_offset(self)
					state = S.MOVE
			else:
				# düşman uzakta (siperden hücum): düşman tarafına doğru koş
				var ec: Vector3 = battle.enemy_center(team)
				if ec != Vector3.ZERO and global_position.distance_to(ec) > 4.0:
					slot = ec
					state = S.MOVE
				else:
					state = S.HOLD


func _decide_archer(order: String, enemy: Node3D, d: float) -> void:
	if kind == "hbow":
		_decide_horse_archer(order, enemy, d)
		return
	if order == "retreat":
		slot = battle.rally_point(team) + battle.formation_offset(self)
		state = S.MOVE
		return
	if enemy == null:
		state = S.HOLD
		return
	# yakına düşman gelirse geri çekil (siperdeki tüfekli yerinde kalıp ateş eder)
	if d < 7.0 and not battle.trench:
		var away := (global_position - enemy.global_position).normalized()
		slot = global_position + away * 8.0
		state = S.MOVE
		return
	# siper savaşında SİPERDE KAL / ATEŞ: önce siperdeki yerine dön, oradan ateş et
	if battle.trench and order in ["defend", "fire"]:
		var hp: Vector3 = battle.hold_point(self)
		if global_position.distance_to(hp) > 1.2:
			slot = hp
			state = S.MOVE
			return
	var max_r := 52.0 if order == "fire" else 42.0
	if kind == "musket":
		max_r = 40.0 if order == "fire" else 34.0
		if battle.trench:
			max_r = 78.0
	if d <= max_r:
		# atış yerinde siper varsa ona geç
		if under_fire > 0.0 and state != S.COVER and _find_cover(enemy.global_position, 6.0):
			state = S.COVER
			return
		state = S.SHOOT if state != S.COVER else S.COVER
		return
	# menzile yaklaş
	match order:
		"defend", "fire":
			slot = battle.hold_point(self)
			if global_position.distance_to(slot) < 2.0:
				state = S.HOLD
				return
		"follow":
			slot = battle.hero_pos() + _wedge_offset() * 1.3 if battle.hero_alive() else global_position
		_:
			# okçular kendi bloğunda, piyadenin arkasında yürür
			slot = battle.anchor(team) + battle.formation_offset(self)
	state = S.MOVE


## Atlı okçu: menzile girer, oklar, düşman yaklaşınca atını çevirip uzaklaşır
func _decide_horse_archer(order: String, enemy: Node3D, d: float) -> void:
	match order:
		"retreat":
			slot = battle.rally_point(team) + battle.formation_offset(self)
			state = S.MOVE
			return
		"follow":
			if team == 0 and battle.hero_alive():
				slot = battle.hero_pos() + _wedge_offset() * 1.4
				if enemy and d < 32.0:
					state = S.SHOOT
				else:
					state = S.MOVE
				return
		"defend":
			slot = battle.hold_point(self)
			# SİPERDE KAL: önce siperdeki yerine döner, oradan ateş eder
			if battle.trench and global_position.distance_to(slot) > 1.2:
				state = S.MOVE
				return
			state = S.SHOOT if (enemy and d < (78.0 if battle.trench else 40.0)) else S.MOVE
			return
		"melee":
			if enemy:
				slot = enemy.global_position
				state = S.MELEE if d < 3.2 else S.MOVE
				return
	if enemy == null:
		state = S.HOLD
		return
	if d < 11.0:
		var away := (global_position - enemy.global_position).normalized()
		var side := Vector3(-away.z, 0, away.x) * flank
		slot = global_position + (away + side * 0.6).normalized() * 14.0
		state = S.MOVE
	elif d < 34.0:
		state = S.SHOOT
	else:
		slot = enemy.global_position + (global_position - enemy.global_position).normalized() * 26.0
		state = S.MOVE


## Yerdeki yaralı: kimse yardım etmese de geri geri sürünür ya da acıyla kıvranır
func _suffer(delta: float) -> void:
	_groan_t -= delta
	if _groan_t <= 0.0:
		_groan_t = _rng.randf_range(3.0, 6.5)
		battle.groan(self)
	if _crawl and _crawl_left > 0.0:
		var away: Vector3 = battle.rally_point(team) - global_position
		away.y = 0.0
		if away.length() > 1.0:
			var step := 0.32 * delta * (0.6 + 0.4 * absf(sin(_bleed * 4.0)))
			_crawl_left -= step
			_trail += step
			if _trail > 0.45:
				_trail = 0.0
				battle.blood_stain(global_position, 0.6)
			var np: Vector3 = global_position + away.normalized() * step
			np.y = battle.world.height_at(np.x, np.z)
			global_position = np
			rotation.y = lerp_angle(rotation.y, atan2(away.x, away.z), delta * 1.5)
	else:
		# kıvranma: gövde hafifçe sağa sola döner
		rotation.y += sin(_bleed * 2.3) * delta * 0.35


func _find_cover(threat: Vector3, radius := 9.0) -> bool:
	var best := 1e9
	var found := false
	for c in battle.world.covers:
		var cp: Vector3 = c[0]
		var dd := global_position.distance_to(cp)
		if dd > radius + float(c[1]):
			continue
		# siperin düşmana bakmayan tarafı
		var away := (cp - threat)
		away.y = 0.0
		var spot: Vector3 = cp + away.normalized() * (float(c[1]) + 0.7)
		if battle.spot_taken(spot, self):
			continue
		var score := dd
		if score < best:
			best = score
			cover_pos = spot
			found = true
	return found


func _formation_offset(spacing: float) -> Vector3:
	var idx: int = battle.slot_index(self)
	var row := 0 if kind != "archer" else 1
	var cols := 8
	var c := idx % cols
	var r := idx / cols + row
	var f: Vector3 = battle.facing_dir(team)
	var side := Vector3(-f.z, 0, f.x)
	return side * (c - cols * 0.5 + 0.5) * spacing - f * r * spacing * 1.4


func _wedge_offset() -> Vector3:
	var idx: int = battle.slot_index(self)
	var f: Vector3 = battle.facing_dir(team)
	var side := Vector3(-f.z, 0, f.x)
	var rank := idx / 2 + 1
	var s := -1.0 if idx % 2 == 0 else 1.0
	return -f * (3.0 + rank * 1.5) + side * s * rank * 1.1


## Surdan merdivenle in (düşerek değil)
func start_descend(st: Array) -> void:
	if st.is_empty():
		wall_pos = Vector3.ZERO; wall_seg = {}; elev = 0.0
		return
	_descend = st
	_desc_step = 0
	wall_seg = {}


func _do_descend(delta: float) -> bool:
	if _descend.is_empty():
		return false
	var tgt: Vector3 = _descend[_desc_step]
	var to := Vector3(tgt.x - global_position.x, 0, tgt.z - global_position.z)
	var d := to.length()
	var sp := WALK + 0.6
	body.set_run_speed(sp)
	if d < 0.4:
		if _desc_step == 0:
			_desc_step = 1
		else:
			_descend = []
			wall_pos = Vector3.ZERO
			elev = 0.0
			state = S.HOLD
		return true
	var np := global_position + to / d * minf(d, sp * delta)
	var ground: float = battle.world.height_at(np.x, np.z)
	if _desc_step == 0:
		np.y = ground + elev                       # sur üstünde merdivene yürür
	else:
		# merdivenden iner: yükseklik yere doğru azalır
		var full: float = Vector2(_descend[1].x - _descend[0].x, _descend[1].z - _descend[0].z).length()
		var k: float = clampf(1.0 - d / maxf(full, 0.1), 0.0, 1.0)
		elev = lerpf(_descend[0].y - battle.world.height_at(_descend[0].x, _descend[0].z), 0.0, k)
		np.y = ground + elev
	global_position = np
	_face_to(np + to, delta)
	return true


# ------------------------------------------------------------------ hareket ve eylem
func _act(delta: float) -> void:
	if _do_descend(delta):
		return
	var goal := global_position
	var want_speed := 0.0
	# siperde: toprağın arkasına çömelir, ateş ederken başını uzatır
	if horse == null and battle.trench:
		# siper yere kazılı: içindeyken beline kadar toprağın altında, ateşte omuzları çıkar
		var in_tr: bool = state in [S.SHOOT, S.HOLD, S.COVER] and global_position.distance_to(battle.hold_point(self)) < 2.8
		# kazılı siperin içinde: tabanda durur, ateşte basamağa çıkıp torbaların üstünden nişan alır
		var low: float = 0.2 if in_tr else 0.0
		if in_tr and state == S.SHOOT and body.reload_t < 0.0:
			low = 0.65
		body.position.y = move_toward(body.position.y, low, delta * (2.4 if low == 0.0 else 1.6))
	match state:
		S.MOVE:
			goal = slot
			var dd := Vector2(slot.x - global_position.x, slot.z - global_position.z).length()
			if dd > 3.5:
				want_speed = RUN
			elif dd > 0.3:
				want_speed = clamp(dd * 1.3, 0.6, WALK + 0.4)
			else:
				want_speed = 0.0
		S.COVER:
			goal = cover_pos
			var dd2 := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
			want_speed = RUN if dd2 > 0.6 else 0.0
			if dd2 < 0.8 and is_ranged() and target:
				_shoot(delta)
		S.MELEE:
			if target and is_instance_valid(target):
				var tp: Vector3 = target.global_position
				var dm := global_position.distance_to(tp)
				# rakibin önüne değil, etrafında kendine bir yer bulur (üst üste binmez)
				_circle_t -= delta
				if _circle_t <= 0.0:
					_circle_t = _rng.randf_range(1.2, 2.6)
					_circle = _rng.randf_range(-0.7, 0.7)
				var from_t := global_position - tp
				from_t.y = 0.0
				if from_t.length() < 0.05:
					from_t = Vector3(_rng.randf() - 0.5, 0, _rng.randf() - 0.5)
				var ring := 2.3 if horse else 1.6
				goal = tp + from_t.normalized().rotated(Vector3.UP, _circle * delta * 6.0) * ring
				var dg := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
				want_speed = RUN if dg > 2.0 else clamp(dg * 1.6, 0.0, WALK)
				if dm < (3.2 if horse else 2.4) and _atk_cd <= 0.0:
					_melee()
		S.SHOOT:
			_shoot(delta)
		S.FLEE:
			# kaçan asker kendi gerisine doğru koşar ve savaş alanından çıkınca kaybolur (denize, dağa dağılmaz)
			var back: Vector3 = battle.rally_point(team) + battle.retreat_dir(team) * 60.0
			var away := back - global_position
			away.y = 0.0
			goal = global_position + away.normalized() * 10.0
			want_speed = RUN * 1.05
			if global_position.distance_to(battle.CENTER) > 66.0:
				_vanish()
		S.DRAG:
			if drag_target == null or not is_instance_valid(drag_target) or drag_target.state != S.WOUNDED:
				drag_target = null
				state = S.HOLD
			elif drag_target.dragged_by != self:
				# yaralıya git
				goal = drag_target.global_position
				want_speed = RUN
				if global_position.distance_to(goal) < 1.4:
					drag_target.dragged_by = self
					_drag_left = 12.0
					battle.voice_drag(self)
			else:
				var back: Vector3 = battle.rally_point(team)
				goal = global_position + (back - global_position).normalized() * 3.0
				want_speed = WALK * 0.8
				_drag_left -= want_speed * delta
				if _drag_left <= 0.0:
					drag_target.recover_t = 5.0
					drag_target.dragged_by = null
					drag_target = null
					state = S.HOLD
		S.HOLD:
			if braced and target:
				_face_to(target.global_position, delta)
				if global_position.distance_to(target.global_position) < 3.0 and _atk_cd <= 0.0:
					_melee()
	# yürü (atlılar iki kat hızlı; atlı okçu kılıçlı atlıdan yavaş, yakalanabilir)
	if horse:
		want_speed *= 2.1 if kind != "hbow" else 1.55
	speed = move_toward(speed, want_speed, delta * (6.0 if horse else 8.0))
	if speed > 0.05:
		_step_d += speed * delta
		if _step_d > (1.5 if horse else 0.9):
			_step_d = 0.0
			battle.footprint(global_position, rotation.y, horse != null)
			# koşarken az toz (her adımda değil, ara ara)
			if speed > (RUN * 0.8) and _rng.randf() < (0.35 if horse else 0.15):
				battle.dust_puff(global_position, horse != null)
		var to := goal - global_position
		to.y = 0.0
		if to.length() > 0.05:
			var dirv := to.normalized()
			dirv += battle.separation(self) * 0.9
			dirv = dirv.normalized()
			var np := global_position + dirv * speed * delta
			np = battle.push_out_of_cover(np)
			if state != S.FLEE:
				np = battle.clamp_to_field(np)
			np.y = battle.world.height_at(np.x, np.z) + elev
			global_position = np
			if state == S.DRAG and drag_target and drag_target.dragged_by == self:
				_face_to(global_position - dirv, delta)   # geri geri çeker
			elif state == S.MELEE and target and is_instance_valid(target):
				_face_to(target.global_position, delta)   # rakibe bakarak yan adım
			else:
				_face_to(global_position + dirv, delta)
	elif target and state in [S.SHOOT, S.MELEE, S.COVER]:
		_face_to(target.global_position, delta)
	elif state in [S.HOLD, S.MOVE]:
		# safta dururken birliğin yönüne bak
		_face_to(global_position + battle.facing_dir(team), delta * 0.5)
	if horse and horse.visible and state != S.WOUNDED:
		horse.set_run_speed(speed)
		body.set_run_speed(0.0)
		body.position = Vector3(0, 0.72, 0.05) + horse.saddle_offset()
	else:
		body.set_run_speed(speed)


func _face_to(p: Vector3, delta: float) -> void:
	var to := p - global_position
	if to.length_squared() < 0.0001:
		return
	var want := atan2(-to.x, -to.z)
	facing = lerp_angle(facing, want, clamp(delta * 8.0, 0.0, 1.0))
	rotation.y = facing


func _melee() -> void:
	_atk_cd = _rng.randf_range(1.1, 1.7)
	body.play_attack()
	battle.sfx_at("sword_swing", global_position, -21.0, _rng.randf_range(0.9, 1.1))
	var t := target
	var dmg := _rng.randf_range(18.0, 28.0) * (1.25 if braced and t and t.is_cavalry() else 1.0) * power
	if _melee_mode:
		dmg *= 0.75          # okçu kılıçta usta değil
	if horse and speed > 4.0:
		dmg *= 1.6          # atlı hücum
	get_tree().create_timer(0.32, false).timeout.connect(func():
		if is_instance_valid(t) and is_instance_valid(self) and alive and global_position.distance_to(t.global_position) < 3.0:
			if _rng.randf() < (0.70 if team == 0 else 0.66):
				t.take_hit(dmg, global_position)
				battle.sfx_at("sword_hit", t.global_position, -19.0, _rng.randf_range(0.9, 1.1))
			else:
				battle.sfx_at("shield_hit", t.global_position, -15.0, _rng.randf_range(0.9, 1.1)))


func _shoot(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	body.aim = move_toward(body.aim, 1.0, delta * 3.0)
	_face_to(target.global_position, delta)
	if body.reload_t >= 0.0:
		body.reload_t += delta / (4.0 if kind == "musket" else 1.4)
		if body.reload_t >= 1.0:
			body.reload_t = -1.0
			body.loaded = true
		return
	_shot_t -= delta
	body.draw_amt = clamp(1.0 - _shot_t / 1.0, 0.0, 1.0)
	if _shot_t > 0.0:
		return
	_shot_t = _rng.randf_range(2.0, 3.2) if kind != "musket" else _rng.randf_range(0.6, 1.4)
	body.loaded = false
	body.draw_amt = 0.0
	body.reload_t = 0.0
	var from: Vector3 = body.muzzle.global_position if body.muzzle else global_position + Vector3(0, 1.5, 0)
	if kind == "musket":
		battle.fire_bullet(self, from, target)
	else:
		battle.fire_arrow(self, from, target)
