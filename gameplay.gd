extends Node2D

const ENEMY := preload("res://enemy.tscn")
const CAGE_ART := preload("res://assets/characters/Four-Frame Chibi Cage Expressions.png")
const DADDY_IDLE := preload("res://assets/characters/Daddy_Dragon_Idle_SpriteStrip.png")
const DADDY_WALK := preload("res://assets/characters/Daddy_Dragon_Walk_SpriteStrip.png")
const DADDY_RUN := preload("res://assets/characters/Daddy_Dragon_Run_SpriteStrip.png")
const DADDY_RESCUED := preload("res://assets/characters/Daddy_Dragon_Rescued_SpriteStrip.png")
const AREA_BACKGROUND_SETS := [
	[
		preload("res://assets/backgrounds/areas/natnat_forest_01.jpg"),
		preload("res://assets/backgrounds/areas/natnat_forest_02.jpg"),
		preload("res://assets/backgrounds/areas/natnat_forest_03.jpg"),
		preload("res://assets/backgrounds/areas/natnat_forest_04.jpg"),
		preload("res://assets/backgrounds/areas/natnat_forest_05.jpg"),
		preload("res://assets/backgrounds/areas/natnat_forest_06.jpg")
	],
	[
		preload("res://assets/backgrounds/areas/dion_village_01.jpg"),
		preload("res://assets/backgrounds/areas/dion_village_02.jpg"),
		preload("res://assets/backgrounds/areas/dion_village_03.jpg"),
		preload("res://assets/backgrounds/areas/dion_village_04.jpg"),
		preload("res://assets/backgrounds/areas/dion_village_05.jpg"),
		preload("res://assets/backgrounds/areas/dion_village_06.jpg")
	],
	[
		preload("res://assets/backgrounds/areas/dragon_lady_mountain_castle_01.jpg"),
		preload("res://assets/backgrounds/areas/dragon_lady_mountain_castle_02.jpg"),
		preload("res://assets/backgrounds/areas/dragon_lady_mountain_castle_03.jpg"),
		preload("res://assets/backgrounds/areas/dragon_lady_mountain_castle_04.jpg"),
		preload("res://assets/backgrounds/areas/dragon_lady_mountain_castle_05.jpg"),
		preload("res://assets/backgrounds/areas/dragon_lady_mountain_castle_06.jpg")
	],
	[
		preload("res://assets/backgrounds/areas/daddys_castle_prison_01.jpg"),
		preload("res://assets/backgrounds/areas/daddys_castle_prison_02.jpg"),
		preload("res://assets/backgrounds/areas/daddys_castle_prison_03.jpg"),
		preload("res://assets/backgrounds/areas/daddys_castle_prison_04.jpg"),
		preload("res://assets/backgrounds/areas/daddys_castle_prison_05.jpg"),
		preload("res://assets/backgrounds/areas/daddys_castle_prison_06.jpg")
	]
]
const THORN_ART := preload("res://assets/backgrounds/forest_thorns.png")
const STORY_NPCS := preload("res://assets/characters/story_npcs.png")
const SHOP_STALL_ART := preload("res://assets/characters/ate_mj_shop_stall.png")
const DIALOGUE_RESOURCE := preload("res://dialogue_resource.gd")
const BACKGROUND_Y := 333.0
const BACKGROUND_SCALE_X := 0.72
const BACKGROUND_SCALE_Y := 1.45
const BACKGROUND_BLEND := 0.12
const LEVEL_NAMES := ["", "Kuya Natnat's Area", "Kuya Dion's Area", "Dragon Lady's Dark Castle", "Daddy's Rescue"]
@onready var player: CharacterBody2D = $Player
@onready var player_camera: Camera2D = $Player/Camera2D
@onready var actors: Node2D = $Actors
@onready var hud: Label = $HUD/Stats
@onready var notice: Label = $HUD/Notice
@onready var boss_bar: ProgressBar = $HUD/BossHealth
@onready var shop_panel: Panel = $HUD/ShopPanel
@onready var shop_balance: Label = $HUD/ShopPanel/Balance
@onready var shop_buy: Button = $HUD/ShopPanel/Buy
@onready var shop_boots: Button = $HUD/ShopPanel/BuyBoots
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
var boss_intro_seen := false
var _dialogue_queue: Array[DialogueResource] = []
var _active_dialogue: DialogueResource
var _hit_stop_active := false
var _camera_shake_time := 0.0
var _camera_shake_strength := 0.0

