class_name Pool
extends RefCounted
## Nodes made once and reused (architecture 8.6): take() hands out a free one, or null
## when all are busy, and give() puts one back. The caller sets a node up each time it
## takes one. When the pool is empty the effect is skipped, so self-play reports
## most_in_use: a pool that runs dry shows up there instead of as missing effects.

var size := 0
var most_in_use := 0

var _free: Array[Node] = []
var _in_use := 0


func _init(make: Callable, count: int) -> void:
	size = count
	for i in count:
		_free.append(make.call())


func in_use() -> int:
	return _in_use


func take() -> Node:
	if _free.is_empty():
		return null
	_in_use += 1
	most_in_use = maxi(most_in_use, _in_use)
	return _free.pop_back()


func give(node: Node) -> void:
	if node in _free:
		push_error("pool: %s given back twice" % node)
		return
	_in_use -= 1
	_free.append(node)
