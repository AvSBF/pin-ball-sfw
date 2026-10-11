extends Node

var active := false
var wins_player := 0
var wins_bunny := 0
var target := 0
var bettor := ""
var round_done := false
var round_earned := 0
var speech_shown := false


func reset() -> void:
	active = true
	wins_player = 0
	wins_bunny = 0
	target = 0
	bettor = ""
	round_done = false
	round_earned = 0
	speech_shown = false


func finish_round(earned: int) -> void:
	round_earned = earned
	round_done = true
