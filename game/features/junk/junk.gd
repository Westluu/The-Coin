class_name Junk
extends Node3D
## One piece of junk in the yard. It takes hits and breaks at 0; Yard hears both.

signal was_hit(junk: Junk, broke: bool)

enum Quirk { NONE, SHINY, EXPLODING, MAGNETIC }

const SHINY_SCRAP := 5  ## shiny junk gives this many times the scrap
const WOBBLE_TIME := 0.18

var def: JunkDef
var quirk := Quirk.NONE
var hits_left := 0

var _model: Node3D
var _wobble := 0.0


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


func is_broken() -> bool:
	return hits_left <= 0


func scrap_units() -> int:
	return def.scrap_units * (SHINY_SCRAP if quirk == Quirk.SHINY else 1)


func _process(delta: float) -> void:
	if _model == null or _wobble <= 0.0:
		return
	_wobble = maxf(_wobble - delta, 0.0)
	var k := sin(_wobble / WOBBLE_TIME * PI) * 0.25
	_model.scale = Vector3(1.0 + k, 1.0 - k, 1.0 + k) * def.size
