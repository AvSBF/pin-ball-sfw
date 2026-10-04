extends StaticBody2D

signal hit

@export var reset_time := 6.0

var activated := false

@onready var _sprite := $Sprite2D

var _reset_timer := 0.0


func _ready() -> void:
	add_to_group("targets")
	($HitZone as Area2D).body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if not activated:
		return
	_reset_timer -= delta
	if _reset_timer <= 0.0:
		_reset()


func _on_body_entered(body: Node2D) -> void:
	if activated or body is not RigidBody2D:
		return
	activated = true
	_reset_timer = reset_time
	var tween := create_tween()
	tween.tween_property(_sprite, "self_modulate", Color(2.0, 1.9, 1.0), 0.08)
	tween.tween_property(_sprite, "self_modulate", Color(1, 1, 1, 0.25), 0.35)
	hit.emit()


func _reset() -> void:
	activated = false
	var tween := create_tween()
	tween.tween_property(_sprite, "self_modulate", Color(1, 1, 1, 1), 0.3)
