class_name Humanoid
extends Node3D
## İskeletli (kemikli) insan modeli + kodla çalışan animasyonlar.
## Koşu, saldırı, vurulma sarsıntısı, ölüm düşüşü ve miğfer fırlaması burada.
##
## ÖNEMLİ: Bu prototip modeli parçalardan oluşan "yer tutucu"dur.
## İleride gerçekçi rigged (.glb) asker modelleri geldiğinde sadece bu dosya
## değişecek; Enemy scripti aynı fonksiyonları (set_run_speed, play_attack,
## flinch, die, pop_helmet) çağırmaya devam edecek.

const OUTFITS := ["landsknecht", "light", "veteran", "armored", "officer"]
const OTTOMAN := ["sipahi", "yeniceri", "corbaci", "aga"]

var bones: Dictionary = {}
var helmet: MeshInstance3D
var weapon_node: Node3D
var weapon_kind := "sword"

var run_speed := 0.0
var _phase := 0.0
var _attack_t := -1.0
var _flinch := 0.0
var _flinch_side := 0.0
var _dead := false
var _death_t := 0.0
var _death_dir := 1.0
var _death_side := 0.0
var _idle_t := 0.0

var _rng: RandomNumberGenerator


# ================================================================= KURULUM
func build(outfit: String, rng: RandomNumberGenerator, weapon_override: String = "") -> void:
	_rng = rng
	var ottoman := outfit in OTTOMAN
	_phase = rng.randf() * TAU
	_make_bones()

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

	_build_weapon(outfit, steel, weapon_override)

	# Boy ve yapı çeşitliliği (düşmanlar birbirinin aynısı olmasın)
	var s := _rng.randf_range(0.94, 1.06)
	if armored:
		s *= 1.05
	scale = Vector3(s * _rng.randf_range(0.97, 1.05), s, s)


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
	return mi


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


func _build_weapon(outfit: String, steel: Material, override: String = "") -> void:
	if override != "":
		weapon_kind = override
	else:
		_pick_weapon(outfit)
	_make_weapon_mesh(steel)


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


func _make_weapon_mesh(steel: Material) -> void:
	var wood := Mats.wood(Color(0.35, 0.23, 0.13))
	var grip := Mats.leather(Color(0.15, 0.09, 0.05))
	var brass := Mats.metal(Color(0.7, 0.55, 0.3), 0.4)
	var w := MeshMerger.new()
	match weapon_kind:
		"sword":
			w.add_part(MeshMerger.cyl(0.016, 0.016, 0.13, 6), grip, Vector3(0, 0.0, 0))
			w.add_part(MeshMerger.box(Vector3(0.2, 0.02, 0.025)), brass, Vector3(0, 0.07, 0))
			w.add_part(MeshMerger.box(Vector3(0.045, 0.78, 0.008)), steel, Vector3(0, 0.47, 0))
			w.add_part(MeshMerger.sphere(0.024, 6, 4), brass, Vector3(0, -0.075, 0))
		"zweihander":
			w.add_part(MeshMerger.cyl(0.018, 0.018, 0.32, 6), grip, Vector3(0, 0.0, 0))
			w.add_part(MeshMerger.box(Vector3(0.36, 0.025, 0.03)), steel, Vector3(0, 0.17, 0))
			w.add_part(MeshMerger.box(Vector3(0.055, 1.15, 0.01)), steel, Vector3(0, 0.75, 0))
			w.add_part(MeshMerger.sphere(0.03, 6, 4), steel, Vector3(0, -0.17, 0))
		"pike", "spear":
			var length := 3.6 if weapon_kind == "pike" else 2.0
			w.add_part(MeshMerger.cyl(0.018, 0.02, length, 6), wood, Vector3(0, length * 0.5 - 0.9, 0))
			w.add_part(MeshMerger.cyl(0.0, 0.026, 0.28, 6), steel, Vector3(0, length - 0.9 + 0.13, 0))
		"mace":
			w.add_part(MeshMerger.cyl(0.016, 0.018, 0.6, 6), wood, Vector3(0, 0.15, 0))
			w.add_part(MeshMerger.sphere(0.07, 10, 6), steel, Vector3(0, 0.48, 0))
		"halberd":
			w.add_part(MeshMerger.cyl(0.02, 0.022, 2.1, 6), wood, Vector3(0, 0.25, 0))
			w.add_part(MeshMerger.box(Vector3(0.2, 0.2, 0.012)), steel, Vector3(0.09, 1.15, 0))
			w.add_part(MeshMerger.cyl(0.0, 0.025, 0.32, 6), steel, Vector3(0, 1.45, 0))
			w.add_part(MeshMerger.box(Vector3(0.12, 0.03, 0.01)), steel, Vector3(-0.08, 1.17, 0), Vector3(0, 0, -20))
	weapon_node = Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = w.build()
	weapon_node.add_child(mi)
	weapon_node.position = Vector3(0, -0.3, -0.01)
	bones["forearm_r"].add_child(weapon_node)


