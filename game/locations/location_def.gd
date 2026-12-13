class_name LocationDef
extends Resource
## One location: its scene and what a new run there starts with.

@export var id: StringName
@export var title: String
@export var scene: PackedScene  ## root is a Run
@export var starting_cash := 0.0
@export var orders: Array[OrderDef] = []  ## in the order the gate signpost lists them
