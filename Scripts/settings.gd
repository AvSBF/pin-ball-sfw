extends Control

@onready var _vol_slider := $UI/Panel/Box/VolRow/VolSlider as HSlider
@onready var _vol_value := $UI/Panel/Box/VolRow/VolValue as Label
@onready var _fx_slider := $UI/Panel/Box/FxRow/FxSlider as HSlider
@onready var _fx_value := $UI/Panel/Box/FxRow/FxValue as Label
@onready var _full_check := $UI/Panel/Box/FullRow/FullCheck as CheckButton


func _ready() -> void:
	_vol_slider.value = Save.volume
	_fx_slider.value = Save.effects_scale
	_full_check.button_pressed = Save.fullscreen
	_update_labels()
	_vol_slider.value_changed.connect(_on_volume)
	_fx_slider.value_changed.connect(_on_effects)
	_full_check.toggled.connect(_on_fullscreen)
	($UI/Panel/Box/Back as Button).pressed.connect(_back)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_back()


func _on_volume(value: float) -> void:
	Save.volume = value
	Save.apply_settings()
	Save.save_data()
	_update_labels()


func _on_effects(value: float) -> void:
	Save.effects_scale = value
	Save.save_data()
	_update_labels()


func _on_fullscreen(pressed: bool) -> void:
	Save.fullscreen = pressed
	Save.apply_settings()
	Save.save_data()
	Audio.play("button")


func _update_labels() -> void:
	_vol_value.text = "%d%%" % int(round(_vol_slider.value * 100.0))
	_fx_value.text = "%d%%" % int(round(_fx_slider.value / 1.5 * 100.0))


func _back() -> void:
	Audio.play("button")
	Transitions.change_scene("res://Scenes/main_menu.tscn")
