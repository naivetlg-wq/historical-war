class_name WeaponModelBuilder
extends RefCounted
## Ekranda görünen (birinci şahıs) silah + eller modelini oluşturur.
## Namlu her zaman -Z yönüne bakar. "muzzle" noktası namlu ağzıdır.
##
## İleride gerçek .glb silah modeli gelince build() yerine o model yüklenir;
## Weapon scripti sadece "muzzle" noktasını ve kök düğümü kullanır.

static var _flash_tex: ImageTexture
## Rütbeye göre kol rengi (GameState'ten ayarlanır)
static var sleeve_color := Color(0.5, 0.11, 0.08)
static var cuff_color := Color(0.35, 0.33, 0.32)


## Dönüş: {"root": Node3D, "muzzle": Marker3D, "match_glow": Node3D/null}
static func build(model: String, variant: int = 0) -> Dictionary:
	var r := GameState.current_rank()
	sleeve_color = r.get("sleeve", sleeve_color)
	cuff_color = r.get("cuff", cuff_color)
	var real := _build_real(model, variant)
	if not real.is_empty():
		return real
	match model:
		"pistol":
			return _build_pistol(variant)
		"sword", "pala":
			return _build_sword(model == "pala")
		"kargi", "teber", "gurz", "sesper":
			return _build_pole(model)
		"bow":
			return _build_bow_anim(false)
		"longbow":
			return _build_bow_anim(true)
		"longsword", "greatsword", "gladius":
			return _build_straight_sword(model)
		"axe":
			return _build_axe()
		"crossbow":
			return _build_crossbow()
		"javelin", "throwaxe":
			return _build_thrown(model)
	var d := _build_musket(variant)
	_add_ramrod(d)
	return d


## Detaylı (Blender'da üretilmiş) birinci şahıs modelleri: gerçek eller + kaftan kolu + PBR silah.
## [dosya, prosedürel modelle aynı namlu ucu konumu]
const REAL_VIEWMODELS := {
	"sword": ["sword", Vector3.ZERO], "pala": ["pala", Vector3.ZERO],
	"musket0": ["musket0", Vector3(0, 0.03, -0.94)], "musket1": ["musket1", Vector3(0, 0.03, -0.94)],
	"musket2": ["musket2", Vector3(0, 0.03, -0.94)], "pistol": ["pistol", Vector3(0, 0.028, -0.34)],
	"gaul_sword": ["gaul_sword", Vector3.ZERO], "knight_sword": ["knight_sword", Vector3.ZERO],
	"musket_fr": ["musket_fr", Vector3(0, 0.03, -0.94)],
	"crossbow": ["crossbow", Vector3.ZERO],
}
static var _sleeve_mats := {}
static var _vm_cache := {}


static func _build_real(model: String, variant: int) -> Dictionary:
	if not bool(GameState.settings.get("real_viewmodels", true)):
		return {}
	var key := model
	if model == "musket":
		key = "musket%d" % clampi(variant, 0, 2)
	# Millete göre geleneksel silah: Galya uzun kılıcı, şövalye kılıcı, süngülü Charleville
	var era := GameState.selected_era
	if model == "longsword":
		key = "gaul_sword" if era == "fr_ancient" else "knight_sword"
	elif model == "musket" and EraDatabase.civ_of(era) == "french" and variant == 1:
		key = "musket_fr"
	if not REAL_VIEWMODELS.has(key):
		return {}
	var path := "res://assets/models/viewmodels/%s.gltf" % REAL_VIEWMODELS[key][0]
	if not _vm_cache.has(path):
		_vm_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var ps: PackedScene = _vm_cache[path]
	if ps == null:
		return {}
	var root := Node3D.new()
	root.name = "Real_" + key
	var inst: Node3D = ps.instantiate()
	root.add_child(inst)
	var mz_src := inst.find_child("Muzzle", true, false) as Node3D
	var tip: Vector3 = mz_src.position if mz_src else Vector3(0, 0.03, -1.0)
	# Prosedürel modelle aynı ekran yerleşimi: namlu ucunu eski konumuna kaydır
	var want: Vector3 = REAL_VIEWMODELS[key][1]
	if want != Vector3.ZERO:
		inst.position = Vector3(0, 0, want.z - tip.z)
		tip.z = want.z
	for g in inst.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_recolor_sleeves(inst)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = tip
	root.add_child(muzzle)
	var glow: Node3D = null
	if model == "musket" and variant == 0:
		# fitilin yanan ucu
		var gm := MeshInstance3D.new()
		gm.mesh = MeshMerger.sphere(0.006, 6, 4)
		gm.material_override = Mats.emissive(Color(1.0, 0.45, 0.12), 4.0)
		gm.position = Vector3(0.03, 0.055, -0.055 + inst.position.z)
		root.add_child(gm)
		glow = gm
	return {"root": root, "muzzle": muzzle, "match_glow": glow}


## Kol yeni ve manşet: birliğin kıyafet rengine boyanır (yeniçeri kırmızı, Fransız mavi vb.)
static func _recolor_sleeves(inst: Node) -> void:
	var key := "%s|%s" % [sleeve_color, cuff_color]
	if not _sleeve_mats.has(key):
		var tex: Texture2D = load("res://assets/models/soldiers/tex/sleeve_gray_albedo.jpg") if ResourceLoader.exists("res://assets/models/soldiers/tex/sleeve_gray_albedo.jpg") else null
		var nrm: Texture2D = load("res://assets/models/soldiers/tex/kaftan_body_normal.jpg") if ResourceLoader.exists("res://assets/models/soldiers/tex/kaftan_body_normal.jpg") else null
		var sl := StandardMaterial3D.new()
		sl.albedo_color = sleeve_color
		sl.albedo_texture = tex
		if nrm:
			sl.normal_enabled = true
			sl.normal_texture = nrm
		sl.roughness = 0.85
		var cf := sl.duplicate() as StandardMaterial3D
		cf.albedo_color = cuff_color
		_sleeve_mats[key] = {"kaftan_body": sl, "kaftan": cf}
	var mats: Dictionary = _sleeve_mats[key]
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			if src and mats.has(src.resource_name):
				m.set_surface_override_material(i, mats[src.resource_name])


