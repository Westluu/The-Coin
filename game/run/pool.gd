class_name Pool
extends RefCounted
## Nodes made once and reused (architecture 8.6): take() hands out a free one, or null
## when all are busy, and give() puts one back. Pooled nodes reset themselves in reset().

var most_in_use := 0  ## self-play reports this, so a pool that runs dry shows up

var _free: Array[Node] = []
var _in_use := 0


func _init(make: Callable, size: int) -> void:
	for i in size:
		_free.append(make.call())


func take() -> Node:
	if _free.is_empty():
		return null
	_in_use += 1
	most_in_use = maxi(most_in_use, _in_use)
	return _free.pop_back()


func give(node: Node) -> void:
	_in_use -= 1
	_free.append(node)


func all() -> Array[Node]:
	return _free
