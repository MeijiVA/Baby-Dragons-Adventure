extends Node2D

const ENEMY := preload("res://enemy.tscn")
const CAGE_ART := preload("res://assets/characters/Four-Frame Chibi Cage Expressions.png")
const DADDY_IDLE := preload("res://assets/characters/Daddy_Dragon_Idle_SpriteStrip.png")
const DADDY_WALK := preload("res://assets/characters/Daddy_Dragon_Walk_SpriteStrip.png")
const DADDY_RUN := preload("res://assets/characters/Daddy_Dragon_Run_SpriteStrip.png")
const DADDY_RESCUED := preload("res://assets/characters/Daddy_Dragon_Rescued_SpriteStrip.png")
const THORN_ART := preload("res://assets/backgrounds/forest_thorns.png")
const STORY_NPCS := preload("res://assets/characters/story_npcs.png")
const SHOP_STALL_ART := preload("res://assets/characters/ate_mj_shop_stall.png")
const DIALOGUE_RESOURCE := preload("res://dialogue_resource.gd")
const COMBAT_UPGRADE_RESOURCES: Array[Resource] = [
	preload("res://combat_upgrades/charged_melee.tres"),
	preload("res://combat_upgrades/multi_shot.tres"),
	preload("res://combat_upgrades/dash_boost.tres")
]
const BACKGROUND_Y := 333.0
const BACKGROUND_SCALE_X := 0.72
const BACKGROUND_SCALE_Y := 1.45
const BACKGROUND_BLEND := 0.12
const CAMERA_LOOK_AHEAD_DISTANCE := 92.0
const CAMERA_LOOK_AHEAD_RESPONSE := 420.0
const DIALOGUE_BASE_CHARS_PER_SECOND := 42.0
const DIALOGUE_BASE_FONT_SIZE := 20
@export var blockout_test_mode := false
@onready var player: CharacterBody2D = $Player
@onready var player_camera: Camera2D = $Player/Camera2D
@onready var actors: Node2D = $Actors
@onready var hud: Label = $HUD/Stats
@onready var notice: Label = $HUD/Notice
@onready var boss_bar: ProgressBar = $HUD/BossHealth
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
@onready var objective: Label = $HUD/Objective
@onready var tutorial_panel: Panel = $HUD/TutorialPanel
@onready var tutorial_text: Label = $HUD/TutorialPanel/Text
@onready var tutorial_close: Button = $HUD/TutorialPanel/Close
@onready var story_card: Panel = $HUD/StoryCard
@onready var story_card_title: Label = $HUD/StoryCard/Title
@onready var story_card_text: Label = $HUD/StoryCard/Text
@onready var story_card_close: Button = $HUD/StoryCard/Close
@onready var debug_controller: Node = $DebugController
@onready var level_builder: Node = $LevelBuilder
var required := 0
var cleared := 0
var level_length := 0.0
var checkpoint_x := 0.0
var hazard_count := 0
var shop_position := Vector2(-10000, -10000)
var daddy_rescued := false
var daddy_actor: AnimatedSprite2D
var story_npc_actors: Dictionary = {}
var escaping_npc: Node2D
var escaping_npc_name := ""
var escaping_npc_clock := 0.0
var escaping_npc_base_y := 0.0
var boss_defeat_transition_started := false
var boss_camera_center_x := 0.0
var boss_camera_active := false
var _game_over_active := false
var _level_completion_started := false
var boss_intro_seen := false
var level_data: LevelData
var optional_objective_progress: Dictionary = {}
var _dialogue_queue: Array[DialogueResource] = []
var _active_dialogue: DialogueResource
var _dialogue_reveal_progress := 0.0
var _hit_stop_active := false
var _camera_shake_time := 0.0
var _camera_shake_strength := 0.0

