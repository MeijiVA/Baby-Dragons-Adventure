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
const PLATFORM_ARTS := [
	preload("res://assets/backgrounds/areas/forest_grass_earth.png"),
	preload("res://assets/backgrounds/areas/village_grass_earth.png"),
	preload("res://assets/backgrounds/areas/mountain_stone_earth.png"),
	preload("res://assets/backgrounds/areas/prison_stone_floor.png")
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
@onready var actors: Node2D = $Actors
@onready var hud: Label = $HUD/Stats
@onready var notice: Label = $HUD/Notice
@onready var boss_bar: ProgressBar = $HUD/BossHealth
@onready var shop_panel: Panel = $HUD/ShopPanel
@onready var shop_balance: Label = $HUD/ShopPanel/Balance
@onready var shop_buy: Button = $HUD/ShopPanel/Buy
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
	setup_level()
	if GameState.checkpoint == GameState.level and GameState.checkpoint_position > 110:
		player.global_position.x = GameState.checkpoint_position
	update_hud()

func setup_level() -> void:
	GameState.level = clampi(GameState.level, 1, 4)
	$HUD/Title.text = LEVEL_NAMES[GameState.level]
	boss_bar.visible = GameState.level == 3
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
			spawn_enemy(Vector2(boss_x, route_surface_y(boss_x) - 48.0), 10, true)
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
	if GameState.level == 1 and OS.is_debug_build():
		_spawn_debug_spider_showcase()
	$Goal.position.x = level_length
	$HUD/Stats.text = ""
	$HUD/Notice.text = "←/→ Move   Z Jump   X Milk   C Interact   Shift Dash   Esc Pause"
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
	# A consistent 1440-unit route grid gives every stage a readable path.
	var x := 0.0
	var section := 0
	while x < end_x + 700:
		var gap_interval := 4 if GameState.level == 1 else (3 if GameState.level == 2 else (2 if GameState.level == 3 else 5))
		var gap_width := 90.0 if GameState.level == 1 else (100.0 if GameState.level == 2 else (108.0 if GameState.level == 3 else 90.0))
		var has_gap_after := section > 0 and section % gap_interval == 0
		var width := 1440.0 - gap_width if has_gap_after else 1440.0
		var height_y: float = route_surface_y(x + width * 0.5)
		var ground_tint: Color = [Color.WHITE, Color(1.0, 1.0, 1.0), Color(0.93, 0.88, 0.78), Color(0.78, 0.76, 0.88), Color(0.74, 0.77, 0.82)][GameState.level]
		add_platform(x + width * 0.5, height_y, width, 144.0, ground_tint)
		if section % 2 == 1:
			add_platform(x + 720.0, height_y - 70.0, 440.0, 64.0, ground_tint)
		var obstacle_interval := 3 if GameState.level < 3 else (2 if GameState.level == 3 else 4)
		if section % obstacle_interval == 2:
			add_route_obstacle(x + 940.0, height_y)
		x += 1440.0
		section += 1

func route_surface_y(world_x: float) -> float:
	var section := int(world_x / 1440.0)
	if GameState.level == 3:
		return maxf(522.0, 650.0 - float(section) * 8.0)
	var profile := [650.0, 650.0, 638.0, 626.0, 650.0, 614.0, 638.0, 650.0]
	if GameState.level == 2:
		profile = [650.0, 626.0, 650.0, 610.0, 638.0, 650.0, 614.0, 638.0]
	elif GameState.level == 4:
		profile = [650.0, 638.0, 626.0, 638.0, 650.0, 650.0, 638.0, 626.0]
	return profile[section % profile.size()]

func add_platform(center_x: float, top_y: float, width: float, height: float, tint: Color) -> void:
	var platform_art: Texture2D = PLATFORM_ARTS[GameState.level - 1] as Texture2D
	var body := StaticBody2D.new()
	body.position = Vector2(center_x, top_y + height * 0.5)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	body.add_child(collision)
	var visual := Sprite2D.new()
	visual.texture = platform_art
	visual.region_enabled = true
	visual.region_rect = Rect2(0, 235, platform_art.get_width(), 360)
	visual.scale = Vector2(width / platform_art.get_width(), height / 360.0)
	visual.modulate = tint
	visual.position.y = -14.0
	visual.z_index = -1
	body.add_child(visual)
	add_child(body)

func add_route_obstacle(x: float, y: float) -> void:
	var block := StaticBody2D.new()
	block.position = Vector2(x, y - 68)
	block.add_to_group("route_obstacles")
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(84, 136)
	collision.shape = shape
	block.add_child(collision)
	var visual := ColorRect.new()
	visual.position = Vector2(-42, -68)
	visual.size = Vector2(84, 136)
	visual.color = Color(0.34, 0.29, 0.25)
	block.add_child(visual)
	add_child(block)

func add_level_marker(x: float, text: String) -> void:
	var sign := Label.new()
	sign.text = text
	sign.position = Vector2(x, 405)
	sign.add_theme_font_size_override("font_size", 21)
	sign.add_theme_color_override("font_color", Color(1.0, 0.94, 0.75))
	add_child(sign)

func spawn_route_hazards() -> void:
	# Environmental hazards are explicitly part of the source design.
	var count := 5 if GameState.level == 1 else (8 if GameState.level == 2 else (5 if GameState.level == 3 else 2))
	hazard_count = count
	for i in range(count):
		var hazard_x := 1250 + i * int((level_length - 1800) / max(1, count - 1))
		spawn_hazard(hazard_x, route_surface_y(hazard_x))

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
	hazard.body_entered.connect(_on_hazard_body)
	actors.add_child(hazard)

func _on_hazard_body(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("hit_by_hazard"):
		body.hit_by_hazard()

func find_nearest_safe_position(origin: Vector2) -> Vector2:
	var search_origin := clampf(origin.x, 80.0, level_length - 80.0)
	var gap_interval := 4 if GameState.level == 1 else (3 if GameState.level == 2 else (2 if GameState.level == 3 else 5))
	var gap_width := 90.0 if GameState.level == 1 else (100.0 if GameState.level == 2 else (108.0 if GameState.level == 3 else 90.0))
	for radius in range(0, 2401, 24):
		for direction in [-1, 1]:
			if radius == 0 and direction > 0:
				continue
			var candidate_x := clampf(search_origin + float(direction * radius), 80.0, level_length - 80.0)
			if _is_safe_route_position(candidate_x, gap_interval, gap_width):
				return Vector2(candidate_x, route_surface_y(candidate_x) + 2.0)
	return Vector2(checkpoint_x, route_surface_y(checkpoint_x) + 2.0)

func _is_safe_route_position(world_x: float, gap_interval: int, gap_width: float) -> bool:
	var section := int(world_x / 1440.0)
	var section_offset := fposmod(world_x, 1440.0)
	if section > 0 and section % gap_interval == 0 and section_offset > 1440.0 - gap_width - 64.0:
		return false
	for hazard in get_tree().get_nodes_in_group("spike_hazards"):
		if absf((hazard as Node2D).global_position.x - world_x) < 140.0:
			return false
	for obstacle in get_tree().get_nodes_in_group("route_obstacles"):
		if absf((obstacle as Node2D).global_position.x - world_x) < 112.0:
			return false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and absf((enemy as Node2D).global_position.x - world_x) < 160.0:
			return false
	return true

func _spawn_debug_spider_showcase() -> void:
	# One of each consistent spider type near the start for debug builds.
	# These specimens use the real AI and collisions but do not count toward the story encounter.
	var test_positions := [500.0, 1000.0, 1500.0, 2000.0]
	var test_variants := [1, 2, 3, 4]
	for index in range(test_variants.size()):
		var variant: int = test_variants[index]
		var x: float = test_positions[index]
		var large_spider := variant >= 3
		spawn_enemy(Vector2(x, route_surface_y(x) - 48.0), 5 if large_spider else 3, false, variant, false, true)

func spawn_enemy(at: Vector2, hp: int, is_boss: bool, spider_variant: int = 0, counts_for_clear: bool = true, is_test_spawn: bool = false) -> void:
	var e = ENEMY.instantiate()
	e.position = at
	e.hp = hp
	e.boss = is_boss
	e.spider_variant = spider_variant
	e.debug_test_spawn = is_test_spawn
	e.patrol = not is_boss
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
		update_hud()
		coin.queue_free()

func _on_shop_body(body: Node2D) -> void:
	if body.is_in_group("player"):
		notice.text = "Ate MJ: press C / Interact to browse milk refills."

func _open_shop() -> void:
	shop_balance.text = "Dragon Coins: %d" % GameState.coins
	shop_panel.visible = true
	shop_buy.grab_focus()

func _purchase_shop_refill() -> void:
	if GameState.refill():
		notice.text = "Ate MJ refilled the bottle. Milk: 50."
		_close_shop()
	else:
		shop_balance.text = "Dragon Coins: %d — 2 needed for a refill." % GameState.coins
		notice.text = "Ate MJ's refill costs 2 dragon coins."
	update_hud()

func _close_shop() -> void:
	shop_panel.visible = false

func _on_boss_health(value: int) -> void:
	boss_bar.value = value

func on_enemy_defeated() -> void:
	cleared += 1
	if GameState.level == 3:
		notice.text = "Dragon Lady defeated. Daddy Dragon is in the prison!"
		# Treat the boss victory as a fresh checkpoint so a Level 4 retry
		# cannot fall back into the mountain or reuse its world position.
		GameState.checkpoint = 4
		GameState.checkpoint_position = 110.0
		await get_tree().create_timer(1.4).timeout
		if GameState.level != 3:
			return
		GameState.level = 4
		get_tree().reload_current_scene()
	elif cleared >= required:
		if GameState.level == 1:
			notice.text = "All five spiders are defeated. Kuya Natnat runs away crying."
			_start_story_npc_escape("Kuya Natnat")
		else:
			notice.text = "All ten larger spiders are defeated. Kuya Dion runs home crying."
			_start_story_npc_escape("Kuya Dion")
	update_hud()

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
		elif GameState.level == 4 and player.global_position.x >= level_length - 320:
			daddy_rescued = true
			show_rescued_daddy()
			$Rescue.visible = true
			$Rescue/Message.text = "Daddy Dragon is rescued. Baby Dragon and Daddy return to reunite with their family."
			$Rescue/Finish.visible = true
		elif GameState.level == 4:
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
			GameState.checkpoint = GameState.level
			GameState.checkpoint_position = 110
			player.position.x = 100
			get_tree().reload_current_scene()
		else:
			notice.text = "Clear the required encounter before leaving this area."
	if player.position.x >= checkpoint_x and GameState.checkpoint == GameState.level and GameState.checkpoint_position < checkpoint_x:
		GameState.checkpoint_position = checkpoint_x
		notice.text = "Checkpoint reached."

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
	if GameState.checkpoint_position < 110:
		GameState.checkpoint_position = 110
	GameState.paused = false
	get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if shop_panel.visible:
			_close_shop()
			get_viewport().set_input_as_handled()
			return
		toggle_pause()
