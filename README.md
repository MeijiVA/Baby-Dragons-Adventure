# Baby Dragon's Adventure

Godot 4 single-player project based on the supplied source ZIP and design document. Original art files remain unchanged.

## Run

Open this folder in Godot 4 and select project.godot, then press F6/F5. Use the keyboard controls or change them from the main menu's Controls screen. The project is designed for offline single-player play.

## Tests

Run the resource, progression, and gear-screen checks with `godot --headless --path . --script res://tests/test_level_resources.gd`, `godot --headless --path . --script res://tests/test_content_progression.gd`, and `godot --headless --path . --script res://tests/test_gear_screen.gd`. Run the six-level and player-movement smoke test with `godot --headless --path . res://tests/level_runtime_smoke.tscn`.

## Controls

- Left / Right arrows: move (defaults)
- Up Arrow: aim up while attacking; hold it with X or Z to fire/strike upward (default)
- Down: drop through a one-way boss-arena platform; aim down while attacking
- Space: jump; hold for a higher jump, and hold while falling to glide after buying the Glide augment
- Double Jump Boots unlock one midair double-jump; Up Arrow is not a jump key
- Hold Left / Right toward a solid wall to cling and wall-jump after buying the Wall Climb augment; S: crouch
- Left Shift or C: sprint/run (default; 22% faster while held)
- Left Alt: dash (direction locks when it starts; default)
- X: fire milk; hold and release for a piercing two-damage Milk Laser (default)
- Z: melee attack (default)
- E: interact with Ate MJ or release Daddy Dragon (default)
- Escape: pause (default)
- Gamepad: left stick to move/grab walls; right stick up to aim up; A jump (hold while falling to glide; Double Jump Boots unlock one midair jump); left stick click crouch; D-pad Down drop-through/aim down; X milk; B melee; right shoulder dash; left shoulder run; Y interact; Start pause. Rebind either keyboard or gamepad inputs from Main Menu > Controls.
- Android/touch screens: use Aim Up with Milk or Hit for upward attacks; hold Jump/Glide while falling to glide; press toward a wall to cling with Wall Climb.
- Main menu > Controls: rebind keyboard and gamepad actions; Backspace cancels a capture and Reset Defaults restores the defaults.

## Implemented

