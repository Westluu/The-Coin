class_name Kit
## Helpers for placing Kenney models (models/<pack>/<name>.glb, CC0) and for
## making the flat-shaded materials the hand-built pieces use, so both match.

const FLAT := preload("res://flat.gdshader")

static var _cache := {}
static var _materials := {}


## Puts a copy of models/<path>.glb under parent. path is "pack/name".
static func spawn(path: String, parent: Node, pos := Vector3.ZERO, turn_deg := 0.0, size := 1.0) -> Node3D:
	if not _cache.has(path):
		_cache[path] = load("res://models/%s.glb" % path)
	var node: Node3D = _cache[path].instantiate()
	node.position = pos
	node.rotation_degrees.y = turn_deg
	node.scale = Vector3.ONE * size
	parent.add_child(node)
	return node


## A matte, faceted material, the look of the Kenney models. Shared: use
## mat_own() for a part that flashes on its own.
static func mat(color: Color, glow := 0.0) -> ShaderMaterial:
	var key := "%s/%s" % [color.to_html(), glow]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = FLAT
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("glow", glow)
	_materials[key] = m
	return m


## A MeshInstance3D with the given mesh and colour under parent.
static func part(parent: Node, mesh: Mesh, color: Color, pos := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, glow)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func ball(r: float, rings := 6, segments := 10) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.rings = rings
	m.radial_segments = segments
	return m


static func tube(r: float, h: float, segments := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = segments
	m.rings = 1
	return m


static func capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 10
	m.rings = 3
	return m


## Like mat() but a copy of its own, for parts that flash when hit.
static func mat_own(color: Color, glow := 0.0) -> ShaderMaterial:
	return mat(color, glow).duplicate()
