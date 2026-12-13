extends Node2D
## The boss fight: The Compactor comes for Bubbles' new tank.
##
## You steer Bubbles himself: WASD (or the arrow keys) roll his bowl, and
## Space (or Shift, or a click) is a dash the way he is rolling. While he
## dashes nothing can hurt him, so you dash through what you can't roll away
## from. Every attack lands on a beat of the music and shows where it will
## land a beat or more early. The laser volleys (from the lamps round the
## yard) fire on the first and third beat of each bar. The boss can only be hurt while its mouth hangs open, after it has
## worn itself out or crashed into the wall: dash into the mouth. A dash
## started on the beat does double damage.
##
## The bowl's hearts are the same hearts as in the workshop, so the bowl's
## upgrades count here: extra hearts, the bubble shield (blocks a hit) and
## the water spit (chips at the boss).
##
## Music: "Boss Fight" by Juhani Junkala (CC0, see music/LICENCE.txt), 174
## beats per minute. All timing below is counted in its beats.

signal ended(won: bool)

const Art := preload("res://art.gd")
const Layout := preload("res://layout.gd")
const Boss := preload("res://boss.gd")
const Hand := preload("res://hand.gd")
const Sfx := preload("res://sfx.gd")

enum State { OFF, INTRO, FIGHT, WON, LOST }

const BPM := 174.0
const BEAT := 60.0 / BPM
## Circles on the floor are drawn as ovals this much flatter than wide, and
## distances are measured the same way, so what you see is what hits.
const SQUASH := 0.6
## Where the boss stands between attacks.
const HOME := Vector2(-500, -95)
const JUNK := ["junk_can", "junk_toaster", "junk_kettle", "junk_radio", "junk_tv", "junk_bucket", "junk_paint", "junk_microwave"]
## What the boss does, in order, in each of its three phases.
const MOVES := {
	1: ["slams", "beams", "rings", "rain", "charge"],
	2: ["beams", "charge", "slams", "rings", "rain"],
	3: ["beams", "charge", "slams", "beams", "rain", "rings"],
}
## The laser volleys in each phase, one every 2 beats. cols: up and down the
## yard. rows: across it. x: a cross aimed at Bubbles. lattice: diagonals
## both ways, diamonds to stand in. grid: cols and rows at once.
const VOLLEYS := {
	1: ["cols", "rows", "cols", "x"],
	2: ["cols", "rows", "x", "lattice", "cols", "x"],
	3: ["lattice", "x", "grid", "x", "lattice", "grid", "x", "x"],
}
const PHASE_NAMES := {2: "PHASE 2: RAMPAGE", 3: "PHASE 3: MELTDOWN"}

@export_group("Bubbles")
## Rolling speed, and the dash: its speed, how long it lasts and how long
## before the next one.
@export var roll_speed := 640.0
@export var dash_speed := 1750.0
@export var dash_time := 0.2
@export var dash_cooldown := 0.5
## A dash started this close to a beat (seconds, either side) is "on beat".
@export var beat_window := 0.065
## Seconds nothing can hurt him after a hit.
@export var hurt_grace := 1.2

@export_group("The boss")
## How many dashes into its mouth it takes (an on-beat dash counts double).
@export var boss_hits := 18.0
## The most dashes that can land each time its mouth opens: then it snaps shut.
@export var hits_per_opening := 3
## Beats its mouth stays open, in phase 1, 2 and 3.
@export var open_beats := [8, 7, 6]
## Beats of warning before a slam or a piece of falling junk lands.
@export var warn_beats := 3
@export var slam_radius := 115.0
@export var rain_radius := 80.0
## How fast a shockwave ring spreads, and how thick it is.
@export var ring_speed := 560.0
@export var ring_width := 44.0
## Half the height of the lane it charges down.
@export var lane_half := 105.0
## Coins it bursts into when beaten.
@export var reward := 250
## Losing gives Bubbles one more heart on the next try, up to this many.
@export var help_hearts := 2

@export_group("Lasers")
## Beats of warning (the faint stripes) before a volley fires.
@export var beam_warn := 2
## Beats a beam stays hot after it fires.
@export var beam_hold := 0.75
## Half the width of a beam (what hurts).
@export var beam_half := 34.0
## Space between beams across the yard, in phase 1, 2 and 3.
@export var beam_gap := [285.0, 250.0, 215.0]

var state := State.OFF
## Fights lost so far.
var losses := 0
## Beats since the music started.
var beat := 0.0
var hits_left := 18.0
var phase := 1

var _main: Node
var _triage: Node
var _tank: Node2D
var _hand: Node2D
var _boss: Node2D
var _music: AudioStreamPlayer
var _calm: AudioStreamPlayer
var _ground: Node2D
var _sky: Node2D
var _beams: Node2D
var _flash: ColorRect
var _flash_left := 0.0
var _arena := Layout.JUNKYARD.grow(-70.0)
## Scripted runs (shot.gd) are not played in real time, so they count beats
## by the game's clock instead of the music's. ART_REALCLOCK keeps the music's.
var _scripted := OS.has_environment("ART_SHOT") and not OS.has_environment("ART_REALCLOCK")

# Bubbles.
var _ball := Vector2.ZERO        # Where the bowl touches the floor.
var _vel := Vector2.ZERO
var _last_dir := Vector2.RIGHT
## Scripted runs (shot.gd) steer by naming a point to roll toward, as if
## the keys were held that way. Left at INF, the keys steer.
var steer := Vector2.INF
var _dash_left := 0.0
var _dash_wait := 0.0
var _dash_dir := Vector2.RIGHT
var _dash_used := false          # This dash has already hit (or bounced off) the boss.
var _dash_on_beat := false
var _grace := 0.0
var _trail: Array = []           # [point, seconds left] of the dash's spray.
var _spit_wait := 0.0

# The music's clock.
var _song := 0.0
var _loops := 0
var _last_pos := 0.0