static func _mats() -> Dictionary:
	return {
		"wood": Mats.wood(Color(0.32, 0.17, 0.08)),
		"wood_light": Mats.wood(Color(0.5, 0.33, 0.18)),
		"barrel": Mats.metal(Color(0.22, 0.22, 0.24), 0.3),
		"steel": Mats.metal(Color(0.55, 0.55, 0.58), 0.3),
		"brass": Mats.metal(Color(0.78, 0.6, 0.32), 0.33),
		"silver": Mats.metal(Color(0.8, 0.8, 0.82), 0.25),
		"skin": Mats.skin(Color(0.8, 0.6, 0.47)),
		"sleeve": Mats.cloth(sleeve_color),
		"cuff": Mats.cloth(cuff_color),
		"glow": Mats.emissive(Color(1.0, 0.45, 0.12), 4.0),
		"cord": Mats.plain(Color(0.35, 0.3, 0.2)),
	}


## İki nokta arasına kol/parmak gibi silindirik parça yerleştirir.
static func _seg(g: MeshMerger, mesh: Mesh, mat: Material, from: Vector3, to: Vector3, thick: Vector2 = Vector2.ONE) -> void:
	var y := (to - from).normalized()
	var ref := Vector3.FORWARD if abs(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	var b := Basis(x * thick.x, y, z * thick.y)
	g.add(mesh, Transform3D(b, (from + to) * 0.5), mat)


static func _build_musket(variant: int = 0) -> Dictionary:
	var m := _mats()
	if variant == 1:
		m.wood = Mats.wood(Color(0.42, 0.25, 0.12))
		m.barrel = Mats.metal(Color(0.4, 0.4, 0.42), 0.3)
	elif variant == 2:
		m.wood = Mats.wood(Color(0.2, 0.11, 0.06))
		m.brass = Mats.metal(Color(0.82, 0.82, 0.85), 0.22)
	var g := MeshMerger.new()
	# Kundak: yuvarlatılmış ön kundak + daralan bilek + dipçik
	g.add_part(MeshMerger.cyl(0.026, 0.03, 0.74, 10), m.wood, Vector3(0, 0.0, -0.21), Vector3(-90, 0, 0), Vector3(0.82, 1.0, 1.25))
	g.add_part(MeshMerger.cyl(0.022, 0.026, 0.2, 10), m.wood, Vector3(0, -0.012, 0.12), Vector3(-82, 0, 0), Vector3(0.85, 1.0, 1.35))
	g.add_part(MeshMerger.cyl(0.03, 0.05, 0.34, 6), m.wood, Vector3(0, -0.045, 0.34), Vector3(-80, 0, 0), Vector3(0.75, 1.0, 1.55))
	g.add_part(MeshMerger.cyl(0.052, 0.052, 0.016, 6), m.brass, Vector3(0, -0.071, 0.51), Vector3(-80, 0, 0), Vector3(0.77, 1.0, 1.57))
	# Namlu
	g.add_part(MeshMerger.cyl(0.0115, 0.0155, 1.02, 14), m.barrel, Vector3(0, 0.03, -0.42), Vector3(-90, 0, 0))
	g.add_part(MeshMerger.cyl(0.0165, 0.0165, 0.03, 14), m.brass, Vector3(0, 0.03, -0.915), Vector3(-90, 0, 0))
	g.add_part(MeshMerger.cyl(0.0185, 0.0185, 0.07, 14), m.brass, Vector3(0, 0.03, 0.05), Vector3(-90, 0, 0))
	g.add_part(MeshMerger.box(Vector3(0.005, 0.011, 0.012)), m.brass, Vector3(0, 0.046, -0.89))
	g.add_part(MeshMerger.box(Vector3(0.012, 0.014, 0.01)), m.steel, Vector3(0, 0.048, 0.07))
	# İnce pirinç bilezikler (namlu + kundağı saran)
	for z in [-0.2, -0.4, -0.58]:
		g.add_part(MeshMerger.cyl(0.033, 0.033, 0.014, 14), m.brass, Vector3(0, 0.012, z), Vector3(-90, 0, 0), Vector3(0.85, 1.0, 1.45))
	# Harbi (şiş)
	g.add_part(MeshMerger.cyl(0.0045, 0.0045, 0.7, 6), m.wood_light, Vector3(0, -0.03, -0.46), Vector3(-90, 0, 0))
	# Fitilli mekanizma
	g.add_part(MeshMerger.box(Vector3(0.005, 0.03, 0.11)), m.steel, Vector3(0.024, 0.008, 0.02))
	g.add_part(MeshMerger.box(Vector3(0.007, 0.065, 0.011)), m.brass, Vector3(0.03, 0.036, 0.055), Vector3(-35, 0, 0))
	g.add_part(MeshMerger.box(Vector3(0.016, 0.008, 0.026)), m.brass, Vector3(0.019, 0.036, 0.0))
	g.add_part(MeshMerger.cyl(0.0028, 0.0028, 0.22, 5), m.cord, Vector3(0.034, 0.02, 0.16), Vector3(-75, 0, 0))
	# Gümüş kakmalar
	for z in [-0.1, -0.3, -0.5]:
		for sx in [1.0, -1.0]:
			g.add_part(MeshMerger.cyl(0.007, 0.007, 0.004, 8), m.silver, Vector3(0.0215 * sx, -0.004, z), Vector3(0, 0, 90))
	for z in [0.27, 0.37]:
		for sx in [1.0, -1.0]:
			g.add_part(MeshMerger.cyl(0.01, 0.01, 0.004, 8), m.silver, Vector3(0.0235 * sx, -0.05, z), Vector3(0, 0, 90))
	g.add_part(MeshMerger.box(Vector3(0.006, 0.035, 0.012)), m.steel, Vector3(0, -0.04, 0.07), Vector3(15, 0, 0))

	# ---- Sağ el: bileği kavrar
	g.add_part(MeshMerger.sphere(0.04, 10, 6), m.skin, Vector3(0.03, -0.035, 0.14), Vector3(10, 0, 0), Vector3(0.6, 1.05, 1.25))
	for i in 4:
		var fz := 0.105 + i * 0.022
		_seg(g, MeshMerger.capsule(0.0105, 0.05, 6), m.skin, Vector3(0.03, -0.058, fz), Vector3(-0.016, -0.05, fz - 0.004))
		_seg(g, MeshMerger.capsule(0.0095, 0.035, 6), m.skin, Vector3(-0.016, -0.05, fz - 0.004), Vector3(-0.026, -0.025, fz - 0.006))
	_seg(g, MeshMerger.capsule(0.011, 0.06, 6), m.skin, Vector3(0.025, -0.005, 0.15), Vector3(-0.012, 0.012, 0.105))
	_seg(g, MeshMerger.cyl(0.042, 0.04, 0.07, 12), m.cuff, Vector3(0.045, -0.05, 0.19), Vector3(0.075, -0.1, 0.25))
	_seg(g, MeshMerger.cyl(0.044, 0.044, 0.012, 12), m.brass, Vector3(0.071, -0.093, 0.242), Vector3(0.074, -0.099, 0.25))
	_seg(g, MeshMerger.capsule(0.052, 0.8, 10), m.sleeve, Vector3(0.07, -0.09, 0.24), Vector3(0.2, -0.5, 0.62))

	# ---- Sol el: ön kundağı alttan destekler
	g.add_part(MeshMerger.sphere(0.042, 10, 6), m.skin, Vector3(0.004, -0.045, -0.4), Vector3.ZERO, Vector3(1.0, 0.55, 1.3))
	for i in 4:
		var fz2 := -0.44 + i * 0.024
		_seg(g, MeshMerger.capsule(0.0105, 0.045, 6), m.skin, Vector3(-0.028, -0.045, fz2), Vector3(-0.031, -0.008, fz2 + 0.002))
	_seg(g, MeshMerger.capsule(0.012, 0.06, 6), m.skin, Vector3(0.03, -0.045, -0.37), Vector3(0.031, -0.004, -0.41))
	_seg(g, MeshMerger.cyl(0.04, 0.038, 0.07, 12), m.cuff, Vector3(0.0, -0.07, -0.37), Vector3(-0.04, -0.11, -0.34))
	_seg(g, MeshMerger.capsule(0.05, 1.0, 10), m.sleeve, Vector3(-0.015, -0.1, -0.35), Vector3(-0.42, -0.5, 0.02))

	var root := Node3D.new()
	root.name = "Musket"
	var mi := MeshInstance3D.new()
	mi.mesh = g.build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var glow := MeshInstance3D.new()
	glow.mesh = MeshMerger.sphere(0.0055, 6, 4)
	glow.material_override = m.glow
	glow.position = Vector3(0.033, 0.07, 0.035)
	root.add_child(glow)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0.03, -0.94)
	root.add_child(muzzle)
	return {"root": root, "muzzle": muzzle, "match_glow": glow}


