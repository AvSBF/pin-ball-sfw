extends AnimatableBody2D

@export var rotation_speed := 90.0


func _physics_process(delta: float) -> void:
	rotation += deg_to_rad(rotation_speed) * delta
