class_name Humanoid
extends Node3D
## İskeletli (kemikli) insan modeli + kodla çalışan animasyonlar.
## Koşu, saldırı, vurulma sarsıntısı, ölüm düşüşü, miğfer fırlaması,
## atlı oturuş ve uzak menzilli silah pozları (nişan, dolum, yay germe, cirit atma).
##
## Görünümler:
##  - Eski sürümün kıyafetleri (landsknecht, light, veteran, armored, officer,
##    sipahi, yeniceri, corbaci, aga) aynen korunmuştur.
##  - Yeni orduların kıyafetleri StyleDatabase'deki "kit:kademe" tanımlarından kurulur.
##
## Performans: aynı kıyafet+çeşit için üretilen modeller önbelleğe alınır; yeni
## asker doğduğunda modeller yeniden birleştirilmez (telefonda takılmayı önler).

const OUTFITS := ["landsknecht", "light", "veteran", "armored", "officer"]
const OTTOMAN := ["sipahi", "yeniceri", "corbaci", "aga"]
const VARIANTS := 6
const RANGED_KINDS := ["musket", "pistol", "bow", "crossbow", "javelin"]

var bones: Dictionary = {}
var helmet: MeshInstance3D
var weapon_node: Node3D
var weapon_kind := "sword"
var muzzle: Marker3D
var outfit_name := ""
var style: Dictionary = {}

var run_speed := 0.0
var _phase := 0.0
var external_phase := -1.0     # >= 0 ise koşu döngüsü dışarıdan (oyuncunun adımlarından) gelir
var bow_release := 1.0
var _attack_t := -1.0
var _attack_dir := 1.0
var _flinch := 0.0
var _flinch_side := 0.0
var _dead := false
var _death_t := 0.0
var _death_dir := 1.0
var _death_side := 0.0
var _idle_t := 0.0

## Uzak menzilli silah pozu (oyuncu ve okçu/tüfekçi düşmanlar)
var upper_mode := ""          # "" = yakın dövüş / taşıma, yoksa RANGED_KINDS
var aim := 0.0                # 0 = taşıma, 1 = nişan
var reload_t := -1.0          # 0..1 dolum sırasında
var kick := 0.0               # geri tepme
var draw_amt := 0.0           # yay germe 0..1
var throw_t := -1.0           # cirit atma
var loaded := true            # ok/cirit/arbalet oku görünsün mü
var mounted := false          # ata binmiş
var shield_on_back := false

var _rng: RandomNumberGenerator
var _mount: Node3D            # uzak menzilli silah bağlantı noktası (göğüs)
var _bow_string: Array = []
var _bow_arrow: Node3D
var _ramrod: Node3D
var _ammo_vis: Node3D
var _carry_rot := Vector3.ZERO
var _rec: Array = []
var _recording := false

static var _body_cache: Dictionary = {}
## Gerçekçi (iskeletli) modeller: outfit adı -> GLB yolu. Yoksa eski prosedürel gövde kullanılır.
## Düşman kıyafet kitleri -> en yakın gerçekçi model
const REAL_ALIAS := {
	"corbaci": "yeniceri", "aga": "sipahi",
	"light": "landsknecht", "veteran": "landsknecht", "armored": "landsknecht", "officer": "landsknecht",
	"de_medieval": "fr_knight", "crusader": "fr_knight",
	"en_medieval": "fr_knight", "norman": "fr_knight", "austrian": "fr_line", "polish": "landsknecht", "en_modern": "fr_line",
	"portuguese": "landsknecht", "renaissance_fr": "landsknecht", "swedish": "landsknecht",
	"magyar": "turk_ancient",
	# Rakip ordular: her biri kendi tarihî kıyafetiyle
	"chinese": "han", "chinese_tang": "tang", "tercio": "tercio",
	# Fransızlar ve rakipleri
	"fr_ancient": "gaul", "fr_medieval": "fr_knight", "fr_modern": "fr_line",
	"french_med": "fr_knight", "french_line": "fr_line",
	"roman": "roman",
}
## Aynı modeli farklı orduya giydirmek için kumaş dokusu değişimi (malzeme adı -> doku)
const REAL_SWAP := {
	"en_modern": {"kaftan_blue_body": "kaftan_body", "kaftan_blue": "kaftan"},
	"austrian": {"kaftan_blue_body": "felt_white", "kaftan_blue": "felt_white"},
	"en_medieval": {"surcoat_fr": "surcoat_en"},
	"de_medieval": {"surcoat_fr": "surcoat_hre"},
	"crusader": {"surcoat_fr": "surcoat_cru"},
	"norman": {"surcoat_fr": "kaftan_green_body"},
}
const REAL_MODELS := {
	"sipahi": "res://assets/models/soldiers/sipahi.gltf",
	"yeniceri": "res://assets/models/soldiers/yeniceri.gltf",
	"turk_ancient": "res://assets/models/soldiers/turk_ancient.gltf",
	"turk_medieval": "res://assets/models/soldiers/turk_medieval.gltf",
	"landsknecht": "res://assets/models/soldiers/landsknecht.gltf",
	"gaul": "res://assets/models/soldiers/gaul.gltf",
	"fr_knight": "res://assets/models/soldiers/fr_knight.gltf",
	"fr_line": "res://assets/models/soldiers/fr_line.gltf",
	"roman": "res://assets/models/soldiers/roman.gltf",
	"han": "res://assets/models/soldiers/han.gltf",
	"tang": "res://assets/models/soldiers/tang.gltf",
	"byzantine": "res://assets/models/soldiers/byzantine.gltf",
	"sasanian": "res://assets/models/soldiers/sasanian.gltf",
	"umayyad": "res://assets/models/soldiers/umayyad.gltf",
	"ghaznavid": "res://assets/models/soldiers/ghaznavid.gltf",
	"safavid": "res://assets/models/soldiers/safavid.gltf",
	"tercio": "res://assets/models/soldiers/tercio.gltf",
}
static var _real_cache: Dictionary = {}
var _real_root: Node3D
var _real_skel: Skeleton3D
var _real_map: Array = []        # [kemik_idx, düğüm, H_parent^-1 (Basis), H_bone (Basis), kök mü]
var _real_frame: Transform3D
var _grip := Vector3.ZERO      # gerçekçi modelde silah yumruğun içinden ileri çıkar
static var _weapon_cache: Dictionary = {}
var _blade_style := "turk"
const _TURKIC := ["sipahi", "yeniceri", "corbaci", "aga", "turk_ancient", "turk_medieval", "sasanian", "ghaznavid", "safavid", "umayyad"]


static func _style_for(outfit: String) -> String:
	var k := outfit.split(":")[0]
	if k in _TURKIC:
		return "turk"
	if k in ["gaul", "fr_ancient", "magyar"]:
		return "gaul"
	return "euro"


# ================================================================= KURULUM
func build(outfit: String, rng: RandomNumberGenerator, weapon_override: String = "") -> void:
	outfit = outfit if _try_has_real(outfit) else outfit.split("+")[0]
	_blade_style = _style_for(outfit.split("+")[0])
	outfit_name = outfit
	_phase = rng.randf() * TAU
	_make_bones()
	if _try_build_real(outfit, rng, weapon_override):
		return
	var variant := rng.randi() % VARIANTS
	var key := "%s|%d" % [outfit, variant]
	var entry: Dictionary
	if _body_cache.has(key):
		entry = _body_cache[key]
		for p in entry.parts:
			var mi := MeshInstance3D.new()
			mi.mesh = p[1]
			bones[p[0]].add_child(mi)
		if entry.helmet != null:
			helmet = MeshInstance3D.new()
			helmet.mesh = entry.helmet
			bones["head"].add_child(helmet)
		style = entry.style
	else:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(key)
		_rec = []
		_recording = true
		if StyleDatabase.has(outfit):
			style = StyleDatabase.style(outfit)
			_build_styled()
			var ws: Array = style.get("weapons", ["sword"])
			weapon_kind = ws[_rng.randi() % ws.size()]
		else:
			_build_legacy(outfit)
			_pick_weapon(outfit)
		_recording = false
		entry = {"parts": _rec, "helmet": helmet.mesh if helmet else null, "kind": weapon_kind, "style": style}
		_body_cache[key] = entry
	weapon_kind = entry.kind
	_rng = rng
	set_weapon(weapon_override if weapon_override != "" else weapon_kind)

	# Boy ve yapı çeşitliliği (düşmanlar birbirinin aynısı olmasın)
	var s := rng.randf_range(0.94, 1.06)
	if outfit == "armored" or int(style.get("tier", 0)) == 2:
		s *= 1.04
	scale = Vector3(s * rng.randf_range(0.97, 1.05), s, s)


func _make_bones() -> void:
	var hips := _bone("hips", self, Vector3(0, 0.95, 0))
	var spine := _bone("spine", hips, Vector3(0, 0.02, 0))
	var chest := _bone("chest", spine, Vector3(0, 0.48, 0))
	_bone("head", chest, Vector3(0, 0.1, 0))
	var arm_r := _bone("arm_r", chest, Vector3(0.2, 0.0, 0))
	_bone("forearm_r", arm_r, Vector3(0, -0.29, 0))
	var arm_l := _bone("arm_l", chest, Vector3(-0.2, 0.0, 0))
	_bone("forearm_l", arm_l, Vector3(0, -0.29, 0))
	var leg_r := _bone("leg_r", hips, Vector3(0.1, -0.03, 0))
	_bone("shin_r", leg_r, Vector3(0, -0.44, 0))
	var leg_l := _bone("leg_l", hips, Vector3(-0.1, -0.03, 0))
	_bone("shin_l", leg_l, Vector3(0, -0.44, 0))
	_mount = Node3D.new()
	_mount.name = "GunMount"
	chest.add_child(_mount)


# ================================================================= GERÇEKÇİ MODEL
func _try_has_real(outfit: String) -> bool:
	var k: String = outfit.split(":")[0].split("+")[0]
	return REAL_MODELS.has(REAL_ALIAS.get(k, k)) and bool(GameState.settings.get("real_models", true))


func _try_build_real(outfit: String, rng: RandomNumberGenerator, weapon_override: String) -> bool:
	# "turk_ancient:2" gibi rütbe kodları da aynı gerçekçi modeli kullanır; "yeniceri+red" kumaş rengini değiştirir
	var parts := outfit.split(":")[0].split("+")
	var key: String = parts[0]
	var col: String = parts[1] if parts.size() > 1 else ""
	key = REAL_ALIAS.get(key, key)
	if not REAL_MODELS.has(key) or not bool(GameState.settings.get("real_models", true)):
		return false
	var path: String = REAL_MODELS[key]
	if not _real_cache.has(path):
		_real_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var ps: PackedScene = _real_cache[path]
	if ps == null:
		return false
	_real_root = ps.instantiate()
	add_child(_real_root)
	var swap: Dictionary = REAL_SWAP.get(parts[0], {})
	if not swap.is_empty() or col != "":
		_apply_swap(_real_root, swap, col)
	_real_skel = _find_skeleton(_real_root)
	if _real_skel == null:
		_real_root.queue_free()
		return false
	# Kemik pivotlarını modelin dinlenme pozuna eşitle (silah/kalkan elde dursun)
	_real_frame = global_transform.affine_inverse() * _real_skel.global_transform if is_inside_tree() else _rel_xform(_real_skel)
	var gpos := {}
	for n in bones.keys():
		var i := _real_skel.find_bone(n)
		if i >= 0:
			gpos[n] = _real_frame * _real_skel.get_bone_global_rest(i).origin
	for n in gpos.keys():
		var node: Node3D = bones[n]
		var par := node.get_parent() as Node3D
		var ppos: Vector3 = gpos.get(String(par.name), Vector3.ZERO) if par != self else Vector3.ZERO
		node.position = gpos[n] - ppos
	for n in bones.keys():
		var i := _real_skel.find_bone(n)
		if i < 0:
			continue
		var pi := _real_skel.get_bone_parent(i)
		var hb: Basis = (_real_frame.basis * _real_skel.get_bone_global_rest(i).basis).orthonormalized()
		var hp: Basis = (_real_frame.basis * (_real_skel.get_bone_global_rest(pi).basis if pi >= 0 else Basis())).orthonormalized()
		_real_map.append([i, bones[n], hp.inverse(), hb, pi < 0])
	_real_skel.reset_bone_poses()
	for mi in _real_root.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	style = StyleDatabase.style(outfit) if StyleDatabase.has(outfit) else {}
	_rng = rng
	weapon_kind = "sword"
	if not style.is_empty():
		var ws: Array = style.get("weapons", ["sword"])
		weapon_kind = ws[rng.randi() % ws.size()]
		var shield_kind: String = style.get("shield", "none")
		if shield_kind != "none":
			var main_c: Color = _pick(style.get("main"), Color(0.5, 0.1, 0.08))
			var acc_c: Color = _pick(style.get("accent"), Color(0.7, 0.55, 0.3))
			var sc: Color = style.get("shield_color", acc_c.lerp(main_c, 0.4))
			var sm := _shield_mesh(shield_kind, sc, style.get("armor", Color(0.5, 0.5, 0.52)))
			_attach(sm, "forearm_l")
	if outfit == "sipahi":
		# Sipahi: sol kolda yuvarlak Osmanlı kalkanı (kalkan)
		_attach(_shield_mesh("round", Color(0.55, 0.12, 0.08), Color(0.78, 0.62, 0.3)), "forearm_l")
	set_weapon(weapon_override if weapon_override != "" else weapon_kind)
	var s := rng.randf_range(0.97, 1.03)
	scale = Vector3(s, s, s)
	return true


static var _swap_cache: Dictionary = {}


