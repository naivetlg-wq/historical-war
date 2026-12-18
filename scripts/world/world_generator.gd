class_name WorldGenerator
extends Node3D
## Sonsuz savaş alanı: oyuncu ilerledikçe önde yeni parçalar (chunk) oluşturur,
## arkada kalanları siler. Zemin, çimen, ağaçlar, ordugâh, toplar, ateşler, duman.

const CHUNK_LEN := 40.0
const HALF_WIDTH := 95.0
const AHEAD := 6
const BEHIND := 1
const ROAD_FLAT := 9.0

var player: Node3D
var era: Dictionary
var quality: Dictionary
var chunks: Dictionary = {}
var _noise := FastNoiseLite.new()
var _hill_noise := FastNoiseLite.new()
var _ground_mat: ShaderMaterial
var _grass_mesh: ArrayMesh
var _grass_mat: ShaderMaterial
var _fire_lights: Array = []
var _distant_timer := 3.0
var _horizon: Node3D
var _build_queue: Array = []     # [Callable] – her karede bir parça inşa edilir (takılmayı önler)
var biome: Dictionary = {}
var gunpowder := true


func setup(p: Node3D, era_data: Dictionary) -> void:
	player = p
	era = era_data
	quality = GameState.quality_profile()
	biome = era.get("biome_data", EraDatabase.get_biome("meadow"))
	gunpowder = bool(era.get("gunpowder", true))
	var banner_c: Color = Color(0.6, 0.07, 0.05)
	var unit_c = GameState.current_rank().get("sleeve", null)
	if unit_c is Color and era.get("civ", "turks") != "turks":
		banner_c = unit_c
	PropLibrary.set_palette(era.get("tree_color", Color(0.22, 0.27, 0.13)), banner_c)
	_noise.seed = 1337
	_noise.frequency = 0.035
	_noise.fractal_octaves = 3
	_hill_noise.seed = 4242
	_hill_noise.frequency = 0.008
	_hill_noise.fractal_octaves = 3
	_make_materials()
	_make_horizon()
	_update_chunks()
	# Başlangıçta önceden hepsini kur (oyun açılırken)
	while not _build_queue.is_empty():
		_build_queue.pop_front().call()


# ================================================================= Malzemeler
func _make_materials() -> void:
	var nt := NoiseTexture2D.new()
	var n := FastNoiseLite.new()
	n.frequency = 0.02
	n.fractal_octaves = 5
	nt.noise = n
	nt.seamless = true
	nt.width = 512
	nt.height = 512
	nt.generate_mipmaps = true
	var nrm := NoiseTexture2D.new()
	var n2 := FastNoiseLite.new()
	n2.frequency = 0.09
	n2.noise_type = FastNoiseLite.TYPE_CELLULAR
	n2.fractal_octaves = 2
	nrm.noise = n2
	nrm.seamless = true
	nrm.as_normal_map = true
	nrm.bump_strength = 2.5
	nrm.width = 512
	nrm.height = 512
	nrm.generate_mipmaps = true

	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = load("res://shaders/ground.gdshader")
	var gc: Color = era.get("grass_color", Color(0.36, 0.36, 0.2))
	var dc: Color = era.get("dirt_color", Color(0.36, 0.28, 0.2))
	_ground_mat.set_shader_parameter("grass_color", gc)
	_ground_mat.set_shader_parameter("grass_color2", gc.lerp(Color(0.55, 0.48, 0.3), 0.35))
	_ground_mat.set_shader_parameter("dirt_color", dc)
	_ground_mat.set_shader_parameter("mud_color", dc * 0.55)
	_ground_mat.set_shader_parameter("noise_tex", nt)
	_ground_mat.set_shader_parameter("detail_normal", nrm)
	_apply_photo_ground()

	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = load("res://shaders/grass.gdshader")
	_grass_mat.set_shader_parameter("base_color", gc * 0.55)
	_grass_mat.set_shader_parameter("tip_color", gc.lerp(Color(0.74, 0.62, 0.34), 0.6))
	_grass_mesh = _build_grass_tuft()


