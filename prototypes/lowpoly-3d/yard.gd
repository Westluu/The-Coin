extends Node3D
## The junkyard's scenery: paving, fences, scrap piles, the mint machine and the
## doorway with its conveyor. Nothing here moves except the conveyor's coins.
## Almost every piece is a Kenney model (CC0); sizes are set per pack because
## the packs use different scales.

const HALF := Vector2(9.5, 6.0)   ## Half size of the paved yard.

var _belt_coins: Array[Node3D] = []


func _ready() -> void:
	_ground()
	_fences()
	_mint_corner()
	_doorway()
	_scrap()
	_props()


func _process(delta: float) -> void:
	# Coins ride the conveyor into the doorway, then start again.
	for c in _belt_coins:
		c.position.z -= delta * 0.6
		if c.position.z < -6.2:
			c.position.z += 4.0


func _ground() -> void:
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(60, 40)
	plane.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = preload("res://ground.gdshader")
	m.set_shader_parameter("yard_half", HALF)
	plane.material_override = m
	add_child(plane)
	# The floor and an invisible fence that flying scrap bounces off.
	var body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	body.add_child(floor_shape)
	for side in [Vector3(HALF.x + 0.3, 0, 0), Vector3(-HALF.x - 0.3, 0, 0), Vector3(0, 0, -HALF.y - 0.3), Vector3(0, 0, HALF.y + 0.6)]:
		var wall := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.2 if side.x != 0 else 30.0, 4, 0.2 if side.z != 0 else 30.0)
		wall.shape = b
		wall.position = side + Vector3(0, 2, 0)
		body.add_child(wall)
	add_child(body)


func _fences() -> void:
	# Wooden fence round the back and sides (the front stays open for the view).
	var s := 2.4
	var x := -HALF.x
	while x < HALF.x - 0.1:
		if x < 3.0 or x > 7.0:   # the mint room's wall fills this gap
			Kit.spawn("platformer-kit/fence-straight", self, Vector3(x + s * 0.5, 0, -HALF.y - 0.85), 0, s)
		x += s
	var z := -HALF.y
	while z < HALF.y - 1.0:
		var broken := randi() % 5 == 0
		var piece := "platformer-kit/fence-broken" if broken else "platformer-kit/fence-straight"
		Kit.spawn(piece, self, Vector3(-HALF.x - 0.85, 0, z + s * 0.5), 90, s)
		Kit.spawn(piece, self, Vector3(HALF.x + 0.85, 0, z + s * 0.5), -90, s)
		z += s


func _mint_corner() -> void:
	# The mint machine: a furnace with a hopper on top, coins stacked beside it.
	var base := Vector3(-6.4, 0, -3.6)
	Kit.spawn("factory-kit/machine-window", self, base, 0, 1.6)
	Kit.spawn("factory-kit/hopper-high-square", self, base + Vector3(0, 2.05, -0.1), 0, 1.0)
	Kit.spawn("factory-kit/machine-connection-pipe", self, base + Vector3(-1.9, 0, 0), 0, 1.6)
	Kit.spawn("factory-kit/cog-a", self, base + Vector3(1.05, 1.2, 0.2), 0, 0.8).rotation_degrees = Vector3(90, 0, 0)
	for i in 4:
		_coin_stack(base + Vector3(1.6 + (i % 2) * 0.55, 0, 0.9 + (i / 2) * 0.55), 4 + randi() % 5)
	_coin_stack(Vector3(-8.3, 0, -1.4), 7)
	_coin_stack(Vector3(-7.7, 0, -1.0), 5)
	_coin_stack(Vector3(-8.4, 0, -0.6), 3)


func _doorway() -> void:
	# The wall of the mint room at the back right, with a doorway the conveyor
	# runs through.
	for i in 5:
		var piece := "factory-kit/structure-doorway-wide" if i == 2 else "factory-kit/structure-wall"
		if i == 3:
			continue
		var x := 3.2 + i * 1.0 + (0.5 if i >= 2 else 0.0)
		Kit.spawn(piece, self, Vector3(x, 0, -HALF.y - 1.4), 0, 1.0)
	Kit.spawn("factory-kit/warning-orange", self, Vector3(6.0, 0.01, -4.6), 0, 1.0)
	for i in 4:
		Kit.spawn("factory-kit/conveyor-stripe-sides", self, Vector3(6.0, 0, -2.0 - i * 1.0), 0, 1.0)
	for i in 5:
		var c := Kit.spawn("platformer-kit/coin-gold", self, Vector3(6.0, 0.42, -2.2 - i * 0.8), 0, 1.0)
		c.rotation_degrees = Vector3(-90, 0, randf() * 360)
		_belt_coins.append(c)


