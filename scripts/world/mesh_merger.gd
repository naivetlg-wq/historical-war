class_name MeshMerger
extends RefCounted
## Birçok küçük parçayı (silindir, küre, kutu) tek bir modelde birleştirir.
## Aynı malzemeli parçalar tek yüzeyde toplanır → mobilde çok daha az çizim çağrısı.

var _tools: Dictionary = {}
var _mats: Dictionary = {}
var _order: Array = []


func add(mesh: Mesh, xform: Transform3D, mat: Material) -> void:
	var key := mat.get_instance_id()
	if not _tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = st
		_mats[key] = mat
		_order.append(key)
	var tool: SurfaceTool = _tools[key]
	for s in mesh.get_surface_count():
		tool.append_from(mesh, s, xform)


## Kısayol: konum, dönüş (derece) ve ölçekle parça ekler.
func add_part(mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	var b := Basis.from_euler(rot_deg * (PI / 180.0)).scaled(scl)
	add(mesh, Transform3D(b, pos), mat)


func is_empty() -> bool:
	return _order.is_empty()


func build() -> ArrayMesh:
	var am := ArrayMesh.new()
	for key in _order:
		var st: SurfaceTool = _tools[key]
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, _mats[key])
	return am


# ---------------------------------------------------------------- Hazır şekiller
static var _mesh_cache: Dictionary = {}


static func cyl(top_r: float, bottom_r: float, h: float, segs: int = 10) -> CylinderMesh:
	var k := "c%s_%s_%s_%s" % [top_r, bottom_r, h, segs]
	if not _mesh_cache.has(k):
		var m := CylinderMesh.new()
		m.top_radius = top_r
		m.bottom_radius = bottom_r
		m.height = h
		m.radial_segments = segs
		m.rings = 1
		_mesh_cache[k] = m
	return _mesh_cache[k]


static func sphere(r: float, segs: int = 12, rings: int = 7, hemi: bool = false) -> SphereMesh:
	var k := "s%s_%s_%s_%s" % [r, segs, rings, hemi]
	if not _mesh_cache.has(k):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * (1.0 if hemi else 2.0)
		m.radial_segments = segs
		m.rings = rings
		m.is_hemisphere = hemi
		_mesh_cache[k] = m
	return _mesh_cache[k]


static func box(size: Vector3) -> BoxMesh:
	var k := "b%s" % size
	if not _mesh_cache.has(k):
		var m := BoxMesh.new()
		m.size = size
		_mesh_cache[k] = m
	return _mesh_cache[k]


static func capsule(r: float, h: float, segs: int = 10) -> CapsuleMesh:
	var k := "k%s_%s_%s" % [r, h, segs]
	if not _mesh_cache.has(k):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = max(h, r * 2.0)
		m.radial_segments = segs
		m.rings = 4
		_mesh_cache[k] = m
	return _mesh_cache[k]


static func torus(inner: float, outer: float, segs: int = 16) -> TorusMesh:
	var k := "t%s_%s_%s" % [inner, outer, segs]
	if not _mesh_cache.has(k):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = segs
		m.ring_segments = 6
		_mesh_cache[k] = m
	return _mesh_cache[k]
