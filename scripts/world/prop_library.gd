class_name PropLibrary
extends RefCounted
## Savaş alanı nesneleri (ağaç, çadır, top, araba, fıçı, kazık, kaya, sancak).
## Her nesne bir kez tek modele birleştirilip önbelleğe alınır; sahnede
## yüzlerce kopyası çok az maliyetle kullanılabilir.

static var _cache: Dictionary = {}
static var palette: Dictionary = {
	"tree": Color(0.22, 0.27, 0.13),
	"banner": Color(0.6, 0.07, 0.05),
}
static var _palette_key := ""


## Harita değişince (farklı yaprak/sancak rengi) önbellek yenilenir.
static func set_palette(tree: Color, banner: Color) -> void:
	var key := "%s|%s" % [tree, banner]
	if key != _palette_key:
		_palette_key = key
		_cache.clear()
	palette.tree = tree
	palette.banner = banner


static func get_mesh(kind: String) -> ArrayMesh:
	if _cache.has(kind):
		return _cache[kind]
	var m: ArrayMesh
	match kind:
		"oak_a": m = _tree_oak(11, 1.0)
		"oak_b": m = _tree_oak(23, 1.25)
		"cypress": m = _tree_cypress()
		"dead_tree_a": m = _dead_tree(5)
		"dead_tree_b": m = _dead_tree(17)
		"tent": m = _tent(Color(0.82, 0.78, 0.68), Color(0.55, 0.1, 0.08))
		"tent_big": m = _tent_big()
		"cart": m = _cart()
		"barrel": m = _barrel()
		"palisade": m = _palisade()
		"cannon": m = _cannon()
		"rock_a": m = _rock(3)
		"rock_b": m = _rock(9)
		"banner": m = _banner(palette.banner)
		"pine_a": m = _pine(31, 1.0, false)
		"pine_b": m = _pine(47, 1.3, false)
		"pine_snow": m = _pine(53, 1.15, true)
		"poplar": m = _poplar()
		"bush": m = _bush(7)
		"balbal": m = _balbal()
		"rock_big": m = _rock_big(19)
		"palm": m = _palm(5)
		"haystack": m = _haystack()
		"yurt": m = _yurt()
		"tent_ottoman": m = _tent(Color(0.88, 0.85, 0.75), Color(0.15, 0.35, 0.25))
		"tent_ridge": m = _tent_ridge()
		"logs": m = _logs()
		"crates": m = _crates()
		_:
			m = _barrel()
	_cache[kind] = m
	return m


static func _wood() -> Material:
	return Mats.wood(Color(0.3, 0.2, 0.12))


static func _bark() -> Material:
	return Mats.wood(Color(0.2, 0.15, 0.11))


# ---------------------------------------------------------------- Ağaçlar
static func _tree_oak(seed_v: int, s: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var g := MeshMerger.new()
	var bark := _bark()
	var leaf_c: Color = palette.tree
	g.add_part(MeshMerger.cyl(0.18 * s, 0.32 * s, 3.4 * s, 9), bark, Vector3(0, 1.7 * s, 0))
	# Dallar
	for i in 4:
		var a := i * TAU / 4.0 + rng.randf() * 0.6
		var dir := Vector3(cos(a), 0, sin(a))
		g.add_part(MeshMerger.cyl(0.05 * s, 0.11 * s, 2.0 * s, 6), bark,
			Vector3(0, 3.0 * s, 0) + dir * 0.6 * s, Vector3(rad_to_deg(-dir.z) * 0.8, 0, rad_to_deg(dir.x) * -0.8) * 0.8)
	# Yaprak kümeleri (farklı tonlarda)
	for i in 9:
		var p := Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(3.6, 5.8), rng.randf_range(-1.8, 1.8)) * s
		var r := rng.randf_range(1.0, 1.6) * s
		var c := leaf_c.lerp(Color(0.32, 0.3, 0.12), rng.randf() * 0.5) * rng.randf_range(0.8, 1.1)
		g.add_part(MeshMerger.sphere(r, 9, 6), Mats.cloth(c), p, Vector3(rng.randf() * 40, rng.randf() * 90, 0), Vector3(1.0, rng.randf_range(0.7, 0.95), 1.0))
	return g.build()


