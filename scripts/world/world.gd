class_name World
extends Node3D
## Videodaki gibi stilize kumsal dünyası: kum tepeleri, kıvrımlı sahil, deniz,
## kuru ot öbekleri, kayalar, ışık ve gölge. Yükseklik CPU'da da örneklenir (at yürür).

const SIZE := 560.0            # dünya kenarı (m)
const RES := 281               # ızgara noktası (2 m aralık)
const SEA := 0.0               # deniz seviyesi

var heights := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var _ripple := FastNoiseLite.new()
var grass_mm: MultiMeshInstance3D
var grass_mat: ShaderMaterial
var quality := 2
var sun: DirectionalLight3D
var env: WorldEnvironment
var tower_pos := Vector3.ZERO
## Siper noktaları (kaya, ağaç, duvar): [Vector3 merkez, float yarıçap]
var covers: Array = []


func build(q: int) -> void:
	quality = q
	_noise.seed = 1075
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.006
	_noise.fractal_octaves = 4
	_ripple.seed = 9
	_ripple.frequency = 0.02
	_make_heights()
	_make_terrain()
	_make_water()
	_make_light()
	_make_grass()
	_make_rocks()
	_make_props()
	add_child(Gulls.new())


# ------------------------------------------------------------------ yükseklik
## Kıyıya (+ iç kesim) uzaklık: >0 kara, <0 deniz. Sahil kuzeye (-Z) bakar, kıvrımlı.
func coast_dist(x: float, z: float) -> float:
	var line := -95.0 + 28.0 * sin(x * 0.011 + 0.6) + 11.0 * sin(x * 0.031 + 2.0) + 4.0 * sin(x * 0.08)
	return z - line


func _raw_height(x: float, z: float) -> float:
	var d := coast_dist(x, z)
	# iç kesim: uzun, yumuşak kum tepeleri (rüzgâr yönünde uzamış)
	var n := _noise.get_noise_2d(x * 0.8, z * 1.3)
	var ridge := 1.0 - absf(_noise.get_noise_2d(x * 0.5 + 300.0, z * 0.9))
	var dunes := n * 6.0 + ridge * ridge * 9.0
	var inland := smoothstep(6.0, 70.0, d)
	var h := 0.6 + d * 0.045 + dunes * inland
	if d < 0.0:
		h = 0.6 + d * 0.09                 # deniz tabanı: sığdan derine
	return h


func _make_heights() -> void:
	heights.resize(RES * RES)
	var step := SIZE / float(RES - 1)
	for j in RES:
		for i in RES:
			var x := -SIZE * 0.5 + i * step
			var z := -SIZE * 0.5 + j * step
			heights[j * RES + i] = _raw_height(x, z)


func height_at(x: float, z: float) -> float:
	var step := SIZE / float(RES - 1)
	var fx: float = clamp((x + SIZE * 0.5) / step, 0.0, RES - 1.001)
	var fz: float = clamp((z + SIZE * 0.5) / step, 0.0, RES - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := heights[j * RES + i]
	var b := heights[j * RES + i + 1]
	var c := heights[(j + 1) * RES + i]
	var d := heights[(j + 1) * RES + i + 1]
	return lerp(lerp(a, b, tx), lerp(c, d, tx), tz)


func normal_at(x: float, z: float) -> Vector3:
	var e := 1.0
	return Vector3(height_at(x - e, z) - height_at(x + e, z), 2.0 * e, height_at(x, z - e) - height_at(x, z + e)).normalized()


# ------------------------------------------------------------------ dokular (eşzamanlı üretim)
static func noise_tex(size: int, freq: float, seed_: int, normal_strength: float = 0.0) -> ImageTexture:
	var fn := FastNoiseLite.new()
	fn.frequency = freq
	fn.seed = seed_
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var img := fn.get_seamless_image(size, size)
	if normal_strength > 0.0:
		img.convert(Image.FORMAT_RGBA8)
		img.bump_map_to_normal_map(normal_strength)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ kum
func _make_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := SIZE / float(RES - 1)
	for j in RES:
		for i in RES:
			var x := -SIZE * 0.5 + i * step
			var z := -SIZE * 0.5 + j * step
			st.set_normal(normal_at(x, z))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, heights[j * RES + i], z))
	for j in RES - 1:
		for i in RES - 1:
			var a := j * RES + i
			st.add_index(a); st.add_index(a + 1); st.add_index(a + RES)
			st.add_index(a + 1); st.add_index(a + RES + 1); st.add_index(a + RES)
	var mi := MeshInstance3D.new()
	mi.name = "Kum"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sand.gdshader")
	m.set_shader_parameter("ripple_normal", noise_tex(256, 0.03, 1, 6.0))
	m.set_shader_parameter("variation", noise_tex(256, 0.02, 2))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