# The boss.
var _hazards: Array = []
var _todo: Array = []            # [beat, what to call]
var _move_end := 0.0
var _step := 0
var _open_until := -1.0
var _opening_hits := 0           # Dashes landed since its mouth last opened.
var _night_was := false         # Whether the night look was on before the fight.
var _dark := false              # True while the fight has the lights down.
var _charging := false
var _lane_y := 0.0
var _glide := []                 # [from, to, first beat, last beat]
var _won_at := 0.0
var _seconds := 0.0              # How long the fight has gone on.

# Interface.
var _top: VBoxContainer
var _bar: Control
var _hint: Label
var _banner: Label
var _banner_left := 0.0


func setup(main: Node, layer: Node2D, ui: CanvasLayer) -> void:
	_main = main
	_triage = main.triage
	_tank = _triage.tank
	_hand = main.get_node("Hand")
	# Warnings are painted on the floor, under everything that stands on it.
	_ground = Node2D.new()
	main.add_child(_ground)
	main.move_child(_ground, main.get_node("Floor").get_index() + 1)
	_ground.draw.connect(_draw_ground)
	# The warnings glow: the dark of the fight doesn't dim them.
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_ground.material = glow
	# What falls out of the sky is drawn over everything.
	_sky = Node2D.new()
	_sky.z_index = 12
	main.add_child(_sky)
	_sky.draw.connect(_draw_sky)
	# Lasers glow: added on top of what is under them, and the dark doesn't dim them.
	_beams = Node2D.new()
	_beams.z_index = 11
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_beams.material = add
	main.add_child(_beams)
	_beams.draw.connect(_draw_beams)
	_boss = Boss.new()
	_boss.visible = false
	layer.add_child(_boss)

	_music = AudioStreamPlayer.new()
	_music.stream = load("res://music/boss_fight.ogg")
	(_music.stream as AudioStreamOggVorbis).loop = true
	_music.volume_db = -7.0
	add_child(_music)
	_calm = AudioStreamPlayer.new()
	_calm.stream = load("res://music/workshop.ogg")
	(_calm.stream as AudioStreamOggVorbis).loop = true
	_calm.volume_db = -17.0
	add_child(_calm)
	if not _scripted:
		_calm.play()

	# The boss's name and health, where the order buttons usually are.
	_top = VBoxContainer.new()
	_top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_top.position.y = 10
	_top.add_theme_constant_override("separation", 2)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "THE COMPACTOR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color8(255, 220, 120))
	title.add_theme_color_override("font_outline_color", Art.OUTLINE)
	title.add_theme_constant_override("outline_size", 8)
	_top.add_child(title)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(480, 22)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_top.add_child(_bar)
	_top.visible = false
	ui.add_child(_top)
	_hint = _label(16)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.position.y -= 16
	_hint.text = "WASD: ROLL  ·  SPACE (OR SHIFT, OR CLICK): DASH\nDASH THROUGH ATTACKS  ·  DASH INTO ITS MOUTH WHEN IT OPENS"
	ui.add_child(_hint)
	# A quick white flash over everything when a volley fires.
	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_flash)
	ui.move_child(_flash, 0)
	_banner = _label(32)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.position.y -= 250
	ui.add_child(_banner)


