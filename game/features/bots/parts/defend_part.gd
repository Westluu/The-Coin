class_name DefendPart
extends Resource
## How a bot kind takes a hit. absorb() returns how much of the hit's power gets through.
## Holds no state of its own; anything it remembers lives on the bot.


func absorb(_bot: Bot, power: int) -> int:
	return power
