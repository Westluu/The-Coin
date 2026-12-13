extends SceneTree
## One-off: builds world/yard.tscn (paving, fences, the mint machine and its
## conveyor, the delivery door, scrap heaps and props) from the low-poly
## prototype's layout. After the first run, world/yard.tscn is the source:
## move things in the editor. Running this again overwrites those edits.
##
##   godot --headless --path game -s tools/build_yard.gd

const HALF := Vector2(9.5, 6.0)   ## Half size of the paved yard.

var yard: Node3D
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 12
	yard = Node3D.new()
	yard.name = "Yard"
	_ground()
	_fences()
	_mint_machine()
	_delivery_door()
	_scrap()
	_props()
	for child in yard.get_children():
		_own(child)
	var packed := PackedScene.new()
	packed.pack(yard)
	ResourceSaver.save(packed, "res://world/yard.tscn")
	print("saved res://world/yard.tscn")
	yard.free()
	quit()


# Every node added must be owned by the root to be saved. Children inside a
# model's own scene stay owned by that scene.
func _own(node: Node) -> void:
	node.owner = yard
	if node.scene_file_path != "":
		return
	for child in node.get_children():
		_own(child)


func _add(path: String, pos: Vector3, turn := 0.0, size := -1.0, label := "") -> Node3D:
	var node := Models.spawn(path, yard, pos, turn, size)
	if label != "":
		node.name = label
	return node


func _ground() -> void:
	var plane := MeshInstance3D.new()
	plane.name = "Ground"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(60, 40)
	plane.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = load("res://art/shaders/ground.gdshader")
	m.set_shader_parameter("yard_half", HALF)
	plane.material_override = m
	yard.add_child(plane)
	# The floor, and an invisible fence that flying debris bounces off.
	var body := StaticBody3D.new()
	body.name = "Bounds"
	var floor_shape := CollisionShape3D.new()
	floor_shape.name = "Floor"
	floor_shape.shape = WorldBoundaryShape3D.new()
	body.add_child(floor_shape)
	var sides := {"Right": Vector3(HALF.x + 0.3, 0, 0), "Left": Vector3(-HALF.x - 0.3, 0, 0), "Back": Vector3(0, 0, -HALF.y - 0.3), "Front": Vector3(0, 0, HALF.y + 0.6)}
	for side: String in sides:
		var at: Vector3 = sides[side]
		var wall := CollisionShape3D.new()
		wall.name = side
		var b := BoxShape3D.new()
		b.size = Vector3(0.2 if at.x != 0.0 else 30.0, 4, 0.2 if at.z != 0.0 else 30.0)
		wall.shape = b
		wall.position = at + Vector3(0, 2, 0)
		body.add_child(wall)
	yard.add_child(body)


func _fences() -> void:
	var s := 2.4
	var x := -HALF.x
	while x < HALF.x - 0.1:
		if x < 3.0 or x > 7.0:   # the delivery door's wall fills this gap
			_add("platformer-kit/fence-straight", Vector3(x + s * 0.5, 0, -HALF.y - 0.85))
		x += s
	var z := -HALF.y
	while z < HALF.y - 1.0:
		var piece := "platformer-kit/fence-broken" if rng.randi() % 5 == 0 else "platformer-kit/fence-straight"
		_add(piece, Vector3(-HALF.x - 0.85, 0, z + s * 0.5), 90)
		_add(piece, Vector3(HALF.x + 0.85, 0, z + s * 0.5), -90)
		z += s


func _mint_machine() -> void:
	# The machine at the back left, facing the yard, with its conveyor reaching
	# out across the paving. Scrap swept onto the conveyor rides into it.
	var base := Vector3(-6.4, 0, -3.8)
	_add("factory-kit/machine-window", base, 0, 1.6, "MintMachine")
	_add("factory-kit/hopper-high-square", base + Vector3(0, 2.05, -0.1), 0, 1.0, "Hopper")
	_add("factory-kit/machine-connection-pipe", base + Vector3(-1.9, 0, 0), 0, 1.6)
	var cog := _add("factory-kit/cog-a", base + Vector3(1.05, 1.2, 0.2), 0, 0.8)
	cog.rotation_degrees = Vector3(90, 0, 0)
	_add("factory-kit/conveyor-long-sides", Vector3(base.x, 0, -1.6), 90, 1.0, "Conveyor1")
	_add("factory-kit/conveyor-long-sides", Vector3(base.x, 0, 0.4), 90, 1.0, "Conveyor2")
	var into := Marker3D.new()
	into.name = "ConveyorIn"      # where scrap enters the machine
	into.position = Vector3(base.x, 0.42, -2.5)
	yard.add_child(into)
	var out := Marker3D.new()
	out.name = "ConveyorEnd"      # the yard end, where scrap is swept on
	out.position = Vector3(base.x, 0.42, 1.2)
	yard.add_child(out)
	var coins := Marker3D.new()
	coins.name = "CoinChute"      # where minted coins come out
	coins.position = base + Vector3(1.6, 0.8, 0.9)
	yard.add_child(coins)
	for i in 4:
		_coin_stack(base + Vector3(1.6 + (i % 2) * 0.55, 0, 1.1 + (i / 2) * 0.55), 4 + rng.randi() % 5)