func _label(font_size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color8(252, 240, 214))
	l.add_theme_color_override("font_outline_color", Art.OUTLINE)
	l.add_theme_constant_override("outline_size", 8 if font_size <= 16 else 12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	return l


## True from the siren to the end of the fight (won or lost).
func is_active() -> bool:
	return state != State.OFF


func set_muted(muted: bool) -> void:
	_music.volume_db = -80.0 if muted else -7.0
	_calm.volume_db = -80.0 if muted else -17.0


# --- Starting and ending ----------------------------------------------------------

func start() -> void:
	if state == State.INTRO or state == State.FIGHT or state == State.WON or _triage.lost:
		return
	_main.upgrades.close()
	# Clear the yard: this is between Bubbles and the boss.
	for group in ["junk", "rocks", "scrap"]:
		for node in get_tree().get_nodes_in_group(group):
			if group != "scrap":
				_main._spawn_fx(node.global_position).add_dust(4, 50.0)
			elif node.in_mint:
				continue
			node.queue_free()
	var vacuum: Node2D = _main.get_node("Junk").get_node_or_null("Vacuum")
	if vacuum:
		vacuum.visible = false
		vacuum.set_process(false)
	state = State.INTRO
	hits_left = boss_hits
	phase = 1
	beat = 0.0
	_song = 0.0
	_loops = 0
	_last_pos = 0.0
	_seconds = 0.0
	_step = 0
	_hazards.clear()
	_todo.clear()
	_glide.clear()
	_trail.clear()
	_open_until = -1.0
	_charging = false
	_grace = 0.0
	_dash_left = 0.0
	_dash_wait = 0.0
	_spit_wait = 3.0
	# Bubbles hops off his stool and rolls.
	_ball = _arena.grow(-60.0).get_center() + Vector2(0, 170)
	_vel = Vector2.ZERO
	_tank.rolling = true
	_tank.position = _ball + Vector2(0, 80)
	var help := mini(losses, help_hearts)
	_tank.set_bonus_hearts(help)
	if help > 0:
		_at(3.0, func(): _main._spawn_fx(_tank.bowl_point() + Vector2(0, -70)).add_text(
			"+%d HEART%s THIS TRY" % [help, "S" if help > 1 else ""], Color8(120, 230, 255), 26, 1.6))
	_hand.pointer_only = true
	_hand.visible = false
	Hand.bounds = _arena
	_boss.position = HOME
	_boss.pose = "idle"
	_boss.facing = 1.0
	_boss.open = false
	_boss.drop = 1500.0
	_boss.visible = false
	_calm.stop()
	_music.play()
	# The lights go out for the fight.
	if not _dark:
		_night_was = _main.night.on
		_dark = true
	_main.night.set_on(true)
	_main.night.follow(_boss)
	_top.visible = true
	_hint.visible = true
	_say("WARNING!", 2.4)
	_main._sfx.play("siren")
	_tank.say("What is THAT?!", 2.5)
	# The way in: it drops out of the sky on beat 8 and roars on beat 12.
	_at(4.0, func(): _boss.visible = true)
	_at(8.0, _land)
	_at(12.0, _roar)
	_at(15.0, _pose.bind("idle", 0.0))
	_at(16.0, _begin)


func _begin() -> void:
	state = State.FIGHT
	_move_end = 16.0
	_say("FIGHT!", 0.9)


func _land() -> void:
	_boss.drop = 0.0
	_boss.shake = 14.0
	_main._camera.add_trauma(0.9)
	_main._sfx.play("explode", 0.7)
	var fx: Node2D = _main._spawn_fx(_boss.global_position)
	fx.add_dust(18, 160.0)
	fx.add_ring(420.0, 0.4, Color(1.0, 0.8, 0.5, 0.8))
	_say("THE COMPACTOR", 2.2)


func _roar() -> void:
	_pose("windup", 10.0)
	_main._camera.add_trauma(0.5)
	_main._sfx.play("rumble", 0.7)
	_main._sfx.play("roar", 0.6)
	_tank.say("I want my NEW TANK!", 2.0)


func _win() -> void:
	state = State.WON
	_won_at = beat
	_hazards.clear()
	_todo.clear()
	_glide.clear()
	_charging = false
	_open_until = -1.0
	_boss.open = false
	_boss.pose = "dead"
	_hint.visible = false
	_say("SCRAPPED!", 2.5)
	var first := ceilf(beat)
	for i in 8:
		_at(first + i, _boom)
	_at(first + 8.0, _pay_out)
	_at(first + 22.0, _end.bind(true))


func _boom() -> void:
	var at := _boss.global_position + Vector2(randf_range(-110, 110), randf_range(-170, -10))
	var fx: Node2D = _main._spawn_fx(at)
	fx.add_blast(70.0)
	fx.add_sparks(14, 800.0, Color(1.0, 0.7, 0.3))
	_main._camera.add_trauma(0.45)
	_main._sfx.play("explode", randf_range(0.9, 1.3))
	_boss.shake = 12.0
	_boss.flash = 0.7


func _pay_out() -> void:
	_main.add_coins(reward, _boss.global_position + Vector2(0, -90))
	_main._spill(_boss.global_position + Vector2(0, 40), 60)
	var fx: Node2D = _main._spawn_fx(_boss.global_position + Vector2(0, -120))
	fx.add_blast(150.0)
	fx.add_ring(520.0, 0.5, Color(1.0, 0.9, 0.5, 0.9))
	fx.add_text("+%d COINS" % reward, Color8(255, 220, 120), 44, 1.6)
	_main._camera.add_trauma(1.0)
	_main._sfx.play("explode", 0.6)
	_main._sfx.play("ding")
	_boss.visible = false
	_tank.say("...fine. It'll do.", 5.0)
	_say("BUBBLES GETS HIS AQUARIUM!", 4.5)


## Back to the workshop.
func _end(won: bool) -> void:
	state = State.OFF
	_music.stop()
	if not _scripted:
		_calm.play()
	_hazards.clear()
	_todo.clear()
	_boss.visible = false
	_top.visible = false
	_hint.visible = false
	_tank.rolling = false
	_tank.set_bonus_hearts(0)
	# Won: the new tank goes where the bowl used to stand.
	_tank.position = Layout.TANK if won else Layout.clamp_to_room(_ball + Vector2(0, 80), 90.0)
	_hand.pointer_only = false
	_hand.visible = true
	Hand.bounds = Layout.JUNKYARD.merge(Layout.MINT).grow(10.0)
	var vacuum: Node2D = _main.get_node("Junk").get_node_or_null("Vacuum")
	if vacuum:
		vacuum.visible = true
		vacuum.set_process(true)
	_main.night.follow(null)
	_main.night.set_on(_night_was)
	_dark = false
	if won:
		_tank.set_aquarium()
		var total := int(_seconds)
		_say("THE COMPACTOR IS SCRAP!  %d:%02d" % [total / 60, total % 60], 5.0)
	ended.emit(won)
	_ground.queue_redraw()
	_sky.queue_redraw()


## After losing: the bowl is mended and the fight starts again, with one
## more heart for each loss so far (up to help_hearts).
func retry() -> void:
	if state != State.LOST:
		return
	_triage.revive()
	_boss.visible = false
	state = State.OFF
	start()


## Keys the fight uses. Returns true if it used the key.
func handle_key(keycode: int) -> bool:
	if keycode in [KEY_SPACE, KEY_SHIFT]:
		dash()
		return true
	return false


# --- The music's clock ----------------------------------------------------------------

func _advance_clock(delta: float) -> void:
	if _scripted or not _music.playing:
		_song += delta       # Scripted runs are not played in real time.
	else:
		var pos := _music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		if pos < _last_pos - 1.0:
			_loops += 1
		_last_pos = pos
		_song = maxf(_song, _loops * _music.stream.get_length() + pos)
	beat = _song / BEAT


func _at(when: float, what: Callable) -> void:
	_todo.append([when, what])


func _run_todo() -> void:
	var due: Array = []
	for item in _todo:
		if item[0] <= beat:
			due.append(item)
	due.sort_custom(func(a, b): return a[0] < b[0])
	for item in due:
		_todo.erase(item)
	for item in due:
		item[1].call()


# --- The boss's moves -----------------------------------------------------------------

func _pose(pose: String, shake := 0.0) -> void:
	_boss.pose = pose
	_boss.shake = maxf(_boss.shake, shake)


func _next_move() -> void:
	var first := maxf(ceilf(beat), _move_end)
	var list: Array = MOVES[phase]
	var move: String = list[_step % list.size()]
	_step += 1
	var length := 4
	match move:
		"slams":
			length = _move_slams(first, [3, 4, 6][phase - 1], [2, 2, 1][phase - 1])
		"rings":
			length = _move_rings(first, [2, 3, 4][phase - 1], [4, 2, 2][phase - 1])
		"rain":
			length = _move_rain(first, [6, 8, 10][phase - 1])
		"charge":
			length = _move_charge(first)
		"beams":
			length = _move_beams(first)
	_move_end = first + length


## Weights drop where Bubbles is, one after another.
func _move_slams(first: float, count: int, gap: int) -> int:
	_at(first, _pose.bind("windup", 4.0))
	for i in count:
		var hit := first + warn_beats + i * gap
		_at(hit - warn_beats, _warn_drop.bind(hit, "weight", slam_radius, 0.0))
		_at(hit, _pose.bind("slam", 6.0))
		_at(hit + 0.5, _pose.bind("windup", 0.0))
	var last := first + warn_beats + (count - 1) * gap
	_at(last + 0.75, _pose.bind("idle", 0.0))
	return int(last - first) + 2


## Junk rains down around Bubbles, one piece a beat.
func _move_rain(first: float, count: int) -> int:
	_at(first, _pose.bind("windup", 4.0))
	for i in count:
		var hit := first + warn_beats + i
		_at(hit - warn_beats, _warn_drop.bind(hit, JUNK.pick_random(), rain_radius, 0.0 if i % 3 == 0 else 280.0))
	var last := first + warn_beats + count - 1
	_at(last + 0.5, _pose.bind("idle", 0.0))
	return int(last - first) + 2


func _warn_drop(hit: float, picture: String, radius: float, scatter: float) -> void:
	var at := _ball + _vel * 0.2 + Vector2.from_angle(randf() * TAU) * randf_range(scatter * 0.5, scatter) * Vector2(1.0, SQUASH)
	at = at.clamp(_arena.position, _arena.end)
	_hazards.append({kind = "drop", at = at, radius = radius, warn = beat, hit = hit, gone = hit + 1.75, picture = picture, done = false})


## It stomps, and a ring spreads across the yard: dash through it. Then it
## is out of breath, and its mouth hangs open.
func _move_rings(first: float, count: int, gap: int) -> int:
	for i in count:
		var stomp := first + 2 + i * gap
		_at(stomp - 1.0, _pose.bind("windup", 4.0))
		_at(stomp, _stomp)
	var last := first + 2 + (count - 1) * gap
	var open: int = open_beats[phase - 1]
	_at(last + 1.0, _open_mouth.bind(last + 1.0 + open))
	return int(last - first) + 1 + open + 1


func _stomp() -> void:
	_pose("slam", 10.0)
	_main._camera.add_trauma(0.4)
	_main._sfx.play("thud", 0.6)
	_main._sfx.play("rumble", 1.2)
	_hazards.append({kind = "ring", at = _boss.global_position + Vector2(0, -20), start = beat, gone = beat + 2400.0 / ring_speed / BEAT, done = false})
	_main._spawn_fx(_boss.global_position).add_dust(8, 120.0)


## It lines up with Bubbles at the side of the yard, lights up its lane,
## charges across, and crashes into the far wall with its mouth open.
func _move_charge(first: float) -> int:
	var open: int = open_beats[phase - 1]
	_at(first, _charge_setup.bind(first))
	_at(first + 2.0, _pose.bind("charge", 5.0))
	_at(first + 6.0, _charge_go.bind(first + 6.0))
	_at(first + 8.0, _charge_crash.bind(first + 8.0 + open))
	_at(first + 8.0 + open, _go_home.bind(first + 8.0 + open))
	return 8 + open + 2


func _charge_setup(first: float) -> void:
	# Start from the side Bubbles is not on, so there is time to get clear.
	var from_left := _ball.x > _arena.get_center().x
	_lane_y = clampf(_ball.y, _arena.position.y + 110.0, _arena.end.y - 50.0)
	var x := _arena.position.x + 70.0 if from_left else _arena.end.x - 70.0
	_boss.facing = -1.0 if from_left else 1.0   # The picture leans to the left.
	_glide = [_boss.position, Vector2(x, _lane_y + 45.0), first, first + 2.0]
	_pose("windup", 4.0)
	_hazards.append({kind = "lane", y = _lane_y, warn = first, hit = first + 6.0, gone = first + 8.0, done = true})
	_main._sfx.play("siren", 1.4)


func _charge_go(first: float) -> void:
	_charging = true
	var x := _arena.end.x - 70.0 if _boss.position.x < _arena.get_center().x else _arena.position.x + 70.0
	_glide = [_boss.position, Vector2(x, _boss.position.y), first, first + 2.0]
	_main._sfx.play("whoosh", 0.6)


func _charge_crash(open_until: float) -> void:
	_charging = false
	_boss.shake = 16.0
	_main._camera.add_trauma(0.8)
	_main._sfx.play("explode", 0.8)
	var fx: Node2D = _main._spawn_fx(_boss.global_position + Vector2(0, -80))
	fx.add_dust(16, 140.0)
	fx.add_text("CRASH!", Color8(255, 220, 120), 40, 0.9)
	_open_mouth(open_until)


## Laser volleys from the lamps round the yard, one every 2 beats, each
## landing on the first or third beat of a bar. Then it has overheated and
## its mouth hangs open.
func _move_beams(first: float) -> int:
	var list: Array = VOLLEYS[phase]
	# The first volley lands on the next bar that leaves time for its warning.
	var hit := ceilf((first + beam_warn) / 4.0) * 4.0
	_at(first, _pose.bind("windup", 4.0))
	_at(first, func(): _main._sfx.play("siren", 1.6))
	for i in list.size():
		var at := hit + i * 2.0
		_at(at - beam_warn, _warn_volley.bind(list[i], at, i))
		_at(at, _fire_volley)
	var last := hit + (list.size() - 1) * 2.0
	var open: int = open_beats[phase - 1]
	var done := last + beam_hold + 1.0
	_at(done, _overheat.bind(done + open))
	return int(done - first) + open + 1


func _overheat(open_until: float) -> void:
	_main._spawn_fx(_boss.core_point() + Vector2(0, -60)).add_text("OVERHEATED!", Color8(255, 150, 60), 32, 0.9)
	_main._sfx.play("splash", 0.6)
	_open_mouth(open_until)


## Lays out one volley's beams and starts their warning.
func _warn_volley(pattern: String, hit: float, index: int) -> void:
	var gap: float = beam_gap[phase - 1]
	var lines: Array = []       # [a point on the beam, its direction]
	var flip := float(index % 2) * 0.5
	match pattern:
		"cols", "grid":
			var x := _arena.position.x + gap * (0.25 + flip)
			if pattern == "grid":
				x = _arena.position.x + randf() * gap
			while x < _arena.end.x:
				lines.append([Vector2(x, 0.0), Vector2.DOWN])
				x += gap
			if pattern == "grid":
				var y := _arena.position.y + gap * (0.3 + flip * 0.5)
				while y < _arena.end.y:
					lines.append([Vector2(0.0, y), Vector2.RIGHT])
					y += gap
		"rows":
			var y := _arena.position.y + gap * (0.2 + flip)
			while y < _arena.end.y:
				lines.append([Vector2(0.0, y), Vector2.RIGHT])
				y += gap * 0.8
		"x":
			# Crossing where Bubbles is heading: get off the spot.
			var at := (_ball + _vel * 0.15).clamp(_arena.position, _arena.end)
			for angle in [deg_to_rad(35.0), deg_to_rad(145.0)]:
				lines.append([at, Vector2.from_angle(angle)])
			if phase >= 2:
				lines.append([at, Vector2.RIGHT])
			_hazards.append({kind = "cross", at = at, warn = beat, gone = hit})
		"lattice":
			var shift := randf() * gap * 1.3
			for angle in [deg_to_rad(40.0), deg_to_rad(140.0)]:
				var dir := Vector2.from_angle(angle)
				var across := dir.orthogonal()
				for k in range(-6, 7):
					lines.append([_arena.get_center() + across * (k * gap * 1.3 + shift), dir])
	for line in lines:
		_hazards.append({kind = "beam", a = line[0], dir = line[1], warn = beat, hit = hit, gone = hit + beam_hold + 0.4, done = false})
	_main._sfx.play("zip", 0.55)


func _fire_volley() -> void:
	_pose("slam", 5.0)
	_main._camera.add_trauma(0.3)
	_main._sfx.play("zap")
	_flash_left = 1.0


## Where a beam crosses the yard: its two ends, or [] if it misses.
func _beam_ends(a: Vector2, dir: Vector2) -> Array:
	var box := _arena.grow(70.0)
	var t0 := -INF
	var t1 := INF
	for axis in 2:
		if absf(dir[axis]) < 0.0001:
			if a[axis] < box.position[axis] or a[axis] > box.end[axis]:
				return []
			continue
		var ta: float = (box.position[axis] - a[axis]) / dir[axis]
		var tb: float = (box.end[axis] - a[axis]) / dir[axis]
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	if t0 >= t1:
		return []
	return [a + dir * t0, a + dir * t1]


## True if a point is in a beam that is hot, or fires before the given beat.
## (The scripted player uses this to find somewhere safe.)
func beam_danger(point: Vector2, before: float, margin := 30.0) -> bool:
	for h in _hazards:
		if h.kind == "beam" and h.hit <= before and beat < h.hit + beam_hold:
			if absf((point - h.a).cross(h.dir)) < beam_half + margin:
				return true
	return false


func _go_home(first: float) -> void:
	_boss.facing = 1.0
	_glide = [_boss.position, HOME, first, first + 2.0]


func _open_mouth(until: float) -> void:
	_open_until = until
	_opening_hits = 0
	_boss.pose = "open"
	_boss.open = true


func _move_boss() -> void:
	if not _glide.is_empty():
		var k := clampf((beat - _glide[2]) / (_glide[3] - _glide[2]), 0.0, 1.0)
		_boss.position = (_glide[0] as Vector2).lerp(_glide[1], k if _charging else smoothstep(0.0, 1.0, k))
		if k >= 1.0:
			_glide.clear()
	if _boss.open and beat >= _open_until:
		_boss.open = false
		_boss.pose = "idle"
	# It bounces to the music.
	_boss.bob = 0.0 if _boss.pose == "dead" else pow(1.0 - fposmod(beat, 1.0), 2.0)
	if state == State.INTRO and beat < 8.0:
		_boss.drop = 1500.0 * pow(1.0 - clampf((beat - 4.0) / 4.0, 0.0, 1.0), 0.6)


# --- Bubbles ---------------------------------------------------------------------------

func _d(a: Vector2, b: Vector2) -> float:
	return Vector2(a.x - b.x, (a.y - b.y) / SQUASH).length()


func is_dashing() -> bool:
	return _dash_left > 0.0


## Space, Shift or a click: dash the way he is rolling (or last rolled).
func dash() -> void:
	if state != State.INTRO and state != State.FIGHT:
		return
	if _dash_wait > 0.0 or _triage.lost:
		return
	var dir := _last_dir
	var keys := _key_direction()
	if steer != Vector2.INF:
		if (steer - _ball).length() > 40.0:
			dir = (steer - _ball).normalized()
	elif keys != Vector2.ZERO:
		dir = keys
	var off := fposmod(_song, BEAT)
	_dash_on_beat = minf(off, BEAT - off) <= beat_window
	_dash_dir = dir
	_dash_left = dash_time * (1.25 if _dash_on_beat else 1.0)
	_dash_wait = dash_cooldown
	_dash_used = false
	_main._sfx.play("whoosh", 1.5 if _dash_on_beat else 1.2)
	if _dash_on_beat:
		_main._spawn_fx(_ball + Vector2(0, -150)).add_text("ON BEAT!", Color8(150, 240, 120), 26, 0.5)


func _key_direction() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v.normalized()


func _move_ball(delta: float) -> void:
	_dash_wait = maxf(_dash_wait - delta, 0.0)
	_grace = maxf(_grace - delta, 0.0)
	var want := _key_direction() * roll_speed
	if steer != Vector2.INF:
		var to: Vector2 = steer - _ball
		want = to.normalized() * roll_speed * clampf(to.length() / 110.0, 0.0, 1.0)
	_vel = _vel.lerp(want, 1.0 - exp(-14.0 * delta))
	if _dash_left > 0.0:
		_dash_left -= delta
		_ball += _dash_dir * dash_speed * delta
		_trail.append([_ball + Vector2(randf_range(-20, 20), randf_range(-12, 12)), 0.35])
		if _dash_left <= 0.0:
			_vel = _dash_dir * roll_speed
	else:
		_ball += _vel * delta
	if _vel.length() > 60.0:
		_last_dir = _vel.normalized()
	# The boss is solid: Bubbles rolls round it. A dash into it either
	# hurts it (mouth open) or bounces off.
	if _boss.visible and _boss.drop <= 0.0 and state != State.WON:
		var middle := _boss.global_position + Vector2(0, -20)
		var gap := _d(_ball, middle)
		if _dash_left > 0.0 and not _dash_used and gap < 200.0:
			_dash_used = true
			_dash_left = 0.0
			_vel = -_dash_dir * 520.0
			if _boss.open and state == State.FIGHT:
				_hurt_boss(2.0 if _dash_on_beat else 1.0)
			else:
				_main._sfx.play("clang", 1.3)
				_main._spawn_fx(_ball + Vector2(0, -90)).add_text("CLANK", Color(0.8, 0.8, 0.85), 26, 0.5)
		elif gap < 165.0 and gap > 0.0 and not _charging:
			var out := Vector2(_ball.x - middle.x, (_ball.y - middle.y) / SQUASH).normalized()
			_ball = middle + Vector2(out.x, out.y * SQUASH) * 165.0
	_ball = _ball.clamp(_arena.position, _arena.end)
	_tank.position = _ball + Vector2(0, 80)
	for item in _trail:
		item[1] -= delta
	_trail = _trail.filter(func(item): return item[1] > 0.0)


## Something landed on Bubbles. A dash, or the moments after a hit, save him.
func _hit_player(from: Vector2) -> void:
	if state != State.FIGHT or _grace > 0.0:
		return
	if _dash_left > 0.0:
		_main._spawn_fx(_ball + Vector2(0, -130)).add_text("DODGED!", Color8(190, 240, 246), 26, 0.5)
		_grace = 0.15
		return
	_grace = hurt_grace
	_triage._hit_tank(2)
	var away := (_ball - from).normalized()
	if away == Vector2.ZERO:
		away = Vector2.DOWN
	_vel = away * 700.0


func _hurt_boss(amount: float) -> void:
	hits_left = maxf(hits_left - amount, 0.0)
	_boss.flash = 1.0
	_boss.shake = 14.0
	var core: Vector2 = _boss.core_point()
	var fx: Node2D = _main._spawn_fx(core)
	fx.add_sparks(22, 900.0, Color(1.0, 0.8, 0.4))
	fx.add_pow(110.0)
	fx.add_ring(260.0, 0.3, Color(1.0, 0.9, 0.5, 0.9))
	fx.add_text("ON BEAT! X2" if amount >= 2.0 else "CRUNCH!", Color8(150, 240, 120) if amount >= 2.0 else Color8(255, 220, 120), 36, 0.8)
	_main._camera.add_trauma(0.6)
	_main._sfx.play("break", 0.7)
	_main._sfx.play("clang", 0.8)
	_main._spill(core + Vector2(0, 90), 6)
	if hits_left <= 0.0:
		_win()
		return
	_opening_hits += 1
	if _opening_hits >= hits_per_opening:
		# That's enough: it snaps its mouth shut.
		_open_until = beat
		_main._spawn_fx(core + Vector2(0, -120)).add_text("SNAP!", Color(0.8, 0.8, 0.85), 30, 0.6)
	var now := 1 if hits_left > boss_hits * 2.0 / 3.0 else (2 if hits_left > boss_hits / 3.0 else 3)
	if now != phase:
		phase = now
		_step = 0
		_say(PHASE_NAMES[phase], 1.6)
		_main._sfx.play("siren", 1.2)
		_main._sfx.play("roar", 0.75 if phase == 2 else 0.55)
		_tank.say(["It's getting ANGRY!", "Keep going, minion!"].pick_random(), 1.8)


func _check_hazards() -> void:
	for h in _hazards:
		match h.kind:
			"drop":
				if not h.done and beat >= h.hit:
					h.done = true
					var big: bool = h.picture == "weight"
					var fx: Node2D = _main._spawn_fx(h.at)
					fx.add_dust(10 if big else 6, h.radius)
					fx.add_ring(h.radius * 2.2, 0.3, Color(1.0, 0.7, 0.4, 0.8))
					_main._camera.add_trauma(0.4 if big else 0.22)
					_main._sfx.play("explode" if big else "thud", 1.1 if big else 0.9)
					if _d(_ball, h.at) < h.radius + 26.0:
						_hit_player(h.at)
			"beam":
				var off: float = (_ball - h.a).cross(h.dir)
				# The white core hurts: beam_half either side, plus the bowl's edge.
				if beat >= h.hit and beat < h.hit + beam_hold and absf(off) < beam_half + 14.0:
					_hit_player(_ball - h.dir.orthogonal() * signf(off) * 50.0)
			"ring":
				if not h.done:
					var radius: float = (beat - h.start) * BEAT * ring_speed
					var gap := _d(_ball, h.at)
					if absf(gap - radius) < ring_width * 0.5 + 18.0:
						h.done = true
						_hit_player(h.at)
					elif radius > gap + ring_width:
						h.done = true
	if _charging and absf(_ball.y - _lane_y) < lane_half + 14.0 and absf(_ball.x - _boss.position.x) < 150.0:
		_hit_player(_boss.position)
	_hazards = _hazards.filter(func(h): return beat < h.gone)


func _process(delta: float) -> void:
	_banner_left -= delta
	if _banner_left <= 0.0:
		_banner.visible = false
	if state == State.OFF:
		return
	_advance_clock(delta)
	_run_todo()
	if state == State.OFF:
		return          # The fight just ended.
	_move_boss()
	if state == State.INTRO or state == State.FIGHT:
		_seconds += delta
		_move_ball(delta)
		if _triage.lost:
			_lose()
			return
	elif state == State.WON:
		_move_ball(delta)
	if state == State.FIGHT:
		_check_hazards()
		if beat >= _move_end:
			_next_move()
		# The water spit upgrade chips at the boss.
		if _triage.spit_time > 0.0 and _boss.drop <= 0.0:
			_spit_wait -= delta
			if _spit_wait <= 0.0:
				_spit_wait = _triage.spit_time
				_tank.spit_at(_boss.core_point())
				_main._sfx.play("splash", 1.5)
				hits_left = maxf(hits_left - 0.25, 0.25)
				_boss.flash = 0.5
	_hint.visible = _hint.visible and beat < 40.0
	_flash_left = maxf(_flash_left - delta * 6.0, 0.0)
	_flash.color.a = 0.16 * _flash_left * _flash_left
	_ground.queue_redraw()
	_sky.queue_redraw()
	_beams.queue_redraw()
	_bar.queue_redraw()


func _lose() -> void:
	state = State.LOST
	losses += 1
	_music.stop()
	_todo.clear()
	_hazards.clear()
	_glide.clear()
	_charging = false
	_boss.open = false
	_boss.pose = "idle"
	_hint.visible = false
	_flash_left = 0.0
	_flash.color.a = 0.0
	_beams.queue_redraw()
	var help := mini(losses, help_hearts)
	_triage.show_lose_text("THE COMPACTOR WINS!\nPress R to fight it again%s." % (
		" (+%d heart%s)" % [help, "s" if help > 1 else ""] if help > 0 else ""))
	_ground.queue_redraw()
	_sky.queue_redraw()


func _say(text: String, seconds: float) -> void:
	_banner.text = text
	_banner.visible = true
	_banner_left = seconds


# --- Drawing ---------------------------------------------------------------------------

func _oval(item: CanvasItem, at: Vector2, radius: float, color: Color, width := -1.0) -> void:
	item.draw_set_transform(Art.snap(at), 0.0, Vector2(1.0, SQUASH))
	if width < 0.0:
		item.draw_circle(Vector2.ZERO, radius, color)
	else:
		item.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, color, width)
	item.draw_set_transform(Vector2.ZERO)


