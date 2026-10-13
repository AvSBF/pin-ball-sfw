extends Node2D

const BALL_SCENE := preload("res://Scenes/ball.tscn")
const SCORE_RULES := preload("res://Resources/score_rules.tres")
const FX_SCENE := preload("res://Scenes/fx.tscn")
const FLIPPER_SCRIPT := preload("res://Scripts/flipper.gd")
const PAUSE_SCRIPT := preload("res://Scripts/pause_menu.gd")
const BTN_NORMAL := preload("res://Sprites/ui/button_normal.png")
const BTN_HOVER := preload("res://Sprites/ui/button_hover.png")
const BTN_PRESSED := preload("res://Sprites/ui/button_pressed.png")
const BUNNY_SPEEDS := [0.25, 0.5, 1.0, 2.0, 4.0, 8.0]
const SPAWN_POSITION := Vector2(0, -3600)
const SPAWN_SPREAD_MIN := 60.0
const SPAWN_SPREAD_MAX := 220.0
const CAMERA_SPEED := 5.0
const PICKER_SPEED := 1400.0
const STAT_NAMES := {
	"bounces": "Баунсов",
	"peg": "Пегов",
	"bumper": "Бамперов",
	"mini_bumper": "Мини-бамперов",
	"targets": "Таргетов",
	"bonus_zone": "Бонус-зон",
	"spinner": "Вертушек",
	"loop": "Петель",
	"kicker": "Кикеров",
	"lift": "Лифтов",
	"bin": "Корзин",
	"teleport": "Телепортов",
}

const COMBO_MIN := 4
const COMBO_WINDOW := 0.6
const FLAME_SPEED_JUMP := 350.0
const TRAIL_MIN_SPEED := 160.0
const TRAIL_LENGTH := 18
const FX_LEVEL_RAIN := 1
const FX_LEVEL_RING := 2
const FX_LEVEL_COMBO := 2
const FX_LEVEL_FLAME := 2
const FX_LEVEL_BIG := 3
const FX_LEVEL_HITSTOP := 4
const SPARK_COLOR := Color(1.0, 0.88, 0.45)
const GROUP_COLORS := {
	"peg": Color(0.55, 0.85, 1.0),
	"bumper": Color(1.0, 0.62, 0.3),
	"mini_bumper": Color(1.0, 0.85, 0.35),
	"targets": Color(0.5, 1.0, 0.6),
	"bonus_zone": Color(0.45, 0.65, 1.0),
	"spinner": Color(0.8, 0.55, 1.0),
	"loop": Color(1.0, 0.45, 0.85),
	"kicker": Color(1.0, 0.4, 0.35),
	"lift": Color(0.6, 1.0, 0.5),
	"bin": Color(1.0, 0.85, 0.35),
}

@export var stats_delay := 1.2
@export var stats_duration := 6.0
@export var xp_base := 1000
@export var xp_growth := 800
@export var camera_offset := Vector2(400.0, 0.0)
@export var confetti_points_threshold := 300
const SHAKE_MAX_OFFSET := 34.0
const SHAKE_MAX_ROTATION := 0.012
const SHAKE_DECAY := 4.0
const SHAKE_SMOOTH := 22.0
const SHAKE_REROLL := 0.06

@onready var _camera := $Camera2D as Camera2D
@onready var _score_label := $UI/Score as Label

