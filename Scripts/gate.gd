extends StaticBody2D

@export var open_degrees := 85.0

var opened := false

@onready var _collision := $CollisionShape2D as CollisionShape2D


func _ready() -> void:
	call_deferred("_connect_targets")


func _connect_targets() -> void:
	for target in get_tree().get_nodes_in_group("targets"):
		target.hit.connect(_check)
	_check()


func _check() -> void:
	if opened:
		return
	for target in get_tree().get_nodes_in_group("targets"):
		if not target.activated:
			return
	opened = true
	_collision.set_deferred("disabled", true)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "rotation_degrees", rotation_degrees + open_degrees, 0.4)
	tween.tween_property(self, "modulate", Color(1, 1, 1, 0.35), 0.4)