## Birlik rengi: kaftan/cübbe kumaşı ya da şövalye üstlüğü başka renge döner
static func _color_target(name: String, col: String) -> String:
	if col == "":
		return ""
	var body := name.ends_with("_body")
	if name.begins_with("kaftan") or name.begins_with("robe"):
		if col == "red":
			return "kaftan_body" if body else "kaftan"
		if col == "white":
			return "felt_white"
		return "kaftan_%s%s" % [col, "_body" if body else ""]
	if name.begins_with("surcoat_") and col in ["cru", "en", "hre", "fr"]:
		return "surcoat_" + col
	return ""


static func _apply_swap(root: Node, swap: Dictionary, col := "") -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as BaseMaterial3D
			if src == null:
				continue
			var target: String = swap.get(src.resource_name, _color_target(src.resource_name, col))
			if target == "" or target == src.resource_name:
				continue
			var key := "%s>%s" % [src.resource_name, target]
			if not _swap_cache.has(key):
				var d := src.duplicate() as BaseMaterial3D
				var tp := "res://assets/models/soldiers/tex/%s_albedo.jpg" % target
				if ResourceLoader.exists(tp):
					d.albedo_texture = load(tp)
				_swap_cache[key] = d
			m.set_surface_override_material(i, _swap_cache[key])


func _rel_xform(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c: Node = n
	while c != null and c != self:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skeleton(c)
		if r:
			return r
	return null


## Prosedürel kemik düğümlerinin dönüşünü iskelete aktarır (koşu, saldırı, ölüm vb. aynen çalışır).
func _sync_real() -> void:
	if _real_skel == null:
		return
	for e in _real_map:
		var node: Node3D = e[1]
		var q: Basis = e[2] * node.transform.basis * e[3]
		_real_skel.set_bone_pose_rotation(e[0], q.get_rotation_quaternion())
		if e[4]:
			_real_skel.set_bone_pose_position(e[0], _real_frame.affine_inverse() * node.position)
		else:
			_real_skel.set_bone_pose_position(e[0], e[2] * node.position)


func _bone(bone_name: String, parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = bone_name
	n.position = pos
	parent.add_child(n)
	bones[bone_name] = n
	return n


func _attach(m: MeshMerger, bone_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m.build()
	bones[bone_name].add_child(mi)
	if _recording:
		_rec.append([bone_name, mi.mesh])
	return mi


# ================================================================= ESKİ SÜRÜM KIYAFETLERİ (değiştirilmedi)
func _build_legacy(outfit: String) -> void:
	var ottoman := outfit in OTTOMAN
	var pal := _palette(outfit)
	var skin_c: Color = pal.skin
	var main_c: Color = pal.main
	var accent_c: Color = pal.accent
	var hose_c: Color = pal.hose
	var boot_c: Color = pal.boot
	var hair_c: Color = pal.hair
	var armored := outfit == "armored"
	var steel := Mats.metal(Color(0.56, 0.57, 0.6), 0.33)
	var dark_steel := Mats.metal(Color(0.26, 0.26, 0.28), 0.45)
	var leather := Mats.leather(Color(0.26, 0.16, 0.09))

	var m_main := Mats.cloth(main_c)
	var m_acc := Mats.cloth(accent_c)
	var m_hose := Mats.cloth(hose_c)
	var m_boot := Mats.leather(boot_c)
	var m_skin := Mats.skin(skin_c)
	var m_hair := Mats.plain(hair_c, 0.95)
	# ---------- Gövde
	var sp := MeshMerger.new()
	sp.add_part(MeshMerger.cyl(0.19, 0.165, 0.5, 12), m_main, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1, 1, 0.68))
	sp.add_part(MeshMerger.cyl(0.172, 0.172, 0.06, 12), leather, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 1, 0.72))
	if outfit == "landsknecht" or outfit == "officer":
		# Yırtmaçlı (slashed) göğüs şeritleri
		for i in 4:
			var x := -0.09 + i * 0.06
			sp.add_part(MeshMerger.box(Vector3(0.022, 0.3, 0.02)), m_acc, Vector3(x, 0.3, -0.118), Vector3(0, 0, 0))
	if outfit == "veteran" or armored or outfit == "officer":
		sp.add_part(MeshMerger.cyl(0.205, 0.18, 0.36, 12), steel, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 1, 0.78))
		sp.add_part(MeshMerger.cyl(0.18, 0.215, 0.15, 12), steel if armored else dark_steel, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	if outfit == "officer":
		sp.add_part(MeshMerger.box(Vector3(0.07, 0.6, 0.02)), Mats.cloth(Color(0.6, 0.08, 0.06)), Vector3(0, 0.25, -0.14), Vector3(0, 0, 38))
	if outfit == "light":
		sp.add_part(MeshMerger.box(Vector3(0.05, 0.55, 0.02)), leather, Vector3(0, 0.27, -0.12), Vector3(0, 0, -35))
	if ottoman:
		# Kuşak (sash) + yaka süsü
		sp.add_part(MeshMerger.cyl(0.178, 0.178, 0.1, 14), m_acc, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.74))
		sp.add_part(MeshMerger.box(Vector3(0.03, 0.42, 0.02)), m_acc, Vector3(0, 0.3, -0.125))
		if outfit == "sipahi":
			sp.add_part(MeshMerger.cyl(0.2, 0.175, 0.4, 12), dark_steel, Vector3(0, 0.28, 0), Vector3.ZERO, Vector3(1, 1, 0.76))
	_attach(sp, "spine")
	if ottoman:
		# Uzun kaftan / dolama eteği
		var sk := MeshMerger.new()
		sk.add_part(MeshMerger.cyl(0.19, 0.3, 0.56, 14), m_main, Vector3(0, -0.26, 0.01), Vector3.ZERO, Vector3(1, 1, 0.85))
		sk.add_part(MeshMerger.cyl(0.302, 0.302, 0.03, 14), m_acc, Vector3(0, -0.53, 0.01), Vector3.ZERO, Vector3(1, 1, 0.85))
		_attach(sk, "hips")

	# ---------- Omuzlar + boyun (+ pelerin)
	var ch := MeshMerger.new()
	var sh_mat := steel if armored else m_main
	var sh_r := 0.1 if armored else 0.082
	ch.add_part(MeshMerger.sphere(sh_r, 10, 6), sh_mat, Vector3(0.19, -0.02, 0))
	ch.add_part(MeshMerger.sphere(sh_r, 10, 6), sh_mat, Vector3(-0.19, -0.02, 0))
	ch.add_part(MeshMerger.cyl(0.05, 0.055, 0.12, 8), m_skin, Vector3(0, 0.05, 0))
	if armored:
		ch.add_part(MeshMerger.cyl(0.08, 0.11, 0.1, 10), steel, Vector3(0, 0.04, 0))
	if outfit == "officer":
		ch.add_part(MeshMerger.box(Vector3(0.44, 0.9, 0.025)), Mats.cloth(Color(0.1, 0.08, 0.09)), Vector3(0, -0.42, 0.14), Vector3(-6, 0, 0))
	_attach(ch, "chest")

	# ---------- Kafa
	var hd := MeshMerger.new()
	hd.add_part(MeshMerger.sphere(0.115, 14, 8), m_skin, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3(0.9, 1.06, 1.0))
	var eye := Mats.plain(Color(0.05, 0.04, 0.04), 0.4)
	hd.add_part(MeshMerger.sphere(0.014, 6, 4), eye, Vector3(0.038, 0.15, -0.097))
	hd.add_part(MeshMerger.sphere(0.014, 6, 4), eye, Vector3(-0.038, 0.15, -0.097))
	hd.add_part(MeshMerger.box(Vector3(0.06, 0.012, 0.02)), m_hair, Vector3(0.038, 0.175, -0.098), Vector3(0, 0, -8))
	hd.add_part(MeshMerger.box(Vector3(0.06, 0.012, 0.02)), m_hair, Vector3(-0.038, 0.175, -0.098), Vector3(0, 0, 8))
	hd.add_part(MeshMerger.box(Vector3(0.028, 0.05, 0.045)), m_skin, Vector3(0, 0.125, -0.11), Vector3(-12, 0, 0))
	hd.add_part(MeshMerger.sphere(0.028, 6, 4), m_skin, Vector3(0.105, 0.13, 0.0), Vector3.ZERO, Vector3(0.5, 1, 0.8))
	hd.add_part(MeshMerger.sphere(0.028, 6, 4), m_skin, Vector3(-0.105, 0.13, 0.0), Vector3.ZERO, Vector3(0.5, 1, 0.8))
	hd.add_part(MeshMerger.sphere(0.12, 12, 6, true), m_hair, Vector3(0, 0.15, 0.015), Vector3(-10, 0, 0), Vector3(0.95, 0.9, 1.0))
	if ottoman or _rng.randf() < 0.65:
		hd.add_part(MeshMerger.box(Vector3(0.1, 0.02, 0.026)), m_hair, Vector3(0, 0.093, -0.106), Vector3(0, 0, 0))
	if (ottoman and outfit != "yeniceri") or _rng.randf() < 0.45:
		hd.add_part(MeshMerger.sphere(0.07, 8, 5), m_hair, Vector3(0, 0.055, -0.07), Vector3.ZERO, Vector3(1.0, 0.9, 0.7))
	_attach(hd, "head")
	_build_helmet(outfit, steel, dark_steel, m_main, m_acc)

	# ---------- Kollar
	for side in [1.0, -1.0]:
		var sfx := "_r" if side > 0.0 else "_l"
		var ua := MeshMerger.new()
		if armored:
			ua.add_part(MeshMerger.capsule(0.062, 0.32), steel, Vector3(0, -0.15, 0))
		elif outfit == "landsknecht" or outfit == "officer":
			ua.add_part(MeshMerger.capsule(0.074, 0.32), m_main, Vector3(0, -0.15, 0))
			for y in [-0.07, -0.15, -0.23]:
				ua.add_part(MeshMerger.cyl(0.077, 0.077, 0.03, 10), m_acc, Vector3(0, y, 0))
		else:
			ua.add_part(MeshMerger.capsule(0.06, 0.32), m_main, Vector3(0, -0.15, 0))
		_attach(ua, "arm" + sfx)

		var fa := MeshMerger.new()
		fa.add_part(MeshMerger.capsule(0.048, 0.28), steel if armored else m_main, Vector3(0, -0.13, 0))
		var hand_mat := Mats.leather(Color(0.2, 0.13, 0.08)) if (armored or outfit == "officer") else m_skin
		fa.add_part(MeshMerger.sphere(0.046, 8, 5), hand_mat, Vector3(0, -0.29, -0.01), Vector3.ZERO, Vector3(0.8, 1.1, 0.7))
		_attach(fa, "forearm" + sfx)

		# ---------- Bacaklar
		var th := MeshMerger.new()
		if armored:
			th.add_part(MeshMerger.capsule(0.075, 0.44), steel, Vector3(0, -0.21, 0))
		elif outfit == "landsknecht" or outfit == "light":
			th.add_part(MeshMerger.capsule(0.09, 0.42), m_acc if outfit == "landsknecht" else m_hose, Vector3(0, -0.2, 0))
			if outfit == "landsknecht":
				for y in [-0.1, -0.22]:
					th.add_part(MeshMerger.cyl(0.093, 0.093, 0.035, 10), m_main, Vector3(0, y, 0))
		else:
			th.add_part(MeshMerger.capsule(0.08, 0.44), m_hose, Vector3(0, -0.21, 0))
		_attach(th, "leg" + sfx)

		var sh := MeshMerger.new()
		sh.add_part(MeshMerger.capsule(0.056, 0.42), steel if armored else m_hose, Vector3(0, -0.2, 0))
		sh.add_part(MeshMerger.cyl(0.064, 0.058, 0.2, 8), m_boot, Vector3(0, -0.34, 0))
		sh.add_part(MeshMerger.box(Vector3(0.1, 0.08, 0.23)), m_boot, Vector3(0, -0.43, -0.045))
		_attach(sh, "shin" + sfx)


func _palette(outfit: String) -> Dictionary:
	var fabrics := [Color(0.5, 0.1, 0.08), Color(0.62, 0.5, 0.17), Color(0.13, 0.16, 0.3),
		Color(0.09, 0.08, 0.08), Color(0.7, 0.66, 0.56), Color(0.2, 0.29, 0.16),
		Color(0.32, 0.13, 0.24), Color(0.42, 0.3, 0.2)]
	var skins := [Color(0.86, 0.68, 0.56), Color(0.78, 0.58, 0.45), Color(0.7, 0.52, 0.4), Color(0.9, 0.74, 0.63)]
	var hairs := [Color(0.12, 0.08, 0.05), Color(0.3, 0.2, 0.1), Color(0.5, 0.36, 0.2), Color(0.18, 0.15, 0.13), Color(0.55, 0.5, 0.45)]
	var main_c: Color = fabrics[_rng.randi() % fabrics.size()]
	var acc_c: Color = fabrics[_rng.randi() % fabrics.size()]
	while acc_c == main_c:
		acc_c = fabrics[_rng.randi() % fabrics.size()]
	var hose_c: Color = fabrics[_rng.randi() % fabrics.size()]
	if outfit == "light":
		main_c = [Color(0.4, 0.32, 0.22), Color(0.33, 0.3, 0.24), Color(0.45, 0.4, 0.3)][_rng.randi() % 3]
		hose_c = Color(0.3, 0.26, 0.2)
	elif outfit in OTTOMAN:
		var pal_o: Array = {
			"sipahi": [Color(0.55, 0.12, 0.08), Color(0.75, 0.6, 0.3), Color(0.25, 0.18, 0.12), Color(0.35, 0.18, 0.08)],
			"yeniceri": [Color(0.13, 0.17, 0.33), Color(0.62, 0.1, 0.07), Color(0.5, 0.12, 0.1), Color(0.75, 0.6, 0.2)],
			"corbaci": [Color(0.15, 0.32, 0.17), Color(0.8, 0.62, 0.25), Color(0.5, 0.12, 0.1), Color(0.75, 0.6, 0.2)],
			"aga": [Color(0.62, 0.08, 0.1), Color(0.88, 0.7, 0.3), Color(0.2, 0.15, 0.3), Color(0.75, 0.6, 0.2)],
		}[outfit]
		return {"main": pal_o[0], "accent": pal_o[1], "hose": pal_o[2], "boot": pal_o[3],
			"skin": skins[_rng.randi() % skins.size()], "hair": Color(0.1, 0.07, 0.05)}
	elif outfit == "officer":
		main_c = Color(0.08, 0.07, 0.08)
		acc_c = Color(0.62, 0.1, 0.08)
		hose_c = Color(0.08, 0.07, 0.08)
	# Hafif soluk, kirli görünüm (savaş alanı)
	main_c = main_c.lerp(Color(0.35, 0.3, 0.25), 0.18)
	acc_c = acc_c.lerp(Color(0.35, 0.3, 0.25), 0.18)
	return {
		"main": main_c, "accent": acc_c, "hose": hose_c,
		"skin": skins[_rng.randi() % skins.size()],
		"hair": hairs[_rng.randi() % hairs.size()],
		"boot": Color(0.16, 0.1, 0.06).lerp(Color(0.25, 0.18, 0.1), _rng.randf()),
	}


