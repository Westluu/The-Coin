class_name JunkDef
extends Resource
## A kind of junk: its look, how many hits it takes and the scrap it gives.

@export var id: StringName
@export var title: String
@export var model: PackedScene  ## a Kenney model, sized once here
@export var size := 1.0
@export var hits := 3
@export var metal: MetalDef
@export var scrap_units := 10
@export var shiny_chance := 0.02  ## quirk chances, rolled per item by Orders
@export var exploding_chance := 0.0
@export var magnetic_chance := 0.0
