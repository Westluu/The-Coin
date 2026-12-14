extends UnitTest
## Pool: reuses its nodes and never makes more than its size.

var made := 0
var pool: Pool


func before_each() -> void:
	after_all()
	made = 0
	pool = Pool.new(func() -> Node:
		made += 1
		return Node.new(), 3)


func after_all() -> void:
	if pool:
		for n in pool._free:
			n.free()
		pool = null


func test_never_more_than_its_size() -> void:
	var taken: Array[Node] = []
	for i in 5:
		var n := pool.take()
		if n:
			taken.append(n)
	expect(taken.size() == 3, "three handed out: %d" % taken.size())
	expect(made == 3, "three made, ever: %d" % made)
	expect(pool.most_in_use == 3, "most in use 3: %d" % pool.most_in_use)
	for n in taken:
		pool.give(n)


func test_reuses_what_comes_back() -> void:
	var first := pool.take()
	pool.give(first)
	var again := pool.take()
	expect(again == first, "the same node comes back out")
	expect(made == 3, "nothing new made: %d" % made)
	pool.give(again)


func test_giving_back_twice_is_an_error_and_changes_nothing() -> void:
	allowed_errors = 1
	var n := pool.take()
	pool.give(n)
	pool.give(n)
	expect(pool._free.size() == 3, "still three free: %d" % pool._free.size())
