class_name CameraRig
extends Node3D
## Drone gibi yukarıdan takip eden kamera: yumuşak gecikme, hafif dönüş,
## tilt-shift alan derinliği (üst ve alt kenarlar bulanık).

var target: Node3D
var cam: Camera3D
var distance := 27.0
var pitch := deg_to_rad(-52.0)
var yaw := 0.0
var auto_orbit := false
var _pos := Vector3.ZERO
var shake := 0.0
var _attr: CameraAttributesPractical


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.5
	cam.far = 900.0
	add_child(cam)
	cam.make_current()
	_attr = CameraAttributesPractical.new()
	apply_quality(int(GameState.settings.quality))
	cam.attributes = _attr


func apply_quality(q: int) -> void:
	if _attr == null:
		return
	_attr.dof_blur_far_enabled = q >= 1
	_attr.dof_blur_near_enabled = q >= 1
	_attr.dof_blur_amount = 0.09 if q >= 2 else 0.06
	_update_dof()


func _update_dof() -> void:
	_attr.dof_blur_far_distance = distance + 10.0
	_attr.dof_blur_far_transition = 30.0
	_attr.dof_blur_near_distance = distance - 9.0
	_attr.dof_blur_near_transition = 10.0


func snap() -> void:
	if target:
		_pos = target.global_position
		yaw = target.rotation.y
		_apply(0.0)


func _process(delta: float) -> void:
	if target == null:
		return
	var tp := target.global_position
	_pos = _pos.lerp(tp, clamp(delta * 3.0, 0.0, 1.0))
	if auto_orbit:
		yaw += delta * 0.04
	else:
		# kamera, atın yönünü yavaşça takip eder (video gibi geniş, sakin dönüşler)
		var want: float = target.rotation.y
		yaw = lerp_angle(yaw, want, clamp(delta * 0.55, 0.0, 1.0))
	_apply(delta)


func _apply(_d: float) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var look := _pos + Vector3(0, 1.0, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, -2.5)
	var off := Vector3.ZERO
	if shake > 0.0:
		off = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.35
		shake = max(0.0, shake - _d * 2.5)
	cam.global_transform = Transform3D(b, look + b.z * distance + off)
