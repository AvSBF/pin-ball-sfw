extends CanvasLayer

const DELAY := 0.3
const FADE_OUT_TIME := 0.35
const FADE_IN_TIME := 0.35

var _rect: ColorRect
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_rect = ColorRect.new()
	_rect.name = "Fade"
	_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	get_viewport().set_disable_input(true)
	await get_tree().create_timer(DELAY).timeout
	await _fade(1.0, FADE_OUT_TIME)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade(0.0, FADE_IN_TIME)
	get_viewport().set_disable_input(false)
	_busy = false


func _fade(target: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(_rect, "color:a", target, duration)
	await tween.finished
