extends Node
## Placeholder sound effects, generated in code at startup so we don't need
## any audio files yet. Every play gets a slightly random pitch so repeated
## hits don't sound identical. Press M while playing to mute.

static var enabled := true

@export var pitch_variation := 0.15   ## 0.15 = up to 15% higher or lower.
@export_range(-30.0, 6.0) var volume_db := -4.0

const RATE := 22050
var _players := {}


func _ready() -> void:
	_add("hit", _make(0.2, _hit_sample()))
	_add("break", _make(0.55, _break_sample()))
	_add("explode", _make(0.9, _explode_sample()))
	_add("collect", _make(0.12, _collect_sample()))
	_add("thud", _make(0.18, _thud_sample()))
	_add("ding", _make(1.2, _ding_sample()))
	_add("clang", _make(0.7, _clang_sample()))
	_add("clunk", _make(0.3, _clunk_sample()))
	_add("sparkle", _make(0.45, _sparkle_sample()))
	_add("plop", _make(0.25, _plop_sample()))
	_add("rumble", _make(0.6, _rumble_sample()))
	_add("siren", _make(1.6, _siren_sample()))
	_add("crack", _make(0.25, _crack_sample()))
	_add("shatter", _make(0.9, _shatter_sample()))
	_add("splash", _make(0.6, _splash_sample()))
	_add("boing", _make(0.4, _boing_sample()))
	_add("chomp", _make(0.15, _chomp_sample()))
	_add("zip", _make(0.15, _zip_sample()))
	_add("whoosh", _make(0.4, _whoosh_sample()))
	_add("swish", _make(0.22, _swish_sample()))


func play(sound: String, pitch := 1.0) -> void:
	if not enabled:
		return
	var player: AudioStreamPlayer = _players[sound]
	player.pitch_scale = pitch * randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	player.volume_db = volume_db
	player.play()


func _add(sound: String, stream: AudioStreamWAV) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.max_polyphony = 8
	add_child(player)
	_players[sound] = player


