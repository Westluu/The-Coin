class_name Yard
extends Node3D
## The junk on the floor. Spawns it, finds it and frees it when it breaks.
## Run forwards junk_hit to Events and sends broken junk's scrap to the ScrapField.

signal junk_hit(kind: StringName, at: Vector3, broke: bool)
signal junk_broke(junk: Junk)


func spawn(def: JunkDef, at: Vector3, quirk := Junk.Quirk.NONE) -> Junk:
	var junk := Junk.new()
	junk.name = "%s_%d" % [def.id, get_child_count()]
	junk.position = at
	add_child(junk)
	junk.setup(def, quirk)
	junk.was_hit.connect(_on_hit)
	return junk


## Every unbroken piece whose centre is within `radius` of `at` on the floor.
func in_circle(at: Vector3, radius: float) -> Array[Junk]:
	var out: Array[Junk] = []
	for junk in pieces():
		var d := Vector2(junk.position.x - at.x, junk.position.z - at.z)
		if d.length() <= radius:
			out.append(junk)
	return out


func pieces() -> Array[Junk]:
	var out: Array[Junk] = []
	for child in get_children():
		if child is Junk and not (child as Junk).is_broken():
			out.append(child)
	return out


## Run calls this each game tick.
func tick(delta: float) -> void:
	for junk in pieces():
		junk.tick(delta)


func count() -> int:
	return pieces().size()


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _on_hit(junk: Junk, broke: bool) -> void:
	junk_hit.emit(junk.def.id, junk.position, broke)
	if broke:
		junk_broke.emit(junk)
		junk.queue_free()
