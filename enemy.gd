extends CharacterBody2D

## Two-row moveset atlas (256x320 cells, 8 columns): row 0 holds the original
## idle/walk/hurt/defeat frames, row 1 adds the move poses/effects (staff flare,
## crescent slash, vortex ring, wind streaks, fire orb, base flames, charge).
const DRAGON_LADY_SHEET_PATH := "res://assets/sprites/characters/dragon_lady_moves_pixelated.png"
const BOSS_ANIMATION_COLUMNS := 8
const WEB_SHOT := preload("res://web_shot.tscn")
# Spider art. Sheets are read straight from the PNGs at runtime so a changed
# sheet never serves a stale import cache.
const SPIDER_WALK_SHEET_PATH := "res://assets/sprites/enemies/spider_walk.png"
const SPIDER_WEB_SHOOT_SHEET_PATH := "res://assets/sprites/enemies/spider_web_shoot.png"
const SPIDER_AMBUSH_SHEET_PATH := "res://assets/sprites/enemies/spider_ambush_jump.png"
const SPIDER_CHARGE_SHEET_PATH := "res://assets/sprites/enemies/spider_charge.png"
const SPIDER_LUNGE_ARC_SHEET_PATH := "res://assets/sprites/enemies/spider_lunge_arc.png"
const SPIDER_WALK_FRAME_SIZE := Vector2(256.0, 256.0)
const SPIDER_ACTION_FRAME_SIZE := Vector2(384.0, 384.0)
const SPIDER_ACTION_FRAME_COUNT := 6
## Boss move effect atlases (chunky pixel art, transparent backgrounds).
const FX_TORNADO_ATLAS := "res://assets/sprites/effects/boss_sweep_tornado_atlas.png"
const FX_TORNADO_FRAME := Vector2(64.0, 80.0)
const FX_TORNADO_FRAMES := 6
## The tornado art fills 52x52 px of its 64x80 frame and sits 10 px below the
## frame centre. Scaled to cover the 168x180 sweep hit box and offset back up
## so the funnel rides the whole highlighted lane instead of hanging at its
## bottom edge.
const FX_TORNADO_SCALE := 3.4
const FX_TORNADO_OFFSET := Vector2(0.0, -10.0)
const FX_FIRE_ATLAS := "res://assets/sprites/effects/boss_fire_ring_flames_atlas.png"
const FX_FIRE_FRAME := Vector2(84.0, 72.0)
const FX_FIRE_FRAMES := 4
const FX_FIRE_FRAME_TIME := 0.13
const FX_FIRE_SCALE := 1.0
## Bottom of every frame is the flame's base, so sprites anchor bottom-centre
## on the burning ring and rise upward from the band.
const FX_FIRE_ANCHOR_OFFSET := Vector2(-42.0, -72.0)
const FX_SPAWN_ATLAS := "res://assets/sprites/effects/boss_spawn_particles_atlas.png"
const FX_SPAWN_FRAME := Vector2(40.0, 40.0)
const FX_SPAWN_FRAMES := 6
const FX_HEAL_ATLAS := "res://assets/sprites/effects/heal_plus_atlas.png"
const FX_HEAL_FRAME := Vector2(24.0, 24.0)
const FX_HEAL_FRAMES := 5
const FX_FRAME_TIME := 0.09
## The spider body's collision circle radius and how far the art sinks into the
## grass below the walking surface (matches the player's and NPCs' nudge).
const SPIDER_BODY_RADIUS := 48.0
const SPIDER_GROUND_NUDGE := 3.0
# Walk sheet rows are not in variant order: each row's colours match one action
# sheet. 1 charger = mossy (row 3), 2 ambusher = orange (row 1), 3 armored =
# purple (row 2), 4 lunger = green-striped (row 0). 5 flyer shares a row.
const SPIDER_WALK_ROWS := {1: 3, 2: 1, 3: 2, 4: 0, 5: 3}
# The 384 px action cells carry more padding than the 256 px walk cells. These
# offsets (source pixels, scaled with the sprite) put each action sheet's art
# where the walk art rests, so the spider does not jump or sink between them.
const SPIDER_ACTION_OFFSETS := {
	&"charge": Vector2(15.4, -44.0),
	&"ambush": Vector2(15.8, -47.0),
	&"web": Vector2(11.4, -31.6),
	&"lunge": Vector2(21.9, -45.6)
}
# The armored spider lobs its web now. The landing point is fixed when the
# telegraph starts, so the ring it shows is the ground it will hit.
const WEB_ARC_TELEGRAPH := 0.6
const WEB_ARC_GRAVITY := 900.0
const WEB_ARC_HORIZONTAL_SPEED := 420.0
const WEB_ARC_MIN_RANGE := 140.0
const WEB_ARC_MAX_RANGE := 620.0
const WEB_ARC_RECOIL_SPEED := 180.0
# Landing highlight only: the amber ring marks the locked landing spot through
# the telegraph and the flight, then fades into an impact flash. It never
# deals damage; the arc only hurts on direct contact in flight.
const WEB_ARC_LANDING_RADIUS := 68.0
const WEB_ARC_LANDING_COLOR := Color(1.0, 0.78, 0.15, 0.42)
const WEB_ARC_IMPACT_FLASH_TIME := 0.28
const FLAT := preload("res://flat_visuals.gd")
const ENEMY_ARCHETYPES: Array[Resource] = [
	preload("res://archetypes/charger.tres"),
	preload("res://archetypes/ambusher.tres"),
	preload("res://archetypes/armored.tres"),
	preload("res://archetypes/lunger.tres"),
	preload("res://archetypes/flyer.tres"),
	preload("res://archetypes/flyer_slam.tres")
]

signal defeated
signal health_changed(current: int)

enum SpiderState { PATROL, CHASE }
enum LargeAttackState { NONE, TELEGRAPH, LUNGE, RECOVER }
enum SpiderRole { CHARGER, AMBUSHER, ARMORED, LUNGER, FLYER, SLAM_FLYER }
enum ChargerState { NONE, TELEGRAPH, CHARGE, TIRED }
enum AmbushState { NONE, TELEGRAPH, LEAP, HIDDEN_WAIT, DROP, RECOVER }

@export var hp := 3
@export var patrol := true
@export var speed := 38.0
@export var chase_speed := 86.0
@export var aggro_range := 520.0
@export var patrol_range := 155.0
@export var boss := false
@export_range(1, 6) var spider_variant := 1
@export var debug_test_spawn := false
@export var enemy_archetype: EnemyArchetype
@export var blockout_test_mode := false

const GRAVITY := 1100.0
const SPIDER_JUMP := -390.0
const LUNGE_RECOVERY_TIME := 0.55
const AMBUSH_RECOVER_TIME := 0.55
const AMBUSH_FLEE_TIME := 1.25
const AMBUSH_LEAP_TIME := 0.72
const AMBUSH_HIDDEN_WAIT := 1.15
const AMBUSH_HIDDEN_HEIGHT := 800.0
const AMBUSH_LEAP_VELOCITY := -1450.0
const AMBUSH_DROP_SPEED := 1800.0
const AMBUSH_DAMAGE_RADIUS := 68.0
# The ambusher tracks Baby Dragon's x while it is still above the screen, then
# hangs on the locked line so there is time to step out of the lane before the
# drop starts. The hang is the dodge window; the drop speed never changes.
const AMBUSH_HANG_TIME := 0.6
const AMBUSH_BODY_RADIUS := 48.0
const CONTACT_DAMAGE_RADIUS := 68.0
const ARMOR_REACTIVATION_COOLDOWN := 3.0
const ATTACK_WARNING_HALF_CIRCLE_STEPS := 12
# Dragon Lady steps. Every attack is chosen, moved into position, telegraphed
# with a warning built from the same numbers as its hit test, struck, then
# recovered from. Warning shapes are never tuned separately from hit boxes.
const BOSS_STEP_IDLE := 0
const BOSS_STEP_TELEGRAPH := 1
const BOSS_STEP_STRIKE := 2
const BOSS_STEP_RECOVER := 3
const BOSS_STEP_REPOSITION := 4
const BOSS_STEP_SETTLE := 5
const BOSS_ATTACK_CLUB := 0
const BOSS_ATTACK_SWEEP := 1
const BOSS_ATTACK_CHARGE := 2
const BOSS_ATTACK_RING := 3
const BOSS_CLUB_RADIUS := 230.0
const BOSS_CLUB_TELEGRAPH := 0.95
const BOSS_CLUB_STRIKE := 0.30
const BOSS_SWEEP_SPEED := 700.0
const BOSS_SWEEP_SPEED_PHASE3 := 760.0
const BOSS_SWEEP_HIT_HALF_WIDTH := 84.0
const BOSS_SWEEP_HIT_HALF_HEIGHT := 90.0
const BOSS_SWEEP_TELEGRAPH_PHASE2 := 1.80
const BOSS_SWEEP_TELEGRAPH_PHASE3 := 1.40
const BOSS_CHARGE_TELEGRAPH_TIME := 0.80
const BOSS_CHARGE_TELEGRAPH_PHASE3 := 0.70
const BOSS_CHARGE_SPEED := 720.0
const BOSS_CHARGE_SPEED_PHASE3 := 820.0
const BOSS_CHARGE_DISTANCE := 900.0
const BOSS_CHARGE_RADIUS := 68.0
const BOSS_TIRED_TIME := 1.80
const BOSS_SETTLE_TIME := 0.35
const BOSS_REPOSITION_SPEED := 120.0
const BOSS_REPOSITION_TIMEOUT := 1.2
const BOSS_ARENA_HALF_WIDTH_DEFAULT := 700.0
# One FIFO queue for everything she does. Each entry is {"kind", "value"}; the
# pump only ever starts the head, and only while nothing is still playing.
const BOSS_MOVE_ATTACK := &"attack"
const BOSS_MOVE_FIRE := &"fire"
const BOSS_MOVE_WAVE := &"wave"
# Ring of Fire: a burning hoop around her with one gap. The hoop stands taller
# than a normal jump can clear, and the gap is sized from Baby Dragon's own
# capsule, so the opening is the only way in and never needs an upgrade.
const BOSS_RING_RADIUS := 320.0
const BOSS_RING_THICKNESS := 30.0
const BOSS_RING_GAP_MARGIN := 24.0
const BOSS_RING_TELEGRAPH := 1.30
const BOSS_RING_DURATION := 3.00
const BOSS_RING_STAGGER_TIME := 2.00
const BOSS_RING_STAGGER_HITS := 3
const BOSS_RING_ARC_STEPS := 40
# Punishment. A hit that lands while she is guarding never hurts her; it rolls a
# fair 50/50 between the fire retaliation and a heal. Fire is punishment-only
# now and is no longer in her attack plan. Every number below is tuning, and
# none of them is difficulty-dependent.
const PUNISH_HEAL_AMOUNT := 1
## Heals she may get from the punishment coin per phase.
const PUNISH_HEAL_CAP_PER_PHASE := 2
const PUNISH_ROLL_DEBOUNCE := 0.4
const PUNISH_FIRE_TELEGRAPH := 0.6
const PUNISH_FIRE_DURATION := 0.9
const PUNISH_FIRE_COOLDOWN := 2.0
const PUNISH_FIRE_RADIUS := BOSS_RING_RADIUS
const PUNISH_HEAL_FLASH_TIME := 0.18
## Boss 2's hoop slowly orbits so the gap moves; Dragon Lady's does not.
const PUNISH_FIRE_SPIN_SPEED := 1.15
const PUNISH_FIRE_SPIN_STEP := 0.7
const PUNISH_HINT := "She's guarding. Wait until she's tired."
# Spawnling waves. She is untouchable while any spawnling from her waves is
# alive. Each wave fires once, in order, the first time her health reaches its
# fraction. Spawnlings keep WAVE_SPAWNLING_HP whatever the level or difficulty
# and never count toward the level's clear requirement.
const WAVE_THRESHOLD_FRACTIONS := [0.75, 0.50, 0.25]
const WAVE_SIZES := [2, 2, 3]
const WAVE_VARIANTS := [[1, 1], [2, 2], [1, 1, 4]]
const WAVE_SPAWNLING_HP := 3
const WAVE_ARRIVAL_TIME := 0.6
# After the ring's warning, each spawnling rises out of the ground for this
# long: no hitbox, no contact damage, no AI until it is fully up.
const WAVE_EMERGE_TIME := 2.0
# How far below its resting spot an emerging spider's sprite starts.
const EMERGE_DEPTH := 104.0
const WAVE_SPAWN_INSET := 140.0
const WAVE_SPAWN_STAGGER := 0.15
# A ring is never announced within this many pixels of Baby Dragon, so a
# spawnling cannot rise directly underfoot.
const WAVE_SPAWN_PLAYER_CLEARANCE := 180.0
const WAVE_SHIELD_RADIUS := 128.0
const WAVE_HINT := "Defeat her spawnlings first!"
const WALK_FRAME_COUNT := 6
const BOSS_ANIMATION_FRAME_SIZE := Vector2(256.0, 320.0)
const BOSS_DEFEAT_ANIMATION_TIME := 0.9

var home_x := 0.0
var direction := -1.0
var attack_clock := 0.7
var attack_state := 0
var vulnerable := false
var boss_tired := false
var boss_phase := 1
var boss_max_hp := 0
var boss_animation_state: StringName = &""
var boss_animation_clock := 0.0
var boss_home_x := 0.0
var boss_attack_direction := 1.0
var boss_arena_ground_y := 0.0
var boss_sweep_warning: Node2D
var boss_club_warning: Node2D
var boss_charge_warning: Node2D
var boss_ring_warning: Node2D
var boss_ring_gap_direction := 1.0
var boss_ring_center := Vector2.ZERO
var boss_ring_active := false
var boss_ring_entered := false
var boss_ring_player_outside := false
var boss_ring_stagger_hits := 0
# Punishment roll and its fire overlay. Kept entirely apart from attack_state so
# a retaliation can never restart her cycle, interrupt a live strike, or shorten
# the tired window.
var punish_rng := RandomNumberGenerator.new()
var punish_rolls := 0
var punish_heal_rolls := 0
var punish_fire_rolls := 0
var punish_heals_in_phase := 0
var punish_roll_debounce := 0.0
var punish_fire_active := false
var punish_fire_burning := false
var punish_fire_clock := 0.0
var punish_fire_cooldown := 0.0
var punish_fire_center := Vector2.ZERO
var punish_fire_gap_direction := 1.0
var punish_fire_warning: Node2D
var _sweep_tornado: Sprite2D
var _punish_fire_flames: Node2D
var _punish_fire_flame_sprites: Array[Sprite2D] = []
var _punish_fire_fx_clock := 0.0
var _sweep_fx_clock := 0.0
var _spawn_fx: Sprite2D
var punish_hint_shown := false
# Wave bookkeeping: one latch per wave so healing back over a threshold can
# never re-fire it, plus the spawnlings that still stand between the player
# and her health.
var wave_latched := [false, false, false]
var wave_spawnlings: Array[Node] = []
var wave_pending_spawns := 0
var wave_hint_shown := false
var boss_shield: Node2D
var boss_bar_locked := false
# Boss 2 is this same boss driven by three LevelData fields. Dragon Lady's
# level leaves them at 1 / 1.0 / 1, so her fight is untouched.
var boss_player_damage := 1
var boss_speed_scale := 1.0
var boss_fire_rings := 1
var boss_start_phase := 1
var boss_heal_chance := 0.5
var punish_fire_rings_left := 1
# Her attacks run one at a time. Every attack, fire ring and spawnling wave is
# a move in this FIFO queue; a retaliation that rolls while she is busy waits
# its turn here instead of overlapping.
var boss_move_queue: Array[Dictionary] = []
var punish_fire_queued := false
var punish_fire_spin := 0.0
var boss_fight_active := true
var boss_attack_kind := BOSS_ATTACK_CLUB
var boss_plan_index := 0
var boss_move_target := 0.0
var boss_move_direction := 1.0
var boss_charge_distance := BOSS_CHARGE_DISTANCE
var boss_charge_travelled := 0.0
var boss_arena_half_width := BOSS_ARENA_HALF_WIDTH_DEFAULT
var boss_sweep_x := 0.0
var boss_sweep_y := 0.0
var boss_sweep_direction := 1.0
var boss_sweep_hit := false
var boss_charge_direction := 1.0
var spider_state := SpiderState.PATROL
var walk_distance := 0.0
var large_attack_state := LargeAttackState.NONE
var large_attack_timer := 0.0
var large_attack_cooldown := 0.65
var lunge_direction := 1.0
var charger_state := ChargerState.NONE
var charger_timer := 0.0
var charger_cooldown := 0.65
var ambush_state := AmbushState.NONE
var ambush_timer := 0.0
var ambush_cooldown := 0.65
var ambush_flee_timer := 0.0
var stomp_flee_time := 0.0
var stomp_flee_direction := 1.0
var ambush_hit_player := false
var ambush_warning: Node2D
var charger_warning: Node2D
var ambush_start_position := Vector2.ZERO
var ambush_drop_position := Vector2.ZERO
var ambush_hidden_position := Vector2.ZERO
var ambush_locked := false
var ambush_hang_timer := 0.0
var web_shot_cooldown := 0.65
var flyer_slam_cooldown := 0.0
var flyer_slam_state := 0
var flyer_slam_timer := 0.0
var flyer_slam_target := Vector2.ZERO
var flyer_slam_warning: Node2D
var web_arc_target := Vector2.ZERO
var web_arc_pending := false
var web_arc_landing_marker: Node2D
var web_arc_projectile: Node = null
# Summoned spawnlings rise out of the ground first: harmless and untouchable
# until emerge_clock reaches zero.
var is_summon := false
var emerge_clock := 0.0
var emerge_duration := 0.0


