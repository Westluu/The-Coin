class_name OrderDef
extends Resource
## Something you buy at the gate signpost that drops a delivery of junk, and sometimes a
## sleeping bot, into the yard.

@export var id: StringName
@export var title: String
@export var price: Price  ## cash; the rusted heap's is 0
@export var recharge := 0.0  ## seconds before it can be bought again; 0 = any time
@export var junk: Array[WeightedJunk] = []
@export var junk_count := Vector2i(4, 6)
@export var bots: Array[WeightedBot] = []
@export_range(0.0, 1.0) var bot_chance := 0.0  ## per delivery
