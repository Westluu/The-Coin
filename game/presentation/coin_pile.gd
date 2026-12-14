class_name CoinPile
extends Node3D
## The coin pile: stacks of coins that grow with wallet.coins, and the pooled pickups that
## fly onto it when the press stamps. Presentation only: it reads money, it never moves it.

const MODEL := preload("res://art/models/platformer-kit/coin-gold.glb")
const POOL_SIZE := 200
const PER_BATCH := 60          ## the most pickups one stamp launches
const STACKS := 6
const STACK_HEIGHT := 30
const COIN_THICKNESS := 0.075
const ONE_TO_ONE := 40         ## up to this many coins, one coin is drawn per coin

var pickups: Pool

var _stacks: MultiMeshInstance3D
var _shown := 0       # coins drawn now
var _target := 0      # coins the wallet's amount calls for; the press's coins arrive by air
var _looks: Dictionary[StringName, StandardMaterial3D] = {}
var _pop := 0.0


func _ready() -> void:
	pickups = Pool.new(_make_pickup, POOL_SIZE)
	_stacks = MultiMeshInstance3D.new()
	_stacks.multimesh = MultiMesh.new()
	_stacks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_stacks.multimesh.mesh = ScrapField._mesh_of(MODEL)
	_stacks.multimesh.instance_count = STACKS * STACK_HEIGHT
	_stacks.multimesh.visible_instance_count = 0
	add_child(_stacks)
	_place_coins()
	Events.money_changed.connect(_on_money_changed)
	Events.coins_stamped.connect(_on_stamped)


func setup(wallet: Wallet) -> void:
	_target = coins_shown(wallet.amount(Price.Currency.COINS))
	_set_shown(_target)


## What the pile shows once every coin in the air has landed.
func target() -> int:
	return _target


func shown() -> int:
	return _shown


## How many coins the pile draws for a wallet holding `coins`: one each up to ONE_TO_ONE,
## then slower, so the pile keeps growing as numbers get big but stays a pile.
static func coins_shown(coins: float) -> int:
	if coins <= ONE_TO_ONE:
		return int(floor(coins))
	return mini(int(ONE_TO_ONE + 22.0 * log(coins / ONE_TO_ONE) / log(2.0)), STACKS * STACK_HEIGHT)


func top() -> Vector3:
	var level := ceili(float(_shown) / STACKS)
	return global_position + Vector3(0, 0.1 + level * COIN_THICKNESS, 0)


## Coins from the press build the pile as their pickups land; any other change (a cheat,
## game over) shows at once.
func _on_money_changed(currency: Price.Currency, amount: float, _delta: float, source: StringName) -> void:
	if currency != Price.Currency.COINS:
		return
	_target = coins_shown(amount)
	if source != &"press" or _target < _shown:
		_set_shown(_target)


func _set_shown(count: int) -> void:
	if count > _shown:
		_pop = 1.0
	_shown = count
	_stacks.multimesh.visible_instance_count = _shown


## A pickup landed: the pile takes its share of what is still to arrive.
func _on_landed() -> void:
	var flying := pickups.in_use()
	if flying <= 0:
		_set_shown(_target)
	elif _shown < _target:
		_set_shown(_shown + ceili(float(_target - _shown) / (flying + 1)))


## Stacks of coins lying flat, filled a layer at a time across the stacks so the pile grows
## evenly; each coin turned a little so the stacks look hand-made.
func _place_coins() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in STACKS * STACK_HEIGHT:
		var stack := i % STACKS
		var level := i / STACKS
		var spot := Vector3((stack % 3) * 0.42 - 0.42, 0, (stack / 3) * 0.42 - 0.21)
		var flat := Basis(Vector3.RIGHT, PI * 0.5).rotated(Vector3.UP, rng.randf() * TAU)
		var jitter := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
		_stacks.multimesh.set_instance_transform(i, Transform3D(flat.scaled(Vector3.ONE * 0.9), spot + jitter + Vector3(0, level * COIN_THICKNESS + 0.04, 0)))


func _on_stamped(batch: Dictionary[StringName, int], _coins: float, at: Vector3) -> void:
	var counts := pickup_counts(batch, PER_BATCH)
	var i := 0
	for id in counts:
		for k in counts[id]:
			var pickup := pickups.take() as CoinPickup
			if pickup == null:
				_set_shown(_target)  # the pool is busy: the coins are credited anyway
				return
			pickup.fly(at, top() + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.3, 0.3)), i * 0.025, _look(id))
			i += 1
	if i == 0:
		_set_shown(_target)


## How many pickups each metal of a batch launches: shares of `most` by units, by largest
## remainder so they add up to at most `most`, and at least one for every metal present.
static func pickup_counts(batch: Dictionary[StringName, int], most: int) -> Dictionary[StringName, int]:
	var total := 0
	for id in batch:
		total += batch[id]
	var out: Dictionary[StringName, int] = {}
	if total <= 0:
		return out
	var count := mini(total, most)
	var left := count
	var remainders: Array = []
	for id in batch:
		if batch[id] <= 0:
			continue
		var exact := float(batch[id]) / total * count
		out[id] = maxi(int(floor(exact)), 1)
		left -= out[id]
		remainders.append([exact - floor(exact), id])
	remainders.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and String(a[1]) < String(b[1])))
	for r: Array in remainders:
		if left <= 0:
			break
		out[r[1]] += 1
		left -= 1
	# Floors of 1 can overshoot when there are many small metals: take back from the biggest.
	while left < 0:
		var biggest: StringName = out.keys().reduce(func(a: StringName, b: StringName) -> StringName: return a if out[a] >= out[b] else b)
		if out[biggest] <= 1:
			break
		out[biggest] -= 1
		left += 1
	return out


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta * 4.0, 0.0)
	_stacks.scale = Vector3.ONE * (1.0 + _pop * 0.06)


func _make_pickup() -> CoinPickup:
	var pickup := CoinPickup.new()
	pickup.landed.connect(func(p: CoinPickup) -> void:
		pickups.give(p)
		_on_landed()
		Sfx.play("collect", 1.0 + randf() * 0.3))
	add_child(pickup)
	return pickup


func _look(metal_id: StringName) -> StandardMaterial3D:
	if not _looks.has(metal_id):
		var m := StandardMaterial3D.new()
		m.albedo_color = Catalog.metal(metal_id).color.lerp(Color(1, 0.85, 0.3), 0.15)
		m.metallic = 0.85
		m.roughness = 0.3
		_looks[metal_id] = m
	return _looks[metal_id]