static func _tree_cypress() -> ArrayMesh:
	var g := MeshMerger.new()
	g.add_part(MeshMerger.cyl(0.12, 0.2, 1.4, 7), _bark(), Vector3(0, 0.7, 0))
	var c: Color = Color(0.12, 0.18, 0.1)
	g.add_part(MeshMerger.sphere(1.0, 10, 8), Mats.cloth(c), Vector3(0, 4.2, 0), Vector3.ZERO, Vector3(1.0, 3.6, 1.0))
	g.add_part(MeshMerger.sphere(0.8, 9, 7), Mats.cloth(c * 1.15), Vector3(0.25, 5.5, 0.1), Vector3.ZERO, Vector3(1.0, 3.0, 1.0))
	return g.build()


static func _dead_tree(seed_v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var g := MeshMerger.new()
	var bark := Mats.wood(Color(0.18, 0.15, 0.13))
	g.add_part(MeshMerger.cyl(0.1, 0.26, 4.5, 7), bark, Vector3(0, 2.25, 0), Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)))
	for i in 6:
		var y := rng.randf_range(2.0, 4.2)
		var a := rng.randf() * TAU
		var tilt := rng.randf_range(35, 65)
		var blen := rng.randf_range(1.2, 2.4)
		var bs := Basis(Vector3.UP, -a) * Basis(Vector3(0, 0, 1), deg_to_rad(-tilt))
		var pos := Vector3(0, y, 0) + bs * Vector3(0, blen * 0.5, 0)
		g.add(MeshMerger.cyl(0.025, 0.07, blen, 5), Transform3D(bs, pos), bark)
		# İkincil dal
		var b2 := bs * Basis(Vector3(0, 0, 1), deg_to_rad(rng.randf_range(-40, 40)))
		var p2 := Vector3(0, y, 0) + bs * Vector3(0, blen * 0.8, 0) + b2 * Vector3(0, 0.4, 0)
		g.add(MeshMerger.cyl(0.015, 0.03, 0.8, 4), Transform3D(b2, p2), bark)
	return g.build()


# ---------------------------------------------------------------- Ordugâh
static func _tent(canvas: Color, trim: Color) -> ArrayMesh:
	var g := MeshMerger.new()
	var cm := Mats.cloth(canvas)
	g.add_part(MeshMerger.cyl(2.6, 2.6, 1.4, 14), cm, Vector3(0, 0.7, 0))
	g.add_part(MeshMerger.cyl(0.08, 2.75, 1.9, 14), cm, Vector3(0, 2.35, 0))
	g.add_part(MeshMerger.cyl(2.62, 2.62, 0.25, 14), Mats.cloth(trim), Vector3(0, 1.25, 0))
	g.add_part(MeshMerger.cyl(0.04, 0.04, 1.2, 5), _wood(), Vector3(0, 3.6, 0))
	g.add_part(MeshMerger.box(Vector3(0.02, 0.35, 0.55)), Mats.cloth(trim), Vector3(0, 3.95, 0.28))
	# Kapı aralığı
	g.add_part(MeshMerger.box(Vector3(0.9, 1.3, 0.05)), Mats.plain(Color(0.06, 0.05, 0.04)), Vector3(0, 0.65, -2.6))
	return g.build()


static func _tent_big() -> ArrayMesh:
	var g := MeshMerger.new()
	var cm := Mats.cloth(Color(0.75, 0.7, 0.6))
	var tr := Mats.cloth(Color(0.12, 0.2, 0.35))
	g.add_part(MeshMerger.box(Vector3(7.0, 2.0, 4.2)), cm, Vector3(0, 1.0, 0))
	g.add_part(MeshMerger.cyl(0.05, 2.7, 1.8, 4), cm, Vector3(0, 2.9, 0), Vector3(0, 45, 0), Vector3(1.85, 1, 1.1))
	g.add_part(MeshMerger.box(Vector3(7.05, 0.3, 4.25)), tr, Vector3(0, 1.85, 0))
	for x in [-3.0, 3.0]:
		g.add_part(MeshMerger.cyl(0.04, 0.04, 1.6, 5), _wood(), Vector3(x, 4.2, 0))
		g.add_part(MeshMerger.box(Vector3(0.02, 0.4, 0.7)), Mats.cloth(Color(0.6, 0.08, 0.06)), Vector3(x, 4.7, 0.36))
	return g.build()