# ------------------------------------------------------------------ deniz
func _make_water() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	pm.subdivide_width = 40
	pm.subdivide_depth = 40
	var mi := MeshInstance3D.new()
	mi.name = "Deniz"
	mi.mesh = pm
	mi.position = Vector3(0, SEA, 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("wave_a", noise_tex(256, 0.05, 7, 4.0))
	m.set_shader_parameter("wave_b", noise_tex(256, 0.09, 21, 4.0))
	m.set_shader_parameter("foam_noise", noise_tex(256, 0.06, 3))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# derin deniz tabanı (uzakta boşluk görünmesin)
	var floor_mi := MeshInstance3D.new()
	var fp := PlaneMesh.new(); fp.size = Vector2(1400, 1400)
	floor_mi.mesh = fp
	floor_mi.position = Vector3(0, -14.0, 0)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.36, 0.42, 0.38)
	floor_mi.material_override = fm
	add_child(floor_mi)


# ------------------------------------------------------------------ ışık
func _make_light() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Gunes"
	sun.rotation_degrees = Vector3(-30.0, 135.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.85
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0 if quality >= 1 else 70.0
	sun.directional_shadow_split_1 = 0.35
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	env = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.42, 0.62, 0.86)
	sm.sky_horizon_color = Color(0.86, 0.84, 0.78)
	sm.ground_bottom_color = Color(0.8, 0.68, 0.5)
	sm.ground_horizon_color = Color(0.86, 0.8, 0.7)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.85
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	e.tonemap_white = 1.4
	e.fog_enabled = true
	e.fog_light_color = Color(0.92, 0.84, 0.72)
	e.fog_density = 0.0028
	e.fog_aerial_perspective = 0.3
	e.fog_sun_scatter = 0.15
	e.glow_enabled = quality >= 1
	e.glow_intensity = 0.35
	e.glow_hdr_threshold = 1.1
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.05
	e.adjustment_contrast = 1.04
	env.environment = e
	add_child(env)


# ------------------------------------------------------------------ kuru otlar
static func _grass_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new(); rng.seed = 4
	for b in 34:
		var ang := rng.randf() * TAU
		var r0 := rng.randf() * 0.18
		var lean := rng.randf_range(0.35, 1.0)
		var h := rng.randf_range(0.45, 0.95)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-dir.z, 0, dir.x) * 0.025
		var base := dir * r0
		var pts: Array = []
		for k in 4:
			var t := k / 3.0
			pts.append(base + dir * (lean * h * 0.8 * t * t) + Vector3(0, h * t * (1.0 - 0.35 * t * lean), 0))
		for k in 3:
			var w0 := 1.0 - k / 3.0
			var w1 := 1.0 - (k + 1) / 3.0
			var p0: Vector3 = pts[k]; var p1: Vector3 = pts[k + 1]
			var c0 := Color(0.42, 0.3, 0.16).lerp(Color(0.86, 0.72, 0.46), k / 3.0)
			var c1 := Color(0.42, 0.3, 0.16).lerp(Color(0.86, 0.72, 0.46), (k + 1) / 3.0)
			var quad := [[p0 - side * w0, c0, k / 3.0], [p0 + side * w0, c0, k / 3.0], [p1 + side * w1, c1, (k + 1) / 3.0], [p1 - side * w1, c1, (k + 1) / 3.0]]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_color(quad[idx][1])
				st.set_uv(Vector2(0, quad[idx][2]))
				st.set_normal(Vector3.UP)
				st.add_vertex(quad[idx][0])
	return st.commit()


