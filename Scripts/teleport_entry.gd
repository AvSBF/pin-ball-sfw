extends Area2D

signal teleported(body: RigidBody2D)

@export var exit: Area2D
@export var cooldown := 0.5

var _last_times := {}


func _ready() -> void:
	add_to_group("teleport")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if exit == null or not (body is RigidBody2D) or (body as RigidBody2D).freeze:
		return
	var id := body.get_instance_id()
	var now := Time.get_ticks_msec()
	if _last_times.get(id, 0) > now:
		return
	_last_times[id] = now + int(cooldown * 1000.0)
	var manager := get_tree().get_first_node_in_group("score_manager")
	if manager != null:
		manager.note_hit("teleport")
	var ball := body as RigidBody2D
	var target := exit.global_position
	if exit.has_method("get_spawn_position"):
		target = exit.get_spawn_position()
	ball.global_position = target
	if manager != null:
		manager.play_teleport_effect(global_position, true)
		manager.play_teleport_effect(target, false)
	_pulse(self)
	_pulse(exit)
	teleported.emit(ball)


func _pulse(area: Node) -> void:
	var sprite := area.get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null:
		return
	sprite.scale = Vector2(1.3, 1.3)
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.25)
