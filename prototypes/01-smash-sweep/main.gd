extends Node2D
## Wires the hand to the junk, adds the hit feedback ("juice"), and brings
## back a new piece of junk after one breaks so there's always something to hit.
##
## Toggles while playing: H hit-stop, S squash, F flash and cracks,
## C screen shake, M sound.

const Junk := preload("res://junk.gd")
## The junk scene. Open junk.tscn in the editor to tune how junk feels.
@export var junk_scene: PackedScene = preload("res://junk.tscn")
const Fx := preload("res://fx.gd")

@export var respawn_delay := 1.0

@export_group("Hit-stop")
## Freeze the game for a split second on impact.
@export var hit_stop_enabled := true
## Freeze on a normal hit, in seconds.
@export_range(0.0, 0.3, 0.01) var hit_stop_time := 0.05
## Freeze when the junk breaks, in seconds. Longer, so the final blow lands harder.
@export_range(0.0, 0.3, 0.01) var break_stop_time := 0.12

@export_group("Screen shake")
## Shake added by a normal hit (0 to 1; the shake is this squared).
@export_range(0.0, 1.0) var hit_shake := 0.3
@export_range(0.0, 1.0) var break_shake := 0.55

@export_group("Burst")
@export var hit_sparks := 6
@export var break_sparks := 16
@export var break_dust := 10

@onready var _hand: Node2D = $Hand
@onready var _junk_layer: Node2D = $Junk
@onready var _camera: Camera2D = $Camera
@onready var _sfx: Node = $Sfx

var _freeze_until := 0
var _freeze_id := 0


func _ready() -> void:
	_hand.smashed.connect(_on_hand_smashed)
	_hand.swiped.connect(_on_hand_swiped)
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
		KEY_C:
			_camera.shake_enabled = not _camera.shake_enabled
			print("Screen shake ", "on" if _camera.shake_enabled else "off")
		KEY_M:
			_sfx.enabled = not _sfx.enabled
			print("Sound ", "on" if _sfx.enabled else "off")


func _on_hand_smashed(point: Vector2, hit_radius: float) -> void:
	var hits: Array = []
	for junk in get_tree().get_nodes_in_group("junk"):
		if junk.is_hit_by(point, hit_radius):
			hits.append(junk)
	_hit_all(hits)


func _on_hand_swiped(from: Vector2, to: Vector2, hit_radius: float) -> void:
	var hits: Array = []
	for junk in get_tree().get_nodes_in_group("junk"):
		if junk.is_swiped_by(from, to, hit_radius):
			hits.append(junk)
	_hit_all(hits)


func _hit_all(hits: Array) -> void:
	var broke_anything := false
	for junk in hits:
		var top: Vector2 = junk.global_position + Vector2(0, -junk.radius * 1.2)
		if junk.hit():
			broke_anything = true
			_break_effects(junk.global_position, junk.radius)
		else:
			_hit_effects(top)
	if broke_anything:
		_hit_stop(break_stop_time)
	elif not hits.is_empty():
		_hit_stop(hit_stop_time)


func _hit_effects(point: Vector2) -> void:
	var fx := _spawn_fx(point)
	fx.add_sparks(hit_sparks, 500.0)
	_camera.add_trauma(hit_shake)
	_sfx.play("hit")


func _break_effects(point: Vector2, size: float) -> void:
	var fx := _spawn_fx(point)
	fx.add_sparks(break_sparks, 750.0)
	fx.add_dust(break_dust, size * 2.0)
	fx.add_ring(size * 3.0)
	_camera.add_trauma(break_shake)
	_sfx.play("break", 50.0 / size)


func _spawn_fx(point: Vector2) -> Node2D:
	var fx := Fx.new()
	fx.position = point
	fx.z_index = 10
	add_child(fx)
	return fx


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
	var junk := junk_scene.instantiate()
	junk.position = Vector2(randf_range(-300, 300), randf_range(-150, 150))
	junk.broken.connect(_on_junk_broken)
	_junk_layer.add_child(junk)


func _on_junk_broken(_junk: Node2D) -> void:
	await get_tree().create_timer(respawn_delay).timeout
	_spawn_junk()
