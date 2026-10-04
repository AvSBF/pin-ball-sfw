extends RigidBody2D

const STUCK_TIME := 2.0
const STUCK_DISTANCE := 6.0
const FLOOR_Y := 2700.0

@export var max_speed := 2800.0
@export var max_spin := 7.0

var _anchor := Vector2.ZERO
var _still_time := 0.0


func _ready() -> void:
	_anchor = global_position


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var velocity := state.linear_velocity
	var speed := velocity.length()
	if speed > max_speed:
		state.linear_velocity = velocity * (max_speed / speed)
	state.angular_velocity = clampf(state.angular_velocity, -max_spin, max_spin)


func _physics_process(delta: float) -> void:
	if freeze:
		return
	if global_position.distance_to(_anchor) > STUCK_DISTANCE:
		_anchor = global_position
		_still_time = 0.0
		return
	_still_time += delta
	if _still_time > STUCK_TIME and global_position.y < FLOOR_Y:
		_anchor = global_position
		_still_time = 0.0
		angular_velocity = 0.0
		var push := Vector2.DOWN.rotated(randf_range(-1.6, 1.6))
		apply_central_impulse(push * randf_range(300.0, 450.0))
	elif _still_time > STUCK_TIME:
		sleeping = true
