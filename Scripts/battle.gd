extends Control

const GAME_SCENE := "res://Scenes/game_scene.tscn"
const MENU_SCENE := "res://Scenes/main_menu.tscn"
const WIN_TARGET := 3
const STEP_SMALL := 50
const STEP_BIG := 100

enum State { BUNNY_TURN, PLAYER_TURN, RESOLVING, FINISHED }

@onready var _score := $UI/Panel/Box/Score as Label
@onready var _bubble := $UI/Panel/Box/Bubble as Label
@onready var _log := $UI/Log as Label
@onready var _raise_small := $UI/Panel/Box/Buttons/RaiseSmall as Button
@onready var _raise_big := $UI/Panel/Box/Buttons/RaiseBig as Button
@onready var _challenge := $UI/Panel/Box/Buttons/Challenge as Button
@onready var _overlay := $UI/Overlay as PanelContainer
@onready var _overlay_title := $UI/Overlay/Box/Title as Label
@onready var _overlay_text := $UI/Overlay/Box/Text as Label

var _state := State.BUNNY_TURN
var _last_bid := 0
var _last_bidder := ""
var _bunny_skill := 900.0
var _lines: Array[String] = []


func _ready() -> void:
	_apply_pixel_font()
	_raise_small.pressed.connect(_player_raise.bind(STEP_SMALL))
	_raise_big.pressed.connect(_player_raise.bind(STEP_BIG))
	_challenge.pressed.connect(_player_challenge)
	($UI/Overlay/Box/Buttons/Again as Button).pressed.connect(_restart)
	($UI/Overlay/Box/Buttons/Menu as Button).pressed.connect(_to_menu)
	if not Battle.active:
		Battle.reset()
	if Battle.round_done:
		_apply_round_result()
	else:
		_start_bidding()
	_update_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_to_menu()


func _start_bidding() -> void:
	_last_bid = 0
	_last_bidder = ""
	_lines.clear()
	_add_line("Bunny: «Ну что, сыграем? Проверим, кто тут игрок!»")
	_state = State.BUNNY_TURN
	_bubble.text = "Bunny думает..."
	_update_ui()
	_timer(0.9, _bunny_bid)


func _bunny_bid() -> void:
	if _state != State.BUNNY_TURN:
		return
	if _last_bid == 0:
		_bid("bunny", [250, 300, 350].pick_random())
		return
	var tolerance := int(_bunny_skill + randf_range(-200.0, 300.0))
	if _last_bid >= tolerance:
		_do_challenge("bunny")
		return
	_bid("bunny", _last_bid + [STEP_SMALL, STEP_BIG, 150].pick_random())


func _bid(who: String, amount: int) -> void:
	_last_bid = amount
	_last_bidder = who
	if who == "bunny":
		_add_line("Bunny: «Я наберу %d очков!»" % amount)
		_bubble.text = "Bunny: «Я наберу %d очков!»" % amount
		_state = State.PLAYER_TURN
	else:
		_add_line("Ты: «Я наберу %d очков!»" % amount)
		_bubble.text = "Ты: «Я наберу %d!»" % amount
		_state = State.BUNNY_TURN
		_timer(1.0, _bunny_bid)
	_update_ui()


func _player_raise(step: int) -> void:
	if _state != State.PLAYER_TURN:
		return
	Audio.play("button")
	_bid("player", _last_bid + step)


func _player_challenge() -> void:
	if _state != State.PLAYER_TURN:
		return
	Audio.play("button")
	_do_challenge("player")


func _do_challenge(challenger: String) -> void:
	var challenged := _last_bidder
	Battle.target = _last_bid
	Battle.bettor = challenged
	Battle.round_done = false
	Battle.round_earned = 0
	_state = State.RESOLVING
	if challenger == "player":
		_add_line("Ты: «ЛЖЁШЬ!»")
		_bubble.text = "«ЛЖЁШЬ!»"
	else:
		_add_line("Bunny: «ЛЖЁШЬ!»")
		_bubble.text = "Bunny: «ЛЖЁШЬ!»"
	_update_ui()
	if challenged == "player":
		_add_line("Ты должен набрать %d очков за раунд!" % _last_bid)
		_timer(1.4, func() -> void:
			get_tree().change_scene_to_file(GAME_SCENE))
	else:
		_add_line("Bunny идёт играть и должна набрать %d!" % _last_bid)
		_timer(1.2, _simulate_bunny_round)


func _simulate_bunny_round() -> void:
	if _state != State.RESOLVING:
		return
	var earned := maxi(0, int(_bunny_skill + randf_range(-400.0, 400.0)))
	_add_line("Bunny набрала %d очков." % earned)
	_finish_round(earned >= Battle.target, "bunny")


func _apply_round_result() -> void:
	Battle.round_done = false
	_add_line("Раунд завершён: %d из %d." % [Battle.round_earned, Battle.target])
	_finish_round(Battle.round_earned >= Battle.target, Battle.bettor)


func _finish_round(bettor_success: bool, bettor: String) -> void:
	var winner := bettor if bettor_success else ("bunny" if bettor == "player" else "player")
	if winner == "player":
		Battle.wins_player += 1
		_add_line("Раунд за тобой!")
	else:
		Battle.wins_bunny += 1
		_add_line("Раунд за Bunny!")
	_update_ui()
	if Battle.wins_player >= WIN_TARGET or Battle.wins_bunny >= WIN_TARGET:
		_show_overlay()
		return
	_timer(1.6, _start_bidding)


func _show_overlay() -> void:
	_state = State.FINISHED
	_overlay_title.text = "ПОБЕДА!" if Battle.wins_player >= WIN_TARGET else "ПОРАЖЕНИЕ"
	_overlay_text.text = "Ты %d : %d Bunny" % [Battle.wins_player, Battle.wins_bunny]
	_overlay.visible = true
	_overlay.reset_size()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _update_ui() -> void:
	_score.text = "Ты %d : %d Bunny" % [Battle.wins_player, Battle.wins_bunny]
	var player_turn := _state == State.PLAYER_TURN
	_raise_small.disabled = not player_turn
	_raise_big.disabled = not player_turn
	_challenge.disabled = not player_turn


func _add_line(text: String) -> void:
	_lines.append(text)
	while _lines.size() > 6:
		_lines.remove_at(0)
	_log.text = "\n".join(_lines)


func _timer(seconds: float, action: Callable) -> void:
	var timer := get_tree().create_timer(seconds)
	timer.timeout.connect(action)


func _restart() -> void:
	Battle.reset()
	get_tree().reload_current_scene()


func _to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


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
	($UI/Panel/Box/Title as Label).add_theme_font_override("font", font)
	($UI/Panel/Box/Score as Label).add_theme_font_override("font", font)
	($UI/Panel/Box/Bubble as Label).add_theme_font_override("font", font)
	($UI/Panel/Box/Hint as Label).add_theme_font_override("font", font)
	_log.add_theme_font_override("font", font)
	_overlay_title.add_theme_font_override("font", font)
	_overlay_text.add_theme_font_override("font", font)
	for child in ($UI/Panel/Box/Buttons as HBoxContainer).get_children():
		(child as Control).add_theme_font_override("font", font)
	for child in ($UI/Overlay/Box/Buttons as HBoxContainer).get_children():
		(child as Control).add_theme_font_override("font", font)
