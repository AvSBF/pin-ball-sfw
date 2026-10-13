extends Node

const SOUNDS := {
	"button": preload("res://Audio/button.wav"),
	"hover": preload("res://Audio/hover.wav"),
	"hit": preload("res://Audio/hit.wav"),
	"bumper": preload("res://Audio/bumper.wav"),
	"coin": preload("res://Audio/coin.wav"),
	"win": preload("res://Audio/win.wav"),
	"countdown": preload("res://Audio/countdown.wav"),
	"heart_up": preload("res://Audio/heart_up.wav"),
	"heart_down": preload("res://Audio/heart_down.wav"),
	"challenge": preload("res://Audio/challenge.wav"),
	"lose": preload("res://Audio/lose.wav"),
}
const VOLUMES := {
	"button": -7.0,
	"hover": -16.0,
	"hit": -10.0,
	"bumper": -5.0,
	"coin": -8.0,
	"win": -4.0,
	"countdown": -6.0,
	"heart_up": -8.0,
	"heart_down": -6.0,
	"challenge": -4.0,
	"lose": -4.0,
}
const COOLDOWNS := {
	"hit": 0.05,
	"bumper": 0.06,
	"coin": 0.09,
	"button": 0.05,
	"hover": 0.06,
	"countdown": 0.2,
	"heart_up": 0.04,
}
const PITCH_RANGES := {
	"button": [0.94, 1.08],
	"hover": [0.95, 1.1],
	"hit": [0.85, 1.25],
	"bumper": [0.9, 1.15],
	"coin": [0.92, 1.12],
	"win": [1.0, 1.0],
	"countdown": [1.0, 1.0],
	"heart_up": [0.96, 1.06],
	"heart_down": [0.95, 1.05],
	"challenge": [0.98, 1.04],
	"lose": [1.0, 1.0],
}

var _players: Array[AudioStreamPlayer] = []
var _index := 0
var _cooldowns := {}


func _ready() -> void:
	for i in 10:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(sound: String, pitch_random := true) -> void:
	if not SOUNDS.has(sound):
		return
	var cooldown: float = COOLDOWNS.get(sound, 0.0)
	var now := Time.get_ticks_msec()
	if cooldown > 0.0 and now < int(_cooldowns.get(sound, 0)):
		return
	_cooldowns[sound] = now + int(cooldown * 1000.0)
	var player := _players[_index]
	_index = (_index + 1) % _players.size()
	player.stream = SOUNDS[sound]
	player.volume_db = VOLUMES.get(sound, 0.0)
	var pitch_range: Array = PITCH_RANGES.get(sound, [1.0, 1.0])
	if pitch_random:
		player.pitch_scale = randf_range(float(pitch_range[0]), float(pitch_range[1]))
	else:
		player.pitch_scale = 1.0
	player.play()