## Haritaya göre gerçek fotoğraf zemin dokuları (Poly Haven, CC0): [kenar, yol]
const PHOTO_GROUND := {
	"Yeşil ova": ["leafy_grass", "muddy_tracks"], "Sonbahar ovası": ["forest_ground_04", "brown_mud_leaves_01"],
	"Tarlalar": ["sparse_grass", "muddy_tracks"], "Sık orman": ["forest_ground_04", "brown_mud_leaves_01"],
	"Bozkır": ["sparse_grass", "stony_dirt_path"], "Yayla": ["aerial_grass_rock", "rocky_terrain_02"],
	"Irmak vadisi": ["leafy_grass", "muddy_tracks"], "Kurak tepeler": ["dry_ground_rocks", "gravel_road"],
	"Çöl": ["aerial_sand", "red_sand"], "Kızıl kayalıklar": ["red_sand", "dry_ground_rocks"],
	"Dağ geçidi": ["rocks_ground_02", "rocky_terrain_02"], "Sahil": ["aerial_sand", "gravel_road"],
	"Karlı ova": ["snow_02", "muddy_tracks"],
}


func _apply_photo_ground() -> void:
	if not bool(GameState.settings.get("photo_ground", true)):
		return
	var pair: Array = PHOTO_GROUND.get(str(biome.get("name", "")), ["sparse_grass", "muddy_tracks"])
	var base := "res://assets/textures/ground/"
	for slot in [["side", pair[0]], ["road", pair[1]]]:
		for k in [["albedo", "diff"], ["normal", "nor"], ["arm", "arm"]]:
			var path: String = base + slot[1] + "_" + k[1] + ".jpg"
			if not ResourceLoader.exists(path):
				return
			_ground_mat.set_shader_parameter(slot[0] + "_" + k[0], load(path))
	_ground_mat.set_shader_parameter("use_photo", true)


func _build_grass_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# Uzun, sık yabani ot (Into the Dead tarzı tarla görünümü)
	for i in 22:
		var base := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
		var h := rng.randf_range(0.28, 0.85) * (1.25 if rng.randf() < 0.2 else 1.0)
		var a := rng.randf() * TAU
		var side := Vector3(cos(a), 0, sin(a)) * 0.035
		var lean := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
		var tip := base + Vector3(0, h, 0) + lean
		for v in [[base - side, 0.0], [base + side, 0.0], [tip, 1.0]]:
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(v[0])
	return st.commit()


# ================================================================= Yükseklik
func height_at(x: float, z: float) -> float:
	var ax: float = abs(x)
	var side := smoothstep(ROAD_FLAT, 24.0, ax)
	var far := smoothstep(30.0, 90.0, ax)
	var h := side * (_noise.get_noise_2d(x, z) * 2.0 + 0.9)
	var hills := float(biome.get("hills", 1.0)) if not biome.is_empty() else 1.0
	h += far * (_hill_noise.get_noise_2d(x, z) * 12.0 + 9.0) * hills
	return h


func _normal_at(x: float, z: float) -> Vector3:
	var e := 0.8
	var hx := height_at(x + e, z) - height_at(x - e, z)
	var hz := height_at(x, z + e) - height_at(x, z - e)
	return Vector3(-hx, 2.0 * e, -hz).normalized()


# ================================================================= Parçalar
func _process(delta: float) -> void:
	if player == null:
		return
	_update_chunks()
	if not _build_queue.is_empty():
		_build_queue.pop_front().call()
	_horizon.global_position = Vector3(0, 0, player.global_position.z)
	# Ateş ışıkları titrer
	var t := Time.get_ticks_msec() * 0.001
	for l in _fire_lights:
		if is_instance_valid(l):
			l.light_energy = l.get_meta("base") * (0.8 + 0.2 * sin(t * 13.0 + l.get_meta("seed")) + 0.12 * sin(t * 31.0))
	_distant_battle(delta)


func _update_chunks() -> void:
	var idx := int(floor(-player.global_position.z / CHUNK_LEN))
	var wanted := {}
	for i in range(idx - BEHIND, idx + AHEAD + 1):
		wanted[i] = true
		if not chunks.has(i):
			chunks[i] = _make_chunk(i)
	for k in chunks.keys():
		if not wanted.has(k):
			var c: Node3D = chunks[k]
			for l in c.get_meta("lights", []):
				_fire_lights.erase(l)
			c.queue_free()
			chunks.erase(k)


func _make_chunk(i: int) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d" % i
	add_child(chunk)
	var z0 := -i * CHUNK_LEN
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(i * 7919 + 13)
	_build_queue.append(func(): if is_instance_valid(chunk): _build_ground(chunk, z0))
	_build_queue.append(func(): if is_instance_valid(chunk): _build_grass(chunk, z0, rng))
	_build_queue.append(func(): if is_instance_valid(chunk): _build_props(chunk, z0, rng))
	return chunk