var _current_ball: RigidBody2D
var _preview: RigidBody2D
var _spawn_point := SPAWN_POSITION
var _use_custom_spawn := false
var _picking := false
var _score := 0
var _prev_ball_position := Vector2.ZERO
var _physics_ball_position := Vector2.ZERO
var _tracking_ball := false
var _camera_y := 0.0
var _shake_trauma := 0.0
var _shake_offset := Vector2.ZERO
var _shake_rotation := 0.0
var _shake_target := Vector2.ZERO
var _shake_rotation_target := 0.0
var _shake_reroll := 0.0
var _run_stats := {}
var _run_score := 0
var _stats_scheduled := false
var _stats_showing := false
var _stats_timer := 0.0
var _stats_snapshot := {}
var _stats_score_snapshot := 0
var _stats_panel: PanelContainer
var _stats_label: Label
var _fx: Fx
var _pause_menu: CanvasLayer
var _speed_panel: PanelContainer
var _speed_label: Label
var _base_time_scale := 1.0
var _flipper_nodes: Array = []
var _flipper_press := {}
var _flipper_cooldown := {}
var _combo := 0
var _combo_timer := 0.0
var _score_shown := 0
var _prev_speed := 0.0
var _flame_cooldown := 0.0
var _hitstop_cooldown := 0.0
var _score_tween: Tween
var _trail: Line2D
var _spark_cooldown := 0.0
var _rain_cooldown := 0.0
var _level := 0
var _xp := 0
var _xp_next := 0
var _ring_cooldown := 0.0


func _ready() -> void:
	randomize()
	add_to_group("score_manager")
	_camera_y = _camera.position.y
	_build_stats_panel()
	_build_pause_menu()
	_fx = FX_SCENE.instantiate() as Fx
	add_child(_fx)
	_build_trail()
	_xp_next = xp_base
	if Battle.active:
		_build_target_label()
		if Battle.round_owner == "bunny":
			_setup_bunny_round()
			_build_speed_panel()
	_spawn_ball()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key := (event as InputEventKey).physical_keycode
	if key == KEY_ESCAPE and not _picking:
		_toggle_pause()
		return
	if Battle.active and Battle.round_owner == "bunny":
		return
	if key == KEY_T:
		_toggle_picker()
	elif key == KEY_R and not _picking:
		_spawn_ball()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_current_ball):
		_tracking_ball = false
		return
	if not _tracking_ball:
		_physics_ball_position = _current_ball.global_position
	_tracking_ball = true
	_prev_ball_position = _physics_ball_position
	_physics_ball_position = _current_ball.global_position
	_tick_ball_effects(delta)
	if Battle.active and Battle.round_owner == "bunny":
		_bunny_flipper_ai(delta)
	if _current_ball.sleeping and not _stats_scheduled:
		_schedule_stats()


func _process(delta: float) -> void:
	_tick_stats(delta)
	_tick_score_display(delta)
	_combo_timer = maxf(_combo_timer - delta, 0.0)
	if _combo_timer <= 0.0:
		_combo = 0
	_hitstop_cooldown = maxf(_hitstop_cooldown - delta, 0.0)
	_spark_cooldown = maxf(_spark_cooldown - delta, 0.0)
	_rain_cooldown = maxf(_rain_cooldown - delta, 0.0)
	_ring_cooldown = maxf(_ring_cooldown - delta, 0.0)
	if _picking:
		_update_picker(delta)
		return
	if not (is_instance_valid(_current_ball) and _tracking_ball):
		_camera.position = _apply_shake(Vector2(camera_offset.x, _camera_y), delta)
		return
	var fraction := 1.0
	if Engine.has_method("get_physics_interpolation_fraction"):
		fraction = Engine.get_physics_interpolation_fraction()
	var ball_render := _prev_ball_position.lerp(_physics_ball_position, clampf(fraction, 0.0, 1.0))
	var weight := 1.0 - exp(-CAMERA_SPEED * delta)
	_camera_y = lerpf(_camera_y, ball_render.y, weight)
	_camera.position = _apply_shake(Vector2(camera_offset.x, _camera_y), delta)