func _ready() -> void:
	GameState.paused = false
	$HUD/PausePanel/Resume.pressed.connect(_on_resume_pressed)
	$HUD/PausePanel/Menu.pressed.connect(_on_menu_pressed)
	$HUD/GameOver/Retry.pressed.connect(_on_retry_pressed)
	$Rescue/Finish.pressed.connect(_on_finish_pressed)
	$HUD/ShopPanel/Buy.pressed.connect(_purchase_shop_refill)
	shop_boots.pressed.connect(_purchase_boots)
	$HUD/ShopPanel/Close.pressed.connect(_close_shop)
	tutorial_close.pressed.connect(_close_tutorial)
	story_card_close.pressed.connect(_close_story_card)
	player.add_to_group("player")
	player.changed.connect(update_hud)
	player.defeated.connect(game_over)
	$Floor/CollisionShape2D.set_deferred("disabled", true)
	$Floor/GroundVisual.visible = false
	level_builder.setup(self)
	debug_controller.setup(self)
	setup_level()
	if not GameState.tutorial_seen:
		tutorial_panel.visible = true
		GameState.paused = true
	else:
		_show_level_intro()
	AudioManager.play_music(GameState.level)
	if GameState.checkpoint == GameState.level and GameState.checkpoint_position > 110:
		player.global_position.x = GameState.checkpoint_position
	update_hud()

func setup_level() -> void:
	GameState.level = clampi(GameState.level, 1, 4)
	GameState.hearts = 3
	$HUD/Title.text = LEVEL_NAMES[GameState.level]
	objective.text = [
		"",
		"Objective: Defeat the 5 spiders",
		"Objective: Defeat the 10 larger spiders",
		"Objective: Defeat Dragon Lady",
		"Objective: Rescue Daddy Dragon"
	][GameState.level]
	boss_bar.visible = GameState.level == 3
	if GameState.level == 3:
		boss_bar.max_value = 15.0
		boss_bar.value = 15.0
	match GameState.level:
		1:
			# Forest approach and Natnat's five-spider encounter.
			required = 5
			level_length = 18000
			checkpoint_x = 9000
			shop_position = Vector2(checkpoint_x + 400.0, route_surface_y(checkpoint_x + 400.0) - 32.0)
			for i in range(required):
				var enemy_x := 2000.0 + float(i) * (level_length - 5200.0) / float(required - 1)
				spawn_enemy(Vector2(enemy_x, route_surface_y(enemy_x) - 48.0), 3, false, 1 + (i % 2))
			for i in range(24):
				var x := 500.0 + float(i) * (level_length - 1000.0) / 23.0
				spawn_coin(Vector2(x, 570 - (i % 3) * 28))
			spawn_shop(shop_position)
			add_level_marker(1800, "Forest Path")
			add_level_marker(shop_position.x - 300.0, "Ate MJ's Shop")
			add_level_marker(level_length - 2500.0, "Natnat's Spider Guard")
			spawn_story_npc("Kuya Natnat", Vector2(level_length - 2500.0, route_surface_y(level_length - 2500.0) - 116.0), 1)
		2:
			# Village route with ten larger spiders and a mid-route refill.
			required = 10
			level_length = 24000
			checkpoint_x = 12000
			shop_position = Vector2(checkpoint_x + 400.0, route_surface_y(checkpoint_x + 400.0) - 32.0)
			for i in range(required):
				var enemy_x := 1800.0 + float(i) * (level_length - 6600.0) / float(required - 1)
				spawn_enemy(Vector2(enemy_x, route_surface_y(enemy_x) - 48.0), 5, false, 3 + (i % 2))
			for i in range(32):
				var x := 500.0 + float(i) * (level_length - 1000.0) / 31.0
				spawn_coin(Vector2(x, 565 - (i % 3) * 28))
			spawn_shop(shop_position)
			add_level_marker(2200, "Village Road")
			add_level_marker(shop_position.x - 300.0, "Ate MJ's Refill Stop")
			add_level_marker(level_length - 2800.0, "Dion's Larger Spiders")
			spawn_story_npc("Kuya Dion", Vector2(level_length - 2800.0, route_surface_y(level_length - 2800.0) - 116.0), 2)
		3:
			# Mountain ascent followed by Dragon Lady's documented boss battle.
			required = 1
			level_length = 18000
			checkpoint_x = 9000
			shop_position = Vector2(checkpoint_x + 400.0, route_surface_y(checkpoint_x + 400.0) - 32.0)
			for i in range(22):
				var x := 350.0 + float(i) * (level_length - 700.0) / 21.0
				spawn_coin(Vector2(x, route_surface_y(x) - 82.0 - (i % 3) * 20.0))
			var boss_x := level_length - 1800.0
			spawn_enemy(Vector2(boss_x, route_surface_y(boss_x) - 48.0), 15, true)
			level_builder.build_boss_arena(boss_x, route_surface_y(boss_x))
			boss_camera_center_x = boss_x
			boss_camera_active = false
			spawn_shop(shop_position)
			add_level_marker(1500, "Rocky Mountain Path")
			add_level_marker(checkpoint_x, "Castle Approach")
			add_level_marker(boss_x, "Dragon Lady")
		4:
			# Short prison search and reunion finale, with no added story beats.
			required = 0
			level_length = 8000
			checkpoint_x = 4000
			for i in range(12):
				var x := 500.0 + float(i) * (level_length - 1000.0) / 11.0
				spawn_coin(Vector2(x, 565 - (i % 3) * 25))
			add_level_marker(900, "Castle Prison")
			add_level_marker(checkpoint_x, "Find Daddy Dragon")
			$Rescue.visible = false
			$Rescue/Message.text = "Daddy Dragon is being held in the castle prison. Reach the end of the passage and press C to release him."
			spawn_daddy_prison()
	build_platform_route(level_length)
	_spawn_hidden_coin_cache()
	spawn_route_hazards()
	$Goal.position = Vector2(level_length, route_surface_y(level_length))
	_add_goal_pole()
	$HUD/Stats.text = ""
	$HUD/Notice.text = ""
	# The source forest plate lingered across the spawn area. Start the generated
	# scenery before the camera's opening view and keep the source plate hidden.
	$OriginalForest.visible = false
	var continuation_textures: Array[Texture2D] = []
	for background_texture in AREA_BACKGROUND_SETS[GameState.level - 1]:
		continuation_textures.append(background_texture as Texture2D)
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
		# These sprites are added after gameplay nodes are constructed; keep
		# them behind platforms, enemies, and Baby Dragon in CanvasItem draw order.
		tile.z_index = -10
		add_child(tile)
		background_x += tile_width - overlap
		continuation_index += 1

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