func _build_ground(chunk: Node3D, z0: float) -> void:
	# Yolun yakını sık, uzağı seyrek ızgara. Yükseklikler bir kez hesaplanır
	# (eskiden her köşe için 5 kez hesaplanıyordu; telefonda takılma yapıyordu).
	var xs: Array = []
	var x := -HALF_WIDTH
	while x < HALF_WIDTH + 0.01:
		xs.append(x)
		x += 2.0 if abs(x) < 26.0 else 6.0
	var zs: Array = []
	var zz := 0.0
	while zz <= CHUNK_LEN + 0.01:
		zs.append(z0 - zz)
		zz += 4.0
	var nx := xs.size()
	var nz := zs.size()
	var hgt := PackedFloat32Array()
	hgt.resize(nx * nz)
	for zi in nz:
		for xi in nx:
			hgt[zi * nx + xi] = height_at(xs[xi], zs[zi])
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(nx * nz)
	norms.resize(nx * nz)
	for zi in nz:
		for xi in nx:
			var i := zi * nx + xi
			verts[i] = Vector3(xs[xi], hgt[i], zs[zi])
			var xl: int = max(0, xi - 1)
			var xr: int = min(nx - 1, xi + 1)
			var zb: int = max(0, zi - 1)
			var zf: int = min(nz - 1, zi + 1)
			var dx: float = (hgt[zi * nx + xr] - hgt[zi * nx + xl]) / max(0.01, xs[xr] - xs[xl])
			var dz: float = (hgt[zf * nx + xi] - hgt[zb * nx + xi]) / min(-0.01, zs[zf] - zs[zb])
			norms[i] = Vector3(-dx, 1.0, -dz).normalized()
	var idx := PackedInt32Array()
	for zi in nz - 1:
		for xi in nx - 1:
			var a := zi * nx + xi
			var b := a + 1
			var c := a + nx + 1
			var d := a + nx
			idx.append_array([a, c, b, a, d, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = _ground_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(mi)


func _build_grass(chunk: Node3D, z0: float, rng: RandomNumberGenerator) -> void:
	var count := int(float(quality.grass) * float(biome.get("grass_scale", 1.0)))
	if count <= 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _grass_mesh
	mm.instance_count = count
	for n in count:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		# Yola yakın daha yoğun
		var ax := 5.0 + pow(rng.randf(), 1.5) * 34.0
		var px := side * ax
		var pz := z0 - rng.randf() * CHUNK_LEN
		var s := rng.randf_range(0.7, 1.5)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
		mm.set_instance_transform(n, Transform3D(b, Vector3(px, height_at(px, pz) - 0.02, pz)))
		var tone := rng.randf_range(0.75, 1.15)
		mm.set_instance_color(n, Color(tone, tone * rng.randf_range(0.95, 1.05), tone * 0.9))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _grass_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(mmi)


## Gerçek (fotogerçekçi, Poly Haven CC0) modeller: tür -> [glb, ölçek]
const REAL_PROPS := {
	"rock_a": [["namaqualand_boulder_02", 1.0], ["rock_07", 2.2]],
	"rock_b": [["rock_moss_set_01", 1.6], ["rock_07", 1.6]],
	"barrel": [["wooden_barrels_01", 1.0]],
	"crates": [["wooden_crate_01", 1.4]],
	"cannon": [["cannon_01", 1.1]],
	"logs": [["dead_tree_trunk", 0.9], ["dead_tree_trunk_02", 0.9]],
	"bush": [["shrub_01", 1.3], ["shrub_02", 1.4], ["shrub_04", 1.4]],
}
static var _prop_scenes: Dictionary = {}


func _real_prop(kind: String) -> Array:
	if not REAL_PROPS.has(kind) or not bool(GameState.settings.get("photo_props", true)):
		return []
	var opts: Array = REAL_PROPS[kind]
	var pick: Array = opts[randi() % opts.size()]
	var path := "res://assets/models/props/%s.glb" % pick[0]
	if not _prop_scenes.has(path):
		_prop_scenes[path] = load(path) if ResourceLoader.exists(path) else null
	if _prop_scenes[path] == null:
		return []
	return [_prop_scenes[path], float(pick[1])]


func _place(chunk: Node3D, kind: String, x: float, z: float, rot_y: float, s: float = 1.0, shadow: bool = true) -> MeshInstance3D:
	var rp := _real_prop(kind)
	if not rp.is_empty():
		var n3: Node3D = rp[0].instantiate()
		n3.position = Vector3(x, height_at(x, z) - 0.03, z)
		n3.rotation.y = rot_y
		n3.scale = Vector3.ONE * s * float(rp[1])
		for c in n3.find_children("*", "GeometryInstance3D", true, false):
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(c as GeometryInstance3D).visibility_range_end = 120.0
		chunk.add_child(n3)
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = PropLibrary.get_mesh(kind)
	mi.position = Vector3(x, height_at(x, z) - 0.05, z)
	mi.rotation.y = rot_y
	mi.scale = Vector3.ONE * s
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(mi)
	return mi


func _build_props(chunk: Node3D, z0: float, rng: RandomNumberGenerator) -> void:
	var dens := float(quality.props)
	var lights: Array = []
	# Ağaçlar (haritaya göre)
	var trees: Array = biome.get("trees", ["oak_a", "oak_b", "cypress", "dead_tree_a", "dead_tree_b", "oak_a", "dead_tree_a"])
	if biome.get("name", "") == "Yeşil ova":
		trees = ["oak_a", "oak_b", "cypress", "dead_tree_a", "dead_tree_b", "oak_a", "dead_tree_a"]
	for n in int(int(biome.get("tree_count", 14)) * dens):
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x := side * rng.randf_range(15.0, 80.0)
		var z := z0 - rng.randf() * CHUNK_LEN
		_place(chunk, trees[rng.randi() % trees.size()], x, z, rng.randf() * TAU, rng.randf_range(0.8, 1.35), abs(x) < 40.0)
	# Yol kenarı enkazı
	var road_items := ["rock_a", "rock_b", "barrel", "cart", "crates", "palisade", "logs", "barrel", "banner", "cannon"]
	if not gunpowder:
		road_items = ["rock_a", "rock_b", "cart", "crates", "palisade", "logs", "banner", "rock_a"]
	for n in int(rng.randi_range(4, 7) * dens):
		var side2 := -1.0 if rng.randf() < 0.5 else 1.0
		var kind: String = road_items[rng.randi() % road_items.size()]
		var x2 := side2 * rng.randf_range(8.8, 16.0)
		var z2 := z0 - rng.randf() * CHUNK_LEN
		var rot := rng.randf() * TAU
		if kind == "cannon":
			rot = PI + rng.randf_range(-0.5, 0.5)
		elif kind == "palisade":
			rot = rng.randf_range(-0.3, 0.3)
		_place(chunk, kind, x2, z2, rot, rng.randf_range(0.9, 1.15))
	# Ordugâh (çadırlar + ateş)
	if rng.randf() < 0.45:
		var side3 := -1.0 if rng.randf() < 0.5 else 1.0
		var cx := side3 * rng.randf_range(20.0, 34.0)
		var cz := z0 - rng.randf_range(5.0, 35.0)
		var camp: String = biome.get("camp", "tent")
		if camp == "tent" and not (str(era.get("civ", "turks")) in ["turks", "arabs"]):
			camp = "tent_ridge"
		if rng.randf() < 0.35 and camp == "tent":
			_place(chunk, "tent_big", cx, cz, rng.randf_range(-0.3, 0.3))
		for n in rng.randi_range(2, 4):
			_place(chunk, camp, cx + rng.randf_range(-12, 12), cz + rng.randf_range(-10, 10), rng.randf() * TAU, rng.randf_range(0.85, 1.1))
		lights.append(_bonfire(chunk, cx - side3 * 7.0, cz + rng.randf_range(-4, 4)))
	elif rng.randf() < 0.4:
		var side4 := -1.0 if rng.randf() < 0.5 else 1.0
		lights.append(_bonfire(chunk, side4 * rng.randf_range(10.0, 18.0), z0 - rng.randf() * CHUNK_LEN))
	# Uzakta yükselen duman sütunları
	if rng.randf() < 0.55:
		var side5 := -1.0 if rng.randf() < 0.5 else 1.0
		_smoke_column(chunk, side5 * rng.randf_range(25.0, 65.0), z0 - rng.randf() * CHUNK_LEN, rng.randf_range(0.8, 1.5))
	lights = lights.filter(func(l): return l != null)
	chunk.set_meta("lights", lights)


func _bonfire(chunk: Node3D, x: float, z: float) -> OmniLight3D:
	var y := height_at(x, z)
	var fl := MeshInstance3D.new()
	fl.mesh = PropLibrary.get_mesh("logs")
	fl.position = Vector3(x, y - 0.05, z)
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(fl)
	var fire := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.9)
	q.material = Effects.particle_material("fire")
	fire.mesh = q
	fire.amount = int(18 * float(quality.particles)) + 4
	fire.lifetime = 0.8
	fire.direction = Vector3.UP
	fire.spread = 12.0
	fire.initial_velocity_min = 1.0
	fire.initial_velocity_max = 2.2
	fire.gravity = Vector3(0, 1.5, 0)
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.35
	fire.scale_amount_min = 0.6
	fire.scale_amount_max = 1.2
	fire.scale_amount_curve = Effects._curve(0.6, 1.0, 0.2)
	fire.color_ramp = Effects._gradient([Color(1, 0.8, 0.4, 0.0), Color(1, 0.6, 0.2, 0.9), Color(0.8, 0.2, 0.05, 0.0)], [0.0, 0.2, 1.0])
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.position = Vector3(x, y + 0.25, z)
	chunk.add_child(fire)
	var smoke := CPUParticles3D.new()
	var q2 := QuadMesh.new()
	q2.size = Vector2(1.4, 1.4)
	q2.material = Effects.particle_material("smoke")
	smoke.mesh = q2
	smoke.amount = int(10 * float(quality.particles)) + 3
	smoke.lifetime = 4.0
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 1.6
	smoke.gravity = Vector3(0.5, 0.3, 0)
	smoke.scale_amount_curve = Effects._curve(0.4, 1.0, 2.2)
	smoke.color_ramp = Effects._gradient([Color(0.2, 0.18, 0.16, 0.0), Color(0.22, 0.2, 0.18, 0.5), Color(0.3, 0.3, 0.3, 0.0)], [0.0, 0.15, 1.0])
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = Vector3(x, y + 1.0, z)
	chunk.add_child(smoke)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.25)
	l.light_energy = 2.2
	l.omni_range = 11.0
	l.shadow_enabled = false
	l.position = Vector3(x, y + 1.0, z)
	l.set_meta("base", 2.2)
	l.set_meta("seed", randf() * 10.0)
	chunk.add_child(l)
	_fire_lights.append(l)
	return l


