class_name Junk
extends Node3D
## One piece of junk in the yard. It takes hits and breaks at 0; Yard hears both.

signal was_hit(junk: Junk, broke: bool)

enum Quirk { NONE, SHINY, EXPLODING, MAGNETIC }

const SHINY_SCRAP := 5  ## shiny junk gives this many times the scrap
const WOBBLE_TIME := 0.18
const DROP_HEIGHT := 5.0
const DROP_TIME := 0.45

var def: JunkDef
var quirk := Quirk.NONE
var hits_left := 0

var _model: Node3D
var _wobble := 0.0
var _drop_left := 0.0  # seconds until it lands, counting its delay; game time


func setup(def_: JunkDef, quirk_: Quirk) -> void:
	def = def_
	quirk = quirk_
	hits_left = def.hits
	if def.model:
		_model = def.model.instantiate()
		_model.scale = Vector3.ONE * def.size
		add_child(_model)


## Takes `power` hits. Returns true if this broke it. A broken piece takes no more hits.
func hit(power: int) -> bool:
	if is_broken():
		return false
	hits_left = maxi(hits_left - power, 0)
	_wobble = WOBBLE_TIME
	was_hit.emit(self, is_broken())
	return is_broken()


## Falls into place from above after `delay` seconds. It is in the yard the whole time.
func drop(delay := 0.0) -> void:
	_drop_left = delay + DROP_TIME
	_place_model()


func has_landed() -> bool:
	return _drop_left <= 0.0


func is_broken() -> bool:
	return hits_left <= 0


func scrap_units() -> int:
	return def.scrap_units * (SHINY_SCRAP if quirk == Quirk.SHINY else 1)


func _physics_process(delta: float) -> void:
	if _drop_left > 0.0:
		_drop_left = maxf(_drop_left - delta, 0.0)
		if _drop_left == 0.0:
			_wobble = WOBBLE_TIME  # lands with a squash


func _process(delta: float) -> void:
	if _model == null:
		return
	_wobble = maxf(_wobble - delta, 0.0)
	_place_model()


func _place_model() -> void:
	if _model == null:
		return
	var fall := clampf(_drop_left / DROP_TIME, 0.0, 1.0)
	_model.position.y = DROP_HEIGHT * fall * fall
	var k := sin(_wobble / WOBBLE_TIME * PI) * 0.25 if _wobble > 0.0 else 0.0
	_model.scale = Vector3(1.0 + k, 1.0 - k, 1.0 + k) * def.size
