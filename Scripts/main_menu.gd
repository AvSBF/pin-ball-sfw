extends Control

const HOVER_SCALE := 1.06
const HOVER_TIME := 0.12

var _button_tweens := {}


func _ready() -> void:
	_apply_pixel_font()
	for child in ($UI/Buttons as VBoxContainer).get_children():
		var button := child as Button
		button.mouse_entered.connect(_set_button_hover.bind(button, true))
		button.mouse_exited.connect(_set_button_hover.bind(button, false))
		button.focus_entered.connect(_set_button_hover.bind(button, true))
		button.focus_exited.connect(_set_button_hover.bind(button, false))
		button.pressed.connect(_play_button_click)
	($UI/Buttons/Play as Button).grab_focus()
	var logo := $UI/Logo as TextureRect
	var tween := create_tween().set_loops()
	tween.tween_property(logo, "modulate", Color(0.82, 0.9, 1.0), 1.8) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(logo, "modulate", Color(1.0, 1.0, 1.0), 1.8) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _play_button_click() -> void:
	Audio.play("button")


func _set_button_hover(button: Button, active: bool) -> void:
	button.pivot_offset = button.size * 0.5
	var tween: Tween = _button_tweens.get(button)
	if tween != null and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.tween_property(button, "scale",
			Vector2.ONE * (HOVER_SCALE if active else 1.0), HOVER_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_button_tweens[button] = tween
	if active:
		Audio.play("hover")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		get_tree().quit()


func _open_battle() -> void:
	Battle.reset()
	get_tree().change_scene_to_file("res://Scenes/battle.tscn")


func _open_game() -> void:
	Battle.active = false
	get_tree().change_scene_to_file("res://Scenes/game_scene.tscn")


func _open_debug() -> void:
	Battle.active = false
	get_tree().change_scene_to_file("res://Scenes/debug_fx.tscn")


func _quit_game() -> void:
	get_tree().quit()


func _apply_pixel_font() -> void:
	var base := ThemeDB.fallback_font
	if base == null:
		return
	var font: Font = base.duplicate() as Font
	var file := font as FontFile
	if file != null:
		file.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		file.fixed_size = 8
		file.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	($UI/Hint as Label).add_theme_font_override("font", font)
	for child in ($UI/Buttons as VBoxContainer).get_children():
		(child as Control).add_theme_font_override("font", font)
