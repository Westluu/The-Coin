extends Node
## Upgrades. Anything you can upgrade has a signpost with a green arrow
## standing by it: the mint machine, Bubbles' bowl, the tool crate and the
## doorway (for the robots). Click a sign and that thing's upgrades open in a
## panel next to it; click one to buy it with coins (coins stand in for cash
## until there is a casino). Click anywhere else, or the sign again, to close.
##
## Prices follow the usual idle-game curve: first price x growth ^ level.
## Every number is in the UPGRADES table below, so the pacing can be tuned
## in one place.

signal bought(id: String, level: int)

const Art := preload("res://art.gd")
const Layout := preload("res://layout.gd")
const Sign := preload("res://upgrade_sign.gd")
const Vacuum := preload("res://vacuum.gd")

## Where each sign stands, and the box (around the thing and its sign, from
## the sign's foot) that the panel keeps clear of.
const STATIONS := {
	machine = {at = Vector2(565, 100), box = Rect2(-50, -330, 400, 335), label = "MINT"},
	tools = {at = Vector2(-40, -285), box = Rect2(-60, -110, 190, 135), label = "TOOLS"},
	robots = {at = Vector2(40, 215), box = Rect2(-55, -105, 110, 130), label = "ROBOTS"},
	tank = {at = Vector2(-105, 35), box = Rect2(-55, -295, 320, 325), label = "BOWL"},   # From the tank's foot.
}

## cost: the first level's price. growth: each level costs this many times
## the one before. levels: how many times it can be bought. base and step:
## the number it changes, and by how much per level (see _value).
const UPGRADES := {
	# The mint machine.
	melt = {station = "machine", name = "MELT SPEED", cost = 15, growth = 1.55, levels = 8, base = 7.0, step = 0.85},
	batch = {station = "machine", name = "BATCH SIZE", cost = 20, growth = 1.6, levels = 8, base = 20, step = 10},
	coins = {station = "machine", name = "COIN YIELD", cost = 30, growth = 1.7, levels = 8, base = 0.5, step = 0.1},
	hopper = {station = "machine", name = "HOPPER", cost = 12, growth = 1.5, levels = 6, base = 40, step = 30},
	# The hand's tools.
	power = {station = "tools", name = "HEAVY MALLET", cost = 45, growth = 3.0, levels = 3, base = 1, step = 1},
	mallet = {station = "tools", name = "BIG MALLET", cost = 20, growth = 1.8, levels = 4, base = 30.0, step = 10.0},
	broom = {station = "tools", name = "WIDE BROOM", cost = 15, growth = 1.7, levels = 4, base = 200.0, step = 55.0},
	net = {station = "tools", name = "BIG NET", cost = 15, growth = 1.7, levels = 4, base = 25, step = 15},
	# Robots: the automation.
	vacuum = {station = "robots", name = "ROBOT VACUUM", cost = 60, growth = 1.8, levels = 5, base = 0, step = 1},
	chute = {station = "robots", name = "SCRAP CHUTE", cost = 150, growth = 1.0, levels = 1, base = 0, step = 1},
	auto = {station = "robots", name = "AUTO ORDER", cost = 40, growth = 1.0, levels = 1, base = 0, step = 1},
	# Bubbles' bowl.
	heart = {station = "tank", name = "EXTRA HEART", cost = 80, growth = 2.2, levels = 2, base = 3, step = 1},
	shield = {station = "tank", name = "BUBBLE SHIELD", cost = 70, growth = 1.7, levels = 4, base = 34.0, step = 6.0},
	spit = {station = "tank", name = "WATER SPIT", cost = 90, growth = 1.7, levels = 4, base = 14.0, step = 2.5},
	# The goal: Bubbles' new tank. Buying it brings the boss (boss_fight.gd).
	aquarium = {station = "tank", name = "AQUARIUM", cost = 500, growth = 1.0, levels = 1, base = 0, step = 1},
}