func _ready() -> void:
	GameState.paused = false
	$HUD/PausePanel/Resume.pressed.connect(_on_resume_pressed)
	$HUD/PausePanel/Menu.pressed.connect(_on_menu_pressed)
	$HUD/GameOver/Retry.pressed.connect(_on_retry_pressed)
	$HUD/GameOver/Menu.pressed.connect(_on_menu_pressed)
	$Rescue/Finish.pressed.connect(_on_finish_pressed)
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
	player.add_to_group("player")
	player.changed.connect(update_hud)
	player.defeated.connect(game_over)
	$Floor/CollisionShape2D.set_deferred("disabled", true)
	$Floor/GroundVisual.visible = false
	level_data = _find_level_data(GameState.level)
	if level_data == null:
		push_error("No LevelData resource found for level order %d." % GameState.level)
		return
	blockout_test_mode = GameSettings.blockout_testing_mode
	_configure_blockout_test_mode()
	level_builder.setup(self, level_data)
	level_builder.blockout_test_mode = blockout_test_mode
	debug_controller.setup(self)
	setup_level()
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
		_show_game_over()

func setup_level() -> void:
	GameState.level = level_data.level_order
	GameState.begin_level_stats(level_data.level_order)
	GameState.hearts = GameState.max_hearts
	_level_completion_started = false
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
	$HUD/Title.text = level_data.level_name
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
				route_surface_y(level_data.npc_x) - 116.0
			),
			level_data.npc_cell
		)
	if level_data.has_boss:
		spawn_enemy(
			Vector2(
				level_data.boss_x,
				route_surface_y(level_data.boss_x) - 48.0
			),
			level_data.boss_hp,
			true
		)
		level_builder.build_boss_arena(
			level_data.boss_x,
			route_surface_y(level_data.boss_x),
			level_data.boss_arena_platforms
		)
		boss_camera_center_x = level_data.boss_x
		boss_camera_active = false
	if level_data.has_daddy:
		$Rescue.visible = false
		$Rescue/Message.text = level_data.rescue_message
		spawn_daddy_prison()
	for marker in level_data.markers:
		add_level_marker(float(marker.get("x", 0.0)), str(marker.get("text", "")))
	build_platform_route()
	_spawn_hidden_coin_cache()
	spawn_route_hazards()
	$Goal.position = Vector2(level_length, route_surface_y(level_length))
	_add_goal_pole()
	$HUD/Stats.text = ""
	$HUD/Notice.text = ""
	$OriginalForest.visible = false
	if not blockout_test_mode:
		var continuation_textures: Array[Texture2D] = []
		for background_path in level_data.background_paths:
			continuation_textures.append(load(background_path) as Texture2D)
		_add_parallax_layer(continuation_textures[0])
		var background_x := -continuation_textures[0].get_width() * BACKGROUND_SCALE_X
		var continuation_index := 0
		while background_x < level_length + 1400.0:
			var continuation: Texture2D = continuation_textures[continuation_index % continuation_textures.size()]
			var tile_width := continuation.get_width() * BACKGROUND_SCALE_X
			var overlap := tile_width * BACKGROUND_BLEND
			var tile := Sprite2D.new()
			tile.texture = continuation
			tile.position = Vector2(background_x + tile_width * 0.5, BACKGROUND_Y)
			tile.scale = Vector2(BACKGROUND_SCALE_X, BACKGROUND_SCALE_Y)
			tile.material = _make_background_material(BACKGROUND_BLEND, BACKGROUND_BLEND)
			tile.z_index = -10
			add_child(tile)
			background_x += tile_width - overlap
			continuation_index += 1


func _configure_blockout_test_mode() -> void:
	$Backdrop.visible = blockout_test_mode
	$OriginalForest.visible = false
	$Background.visible = false
	$Forest.visible = false
	$Scenery.visible = false
	if blockout_test_mode:
		$Backdrop.position = Vector2(-1000.0, -1000.0)
		$Backdrop.size = Vector2(level_data.route_length + 2000.0, 3000.0)
	player.set_blockout_test_mode(blockout_test_mode)


