extends RefCounted
## Where everything is. The junkyard is on the left, the mint room on the
## right, with a wall and a doorway between them. All rects are the inside
## of the walls. The camera shows the junkyard and follows the hand into the mint room.
##
## These numbers match art/background.png, which is baked by
## tools/make_background.py: change one and you must change the other.
## (The rooms are a little shorter than in Prototype 3, to leave room for the
## back fence and wall, which now have a face you can see.)

const JUNKYARD := Rect2(-1100, -350, 1200, 775)
const MINT := Rect2(125, -350, 1200, 775)
const FENCE := 25.0
## The top-left corner of the background image, in the world.
const BACKGROUND_ORIGIN := Vector2(-1200, -500)
## Half the height of the doorway between the rooms (centred on y = 0).
const DOOR_HALF := 110.0
## Where the mint machine stands (its base, on the floor).
const MACHINE := Vector2(760, 60)
## Where Bubbles' tank starts: the middle of the screen.
const TANK := Vector2(-340, 10)
## Doorway waypoints for bots walking between rooms (junkyard side, mint side).
const DOOR_JUNK_SIDE := Vector2(60, 0)
const DOOR_MINT_SIDE := Vector2(170, 0)
## Where coins pile up: just inside the mint room, so the pile can be seen
## from the junkyard.
const COIN_PILE := Vector2(390, 265)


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
