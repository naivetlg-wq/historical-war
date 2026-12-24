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
## Savaş alanının türü: sahil, yesil (ova), kar, col, bozkir
var biome := "sahil"
const BIOMES := {
	"yesil": {"light": Color(0.5, 0.62, 0.3), "dark": Color(0.36, 0.48, 0.22), "grass": Vector3(0.62, 1.05, 0.48), "grass_n": 1.2,
		"sky": Color(0.4, 0.6, 0.88), "hor": Color(0.82, 0.86, 0.82), "fog": Color(0.78, 0.84, 0.82), "sun": Color(1.0, 0.95, 0.86), "rock": Color(0.55, 0.53, 0.5)},
	"kar": {"light": Color(0.88, 0.9, 0.94), "dark": Color(0.72, 0.76, 0.84), "grass": Vector3(0.95, 0.88, 0.78), "grass_n": 0.25,
		"sky": Color(0.6, 0.68, 0.8), "hor": Color(0.88, 0.9, 0.93), "fog": Color(0.86, 0.88, 0.92), "sun": Color(0.92, 0.94, 1.0), "rock": Color(0.5, 0.5, 0.52)},
	"col": {"light": Color(0.96, 0.8, 0.54), "dark": Color(0.86, 0.66, 0.4), "grass": Vector3(1.0, 0.92, 0.8), "grass_n": 0.08,
		"sky": Color(0.45, 0.62, 0.85), "hor": Color(0.95, 0.86, 0.7), "fog": Color(0.96, 0.86, 0.68), "sun": Color(1.0, 0.92, 0.78), "rock": Color(0.7, 0.55, 0.4)},
	"bozkir": {"light": Color(0.8, 0.7, 0.46), "dark": Color(0.62, 0.53, 0.33), "grass": Vector3(1.0, 1.0, 0.9), "grass_n": 0.8,
		"sky": Color(0.45, 0.62, 0.85), "hor": Color(0.88, 0.84, 0.74), "fog": Color(0.9, 0.84, 0.7), "sun": Color(1.0, 0.92, 0.8), "rock": Color(0.62, 0.56, 0.48)},
}


func build(q: int, biome_ := "sahil") -> void:
	quality = q
	biome = biome_ if (biome_ == "sahil" or BIOMES.has(biome_)) else "sahil"
	_noise.seed = 1075
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.006
	_noise.fractal_octaves = 4
	_ripple.seed = 9
	_ripple.frequency = 0.02
	_make_heights()
	_make_terrain()
	if biome == "sahil":
		_make_water()
	_make_light()
	_make_grass()
	_make_rocks()
	if biome == "sahil":
		_make_props()
		add_child(Gulls.new())
	else:
		_make_field_props()
	if biome == "kar":
		_make_snowfall()


# ------------------------------------------------------------------ yükseklik
## Kıyıya (+ iç kesim) uzaklık: >0 kara, <0 deniz. Sahil kuzeye (-Z) bakar, kıvrımlı.
func coast_dist(x: float, z: float) -> float:
	if biome != "sahil":
		return 1000.0
	var line := -95.0 + 28.0 * sin(x * 0.011 + 0.6) + 11.0 * sin(x * 0.031 + 2.0) + 4.0 * sin(x * 0.08)
	return z - line


func _raw_height(x: float, z: float) -> float:
	var d := coast_dist(x, z)
	# iç kesim: uzun, yumuşak kum tepeleri (rüzgâr yönünde uzamış)
	var n := _noise.get_noise_2d(x * 0.8, z * 1.3)
	var ridge := 1.0 - absf(_noise.get_noise_2d(x * 0.5 + 300.0, z * 0.9))
	if biome != "sahil":
		# ova: savaş yeri düz, kenarlara doğru yumuşak tepeler
		var edge := smoothstep(70.0, 200.0, Vector2(x + 95.0, z + 66.0).length())
		var amp := 1.6 if biome != "col" else 3.0
		return 1.0 + n * amp + ridge * ridge * (1.4 if biome != "col" else 4.0) + edge * (n * 9.0 + ridge * 7.0)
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
	if biome != "sahil":
		var b: Dictionary = BIOMES[biome]
		m.set_shader_parameter("sand_light", b.light)
		m.set_shader_parameter("sand_dark", b.dark)
		m.set_shader_parameter("wet", b.dark)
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
	sun.light_color = Color(1.0, 0.94, 0.84) if biome == "sahil" else BIOMES[biome].sun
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
	sm.sky_top_color = Color(0.42, 0.62, 0.86) if biome == "sahil" else BIOMES[biome].sky
	sm.sky_horizon_color = Color(0.86, 0.84, 0.78) if biome == "sahil" else BIOMES[biome].hor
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
	e.fog_light_color = Color(0.92, 0.84, 0.72) if biome == "sahil" else BIOMES[biome].fog
	e.fog_density = 0.0028 if biome != "kar" else 0.0038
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
	if biome != "sahil":
		n = int(n * float(BIOMES[biome].grass_n))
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
		var shore_band := exp(-pow((d - 14.0) / 7.0, 2.0)) * 0.9 if biome == "sahil" else 0.45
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
	if biome != "sahil":
		grass_mat.set_shader_parameter("tint", BIOMES[biome].grass)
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
	mat.albedo_color = Color(0.64, 0.54, 0.43) if biome == "sahil" else BIOMES[biome].rock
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
		var s := rng.randf_range(0.5, 1.8) if rng.randf() < 0.8 else rng.randf_range(2.0, 3.2)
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
	s *= 0.55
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