func _build_helmet(outfit: String, steel: Material, dark_steel: Material, m_main: Material, m_acc: Material) -> void:
	var hm := MeshMerger.new()
	var kind := ""
	match outfit:
		"landsknecht":
			kind = ["morion", "beret", "kettle", "morion"][_rng.randi() % 4]
		"light":
			kind = ["none", "cap", "beret"][_rng.randi() % 3]
		"veteran":
			kind = ["morion", "kettle"][_rng.randi() % 2]
		"armored":
			kind = "close"
		"officer":
			kind = "plumed"
		"sipahi":
			kind = "chichak"
		"yeniceri":
			kind = "bork"
		"corbaci":
			kind = "bork_plume"
		"aga":
			kind = "kavuk"
	match kind:
		"chichak":
			hm.add_part(MeshMerger.cyl(0.03, 0.135, 0.16, 14), steel, Vector3(0, 0.24, 0))
			hm.add_part(MeshMerger.cyl(0.0, 0.03, 0.12, 8), steel, Vector3(0, 0.38, 0))
			hm.add_part(MeshMerger.cyl(0.14, 0.14, 0.03, 14), Mats.metal(Color(0.7, 0.55, 0.3)), Vector3(0, 0.17, 0))
			hm.add_part(MeshMerger.box(Vector3(0.012, 0.1, 0.012)), steel, Vector3(0, 0.12, -0.14))
			hm.add_part(MeshMerger.cyl(0.14, 0.15, 0.12, 14), dark_steel, Vector3(0, 0.1, 0.02), Vector3.ZERO, Vector3(1, 1, 1.05))
		"bork", "bork_plume":
			var felt := Mats.cloth(Color(0.92, 0.9, 0.84))
			hm.add_part(MeshMerger.cyl(0.1, 0.13, 0.42, 14), felt, Vector3(0, 0.38, 0.05), Vector3(-14, 0, 0))
			hm.add_part(MeshMerger.box(Vector3(0.2, 0.45, 0.02)), felt, Vector3(0, 0.32, 0.17), Vector3(18, 0, 0))
			hm.add_part(MeshMerger.cyl(0.135, 0.135, 0.06, 14), Mats.metal(Color(0.75, 0.6, 0.3)), Vector3(0, 0.19, 0))
			hm.add_part(MeshMerger.box(Vector3(0.05, 0.16, 0.02)), Mats.metal(Color(0.75, 0.6, 0.3)), Vector3(0, 0.29, -0.13), Vector3(-10, 0, 0))
			if kind == "bork_plume":
				for i in 3:
					hm.add_part(MeshMerger.box(Vector3(0.03, 0.32, 0.05)), Mats.cloth([Color(0.9, 0.88, 0.8), Color(0.15, 0.12, 0.1), Color(0.9, 0.88, 0.8)][i]), Vector3(-0.04 + i * 0.04, 0.5, -0.12), Vector3(-20, 0, -12 + i * 12))
		"kavuk":
			var white := Mats.cloth(Color(0.95, 0.94, 0.9))
			hm.add_part(MeshMerger.sphere(0.2, 14, 8), white, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3(1.0, 0.75, 1.0))
			hm.add_part(MeshMerger.torus(0.13, 0.2, 18), white, Vector3(0, 0.2, 0))
			hm.add_part(MeshMerger.cyl(0.07, 0.09, 0.14, 12), Mats.cloth(Color(0.62, 0.08, 0.1)), Vector3(0, 0.38, 0))
			for i in 3:
				hm.add_part(MeshMerger.box(Vector3(0.025, 0.3, 0.05)), Mats.cloth([Color(0.95, 0.92, 0.85), Color(0.1, 0.4, 0.2), Color(0.95, 0.92, 0.85)][i]), Vector3(-0.03 + i * 0.03, 0.52, -0.1), Vector3(-15, 0, -10 + i * 10))
			hm.add_part(MeshMerger.sphere(0.03, 8, 5), Mats.metal(Color(0.85, 0.7, 0.3)), Vector3(0, 0.36, -0.12))
		"morion":
			hm.add_part(MeshMerger.sphere(0.135, 14, 6, true), steel, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.0, 1.15, 1.2))
			hm.add_part(MeshMerger.cyl(0.2, 0.21, 0.014, 16), steel, Vector3(0, 0.175, 0), Vector3.ZERO, Vector3(0.85, 1, 1.25))
			hm.add_part(MeshMerger.box(Vector3(0.014, 0.1, 0.27)), steel, Vector3(0, 0.3, 0))
		"kettle":
			hm.add_part(MeshMerger.sphere(0.13, 14, 6, true), dark_steel, Vector3(0, 0.17, 0))
			hm.add_part(MeshMerger.cyl(0.22, 0.23, 0.014, 16), dark_steel, Vector3(0, 0.17, 0))
		"beret":
			hm.add_part(MeshMerger.cyl(0.17, 0.13, 0.05, 14), m_acc, Vector3(0.02, 0.24, 0), Vector3(0, 0, 12), Vector3(1, 1, 1.05))
			hm.add_part(MeshMerger.box(Vector3(0.02, 0.26, 0.06)), Mats.cloth(Color(0.85, 0.82, 0.75)), Vector3(0.12, 0.33, 0.04), Vector3(0, 0, -38))
		"cap":
			hm.add_part(MeshMerger.sphere(0.126, 12, 5, true), m_main, Vector3(0, 0.17, 0.01))
		"close":
			hm.add_part(MeshMerger.sphere(0.145, 14, 8), steel, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3(1, 1.08, 1.1))
			hm.add_part(MeshMerger.box(Vector3(0.18, 0.018, 0.04)), Mats.plain(Color(0.03, 0.03, 0.03)), Vector3(0, 0.155, -0.15))
			hm.add_part(MeshMerger.box(Vector3(0.012, 0.09, 0.3)), steel, Vector3(0, 0.29, 0))
		"plumed":
			hm.add_part(MeshMerger.cyl(0.23, 0.24, 0.018, 18), Mats.cloth(Color(0.07, 0.06, 0.06)), Vector3(0, 0.22, 0), Vector3(0, 0, 8))
			hm.add_part(MeshMerger.cyl(0.11, 0.125, 0.09, 14), Mats.cloth(Color(0.07, 0.06, 0.06)), Vector3(0, 0.27, 0))
			for i in 3:
				var c: Color = [Color(0.85, 0.83, 0.78), Color(0.65, 0.08, 0.06), Color(0.85, 0.83, 0.78)][i]
				hm.add_part(MeshMerger.box(Vector3(0.03, 0.32, 0.07)), Mats.cloth(c), Vector3(0.08 + i * 0.03, 0.38, 0.05 - i * 0.03), Vector3(10, 0, -40 + i * 12))
	if hm.is_empty():
		return
	helmet = MeshInstance3D.new()
	helmet.mesh = hm.build()
	bones["head"].add_child(helmet)



func _pick_weapon(outfit: String) -> void:
	match outfit:
		"landsknecht":
			weapon_kind = ["pike", "sword", "halberd", "sword"][_rng.randi() % 4]
		"light":
			weapon_kind = ["sword", "spear"][_rng.randi() % 2]
		"veteran":
			weapon_kind = ["halberd", "zweihander"][_rng.randi() % 2]
		"armored":
			weapon_kind = "zweihander"
		_:
			weapon_kind = "sword"



# ================================================================= YENİ ORDULAR (StyleDatabase)
func _pick(arr, fallback):
	if typeof(arr) == TYPE_ARRAY and arr.size() > 0:
		return arr[_rng.randi() % arr.size()]
	return fallback


