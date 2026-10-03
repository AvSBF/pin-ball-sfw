extends Area2D

signal bonus(multiplier: int)

@export var multiplier := 2

@onready var _label := $Label as Label


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_label.text = "x%d" % multiplier


func _on_body_entered(body: Node2D) -> void:
	if body is not RigidBody2D:
		return
	bonus.emit(multiplier)
	modulate = Color(1.8, 1.8, 1.8)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.3)
