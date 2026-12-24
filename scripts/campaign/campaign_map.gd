class_name CampaignMap
extends Node3D
const UI := preload("res://scripts/ui/ui_style.gd")
## 1299 sefer haritası: Avrupa, Anadolu ve Orta Doğu.
## Arazi, deniz, ormanlar, şehirler; devlet renkleri ve sınırlar; yol bulma.

const DATA := "res://assets/map/world.json"
const CHUNK := 70

var data: Dictionary
var factions: Array = []          # sözlük listesi
var faction_index := {}           # id -> sıra
var cities: Array = []            # sözlük: name, lon, lat, faction, kind, size, pos, node, label
var gw := 0
var gh := 0
var k := 14.0
var lon0 := 10.0
var lat1 := 48.0
var heights: PackedFloat32Array
var green: PackedByteArray
var astar := AStarGrid2D.new()
var terrain_mat: ShaderMaterial
var palette_img: Image
var palette_tex: ImageTexture
var labels_visible := true
var size := Vector2.ZERO


func build(quality: int) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	factions = data.factions
	for i in factions.size():
		faction_index[factions[i].id] = i
	k = float(data.k)
	lon0 = float(data.bounds[0])
	lat1 = float(data.bounds[3])
	gw = int(data.grid[0])
	gh = int(data.grid[1])
	size = Vector2(gw - 1, gh - 1)
	heights = FileAccess.get_file_as_bytes("res://assets/map/height.bin").to_float32_array()
	green = FileAccess.get_file_as_bytes("res://assets/map/green.bin")
	for c in data.cities:
		var d: Dictionary = c.duplicate()
		d.owner = c.faction
		d.pos = to_world(float(c.lon), float(c.lat))
		cities.append(d)
	var t := Time.get_ticks_msec()
	_make_light()
	_make_terrain()
	print("arazi ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	_make_water()
	print("deniz ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	_make_trees(quality)
	print("agac ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	_make_cities()
	print("sehir ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	_make_astar()
	print("yol ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	refresh_owners()


# ------------------------------------------------------------------ koordinatlar
func to_world(lon: float, lat: float) -> Vector3:
	var x := (lon - lon0) * k - size.x * 0.5
	var z := (lat1 - lat) * k - size.y * 0.5
	return Vector3(x, height_at(x, z), z)


func _h(ix: int, iz: int) -> float:
	ix = clampi(ix, 0, gw - 1)
	iz = clampi(iz, 0, gh - 1)
	return heights[iz * gw + ix]


func height_at(x: float, z: float) -> float:
	var fx := x + size.x * 0.5
	var fz := z + size.y * 0.5
	var ix := int(floor(fx))
	var iz := int(floor(fz))
	var tx := fx - ix
	var tz := fz - iz
	var a := lerpf(_h(ix, iz), _h(ix + 1, iz), tx)
	var b := lerpf(_h(ix, iz + 1), _h(ix + 1, iz + 1), tx)
	return lerpf(a, b, tz)


func is_land(x: float, z: float) -> bool:
	return height_at(x, z) > 0.15


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(round(p.x + size.x * 0.5)), 0, gw - 1), clampi(int(round(p.z + size.y * 0.5)), 0, gh - 1))


func cell_pos(c: Vector2i) -> Vector3:
	var x := c.x - size.x * 0.5
	var z := c.y - size.y * 0.5
	return Vector3(x, height_at(x, z), z)


# ------------------------------------------------------------------ arazi
func _make_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 140, 0)
	sun.light_energy = 1.6
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.2, 0.34)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	e.glow_enabled = true
	e.glow_intensity = 0.12
	e.glow_bloom = 0.05
	env.environment = e
	add_child(env)


func _make_terrain() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/map_terrain.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/map/albedo.png"))
	var reg: Texture2D = load("res://assets/map/regions.png")
	mat.set_shader_parameter("region_tex", reg)
	mat.set_shader_parameter("edge_tex", load("res://assets/map/edges.png"))
	mat.set_shader_parameter("coast_tex", load("res://assets/map/coast.png"))
	mat.set_shader_parameter("noise_tex", World.noise_tex(256, 0.02, 5))
	mat.set_shader_parameter("map_size", size)
	palette_img = Image.create(512, 1, false, Image.FORMAT_RGBA8)
	palette_tex = ImageTexture.create_from_image(palette_img)
	mat.set_shader_parameter("palette_tex", palette_tex)
	terrain_mat = mat
	# parça parça ağ (görünmeyen parçalar çizilmez)
	var cz := 0
	while cz < gh - 1:
		var cx := 0
		while cx < gw - 1:
			_chunk(cx, cz, min(cx + CHUNK, gw - 1), min(cz + CHUNK, gh - 1))
			cx += CHUNK
		cz += CHUNK


func _chunk(x0: int, z0: int, x1: int, z1: int) -> void:
	var nx := x1 - x0 + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var any_land := false
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var h := maxf(_h(x, z), -0.6)
			if h > 0.0:
				any_land = true
			verts.append(Vector3(x - size.x * 0.5, h, z - size.y * 0.5))
			var n := Vector3(_h(x - 1, z) - _h(x + 1, z), 2.0, _h(x, z - 1) - _h(x, z + 1)).normalized()
			norms.append(n)
	if not any_land:
		return
	for z in range(z1 - z0):
		for x in range(nx - 1):
			var a := z * nx + x
			idx.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = terrain_mat
	add_child(mi)


func _make_water() -> void:
	var pm := PlaneMesh.new()
	pm.size = size * 1.6
	pm.subdivide_width = 4
	pm.subdivide_depth = 2
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/map_water.gdshader")
	mat.set_shader_parameter("coast_tex", load("res://assets/map/coast.png"))
	mat.set_shader_parameter("noise_tex", World.noise_tex(256, 0.03, 9))
	mat.set_shader_parameter("map_size", size)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.position.y = 0.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ------------------------------------------------------------------ ormanlar
func _tree_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := Color(0.35, 0.24, 0.15)
	var leaf := Color(0.2, 0.36, 0.17)
	var leaf2 := Color(0.27, 0.45, 0.2)
	var seg := 5
	# gövde
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := Vector3(cos(a0), 0, sin(a0)) * 0.06
		var p1 := Vector3(cos(a1), 0, sin(a1)) * 0.06
		for v in [p0, p1, p1 + Vector3(0, 0.3, 0), p0, p1 + Vector3(0, 0.3, 0), p0 + Vector3(0, 0.3, 0)]:
			st.set_color(trunk)
			st.add_vertex(v)
	# iki kat koni
	for layer in 2:
		var y0 := 0.25 + layer * 0.35
		var r := 0.42 - layer * 0.12
		var top := Vector3(0, y0 + 0.75 - layer * 0.15, 0)
		for i in seg:
			var a0 := TAU * i / seg
			var a1 := TAU * (i + 1) / seg
			var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
			var c := leaf if (i + layer) % 2 == 0 else leaf2
			for v in [p0, top, p1]:
				st.set_color(c)
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _make_trees(quality: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1299
	var xf: Array[Transform3D] = []
	var chance: float = [0.22, 0.4, 0.6][clampi(quality, 0, 2)]
	for z in range(1, gh - 1):
		for x in range(1, gw - 1):
			var g := green[z * gw + x] / 255.0
			var h := heights[z * gw + x]
			if g < 0.45 or h < 0.45 or h > 6.0:
				continue
			if rng.randf() > (g - 0.45) * 2.0 * chance:
				continue
			for t in rng.randi_range(1, 3):
				var p := Vector3(x - size.x * 0.5 + rng.randf_range(-0.5, 0.5), 0, z - size.y * 0.5 + rng.randf_range(-0.5, 0.5))
				p.y = height_at(p.x, p.z) - 0.05
				var s := rng.randf_range(0.7, 1.25)
				xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.3), s)), p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tree_mesh()
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	mi.material_override = m
	add_child(mi)


