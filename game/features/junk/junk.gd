class_name Junk
extends Node3D
## One piece of junk in the yard. It takes hits and breaks at 0; Yard hears both.

signal was_hit(junk: Junk, broke: bool)

enum Quirk { NONE, SHINY, EXPLODING, MAGNETIC }

const SHINY_SCRAP := 5  ## shiny junk gives this many times the scrap
const SQUASH := 0.35          ## how flat a hit makes it (0.35 = 35% shorter)
const LANDING_SQUASH := 0.25
const SQUASH_STIFFNESS := 600.0
const SQUASH_DAMPING := 14.0  ## lower wobbles longer
const FLASH_TIME := 0.08
const DROP_HEIGHT := 5.0
const DROP_TIME := 0.45

var def: JunkDef
var quirk := Quirk.NONE
var hits_left := 0

var _model: Node3D
var _squash := 0.0       # + flat, - tall; a damped spring pulls it back to 0
var _squash_speed := 0.0
var _flash := 0.0        # 1 = white, fades to 0
var _flash_overlay := StandardMaterial3D.new()
var _drop_left := 0.0  # seconds until it lands, counting its delay; game time


func setup(def_: JunkDef, quirk_: Quirk) -> void:
	def = def_
	quirk = quirk_
	hits_left = def.hits
	if def.model:
		_model = def.model.instantiate()
		_model.scale = Vector3.ONE * def.size
		add_child(_model)
		_flash_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_overlay.albedo_color = Color(1, 1, 1, 0)
		for mesh in _model.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_overlay = _flash_overlay


## Takes `power` hits. Returns true if this broke it. A broken piece takes no more hits.
func hit(power: int) -> bool:
	if is_broken():
		return false
	hits_left = maxi(hits_left - power, 0)
	_kick(SQUASH)
	if Debug.on(&"flash"):
		_flash = 1.0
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


## Yard calls this each game tick.
func tick(delta: float) -> void:
	if _drop_left > 0.0:
		_drop_left = maxf(_drop_left - delta, 0.0)
		if _drop_left == 0.0:
			_kick(LANDING_SQUASH)
			Sfx.play("thud", 1.6 / maxf(def.size, 0.5))


func _process(delta: float) -> void:
	if _model == null:
		return
	var step := minf(delta, 1.0 / 60.0)
	var left := delta
	while left > 0.0:  # small steps keep the stiff spring stable
		var dt := minf(left, step)
		_squash_speed += (-SQUASH_STIFFNESS * _squash - SQUASH_DAMPING * _squash_speed) * dt
		_squash += _squash_speed * dt
		left -= dt
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	_flash_overlay.albedo_color.a = _flash
	_place_model()


func _kick(amount: float) -> void:
	if Debug.on(&"squash"):
		_squash = amount
		_squash_speed = 0.0


func _place_model() -> void:
	if _model == null:
		return
	var fall := clampf(_drop_left / DROP_TIME, 0.0, 1.0)
	_model.position.y = DROP_HEIGHT * fall * fall
	_model.scale = Vector3(1.0 + _squash * 0.6, 1.0 - _squash, 1.0 + _squash * 0.6) * def.size
