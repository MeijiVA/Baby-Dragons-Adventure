extends Control

const MOMMY_DRAGON_SHEET: Texture2D = preload(
	"res://assets/characters/mommy_dragon_animation_strip.svg"
)
const BABY_DRAGON_SHEET: Texture2D = preload(
	"res://assets/characters/baby_dragon_all_animations.png"
)
const DADDY_DRAGON_RESCUED: Texture2D = preload(
	"res://assets/characters/Daddy_Dragon_Rescued_SpriteStrip.png"
)

@onready var title: Label = $Panel/Title
@onready var summary: Label = $Panel/Summary
@onready var continue_button: Button = $Panel/Continue
@onready var credits_button: Button = $Panel/Credits
@onready var reunion: HBoxContainer = $Panel/Reunion
@onready var mommy: TextureRect = $Panel/Reunion/Mommy
@onready var baby: TextureRect = $Panel/Reunion/Baby
@onready var daddy: TextureRect = $Panel/Reunion/Daddy
@onready var reunion_caption: Label = $Panel/ReunionCaption
var _reunion_clock := 0.0
var _mommy_frames: Array[Texture2D] = []
var _baby_frames: Array[Texture2D] = []


func _ready() -> void:
	AudioManager.play_menu_music()
	continue_button.pressed.connect(_continue)
	credits_button.pressed.connect(_show_credits)
	$Panel/Menu.pressed.connect(_return_to_menu)
	for frame_index in range(4):
		_mommy_frames.append(
			_make_atlas_frame(
				MOMMY_DRAGON_SHEET,
				Rect2(float(frame_index) * 256.0, 0.0, 256.0, 320.0)
			)
		)
	for frame_index in range(2):
		_baby_frames.append(
			_make_atlas_frame(
				BABY_DRAGON_SHEET,
				Rect2(float(frame_index) * 256.0, 0.0, 256.0, 224.0)
			)
		)
	mommy.texture = _mommy_frames[3]
	baby.texture = _baby_frames[0]
	daddy.texture = _make_atlas_frame(DADDY_DRAGON_RESCUED, Rect2(0.0, 0.0, 163.0, 221.0))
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
	var mommy_frame := 3 if int(_reunion_clock / 1.2) % 2 == 0 else 1
	mommy.texture = _mommy_frames[mommy_frame]
	var baby_frame := 1 if fposmod(_reunion_clock, 3.8) >= 3.66 else 0
	baby.texture = _baby_frames[baby_frame]


func _make_atlas_frame(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = texture
	frame.region = region
	frame.filter_clip = true
	return frame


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
