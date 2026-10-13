extends Control

const GAME_SCENE := "res://Scenes/game_scene.tscn"
const MENU_SCENE := "res://Scenes/main_menu.tscn"
const SPEECH := preload("res://Resources/welcome_speech.tres")
const HEART_TEXTURE := preload("res://Sprites/ui/heart.png")
const HEART_SIZE := Vector2(32.0, 28.0)
const ICON_SIZE := Vector2(64.0, 56.0)
const STEP_SMALL := 250
const STEP_BIG := 500

enum State { SPEECH, BUNNY_TURN, PLAYER_TURN, RESOLVING, FINISHED }

@onready var _bubble := $UI/Bubble as Label
@onready var _hint := $UI/Hint as Label
@onready var _log := $UI/Log as Label
@onready var _table := $UI/Table as TextureRect
@onready var _raise_small := $UI/Buttons/RaiseSmall as Button
@onready var _raise_big := $UI/Buttons/RaiseBig as Button
@onready var _challenge := $UI/Buttons/Challenge as Button
@onready var _type_button := $UI/Buttons/TypeBid as Button
@onready var _next := $UI/Buttons/Next as Button
@onready var _skip := $UI/Buttons/Skip as Button
@onready var _player_card := $UI/PlayerCard as TextureRect
@onready var _bunny_card := $UI/BunnyCard as TextureRect
@onready var _player_count := $UI/PlayerCard/Count as Label
@onready var _bunny_count := $UI/BunnyCard/Count as Label
@onready var _player_icon := $UI/PlayerCard/Heart as TextureRect
@onready var _bunny_icon := $UI/BunnyCard/Heart as TextureRect
@onready var _overlay := $UI/Overlay as PanelContainer
@onready var _overlay_title := $UI/Overlay/Box/Title as Label
@onready var _overlay_text := $UI/Overlay/Box/Text as Label

var _state := State.BUNNY_TURN
var _last_bid := 0
var _last_bidder := ""
var _lines: Array[String] = []
var _speech_index := 0
var _default_hint := ""
var _shown_player := 0
var _shown_bunny := 0
var _typing := false
var _typed := ""
var _bubble_prev := ""
var _countdown := 0


func _ready() -> void:
	_raise_small.pressed.connect(_player_raise.bind(STEP_SMALL))
	_raise_big.pressed.connect(_player_raise.bind(STEP_BIG))
	_challenge.pressed.connect(_player_challenge)
	_type_button.pressed.connect(_start_typing)
	_next.pressed.connect(_speech_next)
	_skip.pressed.connect(_end_speech)
	($UI/Overlay/Box/Buttons/Again as Button).pressed.connect(_restart)
	($UI/Overlay/Box/Buttons/Menu as Button).pressed.connect(_to_menu)
	_default_hint = _hint.text
	if not Battle.active:
		Battle.reset()
	if Battle.round_done:
		_sync_hearts()
		_apply_round_result()
	elif Battle.speech_shown:
		_sync_hearts()
		_start_bidding()
	else:
		Battle.speech_shown = true
		_start_speech()
	_update_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key := (event as InputEventKey).physical_keycode
	if _state == State.SPEECH:
		if key == KEY_SPACE or key == KEY_ENTER:
			_speech_next()
		elif key == KEY_ESCAPE:
			_end_speech()
		return
	if _state == State.PLAYER_TURN:
		var digit := -1
		if key >= KEY_0 and key <= KEY_9:
			digit = key - KEY_0
		elif key >= KEY_KP_0 and key <= KEY_KP_9:
			digit = key - KEY_KP_0
		if digit >= 0:
			_type_digit(digit)
			return
		if key == KEY_BACKSPACE:
			_type_backspace()
			return
		if key == KEY_ENTER or key == KEY_KP_ENTER:
			_submit_typed()
			return
		if key == KEY_ESCAPE and _typing:
			_cancel_typing()
			return
	if key == KEY_ESCAPE:
		_to_menu()


func _type_digit(digit: int) -> void:
	if not _typing:
		_begin_typing()
	if _typed.length() < 4:
		_typed += str(digit)
	_update_typing_bubble()