const BUY_LINES := ["Finally. An investment.", "Spend it all. On me.", "Ooh. Shiny.", "That better pay off.", "Good minion."]
const TANK_LINES := ["For ME? Obviously.", "I deserve it.", "More. I want more.", "Now we're talking."]

## How many times each upgrade has been bought.
var levels := {}
## AUTO ORDER can be switched off again once bought.
var auto_order_on := false

var _main: Node
var _signs := {}
var _open := ""
var _panel: PanelContainer
var _list: VBoxContainer
var _rows := {}         # id -> [button, effect label, coin picture, price label]
var _pointer: TextureRect


func setup(main: Node, layer: Node2D, ui: CanvasLayer) -> void:
	_main = main
	for id in UPGRADES:
		levels[id] = 0
	for station in STATIONS:
		var sign: Node2D = Sign.new()
		sign.station = station
		sign.label = STATIONS[station].label
		sign.position = STATIONS[station].at
		layer.add_child(sign)
		_signs[station] = sign
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Art.plate(Color8(74, 40, 38), 6, 8))
	_panel.visible = false
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	_panel.add_child(_list)
	ui.add_child(_panel)
	# The mouse pointer is hidden (the hand is the pointer), but the hand is
	# drawn under the interface, so over a button a glove is shown instead.
	_pointer = TextureRect.new()
	_pointer.texture = Art.tex_doubled("hand_fist")
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.z_index = 100
	_pointer.visible = false
	ui.add_child(_pointer)
	for id in UPGRADES:
		_apply(id)


# --- What each upgrade is worth ----------------------------------------------

func level(id: String) -> int:
	return levels[id]


func is_maxed(id: String) -> bool:
	return levels[id] >= UPGRADES[id].levels


func price(id: String) -> int:
	var info: Dictionary = UPGRADES[id]
	return roundi(info.cost * pow(info.growth, levels[id]))


func can_buy(id: String) -> bool:
	return not is_maxed(id) and _main.coins_made >= price(id)


## The number an upgrade stands at, at a given level.
func _value(id: String, at_level: int) -> float:
	var info: Dictionary = UPGRADES[id]
	match id:
		"melt":
			return info.base * pow(info.step, at_level)            # Seconds per batch.
		"shield", "spit":
			return info.base - info.step * (at_level - 1)          # Seconds to recharge.
	return info.base + info.step * at_level


## How that number is written on the panel.
func _shown(id: String, at_level: int) -> String:
	var v := _value(id, at_level)
	match id:
		"melt", "shield", "spit":
			return "%.1fS" % v
		"coins":
			return "X%.1f" % (v / UPGRADES[id].base)
		"mallet", "broom":
			return "X%.2f" % (v / UPGRADES[id].base)
		"vacuum":
			return "LV%d" % at_level
	return str(roundi(v))


## The middle of a row: what buying it changes.
func _effect_text(id: String) -> String:
	var at: int = levels[id]
	var one_off: bool = UPGRADES[id].levels == 1
	if id == "auto" and at > 0:
		return "ON" if auto_order_on else "OFF"
	if is_maxed(id):
		return "OWNED" if one_off else "%s MAX" % _shown(id, at)
	if id == "aquarium":
		return "OWNED" if _main.triage.tank.aquarium else "BOSS FIGHT!"
	if at == 0 and id in ["vacuum", "chute", "auto", "shield", "spit"]:
		return "NEW"
	return "%s > %s" % [_shown(id, at), _shown(id, at + 1)]


# --- Buying --------------------------------------------------------------------