func build_platform_route(end_x: float) -> void:
	level_builder.build_platform_route(end_x)


func _spawn_hidden_coin_cache() -> void:
	var cache_x: float = [
		0.0,
		6260.0,
		6260.0,
		6260.0,
		2960.0
	][GameState.level]
	if cache_x <= 0.0:
		return
	var cache_y := route_surface_y(cache_x) - 150.0
	for index in range(5):
		spawn_coin(Vector2(cache_x + float(index) * 44.0, cache_y - float(index % 2) * 12.0))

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
	var count := 5 if GameState.level == 1 else (8 if GameState.level == 2 else (5 if GameState.level == 3 else 2))
	hazard_count = count
	level_builder.spawn_route_hazards()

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
	hazard.add_child(warning_glow)
	var visual := Sprite2D.new()
	visual.texture = THORN_ART
	visual.region_enabled = true
	visual.region_rect = Rect2(460, 45, 620, 840)
	visual.scale = Vector2(0.12, 0.12)
	# The cropped art's grass line is 35.5 units below the sprite center.
	visual.position.y = -35.5
	visual.z_index = 1
	hazard.add_child(visual)
	var warning_sign := Node2D.new()
	warning_sign.position = Vector2(0, -126)
	warning_sign.z_index = 2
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

func spawn_enemy(at: Vector2, hp: int, is_boss: bool, spider_variant: int = 0, counts_for_clear: bool = true, is_test_spawn: bool = false) -> void:
	var e = ENEMY.instantiate()
	e.position = at
	e.hp = hp
	e.boss = is_boss
	e.spider_variant = spider_variant
	e.debug_test_spawn = is_test_spawn
	e.patrol = not is_boss
	if is_test_spawn:
		e.add_to_group("debug_spawned")
	if counts_for_clear:
		e.defeated.connect(on_enemy_defeated)
	if is_boss:
		e.health_changed.connect(_on_boss_health)
	actors.add_child(e)

