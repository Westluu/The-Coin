extends Camera3D
## The one camera: tilted down at the yard. Shake and room moves arrive with the
## events that cause them (step 1.9).

@export var look_target := Vector3(0, 0, -0.2)


func _ready() -> void:
	look_at(look_target)
	Controls.camera = self
