@tool
extends StaticBody2D

const THICKNESS := 64.0

@export_range(64.0, 20000.0, 1.0, "or_greater", "suffix:px") var length := 600.0:
	set(value):
		length = maxf(value, THICKNESS)
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	if not is_inside_tree():
		return
	var collision := get_node_or_null("CollisionShape2D") as CollisionShape2D
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if collision == null or sprite == null:
		return
	var size := Vector2(length, THICKNESS)
	var rectangle := collision.shape as RectangleShape2D
	if rectangle == null or not rectangle.size.is_equal_approx(size):
		var shape := RectangleShape2D.new()
		shape.size = size
		collision.shape = shape
	if not sprite.region_rect.size.is_equal_approx(size):
		sprite.region_rect = Rect2(Vector2.ZERO, size)
		sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
