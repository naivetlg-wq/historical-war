class_name Gulls
extends Node3D
## Sahil üstünde süzülen martılar (kumda gölgeleri görünür).

const COUNT := 10
var _birds: Array = []
var _t := 0.0


static func _gull_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color(0.96, 0.96, 0.94)
	var grey := Color(0.55, 0.56, 0.58)
	# gövde
	for tri in [[Vector3(0, 0, -0.32), Vector3(0.06, 0, 0.2), Vector3(-0.06, 0, 0.2)],
				[Vector3(0, 0.04, -0.3), Vector3(0.06, 0, 0.2), Vector3(-0.06, 0, 0.2)]]:
		for v in tri:
			st.set_color(white); st.set_uv(Vector2.ZERO); st.set_normal(Vector3.UP); st.add_vertex(v)
	# kanatlar (uçları gri), y ekseni etrafında çırpılır: köşelere "kanat" ağırlığı UV.x
	for s in [-1.0, 1.0]:
		var a := Vector3(0.0, 0.0, -0.08)
		var b := Vector3(0.0, 0.0, 0.1)
		var c := Vector3(0.45 * s, 0.0, 0.02)
		var d := Vector3(0.82 * s, 0.0, 0.12)
		for tri in [[a, b, c], [c, b, d]]:
			for v in tri:
				st.set_color(white.lerp(grey, clamp(absf(v.x) / 0.82, 0.0, 1.0) * 0.8))
				st.set_uv(Vector2(absf(v.x), 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	return st.commit()


func _ready() -> void:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float phase = 0.0;
instance uniform float flap_phase = 0.0;
void vertex() {
	float w = UV.x;
	float f = sin(TIME * 7.0 + flap_phase) * 0.6;
	VERTEX.y += f * w * w * 1.6 * sign(w);
	VERTEX.y += sin(TIME * 7.0 + flap_phase) * w * 0.35;
}
void fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 0.7; }
"""
	mat.shader = sh
	var mesh := _gull_mesh()
	var rng := RandomNumberGenerator.new(); rng.seed = 8
	for i in COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.set_instance_shader_parameter("flap_phase", rng.randf() * TAU)
		mi.scale = Vector3.ONE * rng.randf_range(1.6, 2.2)
		add_child(mi)
		_birds.append([mi, Vector3(rng.randf_range(-120, 140), rng.randf_range(9, 16), rng.randf_range(-120, -60)),
			rng.randf_range(12, 28), rng.randf() * TAU, rng.randf_range(0.12, 0.25) * (1 if rng.randf() < 0.5 else -1)])


func _process(delta: float) -> void:
	_t += delta
	for b in _birds:
		var mi: MeshInstance3D = b[0]
		var a: float = b[3] + _t * float(b[4])
		var c: Vector3 = b[1]
		var r: float = b[2]
		var p := c + Vector3(cos(a) * r, sin(_t * 0.5 + b[3]) * 1.2, sin(a) * r)
		var tangent := Vector3(-sin(a), 0, cos(a)) * signf(b[4])
		mi.position = p
		mi.look_at(p + tangent, Vector3.UP)
		mi.rotate_object_local(Vector3.FORWARD, 0.25 * signf(b[4]))
