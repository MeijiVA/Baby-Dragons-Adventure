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

func _ready() -> void:
	GameState.paused = false
	$HUD/PausePanel/Resume.pressed.connect(_on_resume_pressed)
	$HUD/PausePanel/Menu.pressed.connect(_on_menu_pressed)
	$HUD/GameOver/Retry.pressed.connect(_on_retry_pressed)
	$Rescue/Finish.pressed.connect(_on_finish_pressed)
	$HUD/ShopPanel/Buy.pressed.connect(_purchase_shop_refill)
	$HUD/ShopPanel/Close.pressed.connect(_close_shop)
	player.add_to_group("player")
	player.changed.connect(update_hud)
	player.defeated.connect(game_over)
	$Floor/CollisionShape2D.set_deferred("disabled", true)
	$Floor/GroundVisual.visible = false
	level_builder.setup(self)
	debug_controller.setup(self)
	setup_level()
	AudioManager.play_music(GameState.level)
	if GameState.checkpoint == GameState.level and GameState.checkpoint_position > 110:
		player.global_position.x = GameState.checkpoint_position
	update_hud()

func setup_level() -> void:
	GameState.level = clampi(GameState.level, 1, 4)
	GameState.hearts = 3
	$HUD/Title.text = LEVEL_NAMES[GameState.level]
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
			player_camera.limit_left = int(boss_x - 520.0)
			player_camera.limit_right = int(boss_x + 520.0)
			player_camera.limit_top = -1000
			player_camera.limit_bottom = 900
			player_camera.limit_smoothed = true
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
		AudioManager.play_sfx("coin")
		update_hud()
		coin.queue_free()

func _on_shop_body(body: Node2D) -> void:
	if body.is_in_group("player"):
		notice.text = "Ate MJ: press C / Interact to browse milk refills."

func _open_shop() -> void:
	shop_balance.text = "Dragon Coins: %d" % GameState.coins
	shop_panel.visible = true
	GameState.paused = true
	shop_buy.grab_focus()

func _purchase_shop_refill() -> void:
	if GameState.refill():
		notice.text = "Ate MJ refilled the bottle. Milk: 50."
		AudioManager.play_sfx("shop")
		_close_shop()
	else:
		shop_balance.text = "Dragon Coins: %d — 2 needed for a refill." % GameState.coins
		notice.text = (
			"Ate MJ: the bottle is already full."
			if GameState.milk >= 50
			else "Ate MJ's refill costs 2 dragon coins."
		)
	update_hud()

func _close_shop() -> void:
	shop_panel.visible = false
	GameState.paused = false

func _on_boss_health(value: int) -> void:
	boss_bar.value = value

func on_enemy_defeated() -> void:
	if GameState.level == 3 and boss_defeat_transition_started:
		return
	if GameState.level == 3:
		boss_defeat_transition_started = true
	cleared += 1
	if GameState.level == 3:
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
			_start_story_npc_escape("Kuya Natnat")
		else:
			notice.text = "All ten larger spiders are defeated. Kuya Dion runs home crying."
			_start_story_npc_escape("Kuya Dion")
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
		AudioManager.play_sfx("checkpoint")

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
		hud.text = "♥ %d    Milk %d/50    Dragon coins %d    Enemies %d/%d" % [GameState.hearts, GameState.milk, GameState.coins, cleared, required]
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
	GameState.paused = true
	$HUD/GameOver.visible = true

func retry() -> void:
	GameState.hearts = 3
	GameState.milk = 50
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

