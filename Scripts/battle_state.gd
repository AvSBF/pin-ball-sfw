extends Node

const MIN_LIVES := 4
const MAX_LIVES := 8

var active := false
var lives_max := MIN_LIVES
var lives_player := MIN_LIVES
var lives_bunny := MIN_LIVES
var target := 0
var bettor := ""
var round_owner := ""
var round_done := false
var round_earned := 0
var speech_shown := false
var bunny_style := "normal"


func reset() -> void:
	active = true
	lives_max = randi_range(MIN_LIVES, MAX_LIVES)
	lives_player = lives_max
	lives_bunny = lives_max
	target = 0
	bettor = ""
	round_owner = ""
	round_done = false
	round_earned = 0
	speech_shown = false
	bunny_style = ["cautious", "normal", "bold"].pick_random()


func finish_round(earned: int, owner: String) -> void:
	round_earned = earned
	round_done = true
	Save.record_round(earned, owner)
