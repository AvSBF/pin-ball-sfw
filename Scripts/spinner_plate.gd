extends AnimatableBody2D

@export var hit_spin := 3.0
@export var spin_decay := 1.2
@export var max_spin := 6.0

var spin := 0.0


func _ready() -> void:
	($HitZone as Area2D).body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is not RigidBody2D:
		return
	var offset := body.global_position - global_position
	var side := signf(offset.cross(body.linear_velocity))
	if side == 0.0:
		side = 1.0
	spin = clampf(spin + hit_spin * side, -max_spin, max_spin)


func _physics_process(delta: float) -> void:
	spin = move_toward(spin, 0.0, spin_decay * delta)
	rotation += spin * delta