func _draw_ground() -> void:
	if state == State.OFF or state == State.LOST:
		return
	var red := Color8(240, 70, 50)
	var pulse := pow(1.0 - fposmod(beat, 1.0), 2.0)
	# Lamps along the top and bottom of the yard blink in turn on the beat,
	# and all together on the first beat of each bar.
	var turn := int(beat) % 2
	var bar_start := int(beat) % 4 == 0
	for i in 13:
		var x := _arena.position.x - 40.0 + i * (_arena.size.x + 80.0) / 12.0
		for y in [_arena.position.y - 52.0, _arena.end.y + 48.0]:
			var at: Vector2 = Art.snap(Vector2(x, y))
			var lit: bool = bar_start or i % 2 == turn
			if lit:
				_ground.draw_circle(at, 26.0, Color(1.0, 0.8, 0.4, 0.22 * pulse))
			_ground.draw_rect(Rect2(at - Vector2(7.5, 7.5), Vector2(15, 15)), Art.OUTLINE)
			_ground.draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), Color8(255, 220, 120).lerp(Color.WHITE, pulse * 0.6) if lit else Color8(112, 70, 60))
	for h in _hazards:
		match h.kind:
			"drop":
				if beat < h.hit:
					var k := clampf((beat - h.warn) / (h.hit - h.warn), 0.0, 1.0)
					_oval(_ground, h.at, h.radius, Color(red, 0.16))
					_oval(_ground, h.at, h.radius * k, Color(red, 0.38))
					_oval(_ground, h.at, h.radius, Color(red, 0.6 + 0.4 * pulse), 5.0)
				else:
					_oval(_ground, h.at, h.radius * 0.8, Color(Art.SHADOW, 0.3))
			"ring":
				var radius: float = (beat - h.start) * BEAT * ring_speed
				_oval(_ground, h.at, radius, Color(1.0, 0.86, 0.5, 0.95), ring_width)
				_oval(_ground, h.at, radius + ring_width * 0.5, Color(red, 0.9), 5.0)
				_oval(_ground, h.at, maxf(radius - ring_width * 0.5, 1.0), Color(Art.OUTLINE, 0.7), 5.0)
			"lane":
				if beat < h.hit + 2.0:
					var k := clampf((beat - h.warn) / (h.hit - h.warn), 0.0, 1.0)
					var lane := Rect2(_arena.position.x - 70.0, h.y - lane_half, _arena.size.x + 140.0, lane_half * 2.0)
					_ground.draw_rect(lane, Color(red, 0.14 + 0.2 * k))
					for edge in [lane.position.y, lane.end.y - 5.0]:
						_ground.draw_rect(Rect2(lane.position.x, edge, lane.size.x, 5.0), Color(red, 0.55 + 0.45 * pulse))
					# Chevrons march along the lane the way it will come.
					var way := 1.0 if _boss.facing < 0.0 else -1.0
					for i in 9:
						var x := lane.position.x + fposmod(i * 150.0 + way * beat * 75.0, lane.size.x)
						var tip := Vector2(x, h.y)
						_ground.draw_polyline(PackedVector2Array([tip + Vector2(-way * 30.0, -45.0), tip, tip + Vector2(-way * 30.0, 45.0)]), Color(red, 0.75), 7.5)
	# The dash's spray.
	for item in _trail:
		var size: float = roundf(item[1] / 0.35 * 4.0) * Art.TEXEL
		_ground.draw_rect(Rect2(Art.snap(item[0]), Vector2(size, size)), Color8(214, 246, 250))
	if state == State.WON:
		return
	# A ring round Bubbles closes in on every beat: dash as it touches him.
	var ready := _dash_wait <= 0.0
	var ring := Color(1, 1, 1, 0.25 + 0.6 * pulse) if ready else Color(0.5, 0.45, 0.5, 0.35)
	_oval(_ground, _ball, 66.0 + 60.0 * fposmod(-beat, 1.0), ring, 5.0)
	_oval(_ground, _ball, 66.0, Color(1, 1, 1, 0.35) if ready else Color(0.5, 0.45, 0.5, 0.3), 2.5)