func _apply_shake(base: Vector2, delta: float) -> Vector2:
	var weight := clampf(delta * SHAKE_SMOOTH, 0.0, 1.0)
	if _shake_trauma <= 0.0:
		_shake_offset = _shake_offset.lerp(Vector2.ZERO, weight)
		_shake_rotation = lerpf(_shake_rotation, 0.0, weight)
		if _shake_offset.length() < 0.05 and absf(_shake_rotation) < 0.0005:
			_shake_offset = Vector2.ZERO
			_shake_rotation = 0.0
		_camera.rotation = _shake_rotation
		return base + _shake_offset
	_shake_trauma = maxf(_shake_trauma - SHAKE_DECAY * delta, 0.0)
	_shake_reroll -= delta
	if _shake_reroll <= 0.0:
		_shake_reroll = SHAKE_REROLL
		var power := _shake_trauma * _shake_trauma
		_shake_target = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) \
				* SHAKE_MAX_OFFSET * power
		_shake_rotation_target = randf_range(-1.0, 1.0) * SHAKE_MAX_ROTATION * power
	_shake_offset = _shake_offset.lerp(_shake_target, weight)
	_shake_rotation = lerpf(_shake_rotation, _shake_rotation_target, weight)
	_camera.rotation = _shake_rotation
	return base + _shake_offset


func add_shake(amount: float) -> void:
	_shake_trauma = minf(_shake_trauma + clampf(amount, 0.0, 1.0), 1.0)


func _spawn_ball() -> void:
	if not _run_stats.is_empty():
		_schedule_stats()
	_run_stats.clear()
	_run_score = 0
	_prev_speed = 0.0
	_flame_cooldown = 0.0
	_combo = 0
	_combo_timer = 0.0
	if _trail != null:
		_trail.clear_points()
	_clear_balls()
	_current_ball = BALL_SCENE.instantiate() as RigidBody2D
	if _use_custom_spawn:
		_current_ball.position = _spawn_point
	else:
		var spread := randf_range(SPAWN_SPREAD_MIN, SPAWN_SPREAD_MAX)
		if randf() < 0.5:
			spread = -spread
		_current_ball.position = SPAWN_POSITION + Vector2(spread, 0.0)
	add_child(_current_ball)
	_current_ball.body_entered.connect(_on_ball_touched)
	var zone := _current_ball.get_node("TouchZone") as Area2D
	zone.area_entered.connect(_on_ball_touched)


func award_points(points: int, world_position: Vector2) -> void:
	if points <= 0:
		return
	_score += points
	_run_score += points
	if points >= 25:
		_spawn_points_popup(world_position, points)
		Audio.play("coin")
	_add_xp(points)
	if _level >= FX_LEVEL_RAIN and _rain_cooldown <= 0.0:
		_rain_cooldown = 0.8
		var rain_points := int(float(points) * minf(1.0, 0.2 + 0.08 * float(_level)))
		_fx.play_coin_rain(rain_points)
	_bump_combo(world_position)
	if points >= 100:
		_pulse_score_label()
	if points >= confetti_points_threshold:
		_play_big_win(world_position)
	add_shake(clampf(float(points) / 900.0 + 0.18, 0.18, 0.45))


func respawn_ball() -> void:
	if _level >= FX_LEVEL_BIG:
		_fx.play_heart_rain(600)
	_spawn_ball()


func note_hit(kind: String) -> void:
	_run_stats[kind] = int(_run_stats.get(kind, 0)) + 1


func _on_ball_touched(node: Node) -> void:
	note_hit("bounces")
	var group := _matched_group(node)
	if group in ["bumper", "mini_bumper"]:
		Audio.play("bumper")
	elif _node_has_group(node, "score_bins"):
		Audio.play("coin")
	elif _node_has_group(node, "teleport"):
		Audio.play("hit")
	if group != "":
		note_hit(group)
		_pulse_hit(group)
	var points := _points_for(node)
	if points <= 0:
		return
	if is_instance_valid(_current_ball):
		award_points(points, _current_ball.global_position)


