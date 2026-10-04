extends Area2D

@export var randomize_x := false
@export var random_x_range := 50.0


func get_spawn_position() -> Vector2:
	var spawn := global_position
	if randomize_x:
		spawn.x += randf_range(-random_x_range, random_x_range)
	return spawn
