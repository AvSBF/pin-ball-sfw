extends Node2D

const FX_SCENE := preload("res://Scenes/fx.tscn")
const EFFECTS := [
	{"name": "Конфети", "type": "confetti"},
	{"name": "Дождь монет", "type": "coins"},
	{"name": "Взрыв монет", "type": "coin_burst"},
	{"name": "Дождь звёзд", "type": "stars"},
	{"name": "Дождь сердец", "type": "hearts"},
	{"name": "Шоквейв", "type": "shockwave"},
	{"name": "Вспышка", "type": "flash"},
	{"name": "Искры", "type": "sparks"},
	{"name": "Спираль (внутрь)", "type": "spiral_in"},
	{"name": "Спираль (наружу)", "type": "spiral_out"},
	{"name": "Факел", "type": "flame"},
]

@onready var _title := $Hud/Title as Label
@onready var _hint := $Hud/Hint as Label

var _fx: Fx
var _index := 0


func _ready() -> void:
	_fx = FX_SCENE.instantiate() as Fx
	add_child(_fx)
	_hint.text = "← →  переключить эффект      Пробел / ЛКМ  запустить (в точке курсора)      Esc  выход"
	_update_title()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			_play_current()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key := (event as InputEventKey).physical_keycode
	if key == KEY_LEFT or key == KEY_UP:
		_index = wrapi(_index - 1, 0, EFFECTS.size())
		_update_title()
	elif key == KEY_RIGHT or key == KEY_DOWN:
		_index = wrapi(_index + 1, 0, EFFECTS.size())
		_update_title()
	elif key == KEY_SPACE or key == KEY_ENTER:
		_play_current()
	elif key == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")


func _play_current() -> void:
	var effect: Dictionary = EFFECTS[_index]
	var type := String(effect["type"])
	var mouse := get_viewport().get_mouse_position()
	match type:
		"confetti":
			_fx.play_confetti()
		"coins":
			_fx.play_coin_rain(500)
		"coin_burst":
			_fx.play_coin_burst(mouse, 500)
		"stars":
			_fx.play_star_rain(500)
		"hearts":
			_fx.play_heart_rain(600)
		"shockwave":
			_fx.play_shockwave(mouse, 190.0, Color(1.0, 0.85, 0.4), 9.0)
		"flash":
			_fx.play_flash(Color(1.0, 0.92, 0.7), 0.35)
		"sparks":
			_fx.play_sparks(mouse, Color(1.0, 0.88, 0.45))
		"spiral_in":
			_fx.play_spiral(mouse, Color(0.72, 0.5, 1.0), true)
		"spiral_out":
			_fx.play_spiral(mouse, Color(0.72, 0.5, 1.0), false)
		"flame":
			_fx.play_flame(mouse)


func _update_title() -> void:
	var effect: Dictionary = EFFECTS[_index]
	_title.text = "Эффект %d/%d: %s" % [
			_index + 1, EFFECTS.size(), String(effect["name"])]
