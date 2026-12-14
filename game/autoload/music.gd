extends Node
## Background music. One track at a time, looping, with a short fade between.

const TRACKS := {
	"workshop": "res://audio/music/workshop.ogg",
	"boss": "res://audio/music/boss_fight.ogg",
}

@export_range(-40.0, 0.0) var volume_db := -12.0

var _player: AudioStreamPlayer
var _current := ""


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = volume_db
	add_child(_player)
	_player.finished.connect(_player.play)


func play(track: String) -> void:
	if track == _current:
		return
	_current = track
	var stream: AudioStream = load(TRACKS[track])
	if _player.playing:
		var tw := create_tween()
		tw.tween_property(_player, "volume_db", -40.0, 0.4)
		await tw.finished
	_player.stream = stream
	_player.volume_db = volume_db
	_player.play()


## Seconds into the current track: the beat clock for music-synced moments.
func position() -> float:
	return _player.get_playback_position() + AudioServer.get_time_since_last_mix()


## Stops and lets go of the track. Quitting calls this a couple of frames early, because
## the audio thread frees a playback later than stop() returns, and it leaks otherwise.
func stop() -> void:
	_current = ""
	_player.stop()
	_player.stream = null
