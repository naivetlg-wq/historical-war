class_name SpecialAttack
extends Node3D
## Bütün dönemlerin özel saldırıları bu temel sınıftan türetilir.
## Yeni bir dönem eklerken: bu sınıftan yeni bir script yaz, activate()
## fonksiyonunu doldur ve create() içine ekle.

signal finished

var game: Node
var player: Player
var spawner: EnemySpawner
var active := false


static func create(special_id: String) -> SpecialAttack:
	match special_id:
		"ottoman_cannon":
			return OttomanCannon.new()
	# Diğer dönemlerin saldırıları henüz yapılmadı (Aşama 5-6).
	return null


func setup(g: Node, p: Player, s: EnemySpawner) -> void:
	game = g
	player = p
	spawner = s


func activate() -> void:
	pass


func _finish() -> void:
	active = false
	finished.emit()