func _add_parallax_layer(texture: Texture2D) -> void:
	var parallax := Parallax2D.new()
	parallax.name = "FarParallax"
	parallax.scroll_scale = Vector2(0.34, 0.62)
	var scale_x := BACKGROUND_SCALE_X * 0.78
	var scale_y := BACKGROUND_SCALE_Y * 0.70
	var repeat_width := texture.get_width() * scale_x
	parallax.repeat_size = Vector2(repeat_width, 0.0)
	parallax.repeat_times = 8
	parallax.z_index = -9
	var layer_sprite := Sprite2D.new()
	layer_sprite.texture = texture
	layer_sprite.position = Vector2(repeat_width * 0.5, BACKGROUND_Y - 36.0)
	layer_sprite.scale = Vector2(scale_x, scale_y)
	layer_sprite.modulate = Color(0.68, 0.78, 0.92, 0.28)
	parallax.add_child(layer_sprite)
	add_child(parallax)

func _make_background_material(fade_in: float, fade_out: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
	shader_type canvas_item;
	uniform float fade_in = 0.0;
	uniform float fade_out = 0.0;
	void fragment() {
		vec4 color = texture(TEXTURE, UV) * COLOR;
		float left_alpha = fade_in > 0.0 ? smoothstep(0.0, fade_in, UV.x) : 1.0;
		float right_alpha = fade_out > 0.0 ? 1.0 - smoothstep(1.0 - fade_out, 1.0, UV.x) : 1.0;
		color.a *= left_alpha * right_alpha;
		COLOR = color;
	}
	"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("fade_in", fade_in)
	material.set_shader_parameter("fade_out", fade_out)
	return material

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

func add_platform(center_x: float, top_y: float, width: float, height: float, tint: Color) -> StaticBody2D:
	return level_builder.add_platform(center_x, top_y, width, height, tint)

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
	if absf(world_x - shop_position.x) < 420.0:
		return true
	for npc in story_npc_actors.values():
		if is_instance_valid(npc) and absf(world_x - npc.global_position.x) < 360.0:
			return true
	return false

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
	var hazard := Area2D.new()
	hazard.add_to_group("spike_hazards")
	# Keep the hazard origin on the platform surface so both art and hitbox share a clear ground anchor.
	hazard.position = Vector2(x, y)
	hazard.collision_layer = 0
	hazard.collision_mask = 1
	var warning_glow := Polygon2D.new()
	var glow_points := PackedVector2Array()
	for point_index in range(16):
		var angle := TAU * float(point_index) / 16.0
		glow_points.append(Vector2(cos(angle) * 49.0, sin(angle) * 11.0))
	warning_glow.polygon = glow_points
	warning_glow.position = Vector2(0, -4)
	warning_glow.color = Color(1.0, 0.24, 0.05, 0.62)
	warning_glow.z_index = 0
	warning_glow.visible = not blockout_test_mode
	hazard.add_child(warning_glow)
	var visual := Sprite2D.new()
	visual.texture = THORN_ART
	visual.visible = not blockout_test_mode
	visual.region_enabled = true
	visual.region_rect = Rect2(460, 45, 620, 840)
	visual.scale = Vector2(0.12, 0.12)
	# The cropped art's grass line is 35.5 units below the sprite center.
	visual.position.y = -35.5
	visual.z_index = 1
	hazard.add_child(visual)
	if blockout_test_mode:
		var hitbox_block := Polygon2D.new()
		hitbox_block.name = "BlockoutHazardHitbox"
		hitbox_block.position = Vector2(0.0, -25.0)
		hitbox_block.polygon = PackedVector2Array([
			Vector2(-32.0, -25.0),
			Vector2(32.0, -25.0),
			Vector2(32.0, 25.0),
			Vector2(-32.0, 25.0)
		])
		hitbox_block.color = Color(1.0, 0.16, 0.12, 0.82)
		hitbox_block.z_index = 1
		hazard.add_child(hitbox_block)
	var warning_sign := Node2D.new()
	warning_sign.position = Vector2(0, -126)
	warning_sign.z_index = 2
	warning_sign.visible = not blockout_test_mode
	var sign_border := Polygon2D.new()
	sign_border.polygon = PackedVector2Array([Vector2(0, -22), Vector2(25, 18), Vector2(-25, 18)])
	sign_border.color = Color(0.47, 0.07, 0.04, 1.0)
	warning_sign.add_child(sign_border)
	var sign_face := Polygon2D.new()
	sign_face.polygon = PackedVector2Array([Vector2(0, -16), Vector2(18, 13), Vector2(-18, 13)])
	sign_face.color = Color(1.0, 0.78, 0.08, 1.0)
	warning_sign.add_child(sign_face)
	var warning_mark := Label.new()
	warning_mark.text = "!"
	warning_mark.position = Vector2(-10, -8)
	warning_mark.size = Vector2(20, 26)
	warning_mark.add_theme_font_size_override("font_size", 22)
	warning_mark.add_theme_color_override("font_color", Color(0.28, 0.06, 0.03, 1.0))
	warning_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warning_sign.add_child(warning_mark)
	hazard.add_child(warning_sign)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(64, 50)
	collision.position.y = -25.0
	collision.shape = shape
	hazard.add_child(collision)
	hazard.body_entered.connect(_on_hazard_body.bind(hazard))
	actors.add_child(hazard)

func _on_hazard_body(body: Node2D, hazard: Area2D) -> void:
	if body.is_in_group("player") and body.has_method("hit_by_hazard"):
		body.hit_by_hazard(hazard.global_position, false)

func find_nearest_safe_position(origin: Vector2) -> Vector2:
	return level_builder.find_nearest_safe_position(origin)

func spawn_enemy(
	at: Vector2,
	hp: int,
	is_boss: bool,
	spider_variant: int = 0,
	counts_for_clear: bool = true,
	is_test_spawn: bool = false,
	persistent_id: StringName = &""
) -> void:
	var e = ENEMY.instantiate()
	e.position = at
	e.hp = maxi(1, roundi(float(hp) * GameSettings.enemy_health_multiplier()))
	e.boss = is_boss
	e.spider_variant = spider_variant
	e.debug_test_spawn = is_test_spawn
	e.blockout_test_mode = blockout_test_mode
	e.patrol = not is_boss
	if is_test_spawn:
		e.add_to_group("debug_spawned")
	if counts_for_clear:
		e.defeated.connect(on_enemy_defeated.bind(persistent_id))
	if is_boss:
		e.health_changed.connect(_on_boss_health)
	actors.add_child(e)

func spawn_coin(at: Vector2, coin_id: StringName) -> void:
	if GameState.has_collected_coin(coin_id):
		return
	var c := Area2D.new()
	c.position = at
	c.set_meta("coin_id", coin_id)
	c.add_to_group("coins")
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([Vector2(0,-30),Vector2(22,-14),Vector2(22,14),Vector2(0,30),Vector2(-22,14),Vector2(-22,-14)])
	visual.color = Color(1,0.78,0.12)
	c.add_child(visual)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 40
	shape.shape = circle
	c.add_child(shape)
	c.body_entered.connect(_on_coin_body.bind(c))
	actors.add_child(c)


func spawn_secret_collectible(at: Vector2, secret_id: StringName) -> void:
	var collectible := Area2D.new()
	collectible.name = "SecretScale_%s" % str(secret_id)
	collectible.position = at
	collectible.collision_layer = 0
	collectible.collision_mask = 1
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
	outer.color = Color(0.25, 0.88, 1.0, 1.0)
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
	notice.text = "Secret Dragon Scale found! (+4 coins)"
	AudioManager.play_sfx("coin")
	GameState.save_progress()
	collectible.queue_free()
	update_hud()

func spawn_shop(at: Vector2) -> void:
	var shop := Area2D.new()
	shop.position = at
	var stall := Sprite2D.new()
	stall.name = "ShopStall"
	stall.texture = SHOP_STALL_ART
	stall.position = Vector2(0, -32)
	stall.scale = Vector2(0.34, 0.34)
	shop.add_child(stall)
	var label := Label.new()
	label.text = "Shop\nPress %s" % InputSettings.binding_label("interact")
	label.position = Vector2(-48, -132)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
	shop.add_child(label)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 90
	shape.shape = circle
	shop.add_child(shape)
	shop.body_entered.connect(_on_shop_body)
	actors.add_child(shop)
	spawn_story_npc("Ate MJ", Vector2(at.x - 400.0, route_surface_y(at.x) - 116.0), 0)

func spawn_story_npc(character_name: String, at: Vector2, cell: int) -> void:
	var npc := Node2D.new()
	npc.name = character_name.replace(" ", "")
	npc.position = at
	npc.z_index = 1
	var portrait := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = STORY_NPCS
	atlas.region = Rect2(cell * 724.0, 0.0, 724.0, 724.0)
	atlas.filter_clip = true
	portrait.texture = atlas
	portrait.scale = Vector2(0.32, 0.32)
	portrait.name = "Portrait"
	npc.add_child(portrait)
	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = character_name
	name_label.position = Vector2(-110.0, -245.0)
	name_label.size = Vector2(220.0, 32.0)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 26)
	name_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
	npc.add_child(name_label)
	actors.add_child(npc)
	story_npc_actors[character_name] = npc

