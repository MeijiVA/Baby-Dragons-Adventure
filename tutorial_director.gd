extends Node
## Tutorial mode director. Gameplay adds this node for the standalone Tutorial
## level (levels/tutorial.tres). It builds the lesson route, keeps Daddy Dragon
## following and presenting, runs the one-at-a-time practice gates, swaps
## GameState into a disposable sandbox and back, and turns every defeat into a
## soft respawn so the tutorial has infinite lives.

const TARGET_SCRIPT := preload("res://tutorial_target.gd")
const DIALOGUE_RESOURCE := preload("res://dialogue_resource.gd")

const GROUND_Y := 650.0
const DADDY_SHEET_PATH := "res://assets/sprites/characters/daddy_dragon_pixelated.png"
const DADDY_CELL_SIZE := Vector2(312.0, 432.0)
const DADDY_SCALE := 0.40
const DADDY_ROW_STAND := 0
const DADDY_ROW_WALK := 1
const DADDY_ROW_CELEBRATE := 2
## Daddy's feet rest this far above the walking surface (matches his rescued follow).
const DADDY_GROUND_OFFSET := 73.0
const DADDY_FOLLOW_GAP := 190.0
const DADDY_FOLLOW_SPEED := 260.0

const STATIONS := [
	{"id": "move", "title": "Move", "trigger_x": 210.0, "gate_x": 1300.0, "respawn_x": 150.0},
	{"id": "jump", "title": "Jump", "trigger_x": 1350.0, "gate_x": 2350.0, "respawn_x": 1300.0},
	{"id": "crouch_drop", "title": "Crouch & Drop Through", "trigger_x": 2400.0, "gate_x": 3500.0, "respawn_x": 2350.0},
	{"id": "melee", "title": "Melee", "trigger_x": 3550.0, "gate_x": 4700.0, "respawn_x": 3500.0},
	{"id": "milk", "title": "Fire Milk", "trigger_x": 4750.0, "gate_x": 6100.0, "respawn_x": 4700.0},
	{"id": "sprint", "title": "Sprint", "trigger_x": 6150.0, "gate_x": 7300.0, "respawn_x": 6100.0},
	{"id": "dash", "title": "Dash", "trigger_x": 7350.0, "gate_x": 8500.0, "respawn_x": 7300.0},
	{"id": "aim", "title": "Look While Attacking", "trigger_x": 8550.0, "gate_x": 9900.0, "respawn_x": 8500.0},
	{"id": "spiders", "title": "Spiders", "trigger_x": 9950.0, "gate_x": 12300.0, "respawn_x": 10040.0},
	{"id": "items", "title": "Items & Shop", "trigger_x": 12350.0, "gate_x": 13900.0, "respawn_x": 12300.0},
	{"id": "gear", "title": "Gear & Tab", "trigger_x": 13950.0, "gate_x": 15300.0, "respawn_x": 13900.0},
	{"id": "spikes", "title": "Spikes & Melee Bounce", "trigger_x": 15350.0, "gate_x": 17000.0, "respawn_x": 15330.0},
]

const SPIDERS := [
	{"name": "Charger Spider", "variant": 1, "tip": "It winds up and charges in a straight line. Jump over it or step out of its lane!"},
	{"name": "Ambusher Spider", "variant": 2, "tip": "It leaps out of sight and drops from above. Watch the red drop zone and move away!"},
	{"name": "Armored Spider", "variant": 3, "tip": "Its armor blocks your hits until it breaks. Strike while the armor is cracked!"},
	{"name": "Lunge Spider", "variant": 4, "tip": "It lunges when you get close. Back off or dash away, then hit it while it rests!"},
	{"name": "Web Shooter Sentry", "variant": 5, "tip": "It hovers in the air and fires webs. Aim UP and shoot it with milk!"},
	{"name": "Slam Sentry", "variant": 6, "tip": "It marks the ground, then slams down. Leave the red circle, then hit it while it rests!"},
]

const FINAL_LINE := "Amazing! You bounced off spikes like a true hero. That's everything for now — go save the day, little one!"

const SANDBOX_KEYS := [
	"level", "hearts", "max_hearts", "lives", "milk", "level_start_milk", "coins",
	"collected_coin_ids", "defeated_enemy_ids", "boots_purchased", "boots_cost",
	"wing_boost_purchased", "wall_grips_purchased", "gear_boots", "gear_body",
	"gear_weapon", "current_area_purchases", "purchase_area_level", "tutorial_seen",
	"tutorial_completed", "checkpoint", "checkpoint_position", "difficulty",
	"story_flags", "quest_state", "objective_progress", "combat_upgrades",
	"highest_level_unlocked", "bonus_levels_unlocked", "story_completed",
	"secret_collectibles", "deaths", "campaign_time_seconds", "level_time_seconds",
	"level_coins_collected", "level_deaths", "level_secret_collectibles_collected",
	"active_stats_level", "last_completed_level", "pending_next_level",
	"last_level_results", "best_level_results", "last_save_recovered",
]