static func _build_pistol(variant: int = 0) -> Dictionary:
	var m := _mats()
	if variant == 2:
		m.brass = Mats.metal(Color(0.85, 0.85, 0.88), 0.2)
		m.wood = Mats.wood(Color(0.18, 0.1, 0.05))
	var g := MeshMerger.new()
	if variant == 1:
		g.add_part(MeshMerger.cyl(0.011, 0.014, 0.34, 12), m.barrel, Vector3(0, 0.052, -0.16), Vector3(-90, 0, 0))
	g.add_part(MeshMerger.cyl(0.011, 0.014, 0.34, 12), m.barrel, Vector3(0, 0.028, -0.16), Vector3(-90, 0, 0))
	g.add_part(MeshMerger.cyl(0.017, 0.017, 0.03, 12), m.brass, Vector3(0, 0.028, -0.32), Vector3(-90, 0, 0))
	g.add_part(MeshMerger.box(Vector3(0.036, 0.045, 0.26)), m.wood, Vector3(0, 0.0, -0.1))
	g.add_part(MeshMerger.box(Vector3(0.036, 0.13, 0.06)), m.wood, Vector3(0, -0.07, 0.06), Vector3(28, 0, 0))
	g.add_part(MeshMerger.sphere(0.035, 10, 6), m.brass, Vector3(0, -0.13, 0.1))
	g.add_part(MeshMerger.box(Vector3(0.006, 0.03, 0.08)), m.steel, Vector3(0.02, 0.012, 0.0))
	g.add_part(MeshMerger.box(Vector3(0.007, 0.05, 0.012)), m.steel, Vector3(0.024, 0.04, 0.03), Vector3(-30, 0, 0))
	for z in [-0.05, -0.15]:
		g.add_part(MeshMerger.box(Vector3(0.042, 0.055, 0.016)), m.silver, Vector3(0, 0.005, z))
	g.add_part(MeshMerger.box(Vector3(0.008, 0.035, 0.012)), m.steel, Vector3(0, -0.04, 0.0), Vector3(15, 0, 0))
	# Sağ el
	g.add_part(MeshMerger.box(Vector3(0.056, 0.09, 0.08)), m.skin, Vector3(0.008, -0.07, 0.07), Vector3(28, 0, 0))
	g.add_part(MeshMerger.box(Vector3(0.06, 0.028, 0.055)), m.skin, Vector3(-0.012, -0.04, 0.03), Vector3(28, 0, 0))
	g.add_part(MeshMerger.cyl(0.046, 0.042, 0.06, 10), m.cuff, Vector3(0.02, -0.13, 0.16), Vector3(-50, 0, -8))
	g.add_part(MeshMerger.capsule(0.05, 0.42, 10), m.sleeve, Vector3(0.05, -0.24, 0.3), Vector3(-50, 0, -8))

	var root := Node3D.new()
	root.name = "Pistol"
	var mi := MeshInstance3D.new()
	mi.mesh = g.build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0.028, -0.34)
	root.add_child(muzzle)
	return {"root": root, "muzzle": muzzle, "match_glow": null}