func _spawn_points_popup(world_position: Vector2, points: int) -> void:
	var label := Label.new()
	label.text = "+%d" % points
	label.size = Vector2(220.0, 60.0)
	label.position = world_position - label.size * 0.5
	label.pivot_offset = label.size * 0.5
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.45))
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("outline_size", 8)
	label.scale = Vector2(0.6, 0.6)
	add_child(label)
	var side := 1.0 if randf() < 0.5 else -1.0
	var target := label.position + Vector2(randf_range(40.0, 90.0) * side, -90.0)
	label.rotation_degrees = randf_range(10.0, 18.0) * side
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "scale", Vector2.ONE, 0.22) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position", target, 0.8) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "rotation_degrees", randf_range(-10.0, -4.0) * side, 0.8) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.8) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


func _points_for(node: Node) -> int:
	return int(SCORE_RULES.points_per_group.get(_matched_group(node), 0))


func _matched_group(node: Node) -> String:
	var group := _node_group(node)
	if group != "":
		return group
	var parent := node.get_parent()
	if parent != null:
		return _node_group(parent)
	return ""


func _node_group(node: Node) -> String:
	for group in node.get_groups():
		if int(SCORE_RULES.points_per_group.get(group, 0)) > 0:
			return group
	return ""


func _node_has_group(node: Node, name: String) -> bool:
	if node.is_in_group(name):
		return true
	var parent := node.get_parent()
	return parent != null and parent.is_in_group(name)


func _clear_balls() -> void:
	for ball in get_tree().get_nodes_in_group("player_ball"):
		ball.queue_free()
	_current_ball = null
	_preview = null


func _toggle_picker() -> void:
	if _picking:
		_picking = false
		var point := _preview.global_position
		_preview.queue_free()
		_preview = null
		_use_custom_spawn = true
		_spawn_point = point
		_spawn_ball()
		return
	_picking = true
	_clear_balls()
	_preview = BALL_SCENE.instantiate() as RigidBody2D
	_preview.modulate = Color(1.0, 1.0, 1.0, 0.45)
	_preview.freeze = true
	_preview.collision_layer = 0
	_preview.collision_mask = 0
	_preview.global_position = _screen_center_world()
	add_child(_preview)
	_camera.position = _preview.global_position


func _update_picker(delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		direction.y += 1.0
	if direction != Vector2.ZERO:
		_preview.global_position += direction.normalized() * PICKER_SPEED * delta
	var weight := 1.0 - exp(-CAMERA_SPEED * delta)
	_camera.position.x = lerpf(_camera.position.x,
			_preview.global_position.x + camera_offset.x, weight)
	_camera.position.y = lerpf(_camera.position.y, _preview.global_position.y, weight)


func _screen_center_world() -> Vector2:
	var screen := get_viewport().get_visible_rect().size * 0.5
	return get_canvas_transform().affine_inverse() * screen


func _build_stats_panel() -> void:
	_stats_panel = PanelContainer.new()
	_stats_panel.name = "Stats Panel"
	_stats_panel.visible = false
	_stats_panel.position = Vector2(16.0, 56.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.09, 0.85)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	_stats_panel.add_theme_stylebox_override("panel", style)
	($UI as CanvasLayer).add_child(_stats_panel)

	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 18)
	_stats_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.98))
	_stats_panel.add_child(_stats_label)


func _build_target_label() -> void:
	var label := Label.new()
	label.name = "Target"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("outline_size", 8)
	if Battle.round_owner == "bunny":
		label.text = "BUNNY ИГРАЕТ — СТАВКА: %d" % Battle.target
		label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.7))
	else:
		label.text = "СТАВКА: %d" % Battle.target
		label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	($UI as CanvasLayer).add_child(label)
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.offset_left = -320.0
	label.offset_right = 320.0
	label.offset_top = 10.0
	label.offset_bottom = 54.0


func _find_flippers() -> Array:
	var flippers := []
	for node in find_children("*", "AnimatableBody2D", true):
		if node.get_script() == FLIPPER_SCRIPT:
			flippers.append(node)
	return flippers