func _draw_sky() -> void:
	if state == State.OFF or state == State.LOST:
		return
	if state == State.INTRO:
		# Sirens on the fence, flashing in turn on the beat.
		for i in 2:
			var at := Vector2(_arena.position.x + 150.0 + i * (_arena.size.x - 300.0), _arena.position.y - 95.0)
			if (int(beat) + i) % 2 == 0:
				_sky.draw_circle(at + Vector2(0, -35), 80.0, Color(1.0, 0.25, 0.2, 0.28))
				_sky.draw_circle(at + Vector2(0, -35), 46.0, Color(1.0, 0.4, 0.3, 0.4))
			Art.draw(_sky, "siren", at)
	for h in _hazards:
		if h.kind != "drop":
			continue
		# It falls through the last beat before it lands, sits a beat, then lifts away.
		var height := 0.0
		if beat < h.hit:
			height = 1100.0 * clampf(h.hit - beat, 0.0, 1.0)
			if beat < h.hit - 1.0:
				continue
		elif h.picture == "weight" and beat > h.hit + 1.0:
			height = 1100.0 * pow((beat - h.hit - 1.0) / 0.75, 2.0)
		elif h.picture != "weight" and beat > h.hit + 0.25:
			continue      # Junk bursts when it lands.
		Art.draw(_sky, h.picture, h.at + Vector2(0, 30.0 - height))
	# Bubbles blinks while nothing can hurt him.
	_tank.modulate.a = 0.45 if _grace > 0.15 and int(_seconds * 16.0) % 2 == 0 else 1.0