func _build_styled() -> void:
	var st := style
	var skins := [Color(0.86, 0.68, 0.56), Color(0.78, 0.58, 0.45), Color(0.7, 0.52, 0.4), Color(0.9, 0.74, 0.63)]
	var hairs := [Color(0.12, 0.08, 0.05), Color(0.3, 0.2, 0.1), Color(0.5, 0.36, 0.2), Color(0.18, 0.15, 0.13)]
	var main_c: Color = st.get("main_override", _pick(st.get("main"), Color(0.5, 0.1, 0.08)))
	var acc_c: Color = _pick(st.get("accent"), Color(0.7, 0.55, 0.3))
	var hose_c: Color = _pick(st.get("hose"), Color(0.3, 0.25, 0.2))
	var skin_c: Color = _pick(st.get("skin", skins), skins[0])
	var hair_c: Color = _pick(st.get("hair", hairs), hairs[0])
	var boot_c: Color = st.get("boot", Color(0.2, 0.13, 0.08))
	var armor_c: Color = st.get("armor", Color(0.5, 0.5, 0.52))
	var torso: String = st.get("torso", "tunic")
	var lower: String = st.get("lower", "trousers")
	# Savaş alanı kiri: renkler hafif soluk
	main_c = main_c.lerp(Color(0.35, 0.3, 0.25), 0.12)
	hose_c = hose_c.lerp(Color(0.35, 0.3, 0.25), 0.12)

	var m_main := Mats.cloth(main_c)
	var m_acc := Mats.cloth(acc_c)
	var m_hose := Mats.cloth(hose_c)
	var m_boot := Mats.leather(boot_c)
	var m_skin := Mats.skin(skin_c)
	var m_hair := Mats.plain(hair_c, 0.95)
	var m_armor := Mats.metal(armor_c, 0.36)
	var m_mail := Mats.metal(armor_c * 0.9, 0.55)
	var leather := Mats.leather(Color(0.26, 0.16, 0.09))
	var buff := Mats.leather(Color(0.55, 0.42, 0.26))
	var m_white := Mats.cloth(Color(0.92, 0.91, 0.88))
	var plate := torso == "plate"
	var long_skirt := lower == "robe" or torso in ["robe", "kaftan"]

	# ---------- Gövde
	var sp := MeshMerger.new()
	var body_mat: Material = m_main
	match torso:
		"mail":
			body_mat = m_mail
		"lamellar", "segmentata", "plate":
			body_mat = m_armor
		"linen":
			body_mat = Mats.cloth(Color(0.86, 0.82, 0.7))
		"buff":
			body_mat = buff
		"fur":
			body_mat = Mats.cloth(Color(0.42, 0.36, 0.3))
	sp.add_part(MeshMerger.cyl(0.19, 0.165, 0.5, 12), body_mat, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1, 1, 0.68))
	sp.add_part(MeshMerger.cyl(0.174, 0.174, 0.06, 12), leather, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 1, 0.72))
	match torso:
		"kaftan":
			sp.add_part(MeshMerger.box(Vector3(0.05, 0.46, 0.02)), m_acc, Vector3(0.03, 0.26, -0.122), Vector3(0, 0, -6))
			sp.add_part(MeshMerger.cyl(0.18, 0.18, 0.1, 14), m_acc, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.74))
		"robe":
			sp.add_part(MeshMerger.cyl(0.18, 0.18, 0.08, 14), m_acc, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.74))
		"lamellar":
			for y in [0.12, 0.2, 0.28, 0.36, 0.44]:
				sp.add_part(MeshMerger.cyl(0.196, 0.196, 0.014, 12), Mats.metal(armor_c * 0.7, 0.5), Vector3(0, y, 0), Vector3.ZERO, Vector3(1, 1, 0.7))
		"segmentata":
			for y in [0.1, 0.18, 0.26, 0.34]:
				sp.add_part(MeshMerger.cyl(0.198, 0.198, 0.012, 12), Mats.metal(armor_c * 0.65, 0.45), Vector3(0, y, 0), Vector3.ZERO, Vector3(1, 1, 0.7))
		"plate":
			sp.add_part(MeshMerger.box(Vector3(0.03, 0.38, 0.03)), m_armor, Vector3(0, 0.27, -0.125))
			sp.add_part(MeshMerger.cyl(0.18, 0.21, 0.13, 12), m_armor, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
		"linen":
			sp.add_part(MeshMerger.cyl(0.196, 0.196, 0.03, 12), m_acc, Vector3(0, 0.44, 0), Vector3.ZERO, Vector3(1, 1, 0.7))
		"coat":
			# Yakalar (klapa), yelek, düğmeler
			sp.add_part(MeshMerger.box(Vector3(0.07, 0.4, 0.02)), m_acc, Vector3(0.06, 0.28, -0.118), Vector3(0, 0, -8))
			sp.add_part(MeshMerger.box(Vector3(0.07, 0.4, 0.02)), m_acc, Vector3(-0.06, 0.28, -0.118), Vector3(0, 0, 8))
			sp.add_part(MeshMerger.box(Vector3(0.06, 0.36, 0.02)), Mats.cloth(hose_c), Vector3(0, 0.25, -0.121))
			for y in [0.14, 0.22, 0.3, 0.38]:
				sp.add_part(MeshMerger.sphere(0.009, 5, 3), Mats.metal(Color(0.8, 0.68, 0.35)), Vector3(0, y, -0.128))
		"fur":
			sp.add_part(MeshMerger.cyl(0.2, 0.2, 0.08, 12), Mats.cloth(Color(0.55, 0.5, 0.42)), Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1, 1, 0.72))
	if st.get("crossbelt", false):
		sp.add_part(MeshMerger.box(Vector3(0.04, 0.6, 0.015)), m_white, Vector3(0, 0.26, -0.125), Vector3(0, 0, 36))
		sp.add_part(MeshMerger.box(Vector3(0.04, 0.6, 0.015)), m_white, Vector3(0, 0.26, -0.127), Vector3(0, 0, -36))
		sp.add_part(MeshMerger.box(Vector3(0.18, 0.14, 0.07)), Mats.leather(Color(0.1, 0.08, 0.07)), Vector3(0.12, 0.05, 0.12))
	if st.has("sash"):
		sp.add_part(MeshMerger.box(Vector3(0.06, 0.62, 0.015)), Mats.cloth(st.sash), Vector3(0, 0.26, -0.127), Vector3(0, 0, 38))
	if st.get("surcoat_cross", false) and torso in ["mail", "plate", "tunic", "buff"]:
		var cc: Color = st.get("cross_color", Color(0.65, 0.08, 0.07))
		sp.add_part(MeshMerger.box(Vector3(0.3, 0.44, 0.02)), Mats.cloth(main_c if torso != "tunic" else Color(0.9, 0.88, 0.82)), Vector3(0, 0.24, -0.118))
		sp.add_part(MeshMerger.box(Vector3(0.05, 0.3, 0.02)), Mats.cloth(cc), Vector3(0, 0.28, -0.13))
		sp.add_part(MeshMerger.box(Vector3(0.2, 0.05, 0.02)), Mats.cloth(cc), Vector3(0, 0.32, -0.13))
	if st.get("slashed", false):
		for i in 4:
			sp.add_part(MeshMerger.box(Vector3(0.022, 0.3, 0.02)), m_acc, Vector3(-0.09 + i * 0.06, 0.3, -0.118))
	_attach(sp, "spine")

	# ---------- Etek / alt kısım
	var sk := MeshMerger.new()
	if long_skirt:
		var skirt_mat: Material = m_main if torso != "mail" and torso != "lamellar" else (m_mail if torso == "mail" else m_armor)
		sk.add_part(MeshMerger.cyl(0.19, 0.3, 0.56, 14), skirt_mat, Vector3(0, -0.26, 0.01), Vector3.ZERO, Vector3(1, 1, 0.85))
		sk.add_part(MeshMerger.cyl(0.302, 0.302, 0.03, 14), m_acc, Vector3(0, -0.53, 0.01), Vector3.ZERO, Vector3(1, 1, 0.85))
	elif lower == "skirt" or torso in ["mail", "tunic", "linen", "segmentata", "buff", "fur", "lamellar"]:
		var smat: Material = m_main
		if torso == "mail":
			smat = m_mail
		elif torso == "buff":
			smat = buff
		elif torso == "lamellar":
			smat = m_armor
		var slen := 0.34 if lower == "skirt" else 0.22
		sk.add_part(MeshMerger.cyl(0.19, 0.25, slen, 14), smat, Vector3(0, -slen * 0.5 + 0.02, 0.0), Vector3.ZERO, Vector3(1, 1, 0.82))
		if torso == "linen" or torso == "segmentata" or (torso == "plate" and lower == "skirt"):
			for i in 8:
				var a := i * TAU / 8.0
				sk.add_part(MeshMerger.box(Vector3(0.06, 0.18, 0.012)), m_acc if torso == "linen" else leather,
					Vector3(sin(a) * 0.22, -0.2, cos(a) * 0.18), Vector3(0, rad_to_deg(a), 0))
	elif plate:
		sk.add_part(MeshMerger.cyl(0.2, 0.23, 0.12, 12), m_armor, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	if torso == "coat":
		# Ceket etekleri (arkada)
		sk.add_part(MeshMerger.box(Vector3(0.3, 0.42, 0.02)), m_main, Vector3(0, -0.2, 0.14), Vector3(8, 0, 0))
		sk.add_part(MeshMerger.box(Vector3(0.08, 0.38, 0.022)), m_acc, Vector3(0.1, -0.2, 0.15), Vector3(8, 0, 0))
		sk.add_part(MeshMerger.box(Vector3(0.08, 0.38, 0.022)), m_acc, Vector3(-0.1, -0.2, 0.15), Vector3(8, 0, 0))
	if not sk.is_empty():
		_attach(sk, "hips")

	# ---------- Omuzlar + boyun + pelerin
	var ch := MeshMerger.new()
	var sh_mat: Material = m_armor if (plate or torso == "segmentata" or torso == "lamellar") else body_mat
	var sh_r := 0.1 if plate or torso == "segmentata" else 0.082
	ch.add_part(MeshMerger.sphere(sh_r, 10, 6), sh_mat, Vector3(0.19, -0.02, 0))
	ch.add_part(MeshMerger.sphere(sh_r, 10, 6), sh_mat, Vector3(-0.19, -0.02, 0))
	ch.add_part(MeshMerger.cyl(0.05, 0.055, 0.12, 8), m_skin, Vector3(0, 0.05, 0))
	if torso == "mail" or style.get("helmet", "") in ["spangen", "spangen_gold", "sasanian", "turban_helm", "nasal", "great_helm", "bascinet"]:
		ch.add_part(MeshMerger.cyl(0.075, 0.12, 0.12, 10), m_mail, Vector3(0, 0.04, 0))
	if plate:
		ch.add_part(MeshMerger.cyl(0.08, 0.11, 0.1, 10), m_armor, Vector3(0, 0.04, 0))
	if style.get("epaulettes", false):
		for sx in [1.0, -1.0]:
			ch.add_part(MeshMerger.cyl(0.06, 0.07, 0.025, 10), Mats.metal(Color(0.85, 0.7, 0.32)), Vector3(0.19 * sx, 0.06, 0), Vector3(0, 0, -15 * sx))
	if style.has("cape"):
		var cape_m := Mats.cloth(style.cape)
		ch.add_part(MeshMerger.box(Vector3(0.46, 1.0, 0.025)), cape_m, Vector3(0, -0.46, 0.15), Vector3(-7, 0, 0))
		ch.add_part(MeshMerger.cyl(0.2, 0.22, 0.05, 12), cape_m, Vector3(0, 0.02, 0.02), Vector3.ZERO, Vector3(1, 1, 0.8))
	_attach(ch, "chest")

	# ---------- Kafa
	var hd := MeshMerger.new()
	hd.add_part(MeshMerger.sphere(0.115, 14, 8), m_skin, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3(0.9, 1.06, 1.0))
	var eye := Mats.plain(Color(0.05, 0.04, 0.04), 0.4)
	hd.add_part(MeshMerger.sphere(0.014, 6, 4), eye, Vector3(0.038, 0.15, -0.097))
	hd.add_part(MeshMerger.sphere(0.014, 6, 4), eye, Vector3(-0.038, 0.15, -0.097))
	hd.add_part(MeshMerger.box(Vector3(0.06, 0.012, 0.02)), m_hair, Vector3(0.038, 0.175, -0.098), Vector3(0, 0, -8))
	hd.add_part(MeshMerger.box(Vector3(0.06, 0.012, 0.02)), m_hair, Vector3(-0.038, 0.175, -0.098), Vector3(0, 0, 8))
	hd.add_part(MeshMerger.box(Vector3(0.028, 0.05, 0.045)), m_skin, Vector3(0, 0.125, -0.11), Vector3(-12, 0, 0))
	hd.add_part(MeshMerger.sphere(0.028, 6, 4), m_skin, Vector3(0.105, 0.13, 0.0), Vector3.ZERO, Vector3(0.5, 1, 0.8))
	hd.add_part(MeshMerger.sphere(0.028, 6, 4), m_skin, Vector3(-0.105, 0.13, 0.0), Vector3.ZERO, Vector3(0.5, 1, 0.8))
	var hk: String = style.get("helmet", "none")
	if hk in ["none", "winged", "montefortino", "galea", "galea_cross", "tricorne", "bicorne", "shako", "mitre", "bearskin", "plumed_hat", "dragoon", "bersaglieri", "kettle", "morion"]:
		hd.add_part(MeshMerger.sphere(0.12, 12, 6, true), m_hair, Vector3(0, 0.15, 0.015), Vector3(-10, 0, 0), Vector3(0.95, 0.9, 1.0))
		if hk == "none" and _rng.randf() < 0.5:
			hd.add_part(MeshMerger.sphere(0.1, 8, 5), m_hair, Vector3(0, 0.06, 0.08), Vector3(20, 0, 0), Vector3(1.0, 1.4, 0.7))
	if _rng.randf() < float(style.get("beard", 0.5)):
		hd.add_part(MeshMerger.box(Vector3(0.1, 0.02, 0.026)), m_hair, Vector3(0, 0.093, -0.106))
		if _rng.randf() < 0.75:
			hd.add_part(MeshMerger.sphere(0.07, 8, 5), m_hair, Vector3(0, 0.055, -0.07), Vector3.ZERO, Vector3(1.0, 0.9 + _rng.randf() * 0.4, 0.7))
	_attach(hd, "head")
	_build_style_helmet(hk, armor_c, m_main, m_acc)

	# ---------- Kollar
	for side in [1.0, -1.0]:
		var sfx := "_r" if side > 0.0 else "_l"
		var ua := MeshMerger.new()
		var arm_mat: Material = m_main
		if plate:
			arm_mat = m_armor
		elif torso in ["buff"]:
			arm_mat = buff
		elif torso == "fur":
			arm_mat = m_hose
		ua.add_part(MeshMerger.capsule(0.062 if plate else 0.06, 0.32), arm_mat, Vector3(0, -0.15, 0))
		if torso in ["mail", "lamellar"] and not plate:
			ua.add_part(MeshMerger.cyl(0.072, 0.068, 0.13, 10), m_mail, Vector3(0, -0.05, 0))
		if style.get("slashed", false):
			for y in [-0.07, -0.15, -0.23]:
				ua.add_part(MeshMerger.cyl(0.066, 0.066, 0.03, 10), m_acc, Vector3(0, y, 0))
		_attach(ua, "arm" + sfx)

		var fa := MeshMerger.new()
		var bare_forearm: bool = torso in ["segmentata", "linen"] or (style.get("kit", "") == "roman")
		fa.add_part(MeshMerger.capsule(0.048, 0.28), m_armor if plate else (m_skin if bare_forearm else arm_mat), Vector3(0, -0.13, 0))
		if torso == "coat":
			fa.add_part(MeshMerger.cyl(0.054, 0.054, 0.07, 10), m_acc, Vector3(0, -0.22, 0))
		var hand_mat: Material = Mats.leather(Color(0.2, 0.13, 0.08)) if plate else m_skin
		fa.add_part(MeshMerger.sphere(0.046, 8, 5), hand_mat, Vector3(0, -0.29, -0.01), Vector3.ZERO, Vector3(0.8, 1.1, 0.7))
		_attach(fa, "forearm" + sfx)

		# ---------- Bacaklar
		var th := MeshMerger.new()
		if plate:
			th.add_part(MeshMerger.capsule(0.075, 0.44), m_armor, Vector3(0, -0.21, 0))
		elif lower == "skirt" and not long_skirt:
			th.add_part(MeshMerger.capsule(0.07, 0.44), m_skin if style.get("sandals", false) else m_hose, Vector3(0, -0.21, 0))
		else:
			th.add_part(MeshMerger.capsule(0.085, 0.44), m_hose, Vector3(0, -0.21, 0))
			if style.get("hose_check", false):
				for y in [-0.08, -0.18, -0.28]:
					th.add_part(MeshMerger.cyl(0.088, 0.088, 0.025, 10), m_acc, Vector3(0, y, 0))
		_attach(th, "leg" + sfx)

		var sh := MeshMerger.new()
		if plate:
			sh.add_part(MeshMerger.capsule(0.058, 0.42), m_armor, Vector3(0, -0.2, 0))
			sh.add_part(MeshMerger.box(Vector3(0.1, 0.08, 0.23)), m_armor, Vector3(0, -0.43, -0.045))
		elif style.get("sandals", false):
			sh.add_part(MeshMerger.capsule(0.052, 0.42), m_skin, Vector3(0, -0.2, 0))
			for y in [-0.25, -0.32]:
				sh.add_part(MeshMerger.cyl(0.056, 0.056, 0.015, 8), leather, Vector3(0, y, 0))
			sh.add_part(MeshMerger.box(Vector3(0.09, 0.05, 0.22)), leather, Vector3(0, -0.43, -0.045))
		elif style.get("gaiters", false):
			sh.add_part(MeshMerger.capsule(0.056, 0.42), m_hose, Vector3(0, -0.2, 0))
			sh.add_part(MeshMerger.cyl(0.064, 0.06, 0.26, 8), Mats.cloth(Color(0.08, 0.07, 0.07)), Vector3(0, -0.3, 0))
			sh.add_part(MeshMerger.box(Vector3(0.1, 0.07, 0.23)), m_boot, Vector3(0, -0.43, -0.045))
		else:
			sh.add_part(MeshMerger.capsule(0.056, 0.42), m_hose, Vector3(0, -0.2, 0))
			sh.add_part(MeshMerger.cyl(0.066, 0.058, 0.24 if long_skirt else 0.2, 8), m_boot, Vector3(0, -0.33, 0))
			sh.add_part(MeshMerger.box(Vector3(0.1, 0.08, 0.23)), m_boot, Vector3(0, -0.43, -0.045))
		_attach(sh, "shin" + sfx)

	# ---------- Kalkan (sol kolda)
	var shield_kind: String = style.get("shield", "none")
	if shield_kind != "none":
		var sc: Color = style.get("shield_color", acc_c.lerp(main_c, 0.4))
		var sm := _shield_mesh(shield_kind, sc, armor_c)
		_attach(sm, "forearm_l")


func _shield_mesh(kind: String, c: Color, metal_c: Color) -> MeshMerger:
	var g := MeshMerger.new()
	var face := Mats.wood(c)
	var rim := Mats.metal(metal_c * 0.9, 0.4)
	var boss := Mats.metal(Color(0.7, 0.6, 0.4), 0.35)
	var pos := Vector3(-0.07, -0.16, -0.02)
	match kind:
		"round":
			g.add_part(MeshMerger.cyl(0.3, 0.3, 0.025, 18), face, pos, Vector3(0, 0, 90))
			g.add_part(MeshMerger.torus(0.28, 0.31, 18), rim, pos, Vector3(0, 0, 90))
			g.add_part(MeshMerger.sphere(0.06, 8, 5, true), boss, pos + Vector3(-0.015, 0, 0), Vector3(0, 0, 90))
		"oval":
			g.add_part(MeshMerger.cyl(0.28, 0.28, 0.025, 18), face, pos, Vector3(0, 0, 90), Vector3(1.6, 1.0, 1.0))
			g.add_part(MeshMerger.sphere(0.055, 8, 5, true), boss, pos + Vector3(-0.015, 0, 0), Vector3(0, 0, 90))
			g.add_part(MeshMerger.box(Vector3(0.03, 0.8, 0.05)), Mats.wood(c * 0.7), pos + Vector3(-0.012, 0, 0))
		"kite":
			g.add_part(MeshMerger.box(Vector3(0.03, 0.55, 0.42)), face, pos + Vector3(0, 0.08, 0))
			g.add_part(MeshMerger.cyl(0.0, 0.21, 0.4, 4), face, pos + Vector3(0, -0.4, 0), Vector3(180, 45, 0), Vector3(0.12, 1.0, 1.0))
			g.add_part(MeshMerger.box(Vector3(0.035, 0.9, 0.04)), Mats.cloth(Color(0.85, 0.75, 0.3)), pos + Vector3(-0.005, -0.08, 0))
		"heater":
			g.add_part(MeshMerger.box(Vector3(0.03, 0.4, 0.4)), face, pos + Vector3(0, 0.06, 0))
			g.add_part(MeshMerger.cyl(0.0, 0.2, 0.28, 4), face, pos + Vector3(0, -0.28, 0), Vector3(180, 45, 0), Vector3(0.12, 1.0, 1.0))
			g.add_part(MeshMerger.box(Vector3(0.035, 0.36, 0.06)), Mats.cloth(Color(0.9, 0.88, 0.8)), pos + Vector3(-0.005, 0.02, 0))
			g.add_part(MeshMerger.box(Vector3(0.035, 0.06, 0.3)), Mats.cloth(Color(0.9, 0.88, 0.8)), pos + Vector3(-0.005, 0.1, 0))
		"scutum":
			g.add_part(MeshMerger.box(Vector3(0.04, 1.0, 0.6)), face, pos + Vector3(0, -0.02, 0))
			g.add_part(MeshMerger.box(Vector3(0.045, 1.02, 0.03)), rim, pos + Vector3(0, -0.02, 0.3))
			g.add_part(MeshMerger.box(Vector3(0.045, 1.02, 0.03)), rim, pos + Vector3(0, -0.02, -0.3))
			g.add_part(MeshMerger.sphere(0.07, 8, 5, true), boss, pos + Vector3(-0.02, -0.02, 0), Vector3(0, 0, 90))
			g.add_part(MeshMerger.box(Vector3(0.045, 0.04, 0.5)), Mats.metal(Color(0.8, 0.65, 0.3)), pos + Vector3(-0.005, 0.25, 0))
			g.add_part(MeshMerger.box(Vector3(0.045, 0.04, 0.5)), Mats.metal(Color(0.8, 0.65, 0.3)), pos + Vector3(-0.005, -0.29, 0))
	return g


func _build_style_helmet(kind: String, armor_c: Color, m_main: Material, m_acc: Material) -> void:
	var hm := MeshMerger.new()
	var steel := Mats.metal(Color(0.56, 0.57, 0.6), 0.33)
	var dark := Mats.metal(Color(0.26, 0.26, 0.28), 0.45)
	var bronze := Mats.metal(Color(0.72, 0.55, 0.3), 0.35)
	var gold := Mats.metal(Color(0.85, 0.68, 0.3), 0.3)
	var felt_black := Mats.cloth(Color(0.07, 0.06, 0.06))
	var white := Mats.cloth(Color(0.93, 0.92, 0.88))
	var mail := Mats.metal(Color(0.45, 0.45, 0.47), 0.55)
	match kind:
		"hood":
			hm.add_part(MeshMerger.sphere(0.135, 12, 6, true), m_main, Vector3(0, 0.15, 0.01), Vector3(-8, 0, 0), Vector3(1.0, 1.1, 1.05))
			hm.add_part(MeshMerger.cyl(0.13, 0.15, 0.1, 12), m_main, Vector3(0, 0.08, 0.02))
		"fur_cap":
			hm.add_part(MeshMerger.cyl(0.12, 0.138, 0.14, 14), m_main, Vector3(0, 0.26, 0))
			hm.add_part(MeshMerger.torus(0.11, 0.155, 16), Mats.cloth(Color(0.35, 0.27, 0.2)), Vector3(0, 0.2, 0))
			hm.add_part(MeshMerger.sphere(0.05, 8, 4, true), m_acc, Vector3(0, 0.33, 0))
		"spangen", "spangen_gold":
			var cap_m := gold if kind == "spangen_gold" else steel
			hm.add_part(MeshMerger.cyl(0.02, 0.135, 0.2, 14), cap_m, Vector3(0, 0.27, 0))
			hm.add_part(MeshMerger.cyl(0.138, 0.138, 0.04, 14), gold if kind == "spangen_gold" else bronze, Vector3(0, 0.18, 0))
			hm.add_part(MeshMerger.cyl(0.0, 0.02, 0.1, 6), cap_m, Vector3(0, 0.41, 0))
			hm.add_part(MeshMerger.cyl(0.14, 0.15, 0.13, 14), mail, Vector3(0, 0.1, 0.02), Vector3.ZERO, Vector3(1, 1, 1.05))
			if kind == "spangen_gold":
				hm.add_part(MeshMerger.box(Vector3(0.02, 0.25, 0.05)), Mats.cloth(Color(0.6, 0.08, 0.06)), Vector3(0, 0.5, 0.0), Vector3(-15, 0, 0))
		"turban":
			hm.add_part(MeshMerger.sphere(0.16, 14, 8), white if _rng.randf() < 0.6 else m_acc, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
			hm.add_part(MeshMerger.torus(0.1, 0.16, 16), white, Vector3(0, 0.18, 0))
			if style.get("kit", "") in ["arab_ancient", "arab_modern"]:
				hm.add_part(MeshMerger.box(Vector3(0.26, 0.3, 0.02)), white, Vector3(0, 0.08, 0.12), Vector3(10, 0, 0))
		"turban_helm":
			hm.add_part(MeshMerger.cyl(0.03, 0.13, 0.18, 14), steel, Vector3(0, 0.29, 0))
			hm.add_part(MeshMerger.cyl(0.0, 0.03, 0.1, 6), steel, Vector3(0, 0.42, 0))
			hm.add_part(MeshMerger.torus(0.11, 0.16, 16), white, Vector3(0, 0.2, 0))
			hm.add_part(MeshMerger.cyl(0.14, 0.15, 0.12, 14), mail, Vector3(0, 0.1, 0.02))
		"kizilbas":
			hm.add_part(MeshMerger.cyl(0.04, 0.09, 0.32, 12), Mats.cloth(Color(0.7, 0.08, 0.06)), Vector3(0, 0.38, 0))
			hm.add_part(MeshMerger.sphere(0.16, 14, 8), white, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3(1.0, 0.65, 1.0))
			hm.add_part(MeshMerger.torus(0.1, 0.16, 16), white, Vector3(0, 0.18, 0))
		"chinese":
			hm.add_part(MeshMerger.sphere(0.14, 14, 7, true), dark, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.0, 1.2, 1.05))
			hm.add_part(MeshMerger.cyl(0.155, 0.17, 0.12, 14), Mats.metal(armor_c * 0.8, 0.5), Vector3(0, 0.12, 0.02))
			hm.add_part(MeshMerger.cyl(0.0, 0.025, 0.12, 6), gold, Vector3(0, 0.37, 0))
			hm.add_part(MeshMerger.box(Vector3(0.05, 0.16, 0.05)), Mats.cloth(Color(0.7, 0.08, 0.06)), Vector3(0, 0.46, 0.02))
		"sasanian":
			hm.add_part(MeshMerger.sphere(0.14, 14, 7, true), steel, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.0, 1.25, 1.05))
			hm.add_part(MeshMerger.box(Vector3(0.02, 0.06, 0.28)), gold, Vector3(0, 0.33, 0))
			hm.add_part(MeshMerger.cyl(0.15, 0.17, 0.16, 14), mail, Vector3(0, 0.08, 0.02))
			hm.add_part(MeshMerger.box(Vector3(0.012, 0.09, 0.012)), steel, Vector3(0, 0.12, -0.145))
		"galea", "galea_cross":
			hm.add_part(MeshMerger.sphere(0.135, 14, 7, true), steel, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.0, 1.1, 1.05))
			hm.add_part(MeshMerger.box(Vector3(0.18, 0.03, 0.05)), steel, Vector3(0, 0.19, -0.13))
			hm.add_part(MeshMerger.box(Vector3(0.26, 0.04, 0.08)), steel, Vector3(0, 0.1, 0.12), Vector3(-25, 0, 0))
			for sx in [1.0, -1.0]:
				hm.add_part(MeshMerger.box(Vector3(0.012, 0.11, 0.07)), bronze, Vector3(0.13 * sx, 0.1, -0.04))
			var plume := Mats.cloth(Color(0.65, 0.08, 0.06))
			if kind == "galea_cross":
				hm.add_part(MeshMerger.box(Vector3(0.34, 0.1, 0.035)), plume, Vector3(0, 0.36, 0))
			else:
				hm.add_part(MeshMerger.box(Vector3(0.035, 0.1, 0.3)), plume, Vector3(0, 0.36, 0.0))
		"montefortino":
			hm.add_part(MeshMerger.sphere(0.135, 14, 7, true), bronze, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.0, 1.2, 1.05))
			hm.add_part(MeshMerger.sphere(0.025, 6, 4), bronze, Vector3(0, 0.34, 0))
			hm.add_part(MeshMerger.cyl(0.155, 0.16, 0.02, 14), bronze, Vector3(0, 0.17, 0.02))
			for sx in [1.0, -1.0]:
				hm.add_part(MeshMerger.box(Vector3(0.012, 0.11, 0.07)), bronze, Vector3(0.13 * sx, 0.1, -0.04))
		"winged":
			hm.add_part(MeshMerger.sphere(0.135, 14, 7, true), bronze, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.0, 1.15, 1.05))
			for sx in [1.0, -1.0]:
				hm.add_part(MeshMerger.box(Vector3(0.015, 0.22, 0.1)), Mats.cloth(Color(0.85, 0.83, 0.78)), Vector3(0.14 * sx, 0.33, 0.02), Vector3(0, 0, -25 * sx))
		"nasal":
			hm.add_part(MeshMerger.cyl(0.02, 0.138, 0.22, 14), steel, Vector3(0, 0.28, 0))
			hm.add_part(MeshMerger.box(Vector3(0.025, 0.12, 0.014)), steel, Vector3(0, 0.13, -0.135))
			hm.add_part(MeshMerger.cyl(0.14, 0.15, 0.12, 14), mail, Vector3(0, 0.1, 0.02))
		"kettle":
			hm.add_part(MeshMerger.sphere(0.13, 14, 6, true), dark, Vector3(0, 0.17, 0))
			hm.add_part(MeshMerger.cyl(0.22, 0.23, 0.014, 16), dark, Vector3(0, 0.17, 0))
		"morion":
			hm.add_part(MeshMerger.sphere(0.135, 14, 6, true), steel, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.0, 1.15, 1.2))
			hm.add_part(MeshMerger.cyl(0.2, 0.21, 0.014, 16), steel, Vector3(0, 0.175, 0), Vector3.ZERO, Vector3(0.85, 1, 1.25))
			hm.add_part(MeshMerger.box(Vector3(0.014, 0.1, 0.27)), steel, Vector3(0, 0.3, 0))
		"great_helm":
			hm.add_part(MeshMerger.cyl(0.14, 0.145, 0.3, 14), steel, Vector3(0, 0.17, 0))
			hm.add_part(MeshMerger.cyl(0.0, 0.14, 0.05, 14), steel, Vector3(0, 0.345, 0))
			hm.add_part(MeshMerger.box(Vector3(0.2, 0.02, 0.03)), Mats.plain(Color(0.03, 0.03, 0.03)), Vector3(0, 0.19, -0.14))
			hm.add_part(MeshMerger.box(Vector3(0.02, 0.14, 0.03)), gold, Vector3(0, 0.12, -0.145))
		"bascinet":
			hm.add_part(MeshMerger.sphere(0.14, 14, 7), steel, Vector3(0, 0.17, 0.01), Vector3.ZERO, Vector3(1.0, 1.25, 1.1))
			hm.add_part(MeshMerger.cyl(0.0, 0.07, 0.12, 8), steel, Vector3(0, 0.34, 0.03), Vector3(15, 0, 0))
			hm.add_part(MeshMerger.cyl(0.0, 0.08, 0.14, 8), steel, Vector3(0, 0.13, -0.15), Vector3(-90, 0, 0), Vector3(1.0, 1.0, 0.7))
			hm.add_part(MeshMerger.cyl(0.14, 0.16, 0.1, 14), mail, Vector3(0, 0.03, 0.02))
		"tricorne":
			hm.add_part(MeshMerger.cyl(0.12, 0.13, 0.1, 14), felt_black, Vector3(0, 0.25, 0))
			for i in 3:
				var a := i * TAU / 3.0
				hm.add_part(MeshMerger.box(Vector3(0.24, 0.07, 0.02)), felt_black, Vector3(sin(a) * 0.13, 0.25, cos(a) * 0.13), Vector3(-15, rad_to_deg(a), 0))
			hm.add_part(MeshMerger.box(Vector3(0.24, 0.015, 0.02)), Mats.cloth(Color(0.9, 0.88, 0.8)), Vector3(0, 0.285, 0.13))
		"bicorne":
			hm.add_part(MeshMerger.box(Vector3(0.48, 0.16, 0.05)), felt_black, Vector3(0, 0.29, 0), Vector3(0, 0, 0))
			hm.add_part(MeshMerger.cyl(0.13, 0.13, 0.06, 14), felt_black, Vector3(0, 0.22, 0))
			hm.add_part(MeshMerger.cyl(0.035, 0.035, 0.012, 10), Mats.cloth(Color(0.2, 0.25, 0.55)), Vector3(0.12, 0.3, -0.03), Vector3(90, 0, 0))
		"shako":
			hm.add_part(MeshMerger.cyl(0.14, 0.13, 0.22, 14), felt_black, Vector3(0, 0.3, 0))
			hm.add_part(MeshMerger.box(Vector3(0.2, 0.02, 0.1)), felt_black, Vector3(0, 0.2, -0.13), Vector3(-15, 0, 0))
			hm.add_part(MeshMerger.box(Vector3(0.05, 0.06, 0.012)), gold, Vector3(0, 0.3, -0.14))
			hm.add_part(MeshMerger.cyl(0.03, 0.025, 0.08, 8), m_acc, Vector3(0, 0.45, -0.06))
		"bearskin":
			hm.add_part(MeshMerger.cyl(0.15, 0.14, 0.36, 14), Mats.cloth(Color(0.05, 0.04, 0.04)), Vector3(0, 0.36, 0))
			hm.add_part(MeshMerger.sphere(0.15, 12, 6, true), Mats.cloth(Color(0.05, 0.04, 0.04)), Vector3(0, 0.53, 0))
			hm.add_part(MeshMerger.cyl(0.03, 0.03, 0.15, 8), Mats.cloth(Color(0.75, 0.1, 0.08)), Vector3(0.12, 0.45, 0))
		"mitre":
			hm.add_part(MeshMerger.cyl(0.04, 0.13, 0.36, 4), m_main, Vector3(0, 0.34, 0), Vector3(0, 45, 0), Vector3(1.0, 1.0, 0.6))
			hm.add_part(MeshMerger.box(Vector3(0.19, 0.3, 0.02)), Mats.metal(Color(0.8, 0.68, 0.35)), Vector3(0, 0.33, -0.065), Vector3(-8, 0, 0))
		"plumed_hat":
			hm.add_part(MeshMerger.cyl(0.23, 0.24, 0.018, 18), felt_black, Vector3(0, 0.22, 0), Vector3(0, 0, 8))
			hm.add_part(MeshMerger.cyl(0.11, 0.125, 0.12, 14), felt_black, Vector3(0, 0.28, 0))
			for i in 2:
				hm.add_part(MeshMerger.box(Vector3(0.03, 0.32, 0.07)), m_acc, Vector3(0.08 + i * 0.03, 0.38, 0.05 - i * 0.03), Vector3(10, 0, -40 + i * 12))
		"dragoon":
			hm.add_part(MeshMerger.sphere(0.14, 14, 7, true), Mats.metal(Color(0.75, 0.62, 0.35), 0.3), Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.0, 1.15, 1.08))
			hm.add_part(MeshMerger.box(Vector3(0.04, 0.12, 0.3)), gold, Vector3(0, 0.33, 0.0))
			hm.add_part(MeshMerger.box(Vector3(0.03, 0.06, 0.4)), Mats.cloth(Color(0.08, 0.06, 0.05)), Vector3(0, 0.38, 0.12), Vector3(-30, 0, 0))
			hm.add_part(MeshMerger.box(Vector3(0.2, 0.015, 0.07)), Mats.leather(Color(0.08, 0.06, 0.05)), Vector3(0, 0.19, -0.14))
		"bersaglieri":
			hm.add_part(MeshMerger.cyl(0.24, 0.25, 0.018, 18), felt_black, Vector3(0, 0.22, 0), Vector3(0, 0, 10))
			hm.add_part(MeshMerger.cyl(0.11, 0.125, 0.1, 14), felt_black, Vector3(0, 0.27, 0))
			for i in 5:
				hm.add_part(MeshMerger.box(Vector3(0.04, 0.3, 0.08)), Mats.cloth(Color(0.08, 0.18, 0.1)), Vector3(0.12 + i * 0.02, 0.3, 0.02 + i * 0.02), Vector3(10, 0, -60 + i * 8))
	if hm.is_empty():
		return
	helmet = MeshInstance3D.new()
	helmet.mesh = hm.build()
	bones["head"].add_child(helmet)


