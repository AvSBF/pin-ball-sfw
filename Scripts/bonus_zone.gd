extends Area2D

signal bonus(multiplier: int)

@export var multiplier := 2
@export var base_points := 250
@export var cooldown := 1.5

const LINGER_PARK_TIME := 1.2

@onready var _label := $Label as Label

var _cooldown := 0.0
var _linger := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_label.text = "x%d" % multiplier


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	for body in get_overlapping_bodies():
		if not (body is RigidBody2D) or (body as RigidBody2D).sleeping:
			continue
		_linger += delta
		if _linger >= LINGER_PARK_TIME:
			_linger = 0.0
			(body as RigidBody2D).sleeping = true


func _on_body_exited(_body: Node2D) -> void:
	_linger = 0.0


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