var gameplay: Node2D
var player: CharacterBody2D
var daddy_sprite: Sprite2D
var daddy_clock := 0.0
var daddy_celebrate_left := 0.0
var daddy_facing := 1.0
var prompt_panel: Panel
var prompt_title: Label
var prompt_text: Label
var finish_panel: Panel
var finish_back_button: Button
var finish_start_button: Button
var stations: Array[Dictionary] = []
var gates: Dictionary = {}
var current_index := -1
## intro_card -> card -> practice -> done -> next card ...; final_wait -> finish.
var phase := "idle"
var respawn_point := Vector2(150.0, 648.0)
var state: Dictionary = {}
var targets: Dictionary = {}
var target_specs: Dictionary = {}
var spider_enemy: Node
var snapshot: Dictionary = {}
var sandbox_restored := false
var had_save := false
var bounce_count := 0
var _prev_player_vy := 0.0
var _dash_prev := false
var _shop_seen := false
var _gear_opened := false
var _gear_equipped := false
var _prompt_title_cache := ""
var _prompt_text_cache := ""


# --- Sandbox ---------------------------------------------------------------

## Runs before gameplay.setup_level() so the untouched save values are captured
## before any level setup touches GameState.
func capture_and_enter_sandbox() -> void:
	had_save = FileAccess.file_exists(GameState.SAVE_PATH)
	snapshot = {}
	for key in SANDBOX_KEYS:
		var value: Variant = GameState.get(key)
		if value is Dictionary:
			value = (value as Dictionary).duplicate(true)
		elif value is Array:
			value = (value as Array).duplicate(true)
		snapshot[key] = value
	GameState.sandbox_active = true
	GameState.max_hearts = 3
	GameState.hearts = 3
	GameState.lives = 3
	GameState.milk = 50
	GameState.level_start_milk = 50
	GameState.coins = 0
	GameState.collected_coin_ids = {}
	GameState.defeated_enemy_ids = {}
	GameState.boots_purchased = false
	GameState.boots_cost = GameState.BOOTS_COST
	GameState.wing_boost_purchased = false
	GameState.wall_grips_purchased = false
	GameState.gear_boots = &""
	GameState.gear_body = &""
	GameState.gear_weapon = &""
	GameState.combat_upgrades = {}
	GameState.current_area_purchases = {}
	GameState.story_flags = {}
	GameState.set_story_flag(&"ate_mj_shop_greeting_seen")
	GameState.quest_state = {}
	GameState.objective_progress = {}
	GameState.secret_collectibles = {}


## Restores every field the tutorial touched. Safe to call more than once.
func restore_sandbox() -> void:
	if sandbox_restored:
		return
	sandbox_restored = true
	GameState.sandbox_active = false
	GameState.paused = false
	if not snapshot.is_empty():
		for key in snapshot:
			GameState.set(key, snapshot[key])
	if gameplay != null and gameplay.level_data != null:
		gameplay.level_data.has_shop = false
		gameplay.level_data.shop_x = 0.0
	if is_instance_valid(player) and player.is_inside_tree():
		player.emit_signal("changed")


func _restore_and_record() -> void:
	restore_sandbox()
	GameState.tutorial_completed = true
	if had_save:
		GameState.save_progress()


func _exit_tree() -> void:
	restore_sandbox()


# --- Start / build ---------------------------------------------------------

func start(game: Node2D) -> void:
	gameplay = game
	player = gameplay.player
	_build_daddy()
	_build_prompt_ui()
	_build_finish_panel()
	_build_world()
	phase = "intro_card"
	gameplay.queue_dialogue(DIALOGUE_RESOURCE.create(
		"Daddy Dragon",
		"Hello, little one! I'm right behind you. Let's learn everything together, one step at a time."
	))


func objective_text() -> String:
	if current_index < 0 or current_index >= stations.size():
		return "Tutorial — follow Daddy Dragon"
	return "Tutorial (%d/%d): %s" % [
		current_index + 1, stations.size(), str(stations[current_index]["title"])
	]


func _build_daddy() -> void:
	var texture := ResourceLoader.load(DADDY_SHEET_PATH) as Texture2D
	if texture == null:
		push_warning("Tutorial: Daddy Dragon sprite sheet is missing.")
		return
	daddy_sprite = Sprite2D.new()
	daddy_sprite.name = "TutorialDaddy"
	daddy_sprite.texture = texture
	daddy_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	daddy_sprite.region_enabled = true
	daddy_sprite.region_rect = Rect2(Vector2.ZERO, DADDY_CELL_SIZE)
	daddy_sprite.scale = Vector2.ONE * DADDY_SCALE
	daddy_sprite.z_index = 2
	gameplay.add_child(daddy_sprite)
	_daddy_move_to(player.global_position.x - DADDY_FOLLOW_GAP)
	daddy_facing = 1.0


