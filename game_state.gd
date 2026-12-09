extends Node

var level := 1
var hearts := 3
var milk := 50
var coins := 0
var checkpoint := 1
var checkpoint_position := 110.0
var paused := false

func reset_game() -> void:
	level = 1
	hearts = 3
	milk = 50
	coins = 0
	checkpoint = 1
	checkpoint_position = 110.0
	paused = false

func refill() -> bool:
	if coins < 2:
		return false
	coins -= 2
	milk = 50
	return true
