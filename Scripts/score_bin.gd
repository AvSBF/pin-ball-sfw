@tool
extends Area2D

signal awarded(points: int)

const PALETTE := {
	1: Color(0.6, 0.75, 0.95),
	2: Color(0.45, 1.0, 0.55),
	3: Color(0.5, 0.9, 1.0),
	4: Color(0.65, 0.6, 1.0),
	5: Color(1.0, 0.6, 0.9),
	8: Color(1.0, 0.85, 0.35),
	10: Color(1.0, 0.6, 0.3),
	16: Color(1.0, 0.4, 0.35),
}
const DEFAULT_COLOR := Color(0.6, 0.75, 0.95)
const RESPAWN_COLOR := Color(0.35, 0.95, 1.0)
const BOX_FILL := 0.72
const LINGER_PARK_TIME := 1.2

@export var multiplier := 2:
	set(value):
		multiplier = maxi(value, 1)
		_update_visual()
@export var base_points := 50
@export var custom_color := Color(0, 0, 0, 0):
	set(value):
		custom_color = value
		_update_visual()
@export var respawn_ball := false:
	set(value):
		respawn_ball = value
		_update_visual()
@export var dampen_bounce := true
@export var award_cooldown := 1.5

var _cooldown := 0.0
var _temporary := 0.0
var _linger := 0.0


func _ready() -> void:
	add_to_group("score_bins")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_update_visual()


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _temporary > 0.0:
		_temporary -= delta
		if _temporary <= 0.0:
			_despawn()
	for body in get_overlapping_bodies():
		if not (body is RigidBody2D) or (body as RigidBody2D).sleeping:
			continue
		_linger += delta
		if _linger >= LINGER_PARK_TIME:
			_linger = 0.0
			(body as RigidBody2D).sleeping = true


func temporary(lifetime: float) -> void:
	_temporary = lifetime


func _despawn() -> void:
	monitoring = false
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)


func _on_body_entered(body: Node2D) -> void:
	if not (body is RigidBody2D):
		return
	if dampen_bounce and body.has_method("set_bounce"):
		body.call("set_bounce", 0.0)
	if _cooldown > 0.0:
		return
	_cooldown = award_cooldown
	var points := base_points * multiplier
	var manager := get_tree().get_first_node_in_group("score_manager")
	if manager != null:
		manager.note_hit("bin")
		manager.award_points(points, global_position)
	awarded.emit(points)
	flash()
	if multiplier >= 2 and manager != null:
		manager.flash_text(global_position, "x%d!" % multiplier)
	if respawn_ball and manager != null:
		manager.respawn_ball()


func _on_body_exited(body: Node2D) -> void:
	_linger = 0.0
	if dampen_bounce and body.has_method("reset_bounce"):
		body.call("reset_bounce")


func set_multiplier(value: int) -> void:
	multiplier = value


func set_highlight(color: Color) -> void:
	custom_color = color


func reset_highlight() -> void:
	custom_color = Color(0, 0, 0, 0)


func flash() -> void:
	var plate := get_node_or_null("Plate") as Sprite2D
	if plate == null:
		return
	plate.modulate = Color(2.2, 2.2, 2.2)
	var tween := create_tween()
	tween.tween_property(plate, "modulate", _accent(), 0.35)


func _accent() -> Color:
	if custom_color.a > 0.0:
		return custom_color
	if respawn_ball:
		return RESPAWN_COLOR
	return PALETTE.get(multiplier, DEFAULT_COLOR)


func _update_visual() -> void:
	var plate := get_node_or_null("Plate") as Sprite2D
	var label := get_node_or_null("Label") as Label
	var accent := _accent()
	if plate != null:
		plate.modulate = accent
	if label != null:
		label.text = "НАВЕРХ" if respawn_ball else "x%d" % multiplier
		label.add_theme_color_override("font_color", accent)
		_fit_text(label)


func _fit_text(label: Label) -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var box := label.size
	if box.x <= 0.0 or box.y <= 0.0:
		box = Vector2(120.0, 120.0)
	var available := box * BOX_FILL
	var best := 8
	for size in range(8, 201):
		var measured := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size)
		if measured.x > available.x or measured.y > available.y:
			break
		best = size
	label.add_theme_font_size_override("font_size", best)
	label.add_theme_constant_override("outline_size", maxi(4, best / 8))
