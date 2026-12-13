class_name Game
extends Node
## The root of main.tscn. Owns ProfileState and the current Run; starts and frees runs.
## Saving arrives in milestone 4.

const LOCATIONS: LocationList = preload("res://data/locations.tres")

var profile := ProfileState.new()
var run: Run

@onready var flow: Flow = %Flow
@onready var title: CanvasLayer = %Title


func _ready() -> void:
	flow.state_changed.connect(Events.flow_changed.emit)
	flow.state_changed.connect(_set_controls)
	title.get_node("%NewGame").pressed.connect(new_game)
	if OS.is_debug_build() and SelfPlay.active:
		await SelfPlay.started
		new_game()


func new_game() -> void:
	var location := LOCATIONS.order[0]
	var rng_seed := SelfPlay.run_seed if SelfPlay.active else randi()
	start_run(location, Run.new_state(location, rng_seed))


## The pointer drives what the flow state allows (architecture section 4, what controls what).
func _set_controls(_from: Flow.State, _to: Flow.State) -> void:
	if flow.allows(Flow.Action.GLOVE):
		Controls.mapping = Controls.Mapping.GLOVE
	elif flow.allows(Flow.Action.STEER_TANK):
		Controls.mapping = Controls.Mapping.TANK
	else:
		Controls.mapping = Controls.Mapping.NONE


func start_run(location: LocationDef, state: RunState) -> void:
	if run:
		run.queue_free()
	run = location.scene.instantiate()
	add_child(run)
	run.setup(location, state, profile, flow)
	title.hide()
	flow.go(Flow.State.ARRIVING)
