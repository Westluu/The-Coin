class_name Bot
extends Node3D
## One junkbot. It runs one state machine: asleep, waking, moving to the tank, winding up
## (the warning), attacking, recovering, and broken. The kind's parts decide how it moves,
## attacks and defends; all the state is here, because the parts are shared.

signal woke(bot: Bot)
signal warned(bot: Bot)
signal attacked(bot: Bot)
signal was_hit(bot: Bot, broke: bool)

enum State { ASLEEP, WAKING, MOVING, WINDING_UP, RECOVERING, BROKEN }

const WAKE_TIME := 0.6  ## seconds from opening its eye to rolling

var def: BotDef
var state := State.ASLEEP
var hits_left := 0
var timer := 0.0          # seconds left in the current state
var was_asleep_when_broken := false
## What a bot's parts remember (a lid knocked off, where it is in a hop). The parts are
## shared by every bot of the kind, so their state lives here.
var part_state: Dictionary[StringName, Variant] = {}

var _model: Node3D
var _bob := 0.0
var _warn := StandardMaterial3D.new()
var _lid: Node3D


func setup(def_: BotDef, sleep_for: float) -> void:
	def = def_
	hits_left = def.hits
	timer = sleep_for
	if def.model:
		_model = def.model.instantiate()
		_model.scale = Vector3.ONE * def.size
		add_child(_model)
		_lid = _model.find_child("Lid") as Node3D
		_warn.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_warn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_warn.albedo_color = Color(1, 0.1, 0.1, 0)
		for mesh in _model.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_overlay = _warn


func is_broken() -> bool:
	return state == State.BROKEN


## The scrap it bursts into when broken: more if it never woke.
func scrap_units() -> int:
	return def.scrap_units * (def.asleep_bonus if was_asleep_when_broken else 1)


func is_asleep() -> bool:
	return state == State.ASLEEP


## Bots ticks it each game tick, with the tank it goes for.
func tick(delta: float, tank: Tank) -> void:
	match state:
		State.ASLEEP:
			timer -= delta
			if timer <= 0.0:
				state = State.WAKING
				timer = WAKE_TIME
				woke.emit(self)
		State.WAKING:
			timer -= delta
			if timer <= 0.0:
				state = State.MOVING
		State.MOVING:
			if _in_reach(tank):
				state = State.WINDING_UP
				timer = def.attack.windup
				warned.emit(self)
			else:
				def.move.step(self, _goal(tank), delta)
				_face(tank)
		State.WINDING_UP:
			timer -= delta
			if timer <= 0.0:
				def.attack.strike(self, tank)
				attacked.emit(self)
				state = State.RECOVERING
				timer = def.attack.recover
		State.RECOVERING:
			timer -= delta
			if timer <= 0.0:
				state = State.MOVING


## Takes a swing of `power`. Returns true if this broke it.
func hit(power: int) -> bool:
	if is_broken():
		return false
	var through := def.defend.absorb(self, power)
	hits_left = maxi(hits_left - through, 0)
	var broke := hits_left == 0
	if broke:
		was_asleep_when_broken = state == State.ASLEEP
		state = State.BROKEN
	was_hit.emit(self, broke)
	return broke


func _in_reach(tank: Tank) -> bool:
	var to := Vector2(tank.global_position.x - position.x, tank.global_position.z - position.z)
	return to.length() <= tank.radius + def.attack.reach


## Where it heads: the edge of the tank on its side, at its attack's reach.
func _goal(tank: Tank) -> Vector3:
	var from := Vector3(position.x - tank.global_position.x, 0, position.z - tank.global_position.z)
	var at := tank.radius + def.attack.reach * 0.8
	return tank.global_position + from.normalized() * at


func _face(tank: Tank) -> void:
	var t := Vector3(tank.global_position.x, position.y, tank.global_position.z)
	if t.distance_to(position) > 0.05:
		look_at(t, Vector3.UP)


## Presentation only. Moving: a rolling bob. Winding up (the warning): it leans back, lifts,
## trembles and flashes red, faster as the hit nears, so every attack can be read in time.
func _process(delta: float) -> void:
	if _model == null:
		return
	_bob += delta * (12.0 if state == State.MOVING else 0.0)
	var winding := state == State.WINDING_UP
	var k := 1.0 - clampf(timer / def.attack.windup, 0.0, 1.0) if winding else 0.0
	var flash_k := k
	if not Debug.on(&"squash"):
		k = 0.0  # the lean, lift and tremble are squash-and-stretch juice
	var tremble := sin(Time.get_ticks_msec() * 0.08) * 0.02 * k if winding else 0.0
	var hop: float = part_state.get(&"hop_up", 0.0) if state == State.MOVING else 0.0
	_model.position = Vector3(tremble, absf(sin(_bob)) * 0.04 + 0.12 * k + hop * 0.35, 0)
	if _lid:
		_lid.visible = not part_state.get(&"lid_off", false)
	_model.rotation.x = -0.35 * k if winding else 0.0
	var flash := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.012 + 0.03 * k))
	_warn.albedo_color.a = (0.25 + 0.45 * flash) * (0.4 + 0.6 * flash_k) if winding and Debug.on(&"flash") else 0.0
