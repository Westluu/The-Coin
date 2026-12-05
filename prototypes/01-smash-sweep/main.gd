extends Node2D
## Wires the hand to the junk, adds the hit feedback ("juice"), and brings
## back a new piece of junk after one breaks so there's always something to hit.

const Junk := preload("res://junk.gd")

@export var respawn_delay := 1.0

@export_group("Hit-stop")
## Freeze the game for a split second on impact. Press H while playing to toggle.
@export var hit_stop_enabled := true
## Freeze on a normal hit, in seconds.
@export_range(0.0, 0.3, 0.01) var hit_stop_time := 0.05
## Freeze when the junk breaks, in seconds. Longer, so the final blow lands harder.
@export_range(0.0, 0.3, 0.01) var break_stop_time := 0.12

@onready var _hand: Node2D = $Hand
@onready var _junk_layer: Node2D = $Junk

var _freeze_until := 0
var _freeze_id := 0


func _ready() -> void:
	_hand.smashed.connect(_on_hand_smashed)
	_spawn_junk()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
		return
	match event.keycode:
		KEY_H:
			hit_stop_enabled = not hit_stop_enabled
			print("Hit-stop ", "on" if hit_stop_enabled else "off")
		KEY_S:
			Junk.squash_enabled = not Junk.squash_enabled
			print("Squash and stretch ", "on" if Junk.squash_enabled else "off")
		KEY_F:
			Junk.flash_cracks_enabled = not Junk.flash_cracks_enabled
			print("Flash and cracks ", "on" if Junk.flash_cracks_enabled else "off")


func _on_hand_smashed(point: Vector2, hit_radius: float) -> void:
	var hit_anything := false
	var broke_anything := false
	for junk in get_tree().get_nodes_in_group("junk"):
		if junk.is_hit_by(point, hit_radius):
			hit_anything = true
			if junk.hit():
				broke_anything = true
	if hit_anything:
		_hit_stop(break_stop_time if broke_anything else hit_stop_time)


func _hit_stop(duration: float) -> void:
	if not hit_stop_enabled or duration <= 0.0:
		return
	# Freeze everything by stopping game time, then restart it on a real-time
	# clock. If hits overlap, the freeze ends at the latest end time.
	var until := Time.get_ticks_msec() + int(duration * 1000.0)
	if until <= _freeze_until:
		return
	_freeze_until = until
	_freeze_id += 1
	var my_id := _freeze_id
	Engine.time_scale = 0.0
	await get_tree().create_timer(duration, true, false, true).timeout
	# Only the most recent freeze is allowed to end it.
	if my_id == _freeze_id:
		Engine.time_scale = 1.0


func _spawn_junk() -> void:
	var junk := Junk.new()
	junk.position = Vector2(randf_range(-300, 300), randf_range(-150, 150))
	junk.broken.connect(_on_junk_broken)
	_junk_layer.add_child(junk)


func _on_junk_broken(_junk: Node2D) -> void:
	await get_tree().create_timer(respawn_delay).timeout
	_spawn_junk()