## Ova savaş alanı: ağaçlar (yeşilde yapraklı, diğerlerinde kuru), kenarlarda
func _make_field_props() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 41
	var wood_d := _mat(Color(0.34, 0.24, 0.16))
	var leaf := _mat(Color(0.26, 0.4, 0.17) if biome == "yesil" else Color(0.9, 0.92, 0.96))
	for i in 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(80.0, 200.0)
		var x := -95.0 + cos(a) * r
		var z := -66.0 + sin(a) * r
		var p := Vector3(x, height_at(x, z), z)
		if biome == "yesil" or (biome == "kar" and i % 2 == 0):
			var t := Node3D.new(); add_child(t)
			t.position = p
			var tr := MeshInstance3D.new()
			var cm := CylinderMesh.new(); cm.top_radius = 0.18; cm.bottom_radius = 0.3; cm.height = 3.0; cm.radial_segments = 6
			tr.mesh = cm; tr.material_override = wood_d; tr.position.y = 1.5
			t.add_child(tr)
			var cr := MeshInstance3D.new()
			if biome == "kar":
				var cn := CylinderMesh.new(); cn.top_radius = 0.0; cn.bottom_radius = 1.8; cn.height = 5.0; cn.radial_segments = 8
				cr.mesh = cn; cr.position.y = 4.5
				cr.material_override = _mat(Color(0.2, 0.3, 0.22))
			else:
				var sp := SphereMesh.new(); sp.radius = 2.2; sp.height = 3.6; sp.radial_segments = 8; sp.rings = 5
				cr.mesh = sp; cr.position.y = 4.0
				cr.material_override = leaf
			t.add_child(cr)
			covers.append([p, 0.6])
		elif biome != "col" or i % 3 == 0:
			_dead_tree(p, rng, wood_d)
			covers.append([p, 0.6])


