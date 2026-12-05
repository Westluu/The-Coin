extends RefCounted
## Where everything is. The junkyard is on the left, the mint room on the
## right, with a fence and a doorway between them. All rects are the inside
## of the fences.

const JUNKYARD := Rect2(-1100, -402, 1200, 828)
const MINT := Rect2(124, -402, 600, 828)
const FENCE := 24.0
## Half the height of the doorway between the rooms (centred on y = 0).
const DOOR_HALF := 110.0
## Where the mint machine stands (its base, on the floor).
const MACHINE := Vector2(520, -60)
## Where the coins pile up.
const COIN_PILE := Vector2(560, 300)


static func in_mint_room(point: Vector2) -> bool:
	return point.x > MINT.position.x - FENCE * 0.5
