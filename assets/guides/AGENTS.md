# Instructions for AI agents

Godot 4 project (GDScript). Read `CONTRIBUTING.md` first; it applies to you too.

## Workflow
1. Read the relevant scripts/scenes before editing. Match existing naming and structure.
2. Work on a branch, never on `main`. Do not push unless the user asks.
3. Make small changes, then verify after each one:
   - `godot --headless --path . --import`
   - `godot --headless --path . --script res://tests/test_level_resources.gd`
   - `godot --headless --path . --script res://tests/test_content_progression.gd`
   - `godot --headless --path . res://tests/level_runtime_smoke.tscn`
4. Treat any `ERROR`, `SCRIPT ERROR` or `Parse Error` in the output as a failure. Fix it and re-run.

## Hard rules
- Godot 4 syntax only (`CharacterBody2D`, `@export`, `@onready`, `move_and_slide()` with no arguments).
- Never edit `.import` files or `.godot/`. Never write `uid=` values by hand.
- Never rewrite `project.godot` wholesale; change specific keys only.
- Do not overwrite or rename existing art or assets.
- Do not add addons, dependencies or autoloads without asking the user.
- Keep tunables in `.tres` resources, not hardcoded.
- When changing shop prices, coin counts or progression, update `tests/test_content_progression.gd` in the same change.

## Reporting
- Add a `CHANGELOG.md` entry for player-visible changes.
- State what was verified (which commands passed) and what needs a human playtest (visuals, game feel, gamepad, Android). Headless runs cannot confirm these.
