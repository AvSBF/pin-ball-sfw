class_name Typewriter
extends RefCounted


static func reveal(label: Label, duration := 0.3) -> void:
	var previous: Tween = label.get_meta("reveal_tween", null)
	if previous != null and previous.is_valid():
		previous.kill()
	label.visible_ratio = 0.0
	var tween := label.create_tween()
	label.set_meta("reveal_tween", tween)
	tween.tween_property(label, "visible_ratio", 1.0, duration)
