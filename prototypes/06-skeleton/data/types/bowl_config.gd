class_name BowlConfig
extends Resource
## Numbers for Bubbles' bowl. One file: data/bowl.tres.

## Health in half hearts: 6 = 3 hearts. A rusted bot's tap costs 1, most hits 2.
@export var max_health := 6
@export var radius := 0.8
## How long Bubbles panics after a hit, in seconds.
@export var panic_time := 2.5
