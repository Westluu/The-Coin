class_name Lid
extends DefendPart
## A lid on top: the first hit only knocks it off (taking none of the hit); after that every
## hit lands. Whether it is off is kept on the bot. Its look: the model's "Lid" flies off,
## spinning, then is gone.

const FLY_TIME := 0.6


func absorb(bot: Bot, power: int) -> int:
	if not bot.part_state.get(&"lid_off", false):
		bot.part_state[&"lid_off"] = true
		return 0
	return power


func dress(bot: Bot, model: Node3D, delta: float) -> void:
	var lid := model.find_child("Lid", true, false) as Node3D
	if lid == null or not bot.part_state.get(&"lid_off", false) or not lid.visible:
		return
	var flown: float = lid.get_meta(&"flown", 0.0) + delta  # presentation time, on the node
	lid.set_meta(&"flown", flown)
	lid.position += Vector3(0.6, 2.2 - flown * 5.0, -0.4) * delta
	lid.rotate_x(delta * 14.0)
	if flown >= FLY_TIME:
		lid.visible = false
