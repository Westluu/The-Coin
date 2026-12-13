class_name MetalDef
extends Resource
## A metal: what scrap is made of and what coin it stamps.

@export var id: StringName
@export var coin_value := 1.0  ## coins per unit of scrap, before COIN_YIELD
@export var color := Color.WHITE
@export var coin_mesh: Mesh
@export var stamp_sound: StringName