func _smoke_column(chunk: Node3D, x: float, z: float, s: float) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(6, 6) * s
	q.material = Effects.particle_material("smoke")
	p.mesh = q
	p.amount = int(14 * float(quality.particles)) + 4
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(1.2, 0.2, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 2.0 * s
	p.scale_amount_curve = Effects._curve(0.4, 1.0, 2.6)
	p.color_ramp = Effects._gradient([Color(0.15, 0.13, 0.12, 0.0), Color(0.16, 0.14, 0.13, 0.75), Color(0.35, 0.33, 0.32, 0.0)], [0.0, 0.1, 1.0])
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(x, height_at(x, z) + 1.0, z)
	chunk.add_child(p)


# ================================================================= Ufuk
func _make_horizon() -> void:
	_horizon = Node3D.new()
	_horizon.name = "Horizon"
	add_child(_horizon)
	var g := MeshMerger.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var hc: Color = biome.get("horizon", Color(0.24, 0.24, 0.25))
	var mat := Mats.plain(hc, 1.0)
	var mat2 := Mats.plain(hc * 0.85, 1.0)
	# Yumuşak, yuvarlak tepeler (sıra dağlar)
	for i in 34:
		var a := deg_to_rad(-175.0 + i * 10.5 + rng.randf_range(-4, 4))
		var d := rng.randf_range(230.0, 340.0)
		var pos := Vector3(sin(a) * d, -6.0, -cos(a) * d)
		var r := rng.randf_range(45.0, 95.0)
		var h := rng.randf_range(18.0, 46.0)
		g.add_part(MeshMerger.sphere(1.0, 14, 7, true), mat if i % 2 == 0 else mat2, pos,
			Vector3(0, rng.randf() * 180.0, 0), Vector3(r, h, r * rng.randf_range(0.6, 1.0)))
	var mi := MeshInstance3D.new()
	mi.mesh = g.build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_horizon.add_child(mi)


# ================================================================= Uzak savaş
func _distant_battle(delta: float) -> void:
	_distant_timer -= delta
	if _distant_timer > 0.0:
		return
	_distant_timer = randf_range(3.5, 9.0)
	var side := -1.0 if randf() < 0.5 else 1.0
	var pos := player.global_position + Vector3(side * randf_range(45, 110), 3.0, -randf_range(20, 120))
	if gunpowder:
		Effects.flash_light(self, pos, Color(1.0, 0.6, 0.3), 9.0, 60.0, 0.35)
		AudioManager.play_at("cannon_fire", pos, 6.0, 0.15)
	else:
		# Barutsuz çağlar: uzaktan savaş boruları ve davullar
		_distant_timer = randf_range(7.0, 14.0)
		AudioManager.play_at("war_horn" if randf() < 0.6 else "drum_roll", pos, 2.0, 0.1)