static func _cart() -> ArrayMesh:
	var g := MeshMerger.new()
	var w := _wood()
	var dark := Mats.wood(Color(0.2, 0.14, 0.09))
	var iron := Mats.metal(Color(0.2, 0.2, 0.2), 0.6)
	g.add_part(MeshMerger.box(Vector3(1.6, 0.12, 2.8)), w, Vector3(0, 0.75, 0), Vector3(0, 0, 12))
	g.add_part(MeshMerger.box(Vector3(0.08, 0.5, 2.8)), w, Vector3(0.78, 1.0, 0), Vector3(0, 0, 12))
	g.add_part(MeshMerger.box(Vector3(0.08, 0.5, 2.8)), w, Vector3(-0.75, 0.68, 0), Vector3(0, 0, 12))
	g.add_part(MeshMerger.cyl(0.62, 0.62, 0.08, 14), dark, Vector3(0.95, 0.62, 0.6), Vector3(0, 0, 90))
	g.add_part(MeshMerger.torus(0.56, 0.64, 14), iron, Vector3(0.95, 0.62, 0.6), Vector3(0, 0, 90))
	g.add_part(MeshMerger.cyl(0.62, 0.62, 0.08, 14), dark, Vector3(-1.6, 0.05, -0.4), Vector3(0, 0, 5))
	g.add_part(MeshMerger.box(Vector3(0.1, 0.1, 2.2)), w, Vector3(0.2, 0.3, -2.1), Vector3(-12, 10, 0))
	g.add_part(MeshMerger.box(Vector3(0.6, 0.45, 0.6)), Mats.wood(Color(0.38, 0.28, 0.16)), Vector3(0.1, 1.1, 0.5), Vector3(0, 20, 12))
	return g.build()


static func _barrel() -> ArrayMesh:
	var g := MeshMerger.new()
	g.add_part(MeshMerger.cyl(0.32, 0.32, 0.9, 12), Mats.wood(Color(0.36, 0.24, 0.13)), Vector3(0, 0.45, 0))
	g.add_part(MeshMerger.cyl(0.38, 0.38, 0.5, 12), Mats.wood(Color(0.36, 0.24, 0.13)), Vector3(0, 0.45, 0))
	for y in [0.12, 0.78]:
		g.add_part(MeshMerger.cyl(0.36, 0.36, 0.05, 12), Mats.metal(Color(0.2, 0.2, 0.2), 0.6), Vector3(0, y, 0))
	return g.build()


static func _palisade() -> ArrayMesh:
	# Kazıklı engel (atlı engelleyici)
	var g := MeshMerger.new()
	var w := Mats.wood(Color(0.33, 0.24, 0.15))
	g.add_part(MeshMerger.cyl(0.1, 0.1, 4.0, 7), w, Vector3(0, 0.6, 0), Vector3(0, 0, 90))
	for i in 7:
		var x := -1.8 + i * 0.6
		var a := 40.0 if i % 2 == 0 else -40.0
		g.add_part(MeshMerger.cyl(0.0, 0.06, 2.2, 6), w, Vector3(x, 0.6, 0), Vector3(a, 0, 0))
	return g.build()