func spawn_coin(at: Vector2) -> void:
	var c := Area2D.new()
	c.position = at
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
	label.text = "Shop\nPress C"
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
		GameState.coins += 1
		GameState.save_progress()
		AudioManager.play_sfx("coin")
		update_hud()
		coin.queue_free()

func _on_shop_body(body: Node2D) -> void:
	if body.is_in_group("player"):
		notice.text = "Ate MJ: press C / Interact to browse milk refills."

func _open_shop() -> void:
	shop_balance.text = "Dragon Coins: %d" % GameState.coins
	shop_boots.disabled = GameState.boots_purchased
	shop_boots.text = (
		"Wind Boots Owned"
		if GameState.boots_purchased
		else "Buy Wind Boots (%d Coins)" % GameState.boots_cost
	)
	shop_panel.visible = true
	GameState.paused = true
	shop_buy.grab_focus()

func _purchase_shop_refill() -> void:
	if GameState.refill():
		notice.text = "Ate MJ refilled the bottle. Milk: 50."
		AudioManager.play_sfx("shop")
		_close_shop()
		GameState.save_progress()
	else:
		shop_balance.text = "Dragon Coins: %d — 2 needed for a refill." % GameState.coins
		notice.text = (
			"Ate MJ: the bottle is already full."
			if GameState.milk >= 50
			else "Ate MJ's refill costs 2 dragon coins."
		)
	update_hud()

