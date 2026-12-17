class_name Projectiles
extends RefCounted
## Havada uçan atılan silahlar: ok, arbalet oku, cirit, fırlatma baltası, mancınık taşı.
## İsabet hesabını atan taraf yapar; burası sadece görüntüdür (yere saplanır, sonra kaybolur).

static var _meshes: Dictionary = {}


static func mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var g := MeshMerger.new()
	var wood := Mats.wood(Color(0.6, 0.45, 0.25))
	var iron := Mats.metal(Color(0.5, 0.5, 0.52), 0.35)
	var fl := Mats.cloth(Color(0.85, 0.82, 0.75))
	match kind:
		"arrow":
			g.add_part(MeshMerger.cyl(0.006, 0.006, 0.8, 5), wood, Vector3.ZERO, Vector3(-90, 0, 0))
			g.add_part(MeshMerger.cyl(0.0, 0.012, 0.06, 4), iron, Vector3(0, 0, -0.43), Vector3(-90, 0, 0))
			g.add_part(MeshMerger.box(Vector3(0.003, 0.03, 0.09)), fl, Vector3(0, 0, 0.36))
			g.add_part(MeshMerger.box(Vector3(0.03, 0.003, 0.09)), fl, Vector3(0, 0, 0.36))
		"bolt":
			g.add_part(MeshMerger.cyl(0.008, 0.008, 0.4, 5), wood, Vector3.ZERO, Vector3(-90, 0, 0))
			g.add_part(MeshMerger.cyl(0.0, 0.015, 0.06, 4), iron, Vector3(0, 0, -0.23), Vector3(-90, 0, 0))
			g.add_part(MeshMerger.box(Vector3(0.003, 0.025, 0.06)), fl, Vector3(0, 0, 0.17))
		"javelin":
			g.add_part(MeshMerger.cyl(0.012, 0.014, 1.5, 6), Mats.wood(Color(0.42, 0.28, 0.14)), Vector3.ZERO, Vector3(-90, 0, 0))
			g.add_part(MeshMerger.cyl(0.0, 0.022, 0.24, 4), iron, Vector3(0, 0, -0.86), Vector3(-90, 0, 0))
		"axe":
			g.add_part(MeshMerger.cyl(0.014, 0.016, 0.42, 6), Mats.wood(Color(0.42, 0.28, 0.14)), Vector3.ZERO)
			g.add_part(MeshMerger.box(Vector3(0.012, 0.13, 0.1)), iron, Vector3(0, 0.18, -0.05), Vector3(90, 0, 0))
		"stone":
			g.add_part(MeshMerger.sphere(0.35, 8, 6), Mats.plain(Color(0.42, 0.4, 0.37), 1.0), Vector3.ZERO, Vector3(20, 40, 0), Vector3(1.0, 0.8, 0.9))
		"musket":
			g.add_part(MeshMerger.sphere(0.02, 5, 3), iron, Vector3.ZERO)
	_meshes[kind] = g.build()
	return _meshes[kind]


## from → to uçuş; arc = yay yüksekliği (mesafeye oranla).
static func fly(world: Node, kind: String, from: Vector3, to: Vector3, duration: float, stick: bool = true, arc_mul: float = 1.0) -> MeshInstance3D:
	var a := MeshInstance3D.new()
	a.mesh = mesh(kind)
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(a)
	a.global_position = from
	var dist := from.distance_to(to)
	var arc: float = {"arrow": 0.025, "bolt": 0.012, "javelin": 0.07, "axe": 0.05, "stone": 0.35}.get(kind, 0.03) * dist * arc_mul
	var spin := kind == "axe" or kind == "stone"
	var last := from
	var step := func(t: float) -> void:
		if not is_instance_valid(a):
			return
		var p := from.lerp(to, t) + Vector3(0, sin(t * PI) * arc, 0)
		a.global_position = p
		if spin:
			a.rotate_object_local(Vector3.RIGHT, 0.5)
		elif p.distance_squared_to(last) > 0.0001:
			a.look_at(p + (p - last), Vector3.UP if abs((p - last).normalized().y) < 0.98 else Vector3.RIGHT)
		last = p
	var tw := a.create_tween()
	tw.tween_method(step, 0.0, 1.0, max(0.05, duration))
	if stick and kind != "stone":
		tw.tween_interval(2.0)
	tw.tween_callback(a.queue_free)
	return a