func _draw_beams() -> void:
	if state == State.OFF or state == State.LOST:
		return
	var red := Color(1.0, 0.18, 0.3)
	var pulse := pow(1.0 - fposmod(beat, 1.0), 2.0)
	for h in _hazards:
		if h.kind == "cross" and beat < h.gone:
			# Where the cross will meet: a blinking dot.
			_beams.draw_circle(Art.snap(h.at), 10.0 + 6.0 * pulse, Color(1, 1, 1, 0.5 + 0.4 * pulse))
		if h.kind != "beam":
			continue
		var ends := _beam_ends(h.a, h.dir)
		if ends.is_empty():
			continue
		var t: float = beat - h.hit
		if t < 0.0:
			# Warning: a faint stripe that fills in, with thin bright edges.
			var k := clampf((beat - h.warn) / (h.hit - h.warn), 0.0, 1.0)
			_beam_quad(ends, beam_half, Color(red, 0.08 + 0.16 * k))
			_beam_quad(ends, 2.5, Color(red, 0.45 + 0.45 * pulse), beam_half)
			_beam_quad(ends, 2.5, Color(red, 0.45 + 0.45 * pulse), -beam_half)
		elif t < beam_hold:
			# Fired: a fat white flash that settles to a hot white core (the
			# part that hurts) in a pink glow.
			var burst := pow(clampf(1.0 - t / 0.3, 0.0, 1.0), 2.0)
			_beam_quad(ends, beam_half * (1.6 + 1.0 * burst), Color(red, 0.3))
			_beam_quad(ends, beam_half * (1.2 + 0.8 * burst), Color(1.0, 0.4, 0.55, 0.75))
			_beam_quad(ends, beam_half * (1.0 + 0.8 * burst), Color(1, 1, 1, 1.0))
		else:
			# Cooling (harmless now): it thins out to nothing.
			var k := clampf((t - beam_hold) / 0.4, 0.0, 1.0)
			_beam_quad(ends, beam_half * 0.5 * (1.0 - k), Color(1, 1, 1, 0.7))
			_beam_quad(ends, beam_half * (1.2 - k), Color(red, 0.3 * (1.0 - k)))


