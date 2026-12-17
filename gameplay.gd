extends Node2D

const ENEMY := preload("res://enemy.tscn")
const TUTORIAL_DIRECTOR := preload("res://tutorial_director.gd")
const TUTORIAL_LEVEL := preload("res://levels/tutorial.tres")
const CAGE_ART := preload("res://assets/characters/Four-Frame Chibi Cage Expressions.png")
const DADDY_IDLE := preload("res://assets/sprites/characters/daddy_dragon_idle.png")
const DADDY_WALK := preload("res://assets/sprites/characters/daddy_dragon_walk.png")
const DADDY_RUN := preload("res://assets/sprites/characters/daddy_dragon_run.png")
const DADDY_RESCUED := preload("res://assets/sprites/characters/daddy_dragon_rescued.png")
const STORY_NPCS := preload("res://assets/characters/story_npcs.png")
const COIN_SPIN_ATLAS := preload("res://assets/sprites/pickups/dragon_coin_spin.png")
const COIN_SPIN_FRAME_COUNT := 12
const COIN_SPIN_FRAME_TIME := 0.08
const SHOP_STALL_BACK_PATH := "res://assets/characters/ate_mj_shop_back.png"
const SHOP_STALL_FRONT_PATH := "res://assets/characters/ate_mj_shop_front.png"
const FLAT := preload("res://flat_visuals.gd")
const DIALOGUE_RESOURCE := preload("res://dialogue_resource.gd")
# Flat shapes keep the size the artwork used to occupy (its visual bounds).
const NPC_PORTRAIT_CELL := 724.0
const NPC_VISUAL_HEIGHT := 143.0
const NPC_GROUND_NUDGE := 3.0
const NPC_PORTRAIT_SCALE := NPC_VISUAL_HEIGHT / NPC_PORTRAIT_CELL
const MJ_IDLE_FRAME_SIZE := Vector2(528.0, 746.0)
const MJ_IDLE_CYCLE_DURATION := 3.1
const NATNAT_IDLE_FRAME_SIZE := Vector2(519.0, 758.0)
const NATNAT_RUN_FRAME_SIZE := Vector2(520.0, 756.0)
const NATNAT_INTRO_FLAG := &"natnat_intro_cutscene_seen"
const NATNAT_INTRO_TALK_FRAME_TIME := 0.45
const NATNAT_INTRO_REVEAL_DURATION := 2.0
const NATNAT_INTRO_FADE_DURATION := 0.55
const NATNAT_IDLE_ONCE_FRAME_TIME := 0.24
const NATNAT_RUN_FRAME_TIME := 0.12
const CAGE_FRAME_SIZE := Vector2(543.0, 724.0)
const CAGE_SCALE := 0.46
const SHOP_STALL_SCALE := 0.56
const SHOP_STALL_ART_BOTTOM := 658.0
## Pixel chibi Daddy Dragon atlas (pixelated from the supplied ChatGPT
## atlases, 52x72 native cells at 6 px blocks): row 0 standing (2 frames),
## row 1 walking (4 frames), row 2 celebrating (4 frames).
const DADDY_SHEET_PATH := "res://assets/sprites/characters/daddy_dragon_pixelated.png"
const DADDY_CAGE_PATH := "res://assets/sprites/characters/daddy_dragon_cage_pixelated.png"
const DADDY_CELL_SIZE := Vector2(312.0, 432.0)
const DADDY_SPRITE_SCALE := 0.40
const DADDY_ROW_STAND := 0
const DADDY_ROW_WALK := 1
const DADDY_ROW_CELEBRATE := 2
const DADDY_FOLLOW_OFFSET := Vector2(-200.0, -75.0)
## Prison cage atlas: 6 expression frames (60x124 native cells at 6 px blocks).
const DADDY_CAGE_FRAME_SIZE := Vector2(360.0, 744.0)
const DADDY_CAGE_FRAMES := 6
const DADDY_CAGE_FRAME_TIME := 1.6
## Fallback flat body size, used only when the sprite sheet cannot be loaded.
const DADDY_FRAME_SIZE := Vector2(131.0, 251.0)
const DADDY_SCALE := 1.1
const DADDY_CELEBRATE_TIME := 0.8
## Kuya Dion's pixelated sheet: row 0 holds 4 idle frames, row 1 holds 6 run
## frames (built from the uploaded Chibi Hero Idle and Run sheet).
const DION_SHEET_PATH := "res://assets/characters/kuya_dion_pixelated.png"
const DION_FRAME_SIZE := Vector2(304.0, 424.0)
const DION_IDLE_FRAME_COUNT := 4
const DION_RUN_FRAME_COUNT := 6
const DION_IDLE_FRAME_TIME := 0.45
const DION_RUN_FRAME_TIME := 0.09
const DION_ART_HEIGHT := 396.0
const DION_START_OFFSET_X := 230.0
const DION_RUN_AHEAD_SPEED := 430.0
const DION_RUN_AHEAD_DURATION := 1.5
## Dragon Lady's cutscene silhouette (black body, glowing purple gem).
const DRAGON_LADY_SILHOUETTE := preload("res://dragon_lady_silhouette.gd")
const BOSS_AREA_PROMPT := "Boss area! Dragon Lady is waiting ahead!"
const DRAGON_LADY_SWOOP_DURATION := 1.7
const DRAGON_LADY_RETREAT_DURATION := 1.6
# The rescue panel owns the end of Daddy's Rescue. It opens near the cage, hides
# under the story card that the rescue itself queues, then shows the reunion
# line once that card is gone.
const RESCUE_TRIGGER_DISTANCE := 320.0
const RESCUE_REUNION_MESSAGE := "Happy Family Reunion!"
const COMBAT_UPGRADE_RESOURCES: Array[Resource] = [
	preload("res://combat_upgrades/charged_melee.tres"),
	preload("res://combat_upgrades/multi_shot.tres"),
	preload("res://combat_upgrades/dash_boost.tres")
]
const BACKGROUND_Y := 333.0
const PLAYER_ATTACK_EFFECT_Z_INDEX := 25
const CAMERA_LOOK_AHEAD_DISTANCE := 92.0
const CAMERA_LOOK_AHEAD_RESPONSE := 420.0
const DIALOGUE_BASE_CHARS_PER_SECOND := 42.0
const DIALOGUE_BASE_FONT_SIZE := 20
# Shop, pickup and bonus notices run one shared countdown in the bottom strip.
const PURCHASE_NOTICE_DURATION := 3.0
# Achievement popups slide in bottom right, hold, then fade. They never pause
# the game and need no button press.
const TOAST_SLIDE_TIME := 0.30
const TOAST_HOLD_TIME := 4.0
const TOAST_FADE_TIME := 0.45
const TOAST_EDGE_MARGIN := 24.0
const TOAST_SIDE_WIDTH := 332.0
const TOAST_HEIGHT := 140.0
const TOAST_NOTICE_CLEARANCE := 136.0
const TOAST_TOUCH_BUTTON := 96.0
# Shops and checkpoints are safe zones: nothing dangerous spawns inside them and
# enemies neither chase into them nor step inside.
const GEAR_SCREEN := preload("res://gear_screen.gd")
const SHOP_SAFE_HALF := 420.0
const CHECKPOINT_SAFE_HALF := 360.0
const SAFE_ZONE_ENEMY_MARGIN := 40.0
# Spider health climbs 25% per level past the first, applied together with the
# difficulty multiplier in one roundi so level 1 stays exactly as it was and no
# value is rounded twice. Bosses and debug/test spawns are never scaled.
const HEALTH_PER_LEVEL := 0.25
# Dragon Lady: the cutscene fires at the arena gate, teleports Baby Dragon in,
# raises the walls, then hands control back for the fight.
const BOSS_ARENA_IDLE := 0
const BOSS_ARENA_CUTSCENE := 1
const BOSS_ARENA_FIGHT := 2
const BOSS_CUTSCENE_TRIGGER_DISTANCE := 780.0
const BOSS_ARENA_ENTRY_OFFSET := -380.0
const BOSS_ARENA_WALL_MARGIN := 140.0
const BOSS_ARENA_HALF_WIDTH_MIN := 700.0
## The rescue only opens this long after she is gone, so a hit that lands on
## her last frame cannot also end the level.
const RESCUE_UNLOCK_DELAY := 1.2
const RESCUE_LOCKED_HINT := "Defeat her first, then rescue Daddy Dragon."
const INTERACT_BUBBLE_RANGE := 260.0
const LIFE_LOSS_FADE_TO_BLACK_DURATION := 1.0
const CHECKPOINT_FADE_IN_DURATION := 0.35
const GAME_OVER_RETRY_FADE_DURATION := 0.25
@export var blockout_test_mode := false
@onready var player: CharacterBody2D = $Player
@onready var player_camera: Camera2D = $Player/Camera2D
@onready var death_transition: Node = get_node("/root/DeathTransition")
@onready var actors: Node2D = $Actors
@onready var hud: Label = $HUD/Info/Stats
@onready var notice: Label = $HUD/Notice
@onready var toast: Panel = $HUD/Toast
@onready var toast_title: Label = $HUD/Toast/Title
@onready var toast_text: Label = $HUD/Toast/Text
@onready var touch_controls: CanvasLayer = $TouchControls
@onready var boss_bar: ProgressBar = $HUD/BossHealth
## Both come from their own scripts, so they stay untyped for their methods.
@onready var ability_icons = $HUD/AbilityIcons
@onready var pause_settings = $HUD/SettingsPanel
@onready var shop_panel: Panel = $HUD/ShopPanel
@onready var shop_balance: Label = $HUD/ShopPanel/Balance
@onready var shop_upgrade_title: Label = $HUD/ShopPanel/UpgradeTitle
@onready var shop_buy: Button = $HUD/ShopPanel/Buy
@onready var shop_heart_container: Button = $HUD/ShopPanel/BuyHeartContainer
@onready var shop_boots: Button = $HUD/ShopPanel/BuyBoots
@onready var shop_wing_boost: Button = $HUD/ShopPanel/BuyWingBoost
@onready var shop_wall_grips: Button = $HUD/ShopPanel/BuyWallGrips
@onready var shop_charged_melee: Button = $HUD/ShopPanel/BuyChargedMelee
@onready var shop_multi_shot: Button = $HUD/ShopPanel/BuyMultiShot
@onready var shop_dash_boost: Button = $HUD/ShopPanel/BuyDashBoost
@onready var objective: Label = $HUD/Info/Objective
@onready var tutorial_panel: Panel = $HUD/TutorialPanel
@onready var tutorial_text: Label = $HUD/TutorialPanel/Text
@onready var tutorial_close: Button = $HUD/TutorialPanel/Close
@onready var story_card: Panel = $HUD/StoryCard
@onready var story_card_title: Label = $HUD/StoryCard/Title
@onready var story_card_text: Label = $HUD/StoryCard/Text
@onready var story_card_close: Button = $HUD/StoryCard/Close
@onready var story_card_skip: Button = $HUD/StoryCard/Skip
@onready var interact_bubble: Panel = $HUD/InteractBubble
@onready var interact_bubble_text: Label = $HUD/InteractBubble/Text
@onready var rescue_panel: Panel = $HUD/Rescue
@onready var rescue_message: Label = $HUD/Rescue/Message
@onready var rescue_finish: Button = $HUD/Rescue/Finish
@onready var debug_controller: Node = $DebugController
@onready var level_builder: Node = $LevelBuilder
var tutorial_mode := false
var tutorial_director: Node
var required := 0
var cleared := 0
var level_length := 0.0
var checkpoint_x := 0.0
var hazard_count := 0
var shop_position := Vector2(-10000, -10000)
var daddy_rescued := false
var daddy_actor: Node2D
var daddy_pose := ""
var daddy_pose_clock := 0.0
var daddy_celebrate_time := 0.0
var daddy_cage_sprite: Sprite2D
var daddy_cage_clock := 0.0
var daddy_facing := 1.0
var story_npc_actors: Dictionary = {}
var _npc_bottom_row_cache: Dictionary = {}
var mj_idle_clock := 0.0
var coin_animation_clock := 0.0
var coin_animation_frame := 0
var natnat_idle_texture: Texture2D
var natnat_runner_texture: Texture2D
var natnat_home_position := Vector2.ZERO
var natnat_intro_position := Vector2.ZERO
var natnat_animation_state := "idle"
var dion_idle_texture: Texture2D
var dion_animation_state := "idle"
var dion_animation_clock := 0.0
var dion_home_position := Vector2.ZERO
var dion_start_position := Vector2.ZERO
var natnat_animation_clock := 0.0
var escaping_npc: Node2D
var escaping_npc_name := ""
var escaping_npc_clock := 0.0
var escaping_npc_base_y := 0.0
var boss_defeat_transition_started := false
var challenge_guardians_hint_shown := false
var boss_arena_state := BOSS_ARENA_IDLE
var boss_arena_half_width := BOSS_ARENA_HALF_WIDTH_MIN
var bridge_encounter_active := false
var bridge_encounter_rect := Rect2()
var _bridge_camera_limits := Vector4i.ZERO
var _bridge_camera_limit_smoothed := false
# Seconds since her defeat finished, gating the rescue.
var boss_defeat_clock := 0.0
var boss_arena_trigger_x := 0.0
var boss_actor: Node2D
var safe_zone_centers: Array[Vector2] = []
var _game_over_active := false
var _level_completion_started := false
var _last_input_device := "keyboard"
var level_data: LevelData
var optional_objective_progress: Dictionary = {}
var _dialogue_queue: Array[DialogueResource] = []
var _active_dialogue: DialogueResource
var _dialogue_reveal_progress := 0.0
var _toast_tween: Tween
var _hit_stop_active := false
var _camera_shake_time := 0.0
var _camera_shake_duration := 0.12
var _camera_shake_strength := 0.0
var _debug_camera_zoom_index := 0
var _notice_left := 0.0
var _notice_owner := ""
var _area_backdrop: Sprite2D
var _area_backdrop_layer: CanvasLayer