func _purchase_boots() -> void:
	if GameState.buy_boots():
		notice.text = "Ate MJ gave Baby Dragon Wind Boots. Sprint and jump height increased."
		AudioManager.play_sfx("shop")
		shop_boots.disabled = true
		shop_boots.text = "Wind Boots Owned"
		GameState.save_progress()
	else:
		notice.text = "Wind Boots cost %d Dragon Coins and can only be purchased once." % GameState.boots_cost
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
	var intro_flag := StringName("level_%d_intro_seen" % GameState.level)
	if GameState.has_story_flag(intro_flag):
		return
	var intro: String = [
		"",
		"Forest Path",
		"Village Route",
		"Dragon Lady's Castle",
		"Daddy's Rescue"
	][GameState.level]
	var message: String = [
		"",
		"Follow the forest route, clear the spider guard, and find Kuya Natnat.",
		"Cross the village rooftops, defeat the larger spiders, and reach Kuya Dion.",
		"Climb the mountain castle. Dragon Lady's attacks change as her health falls.",
		"Find the prison passage and release Daddy Dragon."
	][GameState.level]
	queue_dialogue(DIALOGUE_RESOURCE.create(
		intro,
		message,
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
	story_card.visible = true
	GameState.paused = true


func _close_story_card() -> void:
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
		or GameState.level != 3
		or GameState.has_story_flag(&"dragon_lady_intro_seen")
	):
		return
	boss_intro_seen = true
	AudioManager.play_sfx("boss_intro")
	queue_dialogue(DIALOGUE_RESOURCE.create(
		"Dragon Lady",
		"Dragon Lady guards the castle. Watch the warning lines, dodge her sweep, and strike when she is tired.",
		&"dragon_lady_intro_seen"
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
						"Welcome back. I can refill your milk or sell Wind Boots."
						if already_seen
						else "I can refill your milk bottle or sell Wind Boots if you have enough Dragon Coins."
					)
			queue_dialogue(dialogue)
			return true
	return false

func _on_boss_health(value: int) -> void:
	boss_bar.value = value

func on_enemy_defeated() -> void:
	if GameState.level == 3 and boss_defeat_transition_started:
		return
	if GameState.level == 3:
		boss_defeat_transition_started = true
	cleared += 1
	if GameState.level == 3:
		GameState.complete_quest(&"dragon_lady")
		GameState.set_story_flag(&"dragon_lady_defeated")
		GameState.save_progress()
		AudioManager.play_sfx("boss_defeat")
		notice.text = "Dragon Lady defeated. Daddy Dragon is in the prison!"
		# Treat the boss victory as a fresh checkpoint so a Level 4 retry
		# cannot fall back into the mountain or reuse its world position.
		GameState.checkpoint = 4
		GameState.checkpoint_position = 110.0
		await get_tree().create_timer(1.4).timeout
		if GameState.level != 3:
			return
		GameState.level = 4
		GameState.save_progress()
		get_tree().reload_current_scene()
	elif cleared >= required:
		if GameState.level == 1:
			notice.text = "All five spiders are defeated. Kuya Natnat runs away crying."
			queue_dialogue(DIALOGUE_RESOURCE.create(
				"Kuya Natnat",
				"You cleared the spider guard. The forest is safe again!",
				&"natnat_encounter_cleared",
				&"natnat_spiders",
				true,
				&"natnat_escape"
			))
		else:
			notice.text = "All ten larger spiders are defeated. Kuya Dion runs home crying."
			queue_dialogue(DIALOGUE_RESOURCE.create(
				"Kuya Dion",
				"You defeated the larger spiders. The village can rest!",
				&"dion_encounter_cleared",
				&"dion_spiders",
				true,
				&"dion_escape"
			))
	update_hud()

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
	if GameState.paused:
		return
	_update_camera_shake(_delta)
	_update_boss_camera()
	_update_story_npc_escape(_delta)
	if GameState.level == 4 and daddy_rescued and daddy_actor:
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
		elif GameState.level < 4 and player.global_position.distance_to(shop_position) < 290:
			_open_shop()
		elif _show_near_story_npc_dialogue():
			pass
		elif (
			GameState.level == 4
			and not daddy_rescued
			and player.global_position.x >= level_length - 320
		):
			daddy_rescued = true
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
		elif GameState.level == 4 and not daddy_rescued:
			notice.text = "Follow the castle passage to find Daddy Dragon."
		update_hud()
	if GameState.level == 4 and player.global_position.x >= level_length - 320:
		if not daddy_rescued:
			$Rescue.visible = true
			$Rescue/Message.text = "Daddy Dragon is in the prison. Press C to release him."
	if GameState.level == 4 and daddy_rescued and Input.is_action_just_pressed("ui_accept"):
		$Rescue/Message.text = "Happy Family Reunion!"
		$Rescue/Finish.visible = true
	if player.position.x >= $Goal.position.x:
		if GameState.level == 4:
			return
		if cleared >= required:
			GameState.level += 1
			AudioManager.play_sfx("level_complete")
			GameState.checkpoint = GameState.level
			GameState.checkpoint_position = 110
			GameState.save_progress()
			player.position.x = 100
			get_tree().reload_current_scene()
		else:
			notice.text = "Clear the required encounter before leaving this area."
	if player.position.x >= checkpoint_x and GameState.checkpoint == GameState.level and GameState.checkpoint_position < checkpoint_x:
		GameState.checkpoint_position = checkpoint_x
		GameState.save_progress()
		AudioManager.play_sfx("checkpoint")

func _update_boss_camera() -> void:
	if GameState.level != 3:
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

func update_hud() -> void:
	if is_instance_valid(hud):
		hud.text = "♥ %d    Lives %d    Milk %d/50    Dragon coins %d    Enemies %d/%d" % [GameState.hearts, GameState.lives, GameState.milk, GameState.coins, cleared, required]
	if is_instance_valid(objective):
		match GameState.level:
			1, 2:
				objective.text = "Objective: Defeat the spiders — %d/%d" % [cleared, required]
			3:
				objective.text = "Objective: Defeat Dragon Lady — %d HP" % int(boss_bar.value)
			4:
				objective.text = "Objective: Rescue Daddy Dragon"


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
	if GameSettings.reduced_flash:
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
	GameState.reset_game()
	get_tree().change_scene_to_file("res://menu.tscn")

func game_over() -> void:
	if GameState.consume_life():
		GameState.paused = false
		GameState.save_progress()
		get_tree().reload_current_scene()
		return
	GameState.paused = true
	$HUD/GameOver.visible = true

func retry() -> void:
	GameState.hearts = 3
	GameState.lives = 3
	GameState.milk = 50
	GameState.boots_purchased = false
	GameState.boots_cost = 4
	GameState.level = GameState.checkpoint
	GameState.checkpoint = GameState.level
	GameState.checkpoint_position = 110.0
	GameState.paused = false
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

