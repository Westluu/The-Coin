class_name Lid
extends DefendPart
## A lid on top: the first hit only knocks it off (taking none of the hit); after that every
## hit lands. Whether it is off is kept on the bot.


func absorb(bot: Bot, power: int) -> int:
	if not bot.part_state.get(&"lid_off", false):
		bot.part_state[&"lid_off"] = true
		return 0
	return power
