extends Node2D
## Wires the hand to the junk, and brings back a new piece of junk
## after one breaks so there's always something to hit.

const Junk := preload("res://junk.gd")

@export var respawn_delay := 1.0

@onready var _hand: Node2D = $Hand
@onready var _junk_layer: Node2D = $Junk


func _ready() -> void:
	_hand.smashed.connect(_on_hand_smashed)
	_spawn_junk()


func _on_hand_smashed(point: Vector2, hit_radius: float) -> void:
	for junk in get_tree().get_nodes_in_group("junk"):
		if junk.is_hit_by(point, hit_radius):
			junk.hit()


func _spawn_junk() -> void:
	var junk := Junk.new()
	junk.position = Vector2(randf_range(-300, 300), randf_range(-150, 150))
	junk.broken.connect(_on_junk_broken)
	_junk_layer.add_child(junk)


func _on_junk_broken(_junk: Node2D) -> void:
	await get_tree().create_timer(respawn_delay).timeout
	_spawn_junk()