## Yatağan: hafif öne kıvrık tek ağızlı kılıç, kemik kabza ve "kulaklı" kabza başı.
## Bıçak +Y yönünde uzanır; Weapon scripti tutuş açısını verir.
static func _build_sword(pala: bool = false) -> Dictionary:
	var m := _mats()
	var wmul := 1.6 if pala else 1.0
	var curve := 4.0 if pala else 2.2
	var bone := Mats.leather(Color(0.86, 0.8, 0.66))
	var blade := Mats.metal(Color(0.72, 0.73, 0.76), 0.22)
	var g := MeshMerger.new()
	# Kabza (kemik) + kulaklar
	g.add_part(MeshMerger.cyl(0.017, 0.015, 0.13, 10), bone, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.3))
	g.add_part(MeshMerger.sphere(0.024, 8, 5), bone, Vector3(0.016, -0.09, 0), Vector3(0, 0, 30), Vector3(0.7, 1.2, 0.8))
	g.add_part(MeshMerger.sphere(0.024, 8, 5), bone, Vector3(-0.016, -0.09, 0), Vector3(0, 0, -30), Vector3(0.7, 1.2, 0.8))
	# Pirinç bilezik / balçak
	g.add_part(MeshMerger.cyl(0.022, 0.022, 0.025, 10), m.brass, Vector3(0, 0.055, 0), Vector3.ZERO, Vector3(1.2, 1.0, 1.4))
	g.add_part(MeshMerger.box(Vector3(0.03, 0.01, 0.05)), m.brass, Vector3(0, 0.07, 0))
	# Bıçak: ileri doğru hafif kıvrım için segmentler
	var y := 0.075
	var x := 0.0
	var ang := 0.0
	for i in 7:
		var seg_len := 0.085
		var w := (0.034 - i * 0.002) * wmul
		ang += curve
		var dir := Vector3(sin(deg_to_rad(ang)), cos(deg_to_rad(ang)), 0)
		var c := Vector3(x, y, 0) + dir * seg_len * 0.5
		g.add_part(MeshMerger.box(Vector3(w, seg_len + 0.004, 0.005)), blade, c, Vector3(0, 0, -ang))
		g.add_part(MeshMerger.box(Vector3(0.006, seg_len + 0.004, 0.008)), m.barrel, c + Vector3(-w * 0.5, 0, 0).rotated(Vector3.BACK, deg_to_rad(-ang)), Vector3(0, 0, -ang))
		x += dir.x * seg_len
		y += dir.y * seg_len
	g.add_part(MeshMerger.cyl(0.0, 0.016, 0.06, 4), blade, Vector3(x + 0.004, y + 0.02, 0), Vector3(0, 0, -ang), Vector3(1.0, 1.0, 0.25))
	# Sağ el kabzayı kavrar
	g.add_part(MeshMerger.sphere(0.042, 10, 6), m.skin, Vector3(0.026, -0.015, 0.0), Vector3.ZERO, Vector3(0.7, 1.15, 1.0))
	for i in 4:
		var fy := 0.035 - i * 0.022
		_seg(g, MeshMerger.capsule(0.011, 0.05, 6), m.skin, Vector3(0.03, fy, -0.016), Vector3(-0.02, fy, -0.022))
	_seg(g, MeshMerger.capsule(0.011, 0.06, 6), m.skin, Vector3(0.03, 0.02, 0.02), Vector3(-0.01, 0.04, 0.012))
	_seg(g, MeshMerger.cyl(0.042, 0.04, 0.07, 12), m.cuff, Vector3(0.035, -0.06, 0.02), Vector3(0.05, -0.12, 0.05))
	_seg(g, MeshMerger.capsule(0.05, 0.8, 10), m.sleeve, Vector3(0.045, -0.1, 0.04), Vector3(0.16, -0.5, 0.35))
	var root := Node3D.new()
	root.name = "Sword"
	var mi := MeshInstance3D.new()
	mi.mesh = g.build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var tip := Marker3D.new()
	tip.name = "Muzzle"
	tip.position = Vector3(x, y, 0)
	root.add_child(tip)
	return {"root": root, "muzzle": tip, "match_glow": null}