var web_attack_timer := 0.0
var contact_knockback_time := 0.0
var contact_knockback_direction := 1.0
var hit_flash_time := 0.0
var _dead := false
var _role := SpiderRole.CHARGER
var _jump_multiplier := 1.3
var _health_pips: Node2D
var _walk_frames: Array[AtlasTexture] = []
var _lunge_frames: Array[AtlasTexture] = []
var _spider_animation_frames: Dictionary = {}
var web_arc_telegraph_left := 0.0
static var _spider_sheet_cache: Dictionary = {}
static var _frame_bottom_row_cache: Dictionary = {}
var _current_animation_frame := -1
var _current_animation := ""
var _sprite_offset_facing_left := false
var _sprite_rest_position := Vector2.ZERO
var _sprite_rest_rotation := 0.0
var _base_spider_scale := Vector2.ONE
var _flyer_base_y := 0.0
var _player: CharacterBody2D
var _blockout_body_visual: Polygon2D
var _blockout_contact_visual: Polygon2D
var _blockout_body_size := Vector2.ZERO
var _blockout_body_origin := Vector2.ZERO
var _blockout_contact_origin := Vector2.ZERO
var _foot_probe: RayCast2D
var wall_climb_time := 0.0
var special_cooldown := 1.40
var special_duration := 1.25
var special_telegraph_time := 0.55
var tired_time := 0.70
var special_speed := 420.0
var special_jump_velocity := -780.0
var armor_points := 0
var armor_break_time := 1.20
var armor_broken_time := 0.0
var armor_reactivation_timer := 0.0
var stagger_hits_required := 2
var stagger_hits := 0
var stagger_time := 0.55
var stagger_timer := 0.0
# Stagger rule: one melee hit marks a spider, then stomping on it while marked
# procs the stagger. Milk shots never mark or stagger.
var melee_stagger_armed := false
var squad_priority := 1
var squad_attack_active := false
var squad_lockout := 0.0

func _ready() -> void:
	home_x = global_position.x
	_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	_foot_probe = RayCast2D.new()
	_foot_probe.name = "FootProbe"
	_foot_probe.position = Vector2(44.0, 0.0)
	_foot_probe.target_position = Vector2(0.0, 90.0)
	_foot_probe.collision_mask = 8
	_foot_probe.enabled = true
	add_child(_foot_probe)
	if boss:
		boss_home_x = global_position.x
		# Her art and warnings must draw in front of the LevelBuilder ground and
		# arena platform art (z -1), not behind it with the rest of Actors (-10).
		z_as_relative = false
		z_index = 1
		boss_max_hp = hp
		boss_arena_ground_y = global_position.y + 48.0
		var current_scene := get_tree().current_scene
		if is_instance_valid(current_scene) and current_scene.has_method("route_surface_y"):
			boss_arena_ground_y = current_scene.route_surface_y(global_position.x)
		_create_boss_attack_warnings()
		_create_boss_shield()
		_read_boss_variant()
		punish_rng.randomize()
		$Name.text = "Dragon Lady"
		var dragon_lady_sheet := _load_spider_sheet(DRAGON_LADY_SHEET_PATH)
		if dragon_lady_sheet != null:
			$Sprite2D.texture = dragon_lady_sheet
		$Sprite2D.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		$Sprite2D.region_enabled = true
		$Sprite2D.region_rect = Rect2(Vector2.ZERO, BOSS_ANIMATION_FRAME_SIZE)
		$Sprite2D.scale = Vector2(0.82, 0.82)
		$Sprite2D.position.y = -60.0
		_update_boss_visual(0.0)
	else:
		_configure_spider_role()
		_flyer_base_y = global_position.y
		if _role == SpiderRole.AMBUSHER:
			_create_ambush_warning()
		elif _role == SpiderRole.CHARGER:
			charger_warning = _create_attack_path_warning("ChargerWarning")
		$Name.text = _spider_name()
		var spider_scale := Vector2(0.09, 0.09) if hp == 3 else Vector2(0.11, 0.11)
		if spider_variant > 0:
			spider_scale = Vector2(0.36, 0.36) if hp == 3 else Vector2(0.70, 0.70)
		else:
			spider_scale = Vector2(0.13, 0.13)
		if _role == SpiderRole.FLYER or _role == SpiderRole.SLAM_FLYER:
			spider_scale = Vector2(0.54, 0.54)
			$Sprite2D.modulate = (
				Color(0.81, 0.955, 1.0, 1.0)
				if _role == SpiderRole.FLYER
				else Color(0.90, 0.76, 1.0, 1.0)
			)
		_base_spider_scale = spider_scale
		$Sprite2D.scale = spider_scale
		$Sprite2D.position = Vector2.ZERO
		_build_spider_animation_frames()
		_ground_spider_sprite()
		_sprite_rest_position = $Sprite2D.position
		_sprite_rest_rotation = $Sprite2D.rotation
	if blockout_test_mode:
		_setup_blockout_visuals()
	else:
		# Flat block-out is a debug view only: normal play draws the sprite art.
		$Sprite2D.visible = true
	if not boss:
		_set_spider_animation("walk", 0)
		_build_health_pips()
	if boss:
		_sprite_rest_position = $Sprite2D.position
		_sprite_rest_rotation = $Sprite2D.rotation
	if is_summon and not boss:
		_begin_emerge()

## Spiders of a boss wave rise out of the ground for WAVE_EMERGE_TIME: no AI,
## no hitbox, no contact damage. take_hit and the contact signal ignore them
## until emerge_clock reaches zero.
func is_emerging() -> bool:
	return emerge_clock > 0.0


func _begin_emerge() -> void:
	emerge_duration = WAVE_EMERGE_TIME
	emerge_clock = emerge_duration
	velocity = Vector2.ZERO
	# Behind the ground art while below the surface, so the rise reads as
	# coming out of the floor instead of sliding over it.
	z_index = -2
	$Name.visible = false
	_create_spawn_particles()
	var hitbox := get_node_or_null("Hitbox") as Area2D
	if hitbox != null:
		hitbox.set_deferred("monitorable", false)
		hitbox.set_deferred("collision_layer", 0)
	var contact := get_node_or_null("ContactDamage") as Area2D
	if contact != null:
		contact.set_deferred("monitoring", false)
	_apply_emerge_visual(0.0)


func _create_spawn_particles() -> void:
	var texture := _load_spider_sheet(FX_SPAWN_ATLAS)
	if texture == null:
		return
	_spawn_fx = Sprite2D.new()
	_spawn_fx.name = "SpawnParticles"
	_spawn_fx.texture = texture
	_spawn_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spawn_fx.region_enabled = true
	_spawn_fx.region_rect = Rect2(Vector2.ZERO, FX_SPAWN_FRAME)
	_spawn_fx.position = Vector2(0.0, 44.0)
	_spawn_fx.scale = Vector2(2.6, 2.6)
	# Drawn above the ground art even while the spider body is behind it.
	_spawn_fx.z_as_relative = false
	_spawn_fx.z_index = 7
	add_child(_spawn_fx)


func _update_emerge(delta: float) -> void:
	emerge_clock = maxf(0.0, emerge_clock - delta)
	var progress := 1.0
	if emerge_duration > 0.0:
		progress = clampf(1.0 - emerge_clock / emerge_duration, 0.0, 1.0)
	_apply_emerge_visual(progress)
	if is_instance_valid(_spawn_fx):
		var frame := mini(int(progress * FX_SPAWN_FRAMES), FX_SPAWN_FRAMES - 1)
		_spawn_fx.region_rect = Rect2(
			Vector2(float(frame) * FX_SPAWN_FRAME.x, 0.0), FX_SPAWN_FRAME
		)
	if emerge_clock <= 0.0:
		_finish_emerge()


func _apply_emerge_visual(progress: float) -> void:
	var eased := progress * progress * (3.0 - 2.0 * progress)
	var sink := (1.0 - eased) * EMERGE_DEPTH
	$Sprite2D.position.y = _sprite_rest_position.y + sink
	# Blockout silhouettes follow the same rise so both art modes match.
	if is_instance_valid(_blockout_body_visual):
		_blockout_body_visual.position.y = _blockout_body_origin.y + sink
	if is_instance_valid(_blockout_contact_visual):
		_blockout_contact_visual.position.y = _blockout_contact_origin.y + sink


func _finish_emerge() -> void:
	emerge_clock = 0.0
	z_index = 0
	if is_instance_valid(_spawn_fx):
		_spawn_fx.queue_free()
		_spawn_fx = null
	$Name.visible = true
	$Sprite2D.position = _sprite_rest_position
	if is_instance_valid(_blockout_body_visual):
		_blockout_body_visual.position = _blockout_body_origin
	if is_instance_valid(_blockout_contact_visual):
		_blockout_contact_visual.position = _blockout_contact_origin
	velocity = Vector2.ZERO
	var hitbox := get_node_or_null("Hitbox") as Area2D
	if hitbox != null:
		hitbox.set_deferred("monitorable", true)
		hitbox.set_deferred("collision_layer", 2)
	var contact := get_node_or_null("ContactDamage") as Area2D
	if contact != null:
		contact.set_deferred("monitoring", true)

func _physics_process(delta: float) -> void:
	if GameState.paused or _dead:
		return
	if emerge_clock > 0.0:
		_update_emerge(delta)
		return
	if stomp_flee_time > 0.0:
		velocity.x = stomp_flee_direction * chase_speed * 1.35
		velocity.y = 0.0
		$ContactDamage.monitoring = false
		return
	var previous_x := global_position.x
	if not boss:
		if _role == SpiderRole.FLYER or _role == SpiderRole.SLAM_FLYER:
			_update_flyer_ai(delta)
		else:
			if not is_on_floor():
				velocity.y += GRAVITY * delta
			else:
				velocity.y = 0.0
			_update_spider_ai(delta)
	else:
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		else:
			velocity.y = 0.0
		_update_boss_movement(delta)
	move_and_slide()
	_constrain_to_active_arena()
	if not boss and _role != SpiderRole.FLYER and _role != SpiderRole.SLAM_FLYER and is_on_wall() and wall_climb_time <= 0.0:
		wall_climb_time = 0.45
		velocity.y = SPIDER_JUMP * 1.7
		velocity.x = direction * chase_speed * 0.7
	if not boss and _role != SpiderRole.FLYER and _role != SpiderRole.SLAM_FLYER:
		_update_spider_walk(delta, absf(global_position.x - previous_x))
	if not boss:
		_update_web_attack_animation(delta)