# ================================================================= ANİMASYON
func set_run_speed(v: float) -> void:
	run_speed = v


func play_attack() -> void:
	if _attack_t < 0.0:
		_attack_t = 0.0


func flinch(side: float) -> void:
	_flinch = 1.0
	_flinch_side = side


func die(backward: bool = true, side: float = 0.0) -> void:
	_dead = true
	_death_t = 0.0
	_death_dir = 1.0 if backward else -1.0
	_death_side = side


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
	if _dead:
		_animate_death(delta)
		return
	var b := bones
	var spd := run_speed
	_phase += delta * (spd * 1.55 + 1.5)
	var run_amt: float = clamp(spd / 4.0, 0.0, 1.0)
	var p := _phase

	# Bacaklar
	b.leg_l.rotation.x = sin(p) * 0.8 * run_amt
	b.leg_r.rotation.x = sin(p + PI) * 0.8 * run_amt
	b.shin_l.rotation.x = -(max(0.0, sin(p - 1.3)) * 1.3 + 0.08) * run_amt
	b.shin_r.rotation.x = -(max(0.0, sin(p + PI - 1.3)) * 1.3 + 0.08) * run_amt
	b.hips.position.y = 0.95 - 0.05 * run_amt + abs(cos(p)) * 0.06 * run_amt

	# Gövde
	_idle_t += delta
	var breathe := sin(_idle_t * 2.0) * 0.015
	b.spine.rotation = Vector3(-0.2 * run_amt + breathe, sin(p) * 0.14 * run_amt, 0.0)
	b.head.rotation = Vector3(0.12 * run_amt, -sin(p) * 0.1 * run_amt, 0.0)

	# Sol kol: koşarken sallanır
	b.arm_l.rotation = Vector3(sin(p) * -0.7 * run_amt + 0.1, 0, 0.12)
	b.forearm_l.rotation = Vector3(0.6 + 0.4 * run_amt, 0, 0)

	# Sağ kol: silahı taşır
	var carry := _carry_pose()
	b.arm_r.rotation = carry[0] + Vector3(sin(p + PI) * 0.12 * run_amt, 0, 0)
	b.forearm_r.rotation = carry[1]
	weapon_node.rotation = carry[2]

	# Saldırı
	if _attack_t >= 0.0:
		_attack_t += delta
		var t: float = _attack_t / 0.55
		if t >= 1.0:
			_attack_t = -1.0
		else:
			var raise: float = sin(min(t / 0.45, 1.0) * PI * 0.5)
			var strike: float = clamp((t - 0.45) / 0.3, 0.0, 1.0)
			b.arm_r.rotation.x = lerp(carry[0].x, 2.7, raise) - strike * 2.9
			b.arm_r.rotation.z = -0.2
			b.forearm_r.rotation.x = lerp(0.3, 0.9, strike)
			b.spine.rotation.x += -0.25 * strike
			b.spine.rotation.y += -0.3 * strike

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
		"pike", "spear", "halberd":
			return [Vector3(0.35, 0, -0.1), Vector3(0.9, 0, 0), Vector3(-1.05, 0, 0)]
		"zweihander":
			return [Vector3(0.5, 0, -0.25), Vector3(1.2, 0, 0), Vector3(-0.6, 0, 0.3)]
		_:
			return [Vector3(0.45, 0, -0.08), Vector3(1.0, 0, 0), Vector3(-0.35, 0, 0)]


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