func _setup_bunny_round() -> void:
	_flipper_nodes = _find_flippers()
	for flipper in _flipper_nodes:
		flipper.set("player_control", false)


func _bunny_flipper_ai(delta: float) -> void:
	if _flipper_nodes.is_empty():
		return
	for flipper in _flipper_nodes:
		if not is_instance_valid(flipper):
			continue
		var press: float = _flipper_press.get(flipper, 0.0)
		var cooldown: float = _flipper_cooldown.get(flipper, 0.0)
		if press > 0.0:
			press -= delta
			flipper.set("auto_pressed", true)
			_flipper_press[flipper] = press
			if press <= 0.0:
				flipper.set("auto_pressed", false)
				_flipper_cooldown[flipper] = 0.4
			continue
		cooldown = maxf(cooldown - delta, 0.0)
		_flipper_cooldown[flipper] = cooldown
		if cooldown > 0.0 or not is_instance_valid(_current_ball):
			continue
		var pivot := (flipper as Node2D).global_position
		if _current_ball.global_position.distance_to(pivot) < 420.0:
			_flipper_press[flipper] = 0.25


func _build_pause_menu() -> void:
	_pause_menu = PAUSE_SCRIPT.new() as CanvasLayer
	_pause_menu.name = "Pause Menu"
	add_child(_pause_menu)
	_pause_menu.visible = false
	_pause_menu.connect("resume_pressed", _resume_game)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.11, 0.95)
	style.border_color = Color(0.4, 0.75, 1.0, 0.7)
	style.set_border_width_all(3)
	style.set_corner_radius_all(0)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", style)
	_pause_menu.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = "ПАУЗА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	box.add_child(title)
	var resume := _make_pause_button("Продолжить")
	resume.pressed.connect(_resume_game)
	box.add_child(resume)
	var menu := _make_pause_button("В меню")
	menu.pressed.connect(_quit_to_menu)
	box.add_child(menu)
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _make_pause_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280.0, 56.0)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	button.add_theme_stylebox_override("normal", _pause_button_style(BTN_NORMAL))
	button.add_theme_stylebox_override("hover", _pause_button_style(BTN_HOVER))
	button.add_theme_stylebox_override("focus", _pause_button_style(BTN_HOVER))
	button.add_theme_stylebox_override("pressed", _pause_button_style(BTN_PRESSED))
	button.add_theme_stylebox_override("hover_pressed", _pause_button_style(BTN_PRESSED))
	return button


func _pause_button_style(texture: Texture2D) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = 12.0
	style.texture_margin_top = 12.0
	style.texture_margin_right = 12.0
	style.texture_margin_bottom = 12.0
	style.axis_stretch_horizontal = 1
	style.axis_stretch_vertical = 1
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style


func _toggle_pause() -> void:
	if get_tree().paused:
		_resume_game()
		return
	get_tree().paused = true
	_pause_menu.visible = true


func _resume_game() -> void:
	get_tree().paused = false
	_pause_menu.visible = false


func _quit_to_menu() -> void:
	get_tree().paused = false
	Transitions.change_scene("res://Scenes/main_menu.tscn")


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _build_speed_panel() -> void:
	_speed_panel = PanelContainer.new()
	_speed_panel.name = "Speed Panel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.11, 0.9)
	style.border_color = Color(1.0, 0.6, 0.75, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	_speed_panel.add_theme_stylebox_override("panel", style)
	($UI as CanvasLayer).add_child(_speed_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_speed_panel.add_child(box)
	var title := Label.new()
	title.text = "Скорость игры Bunny"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.75, 0.85))
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = float(BUNNY_SPEEDS.size() - 1)
	slider.step = 1.0
	slider.value = 2.0
	slider.custom_minimum_size = Vector2(280.0, 24.0)
	slider.value_changed.connect(_on_speed_changed)
	row.add_child(slider)
	_speed_label = Label.new()
	_speed_label.text = "x1"
	_speed_label.add_theme_font_size_override("font_size", 18)
	_speed_label.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	row.add_child(_speed_label)
	_speed_panel.reset_size()
	_speed_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_speed_panel.offset_left = -240.0
	_speed_panel.offset_right = 240.0
	_speed_panel.offset_top = -110.0
	_speed_panel.offset_bottom = -16.0