# ================================================================= SİLAHLAR (model üzerindeki)
## Oyuncu ve düşmanlarda dışarıdan görünen silah. Yakın dövüş silahları sağ
## önkola, tüfek/yay/arbalet/cirit göğüsteki bağlantı noktasına takılır.
func set_weapon(kind: String) -> void:
	if is_instance_valid(weapon_node):
		weapon_node.get_parent().remove_child(weapon_node)
		weapon_node.queue_free()
	weapon_kind = kind
	_bow_string = []
	_bow_arrow = null
	_ramrod = null
	_ammo_vis = null
	reload_t = -1.0
	throw_t = -1.0
	loaded = true
	var built := _build_weapon_kind(kind)
	weapon_node = built.node
	muzzle = built.muzzle
	if kind == "pistol":
		upper_mode = "pistol"
		bones["forearm_r"].add_child(weapon_node)
		weapon_node.position = Vector3(0, -0.3, -0.02)
		weapon_node.rotation = Vector3(-PI * 0.5, 0, 0)
	elif kind in RANGED_KINDS:
		upper_mode = kind
		_mount.add_child(weapon_node)
	else:
		upper_mode = ""
		bones["forearm_r"].add_child(weapon_node)
		weapon_node.position = Vector3(0, -0.3, -0.01)
		if _real_skel != null:
			# Gerçek el: kabza yumruğun ortasından geçer, namlu parmak eklemleri yönünde (ileri) uzanır
			weapon_node.position = Vector3(0.0, -0.335, 0.0)
			_grip = Vector3(-PI * 0.5 + 0.15, 0, 0)
			# kavisli kılıç ve balta: ağzı ileri bakacak şekilde çevir
			for ch in weapon_node.get_children():
				if ch is Node3D:
					(ch as Node3D).rotate_y(PI)
			weapon_node.rotation = _carry_pose()[2] + _grip


