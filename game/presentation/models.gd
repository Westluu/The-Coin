class_name Models
## Places Kenney models (art/models/<pack>/<name>.glb, CC0). The packs use
## different scales, so callers pass a size; SIZES keeps the usual ones.

## Usual size for models used in more than one place.
const SIZES := {
	"platformer-kit/barrel": 1.5,
	"platformer-kit/crate": 1.5,
	"platformer-kit/crate-strong": 1.3,
	"platformer-kit/fence-straight": 2.4,
	"platformer-kit/fence-broken": 2.4,
	"platformer-kit/coin-gold": 1.3,
	"car-kit/wheel-dark": 1.1,
}

static var _cache := {}


static func scene(path: String) -> PackedScene:
	if not _cache.has(path):
		_cache[path] = load("res://art/models/%s.glb" % path)
	return _cache[path]


## A copy of the model under parent. size < 0 uses SIZES (or 1).
static func spawn(path: String, parent: Node, pos := Vector3.ZERO, turn_deg := 0.0, size := -1.0) -> Node3D:
	var node: Node3D = scene(path).instantiate()
	node.position = pos
	node.rotation_degrees.y = turn_deg
	node.scale = Vector3.ONE * (size if size > 0.0 else SIZES.get(path, 1.0))
	parent.add_child(node)
	return node