func _begin_typing() -> void:
	_typing = true
	_typed = ""
	_bubble_prev = _bubble.text
	_hint.text = "Набери ставку цифрами: Enter — подтвердить, Backspace — стереть, Esc — отмена"
	_update_typing_bubble()


func _start_typing() -> void:
	if _state != State.PLAYER_TURN:
		return
	Audio.play("button")
	if not _typing:
		_begin_typing()


func _type_backspace() -> void:
	if not _typing:
		return
	if _typed.length() > 0:
		_typed = _typed.substr(0, _typed.length() - 1)
	_update_typing_bubble()


func _update_typing_bubble() -> void:
	var shown := _typed if not _typed.is_empty() else "_"
	_set_bubble("Твоя ставка: %s" % shown, false)


func _submit_typed() -> void:
	if not _typing:
		return
	if _typed.is_empty():
		_cancel_typing()
		return
	var value := int(_typed)
	if value <= _last_bid:
		_set_bubble("Ставка должна быть больше %d!" % _last_bid, false)
		return
	_typing = false
	_typed = ""
	_hint.text = _default_hint
	_bid("player", value)


func _cancel_typing() -> void:
	_typing = false
	_typed = ""
	_hint.text = _default_hint
	_set_bubble(_bubble_prev, false)


func _reset_typing() -> void:
	if not _typing:
		return
	_typing = false
	_typed = ""
	_hint.text = _default_hint


func _start_speech() -> void:
	_state = State.SPEECH
	_speech_index = 0
	_raise_small.visible = false
	_raise_big.visible = false
	_challenge.visible = false
	_next.visible = true
	_skip.visible = true
	_hint.text = "Пробел / Enter — далее      Esc — пропустить"
	_show_speech_line()
	_update_ui()


func _show_speech_line() -> void:
	var lines: Array = SPEECH.lines
	if _speech_index >= lines.size():
		_end_speech()
		return
	_set_bubble(String(lines[_speech_index]))


func _set_bubble(text: String, animate := true) -> void:
	_bubble.text = text
	if animate:
		Typewriter.reveal(_bubble, 0.3)
	else:
		_bubble.visible_ratio = 1.0


func _speech_next() -> void:
	if _state != State.SPEECH:
		return
	Audio.play("button")
	_speech_index += 1
	_show_speech_line()


func _end_speech() -> void:
	if _state != State.SPEECH:
		return
	_next.visible = false
	_skip.visible = false
	_raise_small.visible = true
	_raise_big.visible = true
	_challenge.visible = true
	_play_heart_intro()


func _sync_hearts() -> void:
	_shown_player = Battle.lives_player
	_shown_bunny = Battle.lives_bunny
	_player_count.text = str(_shown_player)
	_bunny_count.text = str(_shown_bunny)


func _play_heart_intro() -> void:
	_state = State.RESOLVING
	_hint.text = "По %d сердца каждому. Кто потеряет все — проиграл дуэль." % Battle.lives_max
	_set_bubble("Bunny: «Держи свои сердца. И попробуй отобрать мои!»")
	_shown_player = 0
	_shown_bunny = 0
	_player_count.text = "0"
	_bunny_count.text = "0"
	var delay := 0.15
	for i in Battle.lives_max:
		_fly_heart("player", delay)
		delay += 0.12
	for i in Battle.lives_max:
		_fly_heart("bunny", delay)
		delay += 0.12
	_timer(delay + 0.5, _start_bidding)


func _heart_target(side: String) -> Vector2:
	var card := _player_card if side == "player" else _bunny_card
	return card.global_position + card.size * 0.5 - HEART_SIZE * 0.5


func _fly_heart(side: String, delay: float) -> void:
	var flyer := TextureRect.new()
	flyer.texture = HEART_TEXTURE
	flyer.texture_filter = 1
	flyer.size = HEART_SIZE
	flyer.pivot_offset = HEART_SIZE * 0.5
	flyer.scale = Vector2(1.7, 1.7)
	($UI as CanvasLayer).add_child(flyer)
	var spawn := Vector2(180.0, 560.0) if side == "player" else Vector2(950.0, 320.0)
	flyer.position = spawn - HEART_SIZE * 0.5
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(flyer, "position", _heart_target(side), 0.38) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(flyer, "scale", Vector2.ONE, 0.38)
	tween.tween_callback(_on_heart_landed.bind(side, flyer))