func spawn_daddy_prison() -> void:
	var cage := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = CAGE_ART
	atlas.region = Rect2(0, 0, 543, 724)
	atlas.filter_clip = true
	cage.texture = atlas
	cage.scale = Vector2(0.46, 0.46)
	var cage_x := level_length - 620.0
	cage.position = Vector2(cage_x, route_surface_y(cage_x) - 166.0)
	cage.name = "DaddyCage"
	add_child(cage)

func create_animation(frames: SpriteFrames, animation_name: String, texture: Texture2D, frame_count: int, fps: float, looping: bool) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looping)
	var frame_width := float(texture.get_width()) / frame_count
	for i in range(frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(frame_width * i, 0, frame_width, texture.get_height())
		atlas.filter_clip = true
		frames.add_frame(animation_name, atlas)

func show_rescued_daddy() -> void:
	var cage := get_node_or_null("DaddyCage")
	if cage:
		cage.visible = false
	if daddy_actor == null:
		daddy_actor = AnimatedSprite2D.new()
		daddy_actor.name = "DaddyDragon"
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		create_animation(frames, "idle", DADDY_IDLE, 4, 4.0, true)
		create_animation(frames, "walk", DADDY_WALK, 6, 8.0, true)
		create_animation(frames, "run", DADDY_RUN, 6, 10.0, true)
		create_animation(frames, "rescued", DADDY_RESCUED, 4, 5.0, false)
		daddy_actor.sprite_frames = frames
		daddy_actor.scale = Vector2(1.1, 1.1)
		daddy_actor.animation_finished.connect(_on_daddy_animation_finished)
		add_child(daddy_actor)
	daddy_actor.position = Vector2(player.position.x + 180.0, player.position.y - 120.0)
	daddy_actor.play("rescued")

func _on_daddy_animation_finished() -> void:
	if daddy_actor and daddy_actor.animation == "rescued":
		daddy_actor.play("idle")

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
		notice.text = "Ate MJ: press %s / Interact to browse upgrades and milk refills." % (
			InputSettings.binding_label("interact")
		)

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
		"Wind Boots",
		GameState.boots_cost,
		GameState.boots_purchased,
		recommended_item == &"boots"
	)
	_configure_shop_button(
		shop_wing_boost,
		&"wing_boost",
		"Wing Boost",
		GameState.WING_BOOST_COST,
		GameState.wing_boost_purchased,
		recommended_item == &"wing_boost"
	)
	_configure_shop_button(
		shop_wall_grips,
		&"wall_grips",
		"Wall Grips",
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
		button.add_theme_color_override("font_color", Color(1.0, 0.86, 0.46))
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

func _purchase_shop_refill() -> void:
	if GameState.refill():
		notice.text = "Ate MJ refilled the bottle. Milk: 50."
		AudioManager.play_sfx("shop")
		_close_shop()
		GameState.save_progress()
	else:
		notice.text = (
			"Ate MJ: the bottle is already full."
			if GameState.milk >= 50
			else "Ate MJ's refill costs 2 dragon coins."
		)
		_update_shop_ui()
	update_hud()

func _purchase_boots() -> void:
	if GameState.buy_boots():
		notice.text = "Ate MJ gave Baby Dragon Wind Boots. Sprint and jump height increased."
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		notice.text = (
			"Wind Boots are already owned."
			if GameState.boots_purchased
			else (
				"Wind Boots unlock in Stage %d." % GameState.shop_item_unlock_stage(&"boots")
				if not GameState.can_access_shop_item(&"boots")
				else "Wind Boots cost %d Dragon Coins." % GameState.boots_cost
			)
		)
	_update_shop_ui()
	update_hud()


func _purchase_wing_boost() -> void:
	if GameState.buy_wing_boost():
		notice.text = "Wing Boost unlocked. Hold Jump while falling to glide."
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		notice.text = (
			"Wing Boost is already owned."
			if GameState.wing_boost_purchased
			else (
				"Wing Boost unlocks in Stage %d." % GameState.shop_item_unlock_stage(&"wing_boost")
				if not GameState.can_access_shop_item(&"wing_boost")
				else "Wing Boost costs %d Dragon Coins." % GameState.WING_BOOST_COST
			)
		)
	_update_shop_ui()
	update_hud()


func _purchase_wall_grips() -> void:
	if GameState.buy_wall_grips():
		notice.text = "Wall Grips unlocked. Hold toward a wall to cling and press Jump to kick off."
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		notice.text = (
			"Wall Grips are already owned."
			if GameState.wall_grips_purchased
			else (
				"Wall Grips unlock in Stage %d." % GameState.shop_item_unlock_stage(&"wall_grips")
				if not GameState.can_access_shop_item(&"wall_grips")
				else "Wall Grips cost %d Dragon Coins." % GameState.WALL_GRIPS_COST
			)
		)
	_update_shop_ui()
	update_hud()


func _purchase_heart_container() -> void:
	if GameState.buy_heart_container():
		notice.text = "Heart Container purchased. Maximum health: %d hearts." % GameState.max_hearts
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		notice.text = (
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
		notice.text = "%s unlocked." % upgrade.display_name
		AudioManager.play_sfx("shop")
		GameState.save_progress()
	else:
		notice.text = (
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
	if GameState.has_story_flag(intro_flag):
		return
	queue_dialogue(DIALOGUE_RESOURCE.create(
		level_data.intro_title,
		level_data.intro_message,
		intro_flag
	))


func show_story_card(title: String, message: String) -> void:
	queue_dialogue(DIALOGUE_RESOURCE.create(title, message))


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
	GameState.paused = true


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
		GameState.paused = false
	else:
		_show_next_dialogue()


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
		&"natnat_escape":
			_start_story_npc_escape("Kuya Natnat")
		&"dion_escape":
			_start_story_npc_escape("Kuya Dion")


func _show_boss_intro() -> void:
	if (
		boss_intro_seen
		or not level_data.has_boss
		or GameState.has_story_flag(level_data.boss_intro_flag)
	):
		return
	boss_intro_seen = true
	AudioManager.play_sfx("boss_intro")
	queue_dialogue(DIALOGUE_RESOURCE.create(
		level_data.boss_intro_speaker,
		level_data.boss_intro_text,
		level_data.boss_intro_flag
	))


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
		await get_tree().create_timer(1.4).timeout
		if not is_inside_tree() or GameState.level != level_data.level_order:
			return
		_complete_level()
	elif cleared >= required:
		notice.text = level_data.encounter_clear_notice
		if not level_data.encounter_clear_speaker.is_empty():
			queue_dialogue(DIALOGUE_RESOURCE.create(
				level_data.encounter_clear_speaker,
				level_data.encounter_clear_text,
				StringName("%s_encounter_cleared" % level_data.level_id),
				level_data.encounter_clear_quest,
				true,
				level_data.encounter_clear_reaction
			))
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
	_update_dialogue_reveal(_delta)
	if GameState.paused:
		return
	GameState.advance_play_time(_delta)
	_update_camera_lookahead(_delta)
	_update_camera_shake(_delta)
	_update_boss_camera()
	_update_story_npc_escape(_delta)
	if level_data.has_daddy and daddy_rescued and daddy_actor:
		# Let the rescue celebration finish before switching to follow locomotion.
		if daddy_actor.animation != "rescued":
			var daddy_target := player.position + Vector2(-200.0, -120.0)
			var before := daddy_actor.position
			daddy_actor.position = daddy_actor.position.move_toward(daddy_target, 190.0 * _delta)
			var follow_delta := daddy_actor.position.x - before.x
			if absf(follow_delta) > 0.1:
				daddy_actor.flip_h = follow_delta < 0.0
				var motion := "run" if absf(follow_delta) / maxf(_delta, 0.001) > 120.0 else "walk"
				if daddy_actor.animation != motion:
					daddy_actor.play(motion)
			elif daddy_actor.animation != "idle":
				daddy_actor.play("idle")
	if Input.is_action_just_pressed("interact"):
		if shop_panel.visible:
			_purchase_shop_refill()
		elif level_data.has_shop and player.global_position.distance_to(shop_position) < 290:
			_open_shop()
		elif _show_near_story_npc_dialogue():
			pass
		elif (
			level_data.has_daddy
			and not daddy_rescued
			and player.global_position.x >= level_length - 320
		):
			daddy_rescued = true
			AudioManager.play_sfx("cage_release")
			show_rescued_daddy()
			$Rescue.visible = true
			$Rescue/Message.text = "Daddy Dragon is rescued. Baby Dragon and Daddy return to reunite with their family."
			$Rescue/Finish.visible = true
			queue_dialogue(DIALOGUE_RESOURCE.create(
				"Daddy Dragon",
				"Baby Dragon, you found me! Let's return to Mommy and the family.",
				&"daddy_rescue_dialogue_seen",
				&"daddy_rescue",
				true
			))
		elif level_data.has_daddy and not daddy_rescued:
			notice.text = "Follow the castle passage to find Daddy Dragon."
		update_hud()
	if level_data.has_daddy and player.global_position.x >= level_length - 320:
		if not daddy_rescued:
			$Rescue.visible = true
			$Rescue/Message.text = level_data.rescue_message
	if level_data.has_daddy and daddy_rescued and Input.is_action_just_pressed("ui_accept"):
		$Rescue/Message.text = "Happy Family Reunion!"
		$Rescue/Finish.visible = true
	if player.position.x >= $Goal.position.x:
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

func _update_boss_camera() -> void:
	if not level_data.has_boss:
		return
	var near_boss := absf(player.global_position.x - boss_camera_center_x) < 900.0
	if near_boss and not boss_camera_active:
		_show_boss_intro()
		player_camera.limit_left = int(boss_camera_center_x - 520.0)
		player_camera.limit_right = int(boss_camera_center_x + 520.0)
		player_camera.limit_top = -1000
		player_camera.limit_bottom = 900
		player_camera.limit_smoothed = true
		boss_camera_active = true
	elif not near_boss and boss_camera_active:
		player_camera.limit_left = -10000000
		player_camera.limit_right = 10000000
		boss_camera_active = false


func _update_camera_lookahead(delta: float) -> void:
	var target_offset := 0.0
	if not boss_camera_active:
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

func _update_story_npc_escape(delta: float) -> void:
	if not is_instance_valid(escaping_npc):
		return
	escaping_npc_clock += delta
	var bounce := absf(sin(escaping_npc_clock * 18.0))
	escaping_npc.position.x += 280.0 * delta
	escaping_npc.position.y = escaping_npc_base_y - bounce * 10.0
	var portrait := escaping_npc.get_node("Portrait") as Sprite2D
	portrait.rotation = sin(escaping_npc_clock * 18.0) * 0.035
	portrait.scale = Vector2(0.32 * (1.0 + bounce * 0.025), 0.32 * (1.0 - bounce * 0.025))
	if escaping_npc_clock >= 2.8:
		story_npc_actors.erase(escaping_npc_name)
		escaping_npc.queue_free()
		escaping_npc = null
		escaping_npc_name = ""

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
				notice.text = "Bonus complete: %s (+%d coins)" % [
					str(optional.get("text", "Optional objective")),
					reward
				]
			else:
				notice.text = "Bonus complete: %s" % str(optional.get("text", "Optional objective"))
	update_hud()

func update_hud() -> void:
	if is_instance_valid(hud):
		hud.text = "♥ %d/%d    Lives %d    Milk %d/50    Dragon coins %d    Enemies %d/%d" % [GameState.hearts, GameState.max_hearts, GameState.lives, GameState.milk, GameState.coins, cleared, required]
	if is_instance_valid(objective):
		if level_data != null and level_data.has_boss:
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
	position: Vector2,
	intensity: float,
	color: Color,
	particle_count: int
) -> void:
	_spawn_combat_particles(position, color, particle_count)
	_trigger_camera_shake(intensity)
	_trigger_hit_stop(intensity)


func spawn_dust(position: Vector2) -> void:
	_spawn_combat_particles(position, Color(0.72, 0.62, 0.48, 1.0), 7, 70.0, 0.26)


func spawn_player_effect(
	position: Vector2,
	color: Color,
	particle_count: int,
	velocity: float,
	lifetime: float
) -> void:
	_spawn_combat_particles(position, color, particle_count, velocity, lifetime)


func _spawn_combat_particles(
	position: Vector2,
	color: Color,
	particle_count: int,
	velocity: float = 260.0,
	lifetime: float = 0.42
) -> void:
	var particles := CPUParticles2D.new()
	particles.position = position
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
	particles.z_index = 10
	particles.finished.connect(particles.queue_free)
	actors.add_child(particles)
	particles.emitting = true


func _trigger_camera_shake(intensity: float) -> void:
	if GameSettings.reduced_flash or not GameSettings.screen_shake_enabled:
		return
	_camera_shake_time = 0.12
	_camera_shake_strength = clampf(intensity * 18.0, 2.0, 12.0)


func _update_camera_shake(delta: float) -> void:
	if _camera_shake_time <= 0.0:
		player_camera.offset = Vector2.ZERO
		return
	_camera_shake_time = maxf(0.0, _camera_shake_time - delta)
	var shake := _camera_shake_strength * (_camera_shake_time / 0.12)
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

func _on_touch_pause() -> void:
	if shop_panel.visible:
		_close_shop()
	else:
		toggle_pause()

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_menu_pressed() -> void:
	GameState.paused = false
	get_tree().change_scene_to_file("res://menu.tscn")

func _on_retry_pressed() -> void:
	retry()

func _on_finish_pressed() -> void:
	_complete_level()

func game_over() -> void:
	if _game_over_active:
		return
	_game_over_active = true
	GameState.record_death()
	var can_retry := GameState.consume_life()
	GameState.paused = false
	await player.play_life_loss_animation()
	GameState.save_progress()
	if can_retry:
		get_tree().reload_current_scene()
		return
	_show_game_over()


func _show_game_over() -> void:
	GameState.paused = true
	$HUD/GameOver.visible = true

func retry() -> void:
	GameState.prepare_checkpoint_retry()
	GameState.paused = false
	GameState.save_progress()
	get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	if debug_controller.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if shop_panel.visible:
			_close_shop()
			get_viewport().set_input_as_handled()
			return
		toggle_pause()

