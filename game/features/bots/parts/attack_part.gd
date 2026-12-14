class_name AttackPart
extends Resource
## How a bot kind attacks: it stops within `reach` of the tank, winds up for `windup`
## seconds (the warning: never under MIN_WINDUP, checked by tools/validate_data.gd), hits
## for `damage` half hearts, then recovers. Holds no state.

const MIN_WINDUP := 0.5

@export var reach := 0.6       ## from the tank's edge
@export var windup := 1.0      ## seconds of warning before the hit
@export var damage := 1        ## half hearts
@export var recover := 1.2     ## seconds after a hit before the next wind-up


func strike(_bot: Bot, tank: Tank) -> void:
	tank.hit(damage)
