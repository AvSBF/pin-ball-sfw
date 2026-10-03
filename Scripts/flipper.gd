extends AnimatableBody2D

@export var flip_action := "ui_left"
@export var flip_action_alt := "ui_accept"
@export var rest_angle := 20.0
@export var active_angle := -25.0
@export var flip_speed := 640.0
@export var return_speed := 440.0

var _angle := 0.0


func _ready() -> void:
	_angle = rest_angle
	rotation_degrees = _angle


func _physics_process(delta: float) -> void:
	var pressed := Input.is_action_pressed(flip_action) or Input.is_action_pressed(flip_action_alt)
	var target := active_angle if pressed else rest_angle
	var speed := flip_speed if pressed else return_speed
	_angle = move_toward(_angle, target, speed * delta)
	rotation_degrees = _angle
