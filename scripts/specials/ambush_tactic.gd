class_name AmbushTactic
extends SpecialAttack
## Sahte geri çekilme / Kerr ve ferr / Orman pususu:
##  1) Ordu geri çekiliyormuş gibi yavaşlar; düşman peşine düşüp toplanır.
##  2) "Dönün, vurun!" – iki yandan pusudaki okçular/ciritçiler ve atlılar saldırır.

const RANGE := 80.0

var _t := 0.0
var _phase := 0
var _volley: VolleyTactic
var _charge: ChargeTactic
var _boosted: Array = []


func activate() -> void:
	if active:
		return
	active = true
	_t = 0.0
	_phase = 0
	player.speed_mult = 0.35
	if game.has_method("popup"):
		game.popup(tr("GERİ ÇEKİLİN!"), Color(0.95, 0.85, 0.6))
	AudioManager.play("war_horn", -2.0, 0.0)
	# Düşman yem'e gelir: hızlanıp toplanır
	for e in _ahead(RANGE):
		e.speed *= 1.6
		_boosted.append(e)


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	if _phase == 0 and _t > 1.7:
		_phase = 1
		player.speed_mult = 1.0
		if game.has_method("popup"):
			game.popup(tr("DÖNÜN, VURUN!"), Color(1.0, 0.5, 0.3))
		AudioManager.play("crowd_charge", 0.0, 0.0)
		for e in _boosted:
			if is_instance_valid(e):
				e.speed /= 1.6
		_boosted.clear()
		# İki yandan pusu: salvo + atlı baskın
		_volley = VolleyTactic.new()
		_volley.tactic = {"projectile": str(tactic.get("volley", "arrow")), "count": 45}
		add_child(_volley)
		_volley.setup(game, player, spawner)
		_volley.activate()
		var mounted := not era_id.begins_with("de_ancient") and not era_id.begins_with("fr_ancient")
		_charge = ChargeTactic.new()
		_charge.tactic = {"pattern": "flank", "mounted": mounted}
		add_child(_charge)
		_charge.setup(game, player, spawner)
		_charge.activate()
	if _phase == 1:
		var v_done := _volley == null or not _volley.active
		var c_done := _charge == null or not _charge.active
		if v_done and c_done:
			_phase = 2
			_finish()
