class_name Smash
extends Node
## Decides what one swing of the mallet hit: every piece within MALLET_REACH takes
## MALLET_POWER hits. Exploding junk that breaks blasts its neighbours, which can chain.
## Owns the combo: swings in a row that hit something. Run forwards `smashed` to Events.

signal smashed(at: Vector3, things_hit: int, combo: int)

const BLAST_RADIUS := 1.8
const BLAST_POWER := 1000  ## a blast breaks whatever it reaches

var combo := 0

var _stats: Stats
var _yard: Yard


func setup(stats: Stats, yard: Yard) -> void:
	_stats = stats
	_yard = yard


## Called by Run at the bottom of each swing. Returns how many things were hit,
## counting those caught in blasts.
func resolve(at: Vector3) -> int:
	var power := int(_stats.value(Stat.Id.MALLET_POWER))
	var things_hit := _hit_all(_yard.in_circle(at, _stats.value(Stat.Id.MALLET_REACH)), power)
	combo = combo + 1 if things_hit > 0 else 0
	smashed.emit(at, things_hit, combo)
	return things_hit


## Hits each piece; every exploding piece that breaks blasts in turn, breadth first.
func _hit_all(targets: Array[Junk], power: int) -> int:
	var count := 0
	var blasts: Array[Vector3] = []
	while true:
		for junk in targets:
			if junk.is_broken():
				continue
			count += 1
			if junk.hit(power) and junk.quirk == Junk.Quirk.EXPLODING:
				blasts.append(junk.position)
		if blasts.is_empty():
			break
		targets = _yard.in_circle(blasts.pop_front(), BLAST_RADIUS)
		power = BLAST_POWER
	return count