func _ready() -> void:
	GameState.paused = false
	tutorial_mode = GameState.tutorial_requested
	GameState.tutorial_requested = false
	$HUD/PausePanel/Resume.pressed.connect(_on_resume_pressed)
	$HUD/PausePanel/Settings.pressed.connect(_on_pause_settings_pressed)
	$HUD/PausePanel/Menu.pressed.connect(_on_menu_pressed)
	pause_settings.closed.connect(_on_pause_settings_closed)
	$HUD/GameOver/Retry.pressed.connect(_on_retry_pressed)
	$HUD/GameOver/Menu.pressed.connect(_on_menu_pressed)
	rescue_finish.pressed.connect(_on_finish_pressed)
	$HUD/ShopPanel/Buy.pressed.connect(_purchase_shop_refill)
	shop_heart_container.pressed.connect(_purchase_heart_container)
	shop_boots.pressed.connect(_purchase_boots)
	shop_wing_boost.pressed.connect(_purchase_wing_boost)
	shop_wall_grips.pressed.connect(_purchase_wall_grips)
	shop_charged_melee.pressed.connect(
		_purchase_combat_upgrade.bind(COMBAT_UPGRADE_RESOURCES[0] as CombatUpgrade)
	)
	shop_multi_shot.pressed.connect(
		_purchase_combat_upgrade.bind(COMBAT_UPGRADE_RESOURCES[1] as CombatUpgrade)
	)
	shop_dash_boost.pressed.connect(
		_purchase_combat_upgrade.bind(COMBAT_UPGRADE_RESOURCES[2] as CombatUpgrade)
	)
	$HUD/ShopPanel/Close.pressed.connect(_close_shop)
	tutorial_close.pressed.connect(_close_tutorial)
	story_card_close.pressed.connect(_close_story_card)
	story_card_skip.pressed.connect(_skip_boss_cutscene)
	story_card_skip.visible = false
	interact_bubble.visible = false
	# One gold-and-forest pixel theme for every in-game dialog and HUD panel, so
	# the story card, shop, tutorial, pause, game over, rescue and toast match.
	UiTheme.apply_pixel_ui(story_card)
	_apply_hud_theme()
	if DisplayServer.is_touchscreen_available():
		_last_input_device = "touch"
	player.add_to_group("player")
	ability_icons.setup(player)
	player.changed.connect(update_hud)
	player.defeated.connect(game_over)
	# Keep the scene's original floor enabled as a safety net. If a level resource
	# or generated terrain texture fails to load, the player can still move and
	# cannot fall through the world while setup reports the error.
	$Floor/GroundVisual.visible = false
	if tutorial_mode:
		# Built before setup_level so it snapshots the real save state first and
		# switches GameState into the disposable tutorial sandbox.
		tutorial_director = TUTORIAL_DIRECTOR.new()
		tutorial_director.name = "TutorialDirector"
		tutorial_director.capture_and_enter_sandbox()
		add_child(tutorial_director)
		level_data = TUTORIAL_LEVEL
	else:
		level_data = _find_level_data(GameState.level)
	if level_data == null:
		push_error("No LevelData resource found for level order %d." % GameState.level)
		return
	_setup_area_backdrop()
	# Block-out rendering is a debug view; normal play shows the sprite art.
	if blockout_test_mode:
		_configure_blockout_test_mode()
	level_builder.setup(self, level_data)
	level_builder.spawn_tree_scenery(route_surface_y)
	level_builder.blockout_test_mode = blockout_test_mode
	debug_controller.setup(self)
	setup_level()
	if tutorial_mode:
		tutorial_director.start(self)
		AudioManager.play_music(level_data.music_track)
		update_hud()
		return
	if not GameState.tutorial_seen:
		tutorial_panel.visible = true
		GameState.paused = true
	else:
		_show_level_intro()
	AudioManager.play_music(level_data.music_track)
	if GameState.checkpoint == GameState.level and GameState.checkpoint_position > 110:
		player.global_position.x = GameState.checkpoint_position
	update_hud()
	if GameState.lives <= 0:
		player.disable_for_game_over()
		_show_game_over()

## Hands every HUD control the shared UiTheme and styles the dialog titles and
## world-space HUD text, so all game dialogs share one palette.
func _apply_hud_theme() -> void:
	for hud_child in $HUD.get_children():
		if hud_child is Control:
			UiTheme.apply_pixel_ui(hud_child as Control)
	var heading_sizes := {
		"Info/Title": 28,
		"Toast/Title": 20,
		"StoryCard/Title": 28,
		"ShopPanel/ShopTitle": 28,
		"ShopPanel/UpgradeTitle": 18,
		"PausePanel/PauseTitle": 28,
		"GameOver/GameOverTitle": 30,
	}
	for path in heading_sizes:
		var heading := $HUD.get_node_or_null(path) as Label
		UiTheme.style_heading(heading, int(heading_sizes[path]))
		UiTheme.outline_label(heading)
	for path in ["Info/Stats", "Info/Objective", "Notice", "Toast/Text", "Rescue/Message"]:
		var body := $HUD.get_node_or_null(path) as Label
		UiTheme.outline_label(body)

func setup_level() -> void:
	if not tutorial_mode:
		GameState.level = level_data.level_order
		GameState.begin_level_stats(level_data.level_order)
	GameState.hearts = GameState.max_hearts
	_level_completion_started = false
	_rebuild_safe_zones()
	optional_objective_progress.clear()
	for optional in level_data.optional_objectives:
		var optional_id := str(optional.get("id", ""))
		if not optional_id.is_empty():
			var progress := GameState.get_objective_progress(StringName(optional_id))
			if (
				str(optional.get("type", "")) == "collect_secret"
				and bool(GameState.secret_collectibles.get(str(optional.get("secret_id", "")), false))
			):
				progress = int(optional.get("target", 1))
				GameState.set_objective_progress(StringName(optional_id), progress)
				GameState.complete_quest(StringName("optional_" + optional_id))
			optional_objective_progress[optional_id] = progress
	$HUD/Info/Title.text = level_data.level_name
	objective.text = level_data.objective
	required = level_data.required
	level_length = level_data.route_length
	checkpoint_x = level_data.checkpoint_x
	boss_bar.visible = level_data.has_boss
	if level_data.has_boss:
		var boss_hp := maxi(
			1,
			roundi(float(level_data.boss_hp) * GameSettings.enemy_health_multiplier())
		)
		boss_bar.max_value = boss_hp
		boss_bar.value = boss_hp
	for enemy_index in range(level_data.enemy_spawns.size()):
		var spawn: Dictionary = level_data.enemy_spawns[enemy_index]
		var enemy_id := StringName(
			"level_%d_enemy_%d" % [level_data.level_order, enemy_index]
		)
		if GameState.has_defeated_enemy(enemy_id):
			cleared += 1
			continue
		var spawn_x := float(spawn.get("x", 0.0))
		var spawn_hp := int(spawn.get("hp", 0))
		spawn_enemy(
			Vector2(spawn_x, route_surface_y(spawn_x) - 48.0),
			spawn_hp,
			false,
			int(spawn.get("variant", 1)),
			true,
			false,
			enemy_id
		)
	for index in range(level_data.coin_count):
		var progress := (
			float(index) / float(level_data.coin_count - 1)
			if level_data.coin_count > 1
			else 0.0
		)
		var coin_x := lerpf(level_data.coin_start_x, level_data.coin_end_x, progress)
		var coin_y := level_data.coin_y_base - float(index % 3) * level_data.coin_y_variation
		if level_data.coin_use_surface:
			coin_y = route_surface_y(coin_x) + level_data.coin_surface_offset
			coin_y -= float(index % 3) * level_data.coin_y_variation
		spawn_coin(
			Vector2(coin_x, coin_y),
			StringName("level_%d_route_coin_%d" % [level_data.level_order, index])
		)
	if level_data.has_shop:
		shop_position = Vector2(
			level_data.shop_x,
			route_surface_y(level_data.shop_x) - 32.0
		)
		spawn_shop(shop_position)
	if not level_data.npc_name.is_empty():
		spawn_story_npc(
			level_data.npc_name,
			Vector2(
				level_data.npc_x,
				_npc_floor_anchor_y(level_data.npc_name, route_surface_y(level_data.npc_x))
			),
			level_data.npc_cell
		)
	if level_data.has_boss:
		boss_arena_half_width = _compute_boss_arena_half_width()
		boss_arena_trigger_x = level_data.boss_x - BOSS_CUTSCENE_TRIGGER_DISTANCE
		boss_actor = spawn_enemy(
			Vector2(
				level_data.boss_x,
				route_surface_y(level_data.boss_x) - 48.0
			),
			level_data.boss_hp,
			true
		) as Node2D
		if is_instance_valid(boss_actor):
			# She waits for the cutscene to end before attacking.
			boss_actor.set("boss_fight_active", false)
			boss_actor.set("boss_arena_half_width", boss_arena_half_width)
		level_builder.build_boss_arena(
			level_data.boss_x,
			route_surface_y(level_data.boss_x),
			level_data.boss_arena_platforms,
			boss_arena_half_width
		)
		boss_arena_state = BOSS_ARENA_IDLE
	if level_data.has_daddy:
		_refresh_rescue_panel()
		spawn_daddy_prison()
	# Runs after every spawn, so a failure here can never stop the level being built.
	_apply_starting_milk()
	for marker in level_data.markers:
		add_level_marker(float(marker.get("x", 0.0)), str(marker.get("text", "")))
	build_platform_route()
	_spawn_hidden_coin_cache()
	spawn_route_hazards()
	$Goal.position = Vector2(level_length, route_surface_y(level_length))
	_add_goal_pole()
	hud.text = ""
	$HUD/Notice.text = ""
	$OriginalForest.visible = false


func _configure_blockout_test_mode() -> void:
	if is_instance_valid(_area_backdrop):
		_area_backdrop.visible = false
	$Backdrop.visible = true
	$Backdrop.color = FLAT.BACKGROUND
	$Backdrop.position = Vector2(-1000.0, -1000.0)
	$Backdrop.size = Vector2(level_data.route_length + 2000.0, 3000.0)
	_add_flat_background_band()
	$OriginalForest.visible = false
	$Background.visible = false
	$Forest.visible = false
	$Scenery.visible = false
	player.set_blockout_test_mode(true)


