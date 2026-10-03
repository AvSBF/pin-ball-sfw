extends StaticBody2D

@export var kick_force := 550.0
@export var kick_cooldown := 0.15

@onready var _zone := $KickZone as Area2D
@onready var _sprite := $Sprite2D

var _cooldown := 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0:
		return
	for body in _zone.get_overlapping_bodies():
		if body is RigidBody2D:
			_kick(body)
			_cooldown = kick_cooldown
			break


func _kick(body: RigidBody2D) -> void:
	var direction := (body.global_position - global_position).normalized()
	direction = direction.rotated(randf_range(-0.4, 0.4))
	body.apply_central_impulse(direction * kick_force)
	_sprite.scale = Vector2(1.18, 1.18)
	_sprite.self_modulate = Color(1.8, 1.8, 1.8)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_sprite, "scale", Vector2.ONE, 0.18)
	tween.tween_property(_sprite, "self_modulate", Color.WHITE, 0.18)
