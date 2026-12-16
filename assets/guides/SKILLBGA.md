---
name: godot-gamedev
description: Build, modify, run, and debug Godot 4.x games (GDScript) from the command line. Use when the task involves a Godot project (project.godot), .tscn/.tres/.gd files, scenes, nodes, signals, physics, UI, or exporting a Godot game.
---

# Godot Game Development (Godot 4.x, GDScript)

## 0. Operating principles
- Assume Godot 4.x and GDScript unless project.godot says otherwise (check `config/features` for the version, e.g. "4.3").
- Never invent Godot 3 syntax. Use Godot 4 names: `CharacterBody2D` (not KinematicBody2D), `@export`, `@onready`, `await`, `Callable`/`signal.connect()`, `move_and_slide()` with no arguments, `Node.queue_free()`.
- Make small, verifiable changes. After every change: syntax-check, then run headless for a few frames, then read the errors.
- Prefer editing text files (.gd, .tscn, .tres, project.godot) directly. Do not edit .import files or the `.godot/` folder.
- Read before writing. Look at existing conventions (naming, folder layout, autoloads) and match them.

## 1. Project layout (default if starting fresh)
```
res://
  project.godot
  scenes/        # .tscn (main.tscn, player/, enemies/, ui/, levels/)
  scripts/       # .gd (or co-locate next to the scene)
  assets/        # sprites/, audio/, fonts/, shaders/
  autoload/      # global singletons (game_state.gd, audio.gd, events.gd)
  resources/     # custom Resource scripts and .tres data
  tests/
```
- Names: files and folders `snake_case`; classes/nodes `PascalCase`; variables/functions `snake_case`; constants `UPPER_SNAKE`; signals past tense (`health_changed`, `died`).
- One script per scene root, same base name (`player.tscn` + `player.gd`).

## 2. CLI workflow (the agent's feedback loop)
Find the binary first: `which godot godot4 || ls /usr/local/bin | grep -i godot`. Examples below use `godot`.

| Goal | Command |
|---|---|
| Import assets / rebuild cache (needed after adding assets or on a fresh clone) | `godot --headless --path . --import` |
| Syntax-check one script | `godot --headless --path . --check-only --script res://scripts/player.gd` |
| Run the game headless for N frames then quit | `godot --headless --path . --quit-after 120` |
| Run a specific scene | `godot --headless --path . res://scenes/level_1.tscn --quit-after 120` |
| Run a standalone test/tool script (extends SceneTree or EditorScript-style) | `godot --headless --path . --script res://tests/run_tests.gd` |
| Export | `godot --headless --path . --export-release "Linux" build/game.x86_64` (needs export_presets.cfg and templates) |

Rules:
- Treat any line containing `ERROR`, `SCRIPT ERROR`, `Parse Error`, or `Invalid call` as a failure; fix it and re-run until clean.
- Warnings matter too (unused signal, narrowing conversion, untyped declarations); fix cheap ones.
- Headless has no window or GPU: you cannot visually verify rendering. Verify logic via prints, assertions, and tests; tell the user what needs a visual check.
- Always pass `--path .` (or the project dir) so the right project loads.

## 3. GDScript style that avoids bugs
- Use static typing everywhere: `var speed: float = 200.0`, `func take_damage(amount: int) -> void:`.
- `@export` for tunables, `@onready var sprite: Sprite2D = $Sprite2D` for node refs. Prefer unique names (`%Name`) over deep paths.
- Use `class_name` for reusable types (e.g. `class_name HealthComponent extends Node`).
- Use `_physics_process(delta)` for movement/physics, `_process(delta)` for visuals/UI, `_unhandled_input(event)` for input that UI hasn't consumed.
- Multiply by `delta` for anything per-second. Never hardcode frame-rate assumptions.
- Signals up, calls down: children emit signals; parents call child methods. Avoid `get_parent().get_parent()` chains.
- Cross-scene communication: an autoload `Events` with signals (`Events.player_died.emit()`), not node path lookups.
- Free nodes with `queue_free()`; check `is_instance_valid(node)` before touching a node that may be freed.
- Load/instantiate: `const BulletScene := preload("res://scenes/bullet.tscn")` then `var b := BulletScene.instantiate()`; `add_child(b)` after setting its position or use `b.global_position = ...` after adding.
- Use `await get_tree().create_timer(1.0).timeout` for timers; `Tween` via `create_tween()` for animation.

## 4. Core systems cheat sheet

### 2D player movement (platformer)
```gdscript
class_name Player extends CharacterBody2D

@export var speed: float = 220.0
@export var jump_velocity: float = -380.0
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y += gravity * delta
    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = jump_velocity
    var dir := Input.get_axis("move_left", "move_right")
    velocity.x = dir * speed
    move_and_slide()
```
Top-down: `Input.get_vector("left","right","up","down")` and `velocity = dir * speed`.

### Input map
Actions live in project.godot under `[input]`. Define them by editing the file or at runtime via `InputMap.add_action()` + `InputMap.action_add_event()`. Always use actions, never raw keycodes, in gameplay code.