func _on_speed_changed(value: float) -> void:
	var index := clampi(int(round(value)), 0, BUNNY_SPEEDS.size() - 1)
	_base_time_scale = BUNNY_SPEEDS[index]
	Engine.time_scale = _base_time_scale
	_speed_label.text = "x%s" % _format_speed(_base_time_scale)


func _format_speed(speed: float) -> String:
	if speed == floorf(speed):
		return str(int(speed))
	return str(speed)


func _schedule_stats() -> void:
	if _stats_scheduled or _stats_showing or _run_stats.is_empty():
		return
	_stats_scheduled = true
	_stats_timer = stats_delay
	_stats_snapshot = _run_stats.duplicate()
	_stats_score_snapshot = _run_score


func _tick_stats(delta: float) -> void:
	if _stats_timer <= 0.0:
		return
	_stats_timer -= delta
	if _stats_timer > 0.0:
		return
	if _stats_showing:
		_stats_panel.visible = false
		_stats_showing = false
		if Battle.active:
			Transitions.change_scene("res://Scenes/battle.tscn")
	else:
		_show_stats()


func _show_stats() -> void:
	var lines: Array[String] = ["РАУНД ЗАВЕРШЁН",
			"Очки за раунд: %d" % _stats_score_snapshot,
			"Уровень: %d  (XP %d/%d)" % [_level, _xp, _xp_next]]
	var coins_earned := _stats_score_snapshot / 100
	Save.add_coins(coins_earned)
	lines.append("Монеты: +%d  (всего %d)" % [coins_earned, Save.coins])
	if Battle.active:
		Battle.finish_round(_stats_score_snapshot, Battle.round_owner)
		lines.append("Ставка %d: %s" % [Battle.target,
				"ВЫПОЛНЕНО" if _stats_score_snapshot >= Battle.target else "ПРОВАЛ"])
	for key in STAT_NAMES:
		var count := int(_stats_snapshot.get(key, 0))
		if count > 0:
			lines.append("%s: %d" % [STAT_NAMES[key], count])
	_stats_label.text = "\n".join(lines)
	_stats_panel.visible = true
	_stats_panel.position.x = -330.0
	_stats_panel.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_stats_panel, "position:x", 16.0, 0.4) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_stats_panel, "modulate:a", 1.0, 0.25)
	_stats_showing = true
	_stats_scheduled = false
	_stats_timer = stats_duration


func _world_to_screen(world_position: Vector2) -> Vector2:
	return get_canvas_transform() * world_position


func _tick_ball_effects(delta: float) -> void:
	var speed := _current_ball.linear_velocity.length()
	_flame_cooldown = maxf(_flame_cooldown - delta, 0.0)
	if _level >= FX_LEVEL_FLAME and speed - _prev_speed > FLAME_SPEED_JUMP \
			and _flame_cooldown <= 0.0:
		_flame_cooldown = 0.5
		_fx.play_flame(_world_to_screen(_current_ball.global_position))
	_prev_speed = speed
	_update_trail(speed)


func _build_trail() -> void:
	_trail = Line2D.new()
	_trail.name = "Ball Trail"
	_trail.width = 13.0
	_trail.joint_mode = Line2D.LINE_JOINT_ROUND
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([
			Color(0.45, 0.85, 1.0, 0.0), Color(0.5, 0.9, 1.0, 0.55)])
	_trail.gradient = gradient
	add_child(_trail)


