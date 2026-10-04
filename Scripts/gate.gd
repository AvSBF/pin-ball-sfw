@tool
extends StaticBody2D

@export_range(40.0, 4000.0, 1.0, "or_greater", "suffix:px") var length := 250.0:
	set(value):
		length = maxf(value, 40.0)
		_apply()

@export_range(8.0, 400.0, 1.0, "or_greater", "suffix:px") var thickness := 40.0:
	set(value):
		thickness = maxf(value, 8.0)
		_apply()

@export var close_time := 6.0

var opened := false

@onready var _collision := $CollisionShape2D as CollisionShape2D

var _close_timer := 0.0


func _ready() -> void:
	_apply()
	_collision.disabled = false
	var color := modulate
	color.a = 1.0
	modulate = color
	call_deferred("_connect_targets")


func _process(delta: float) -> void:
	if not opened:
		return
	_close_timer -= delta
	if _close_timer <= 0.0:
		_close()


func _apply() -> void:
	if not is_inside_tree():
		return
	var collision := get_node_or_null("CollisionShape2D") as CollisionShape2D
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if collision == null or sprite == null:
		return
	var size := Vector2(length, thickness)
	var rectangle := collision.shape as RectangleShape2D
	if rectangle == null or not rectangle.size.is_equal_approx(size):
		var shape := RectangleShape2D.new()
		shape.size = size
		collision.shape = shape
	if not sprite.region_rect.size.is_equal_approx(size):
		sprite.region_rect = Rect2(Vector2.ZERO, size)
		sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _connect_targets() -> void:
	for target in get_tree().get_nodes_in_group("targets"):
		target.hit.connect(_check)
	_check()


func _check() -> void:
	if opened:
		return
	var targets := get_tree().get_nodes_in_group("targets")
	if targets.is_empty():
		return
	for target in targets:
		if not target.activated:
			return
	opened = true
	_close_timer = close_time
	_collision.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1, 1, 1, 0.3), 0.4)


func _close() -> void:
	opened = false
	_collision.set_deferred("disabled", false)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1, 1, 1, 1), 0.3)
