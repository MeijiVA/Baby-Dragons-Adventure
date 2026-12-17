extends Control

const FLAT := preload("res://flat_visuals.gd")
const MOMMY_CALM := FLAT.NPC
const MOMMY_HAPPY := Color(0.52, 0.94, 0.55, 1.0)
const BABY_CALM := FLAT.PLAYER
const BABY_BLINK := Color(0.86, 0.97, 1.0, 1.0)

@onready var title: Label = $Panel/Title
@onready var summary: Label = $Panel/Summary
@onready var continue_button: Button = $Panel/Continue
@onready var credits_button: Button = $Panel/Credits
@onready var reunion: HBoxContainer = $Panel/Reunion
@onready var mommy: ColorRect = $Panel/Reunion/Mommy
@onready var baby: ColorRect = $Panel/Reunion/Baby
@onready var daddy: ColorRect = $Panel/Reunion/Daddy
@onready var reunion_caption: Label = $Panel/ReunionCaption
var _reunion_clock := 0.0


func _ready() -> void:
	UiTheme.apply_pixel_ui(self)
	UiTheme.style_panel($Panel as Control)
	UiTheme.style_heading(title, 34)
	UiTheme.style_heading(reunion_caption, 22)
	AudioManager.play_menu_music()
	continue_button.pressed.connect(_continue)
	credits_button.pressed.connect(_show_credits)
	$Panel/Menu.pressed.connect(_return_to_menu)
	mommy.color = MOMMY_CALM
	baby.color = BABY_CALM
	var completed_level := int(GameState.last_level_results.get("level", GameState.last_completed_level))
	var level_data := LevelCatalog.get_level(completed_level)
	var best_result: Dictionary = GameState.best_level_results.get(str(completed_level), {})
	title.text = "Adventure Results" if level_data == null else "%s Results" % level_data.level_name
	var summary_template := (
		"Time: %s    Coins: %d/%d    Scales: %d/%d\n"
		+ "Deaths: %d    Rank: %s (best: %s)\n"
		+ "Personal best: %s    Most coins: %d\n\n"
		+ "Campaign time: %s    Total deaths: %d"
	)
	summary.text = summary_template % [
		_format_time(float(GameState.last_level_results.get("time_seconds", 0.0))),
		int(GameState.last_level_results.get("coins", 0)),
		int(GameState.last_level_results.get("coin_total", 0)),
		int(GameState.last_level_results.get("secrets", 0)),
		int(GameState.last_level_results.get("secret_total", 0)),
		int(GameState.last_level_results.get("deaths", 0)),
		str(GameState.last_level_results.get("rank", "Bronze")),
		str(GameState.last_level_results.get("best_rank", "Bronze")),
		_format_time(
			float(
				best_result.get(
					"time_seconds",
					GameState.last_level_results.get("time_seconds", 0.0)
				)
			)
		),
		int(best_result.get("coins", GameState.last_level_results.get("coins", 0))),
		_format_time(GameState.campaign_time_seconds),
		GameState.deaths
	]
	reunion.visible = completed_level == 4 and GameState.story_completed
	reunion_caption.visible = reunion.visible
	if reunion.visible:
		for member in reunion.get_children():
			member.modulate.a = 0.0
		reunion_caption.modulate.a = 0.0
		var reunion_tween := create_tween()
		for member in reunion.get_children():
			reunion_tween.tween_interval(0.2)
			reunion_tween.tween_property(member, "modulate:a", 1.0, 0.35)
		reunion_tween.tween_interval(0.2)
		reunion_tween.tween_property(reunion_caption, "modulate:a", 1.0, 0.4)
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

func _process(delta: float) -> void:
	if not reunion.visible:
		return
	_reunion_clock += delta
	# Flat stand-ins for the old reaction frames: gentle colour pulses.
	mommy.color = MOMMY_CALM if int(_reunion_clock / 1.2) % 2 == 0 else MOMMY_HAPPY
	baby.color = BABY_BLINK if fposmod(_reunion_clock, 3.8) >= 3.66 else BABY_CALM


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
