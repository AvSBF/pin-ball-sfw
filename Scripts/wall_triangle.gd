@tool
extends StaticBody2D

@export_range(16.0, 2000.0, 1.0, "or_greater", "suffix:px") var width := 64.0:
	set(value):
		width = maxf(value, 16.0)
		_apply()

@export_range(8.0, 2000.0, 1.0, "or_greater", "suffix:px") var height := 64.0:
	set(value):
		height = maxf(value, 8.0)
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	if not is_inside_tree():
		return
	var collision := get_node_or_null("CollisionShape2D") as CollisionShape2D
	var polygon := get_node_or_null("Polygon2D") as Polygon2D
	if collision == null or polygon == null:
		return
	if _matches(collision, polygon):
		return
	var points := PackedVector2Array([
		Vector2(-width * 0.5, 0.0),
		Vector2(width * 0.5, 0.0),
		Vector2(0.0, -height),
	])
	var shape := ConvexPolygonShape2D.new()
	shape.points = points
	collision.shape = shape
	polygon.polygon = points
	polygon.uv = points


func _matches(collision: CollisionShape2D, polygon: Polygon2D) -> bool:
	var shape := collision.shape as ConvexPolygonShape2D
	if shape == null or shape.points.size() != 3 or polygon.polygon.size() != 3:
		return false
	return shape.points[0].distance_to(Vector2(-width * 0.5, 0.0)) < 0.1 \
			and shape.points[2].distance_to(Vector2(0.0, -height)) < 0.1
