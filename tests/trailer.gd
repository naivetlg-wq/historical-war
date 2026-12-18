extends Node3D
## Tanıtım videosu: Türk silahlarının döner sahnede sunumu (yazılar sonradan eklenir).
## godot --write-movie out.avi --fixed-fps 30 res://tests/trailer.tscn

const FPS := 30.0
const TITLE := 3.5
const SEG := 4.5
var ITEMS := [
	["sword", false], ["pala", false], ["musket0", true], ["musket1", true], ["musket2", true], ["pistol", true],
]
var frame := 0
var cam: Camera3D
var pivot: Node3D
var cur := -1
var key: SpotLight3D
var fired := false
var muzzle: Vector3


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--items="):
			ITEMS = []
			for it in a.split("=")[1].split(","):
				ITEMS.append([it.trim_suffix("!"), it.ends_with("!")])
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.022, 0.015)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.22, 0.14)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.15
	env.adjustment_saturation = 1.05
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	# Anahtar ışık (sıcak), arka kontur ışığı (turuncu), dolgu (soğuk)
	key = SpotLight3D.new(); key.position = Vector3(1.6, 2.2, 2.0); add_child(key)
	key.look_at(Vector3.ZERO); key.light_energy = 9.0; key.spot_range = 8.0; key.spot_angle = 32.0
	key.light_color = Color(1.0, 0.82, 0.62); key.shadow_enabled = true
	var rim := SpotLight3D.new(); rim.position = Vector3(-1.2, 1.4, -2.2); add_child(rim)
	rim.look_at(Vector3.ZERO); rim.light_energy = 14.0; rim.spot_range = 8.0; rim.spot_angle = 40.0
	rim.light_color = Color(1.0, 0.45, 0.15)
	var fill := OmniLight3D.new(); fill.position = Vector3(2.5, -0.6, -0.5); add_child(fill)
	fill.light_energy = 1.2; fill.omni_range = 6.0; fill.light_color = Color(0.5, 0.6, 0.8)
	# Kıvılcımlar
	var p := CPUParticles3D.new(); add_child(p)
	p.amount = 70; p.lifetime = 4.0; p.preprocess = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(3.0, 0.2, 0.8)
	p.position = Vector3(0, -1.6, -2.6); p.direction = Vector3(0.2, 1, 0); p.spread = 25.0
	p.initial_velocity_min = 0.3; p.initial_velocity_max = 0.8; p.gravity = Vector3(0.05, 0.08, 0)
	p.scale_amount_min = 0.012; p.scale_amount_max = 0.03
	var qm := QuadMesh.new(); qm.size = Vector2(0.025, 0.025)
	var em := StandardMaterial3D.new(); em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = Color(1.0, 0.55, 0.18); em.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; em.albedo_texture = Effects.soft_texture()
	em.emission_enabled = true; em.emission = Color(1.0, 0.5, 0.15); em.emission_energy_multiplier = 2.0
	qm.material = em; p.mesh = qm
	var bg := MeshInstance3D.new(); var bq := QuadMesh.new(); bq.size = Vector2(9, 6); bg.mesh = bq
	var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_texture = Effects.soft_texture(); bm.albedo_color = Color(0.2, 0.075, 0.025)
	bg.material_override = bm; bg.position = Vector3(0, -0.3, -4.0); add_child(bg)
	cam = Camera3D.new(); add_child(cam); cam.fov = 34.0; cam.make_current()
	pivot = Node3D.new(); add_child(pivot)


func _load(name: String) -> Node3D:
	var holder := Node3D.new()
	var ps: PackedScene = load("res://assets/models/viewmodels/%s.gltf" % name)
	var inst := ps.instantiate()
	holder.add_child(inst)
	var aabb := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		if not String(mi.name).ends_with("_0"):
			mi.visible = false
			continue
		var a: AABB = (mi as MeshInstance3D).get_aabb()
		aabb = a if first else aabb.merge(a)
		first = false
	inst.position = -aabb.get_center()
	for m in inst.find_children("Muzzle", "Node3D", true, false):
		muzzle = (m as Node3D).position - aabb.get_center()
	holder.set_meta("len", aabb.get_longest_axis_size())
	holder.set_meta("long_axis", aabb.get_longest_axis_index())
	return holder


func _process(_d: float) -> void:
	var t := frame / FPS
	frame += 1
	if t < TITLE:
		cam.position = Vector3(0, 0.1, 3.2 - t * 0.1); cam.look_at(Vector3(0, 0, -1))
		return
	var i := int((t - TITLE) / SEG)
	if i >= ITEMS.size():
		get_tree().quit()
		return
	var lt := (t - TITLE) - i * SEG
	if i != cur:
		cur = i
		fired = false
		for c in pivot.get_children():
			c.queue_free()
		muzzle = Vector3.ZERO
		var w := _load(ITEMS[i][0])
		pivot.add_child(w)
		# Uzun ekseni yatay göster; kılıçlar hafif çapraz
		var ax: int = w.get_meta("long_axis")
		if ax == 1:
			w.rotation = Vector3(0, 0, deg_to_rad(-62))
		else:
			w.rotation = Vector3(0, deg_to_rad(90), deg_to_rad(8))
		var L: float = w.get_meta("len")
		pivot.set_meta("dist", L * 1.2 + 0.25)
	var k := lt / SEG
	var e := k * k * (3.0 - 2.0 * k)
	pivot.rotation = Vector3(deg_to_rad(sin(lt * 0.9) * 6.0), deg_to_rad(lerp(-38.0, 38.0, e)), 0)
	pivot.position.y = sin(lt * 1.3) * 0.02
	var dist: float = pivot.get_meta("dist")
	cam.position = Vector3(0.0, 0.18, dist * (1.08 - 0.12 * e))
	cam.look_at(Vector3(0, 0.0, 0))
	if ITEMS[i][1] and not fired and lt > SEG * 0.62:
		fired = true
		var mp: Vector3 = pivot.get_child(0).global_transform * muzzle
		var fwd: Vector3 = (pivot.get_child(0).global_transform.basis * Vector3(0, 0, -1)).normalized()
		Effects.muzzle_smoke(self, mp, fwd * 0.6, true)
		Effects.flash_light(self, mp, Color(1.0, 0.65, 0.3), 14.0, 6.0, 0.12)
		Effects.metal_sparks(self, mp, fwd)
