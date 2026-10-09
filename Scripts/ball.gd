extends RigidBody2D

const STUCK_TIME := 2.0
const STUCK_DISTANCE := 6.0

@export var max_speed := 2800.0
@export var max_spin := 7.0
@export var park_y := 1900.0
@export var stuck_push_min := 700.0
@export var stuck_push_max := 1100.0
@export var stuck_push_boost := 1.8
@export var base_bounce := 0.75

var _anchor := Vector2.ZERO
var _still_time := 0.0
var _stuck_attempts := 0


func _ready() -> void:
	_anchor = global_position
	if physics_material_override != null:
		physics_material_override = physics_material_override.duplicate()
		physics_material_override.bounce = base_bounce


func set_bounce(value: float) -> void:
	if physics_material_override != null:
		physics_material_override.bounce = value


func reset_bounce() -> void:
	set_bounce(base_bounce)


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
		_stuck_attempts = 0
		return
	_still_time += delta
	if _still_time <= STUCK_TIME:
		return
	_anchor = global_position
	_still_time = 0.0
	if global_position.y >= park_y:
		sleeping = true
		return
	_stuck_attempts += 1
	angular_velocity = 0.0
	var power := randf_range(stuck_push_min, stuck_push_max) \
			* pow(stuck_push_boost, _stuck_attempts - 1)
	power = minf(power, max_speed * 0.98)
	var spread := 1.6 if _stuck_attempts == 1 else PI
	var push := Vector2.DOWN.rotated(randf_range(-spread, spread))
	apply_central_impulse(push * power)
