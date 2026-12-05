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
const MACHINE := Vector2(500, 40)
## Where Bubbles' tank starts: the middle of the screen.
const TANK := Vector2(-220, -20)
## The water bucket, for rescuing Bubbles when his tank breaks.
const BUCKET := Vector2(-520, 260)
## Doorway waypoints for bots walking between rooms (junkyard side, mint side).
const DOOR_JUNK_SIDE := Vector2(60, 0)
const DOOR_MINT_SIDE := Vector2(170, 0)
## Where coins pile up.
const COIN_PILE := Vector2(560, 320)


static func in_mint_room(point: Vector2) -> bool:
	return point.x > MINT.position.x - FENCE * 0.5


static func clamp_to_room(point: Vector2, margin := 40.0) -> Vector2:
	var room := MINT if in_mint_room(point) else JUNKYARD
	return point.clamp(room.position + Vector2(margin, margin), room.end - Vector2(margin, margin))


## Waypoints from one point to another, going through the doorway if they
## are in different rooms.
static func path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var a := in_mint_room(from)
	var b := in_mint_room(to)
	if a == b:
		return [to]
	if a:
		return [DOOR_MINT_SIDE, DOOR_JUNK_SIDE, to]
	return [DOOR_JUNK_SIDE, DOOR_MINT_SIDE, to]
