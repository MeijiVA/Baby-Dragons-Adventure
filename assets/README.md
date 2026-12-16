# Art assets

All sheets use equal-width cells in a single row unless noted, with the artwork
bottom-aligned on a shared baseline so a slice never bobs between frames.

## Sprites the game currently loads (`assets/sprites/`)

| File | Layout | Used by |
| --- | --- | --- |
| `enemies/spider_walk.png` | 6 frames × 4 recolour rows, 256×256 cells | `enemy.gd` (`WALK_FRAME_COUNT = 6`, row = `spider_variant - 1`) |
| `enemies/spider_lunge.png` | 4 frames × 2 recolour rows, 384×512 cells | `enemy.gd` large-spider lunge |
| `characters/dragon_lady.png` | 7 frames, 256×320 cells | `enemy.gd` boss (`BOSS_ANIMATION_FRAME_SIZE`); order is idle, walk A, walk B, telegraph, strike, hurt, defeat |
| `characters/daddy_dragon_idle.png` | 4 frames, 192×256 cells | `gameplay.gd`, `results.gd` |
| `characters/daddy_dragon_walk.png` | 6 frames, 192×256 cells | `gameplay.gd` |
| `characters/daddy_dragon_run.png` | 6 frames, 192×256 cells | `gameplay.gd` |
| `characters/daddy_dragon_rescued.png` | 4 frames, 192×256 cells | `gameplay.gd`, `results.tscn` |
| `effects/milk_shot.png` | 4 frames, 96×64 cells | `milk_shot.tscn`, animated by `milk_shot.gd` |

## Aligned and ready, but not yet wired into a scene

These follow the same conventions and can be dropped into a new animation, but
no script references them yet:

- `characters/spider_hurt_defeat.png` — 4 frames. The game currently signals hurt and defeat with tints and effects instead of frames.
- `characters/mommy_dragon.png` — 5 frames (smile, worry, cry, hope, hug).
- `characters/kuya_natnat_actions.png` — 6 frames (summon ×2, snatch bottle ×2, run away crying ×2).
- `characters/kuya_dion_actions.png` — 5 frames (summon ×2, with spider, run away crying ×2).
- `characters/daddy_dragon_release.png` — 6 frames (idle, walk, run, caged, freed, kneeling).
- `effects/milk_splash.png` — 5 frames; there is no splash effect system yet.
- `assets/generated/ui/ui_hud_icons_sheet.png` — hearts, milk, coin, shop, potion, key. The HUD still draws these as text.
- `assets/generated/ui/ui_touch_controls_sheet.png` — on-screen arrows and action buttons. `touch_controls.gd` still draws its own.
- `assets/generated/backgrounds/world_platform_tiles.png` — five terrain strips (forest, village, mountain, castle, prison).
- `assets/generated/story/daddy_baby_reunion_hug.png` — the reunion illustration.

## Backgrounds

- `backgrounds/areas/natnat_forest_0N.jpg`, `dion_village_0N.jpg`,
  `dragon_lady_mountain_castle_0N.jpg`, `daddys_castle_prison_0N.jpg` — six
  tileable 1774×887 images per area, scrolled by `gameplay.gd` through
  `LevelData.background_paths`. The village and mountain sets are deliberately
  desaturated and free of landmarks.
- `generated/backgrounds/*_hero.jpg` — one 2048×1024 card image per level,
  used only by the menu (`menu.gd` `LEVEL_HERO_ART`), so the level cards and
  teaser panels show distinct, colourful art. These are opaque, so they are
  stored as quality-90 JPEG rather than 20 MB of PNG.
- `backgrounds/forest_thorns.png` — spike hazard.
- `areas/{forest_grass_earth,village_grass_earth,mountain_stone_earth,prison_stone_floor}.png`
  — platform palettes.

## Menu

- `generated/ui/baby_dragon_logo-…1012256949.png` — the menu emblem and the
  project icon (`project.godot` `config/icon`). The earlier candidate
  `…1373324063.png` is kept as an alternative.
- `UI_Portrait.png` remains the fallback texture in `menu.tscn`; `menu.gd`
  overrides it with the logo at runtime.
- `backgrounds/areas/natnat_forest_0N.jpg` also drives the animated menu
  backdrop (`menu_backdrop.gd`).

## Root-level art still in use

`Idle_Hold_Bottle.png` and `Milk_Projectile.png` are referenced by
`gameplay.tscn` as placeholder/preview sprites. Move them under `assets/` only
together with that scene.

## Reference material (`assets/reference/`)

Concept sheets and previews, kept for reference: the Dragon Lady boss concept
sheet, the shop icon board, and Daddy's original sprite preview. Only
`Damaged White Suzuki Car Cutout.png` is live — the menu story screen uses it as
the kidnapping vehicle.
