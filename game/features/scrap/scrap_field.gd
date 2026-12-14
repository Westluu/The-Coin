class_name ScrapField
extends Node3D
## All loose scrap (architecture 6.2 and 7.9), as rows in packed arrays: one row per piece
## on the floor, each with a metal and a number of units. Moved by this code on the fixed
## tick, never by physics, and drawn with MultiMeshes: one per metal and shape, using
## Kenney's debris nut and bolt meshes tinted by the metal's colour.
##
## Past `cap` pieces, new units merge into the nearest piece of the same metal, so the
## piece count stays fixed while the numbers grow. Units are never lost.

signal burst_out(at: Vector3, metal: MetalDef, units: int)

const SHAPES: Array[PackedScene] = [
	preload("res://art/models/car-kit/debris-nut.glb"),
	preload("res://art/models/car-kit/debris-bolt.glb"),
]
const SHAPE_TILT: Array[Basis] = [Basis(), Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0))]  # the bolt lies down
const PIECES_PER_BURST := 12
const GRAVITY := 26.0
const BOUNCE := 0.35
const FRICTION := 0.55          ## horizontal speed kept on each bounce
const SETTLE_SPEED := 1.8       ## below this downward speed a landing piece stops
const YARD_LIMIT := Vector2(9.3, 5.9)
const SLIDE_DRAG := 6.0         ## how fast swept scrap slows on the floor, per second
const STOP_SPEED := 0.05        ## slower than this on the floor, a piece stops
const TICK := 1.0 / 60.0        ## the fixed tick: a push's speed is its distance per tick
const PILE_DEPTH := 0.4         ## how far in front of the broom head the pile reaches
const PILE_FRONT := 0.12        ## the nearest a piece sits to the head
const FUNNEL := 0.04            ## share of its offset a piece moves toward the middle per tick
const MAX_CARRY := 6.0          ## fastest a flick sends scrap sliding
const SCALE := 1.4

var cap := 1500
## How long the last tick took, in microseconds: the perf probe reads it.
var last_tick_usec := 0
var last_push_usec := 0

var _rng: RandomNumberGenerator
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _units := PackedInt32Array()
var _metal := PackedInt32Array()   # index into _metals
var _yaw := PackedFloat32Array()
var _size := PackedFloat32Array()  # drawn scale, cached: it changes only with units
var _shape := PackedByteArray()    # which of SHAPES a piece is drawn as, fixed when it's made
var _metals: Array[MetalDef] = []
var _groups: Array[MultiMeshInstance3D] = []  # metal index * SHAPES.size() + shape
var _slot := PackedInt32Array()    # each row's instance index within its group
var _used := PackedInt32Array()    # instances in use per group; each group has room for `cap`
var _moving := PackedInt32Array()  # rows still in the air or sliding; settled rows cost nothing
var _is_moving := PackedByteArray() # 1 for rows in _moving, so a push can't add one twice
var _dirty := false                # a row changed group: rebuild every buffer