static func _cannon() -> ArrayMesh:
	var g := MeshMerger.new()
	var bronze := Mats.metal(Color(0.55, 0.38, 0.2), 0.42)
	var w := Mats.wood(Color(0.28, 0.18, 0.1))
	var iron := Mats.metal(Color(0.18, 0.18, 0.18), 0.6)
	g.add_part(MeshMerger.cyl(0.16, 0.24, 2.6, 14), bronze, Vector3(0, 1.05, -0.4), Vector3(-82, 0, 0))
	g.add_part(MeshMerger.cyl(0.2, 0.2, 0.12, 14), bronze, Vector3(0, 1.09, -1.65), Vector3(-82, 0, 0))
	g.add_part(MeshMerger.sphere(0.17, 10, 6), bronze, Vector3(0, 0.95, 0.95))
	g.add_part(MeshMerger.box(Vector3(0.6, 0.35, 2.0)), w, Vector3(0, 0.7, 0.4), Vector3(-10, 0, 0))
	g.add_part(MeshMerger.box(Vector3(0.25, 0.15, 1.6)), w, Vector3(0, 0.25, 1.6), Vector3(18, 0, 0))
	for x in [-0.48, 0.48]:
		g.add_part(MeshMerger.cyl(0.65, 0.65, 0.1, 16), w, Vector3(x, 0.65, 0.1), Vector3(0, 0, 90))
		g.add_part(MeshMerger.torus(0.58, 0.66, 16), iron, Vector3(x, 0.65, 0.1), Vector3(0, 0, 90))
	g.add_part(MeshMerger.cyl(0.05, 0.05, 1.1, 6), iron, Vector3(0, 0.65, 0.1), Vector3(0, 0, 90))
	# Gülleler
	for p in [Vector3(0.9, 0.1, 0.8), Vector3(1.1, 0.1, 0.95), Vector3(1.0, 0.27, 0.87)]:
		g.add_part(MeshMerger.sphere(0.12, 8, 5), iron, p)
	return g.build()


