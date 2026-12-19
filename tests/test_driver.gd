extends Node
## Otomatik test sürücüsü (sadece geliştirme için).
## Kullanım: godot --path . res://scenes/game/game.tscn -- --autotest [--seconds=30] [--shots=/klasör]
## Oyunu kendi kendine oynar: ateş eder, sağa-sola kaçar, özel saldırıyı
## kullanır; sonunda sonuçları yazdırıp çıkar.

var game: Node
var t := 0.0
var duration := 30.0
var shots_dir := ""
var shot_times: Array = [2.5, 6.0, 9.6, 10.4, 14.0, 20.0]
var _shot_i := 0
var damage_events := 0
var special_used := false
var switched := false
var switched_gun := false
var sword_kills := 0
var fps_samples: Array = []
var special2_done := false
var max_frame := 0.0
var max_frame_t := 0.0
var tactic_mode := false
var _first_tactic := -1
var _tactic_next := 5.0
var _tactics_used: Array = []
var frame_times: Array = []
var _fire_gap := 0.0          # tanıtım çekimi: vuruşlar arası en az süre
var _last_fire := -9.0
var _weapons: Array = []
var _busy := false            # tanıtım: oyuncunun önüne düzenli düşman gelsin
var _busy_next := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seconds="):
			duration = float(a.split("=")[1])
		elif a.begins_with("--lang="):
			I18n.set_language(a.split("=")[1])
		elif a.begins_with("--shots="):
			shots_dir = a.split("=")[1]
		elif a == "--tactics":
			tactic_mode = true
		elif a.begins_with("--fire-gap="):
			_fire_gap = float(a.split("=")[1])
		elif a.begins_with("--weapons="):
			_weapons = Array(a.split("=")[1].split(","))
		elif a == "--busy":
			_busy = true
		elif a == "--nospecial":
			special_used = true
			special2_done = true
			switched = true
			switched_gun = true
		elif a.begins_with("--first-tactic="):
			_first_tactic = int(a.split("=")[1])
	game.player.damaged.connect(func(_a): damage_events += 1)

	print("[TEST] başladı, süre=", duration)


func _process(delta: float) -> void:
	t += delta
	if t > 2.0 and delta > max_frame:
		max_frame = delta
		max_frame_t = t
	if t > 1.0:
		fps_samples.append(Engine.get_frames_per_second())
		frame_times.append(delta)
	if tactic_mode:
		_run_tactics()
	var p: Player = game.player
	if not _weapons.is_empty() and t > 0.15:
		for w in p.weapons:
			w.queue_free()
		p.weapons.clear()
		p.setup_weapons(_weapons)
		_weapons = []
	if _busy and t >= _busy_next and p.alive:
		_busy_next = t + 1.5
		var sp = game.spawner
		var n := 1 if randf() < 0.6 else 2
		for k in n:
			var pos := Vector3(clampf(p.global_position.x + randf_range(-1.2, 1.2) + k * 1.4, -7.0, 7.0), 0.0, p.global_position.z - randf_range(16.0, 20.0) - k * 1.5)
			sp.spawn(sp._pick_type(sp.difficulty()), pos, sp.difficulty())
	# Sağa-sola kaçma
	if p.get_weapon().is_melee():
		# Kılıçla en yakın düşmanın hizasına geç
		var best = null
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.global_position.z < p.global_position.z and (best == null or e.global_position.z > best.global_position.z):
				best = e
		if best:
			p.steer_input += clampf(best.global_position.x - p.global_position.x, -1.0, 1.0) * 0.08
	else:
		p.steer_input += sin(t * 0.9) * 0.05
	# Sürekli ateş (tanıtım modunda: aralıklı, kılıçta düşman yakındayken)
	if p.alive and _fire_gap <= 0.0:
		Input.action_press("fire")
	elif p.alive:
		var ready := t - _last_fire >= _fire_gap
		if ready and p.get_weapon().is_melee():
			ready = false
			for e in get_tree().get_nodes_in_group("enemies"):
				var dz: float = p.global_position.z - e.global_position.z
				if dz > 0.5 and dz < 4.2 and absf(e.global_position.x - p.global_position.x) < 2.2:
					ready = true
					break
		if ready:
			Input.action_press("fire")
			_last_fire = t
		else:
			Input.action_release("fire")
	# Can azalınca testi sürdürmek için iyileştir
	if p.hp < 35.0 and p.alive:
		p.heal(100.0)
	# 9. saniyede özel saldırı
	if tactic_mode:
		pass
	elif t > 16.0 and not special_used:
		game.meter = game.METER_MAX
		special_used = game.try_special()
		print("[TEST] özel saldırı tetiklendi: ", special_used, " öndeki düşman: ", game.spawner.enemies_ahead(95.0).size())
	if (t > 14.0 and game.kills > 0 or t > 19.0) and not switched_gun:
		switched_gun = true
		print("[TEST] kılıçla öldürme: ", game.kills)
		sword_kills = game.kills
		p.switch_weapon()
	if not tactic_mode and t > 24.0 and not special2_done:
		game.meter = game.METER_MAX
		special2_done = game.try_special()
		print("[TEST] 2. top atışı: ", special2_done, " öndeki düşman: ", game.spawner.enemies_ahead(95.0).size())
	if t > 22.0 and not switched:
		switched = true
		p.get_weapon()._reloading = false
		p.switch_weapon()
	if shots_dir != "" and _shot_i < shot_times.size() and t >= shot_times[_shot_i]:
		var img := get_viewport().get_texture().get_image()
		var path := "%s/shot_%02d.png" % [shots_dir, _shot_i]
		img.save_png(path)
		print("[TEST] ekran görüntüsü: ", path)
		_shot_i += 1
	if t >= duration:
		_finish()


