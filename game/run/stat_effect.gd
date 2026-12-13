class_name StatEffect
extends Resource
## One change to one stat. ADD gives + per_level × level, MULTIPLY gives × per_level ^ level.

enum Op { ADD, MULTIPLY }

@export var stat: Stat.Id
@export var op := Op.ADD
@export var per_level := 0.0
