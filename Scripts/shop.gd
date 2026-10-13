extends Control

@onready var _coins := $UI/Panel/Box/Coins as Label


func _ready() -> void:
	_coins.text = "Монет: %d" % Save.coins
	($UI/Panel/Box/Back as Button).pressed.connect(_back)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_back()


func _back() -> void:
	Audio.play("button")
	Transitions.change_scene("res://Scenes/main_menu.tscn")
