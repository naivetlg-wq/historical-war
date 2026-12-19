class_name Joystick
extends Control
## Ekranın sol yarısında parmağın değdiği yerde açılan sanal kol.
## value: Vector2 (-1..1), yukarı = -y.

var value := Vector2.ZERO
var _touch := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
const RADIUS := 90.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _touch < 0 and e.position.x < get_viewport_rect().size.x * 0.6:
			_touch = e.index
			_origin = e.position
			_knob = e.position
		elif not e.pressed and e.index == _touch:
			_touch = -1
			value = Vector2.ZERO
		queue_redraw()
	elif e is InputEventScreenDrag and e.index == _touch:
		var d: Vector2 = e.position - _origin
		if d.length() > RADIUS:
			_origin += d.normalized() * (d.length() - RADIUS)   # kol parmağı takip eder
			d = d.normalized() * RADIUS
		_knob = _origin + d
		value = d / RADIUS
		queue_redraw()


func _process(_d: float) -> void:
	if _touch < 0:
		# bilgisayarda deneme: WASD / ok tuşları
		var k := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		value = k.limit_length(1.0) * (1.0 if Input.is_key_pressed(KEY_SHIFT) else 0.7)


func _draw() -> void:
	if _touch < 0:
		return
	draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.12))
	draw_arc(_origin, RADIUS, 0, TAU, 64, Color(1, 0.95, 0.85, 0.5), 3.0, true)
	draw_circle(_knob, 38.0, Color(1, 0.96, 0.88, 0.55))