func _build_prompt_ui() -> void:
	var hud_layer := gameplay.get_node("HUD") as CanvasLayer
	prompt_panel = Panel.new()
	prompt_panel.name = "TutorialPrompt"
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Top centre, under the HUD text and above jump height, so the panel never
	# hides Baby Dragon, the practice targets or the spikes.
	prompt_panel.anchor_left = 0.5
	prompt_panel.anchor_right = 0.5
	prompt_panel.anchor_top = 0.0
	prompt_panel.anchor_bottom = 0.0
	prompt_panel.offset_left = -390.0
	prompt_panel.offset_right = 390.0
	prompt_panel.offset_top = 156.0
	prompt_panel.offset_bottom = 254.0
	UiTheme.apply_pixel_ui(prompt_panel)
	UiTheme.style_panel(prompt_panel)
	prompt_panel.visible = false
	hud_layer.add_child(prompt_panel)
	prompt_title = Label.new()
	prompt_title.name = "Title"
	prompt_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_title.position = Vector2(18.0, 6.0)
	prompt_title.size = Vector2(744.0, 28.0)
	prompt_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_heading(prompt_title, 20)
	prompt_panel.add_child(prompt_title)
	prompt_text = Label.new()
	prompt_text.name = "Text"
	prompt_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_text.position = Vector2(18.0, 34.0)
	prompt_text.size = Vector2(744.0, 56.0)
	prompt_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_text.add_theme_font_size_override("font_size", 17)
	prompt_text.add_theme_color_override("font_color", UiTheme.CREAM)
	prompt_panel.add_child(prompt_text)


