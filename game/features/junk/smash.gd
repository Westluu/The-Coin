class_name Smash
extends Node
## Decides what one swing of the mallet hit. Junk and bots arrive in step 1.6; until then
## a swing hits nothing. Run forwards `smashed` to Events.

signal smashed(at: Vector3, things_hit: int, combo: int)

var _stats: Stats


func setup(stats: Stats) -> void:
	_stats = stats


## Called by Run at the bottom of each swing. Returns how many things were hit.
func resolve(at: Vector3) -> int:
	var things_hit := 0
	smashed.emit(at, things_hit, 0)
	return things_hit