## Bütün taktikleri sırayla dener.
func _run_tactics() -> void:
	if _first_tactic >= 0:
		var all_t: Array = EraDatabase.get_era(game.era_id).get("tactics", [])
		game.tactics = [all_t[_first_tactic]]
		game.tactic_index = 0
		game._make_special()
		_first_tactic = -1
	if t < _tactic_next or game.special == null or game.special.active:
		return
	if _tactics_used.size() >= game.tactics.size():
		return
	game.meter = game.METER_MAX
	var tid: String = game.tactics[game.tactic_index]
	var ok: bool = game.try_special()
	print("[TEST] taktik ", tid, " -> ", ok, " öndeki düşman: ", game.spawner.enemies_ahead(95.0).size(), " öldürme: ", game.kills)
	_tactics_used.append(tid)
	if shots_dir != "":
		for dt in [0.8, 2.08, 4.48, 6.88]:
			var n := "%s/tactic_%s_%.1f.png" % [shots_dir, tid, dt]
			get_tree().create_timer(dt).timeout.connect(func(): get_viewport().get_texture().get_image().save_png(n))
	special_used = special_used or ok
	_tactic_next = t + 1.0
	var sp: SpecialAttack = game.special
	sp.finished.connect(func():
		game._next_tactic()
		_tactic_next = t + 1.5, CONNECT_ONE_SHOT)


func _finish() -> void:
	Input.action_release("fire")
	var p: Player = game.player
	var avg := 0.0
	for f in fps_samples:
		avg += f
	avg = avg / max(1, fps_samples.size())
	print("[TEST] SONUÇ mesafe=%d m, öldürme=%d, kafadan=%d, akçe=%d, hasar_olayı=%d, can=%d, canlı_düşman=%d, özel=%s, silah=%s, ortalama_fps=%.1f" % [
		int(p.distance), game.kills, game.headshots, game.coins_run, damage_events, int(p.hp),
		get_tree().get_nodes_in_group("enemies").size(), special_used, p.get_weapon().weapon_id, avg])
	var ok: bool = game.kills > 0 and sword_kills > 0 and p.distance > 50.0 and special_used
	print("[TEST] en uzun kare: %.3f sn (t=%.1f)" % [max_frame, max_frame_t])
	frame_times.sort()
	if frame_times.size() > 10:
		print("[TEST] kare süresi p50=%.4f p99=%.4f" % [frame_times[frame_times.size() / 2], frame_times[int(frame_times.size() * 0.99)]])
	if tactic_mode:
		print("[TEST] denenen taktikler: ", _tactics_used, " / ", game.tactics)
	print("[TEST] ", "BAŞARILI" if ok else "BAŞARISIZ")
	get_tree().quit(0 if ok else 1)
