extends Node
## The interface drawn over the game: the coin counter, and the help and
## debug text (F1 shows and hides them). It sits outside the low-res world
## view, so its text stays sharp; sizes are kept to multiples of 16 so its
## pixels are the same size as the world's.

const Art := preload("res://art.gd")

var _main: Node
var _coins: Label
var _shown_coins := -1
var _bump := 0.0
var _hint: Label
var _goal: Label


func setup(main: Node, ui: CanvasLayer) -> void:
	_main = main
	# Coin counter, top left: a coin and a number on a little plate.
	var plate := PanelContainer.new()
	plate.position = Vector2(16, 12)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", Art.plate(Color8(74, 40, 38)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	plate.add_child(row)
	var icon := TextureRect.new()
	icon.texture = Art.tex("coin_big")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Art.tex("coin_big").get_size() * 2.0
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	row.add_child(icon)
	_coins = Label.new()
	_coins.add_theme_font_size_override("font_size", 32)
	_coins.add_theme_color_override("font_color", Color8(255, 220, 120))
	_coins.custom_minimum_size = Vector2(96, 0)
	row.add_child(_coins)
	ui.add_child(plate)

	# The goal, under the coin counter: how far the coins are toward the aquarium.
	_goal = Label.new()
	_goal.position = Vector2(16, 66)
	_goal.add_theme_font_size_override("font_size", 16)
	_goal.add_theme_stylebox_override("normal", Art.plate(Color(0.17, 0.09, 0.11, 0.8), 2, 8))
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_goal)

	_hint = Label.new()
	_hint.text = "F1 HELP"
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_color", Color(0.99, 0.94, 0.84, 0.6))
	_hint.add_theme_color_override("font_outline_color", Art.OUTLINE)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.position += Vector2(16, -14)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_hint)

	# The help and debug text sit on dark plates, so they read over the game.
	for label in [ui.get_node("Status"), ui.get_node("Help")]:
		var back := Art.plate(Color(0.17, 0.09, 0.11, 0.88), 2)
		label.add_theme_stylebox_override("normal", back)
		label.visible = false


## F1: show or hide the help and the debug line.
func toggle_help() -> void:
	var ui := _coins.get_parent().get_parent().get_parent()
	var show: bool = not ui.get_node("Help").visible
	ui.get_node("Help").visible = show
	ui.get_node("Status").visible = show
	_hint.visible = not show


func _process(delta: float) -> void:
	var coins: int = _main.coins_made
	if coins != _shown_coins:
		if _shown_coins >= 0:
			_bump = 1.0
		_shown_coins = coins
		_coins.text = str(coins)
	var up: Node = _main.upgrades
	var price: int = up.price("aquarium")
	_goal.visible = not _main.boss.is_active()
	if _main.triage.tank.aquarium:
		_goal.text = "RUN 1 COMPLETE"
		_goal.add_theme_color_override("font_color", Color8(150, 240, 120))
	elif coins >= price:
		_goal.text = "BUY THE AQUARIUM!"
		_goal.add_theme_color_override("font_color", Color8(150, 240, 120) if int(Time.get_ticks_msec() / 300.0) % 2 == 0 else Color8(255, 220, 120))
	else:
		_goal.text = "AQUARIUM %d/%d" % [coins, price]
		_goal.add_theme_color_override("font_color", Color8(252, 240, 214))
	# The number jumps a little when it changes.
	_bump = maxf(_bump - delta * 6.0, 0.0)
	_coins.position.y = -roundf(_bump * 3.0) * 2.0
