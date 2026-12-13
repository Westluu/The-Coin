class_name Shapes
## Simple shapes for things built in code (Bubbles, the glove, the bots),
## flat-shaded so they match the Kenney models.

const FLAT := preload("res://art/shaders/flat.gdshader")

static var _materials := {}


## A shared matte, faceted material. Use own() for a part that flashes alone.
static func mat(color: Color, glow := 0.0) -> ShaderMaterial:
	var key := "%s/%s" % [color.to_html(), glow]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = FLAT
		m.set_shader_parameter("albedo", color)
		m.set_shader_parameter("glow", glow)
		_materials[key] = m
	return _materials[key]


## A material of its own (its "flash" can be set without touching others).
static func own(color: Color, glow := 0.0) -> ShaderMaterial:
	return mat(color, glow).duplicate()


## A MeshInstance3D with the mesh and colour under parent.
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


static func ring(inner: float, outer: float, rings := 24, sides := 6) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = rings
	m.ring_segments = sides
	return m
