extends Area2D

@export var impulse := 1100.0
@export var spread := 0.0
@export var cooldown := 0.25

var _cooldown := 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0:
		return
	for body in get_overlapping_bodies():
		if body is RigidBody2D:
			var direction := Vector2.UP.rotated(global_rotation + randf_range(-spread, spread))
			body.apply_central_impulse(direction * impulse)
			_cooldown = cooldown
			break
