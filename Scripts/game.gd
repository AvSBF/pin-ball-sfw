extends Node2D

const BALL_SCENE := preload("res://Scenes/ball.tscn")
const SCORE_RULES := preload("res://Resources/score_rules.tres")
const SPAWN_POSITION := Vector2(0, -3600)
const SPAWN_SPREAD_MIN := 60.0
const SPAWN_SPREAD_MAX := 220.0
const CAMERA_SPEED := 5.0
const PICKER_SPEED := 1400.0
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


func _ready() -> void:
	randomize()
	add_to_group("score_manager")
	_camera_y = _camera.position.y
	_spawn_ball()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_T:
			_toggle_picker()
		elif event.physical_keycode == KEY_R and not _picking:
			_spawn_ball()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_current_ball):
		_tracking_ball = false
		return
	if not _tracking_ball:
		_physics_ball_position = _current_ball.global_position
	_tracking_ball = true
	_prev_ball_position = _physics_ball_position
	_physics_ball_position = _current_ball.global_position


func _process(delta: float) -> void:
	if _picking:
		_update_picker(delta)
		return
	if not (is_instance_valid(_current_ball) and _tracking_ball):
		_camera.position = _apply_shake(Vector2(0.0, _camera_y), delta)
		return
	var fraction := 1.0
	if Engine.has_method("get_physics_interpolation_fraction"):
		fraction = Engine.get_physics_interpolation_fraction()
	var ball_render := _prev_ball_position.lerp(_physics_ball_position, clampf(fraction, 0.0, 1.0))
	var weight := 1.0 - exp(-CAMERA_SPEED * delta)
	_camera_y = lerpf(_camera_y, ball_render.y, weight)
	_camera.position = _apply_shake(Vector2(0.0, _camera_y), delta)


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
	_score_label.text = str(_score)
	_spawn_points_popup(world_position, points)
	add_shake(clampf(float(points) / 900.0 + 0.18, 0.18, 0.45))


func _on_ball_touched(node: Node) -> void:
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
	var points := _group_points(node)
	if points > 0:
		return points
	var parent := node.get_parent()
	if parent != null:
		return _group_points(parent)
	return 0


func _group_points(node: Node) -> int:
	for group in node.get_groups():
		var points := int(SCORE_RULES.points_per_group.get(group, 0))
		if points > 0:
			return points
	return 0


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
	_camera.position.x = lerpf(_camera.position.x, _preview.global_position.x, weight)
	_camera.position.y = lerpf(_camera.position.y, _preview.global_position.y, weight)


func _screen_center_world() -> Vector2:
	var screen := get_viewport().get_visible_rect().size * 0.5
	return get_canvas_transform().affine_inverse() * screen
