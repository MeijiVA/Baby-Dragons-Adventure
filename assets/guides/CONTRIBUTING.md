# Contributing to Baby Dragon's Adventure

## Setup
- Use the Godot version listed in `README.md` (keep it in sync with `config/features` in `project.godot`). Do not save scenes with a different editor version.
- Open the folder in Godot and select `project.godot`.

## Git workflow
- Never commit directly to `main`. Branch from an up-to-date `main`: `feature/<short-name>`, `fix/<short-name>`.
- Run `git pull` on `main` before starting each work session.
- One change per pull request, kept small. At least one other person reviews before merge.
- Commit messages: short, imperative (`Fix ambusher drop warning`).

## Avoiding merge conflicts
- Do not edit the same `.tscn` / `.tres` file at the same time as someone else. Say in the PR or chat which scenes and levels you are touching.
- Never hand-edit `.import` files or the `.godot/` folder.
- Keep `.uid` files committed.

## Code conventions
- GDScript with static typing (`var speed: float`, `-> void`).
- Files, variables, functions: `snake_case`. Classes and nodes: `PascalCase`. Constants: `UPPER_SNAKE`. Signals: past tense (`health_changed`).
- Tunable values belong in `.tres` resources (`EnemyArchetype`, `LevelData`, `combat_upgrades/`), not hardcoded in scripts.
- Prefer signals for communication. Shared state lives in the existing autoloads (`GameState`, `InputSettings`, `GameSettings`, `AudioManager`, `AccessibilityOverlay`). Discuss before adding a new autoload.
- Use `delta` for anything per-second; physics in `_physics_process`.

## Tests (must pass before every PR)
```
godot --headless --path . --import
godot --headless --path . --script res://tests/test_level_resources.gd
godot --headless --path . --script res://tests/test_content_progression.gd
godot --headless --path . res://tests/level_runtime_smoke.tscn
```
- If you change gameplay numbers (coin counts, shop prices, stage locks), update the matching test in the same PR.
- Headless tests cannot check feel, visuals, gamepad or Android touch. Playtest those by hand and say so in the PR.

## Documentation
- Add a `CHANGELOG.md` entry for every player-visible change, in the existing format (what changed, then verification).
- Update `README.md` when controls or features change.

## Assets
- Do not overwrite existing art. Add new files with clear names (no `(1)`, `(2)` suffixes).
- Renaming or moving assets breaks references, so do it in a dedicated PR.

## Pull request checklist
- [ ] Branch is up to date with `main`
- [ ] Import and all three tests pass
- [ ] CHANGELOG / README updated if needed
- [ ] Manual playtest notes included for anything tests cannot cover
