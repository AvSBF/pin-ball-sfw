extends Node

const PATH := "user://save.cfg"
const HISTORY_LIMIT := 8

var player_best := 1500.0
var bunny_best := 1500.0
var player_history: Array[int] = []
var bunny_history: Array[int] = []
var player_fails := 0
var coins := 0
var total_wins := 0
var total_losses := 0
var best_bid := 0
var best_round := 0
var volume := 0.0
var effects_scale := 1.0
var fullscreen := false


func _ready() -> void:
	load_data()
	apply_settings()


func load_data() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	player_best = config.get_value("progress", "player_best", player_best)
	bunny_best = config.get_value("progress", "bunny_best", bunny_best)
	player_history.assign(config.get_value("progress", "player_history", []))
	bunny_history.assign(config.get_value("progress", "bunny_history", []))
	player_fails = config.get_value("progress", "player_fails", 0)
	coins = config.get_value("progress", "coins", 0)
	total_wins = config.get_value("progress", "total_wins", 0)
	total_losses = config.get_value("progress", "total_losses", 0)
	best_bid = config.get_value("progress", "best_bid", 0)
	best_round = config.get_value("progress", "best_round", 0)
	volume = config.get_value("settings", "volume", 0.0)
	effects_scale = config.get_value("settings", "effects_scale", 1.0)
	fullscreen = config.get_value("settings", "fullscreen", false)


func save_data() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "player_best", player_best)
	config.set_value("progress", "bunny_best", bunny_best)
	config.set_value("progress", "player_history", player_history)
	config.set_value("progress", "bunny_history", bunny_history)
	config.set_value("progress", "player_fails", player_fails)
	config.set_value("progress", "coins", coins)
	config.set_value("progress", "total_wins", total_wins)
	config.set_value("progress", "total_losses", total_losses)
	config.set_value("progress", "best_bid", best_bid)
	config.set_value("progress", "best_round", best_round)
	config.set_value("settings", "volume", volume)
	config.set_value("settings", "effects_scale", effects_scale)
	config.set_value("settings", "fullscreen", fullscreen)
	config.save(PATH)


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(volume, 0.001, 1.0)))
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen \
			else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)


func record_round(earned: int, owner: String) -> void:
	if owner == "player":
		player_history.append(earned)
		while player_history.size() > HISTORY_LIMIT:
			player_history.remove_at(0)
		player_best = maxf(player_best, float(earned))
	elif owner == "bunny":
		bunny_history.append(earned)
		while bunny_history.size() > HISTORY_LIMIT:
			bunny_history.remove_at(0)
		bunny_best = maxf(bunny_best, float(earned))
	best_round = maxi(best_round, earned)
	save_data()


func record_result(bettor_success: bool, bettor: String, target: int) -> void:
	if bettor_success:
		best_bid = maxi(best_bid, target)
	if bettor == "player" and not bettor_success:
		player_fails += 1
	save_data()


func record_battle(player_won: bool) -> void:
	if player_won:
		total_wins += 1
	else:
		total_losses += 1
	save_data()


func add_coins(amount: int) -> void:
	coins += amount
	save_data()


func player_skill() -> float:
	var average := 0.0
	if not player_history.is_empty():
		var sum := 0
		for value in player_history:
			sum += value
		average = float(sum) / float(player_history.size())
	return maxf(player_best, average * 1.1)


func bunny_skill() -> float:
	var average := 0.0
	if not bunny_history.is_empty():
		var sum := 0
		for value in bunny_history:
			sum += value
		average = float(sum) / float(bunny_history.size())
	return maxf(bunny_best, average * 1.1)