func setup(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Scatters `units` of `metal` from `at` in up to PIECES_PER_BURST pieces.
func burst(at: Vector3, metal: MetalDef, units: int) -> void:
	if units <= 0:
		return
	var units_sent := units
	var m := _metal_index(metal)
	var pieces := mini(units, PIECES_PER_BURST)
	var room := cap - _pos.size()
	if room < pieces:
		# At the cap: what doesn't fit merges into one nearby piece, found once per burst.
		var into := _nearest_of_metal(at, m)
		if into >= 0:
			var fits := maxi(room, 0)
			var merged := 0
			for i in range(fits, pieces):
				merged += units / pieces + (1 if i < units % pieces else 0)
			_units[into] += merged
			_size[into] = _size_for(_units[into])
			_write(into)
			units -= merged
			pieces = fits
	for i in pieces:
		var share := units / pieces + (1 if i < units % pieces else 0)
		var angle := _rng.randf() * TAU
		var speed := _rng.randf_range(1.0, 2.8)
		var v := Vector3(cos(angle) * speed, _rng.randf_range(3.5, 6.0), sin(angle) * speed)
		_add(at + Vector3(0, 0.4, 0), v, m, share)
	burst_out.emit(at, metal, units_sent)


## Lays one settled piece of `units` at `at` on the floor: for tests, scenarios and cheats.
func place(at: Vector3, metal: MetalDef, units: int) -> void:
	_add(Vector3(at.x, 0, at.z), Vector3.ZERO, _metal_index(metal), units)


func total_units() -> int:
	var sum := 0
	for u in _units:
		sum += u
	return sum


func units_of(metal: MetalDef) -> int:
	var m := _metals.find(metal)
	var sum := 0
	for i in _pos.size():
		if _metal[i] == m:
			sum += _units[i]
	return sum


## A number that changes if any piece's place, metal or units changes: self-play compares
## it across runs to prove juice and speed change nothing.
func state_hash() -> int:
	return hash([_pos, _metal, _units])


## Where piece `i` is: for the auto-player and scenarios, which read but never write.
func position_of(i: int) -> Vector3:
	return _pos[i]


func units_at(i: int) -> int:
	return _units[i]


func piece_count() -> int:
	return _pos.size()


func moving_count() -> int:
	return _moving.size()


func clear() -> void:
	for a: Variant in [_pos, _vel, _units, _metal, _yaw, _size, _shape, _slot, _moving, _is_moving]:
		a.clear()
	_dirty = true


## Run calls this each game tick.
func tick(delta: float) -> void:
	var started := Time.get_ticks_usec()
	if _dirty:
		_rebuild()
	var still := PackedInt32Array()
	for i in _moving:
		var v := _vel[i]
		var p := _pos[i]
		if p.y > 0.0 or v.y > 0.0:
			v.y -= GRAVITY * delta
			p += v * delta
			if p.y <= 0.0:
				p.y = 0.0
				if v.y < -SETTLE_SPEED:
					v = Vector3(v.x * FRICTION, -v.y * BOUNCE, v.z * FRICTION)
				else:
					v = Vector3.ZERO
		else:  # sliding on the floor after a sweep
			p += Vector3(v.x, 0, v.z) * delta
			v *= exp(-SLIDE_DRAG * delta)
			if Vector2(v.x, v.z).length() < STOP_SPEED:
				v = Vector3.ZERO
		if absf(p.x) > YARD_LIMIT.x:
			p.x = clampf(p.x, -YARD_LIMIT.x, YARD_LIMIT.x)
			v.x = -v.x * 0.5
		if absf(p.z) > YARD_LIMIT.y:
			p.z = clampf(p.z, -YARD_LIMIT.y, YARD_LIMIT.y)
			v.z = -v.z * 0.5
		_pos[i] = p
		_vel[i] = v
		if v != Vector3.ZERO:
			_yaw[i] += delta * 9.0 if p.y > 0.0 else 0.0
			still.append(i)
		else:
			_is_moving[i] = 0
		_write(i)
	_moving = still
	last_tick_usec = Time.get_ticks_usec() - started


func _add(at: Vector3, v: Vector3, m: int, units: int) -> void:
	if _pos.size() >= cap:
		var into := _nearest_of_metal(at, m)
		if into >= 0:
			_units[into] += units
			_size[into] = _size_for(_units[into])
			_write(into)  # it grows
			return
		var row := _free_a_slot()
		if row >= 0:
			_pos[row] = at
			_vel[row] = v
			_metal[row] = m
			_units[row] = units
			_size[row] = _size_for(units)
			_start_moving(row)
			_dirty = true  # the row changed group
			return
	var i := _pos.size()
	_pos.append(at)
	_vel.append(v)
	_metal.append(m)
	_units.append(units)
	_yaw.append(_rng.randf() * TAU)
	_size.append(_size_for(units))
	_shape.append(i % SHAPES.size())
	var g := _group_of(i)
	_slot.append(_used[g])
	_used[g] += 1
	_groups[g].multimesh.visible_instance_count = _used[g]
	_is_moving.append(0)
	_start_moving(i)
	_write(i)


## The broom moved from `from` to `to` this tick, facing `dir`. Its head is a bar `width`
## wide across `dir`: pieces on the floor in the swept strip are gathered against the head,
## drift toward its middle, and slide at the broom's speed, so a stop or a flick lets the
## pile slide off. A broom that didn't move forward pushes nothing.
func push(from: Vector3, to: Vector3, dir: Vector3, width: float) -> void:
	var started := Time.get_ticks_usec()
	var move := Vector3(to.x - from.x, 0, to.z - from.z)
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var reach := move.dot(dir)
	if reach < 0.001:
		return
	var side := Vector3(-dir.z, 0, dir.x)
	var half := width * 0.5
	var carried := (move / TICK).limit_length(MAX_CARRY)
	var head := Vector3(to.x, 0, to.z)
	# The strip's bounding box: four comparisons turn away nearly every piece.
	var tail := head - dir * (reach + 0.1)
	var tip := head + dir * PILE_DEPTH
	var lo := Vector2(minf(tail.x, tip.x), minf(tail.z, tip.z)) - Vector2(half, half)
	var hi := Vector2(maxf(tail.x, tip.x), maxf(tail.z, tip.z)) + Vector2(half, half)
	for i in _pos.size():
		var p := _pos[i]
		if p.x < lo.x or p.x > hi.x or p.z < lo.y or p.z > hi.y or p.y > 0.3:
			continue
		var rel := p - head
		var along := rel.dot(dir)
		var across := rel.dot(side)
		if absf(across) > half or along < -reach - 0.1 or along > PILE_DEPTH:
			continue
		# Gathered against the head, each piece at its own depth so they don't line up.
		var place := PILE_FRONT + (PILE_DEPTH - PILE_FRONT) * float(i % 7) / 7.0
		p += dir * (place - along)
		p -= side * across * FUNNEL
		p.x = clampf(p.x, -YARD_LIMIT.x, YARD_LIMIT.x)
		p.z = clampf(p.z, -YARD_LIMIT.y, YARD_LIMIT.y)
		p.y = 0.0
		_pos[i] = p
		_vel[i] = Vector3(carried.x, 0, carried.z)
		_start_moving(i)  # the tick that follows draws it
	last_push_usec = Time.get_ticks_usec() - started


## Removes the pieces lying in `zone` (x and z on the floor) and returns their units as one
## lot per metal, for at most `max_lots` metals, in the order they were first seen. Pieces
## in the air, and of metals past `max_lots`, stay where they are.
func take_in(zone: Rect2, max_lots := 1000) -> Array[ScrapLot]:
	var by_metal: Dictionary[int, int] = {}
	var keep := PackedByteArray()
	keep.resize(_pos.size())
	keep.fill(1)
	for i in _pos.size():
		var p := _pos[i]
		if p.y < 0.3 and zone.has_point(Vector2(p.x, p.z)):
			if not by_metal.has(_metal[i]) and by_metal.size() >= max_lots:
				continue
			by_metal[_metal[i]] = by_metal.get(_metal[i], 0) + _units[i]
			keep[i] = 0
	var lots: Array[ScrapLot] = []
	if by_metal.is_empty():
		return lots
	for m: int in by_metal:
		lots.append(ScrapLot.of(_metals[m], by_metal[m]))
	_keep_rows(keep)
	return lots


## Drops the rows whose flag is 0 and rebuilds what depends on row numbers.
func _keep_rows(keep: PackedByteArray) -> void:
	var pos := PackedVector3Array()
	var vel := PackedVector3Array()
	var units := PackedInt32Array()
	var metal := PackedInt32Array()
	var yaw := PackedFloat32Array()
	var size := PackedFloat32Array()
	var moving := PackedByteArray()
	var shape := PackedByteArray()
	for i in _pos.size():
		if keep[i] == 1:
			shape.append(_shape[i])
			pos.append(_pos[i])
			vel.append(_vel[i])
			units.append(_units[i])
			metal.append(_metal[i])
			yaw.append(_yaw[i])
			size.append(_size[i])
			moving.append(_is_moving[i])
	_pos = pos
	_vel = vel
	_units = units
	_metal = metal
	_yaw = yaw
	_size = size
	_is_moving = moving
	_shape = shape
	_slot.resize(_pos.size())
	_moving.clear()
	for i in _pos.size():
		if _is_moving[i] == 1:
			_moving.append(i)
	_dirty = true


func _start_moving(i: int) -> void:
	if _is_moving[i] == 0:
		_is_moving[i] = 1
		_moving.append(i)


func _nearest_of_metal(at: Vector3, m: int) -> int:
	var best := -1
	var best_d := INF
	for i in _pos.size():
		if _metal[i] == m:
			var d := _pos[i].distance_squared_to(at)
			if d < best_d:
				best_d = d
				best = i
	return best


## At the cap with a metal that has no piece yet: merges one piece of the most common
## metal into its nearest neighbour of that metal, and hands back the freed row for reuse.
func _free_a_slot() -> int:
	var counts := {}
	for m in _metal:
		counts[m] = counts.get(m, 0) + 1
	var common: int = counts.keys().reduce(func(a: int, b: int) -> int: return a if counts[a] >= counts[b] else b)
	var last := -1
	for i in range(_pos.size() - 1, -1, -1):
		if _metal[i] == common:
			last = i
			break
	var into := -1
	var best_d := INF
	for i in _pos.size():
		if i != last and _metal[i] == common and _pos[i].distance_squared_to(_pos[last]) < best_d:
			best_d = _pos[i].distance_squared_to(_pos[last])
			into = i
	if into < 0:
		return -1
	_units[into] += _units[last]
	_size[into] = _size_for(_units[into])
	_write(into)
	return last


func _metal_index(metal: MetalDef) -> int:
	var m := _metals.find(metal)
	if m >= 0:
		return m
	_metals.append(metal)
	var material := StandardMaterial3D.new()
	material.albedo_color = metal.color
	material.metallic = 0.6
	material.roughness = 0.45
	for shape in SHAPES:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = MultiMesh.new()
		mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mmi.multimesh.mesh = _mesh_of(shape)
		mmi.multimesh.instance_count = cap
		mmi.multimesh.visible_instance_count = 0
		mmi.material_override = material
		add_child(mmi)
		_groups.append(mmi)
		_used.append(0)
	return _metals.size() - 1


func _group_of(i: int) -> int:
	return _metal[i] * SHAPES.size() + _shape[i]


## A row changed group, or everything was cleared: give every row a slot again and write
## each group's whole buffer at once.
func _rebuild() -> void:
	_dirty = false
	_used.fill(0)
	for i in _pos.size():
		var g := _group_of(i)
		_slot[i] = _used[g]
		_used[g] += 1
	var buffers: Array[PackedFloat32Array] = []
	for g in _groups.size():
		var b := PackedFloat32Array()
		b.resize(cap * 12)
		buffers.append(b)
	for g in _groups.size():
		var b := buffers[g]  # filled one group at a time, so the copy is written in place
		for i in _pos.size():
			if _group_of(i) != g:
				continue
			var t := _transform(i)
			var o := _slot[i] * 12
			b[o] = t.basis.x.x
			b[o + 1] = t.basis.y.x
			b[o + 2] = t.basis.z.x
			b[o + 3] = t.origin.x
			b[o + 4] = t.basis.x.y
			b[o + 5] = t.basis.y.y
			b[o + 6] = t.basis.z.y
			b[o + 7] = t.origin.y
			b[o + 8] = t.basis.x.z
			b[o + 9] = t.basis.y.z
			b[o + 10] = t.basis.z.z
			b[o + 11] = t.origin.z
		buffers[g] = b
	for g in _groups.size():
		_groups[g].multimesh.buffer = buffers[g]
		_groups[g].multimesh.visible_instance_count = _used[g]


func _write(i: int) -> void:
	if not _dirty:
		_groups[_group_of(i)].multimesh.set_instance_transform(_slot[i], _transform(i))


func _transform(i: int) -> Transform3D:
	var c := cos(_yaw[i]) * _size[i]
	var n := sin(_yaw[i]) * _size[i]
	var turn := Basis(Vector3(c, 0, -n), Vector3(0, _size[i], 0), Vector3(n, 0, c))
	return Transform3D(turn * SHAPE_TILT[_shape[i]], _pos[i])


## Pieces that hold more units are drawn a little bigger.
static func _size_for(units: int) -> float:
	return SCALE * (1.0 + 0.26 * log(float(maxi(units, 1))))


static func _mesh_of(scene: PackedScene) -> Mesh:
	var root := scene.instantiate()
	var mesh := (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	root.free()
	return mesh