func _make_snowfall() -> void:
	var p := CPUParticles3D.new()
	p.amount = 900 if quality >= 1 else 400
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(90, 1, 90)
	p.direction = Vector3(0.2, -1, 0.1)
	p.spread = 15.0
	p.gravity = Vector3(0, -0.6, 0)
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.2
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var q := QuadMesh.new(); q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Cannon._soft_tex()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(1, 1, 1, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.mesh = q
	p.position = Vector3(-95, 28, -66)
	add_child(p)
	snow = p


var snow: CPUParticles3D

## Kar yağışı kamerayla gelsin
func follow_snow(p: Vector3) -> void:
	if snow:
		snow.global_position = Vector3(p.x, p.y + 24.0, p.z)


## Siper hattı: toprak yığını, kum torbaları ve önde kazıklar
func add_trench(center: Vector3, facing: Vector3, width: float) -> void:
	# askeri siper: önde göğüs hizası kum torbası duvarı, arkada alçak toprak set,
	# içte tahta perdeler ve tahta zemin; askerler arada durur, torbaların üstünden ateş eder
	var side := Vector3(-facing.z, 0, facing.x)
	var snow := biome == "kar"
	var rot := atan2(side.x, side.z) + PI * 0.5
	var bag_m := _mat(Color(0.62, 0.55, 0.4) if not snow else Color(0.72, 0.7, 0.66), 0.95)
	var bag_m2 := _mat(Color(0.52, 0.46, 0.33) if not snow else Color(0.62, 0.6, 0.57), 0.95)
	var dirt := _mat(Color(0.3, 0.23, 0.16) if not snow else Color(0.85, 0.85, 0.88), 0.97)
	var wood := _mat(Color(0.36, 0.25, 0.15), 0.9)
	var floor_m := _mat(Color(0.18, 0.13, 0.09) if not snow else Color(0.4, 0.38, 0.36), 1.0)
	# kum torbaları (MultiMesh): 5 sıra yüksek, 2 sıra kalın, şaşırtmalı
	var bag := BoxMesh.new(); bag.size = Vector3(0.62, 0.22, 0.36)
	var per_row := int(width / 0.6)
	for layer in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = bag
		var rows := 5 if layer == 0 else 4
		mm.instance_count = per_row * rows
		var k := 0
		for r in rows:
			for i in per_row:
				var t := (float(i) + (0.5 if r % 2 == 1 else 0.0)) * 0.6 - width * 0.5
				var p := center + side * t + facing * (1.05 + layer * 0.36)
				p.y = height_at(p.x, p.z) + 0.11 + r * 0.215
				var bs := Basis(Vector3.UP, rot + randf_range(-0.06, 0.06)).scaled(Vector3(1.0, randf_range(0.9, 1.1), 1.0))
				mm.set_instance_transform(k, Transform3D(bs, p))
				k += 1
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = bag_m if layer == 0 else bag_m2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
	var seg := 4.0
	var n := int(width / seg) + 1
	for i in n:
		var t := (float(i) / maxf(n - 1, 1) - 0.5) * width
		var p := center + side * t
		p.y = height_at(p.x, p.z)
		# tahta zemin (koyu, çamurlu)
		var fl := MeshInstance3D.new()
		var fm := BoxMesh.new(); fm.size = Vector3(seg + 0.1, 0.06, 3.3)
		fl.mesh = fm; fl.material_override = floor_m
		fl.position = p - facing * 0.75 + Vector3(0, 0.04, 0); fl.rotation.y = rot
		add_child(fl)
		# arka toprak set (paradoz)
		var bk := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(seg + 0.2, 0.75, 1.1)
		bk.mesh = bm; bk.material_override = dirt
		bk.position = p - facing * 2.95 + Vector3(0, 0.3, 0); bk.rotation.y = rot
		add_child(bk)
		# tahta perde direkleri ve kalaslar (torba duvarının iç yüzü)
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.12, 1.35, 0.12)
		post.mesh = pm; post.material_override = wood
		post.position = p + facing * 0.82 + Vector3(0, 0.67, 0)
		add_child(post)
		var plank := MeshInstance3D.new()
		var plm := BoxMesh.new(); plm.size = Vector3(seg, 0.5, 0.05)
		plank.mesh = plm; plank.material_override = wood
		plank.position = p + facing * 0.84 + Vector3(0, 0.35, 0); plank.rotation.y = rot
		add_child(plank)
		# önde dikenli kazık engeli
		if i % 2 == 1:
			for kk in [-1.0, 1.0]:
				var sk := MeshInstance3D.new()
				var sm := CylinderMesh.new(); sm.top_radius = 0.02; sm.bottom_radius = 0.07; sm.height = 1.9; sm.radial_segments = 5
				sk.mesh = sm; sk.material_override = wood
				var sp: Vector3 = p + facing * 4.2 + side * float(kk) * 0.35
				sp.y = height_at(sp.x, sp.z) + 0.6
				sk.position = sp
				sk.rotate_object_local(Vector3.RIGHT, -0.8)
				sk.rotate(Vector3.UP, atan2(side.x, side.z) + kk * 0.5)
				add_child(sk)
		covers.append([p, 0.7])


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



## Gece savaşı: ay ışığı, karanlık ama görülebilir
func set_night() -> void:
	if sun:
		sun.light_color = Color(0.55, 0.65, 0.95)
		sun.light_energy = 0.32
		sun.rotation_degrees = Vector3(-50.0, 60.0, 0.0)
	if env and env.environment:
		var e := env.environment
		e.ambient_light_color = Color(0.25, 0.3, 0.45)
		e.ambient_light_energy = 0.45
		e.fog_light_color = Color(0.08, 0.1, 0.16)
		if e.sky and e.sky.sky_material is ProceduralSkyMaterial:
			var sm := e.sky.sky_material as ProceduralSkyMaterial
			sm.sky_top_color = Color(0.02, 0.03, 0.08)
			sm.sky_horizon_color = Color(0.08, 0.1, 0.18)
			sm.ground_horizon_color = Color(0.06, 0.07, 0.1)
			sm.ground_bottom_color = Color(0.02, 0.02, 0.03)
