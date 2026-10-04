extends Area2D

@export var randomize_x := false
@export var random_x_range := 50.0
@export var visible_in_game := true


func _ready() -> void:
	if not Engine.is_editor_hint():
		($Sprite2D as Sprite2D).visible = visible_in_game


func get_spawn_position() -> Vector2:
	var spawn := global_position
	if randomize_x:
		spawn.x += randf_range(-random_x_range, random_x_range)
	return spawn