## Oyuncu silah modelinden (WeaponDatabase "model") dışarıdan görünen silah türü.
static func kind_for_model(model: String) -> String:
	match model:
		"musket":
			return "musket"
		"pistol":
			return "pistol"
		"bow", "longbow":
			return "bow"
		"crossbow":
			return "crossbow"
		"javelin", "throwaxe":
			return "javelin"
		"kargi", "spear":
			return "spear"
		"teber", "halberd":
			return "halberd"
		"gurz", "sesper", "mace":
			return "mace"
		"axe":
			return "axe"
		"pala", "saber":
			return "saber"
		"longsword":
			return "zweihander"
		"gladius":
			return "gladius"
	return "sword"


## Birinci şahıstaki detaylı kılıç/pala modelinin sadece silah kısmı (eller hariç).
const DETAILED_BLADES := {"sword": ["sword", Vector3(0.045, 0.875, 0)], "saber": ["pala", Vector3(0.053, 0.795, 0)]}


static func _detailed_blade(kind: String, style: String = "turk") -> Array:
	if not DETAILED_BLADES.has(kind):
		return []
	var name: String = DETAILED_BLADES[kind][0]
	var tip: Vector3 = DETAILED_BLADES[kind][1]
	if kind == "sword" and style == "gaul":
		name = "gaul_sword"; tip = Vector3(0, 0.795, 0)
	elif kind == "sword" and style == "euro":
		name = "knight_sword"; tip = Vector3(0, 0.875, 0)
	var path := "res://assets/models/viewmodels/%s.gltf" % name
	if not ResourceLoader.exists(path):
		return []
	var ps: PackedScene = load(path)
	if ps == null:
		return []
	var inst := ps.instantiate()
	var found: Mesh = null
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).ends_with("_0"):
			found = (mi as MeshInstance3D).mesh
	inst.free()
	if found == null:
		return []
	return [found, tip]


func _build_weapon_kind(kind: String) -> Dictionary:
	var node := Node3D.new()
	node.name = "Weapon_" + kind
	var mesh: Mesh
	var muzzle_pos := Vector3(0, 0.8, 0)
	var ck := "%s|%s" % [kind, _blade_style]
	if _weapon_cache.has(ck):
		var c: Array = _weapon_cache[ck]
		mesh = c[0]
		muzzle_pos = c[1]
	else:
		var r := _detailed_blade(kind, _blade_style)
		if r.is_empty():
			r = _make_weapon_mesh(kind)
		mesh = r[0]
		muzzle_pos = r[1]
		_weapon_cache[ck] = [mesh, muzzle_pos]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	node.add_child(mi)
	var mz := Marker3D.new()
	mz.name = "Muzzle"
	mz.position = muzzle_pos
	node.add_child(mz)
	# Hareketli parçalar
	match kind:
		"bow":
			var sm := Mats.plain(Color(0.85, 0.8, 0.7))
			for i in 2:
				var s := MeshInstance3D.new()
				s.mesh = MeshMerger.cyl(0.004, 0.004, 1.0, 4)
				s.material_override = sm
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(s)
				_bow_string.append(s)
			_bow_arrow = _arrow_node(0.78)
			node.add_child(_bow_arrow)
		"crossbow":
			_ammo_vis = _arrow_node(0.36)
			_ammo_vis.position = Vector3(0, 0.035, -0.02)
			node.add_child(_ammo_vis)
		"javelin":
			_ammo_vis = mi
		"musket":
			_ramrod = MeshInstance3D.new()
			_ramrod.mesh = MeshMerger.cyl(0.006, 0.006, 0.9, 5)
			_ramrod.material_override = Mats.metal(Color(0.5, 0.5, 0.52), 0.4)
			_ramrod.visible = false
			node.add_child(_ramrod)
	return {"node": node, "muzzle": mz}


static var _arrow_mesh_cache := {}
static var _bow_tip := Vector3(0, 0.56, -0.1)


func _arrow_node(length: float) -> Node3D:
	var key := str(length)
	if not _arrow_mesh_cache.has(key):
		var g := MeshMerger.new()
		g.add_part(MeshMerger.cyl(0.006, 0.006, length, 5), Mats.wood(Color(0.6, 0.45, 0.25)), Vector3(0, 0, -length * 0.5), Vector3(-90, 0, 0))
		g.add_part(MeshMerger.cyl(0.0, 0.013, 0.06, 4), Mats.metal(Color(0.5, 0.5, 0.52)), Vector3(0, 0, -length - 0.02), Vector3(-90, 0, 0))
		g.add_part(MeshMerger.box(Vector3(0.003, 0.03, 0.08)), Mats.cloth(Color(0.85, 0.82, 0.75)), Vector3(0, 0, -0.05))
		g.add_part(MeshMerger.box(Vector3(0.03, 0.003, 0.08)), Mats.cloth(Color(0.6, 0.1, 0.08)), Vector3(0, 0, -0.05))
		_arrow_mesh_cache[key] = g.build()
	var a := MeshInstance3D.new()
	a.mesh = _arrow_mesh_cache[key]
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return a