func buy(id: String) -> void:
	if _main.triage.lost:
		return
	if id == "auto" and levels[id] > 0:
		auto_order_on = not auto_order_on
		_main._sfx.play("collect", 1.2 if auto_order_on else 0.8)
		return
	if not can_buy(id):
		_main._sfx.play("clunk")
		return
	var info: Dictionary = UPGRADES[id]
	var at := _station_point(info.station)
	_main.take_coins(price(id), at)
	levels[id] += 1
	_apply(id)
	_main._sfx.play("ding")
	_main._sfx.play("clang", 1.2)
	var fx: Node2D = _main._spawn_fx(at + Vector2(0, -60))
	fx.add_text(info.name + (" UP!" if levels[id] > 1 or _value(id, 0) != 0.0 else "!"), Color8(150, 240, 120), 34, 1.1)
	fx.add_sparks(14, 600.0, Color8(150, 240, 120))
	fx.add_ring(150.0, 0.3, Color(0.6, 0.95, 0.5, 0.8))
	_main._camera.add_trauma(0.2)
	if randf() < 0.5:
		_main.triage.tank.say((TANK_LINES if info.station == "tank" else BUY_LINES).pick_random(), 1.8)
	bought.emit(id, levels[id])
	if id == "aquarium":
		# The new tank is on its way, and so is something else.
		close()
		_main.boss.start()


## Puts an upgrade's current level into the game.
func _apply(id: String) -> void:
	var at: int = levels[id]
	var v := _value(id, at)
	var machine: Node2D = _main.machine
	var hand: Node2D = _main.get_node("Hand")
	var tank: Node2D = _main.triage.tank
	match id:
		"melt":
			machine.melt_time = v
		"batch":
			machine.batch_size = roundi(v)
		"coins":
			machine.coins_per_scrap = v
		"hopper":
			machine.hopper_size = roundi(v)
		"power":
			_main.mallet_damage = roundi(v)
		"mallet":
			hand.hit_radius = v
			hand.mallet_zoom = v / UPGRADES[id].base
		"broom":
			hand.broom_width = v
		"net":
			hand.net_capacity = roundi(v)
			hand.net_radius = 70.0 + 9.0 * at
		"vacuum":
			if at > 0:
				var vacuum: Node2D = _main.add_vacuum()
				vacuum.speed = 220.0 + 55.0 * (at - 1)
				vacuum.capacity = 30 + 15 * (at - 1)
				vacuum.suck_radius = 80.0 + 12.0 * (at - 1)
		"chute":
			if at > 0:
				_main.set_chute(true)
		"auto":
			auto_order_on = at > 0
		"heart":
			tank.set_hearts(roundi(v) + (1 if tank.aquarium else 0))   # The aquarium has one more.
		"shield":
			tank.shield_time = v if at > 0 else 0.0
		"spit":
			_main.triage.spit_time = v if at > 0 else 0.0


# --- The signs and the panel -----------------------------------------------------

func _station_point(station: String) -> Vector2:
	return (_signs[station] as Node2D).global_position


## A click or tap in the world. Returns true if a sign used it.
func on_press(point: Vector2) -> bool:
	if _main.triage.lost or _main.boss.is_active():
		return false
	for station in _signs:
		if _signs[station].is_hit(point):
			if _open == station:
				close()
			else:
				open(station)
			_main._sfx.play("collect", 1.1)
			return true
	close()
	return false


func is_open() -> bool:
	return _open != ""


func open(station: String) -> void:
	close()
	_open = station
	_signs[station].open = true
	for id in UPGRADES:
		if UPGRADES[id].station == station:
			_add_row(id)
	_panel.visible = true
	_panel.reset_size()
	_refresh()


func close() -> void:
	if _open == "":
		return
	_signs[_open].open = false
	_open = ""
	_panel.visible = false
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_rows.clear()


func _add_row(id: String) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	Art.style_button(b)
	b.custom_minimum_size = Vector2(400, 36)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = UPGRADES[id].name
	b.add_theme_color_override("font_disabled_color", Color8(206, 180, 166))
	b.pressed.connect(buy.bind(id))
	_list.add_child(b)
	var right := HBoxContainer.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.grow_vertical = Control.GROW_DIRECTION_BOTH
	right.position += Vector2(-10, -2)
	right.add_theme_constant_override("separation", 6)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var effect := Label.new()
	effect.add_theme_font_size_override("font_size", 16)
	effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(effect)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(4, 0)
	right.add_child(gap)
	var coin := TextureRect.new()
	coin.texture = Art.tex_doubled("coin")
	coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(coin)
	var amount := Label.new()
	amount.add_theme_font_size_override("font_size", 16)
	amount.add_theme_color_override("font_color", Color8(255, 220, 120))
	amount.custom_minimum_size = Vector2(44, 0)
	right.add_child(amount)
	b.add_child(right)
	_rows[id] = [b, effect, coin, amount]


