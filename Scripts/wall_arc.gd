@tool
extends StaticBody2D

const MIN_RADIUS := 32.0
const MIN_THICKNESS := 16.0
const ARC_STEPS := 48

@export_range(64.0, 4000.0, 1.0, "or_greater", "suffix:px") var outer_radius := 300.0:
	set(value):
		outer_radius = maxf(value, MIN_RADIUS)
		_apply()

@export_range(16.0, 2000.0, 1.0, "or_greater", "suffix:px") var thickness := 64.0:
	set(value):
		thickness = maxf(value, MIN_THICKNESS)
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
	var outer := outer_radius
	var inner := maxf(outer - thickness, MIN_THICKNESS)
	if _matches(polygon, outer, inner):
		return
	var points := PackedVector2Array()
	var segments := PackedVector2Array()
	for i in ARC_STEPS + 1:
		var angle := PI * float(i) / float(ARC_STEPS)
		points.append(Vector2(cos(angle) * outer, -sin(angle) * outer))
	for i in ARC_STEPS + 1:
		var angle := PI - PI * float(i) / float(ARC_STEPS)
		points.append(Vector2(cos(angle) * inner, -sin(angle) * inner))
	for i in ARC_STEPS:
		var a0 := PI * float(i) / float(ARC_STEPS)
		var a1 := PI * float(i + 1) / float(ARC_STEPS)
		segments.append(Vector2(cos(a0) * outer, -sin(a0) * outer))
		segments.append(Vector2(cos(a1) * outer, -sin(a1) * outer))
		segments.append(Vector2(cos(a0) * inner, -sin(a0) * inner))
		segments.append(Vector2(cos(a1) * inner, -sin(a1) * inner))
	segments.append(Vector2(outer, 0.0))
	segments.append(Vector2(inner, 0.0))
	segments.append(Vector2(-outer, 0.0))
	segments.append(Vector2(-inner, 0.0))
	var shape := ConcavePolygonShape2D.new()
	shape.segments = segments
	collision.shape = shape
	polygon.polygon = points
	polygon.uv = points


func _matches(polygon: Polygon2D, outer: float, inner: float) -> bool:
	var points := polygon.polygon
	if points.size() != (ARC_STEPS + 1) * 2:
		return false
	return absf(points[0].length() - outer) < 0.1 \
			and absf(points[ARC_STEPS + 1].length() - inner) < 0.1