func _make(seconds: float, sample: Callable) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var value := clampf(sample.call(float(i) / RATE), -1.0, 1.0)
		data.encode_s16(i * 2, int(value * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


# Each sound is a mix of filtered noise (the crunch), a low sine (the thump)
# and a few high sines (the metal ring). Smoothing noise makes it duller.
func _noise(state: Array, smooth: float) -> float:
	state[0] = lerpf(state[0], randf_range(-1, 1), smooth)
	return state[0]


func _hit_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		return _noise(st, 0.45) * exp(-t * 28.0) * 0.9 \
			+ sin(TAU * 110.0 * t) * exp(-t * 30.0) * 0.8 \
			+ sin(TAU * 1350.0 * t) * exp(-t * 16.0) * 0.18 \
			+ sin(TAU * 2210.0 * t) * exp(-t * 22.0) * 0.1


func _break_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		var crunch := _noise(st, 0.35) * exp(-t * 8.0) * 0.8
		var rattle := randf_range(-1, 1) * exp(-t * 7.0) * 0.12 * (1.0 if fmod(t, 0.045) < 0.012 else 0.2)
		return crunch + rattle + sin(TAU * 70.0 * t) * exp(-t * 12.0) * 1.0 \
			+ sin(TAU * 1700.0 * t) * exp(-t * 10.0) * 0.12


func _explode_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		return _noise(st, 0.12) * exp(-t * 4.5) * 1.6 + sin(TAU * (55.0 - t * 30.0) * t) * exp(-t * 5.0) * 1.0


func _collect_sample() -> Callable:
	return func(t: float) -> float:
		return sin(TAU * 1500.0 * t) * exp(-t * 35.0) * 0.4 + sin(TAU * 2250.0 * t) * exp(-t * 40.0) * 0.2


func _thud_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		return sin(TAU * 80.0 * t) * exp(-t * 25.0) * 0.9 + _noise(st, 0.2) * exp(-t * 30.0) * 0.4


func _ding_sample() -> Callable:
	return func(t: float) -> float:
		return (sin(TAU * 1760.0 * t) * 0.35 + sin(TAU * 2640.0 * t) * 0.2 + sin(TAU * 4400.0 * t) * 0.08) * exp(-t * 3.5)


func _clang_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		# Inharmonic partials make it sound like struck metal.
		return _noise(st, 0.5) * exp(-t * 40.0) * 0.8 \
			+ sin(TAU * 523.0 * t) * exp(-t * 5.0) * 0.35 \
			+ sin(TAU * 1307.0 * t) * exp(-t * 6.0) * 0.25 \
			+ sin(TAU * 2153.0 * t) * exp(-t * 8.0) * 0.15 \
			+ sin(TAU * 90.0 * t) * exp(-t * 20.0) * 0.8


func _clunk_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		return _noise(st, 0.15) * exp(-t * 25.0) * 0.9 + sin(TAU * 140.0 * t) * exp(-t * 22.0) * 0.7


func _sparkle_sample() -> Callable:
	return func(t: float) -> float:
		var notes := [2093.0, 2637.0, 3136.0, 4186.0]
		var i := mini(int(t / 0.07), 3)
		var local := t - i * 0.07
		return sin(TAU * notes[i] * t) * exp(-local * 18.0) * 0.3


func _plop_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		return sin(TAU * (300.0 - t * 800.0) * t) * exp(-t * 18.0) * 0.6 + _noise(st, 0.3) * exp(-t * 30.0) * 0.4


func _rumble_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		var env := minf(t * 8.0, 1.0) * exp(-t * 3.0)
		return _noise(st, 0.05) * env * 1.4 + sin(TAU * 55.0 * t) * env * 0.4


func _siren_sample() -> Callable:
	return func(t: float) -> float:
		# Two-tone wail: the pitch slides up and down.
		var f := 650.0 + 250.0 * sin(TAU * 1.25 * t)
		return sin(TAU * f * t) * 0.25 * minf(t * 10.0, 1.0) * minf((1.6 - t) * 10.0, 1.0)


func _crack_sample() -> Callable:
	return func(t: float) -> float:
		return randf_range(-1, 1) * exp(-t * 40.0) * 0.7 + sin(TAU * 3200.0 * t) * exp(-t * 25.0) * 0.2


func _shatter_sample() -> Callable:
	return func(t: float) -> float:
		var tinkle := sin(TAU * (2500.0 + 1500.0 * sin(t * 90.0)) * t) * exp(-t * 4.0) * 0.15
		return randf_range(-1, 1) * exp(-t * 10.0) * 0.8 + tinkle


func _splash_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		return _noise(st, 0.25 + 0.5 * t) * exp(-t * 6.0) * minf(t * 30.0, 1.0) * 0.9


func _boing_sample() -> Callable:
	return func(t: float) -> float:
		return sin(TAU * (180.0 + 120.0 * sin(t * 40.0)) * t) * exp(-t * 7.0) * 0.5


func _chomp_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		return _noise(st, 0.2) * exp(-t * 30.0) * 0.8 + sin(TAU * 120.0 * t) * exp(-t * 35.0) * 0.5


func _zip_sample() -> Callable:
	return func(t: float) -> float:
		return sin(TAU * (600.0 + 6000.0 * t) * t) * exp(-t * 12.0) * 0.3


func _whoosh_sample() -> Callable:
	var st := [0.0]
	return func(t: float) -> float:
		return _noise(st, 0.15) * sin(PI * t / 0.4) * 0.6


func _swish_sample() -> Callable:
	# Bristles on concrete: bright hiss that swells and fades.
	var st := [0.0]
	return func(t: float) -> float:
		return _noise(st, 0.55) * pow(sin(PI * t / 0.22), 1.5) * 0.35
