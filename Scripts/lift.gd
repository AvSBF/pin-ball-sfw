extends Area2D

@export var lift_force := 1200.0
@export var lift_cooldown := 0.4

var _cooldown := 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0:
		return
	for body in get_overlapping_bodies():
		if body is RigidBody2D:
			var direction := Vector2.UP.rotated(-0.3 + randf_range(-0.15, 0.15))
			body.apply_central_impulse(direction * lift_force)
			_cooldown = lift_cooldown
			break