## Dönüş: [ArrayMesh, namlu/uç noktası]
static func _make_weapon_mesh(kind: String) -> Array:
	var steel := Mats.metal(Color(0.56, 0.57, 0.6), 0.33)
	var wood := Mats.wood(Color(0.35, 0.23, 0.13))
	var dark_wood := Mats.wood(Color(0.25, 0.15, 0.08))
	var grip := Mats.leather(Color(0.15, 0.09, 0.05))
	var brass := Mats.metal(Color(0.7, 0.55, 0.3), 0.4)
	var iron := Mats.metal(Color(0.3, 0.3, 0.32), 0.4)
	var w := MeshMerger.new()
	var tip := Vector3(0, 0.8, 0)
	match kind:
		"sword":
			w.add_part(MeshMerger.cyl(0.016, 0.016, 0.13, 6), grip, Vector3(0, 0.0, 0))
			w.add_part(MeshMerger.box(Vector3(0.2, 0.02, 0.025)), brass, Vector3(0, 0.07, 0))
			w.add_part(MeshMerger.box(Vector3(0.045, 0.78, 0.008)), steel, Vector3(0, 0.47, 0))
			w.add_part(MeshMerger.sphere(0.024, 6, 4), brass, Vector3(0, -0.075, 0))
			tip = Vector3(0, 0.86, 0)
		"gladius":
			w.add_part(MeshMerger.cyl(0.018, 0.018, 0.1, 6), Mats.wood(Color(0.7, 0.6, 0.45)), Vector3(0, 0.0, 0))
			w.add_part(MeshMerger.sphere(0.03, 8, 5), Mats.wood(Color(0.7, 0.6, 0.45)), Vector3(0, -0.065, 0))
			w.add_part(MeshMerger.box(Vector3(0.08, 0.03, 0.04)), brass, Vector3(0, 0.065, 0))
			w.add_part(MeshMerger.box(Vector3(0.055, 0.5, 0.008)), steel, Vector3(0, 0.33, 0))
			w.add_part(MeshMerger.cyl(0.0, 0.028, 0.08, 4), steel, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.2))
			tip = Vector3(0, 0.66, 0)
		"saber":
			w.add_part(MeshMerger.cyl(0.016, 0.016, 0.13, 6), grip, Vector3(0, 0.0, 0))
			w.add_part(MeshMerger.box(Vector3(0.12, 0.018, 0.03)), brass, Vector3(0, 0.07, 0))
			var y := 0.08
			var x := 0.0
			var ang := 0.0
			for i in 8:
				ang += 3.2
				var d := Vector3(sin(deg_to_rad(ang)), cos(deg_to_rad(ang)), 0)
				w.add_part(MeshMerger.box(Vector3(0.04 - i * 0.002, 0.1, 0.007)), steel, Vector3(x, y, 0) + d * 0.05, Vector3(0, 0, -ang))
				x += d.x * 0.1
				y += d.y * 0.1
			tip = Vector3(x, y, 0)
		"zweihander":
			w.add_part(MeshMerger.cyl(0.018, 0.018, 0.32, 6), grip, Vector3(0, 0.0, 0))
			w.add_part(MeshMerger.box(Vector3(0.36, 0.025, 0.03)), steel, Vector3(0, 0.17, 0))
			w.add_part(MeshMerger.box(Vector3(0.055, 1.15, 0.01)), steel, Vector3(0, 0.75, 0))
			w.add_part(MeshMerger.sphere(0.03, 6, 4), steel, Vector3(0, -0.17, 0))
			tip = Vector3(0, 1.32, 0)
		"pike", "spear":
			var length := 3.6 if kind == "pike" else 2.0
			w.add_part(MeshMerger.cyl(0.018, 0.02, length, 6), wood, Vector3(0, length * 0.5 - 0.9, 0))
			w.add_part(MeshMerger.cyl(0.0, 0.026, 0.28, 6), steel, Vector3(0, length - 0.9 + 0.13, 0))
			tip = Vector3(0, length - 0.9 + 0.27, 0)
		"ji":
			w.add_part(MeshMerger.cyl(0.018, 0.02, 2.4, 6), dark_wood, Vector3(0, 0.3, 0))
			w.add_part(MeshMerger.cyl(0.0, 0.024, 0.3, 6), steel, Vector3(0, 1.64, 0))
			w.add_part(MeshMerger.box(Vector3(0.22, 0.045, 0.01)), steel, Vector3(0.1, 1.45, 0), Vector3(0, 0, -8))
			w.add_part(MeshMerger.box(Vector3(0.02, 0.15, 0.02)), Mats.cloth(Color(0.7, 0.08, 0.06)), Vector3(0, 1.38, 0))
			tip = Vector3(0, 1.8, 0)
		"mace":
			w.add_part(MeshMerger.cyl(0.016, 0.018, 0.6, 6), wood, Vector3(0, 0.15, 0))
			w.add_part(MeshMerger.sphere(0.07, 10, 6), steel, Vector3(0, 0.48, 0))
			tip = Vector3(0, 0.52, 0)
		"axe":
			w.add_part(MeshMerger.cyl(0.016, 0.018, 0.75, 6), wood, Vector3(0, 0.22, 0))
			w.add_part(MeshMerger.box(Vector3(0.16, 0.12, 0.012)), steel, Vector3(0.08, 0.53, 0))
			w.add_part(MeshMerger.cyl(0.075, 0.075, 0.012, 10), steel, Vector3(0.15, 0.53, 0), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.1))
			tip = Vector3(0.17, 0.55, 0)
		"halberd":
			w.add_part(MeshMerger.cyl(0.02, 0.022, 2.1, 6), wood, Vector3(0, 0.25, 0))
			w.add_part(MeshMerger.box(Vector3(0.2, 0.2, 0.012)), steel, Vector3(0.09, 1.15, 0))
			w.add_part(MeshMerger.cyl(0.0, 0.025, 0.32, 6), steel, Vector3(0, 1.45, 0))
			w.add_part(MeshMerger.box(Vector3(0.12, 0.03, 0.01)), steel, Vector3(-0.08, 1.17, 0), Vector3(0, 0, -20))
			tip = Vector3(0, 1.6, 0)
		"musket":
			# Namlu -Z yönünde; köken tetik bölgesi
			w.add_part(MeshMerger.cyl(0.022, 0.026, 0.72, 8), wood, Vector3(0, -0.012, -0.36), Vector3(-90, 0, 0), Vector3(0.85, 1.0, 1.2))
			w.add_part(MeshMerger.cyl(0.026, 0.05, 0.34, 6), wood, Vector3(0, -0.04, 0.15), Vector3(-80, 0, 0), Vector3(0.75, 1.0, 1.5))
			w.add_part(MeshMerger.cyl(0.011, 0.014, 1.05, 10), iron, Vector3(0, 0.015, -0.5), Vector3(-90, 0, 0))
			w.add_part(MeshMerger.cyl(0.015, 0.015, 0.03, 10), brass, Vector3(0, 0.015, -1.0), Vector3(-90, 0, 0))
			w.add_part(MeshMerger.box(Vector3(0.012, 0.03, 0.1)), iron, Vector3(0.022, 0.01, -0.02))
			tip = Vector3(0, 0.015, -1.03)
		"pistol":
			w.add_part(MeshMerger.cyl(0.011, 0.014, 0.3, 10), iron, Vector3(0, 0.03, -0.14), Vector3(-90, 0, 0))
			w.add_part(MeshMerger.box(Vector3(0.035, 0.045, 0.24)), wood, Vector3(0, 0.0, -0.08))
			w.add_part(MeshMerger.box(Vector3(0.035, 0.12, 0.05)), wood, Vector3(0, -0.06, 0.05), Vector3(28, 0, 0))
			w.add_part(MeshMerger.sphere(0.03, 8, 5), brass, Vector3(0, -0.12, 0.08))
			tip = Vector3(0, 0.03, -0.3)
		"crossbow":
			w.add_part(MeshMerger.box(Vector3(0.045, 0.05, 0.75)), wood, Vector3(0, 0.0, -0.18))
			w.add_part(MeshMerger.box(Vector3(0.04, 0.1, 0.12)), wood, Vector3(0, -0.05, 0.18), Vector3(15, 0, 0))
			w.add_part(MeshMerger.box(Vector3(0.7, 0.03, 0.04)), steel, Vector3(0, 0.02, -0.5))
			w.add_part(MeshMerger.cyl(0.003, 0.003, 0.66, 4), Mats.plain(Color(0.8, 0.75, 0.65)), Vector3(0, 0.03, -0.38), Vector3(0, 0, 90))
			w.add_part(MeshMerger.box(Vector3(0.05, 0.08, 0.04)), iron, Vector3(0, -0.04, -0.58))
			tip = Vector3(0, 0.04, -0.55)
		"bow":
			# Dikey yay: tutamak kökte, uçlar ±Y, kiriş +Z tarafında
			var horn := Mats.leather(Color(0.25, 0.14, 0.07))
			var lac := Mats.leather(Color(0.5, 0.15, 0.08))
			for sgn in [1.0, -1.0]:
				var p := Vector3.ZERO
				var a := 0.0
				for i in 7:
					a += (7.0 if i < 5 else -26.0)
					var d := Vector3(0, sgn * cos(deg_to_rad(a)), -sin(deg_to_rad(a)))
					var seg_len := 0.085
					WeaponModelBuilder._seg(w, MeshMerger.cyl(0.012 - i * 0.001, 0.014 - i * 0.001, seg_len + 0.006, 6), lac if i % 2 == 0 else horn, p, p + d * seg_len, Vector2(1.3, 0.8))
					p += d * seg_len
				_bow_tip = Vector3(0, abs(p.y), p.z)
			w.add_part(MeshMerger.cyl(0.02, 0.02, 0.1, 8), grip, Vector3.ZERO)
			tip = Vector3(0, 0, -0.75)
		"javelin":
			w.add_part(MeshMerger.cyl(0.011, 0.013, 1.5, 6), wood, Vector3(0, 0, -0.05), Vector3(-90, 0, 0))
			w.add_part(MeshMerger.cyl(0.0, 0.02, 0.22, 4), steel, Vector3(0, 0, -0.9), Vector3(-90, 0, 0))
			tip = Vector3(0, 0, -1.0)
	return [w.build(), tip]


# ================================================================= ANİMASYON
func set_run_speed(v: float) -> void:
	run_speed = v


const ATTACK_TIME := 0.8


static func _ease_out(x: float) -> float:
	x = clamp(x, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x)


static func _ease_in(x: float) -> float:
	x = clamp(x, 0.0, 1.0)
	return x * x * x


