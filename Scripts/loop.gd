extends StaticBody2D

@export var boost_force := 800.0
@export var boost_cooldown := 0.2

@onready var _boost := $Boost as Area2D

var _cooldown := 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0:
		return
	for body in _boost.get_overlapping_bodies():
		if body is RigidBody2D:
			var offset := body.global_position - global_position
			var tangent := Vector2(-offset.y, offset.x).normalized()
			tangent = tangent.rotated(randf_range(-0.6, 0.6))
			body.apply_central_impulse(tangent * boost_force)
			_cooldown = boost_cooldown
			break