- Main menu and story introduction using facts from the design document.
- Four-stage story: Natnat's area, Dion's area, Dragon Lady's castle, and Daddy Dragon's rescue.
- Two replayable bonus stages, Skyway Challenge and Crystal Caverns Challenge, unlock after Daddy Dragon is rescued. Skyway rematches Dragon Lady in phase two and collapses at half health into the Crystal Caverns route; the Caverns swarm mixes every spider type and both sentry attacks before a 30-HP, 30%-faster Dragon Lady rematch.
- Compact side-scrolling routes with continuous flat ground, low obstacles, optional raised paths, coin trails, environmental hazards, checkpoint markers, and area signs.
- Documented encounter outcomes: Natnat runs away crying after his seven spiders are defeated; Dion runs home crying after his ten larger spiders are defeated.
- Player movement includes buffered/coyote jumps, Double Jump Boots, the Glide augment, Wall Climb's wall cling/jump, wall sliding, ledge grabs, and crouching. Milk and melee attacks aim horizontally or vertically.
- Milk and melee now share a 0.55-second attack cooldown; held attacks show animated charge sparks at the weapon origin, and the up/down aim applies to both weapons.
- Losing a life plays a knockback, fall, and brief ground-settle sequence before retrying. Shop upgrades from earlier areas persist while upgrades bought in the current area are removed on life loss.
- Settings > Block-Out Test Mode toggles colored collision-sized player, enemy, hazard, and terrain shapes in place of art. Art textures remain assigned and the normal visual mode is the default.
- Look-up aim is independent of jump: Up Arrow, gamepad right-stick up, and the touch Aim Up button work while charging milk or melee.
- Game Over offers checkpoint retry or the main menu. Retry restores 3 lives, full hearts, and area-start milk; keeps coins, earlier-area upgrades, and records; and removes current-area purchases. The exact checkpoint position and collected coin state persist.
- Melee hitboxes stay active briefly while hitting each target only once per swing. Level retries restore the milk amount held on entry to that level.
- Persisted, rebindable keyboard and gamepad controls for movement, jump, milk, dash, interaction, and pause.
- Persistent Continue/Start selection, with level, milk, and coin progress saved across sessions.
- Resizable desktop window with canvas-item stretching and an expanding viewport for different window sizes and aspect ratios; the Settings menu also offers fullscreen mode.
- Settings menu for master/music/SFX volume, touch-button size, dialogue text speed/size, difficulty, and visual accessibility options.
- Versioned progress saves keep a last-known-good backup and restore it if the primary save is invalid.
- First-run tutorial panel explaining movement, combat, dash, interact, and drop-through.
- Objective HUD for each stage.
- Procedural menu and stage music plus jump, shot, dash, coin, stomp, damage, defeat, boss telegraph/swing, checkpoint, shop, and cage-release sounds without external audio files.
- Debug builds provide F1 tools for spawning enemies/bosses, immunity, flight, terrain placement, teleport, and level reload. These controls are unavailable in release builds.
- Four spider roles: charger, ambusher, armored spider, and lunge spider, with visible health pips.
- Spider skills use visible windup/recoil poses and translucent hitbox-shaped warnings for charger lanes and ambusher drops; ambushers leap offscreen, teleport above Baby Dragon, briefly wait with the drop zone highlighted, then make a fast vertical drop.
- Level data is stored in reusable `LevelData` resources for route length, terrain, authored set-piece layouts, exact hazard and cache placements, spawns, biome art, backgrounds, NPCs, shops, bosses, arena platforms, and stage transitions.
- Level hazards support stationary, moving, and timed types. Bonus stages include two flying sentry archetypes: a hovering web shooter and a telegraphed diving slam attacker.
- Every level has one persistent secret Dragon Scale and an optional objective; earlier coin objectives remain optional and never block the main route.
- Spider tuning is stored in `EnemyArchetype` resources. Nearby spiders coordinate special attacks, armored spiders have breakable armor windows plus a three-second reactivation cooldown, and repeated hits can stagger them. Lunge spiders have no armor.
- Ate MJ's shop unlocks by campaign stage: Stage 1 offers Double Jump Boots (6 coins), Long Dash (6), and refills (2); Stage 2 adds Glide (10), Split Shot (10), and the first Heart Container (10); Stage 3 adds Wall Climb (12), Charged Attack (10), and the second Heart Container (14). Unbought earlier-tier items remain available later. Press Tab to choose one owned augment in each of the Boots, Body, and Weapon slots.
- Three-phase Dragon Lady battle with phase-specific movement and attack timing; her seven-pose sprite strip animates idle, walking, telegraphs, strikes, hurt, and defeat.
- Three starting hearts, up to five hearts through shop upgrades, temporary invulnerability after enemy damage without knockback/respawn, Game Over, checkpoint retry, and pause/resume. Spike and fall hazards move Baby Dragon to the nearest safe position.
- Fifty shots per bottle; milk and hearts are separate.
- Collectible coins and an Ate MJ shop prompt where a two-coin purchase refills the bottle to 50 shots.
- Shop buttons show whether an item is owned, affordable, short on coins, or still locked; the recommended next tool is highlighted. Route coin trails provide about 12, 18, and 12 coins before the Stage 1–3 shops, with caches and optional rewards as exploration bonuses.
- Double Jump Boots grant one extra midair jump. Glide allows a controlled fall while Jump is held; Wall Climb allows clinging by holding toward a solid wall and wall-jumping. Long Dash extends dash distance. Charged Attack deals 2 damage when charged. Split Shot fires three wider-spread bullets, each dealing at most 1 damage per enemy per volley, with 10% shorter cooldown and 10% faster bullets. Buying an augment equips it automatically only if its slot is empty; use Tab to switch between owned alternatives.
- Per-level results show elapsed time, coins, secrets, deaths, and a Bronze/Silver/Gold rank; best time, coin, secret, and rank records persist per level.
- Area scenery includes a slower-moving parallax layer. Camera smoothing, boss-arena locking, and screen shake remain available; screen shake has its own setting.
- Settings include Story/Adventure/Challenge difficulty, Assist Mode, reduced flash, screen shake, dialogue text speed/size, and Protanopia/Deuteranopia/Tritanopia display filters.
- Milk Laser pierces through enemies and deals 2 damage without adding a new art texture.
- Five three-hit spiders in Stage 1; ten five-hit larger spiders in Stage 2.
- The four in-game spider variants have six-frame walking animations. Larger spiders telegraph, lunge, and recover using a four-pose animation while keeping the existing contact-damage rules. The small purple spider is not used.
- In Godot debug builds, Stage 1 places labeled samples of the four in-game spider variants near the start. These use normal AI and combat but do not count toward the five story spiders.
- Dragon Lady battle with 10 health, timed close-range club damage, charged sweeps, and a vulnerable tired phase.
- Three-layer Dragon Lady arena with one-way platforms, Down-key drop-through, red sweep telegraphs, invulnerable attack windows, and phase-three above-spawned spiders.
- Daddy Dragon release and a family-reunion ending with Mommy, Baby, and Daddy Dragon.
- Keyboard and automatic Android/touch controls; no online services are used.

## Remaining before release

The core four-stage story, two bonus stages, combat, shop, checkpoints, and ending are implemented. The remaining work is primarily content finalization and validation:

1. **Visual and audio finalization:** Replace the generated proposal portraits for Ate MJ, Kuya Natnat, and Kuya Dion if approved character art becomes available; add a frame-by-frame Dragon Lady club animation and recorded dialogue/voice only if those assets are commissioned. Current area backgrounds are generated stylizations from the supplied painted source, not hand-painted scene art.
2. **Full playthrough and balance:** After the implementation/testing hold is lifted, run the prescribed import, resource, progression, and runtime suites, then manually play all six stages. Check bridge-wave locks, hazard jump clearance, boss patterns, rescue progression, and save/retry behavior. Measure actual completion time, coin income, and milk use; the 68,000 px campaign takes about 6:18 of uninterrupted walking at 180 px/s, but the 10-20 minute target has not been measured in a real playthrough.
3. **Device validation and release packaging:** Test keyboard, physical gamepad, window resizing, accessibility settings, and Android touch controls on actual hardware. The Android preset exists, but exporting requires a locally configured Android SDK and release-signing credentials; credentials must remain outside the repository.