### Collision
- Set layers/masks deliberately and name them in Project Settings (`layer_names/2d_physics/layer_1="player"`, ...).
- `Area2D` for triggers/pickups (`body_entered`), bodies for solid collision. A CollisionShape needs a Shape resource assigned or it does nothing.

### State machines
Simple: `enum State {IDLE, RUN, JUMP, FALL}` with `match state:`. Larger: one node per state under a StateMachine node, each with `enter()`, `exit()`, `physics_update(delta)`.

### Data-driven design
Use custom Resources for items/enemies/levels:
```gdscript
class_name EnemyData extends Resource
@export var name: String
@export var max_hp: int = 10
@export var speed: float = 80.0
```
Save instances as .tres and `@export var data: EnemyData` on the scene.

### UI
Use `Control` nodes with containers (`VBoxContainer`, `MarginContainer`) and anchors; avoid absolute positions. Connect `Button.pressed`. Use themes for consistent styling. Pause menus: set `process_mode = PROCESS_MODE_WHEN_PAUSED` on the menu and use `get_tree().paused = true`.

### Scenes and flow
`get_tree().change_scene_to_file("res://scenes/level_2.tscn")`; persistent data goes in an autoload. Save games: `FileAccess.open("user://save.json", FileAccess.WRITE)` + `JSON.stringify()`.

### Audio
`AudioStreamPlayer` (UI/music), `AudioStreamPlayer2D` (positional). Put buses (Music, SFX) in the audio bus layout; pool SFX players for rapid-fire sounds.

### 3D basics
`CharacterBody3D` + `move_and_slide()`, `Camera3D`, `DirectionalLight3D`, `WorldEnvironment`. Capture mouse with `Input.mouse_mode = Input.MOUSE_MODE_CAPTURED`; rotate yaw on the body and pitch on the camera.

## 5. Editing .tscn files safely
- Format: `[gd_scene load_steps=N format=3 uid="uid://..."]`, then `[ext_resource ...]`, `[sub_resource ...]`, then `[node name="X" type="Y" parent="."]` lines.
- Each ext_resource/sub_resource `id` must be unique within the file and referenced exactly (`ExtResource("1_abc")`).
- Parent paths: root node has no `parent=`; direct children use `parent="."`; deeper ones use `parent="Child/Grandchild"`.
- Do not hand-write `uid=` values; omit them for new files and let Godot assign them on import/save. If you must reference a scene, use the `path="res://..."` form.
- Prefer creating nodes in code (`add_child`) or building scenes via a small generator script run headless when a scene is complex. After hand-editing a .tscn, re-run the headless check to confirm it loads.

## 6. Testing
- Lightweight: a `tests/run_tests.gd` that `extends SceneTree`, runs assertions in `_init()`, prints PASS/FAIL, and calls `quit(1)` on failure.
- Framework: GUT or gdUnit4 (addons). Run via their CLI runner headless in CI.
- Test logic (damage math, inventory, state transitions, save/load) as pure functions or small nodes; keep game rules out of `_process` so they're testable.
- Smoke test every change: run the main scene headless for ~120 frames with no errors.

## 7. Debugging playbook
1. Reproduce headless; capture the full error output.
2. "Invalid call. Nonexistent function" -> wrong type or null node; check `@onready` paths and node names.
3. "Node not found" -> path typo, node not in tree yet (use `_ready`/`@onready`), or scene instanced without add_child.
4. Nothing collides -> check layers/masks, shape assigned, correct body type.
5. Movement framerate-dependent -> missing `delta`, or physics in `_process`.
6. Signal not firing -> not connected, or emitted before connection; verify with `print` in the handler and `is_connected()`.
7. Add temporary `print()`/`assert()` and remove them when done.
8. Use `push_warning()`/`push_error()` for real diagnostics that should remain.

## 8. Performance and polish checklist
- Use object pooling for frequently spawned nodes (bullets, particles).
- Avoid `get_node()`/`find_child()` every frame; cache refs.
- Use `Timer` nodes or tweens instead of per-frame counters when possible.
- Use `MultiMeshInstance`/TileMap for many repeated objects; `GPUParticles` over many nodes.
- Add game feel: screen shake, hit flash, coyote time (~0.1s), jump buffering (~0.1s), easing on UI.

## 9. Working with the user
- Ask once, up front, only for what blocks you: genre/camera (2D platformer, top-down, 3D), target platform, Godot version, art source (placeholders OK).
- Default to placeholder art (ColorRect, Polygon2D, built-in icon.svg, simple generated textures) so the game is playable immediately; keep assets swappable.
- Build in vertical slices: (1) player moves, (2) core mechanic, (3) enemy/obstacle, (4) win/lose + restart, (5) menu/HUD, (6) audio/polish. Verify each before moving on.
- Report what was verified (syntax check, headless run, tests) and what needs a human to eyeball or playtest in the editor.
- Do not add addons or large dependencies without telling the user; never overwrite project.godot settings wholesale: edit specific keys.

## 10. Definition of done
- [ ] Project imports with no errors (`--import`)
- [ ] All scripts pass `--check-only`
- [ ] Main scene runs headless 120+ frames with zero errors
- [ ] Input actions defined; game is playable and restartable
- [ ] Tunables exposed with `@export`
- [ ] README with controls, how to run, and how to export