static func _smooth(x: float) -> float:
	x = clamp(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func play_attack() -> void:
	if _attack_t < 0.0:
		_attack_t = 0.0
		_attack_dir = -_attack_dir


func flinch(side: float) -> void:
	_flinch = 1.0
	_flinch_side = side


func die(backward: bool = true, side: float = 0.0) -> void:
	_dead = true
	_death_t = 0.0
	_death_dir = 1.0 if backward else -1.0
	_death_side = side


## Yaralı asker ayağa kalkar.
func revive() -> void:
	_dead = false
	_death_t = 0.0
	rotation.x = 0.0
	rotation.z = 0.0


## Ciridi fırlatma hareketi.
func play_throw() -> void:
	throw_t = 0.0


## Kafadan vurulunca miğfer fırlar.
func pop_helmet(push_dir: Vector3) -> void:
	if helmet == null or not is_inside_tree():
		return
	var world := get_tree().current_scene
	if world == null:
		return
	var xf := helmet.global_transform
	helmet.get_parent().remove_child(helmet)
	world.add_child(helmet)
	helmet.global_transform = xf
	var start := helmet.global_position
	var land := start + push_dir.normalized() * 1.6 + Vector3(randf_range(-0.4, 0.4), 0, 0)
	land.y = 0.08
	var h := helmet
	helmet = null
	var peak := (start + land) * 0.5 + Vector3(0, 0.9, 0)
	var arc := func(t: float) -> void:
		if is_instance_valid(h):
			h.global_position = start.lerp(peak, t).lerp(peak.lerp(land, t), t)
	var tw := h.create_tween().set_parallel(true)
	tw.tween_method(arc, 0.0, 1.0, 0.75)
	tw.tween_property(h, "rotation", h.rotation + Vector3(randf_range(3, 6), randf_range(-2, 2), randf_range(-3, 3)), 0.75)
	tw.chain().tween_interval(5.0)
	tw.chain().tween_callback(h.queue_free)


func _process(delta: float) -> void:
	_process_anim(delta)
	_sync_real()


func _process_anim(delta: float) -> void:
	if _dead:
		_animate_death(delta)
		return
	var b := bones
	var spd := run_speed
	if external_phase >= 0.0:
		_phase = external_phase
	else:
		_phase += delta * (spd * 1.55 + 1.5)
	var run_amt: float = clamp(spd / 4.0, 0.0, 1.0)
	var p := _phase

	# Bacaklar
	if mounted:
		b.leg_l.rotation = Vector3(1.3, 0, -0.38)
		b.leg_r.rotation = Vector3(1.3, 0, 0.38)
		b.shin_l.rotation.x = -1.6
		b.shin_r.rotation.x = -1.6
		b.hips.position.y = 0.95
		b.hips.rotation = Vector3.ZERO
		run_amt *= 0.35
	else:
		# Koşu döngüsü: öne giden bacakta diz kalkar, arkadaki bacak itiş yapar
		var sl := sin(p)
		var sr := sin(p + PI)
		b.leg_l.rotation.x = (sl * 0.72 + max(0.0, sl) * 0.18) * run_amt
		b.leg_r.rotation.x = (sr * 0.72 + max(0.0, sr) * 0.18) * run_amt
		b.shin_l.rotation.x = -(max(0.0, sin(p - 1.1)) * 1.45 + 0.1) * run_amt
		b.shin_r.rotation.x = -(max(0.0, sin(p + PI - 1.1)) * 1.45 + 0.1) * run_amt
		b.leg_l.rotation.z = -0.04 * run_amt
		b.leg_r.rotation.z = 0.04 * run_amt
		b.hips.position.y = 0.95 - 0.06 * run_amt + abs(cos(p)) * 0.07 * run_amt
		b.hips.rotation = Vector3(0, sin(p) * 0.12 * run_amt, sin(p * 2.0) * 0.025 * run_amt)

	# Gövde
	_idle_t += delta
	var breathe := sin(_idle_t * 2.0) * 0.015
	var steady := 1.0 - aim * 0.7 if upper_mode != "" else 1.0
	b.spine.rotation = Vector3((-0.2 * run_amt + breathe) * steady + (-0.12 if mounted else 0.0), sin(p) * 0.14 * run_amt * steady, 0.0)
	b.head.rotation = Vector3(0.12 * run_amt * steady, -sin(p) * 0.1 * run_amt * steady, 0.0)

	if upper_mode == "":
		# Sol kol: koşarken sallanır
		b.arm_l.rotation = Vector3(sin(p) * -0.7 * run_amt + 0.1, 0, 0.12)
		b.forearm_l.rotation = Vector3(0.6 + 0.4 * run_amt, 0, 0)
		if mounted:
			b.arm_l.rotation = Vector3(0.45, 0, 0.2)
			b.forearm_l.rotation = Vector3(1.1, 0, 0)

		# Sağ kol: silahı taşır
		var carry := _carry_pose()
		b.arm_r.rotation = carry[0] + Vector3(sin(p + PI) * 0.12 * run_amt, 0, 0)
		b.forearm_r.rotation = carry[1]
		weapon_node.rotation = carry[2] + _grip

		# Saldırı: gerçekçi çapraz kesik – hazırlık (kılıç omuz arkasına), hızlı vuruş
		# (gövde döner, kol çaprazlama iner, bilek kırılır), sonra yumuşak toparlanma.
		if _attack_t >= 0.0:
			_attack_t += delta
			var t: float = _attack_t / ATTACK_TIME
			if t >= 1.0:
				_attack_t = -1.0
			else:
				var d := _attack_dir
				# anahtar pozlar: [kol, önkol, silah, gövde-dönüş, gövde-eğilme]
				# d=1: sağ omuzdan sol kalçaya çapraz kesik; d=-1: sol omuzdan sağa ters kesik
				var wind_arm := Vector3(2.3, 0.2, 0.95) if d > 0 else Vector3(1.55, -0.3, -0.85)
				var wind_fore := Vector3(1.6, 0, 0) if d > 0 else Vector3(1.9, 0, 0)
				var wind_wpn := Vector3(1.05, 0.0, 0.25) if d > 0 else Vector3(1.25, 0.0, 0.7)
				var hit_arm := Vector3(0.55, -0.2, -0.75) if d > 0 else Vector3(0.85, 0.2, 1.0)
				var hit_fore := Vector3(0.35, 0, 0) if d > 0 else Vector3(0.2, 0, 0)
				var hit_wpn := Vector3(-0.7, 0.0, -0.35) if d > 0 else Vector3(-1.15, 0.0, 0.35)
				var w: float
				var arm: Vector3
				var fore: Vector3
				var wpn: Vector3
				var twist: float
				var lean: float
				if t < 0.38:
					w = _ease_out(t / 0.38)
					arm = carry[0].lerp(wind_arm, w); fore = carry[1].lerp(wind_fore, w); wpn = carry[2].lerp(wind_wpn, w)
					twist = -0.45 * d * w; lean = 0.06 * w
				elif t < 0.6:
					w = _ease_in((t - 0.38) / 0.22)
					arm = wind_arm.lerp(hit_arm, w); fore = wind_fore.lerp(hit_fore, w); wpn = wind_wpn.lerp(hit_wpn, w)
					twist = lerp(-0.45 * d, 0.55 * d, w); lean = lerp(0.06, -0.28, w)
				else:
					w = _smooth((t - 0.6) / 0.4)
					arm = hit_arm.lerp(carry[0], w); fore = hit_fore.lerp(carry[1], w); wpn = hit_wpn.lerp(carry[2], w)
					twist = 0.55 * d * (1.0 - w); lean = -0.28 * (1.0 - w)
				b.arm_r.rotation = arm
				b.forearm_r.rotation = fore
				weapon_node.rotation = wpn + _grip
				b.spine.rotation.y += twist
				b.spine.rotation.x += lean
				b.head.rotation.y -= twist * 0.6   # baş hedefe bakmaya devam eder
				# sol kol dengeler: vuruşta karşı yöne açılır
				b.arm_l.rotation = b.arm_l.rotation.lerp(Vector3(0.7, 0, 0.55 + 0.25 * d), 0.6 * sin(t * PI))
				b.forearm_l.rotation.x = lerp(b.forearm_l.rotation.x, 1.3, 0.6 * sin(t * PI))
	else:
		_pose_ranged(delta, p, run_amt)

	# Vurulma sarsıntısı
	if _flinch > 0.0:
		_flinch = max(0.0, _flinch - delta * 3.5)
		var f := _flinch * _flinch
		b.spine.rotation.x += f * 0.7
		b.spine.rotation.z += f * 0.35 * _flinch_side
		b.head.rotation.x += f * 0.5
		b.arm_l.rotation.z += f * 0.6
		b.arm_r.rotation.z -= f * 0.4


## [kol, önkol, silah] dönüşleri – silah türüne göre taşıma pozu.
func _carry_pose() -> Array:
	match weapon_kind:
		"pike", "spear", "halberd", "ji":
			return [Vector3(0.35, 0, -0.1), Vector3(0.9, 0, 0), Vector3(-1.05, 0, 0)]
		"zweihander":
			return [Vector3(0.5, 0, -0.25), Vector3(1.2, 0, 0), Vector3(-0.6, 0, 0.3)]
		_:
			return [Vector3(0.45, 0, -0.08), Vector3(1.0, 0, 0), Vector3(-0.35, 0, 0)]


static func _arm(b: Node3D, f: Node3D, v: Vector3) -> void:
	b.rotation = Vector3(v.x, 0, v.y)
	f.rotation = Vector3(v.z, 0, 0)


## Tüfek / arbalet / yay / tabanca / cirit pozları.
## Kol değerleri: (omuz öne-arkaya, omuz yana, dirsek bükümü)
func _pose_ranged(delta: float, p: float, run_amt: float) -> void:
	var b := bones
	kick = move_toward(kick, 0.0, delta * 5.0)
	var sway := Vector3(sin(p) * 0.05, 0, 0) * run_amt * (1.0 - aim * 0.8)
	var r_arm := Vector3.ZERO
	var l_arm := Vector3.ZERO
	var mpos := Vector3.ZERO
	var mrot := Vector3.ZERO
	var rl := clampf(reload_t, 0.0, 1.0)
	var rel: float = sin(rl * PI) if reload_t >= 0.0 else 0.0
	rel = clampf(rel * 1.6, 0.0, 1.0)
	match upper_mode:
		"musket", "crossbow":
			mpos = Vector3(-0.02, -0.2, -0.24).lerp(Vector3(0.1, 0.04, -0.12), aim)
			mrot = Vector3(0.55, -0.35, 0.9).lerp(Vector3(0.0, 0.0, 0.0), aim)
			r_arm = Vector3(0.45, 0.35, 1.5).lerp(Vector3(0.75, 0.55, 1.65), aim)
			l_arm = Vector3(0.85, 0.5, 1.15).lerp(Vector3(1.35, 0.55, 0.35), aim)
			if rel > 0.0:
				if upper_mode == "musket":
					mpos = mpos.lerp(Vector3(0.02, -0.28, -0.26), rel)
					mrot = mrot.lerp(Vector3(1.45, 0.0, 0.1), rel)
					l_arm = l_arm.lerp(Vector3(0.8, 0.45, 1.1), rel)
					var stroke := sin(rl * TAU * 2.5)
					r_arm = r_arm.lerp(Vector3(2.0 + stroke * 0.45, 0.25, 0.4 + stroke * 0.3), rel)
				else:
					mpos = mpos.lerp(Vector3(0.0, -0.36, -0.32), rel)
					mrot = mrot.lerp(Vector3(-1.15, 0.0, 0.0), rel)
					l_arm = l_arm.lerp(Vector3(0.85, 0.45, 1.0), rel)
					var crank := rl * TAU * 3.0
					r_arm = r_arm.lerp(Vector3(0.95 + sin(crank) * 0.25, 0.35 + cos(crank) * 0.15, 1.3), rel)
			if _ramrod:
				_ramrod.visible = reload_t > 0.12 and reload_t < 0.88
				if _ramrod.visible:
					var depth: float = 0.5 + 0.5 * sin(rl * TAU * 2.5)
					_ramrod.rotation = Vector3(-PI * 0.5, 0, 0)
					_ramrod.position = Vector3(0, 0.02, -1.0 - 0.45 + depth * 0.4)
			if _ammo_vis:
				_ammo_vis.visible = loaded
			mrot.x -= kick * 0.25
			mpos.z += kick * 0.06
		"bow":
			mpos = Vector3(-0.2, -0.28, -0.2).lerp(Vector3(-0.05, 0.06, -0.52), aim)
			mrot = Vector3(0.25, 0.0, 0.6).lerp(Vector3(0.0, 0.0, 0.12), aim)
			l_arm = Vector3(0.5, 0.25, 0.9).lerp(Vector3(1.5, 0.18, 0.05), aim)
			var full := Vector3(1.28, 0.7, 2.3)
			var rest := Vector3(1.45, 0.35, 0.4)
			var drawn := rest.lerp(full, draw_amt)
			var br := bow_release
			if br < 1.0 and aim > 0.5:
				# bırakış sonrası: el kulağın arkasına savrulur, sadaktan ok alır, kirişe döner
				var follow := Vector3(1.2, 0.95, 2.75)
				var quiver := Vector3(2.65, 0.5, 1.55)
				if br < 0.15:
					drawn = full.lerp(follow, _ease_out(br / 0.15))
				elif br < 0.42:
					drawn = follow.lerp(quiver, _smooth((br - 0.15) / 0.27))
				elif br < 0.58:
					drawn = quiver.lerp(rest, _smooth((br - 0.42) / 0.16))
			r_arm = Vector3(0.5, 0.2, 1.0).lerp(drawn, aim)
			if rel > 0.0:
				r_arm = r_arm.lerp(Vector3(2.7, 0.55, 1.7), rel)
			_update_bow_string(draw_amt * aim)
		"pistol":
			r_arm = Vector3(0.4, 0.15, 1.0).lerp(Vector3(1.5, 0.06, 0.03), aim)
			r_arm.x += kick * 0.35
			l_arm = Vector3(sin(p) * -0.5 * run_amt + 0.1, 0.12, 0.7)
			if rel > 0.0:
				r_arm = r_arm.lerp(Vector3(0.9, 0.25, 1.2), rel)
				l_arm = l_arm.lerp(Vector3(0.95, 0.5, 1.0), rel)
		"javelin":
			mpos = Vector3(0.22, -0.1, -0.12).lerp(Vector3(0.26, 0.32, 0.1), aim)
			mrot = Vector3(1.0, 0.0, 0.0).lerp(Vector3(-0.12, 0.0, 0.0), aim)
			r_arm = Vector3(0.45, 0.2, 1.2).lerp(Vector3(2.75, 0.35, 0.85), aim)
			l_arm = Vector3(0.4, 0.2, 0.8).lerp(Vector3(1.2, 0.3, 0.2), aim)
			if throw_t >= 0.0:
				throw_t += delta / 0.35
				var th: float = clampf(throw_t, 0.0, 1.0)
				var k := sin(th * PI * 0.5)
				r_arm = r_arm.lerp(Vector3(1.05, 0.2, 0.1), k)
				mpos = mpos.lerp(Vector3(0.15, 0.2, -0.6), k)
				if throw_t >= 1.0:
					throw_t = -1.0
			if _ammo_vis:
				_ammo_vis.visible = loaded
			if rel > 0.0:
				r_arm = r_arm.lerp(Vector3(2.4, 0.6, 1.8), rel)
	if mounted and aim < 0.5 and upper_mode != "pistol":
		l_arm = l_arm.lerp(Vector3(0.45, 0.2, 1.1), 1.0 - aim)
	_arm(b.arm_r, b.forearm_r, r_arm + sway)
	_arm(b.arm_l, b.forearm_l, l_arm - sway)
	if upper_mode != "pistol":
		_mount.position = mpos
		_mount.rotation = mrot


func _update_bow_string(d: float) -> void:
	if _bow_string.size() < 2:
		return
	var nock := Vector3(0, 0, 0.05 + d * 0.42)
	var tips := [Vector3(0, _bow_tip.y, _bow_tip.z + 0.02), Vector3(0, -_bow_tip.y, _bow_tip.z + 0.02)]
	for i in 2:
		var a: Vector3 = tips[i]
		var dir: Vector3 = nock - a
		var l: float = dir.length()
		var y: Vector3 = dir / max(l, 0.001)
		var ref := Vector3.RIGHT
		var x: Vector3 = y.cross(ref).normalized()
		var z: Vector3 = x.cross(y).normalized()
		_bow_string[i].transform = Transform3D(Basis(x, y * l, z), (a + nock) * 0.5)
	if _bow_arrow:
		_bow_arrow.visible = loaded
		_bow_arrow.position = Vector3(0.012, 0.0, nock.z)


func _animate_death(delta: float) -> void:
	_death_t += delta
	var t: float = clamp(_death_t / 0.62, 0.0, 1.0)
	var e := t * t * (3.0 - 2.0 * t)
	var fall := ease(t, 2.2)  # hızlanarak düşer
	rotation.x = 1.5 * _death_dir * fall
	rotation.z = _death_side * 0.4 * fall
	var b := bones
	b.hips.position.y = 0.95 - 0.12 * e
	b.leg_l.rotation.x = lerp(b.leg_l.rotation.x, -0.35 * _death_dir, e * 0.2)
	b.leg_r.rotation.x = lerp(b.leg_r.rotation.x, 0.2 * _death_dir, e * 0.2)
	b.shin_l.rotation.x = lerp(b.shin_l.rotation.x, -0.6, e * 0.2)
	b.shin_r.rotation.x = lerp(b.shin_r.rotation.x, -0.2, e * 0.2)
	b.arm_l.rotation = b.arm_l.rotation.lerp(Vector3(2.4 * _death_dir, 0, 0.6), e * 0.15)
	b.arm_r.rotation = b.arm_r.rotation.lerp(Vector3(2.0 * _death_dir, 0, -0.7), e * 0.15)
	b.spine.rotation.x = lerp(b.spine.rotation.x, 0.25 * _death_dir, e * 0.2)
	b.head.rotation.x = lerp(b.head.rotation.x, 0.5 * _death_dir, e * 0.2)
	# Yere çarpınca hafif sekme
	if t >= 1.0 and _death_t < 0.8:
		rotation.x = 1.5 * _death_dir - sin((_death_t - 0.62) / 0.18 * PI) * 0.06 * _death_dir
