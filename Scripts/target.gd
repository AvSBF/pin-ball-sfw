extends StaticBody2D

signal hit

var activated := false

@onready var _sprite := $Sprite2D
@onready var _collision := $CollisionShape2D as CollisionShape2D


func _ready() -> void:
	add_to_group("targets")
	($HitZone as Area2D).body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if activated or body is not RigidBody2D:
		return
	activated = true
	_collision.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(_sprite, "self_modulate", Color(2.0, 1.9, 1.0), 0.08)
	tween.tween_property(_sprite, "self_modulate", Color(1, 1, 1, 0.25), 0.35)
	hit.emit()
