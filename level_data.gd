extends Resource
class_name LevelData

@export var level_name := ""
## Scatters the shared tree sheet along the route (levels 1 and 2).
@export var tree_scenery := false
## Milk the player is guaranteed on entering this level. It is a floor, never
## a reset: arriving with more keeps it. 0 keeps the old behaviour.
@export var starting_milk := 0
@export var level_id := &""
@export var level_order := 1
@export var next_level := 0
@export var music_track := 1
@export var objective := ""
@export var intro_title := ""
@export_multiline var intro_message := ""
@export var intro_flag := &""
@export var background_paths: Array[String] = []
@export var area_backdrop_path := ""
@export var ground_art_path := ""
@export_range(0, 4, 1) var ground_art_row := 0
@export var platform_art_path := ""
@export_range(0, 4, 1) var platform_art_row := 0
@export var ground_tint := Color.WHITE
@export var route_length := 0.0
@export var checkpoint_x := 0.0
@export var required := 0
@export var terrain_profile: Array[Dictionary] = []
@export var terrain_blocks: Array[Dictionary] = []
@export var bridges: Array[Dictionary] = []
## Authored wave rosters for each bridge event. Each inner array contains
## existing enemy role names; an empty list keeps the legacy single ambush.
@export var bridge_waves: Array[Array] = []
@export var bridge_enemy_hp := 3
@export var bridge_enemy_variant := 2
@export var bridge_ambush_archetypes: Array[String] = [
	"ambusher",
	"armored",
	"charger",
	"lunger"
]
@export var set_pieces: Array[Dictionary] = []
@export var hazard_positions: Array[float] = []
## Width used for the hazards listed in hazard_positions. 0 keeps the 64 px
## block the older levels were built with.
@export var hazard_width := 0.0
@export var hazards: Array[Dictionary] = []
@export var coin_caches: Array[Dictionary] = []
@export var enemy_spawns: Array[Dictionary] = []
@export var coin_count := 0
@export var coin_start_x := 500.0
@export var coin_end_x := 0.0
@export var coin_y_base := 570.0
@export var coin_y_variation := 28.0
@export var coin_use_surface := false
@export var coin_surface_offset := -82.0
@export var hazard_count := 0
@export var has_shop := false
@export var shop_x := 0.0
@export var npc_name := ""
@export var npc_x := 0.0
@export var npc_cell := 0
@export var has_boss := false
@export var boss_x := 0.0
@export var boss_hp := 15
## Wall half-width for her arena. 0 means "fit the camera", which is what
## Dragon Lady's room does; Boss 2 asks for a fixed wider room.
@export var boss_arena_half_width := 0.0
## Hearts one of her attacks takes. Dragon Lady's level leaves this at 1;
## Boss 2 sets it to 2, which is where her whole difficulty comes from.
@export var boss_player_damage := 1
## Multiplier on her attack pacing. Boss 2 runs 5% faster.
@export var boss_speed_scale := 1.0
## Rings the punishment fire throws in sequence.
@export var boss_fire_rings := 1
@export var boss_arena_platforms: Array[Dictionary] = []
@export var boss_arena_wall_margin := 140.0
## Cutscene cards shown once when Baby Dragon reaches the arena gate.
## Each entry is {"speaker": String, "text": String}.
@export var boss_cutscene_lines: Array[Dictionary] = []
@export var boss_intro_flag := &""
@export var has_daddy := false
@export var secret_collectibles: Array[Dictionary] = []
@export var is_bonus_level := false
@export var rescue_message := ""
@export var encounter_clear_speaker := ""
@export_multiline var encounter_clear_text := ""
@export var encounter_clear_notice := ""
@export var encounter_clear_quest := &""
@export var encounter_clear_reaction := &""
@export var boss_defeat_notice := ""
@export var boss_defeat_quest := &""
@export var boss_defeat_flag := &""
@export var markers: Array[Dictionary] = []
@export var optional_objectives: Array[Dictionary] = []
