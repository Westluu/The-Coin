class_name Conveyor
extends Node3D
## The belt from the yard to the hopper (architecture 7.10). Each tick it takes the scrap
## lying in its mouth off the floor as lots, moves the lots along, and offers the front lot
## to the machine, which takes what it has room for. What it can't take stalls the belt; lots queue behind; once the queue reaches the
## mouth, scrap stays on the floor where you can see it. Nothing is ever lost.
## Run forwards `stalled_changed` to Events.conveyor_stalled.

signal stalled_changed(stalled: bool)

const SPEED := 1.5   ## metres per second along the belt
const GAP := 0.45    ## least distance between two lots
const LOT_MESH := preload("res://art/models/car-kit/debris-nut.glb")

@export var mouth := Rect2(-7.4, 1.3, 2.0, 1.3)  ## on the floor, x and z: sweep scrap in here

var stalled := false

var _lots: Array[ScrapLot] = []
var _progress: Array[float] = []  # metres along the belt, one per lot; front lot first
var _field: ScrapField
var _accept: Callable              # (metal: MetalDef, units: int) -> int: how many units it took
var _length := 0.0
var _looks: Array[MeshInstance3D] = []
var _materials: Dictionary[MetalDef, StandardMaterial3D] = {}

@onready var _start: Marker3D = $BeltStart
@onready var _end: Marker3D = $BeltEnd


func setup(field: ScrapField, accept: Callable) -> void:
	_field = field
	_accept = accept
	_length = _start.position.distance_to(_end.position)
	var mesh := ScrapField._mesh_of(LOT_MESH)
	for i in capacity():
		var look := MeshInstance3D.new()
		look.mesh = mesh
		look.visible = false
		add_child(look)
		_looks.append(look)


## How many lots fit on the belt end to end.
func capacity() -> int:
	return int(_length / GAP) + 1


## Empties the belt: game over clears the yard, and the belt's lots are part of it.
func clear() -> void:
	_lots.clear()
	_progress.clear()
	_set_stalled(false)


func lot_count() -> int:
	return _lots.size()


func units_on_belt() -> int:
	var sum := 0
	for lot in _lots:
		sum += lot.units
	return sum


## Run calls this each game tick.
func tick(delta: float) -> void:
	_offer_front()
	_move(delta)
	_take_from_mouth()


func _offer_front() -> void:
	if _lots.is_empty() or _progress[0] < _length:
		_set_stalled(false)
		return
	var lot := _lots[0]
	var taken: int = _accept.call(lot.metal, lot.units)
	lot.units -= taken
	if lot.units <= 0:
		_lots.pop_front()
		_progress.pop_front()
		_set_stalled(false)
	else:
		_set_stalled(true)  # the machine took part, or none: the rest waits at the end


## Lots move at the belt's speed but never closer than GAP to the lot ahead, so a stalled
## front lot makes a queue.
func _move(delta: float) -> void:
	var limit := _length
	for i in _lots.size():
		_progress[i] = minf(_progress[i] + SPEED * delta, limit)
		limit = _progress[i] - GAP


## Takes what lies in the mouth only while the belt's start is clear and there is room for
## every lot it would make.
func _take_from_mouth() -> void:
	var room := capacity() - _lots.size()
	if room <= 0 or (not _progress.is_empty() and _progress[-1] < GAP):
		return
	var lots := _field.take_in(mouth, room)
	var at := 0.0
	for lot in lots:
		_lots.append(lot)
		_progress.append(at)
		at -= GAP


func _set_stalled(now: bool) -> void:
	if now != stalled:
		stalled = now
		stalled_changed.emit(now)


func _process(_delta: float) -> void:
	for i in _looks.size():
		var look := _looks[i]
		look.visible = i < _lots.size()
		if not look.visible:
			continue
		var lot := _lots[i]
		# A lot still waiting to move onto the belt sits stacked at its start, in view.
		var along := maxf(_progress[i], 0.0) / _length
		var waiting := maxf(-_progress[i], 0.0) / GAP
		look.position = _start.position.lerp(_end.position, along) + Vector3(0, waiting * 0.25, 0)
		look.scale = Vector3.ONE * ScrapField._size_for(lot.units) * 1.2
		look.material_override = _material(lot.metal)


func _material(metal: MetalDef) -> StandardMaterial3D:
	if not _materials.has(metal):
		var m := StandardMaterial3D.new()
		m.albedo_color = metal.color
		m.metallic = 0.6
		m.roughness = 0.45
		_materials[metal] = m
	return _materials[metal]
