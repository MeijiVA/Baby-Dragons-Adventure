extends Control

@onready var title: Label = $Panel/Title
@onready var summary: Label = $Panel/Summary
@onready var continue_button: Button = $Panel/Continue
@onready var credits_button: Button = $Panel/Credits


func _ready() -> void:
	continue_button.pressed.connect(_continue)
	credits_button.pressed.connect(_show_credits)
	$Panel/Menu.pressed.connect(_return_to_menu)
	var completed_level := int(GameState.last_level_results.get("level", GameState.last_completed_level))
	var level_data := LevelCatalog.get_level(completed_level)
	title.text = "Adventure Results" if level_data == null else "%s Results" % level_data.level_name
	summary.text = (
		"Time: %s\nCoins collected: %d\nDeaths: %d\n\nCampaign time: %s\nTotal deaths: %d"
		% [
			_format_time(float(GameState.last_level_results.get("time_seconds", 0.0))),
			int(GameState.last_level_results.get("coins", 0)),
			int(GameState.last_level_results.get("deaths", 0)),
			_format_time(GameState.campaign_time_seconds),
			GameState.deaths
		]
	)
	credits_button.visible = GameState.story_completed and completed_level == 4
	if GameState.pending_next_level > 0:
		var next_level := LevelCatalog.get_level(GameState.pending_next_level)
		continue_button.text = (
			"Continue"
			if next_level == null
			else "Continue to %s" % next_level.level_name
		)
	elif GameState.story_completed:
		continue_button.text = "Explore Bonus Levels"
	else:
		continue_button.text = "Level Select"


func _continue() -> void:
	if GameState.pending_next_level > 0:
		GameState.level = GameState.pending_next_level
		GameState.checkpoint = GameState.level
		GameState.checkpoint_position = 110.0
		GameState.hearts = GameState.max_hearts
		GameState.begin_level_stats(GameState.level, true)
		GameState.save_progress()
		get_tree().change_scene_to_file("res://gameplay.tscn")
		return
	_return_to_menu()


func _show_credits() -> void:
	get_tree().change_scene_to_file("res://credits.tscn")


func _return_to_menu() -> void:
	GameState.paused = false
	get_tree().change_scene_to_file("res://menu.tscn")


func _format_time(seconds: float) -> String:
	var whole_seconds := maxi(0, floori(seconds))
	return "%02d:%02d" % [floori(float(whole_seconds) / 60.0), whole_seconds % 60]