# ------------------------------------------------------------------ şehirler
func faction(id: String) -> Dictionary:
	return factions[faction_index.get(id, 0)]


func faction_color(id: String) -> Color:
	return Color.html(faction(id).color)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot := 0.0) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot
	parent.add_child(mi)
	return mi


func _make_cities() -> void:
	var stone := _mat(Color(0.78, 0.72, 0.62))
	var stone2 := _mat(Color(0.66, 0.6, 0.52))
	var roof := _mat(Color(0.62, 0.3, 0.2))
	var roof2 := _mat(Color(0.5, 0.42, 0.36))
	var felt := _mat(Color(0.86, 0.8, 0.68))
	var felt2 := _mat(Color(0.55, 0.38, 0.26))
	var font: Font = load("res://assets/fonts/Cinzel.ttf") if ResourceLoader.exists("res://assets/fonts/Cinzel.ttf") else null
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for c in cities:
		var n := Node3D.new()
		add_child(n)
		n.position = c.pos
		var sc: float = 0.75 + 0.25 * float(c.size)
		var kind: String = c.kind
		if kind == "sehir":
			# sur, kuleler, evler, büyük yapı
			var r := 1.25 * sc
			for i in 8:
				var a := TAU * i / 8.0
				_box(n, Vector3(r * 0.8, 0.35, 0.14), Vector3(cos(a) * r, 0.17, sin(a) * r), stone2, -a + PI / 2)
				_box(n, Vector3(0.3, 0.6, 0.3), Vector3(cos(a + PI / 8) * r, 0.3, sin(a + PI / 8) * r), stone)
			for i in int(6 + 3 * c.size):
				var p := Vector3(rng.randf_range(-r * 0.7, r * 0.7), 0, rng.randf_range(-r * 0.7, r * 0.7))
				var hgt := rng.randf_range(0.25, 0.45)
				_box(n, Vector3(0.32, hgt, 0.32), p + Vector3(0, hgt / 2, 0), stone, rng.randf() * 3.0)
				_box(n, Vector3(0.36, 0.1, 0.36), p + Vector3(0, hgt + 0.05, 0), roof if rng.randf() < 0.6 else roof2, rng.randf() * 3.0)
			_box(n, Vector3(0.55, 0.75, 0.55), Vector3(0, 0.37, 0), stone)
			var dome := MeshInstance3D.new()
			var sm := SphereMesh.new(); sm.radius = 0.32; sm.height = 0.5; sm.radial_segments = 10; sm.rings = 5
			dome.mesh = sm
			dome.material_override = roof2
			dome.position = Vector3(0, 0.78, 0)
			n.add_child(dome)
		elif kind == "hisar":
			_box(n, Vector3(1.1, 0.5, 1.1) * sc, Vector3(0, 0.25 * sc, 0), stone2)
			for dx in [-1, 1]:
				for dz in [-1, 1]:
					_box(n, Vector3(0.3, 0.8, 0.3) * sc, Vector3(dx * 0.55, 0.4, dz * 0.55) * sc, stone)
			_box(n, Vector3(0.4, 1.1, 0.4) * sc, Vector3(0, 0.55 * sc, 0), stone)
		elif kind == "koy":
			for i in 5:
				var p := Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7))
				_box(n, Vector3(0.28, 0.22, 0.24), p + Vector3(0, 0.11, 0), stone)
				_box(n, Vector3(0.32, 0.08, 0.28), p + Vector3(0, 0.25, 0), roof, rng.randf())
		else:  # oba: keçe çadırlar
			for i in int(4 + 2 * c.size):
				var a: float = TAU * i / (4 + 2 * c.size) + rng.randf() * 0.3
				var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.5, 1.1)
				var yurt := MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = 0.05; cm.bottom_radius = 0.28; cm.height = 0.32; cm.radial_segments = 8
				yurt.mesh = cm
				yurt.material_override = felt if i % 3 else felt2
				yurt.position = p + Vector3(0, 0.16, 0)
				n.add_child(yurt)
		# sancak
		var pole := _box(n, Vector3(0.04, 1.4, 0.04), Vector3(0.35, 0.7, -0.2) * sc + Vector3(0, 0.3, 0), _mat(Color(0.3, 0.2, 0.12)))
		var flag := _box(n, Vector3(0.5, 0.3, 0.02), Vector3(0.6, 1.25, -0.2) * sc + Vector3(0, 0.3, 0), _mat(faction_color(c.owner)))
		c.flag = flag
		# isim
		var l := Label3D.new()
		l.text = c.name
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = true
		l.pixel_size = 0.0011
		l.font_size = 32 if c.size >= 3 else (27 if c.size >= 2 else 21)
		if font:
			l.font = font
		l.outline_size = 10
		l.outline_modulate = Color(0, 0, 0, 0.75)
		l.modulate = Color(1, 0.96, 0.86)
		l.position = Vector3(0, 2.2 * sc, 0)
		n.add_child(l)
		c.node = n
		c.label = l


