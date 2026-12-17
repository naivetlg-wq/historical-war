class_name SpecialAttack
extends Node3D
## Bütün özel saldırıların (taktiklerin) temel sınıfı.
## Taktik verileri EraDatabase.TACTICS içindedir; "kind" alanına göre
## aşağıdaki sınıflardan biri oluşturulur:
##   ottoman_cannon → OttomanCannon (eski ŞAHİ TOP)
##   barrage        → BarrageTactic (top / mancınık bataryası)
##   volley         → VolleyTactic (ok / cirit / arbalet / tüfek salvosu)
##   charge         → ChargeTactic (atlı veya piyade hücumu: düz, yandan, hilal)
##   ambush         → AmbushTactic (sahte geri çekilme, vur-kaç, orman pususu)
##   shield_wall    → ShieldWallTactic (kalkan duvarı, testudo, kare düzeni)

signal finished

var game: Node
var player: Player
var spawner: EnemySpawner
var active := false
var tactic: Dictionary = {}
var tactic_id := ""
var era_id := ""


static func create(special_id: String) -> SpecialAttack:
	# Eski sürümle uyum: dönem verisindeki "special" alanı
	if special_id == "ottoman_cannon":
		return OttomanCannon.new()
	var t: Dictionary = EraDatabase.get_tactic(special_id)
	var s: SpecialAttack = null
	match str(t.get("kind", "")):
		"ottoman_cannon":
			s = OttomanCannon.new()
		"barrage":
			s = BarrageTactic.new()
		"volley":
			s = VolleyTactic.new()
		"charge":
			s = ChargeTactic.new()
		"ambush":
			s = AmbushTactic.new()
		"shield_wall":
			s = ShieldWallTactic.new()
	if s:
		s.tactic = t
		s.tactic_id = special_id
	return s


func setup(g: Node, p: Player, s: EnemySpawner) -> void:
	game = g
	player = p
	spawner = s
	era_id = GameState.selected_era


func activate() -> void:
	pass


func _finish() -> void:
	active = false
	finished.emit()


## Öndeki (ekrandaki) canlı düşmanlar.
func _ahead(max_dist: float) -> Array:
	return spawner.enemies_ahead(max_dist).filter(func(e): return is_instance_valid(e) and e.is_alive())


## Düşmanı kılıç/ok/mızrakla öldürür (kan efekti ile).
func _kill(e, dir: Vector3, by_explosion := false) -> void:
	if not (is_instance_valid(e) and e.is_alive()):
		return
	if by_explosion:
		e.kill_by_explosion(e.global_position - dir * 2.0)
	else:
		e.take_hit(99999.0, e.aim_point(), dir.normalized(), false, 1.0)


## Taktik sonunda önde kalan düşmanları zamana yayarak temizler (telefon donmasın).
func _sweep(max_dist: float, half_width: float = 10.0, delay_step: float = 0.08) -> void:
	var delay := 0.0
	for e in _ahead(max_dist):
		if abs(e.global_position.x - player.global_position.x) > half_width + 6.0:
			continue
		delay += delay_step
		var en = e
		get_tree().create_timer(delay).timeout.connect(func():
			if is_instance_valid(en) and en.is_alive():
				_kill(en, Vector3(0, 0, -1)))


# ---------------------------------------------------------------- Küçük ekran (top / mancınık)
## Ana kameranın görmediği katman: topçu bataryası ve gülleler sadece sağ
## alttaki küçük taktik ekranında görünür.
const PIP_LAYER := 2


static func hide_from_main(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = PIP_LAYER
	for c in n.get_children():
		hide_from_main(c)


## Bataryanın yeri: yolun bir yanında, ana kameranın görüş alanı dışında.
func battery_spot(i: int, side: float) -> Vector3:
	var x := side * (36.0 + i * 1.5)
	var z := player.global_position.z + 2.0 - i * 5.5
	var y := 0.0
	var w = game.get("world")
	if w != null and w.has_method("height_at"):
		y = w.height_at(x, z)
	return Vector3(x, y, z)


## Küçük ekranı bataryaya çevirir.
func open_pip(battery_center: Vector3, side: float, title: String, duration: float) -> void:
	var hud = game.get("hud")
	if hud == null:
		return
	var target := Vector3(0, 0, player.global_position.z - 60.0)
	var dir := (target - battery_center)
	dir.y = 0.0
	dir = dir.normalized()
	var right := dir.cross(Vector3.UP).normalized()
	var cam := battery_center - dir * 5.0 + right * side * -2.6 + Vector3(0, 2.1, 0)
	hud.show_pip(cam, battery_center + dir * 14.0 + Vector3(0, 1.6, 0), title, duration)