func _update_flyer_ai(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(_player):
		velocity = Vector2.ZERO
		return
	var offset := _player.global_position - global_position
	var pursuing := offset.length() <= aggro_range and not _player_in_safe_zone()
	if _role == SpiderRole.SLAM_FLYER:
		_update_slam_flyer(delta, pursuing)
		return
	if pursuing and absf(offset.x) > 1.0:
		direction = signf(offset.x)
	elif not pursuing and absf(global_position.x - home_x) >= patrol_range:
		direction = signf(home_x - global_position.x)
	var horizontal_target := chase_speed if pursuing else speed
	velocity.x = move_toward(velocity.x, direction * horizontal_target, chase_speed * 2.5 * delta)
	if not _enemy_may_enter(global_position.x + velocity.x * 0.4):
		velocity.x = 0.0
	var altitude_target := _player.global_position.y - 130.0 if pursuing else _flyer_base_y
	var vertical_error := clampf(altitude_target - global_position.y, -180.0, 180.0)
	velocity.y = move_toward(velocity.y, vertical_error * 0.75, 420.0 * delta)
	web_shot_cooldown = maxf(0.0, web_shot_cooldown - delta)
	var facing_direction := signf(offset.x)
	$Sprite2D.flip_h = facing_direction < 0.0
	if (
		pursuing
		and absf(offset.y) <= 460.0
		and web_shot_cooldown <= 0.0
		and _can_start_squad_attack()
	):
		_shoot_web(direction, offset.normalized())


func _update_slam_flyer(delta: float, pursuing: bool) -> void:
	flyer_slam_cooldown = maxf(0.0, flyer_slam_cooldown - delta)
	if flyer_slam_state == 1:
		flyer_slam_timer = maxf(0.0, flyer_slam_timer - delta)
		velocity = Vector2.ZERO
		$Sprite2D.modulate = Color(1.0, 0.72, 0.72, 1.0) if int(flyer_slam_timer * 12.0) % 2 == 0 else Color.WHITE
		if flyer_slam_timer <= 0.0:
			flyer_slam_state = 2
			flyer_slam_timer = special_duration
			$Sprite2D.modulate = Color(1.0, 0.58, 0.45, 1.0)
		return
	if flyer_slam_state == 2:
		var travel := flyer_slam_target - global_position
		if travel.length() <= 44.0 or flyer_slam_timer <= 0.0:
			global_position = flyer_slam_target
			flyer_slam_state = 3
			flyer_slam_timer = tired_time
			velocity = Vector2.ZERO
			$Sprite2D.modulate = Color(0.80, 0.72, 1.0, 1.0)
			if is_instance_valid(flyer_slam_warning):
				flyer_slam_warning.visible = false
			if (
				is_instance_valid(_player)
				and _player.global_position.distance_to(flyer_slam_target) <= 94.0
				and not (_player.has_method("is_damage_invulnerable") and _player.is_damage_invulnerable())
			):
				_player.hurt(global_position, 0.0, _player_damage_kind())
			var scene := _wave_scene()
			if is_instance_valid(scene) and scene.has_method("combat_feedback"):
				scene.combat_feedback(flyer_slam_target, 0.34, Color(0.78, 0.56, 1.0, 1.0), 16)
			return
		velocity = travel.normalized() * 820.0
		return
	if flyer_slam_state == 3:
		flyer_slam_timer = maxf(0.0, flyer_slam_timer - delta)
		velocity = Vector2(0.0, -260.0)
		$Sprite2D.modulate = Color(0.90, 0.76, 1.0, 1.0)
		if flyer_slam_timer <= 0.0:
			flyer_slam_state = 0
			flyer_slam_cooldown = special_cooldown
		return
	if pursuing and flyer_slam_cooldown <= 0.0 and _can_start_squad_attack():
		flyer_slam_state = 1
		flyer_slam_timer = special_telegraph_time
		flyer_slam_target = _player.global_position
		var scene := _wave_scene()
		if is_instance_valid(scene) and scene.has_method("route_surface_y"):
			flyer_slam_target.y = float(scene.route_surface_y(flyer_slam_target.x)) - 34.0
		if is_instance_valid(flyer_slam_warning):
			flyer_slam_warning.queue_free()
		flyer_slam_warning = _create_attack_path_warning("SentrySlamWarning")
		flyer_slam_warning.global_position = flyer_slam_target
		_set_attack_warning_hitbox(flyer_slam_warning, Vector2.ZERO, 94.0)
		flyer_slam_warning.visible = true
		_reserve_squad_attack()
		_update_spider_name("Slam!")
		return
	var offset := _player.global_position - global_position
	if pursuing and absf(offset.x) > 1.0:
		direction = signf(offset.x)
	elif not pursuing and absf(global_position.x - home_x) >= patrol_range:
		direction = signf(home_x - global_position.x)
	var target_x := direction * (chase_speed if pursuing else speed)
	velocity.x = move_toward(velocity.x, target_x, chase_speed * 2.5 * delta)
	if not _enemy_may_enter(global_position.x + velocity.x * 0.4):
		velocity.x = 0.0
	var altitude_target := _player.global_position.y - 130.0 if pursuing else _flyer_base_y
	velocity.y = move_toward(velocity.y, clampf(altitude_target - global_position.y, -180.0, 180.0) * 0.75, 420.0 * delta)
	$Sprite2D.flip_h = direction < 0.0

func _update_spider_walk(delta: float, traveled: float) -> void:
	if (
		large_attack_state != LargeAttackState.NONE
		or charger_state != ChargerState.NONE
		or ambush_state != AmbushState.NONE
	):
		return
	if is_on_floor() and traveled > 0.001:
		walk_distance += traveled
		var stride_length := 24.0 if hp < 5 else 32.0
		var phase := fposmod(walk_distance / stride_length + home_x / stride_length, 1.0) * TAU
		var frame := int(floor(walk_distance / stride_length * WALK_FRAME_COUNT)) % WALK_FRAME_COUNT
		_set_spider_animation("walk", frame)
		$Sprite2D.position.y = _sprite_rest_position.y - absf(sin(phase)) * 1.25
		$Sprite2D.rotation = _sprite_rest_rotation
	else:
		_set_spider_animation("walk", 0)
		$Sprite2D.position.y = move_toward($Sprite2D.position.y, _sprite_rest_position.y, delta * 18.0)
		$Sprite2D.rotation = move_toward($Sprite2D.rotation, _sprite_rest_rotation, delta * 0.5)

func _update_spider_ai(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	var dx := 0.0
	var dy := 99999.0
	if is_instance_valid(_player):
		dx = _player.global_position.x - global_position.x
		dy = _player.global_position.y - global_position.y
	large_attack_cooldown = maxf(0.0, large_attack_cooldown - delta)
	contact_knockback_time = maxf(0.0, contact_knockback_time - delta)
	var was_stomp_fleeing := stomp_flee_time > 0.0
	stomp_flee_time = maxf(0.0, stomp_flee_time - delta)
	if was_stomp_fleeing and stomp_flee_time <= 0.0:
		$ContactDamage.monitoring = true
	wall_climb_time = maxf(0.0, wall_climb_time - delta)
	charger_cooldown = maxf(0.0, charger_cooldown - delta)
	ambush_cooldown = maxf(0.0, ambush_cooldown - delta)
	web_shot_cooldown = maxf(0.0, web_shot_cooldown - delta)
	squad_lockout = maxf(0.0, squad_lockout - delta)
	if squad_lockout <= 0.0 and _role == SpiderRole.ARMORED:
		squad_attack_active = false
	var was_armor_disabled := armor_points > 0 and not has_active_armor()
	_update_armor_cooldowns(delta)
	var was_staggered := stagger_timer > 0.0
	stagger_timer = maxf(0.0, stagger_timer - delta)
	if stagger_timer > 0.0:
		velocity.x = 0.0
		$Sprite2D.modulate = Color(0.62, 1.0, 0.62, 1.0)
		_update_spider_name("Staggered! Vulnerable!")
		return
	elif was_staggered:
		$Sprite2D.modulate = Color.WHITE
		# A stomp that procced the stagger turned contact damage off; it comes
		# back when the spider recovers.
		$ContactDamage.monitoring = true
		_update_spider_name("")
	if not boss and armor_points > 0:
		if armor_broken_time > 0.0:
			$Sprite2D.modulate = Color(0.72, 1.0, 0.72, 1.0)
			_update_spider_name("Armor Broken! Vulnerable!")
		elif armor_reactivation_timer > 0.0:
			$Sprite2D.modulate = Color.WHITE
			_update_spider_name("Armor Recharging!")
		elif was_armor_disabled:
			$Sprite2D.modulate = Color.WHITE
			_update_spider_name("")
	var was_fleeing := ambush_flee_timer > 0.0
	ambush_flee_timer = maxf(0.0, ambush_flee_timer - delta)
	if _role == SpiderRole.AMBUSHER and was_fleeing and ambush_flee_timer <= 0.0:
		$ContactDamage.monitoring = true
	if _role == SpiderRole.AMBUSHER and ambush_flee_timer > 0.0:
		_update_ambush_flee(delta)
		return
	if contact_knockback_time > 0.0:
		velocity.x = contact_knockback_direction * 90.0
		velocity.y = -90.0
		return
	if _role == SpiderRole.AMBUSHER and ambush_state != AmbushState.NONE:
		_update_ambush(delta)
		return
	if wall_climb_time > 0.0:
		velocity.y = SPIDER_JUMP * 1.4
		velocity.x = direction * chase_speed * 0.7
		return
	if _role == SpiderRole.CHARGER and charger_state != ChargerState.NONE:
		_update_charger(delta)
		return
	if large_attack_state != LargeAttackState.NONE:
		_update_large_spider_lunge(delta)
		return
	if _escape_safe_zone():
		return
	var player_safe := _player_in_safe_zone()
	var player_in_proximity := (
		is_instance_valid(_player)
		and not player_safe
		and absf(dx) <= aggro_range
		and absf(dy) <= 150.0
	)
	spider_state = (
		SpiderState.CHASE
		if player_in_proximity
		else SpiderState.PATROL
	)
	if absf(dx) > 1.0:
		direction = signf(dx)
	if player_in_proximity:
		if (
			_role == SpiderRole.AMBUSHER
			and is_on_floor()
			and ambush_cooldown <= 0.0
			and _can_start_squad_attack()
		):
			_start_ambush()
			return
		if (
			_role == SpiderRole.CHARGER
			and charger_cooldown <= 0.0
			and _can_start_squad_attack()
		):
			_start_charger(direction)
			return
		if (
			_role == SpiderRole.LUNGER
			and large_attack_cooldown <= 0.0
			and _can_start_squad_attack()
		):
			_start_large_spider_lunge(direction)
			return
		if (
			_role == SpiderRole.ARMORED
			and web_shot_cooldown <= 0.0
			and _can_start_squad_attack()
		):
			_shoot_web(direction)
			return
	if spider_state == SpiderState.CHASE:
		velocity.x = direction * chase_speed
		if not _enemy_may_enter(global_position.x + velocity.x * 0.4):
			velocity.x = 0.0
		_foot_probe.position.x = direction * 48.0
		_foot_probe.force_raycast_update()
		var edge_ahead := is_on_floor() and not _foot_probe.is_colliding()
		var player_close_ahead := absf(dx) < 170.0 and signf(dx) == direction
		var player_below_ahead := dy > 60.0 and signf(dx) == direction
		if is_on_floor() and is_on_wall():
			if player_close_ahead:
				wall_climb_time = 0.45
				velocity.y = SPIDER_JUMP * 1.7
				velocity.x = direction * chase_speed * 0.7
			else:
				velocity.y = SPIDER_JUMP * _jump_multiplier
		elif is_on_floor() and edge_ahead and not player_below_ahead:
			direction *= -1.0
			velocity.x = direction * chase_speed
	else:
		if absf(global_position.x - home_x) >= patrol_range:
			direction = signf(home_x - global_position.x)
		_foot_probe.position.x = direction * 48.0
		_foot_probe.force_raycast_update()
		if is_on_floor() and (is_on_wall() or not _foot_probe.is_colliding()):
			direction *= -1.0
		velocity.x = direction * speed
		if not _enemy_may_enter(global_position.x + velocity.x * 0.4):
			velocity.x = 0.0
	var facing_direction := direction
	if is_instance_valid(_player) and absf(dx) > 1.0:
		facing_direction = signf(dx)
	$Sprite2D.flip_h = facing_direction < 0.0


func has_special_ready() -> bool:
	match _role:
		SpiderRole.AMBUSHER:
			return ambush_cooldown <= 0.0
		SpiderRole.CHARGER:
			return charger_cooldown <= 0.0
		SpiderRole.ARMORED:
			return web_shot_cooldown <= 0.0
		SpiderRole.LUNGER:
			return large_attack_cooldown <= 0.0
	return false


func _can_start_squad_attack() -> bool:
	if boss:
		return true
	if squad_lockout > 0.0:
		return false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == self or not is_instance_valid(enemy):
			continue
		if enemy.get("boss") == true:
			continue
		var other := enemy as Node2D
		if (
			absf(other.global_position.x - global_position.x) > 700.0
			or absf(other.global_position.y - global_position.y) > 220.0
		):
			continue
		if bool(enemy.get("squad_attack_active")):
			return false
		if float(enemy.get("squad_lockout")) > 0.0:
			return false
		var other_priority := int(enemy.get("squad_priority"))
		if (
			enemy.has_method("has_special_ready")
			and bool(enemy.call("has_special_ready"))
			and (
				other_priority < squad_priority
				or (
					other_priority == squad_priority
					and enemy.get_instance_id() < get_instance_id()
				)
			)
		):
			return false
	return true


func _reserve_squad_attack() -> void:
	var lockout := maxf(
		0.35,
		special_telegraph_time + special_duration + tired_time * 0.5
	)
	squad_attack_active = true
	squad_lockout = maxf(squad_lockout, lockout)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == self or not is_instance_valid(enemy) or enemy.get("boss") == true:
			continue
		var other := enemy as Node2D
		if (
			absf(other.global_position.x - global_position.x) > 700.0
			or absf(other.global_position.y - global_position.y) > 220.0
		):
			continue
		enemy.set("squad_lockout", maxf(float(enemy.get("squad_lockout")), lockout))


func _shoot_web(toward_player: float, aim_direction: Vector2 = Vector2.ZERO) -> void:
	web_shot_cooldown = special_cooldown
	web_attack_timer = 0.22
	_reserve_squad_attack()
	$Sprite2D.modulate = Color(0.675, 0.86, 1.0, 1.0)
	hit_flash_time = 0.12
	if not is_instance_valid(_player) or web_arc_pending:
		return
	_set_spider_animation("web", 0)
	web_arc_telegraph_left = WEB_ARC_TELEGRAPH
	var from := global_position + Vector2(0.0, -30.0)
	var aim := (
		aim_direction.normalized()
		if aim_direction.length_squared() > 0.0
		else Vector2(toward_player, 0.0)
	)
	var target: Vector2 = _player.global_position
	var reach := from.distance_to(target)
	if reach < WEB_ARC_MIN_RANGE:
		return
	if reach > WEB_ARC_MAX_RANGE:
		target = from + aim * WEB_ARC_MAX_RANGE
	# Locked here, on purpose: the hoop shows this spot and the web lands on it
	# even if Baby Dragon walks away.
	web_arc_target = target
	web_arc_pending = true
	_show_web_arc_landing(target)
	var timer := get_tree().create_timer(WEB_ARC_TELEGRAPH)
	timer.timeout.connect(_throw_web_arc)
	_update_spider_name("Web!")


## Amber ring on the locked landing spot. Decoration only: no hitbox, no damage.
func _show_web_arc_landing(at: Vector2) -> void:
	if is_instance_valid(web_arc_landing_marker):
		web_arc_landing_marker.queue_free()
	var marker := _create_attack_path_warning("WebArcLandingMarker")
	marker.global_position = at
	_set_attack_warning_hitbox(marker, Vector2.ZERO, WEB_ARC_LANDING_RADIUS)
	(marker.get_node("Hitbox") as Polygon2D).color = WEB_ARC_LANDING_COLOR
	marker.visible = true
	web_arc_landing_marker = marker


## Ballistic throw to the locked point, with a short kick back off the platform.
func _throw_web_arc() -> void:
	if not web_arc_pending or not is_inside_tree() or _dead:
		if is_instance_valid(web_arc_landing_marker):
			web_arc_landing_marker.queue_free()
		web_arc_landing_marker = null
		return
	web_arc_pending = false
	var from := global_position + Vector2(0.0, -30.0)
	var travel := web_arc_target - from
	var flight := clampf(absf(travel.x) / WEB_ARC_HORIZONTAL_SPEED, 0.35, 1.2)
	var launch := Vector2(
		travel.x / flight,
		(travel.y - 0.5 * WEB_ARC_GRAVITY * flight * flight) / flight
	)
	var projectile = WEB_SHOT.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = from
	projectile.velocity = launch
	projectile.arc_gravity = WEB_ARC_GRAVITY
	projectile.direction = launch.normalized()
	web_arc_projectile = projectile
	var landing_timer := get_tree().create_timer(flight)
	landing_timer.timeout.connect(_on_web_arc_landed)
	velocity.x = -signf(travel.x) * WEB_ARC_RECOIL_SPEED
	_set_spider_animation("web", 3)
	web_attack_timer = 0.22


## The web reaches its locked spot: close the highlight with a short flash and
## consume the projectile so it does not sail through the floor.
func _on_web_arc_landed() -> void:
	if is_instance_valid(web_arc_landing_marker):
		web_arc_landing_marker.queue_free()
	web_arc_landing_marker = null
	if is_instance_valid(web_arc_projectile) and not web_arc_projectile.is_queued_for_deletion():
		web_arc_projectile.queue_free()
	web_arc_projectile = null
	_spawn_web_impact_flash(web_arc_target)


func _spawn_web_impact_flash(at: Vector2) -> void:
	if not is_inside_tree():
		return
	var scene := get_tree().current_scene
	if not is_instance_valid(scene):
		return
	var flash := Polygon2D.new()
	flash.name = "WebArcLandingFlash"
	var points := PackedVector2Array()
	for step in range(24):
		var angle := TAU * float(step) / 24.0
		points.append(Vector2(cos(angle), sin(angle)) * WEB_ARC_LANDING_RADIUS)
	flash.polygon = points
	flash.color = Color(1.0, 0.9, 0.55, 0.85)
	flash.position = at
	flash.z_index = 3
	scene.add_child(flash)
	var tween := flash.create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, WEB_ARC_IMPACT_FLASH_TIME)
	tween.tween_callback(flash.queue_free)


func _update_web_attack_animation(delta: float) -> void:
	if web_arc_pending:
		# Windup while the landing ring shows: frames 0-2 across the telegraph.
		web_arc_telegraph_left = maxf(0.0, web_arc_telegraph_left - delta)
		var windup := 1.0 - clampf(web_arc_telegraph_left / WEB_ARC_TELEGRAPH, 0.0, 1.0)
		_set_spider_animation("web", int(windup * 3.0))
		web_attack_timer = 0.0
		return
	if web_attack_timer <= 0.0:
		return
	web_attack_timer = maxf(0.0, web_attack_timer - delta)
	if web_attack_timer <= 0.0:
		_reset_skill_pose()
		_set_spider_animation("walk", 0)
		return
	var progress := 1.0 - web_attack_timer / 0.22
	# Throw follow-through: web forming then flying, with the old recoil on top.
	_set_spider_animation("web", 3 if progress < 0.6 else 4)
	var recoil := sin(progress * PI)
	$Sprite2D.scale = _base_spider_scale * Vector2(1.0 + recoil * 0.16, 1.0 - recoil * 0.14)
	$Sprite2D.rotation = _sprite_rest_rotation - direction * recoil * 0.14


func _create_attack_path_warning(warning_name: String) -> Node2D:
	var warning := Node2D.new()
	warning.name = warning_name
	warning.visible = false
	# World-space z: above ground tiles, platform art and the ground lip (z 2),
	# still below the player (z 10) and the boss move effects (z 5-8).
	warning.z_as_relative = false
	warning.z_index = 3
	var hitbox := Polygon2D.new()
	hitbox.name = "Hitbox"
	hitbox.color = Color(1.0, 0.06, 0.02, 0.32)
	warning.add_child(hitbox)
	get_parent().add_child(warning)
	return warning


func _create_ambush_warning() -> void:
	ambush_warning = _create_attack_path_warning("AmbushWarning")
	(ambush_warning.get_node("Hitbox") as Polygon2D).color = Color(1.0, 0.12, 0.08, 0.32)


func _ambush_surface_y(world_x: float) -> float:
	var ground_y := ambush_start_position.y + 360.0
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("route_surface_y"):
		ground_y = current_scene.route_surface_y(world_x)
	return ground_y


func _teleport_ambusher_above_player() -> void:
	if not is_instance_valid(_player):
		return
	var target_direction := signf(_player.global_position.x - global_position.x)
	if target_direction != 0.0:
		direction = target_direction
	$Sprite2D.flip_h = direction < 0.0
	_retarget_ambush_to_player(true)


## Point the whole ambush at Baby Dragon's current x: the body, the collision
## shape it carries, the damage check, the drop point and the warning lane all
## move together, and the ground is measured again so a drop onto raised
## terrain, a platform or a bridge still lands on that surface.
func _retarget_ambush_to_player(snap_to_hidden: bool) -> void:
	if is_instance_valid(_player):
		var target_x := _player.global_position.x
		ambush_drop_position = _clamp_to_active_arena(
			Vector2(target_x, _ambush_surface_y(target_x) - 48.0)
		)
		ambush_hidden_position = _clamp_to_active_arena(
			ambush_drop_position + Vector2.UP * AMBUSH_HIDDEN_HEIGHT
		)
	if snap_to_hidden:
		global_position = ambush_hidden_position
		reset_physics_interpolation()
		velocity = Vector2.ZERO
	else:
		global_position.x = ambush_drop_position.x
	if is_instance_valid(ambush_warning):
		ambush_warning.global_position = global_position
		_set_attack_warning_hitbox(
			ambush_warning,
			ambush_drop_position - global_position,
			AMBUSH_DAMAGE_RADIUS
		)


## The slice of the world the player can see right now, taken from the live
## camera so its zoom, limits and smoothing all count.
func _ambush_camera_rect() -> Rect2:
	var viewport := get_viewport()
	if not is_instance_valid(viewport):
		return Rect2()
	var view_size := get_viewport_rect().size
	var camera := viewport.get_camera_2d()
	if is_instance_valid(camera):
		var center := camera.get_screen_center_position()
		var world_size := view_size / camera.zoom.abs()
		var view_rect := Rect2(center - world_size * 0.5, world_size)
		return _intersect_active_arena(view_rect)
	var canvas_inverse := viewport.get_canvas_transform().affine_inverse()
	var top_left := canvas_inverse * Vector2.ZERO
	var bottom_right := canvas_inverse * view_size
	return _intersect_active_arena(Rect2(top_left, bottom_right - top_left).abs())


func _intersect_active_arena(view_rect: Rect2) -> Rect2:
	var arena := _active_arena_rect()
	if arena.size.x <= 0.0 or arena.size.y <= 0.0:
		return view_rect
	return view_rect.intersection(arena)


func _active_arena_rect() -> Rect2:
	var scene := _wave_scene()
	if not is_instance_valid(scene) or not scene.has_method("enemy_arena_bounds"):
		return Rect2()
	var bounds: Rect2 = scene.call(
		"enemy_arena_bounds",
		boss or is_summon,
		bool(get_meta("bridge_encounter_enemy", false))
	)
	return bounds


func _clamp_to_active_arena(at: Vector2) -> Vector2:
	var arena := _active_arena_rect()
	if arena.size.x <= 0.0 or arena.size.y <= 0.0:
		return at
	var inset := minf(48.0, arena.size.x * 0.2)
	return Vector2(
		clampf(at.x, arena.position.x + inset, arena.end.x - inset),
		clampf(at.y, arena.position.y + inset, arena.end.y - inset)
	)


func _constrain_to_active_arena() -> void:
	var arena := _active_arena_rect()
	if arena.size.x <= 0.0 or arena.size.y <= 0.0:
		return
	var before := global_position
	global_position = _clamp_to_active_arena(before)
	if not is_equal_approx(before.x, global_position.x):
		velocity.x = 0.0
	if not is_equal_approx(before.y, global_position.y):
		velocity.y = maxf(velocity.y, 0.0)


## Any part of the body reaching the view is what locks the drop, so the spider
## hangs on the line the player just saw rather than on a guessed height.
func _ambush_body_in_camera_view() -> bool:
	var half := Vector2(AMBUSH_BODY_RADIUS, AMBUSH_BODY_RADIUS)
	return _ambush_camera_rect().intersects(Rect2(global_position - half, half * 2.0))


## The last x this drop will ever use: the lane is fixed there, the spider
## hangs on it for the dodge window, then falls straight down it.
func _lock_ambush() -> void:
	ambush_locked = true
	ambush_drop_position = Vector2(
		global_position.x,
		_ambush_surface_y(global_position.x) - 48.0
	)
	ambush_hidden_position = ambush_drop_position + Vector2.UP * AMBUSH_HIDDEN_HEIGHT
	ambush_hang_timer = AMBUSH_HANG_TIME
	velocity = Vector2.ZERO
	if is_instance_valid(ambush_warning):
		ambush_warning.global_position = global_position
		_set_attack_warning_hitbox(
			ambush_warning,
			ambush_drop_position - global_position,
			AMBUSH_DAMAGE_RADIUS
		)


## A stagger cancels the ambush outright: the lane goes away and the spider
## comes back as a body the player can see, touch and hit.
func _cancel_ambush_for_stagger() -> void:
	if _role != SpiderRole.AMBUSHER:
		return
	ambush_locked = false
	ambush_hang_timer = 0.0
	ambush_flee_timer = 0.0
	ambush_state = AmbushState.NONE
	_set_ambush_visible(true)
	$CollisionShape2D.set_deferred("disabled", false)
	$ContactDamage.set_deferred("monitoring", true)
	_reset_skill_pose()
	if is_instance_valid(ambush_warning):
		ambush_warning.visible = false


func _set_attack_warning_hitbox(warning: Node2D, path: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	var path_direction := path.normalized()
	if path_direction == Vector2.ZERO:
		for point_index in range(24):
			var angle := TAU * float(point_index) / 24.0
			points.append(Vector2(cos(angle), sin(angle)) * radius)
	else:
		var normal := path_direction.orthogonal()
		for point_index in range(ATTACK_WARNING_HALF_CIRCLE_STEPS + 1):
			var angle := -PI * 0.5 + PI * float(point_index) / float(ATTACK_WARNING_HALF_CIRCLE_STEPS)
			points.append(
				path
				+ path_direction * cos(angle) * radius
				+ normal * sin(angle) * radius
			)
		for point_index in range(ATTACK_WARNING_HALF_CIRCLE_STEPS + 1):
			var angle := PI * 0.5 + PI * float(point_index) / float(ATTACK_WARNING_HALF_CIRCLE_STEPS)
			points.append(
				path_direction * cos(angle) * radius
				+ normal * sin(angle) * radius
			)
	(warning.get_node("Hitbox") as Polygon2D).polygon = points

func _start_ambush() -> void:
	if not is_instance_valid(_player):
		return
	ambush_state = AmbushState.TELEGRAPH
	ambush_timer = special_telegraph_time
	_reserve_squad_attack()
	ambush_hit_player = false
	ambush_locked = false
	ambush_hang_timer = 0.0
	ambush_start_position = global_position
	ambush_drop_position = Vector2(
		global_position.x,
		_ambush_surface_y(global_position.x) - 48.0
	)
	ambush_hidden_position = ambush_drop_position + Vector2.UP * AMBUSH_HIDDEN_HEIGHT
	if absf(_player.global_position.x - global_position.x) > 1.0:
		direction = signf(_player.global_position.x - global_position.x)
	$Sprite2D.flip_h = direction < 0.0
	_set_spider_animation("ambush", 0)
	velocity = Vector2.ZERO
	$ContactDamage.monitoring = false
	ambush_warning.global_position = ambush_hidden_position
	_set_attack_warning_hitbox(
		ambush_warning,
		Vector2.DOWN * AMBUSH_HIDDEN_HEIGHT,
		AMBUSH_DAMAGE_RADIUS
	)
	ambush_warning.visible = true
	_update_spider_name("Ambush!")


func _update_ambush(delta: float) -> void:
	ambush_timer -= delta
	match ambush_state:
		AmbushState.TELEGRAPH:
			velocity = Vector2.ZERO
			_set_spider_animation("ambush", 0)
			if ambush_timer <= 0.0:
				ambush_state = AmbushState.LEAP
				ambush_timer = AMBUSH_LEAP_TIME
				velocity = Vector2(0.0, AMBUSH_LEAP_VELOCITY)
				$CollisionShape2D.set_deferred("disabled", true)
				AudioManager.play_sfx("jump")
				_set_spider_animation("ambush", 1)
				_update_spider_name("Leaping!")
		AmbushState.LEAP:
			_set_spider_animation("ambush", 1 if ambush_timer > AMBUSH_LEAP_TIME * 0.5 else 2)
			if ambush_timer <= 0.0:
				ambush_state = AmbushState.HIDDEN_WAIT
				ambush_timer = AMBUSH_HIDDEN_WAIT
				_teleport_ambusher_above_player()
				_set_ambush_visible(false)
				_update_spider_name("Waiting above!")
		AmbushState.HIDDEN_WAIT:
			_retarget_ambush_to_player(true)
			if ambush_timer <= 0.0:
				ambush_state = AmbushState.DROP
				ambush_timer = 0.0
				velocity.y = AMBUSH_DROP_SPEED
				$CollisionShape2D.set_deferred("disabled", false)
				_set_ambush_visible(true)
				_reset_skill_pose()
				_set_spider_animation("ambush", 3)
				_update_spider_name("Dropping!")
		AmbushState.DROP:
			if not ambush_locked:
				_retarget_ambush_to_player(false)
				if _ambush_body_in_camera_view():
					_lock_ambush()
			if ambush_hang_timer > 0.0:
				ambush_hang_timer = maxf(0.0, ambush_hang_timer - delta)
				velocity = Vector2.ZERO
			else:
				velocity.x = 0.0
				velocity.y = AMBUSH_DROP_SPEED
			if (
				not ambush_hit_player
				and is_instance_valid(_player)
				and _player.global_position.distance_to(global_position) < AMBUSH_DAMAGE_RADIUS
			):
				ambush_hit_player = true
				_player.hurt(global_position, 1.0, _player_damage_kind())
				_spider_hop_back()
			if is_on_floor():
				ambush_state = AmbushState.RECOVER
				ambush_timer = tired_time
				ambush_hang_timer = 0.0
				velocity = Vector2.ZERO
				if is_instance_valid(ambush_warning):
					ambush_warning.visible = false
				_set_spider_animation("ambush", 4)
				_update_spider_name("Recovering")
		AmbushState.RECOVER:
			velocity = Vector2.ZERO
			_set_spider_animation("ambush", 4 if ambush_timer > tired_time * 0.45 else 5)
			if ambush_timer <= 0.0:
				_finish_ambush()


func _set_ambush_visible(make_visible: bool) -> void:
	# Flat mode: the blockout body carries the visibility. Art mode: the sprite
	# does, so an ambusher that hides above the screen is not left invisible.
	$Sprite2D.visible = make_visible and not blockout_test_mode
	if is_instance_valid(_blockout_body_visual):
		_blockout_body_visual.visible = make_visible
	if is_instance_valid(_blockout_contact_visual):
		_blockout_contact_visual.visible = make_visible
	$Name.visible = make_visible
	if is_instance_valid(_health_pips):
		_health_pips.visible = make_visible


func _remove_attack_warnings() -> void:
	if is_instance_valid(ambush_warning):
		ambush_warning.queue_free()
	if is_instance_valid(charger_warning):
		charger_warning.queue_free()
	if is_instance_valid(flyer_slam_warning):
		flyer_slam_warning.queue_free()
	if is_instance_valid(boss_club_warning):
		boss_club_warning.queue_free()
	if is_instance_valid(boss_sweep_warning):
		boss_sweep_warning.queue_free()
	if is_instance_valid(_sweep_tornado):
		_sweep_tornado.visible = false
	if is_instance_valid(boss_charge_warning):
		boss_charge_warning.queue_free()
	if is_instance_valid(boss_ring_warning):
		boss_ring_warning.queue_free()
	if is_instance_valid(web_arc_landing_marker):
		web_arc_landing_marker.queue_free()
	web_arc_landing_marker = null

func _finish_ambush() -> void:
	ambush_state = AmbushState.NONE
	ambush_cooldown = special_cooldown
	squad_attack_active = false
	ambush_flee_timer = AMBUSH_FLEE_TIME
	ambush_locked = false
	ambush_hang_timer = 0.0
	$ContactDamage.monitoring = false
	$CollisionShape2D.set_deferred("disabled", false)
	_set_ambush_visible(true)
	_reset_skill_pose()
	_set_spider_animation("walk", 0)
	ambush_warning.visible = false
	_update_spider_name("")
	var away_direction := -direction
	if is_instance_valid(_player):
		away_direction = signf(global_position.x - _player.global_position.x)
		if away_direction == 0.0:
			away_direction = -direction
	direction = away_direction
	velocity = Vector2(away_direction * 430.0, -560.0)
	$Sprite2D.flip_h = direction < 0.0

func _update_ambush_flee(_delta: float) -> void:
	velocity.x = direction * chase_speed * 1.45
	if is_on_floor():
		velocity.y = -420.0
	$Sprite2D.flip_h = direction < 0.0

func _start_charger(toward_player: float) -> void:
	direction = toward_player if toward_player != 0.0 else direction
	charger_state = ChargerState.TELEGRAPH
	charger_timer = special_telegraph_time
	_reserve_squad_attack()
	velocity.x = 0.0
	$Sprite2D.flip_h = direction < 0.0
	$Sprite2D.modulate = Color(1.0, 0.79, 0.61, 1.0)
	_set_spider_animation("charge", 0)
	var path_start := global_position
	var path_end := path_start + Vector2(direction * special_speed * special_duration, 0.0)
	path_end = _clamp_to_active_arena(path_end)
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("route_surface_y"):
		path_start.y = current_scene.route_surface_y(path_start.x) - 48.0
		path_end.y = current_scene.route_surface_y(path_end.x) - 48.0
	charger_warning.global_position = path_start
	_set_attack_warning_hitbox(
		charger_warning,
		path_end - path_start,
		CONTACT_DAMAGE_RADIUS
	)
	charger_warning.visible = true
	_update_spider_name("Charging...")


func _set_charger_contact_enabled(enabled: bool) -> void:
	var contact := get_node_or_null("ContactDamage") as Area2D
	if not is_instance_valid(contact):
		return
	contact.set_deferred("monitoring", enabled)
	var contact_shape := contact.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if is_instance_valid(contact_shape):
		contact_shape.set_deferred("disabled", not enabled)

func _update_charger(delta: float) -> void:
	charger_timer -= delta
	match charger_state:
		ChargerState.TELEGRAPH:
			velocity.x = 0.0
			var windup := 1.0 - charger_timer / special_telegraph_time
			_set_spider_animation("charge", 0 if windup < 0.5 else 1)
			if charger_timer <= 0.0:
				charger_state = ChargerState.CHARGE
				_set_charger_contact_enabled(false)
				charger_timer = special_duration
				charger_warning.visible = false
				_set_spider_animation("charge", 2)
				_update_spider_name("Charge!")
		ChargerState.CHARGE:
			velocity.x = direction * special_speed
			$Sprite2D.flip_h = direction < 0.0
			var sprint := 1.0 - charger_timer / special_duration
			_set_spider_animation("charge", 2 if sprint < 0.34 else (3 if sprint < 0.67 else 4))
			if charger_timer <= 0.0:
				charger_state = ChargerState.TIRED
				_set_charger_contact_enabled(true)
				charger_timer = tired_time
				velocity.x = 0.0
				_set_spider_animation("charge", 5)
				_update_spider_name("Tired!")
		ChargerState.TIRED:
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			_set_spider_animation("charge", 5)
			if charger_timer <= 0.0:
				charger_state = ChargerState.NONE
				_set_charger_contact_enabled(true)
				charger_cooldown = special_cooldown
				squad_attack_active = false
				velocity.x = 0.0
				$Sprite2D.modulate = Color.WHITE
				_reset_skill_pose()
				_set_spider_animation("walk", 0)
				_update_spider_name("")

func _start_large_spider_lunge(toward_player: float) -> void:
	lunge_direction = toward_player if toward_player != 0.0 else direction
	direction = lunge_direction
	large_attack_state = LargeAttackState.TELEGRAPH
	large_attack_timer = special_telegraph_time
	_reserve_squad_attack()
	velocity.x = 0.0
	$Sprite2D.flip_h = lunge_direction < 0.0
	$Sprite2D.modulate = Color(1.0, 0.625, 0.59, 1.0)
	_set_spider_animation("lunge", 0)
	_update_spider_name("Lunge!")

func _update_large_spider_lunge(delta: float) -> void:
	large_attack_timer -= delta
	match large_attack_state:
		LargeAttackState.TELEGRAPH:
			velocity.x = 0.0
			_set_spider_animation("lunge", 0 if large_attack_timer > special_telegraph_time * 0.42 else 1)
			if large_attack_timer <= 0.0:
				large_attack_state = LargeAttackState.LUNGE
				large_attack_timer = special_duration
				velocity.x = lunge_direction * special_speed
				velocity.y = special_jump_velocity
				_set_spider_animation("lunge", 2)
				_update_spider_name("Attack!")
		LargeAttackState.LUNGE:
			velocity.x = lunge_direction * special_speed
			_set_spider_animation("lunge", 2 if large_attack_timer > special_duration * 0.45 else 3)
			if large_attack_timer <= 0.0:
				large_attack_state = LargeAttackState.RECOVER
				large_attack_timer = tired_time
				_update_spider_name("Recovering")
		LargeAttackState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1250.0 * delta)
			_set_spider_animation("lunge", 4 if large_attack_timer > tired_time * 0.45 else 5)
			if large_attack_timer <= 0.0:
				large_attack_state = LargeAttackState.NONE
				large_attack_cooldown = special_cooldown
				squad_attack_active = false
				velocity.x = 0.0
				$Sprite2D.modulate = Color.WHITE
				_set_spider_animation("walk", 0)
				_update_spider_name("")

## Rests the walk frame's lowest opaque pixel on the ground line so every spider
## size stands on the visible grass instead of hovering. The body's collision
## circle (radius 48) rests on the surface, so its bottom is local y +48; the
## art is sunk SPIDER_GROUND_NUDGE px into the grass like the player and NPCs.
## The 384 px action sheets are offset relative to this rest, so they follow.
func _ground_spider_sprite() -> void:
	if _walk_frames.is_empty():
		return
	var walk_frame := _walk_frames[0] as AtlasTexture
	var frame_height := SPIDER_WALK_FRAME_SIZE.y
	var bottom_row := _atlas_frame_bottom_row(walk_frame, frame_height - 1.0)
	var bottom_offset := (bottom_row + 0.5 - frame_height * 0.5) * _base_spider_scale.y
	$Sprite2D.position.y = SPIDER_BODY_RADIUS + SPIDER_GROUND_NUDGE - bottom_offset


## Lowest opaque pixel row inside an AtlasTexture frame, cached per sheet region.
static func _atlas_frame_bottom_row(frame: AtlasTexture, fallback: float) -> float:
	if frame == null or frame.atlas == null:
		return fallback
	var region := frame.region
	var key := "%d:%d:%d:%d:%d" % [
		frame.atlas.get_instance_id(),
		roundi(region.position.x),
		roundi(region.position.y),
		roundi(region.size.x),
		roundi(region.size.y)
	]
	if _frame_bottom_row_cache.has(key):
		return float(_frame_bottom_row_cache[key])
	var image := frame.atlas.get_image()
	if image == null or image.is_empty():
		return fallback
	var origin := Vector2i(region.position)
	var width := mini(roundi(region.size.x), image.get_width() - origin.x)
	var height := mini(roundi(region.size.y), image.get_height() - origin.y)
	var bottom := fallback
	for y in range(height - 1, -1, -1):
		var found := false
		for x in range(width):
			if image.get_pixel(origin.x + x, origin.y + y).a > 0.05:
				bottom = float(y)
				found = true
				break
		if found:
			break
	_frame_bottom_row_cache[key] = bottom
	return bottom


func _build_spider_animation_frames() -> void:
	_walk_frames.clear()
	_lunge_frames.clear()
	_spider_animation_frames.clear()
	var walk_sheet := _load_spider_sheet(SPIDER_WALK_SHEET_PATH)
	if walk_sheet != null:
		var row := int(SPIDER_WALK_ROWS.get(spider_variant, clampi(spider_variant - 1, 0, 3)))
		for frame_index in range(WALK_FRAME_COUNT):
			var walk_region := Rect2(
				Vector2(frame_index * SPIDER_WALK_FRAME_SIZE.x, row * SPIDER_WALK_FRAME_SIZE.y),
				SPIDER_WALK_FRAME_SIZE
			)
			_walk_frames.append(_make_atlas_frame(walk_sheet, walk_region))
	if not _walk_frames.is_empty():
		_spider_animation_frames[&"walk"] = _walk_frames
	match _role:
		SpiderRole.CHARGER:
			_add_action_frames(&"charge", SPIDER_CHARGE_SHEET_PATH)
		SpiderRole.AMBUSHER:
			_add_action_frames(&"ambush", SPIDER_AMBUSH_SHEET_PATH)
		SpiderRole.ARMORED:
			_add_action_frames(&"web", SPIDER_WEB_SHOOT_SHEET_PATH)
		SpiderRole.LUNGER:
			_add_action_frames(&"lunge", SPIDER_LUNGE_ARC_SHEET_PATH)
			_lunge_frames.assign(_spider_animation_frames.get(&"lunge", []))


func _add_action_frames(animation_name: StringName, sheet_path: String) -> void:
	var sheet := _load_spider_sheet(sheet_path)
	if sheet == null:
		return
	var frames: Array[AtlasTexture] = []
	for frame_index in range(SPIDER_ACTION_FRAME_COUNT):
		var region := Rect2(
			Vector2(frame_index * SPIDER_ACTION_FRAME_SIZE.x, 0.0),
			SPIDER_ACTION_FRAME_SIZE
		)
		frames.append(_make_atlas_frame(sheet, region))
	_spider_animation_frames[animation_name] = frames


static func _load_spider_sheet(path: String) -> Texture2D:
	if _spider_sheet_cache.has(path):
		return _spider_sheet_cache[path] as Texture2D
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var image := Image.new()
	if image.load_png_from_buffer(file.get_buffer(file.get_length())) != OK:
		return null
	if image.is_empty():
		return null
	if path.begins_with("res://assets/sprites/enemies/spider_"):
		var original_width := image.get_width()
		var original_height := image.get_height()
		var pixel_block := 8 if path == SPIDER_WALK_SHEET_PATH else 6
		image.resize(
			maxi(int(original_width / pixel_block), 1),
			maxi(int(original_height / pixel_block), 1),
			Image.INTERPOLATE_NEAREST
		)
		image.resize(original_width, original_height, Image.INTERPOLATE_NEAREST)
	var texture := ImageTexture.create_from_image(image)
	_spider_sheet_cache[path] = texture
	return texture


func _make_atlas_frame(sheet: Texture2D, frame_region: Rect2) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	frame.region = frame_region
	frame.filter_clip = true
	return frame


func _set_spider_animation(animation_name: String, frame_index: int) -> void:
	var frames: Array = _spider_animation_frames.get(StringName(animation_name), [])
	if frames.is_empty():
		# This role has no sheet for that action: fall back to the walk cycle.
		animation_name = "walk"
		frames = _spider_animation_frames.get(&"walk", [])
	if frames.is_empty():
		return
	var clipped_index := clampi(frame_index, 0, frames.size() - 1)
	if _current_animation == animation_name and _current_animation_frame == clipped_index:
		return
	$Sprite2D.texture = frames[clipped_index]
	$Sprite2D.scale = _base_spider_scale
	var action_offset: Vector2 = SPIDER_ACTION_OFFSETS.get(StringName(animation_name), Vector2.ZERO)
	$Sprite2D.position = _sprite_rest_position + action_offset * _base_spider_scale.x
	$Sprite2D.offset = Vector2.ZERO
	$Sprite2D.rotation = _sprite_rest_rotation
	_sprite_offset_facing_left = $Sprite2D.flip_h
	_current_animation = animation_name
	_current_animation_frame = clipped_index


func _reset_skill_pose() -> void:
	$Sprite2D.scale = _base_spider_scale
	$Sprite2D.position = _sprite_rest_position
	$Sprite2D.rotation = _sprite_rest_rotation


func _spider_name() -> String:
	var base_name := "Charger"
	match _role:
		SpiderRole.AMBUSHER:
			base_name = "Ambusher"
		SpiderRole.ARMORED:
			base_name = "Armored Spider"
		SpiderRole.LUNGER:
			base_name = "Lunge Spider"
		SpiderRole.FLYER:
			base_name = "Flying Sentry"
		SpiderRole.SLAM_FLYER:
			base_name = "Slam Sentry"
	return "TEST " + base_name if debug_test_spawn else base_name

func _configure_spider_role() -> void:
	if enemy_archetype == null:
		enemy_archetype = (
			ENEMY_ARCHETYPES[clampi(spider_variant, 1, 6) - 1]
			as EnemyArchetype
		)
	if hp <= 0:
		hp = enemy_archetype.default_hp
	speed = enemy_archetype.speed
	chase_speed = enemy_archetype.chase_speed
	aggro_range = enemy_archetype.aggro_range
	patrol_range = enemy_archetype.patrol_range
	special_cooldown = enemy_archetype.special_cooldown
	special_duration = enemy_archetype.special_duration
	special_telegraph_time = enemy_archetype.special_telegraph_time
	tired_time = enemy_archetype.tired_time
	special_speed = enemy_archetype.special_speed
	special_jump_velocity = enemy_archetype.special_jump_velocity
	armor_points = enemy_archetype.armor_points
	armor_break_time = enemy_archetype.armor_break_time
	stagger_hits_required = enemy_archetype.stagger_hits_required
	stagger_time = enemy_archetype.stagger_time
	squad_priority = enemy_archetype.squad_priority
	match enemy_archetype.role:
		"ambusher":
			_role = SpiderRole.AMBUSHER
			_jump_multiplier = 1.55
		"armored":
			_role = SpiderRole.ARMORED
		"lunger":
			_role = SpiderRole.LUNGER
		"flyer":
			_role = SpiderRole.FLYER
		"flyer_slam":
			_role = SpiderRole.SLAM_FLYER
		_:
			_role = SpiderRole.CHARGER


func _update_armor_cooldowns(delta: float) -> void:
	var was_broken := armor_broken_time > 0.0
	armor_broken_time = maxf(0.0, armor_broken_time - delta)
	if was_broken and armor_broken_time <= 0.0:
		armor_reactivation_timer = ARMOR_REACTIVATION_COOLDOWN
	elif armor_broken_time <= 0.0:
		armor_reactivation_timer = maxf(0.0, armor_reactivation_timer - delta)


func has_active_armor() -> bool:
	return (
		armor_points > 0
		and armor_broken_time <= 0.0
		and armor_reactivation_timer <= 0.0
	)


func _setup_blockout_visuals() -> void:
	$Sprite2D.visible = false
	var body_origin := Vector2.ZERO
	var body_size := Vector2.ZERO
	if boss:
		# The boss silhouette covers the whole artwork pose, which is much
		# larger than her 96-unit body collision circle.
		body_size = BOSS_ANIMATION_FRAME_SIZE * $Sprite2D.scale.abs()
		body_origin = $Sprite2D.position - body_size * 0.5
	else:
		var body_collision := $CollisionShape2D as CollisionShape2D
		var body_bounds := body_collision.shape.get_rect()
		body_origin = body_collision.position + body_bounds.position * body_collision.scale
		body_size = body_bounds.size * body_collision.scale.abs()
	_blockout_body_size = body_size
	_blockout_body_origin = body_origin
	_blockout_body_visual = Polygon2D.new()
	_blockout_body_visual.name = "BlockoutEnemyBody"
	_blockout_body_visual.position = body_origin
	_blockout_body_visual.polygon = FLAT.rect_points(body_size)
	_blockout_body_visual.color = _blockout_color()
	if boss:
		_blockout_body_visual.z_index = 1
	else:
		_blockout_body_visual.z_index = -1
	var facing_mark := Polygon2D.new()
	facing_mark.name = "BlockoutFacing"
	facing_mark.color = FLAT.PLAYER_DETAIL
	_blockout_body_visual.add_child(facing_mark)
	add_child(_blockout_body_visual)
	var contact_collision := $ContactDamage/CollisionShape2D as CollisionShape2D
	var contact_bounds := contact_collision.shape.get_rect()
	var contact_min := contact_bounds.position * contact_collision.scale
	var contact_size := contact_bounds.size * contact_collision.scale.abs()
	_blockout_contact_origin = contact_collision.position + contact_min
	_blockout_contact_visual = Polygon2D.new()
	_blockout_contact_visual.name = "BlockoutContactHitbox"
	_blockout_contact_visual.position = contact_collision.position + contact_min
	_blockout_contact_visual.polygon = PackedVector2Array([
		Vector2.ZERO,
		Vector2(contact_size.x, 0.0),
		contact_size,
		Vector2(0.0, contact_size.y)
	])
	_blockout_contact_visual.color = Color(1.0, 0.1, 0.08, FLAT.CONTACT_ALPHA)
	_blockout_contact_visual.z_index = -2
	add_child(_blockout_contact_visual)
	_sync_blockout_visuals()


func _blockout_color() -> Color:
	if boss:
		return FLAT.BOSS
	match _role:
		SpiderRole.AMBUSHER:
			return FLAT.ENEMY_AMBUSHER
		SpiderRole.ARMORED:
			return FLAT.ENEMY_ARMORED
		SpiderRole.FLYER:
			return FLAT.ENEMY_FLYER
		SpiderRole.SLAM_FLYER:
			return Color(0.73, 0.56, 0.95, 1.0)
		_:
			return FLAT.ENEMY


## Mirrors the sprite's tint and facing onto the flat body so windups, hurt
## flashes, boss phase telegraphs and attack poses stay readable.
func _sync_blockout_visuals() -> void:
	if not is_instance_valid(_blockout_body_visual):
		return
	_blockout_body_visual.modulate = $Sprite2D.modulate
	var facing_mark := _blockout_body_visual.get_node_or_null("BlockoutFacing") as Polygon2D
	if not is_instance_valid(facing_mark):
		return
	var bar_size := Vector2(10.0, _blockout_body_size.y * 0.45)
	var inset := 8.0
	var bar_x := inset if $Sprite2D.flip_h else (_blockout_body_size.x - bar_size.x - inset)
	facing_mark.polygon = FLAT.rect_points(
		bar_size,
		Vector2(bar_x, (_blockout_body_size.y - bar_size.y) * 0.5)
	)


func _build_health_pips() -> void:
	_health_pips = Node2D.new()
	_health_pips.name = "HealthPips"
	_health_pips.position = Vector2(0.0, -96.0)
	_health_pips.z_index = 3
	add_child(_health_pips)
	_update_health_pips()

func _update_health_pips() -> void:
	if not is_instance_valid(_health_pips):
		return
	for child in _health_pips.get_children():
		child.free()
	var pip_width := 10.0
	var pip_gap := 3.0
	var total_width := float(hp) * pip_width + float(hp - 1) * pip_gap
	_health_pips.position.x = -total_width * 0.5
	for index in range(hp):
		var pip := ColorRect.new()
		pip.position = Vector2(float(index) * (pip_width + pip_gap), 0.0)
		pip.size = Vector2(pip_width, 6.0)
		pip.color = Color(0.94, 0.48, 0.24, 1.0)
		_health_pips.add_child(pip)

func _update_spider_name(action: String) -> void:
	if boss:
		return
	$Name.text = _spider_name() if action.is_empty() else _spider_name() + " - " + action

func _process(delta: float) -> void:
	if GameState.paused:
		return
	if hit_flash_time > 0.0:
		hit_flash_time = maxf(0.0, hit_flash_time - delta)
		if hit_flash_time == 0.0:
			$Sprite2D.modulate = Color.WHITE
	_sync_blockout_visuals()
	if boss:
		# Waves first so a due wave takes its turn ahead of a fresh attack.
		_check_boss_waves()
		_update_boss_attack(delta)
		_update_punish_fire(delta)
		_update_boss_visual(delta)

## Dragon Lady reuses the spider warning system: translucent polygons built by
## _set_attack_warning_hitbox from the same constants as her hit tests.
func _create_boss_attack_warnings() -> void:
	boss_club_warning = _create_attack_path_warning("BossClubWarning")
	boss_charge_warning = _create_attack_path_warning("BossChargeWarning")
	boss_ring_warning = _create_attack_path_warning("BossRingWarning")
	boss_sweep_warning = _create_attack_path_warning("BossSweepWarning")
	var tornado_texture := _load_spider_sheet(FX_TORNADO_ATLAS)
	if tornado_texture != null:
		_sweep_tornado = Sprite2D.new()
		_sweep_tornado.name = "SweepTornado"
		_sweep_tornado.texture = tornado_texture
		_sweep_tornado.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sweep_tornado.region_enabled = true
		_sweep_tornado.region_rect = Rect2(Vector2.ZERO, FX_TORNADO_FRAME)
		_sweep_tornado.scale = Vector2.ONE * FX_TORNADO_SCALE
		_sweep_tornado.offset = FX_TORNADO_OFFSET
		# World-space z above the ground and platform art even though warnings sit on Actors (-10).
		_sweep_tornado.z_as_relative = false
		_sweep_tornado.z_index = 6
		_sweep_tornado.visible = false
		add_child(_sweep_tornado)
	var edge := Polygon2D.new()
	edge.name = "HitboxEdge"
	edge.color = Color(1.0, 0.10, 0.06, 0.88)
	edge.polygon = FLAT.rect_points(
		Vector2(BOSS_SWEEP_HIT_HALF_WIDTH * 2.0, BOSS_SWEEP_HIT_HALF_HEIGHT * 2.0),
		Vector2(-BOSS_SWEEP_HIT_HALF_WIDTH, -BOSS_SWEEP_HIT_HALF_HEIGHT)
	)
	boss_sweep_warning.add_child(edge)


func _hide_boss_warnings() -> void:
	for warning in [
		boss_club_warning, boss_sweep_warning, boss_charge_warning, boss_ring_warning
	]:
		if is_instance_valid(warning):
			warning.visible = false
	if is_instance_valid(_sweep_tornado):
		_sweep_tornado.visible = false
	boss_ring_active = false


func _arena_half_width() -> float:
	# The owning gameplay scene, not current_scene: in tests the boss is parented
	# to a freshly added level rather than the running scene.
	var current_scene := _wave_scene()
	if is_instance_valid(current_scene):
		var scene_half_width: Variant = current_scene.get("boss_arena_half_width")
		if scene_half_width != null:
			return float(scene_half_width)
	return BOSS_ARENA_HALF_WIDTH_DEFAULT


func _show_boss_club_warning() -> void:
	if not is_instance_valid(boss_club_warning):
		return
	boss_club_warning.global_position = global_position
	_set_attack_warning_hitbox(boss_club_warning, Vector2.ZERO, BOSS_CLUB_RADIUS)
	boss_club_warning.visible = true

## Baby Dragon's own capsule read from its collision shape: half of x is the
## body width, y is the full height. The ring gap is sized from these numbers,
## so it always fits without Wind Boots or Wing Boost.
func _player_body_size() -> Vector2:
	if is_instance_valid(_player):
		var shape_node := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if is_instance_valid(shape_node) and shape_node.shape is CapsuleShape2D:
			var capsule := shape_node.shape as CapsuleShape2D
			var body_scale := shape_node.global_scale.abs()
			return Vector2(
				capsule.radius * 2.0 * body_scale.x,
				capsule.height * body_scale.y
			)
	return Vector2(72.0, 124.0)


func _boss_ring_center() -> Vector2:
	return boss_ring_center


## Half of the opening, in radians, measured up from the ground on Baby
## Dragon's side. It is sized from her capsule, so it always fits with no
## upgrades, and the rest of the hoop stands above any normal jump.
func _boss_ring_gap_half_angle() -> float:
	var body := _player_body_size()
	var vertical := asin(
		clampf((body.y + BOSS_RING_GAP_MARGIN) / BOSS_RING_RADIUS, 0.0, 0.9)
	)
	var across := body.x * 0.5 + BOSS_RING_THICKNESS * 0.5 + BOSS_RING_GAP_MARGIN
	var horizontal := acos(clampf(1.0 - across / BOSS_RING_RADIUS, -1.0, 1.0))
	return maxf(vertical, horizontal)


## One polygon for the whole burning band: the outer arc out, then the inner
## arc back. The warning and the live fire use this exact shape.
func _boss_ring_polygon() -> PackedVector2Array:
	return _ring_band_polygon(BOSS_RING_RADIUS, boss_ring_gap_direction)


## The band shape itself, for any radius and any gap side. The real ring and the
## punishment fire both draw from this one function, so an event warning is
## never tuned apart from the hit test that burns.
func _ring_band_polygon(radius: float, gap_direction: float) -> PackedVector2Array:
	var gap := _boss_ring_gap_half_angle()
	var start := gap if gap_direction > 0.0 else 0.0
	var end := PI if gap_direction > 0.0 else PI - gap
	var outer := radius + BOSS_RING_THICKNESS * 0.5
	var inner := radius - BOSS_RING_THICKNESS * 0.5
	var points := PackedVector2Array()
	for index in range(BOSS_RING_ARC_STEPS + 1):
		var step := float(index) / float(BOSS_RING_ARC_STEPS)
		var angle := lerpf(start, end, step)
		points.append(Vector2(cos(angle), -sin(angle)) * outer)
	for index in range(BOSS_RING_ARC_STEPS + 1):
		var back_step := float(index) / float(BOSS_RING_ARC_STEPS)
		var back_angle := lerpf(end, start, back_step)
		points.append(Vector2(cos(back_angle), -sin(back_angle)) * inner)
	return points


## Telegraph: the hoop appears with its gap on Baby Dragon's side.
func _start_boss_ring() -> void:
	# She plants herself where she stopped, so the hoop is always centred on her.
	boss_ring_center = Vector2(global_position.x, boss_arena_ground_y)
	boss_ring_gap_direction = 1.0
	if is_instance_valid(_player):
		var side := signf(_player.global_position.x - global_position.x)
		if side != 0.0:
			boss_ring_gap_direction = side
	boss_ring_entered = false
	boss_ring_active = false
	boss_ring_player_outside = not _boss_ring_player_inside()
	if not is_instance_valid(boss_ring_warning):
		return
	boss_ring_warning.global_position = _boss_ring_center()
	boss_ring_warning.scale = Vector2.ONE
	var hitbox := boss_ring_warning.get_node("Hitbox") as Polygon2D
	hitbox.polygon = _boss_ring_polygon()
	hitbox.color = Color(1.0, 0.06, 0.02, 0.32)
	boss_ring_warning.visible = true


## The same band turns bright when it starts to burn.
func _set_boss_ring_live() -> void:
	if not is_instance_valid(boss_ring_warning):
		return
	var hitbox := boss_ring_warning.get_node("Hitbox") as Polygon2D
	hitbox.polygon = _boss_ring_polygon()
	hitbox.color = Color(1.0, 0.42, 0.06, 0.62)
	boss_ring_warning.visible = true


## The point on Baby Dragon's body nearest the middle of a hoop.
func _ring_player_closest_point(center: Vector2) -> Vector2:
	var body := _player_body_size()
	var feet := _player.global_position.y - 2.0
	return Vector2(
		_player.global_position.x,
		clampf(center.y, feet - body.y, feet)
	)


func _boss_ring_player_closest_point() -> Vector2:
	return _ring_player_closest_point(_boss_ring_center())


## Fully inside the hoop means every part of the capsule is past the fire.
func _boss_ring_player_inside() -> bool:
	if not is_instance_valid(_player):
		return false
	var body := _player_body_size()
	var center := _boss_ring_center()
	var feet := Vector2(_player.global_position.x, _player.global_position.y - 2.0)
	var head := feet - Vector2(0.0, body.y)
	var limit := BOSS_RING_RADIUS - BOSS_RING_THICKNESS * 0.5 - body.x * 0.5
	return maxf(feet.distance_to(center), head.distance_to(center)) <= limit


## Touching the band burns, except through the gap the hoop leaves open. The
## real ring and the punishment fire share this one hit test.
func _ring_band_touches_player(
	center: Vector2, gap_direction: float, radius: float, ring_rotation: float = 0.0
) -> bool:
	if not is_instance_valid(_player):
		return false
	var body := _player_body_size()
	var offset := _ring_player_closest_point(center) - center
	var reach := BOSS_RING_THICKNESS * 0.5 + body.x * 0.5
	if absf(offset.length() - radius) > reach:
		return false
	var gap_center := (0.0 if gap_direction > 0.0 else PI) + ring_rotation
	var ring_angle := atan2(-offset.y, offset.x)
	if absf(angle_difference(gap_center, ring_angle)) <= _boss_ring_gap_half_angle():
		return false
	return true


func _boss_ring_touches_player() -> bool:
	return _ring_band_touches_player(
		_boss_ring_center(), boss_ring_gap_direction, BOSS_RING_RADIUS
	)


func _update_boss_ring() -> void:
	if not boss_ring_active:
		return
	var inside := _boss_ring_player_inside()
	if not inside:
		boss_ring_player_outside = true
	elif boss_ring_player_outside:
		_boss_ring_break_through()
		return
	if _boss_ring_touches_player():
		_player.hurt(global_position, 1.0, _player_damage_kind())
		_spider_hop_back()


## Breaking through snuffs the fire and leaves her staggered and open.
func _boss_ring_break_through() -> void:
	boss_ring_entered = true
	boss_ring_active = false
	_hide_boss_warnings()
	AudioManager.play_sfx("boss_hit")
	_begin_boss_recover()


## Cleared on defeat, on player death and on retry.
func stop_boss_ring() -> void:
	boss_ring_active = false
	boss_ring_entered = false
	if is_instance_valid(boss_ring_warning):
		boss_ring_warning.visible = false
	if punish_fire_active:
		_end_punish_fire()
	reset_boss_waves()


## A hit that lands while she is guarding. Exactly one roll per action: the
## debounce swallows the rest of a volley, so a three-shot burst or a piercing
## laser can never roll twice. Nothing here runs before the fight starts, during
## the cutscene, or after she is defeated.
func _punish_hit() -> void:
	if _dead or not boss or not boss_fight_active:
		return
	if punish_roll_debounce > 0.0:
		return
	punish_roll_debounce = PUNISH_ROLL_DEBOUNCE
	punish_rolls += 1
	if not punish_hint_shown:
		punish_hint_shown = true
		_show_punish_hint()
	if punish_rng.randf() < boss_heal_chance:
		punish_heal_rolls += 1
		_punish_heal()
	else:
		punish_fire_rolls += 1
		_begin_punish_fire()


## Tests seed the roll here so an outcome can be forced without a debug hook.
func set_punish_seed(value: int) -> void:
	punish_rng.seed = value


func _show_punish_hint() -> void:
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("show_hint"):
		current_scene.show_hint(PUNISH_HINT)


## Heal tops her up to the maximum for this difficulty and deliberately never
## recomputes boss_phase, so healing back over a threshold cannot replay a
## one-time event. The bar follows through health_changed.
func _punish_heal() -> void:
	if punish_heals_in_phase >= PUNISH_HEAL_CAP_PER_PHASE:
		# This phase has already healed her as much as it can.
		$Name.text = "Dragon Lady: Guarding!"
		return
	var healed := mini(PUNISH_HEAL_AMOUNT, boss_max_hp - hp)
	if healed <= 0:
		$Name.text = "Dragon Lady: Guarding!"
		return
	punish_heals_in_phase += 1
	hp += healed
	_update_health_pips()
	health_changed.emit(hp)
	AudioManager.play_sfx("coin")
	$Sprite2D.modulate = (
		Color(0.7, 1.0, 0.7) if GameSettings.reduced_flash else Color(0.55, 1.0, 0.6)
	)
	hit_flash_time = PUNISH_HEAL_FLASH_TIME
	$Name.text = "Dragon Lady: Heal!"
	_spawn_heal_plus_particles()
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("combat_feedback"):
		current_scene.combat_feedback(
			global_position, 0.20, Color(0.35, 1.0, 0.45, 1.0), 14
		)


## Fire is its own overlay. It never touches attack_state, never restarts or
## shortens the tired window, and never interrupts a strike already in flight.
## One event at a time, with a cooldown between them: a roll that lands while
## fire is running or cooling does nothing at all, and is never re-rolled.
## The fire goes through the move queue: if she is idle with nothing ahead of
## it, it starts at once; otherwise it waits its turn behind whatever she is
## doing (an attack, a wave, another fire).
func _begin_punish_fire() -> void:
	if punish_fire_active or punish_fire_cooldown > 0.0:
		$Name.text = "Dragon Lady: Guarding!"
		return
	if _boss_event_active() or attack_state != BOSS_STEP_IDLE:
		if not _boss_queue_has(BOSS_MOVE_FIRE):
			_enqueue_boss_move(BOSS_MOVE_FIRE)
			punish_fire_queued = true
			$Name.text = "Dragon Lady: Guarding!"
		return
	if _boss_queue_has(BOSS_MOVE_FIRE):
		return
	_enqueue_boss_move(BOSS_MOVE_FIRE)
	_pump_boss_queue()


## A burst of green plus sparkles (see heal_plus_atlas.png) that lifts off her
## when the guard heals her.
func _spawn_heal_plus_particles() -> void:
	var texture := _load_spider_sheet(FX_HEAL_ATLAS)
	if texture == null:
		return
	var burst := Node2D.new()
	burst.name = "HealPlusBurst"
	burst.z_as_relative = false
	burst.z_index = 8
	add_child(burst)
	for index in range(7):
		var plus := Sprite2D.new()
		plus.texture = texture
		plus.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		plus.region_enabled = true
		plus.region_rect = Rect2(Vector2.ZERO, FX_HEAL_FRAME)
		plus.scale = Vector2(2.0, 2.0)
		var offset_x := float((index * 37) % 81 - 40)
		var offset_y := -70.0 - float((index * 23) % 60)
		plus.position = Vector2(offset_x, offset_y)
		burst.add_child(plus)
		var tween := plus.create_tween()
		tween.set_parallel(true)
		tween.tween_property(
			plus, "position:y", plus.position.y - 70.0 - float(index % 3) * 14.0, 0.85
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(
			plus, "position:x", plus.position.x + float((index % 2) * 2 - 1) * 14.0, 0.85
		)
		for frame in range(FX_HEAL_FRAMES):
			tween.tween_callback(
				func() -> void:
					plus.region_rect = Rect2(
						Vector2(float(frame) * FX_HEAL_FRAME.x, 0.0), FX_HEAL_FRAME
					)
			).set_delay(float(frame) * 0.13 + float(index) * 0.02)
		tween.tween_property(plus, "modulate:a", 0.0, 0.3).set_delay(0.6)
	var cleanup := burst.create_tween()
	cleanup.tween_interval(1.1)
	cleanup.tween_callback(burst.queue_free)


func _start_punish_fire() -> void:
	punish_fire_queued = false
	punish_fire_active = true
	punish_fire_burning = false
	punish_fire_clock = PUNISH_FIRE_TELEGRAPH
	punish_fire_center = Vector2(global_position.x, boss_arena_ground_y)
	punish_fire_gap_direction = 1.0
	punish_fire_spin = 0.0
	punish_fire_rings_left = boss_fire_rings
	if is_instance_valid(_player):
		var side := signf(_player.global_position.x - global_position.x)
		if side != 0.0:
			punish_fire_gap_direction = side
	if is_instance_valid(punish_fire_warning):
		punish_fire_warning.queue_free()
	punish_fire_warning = _create_attack_path_warning("BossPunishFireWarning")
	punish_fire_warning.global_position = punish_fire_center
	_paint_punish_fire(Color(1.0, 0.06, 0.02, 0.32))
	_build_punish_fire_flames()
	_punish_fire_fx_clock = 0.0
	AudioManager.play_sfx("boss_windup")
	$Name.text = "Dragon Lady: Fire!"


## Ring of animated pixel flames laid over the fire circle, skipping the gap
## the ring leaves open. Built once per punish fire from the fire atlas.
func _build_punish_fire_flames() -> void:
	_punish_fire_flame_sprites.clear()
	_punish_fire_flames = null
	if not is_instance_valid(punish_fire_warning):
		return
	var texture := _load_spider_sheet(FX_FIRE_ATLAS)
	var hitbox := punish_fire_warning.get_node_or_null("Hitbox") as Polygon2D
	if texture == null or hitbox == null:
		return
	if is_instance_valid(_punish_fire_flames):
		_punish_fire_flames.queue_free()
	var flames := Node2D.new()
	flames.name = "PunishFireFlames"
	flames.z_as_relative = false
	flames.z_index = 5
	add_child(flames)
	flames.global_position = punish_fire_center
	_punish_fire_flames = flames
	for index in range(28):
		var angle := TAU * float(index) / 28.0
		var point := Vector2(cos(angle), sin(angle)) * PUNISH_FIRE_RADIUS
		if not Geometry2D.is_point_in_polygon(point, hitbox.polygon):
			continue
		var flame := Sprite2D.new()
		flame.texture = texture
		flame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		flame.region_enabled = true
		flame.region_rect = Rect2(Vector2.ZERO, FX_FIRE_FRAME)
		# Bottom-centre anchored: the flame stands on the ring and burns upward.
		flame.centered = false
		flame.offset = FX_FIRE_ANCHOR_OFFSET
		flame.position = point
		flame.set_meta("base_position", point)
		flame.scale = Vector2.ONE * FX_FIRE_SCALE
		flame.visible = false
		flames.add_child(flame)
		_punish_fire_flame_sprites.append(flame)


func _update_punish_fire_flames(delta: float) -> void:
	if _punish_fire_flame_sprites.is_empty():
		return
	_punish_fire_fx_clock += delta
	var frame := int(_punish_fire_fx_clock / FX_FIRE_FRAME_TIME) % FX_FIRE_FRAMES
	for index in range(_punish_fire_flame_sprites.size()):
		var flame := _punish_fire_flame_sprites[index]
		if not is_instance_valid(flame):
			continue
		flame.region_rect = Rect2(
			Vector2(float((frame + index) % FX_FIRE_FRAMES) * FX_FIRE_FRAME.x, 0.0),
			FX_FIRE_FRAME
		)
		flame.visible = punish_fire_active and punish_fire_burning
		var base: Vector2 = flame.get_meta("base_position", Vector2.ZERO)
		flame.position = base + Vector2(
			0.0, -2.0 - 2.0 * sin(_punish_fire_fx_clock * 10.0 + float(index))
		)
		flame.scale = Vector2.ONE * (FX_FIRE_SCALE * (1.0 + 0.04 * sin(
			_punish_fire_fx_clock * 12.0 + float(index) * 1.7
		)))


func _paint_punish_fire(tint: Color) -> void:
	if not is_instance_valid(punish_fire_warning):
		return
	var hitbox := punish_fire_warning.get_node_or_null("Hitbox") as Polygon2D
	if not is_instance_valid(hitbox):
		return
	hitbox.polygon = _ring_band_polygon(PUNISH_FIRE_RADIUS, punish_fire_gap_direction)
	hitbox.color = tint
	punish_fire_warning.visible = true


func _update_punish_fire(delta: float) -> void:
	punish_roll_debounce = maxf(0.0, punish_roll_debounce - delta * boss_speed_scale)
	punish_fire_cooldown = maxf(0.0, punish_fire_cooldown - delta * boss_speed_scale)
	_update_punish_fire_flames(delta)
	if not punish_fire_active:
		return
	if _dead or not boss_fight_active:
		_end_punish_fire()
		return
	punish_fire_clock -= delta * boss_speed_scale
	if punish_fire_clock <= 0.0:
		if not punish_fire_burning:
			punish_fire_burning = true
			punish_fire_clock = PUNISH_FIRE_DURATION
			_paint_punish_fire(Color(1.0, 0.42, 0.06, 0.62))
			AudioManager.play_sfx("boss_swing")
		elif punish_fire_rings_left > 1:
			# Boss 2 throws a second hoop before the event ends.
			punish_fire_rings_left -= 1
			punish_fire_burning = false
			punish_fire_clock = PUNISH_FIRE_TELEGRAPH
			punish_fire_spin += PUNISH_FIRE_SPIN_STEP
			_paint_punish_fire(Color(1.0, 0.06, 0.02, 0.32))
			AudioManager.play_sfx("boss_windup")
		else:
			_end_punish_fire()
			return
	if punish_fire_burning and boss_fire_rings > 1:
		punish_fire_spin += PUNISH_FIRE_SPIN_SPEED * delta * boss_speed_scale
	if is_instance_valid(punish_fire_warning):
		punish_fire_warning.rotation = punish_fire_spin
	_burn_punish_fire()
	_burn_punish_projectiles()


## While the band burns it hurts like every other attack of hers: one heart,
## through the usual invulnerability frames and knockback.
func _burn_punish_fire() -> void:
	if not punish_fire_burning or not is_instance_valid(_player):
		return
	if _ring_band_touches_player(
		punish_fire_center, punish_fire_gap_direction, PUNISH_FIRE_RADIUS, punish_fire_spin
	):
		_player.hurt(punish_fire_center, 1.0, _player_damage_kind())


## The live hoop burns away any milk shot crossing it.
func _burn_punish_projectiles() -> void:
	if not punish_fire_burning:
		return
	for shot in get_tree().get_nodes_in_group("player_projectiles"):
		if not is_instance_valid(shot):
			continue
		var offset: Vector2 = shot.global_position - punish_fire_center
		if absf(offset.length() - PUNISH_FIRE_RADIUS) <= BOSS_RING_THICKNESS * 0.5:
			shot.queue_free()


func _end_punish_fire() -> void:
	punish_fire_active = false
	punish_fire_burning = false
	punish_fire_clock = 0.0
	punish_fire_cooldown = PUNISH_FIRE_COOLDOWN
	if is_instance_valid(punish_fire_warning):
		punish_fire_warning.queue_free()
	punish_fire_warning = null
	if is_instance_valid(_punish_fire_flames):
		_punish_fire_flames.queue_free()
	_punish_fire_flames = null
	_punish_fire_flame_sprites.clear()
	if boss:
		$Name.text = "Dragon Lady"


func _get_player_layer() -> int:
	if not is_instance_valid(_player):
		return 0
	if _player.global_position.y > boss_arena_ground_y - 130.0:
		return 0
	if _player.global_position.y > boss_arena_ground_y - 280.0:
		return 1
	return 2

func _start_boss_sweep() -> void:
	var layer := _get_player_layer()
	boss_sweep_y = boss_arena_ground_y - 20.0
	if layer == 1:
		boss_sweep_y = boss_arena_ground_y - 170.0
	elif layer == 2:
		boss_sweep_y = boss_arena_ground_y - 320.0
	boss_arena_half_width = _arena_half_width()
	boss_sweep_direction = 1.0
	if is_instance_valid(_player) and _player.global_position.x < boss_home_x:
		boss_sweep_direction = -1.0
	var sweep_half_width := maxf(
		boss_arena_half_width - BOSS_SWEEP_HIT_HALF_WIDTH,
		0.0
	)
	_sweep_fx_clock = 0.0
	if is_instance_valid(_sweep_tornado):
		_sweep_tornado.visible = true
		_sweep_tornado.region_rect = Rect2(Vector2.ZERO, FX_TORNADO_FRAME)
		_sweep_tornado.global_position = Vector2(boss_sweep_x, boss_sweep_y)
	boss_sweep_x = boss_home_x - sweep_half_width * boss_sweep_direction
	direction = boss_sweep_direction
	$Sprite2D.flip_h = direction < 0.0
	boss_sweep_hit = false
	# The lane warning is exactly the volume swept by the moving hit box.
	var hitbox := boss_sweep_warning.get_node("Hitbox") as Polygon2D
	hitbox.polygon = PackedVector2Array([
		Vector2(-sweep_half_width, -BOSS_SWEEP_HIT_HALF_HEIGHT),
		Vector2(sweep_half_width, -BOSS_SWEEP_HIT_HALF_HEIGHT),
		Vector2(sweep_half_width, BOSS_SWEEP_HIT_HALF_HEIGHT),
		Vector2(-sweep_half_width, BOSS_SWEEP_HIT_HALF_HEIGHT)
	])
	boss_sweep_warning.global_position = Vector2(boss_home_x, boss_sweep_y)
	boss_sweep_warning.scale = Vector2.ONE
	boss_sweep_warning.visible = true
	_update_boss_sweep_marker()


func _boss_sweep_speed() -> float:
	return (BOSS_SWEEP_SPEED if boss_phase < 3 else BOSS_SWEEP_SPEED_PHASE3) * boss_speed_scale


func _boss_sweep_duration() -> float:
	var base_speed := BOSS_SWEEP_SPEED if boss_phase < 3 else BOSS_SWEEP_SPEED_PHASE3
	return maxf(
		maxf(boss_arena_half_width - BOSS_SWEEP_HIT_HALF_WIDTH, 0.0) * 2.0
		/ base_speed,
		0.1
	)


## The bright bar inside the lane is the real 168 x 180 hit box.
func _update_boss_sweep_marker() -> void:
	if not is_instance_valid(boss_sweep_warning):
		return
	var edge := boss_sweep_warning.get_node_or_null("HitboxEdge") as Node2D
	if is_instance_valid(edge):
		edge.position.x = boss_sweep_x - boss_home_x
	if is_instance_valid(_sweep_tornado):
		_sweep_tornado.global_position = Vector2(boss_sweep_x, boss_sweep_y)
		_sweep_tornado.visible = boss_sweep_warning.visible


func _update_boss_sweep(delta: float) -> void:
	_sweep_fx_clock += delta
	if is_instance_valid(_sweep_tornado):
		var tornado_frame := int(_sweep_fx_clock / FX_FRAME_TIME) % FX_TORNADO_FRAMES
		_sweep_tornado.region_rect = Rect2(
			Vector2(float(tornado_frame) * FX_TORNADO_FRAME.x, 0.0), FX_TORNADO_FRAME
		)
	var sweep_limit := maxf(boss_arena_half_width - BOSS_SWEEP_HIT_HALF_WIDTH, 0.0)
	boss_sweep_x = clampf(
		boss_sweep_x + boss_sweep_direction * _boss_sweep_speed() * delta,
		boss_home_x - sweep_limit,
		boss_home_x + sweep_limit
	)
	_update_boss_sweep_marker()
	if (
		not boss_sweep_hit
		and is_instance_valid(_player)
		and absf(_player.global_position.x - boss_sweep_x) < BOSS_SWEEP_HIT_HALF_WIDTH
		and absf(_player.global_position.y - boss_sweep_y) < BOSS_SWEEP_HIT_HALF_HEIGHT
	):
		_player.hurt(global_position, 1.0, _player_damage_kind())
		_spider_hop_back()
		boss_sweep_hit = true

## The scene that owns spawning: the running level, or the gameplay node this
## enemy was added under.
func _wave_scene() -> Node:
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.has_method("spawn_enemy"):
		return scene
	var node := get_parent()
	while is_instance_valid(node):
		if node.has_method("spawn_enemy"):
			return node
		node = node.get_parent()
	return null


## Copies the boss variant off the level: health is already applied, the rest
## (damage per hit, pacing, ring count) lives here.
func _read_boss_variant() -> void:
	var scene := _wave_scene()
	if not is_instance_valid(scene) or not ("level_data" in scene):
		return
	var data = scene.level_data
	if data == null:
		return
	boss_player_damage = maxi(1, int(data.boss_player_damage))
	boss_speed_scale = maxf(0.1, float(data.boss_speed_scale))
	boss_start_phase = clampi(int(data.boss_start_phase), 1, 3)
	boss_phase = boss_start_phase
	boss_heal_chance = clampf(float(data.boss_heal_chance), 0.0, 1.0)
	boss_fire_rings = maxi(1, int(data.boss_fire_rings))
	punish_fire_rings_left = boss_fire_rings


## Wave index that is due right now, or -1. Waves are checked in order and only
## one can be in flight, so a drop that crosses two thresholds queues them.
func _due_wave_index() -> int:
	for index in range(WAVE_THRESHOLD_FRACTIONS.size()):
		if wave_latched[index]:
			continue
		var threshold := roundi(float(boss_max_hp) * float(WAVE_THRESHOLD_FRACTIONS[index]))
		if hp <= maxi(1, threshold):
			return index
		return -1
	return -1


func _live_wave_spawnlings() -> int:
	var kept: Array[Node] = []
	for spider in wave_spawnlings:
		if is_instance_valid(spider) and not spider.is_queued_for_deletion():
			kept.append(spider)
	wave_spawnlings = kept
	return kept.size()


## True while her own spawnlings, or the rings announcing them, are still out.
func boss_waves_blocking() -> bool:
	return boss and (_live_wave_spawnlings() > 0 or wave_pending_spawns > 0)


func _check_boss_waves() -> void:
	if not boss or _dead or not boss_fight_active:
		return
	if boss_waves_blocking() or _boss_queue_has(BOSS_MOVE_WAVE):
		_update_wave_state()
		return
	var due := _due_wave_index()
	if due >= 0:
		# Latched at enqueue time so healing back over the threshold can never
		# re-fire it. The wave joins the move queue behind any earlier fire.
		wave_latched[due] = true
		_enqueue_boss_move(BOSS_MOVE_WAVE, due)
		# Free right now: start the rings at once. Mid-move: it waits its turn.
		_pump_boss_queue()
	_update_wave_state()


## A ring announces each landing spot first; the spider drops in when it fades
## and then rises out of the ground for WAVE_EMERGE_TIME.
func _spawn_wave(wave_index: int) -> void:
	var scene := _wave_scene()
	if not is_instance_valid(scene):
		return
	wave_latched[wave_index] = true
	var variants: Array = WAVE_VARIANTS[wave_index]
	wave_pending_spawns += variants.size()
	for slot in range(variants.size()):
		var at := _wave_spawn_position(slot, variants.size())
		_flash_summon_warning(at + Vector2(0.0, -48.0))
		var timer := get_tree().create_timer(WAVE_ARRIVAL_TIME + WAVE_SPAWN_STAGGER * float(slot))
		timer.timeout.connect(_spawn_wave_spider.bind(at, int(variants[slot])))
	$Name.text = "Dragon Lady: Spawnlings!"


func _wave_spawn_position(slot: int, total: int) -> Vector2:
	var scene := _wave_scene()
	var half := BOSS_ARENA_HALF_WIDTH_DEFAULT - WAVE_SPAWN_INSET
	if is_instance_valid(scene) and ("boss_arena_half_width" in scene):
		half = float(scene.boss_arena_half_width) - WAVE_SPAWN_INSET
	var offset := float(slot) - float(total - 1) * 0.5
	var x := boss_home_x + offset * (half * 0.8)
	var surface := boss_arena_ground_y
	if is_instance_valid(scene) and scene.has_method("route_surface_y"):
		surface = scene.route_surface_y(x)
	# Snap to a safe spot, then nudge away from Baby Dragon if the snap pulled
	# the ring back within reach of where they stand.
	for attempt in range(3):
		if is_instance_valid(scene) and scene.has_method("find_nearest_safe_position"):
			var safe: Vector2 = scene.find_nearest_safe_position(Vector2(x, surface))
			x = safe.x
			surface = safe.y
		if not is_instance_valid(_player):
			break
		var away := x - _player.global_position.x
		if absf(away) >= WAVE_SPAWN_PLAYER_CLEARANCE:
			break
		var side := signf(away)
		if side == 0.0:
			side = 1.0 if x >= boss_home_x else -1.0
		x = clampf(
			_player.global_position.x + side * WAVE_SPAWN_PLAYER_CLEARANCE,
			boss_home_x - half,
			boss_home_x + half
		)
	return Vector2(x, surface - 60.0)


func _spawn_wave_spider(at: Vector2, variant: int) -> void:
	if not is_inside_tree() or _dead:
		return
	var scene := _wave_scene()
	if not is_instance_valid(scene):
		return
	wave_pending_spawns = maxi(0, wave_pending_spawns - 1)
	var spider = scene.spawn_enemy(
		at, WAVE_SPAWNLING_HP, false, variant, false, false, &"", true
	)
	if is_instance_valid(spider):
		wave_spawnlings.append(spider)


## Shield up, spawnling count in her name, and a locked bar: the player can see
## why she is not taking damage.
func _update_wave_state() -> void:
	if not boss:
		return
	var blocking := boss_waves_blocking()
	if is_instance_valid(boss_shield):
		boss_shield.visible = blocking
	if blocking and not boss_bar_locked:
		boss_bar_locked = true
		var scene := _wave_scene()
		if is_instance_valid(scene) and scene.has_method("set_boss_bar_locked"):
			scene.set_boss_bar_locked(true)
	elif not blocking and boss_bar_locked:
		boss_bar_locked = false
		var scene := _wave_scene()
		if is_instance_valid(scene) and scene.has_method("set_boss_bar_locked"):
			scene.set_boss_bar_locked(false)


## Hearts one of her attacks takes: 1 for spiders and Dragon Lady, 2 for
## Boss 2, whose whole difficulty comes from this number.
func _player_damage_kind() -> int:
	return boss_player_damage if boss else 1


## A hit that lands while a spawnling stands is refused outright: no damage, no
## punishment roll, no heal, and no change to the tired window.
func _block_boss_hit() -> void:
	$Name.text = "Dragon Lady: Shielded!"
	if not wave_hint_shown:
		wave_hint_shown = true
		var scene := get_tree().current_scene
		if is_instance_valid(scene) and scene.has_method("show_hint"):
			scene.show_hint(WAVE_HINT)
	AudioManager.play_sfx("boss_hit")
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("combat_feedback"):
		current_scene.combat_feedback(
			global_position, 0.18, Color(0.94, 0.71, 0.16, 1.0), 12
		)


func _create_boss_shield() -> void:
	var shield := Node2D.new()
	shield.name = "BossShield"
	shield.z_index = -1
	shield.visible = false
	var disc := Polygon2D.new()
	var points := PackedVector2Array()
	for step in range(29):
		var angle := TAU * float(step) / 28.0
		points.append(Vector2(cos(angle), sin(angle)) * WAVE_SHIELD_RADIUS)
	disc.polygon = points
	disc.color = Color(0.941, 0.706, 0.161, 0.16)
	shield.add_child(disc)
	var rim := Line2D.new()
	var rim_points := PackedVector2Array()
	for step in range(29):
		var angle := TAU * float(step) / 28.0
		rim_points.append(Vector2(cos(angle), sin(angle)) * WAVE_SHIELD_RADIUS)
	rim.points = rim_points
	rim.width = 5.0
	rim.default_color = Color(0.941, 0.706, 0.161, 0.75)
	shield.add_child(rim)
	shield.position = Vector2(0.0, -60.0)
	add_child(shield)
	boss_shield = shield


## Cleared on defeat, on player death and on retry.
func reset_boss_waves() -> void:
	wave_latched = [false, false, false]
	wave_pending_spawns = 0
	wave_hint_shown = false
	# The whole move queue goes with the reset: no stale fire or wave survives.
	boss_move_queue.clear()
	punish_fire_queued = false
	punish_heals_in_phase = 0
	for spider in wave_spawnlings:
		if is_instance_valid(spider):
			spider.queue_free()
	wave_spawnlings.clear()
	if is_instance_valid(boss_shield):
		boss_shield.visible = false
	boss_bar_locked = false


## A short-lived ring marks where a summoned spider will land.
func _flash_summon_warning(at: Vector2) -> void:
	var warning := _create_attack_path_warning("BossSummonWarning")
	warning.global_position = at
	_set_attack_warning_hitbox(warning, Vector2.ZERO, BOSS_CHARGE_RADIUS)
	warning.visible = true
	var timer := get_tree().create_timer(WAVE_ARRIVAL_TIME)
	timer.timeout.connect(warning.queue_free)

func _update_boss_attack(delta: float) -> void:
	if _dead or not boss_fight_active:
		return
	attack_clock -= delta * boss_speed_scale
	match attack_state:
		BOSS_STEP_IDLE:
			if attack_clock <= 0.0:
				_pump_boss_queue()
		BOSS_STEP_REPOSITION:
			if attack_clock <= 0.0 or _boss_reached_anchor():
				_begin_boss_telegraph()
		BOSS_STEP_TELEGRAPH:
			if attack_clock <= 0.0:
				_begin_boss_strike()
		BOSS_STEP_STRIKE:
			_update_boss_strike(delta)
			if attack_clock <= 0.0 or _boss_strike_finished():
				_begin_boss_recover()
		BOSS_STEP_RECOVER:
			if attack_clock <= 0.0:
				_begin_boss_settle()
		BOSS_STEP_SETTLE:
			if attack_clock <= 0.0:
				_advance_boss_plan()


## Only the head of the queue runs. Nothing starts while a fire ring or the
## rise of her spawnlings is still playing, and when the queue is empty the
## next attack of her plan is enqueued so attacks go through it too.
func _pump_boss_queue() -> void:
	if _dead or not boss_fight_active:
		return
	if attack_state != BOSS_STEP_IDLE or _boss_event_active():
		return
	if boss_move_queue.is_empty():
		var plan := _boss_attack_plan()
		var next_kind := int(plan[boss_plan_index % plan.size()])
		_enqueue_boss_move(BOSS_MOVE_ATTACK, next_kind)
	var move: Dictionary = boss_move_queue.pop_front()
	match StringName(move.get("kind", BOSS_MOVE_ATTACK)):
		BOSS_MOVE_FIRE:
			if punish_fire_cooldown > 0.0:
				# Still cooling: hold it at the head of the queue.
				boss_move_queue.push_front(move)
				punish_fire_queued = true
				return
			_start_punish_fire()
		BOSS_MOVE_WAVE:
			_spawn_wave(int(move.get("value", 0)))
		_:
			boss_attack_kind = int(move.get("value", BOSS_ATTACK_CLUB))
			_begin_boss_reposition()


func _enqueue_boss_move(kind: StringName, value: int = 0) -> void:
	boss_move_queue.append({"kind": kind, "value": value})


func _boss_queue_has(kind: StringName) -> bool:
	for move in boss_move_queue:
		if StringName(move.get("kind", &"")) == kind:
			return true
	return false


## True while one of her events is still running and the next move must wait:
## a live fire ring, spawnlings still rising from the ground, or her own
## spawnlings still standing. A wave is an add phase: she holds her attacks
## until the last one is defeated.
func _boss_event_active() -> bool:
	return punish_fire_active or _wave_event_active()


func _wave_event_active() -> bool:
	# Pending spawns covers the rings and anyone not yet risen; live spawnlings
	# covers the rest of the rise and every spider still standing.
	return wave_pending_spawns > 0 or _live_wave_spawnlings() > 0


## Chooses the spot the attack is thrown from. Called by the queue pump with
## boss_attack_kind already set.
func _begin_boss_reposition() -> void:
	# One move at a time: an event still playing holds the next move back.
	if _boss_event_active():
		return
	boss_move_target = _boss_attack_anchor(boss_attack_kind)
	attack_state = BOSS_STEP_REPOSITION
	attack_clock = BOSS_REPOSITION_TIMEOUT
	vulnerable = false
	boss_tired = false
	$Sprite2D.modulate = Color.WHITE
	$Name.text = "Dragon Lady"
	var offset := boss_move_target - global_position.x
	if absf(offset) > 1.0:
		boss_move_direction = signf(offset)
	direction = boss_move_direction
	$Sprite2D.flip_h = direction < 0.0


## Fire is not in this plan: it is a punishment event only, thrown when a hit
## lands on her while she is guarding. Club, sweep and charge are unchanged.
func _boss_attack_plan() -> Array:
	if boss_phase == 1:
		return [BOSS_ATTACK_CLUB]
	return [BOSS_ATTACK_SWEEP, BOSS_ATTACK_CHARGE]


func _boss_attack_anchor(kind: int) -> float:
	boss_arena_half_width = _arena_half_width()
	var min_x := boss_home_x - boss_arena_half_width + 80.0
	var max_x := boss_home_x + boss_arena_half_width - 80.0
	var target := boss_home_x
	match kind:
		BOSS_ATTACK_CLUB:
			if is_instance_valid(_player):
				var side := signf(_player.global_position.x - global_position.x)
				if side == 0.0:
					side = 1.0
				target = _player.global_position.x - side * BOSS_CLUB_RADIUS * 0.8
		BOSS_ATTACK_CHARGE:
			if is_instance_valid(_player):
				target = (
					min_x + 40.0
					if _player.global_position.x > boss_home_x
					else max_x - 40.0
				)
		_:
			target = boss_home_x
	return clampf(target, min_x, max_x)


func _boss_reached_anchor() -> bool:
	return absf(global_position.x - boss_move_target) <= 16.0


func _begin_boss_telegraph() -> void:
	attack_state = BOSS_STEP_TELEGRAPH
	velocity.x = 0.0
	AudioManager.play_sfx("boss_windup")
	match boss_attack_kind:
		BOSS_ATTACK_CLUB:
			attack_clock = BOSS_CLUB_TELEGRAPH
			$Name.text = "Dragon Lady: Club!"
			$Sprite2D.modulate = Color(1.0, 0.72, 0.72)
			_show_boss_club_warning()
		BOSS_ATTACK_SWEEP:
			attack_clock = (
				BOSS_SWEEP_TELEGRAPH_PHASE2
				if boss_phase == 2
				else BOSS_SWEEP_TELEGRAPH_PHASE3
			)
			$Name.text = "Dragon Lady: Sweep!"
			$Sprite2D.modulate = Color(1.0, 0.28, 0.28)
			_start_boss_sweep()
		BOSS_ATTACK_CHARGE:
			attack_clock = (
				BOSS_CHARGE_TELEGRAPH_TIME
				if boss_phase == 2
				else BOSS_CHARGE_TELEGRAPH_PHASE3
			)
			$Name.text = "Dragon Lady: Charge!"
			$Sprite2D.modulate = Color(1.0, 0.42, 0.42)
			_start_boss_charge_warning()
		BOSS_ATTACK_RING:
			attack_clock = BOSS_RING_TELEGRAPH
			$Name.text = "Dragon Lady: Ring of Fire!"
			$Sprite2D.modulate = Color(1.0, 0.34, 0.34)
			_start_boss_ring()


func _begin_boss_strike() -> void:
	attack_state = BOSS_STEP_STRIKE
	AudioManager.play_sfx("boss_swing")
	match boss_attack_kind:
		BOSS_ATTACK_CLUB:
			attack_clock = BOSS_CLUB_STRIKE
			if is_instance_valid(boss_club_warning):
				boss_club_warning.visible = false
			$Name.text = "Dragon Lady: Strike!"
			$Sprite2D.modulate = Color(1.0, 0.48, 0.48)
			if (
				is_instance_valid(_player)
				and _player.global_position.distance_to(global_position) < BOSS_CLUB_RADIUS
			):
				_player.hurt(global_position, 1.0, _player_damage_kind())
				_spider_hop_back()
		BOSS_ATTACK_SWEEP:
			attack_clock = _boss_sweep_duration()
			boss_sweep_hit = false
			$Name.text = "Dragon Lady: Sweeping!"
			$Sprite2D.modulate = Color(1.0, 0.18, 0.18)
		BOSS_ATTACK_CHARGE:
			boss_charge_travelled = 0.0
			var base_charge_speed := BOSS_CHARGE_SPEED if boss_phase < 3 else BOSS_CHARGE_SPEED_PHASE3
			attack_clock = maxf(boss_charge_distance / base_charge_speed, 0.1)
			if is_instance_valid(boss_charge_warning):
				boss_charge_warning.visible = false
			direction = boss_charge_direction
			$Name.text = "Dragon Lady: Charging!"
			$Sprite2D.modulate = Color(1.0, 0.24, 0.24)
		BOSS_ATTACK_RING:
			attack_clock = BOSS_RING_DURATION
			boss_ring_active = true
			boss_ring_entered = false
			boss_ring_player_outside = not _boss_ring_player_inside()
			_set_boss_ring_live()
			$Name.text = "Dragon Lady: Burning!"
			$Sprite2D.modulate = Color(1.0, 0.16, 0.10)


## The charge warns along the exact lane it will travel, so the direction and
## distance are locked here and reused by the strike.
func _start_boss_charge_warning() -> void:
	boss_arena_half_width = _arena_half_width()
	boss_charge_direction = 1.0
	if is_instance_valid(_player):
		var side := signf(_player.global_position.x - global_position.x)
		if side != 0.0:
			boss_charge_direction = side
	direction = boss_charge_direction
	$Sprite2D.flip_h = direction < 0.0
	var limit_x := (
		boss_home_x + boss_arena_half_width - 60.0
		if boss_charge_direction > 0.0
		else boss_home_x - boss_arena_half_width + 60.0
	)
	boss_charge_distance = clampf(
		absf(limit_x - global_position.x),
		60.0,
		BOSS_CHARGE_DISTANCE
	)
	if not is_instance_valid(boss_charge_warning):
		return
	boss_charge_warning.global_position = global_position
	_set_attack_warning_hitbox(
		boss_charge_warning,
		Vector2(boss_charge_direction * boss_charge_distance, 0.0),
		BOSS_CHARGE_RADIUS
	)
	boss_charge_warning.visible = true


func _boss_charge_speed() -> float:
	return (BOSS_CHARGE_SPEED if boss_phase < 3 else BOSS_CHARGE_SPEED_PHASE3) * boss_speed_scale


func _update_boss_strike(delta: float) -> void:
	match boss_attack_kind:
		BOSS_ATTACK_SWEEP:
			_update_boss_sweep(delta)
		BOSS_ATTACK_CHARGE:
			boss_charge_travelled += absf(velocity.x) * delta
		BOSS_ATTACK_RING:
			_update_boss_ring()


func _boss_strike_finished() -> bool:
	return (
		boss_attack_kind == BOSS_ATTACK_CHARGE
		and (boss_charge_travelled >= boss_charge_distance or is_on_wall())
	)


func _begin_boss_recover() -> void:
	if boss_attack_kind == BOSS_ATTACK_RING and not boss_ring_entered:
		# The fire burned out before Baby Dragon broke through: no stagger and
		# no opening this time.
		_hide_boss_warnings()
		_begin_boss_settle()
		return
	attack_state = BOSS_STEP_RECOVER
	attack_clock = (
		BOSS_RING_STAGGER_TIME
		if boss_attack_kind == BOSS_ATTACK_RING
		else BOSS_TIRED_TIME
	)
	boss_ring_stagger_hits = (
		BOSS_RING_STAGGER_HITS if boss_attack_kind == BOSS_ATTACK_RING else 0
	)
	vulnerable = true
	boss_tired = true
	velocity.x = 0.0
	_hide_boss_warnings()
	$Name.text = (
		"Dragon Lady: Staggered!"
		if boss_attack_kind == BOSS_ATTACK_RING
		else "Dragon Lady: Tired!"
	)
	$Sprite2D.modulate = Color(0.62, 1.0, 0.62)


func _begin_boss_settle() -> void:
	attack_state = BOSS_STEP_SETTLE
	attack_clock = BOSS_SETTLE_TIME
	vulnerable = false
	boss_tired = false
	$Sprite2D.modulate = Color.WHITE
	$Name.text = "Dragon Lady"


func _advance_boss_plan() -> void:
	attack_state = BOSS_STEP_IDLE
	attack_clock = 0.0
	boss_plan_index += 1


func _update_boss_movement(_delta: float) -> void:
	if not boss:
		return
	if not boss_fight_active:
		velocity.x = 0.0
		return
	match attack_state:
		BOSS_STEP_REPOSITION:
			velocity.x = (
				0.0
				if _boss_reached_anchor()
				else boss_move_direction * BOSS_REPOSITION_SPEED * boss_speed_scale
			)
		BOSS_STEP_STRIKE:
			velocity.x = (
				boss_charge_direction * _boss_charge_speed()
				if boss_attack_kind == BOSS_ATTACK_CHARGE
				else 0.0
			)
		BOSS_STEP_IDLE:
			if boss_phase == 1:
				velocity.x = 0.0
			else:
				var move_speed := (55.0 if boss_phase == 2 else 85.0) * boss_speed_scale
				if absf(global_position.x - boss_home_x) > 260.0:
					direction *= -1.0
				velocity.x = direction * move_speed
		_:
			velocity.x = 0.0
	if attack_state != BOSS_STEP_REPOSITION and attack_state != BOSS_STEP_STRIKE:
		if is_instance_valid(_player):
			var player_direction := signf(
				_player.global_position.x - global_position.x
			)
			if player_direction != 0.0:
				direction = player_direction
	$Sprite2D.flip_h = direction < 0.0


func _update_boss_visual(delta: float) -> void:
	if not boss:
		return
	var next_state: StringName = &"idle"
	if _dead:
		next_state = &"defeat"
	elif hit_flash_time > 0.0 or boss_tired:
		next_state = &"hurt"
	elif attack_state == BOSS_STEP_TELEGRAPH:
		next_state = &"telegraph"
	elif attack_state == BOSS_STEP_STRIKE:
		next_state = &"strike"
	elif absf(velocity.x) > 10.0:
		next_state = &"walk"
	if next_state != boss_animation_state:
		boss_animation_state = next_state
		boss_animation_clock = 0.0
	else:
		boss_animation_clock += delta
	var frame_index := 0
	match boss_animation_state:
		&"walk":
			frame_index = 1 + int(boss_animation_clock * 5.0) % 2
		&"telegraph":
			match boss_attack_kind:
				BOSS_ATTACK_SWEEP:
					frame_index = 10 if int(boss_animation_clock * 10.0) % 2 == 0 else 8
				BOSS_ATTACK_CHARGE:
					frame_index = 14
				BOSS_ATTACK_RING:
					frame_index = 12
				_:
					frame_index = 3
		&"strike":
			match boss_attack_kind:
				BOSS_ATTACK_SWEEP:
					frame_index = 11
				BOSS_ATTACK_CHARGE:
					frame_index = 15 if int(boss_animation_clock * 16.0) % 2 == 0 else 14
				BOSS_ATTACK_RING:
					frame_index = 13 if int(boss_animation_clock * 12.0) % 2 == 0 else 12
				_:
					frame_index = 4
		&"hurt":
			frame_index = 5
		&"defeat":
			frame_index = 6
	var sprite := $Sprite2D as Sprite2D
	var frame_column := frame_index % BOSS_ANIMATION_COLUMNS
	var frame_row := floori(float(frame_index) / float(BOSS_ANIMATION_COLUMNS))
	sprite.region_rect = Rect2(
		Vector2(
			float(frame_column) * BOSS_ANIMATION_FRAME_SIZE.x,
			float(frame_row) * BOSS_ANIMATION_FRAME_SIZE.y
		),
		BOSS_ANIMATION_FRAME_SIZE
	)

## Full stagger: a spider marked by a melee hit has just been stomped. It
## freezes for stagger_time and every attack it had going is cancelled.
func _proc_stagger() -> void:
	melee_stagger_armed = false
	stagger_hits = 0
	stagger_timer = stagger_time
	squad_attack_active = false
	charger_state = ChargerState.NONE
	_set_charger_contact_enabled(true)
	ambush_state = AmbushState.NONE
	large_attack_state = LargeAttackState.NONE
	_cancel_ambush_for_stagger()
	if is_instance_valid(ambush_warning):
		ambush_warning.visible = false
	if is_instance_valid(charger_warning):
		charger_warning.visible = false
	velocity = Vector2.ZERO
	_update_spider_name("Staggered!")


func take_hit(damage: int = 1, from_melee: bool = false) -> void:
	if _dead:
		return
	# Still rising out of the ground: untouchable, no damage, no stagger.
	if emerge_clock > 0.0:
		return
	if boss and boss_waves_blocking():
		_block_boss_hit()
		return
	if boss and not vulnerable:
		_punish_hit()
		return
	if not boss and has_active_armor():
		armor_broken_time = armor_break_time
		armor_reactivation_timer = 0.0
		if damage <= 1:
			_update_spider_name("Armor!")
			return
	# Ten-hit rule: every hit on Dragon Lady removes exactly one point whatever
	# the weapon. Difficulty still scales her maximum health.
	var accepted_damage := 1 if boss else damage
	# Stagger rule: only a melee hit that actually lands marks the spider for
	# the stomp follow-up. Milk shots and blocked hits never do.
	if not boss and from_melee:
		melee_stagger_armed = true
	_dead = hp <= accepted_damage
	var previous_phase := boss_phase
	hp -= accepted_damage
	var defeated_enemy := hp <= 0
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("combat_feedback"):
		current_scene.combat_feedback(
			global_position,
			0.22 if defeated_enemy else (0.18 if boss else 0.10),
			Color(1.0, 0.30, 0.12, 1.0),
			18 if defeated_enemy else (14 if boss else 8)
		)
	if boss:
		AudioManager.play_sfx("boss_hit")
	elif hp <= 0:
		AudioManager.play_sfx("enemy_defeat")
	else:
		AudioManager.play_sfx("enemy_hit")
	if boss:
		var phase_three_threshold := roundi(float(boss_max_hp) * 0.35)
		var phase_two_threshold := roundi(float(boss_max_hp) * 0.65)
		if boss_start_phase >= 2:
			boss_phase = 3 if hp <= phase_three_threshold else maxi(2, boss_start_phase)
		else:
			boss_phase = 3 if hp <= phase_three_threshold else (2 if hp <= phase_two_threshold else 1)
		if boss_phase != previous_phase:
			attack_state = BOSS_STEP_IDLE
			attack_clock = 0.45
			boss_plan_index = 0
			# A new phase opens a fresh heal allowance.
			punish_heals_in_phase = 0
			vulnerable = false
			boss_tired = false
			_hide_boss_warnings()
			$Name.text = "Dragon Lady: Phase!"
	_update_health_pips()
	$Sprite2D.modulate = (
		Color.WHITE
		if GameSettings.reduced_flash
		else Color(1.0, 0.62, 0.62)
	)
	hit_flash_time = 0.12
	health_changed.emit(hp)
	# Breaking through the ring opens her for three hits at most; the fourth
	# lands on a boss who is already guarding again.
	if (
		boss
		and boss_ring_stagger_hits > 0
		and hp > 0
		and attack_state == BOSS_STEP_RECOVER
	):
		boss_ring_stagger_hits -= 1
		if boss_ring_stagger_hits <= 0:
			_begin_boss_settle()
			$Name.text = "Dragon Lady: Guarding!"
	if hp <= 0:
		_remove_attack_warnings()
		if boss:
			_update_boss_visual(0.0)
			await get_tree().create_timer(BOSS_DEFEAT_ANIMATION_TIME).timeout
			if not is_inside_tree():
				return
		defeated.emit()
		queue_free()

func kill() -> void:
	if _dead:
		return
	_dead = true
	hp = 0
	_update_health_pips()
	_remove_attack_warnings()
	health_changed.emit(hp)
	defeated.emit()
	queue_free()

## Spiders nudge the player back a short way; bosses keep their own knockback
## and Boss 2's two-heart hits are untouched.
func _spider_hop_back(target: Node2D = null) -> void:
	if boss:
		return
	var who := target if is_instance_valid(target) else _player
	if is_instance_valid(who) and who.has_method("hop_back"):
		who.call("hop_back", global_position.x)


func _on_contact_body_entered(body: Node2D) -> void:
	if emerge_clock > 0.0:
		return
	if body.is_in_group("player"):
		if body.has_method("is_damage_invulnerable") and body.call("is_damage_invulnerable"):
			return
		var player_above_enemy := body.global_position.y < global_position.y - 32.0
		if not boss and hp < 5 and player_above_enemy:
			var stagger_ready := melee_stagger_armed
			take_hit()
			body.bounce_from_enemy()
			if stagger_ready and hp > 0:
				# Marked by a melee hit: the stomp procs the stagger instead of
				# letting it flee.
				_proc_stagger()
			else:
				stomp_flee_time = 1.2
				stomp_flee_direction = signf(global_position.x - body.global_position.x)
				if stomp_flee_direction == 0.0:
					stomp_flee_direction = direction
				direction = stomp_flee_direction
			$ContactDamage.set_deferred("monitoring", false)
		else:
			body.hurt(global_position, 0.0, _player_damage_kind())
			_spider_hop_back(body)
			if not boss:
				contact_knockback_time = 0.18
				contact_knockback_direction = signf(
					global_position.x - body.global_position.x
				)
				if contact_knockback_direction == 0.0:
					contact_knockback_direction = direction


## Shops and checkpoints are safe zones: enemies neither chase a player who is
## inside one nor step inside themselves.
func _player_in_safe_zone() -> bool:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(_player) or not is_instance_valid(current_scene):
		return false
	if not current_scene.has_method("is_inside_safe_zone"):
		return false
	return bool(current_scene.call("is_inside_safe_zone", _player.global_position.x))


func _enemy_may_enter(world_x: float) -> bool:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return true
	if not current_scene.has_method("safe_zone_blocks_enemy"):
		return true
	return not bool(current_scene.call("safe_zone_blocks_enemy", world_x))


## Walks an enemy that somehow ended up inside a safe zone back out of it.
func _escape_safe_zone() -> bool:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return false
	if not current_scene.has_method("safe_zone_escape_direction"):
		return false
	var escape_direction := float(
		current_scene.call("safe_zone_escape_direction", global_position.x)
	)
	if escape_direction == 0.0:
		return false
	direction = escape_direction
	velocity.x = escape_direction * chase_speed
	$Sprite2D.flip_h = direction < 0.0
	return true