func _delivery_door() -> void:
	# The wall at the back right with a wide door, where orders come in.
	for i in 5:
		if i == 3:
			continue
		var piece := "factory-kit/structure-doorway-wide" if i == 2 else "factory-kit/structure-wall"
		var x := 3.2 + i * 1.0 + (0.5 if i >= 2 else 0.0)
		_add(piece, Vector3(x, 0, -HALF.y - 1.4), 0, 1.0, "DeliveryDoor" if i == 2 else "")
	_add("factory-kit/warning-orange", Vector3(6.0, 0.01, -4.6), 0, 1.0)


func _scrap() -> void:
	var car := _add("car-kit/sedan", Vector3(-2.4, 0.3, -5.0), 70, 1.1, "OldCar")
	car.rotation_degrees.z = 8
	_tyres(Vector3(-0.2, 0, -5.0), 3)
	_tyres(Vector3(0.5, 0, -4.7), 2)
	for p: Array in [["car-kit/debris-plate-b", Vector3(-3.6, 0, -4.4), 30], ["car-kit/debris-door", Vector3(-1.0, 0, -4.2), 70],
			["car-kit/debris-bumper", Vector3(1.3, 0, -5.0), -20], ["car-kit/debris-plate-small-b", Vector3(1.8, 0, -4.4), 10],
			["car-kit/debris-spoiler-a", Vector3(-3.0, 0, -3.9), 60]]:
		_add(p[0], p[1], p[2], 1.0)
	for c: Vector3 in [Vector3(-1.6, 0.15, -4.0), Vector3(2.3, 0.12, -5.1)]:
		var cog := _add("factory-kit/cog-%s" % ["a", "b", "c"][rng.randi() % 3], c, rng.randf() * 90, 0.7)
		cog.rotation_degrees.x = rng.randf_range(-20, 20)
	_add("car-kit/debris-plate-a", Vector3(8.0, 0, 2.2), 20, 1.0)
	_tyres(Vector3(8.4, 0, 0.8), 2)
	_add("factory-kit/cog-d", Vector3(7.6, 0.12, 3.4), 30, 0.8)


func _props() -> void:
	for p: Vector3 in [Vector3(-8.0, 0, 3.6), Vector3(-7.2, 0, 4.4)]:
		_add("platformer-kit/crate", p, rng.randf() * 30)
	_add("platformer-kit/crate-item", Vector3(-8.2, 0, 4.9), 15, 1.5)
	_add("platformer-kit/crate-strong", Vector3(8.2, 0, 4.6), -10, 1.4)
	_add("platformer-kit/crate", Vector3(7.5, 0, 5.2), 25, 1.3)
	_add("platformer-kit/barrel", Vector3(-4.2, 0, -3.3), 0, 1.2)
	_add("platformer-kit/barrel", Vector3(8.4, 0, -3.6), 0, 1.2)
	_add("platformer-kit/barrel", Vector3(7.8, 0, -4.2), 0, 1.2)
	_add("car-kit/cone", Vector3(4.6, 0, -3.4), 0, 1.0)
	_add("car-kit/cone", Vector3(7.3, 0, -2.0), 0, 1.0)
	var placed := 0
	while placed < 24:
		var p := Vector3(rng.randf_range(-HALF.x, HALF.x), 0, rng.randf_range(-HALF.y, HALF.y))
		if p.length() < 2.0 or (p.x < -4.5 and p.z < 1.0):   # keep the bowl and machine clear
			continue
		_add(["platformer-kit/grass", "survival-kit/grass"][rng.randi() % 2], p, rng.randf() * 360, rng.randf_range(0.8, 1.4))
		placed += 1
	for p: Vector3 in [Vector3(-9.0, 0, -5.2), Vector3(9.0, 0, -5.0), Vector3(-9.2, 0, 1.0), Vector3(9.1, 0, -0.8)]:
		_add("platformer-kit/plant", p, rng.randf() * 360, 1.4)


func _coin_stack(at: Vector3, count: int) -> void:
	# Flat gold discs; the Kenney coin stands on edge and doesn't stack.
	var stack := Node3D.new()
	stack.name = "CoinStack"
	stack.position = at
	yard.add_child(stack)
	for i in count:
		var disc := Shapes.part(stack, Shapes.tube(0.2, 0.08, 12), Color(1.0, 0.78, 0.22) if i % 2 == 0 else Color(0.95, 0.68, 0.16),
				Vector3(rng.randf_range(-0.025, 0.025), 0.04 + i * 0.085, rng.randf_range(-0.025, 0.025)), 0.15)
		disc.name = "Coin%d" % i


func _tyres(at: Vector3, count: int) -> void:
	for i in count:
		var t := _add("car-kit/wheel-dark", at + Vector3(rng.randf_range(-0.05, 0.05), 0.2 + i * 0.4, 0))
		t.rotation_degrees = Vector3(0, rng.randf() * 360, 90)
