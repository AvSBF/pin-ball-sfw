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

@export_range(15.0, 180.0, 5.0, "suffix:deg") var arc_degrees := 180.0:
	set(value):
		arc_degrees = clampf(value, 15.0, 180.0)
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	if not is_inside_tree():
		return
	var polygon := get_node_or_null("Polygon2D") as Polygon2D
	if polygon == null:
		return
	var collisions: Array[CollisionShape2D] = []
	for child in get_children():
		if child is CollisionShape2D:
			collisions.append(child)
	if collisions.is_empty():
		return
	var collision := collisions[0]
	for i in range(1, collisions.size()):
		remove_child(collisions[i])
		collisions[i].free()
	collision.name = "CollisionShape2D"
	var outer := outer_radius
	var inner := maxf(outer - thickness, MIN_THICKNESS)
	var arc := deg_to_rad(arc_degrees)
	if not _matches_collision(collision, outer, inner, arc):
		_build_collision(collision, outer, inner, arc)
	if not _matches_polygon(polygon, outer, inner):
		_build_polygon(polygon, outer, inner, arc)


func _arc_point(angle: float, distance: float) -> Vector2:
	return Vector2(cos(angle) * distance, -sin(angle) * distance)


func _build_collision(collision: CollisionShape2D, outer: float, inner: float, arc: float) -> void:
	var segments := PackedVector2Array()
	for i in ARC_STEPS:
		var a0 := arc * float(i) / float(ARC_STEPS)
		var a1 := arc * float(i + 1) / float(ARC_STEPS)
		segments.append(_arc_point(a0, outer))
		segments.append(_arc_point(a1, outer))
		segments.append(_arc_point(a0, inner))
		segments.append(_arc_point(a1, inner))
	segments.append(Vector2(outer, 0.0))
	segments.append(Vector2(inner, 0.0))
	var end_dir := _arc_point(arc, 1.0)
	segments.append(end_dir * outer)
	segments.append(end_dir * inner)
	var shape := ConcavePolygonShape2D.new()
	shape.segments = segments
	collision.shape = shape


func _build_polygon(polygon: Polygon2D, outer: float, inner: float, arc: float) -> void:
	var points := PackedVector2Array()
	for i in ARC_STEPS + 1:
		points.append(_arc_point(arc * float(i) / float(ARC_STEPS), outer))
	for i in ARC_STEPS + 1:
		points.append(_arc_point(arc - arc * float(i) / float(ARC_STEPS), inner))
	polygon.polygon = points
	polygon.uv = points


func _matches_collision(collision: CollisionShape2D, outer: float, inner: float, arc: float) -> bool:
	var shape := collision.shape as ConcavePolygonShape2D
	if shape == null:
		return false
	var segments := shape.segments
	if segments.size() != ARC_STEPS * 4 + 4:
		return false
	if segments[0].distance_to(Vector2(outer, 0.0)) > 0.1:
		return false
	if segments[2].distance_to(Vector2(inner, 0.0)) > 0.1:
		return false
	var end_dir := _arc_point(arc, 1.0)
	if segments[segments.size() - 2].distance_to(end_dir * outer) > 0.1:
		return false
	return true


func _matches_polygon(polygon: Polygon2D, outer: float, inner: float) -> bool:
	var points := polygon.polygon
	if points.size() != (ARC_STEPS + 1) * 2:
		return false
	if absf(points[0].length() - outer) > 0.1:
		return false
	if absf(points[ARC_STEPS + 1].length() - inner) > 0.1:
		return false
	var last_outer := points[ARC_STEPS]
	return absf(atan2(-last_outer.y, last_outer.x) - deg_to_rad(arc_degrees)) < 0.1