func _refresh() -> void:
	for id in _rows:
		var b: Button = _rows[id][0]
		var effect: Label = _rows[id][1]
		var amount: Label = _rows[id][3]
		var toggle: bool = id == "auto" and levels[id] > 0
		var done := is_maxed(id) and not toggle
		effect.text = _effect_text(id)
		amount.text = "" if is_maxed(id) else str(price(id))
		_rows[id][2].visible = not is_maxed(id)
		amount.visible = not is_maxed(id)
		b.disabled = done or (not toggle and not can_buy(id))
		# Too dear: the row goes dark and the price red, but it stays readable.
		var dim := b.disabled and not done
		effect.add_theme_color_override("font_color", Color8(150, 240, 120) if not dim else Color8(150, 176, 132))
		amount.add_theme_color_override("font_color", Color8(255, 220, 120) if not dim else Color8(255, 120, 90))
		if done:
			b.add_theme_color_override("font_disabled_color", Color8(252, 240, 214))
			b.add_theme_stylebox_override("disabled", Art.plate(Color8(120, 84, 60)))


## A place in the world, as a place on the interface (which is drawn at
## twice the world view's resolution).
func _to_ui(world: Vector2) -> Vector2:
	return (_main.get_viewport().get_canvas_transform() * world) * 2.0


func _process(_delta: float) -> void:
	var tank: Node2D = _main.triage.tank
	var lost: bool = _main.triage.lost
	_signs.tank.position = tank.position + STATIONS.tank.at
	for station in _signs:
		var sign: Node2D = _signs[station]
		sign.visible = not lost and not _main.boss.is_active()
		sign.lively = false
		sign.near = sign.global_position.distance_to(_main.get_node("Hand").global_position) < 170.0
	for id in UPGRADES:
		if can_buy(id):
			_signs[UPGRADES[id].station].lively = true
	if lost or _main.boss.is_active():
		close()
	_place_pointer()
	if _open == "":
		return
	_refresh()
	# The panel sits above the thing if there is room, otherwise below it.
	var foot: Vector2 = tank.position if _open == "tank" else STATIONS[_open].at
	var box: Rect2 = STATIONS[_open].box
	box.position += foot
	var top := _to_ui(box.position)
	var bottom := _to_ui(box.end)
	var size := _panel.size
	var screen := _panel.get_viewport_rect().size
	var ceiling := 64.0 if _main.views.in_junkyard() else 6.0
	var at := Vector2((top.x + bottom.x) * 0.5 - size.x * 0.5, top.y - size.y - 6.0)
	if at.y < ceiling:
		at.y = bottom.y + 6.0
	at.x = clampf(at.x, 6.0, screen.x - size.x - 6.0)
	at.y = clampf(at.y, ceiling, screen.y - size.y - 6.0)
	_panel.position = (at / 2.0).round() * 2.0


## Shows a glove where the mouse is while it is over a button or a panel.
func _place_pointer() -> void:
	var viewport := _panel.get_viewport()
	var over := viewport.gui_get_hovered_control()
	_pointer.visible = over != null and over.mouse_filter == Control.MOUSE_FILTER_STOP and not over is SubViewportContainer
	if _pointer.visible:
		var mouse := viewport.get_mouse_position()
		_pointer.position = ((mouse - Vector2(_pointer.texture.get_size().x * 0.35, 4.0)) / 2.0).round() * 2.0
		_pointer.move_to_front()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_ESCAPE:
		close()