static func _rock(seed_v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var g := MeshMerger.new()
	for i in 3:
		var c := Color(0.36, 0.34, 0.31) * rng.randf_range(0.8, 1.1)
		g.add_part(MeshMerger.sphere(rng.randf_range(0.5, 0.9), 7, 5), Mats.plain(c, 0.95),
			Vector3(rng.randf_range(-0.5, 0.5), 0.1, rng.randf_range(-0.5, 0.5)),
			Vector3(rng.randf() * 60, rng.randf() * 180, rng.randf() * 60),
			Vector3(rng.randf_range(1.0, 1.6), rng.randf_range(0.5, 0.8), rng.randf_range(0.9, 1.3)))
	return g.build()


static func _banner(c: Color) -> ArrayMesh:
	var g := MeshMerger.new()
	g.add_part(MeshMerger.cyl(0.035, 0.045, 5.0, 6), _wood(), Vector3(0, 2.5, 0), Vector3(0, 0, -6))
	g.add_part(MeshMerger.box(Vector3(0.03, 1.4, 2.0)), Mats.cloth(c), Vector3(-0.35, 4.1, 1.0), Vector3(4, 0, -6))
	g.add_part(MeshMerger.box(Vector3(0.035, 0.12, 2.0)), Mats.cloth(Color(0.85, 0.75, 0.4)), Vector3(-0.35, 3.45, 1.0), Vector3(4, 0, -6))
	g.add_part(MeshMerger.cyl(0.0, 0.07, 0.3, 6), Mats.metal(Color(0.75, 0.6, 0.3)), Vector3(-0.28, 5.1, 0))
	return g.build()


static func _logs() -> ArrayMesh:
	var g := MeshMerger.new()
	var w := Mats.wood(Color(0.18, 0.12, 0.08))
	for i in 5:
		var a := i * 72.0
		g.add_part(MeshMerger.cyl(0.08, 0.1, 1.2, 6), w, Vector3(0, 0.2, 0), Vector3(70, a, 0))
	g.add_part(MeshMerger.sphere(0.5, 8, 4, true), Mats.plain(Color(0.08, 0.07, 0.06)), Vector3(0, 0, 0), Vector3.ZERO, Vector3(1, 0.2, 1))
	return g.build()


static func _crates() -> ArrayMesh:
	var g := MeshMerger.new()
	var w := Mats.wood(Color(0.4, 0.3, 0.18))
	g.add_part(MeshMerger.box(Vector3(0.9, 0.7, 0.7)), w, Vector3(0, 0.35, 0))
	g.add_part(MeshMerger.box(Vector3(0.8, 0.6, 0.6)), w, Vector3(0.9, 0.3, 0.2), Vector3(0, 25, 0))
	g.add_part(MeshMerger.box(Vector3(0.7, 0.55, 0.55)), w, Vector3(0.3, 0.98, 0.1), Vector3(0, -15, 0))
	g.add_part(MeshMerger.cyl(0.28, 0.32, 0.4, 10), Mats.cloth(Color(0.6, 0.52, 0.38)), Vector3(-0.8, 0.2, 0.2), Vector3(0, 0, 85))
	return g.build()


# ---------------------------------------------------------------- Yeni haritaların nesneleri
static func _pine(seed_v: int, s: float, snow: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var g := MeshMerger.new()
	g.add_part(MeshMerger.cyl(0.1 * s, 0.24 * s, 3.0 * s, 8), _bark(), Vector3(0, 1.5 * s, 0))
	var c: Color = palette.tree.lerp(Color(0.1, 0.18, 0.12), 0.5)
	for i in 5:
		var y := (1.6 + i * 1.05) * s
		var r := (1.9 - i * 0.33) * s
		g.add_part(MeshMerger.cyl(0.05, r, 1.5 * s, 9), Mats.cloth(c * rng.randf_range(0.85, 1.1)), Vector3(0, y, 0), Vector3(0, rng.randf() * 60, 0))
		if snow:
			g.add_part(MeshMerger.cyl(0.05, r * 0.82, 0.5 * s, 9), Mats.cloth(Color(0.9, 0.92, 0.95)), Vector3(0, y + 0.5 * s, 0))
	return g.build()


static func _poplar() -> ArrayMesh:
	var g := MeshMerger.new()
	g.add_part(MeshMerger.cyl(0.1, 0.18, 2.0, 7), _bark(), Vector3(0, 1.0, 0))
	var c: Color = palette.tree.lerp(Color(0.3, 0.4, 0.15), 0.3)
	g.add_part(MeshMerger.sphere(1.0, 10, 8), Mats.cloth(c), Vector3(0, 5.0, 0), Vector3.ZERO, Vector3(1.1, 4.0, 1.1))
	return g.build()


static func _bush(seed_v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var g := MeshMerger.new()
	var c: Color = palette.tree.lerp(Color(0.45, 0.42, 0.25), 0.4)
	for i in 5:
		g.add_part(MeshMerger.sphere(rng.randf_range(0.35, 0.6), 7, 5), Mats.cloth(c * rng.randf_range(0.8, 1.1)),
			Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.2, 0.5), rng.randf_range(-0.6, 0.6)), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
	return g.build()


## Balbal: bozkırdaki eski Türk taş heykeli.
static func _balbal() -> ArrayMesh:
	var g := MeshMerger.new()
	var st := Mats.plain(Color(0.5, 0.48, 0.44), 1.0)
	g.add_part(MeshMerger.box(Vector3(0.5, 1.4, 0.35)), st, Vector3(0, 0.7, 0))
	g.add_part(MeshMerger.sphere(0.26, 8, 6), st, Vector3(0, 1.55, 0), Vector3.ZERO, Vector3(0.9, 1.1, 0.8))
	g.add_part(MeshMerger.box(Vector3(0.3, 0.05, 0.05)), Mats.plain(Color(0.35, 0.33, 0.3)), Vector3(0, 1.0, -0.18))
	for p in [Vector3(1.2, 0.15, 0.4), Vector3(-1.0, 0.12, -0.6), Vector3(0.4, 0.1, 1.1)]:
		g.add_part(MeshMerger.sphere(0.3, 6, 4), st, p, Vector3(20, 40, 0), Vector3(1.2, 0.6, 1.0))
	return g.build()


static func _rock_big(seed_v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var g := MeshMerger.new()
	var base: Color = palette.tree.lerp(Color(0.48, 0.42, 0.36), 0.85)
	for i in 4:
		g.add_part(MeshMerger.sphere(rng.randf_range(1.0, 1.8), 7, 5), Mats.plain(base * rng.randf_range(0.8, 1.1), 0.95),
			Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.2, 1.4), rng.randf_range(-1.2, 1.2)),
			Vector3(rng.randf() * 50, rng.randf() * 180, rng.randf() * 50),
			Vector3(rng.randf_range(1.0, 1.5), rng.randf_range(0.7, 1.3), rng.randf_range(0.9, 1.3)))
	return g.build()


static func _palm(seed_v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var g := MeshMerger.new()
	var bark := Mats.wood(Color(0.4, 0.3, 0.2))
	var p := Vector3.ZERO
	var lean := Vector3(0.12, 1.0, 0.0).normalized()
	for i in 8:
		var q := p + lean * 0.7
		g.add_part(MeshMerger.cyl(0.16 - i * 0.008, 0.19 - i * 0.008, 0.72, 8), bark, (p + q) * 0.5, Vector3(0, 0, -7.0 - i * 0.6))
		p = q
	var leaf := Mats.cloth(Color(0.25, 0.38, 0.14))
	for i in 9:
		var a := i * TAU / 9.0 + rng.randf() * 0.3
		var dir := Vector3(cos(a), -0.25, sin(a))
		g.add_part(MeshMerger.box(Vector3(0.45, 0.03, 2.4)), leaf, p + dir * 1.1, Vector3(rad_to_deg(0.35), -rad_to_deg(a) + 90, 0))
	return g.build()


static func _haystack() -> ArrayMesh:
	var g := MeshMerger.new()
	var hay := Mats.cloth(Color(0.72, 0.6, 0.3))
	g.add_part(MeshMerger.cyl(0.5, 1.3, 1.8, 12), hay, Vector3(0, 0.9, 0))
	g.add_part(MeshMerger.sphere(0.55, 10, 6, true), hay, Vector3(0, 1.75, 0))
	return g.build()


## Yurt (otağ): bozkır Türklerinin keçe çadırı.
static func _yurt() -> ArrayMesh:
	var g := MeshMerger.new()
	var felt := Mats.cloth(Color(0.82, 0.78, 0.68))
	var trim := Mats.cloth(Color(0.55, 0.12, 0.08))
	g.add_part(MeshMerger.cyl(3.0, 3.0, 1.8, 18), felt, Vector3(0, 0.9, 0))
	g.add_part(MeshMerger.cyl(0.5, 3.1, 1.3, 18), felt, Vector3(0, 2.45, 0))
	g.add_part(MeshMerger.cyl(3.02, 3.02, 0.22, 18), trim, Vector3(0, 1.55, 0))
	g.add_part(MeshMerger.cyl(0.5, 0.5, 0.15, 12), Mats.wood(Color(0.35, 0.22, 0.12)), Vector3(0, 3.15, 0))
	g.add_part(MeshMerger.box(Vector3(1.0, 1.4, 0.08)), Mats.wood(Color(0.5, 0.2, 0.1)), Vector3(0, 0.7, -3.0))
	return g.build()


## Avrupa ordugâh çadırı (çatılı, iki direkli).
static func _tent_ridge() -> ArrayMesh:
	var g := MeshMerger.new()
	var cm := Mats.cloth(Color(0.85, 0.82, 0.74))
	for sx in [1.0, -1.0]:
		g.add_part(MeshMerger.box(Vector3(0.04, 2.9, 4.2)), cm, Vector3(sx * 1.0, 1.15, 0), Vector3(0, 0, sx * 35.0))
	g.add_part(MeshMerger.cyl(0.0, 1.7, 2.35, 3), cm, Vector3(0, 1.17, 2.1), Vector3(90, 0, 0), Vector3(1.0, 0.04, 1.0))
	g.add_part(MeshMerger.box(Vector3(0.7, 1.6, 0.04)), Mats.plain(Color(0.08, 0.07, 0.06)), Vector3(0, 0.8, -2.08))
	for z in [-2.15, 2.15]:
		g.add_part(MeshMerger.cyl(0.04, 0.04, 2.8, 5), _wood(), Vector3(0, 1.4, z))
	g.add_part(MeshMerger.box(Vector3(0.02, 0.35, 0.5)), Mats.cloth(palette.banner), Vector3(0, 2.95, -2.15))
	return g.build()
