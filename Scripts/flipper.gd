@tool
extends AnimatableBody2D

const BLADE_LENGTH := 180.0
const BLADE_RADIUS := 18.0
const BALL_RADIUS := 37.5
const HIT_COOLDOWN_MS := 150

@export var flip_action := "ui_left"
@export var flip_action_alt := "ui_accept"
@export var rest_angle := 20.0:
	set(value):
		rest_angle = value
		rotation_degrees = value
@export var active_angle := -25.0
@export var flip_speed := 320.0
@export var return_speed := 220.0
@export var kick_boost := 1200.0

var _angle := 0.0
var _hit_times := {}
var auto_pressed := false
var player_control := true


func _ready() -> void:
	_angle = rest_angle
	rotation_degrees = _angle


func _physics_process(delta: float) -> void:
	var pressed := auto_pressed
	if player_control:
		pressed = pressed or Input.is_action_pressed(flip_action) \
				or Input.is_action_pressed(flip_action_alt)
	var target := active_angle if pressed else rest_angle
	var speed := flip_speed if pressed else return_speed
	var from_angle := _angle
	_angle = move_toward(_angle, target, speed * delta)
	rotation_degrees = _angle
	if pressed and not is_equal_approx(from_angle, _angle):
		_sweep_hit(from_angle, _angle)


func _sweep_hit(from_deg: float, to_deg: float) -> void:
	var mid := (from_deg + to_deg) * 0.5
	var half := absf(to_deg - from_deg) * 0.5
	var direction := signf(to_deg - from_deg)
	var now := Time.get_ticks_msec()
	for ball in get_tree().get_nodes_in_group("player_ball"):
		if not (ball is RigidBody2D) or (ball as RigidBody2D).freeze:
			continue
		var id := ball.get_instance_id()
		if _hit_times.get(id, 0) > now:
			continue
		var radial: Vector2 = (ball as Node2D).global_position - global_position
		var distance := radial.length()
		if distance < 8.0 or distance > BLADE_LENGTH + BLADE_RADIUS + BALL_RADIUS:
			continue
		var ball_deg := rad_to_deg(atan2(radial.y, radial.x))
		var deviation := rad_to_deg(asin(clampf((BALL_RADIUS + BLADE_RADIUS) / distance, 0.0, 1.0))) + 2.0
		if not _in_sector(ball_deg, mid, half + deviation):
			continue
		var tangent := Vector2(-radial.y, radial.x).normalized() * direction
		(ball as RigidBody2D).apply_central_impulse(tangent * kick_boost)
		_hit_times[id] = now + HIT_COOLDOWN_MS


func _in_sector(angle_deg: float, mid_deg: float, half_deg: float) -> bool:
	var diff := absf(fposmod(angle_deg - mid_deg + 180.0, 360.0) - 180.0)
	return diff <= half_deg