func _make_grass() -> void:
	var counts := [2500, 6500, 11000]
	var n: int = counts[quality]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _grass_mesh()
	var xf: Array = []
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	var patch := FastNoiseLite.new(); patch.frequency = 0.035; patch.seed = 5
	var tries := 0
	while xf.size() < n and tries < n * 30:
		tries += 1
		var x := rng.randf_range(-SIZE * 0.47, SIZE * 0.47)
		var z := rng.randf_range(-SIZE * 0.47, SIZE * 0.47)
		var d := coast_dist(x, z)
		if d < 6.0:
			continue
		# öbekler: kıyı boyunca bir şerit + iç kesimde lekeler
		var shore_band := exp(-pow((d - 14.0) / 7.0, 2.0)) * 0.9
		var p := patch.get_noise_2d(x, z) * 0.5 + 0.5
		if rng.randf() > max(shore_band, smoothstep(0.5, 0.72, p)):
			continue
		var y := height_at(x, z)
		var s := rng.randf_range(1.3, 2.6)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.2), s))
		xf.append(Transform3D(b, Vector3(x, y - 0.05, z)))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	grass_mm = MultiMeshInstance3D.new()
	grass_mm.name = "Otlar"
	grass_mm.multimesh = mm
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = load("res://shaders/grass.gdshader")
	grass_mm.material_override = grass_mat
	grass_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(grass_mm)


func set_player_pos(p: Vector3) -> void:
	if grass_mat:
		grass_mat.set_shader_parameter("player_pos", p)


# ------------------------------------------------------------------ kayalar
static func _rock_mesh(seed_: int) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radial_segments = 9; sm.rings = 5
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	var fn := FastNoiseLite.new(); fn.seed = seed_; fn.frequency = 1.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moved := {}
	for i in verts.size():
		var v := verts[i]
		var key := Vector3i(roundi(v.x * 1000), roundi(v.y * 1000), roundi(v.z * 1000))
		if not moved.has(key):
			var k := 1.0 + fn.get_noise_3dv(v * 2.0) * 0.35
			moved[key] = Vector3(v.x * 1.25 * k, max(v.y, -0.15) * 0.75 * k, v.z * k)
		verts[i] = moved[key]
	for t in range(0, idx.size(), 3):
		var a := verts[idx[t]]; var b := verts[idx[t + 1]]; var c := verts[idx[t + 2]]
		var nrm := (c - a).cross(b - a).normalized()
		for v in [a, b, c]:
			st.set_normal(nrm)
			st.add_vertex(v)
	return st.commit()


func _make_rocks() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.64, 0.54, 0.43)
	mat.roughness = 0.9
	var rng := RandomNumberGenerator.new(); rng.seed = 12
	var meshes := [_rock_mesh(1), _rock_mesh(2), _rock_mesh(3)]
	for i in 46:
		var x := rng.randf_range(-SIZE * 0.45, SIZE * 0.45)
		var z := rng.randf_range(-SIZE * 0.45, SIZE * 0.45)
		var d := coast_dist(x, z)
		if d < 3.0 or (absf(x) < 12.0 and z > 60.0):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[i % 3]
		mi.material_override = mat
		var s := rng.randf_range(1.2, 4.2) if rng.randf() < 0.7 else rng.randf_range(4.0, 7.0)
		mi.scale = Vector3(s, s * rng.randf_range(0.7, 1.1), s)
		mi.rotation.y = rng.randf() * TAU
		mi.position = Vector3(x, height_at(x, z) - s * 0.12, z)
		add_child(mi)
		covers.append([mi.position, s * 1.05])