## A strip along a beam, half_width either side of a line offset from its middle.
func _beam_quad(ends: Array, half_width: float, color: Color, offset := 0.0) -> void:
	if half_width <= 0.5:
		return
	var a: Vector2 = ends[0]
	var b: Vector2 = ends[1]
	var side := (b - a).normalized().orthogonal()
	var mid := side * offset
	_beams.draw_colored_polygon(PackedVector2Array([
		a + mid - side * half_width, b + mid - side * half_width,
		b + mid + side * half_width, a + mid + side * half_width]), color)


func _draw_bar() -> void:
	var size := _bar.size
	var k := clampf(hits_left / boss_hits, 0.0, 1.0)
	_bar.draw_rect(Rect2(Vector2.ZERO, size), Art.OUTLINE)
	_bar.draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color8(74, 40, 38))
	var fill := roundf((size.x - 8) * k / 2.0) * 2.0
	_bar.draw_rect(Rect2(4, 4, fill, size.y - 8), Color8(240, 70, 50) if phase < 3 else Color8(255, 150, 40))
	_bar.draw_rect(Rect2(4, 4, fill, 4), Color8(255, 150, 120))
	# A notch at each phase.
	for third in [1.0 / 3.0, 2.0 / 3.0]:
		_bar.draw_rect(Rect2(roundf(4 + (size.x - 8) * third), 2, 2, size.y - 4), Art.OUTLINE)
