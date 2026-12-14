class_name MintMachine
extends Node3D
## Melts scrap and stamps coins (architecture 7.11). Owns RunState.machine: the hopper and
## the batch (metal id -> units) and melt_left. When nothing is melting and the hopper holds
## BATCH_SIZE units (or a tap asked to start early), up to BATCH_SIZE units move from hopper
## to batch, cheapest metal first, and melt for MELT_TIME. Then the press stamps them:
## Σ units × coin value × COIN_YIELD coins, credited at once with source &"press".
## It keeps running in every flow state. Run forwards its signals to Events.

signal melt_started(batch: Dictionary[StringName, int])
signal stamped(batch: Dictionary[StringName, int], coins: float)

const CLICK_HEIGHT := 1.6
const CLICK_RADIUS := 1.2
const GLOW := Color(1.0, 0.55, 0.15)
const READY := Color(0.55, 1.0, 0.5)

var _state: RunState.MachineState
var _stats: Stats
var _wallet: Wallet
var _early := false
var _glow := StandardMaterial3D.new()
var _shake_time := 0.0

@onready var _body: Node3D = $Body
@onready var _cog: Node3D = $Body/Cog
@onready var _gauge: Label3D = $Gauge
@onready var _chute: Marker3D = $Chute


func _ready() -> void:
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_glow.albedo_color = Color(GLOW, 0.0)
	for mesh in _body.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = _glow
	stamped.connect(func(_b: Dictionary[StringName, int], _c: float) -> void: Sfx.play("ding"))
	melt_started.connect(func(_b: Dictionary[StringName, int]) -> void: Sfx.play("clunk", 0.8))


## Where stamped coins come out.
func chute_position() -> Vector3:
	return _chute.global_position


## Presentation only: glow, shake and a turning cog while melting, and the gauge.
func _process(delta: float) -> void:
	if _state == null:
		return
	var melting := is_melting()
	var melt_time := _stats.value(Stat.Id.MELT_TIME)
	var done := 1.0 - clampf(_state.melt_left / melt_time, 0.0, 1.0) if melting else 0.0
	_shake_time += delta
	var pulse := 0.5 + 0.5 * sin(_shake_time * 8.0)
	_glow.albedo_color.a = (0.25 + 0.15 * pulse + 0.2 * done) if melting else 0.0
	_body.position = Vector3(sin(_shake_time * 61.0), 0, cos(_shake_time * 53.0)) * 0.02 if melting else Vector3.ZERO
	if melting:
		_cog.rotate_object_local(Vector3.UP, delta * 4.0)
		_gauge.text = "MELTING %d%%" % int(done * 100.0)
		_gauge.modulate = GLOW
	else:
		var batch := int(_stats.value(Stat.Id.BATCH_SIZE))
		_gauge.text = "%d/%d" % [hopper_units(), batch] if hopper_units() < capacity() else "FULL %d" % hopper_units()
		_gauge.modulate = READY if hopper_units() > 0 else Color.WHITE


func setup(state: RunState.MachineState, stats: Stats, wallet: Wallet) -> void:
	_state = state
	_stats = stats
	_wallet = wallet
	add_to_group(&"clickables")


func hopper_units() -> int:
	var sum := 0
	for id in _state.hopper:
		sum += _state.hopper[id]
	return sum


func batch_units() -> int:
	var sum := 0
	for id in _state.batch:
		sum += _state.batch[id]
	return sum


func is_melting() -> bool:
	return not _state.batch.is_empty()


## What the hopper holds: HOPPER_CAPACITY, but never less than one batch, or a batch
## upgrade past the hopper would leave it unable to fill and the belt stalled for good.
func capacity() -> int:
	return maxi(int(_stats.value(Stat.Id.HOPPER_CAPACITY)), int(_stats.value(Stat.Id.BATCH_SIZE)))


## How full the hopper is, 0 to 1, for the gauge.
func fill() -> float:
	return clampf(float(hopper_units()) / capacity(), 0.0, 1.0)


## The conveyor offers a lot. Takes as many units as the hopper has room for and returns
## that number; the belt keeps the rest and stalls until there is room.
func accept(metal: MetalDef, units: int) -> int:
	var room := capacity() - hopper_units()
	var take := clampi(units, 0, maxi(room, 0))
	if take > 0:
		_state.hopper[metal.id] = _state.hopper.get(metal.id, 0) + take
	return take


## A tap on the machine: melt what the hopper holds now, without waiting for a full batch.
## Does nothing if the hopper is empty or a batch is already melting.
func start_early() -> void:
	if hopper_units() > 0 and not is_melting():
		_early = true


## Run calls this each game tick.
func tick(delta: float) -> void:
	if is_melting():
		_state.melt_left -= delta
		if _state.melt_left <= 0.0:
			_stamp()
	if not is_melting() and (hopper_units() >= int(_stats.value(Stat.Id.BATCH_SIZE)) or (_early and hopper_units() > 0)):
		_start_batch()
	_early = false


## The coins a batch is worth: Σ units × coin value × COIN_YIELD.
func value_of(batch: Dictionary[StringName, int]) -> float:
	var coins := 0.0
	for id in batch:
		coins += batch[id] * Catalog.metal(id).coin_value
	return coins * _stats.value(Stat.Id.COIN_YIELD)


func _start_batch() -> void:
	var left := int(_stats.value(Stat.Id.BATCH_SIZE))
	var ids := _state.hopper.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var va := Catalog.metal(a).coin_value
		var vb := Catalog.metal(b).coin_value
		return va < vb or (va == vb and String(a) < String(b)))
	for id: StringName in ids:
		if left <= 0:
			break
		var take := mini(_state.hopper[id], left)
		_state.batch[id] = take
		_state.hopper[id] -= take
		if _state.hopper[id] == 0:
			_state.hopper.erase(id)
		left -= take
	_state.melt_left = _stats.value(Stat.Id.MELT_TIME)
	melt_started.emit(_state.batch.duplicate())


func _stamp() -> void:
	var batch := _state.batch.duplicate()
	var coins := value_of(batch)
	_state.batch.clear()
	_state.melt_left = 0.0
	_wallet.add(Price.Currency.COINS, coins, &"press")
	stamped.emit(batch, coins)


## Clicks reach the machine by a ray from the camera, like signposts.
func hit_by_ray(from: Vector3, dir: Vector3) -> bool:
	var centre := global_position + Vector3(0, CLICK_HEIGHT, 0)
	var to := centre - from
	var along := to.dot(dir)
	return along > 0.0 and (to - dir * along).length() <= CLICK_RADIUS


func press() -> void:
	start_early()