# ------------------------------------------------------------------ yapılar
## Savaş alanına siper olacak kaya kümesi ekler
func add_cover_rock(p: Vector3, s: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.64, 0.54, 0.43)
	mat.roughness = 0.9
	var mi := MeshInstance3D.new()
	mi.mesh = _rock_mesh(int(p.x * 7.0 + p.z) % 97 + 5)
	mi.material_override = mat
	mi.scale = Vector3(s, s * 0.8, s)
	mi.rotation.y = p.x
	mi.position = Vector3(p.x, height_at(p.x, p.z) - s * 0.1, p.z)
	add_child(mi)
	covers.append([mi.position, s * 1.05])


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _mat(c: Color, r := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = r
	return m


func _make_props() -> void:
	var wood := _mat(Color(0.5, 0.36, 0.24))
	var wood_d := _mat(Color(0.36, 0.25, 0.17))
	var canvas := _mat(Color(0.9, 0.86, 0.76))
	var canvas_r := _mat(Color(0.62, 0.16, 0.12))
	var stone := _mat(Color(0.78, 0.7, 0.58))
	# Gözcü kulesi (hedef): kıyıda, başlangıcın kuzeyinde
	var tx := 46.0
	var tz := -95.0 + 28.0 * sin(tx * 0.011 + 0.6) + 11.0 * sin(tx * 0.031 + 2.0) + 4.0 * sin(tx * 0.08) + 24.0
	var tower := Node3D.new(); tower.name = "GozcuKulesi"
	add_child(tower)
	var ty := height_at(tx, tz)
	tower.position = Vector3(tx, ty, tz)
	tower.rotation.y = 0.35
	tower_pos = tower.position
	for sx in [-1.6, 1.6]:
		for sz in [-1.6, 1.6]:
			_box(tower, Vector3(0.35, 8.5, 0.35), Vector3(sx, 3.9, sz), wood_d, Vector3(-sz * 0.03, 0, sx * 0.03))
	_box(tower, Vector3(4.4, 0.3, 4.4), Vector3(0, 7.2, 0), wood)
	for k in 4:
		var a := k * PI / 2
		_box(tower, Vector3(4.4, 1.0, 0.15), Vector3(sin(a) * 2.15, 7.85, cos(a) * 2.15), wood, Vector3(0, a, 0))
	var roof := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.0; cm.bottom_radius = 3.6; cm.height = 2.2; cm.radial_segments = 4
	roof.mesh = cm; roof.material_override = canvas_r; roof.position = Vector3(0, 9.5, 0); roof.rotation.y = PI / 4
	tower.add_child(roof)
	for k in 6:   # çapraz destekler
		_box(tower, Vector3(0.18, 5.0, 0.18), Vector3(-1.6 if k % 2 == 0 else 1.6, 3.0, 0), wood, Vector3(0.9 * (1 if k < 3 else -1), 0, 0))
	_flag(tower, Vector3(0, 10.6, 0), canvas_r)
	# Konak çadırları
	var rng := RandomNumberGenerator.new(); rng.seed = 31
	for i in 4:
		var px := tx - 16.0 - i * 7.5 + rng.randf_range(-2, 2)
		var pz := tz + 9.0 + rng.randf_range(-3, 3)
		_tent(Vector3(px, height_at(px, pz), pz), rng.randf() * TAU, canvas if i % 2 == 0 else canvas_r)
	# Çit sırası
	for k in 18:
		var fx := tx - 40.0 + k * 3.0
		var fz := tz + 20.0 + sin(k * 0.4) * 1.5
		_box(self, Vector3(0.18, 1.4, 0.18), Vector3(fx, height_at(fx, fz) + 0.5, fz), wood_d)
		if k < 17:
			var nx := fx + 3.0
			var nz := tz + 20.0 + sin((k + 1) * 0.4) * 1.5
			var mid := Vector3((fx + nx) * 0.5, (height_at(fx, fz) + height_at(nx, nz)) * 0.5 + 0.9, (fz + nz) * 0.5)
			var rail := _box(self, Vector3(3.1, 0.12, 0.1), mid, wood)
			rail.rotation.y = -atan2(nz - fz, nx - fx)
	# Eski taş harabe (iç kesimde)
	var rx := -60.0; var rz := 40.0
	var rb := Node3D.new(); add_child(rb)
	rb.position = Vector3(rx, height_at(rx, rz) - 0.3, rz)
	for k in 7:
		var a := k * 0.9
		var hgt := rng.randf_range(1.0, 4.5)
		_box(rb, Vector3(5.0, hgt, 1.1), Vector3(cos(a) * 7.0, hgt * 0.5, sin(a) * 7.0), stone, Vector3(0, -a + PI / 2, rng.randf_range(-0.05, 0.05)))
		if hgt > 1.4:
			covers.append([rb.position + Vector3(cos(a) * 7.0, 0, sin(a) * 7.0), 2.0])
	# kıyıya çekilmiş kayık
	var bx := tx - 70.0
	var bz := -95.0 + 28.0 * sin(bx * 0.011 + 0.6) + 11.0 * sin(bx * 0.031 + 2.0) + 4.0 * sin(bx * 0.08) + 5.0
	var boat := Node3D.new(); add_child(boat)
	boat.position = Vector3(bx, height_at(bx, bz) + 0.25, bz)
	boat.rotation = Vector3(0, 0.8, 0.12)
	_box(boat, Vector3(1.8, 0.5, 6.0), Vector3(0, 0, 0), wood_d)
	_box(boat, Vector3(2.0, 0.7, 0.15), Vector3(0, 0.3, 3.0), wood)
	_box(boat, Vector3(2.0, 0.7, 0.15), Vector3(0, 0.3, -3.0), wood)
	_box(boat, Vector3(0.12, 0.6, 6.0), Vector3(0.95, 0.35, 0), wood)
	_box(boat, Vector3(0.12, 0.6, 6.0), Vector3(-0.95, 0.35, 0), wood)
	# ölü ağaçlar
	for i in 10:
		var x := rng.randf_range(-SIZE * 0.4, SIZE * 0.4)
		var z := rng.randf_range(-40.0, SIZE * 0.4)
		if coast_dist(x, z) < 20.0:
			continue
		_dead_tree(Vector3(x, height_at(x, z), z), rng, wood_d)
		covers.append([Vector3(x, height_at(x, z), z), 0.6])


func _tent(p: Vector3, rot: float, mat: Material) -> void:
	var t := Node3D.new(); add_child(t)
	t.position = p; t.rotation.y = rot
	var cm := CylinderMesh.new(); cm.top_radius = 0.15; cm.bottom_radius = 2.6; cm.height = 2.8; cm.radial_segments = 10
	var mi := MeshInstance3D.new(); mi.mesh = cm; mi.material_override = mat; mi.position.y = 1.35
	t.add_child(mi)
	_box(t, Vector3(0.12, 3.6, 0.12), Vector3(0, 1.8, 0), _mat(Color(0.36, 0.25, 0.17)))


func _flag(parent: Node3D, p: Vector3, mat: Material) -> void:
	_box(parent, Vector3(0.08, 2.2, 0.08), p, _mat(Color(0.36, 0.25, 0.17)))
	var f := _box(parent, Vector3(1.4, 0.8, 0.04), p + Vector3(0.72, 0.6, 0), mat)
	f.set_meta("flag", true)


func _dead_tree(p: Vector3, rng: RandomNumberGenerator, mat: Material) -> void:
	var t := Node3D.new(); add_child(t)
	t.position = p
	t.rotation.y = rng.randf() * TAU
	var trunk := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.12; cm.bottom_radius = 0.28; cm.height = 4.0; cm.radial_segments = 6
	trunk.mesh = cm; trunk.material_override = mat; trunk.position.y = 2.0; trunk.rotation.z = rng.randf_range(-0.15, 0.15)
	t.add_child(trunk)
	for k in 4:
		var br := MeshInstance3D.new()
		var bm := CylinderMesh.new(); bm.top_radius = 0.03; bm.bottom_radius = 0.1; bm.height = rng.randf_range(1.2, 2.2); bm.radial_segments = 5
		br.mesh = bm; br.material_override = mat
		var a := k * TAU / 4 + rng.randf()
		br.position = Vector3(cos(a) * 0.4, 2.6 + k * 0.35, sin(a) * 0.4)
		br.rotation = Vector3(sin(a) * 0.8, 0, -cos(a) * 0.8)
		t.add_child(br)
