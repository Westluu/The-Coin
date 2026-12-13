extends Camera2D
## Screen shake using "trauma": hits add trauma, it fades over time, and the
## shake strength is trauma squared, so small hits barely nudge the screen
## while big ones really kick. Press C while playing to toggle.

static var shake_enabled := true

@export var max_offset := 30.0        ## Biggest jolt, in pixels.
## Biggest tilt, in radians. Off for the pixel art: a tilted screen smears the pixels.
@export var max_roll := 0.0
@export var decay := 2.2              ## Trauma lost per second.

var trauma := 0.0


func _ready() -> void:
	ignore_rotation = false


func add_trauma(amount: float) -> void:
	if not shake_enabled:
		return
	trauma = minf(trauma + amount, 1.0)
	_apply()


func _process(delta: float) -> void:
	trauma = maxf(trauma - decay * delta, 0.0)
	_apply()


func _apply() -> void:
	var strength := trauma * trauma
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * max_offset * strength
	rotation = randf_range(-1, 1) * max_roll * strength
