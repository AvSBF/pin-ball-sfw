extends Area2D

signal bonus(multiplier: int)

@export var multiplier := 2
@export var base_points := 250
@export var cooldown := 1.5

@onready var _label := $Label as Label

var _cooldown := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_label.text = "x%d" % multiplier


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)


func _on_body_entered(body: Node2D) -> void:
	if _cooldown > 0.0 or body is not RigidBody2D:
		return
	_cooldown = cooldown
	var points := base_points * multiplier
	var manager := get_tree().get_first_node_in_group("score_manager")
	if manager != null:
		manager.note_hit("bonus_zone")
		manager.award_points(points, global_position)
	bonus.emit(multiplier)
	if multiplier >= 2 and manager != null:
		manager.flash_text(global_position, "x%d!" % multiplier)
	modulate = Color(1.8, 1.8, 1.8)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.3)