func _scrap() -> void:
	# Heaps of junk at the back: an old car, tyres, plates and cogs.
	var car := Kit.spawn("car-kit/sedan", self, Vector3(-2.4, 0.3, -5.0), 70, 1.1)
	car.rotation_degrees.z = 8
	_tyres(Vector3(-0.2, 0, -5.0), 3)
	_tyres(Vector3(0.5, 0, -4.7), 2)
	for p in [["car-kit/debris-plate-b", Vector3(-3.8, 0, -4.4), 30], ["car-kit/debris-door", Vector3(-1.0, 0, -4.2), 70],
			["car-kit/debris-bumper", Vector3(1.3, 0, -5.0), -20], ["car-kit/debris-drivetrain", Vector3(-4.3, 0, -5.2), 80],
			["car-kit/debris-plate-small-b", Vector3(1.8, 0, -4.4), 10], ["car-kit/debris-spoiler-a", Vector3(-3.0, 0, -3.9), 60]]:
		Kit.spawn(p[0], self, p[1], p[2], 1.0)
	for c in [Vector3(-1.6, 0.15, -4.0), Vector3(2.3, 0.12, -5.1), Vector3(-4.8, 0.12, -4.3)]:
		var cog := Kit.spawn("factory-kit/cog-%s" % ["a", "b", "c"].pick_random(), self, c, randf() * 90, 0.7)
		cog.rotation_degrees.x = randf_range(-20, 20)
	# A scrap heap on the right.
	Kit.spawn("car-kit/debris-plate-a", self, Vector3(8.0, 0, 2.2), 20, 1.0)
	_tyres(Vector3(8.4, 0, 0.8), 2)
	Kit.spawn("factory-kit/cog-d", self, Vector3(7.6, 0.12, 3.4), 30, 0.8)


func _props() -> void:
	# Crates of coins, barrels, a cone, and tufts of grass between the slabs.
	for p in [Vector3(-8.0, 0, 3.6), Vector3(-7.2, 0, 4.4)]:
		Kit.spawn("platformer-kit/crate", self, p, randf() * 30, 1.5)
	var open := Kit.spawn("platformer-kit/crate-item", self, Vector3(-8.2, 0, 4.9), 15, 1.5)
	for i in 5:
		var c := Kit.spawn("platformer-kit/coin-gold", self, Vector3(-8.2 + randf_range(-0.2, 0.2), 0.8, 4.9 + randf_range(-0.2, 0.2)), 0, 0.9)
		c.rotation_degrees = Vector3(-70 + randf() * 40, randf() * 360, 0)
	open.rotation_degrees.y = 15
	Kit.spawn("platformer-kit/crate-strong", self, Vector3(8.2, 0, 4.6), -10, 1.4)
	Kit.spawn("platformer-kit/crate", self, Vector3(7.5, 0, 5.2), 25, 1.3)
	Kit.spawn("platformer-kit/barrel", self, Vector3(-4.9, 0, -3.3), 0, 1.2)
	Kit.spawn("platformer-kit/barrel", self, Vector3(8.4, 0, -3.6), 0, 1.2)
	Kit.spawn("platformer-kit/barrel", self, Vector3(7.8, 0, -4.2), 0, 1.2)
	Kit.spawn("car-kit/cone", self, Vector3(4.6, 0, -3.4), 0, 1.0)
	Kit.spawn("car-kit/cone", self, Vector3(7.3, 0, -2.0), 0, 1.0)
	for i in 26:
		var p := Vector3(randf_range(-HALF.x, HALF.x), 0, randf_range(-HALF.y, HALF.y))
		if p.length() < 2.0:
			continue
		Kit.spawn(["platformer-kit/grass", "survival-kit/grass"].pick_random(), self, p, randf() * 360, randf_range(0.8, 1.4))
	for p in [Vector3(-9.0, 0, -5.2), Vector3(9.0, 0, -5.0), Vector3(-9.2, 0, 1.0), Vector3(9.1, 0, -0.8)]:
		Kit.spawn("platformer-kit/plant", self, p, randf() * 360, 1.4)


func _coin_stack(at: Vector3, count: int) -> void:
	# Flat gold discs; the Kenney coin is made to stand on edge, not stack.
	for i in count:
		var c := Kit.part(self, Kit.tube(0.2, 0.08, 12), Color(1.0, 0.78, 0.22) if i % 2 == 0 else Color(0.95, 0.68, 0.16),
				at + Vector3(randf_range(-0.025, 0.025), 0.04 + i * 0.085, randf_range(-0.025, 0.025)), 0.15)


func _tyres(at: Vector3, count: int) -> void:
	for i in count:
		var t := Kit.spawn("car-kit/wheel-dark", self, at + Vector3(randf_range(-0.05, 0.05), 0.2 + i * 0.4, 0), 0, 1.1)
		t.rotation_degrees = Vector3(0, randf() * 360, 90)