func _on_heart_landed(side: String, flyer: TextureRect) -> void:
	flyer.queue_free()
	if side == "player":
		_shown_player += 1
		_player_count.text = str(_shown_player)
	else:
		_shown_bunny += 1
		_bunny_count.text = str(_shown_bunny)
	var icon := _player_icon if side == "player" else _bunny_icon
	icon.pivot_offset = ICON_SIZE * 0.5
	icon.scale = Vector2(1.35, 1.35)
	var tween := create_tween()
	tween.tween_property(icon, "scale", Vector2.ONE, 0.2) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.play("heart_up")


func _animate_heart_loss(side: String) -> void:
	if side == "player":
		_shown_player = maxi(_shown_player - 1, 0)
		_player_count.text = str(_shown_player)
	else:
		_shown_bunny = maxi(_shown_bunny - 1, 0)
		_bunny_count.text = str(_shown_bunny)
	var icon := _player_icon if side == "player" else _bunny_icon
	icon.pivot_offset = ICON_SIZE * 0.5
	icon.scale = Vector2(1.35, 1.35)
	var shake := create_tween()
	shake.tween_property(icon, "scale", Vector2.ONE, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var flyer := TextureRect.new()
	flyer.texture = HEART_TEXTURE
	flyer.texture_filter = 1
	flyer.size = HEART_SIZE
	flyer.pivot_offset = HEART_SIZE * 0.5
	flyer.position = _heart_target(side)
	($UI as CanvasLayer).add_child(flyer)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(flyer, "position:y", flyer.position.y + 140.0, 0.7) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(flyer, "modulate:a", 0.0, 0.7)
	tween.tween_property(flyer, "scale", Vector2(0.4, 0.4), 0.7)
	tween.chain().tween_callback(flyer.queue_free)
	Audio.play("heart_down")


func _start_bidding() -> void:
	_hint.text = _default_hint
	_last_bid = 0
	_last_bidder = ""
	_lines.clear()
	_add_line("Bunny: «Ну что, сыграем? Проверим, кто тут игрок!»")
	_state = State.BUNNY_TURN
	_set_bubble("Bunny думает...")
	_update_ui()
	_timer(0.9, _bunny_bid)


func _bunny_bid() -> void:
	if _state != State.BUNNY_TURN:
		return
	if _last_bid == 0:
		_bid("bunny", int(Save.bunny_skill() * randf_range(0.6, 0.85)))
		return
	var style := 1.0
	if Battle.bunny_style == "cautious":
		style = 0.85
	elif Battle.bunny_style == "bold":
		style = 1.2
	var eager := clampf(1.0 - 0.08 * float(Save.player_fails), 0.7, 1.0)
	var tolerance := Save.player_skill() * style * eager * randf_range(1.05, 1.35)
	if float(_last_bid) >= tolerance:
		_do_challenge("bunny")
		return
	_bid("bunny", _last_bid + [STEP_SMALL, STEP_BIG, 750].pick_random())


func _bid(who: String, amount: int) -> void:
	_reset_typing()
	_last_bid = amount
	_last_bidder = who
	_pulse_table()
	_bounce_card(who)
	if who == "bunny":
		_add_line("Bunny: «Я наберу %d очков!»" % amount)
		_set_bubble("Bunny: «Я наберу %d очков!»" % amount)
		_state = State.PLAYER_TURN
	else:
		_add_line("Ты: «Я наберу %d очков!»" % amount)
		_set_bubble("Ты: «Я наберу %d!»" % amount)
		_state = State.BUNNY_TURN
		_timer(1.0, _bunny_bid)
	_update_ui()


func _player_raise(step: int) -> void:
	if _state != State.PLAYER_TURN:
		return
	_reset_typing()
	Audio.play("button")
	_bid("player", _last_bid + step)


func _player_challenge() -> void:
	if _state != State.PLAYER_TURN:
		return
	_reset_typing()
	Audio.play("button")
	_do_challenge("player")


func _do_challenge(challenger: String) -> void:
	_reset_typing()
	var challenged := _last_bidder
	Battle.target = _last_bid
	Battle.bettor = challenged
	Battle.round_done = false
	Battle.round_earned = 0
	_state = State.RESOLVING
	if challenger == "player":
		_add_line("Ты: «ЛЖЁШЬ!»")
		_set_bubble("«ЛЖЁШЬ!»")
	else:
		_add_line("Bunny: «ЛЖЁШЬ!»")
		_set_bubble("Bunny: «ЛЖЁШЬ!»")
	Audio.play("challenge")
	_shake_table()
	_update_ui()
	Battle.round_owner = challenged
	if challenged == "player":
		_add_line("Ты должен набрать %d очков за раунд!" % _last_bid)
	else:
		_add_line("Bunny идёт играть и должна набрать %d!" % _last_bid)
	_start_countdown()


func _start_countdown() -> void:
	_countdown = 3
	_tick_countdown()


func _tick_countdown() -> void:
	if _countdown <= 0:
		Transitions.change_scene(GAME_SCENE)
		return
	Audio.play("countdown")
	_set_bubble("Игра начнётся через\n%d" % _countdown, false)
	_countdown -= 1
	_timer(0.8, _tick_countdown)


func _apply_round_result() -> void:
	Battle.round_done = false
	_add_line("Раунд завершён: %d из %d." % [Battle.round_earned, Battle.target])
	_finish_round(Battle.round_earned >= Battle.target, Battle.bettor)


func _finish_round(bettor_success: bool, bettor: String) -> void:
	Save.record_result(bettor_success, bettor, Battle.target)
	var loser := bettor if not bettor_success else ("bunny" if bettor == "player" else "player")
	if loser == "player":
		Battle.lives_player -= 1
		_add_line("Ты теряешь сердце!")
	else:
		Battle.lives_bunny -= 1
		_add_line("Bunny теряет сердце!")
	_animate_heart_loss(loser)
	_update_ui()
	if Battle.lives_player <= 0 or Battle.lives_bunny <= 0:
		_timer(0.9, _show_overlay)
		return
	_timer(1.6, _start_bidding)


func _show_overlay() -> void:
	_state = State.FINISHED
	var player_won := Battle.lives_bunny <= 0
	Save.record_battle(player_won)
	Audio.play("win" if player_won else "lose", false)
	_overlay_title.text = "ПОБЕДА!" if player_won else "ПОРАЖЕНИЕ"
	_overlay_text.text = "Сердца — ты %d : %d Bunny\nВсего: побед %d, поражений %d\nЛучшая ставка: %d    Лучший раунд: %d" % [
			Battle.lives_player, Battle.lives_bunny,
			Save.total_wins, Save.total_losses, Save.best_bid, Save.best_round]
	_overlay.visible = true
	_overlay.reset_size()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _pulse_table() -> void:
	_table.modulate = Color(1.35, 1.35, 1.45)
	var tween := create_tween()
	tween.tween_property(_table, "modulate", Color.WHITE, 0.25)


func _bounce_card(side: String) -> void:
	var card := _player_card if side == "player" else _bunny_card
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(1.08, 1.08)
	var tween := create_tween()
	tween.tween_property(card, "scale", Vector2.ONE, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _shake_table() -> void:
	var base := _table.position
	var tween := create_tween()
	for i in 4:
		var offset := Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0))
		tween.tween_property(_table, "position", base + offset, 0.05)
	tween.tween_property(_table, "position", base, 0.08)


func _update_ui() -> void:
	var player_turn := _state == State.PLAYER_TURN
	_raise_small.disabled = not player_turn
	_raise_big.disabled = not player_turn
	_challenge.disabled = not player_turn
	_type_button.disabled = not player_turn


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
	Transitions.change_scene(MENU_SCENE)
