extends Node

const SAVE_PATH := "user://save_data.cfg"
var high_score: int = 0

func _ready() -> void:
	load_high_score()

func load_high_score() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		high_score = config.get_value("score", "high_score", 0)

func update_high_score(new_score: int) -> bool:
	if new_score > high_score:
		high_score = new_score
		var config := ConfigFile.new()
		config.set_value("score", "high_score", high_score)
		config.save(SAVE_PATH)
		return true
	return false