func _setup_area_backdrop() -> void:
	$Backdrop.visible = false
	var backdrop_path := level_data.area_backdrop_path
	if backdrop_path.is_empty() and not level_data.background_paths.is_empty():
		backdrop_path = level_data.background_paths[0]
	var backdrop_texture := load(backdrop_path) as Texture2D
	if backdrop_texture == null:
		push_warning("Could not load area backdrop: %s" % backdrop_path)
		return
	_area_backdrop = Sprite2D.new()
	_area_backdrop.name = "AreaBackdrop"
	_area_backdrop.texture = backdrop_texture
	_area_backdrop.z_index = -20
	_area_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Its own CanvasLayer: screen space, so no camera transform (pan, jump or
	# zoom) can ever drag the backdrop around.
	_area_backdrop_layer = CanvasLayer.new()
	_area_backdrop_layer.layer = -10
	add_child(_area_backdrop_layer)
	_area_backdrop_layer.add_child(_area_backdrop)
	_update_area_backdrop()


func _update_area_backdrop() -> void:
	if not is_instance_valid(_area_backdrop) or not is_instance_valid(player_camera):
		return
	var viewport_size := get_viewport_rect().size
	var texture_size := _area_backdrop.texture.get_size()
	# Centred in the viewport; a CanvasLayer ignores camera zoom, so the cover
	# scale is worked out from the plain viewport size.
	_area_backdrop.position = viewport_size * 0.5
	var cover_scale := maxf(
		viewport_size.x / maxf(texture_size.x, 1.0),
		viewport_size.y / maxf(texture_size.y, 1.0)
	)
	_area_backdrop.scale = Vector2.ONE * cover_scale


## A single flat band marks the horizon so the backdrop does not read as empty.
func _add_flat_background_band() -> void:
	var band := FLAT.rect_points(
		Vector2(level_data.route_length + 2000.0, 220.0),
		Vector2(-1000.0, BACKGROUND_Y - 110.0)
	)
	var visual := Polygon2D.new()
	visual.name = "FlatBackgroundBand"
	visual.polygon = band
	visual.color = FLAT.BACKGROUND_FAR
	visual.z_index = -19
	add_child(visual)

func build_platform_route() -> void:
	level_builder.build_platform_route()


func _spawn_hidden_coin_cache() -> void:
	for cache_index in range(level_data.coin_caches.size()):
		var cache: Dictionary = level_data.coin_caches[cache_index]
		var cache_x := float(cache.get("x", 0.0))
		var count := int(cache.get("count", 5))
		var spacing := float(cache.get("spacing", 44.0))
		var height_offset := float(cache.get("height_offset", 150.0))
		var vertical_variation := float(cache.get("vertical_variation", 12.0))
		for index in range(count):
			var cache_y := route_surface_y(cache_x) - height_offset
			cache_y -= float(index % 2) * vertical_variation
			spawn_coin(
				Vector2(cache_x + float(index) * spacing, cache_y),
				StringName(
					"level_%d_cache_%d_coin_%d"
					% [level_data.level_order, cache_index, index]
				)
			)

func route_surface_y(world_x: float) -> float:
	return level_builder.route_surface_y(world_x)

func add_platform(
	center_x: float,
	top_y: float,
	width: float,
	height: float,
	tint: Color,
	is_platform: bool = false
) -> StaticBody2D:
	return level_builder.add_platform(center_x, top_y, width, height, tint, is_platform)

func add_moving_platform(
	center_x: float,
	top_y: float,
	width: float,
	height: float,
	tint: Color,
	axis: Vector2,
	amplitude: float,
	period: float,
	phase: float
) -> AnimatableBody2D:
	return level_builder.add_moving_platform(
		center_x,
		top_y,
		width,
		height,
		tint,
		axis,
		amplitude,
		period,
		phase
	)

func add_route_obstacle(x: float, y: float) -> StaticBody2D:
	return level_builder.add_route_obstacle(x, y)

func is_obstruction_blocked(world_x: float) -> bool:
	if is_inside_safe_zone(world_x):
		return true
	for npc in story_npc_actors.values():
		if is_instance_valid(npc) and absf(world_x - npc.global_position.x) < 360.0:
			return true
	return false


## Shops and checkpoints keep a strip of flat ground with nothing dangerous in
## it. Enemies keep a further margin so they cannot attack into the zone.
func _rebuild_safe_zones() -> void:
	safe_zone_centers.clear()
	if level_data == null:
		return
	if level_data.has_shop:
		safe_zone_centers.append(Vector2(level_data.shop_x, SHOP_SAFE_HALF))
	safe_zone_centers.append(Vector2(level_data.checkpoint_x, CHECKPOINT_SAFE_HALF))
	if (
		GameState.checkpoint == level_data.level_order
		and GameState.checkpoint_position > 110.0
	):
		safe_zone_centers.append(
			Vector2(GameState.checkpoint_position, CHECKPOINT_SAFE_HALF)
		)


func set_checkpoint_after_bridge(center_x: float, half_width: float) -> bool:
	if level_data == null or GameState.checkpoint != level_data.level_order:
		return false
	var candidate_x := clampf(center_x + half_width + 120.0, 110.0, level_length - 110.0)
	var safe_position: Vector2 = level_builder.find_nearest_safe_position(
		Vector2(candidate_x, route_surface_y(candidate_x) + 2.0)
	)
	if safe_position.x <= GameState.checkpoint_position:
		return false
	GameState.checkpoint_position = safe_position.x
	_rebuild_safe_zones()
	AudioManager.play_sfx("checkpoint")
	return true


func is_inside_safe_zone(world_x: float) -> bool:
	for zone in safe_zone_centers:
		if absf(world_x - zone.x) <= zone.y:
			return true
	return false


func safe_zone_blocks_enemy(world_x: float) -> bool:
	for zone in safe_zone_centers:
		if absf(world_x - zone.x) <= zone.y + SAFE_ZONE_ENEMY_MARGIN:
			return true
	return false


func safe_zone_escape_direction(world_x: float) -> float:
	for zone in safe_zone_centers:
		if absf(world_x - zone.x) <= zone.y + SAFE_ZONE_ENEMY_MARGIN:
			return -1.0 if world_x < zone.x else 1.0
	return 0.0

func add_level_marker(_x: float, _text: String) -> void:
	return

func _add_goal_pole() -> void:
	var pole := ColorRect.new()
	pole.position = Vector2(-6.0, -260.0)
	pole.size = Vector2(12.0, 260.0)
	pole.color = Color(0.76, 0.54, 0.23, 1.0)
	$Goal.add_child(pole)
	var flag := Polygon2D.new()
	flag.polygon = PackedVector2Array([
		Vector2(6.0, -250.0),
		Vector2(116.0, -220.0),
		Vector2(6.0, -190.0)
	])
	flag.color = Color(0.94, 0.35, 0.18, 1.0)
	$Goal.add_child(flag)

func spawn_route_hazards() -> void:
	hazard_count = (
		level_data.hazards.size()
		if not level_data.hazards.is_empty()
		else level_data.hazard_positions.size()
	)
	level_builder.spawn_route_hazards()


func _find_level_data(level_order: int) -> LevelData:
	return LevelCatalog.get_level(level_order)

func spawn_hazard(x: float, y: float) -> void:
	level_builder.spawn_hazard(x, y)

func _on_hazard_body(body: Node2D, hazard: Area2D) -> void:
	if body.is_in_group("player") and body.has_method("hit_by_hazard"):
		if (
			body.has_method("try_bounce_from_spike_melee")
			and bool(body.call("try_bounce_from_spike_melee", hazard))
		):
			return
		body.hit_by_hazard(hazard.global_position, false)

func find_nearest_safe_position(origin: Vector2) -> Vector2:
	return level_builder.find_nearest_safe_position(origin)

## The one place a spider's health is decided. Level 1 keeps its old value; each
## later level multiplies base health by HEALTH_PER_LEVEL, composed with the
## difficulty multiplier inside a single roundi. Bosses (is_boss) and debug/test
## spawns (is_test_spawn) are never scaled by the level.
func scaled_enemy_health(
	base_hp: int, is_boss: bool, is_test_spawn: bool, is_summon: bool = false
) -> int:
	var level_scale := 1.0
	if not is_boss and not is_test_spawn and not is_summon and level_data != null:
		level_scale += HEALTH_PER_LEVEL * float(level_data.level_order - 1)
	return maxi(1, roundi(float(base_hp) * level_scale * GameSettings.enemy_health_multiplier()))


func spawn_enemy(
	at: Vector2,
	hp: int,
	is_boss: bool,
	spider_variant: int = 0,
	counts_for_clear: bool = true,
	is_test_spawn: bool = false,
	persistent_id: StringName = &"",
	is_summon: bool = false
) -> Node:
	var e = ENEMY.instantiate()
	e.position = at
	e.hp = scaled_enemy_health(hp, is_boss, is_test_spawn, is_summon)
	e.boss = is_boss
	e.spider_variant = spider_variant
	e.debug_test_spawn = is_test_spawn
	e.is_summon = is_summon
	e.blockout_test_mode = blockout_test_mode
	e.patrol = not is_boss
	if is_test_spawn:
		e.add_to_group("debug_spawned")
	if counts_for_clear:
		e.defeated.connect(on_enemy_defeated.bind(persistent_id))
	if is_boss:
		e.health_changed.connect(_on_boss_health)
	actors.add_child(e)
	return e

func spawn_coin(at: Vector2, coin_id: StringName) -> void:
	if GameState.has_collected_coin(coin_id):
		return
	var c := Area2D.new()
	c.position = at
	c.collision_layer = 0
	c.collision_mask = 16
	c.set_meta("coin_id", coin_id)
	c.add_to_group("coins")
	var visual := Sprite2D.new()
	visual.name = "CoinSprite"
	visual.texture = COIN_SPIN_ATLAS
	visual.hframes = COIN_SPIN_FRAME_COUNT
	visual.frame = coin_animation_frame
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.scale = Vector2(2.0, 2.0)
	c.add_child(visual)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 40
	shape.shape = circle
	c.add_child(shape)
	c.body_entered.connect(_on_coin_body.bind(c))
	actors.add_child(c)


func _update_coin_animation(delta: float) -> void:
	coin_animation_clock += delta
	var frame_advanced := false
	while coin_animation_clock >= COIN_SPIN_FRAME_TIME:
		coin_animation_clock -= COIN_SPIN_FRAME_TIME
		coin_animation_frame = (coin_animation_frame + 1) % COIN_SPIN_FRAME_COUNT
		frame_advanced = true
	if not frame_advanced:
		return
	for coin in get_tree().get_nodes_in_group("coins"):
		if not is_instance_valid(coin) or coin.is_queued_for_deletion():
			continue
		var sprite := coin.get_node_or_null("CoinSprite") as Sprite2D
		if is_instance_valid(sprite):
			sprite.frame = coin_animation_frame


func spawn_secret_collectible(at: Vector2, secret_id: StringName) -> void:
	var collectible := Area2D.new()
	collectible.name = "SecretScale_%s" % str(secret_id)
	collectible.position = at
	collectible.collision_layer = 0
	collectible.collision_mask = 16
	collectible.add_to_group("secret_collectibles")
	var outer := Polygon2D.new()
	outer.polygon = PackedVector2Array([
		Vector2(0.0, -30.0),
		Vector2(19.0, -8.0),
		Vector2(12.0, 20.0),
		Vector2(0.0, 30.0),
		Vector2(-12.0, 20.0),
		Vector2(-19.0, -8.0)
	])
	outer.color = FLAT.PICKUP_SECRET
	collectible.add_child(outer)
	var inner := Polygon2D.new()
	inner.polygon = PackedVector2Array([
		Vector2(0.0, -17.0),
		Vector2(9.0, -3.0),
		Vector2(0.0, 17.0),
		Vector2(-9.0, -3.0)
	])
	inner.color = Color(0.96, 1.0, 1.0, 1.0)
	collectible.add_child(inner)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 38.0
	shape.shape = circle
	collectible.add_child(shape)
	collectible.body_entered.connect(_on_secret_collectible_body.bind(secret_id, collectible))
	actors.add_child(collectible)


func _on_secret_collectible_body(
	body: Node2D,
	secret_id: StringName,
	collectible: Area2D
) -> void:
	if not body.is_in_group("player") or not GameState.collect_secret(secret_id):
		return
	GameState.coins += 4
	_update_optional_objectives("collect_secret", 1)
	_show_purchase_notice("Secret Dragon Scale found! (+4 coins)")
	AudioManager.play_sfx("coin")
	GameState.save_progress()
	collectible.queue_free()
	update_hud()

func spawn_shop(at: Vector2) -> void:
	var shop := Area2D.new()
	shop.position = at
	shop.collision_layer = 0
	shop.collision_mask = 16
	var back_texture := _load_image_texture(SHOP_STALL_BACK_PATH)
	var front_texture := _load_image_texture(SHOP_STALL_FRONT_PATH)
	if back_texture == null or front_texture == null:
		push_warning("Unable to load Ate MJ's shop stall artwork.")
		return
	var ground_offset := route_surface_y(at.x) - at.y
	var back := Sprite2D.new()
	back.name = "ShopStallBack"
	back.texture = back_texture
	back.scale = Vector2.ONE * SHOP_STALL_SCALE
	back.position.y = ground_offset - (
		SHOP_STALL_ART_BOTTOM - back_texture.get_height() * 0.5
	) * SHOP_STALL_SCALE
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.z_index = -2
	shop.add_child(back)
	var front := Sprite2D.new()
	front.name = "ShopStallFront"
	front.texture = front_texture
	front.scale = Vector2.ONE * SHOP_STALL_SCALE
	front.position.y = ground_offset - (
		SHOP_STALL_ART_BOTTOM - front_texture.get_height() * 0.5
	) * SHOP_STALL_SCALE
	front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	front.z_index = 2
	shop.add_child(front)
	# The interact prompt is the HUD bubble above Ate MJ, which follows the
	# active device and rebounds; the stall no longer carries its own label.
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 90
	shape.shape = circle
	shop.add_child(shape)
	shop.body_entered.connect(_on_shop_body)
	actors.add_child(shop)
	spawn_story_npc(
		"Ate MJ",
		Vector2(at.x, _npc_floor_anchor_y("Ate MJ", route_surface_y(at.x))),
		0
	)


func _load_image_texture(path: String) -> Texture2D:
	var texture := ResourceLoader.load(path) as Texture2D
	if texture == null:
		push_warning("Unable to load image: %s" % path)
		return null
	return texture


func _npc_floor_anchor_y(character_name: String, floor_y: float) -> float:
	var frame_height := NPC_PORTRAIT_CELL
	if character_name == "Ate MJ":
		frame_height = MJ_IDLE_FRAME_SIZE.y
	elif character_name == "Kuya Natnat":
		frame_height = NATNAT_IDLE_FRAME_SIZE.y
	return floor_y - minf(frame_height * NPC_PORTRAIT_SCALE, NPC_VISUAL_HEIGHT) * 0.5 + NPC_GROUND_NUDGE

func spawn_story_npc(character_name: String, at: Vector2, _cell: int) -> void:
	var npc := Node2D.new()
	npc.name = character_name.replace(" ", "")
	npc.position = at
	npc.z_index = 1
	var portrait_size := Vector2(NPC_PORTRAIT_CELL, NPC_PORTRAIT_CELL)
	var portrait: Node2D
	var portrait_base_scale := NPC_PORTRAIT_SCALE
	if character_name == "Ate MJ":
		var mj_sprite := Sprite2D.new()
		mj_sprite.texture = ResourceLoader.load(
			"res://assets/characters/ate_mj_shopkeeper_animation.png"
		) as Texture2D
		mj_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mj_sprite.region_enabled = true
		mj_sprite.region_rect = Rect2(Vector2.ZERO, MJ_IDLE_FRAME_SIZE)
		portrait_base_scale = NPC_VISUAL_HEIGHT / MJ_IDLE_FRAME_SIZE.y
		mj_sprite.scale = Vector2.ONE * portrait_base_scale
		# The NPC origin is already half a portrait-height above the floor.
		mj_sprite.position = Vector2.ZERO
		portrait = mj_sprite
		mj_idle_clock = 0.0
	elif character_name == "Kuya Natnat":
		if natnat_idle_texture == null:
			natnat_idle_texture = _load_npc_sheet_texture(
				"res://assets/characters/kuya_natnat_idle_pixelated.png"
			)
		var natnat_sprite := Sprite2D.new()
		if natnat_idle_texture != null:
			natnat_sprite.texture = natnat_idle_texture
		natnat_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		natnat_sprite.region_enabled = true
		natnat_sprite.region_rect = Rect2(Vector2.ZERO, NATNAT_IDLE_FRAME_SIZE)
		portrait_base_scale = NPC_VISUAL_HEIGHT / NATNAT_IDLE_FRAME_SIZE.y
		natnat_sprite.scale = Vector2.ONE * portrait_base_scale
		natnat_sprite.position = Vector2.ZERO
		portrait = natnat_sprite
		natnat_home_position = at
		natnat_animation_state = "idle"
		natnat_animation_clock = 0.0
	elif character_name == "Kuya Dion":
		if dion_idle_texture == null:
			dion_idle_texture = _load_npc_sheet_texture(DION_SHEET_PATH)
		var dion_sprite := Sprite2D.new()
		if dion_idle_texture != null:
			dion_sprite.texture = dion_idle_texture
		dion_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		dion_sprite.region_enabled = true
		dion_sprite.region_rect = Rect2(Vector2.ZERO, DION_FRAME_SIZE)
		portrait_base_scale = NPC_VISUAL_HEIGHT / DION_ART_HEIGHT
		dion_sprite.scale = Vector2.ONE * portrait_base_scale
		dion_sprite.position = Vector2.ZERO
		portrait = dion_sprite
		dion_home_position = at
		dion_animation_state = "idle"
		dion_animation_clock = 0.0
	else:
		var flat_portrait := Polygon2D.new()
		flat_portrait.polygon = FLAT.rect_points(portrait_size * NPC_PORTRAIT_SCALE, -portrait_size * NPC_PORTRAIT_SCALE * 0.5)
		flat_portrait.color = FLAT.NPC
		portrait = flat_portrait
	portrait.name = "Portrait"
	npc.add_child(portrait)
	npc.set_meta("ground_y", route_surface_y(at.x))
	if portrait is Sprite2D:
		_align_npc_sprite_to_floor(npc, portrait as Sprite2D)
	npc.set_meta("portrait_base_scale", portrait_base_scale)
	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = character_name
	name_label.position = Vector2(-110.0, -NPC_VISUAL_HEIGHT * 0.5 - 30.0)
	name_label.size = Vector2(220.0, 32.0)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_override("font", UiTheme.title_font())
	name_label.add_theme_font_size_override("font_size", 26)
	name_label.add_theme_color_override("font_color", UiTheme.GOLD)
	UiTheme.outline_label(name_label, 6)
	npc.add_child(name_label)
	actors.add_child(npc)
	story_npc_actors[character_name] = npc

func _load_npc_sheet_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var texture := ResourceLoader.load(path) as Texture2D
	if texture == null:
		push_warning("Unable to load NPC sprite sheet: %s" % path)
		return null
	return texture


func _align_npc_sprite_to_floor(npc: Node2D, sprite: Sprite2D) -> void:
	if (
		not is_instance_valid(npc)
		or not is_instance_valid(sprite)
		or sprite.texture == null
		or escaping_npc == npc
	):
		return
	var frame_rect := sprite.region_rect if sprite.region_enabled else Rect2(
		Vector2.ZERO,
		sprite.texture.get_size()
	)
	var frame_width := maxi(roundi(frame_rect.size.x), 1)
	var frame_height := maxi(roundi(frame_rect.size.y), 1)
	var cache_key := "%d:%d:%d:%d:%d" % [
		sprite.texture.get_instance_id(),
		roundi(frame_rect.position.x),
		roundi(frame_rect.position.y),
		frame_width,
		frame_height
	]
	if not _npc_bottom_row_cache.has(cache_key):
		var image := sprite.texture.get_image()
		if image == null or image.is_empty():
			return
		var origin := Vector2i(frame_rect.position)
		if image.get_width() <= frame_width and image.get_height() <= frame_height:
			origin = Vector2i.ZERO
		var bottom_row := frame_height - 1
		for y in range(frame_height - 1, -1, -1):
			var found_pixel := false
			for x in range(frame_width):
				var pixel_x := origin.x + x
				var pixel_y := origin.y + y
				if (
					pixel_x < image.get_width()
					and pixel_y < image.get_height()
					and image.get_pixel(pixel_x, pixel_y).a > 0.05
				):
					bottom_row = y
					found_pixel = true
					break
			if found_pixel:
				break
		_npc_bottom_row_cache[cache_key] = bottom_row
	var cached_bottom_row := int(_npc_bottom_row_cache[cache_key])
	var local_bottom := (
		sprite.position.y
		+ sprite.offset.y * sprite.scale.y
		+ (float(cached_bottom_row) + 0.5 - float(frame_height) * 0.5) * sprite.scale.y
	)
	var floor_y := float(npc.get_meta("ground_y", route_surface_y(npc.position.x)))
	npc.position.y = floor_y - local_bottom + NPC_GROUND_NUDGE

func spawn_daddy_prison() -> void:
	var cage_x := level_length - 620.0
	var cage_center := Vector2(cage_x, route_surface_y(cage_x) - 166.0)
	var cage_texture := _load_npc_sheet_texture(DADDY_CAGE_PATH)
	var cage: Node2D
	if cage_texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = cage_texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.region_enabled = true
		sprite.region_rect = Rect2(Vector2.ZERO, DADDY_CAGE_FRAME_SIZE)
		var target_height := CAGE_FRAME_SIZE.y * CAGE_SCALE
		sprite.scale = Vector2.ONE * (target_height / DADDY_CAGE_FRAME_SIZE.y)
		cage = sprite
		daddy_cage_sprite = sprite
		daddy_cage_clock = 0.0
	else:
		var cage_size := CAGE_FRAME_SIZE * CAGE_SCALE
		var flat := Polygon2D.new()
		flat.polygon = FLAT.rect_points(cage_size, -cage_size * 0.5)
		flat.color = FLAT.CAGE
		cage = flat
	cage.position = cage_center
	cage.name = "DaddyCage"
	add_child(cage)

func show_rescued_daddy() -> void:
	var cage := get_node_or_null("DaddyCage")
	if cage:
		cage.visible = false
	daddy_cage_sprite = null
	if daddy_actor == null:
		var daddy_texture := _load_npc_sheet_texture(DADDY_SHEET_PATH)
		if daddy_texture != null:
			var sprite := Sprite2D.new()
			sprite.name = "DaddyDragon"
			sprite.texture = daddy_texture
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.region_enabled = true
			sprite.region_rect = Rect2(Vector2.ZERO, DADDY_CELL_SIZE)
			sprite.scale = Vector2.ONE * DADDY_SPRITE_SCALE
			daddy_actor = sprite
			add_child(daddy_actor)
		else:
			var body_size := DADDY_FRAME_SIZE * DADDY_SCALE
			var body := Polygon2D.new()
			body.name = "DaddyDragon"
			body.polygon = FLAT.rect_points(body_size, -body_size * 0.5)
			body.color = FLAT.NPC
			var facing_mark := Polygon2D.new()
			facing_mark.name = "Facing"
			var mark_size := Vector2(16.0, 52.0)
			facing_mark.polygon = FLAT.rect_points(mark_size, -mark_size * 0.5)
			facing_mark.color = FLAT.PLAYER_DETAIL
			body.add_child(facing_mark)
			daddy_actor = body
			add_child(daddy_actor)
		_set_daddy_facing(1.0)
	daddy_actor.position = Vector2(
		player.position.x - DADDY_FOLLOW_OFFSET.x * 0.9,
		player.position.y + DADDY_FOLLOW_OFFSET.y
	)
	daddy_pose = ""
	daddy_pose_clock = 0.0
	daddy_celebrate_time = DADDY_CELEBRATE_TIME
	_animate_daddy("rescued", 0.0)


## Flat replacement for the old sprite poses: a pulse during the rescue
## celebration and a light bob while Daddy follows Baby Dragon.
## The prison cage sheet carries six faces for Daddy trapped inside; they play
## in order as a slow loop while he waits to be freed.
func _update_daddy_cage_animation(delta: float) -> void:
	if daddy_rescued or not is_instance_valid(daddy_cage_sprite):
		return
	daddy_cage_clock += delta
	var frame := int(daddy_cage_clock / DADDY_CAGE_FRAME_TIME) % DADDY_CAGE_FRAMES
	daddy_cage_sprite.region_rect = Rect2(
		Vector2(float(frame) * DADDY_CAGE_FRAME_SIZE.x, 0.0),
		DADDY_CAGE_FRAME_SIZE
	)


func _animate_daddy(motion: String, delta: float) -> void:
	if motion != daddy_pose:
		daddy_pose = motion
		daddy_pose_clock = 0.0
	else:
		daddy_pose_clock += delta
	var sprite := daddy_actor as Sprite2D
	if is_instance_valid(sprite):
		var row := DADDY_ROW_STAND
		var frame_count := 2
		var fps := 3.0
		match daddy_pose:
			"rescued":
				row = DADDY_ROW_CELEBRATE
				frame_count = 4
				fps = 10.0
			"walk":
				row = DADDY_ROW_WALK
				frame_count = 4
				fps = 7.0
			"run":
				row = DADDY_ROW_WALK
				frame_count = 4
				fps = 12.0
		var frame := int(daddy_pose_clock * fps) % frame_count
		sprite.region_rect = Rect2(
			Vector2(float(frame) * DADDY_CELL_SIZE.x, float(row) * DADDY_CELL_SIZE.y),
			DADDY_CELL_SIZE
		)
		return
	var body := daddy_actor as Polygon2D
	if not is_instance_valid(body):
		return
	match daddy_pose:
		"rescued":
			var pulse := absf(sin(daddy_pose_clock * 9.0))
			body.scale = Vector2(1.0 + pulse * 0.06, 1.0 - pulse * 0.04)
			body.color = FLAT.NPC.lerp(FLAT.PICKUP_SECRET, 0.40)
		"walk", "run":
			var bounce := absf(sin(daddy_pose_clock * (13.0 if daddy_pose == "run" else 9.0)))
			body.scale = Vector2(1.0, 1.0 - bounce * 0.06)
			body.color = FLAT.NPC
		_:
			body.scale = Vector2.ONE
			body.color = FLAT.NPC


func _set_daddy_facing(direction: float) -> void:
	if direction == 0.0 or not is_instance_valid(daddy_actor):
		return
	daddy_facing = 1.0 if direction > 0.0 else -1.0
	var sprite := daddy_actor as Sprite2D
	if is_instance_valid(sprite):
		sprite.flip_h = daddy_facing < 0.0
		return
	var facing_mark := daddy_actor.get_node_or_null("Facing") as Polygon2D
	if is_instance_valid(facing_mark):
		facing_mark.position.x = daddy_facing * (DADDY_FRAME_SIZE.x * DADDY_SCALE * 0.5 - 8.0)

func _on_coin_body(body: Node2D, coin: Area2D) -> void:
	if body.is_in_group("player"):
		var coin_id := StringName(str(coin.get_meta("coin_id", "")))
		if not GameState.claim_coin(coin_id):
			coin.queue_free()
			return
		GameState.coins += 1
		GameState.record_coin_pickup()
		_update_optional_objectives("collect_coins", 1)
		GameState.save_progress()
		AudioManager.play_sfx("coin")
		update_hud()
		coin.queue_free()

func _on_shop_body(body: Node2D) -> void:
	if body.is_in_group("player"):
		_show_purchase_notice(
			"Ate MJ: press %s / Interact to browse upgrades and milk refills." % (
				InputSettings.binding_label("interact")
			)
		)

## Ate MJ introduces herself the first time Baby Dragon talks to her at a shop.
## Returns true when the greeting card was queued, so the shop opens on the next
## Interact press once the card is dismissed.
func _show_ate_mj_greeting() -> bool:
	if GameState.has_story_flag(&"ate_mj_shop_greeting_seen"):
		return false
	queue_dialogue(DIALOGUE_RESOURCE.create(
		"Ate MJ",
		"Welcome, Baby Dragon! I'm Ate MJ. Bring me the magic coins you find and I'll refill your milk bottle and help you with special upgrades along the way.",
		&"ate_mj_shop_greeting_seen"
	))
	return true

func _open_shop() -> void:
	_update_shop_ui()
	shop_panel.visible = true
	GameState.paused = true
	shop_buy.grab_focus()


func _update_shop_ui() -> void:
	var current_stage := level_data.level_order if level_data != null else GameState.level
	var recommended_item := _recommended_shop_item(current_stage)
	shop_balance.text = "Dragon Coins: %d" % GameState.coins
	shop_upgrade_title.text = "Stage %d upgrades - earlier tiers stay available" % current_stage

	if GameState.milk >= 50:
		shop_buy.disabled = true
		shop_buy.text = "Milk Refill - Already Full"
	elif GameState.coins >= 2:
		shop_buy.disabled = false
		shop_buy.text = "Milk Refill - Affordable: 2 coins"
	else:
		shop_buy.disabled = true
		shop_buy.text = "Milk Refill - Need %d more (2 coins)" % (2 - GameState.coins)

	_configure_shop_button(
		shop_boots,
		&"boots",
		"Double Jump Boots",
		GameState.boots_cost,
		GameState.boots_purchased,
		recommended_item == &"boots"
	)
	_configure_shop_button(
		shop_wing_boost,
		&"wing_boost",
		"Glide Augment",
		GameState.WING_BOOST_COST,
		GameState.wing_boost_purchased,
		recommended_item == &"wing_boost"
	)
	_configure_shop_button(
		shop_wall_grips,
		&"wall_grips",
		"Wall Climb Augment",
		GameState.WALL_GRIPS_COST,
		GameState.wall_grips_purchased,
		recommended_item == &"wall_grips"
	)

	var heart_cost := GameState.next_heart_container_cost()
	var heart_number := GameState.max_hearts - 2
	var heart_name := (
		"Heart Container #%d (%dth heart)" % [heart_number, GameState.max_hearts + 1]
		if heart_cost > 0
		else "Heart Containers"
	)
	_configure_shop_button(
		shop_heart_container,
		&"heart_container",
		heart_name,
		heart_cost,
		GameState.max_hearts >= 5,
		recommended_item == &"heart_container"
	)

	var charged_melee := COMBAT_UPGRADE_RESOURCES[0] as CombatUpgrade
	var multi_shot := COMBAT_UPGRADE_RESOURCES[1] as CombatUpgrade
	var dash_boost := COMBAT_UPGRADE_RESOURCES[2] as CombatUpgrade
	_configure_shop_button(
		shop_charged_melee,
		charged_melee.id,
		charged_melee.display_name,
		charged_melee.cost,
		GameState.has_combat_upgrade(charged_melee.id),
		recommended_item == charged_melee.id
	)
	_configure_shop_button(
		shop_multi_shot,
		multi_shot.id,
		multi_shot.display_name,
		multi_shot.cost,
		GameState.has_combat_upgrade(multi_shot.id),
		recommended_item == multi_shot.id
	)
	_configure_shop_button(
		shop_dash_boost,
		dash_boost.id,
		dash_boost.display_name,
		dash_boost.cost,
		GameState.has_combat_upgrade(dash_boost.id),
		recommended_item == dash_boost.id
	)


func _configure_shop_button(
	button: Button,
	item_id: StringName,
	display_name: String,
	cost: int,
	owned: bool,
	recommended: bool
) -> void:
	var status := ""
	var disabled := false
	if owned:
		status = "Owned"
		disabled = true
	elif not GameState.can_access_shop_item(item_id):
		status = "Unlocks in Stage %d" % GameState.shop_item_unlock_stage(item_id)
		disabled = true
	elif GameState.coins >= cost:
		status = "Affordable: %d coins" % cost
	else:
		status = "Need %d more (%d coins)" % [cost - GameState.coins, cost]
		disabled = true
	button.text = "%s%s - %s" % [
		"Recommended: " if recommended else "",
		display_name,
		status
	]
	button.disabled = disabled
	if recommended and not owned and GameState.can_access_shop_item(item_id):
		button.add_theme_color_override("font_color", UiTheme.GOLD)
	else:
		button.remove_theme_color_override("font_color")


func _recommended_shop_item(current_stage: int) -> StringName:
	var priority: Array[StringName] = []
	match current_stage:
		1:
			priority = [&"boots", &"dash_boost"]
		2:
			priority = [&"wing_boost", &"multi_shot", &"heart_container", &"boots", &"dash_boost"]
		_:
			priority = [
				&"wall_grips",
				&"charged_melee",
				&"heart_container",
				&"wing_boost",
				&"multi_shot",
				&"boots",
				&"dash_boost"
			]
	for item_id in priority:
		if GameState.can_access_shop_item(item_id) and not _shop_item_owned(item_id):
			return item_id
	return &""


func _shop_item_owned(item_id: StringName) -> bool:
	match item_id:
		&"boots":
			return GameState.boots_purchased
		&"wing_boost":
			return GameState.wing_boost_purchased
		&"wall_grips":
			return GameState.wall_grips_purchased
		&"heart_container":
			return GameState.max_hearts >= 5
		&"charged_melee", &"multi_shot", &"dash_boost":
			return GameState.has_combat_upgrade(item_id)
		_:
			return false

## Shows a one-off message in the bottom strip and starts (or restarts) the
## shared countdown that clears it again.
## Used by the boss punishment system for its one-time guard hint. It rides the
## same countdown as shop and pickup notices, so it always clears itself.
## Level entry tops the bottle up to the level's loadout instead of handing
## over whatever the last level left behind. It never takes milk away.
func _apply_starting_milk() -> void:
	if level_data == null or level_data.starting_milk <= 0:
		return
	GameState.milk = mini(50, maxi(GameState.milk, level_data.starting_milk))


var gear_screen: Control


## The gear screen pauses the game itself and clears this reference on close.
func _open_gear_screen() -> void:
	if is_instance_valid(gear_screen):
		return
	var overlay := GEAR_SCREEN.new() as Control
	overlay.name = "GearScreen"
	gear_screen = overlay
	overlay.closed.connect(_on_gear_screen_closed.bind(overlay), CONNECT_ONE_SHOT)
	$HUD.add_child(overlay)


func _on_gear_screen_closed(overlay: Control) -> void:
	if gear_screen == overlay:
		gear_screen = null


func show_hint(message: String) -> void:
	_show_purchase_notice(message)


func _show_purchase_notice(message: String) -> void:
	notice.text = message
	_notice_owner = message
	_notice_left = PURCHASE_NOTICE_DURATION


## Ticks the notice countdown once per unpaused frame. It only clears the strip
## while the message still belongs to this countdown, so a notice that replaced
## it survives.
func _tick_notice(delta: float) -> void:
	if _notice_left <= 0.0:
		return
	_notice_left = maxf(0.0, _notice_left - delta)
	if _notice_left > 0.0:
		return
	if notice.text == _notice_owner:
		notice.text = ""
	_notice_owner = ""


func _purchase_shop_refill() -> void:
	if GameState.refill():
		_show_purchase_notice("Ate MJ refilled the bottle. Milk: 50.")
		AudioManager.play_sfx("shop")
		_close_shop()
		GameState.save_progress()
	else:
		_show_purchase_notice(
			"Ate MJ: the bottle is already full."
			if GameState.milk >= 50
			else "Ate MJ's refill costs 2 dragon coins."
		)
		_update_shop_ui()
	update_hud()

func _purchase_boots() -> void:
	if GameState.buy_boots():
		_show_purchase_notice(
		"Double Jump Boots purchased. Press Tab to choose your equipped augments."
		)
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		_show_purchase_notice(
			"Double Jump Boots are already owned."
			if GameState.boots_purchased
			else (
				"Double Jump Boots unlock in Stage %d." % GameState.shop_item_unlock_stage(&"boots")
				if not GameState.can_access_shop_item(&"boots")
				else "Double Jump Boots cost %d Dragon Coins." % GameState.boots_cost
			)
		)
	_update_shop_ui()
	update_hud()


func _purchase_wing_boost() -> void:
	if GameState.buy_wing_boost():
		_show_purchase_notice("Glide Augment purchased. Hold Jump while falling to glide.")
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		_show_purchase_notice(
			"Glide Augment is already owned."
			if GameState.wing_boost_purchased
			else (
				"Glide Augment unlocks in Stage %d." % GameState.shop_item_unlock_stage(&"wing_boost")
				if not GameState.can_access_shop_item(&"wing_boost")
				else "Glide Augment costs %d Dragon Coins." % GameState.WING_BOOST_COST
			)
		)
	_update_shop_ui()
	update_hud()


func _purchase_wall_grips() -> void:
	if GameState.buy_wall_grips():
		_show_purchase_notice(
			"Wall Climb purchased. Hold toward a wall to cling; press Jump to kick off."
		)
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		_show_purchase_notice(
			"Wall Climb Augment is already owned."
			if GameState.wall_grips_purchased
			else (
				"Wall Climb Augment unlocks in Stage %d." % GameState.shop_item_unlock_stage(&"wall_grips")
				if not GameState.can_access_shop_item(&"wall_grips")
				else "Wall Climb Augment costs %d Dragon Coins." % GameState.WALL_GRIPS_COST
			)
		)
	_update_shop_ui()
	update_hud()


func _purchase_heart_container() -> void:
	if GameState.buy_heart_container():
		_show_purchase_notice(
			"Heart Container purchased. Maximum health: %d hearts." % GameState.max_hearts
		)
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		_show_purchase_notice(
			"Maximum health is already 5 hearts."
			if GameState.max_hearts >= 5
			else (
				"Heart Container unlocks in Stage %d."
				% GameState.shop_item_unlock_stage(&"heart_container")
				if not GameState.can_access_shop_item(&"heart_container")
				else "The next Heart Container costs %d Dragon Coins."
				% GameState.next_heart_container_cost()
			)
		)
	_update_shop_ui()
	update_hud()


func _purchase_combat_upgrade(upgrade: CombatUpgrade) -> void:
	if GameState.buy_combat_upgrade(upgrade):
		player.apply_combat_upgrade(upgrade)
		_show_purchase_notice("%s purchased. Press Tab to equip or switch augments." % upgrade.display_name)
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		_show_purchase_notice(
			"%s is already owned." % upgrade.display_name
			if GameState.has_combat_upgrade(upgrade.id)
			else (
				"%s unlocks in Stage %d."
				% [upgrade.display_name, GameState.shop_item_unlock_stage(upgrade.id)]
				if not GameState.can_access_shop_item(upgrade.id)
				else "%s needs %d more Dragon Coins."
				% [upgrade.display_name, maxi(upgrade.cost - GameState.coins, 0)]
			)
		)
	_update_shop_ui()
	update_hud()

func _close_shop() -> void:
	shop_panel.visible = false
	GameState.paused = false

func _close_tutorial() -> void:
	tutorial_panel.visible = false
	GameState.tutorial_seen = true
	GameState.paused = false
	GameState.save_progress()
	_show_level_intro()


func _show_level_intro() -> void:
	var intro_flag := level_data.intro_flag
	var show_level_intro := not GameState.has_story_flag(intro_flag)
	var show_natnat_intro := (
		level_data.level_id == &"natnat"
		and not GameState.has_story_flag(NATNAT_INTRO_FLAG)
	)
	if not show_level_intro and not show_natnat_intro:
		return
	if show_natnat_intro:
		var natnat := story_npc_actors.get("Kuya Natnat") as Node2D
		if is_instance_valid(natnat):
			var natnat_x := player.global_position.x + 260.0
			natnat.global_position = Vector2(
				natnat_x,
				_npc_floor_anchor_y("Kuya Natnat", route_surface_y(natnat_x))
			)
			natnat_intro_position = natnat.global_position
			natnat.visible = false
			natnat_animation_state = "intro_talk"
			natnat_animation_clock = 0.0
	# Level 2 opens with Kuya Dion striding up beside Baby Dragon to boast; the
	# last of his lines carries the "dion_intro_run" reaction so he sprints off
	# ahead once the cards close.
	if show_level_intro and level_data.level_id == &"dion":
		_place_dion_at_start()
	if show_level_intro:
		queue_dialogue(DIALOGUE_RESOURCE.create(
			level_data.intro_title,
			level_data.intro_message,
			intro_flag
		))
		for line in level_data.intro_story_lines:
			queue_dialogue(DIALOGUE_RESOURCE.create(
				str(line.get("speaker", "")),
				str(line.get("text", "")),
				&"",
				&"",
				false,
				StringName(str(line.get("reaction", "")))
			))
	if show_natnat_intro:
		queue_dialogue(DIALOGUE_RESOURCE.create(
			"Kuya Natnat",
			"Baby Dragon! The spiders ahead have trapped my way home. Please clear them so I can get back to my family!",
			NATNAT_INTRO_FLAG,
			&"",
			false,
			&"natnat_intro_complete"
		))


func show_story_card(title: String, message: String) -> void:
	queue_dialogue(DIALOGUE_RESOURCE.create(title, message))


## A non-blocking achievement popup. It slides in at the bottom right, holds,
## then fades; the game keeps running and nothing has to be dismissed.
func show_achievement_toast(title: String, message: String) -> void:
	toast_title.text = title
	toast_text.text = message
	var rest := _toast_rest_position()
	toast.visible = true
	toast.modulate.a = 1.0
	toast.position = Vector2(rest.x + TOAST_SIDE_WIDTH + TOAST_EDGE_MARGIN, rest.y)
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = toast.create_tween()
	_toast_tween.tween_property(
		toast, "position:x", rest.x, TOAST_SLIDE_TIME
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(TOAST_HOLD_TIME)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, TOAST_FADE_TIME)
	_toast_tween.tween_callback(func() -> void: toast.visible = false)


## Bottom right, above the notice line, and lifted clear of the Android touch
## pad whenever it is on screen.
func _toast_rest_position() -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var rest := Vector2(
		view.x - TOAST_SIDE_WIDTH - TOAST_EDGE_MARGIN,
		view.y - TOAST_HEIGHT - TOAST_EDGE_MARGIN - TOAST_NOTICE_CLEARANCE
	)
	if is_instance_valid(touch_controls) and touch_controls.visible:
		var pad_height := 4.0 * TOAST_TOUCH_BUTTON * GameSettings.touch_sensitivity + 60.0
		rest.y = minf(rest.y, view.y - pad_height - 12.0 - TOAST_HEIGHT)
	return rest


func queue_dialogue(dialogue: DialogueResource) -> void:
	_dialogue_queue.append(dialogue)
	if not story_card.visible:
		_show_next_dialogue()


func _show_next_dialogue() -> void:
	if _dialogue_queue.is_empty():
		return
	var next_dialogue: DialogueResource = _dialogue_queue.pop_front()
	_active_dialogue = next_dialogue
	story_card_title.text = next_dialogue.speaker
	story_card_text.text = next_dialogue.text
	story_card_text.visible_characters = 0
	story_card_text.add_theme_font_size_override(
		"font_size",
		roundi(float(DIALOGUE_BASE_FONT_SIZE) * GameSettings.dialogue_text_scale)
	)
	_dialogue_reveal_progress = 0.0
	story_card.visible = true
	story_card_skip.visible = boss_arena_state == BOSS_ARENA_CUTSCENE
	GameState.paused = true
	_refresh_rescue_panel()
	# A card needs a focused button: without one, keyboard and gamepad players
	# have no way to dismiss it and the game stays paused forever.
	var focus_button: Button = (
		story_card_skip if story_card_skip.visible else story_card_close
	)
	if is_instance_valid(focus_button):
		focus_button.grab_focus()


func _close_story_card() -> void:
	if (
		story_card_text.visible_characters >= 0
		and story_card_text.visible_characters < story_card_text.get_total_character_count()
	):
		story_card_text.visible_characters = -1
		_dialogue_reveal_progress = 0.0
		return
	if _active_dialogue:
		_apply_dialogue_state(_active_dialogue)
		_active_dialogue = null
	if _dialogue_queue.is_empty():
		story_card.visible = false
		story_card_skip.visible = false
		GameState.paused = natnat_animation_state == "intro_reveal"
		_refresh_rescue_panel()
		# The reunion panel only appears once the card is gone, so the focus
		# moves to the button that finishes the level.
		if (
			rescue_panel.visible
			and is_instance_valid(rescue_finish)
			and rescue_finish.visible
		):
			rescue_finish.grab_focus()
		if boss_arena_state == BOSS_ARENA_CUTSCENE:
			_start_boss_fight()
	else:
		_show_next_dialogue()


## The one place that decides what the rescue panel shows. It is only up near
## the cage, and never while a story card is up: the panel is wider than the
## card and its default mouse filter would eat clicks meant for the card, and
## its Finish button must not be reachable before the reunion is announced.
func _boss_still_alive() -> bool:
	return level_data != null and level_data.has_boss and is_instance_valid(boss_actor)


## The rescue is allowed only when she is gone and the delay has passed.
func _rescue_unlocked() -> bool:
	return not _boss_still_alive() and boss_defeat_clock >= RESCUE_UNLOCK_DELAY


func _refresh_rescue_panel() -> void:
	if not is_instance_valid(rescue_panel) or level_data == null:
		return
	var at_rescue_point := (
		level_data.has_daddy
		and _rescue_unlocked()
		and player.global_position.x >= level_length - RESCUE_TRIGGER_DISTANCE
	)
	var show_panel := at_rescue_point and not story_card.visible
	rescue_panel.visible = show_panel
	if not show_panel:
		return
	if daddy_rescued:
		rescue_message.text = RESCUE_REUNION_MESSAGE
		rescue_finish.visible = true
	else:
		rescue_message.text = level_data.rescue_message
		rescue_finish.visible = false


func _apply_dialogue_state(dialogue: DialogueResource) -> void:
	var state_changed := false
	if dialogue.story_flag != &"":
		GameState.set_story_flag(dialogue.story_flag)
		state_changed = true
	if dialogue.completes_quest and dialogue.quest_id != &"":
		GameState.complete_quest(dialogue.quest_id)
		state_changed = true
	if dialogue.reaction != &"":
		_apply_dialogue_reaction(dialogue.reaction)
	if state_changed:
		GameState.save_progress()


func _apply_dialogue_reaction(reaction: StringName) -> void:
	match reaction:
		&"natnat_intro_complete":
			var natnat := story_npc_actors.get("Kuya Natnat") as Node2D
			if is_instance_valid(natnat):
				natnat.global_position = natnat_intro_position
				natnat.visible = true
				natnat.modulate = Color.WHITE
				natnat_animation_state = "intro_reveal"
				natnat_animation_clock = 0.0
		&"natnat_escape":
			_start_story_npc_escape("Kuya Natnat")
			show_achievement_toast(
				"Enemies cleared",
				"%s\nYou can proceed." % level_data.encounter_clear_notice
			)
		&"dion_escape":
			_start_story_npc_escape("Kuya Dion")
		&"dion_intro_run":
			_start_dion_run_ahead()
		&"dragon_lady_swoop":
			play_dragon_lady_swoop()


func _show_near_story_npc_dialogue() -> bool:
	for key in story_npc_actors:
		var character_name := str(key)
		var npc := story_npc_actors[character_name] as Node2D
		if is_instance_valid(npc) and player.global_position.distance_to(npc.global_position) < 260.0:
			var dialogue_flag := StringName(
				character_name.to_lower().replace(" ", "_") + "_dialogue_seen"
			)
			var already_seen := GameState.has_story_flag(dialogue_flag)
			var dialogue := DIALOGUE_RESOURCE.create(
				character_name,
				"Keep going, Baby Dragon!",
				dialogue_flag
			)
			match character_name:
				"Kuya Natnat":
					dialogue.text = (
						"You cleared the spider guard. The forest is safe again!"
						if GameState.is_quest_complete(&"natnat_spiders")
						else (
							"You have heard this warning before. Clear the spider guard!"
							if already_seen
							else "The spider guard is ahead. Clear them so I can return home!"
						)
					)
				"Kuya Dion":
					dialogue.text = (
						"You defeated the larger spiders. The village can rest!"
						if GameState.is_quest_complete(&"dion_spiders")
						else (
							"Keep watch on the larger spiders and their warning signs!"
							if already_seen
							else "Those larger spiders have stronger attacks. Keep moving and watch the warning signs!"
						)
					)
				"Ate MJ":
					dialogue.text = (
						"Welcome back. Earlier items stay available, and new tools unlock as you reach later areas."
						if already_seen
						else "I can refill your milk bottle. New tools unlock as you reach later areas, and anything you skip stays available."
					)
			queue_dialogue(dialogue)
			return true
	return false

func _on_boss_health(value: int) -> void:
	boss_bar.value = value
	if (
		level_data == null
		or level_data.boss_break_floor_at_hp_fraction <= 0.0
		or boss_defeat_transition_started
		or value <= 0
	):
		return
	var break_threshold := boss_bar.max_value * level_data.boss_break_floor_at_hp_fraction
	if float(value) <= break_threshold:
		_start_boss_floor_break()


func _start_boss_floor_break() -> void:
	if boss_defeat_transition_started:
		return
	boss_defeat_transition_started = true
	if is_instance_valid(boss_actor):
		boss_actor.set("boss_fight_active", false)
		boss_actor.call("stop_boss_ring")
	notice.text = "The skyway floor cracks beneath you!"
	objective.text = "The ground breaks — falling into Crystal Caverns!"
	_trigger_camera_shake(1.0)
	_spawn_boss_floor_cracks()
	await get_tree().create_timer(1.45).timeout
	if is_inside_tree() and GameState.level == level_data.level_order:
		_complete_level()


func _spawn_boss_floor_cracks() -> void:
	if not is_instance_valid(player) or not is_instance_valid(level_builder):
		return
	var floor_y := route_surface_y(player.global_position.x) - 8.0
	var cracks := [
		PackedVector2Array([Vector2(-460, 0), Vector2(-330, -18), Vector2(-250, 10), Vector2(-135, -28), Vector2(-20, 0), Vector2(115, -22), Vector2(250, 14), Vector2(375, -12), Vector2(470, 0)]),
		PackedVector2Array([Vector2(-205, 0), Vector2(-165, 62), Vector2(-105, 85)]),
		PackedVector2Array([Vector2(130, -4), Vector2(175, 50), Vector2(235, 76)])
	]
	for points in cracks:
		var crack := Line2D.new()
		crack.name = "SkywayGroundBreak"
		crack.points = points
		crack.width = 11.0
		crack.default_color = Color(0.20, 0.12, 0.10, 1.0)
		crack.z_index = PLAYER_ATTACK_EFFECT_Z_INDEX
		crack.global_position = Vector2(player.global_position.x, floor_y)
		level_builder.add_child(crack)
		var fade := crack.create_tween()
		fade.tween_property(crack, "modulate:a", 0.0, 1.2)
		fade.tween_callback(crack.queue_free)


## While her spawnlings are alive the bar must read as locked rather than as
## damage the player is failing to deal.
func set_boss_bar_locked(locked: bool) -> void:
	boss_bar.modulate = UiTheme.LOCKED if locked else Color.WHITE

func on_enemy_defeated(enemy_id: StringName = &"") -> void:
	if enemy_id != &"" and not GameState.record_enemy_defeat(enemy_id):
		return
	if level_data.has_boss and boss_defeat_transition_started:
		return
	if level_data.has_boss:
		boss_defeat_transition_started = true
	cleared += 1
	if level_data.has_boss:
		if level_data.boss_defeat_quest != &"":
			GameState.complete_quest(level_data.boss_defeat_quest)
		if level_data.boss_defeat_flag != &"":
			GameState.set_story_flag(level_data.boss_defeat_flag)
		AudioManager.play_sfx("boss_defeat")
		notice.text = level_data.boss_defeat_notice
		if level_data.level_id == &"dragon_lady":
			# She flees the Dark Castle as a silhouette and returns in Level 4.
			_play_dragon_lady_retreat()
			await get_tree().create_timer(DRAGON_LADY_RETREAT_DURATION + 0.5).timeout
		else:
			await get_tree().create_timer(1.4).timeout
		if not is_inside_tree() or GameState.level != level_data.level_order:
			return
		_complete_level()
	elif cleared >= required:
		var natnat_clear_cutscene := level_data.level_id == &"natnat"
		if not level_data.encounter_clear_speaker.is_empty():
			var clear_flag := StringName("%s_encounter_cleared" % level_data.level_id)
			var lines: Array = []
			if not level_data.encounter_clear_lines.is_empty():
				lines = level_data.encounter_clear_lines
			else:
				lines = [{
					"speaker": level_data.encounter_clear_speaker,
					"text": level_data.encounter_clear_text
				}]
			var cards: Array = []
			for index in range(lines.size()):
				var line: Dictionary = lines[index]
				var is_last := index == lines.size() - 1
				cards.append(DIALOGUE_RESOURCE.create(
					str(line.get("speaker", level_data.encounter_clear_speaker)),
					str(line.get("text", "")),
					clear_flag if index == 0 else &"",
					level_data.encounter_clear_quest if index == 0 else &"",
					index == 0,
					level_data.encounter_clear_reaction if is_last else &""
				))
			if natnat_clear_cutscene:
				var natnat := story_npc_actors.get("Kuya Natnat") as Node2D
				if is_instance_valid(natnat):
					natnat.visible = true
					natnat.modulate = Color.WHITE
				natnat_animation_state = "idle_once"
				natnat_animation_clock = 0.0
				for card in cards:
					queue_dialogue(card)
			else:
				_apply_dialogue_state(cards[0])
		if not natnat_clear_cutscene:
			show_achievement_toast(
				"Enemies cleared",
				"%s\nYou can proceed." % level_data.encounter_clear_notice
			)
	update_hud()


func _complete_level() -> void:
	if _level_completion_started or level_data == null:
		return
	_level_completion_started = true
	var completed_level := level_data.level_order
	var next_level := level_data.next_level
	var collectible_coin_total := level_data.coin_count
	for cache in level_data.coin_caches:
		collectible_coin_total += int(cache.get("count", 5))
	GameState.record_level_completion(
		completed_level,
		next_level,
		level_data.has_daddy,
		collectible_coin_total,
		level_data.secret_collectibles.size()
	)
	if next_level > 0:
		GameState.level = next_level
		GameState.checkpoint = next_level
		GameState.checkpoint_position = 110.0
	else:
		GameState.level = completed_level
		GameState.checkpoint = completed_level
		GameState.checkpoint_position = 110.0
	GameState.hearts = GameState.max_hearts
	GameState.paused = true
	GameState.save_progress()
	get_tree().change_scene_to_file("res://results.tscn")


func kill_all_entities() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var debug_spawned := enemy.is_in_group("debug_spawned")
		if enemy.has_method("kill"):
			enemy.kill()
		if debug_spawned:
			on_enemy_defeated()

func _process(_delta: float) -> void:
	_update_area_backdrop()
	_update_dialogue_reveal(_delta)
	_update_interact_bubble()
	_update_coin_animation(_delta)
	_update_mj_idle_animation(_delta)
	_update_natnat_animation(_delta)
	_update_dion_animation(_delta)
	_update_daddy_cage_animation(_delta)
	if tutorial_mode and is_instance_valid(tutorial_director):
		tutorial_director.tick(_delta)
	if GameState.paused:
		return
	_tick_notice(_delta)
	GameState.advance_play_time(_delta)
	_update_boss_arena()
	_update_story_npc_escape(_delta)
	if level_data.has_daddy and daddy_rescued and daddy_actor:
		if daddy_celebrate_time > 0.0:
			# Let the rescue celebration finish before switching to follow locomotion.
			daddy_celebrate_time = maxf(0.0, daddy_celebrate_time - _delta)
			_animate_daddy("rescued", _delta)
		else:
			var daddy_target := player.position + DADDY_FOLLOW_OFFSET
			var before := daddy_actor.position
			daddy_actor.position = daddy_actor.position.move_toward(daddy_target, 190.0 * _delta)
			var follow_delta := daddy_actor.position.x - before.x
			if absf(follow_delta) > 0.1:
				_set_daddy_facing(follow_delta)
				_animate_daddy(
					"run" if absf(follow_delta) / maxf(_delta, 0.001) > 120.0 else "walk",
					_delta
				)
			else:
				_animate_daddy("idle", _delta)
	if level_data != null and level_data.has_boss:
		if _boss_still_alive():
			boss_defeat_clock = 0.0
		else:
			boss_defeat_clock += _delta
			# Her walls come down with her, so the arena opens onto the cage.
			if boss_arena_state == BOSS_ARENA_FIGHT and _boss_arena_walls_active():
				_set_boss_arena_walls_active(false)
	if Input.is_action_just_pressed("interact"):
		if shop_panel.visible:
			_purchase_shop_refill()
		elif level_data.has_shop and player.global_position.distance_to(shop_position) < 290:
			# Ate MJ introduces herself once before the shop opens; after that the
			# same Interact press goes straight to her wares.
			if not _show_ate_mj_greeting():
				_open_shop()
		elif _show_near_story_npc_dialogue():
			pass
		elif (
			level_data.has_daddy
			and not daddy_rescued
			and player.global_position.x >= level_length - RESCUE_TRIGGER_DISTANCE
		):
			if not _rescue_unlocked():
				_show_purchase_notice(RESCUE_LOCKED_HINT)
				daddy_pose_clock += 0.0
			else:
				daddy_rescued = true
			AudioManager.play_sfx("cage_release")
			show_rescued_daddy()
			_refresh_rescue_panel()
			queue_dialogue(DIALOGUE_RESOURCE.create(
				"Daddy Dragon",
				"Baby Dragon, you found me! Let's return to Mommy and the family.",
				&"daddy_rescue_dialogue_seen",
				&"daddy_rescue",
				true
			))
		elif level_data.has_daddy and not daddy_rescued:
			_show_purchase_notice("Follow the castle passage to find Daddy Dragon.")
		update_hud()
	if level_data.has_daddy:
		_refresh_rescue_panel()
	if player.position.x >= $Goal.position.x:
		if tutorial_mode:
			return
		if level_data.has_daddy:
			return
		if cleared >= required:
			AudioManager.play_sfx("level_complete")
			_complete_level()
		else:
			notice.text = "Clear the required encounter before leaving this area."
	if player.position.x >= checkpoint_x and GameState.checkpoint == GameState.level and GameState.checkpoint_position < checkpoint_x:
		GameState.checkpoint_position = checkpoint_x
		GameState.save_progress()
		AudioManager.play_sfx("checkpoint")


func _update_dialogue_reveal(delta: float) -> void:
	if not story_card.visible or story_card_text.visible_characters < 0:
		return
	var total_characters := story_card_text.get_total_character_count()
	if total_characters <= 0:
		story_card_text.visible_characters = -1
		return
	_dialogue_reveal_progress += (
		DIALOGUE_BASE_CHARS_PER_SECOND * GameSettings.dialogue_text_speed * delta
	)
	var newly_visible := floori(_dialogue_reveal_progress)
	if newly_visible <= 0:
		return
	_dialogue_reveal_progress -= float(newly_visible)
	var visible_characters := story_card_text.visible_characters + newly_visible
	story_card_text.visible_characters = (
		-1 if visible_characters >= total_characters else visible_characters
	)

## Floating prompt above Ate MJ naming the interact button for the device in
## use, including rebound keys. Hidden while the shop is open or after leaving.
func _update_interact_bubble() -> void:
	if not is_instance_valid(interact_bubble):
		return
	var npc := story_npc_actors.get("Ate MJ") as Node2D
	var can_show := (
		not GameState.paused
		and level_data != null
		and is_instance_valid(npc)
		and not shop_panel.visible
		and not story_card.visible
		and player.global_position.distance_to(npc.global_position)
		< INTERACT_BUBBLE_RANGE
	)
	if not can_show:
		interact_bubble.visible = false
		return
	interact_bubble_text.text = _interact_prompt_text()
	interact_bubble.size = interact_bubble_text.get_combined_minimum_size() + Vector2(28.0, 16.0)
	interact_bubble_text.position = Vector2(14.0, 8.0)
	var anchor_point := npc.global_position + Vector2(0.0, -300.0)
	var screen_position := get_viewport().get_canvas_transform() * anchor_point
	var viewport_size := get_viewport().get_visible_rect().size
	interact_bubble.position = Vector2(
		clampf(
			screen_position.x - interact_bubble.size.x * 0.5,
			8.0,
			maxf(viewport_size.x - interact_bubble.size.x - 8.0, 8.0)
		),
		clampf(
			screen_position.y - interact_bubble.size.y,
			8.0,
			maxf(viewport_size.y - interact_bubble.size.y - 8.0, 8.0)
		)
	)
	interact_bubble.visible = true


func _interact_prompt_text() -> String:
	match _last_input_device:
		"gamepad":
			return "Press %s to talk to Ate MJ" % InputSettings.gamepad_binding_label(
				"interact"
			)
		"touch":
			return "Tap Interact to talk to Ate MJ"
		_:
			return "Press %s to talk to Ate MJ" % InputSettings.binding_label("interact")


## The arena gate. Crossing it once teleports Baby Dragon inside, raises the
## walls and plays the cutscene (skipped once its flag is saved), then hands
## control back for the fight.
func _update_boss_arena() -> void:
	if not level_data.has_boss or boss_arena_state != BOSS_ARENA_IDLE:
		return
	if player.global_position.x < boss_arena_trigger_x:
		return
	if level_data.level_order in [5, 6] and cleared < required:
		player.global_position.x = boss_arena_trigger_x - 2.0
		player.velocity.x = 0.0
		if not challenge_guardians_hint_shown:
			challenge_guardians_hint_shown = true
			show_hint("Defeat every spider and sentry before facing Dragon Lady.")
		return
	_start_boss_arena_arrival()


func begin_bridge_encounter(center_x: float, half_width: float) -> void:
	if bridge_encounter_active:
		return
	_bridge_camera_limits = Vector4i(
		player_camera.limit_left,
		player_camera.limit_top,
		player_camera.limit_right,
		player_camera.limit_bottom
	)
	_bridge_camera_limit_smoothed = player_camera.limit_smoothed
	var viewport_size := get_viewport().get_visible_rect().size / player_camera.zoom.abs()
	var camera_center := player_camera.get_screen_center_position()
	bridge_encounter_rect = Rect2(
		Vector2(center_x - half_width, camera_center.y - viewport_size.y * 0.5),
		Vector2(half_width * 2.0, viewport_size.y)
	)
	bridge_encounter_active = true
	player_camera.limit_left = floori(bridge_encounter_rect.position.x)
	player_camera.limit_right = ceili(bridge_encounter_rect.end.x)
	player_camera.limit_top = floori(bridge_encounter_rect.position.y)
	player_camera.limit_bottom = ceili(bridge_encounter_rect.end.y)
	player_camera.limit_smoothed = false
	player_camera.position.x = 0.0
	player.reset_physics_interpolation()


func end_bridge_encounter() -> void:
	if not bridge_encounter_active:
		return
	bridge_encounter_active = false
	player_camera.limit_left = _bridge_camera_limits.x
	player_camera.limit_top = _bridge_camera_limits.y
	player_camera.limit_right = _bridge_camera_limits.z
	player_camera.limit_bottom = _bridge_camera_limits.w
	player_camera.limit_smoothed = _bridge_camera_limit_smoothed
	bridge_encounter_rect = Rect2()
	_update_camera_lookahead(1.0)


func bridge_enemy_x_bounds() -> Vector2:
	if not bridge_encounter_active:
		return Vector2.ZERO
	return Vector2(bridge_encounter_rect.position.x, bridge_encounter_rect.end.x)


func enemy_arena_bounds(
	is_boss_enemy: bool = false,
	is_bridge_enemy: bool = false
) -> Rect2:
	if bridge_encounter_active and is_bridge_enemy:
		return bridge_encounter_rect
	if is_boss_enemy and _boss_arena_walls_active():
		return Rect2(
			Vector2(level_data.boss_x - boss_arena_half_width, player_camera.limit_top),
			Vector2(
				boss_arena_half_width * 2.0,
				player_camera.limit_bottom - player_camera.limit_top
			)
		)
	return Rect2()


func _start_boss_arena_arrival() -> void:
	var skip_cutscene := (
		level_data.boss_cutscene_lines.is_empty()
		or GameState.has_story_flag(level_data.boss_intro_flag)
	)
	_teleport_player_into_arena()
	_set_boss_arena_walls_active(true)
	_apply_boss_camera_limits()
	if skip_cutscene:
		_start_boss_fight()
		return
	# Entering a boss area: a HUD prompt, a screen-shaking thwomp and Dragon
	# Lady's silhouette swooping past before the cutscene cards play.
	_show_purchase_notice(BOSS_AREA_PROMPT)
	_trigger_camera_shake(1.0, 0.45)
	play_dragon_lady_swoop(true, DRAGON_LADY_SWOOP_DURATION)
	if is_instance_valid(boss_actor):
		boss_actor.visible = false
	boss_arena_state = BOSS_ARENA_CUTSCENE
	var lines := level_data.boss_cutscene_lines
	for index in range(lines.size()):
		var line: Dictionary = lines[index]
		queue_dialogue(DIALOGUE_RESOURCE.create(
			str(line.get("speaker", "")),
			str(line.get("text", "")),
			level_data.boss_intro_flag if index == lines.size() - 1 else &""
		))


func _teleport_player_into_arena() -> void:
	var target_x := level_data.boss_x + BOSS_ARENA_ENTRY_OFFSET
	player.global_position = Vector2(target_x, route_surface_y(target_x) - 60.0)
	player.reset_physics_interpolation()
	player.call("reset_for_arena_entry")
	_update_camera_lookahead(1.0)


func _apply_boss_camera_limits() -> void:
	player_camera.limit_left = int(level_data.boss_x - boss_arena_half_width)
	player_camera.limit_right = int(level_data.boss_x + boss_arena_half_width)
	player_camera.limit_top = -1000
	player_camera.limit_bottom = 900
	player_camera.limit_smoothed = false


## The arena walls are built hidden and without collision (level_builder.gd), so
## they only appear once Baby Dragon has been teleported in and the fight is
## about to start. They then stay visible and solid for the whole fight.
func _set_boss_arena_walls_active(active: bool) -> void:
	for wall in get_tree().get_nodes_in_group("boss_arena_walls"):
		if not is_instance_valid(wall):
			continue
		# Keep arena barriers invisible while their collision is enabled.
		(wall as CanvasItem).visible = false
		# Deferred because enabling physics bodies is unsafe mid-flush.
		var wall_shape := wall.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if wall_shape:
			wall_shape.set_deferred("disabled", not active)
		wall.set_meta("boss_arena_wall_active", active)


func _boss_arena_walls_active() -> bool:
	var walls := get_tree().get_nodes_in_group("boss_arena_walls")
	if walls.is_empty():
		return false
	for wall in walls:
		if not bool(wall.get_meta("boss_arena_wall_active", false)):
			return false
	return true


func _start_boss_fight() -> void:
	boss_arena_state = BOSS_ARENA_FIGHT
	story_card_skip.visible = false
	if is_instance_valid(boss_actor):
		boss_actor.visible = true
		boss_actor.set("boss_fight_active", true)


## Dragon Lady crosses the sky as a dark silhouette with a glowing purple gem,
## attached to the camera so the cutscene plays while the game is paused.
func play_dragon_lady_swoop(from_left: bool = true, duration: float = 1.7) -> void:
	if not is_instance_valid(player_camera):
		return
	var view := get_viewport_rect().size / player_camera.zoom.abs()
	var direction := 1.0 if from_left else -1.0
	var mover := Node2D.new()
	mover.name = "DragonLadySwoop"
	player_camera.add_child(mover)
	mover.position = Vector2(
		-direction * (view.x * 0.5 + 140.0),
		-view.y * 0.5 + 140.0
	)
	var silhouette := DRAGON_LADY_SILHOUETTE.new()
	silhouette.flip_h = direction < 0.0
	silhouette.rotation = -0.14 * direction
	mover.add_child(silhouette)
	var finish := Vector2(
		direction * (view.x * 0.5 + 160.0),
		-view.y * 0.5 + 70.0
	)
	var tween := mover.create_tween()
	tween.tween_property(mover, "position", finish, maxf(duration, 0.1)).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(mover.queue_free)


## After the Dark Castle fight she flees the arena as the same silhouette,
## climbing up and off-screen to return in Daddy's Rescue.
func _play_dragon_lady_retreat() -> void:
	if not is_instance_valid(player_camera):
		return
	if is_instance_valid(boss_actor):
		boss_actor.visible = false
	var view := get_viewport_rect().size / player_camera.zoom.abs()
	var from_world := Vector2(
		level_data.boss_x,
		route_surface_y(level_data.boss_x) - 120.0
	)
	var mover := Node2D.new()
	mover.name = "DragonLadyRetreat"
	player_camera.add_child(mover)
	mover.position = player_camera.to_local(from_world)
	var silhouette := DRAGON_LADY_SILHOUETTE.new()
	silhouette.flip_h = true
	mover.add_child(silhouette)
	var finish := Vector2(
		mover.position.x + view.x * 0.7,
		-view.y * 0.5 - 260.0
	)
	var tween := mover.create_tween()
	tween.tween_property(mover, "position", finish, DRAGON_LADY_RETREAT_DURATION).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(
		mover, "scale", Vector2(0.6, 0.6), DRAGON_LADY_RETREAT_DURATION
	)
	tween.tween_callback(mover.queue_free)


func _skip_boss_cutscene() -> void:
	if boss_arena_state != BOSS_ARENA_CUTSCENE:
		return
	GameState.set_story_flag(level_data.boss_intro_flag)
	GameState.save_progress()
	_dialogue_queue.clear()
	_active_dialogue = null
	story_card.visible = false
	GameState.paused = false
	_start_boss_fight()


func _compute_boss_arena_half_width() -> float:
	if level_data != null and level_data.boss_arena_half_width > 0.0:
		return level_data.boss_arena_half_width
	var view_width := get_viewport().get_visible_rect().size.x
	var view_zoom := maxf(player_camera.zoom.x, 0.01)
	var half_view := view_width * 0.5 / view_zoom
	return (
		maxf(half_view, BOSS_ARENA_HALF_WIDTH_MIN - BOSS_ARENA_WALL_MARGIN)
		+ BOSS_ARENA_WALL_MARGIN
	)


func _update_camera_lookahead(delta: float) -> void:
	var target_offset := 0.0
	if boss_arena_state != BOSS_ARENA_FIGHT and not bridge_encounter_active:
		target_offset = clampf(
			player.velocity.x * 0.24,
			-CAMERA_LOOK_AHEAD_DISTANCE,
			CAMERA_LOOK_AHEAD_DISTANCE
		)
	player_camera.position.x = move_toward(
		player_camera.position.x,
		target_offset,
		CAMERA_LOOK_AHEAD_RESPONSE * delta
	)


func _start_story_npc_escape(character_name: String) -> void:
	var npc := story_npc_actors.get(character_name) as Node2D
	if not is_instance_valid(npc):
		return
	escaping_npc = npc
	escaping_npc_name = character_name
	escaping_npc_clock = 0.0
	escaping_npc_base_y = npc.position.y
	if character_name == "Kuya Natnat":
		if natnat_runner_texture == null:
			natnat_runner_texture = _load_npc_sheet_texture(
				"res://assets/characters/kuya_natnat_runner_pixelated.png"
			)
		var portrait := npc.get_node_or_null("Portrait") as Sprite2D
		if is_instance_valid(portrait) and natnat_runner_texture != null:
			portrait.texture = natnat_runner_texture
			portrait.region_rect = Rect2(Vector2.ZERO, NATNAT_RUN_FRAME_SIZE)
		natnat_animation_state = "runner"
		natnat_animation_clock = 0.0
	elif character_name == "Kuya Dion":
		if dion_idle_texture == null:
			dion_idle_texture = _load_npc_sheet_texture(DION_SHEET_PATH)
		var dion_portrait := npc.get_node_or_null("Portrait") as Sprite2D
		if is_instance_valid(dion_portrait) and dion_idle_texture != null:
			dion_portrait.texture = dion_idle_texture
			dion_portrait.region_rect = Rect2(Vector2(0.0, DION_FRAME_SIZE.y), DION_FRAME_SIZE)
		dion_animation_state = "escape_run"
		dion_animation_clock = 0.0

func _update_story_npc_escape(delta: float) -> void:
	if not is_instance_valid(escaping_npc):
		return
	escaping_npc_clock += delta
	var bounce := absf(sin(escaping_npc_clock * 18.0))
	escaping_npc.position.x += 280.0 * delta
	escaping_npc.position.y = escaping_npc_base_y - bounce * 10.0
	var portrait := escaping_npc.get_node_or_null("Portrait") as Node2D
	if is_instance_valid(portrait):
		portrait.rotation = sin(escaping_npc_clock * 18.0) * 0.035
		var portrait_base_scale := float(
			escaping_npc.get_meta("portrait_base_scale", 1.0)
		)
		portrait.scale = Vector2.ONE * portrait_base_scale * Vector2(1.0 + bounce * 0.025, 1.0 - bounce * 0.025)
	if escaping_npc_clock >= 2.8:
		story_npc_actors.erase(escaping_npc_name)
		escaping_npc.queue_free()
		escaping_npc = null
		escaping_npc_name = ""

## Places Dion beside Baby Dragon at the start of Level 2 for his cutscene.
func _place_dion_at_start() -> void:
	var dion := story_npc_actors.get("Kuya Dion") as Node2D
	if not is_instance_valid(dion):
		return
	var start_x := player.global_position.x + DION_START_OFFSET_X
	dion.position = Vector2(start_x, _npc_floor_anchor_y("Kuya Dion", route_surface_y(start_x)))
	dion.visible = true
	dion.modulate = Color.WHITE
	dion_start_position = dion.position
	dion_home_position = Vector2(level_data.npc_x, route_surface_y(level_data.npc_x))
	dion_animation_state = "intro_talk"
	dion_animation_clock = 0.0
	var portrait := dion.get_node_or_null("Portrait") as Sprite2D
	if is_instance_valid(portrait):
		portrait.flip_h = false
		portrait.rotation = 0.0
		portrait.region_rect = Rect2(Vector2.ZERO, DION_FRAME_SIZE)
		_align_npc_sprite_to_floor(dion, portrait)


## After his start cutscene, Dion runs off ahead and reappears at his post.
func _start_dion_run_ahead() -> void:
	var dion := story_npc_actors.get("Kuya Dion") as Node2D
	if not is_instance_valid(dion):
		return
	dion_animation_state = "run_ahead"
	dion_animation_clock = 0.0
	dion_start_position = dion.position
	dion.visible = true


func _update_dion_animation(delta: float) -> void:
	var dion := story_npc_actors.get("Kuya Dion") as Node2D
	if not is_instance_valid(dion):
		return
	var portrait := dion.get_node_or_null("Portrait") as Sprite2D
	if not is_instance_valid(portrait):
		return
	dion_animation_clock += delta
	if escaping_npc == dion:
		var escape_frame := int(dion_animation_clock / DION_RUN_FRAME_TIME) % DION_RUN_FRAME_COUNT
		portrait.region_rect = Rect2(
			Vector2(escape_frame * DION_FRAME_SIZE.x, DION_FRAME_SIZE.y),
			DION_FRAME_SIZE
		)
		return
	if dion_animation_state == "run_ahead":
		dion.position.x = dion_start_position.x + DION_RUN_AHEAD_SPEED * dion_animation_clock
		var run_frame := int(dion_animation_clock / DION_RUN_FRAME_TIME) % DION_RUN_FRAME_COUNT
		portrait.region_rect = Rect2(
			Vector2(run_frame * DION_FRAME_SIZE.x, DION_FRAME_SIZE.y),
			DION_FRAME_SIZE
		)
		if dion_animation_clock >= DION_RUN_AHEAD_DURATION:
			_finish_dion_run_ahead(dion, portrait)
		return
	var idle_frame := int(dion_animation_clock / DION_IDLE_FRAME_TIME) % DION_IDLE_FRAME_COUNT
	portrait.region_rect = Rect2(Vector2(idle_frame * DION_FRAME_SIZE.x, 0.0), DION_FRAME_SIZE)
	_align_npc_sprite_to_floor(dion, portrait)


func _finish_dion_run_ahead(dion: Node2D, portrait: Sprite2D) -> void:
	dion_animation_state = "idle"
	dion_animation_clock = 0.0
	dion.position = dion_home_position
	portrait.region_rect = Rect2(Vector2.ZERO, DION_FRAME_SIZE)
	portrait.flip_h = false
	_align_npc_sprite_to_floor(dion, portrait)


func _update_mj_idle_animation(delta: float) -> void:
	var mj := story_npc_actors.get("Ate MJ") as Node2D
	if not is_instance_valid(mj):
		return
	var portrait := mj.get_node_or_null("Portrait") as Sprite2D
	if not is_instance_valid(portrait):
		return
	mj_idle_clock = fposmod(mj_idle_clock + delta, MJ_IDLE_CYCLE_DURATION)
	var frame := 0
	if mj_idle_clock >= 2.2:
		frame = 1
	if mj_idle_clock >= 2.36:
		frame = 2
	if mj_idle_clock >= 2.66:
		frame = 3
	portrait.region_rect = Rect2(Vector2(frame * MJ_IDLE_FRAME_SIZE.x, 0.0), MJ_IDLE_FRAME_SIZE)
	_align_npc_sprite_to_floor(mj, portrait)

func _update_natnat_animation(delta: float) -> void:
	var natnat := story_npc_actors.get("Kuya Natnat") as Node2D
	if not is_instance_valid(natnat):
		return
	var portrait := natnat.get_node_or_null("Portrait") as Sprite2D
	if not is_instance_valid(portrait):
		return
	var frame_size := NATNAT_IDLE_FRAME_SIZE
	var frame := 0
	match natnat_animation_state:
		"intro_talk":
			natnat_animation_clock += delta
			frame = int(natnat_animation_clock / NATNAT_INTRO_TALK_FRAME_TIME) % 2
		"intro_reveal":
			natnat_animation_clock += delta
			frame = int(natnat_animation_clock / NATNAT_INTRO_TALK_FRAME_TIME) % 2
			if natnat_animation_clock >= NATNAT_INTRO_REVEAL_DURATION:
				natnat_animation_state = "intro_fade"
				natnat_animation_clock = 0.0
				frame = 0
		"intro_fade":
			natnat_animation_clock += delta
			frame = int(natnat_animation_clock / NATNAT_INTRO_TALK_FRAME_TIME) % 2
			natnat.modulate = Color(
				1.0,
				1.0,
				1.0,
				clampf(1.0 - natnat_animation_clock / NATNAT_INTRO_FADE_DURATION, 0.0, 1.0)
			)
			if natnat_animation_clock >= NATNAT_INTRO_FADE_DURATION:
				natnat.visible = false
				natnat.modulate = Color.WHITE
				natnat.position = natnat_home_position
				natnat_animation_state = "idle"
				natnat_animation_clock = 0.0
				GameState.paused = false
		"idle_once":
			natnat_animation_clock += delta
			frame = mini(floori(natnat_animation_clock / NATNAT_IDLE_ONCE_FRAME_TIME), 3)
			if natnat_animation_clock >= NATNAT_IDLE_ONCE_FRAME_TIME * 4.0:
				natnat_animation_state = "idle"
				natnat_animation_clock = 0.0
				frame = 0
		"runner":
			natnat_animation_clock += delta
			frame_size = NATNAT_RUN_FRAME_SIZE
			frame = int(natnat_animation_clock / NATNAT_RUN_FRAME_TIME) % 4
	portrait.region_rect = Rect2(Vector2(frame * frame_size.x, 0.0), frame_size)
	_align_npc_sprite_to_floor(natnat, portrait)

func _update_optional_objectives(objective_type: String, amount: int) -> void:
	if level_data == null:
		return
	for optional in level_data.optional_objectives:
		if str(optional.get("type", "")) != objective_type:
			continue
		var optional_id := str(optional.get("id", ""))
		if optional_id.is_empty():
			continue
		var quest_id := StringName("optional_" + optional_id)
		if GameState.is_quest_complete(quest_id):
			continue
		var target := int(optional.get("target", 1))
		var progress := int(optional_objective_progress.get(optional_id, 0)) + amount
		optional_objective_progress[optional_id] = progress
		GameState.set_objective_progress(StringName(optional_id), progress)
		if progress >= target:
			GameState.complete_quest(quest_id)
			var reward := int(optional.get("reward_coins", 0))
			if reward > 0:
				GameState.coins += reward
				_show_purchase_notice("Bonus complete: %s (+%d coins)" % [
					str(optional.get("text", "Optional objective")),
					reward
				])
			else:
				_show_purchase_notice(
					"Bonus complete: %s" % str(optional.get("text", "Optional objective"))
				)
	update_hud()


func _physics_process(delta: float) -> void:
	# The boss-area thwomp plays while the arrival cutscene has the game paused.
	_update_camera_shake(delta)
	if GameState.paused:
		return
	_update_camera_lookahead(delta)


func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	match key_event.keycode:
		KEY_F6:
			_debug_camera_zoom_index = (_debug_camera_zoom_index + 1) % 2
			var zoom_value := 1.0 if _debug_camera_zoom_index == 0 else 1.25
			player_camera.zoom = Vector2.ONE * zoom_value
			player_camera.reset_physics_interpolation()
			get_viewport().set_input_as_handled()
		KEY_F7:
			get_tree().physics_interpolation = not get_tree().physics_interpolation
			get_viewport().set_input_as_handled()
		KEY_F8:
			player_camera.position_smoothing_enabled = not player_camera.position_smoothing_enabled
			get_viewport().set_input_as_handled()

func update_hud() -> void:
	if is_instance_valid(hud):
		if tutorial_mode:
			hud.text = "♥ %d/%d    Lives ∞    Milk %d/50    Dragon coins %d" % [GameState.hearts, GameState.max_hearts, GameState.milk, GameState.coins]
		else:
			hud.text = "♥ %d/%d    Lives %d    Milk %d/50    Dragon coins %d    Enemies %d/%d" % [GameState.hearts, GameState.max_hearts, GameState.lives, GameState.milk, GameState.coins, cleared, required]
	if is_instance_valid(objective):
		if tutorial_mode:
			if not is_instance_valid(tutorial_director) or not tutorial_director.has_method("objective_text"):
				objective.text = level_data.objective
			else:
				objective.text = tutorial_director.objective_text()
		elif level_data != null and level_data.has_boss:
			objective.text = "%s — %d HP" % [level_data.objective, int(boss_bar.value)]
		elif level_data != null and level_data.has_daddy:
			objective.text = level_data.objective
		elif level_data != null:
			objective.text = "%s — %d/%d" % [level_data.objective, cleared, required]
		if level_data != null and not level_data.optional_objectives.is_empty():
			var optional_texts: Array[String] = []
			for optional in level_data.optional_objectives:
				var optional_id := str(optional.get("id", ""))
				var target := int(optional.get("target", 1))
				var progress := int(optional_objective_progress.get(optional_id, 0))
				var complete := GameState.is_quest_complete(StringName("optional_" + optional_id))
				optional_texts.append(
					"%s — %s" % [
						str(optional.get("text", "Optional objective")),
						"Complete" if complete else ("%d/%d" % [progress, target])
					]
				)
			objective.text += "\nBonus: " + " | ".join(optional_texts)


func combat_feedback(
	world_position: Vector2,
	intensity: float,
	color: Color,
	particle_count: int
) -> void:
	_spawn_combat_particles(world_position, color, particle_count)
	_trigger_camera_shake(intensity)
	_trigger_hit_stop(intensity)


func spawn_dust(world_position: Vector2) -> void:
	_spawn_combat_particles(world_position, Color(0.72, 0.62, 0.48, 1.0), 7, 70.0, 0.26)


func spawn_player_effect(
	world_position: Vector2,
	color: Color,
	particle_count: int,
	velocity: float,
	lifetime: float
) -> void:
	_spawn_combat_particles(
		world_position,
		color,
		particle_count,
		velocity,
		lifetime,
	PLAYER_ATTACK_EFFECT_Z_INDEX
	)


func _spawn_combat_particles(
	world_position: Vector2,
	color: Color,
	particle_count: int,
	velocity: float = 260.0,
	lifetime: float = 0.42,
	effect_z_index: int = 10
) -> void:
	var particles := CPUParticles2D.new()
	particles.position = world_position
	particles.amount = particle_count
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 0.82
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 8.0
	particles.direction = Vector2(0.0, -1.0)
	particles.spread = 180.0
	particles.initial_velocity_min = velocity * 0.45
	particles.initial_velocity_max = velocity
	particles.gravity = Vector2(0.0, 520.0)
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 5.0
	particles.color = color
	particles.z_index = effect_z_index
	particles.finished.connect(particles.queue_free)
	actors.add_child(particles)
	particles.emitting = true


func _trigger_camera_shake(intensity: float, duration: float = 0.12) -> void:
	if GameSettings.reduced_flash or not GameSettings.screen_shake_enabled:
		return
	_camera_shake_duration = maxf(duration, 0.05)
	_camera_shake_time = _camera_shake_duration
	_camera_shake_strength = clampf(intensity * 18.0, 2.0, 14.0)


func _update_camera_shake(delta: float) -> void:
	if _camera_shake_time <= 0.0:
		player_camera.offset = Vector2.ZERO
		return
	_camera_shake_time = maxf(0.0, _camera_shake_time - delta)
	var shake := _camera_shake_strength * (_camera_shake_time / _camera_shake_duration)
	player_camera.offset = Vector2(
		randf_range(-shake, shake),
		randf_range(-shake, shake)
	)
	if _camera_shake_time <= 0.0:
		player_camera.offset = Vector2.ZERO


func _trigger_hit_stop(intensity: float) -> void:
	if _hit_stop_active:
		return
	_hit_stop_active = true
	Engine.time_scale = 0.08
	await get_tree().create_timer(
		clampf(intensity * 0.32, 0.04, 0.10),
		true,
		false,
		true
	).timeout
	if not is_inside_tree():
		Engine.time_scale = 1.0
		return
	Engine.time_scale = 1.0
	_hit_stop_active = false


func _exit_tree() -> void:
	Engine.time_scale = 1.0
func toggle_pause() -> void:
	GameState.paused = not GameState.paused
	$HUD/PausePanel.visible = GameState.paused
	if not GameState.paused:
		# Leaving the pause menu also leaves Settings, which is drawn over it.
		pause_settings.visible = false

## Settings from the pause menu is the same scene the main menu shows. The game
## stays paused and the pause panel stays behind it, so Back returns to pausing.
func _on_pause_settings_pressed() -> void:
	pause_settings.open()

func _on_pause_settings_closed() -> void:
	if GameState.paused:
		$HUD/PausePanel/Settings.grab_focus()

## Backs out of the pause-menu Settings without resuming the game.
func _close_pause_settings() -> void:
	pause_settings.close()
	get_viewport().set_input_as_handled()

func _on_touch_pause() -> void:
	if shop_panel.visible:
		_close_shop()
	else:
		toggle_pause()

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_menu_pressed() -> void:
	if tutorial_mode and is_instance_valid(tutorial_director):
		tutorial_director.restore_sandbox()
	GameState.paused = false
	get_tree().change_scene_to_file("res://menu.tscn")

func _on_retry_pressed() -> void:
	retry()

func _on_finish_pressed() -> void:
	if level_data != null and int(level_data.next_level) == 0:
		GameState.save_progress()
		get_tree().change_scene_to_file("res://results.tscn")
		return
	_complete_level()

func game_over() -> void:
	if tutorial_mode:
		# Infinite lives: the tutorial simply puts Baby Dragon back at the
		# current lesson instead of starting the life-loss / game-over flow.
		if is_instance_valid(tutorial_director):
			tutorial_director.on_player_defeated()
		return
	if _game_over_active:
		return
	_game_over_active = true
	level_builder.cancel_bridge_encounters()
	GameState.record_death()
	var can_retry := GameState.consume_life()
	GameState.paused = false
	# Any burning ring goes out with Baby Dragon.
	if is_instance_valid(boss_actor) and boss_actor.has_method("stop_boss_ring"):
		boss_actor.call("stop_boss_ring")
	await player.play_life_loss_animation()
	if not can_retry:
		player.disable_for_game_over()
	await death_transition.call("fade_to_black", LIFE_LOSS_FADE_TO_BLACK_DURATION)
	GameState.save_progress()
	if can_retry:
		await death_transition.call("reload_current_scene_and_fade_in", CHECKPOINT_FADE_IN_DURATION)
		return
	_show_game_over()
	await death_transition.call("fade_from_black", CHECKPOINT_FADE_IN_DURATION)


func _show_game_over() -> void:
	GameState.paused = true
	player.disable_for_game_over()
	$HUD/GameOver.visible = true

func retry() -> void:
	GameState.prepare_checkpoint_retry()
	player.restore_after_game_over()
	$HUD/GameOver.visible = false
	GameState.save_progress()
	await death_transition.call("fade_to_black", GAME_OVER_RETRY_FADE_DURATION)
	GameState.paused = false
	await death_transition.call("reload_current_scene_and_fade_in", CHECKPOINT_FADE_IN_DURATION)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("gear"):
		var key_event := event as InputEventKey
		if key_event == null or not key_event.echo:
			_toggle_gear_screen()
			get_viewport().set_input_as_handled()
	# Remember which device the player last touched so prompts can name the
	# right button, including rebound keys.
	if event is InputEventKey:
		_last_input_device = "keyboard"
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_last_input_device = "gamepad"
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_input_device = "touch"


func _toggle_gear_screen() -> void:
	if is_instance_valid(gear_screen):
		gear_screen.call("close")
		return
	if (
		GameState.paused
		or shop_panel.visible
		or story_card.visible
		or pause_settings.visible
		or $HUD/GameOver.visible
	):
		return
	_open_gear_screen()


func _unhandled_input(event: InputEvent) -> void:
	if debug_controller.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if pause_settings.visible:
			_close_pause_settings()
			return
		if boss_arena_state == BOSS_ARENA_CUTSCENE and story_card.visible:
			_skip_boss_cutscene()
			get_viewport().set_input_as_handled()
			return
		if shop_panel.visible:
			_close_shop()
			get_viewport().set_input_as_handled()
			return
		toggle_pause()
