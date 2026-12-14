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
var _bots: Bots


func setup(stats: Stats, yard: Yard, bots: Bots = null) -> void:
	_stats = stats
	_yard = yard
	_bots = bots


## Called by Run at the bottom of each swing. Returns how many things were hit,
## counting those caught in blasts.
func resolve(at: Vector3) -> int:
	var power := int(_stats.value(Stat.Id.MALLET_POWER))
	var things_hit := _hit_all(at, _stats.value(Stat.Id.MALLET_REACH), power)
	combo = combo + 1 if things_hit > 0 else 0
	smashed.emit(at, things_hit, combo)
	return things_hit


## Hits every junk piece and bot in the circle; every exploding piece that breaks blasts in
## turn, breadth first, hitting junk and bots alike.
func _hit_all(at: Vector3, radius: float, power: int) -> int:
	var count := 0
	var blasts: Array[Vector3] = []
	while true:
		for junk in _yard.in_circle(at, radius):
			count += 1
			if junk.hit(power) and junk.quirk == Junk.Quirk.EXPLODING:
				blasts.append(junk.position)
		if _bots:
			for bot in _bots.in_circle(at, radius):
				count += 1
				bot.hit(power)
		if blasts.is_empty():
			break
		at = blasts.pop_front()
		radius = BLAST_RADIUS
		power = BLAST_POWER
	return count