func _build_finish_panel() -> void:
	var hud_layer := gameplay.get_node("HUD") as CanvasLayer
	finish_panel = Panel.new()
	finish_panel.name = "TutorialComplete"
	finish_panel.visible = false
	finish_panel.anchor_left = 0.5
	finish_panel.anchor_right = 0.5
	finish_panel.anchor_top = 0.5
	finish_panel.anchor_bottom = 0.5
	finish_panel.offset_left = -350.0
	finish_panel.offset_right = 350.0
	finish_panel.offset_top = -170.0
	finish_panel.offset_bottom = 170.0
	UiTheme.apply_pixel_ui(finish_panel)
	UiTheme.style_panel(finish_panel)
	hud_layer.add_child(finish_panel)
	var title := Label.new()
	title.name = "Title"
	title.position = Vector2(30.0, 20.0)
	title.size = Vector2(640.0, 50.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "Tutorial Complete!"
	UiTheme.style_heading(title, 30)
	UiTheme.outline_label(title)
	finish_panel.add_child(title)
	var message := Label.new()
	message.name = "Message"
	message.position = Vector2(45.0, 82.0)
	message.size = Vector2(610.0, 150.0)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size", 19)
	message.add_theme_color_override("font_color", UiTheme.CREAM)
	message.text = "You learned the controls, met every spider, checked your items and bounced off spikes!\n\nDaddy Dragon is proud of you. Come back to the Tutorial any time from the menu."
	finish_panel.add_child(message)
	finish_back_button = Button.new()
	finish_back_button.name = "BackToMenu"
	finish_back_button.position = Vector2(60.0, 258.0)
	finish_back_button.size = Vector2(240.0, 52.0)
	finish_back_button.text = "Back to Menu"
	UiTheme.style_button(finish_back_button)
	finish_back_button.pressed.connect(_on_finish_back_pressed)
	finish_panel.add_child(finish_back_button)
	finish_start_button = Button.new()
	finish_start_button.name = "StartAdventure"
	finish_start_button.position = Vector2(400.0, 258.0)
	finish_start_button.size = Vector2(240.0, 52.0)
	finish_start_button.text = "Start Adventure"
	UiTheme.style_button(finish_start_button)
	finish_start_button.pressed.connect(_on_finish_start_pressed)
	finish_panel.add_child(finish_start_button)


func _make_gate(gate_name: String, x: float, disabled: bool) -> CollisionShape2D:
	var body := StaticBody2D.new()
	body.name = gate_name
	body.collision_layer = 8
	body.collision_mask = 0
	body.position = Vector2(x, -100.0)
	body.add_to_group("tutorial_gates")
	var shape_node := CollisionShape2D.new()
	shape_node.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(36.0, 1600.0)
	shape_node.shape = rect
	shape_node.disabled = disabled
	body.add_child(shape_node)
	gameplay.add_child(body)
	return shape_node


func _build_world() -> void:
	stations.clear()
	for station in STATIONS:
		stations.append((station as Dictionary).duplicate(true))
	gates.clear()
	for station in stations:
		var id := str(station["id"])
		gates[id] = _make_gate("TutorialGate_" + id, float(station["gate_x"]), false)
	gates["spiders_back"] = _make_gate("TutorialGateSpiderBack", 9900.0, true)

	# One-way platform for the drop-through lesson.
	gameplay.level_builder.add_one_way_platform(2950.0, 560.0, 360.0, 24.0, Color.WHITE)

	# Practice bullseyes for Melee, Fire Milk and Look While Attacking.
	target_specs = {
		"melee_1": {"x": 3860.0, "y": 604.0, "hp": 1},
		"melee_2": {"x": 4090.0, "y": 604.0, "hp": 1},
		"milk_1": {"x": 5060.0, "y": 604.0, "hp": 1},
		"milk_2": {"x": 5270.0, "y": 604.0, "hp": 1},
		"aim_milk": {"x": 8990.0, "y": 480.0, "hp": 1},
		"aim_melee": {"x": 9310.0, "y": 505.0, "hp": 1},
	}
	targets.clear()
	for key in target_specs.keys():
		_spawn_target_by_key(str(key))

	# Items lesson: a coin trail, a hidden Dragon Scale and Ate MJ's stall.
	for i in range(6):
		gameplay.spawn_coin(
			Vector2(12420.0 + float(i) * 46.0, 566.0),
			StringName("tutorial_coin_%d" % i)
		)
	gameplay.level_builder.add_one_way_platform(13200.0, 560.0, 280.0, 24.0, Color.WHITE)
	gameplay.spawn_secret_collectible(Vector2(13200.0, 500.0), &"tutorial_scale")
	gameplay.level_data.has_shop = true
	gameplay.level_data.shop_x = 12900.0
	gameplay.shop_position = Vector2(12900.0, gameplay.route_surface_y(12900.0) - 32.0)
	gameplay.spawn_shop(gameplay.shop_position)
	gameplay._rebuild_safe_zones()

	# Spike station: a small warning patch, then two bounce beds with a safe
	# island between them.
	for spec in [[15480.0, 60.0], [15830.0, 420.0], [16510.0, 500.0]]:
		var hazard_x := float(spec[0])
		gameplay.level_builder.spawn_hazard(
			hazard_x,
			gameplay.route_surface_y(hazard_x),
			{"type": "static", "width": float(spec[1])}
		)


# --- Daddy Dragon ----------------------------------------------------------

func _set_daddy_region(row: int, frame: int) -> void:
	if not is_instance_valid(daddy_sprite):
		return
	var count := 4 if row == DADDY_ROW_WALK or row == DADDY_ROW_CELEBRATE else 2
	var safe_frame := frame % count
	daddy_sprite.region_rect = Rect2(
		Vector2(float(safe_frame) * DADDY_CELL_SIZE.x, float(row) * DADDY_CELL_SIZE.y),
		DADDY_CELL_SIZE
	)


func _set_daddy_facing(direction: float) -> void:
	if direction == 0.0:
		return
	daddy_facing = 1.0 if direction > 0.0 else -1.0
	if is_instance_valid(daddy_sprite):
		daddy_sprite.flip_h = daddy_facing < 0.0


func _daddy_move_to(x: float) -> void:
	if not is_instance_valid(daddy_sprite):
		return
	var safe_x := clampf(x, 60.0, 17200.0)
	daddy_sprite.position = Vector2(
		safe_x,
		gameplay.route_surface_y(safe_x) - DADDY_GROUND_OFFSET
	)


func _place_daddy_presenter() -> void:
	if not is_instance_valid(daddy_sprite):
		return
	var station: Dictionary = stations[current_index]
	var anchor_x := clampf(
		player.global_position.x + 135.0,
		float(station["trigger_x"]),
		float(station["gate_x"]) - 60.0
	)
	_daddy_move_to(anchor_x)
	_set_daddy_facing(-1.0)
	_set_daddy_region(DADDY_ROW_STAND, 0)
	daddy_clock = 0.0


func _celebrate_daddy(duration: float) -> void:
	daddy_celebrate_left = maxf(daddy_celebrate_left, duration)
	daddy_clock = 0.0


func _tick_daddy(delta: float) -> void:
	if not is_instance_valid(daddy_sprite):
		return
	if daddy_celebrate_left > 0.0:
		daddy_celebrate_left = maxf(0.0, daddy_celebrate_left - delta)
		daddy_clock += delta
		_set_daddy_region(DADDY_ROW_CELEBRATE, int(daddy_clock * 10.0))
		return
	var old_x := daddy_sprite.position.x
	var target_x := clampf(player.global_position.x - DADDY_FOLLOW_GAP, 60.0, 17200.0)
	var new_x := move_toward(old_x, target_x, DADDY_FOLLOW_SPEED * delta)
	var moved := absf(new_x - old_x)
	_daddy_move_to(new_x)
	daddy_clock += delta
	if moved > 0.05:
		_set_daddy_facing(signf(new_x - old_x))
		var speed := moved / maxf(delta, 0.001)
		if speed > 190.0:
			_set_daddy_region(DADDY_ROW_WALK, int(daddy_clock * 12.0))
		else:
			_set_daddy_region(DADDY_ROW_WALK, int(daddy_clock * 7.0))
	else:
		_set_daddy_region(DADDY_ROW_STAND, int(daddy_clock * 3.0))


# --- Targets ---------------------------------------------------------------

func _spawn_target_by_key(key: String) -> void:
	var old = targets.get(key)
	if is_instance_valid(old):
		old.queue_free()
	if not target_specs.has(key):
		return
	var spec: Dictionary = target_specs[key]
	var target = TARGET_SCRIPT.new()
	target.name = "TutorialTarget_" + key
	target.max_hp = int(spec.get("hp", 1))
	target.position = Vector2(float(spec.get("x", 0.0)), float(spec.get("y", 0.0)))
	gameplay.add_child(target)
	target.hit_taken.connect(_on_target_hit.bind(key, target))
	targets[key] = target


func _on_target_hit(damage: int, from_melee: bool, key: String, target: Node) -> void:
	if not is_instance_valid(target) or int(target.get("hp")) > 0:
		return
	match key:
		"melee_1", "melee_2":
			if from_melee:
				state["melee_kills"] = int(state.get("melee_kills", 0)) + 1
			else:
				_schedule_respawn(key)
		"milk_1", "milk_2":
			if not from_melee:
				state["milk_kills"] = int(state.get("milk_kills", 0)) + 1
			else:
				_schedule_respawn(key)
		"milk_laser":
			if not from_melee and damage >= 2:
				state["laser_kills"] = int(state.get("laser_kills", 0)) + 1
			else:
				_schedule_respawn(key)
		"aim_milk":
			if not from_melee:
				state["aim_milk"] = true
			else:
				_schedule_respawn(key)
		"aim_melee":
			if from_melee:
				state["aim_melee"] = true
			else:
				_schedule_respawn(key)


func _schedule_respawn(key: String) -> void:
	state["respawn_" + key] = 0.45


func _tick_respawns(delta: float) -> void:
	for raw_key in state.keys():
		var key := str(raw_key)
		if not key.begins_with("respawn_"):
			continue
		var left := float(state[raw_key]) - delta
		if left <= 0.0:
			state.erase(raw_key)
			var target_key := key.substr(8)
			var existing = targets.get(target_key)
			if not is_instance_valid(existing):
				_spawn_target_by_key(target_key)
		else:
			state[raw_key] = left


# --- Stations --------------------------------------------------------------

func _bind(action: String) -> String:
	return "%s / %s" % [
		InputSettings.binding_label(action),
		InputSettings.gamepad_binding_label(action)
	]


func _station_cards(id: String) -> Array[String]:
	match id:
		"move":
			return [
				"Hello, little one! I'm right behind you. First, movement: %s walks left and %s walks right. On a gamepad, tilt the left stick." % [_bind("move_left"), _bind("move_right")]
			]
		"jump":
			return [
				"Now press %s to jump. Tap it for a small hop, or hold it down to jump higher." % _bind("jump")
			]
		"crouch_drop":
			return [
				"Crouch with %s to slip under low gaps. Then jump onto the blue one-way platform and press %s to drop through it." % [_bind("crouch"), _bind("drop_down")]
			]
		"melee":
			return [
				"Time to fight! Press %s to swing Melee. It hits enemies right in front of you — perfect for clearing the way." % _bind("melee")
			]
		"milk":
			return [
				"Press %s to Fire Milk! Your bottle holds 50 shots — watch the milk counter in the HUD drop with every shot." % _bind("shoot"),
				"For a stronger shot, hold %s to charge, then release a piercing Milk Laser!" % _bind("shoot")
			]
		"sprint":
			return [
				"In a hurry? Hold %s to sprint — you move 22%% faster while holding it." % _bind("run")
			]
		"dash":
			return [
				"Press %s to Dash — a quick burst in the direction you face. It has a short cooldown before you can dash again." % _bind("dash")
			]
		"aim":
			return [
				"You can aim while attacking! Hold %s, then press %s or %s to aim up. Hold %s to aim down." % [_bind("aim_up"), _bind("shoot"), _bind("melee"), _bind("drop_down")],
				"When you attack sideways, %s and %s choose which way you face." % [_bind("move_left"), _bind("move_right")]
			]
		"spiders":
			return [
				"Spiders ahead! I'll call out each kind. Beat one and the next appears — take your time, you can't lose lives here."
			]
		"items":
			return [
				"Items! Dragon Coins buy things at Ate MJ's shop. Two coins refill your milk bottle to 50 shots.",
				"Hearts are your health — a Heart Container adds one more. Dragon Scales are hidden secrets worth 4 coins.",
				"Walk up to Ate MJ and press %s to open her shop. Go on, take a look!" % _bind("interact")
			]
		"gear":
			return [
				"Gear! Your augments sit in three slots: Boots, Body and Weapon Charm — equip one from each slot.",
				"Boots: Double Jump adds a midair jump. Long Dash makes your dash travel farther.",
				"Body: Glide lets you hold Jump to float slowly down. Wall Climb lets you cling to walls and jump off them.",
				"Weapon Charm: Charged Attack holds Melee for a 2-damage hit. Split Shot fires three shots in a wide fan.",
				"Press Tab to open your Gear screen, pick one item in each slot, then close it with Tab again."
			]
		"spikes":
			return [
				"Careful! Spikes hurt and cost a heart. Red flashing signs mean danger — jump over the little patch first.",
				"But spikes can help you! Fall onto them while holding %s and pressing %s — you'll bounce right off and keep going." % [_bind("aim_up"), _bind("melee")],
				"I'll hold your gear for this test. Bounce across the spike beds with Aim Up + Melee to finish!"
			]
	return []


func _prepare_station(id: String) -> void:
	state = {}
	match id:
		"jump":
			state["jumps"] = 0
		"crouch_drop":
			state["crouch_time"] = 0.0
			state["crouch_done"] = false
			state["drop_pressed"] = false
		"melee":
			state["melee_kills"] = 0
		"milk":
			state["milk_phase"] = 0
			state["milk_kills"] = 0
			state["laser_kills"] = 0
		"sprint":
			state["sprint_distance"] = 0.0
		"dash":
			state["dashes"] = 0
			_dash_prev = bool(player.get("dash_active"))
		"aim":
			state["aim_milk"] = false
			state["aim_melee"] = false
		"spiders":
			state["spider_index"] = 0
			state["spider_timer"] = 0.0
			state["spiders_done"] = false
			var back_gate: CollisionShape2D = gates.get("spiders_back") as CollisionShape2D
			if is_instance_valid(back_gate):
				back_gate.set_deferred("disabled", false)
			_spawn_spider(0)
		"items":
			_shop_seen = false
			if GameState.coins < 20:
				GameState.coins = 20
			gameplay.update_hud()
		"gear":
			_grant_gear_sandbox()
			_gear_opened = false
			_gear_equipped = false
		"spikes":
			_strip_gear()
			bounce_count = 0
			_prev_player_vy = player.velocity.y


func _activate_station(index: int) -> void:
	current_index = index
	phase = "card"
	var station: Dictionary = stations[index]
	respawn_point = Vector2(
		float(station["respawn_x"]),
		gameplay.route_surface_y(float(station["respawn_x"])) - 2.0
	)
	_prepare_station(str(station["id"]))
	_hide_prompt()
	_place_daddy_presenter()
	for line in _station_cards(str(station["id"])):
		gameplay.queue_dialogue(DIALOGUE_RESOURCE.create("Daddy Dragon", line))
	gameplay.update_hud()


func _finish_station() -> void:
	var station: Dictionary = stations[current_index]
	var id := str(station["id"])
	_open_gate(id)
	if id == "spiders":
		var back_gate: CollisionShape2D = gates.get("spiders_back") as CollisionShape2D
		if is_instance_valid(back_gate):
			back_gate.set_deferred("disabled", true)
	if id == "spikes":
		phase = "final_wait"
		_celebrate_daddy(1.4)
		_hide_prompt()
		GameState.paused = false
		gameplay.queue_dialogue(DIALOGUE_RESOURCE.create("Daddy Dragon", FINAL_LINE))
		return
	phase = "done"
	_celebrate_daddy(0.9)
	_set_prompt("Great job!", "Walk ahead to the next lesson.")
	gameplay._show_purchase_notice("%s complete!" % str(station["title"]))
	AudioManager.play_sfx("checkpoint")


func _open_gate(id: String) -> void:
	var shape := gates.get(id) as CollisionShape2D
	if is_instance_valid(shape):
		shape.set_deferred("disabled", true)


func _update_objective_label() -> void:
	var objective := gameplay.get_node_or_null("HUD/Info/Objective") as Label
	if is_instance_valid(objective):
		objective.text = objective_text()


# --- Spiders ---------------------------------------------------------------

func _spawn_spider(index: int) -> void:
	if index < 0 or index >= SPIDERS.size():
		return
	if not is_instance_valid(player):
		return
	var info: Dictionary = SPIDERS[index]
	var spawn_x := clampf(player.global_position.x + 460.0, 10320.0, 11840.0)
	var spawn_y: float = gameplay.route_surface_y(spawn_x) - 48.0
	var enemy = gameplay.spawn_enemy(
		Vector2(spawn_x, spawn_y),
		2,
		false,
		int(info["variant"]),
		false,
		true,
		&"",
		false
	)
	spider_enemy = enemy
	if enemy != null:
		enemy.connect(&"defeated", Callable(self, "_on_spider_defeated"))


func _on_spider_defeated() -> void:
	if current_index < 0 or current_index >= stations.size():
		return
	if str(stations[current_index]["id"]) != "spiders":
		return
	spider_enemy = null
	var idx := int(state.get("spider_index", 0))
	var info: Dictionary = SPIDERS[idx] if idx < SPIDERS.size() else {}
	state["spider_index"] = idx + 1
	gameplay._show_purchase_notice("%s defeated! (%d/%d)" % [
		str(info.get("name", "Sentry")), idx + 1, SPIDERS.size()
	])
	_celebrate_daddy(0.7)
	if idx + 1 >= SPIDERS.size():
		state["spiders_done"] = true
		_finish_station()
	else:
		state["spider_timer"] = 0.85


# --- Sandbox gear helpers --------------------------------------------------

func _slots_filled() -> int:
	var filled := 0
	if GameState.gear_boots != &"":
		filled += 1
	if GameState.gear_body != &"":
		filled += 1
	if GameState.gear_weapon != &"":
		filled += 1
	return filled


func _grant_gear_sandbox() -> void:
	GameState.boots_purchased = true
	GameState.wing_boost_purchased = true
	GameState.wall_grips_purchased = true
	GameState.combat_upgrades = {
		"dash_boost": true,
		"charged_melee": true,
		"multi_shot": true,
	}
	GameState.gear_boots = &""
	GameState.gear_body = &""
	GameState.gear_weapon = &""


func _strip_gear() -> void:
	GameState.gear_boots = &""
	GameState.gear_body = &""
	GameState.gear_weapon = &""


# --- Prompt UI -------------------------------------------------------------

func _set_prompt(title: String, text: String) -> void:
	if not is_instance_valid(prompt_panel):
		return
	if title != _prompt_title_cache:
		_prompt_title_cache = title
		prompt_title.text = title
	if text != _prompt_text_cache:
		_prompt_text_cache = text
		prompt_text.text = text
	prompt_panel.visible = true


func _show_prompt() -> void:
	if is_instance_valid(prompt_panel):
		prompt_panel.visible = true


func _hide_prompt() -> void:
	if is_instance_valid(prompt_panel):
		prompt_panel.visible = false


func _update_prompt_text() -> void:
	if current_index < 0 or current_index >= stations.size():
		return
	var station: Dictionary = stations[current_index]
	var id := str(station["id"])
	var title := str(station["title"])
	match id:
		"move":
			_set_prompt(title, "Walk right with %s to reach the gate." % _bind("move_right"))
		"jump":
			_set_prompt(title, "Press %s to jump (%d/3). Hold it to jump higher!" % [
				_bind("jump"), int(state.get("jumps", 0))
			])
		"crouch_drop":
			if not bool(state.get("crouch_done", false)):
				var percent := int(clampf(float(state.get("crouch_time", 0.0)) / 0.4, 0.0, 1.0) * 100.0)
				_set_prompt(title, "Hold %s to crouch (%d%%)." % [_bind("crouch"), percent])
			elif not bool(state.get("drop_pressed", false)):
				_set_prompt(title, "Jump onto the blue platform and press %s to drop through." % _bind("drop_down"))
			else:
				_set_prompt(title, "Dropping through!")
		"melee":
			_set_prompt(title, "Smash both bullseyes with %s (%d/2)." % [
				_bind("melee"), int(state.get("melee_kills", 0))
			])
		"milk":
			if int(state.get("milk_phase", 0)) == 0:
				_set_prompt(title, "Shoot both bullseyes with %s (%d/2). Watch your milk counter!" % [
					_bind("shoot"), int(state.get("milk_kills", 0))
				])
			else:
				_set_prompt(title, "Hold %s to charge, then release a Milk Laser on the big bullseye!" % _bind("shoot"))
		"sprint":
			_set_prompt(title, "Hold %s while moving to sprint (%d/%d)." % [
				_bind("run"), int(minf(float(state.get("sprint_distance", 0.0)), 320.0)), 320
			])
		"dash":
			_set_prompt(title, "Press %s to dash (%d/2)." % [
				_bind("dash"), int(state.get("dashes", 0))
			])
		"aim":
			if not bool(state.get("aim_milk", false)):
				_set_prompt(title, "Hold %s and Fire Milk (%s) to hit the high bullseye." % [
					_bind("aim_up"), _bind("shoot")
				])
			elif not bool(state.get("aim_melee", false)):
				_set_prompt(title, "Hold %s and Melee (%s) to hit the high target." % [
					_bind("aim_up"), _bind("melee")
				])
			else:
				_set_prompt(title, "Both aimed hits landed!")
		"spiders":
			var idx := int(state.get("spider_index", 0))
			if idx < SPIDERS.size():
				var info: Dictionary = SPIDERS[idx]
				_set_prompt("Spiders (%d/%d) — %s" % [idx + 1, SPIDERS.size(), str(info["name"])], str(info["tip"]))
			else:
				_set_prompt("Spiders", "All spiders defeated!")
		"items":
			if _shop_seen:
				_set_prompt(title, "Close the shop to continue.")
			else:
				_set_prompt(title, "Walk to Ate MJ and press %s to open her shop." % _bind("interact"))
		"gear":
			var filled := _slots_filled()
			if is_instance_valid(gameplay.gear_screen):
				if filled >= 3:
					_set_prompt(title, "Close the Gear screen with Tab to continue.")
				else:
					_set_prompt(title, "Equip one item in each slot (%d/3)." % filled)
			else:
				_set_prompt(title, "Press Tab to open Gear, equip one item in each slot, then close it (%d/3)." % filled)
		"spikes":
			_set_prompt(title, "Fall onto spikes while holding %s + pressing %s to bounce. Cross both beds! Bounces: %d" % [
				_bind("aim_up"), _bind("melee"), bounce_count
			])


# --- Finish ----------------------------------------------------------------

func _show_finish_panel() -> void:
	phase = "finish"
	_hide_prompt()
	GameState.paused = true
	if is_instance_valid(finish_panel):
		finish_panel.visible = true
	if is_instance_valid(finish_back_button):
		finish_back_button.grab_focus()


func _on_finish_back_pressed() -> void:
	_restore_and_record()
	gameplay.get_tree().change_scene_to_file("res://menu.tscn")


func _on_finish_start_pressed() -> void:
	_restore_and_record()
	GameState.start_story_requested = true
	gameplay.get_tree().change_scene_to_file("res://menu.tscn")


# --- Per-frame logic -------------------------------------------------------

func tick(delta: float) -> void:
	if phase == "finish":
		return
	_observe_paused_ui()
	if phase == "intro_card" or phase == "card" or phase == "final_wait":
		if GameState.paused:
			return
		if phase == "final_wait":
			phase = "finish"
			_show_finish_panel()
			return
		phase = "practice"
		if current_index >= 0:
			_update_prompt_text()
			_show_prompt()
		return
	if GameState.paused:
		return
	_tick_daddy(delta)
	if current_index < 0 or phase == "done":
		var next_idx := current_index + 1
		if next_idx < stations.size() and player.global_position.x >= float(stations[next_idx]["trigger_x"]):
			_activate_station(next_idx)
			_update_objective_label()
		return
	if phase == "practice":
		_tick_practice(delta)


func _observe_paused_ui() -> void:
	if phase != "practice" or current_index < 0 or current_index >= stations.size():
		return
	var id := str(stations[current_index]["id"])
	if id == "items":
		if is_instance_valid(gameplay.shop_panel) and gameplay.shop_panel.visible:
			_shop_seen = true
	elif id == "gear":
		if is_instance_valid(gameplay.gear_screen):
			_gear_opened = true
			if _slots_filled() >= 3:
				_gear_equipped = true


func _tick_practice(delta: float) -> void:
	_tick_respawns(delta)
	var station: Dictionary = stations[current_index]
	match str(station["id"]):
		"move":
			if player.global_position.x >= 1200.0:
				_finish_station()
				return
		"jump":
			if Input.is_action_just_pressed("jump"):
				state["jumps"] = int(state.get("jumps", 0)) + 1
				if int(state["jumps"]) >= 3:
					_finish_station()
					return
		"crouch_drop":
			if not bool(state.get("crouch_done", false)):
				if bool(player.get("is_crouching")):
					state["crouch_time"] = float(state.get("crouch_time", 0.0)) + delta
					if float(state["crouch_time"]) >= 0.4:
						state["crouch_done"] = true
			elif not bool(state.get("drop_pressed", false)):
				if (
					player.is_on_floor()
					and player.global_position.y <= 585.0
					and Input.is_action_just_pressed("drop_down")
				):
					state["drop_pressed"] = true
			elif player.global_position.y >= 625.0:
				_finish_station()
				return
		"melee":
			if int(state.get("melee_kills", 0)) >= 2:
				_finish_station()
				return
		"milk":
			if int(state.get("milk_phase", 0)) == 0 and int(state.get("milk_kills", 0)) >= 2:
				state["milk_phase"] = 1
				target_specs["milk_laser"] = {"x": 5600.0, "y": 604.0, "hp": 2}
				_spawn_target_by_key("milk_laser")
			if int(state.get("milk_phase", 0)) == 1 and int(state.get("laser_kills", 0)) >= 1:
				_finish_station()
				return
		"sprint":
			if Input.is_action_pressed("run") and absf(player.velocity.x) > 190.0:
				state["sprint_distance"] = float(state.get("sprint_distance", 0.0)) + absf(player.velocity.x) * delta
			if float(state.get("sprint_distance", 0.0)) >= 320.0:
				_finish_station()
				return
		"dash":
			var dashing := bool(player.get("dash_active"))
			if dashing and not _dash_prev:
				state["dashes"] = int(state.get("dashes", 0)) + 1
			_dash_prev = dashing
			if int(state.get("dashes", 0)) >= 2:
				_finish_station()
				return
		"aim":
			if bool(state.get("aim_milk", false)) and bool(state.get("aim_melee", false)):
				_finish_station()
				return
		"spiders":
			if spider_enemy == null and not bool(state.get("spiders_done", false)):
				var timer := float(state.get("spider_timer", 0.0))
				if timer > 0.0:
					timer = maxf(0.0, timer - delta)
					state["spider_timer"] = timer
					if timer <= 0.0:
						_spawn_spider(int(state.get("spider_index", 0)))
		"items":
			if _shop_seen and not gameplay.shop_panel.visible:
				_finish_station()
				return
		"gear":
			if _gear_equipped and not is_instance_valid(gameplay.gear_screen):
				_finish_station()
				return
		"spikes":
			var vy: float = player.velocity.y
			if _prev_player_vy > 40.0 and vy <= -380.0 and vy >= -460.0:
				bounce_count += 1
			_prev_player_vy = vy
			if player.global_position.x >= 16820.0 and bounce_count >= 1:
				_finish_station()
				return
	_update_prompt_text()
	_show_prompt()


## Called by gameplay.game_over() in tutorial mode: infinite lives, back to the
## current lesson with full hearts. No life, death counter or save is touched.
func on_player_defeated() -> void:
	if phase == "finish":
		return
	GameState.hearts = GameState.max_hearts
	GameState.milk = maxi(GameState.milk, 30)
	GameState.paused = false
	if is_instance_valid(player):
		player.global_position = respawn_point
		player.velocity = Vector2.ZERO
		player.reset_physics_interpolation()
		player.set("invulnerable", 1.3)
		player.set("hurt_animation_active", false)
		player.set("life_loss_animation_active", false)
		player.emit_signal("changed")
	if is_instance_valid(gameplay.player_camera):
		gameplay.player_camera.reset_smoothing()
	if current_index >= 0 and current_index < stations.size():
		if str(stations[current_index]["id"]) == "spiders":
			if is_instance_valid(spider_enemy):
				spider_enemy.queue_free()
			spider_enemy = null
			state["spider_timer"] = 0.75
	_prev_player_vy = 0.0
	gameplay.update_hud()
	gameplay._show_purchase_notice("Don't worry — in the tutorial you never lose a life! Try again.")
