extends Node3D
## One-off effects in the world: the dust ring and puffs where the mallet lands.

func _ready() -> void:
	Events.slammed.connect(_on_slammed)


func _on_slammed(at: Vector3, _reach: float) -> void:
	Events.shake_requested.emit(0.35)
	dust(at)


func dust(at: Vector3) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = Shapes.ring(0.6, 0.75, 24, 4)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.95, 0.85, 0.8)
	ring.material_override = m
	ring.position = at + Vector3(0, 0.05, 0)
	ring.scale = Vector3(0.6, 0.05, 0.6)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var tw := create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(1.8, 0.05, 1.8), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.chain().tween_callback(ring.queue_free)
	for i in 8:
		var puff := Shapes.part(self, Shapes.ball(0.12, 4, 6), Color(0.85, 0.8, 0.74))
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0 + randf() * 0.4)
		puff.position = at + dir * 0.5 + Vector3(0, 0.1, 0)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var t := create_tween().set_parallel()
		t.tween_property(puff, "position", puff.position + dir * randf_range(0.5, 0.9) + Vector3(0, 0.35, 0), 0.4).set_ease(Tween.EASE_OUT)
		t.tween_property(puff, "scale", Vector3.ONE * 0.05, 0.4).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(puff.queue_free)