func _update_trail(speed: float) -> void:
	var ball_position := _current_ball.global_position
	var count := _trail.get_point_count()
	if count > 0 and ball_position.distance_to(
			_trail.get_point_position(count - 1)) > 300.0:
		_trail.clear_points()
		count = 0
	if speed >= TRAIL_MIN_SPEED:
		_trail.add_point(ball_position)
		while _trail.get_point_count() > TRAIL_LENGTH:
			_trail.remove_point(0)
	elif count > 0:
		_trail.remove_point(0)
		if speed < 60.0:
			_trail.remove_point(0)


func _pulse_hit(group: String) -> void:
	if not is_instance_valid(_current_ball) or _spark_cooldown > 0.0:
		return
	_spark_cooldown = 0.3
	var at := _world_to_screen(_current_ball.global_position)
	_fx.play_sparks(at, SPARK_COLOR)
	if _level >= FX_LEVEL_RING and _ring_cooldown <= 0.0:
		_ring_cooldown = 0.45
		var color: Color = GROUP_COLORS.get(group, Color.WHITE)
		_fx.play_shockwave(at, 26.0, color, 3.0)


func _play_big_win(world_position: Vector2) -> void:
	if _level < FX_LEVEL_BIG:
		return
	Audio.play("win")
	_fx.play_confetti()
	_fx.play_star_rain(500)
	var at := _world_to_screen(world_position)
	_fx.play_shockwave(at, 190.0, Color(1.0, 0.85, 0.4), 9.0)
	_fx.play_flash(Color(1.0, 0.92, 0.7), 0.3)
	if _level >= FX_LEVEL_HITSTOP:
		_hitstop(0.09)


func _hitstop(duration: float) -> void:
	if _hitstop_cooldown > 0.0:
		return
	_hitstop_cooldown = 0.8
	Engine.time_scale = 0.08
	var timer := get_tree().create_timer(duration, true, false, true)
	timer.timeout.connect(func() -> void:
		Engine.time_scale = _base_time_scale)


func _bump_combo(world_position: Vector2) -> void:
	_combo += 1
	_combo_timer = COMBO_WINDOW
	if _combo >= COMBO_MIN and _level >= FX_LEVEL_COMBO:
		_spawn_text_popup(world_position, "КОМБО x%d" % _combo,
				Color(1.0, 0.7, 0.3), 40)


func flash_text(world_position: Vector2, text: String) -> void:
	_spawn_text_popup(world_position, text, Color(1.0, 0.88, 0.4), 54)


func _spawn_text_popup(world_position: Vector2, text: String, color: Color,
		font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.size = Vector2(320.0, 72.0)
	label.position = world_position + Vector2(0.0, -120.0) - label.size * 0.5
	label.pivot_offset = label.size * 0.5
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("outline_size", 8)
	label.scale = Vector2(1.6, 1.6)
	add_child(label)
	var target := label.position + Vector2(0.0, -110.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "scale", Vector2.ONE, 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position", target, 0.9) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.9) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


func _tick_score_display(delta: float) -> void:
	var target := float(_score)
	if _score_shown >= target:
		return
	var step := maxf(1.0, (target - _score_shown) * 9.0 * delta)
	_score_shown = minf(_score_shown + step, target)
	_score_label.text = str(roundi(_score_shown))


func _pulse_score_label() -> void:
	_score_label.pivot_offset = _score_label.size * 0.5
	if _score_tween != null and _score_tween.is_valid():
		_score_tween.kill()
	_score_label.scale = Vector2(1.3, 1.3)
	_score_tween = create_tween()
	_score_tween.tween_property(_score_label, "scale", Vector2.ONE, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_teleport_effect(world_position: Vector2, _inward: bool) -> void:
	_fx.play_sparks(_world_to_screen(world_position),
			Color(0.72, 0.5, 1.0))


func _add_xp(points: int) -> void:
	_xp += points
	if _xp < _xp_next:
		return
	_xp -= _xp_next
	_level += 1
	_xp_next += xp_growth
