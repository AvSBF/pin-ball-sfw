extends Node2D

const BALL_SCENE := preload("res://Scenes/ball.tscn")
const SPAWN_POSITION := Vector2(0, -3600)
const SPAWN_SPREAD_MIN := 60.0
const SPAWN_SPREAD_MAX := 220.0
const CAMERA_SPEED := 5.0

@onready var _camera := $Camera2D as Camera2D

var _current_ball: RigidBody2D


func _ready() -> void:
	randomize()
	_spawn_ball()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_R:
		_spawn_ball()


func _process(delta: float) -> void:
	_camera.position.x = 0.0
	if not is_instance_valid(_current_ball):
		return
	var weight := 1.0 - exp(-CAMERA_SPEED * delta)
	_camera.position.y = lerpf(_camera.position.y, _current_ball.position.y, weight)


func _spawn_ball() -> void:
	for ball in get_tree().get_nodes_in_group("player_ball"):
		ball.queue_free()
	_current_ball = BALL_SCENE.instantiate() as RigidBody2D
	var spread := randf_range(SPAWN_SPREAD_MIN, SPAWN_SPREAD_MAX)
	if randf() < 0.5:
		spread = -spread
	_current_ball.position = SPAWN_POSITION + Vector2(spread, 0.0)
	add_child(_current_ball)
