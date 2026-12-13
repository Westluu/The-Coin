class_name Signpost
extends Node3D
## A sign you click to open its list beside it: the gate's orders now, stations' upgrades
## in milestone 4. It knows nothing about what it lists; Run answers `pressed`.

signal pressed(signpost: Signpost)

const MODEL := preload("res://art/models/survival-kit/signpost-single.glb")
const BOARD_HEIGHT := 2.0  ## where the board is, for clicks and for placing the panel
const CLICK_RADIUS := 0.9

@export var title := "Signpost"
@export var size := 3.5


func _ready() -> void:
	add_to_group(&"signposts")
	var model: Node3D = MODEL.instantiate()
	model.scale = Vector3.ONE * size
	add_child(model)


func board_centre() -> Vector3:
	return global_position + Vector3(0, BOARD_HEIGHT, 0)


## Whether a ray from the camera passes through the board.
func hit_by_ray(from: Vector3, dir: Vector3) -> bool:
	var to_board := board_centre() - from
	var along := to_board.dot(dir)
	return along > 0.0 and (to_board - dir * along).length() <= CLICK_RADIUS


func press() -> void:
	pressed.emit(self)