## Sonradan doğan devletler (isyancılar, taht davacıları)
func add_faction(f: Dictionary) -> void:
	if faction_index.has(f.id):
		return
	factions.append(f)
	faction_index[f.id] = factions.size() - 1


# ------------------------------------------------------------------ ülke adları (uzaklaşınca topraklarının üstünde)
var _country_labels := {}
var _zoom_dist := 32.0

func update_country_labels() -> void:
	var sums := {}
	for c in cities:
		var o: String = c.owner
		if o == "":
			continue
		var w: float = 1.0 + float(c.size)
		if not sums.has(o):
			sums[o] = [Vector3.ZERO, 0.0, 0]
		sums[o][0] += c.pos * w
		sums[o][1] += w
		sums[o][2] += 1
	var font: Font = load("res://assets/fonts/Cinzel.ttf") if ResourceLoader.exists("res://assets/fonts/Cinzel.ttf") else null
	for fid in _country_labels.keys():
		if not sums.has(fid):
			(_country_labels[fid] as Label3D).queue_free()
			_country_labels.erase(fid)
	for fid in sums:
		var l: Label3D = _country_labels.get(fid)
		if l == null:
			l = Label3D.new()
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.fixed_size = false
			l.font_size = 48
			if font:
				l.font = font
			l.outline_size = 10
			l.outline_modulate = Color(0.05, 0.03, 0.02, 0.8)
			l.render_priority = 2
			add_child(l)
			_country_labels[fid] = l
		var f := faction(fid)
		var nm: String = str(f.name)
		l.text = UI.tr_(nm).to_upper()
		var n: int = sums[fid][2]
		l.pixel_size = clampf(0.04 + 0.006 * n, 0.045, 0.085)
		var col := faction_color(fid).lightened(0.45)
		l.modulate = Color(col.r, col.g, col.b, l.modulate.a)
		# ad, devletin şehirlerinin en yoğun olduğu yerde yazar (dağınık sömürgelerde denize düşmesin)
		var best_p: Vector3 = sums[fid][0] / float(sums[fid][1])
		var best_s := -1.0
		for cc in cities:
			if cc.owner != fid:
				continue
			var sc := 0.0
			var foreign := 1e9
			for c2 in cities:
				if c2.owner == fid:
					sc += 1.0 / (1.0 + cc.pos.distance_to(c2.pos) / 12.0)
				else:
					foreign = minf(foreign, cc.pos.distance_to(c2.pos))
			# başka devletin şehrine yapışık yerlere (Galata-İstanbul gibi) ad yazılmasın
			sc *= clampf(foreign / 10.0, 0.05, 1.0)
			if sc > best_s:
				best_s = sc
				best_p = cc.pos
		var p: Vector3 = best_p
		l.position = Vector3(p.x, height_at(p.x, p.z) + 6.0, p.z)
	set_zoom(_zoom_dist, true)