## Uzun saplı / topuzlu yakın dövüş silahları: kargı, teber, gürz, şeşper.
static func _build_pole(kind: String) -> Dictionary:
	var m := _mats()
	var wood := Mats.wood(Color(0.33, 0.2, 0.1))
	var iron := Mats.metal(Color(0.45, 0.45, 0.48), 0.32)
	var g := MeshMerger.new()
	var tip_y := 0.0
	match kind:
		"kargi":
			g.add_part(MeshMerger.cyl(0.016, 0.018, 2.0, 8), wood, Vector3(0, 0.55, 0))
			g.add_part(MeshMerger.cyl(0.0, 0.03, 0.32, 4), iron, Vector3(0, 1.7, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.35))
			g.add_part(MeshMerger.cyl(0.022, 0.022, 0.06, 8), m.brass, Vector3(0, 1.52, 0))
			g.add_part(MeshMerger.box(Vector3(0.01, 0.12, 0.03)), Mats.cloth(Color(0.6, 0.08, 0.06)), Vector3(0.02, 1.45, 0))
			tip_y = 1.86
		"teber":
			g.add_part(MeshMerger.cyl(0.016, 0.018, 0.95, 8), wood, Vector3(0, 0.3, 0))
			g.add_part(MeshMerger.cyl(0.13, 0.13, 0.008, 16), iron, Vector3(0.08, 0.72, 0), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.3))
			g.add_part(MeshMerger.box(Vector3(0.06, 0.05, 0.012)), iron, Vector3(-0.03, 0.72, 0))
			g.add_part(MeshMerger.cyl(0.0, 0.015, 0.12, 6), iron, Vector3(0, 0.83, 0))
			tip_y = 0.85
		"gurz":
			g.add_part(MeshMerger.cyl(0.015, 0.017, 0.55, 8), wood, Vector3(0, 0.12, 0))
			g.add_part(MeshMerger.sphere(0.065, 12, 8), iron, Vector3(0, 0.43, 0))
			for i in 8:
				var a := i * TAU / 8.0
				var c0 := Vector3(0, 0.43, 0)
				var dv := Vector3(cos(a), 0.25 * (1 if i % 2 == 0 else -1), sin(a)).normalized()
				_seg(g, MeshMerger.cyl(0.0, 0.016, 0.05, 5), iron, c0 + dv * 0.05, c0 + dv * 0.1)
			tip_y = 0.5
		"sesper":
			g.add_part(MeshMerger.cyl(0.015, 0.017, 0.6, 8), iron, Vector3(0, 0.15, 0))
			for i in 6:
				var a2 := i * TAU / 6.0
				g.add_part(MeshMerger.box(Vector3(0.008, 0.14, 0.05)), iron, Vector3(cos(a2) * 0.035, 0.47, sin(a2) * 0.035), Vector3(0, -rad_to_deg(a2), 0))
			g.add_part(MeshMerger.sphere(0.02, 8, 5), m.brass, Vector3(0, 0.56, 0))
			tip_y = 0.56
	g.add_part(MeshMerger.sphere(0.042, 10, 6), m.skin, Vector3(0.026, -0.015, 0.0), Vector3.ZERO, Vector3(0.7, 1.15, 1.0))
	for i in 4:
		var fy := 0.035 - i * 0.022
		_seg(g, MeshMerger.capsule(0.011, 0.05, 6), m.skin, Vector3(0.03, fy, -0.016), Vector3(-0.02, fy, -0.022))
	_seg(g, MeshMerger.cyl(0.042, 0.04, 0.07, 12), m.cuff, Vector3(0.035, -0.06, 0.02), Vector3(0.05, -0.12, 0.05))
	_seg(g, MeshMerger.capsule(0.05, 0.8, 10), m.sleeve, Vector3(0.045, -0.1, 0.04), Vector3(0.16, -0.5, 0.35))
	var root := Node3D.new()
	root.name = kind
	var mi := MeshInstance3D.new()
	mi.mesh = g.build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var tip := Marker3D.new()
	tip.name = "Muzzle"
	tip.position = Vector3(0, tip_y, 0)
	root.add_child(tip)
	return {"root": root, "muzzle": tip, "match_glow": null}


## Türk yayı: kısa, çift kıvrımlı (reflex) kemikli yay; sol elde dikey tutulur,
## ok kirişe takılı. Kök noktası sol elin kavradığı tutamaktır.
static func _build_bow() -> Dictionary:
	var m := _mats()
	var horn := Mats.leather(Color(0.25, 0.14, 0.07))
	var lacquer := Mats.leather(Color(0.55, 0.12, 0.08))
	var g := MeshMerger.new()
	# Yayın iki kolu: tutamaktan yukarı/aşağı kavis
	for sgn in [1.0, -1.0]:
		var p := Vector3.ZERO
		var a := 0.0
		for i in 7:
			a += (8.0 if i < 5 else -26.0)
			var d := Vector3(0, sgn * cos(deg_to_rad(a)), sin(deg_to_rad(a)))
			var seg_len := 0.07
			_seg(g, MeshMerger.cyl(0.012 - i * 0.0012, 0.014 - i * 0.0012, seg_len + 0.005, 6), lacquer if i % 2 == 0 else horn, p, p + d * seg_len, Vector2(1.3, 0.8))
			p += d * seg_len
		if sgn > 0:
			g.add_part(MeshMerger.sphere(0.006, 4, 3), horn, p)
	# Kiriş
	g.add_part(MeshMerger.cyl(0.0018, 0.0018, 0.84, 4), Mats.plain(Color(0.85, 0.8, 0.7)), Vector3(0, 0, 0.16))
	# Ok
	g.add_part(MeshMerger.cyl(0.004, 0.004, 0.78, 5), Mats.wood(Color(0.6, 0.45, 0.25)), Vector3(0.012, 0.0, -0.23), Vector3(-90, 0, 0))
	g.add_part(MeshMerger.cyl(0.0, 0.009, 0.05, 4), Mats.metal(Color(0.5, 0.5, 0.52)), Vector3(0.012, 0.0, -0.64), Vector3(-90, 0, 0))
	for k in 3:
		g.add_part(MeshMerger.box(Vector3(0.002, 0.02, 0.07)), Mats.cloth(Color(0.8, 0.78, 0.7) if k else Color(0.6, 0.1, 0.08)), Vector3(0.012, 0.0, 0.12), Vector3(0, 0, k * 120.0))
	# Sol el tutamakta, sağ el kirişte
	g.add_part(MeshMerger.sphere(0.04, 10, 6), m.skin, Vector3(-0.012, 0.0, 0.0), Vector3.ZERO, Vector3(0.8, 1.2, 0.9))
	_seg(g, MeshMerger.cyl(0.04, 0.038, 0.07, 12), m.cuff, Vector3(-0.03, -0.03, 0.03), Vector3(-0.07, -0.08, 0.08))
	_seg(g, MeshMerger.capsule(0.045, 0.45, 10), m.sleeve, Vector3(-0.05, -0.06, 0.06), Vector3(-0.2, -0.26, 0.26))
	g.add_part(MeshMerger.sphere(0.038, 10, 6), m.skin, Vector3(0.02, -0.01, 0.17), Vector3.ZERO, Vector3(0.8, 1.0, 1.1))
	_seg(g, MeshMerger.capsule(0.045, 0.4, 10), m.sleeve, Vector3(0.04, -0.05, 0.2), Vector3(0.15, -0.22, 0.4))
	var root := Node3D.new()
	root.name = "Bow"
	var mi := MeshInstance3D.new()
	mi.mesh = g.build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var tip := Marker3D.new()
	tip.name = "Muzzle"
	tip.position = Vector3(0.012, 0.0, -0.66)
	root.add_child(tip)
	return {"root": root, "muzzle": tip, "match_glow": null}


