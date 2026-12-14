class_name Fence
extends Node3D
## The stand-in counter that turns coins into cash (architecture 7.12): a click takes all
## the coins and pays coins × FENCE_RATE in cash. It goes when the first casino game ships.
## Run forwards `fenced` to Events.

signal fenced(coins: float, cash: float)

const MODEL := preload("res://art/models/survival-kit/workbench.glb")
const CLICK_HEIGHT := 0.8
const CLICK_RADIUS := 1.1

@export var size := 5.0

var _wallet: Wallet
var _stats: Stats
var _sign: Label3D


func _ready() -> void:
	var model: Node3D = MODEL.instantiate()
	model.scale = Vector3.ONE * size
	add_child(model)
	_sign = Label3D.new()
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.no_depth_test = true
	_sign.pixel_size = 0.006
	_sign.font_size = 56
	_sign.outline_size = 16
	_sign.position = Vector3(0, 2.1, 0)
	add_child(_sign)


func setup(wallet: Wallet, stats: Stats) -> void:
	_wallet = wallet
	_stats = stats
	add_to_group(&"clickables")
	_sign.text = "FENCE\n1 ● = $%.2f" % _stats.value(Stat.Id.FENCE_RATE)


## All coins in, coins × FENCE_RATE cash out. Nothing happens with no coins.
func cash_out() -> void:
	var coins := _wallet.amount(Price.Currency.COINS)
	if coins <= 0.0:
		return
	var cash := coins * _stats.value(Stat.Id.FENCE_RATE)
	_wallet.spend(Price.of(Price.Currency.COINS, coins), &"fence")
	_wallet.add(Price.Currency.CASH, cash, &"fence")
	fenced.emit(coins, cash)


func hit_by_ray(from: Vector3, dir: Vector3) -> bool:
	var centre := global_position + Vector3(0, CLICK_HEIGHT, 0)
	var to := centre - from
	var along := to.dot(dir)
	return along > 0.0 and (to - dir * along).length() <= CLICK_RADIUS


func press() -> void:
	cash_out()