Items requiring new art, recorded dialogue, signing credentials, or physical devices cannot be completed from the current repository alone. The thorns now have map-matched visual treatments and draw above terrain; their appearance and jump clearance still need an interactive visual check.

## Source and package

The uploaded ZIP is unchanged. This is a separate copy with the original project files retained. See CHANGELOG.md for changes and verification limits.

The requested GameDev skills package was not installed because this environment could not resolve the npm registry host.



## Audit follow-up

Milk projectiles now remain active across the full route length instead of expiring at world X 5,000. In Godot use Left/Right, Z, X, C, and Escape. Android touch controls are included. See CHANGELOG.md for the latest verification status.

## Newly integrated supplied art

- Level 4 now shows Daddy Dragon in the supplied cage sheet. Releasing him shows the rescued animation and then idle pose; idle, walk, and run SpriteFrames are prepared for the reunion sequence.
- Ate MJ's shop uses a compact interaction panel and the documented two-coin refill interaction; the oversized shop board is not shown during gameplay.
- Dragon Lady uses a portrait cropped from the supplied concept sheet. Since that sheet is a labeled concept board rather than animation frames, her existing boss movement and club timing remain unchanged.
- Supplied source images are preserved under assets/; see assets/README.md for which files are used in gameplay.


## Spider AI and route maps

- Spiders patrol their assigned area, detect Baby Dragon within range, chase while he is nearby and on a reachable elevation, and hop over nearby obstacles or short gaps. Their contact hitbox still uses the existing heart-damage and invulnerability rules.
- Each stage now builds a full-length route from continuous flat platform segments with biome-specific colors, raised ledges, and stage-specific obstacle spacing. The surface route is generated consistently for the complete playable length.
- Stage route generation and spider movement were smoke-checked with Godot 4.7.2; perform an interactive run to tune enemy difficulty and platform feel.


## Scrolling forest background

- Added a generated forest continuation tile matched to the supplied painted background. The original art remains at the opening; the new tile continues it for the rest of each scrolling route without stretching the original image.


The background now alternates two distinct generated continuation scenes, reducing the visible repeat interval to roughly 2.5k world units while preserving the original opening artwork.


The long-route scenery now cycles through six distinct generated forest stretches after the original opening image, giving approximately 7,600 world units of scenery before a tile sequence repeats.

## Area art and animation atlas

- Each area now uses its own six-image backdrop set: Natnat's forest, Dion's village, Dragon Lady's mountain castle, or Daddy's prison. These use the supplied painted forest art as their base, with local color grading and landmark overlays to keep the visual source consistent.
- Added four area-specific grass/stone terrain variants and a compact Ate MJ stall sprite. The existing interaction prompt and purchase behavior are unchanged.
- Packed all supplied Baby Dragon idle, walk, run, jump, hurt, shoot, and dash frames into one seven-row atlas and switched the player animation code to read from it. The atlas repackages existing frames; it does not invent new character poses. Idle-cell edge fragments were cleaned up, and the idle pose now matches the dash pose's visible height and foot alignment.
- Generated assets can be rebuilt on Windows with `tools\generate_area_art.cmd` and `tools\WorldArtGenerator.cs`. No external image service or project dependency is required.


## Terrain and movement update

- Reusable painted grass/earth platform art now renders on the same collision slabs used by gameplay; generated thorn art replaces the placeholder hazard polygons.
- Route maps use continuous 720-unit sections with intentional jump gaps spaced by stage difficulty (90–108 units), consistent elevations, and reachable 70-unit ledges. Level 4 has the widest safe spacing.
- Baby Dragon now accelerates and brakes on the ground, supports buffered/coyote jumps, and can shorten a jump by releasing Z during ascent. Controls and combat hit counts are unchanged.


## Plan follow-up

- The story introduction now includes the documented kidnapping vehicle.
- Dragon Lady victory sets the Level 4 checkpoint to the prison entrance so retry stays in the rescue stage.


## Recent updates

- Milk shots expire after three seconds or when they leave the viewport by 64 pixels, including on long routes.
- Spiders turn to face Baby Dragon while walking, including during patrol.
- The scrolling forest continuation extends above the jump camera view while keeping the grass/platform height aligned.
- Enemy hits now reduce health in place; spike/fall damage relocates Baby Dragon to a nearby safe position, including during invulnerability.
- The main-menu Controls screen supports persisted keyboard rebinding, duplicate-key rejection, and restoring defaults. Android touch controls are generated from `touch_controls.gd`.
- Natnat and Dion move away after their encounter outcomes, Ate MJ's shop uses a compact purchase prompt, and the small purple spider is excluded from gameplay.
