class_name BotDef
extends Resource
## A kind of junkbot: a combination of a move part, an attack part and a defend part, plus
## its toughness and payout (architecture 7.13). New kinds are mostly new combinations.

@export var id: StringName
@export var title: String
@export var tier := 0                     ## rusted 0 .. premium 3
@export var hits := 1
@export var wake_time := Vector2(8, 14)   ## seconds asleep, rolled per bot
@export var move: MovePart
@export var attack: AttackPart
@export var defend: DefendPart
@export var metal: MetalDef
@export var scrap_units := 40
@export var asleep_bonus := 6  ## a bot broken before it wakes bursts this many times its scrap (5 to 10)
@export var model: PackedScene
@export var size := 1.0
