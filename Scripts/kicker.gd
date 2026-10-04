extends Area2D

@export var travel_speed := 1400.0
@export var throw_speed := 1100.0
@export var cooldown := 0.5

var _path: Path2D
var _rider: RigidBody2D = null
var _progress := 0.0
var _direction := Vector2.UP
var _cooldown := 0.0
var _saved_gravity := 1.0
var _saved_layer := 1
var _saved_mask := 1


func _ready() -> void:
	_path = _find_path()


func _find_path() -> Path2D:
	for child in get_children():
		if child is Path2D:
			return child
	return null


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _rider != null:
		if is_instance_valid(_rider) and _rider.freeze:
			_ride(delta)
			return
		_rider = null
	if _cooldown > 0.0:
		return
	for body in get_overlapping_bodies():
		if body is RigidBody2D and not (body as RigidBody2D).freeze:
			if _path != null and _path.curve != null:
				_start_ride(body as RigidBody2D)
			else:
				(body as RigidBody2D).apply_central_impulse(
						Vector2.UP.rotated(global_rotation) * throw_speed)
				_cooldown = cooldown
			return


func _start_ride(ball: RigidBody2D) -> void:
	_rider = ball
	_saved_gravity = ball.gravity_scale
	_saved_layer = ball.collision_layer
	_saved_mask = ball.collision_mask
	ball.sleeping = false
	ball.freeze = true
	ball.gravity_scale = 0.0
	ball.linear_velocity = Vector2.ZERO
	ball.angular_velocity = 0.0
	ball.collision_layer = 0
	ball.collision_mask = 0
	_progress = _path.curve.get_closest_offset(_path.to_local(ball.global_position))
	_direction = Vector2.UP
	_move_rider()


func _ride(delta: float) -> void:
	var scale_x := maxf(absf(_path.global_scale.x), 0.001)
	_progress += travel_speed * delta / scale_x
	var length := _path.curve.get_baked_length()
	var finished := _progress >= length
	if finished:
		_progress = length
	_move_rider()
	if finished:
		_release()


func _move_rider() -> void:
	var world := _path.to_global(_path.curve.sample_baked(_progress))
	var step := world - _rider.global_position
	if step.length() > 0.001:
		_direction = step.normalized()
	_rider.global_position = world


func _release() -> void:
	var ball := _rider
	_rider = null
	ball.freeze = false
	ball.gravity_scale = _saved_gravity
	ball.collision_layer = _saved_layer
	ball.collision_mask = _saved_mask
	ball.linear_velocity = _direction * throw_speed
	ball.angular_velocity = 0.0
	_cooldown = cooldown
