extends Node

signal event_started(event_name: String)

const BIN_SCENE := preload("res://Scenes/Elements/score_bin.tscn")

@export var first_delay := 10.0
@export var interval := 20.0
@export var enable_shuffle := true
@export var enable_reroll := true
@export var enable_spawn := false
@export var enable_respawn_mark := true
@export var respawn_count := 2
@export var respawn_duration := 14.0
@export var multiplier_pool: Array[int] = [1, 2, 2, 4, 4, 8]
@export var spawn_count := 3
@export var spawn_lifetime := 12.0
@export var spawn_bounds := Rect2(-650.0, -2600.0, 1300.0, 3400.0)
@export var flash_on_event := true

var _timer := 0.0


func _ready() -> void:
	_timer = first_delay


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = interval
	run_event()


func run_event() -> void:
	var outcomes: Array[Callable] = []
	if enable_shuffle:
		outcomes.append(_shuffle_multipliers)
	if enable_reroll:
		outcomes.append(_randomize_multipliers)
	if enable_spawn:
		outcomes.append(_spawn_temporary_bins)
	if enable_respawn_mark:
		outcomes.append(_mark_respawn_bins)
	if outcomes.is_empty():
		return
	outcomes.pick_random().call()
	if flash_on_event:
		for bin in bins():
			bin.call("flash")


func bins() -> Array:
	return get_tree().get_nodes_in_group("score_bins")


func _shuffle_multipliers() -> void:
	var bins_list := bins()
	var values: Array[int] = []
	for bin in bins_list:
		values.append(int(bin.get("multiplier")))
	values.shuffle()
	for i in bins_list.size():
		bins_list[i].call("set_multiplier", values[i])
	event_started.emit("shuffle")


func _randomize_multipliers() -> void:
	for bin in bins():
		bin.call("set_multiplier", multiplier_pool.pick_random())
	event_started.emit("reroll")


func _spawn_temporary_bins() -> void:
	for i in spawn_count:
		var bin := BIN_SCENE.instantiate() as Node2D
		bin.name = "Temp Bin %d" % i
		bin.position = Vector2(
				randf_range(spawn_bounds.position.x, spawn_bounds.end.x),
				randf_range(spawn_bounds.position.y, spawn_bounds.end.y))
		bin.set("multiplier", multiplier_pool.pick_random())
		get_parent().add_child(bin)
		bin.call("temporary", spawn_lifetime)
	event_started.emit("spawn")


func _mark_respawn_bins() -> void:
	var bins_list := bins()
	bins_list.shuffle()
	for i in mini(respawn_count, bins_list.size()):
		var bin: Node = bins_list[i]
		bin.set("respawn_ball", true)
		bin.call("flash")
		var timer := get_tree().create_timer(respawn_duration)
		timer.timeout.connect(func() -> void:
			if is_instance_valid(bin):
				bin.set("respawn_ball", false))
	event_started.emit("respawn")