## Kamera uzaklığına göre: uzaktan ülke adları, yakından şehir adları
func set_zoom(dist: float, force := false) -> void:
	if not force and absf(dist - _zoom_dist) < 1.5:
		return
	_zoom_dist = dist
	var ca := clampf((dist - 55.0) / 35.0, 0.0, 1.0)
	for fid in _country_labels:
		var l: Label3D = _country_labels[fid]
		l.visible = ca > 0.01
		l.modulate.a = ca
		l.outline_modulate.a = 0.8 * ca
	for c in cities:
		if c.has("label"):
			var lim: float = 70.0 if int(c.size) <= 1 else (110.0 if int(c.size) == 2 else 170.0)
			(c.label as Label3D).visible = dist < lim


## Devlet renk paletini şehir sahiplerine göre yeniden yazar (sınırlar anında değişir)
var _flag_mats := {}
var _owners_hash := 0

func refresh_owners() -> void:
	palette_img.fill(Color(0, 0, 0, 0))
	for i in cities.size():
		var c: Dictionary = cities[i]
		var col := faction_color(c.owner)
		palette_img.set_pixel(i + 1, 0, Color(col.r, col.g, col.b, 1.0))
		if c.has("flag"):
			var key := col.to_html()
			if not _flag_mats.has(key):
				_flag_mats[key] = _mat(col)
			(c.flag as MeshInstance3D).material_override = _flag_mats[key]
	palette_tex.update(palette_img)
	# ülke adlarının yerleşimi pahalı: sahiplik gerçekten değiştiyse yeniden hesapla
	var sig := ""
	for c in cities:
		sig += str(c.owner).substr(0, 3)
	var h := sig.hash()
	if h != _owners_hash:
		_owners_hash = h
		update_country_labels()


# ------------------------------------------------------------------ yol bulma
func _make_astar() -> void:
	astar.region = Rect2i(0, 0, gw, gh)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for z in gh:
		for x in gw:
			var h := heights[z * gw + x]
			if h < 0.15:
				astar.set_point_solid(Vector2i(x, z), true)
			else:
				var sl := absf(_h(x + 1, z) - _h(x - 1, z)) + absf(_h(x, z + 1) - _h(x, z - 1))
				astar.set_point_weight_scale(Vector2i(x, z), 1.0 + sl * 1.5 + maxf(h - 4.0, 0.0) * 0.5)


func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := cell_of(from)
	var b := cell_of(to)
	b = _nearest_land(b)
	a = _nearest_land(a)
	var cells := astar.get_id_path(a, b, true)
	var out := PackedVector3Array()
	for c in cells:
		out.append(cell_pos(c))
	return out


func _nearest_land(c: Vector2i) -> Vector2i:
	if not astar.is_point_solid(c):
		return c
	for r in range(1, 12):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := Vector2i(clampi(c.x + dx, 0, gw - 1), clampi(c.y + dz, 0, gh - 1))
				if not astar.is_point_solid(q):
					return q
	return c


func city_at(p: Vector3, radius: float) -> int:
	var best := -1
	var bd := radius
	for i in cities.size():
		var d := Vector2(p.x - cities[i].pos.x, p.z - cities[i].pos.z).length()
		if d < bd:
			bd = d
			best = i
	return best