# ================================================================= YENİ SİLAHLAR
## Yakın dövüş silahını kavrayan sağ el + kol (kılıç, balta vb. için ortak).
static func _grip_hand(g: MeshMerger, m: Dictionary) -> void:
	g.add_part(MeshMerger.sphere(0.042, 10, 6), m.skin, Vector3(0.026, -0.015, 0.0), Vector3.ZERO, Vector3(0.7, 1.15, 1.0))
	for i in 4:
		var fy := 0.035 - i * 0.022
		_seg(g, MeshMerger.capsule(0.011, 0.05, 6), m.skin, Vector3(0.03, fy, -0.016), Vector3(-0.02, fy, -0.022))
	_seg(g, MeshMerger.capsule(0.011, 0.06, 6), m.skin, Vector3(0.03, 0.02, 0.02), Vector3(-0.01, 0.04, 0.012))
	_seg(g, MeshMerger.cyl(0.042, 0.04, 0.07, 12), m.cuff, Vector3(0.035, -0.06, 0.02), Vector3(0.05, -0.12, 0.05))
	_seg(g, MeshMerger.capsule(0.05, 0.8, 10), m.sleeve, Vector3(0.045, -0.1, 0.04), Vector3(0.16, -0.5, 0.35))


static func _finish(g: MeshMerger, root_name: String, tip_pos: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.name = root_name
	var mi := MeshInstance3D.new()
	mi.mesh = g.build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var tip := Marker3D.new()
	tip.name = "Muzzle"
	tip.position = tip_pos
	root.add_child(tip)
	return {"root": root, "muzzle": tip, "match_glow": null, "body": mi}


## Düz kılıçlar: şövalye kılıcı, iki elli kılıç, gladius.
static func _build_straight_sword(kind: String) -> Dictionary:
	var m := _mats()
	var blade := Mats.metal(Color(0.74, 0.75, 0.78), 0.2)
	var g := MeshMerger.new()
	var blen := 0.78
	var bw := 0.045
	var guard := 0.2
	var grip_len := 0.13
	if kind == "greatsword":
		blen = 1.1
		bw = 0.055
		guard = 0.34
		grip_len = 0.26
	elif kind == "gladius":
		blen = 0.5
		bw = 0.055
		guard = 0.08
	var grip_m := Mats.leather(Color(0.18, 0.11, 0.06)) if kind != "gladius" else Mats.wood(Color(0.72, 0.62, 0.46))
	g.add_part(MeshMerger.cyl(0.017, 0.016, grip_len, 10), grip_m, Vector3(0, -0.02 - (grip_len - 0.13) * 0.5, 0))
	if kind == "gladius":
		g.add_part(MeshMerger.sphere(0.034, 10, 6), grip_m, Vector3(0, -0.095, 0))
		g.add_part(MeshMerger.box(Vector3(0.09, 0.035, 0.045)), m.brass, Vector3(0, 0.065, 0))
	else:
		g.add_part(MeshMerger.sphere(0.026, 8, 5), m.steel, Vector3(0, -0.09 - (grip_len - 0.13), 0))
		g.add_part(MeshMerger.box(Vector3(guard, 0.022, 0.026)), m.steel, Vector3(0, 0.065, 0))
	# Bıçak + oluk
	g.add_part(MeshMerger.box(Vector3(bw, blen, 0.007)), blade, Vector3(0, 0.075 + blen * 0.5, 0))
	g.add_part(MeshMerger.box(Vector3(bw * 0.25, blen * 0.8, 0.009)), m.barrel, Vector3(0, 0.075 + blen * 0.45, 0))
	g.add_part(MeshMerger.cyl(0.0, bw * 0.5, 0.08, 4), blade, Vector3(0, 0.075 + blen + 0.04, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.18))
	_grip_hand(g, m)
	return _finish(g, "Sword", Vector3(0, 0.075 + blen + 0.08, 0))


static func _build_axe() -> Dictionary:
	var m := _mats()
	var g := MeshMerger.new()
	var iron := Mats.metal(Color(0.5, 0.5, 0.53), 0.3)
	g.add_part(MeshMerger.cyl(0.016, 0.019, 0.78, 8), Mats.wood(Color(0.36, 0.22, 0.11)), Vector3(0, 0.25, 0))
	g.add_part(MeshMerger.box(Vector3(0.05, 0.09, 0.03)), iron, Vector3(0.0, 0.6, 0))
	g.add_part(MeshMerger.box(Vector3(0.15, 0.1, 0.012)), iron, Vector3(0.09, 0.6, 0))
	g.add_part(MeshMerger.cyl(0.09, 0.09, 0.012, 14), iron, Vector3(0.16, 0.6, 0), Vector3(90, 0, 0), Vector3(0.8, 1.0, 1.25))
	_grip_hand(g, m)
	return _finish(g, "Axe", Vector3(0.2, 0.6, 0))


## Fırlatılan silahlar (cirit / fırlatma baltası): sağ el omuz üstünde tutar.
static func _build_thrown(kind: String) -> Dictionary:
	var m := _mats()
	var g := MeshMerger.new()
	var wood := Mats.wood(Color(0.42, 0.28, 0.14))
	var iron := Mats.metal(Color(0.5, 0.5, 0.53), 0.3)
	var tipz := -0.9
	var jg := MeshMerger.new()
	if kind == "javelin":
		jg.add_part(MeshMerger.cyl(0.012, 0.014, 1.5, 8), wood, Vector3(0, 0, -0.1), Vector3(-90, 0, 0))
		jg.add_part(MeshMerger.cyl(0.0, 0.022, 0.24, 4), iron, Vector3(0, 0, -0.96), Vector3(-90, 0, 0), Vector3(1.0, 1.0, 0.4))
		jg.add_part(MeshMerger.cyl(0.016, 0.016, 0.1, 8), Mats.leather(Color(0.3, 0.18, 0.1)), Vector3(0, 0, 0.0), Vector3(-90, 0, 0))
		tipz = -1.08
	else:
		jg.add_part(MeshMerger.cyl(0.014, 0.016, 0.42, 8), wood, Vector3(0, 0, -0.12), Vector3(-90, 0, 0))
		jg.add_part(MeshMerger.box(Vector3(0.012, 0.13, 0.1)), iron, Vector3(0, 0.06, -0.3))
		tipz = -0.35
	# Sağ el sapı kavrar
	g.add_part(MeshMerger.sphere(0.042, 10, 6), m.skin, Vector3(0.0, -0.025, 0.0), Vector3.ZERO, Vector3(1.0, 0.9, 1.2))
	for i in 4:
		var fz := -0.035 + i * 0.022
		_seg(g, MeshMerger.capsule(0.011, 0.05, 6), m.skin, Vector3(0.03, -0.02, fz), Vector3(0.0, 0.02, fz))
	_seg(g, MeshMerger.cyl(0.042, 0.04, 0.07, 12), m.cuff, Vector3(0.02, -0.06, 0.05), Vector3(0.04, -0.11, 0.1))
	_seg(g, MeshMerger.capsule(0.05, 0.8, 10), m.sleeve, Vector3(0.04, -0.1, 0.08), Vector3(0.2, -0.45, 0.45))
	var d := _finish(g, "Thrown", Vector3(0, 0, tipz))
	var jm := MeshInstance3D.new()
	jm.mesh = jg.build()
	jm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.root.add_child(jm)
	d["ammo"] = jm
	return d


## Arbalet: göğüs hizasında, okluk (bolt) ayrı düğümdür (dolumda görünür olur).
static func _build_crossbow() -> Dictionary:
	var m := _mats()
	var g := MeshMerger.new()
	var wood := Mats.wood(Color(0.38, 0.24, 0.12))
	var steel := Mats.metal(Color(0.5, 0.5, 0.53), 0.3)
	g.add_part(MeshMerger.box(Vector3(0.05, 0.055, 0.78)), wood, Vector3(0, -0.01, -0.2))
	g.add_part(MeshMerger.box(Vector3(0.045, 0.11, 0.16)), wood, Vector3(0, -0.06, 0.2), Vector3(12, 0, 0))
	g.add_part(MeshMerger.box(Vector3(0.012, 0.006, 0.5)), steel, Vector3(0, 0.02, -0.28))
	# Yay kolu (prod) + kiriş
	for sx in [1.0, -1.0]:
		_seg(g, MeshMerger.cyl(0.012, 0.016, 0.34, 6), steel, Vector3(0, 0.01, -0.56), Vector3(0.33 * sx, 0.01, -0.5), Vector2(1.0, 0.7))
	g.add_part(MeshMerger.box(Vector3(0.06, 0.07, 0.05)), steel, Vector3(0, 0.0, -0.57))
	g.add_part(MeshMerger.cyl(0.0025, 0.0025, 0.62, 4), m.cord, Vector3(0, 0.03, -0.18), Vector3(0, 0, 90))
	g.add_part(MeshMerger.box(Vector3(0.012, 0.04, 0.08)), steel, Vector3(0, -0.05, 0.06), Vector3(20, 0, 0))
	# Üzengi
	g.add_part(MeshMerger.torus(0.035, 0.05, 10), steel, Vector3(0, -0.01, -0.64), Vector3(90, 0, 0))
	# Eller
	g.add_part(MeshMerger.sphere(0.04, 10, 6), m.skin, Vector3(0.03, -0.07, 0.17), Vector3(10, 0, 0), Vector3(0.6, 1.05, 1.25))
	_seg(g, MeshMerger.cyl(0.042, 0.04, 0.07, 12), m.cuff, Vector3(0.045, -0.09, 0.2), Vector3(0.075, -0.13, 0.26))
	_seg(g, MeshMerger.capsule(0.052, 0.8, 10), m.sleeve, Vector3(0.07, -0.12, 0.25), Vector3(0.2, -0.52, 0.62))
	g.add_part(MeshMerger.sphere(0.042, 10, 6), m.skin, Vector3(0.0, -0.05, -0.32), Vector3.ZERO, Vector3(1.0, 0.55, 1.3))
	_seg(g, MeshMerger.cyl(0.04, 0.038, 0.07, 12), m.cuff, Vector3(-0.01, -0.075, -0.29), Vector3(-0.05, -0.11, -0.26))
	_seg(g, MeshMerger.capsule(0.05, 1.0, 10), m.sleeve, Vector3(-0.025, -0.1, -0.27), Vector3(-0.42, -0.5, 0.08))
	var d := _finish(g, "Crossbow", Vector3(0, 0.035, -0.6))
	# Okluk (bolt)
	var bg := MeshMerger.new()
	bg.add_part(MeshMerger.cyl(0.007, 0.007, 0.36, 6), Mats.wood(Color(0.6, 0.45, 0.25)), Vector3(0, 0, -0.18), Vector3(-90, 0, 0))
	bg.add_part(MeshMerger.cyl(0.0, 0.013, 0.05, 4), steel, Vector3(0, 0, -0.38), Vector3(-90, 0, 0))
	bg.add_part(MeshMerger.box(Vector3(0.002, 0.022, 0.05)), Mats.cloth(Color(0.85, 0.82, 0.75)), Vector3(0, 0.0, -0.02))
	var bolt := MeshInstance3D.new()
	bolt.mesh = bg.build()
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.position = Vector3(0, 0.032, -0.18)
	d.root.add_child(bolt)
	d["ammo"] = bolt
	return d


## Yay (Türk yayı / uzun yay): kiriş, ok ve sağ el ayrı düğümler; Weapon
## scripti bunları hareket ettirerek "yay germe ve ok bırakma" animasyonu yapar.
static func _build_bow_anim(long_bow: bool) -> Dictionary:
	var m := _mats()
	var horn := Mats.leather(Color(0.25, 0.14, 0.07))
	var lacquer := Mats.leather(Color(0.55, 0.12, 0.08))
	var yew := Mats.wood(Color(0.55, 0.38, 0.2))
	var g := MeshMerger.new()
	var tips: Array = []
	var segs := 7
	var seg_len := 0.07 if not long_bow else 0.115
	for sgn in [1.0, -1.0]:
		var p := Vector3.ZERO
		var a := 0.0
		for i in segs:
			if long_bow:
				a += 3.0
			else:
				a += (8.0 if i < 5 else -26.0)
			var d := Vector3(0, sgn * cos(deg_to_rad(a)), sin(deg_to_rad(a)))
			var mat: Material = yew if long_bow else (lacquer if i % 2 == 0 else horn)
			_seg(g, MeshMerger.cyl(0.012 - i * 0.0012, 0.014 - i * 0.0012, seg_len + 0.005, 6), mat, p, p + d * seg_len, Vector2(1.3, 0.8))
			p += d * seg_len
		tips.append(p)
	# Sol el tutamakta
	g.add_part(MeshMerger.sphere(0.04, 10, 6), m.skin, Vector3(-0.012, 0.0, 0.0), Vector3.ZERO, Vector3(0.8, 1.2, 0.9))
	_seg(g, MeshMerger.cyl(0.04, 0.038, 0.07, 12), m.cuff, Vector3(-0.03, -0.03, 0.03), Vector3(-0.07, -0.08, 0.08))
	_seg(g, MeshMerger.capsule(0.045, 0.45, 10), m.sleeve, Vector3(-0.05, -0.06, 0.06), Vector3(-0.2, -0.26, 0.26))
	var d := _finish(g, "Bow", Vector3(0.012, 0.0, -0.66))
	# Kiriş (iki parça) + ok + sağ el
	var string_mat := Mats.plain(Color(0.85, 0.8, 0.7))
	var strings: Array = []
	for i in 2:
		var s := MeshInstance3D.new()
		s.mesh = MeshMerger.cyl(0.0018, 0.0018, 1.0, 4)
		s.material_override = string_mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.root.add_child(s)
		strings.append(s)
	var ag := MeshMerger.new()
	var alen := 0.78 if not long_bow else 0.9
	ag.add_part(MeshMerger.cyl(0.004, 0.004, alen, 5), Mats.wood(Color(0.6, 0.45, 0.25)), Vector3(0, 0, -alen * 0.5), Vector3(-90, 0, 0))
	ag.add_part(MeshMerger.cyl(0.0, 0.009, 0.05, 4), Mats.metal(Color(0.5, 0.5, 0.52)), Vector3(0, 0, -alen - 0.02), Vector3(-90, 0, 0))
	for k in 3:
		ag.add_part(MeshMerger.box(Vector3(0.002, 0.02, 0.07)), Mats.cloth(Color(0.8, 0.78, 0.7) if k else Color(0.6, 0.1, 0.08)), Vector3(0, 0.0, -0.05), Vector3(0, 0, k * 120.0))
	var arrow := MeshInstance3D.new()
	arrow.mesh = ag.build()
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.root.add_child(arrow)
	var hg := MeshMerger.new()
	hg.add_part(MeshMerger.sphere(0.038, 10, 6), m.skin, Vector3(0.008, -0.01, 0.0), Vector3.ZERO, Vector3(0.8, 1.0, 1.1))
	_seg(hg, MeshMerger.capsule(0.045, 0.4, 10), m.sleeve, Vector3(0.02, -0.04, 0.03), Vector3(0.13, -0.21, 0.23))
	var hand := MeshInstance3D.new()
	hand.mesh = hg.build()
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.root.add_child(hand)
	d["bow"] = {"strings": strings, "arrow": arrow, "hand": hand, "tips": tips, "rest_z": max(tips[0].z, tips[1].z) + 0.01, "draw_z": 0.17 if not long_bow else 0.24}
	return d


## Tüfeğin harbisi (şişi): dolum sırasında namluya sokulup çıkarılır.
static func _add_ramrod(d: Dictionary) -> void:
	var r := MeshInstance3D.new()
	r.mesh = MeshMerger.cyl(0.0045, 0.0045, 0.75, 6)
	r.material_override = Mats.metal(Color(0.55, 0.55, 0.58), 0.35)
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.rotation = Vector3(-PI * 0.5, 0, 0)
	r.visible = false
	d.root.add_child(r)
	d["ramrod"] = r


## Namlu alevi dokusu (yıldız biçimli parlama).
static func flash_texture() -> Texture2D:
	if _flash_tex == null:
		var s := 128
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		for y in s:
			for x in s:
				var v := Vector2(x - s * 0.5 + 0.5, y - s * 0.5 + 0.5) / (s * 0.5)
				var d := v.length()
				var ang := atan2(v.y, v.x)
				var spikes: float = pow(abs(cos(ang * 3.0)), 18.0) * 0.8 + pow(abs(cos(ang * 2.5 + 0.5)), 30.0) * 0.5
				var core: float = clamp(1.0 - d * 2.2, 0.0, 1.0)
				var ray: float = clamp(1.0 - d, 0.0, 1.0) * spikes
				var a: float = clamp(core + ray, 0.0, 1.0)
				var c := Color(1.0, 0.75 + core * 0.25, 0.4 + core * 0.5, a)
				img.set_pixel(x, y, c)
		_flash_tex = ImageTexture.create_from_image(img)
	return _flash_tex
