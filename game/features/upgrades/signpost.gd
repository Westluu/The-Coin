class_name Signpost
extends Node3D
## A sign you click to open its list beside it: the gate's orders now, stations' upgrades
## in milestone 4. It knows nothing about what it lists; Run answers `pressed`.

signal pressed(signpost: Signpost)

const MODEL := preload("res://art/models/survival-kit/signpost-single.glb")
const ARROW := preload("res://art/models/factory-kit/arrow-rounded.glb")
## The model is 0.46 tall at scale 1, with the board's centre at 0.38 and its top at 0.46.
const BOARD_CENTRE := 0.38
const MODEL_TOP := 0.46
const CLICK_RADIUS := 1.1
const GREEN := Color(0.35, 1.0, 0.4)

@export var title := "Signpost"
@export var size := 6.0

## Something here can be bought now: the arrow bobs and glows. Run sets it.
var attention := false

var _model: Node3D
var _arrow: Node3D
var _label: Label3D
var _hover_overlay := StandardMaterial3D.new()
var _hovered := false
var _time := 0.0


func _ready() -> void:
	add_to_group(&"clickables")
	_model = MODEL.instantiate()
	_model.scale = Vector3.ONE * size
	add_child(_model)
	_hover_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hover_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hover_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_hover_overlay.albedo_color = Color(1, 1, 0.8, 0.35)
	_arrow = ARROW.instantiate()
	_arrow.scale = Vector3.ONE * 1.2
	add_child(_arrow)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = GREEN
	glow.emission_enabled = true
	glow.emission = GREEN
	glow.emission_energy_multiplier = 0.5
	for mesh in _meshes(_arrow):
		mesh.material_override = glow
	_label = Label3D.new()
	_label.text = title.to_upper()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 96
	_label.outline_size = 24
	_label.pixel_size = 0.006
	_label.position = Vector3(0, MODEL_TOP * size + 0.4, 0)
	_label.no_depth_test = true
	add_child(_label)


## Presentation only: the bobbing arrow and the highlight under the pointer.
func _process(delta: float) -> void:
	_time += delta
	_arrow.visible = attention
	var bob := sin(_time * 4.0) * 0.18
	_arrow.position = Vector3(0, MODEL_TOP * size + 1.2 + bob, 0)
	_arrow.rotation = Vector3(0, _time * 1.5, PI * 0.5)  # points down, turning
	var ray := Controls.pointer_ray()
	var hovered := Controls.mapping == Controls.Mapping.GLOVE and hit_by_ray(ray[0], ray[1])
	if hovered != _hovered:
		_hovered = hovered
		for mesh in _meshes(_model):
			mesh.material_overlay = _hover_overlay if hovered else null
	var grow := 1.08 if _hovered else 1.0
	_model.scale = _model.scale.lerp(Vector3.ONE * size * grow, 1.0 - exp(-delta * 18.0))
	_label.modulate = GREEN if attention else Color.WHITE


static func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		out.append(node as MeshInstance3D)
	return out


## Where the board is, for clicks and for placing the panel.
func board_centre() -> Vector3:
	return global_position + Vector3(0, BOARD_CENTRE * size, 0)


## Whether a ray from the camera passes through the board.
func hit_by_ray(from: Vector3, dir: Vector3) -> bool:
	var to_board := board_centre() - from
	var along := to_board.dot(dir)
	return along > 0.0 and (to_board - dir * along).length() <= CLICK_RADIUS


func press() -> void:
	pressed.emit(self)
