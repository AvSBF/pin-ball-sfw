class_name Shockwave
extends Node2D

var radius := 20.0
var color := Color(1.0, 1.0, 1.0, 0.95)
var width := 6.0
var _tween: Tween


func _draw() -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, color, width, true)


func play(target_radius: float, duration: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_method(_set_radius, radius, target_radius, duration) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 0.0, duration) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(queue_free)


func _set_radius(value: float) -> void:
	radius = value
	queue_redraw()
