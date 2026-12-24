class_name TouchScroll
extends Node
## Parmakla kaydırma: ScrollContainer'ın içinde düğmeler olsa bile sürükleyince liste kayar.
## Sürükleme başlayınca düğmeler bir an kilitlenir, böylece kaydırırken yanlışlıkla bir şey satın alınmaz.
## fit: kutu, içeriği kadar uzar ama ekrandan taşmaz (taşan kısım kaydırılır).

var sc: ScrollContainer
var fit := false
var _down := false
var _moved := 0.0
var _locked: Array = []
var _last_y := 0.0


static func attach(s: ScrollContainer, fit_ := false) -> TouchScroll:
	var t := TouchScroll.new()
	t.sc = s
	t.fit = fit_
	s.add_child(t)
	s.scroll_deadzone = 8
	return t


func _process(_d: float) -> void:
	if not fit or sc == null or sc.get_child_count() == 0:
		return
	var content: Control = null
	for ch in sc.get_children():
		if ch is Control:
			content = ch
			break
	if content == null:
		return
	var ms := content.get_combined_minimum_size()
	var vh := sc.get_viewport_rect().size.y
	sc.custom_minimum_size = Vector2(ms.x, minf(ms.y, vh - 110.0))


func _input(e: InputEvent) -> void:
	if sc == null or not sc.is_visible_in_tree():
		return
	var pos := Vector2.ZERO
	if e is InputEventScreenTouch:
		pos = e.position
		if e.pressed:
			if sc.get_global_rect().has_point(pos):
				_down = true
				_moved = 0.0
				_last_y = pos.y
		else:
			_down = false
			if not _locked.is_empty():
				var l := _locked.duplicate()
				_locked.clear()
				# bırakınca düğmeleri bir kare sonra aç (bırakma tıklama sayılmasın)
				get_tree().process_frame.connect(func():
					for b in l:
						if is_instance_valid(b):
							b.disabled = false, CONNECT_ONE_SHOT)
	elif e is InputEventScreenDrag and _down:
		var dy: float = e.position.y - _last_y
		_last_y = e.position.y
		_moved += absf(dy)
		sc.scroll_vertical = int(sc.scroll_vertical - dy)
		if _moved > 12.0 and _locked.is_empty():
			for b in sc.find_children("*", "BaseButton", true, false):
				if not b.disabled:
					b.disabled = true
					_locked.append(b)
