# Change log

## Bridge completion checkpoints

- Finishing a bridge encounter saves the next safe position beyond the bridge as a checkpoint and adds it to the safe zone.
- Verification: editor diagnostics only; checkpoint retry placement needs an in-game playtest.

## Keep route spiders at their authored positions

- Restricted bridge arena confinement to bridge wave enemies, so regular enemies stay spread along the route when the bridge encounter starts.
- Verification: editor diagnostics only; enemy positions during a bridge fight need an in-game playtest.

## Melee spike bounce

- Upward melee hits on spike hazards from below bounce the player upward and suppress spike contact damage for that hit.
- Extended the upward melee reach slightly so it connects with the spike collision area.
- Verification: editor diagnostics only; bounce timing and feel need an in-game playtest.

## Controls panel layout fix

- Compacted the Keyboard & Gamepad Controls panel (`menu.tscn`, `menu.gd`): tighter 33 px binding rows with a compact forest/gold button style and re-spaced title, grid, status hint and Reset Defaults / Back buttons so all twelve bindings fit inside the panel with nothing overlapping.

## Forest Path spider spread and Dion bridge spikes

- Added two spiders after the midpoint of Forest Path and raised its defeat objective to seven.
- Removed the spike hazard immediately before Dion's bridge.
- Verification: resource/editor diagnostics only; enemy pacing and bridge traversal need an in-game playtest.

## Melee clears web projectiles

- Added web shots to the melee-detectable collision layer and made melee swings destroy them on contact.

## Pixelated intro art, spiders and tutorial layout

- Replaced the animated intro placeholders with a static pixelated car cutout and removed the separate character placeholder.
- Pixelated all spider animation sheets while preserving their frame layouts.
- Enlarged the tutorial panel and moved its button below the control text.
- Verification: editor diagnostics only; menu and tutorial layout and spider appearance need an in-game visual check.

## Attack effects and larger coin art

- Replaced the visible melee and projectile hitbox outlines with a blue blade swoosh and a cyan trail on normal milk shots; collision shapes remain unchanged.
- Increased the dragon coin sprite scale while keeping its pickup hitbox the same size.
- Verification: editor diagnostics only; attack effects and pickup size need an in-game visual check.

## Centered gear screen

- Sized the gear overlay to the full viewport, centered and widened its panel to contain every row, and lightened disabled item text for readability.
- Verification: editor diagnostics only; visual placement still needs an in-game check.

## Pixel sprite art: Dragon Lady, Daddy Dragon, Dion and boss effects

- Added a Dragon Lady moveset atlas (`assets/sprites/characters/dragon_lady_moves_pixelated.png`, 256x320 cells, 2 rows): the original frames plus windup/strike poses with pixel effects for the staff flare, crescent slash, sweep vortex ring, wind streaks, fire orb, base flames, charge lean and dash streaks. `enemy.gd` picks the move frames for the sweep, charge and probe-ring attacks.
- Added animated pixel effect atlases in `assets/sprites/effects/`: purple sweep tornado (6 frames, generated with the local Z-Image Turbo model then chroma-keyed and re-pixelated), fire-circle flames (4 frames, extracted from the supplied fire sprite reference into an 84x72-cell transparent atlas and anchored bottom-centre on the ring so they burn upward), purple spawn particles (6 frames, shown while summoned spiders rise) and green heal plus particles (5 frames, shown when her guard heals her).
- Added the black Dragon Lady cutscene silhouette with a pulsing purple gem (`dragon_lady_silhouette.gd`).
- Built pixelated Kuya Dion sprites from the supplied idle/run sheet (`assets/characters/kuya_dion_pixelated.png`, 4 idle + 6 run frames) and swapped his NPC portrait to them.
- Built Daddy Dragon's pixel chibi atlas (`assets/sprites/characters/daddy_dragon_pixelated.png`, 312x432 cells, 52x72 native art at 6 px blocks: row 0 standing, row 1 walking, row 2 celebrating) by pixelating the supplied ChatGPT walk and expression atlases, and a 6-frame pixel prison cage (`assets/sprites/characters/daddy_dragon_cage_pixelated.png`, 360x744 cells) from the supplied cage atlas; the cage now cycles its six trapped expressions (`DADDY_CAGE_FRAME_TIME` 1.6 s) until Daddy is freed, and the rescued Daddy actor uses the new sheet (old `assets/sprites/characters/daddy_dragon_*.png` files are left untouched).
- Layering: Dragon Lady now draws in front of the arena platforms and ground art (absolute z 1 instead of riding the Actors layer at -10), and every attack warning / hit box highlight draws in world-space z 3 above ground tiles, platform art and the ground lip (still under the player and move effects).
- Sweep tornado: recentered on the highlighted lane and scaled to cover its full 168x180 hit box (`FX_TORNADO_SCALE` 3.4, `FX_TORNADO_OFFSET` (0, -10)) instead of sitting small at the bottom edge.
- Verification: Godot 4.8 import and `tests/test_level_resources.gd` pass; in-engine screenshot captures confirmed the boss and lane highlight drawing in front of the arena platforms, the recentered sweep tornado, the fire-ring highlight/flames over the platforms, Dion standing/running, cage and Daddy celebration. The full runtime smoke suite is currently blocked by an unrelated cutscene/test assertion (`tests/level_runtime_smoke.gd:499`) that is being handled with the cutscene work.

## Damage-contact immunity during hit invulnerability

- Split the player's damage-contact layer from interaction triggers. Spikes, spider contact zones, and hostile projectiles stop detecting the player during hit invulnerability, while terrain, pickups, shops, and bridge events remain usable.
- Ignore hazard and spider-contact callbacks during invulnerability and restore damage contacts automatically when the timer expires.

## Reduced bridge encounter counts

- Trimmed bridge rosters across all four areas while retaining the encounter roles and two-wave structure; the armored pair still flanks in area 2.
- Updated level resource expectations for the smaller rosters. Spawn cadence remains two at a time with the existing five-second interval.

## Glide-based jump and checkpoint life-loss sequence

- Reused the four glide poses for normal jumps.
- Reworked life loss to play the four top-row damage poses followed by the atlas's bottom-right prone pose; the prone pose holds through a two-second animation phase.
- Added a persistent one-second fade to black before checkpoint reload, then a short reveal; the loss animation plus fade-to-black totals three seconds.
- Disable player body/melee collision during game over and restore it through Retry; added smoke coverage for frame selection and collision restoration (not run under the existing test gate).

## Camera jitter diagnostics and physics interpolation

- Enabled Godot physics interpolation and moved look-ahead and shake updates to the physics tick; the camera now processes on the physics callback.
- Set the default camera zoom to 1.0 and added debug comparisons: F6 toggles 1.0/1.25 zoom, F7 toggles physics interpolation, and F8 toggles camera smoothing. F9/F10 compare sprite filtering and show ground alignment.
- Did not cap rendering at 30 FPS: that would lower motion smoothness and would not address fractional-pixel scaling or update-tick mismatch. Compare the debug toggles at the existing render rate instead.
- Runtime visual measurements remain pending until Godot/gameplay testing is authorized.

## Grounded character sprites and alignment diagnostics

- Align the player and animated shop/story NPC frames from each frame's lowest opaque pixel to the route floor or player collision bottom, with a 3 px visual grounding nudge.
- Cache NPC alpha bounds per texture frame so frame-aware alignment does not rescan image pixels every render frame; leave Natnat's escape motion untouched.
- Added a debug overlay (F10) showing the player collision bottom, sprite bottom, and their pixel gap; F9 switches the player between nearest and linear filtering for comparison.
- In-game before/after gap measurements remain pending until runtime testing is authorized.

## Authored bridge waves and arena containment

- Moved the exact four-area bridge rosters into the level resources, staggered two spiders per batch, and added a 1.2-second pause between cleared waves.
- Bridge encounters now use far-side, in-bounds spawn positions with safe-route checks, invisible solid walls for player and spiders, camera bounds, and restart cleanup on death.
- Kept bridge spiders out of the required-enemy count so event kills cannot satisfy the level-clear gate early. The repeated “Area 3” roster is Area 4; Area 3 remains the castle level, and only the four ground roles are included.
- Confined the boss, her sweep, and summoned spiders within the boss arena. Runtime/resource tests were updated but remain unrun under the current testing instruction.

## Sprite-based hazard and bridge signs

- Added the supplied yellow and red exclamation markers plus the wooden spider sign as nearest-filtered prop textures.
- Hazard signs now cycle deterministically per level; each bridge has a wooden spider sign at its left entrance, dimmed after that encounter is cleared.
- Verification: static diagnostics only; Godot/runtime tests remain deferred and the sign placement needs a visual playtest.

## Shorter, ground-blended spike hazards

- Lowered the visible spikes to 20–26 px, sank their bases into the route, and layered a ground-colored lip over their roots.
- Reused the per-area terrain palette, added dark outlines and short facets, and reduced the timed warning glow.
- Matched the hazard collision height to the visible spike zone and made timed spikes retract when inactive.
- Godot/runtime tests remain deferred under the current testing instruction; the hazard clearance still needs an in-game playtest.

## Ambusher tracking telegraph

- Ambushers now teleport above Baby Dragon after leaping out of view, retarget the vertical drop warning to that location, then keep the warning visible through the existing wait before falling.
- Shortened the hidden wait to 1.15 seconds and increased the drop's initial speed so the warning provides a brief reaction window, while the attack itself is quick.
- Added runtime coverage that moves the player during the leap and verifies the hidden ambusher and damage warning relocate to the player's updated lane.

## Tiered shop progression and coin pacing

- Gated Ate MJ's inventory by campaign stage while keeping missed earlier-tier upgrades available in later areas. Shop buttons now show owned, affordable, short-on-coins, or future-stage status and highlight a recommended tool.
- Set Wind Boots and Long Dash to 6 coins, Charged Melee to 10, and Heart Containers to 10 for the fourth heart and 14 for the fifth; Wing Boost, Multi-Shot Milk, and Wall Grips remain 10, 10, and 12.
- Tuned pre-shop route coins to 12, 18, and 12 in Stages 1–3, and increased the Stage 3 hidden cache to eight coins to support its higher-cost upgrades.
- Updated content-progression checks for stage locks, purchase prices, heart tiers, and route coin pacing.

## Visual testing toggle, aim controls, and zero-lives flow

- Made Block-Out Test Mode an opt-in, persisted Settings toggle. Normal sprites and backgrounds remain assigned and are restored by default.
- Added explicit Marker2D origins for feet, charge, muzzle, melee, dash trail, and hurt effects; horizontal origins mirror with facing and vertical origins follow aim.
- Added dedicated Up Arrow/right-stick-up/touch Aim Up controls, independent of jumping, for held milk and melee attacks.
- Added Game Over checkpoint retry and Main Menu choices. Retry restores 3 lives, full hearts, and area-start milk; keeps coins, earlier upgrades, records, and exact checkpoint position; current-area purchases are removed.
- Persisted unique level coin IDs so checkpoint retries do not duplicate currency; intentionally replaying a level clears that level's coin claims.
- Checked the shared 0.55-second attack cooldown against Dragon Lady's 1.8-second recovery window, which allows at least three attacks per opening.
- Verification: Godot 4.7.2 import, startup, resource/progression tests, and six-level runtime smoke pass. Gamepad events and touch button handlers were simulated; physical gamepad and Android-device playtesting remain outstanding.

## Combat, lives, enemy telegraphs, and block-out mode

- Unified milk and melee attacks behind a shared 0.55-second cooldown, restored upward aim for both, and added animated charge sparks at the weapon origin.
- Added a knockback/fall/settle sequence when a life is lost. Upgrades purchased in previous areas persist; purchases from the current area are rolled back, including heart containers and combat upgrades.
- Added a three-second armor reactivation delay to armored spiders and removed armor from lunge spiders. Charger and ambusher warnings now visualize the swept damage hitbox; ambushers rise and drop vertically.
- Added collision-sized block-out visuals for player, enemies, and terrain; the mode is now disabled by default and can be toggled in Settings.
- Updated automated checks for shared cooldowns, area-purchase retention/save migration, hitbox warnings, vertical ambushes, life-loss animation, armor cooldown, and block-out rendering.
- Verification: Godot 4.7.2 editor import, main-scene startup, and all three requested headless suites pass without script errors. Godot 4.8 and interactive playtesting were unavailable.

## Save resilience, records, and audio/accessibility options

- Configured Master, Music, and SFX buses and routed procedural music/effects independently. Settings now persist separate music and SFX levels.
- Added versioned save data and a last-known-good backup with automatic fallback when the primary save is invalid; legacy saves load using defaults for new fields.
- Added per-level best time/coin/secret records and Bronze/Silver/Gold completion ranks. Silver requires at least half the coins or a secret; Gold requires at least 80% of coins and all level secrets.
- Added configurable dialogue reveal speed and text size, plus tooltips explaining assist, screen-shake, reduced-flash, and color-filter options.
- Verification: Godot 4.7.2 resource, progression/save-recovery, and six-level runtime tests pass. Android signing/device and interactive campaign checks still require local credentials and hardware.

## Boss animation and family reunion

- Replaced Dragon Lady's static concept-sheet crop with a seven-pose animated sprite strip and added a short defeat animation. Dragon Lady now has 10 HP, so Adventure difficulty requires 10 successful recovery-window hits; phase thresholds scale with boss health.
- Added original Mommy Dragon vector art to the animated kidnapping introduction and final-stage family reunion, with the reunion characters fading in sequentially.
- Remapped default dash to Left Shift and run to C, moved the player run animation onto the already-integrated atlas row, and updated the tutorial and README hints.
- Added menu music plus procedural dash, boss wind-up, boss swing, and cage-release sounds.
- Added a dynamic shop interaction hint and retained existing stage-route, boss-arena, and checkpoint behavior.
- Verification: Godot 4.7.2 project startup, level-resource/progression checks, and the six-level runtime smoke test pass, including boss-pose and reunion-scene assertions. Interactive visual playtesting remains unverified because the Godot Project Manager did not open the editor/runtime through Computer Use.

## Movement upgrades and one-time ambushes

- Changed the default jump key to Space and bumped the control layout version so old bindings reset. Up Arrow aims upward; it does not jump.
- Wind Boots unlock one midair jump; Wing Boost costs 10 Dragon Coins and unlocks held-jump gliding; Wall Grips cost 12 Dragon Coins and unlock wall clinging and wall-jump refresh.
- Added saved upgrade flags with old-save defaults, shop owned states, purchase hints, touch-control guidance, and named movement tuning values.
- Made bridge ambush triggers one-time per level/run and randomized their enemy archetype from the configured ambusher, armored, charger, and lunger list while preserving spawn count and placement.
- Repaired the empty default audio bus layout and prevented headless test runs from creating an unused audio playback stream.

## Godot 4 implementation

- Retained the uploaded project files and original artwork; added modular menu, player, enemy, projectile, and gameplay scripts/scenes.
- Added four-stage progression, story introduction, hearts, milk inventory, coin collection, shop refill interaction, enemy counts and health, Dragon Lady's ten-hit boss fight, Daddy Dragon rescue, ending, pause, retry, and checkpoint handling.
- Added keyboard and touchscreen input and run instructions.
- Added `LevelData` resources for level geometry, encounters, hazards, caches, NPCs, shops, and bosses.
- Added `EnemyArchetype` resources, coordinated spider special attacks, armor break windows, and stagger states.
- Added persistent Charged Melee, Multi-Shot Milk, and Long Dash upgrade purchases.
- Expanded all four documented areas into longer routes with platform gaps, obstacles, optional ledges, coin trails, hazards, checkpoints, and section markers. Kept the story sequence and required enemy counts from the design.
- Corrected enemy and shop world positions so milk shots, contact damage, and refill interactions align with Baby Dragon after landing.
- Added a wind-up/club/recovery cycle for Dragon Lady and required shots to land during the recovery window.

## Verification

- Reviewed the uploaded Godot project files, original asset list, and DOCX design text.
- Godot 4 executable is not available in this environment. Headless import, parsing, and play testing could not be run.
- Windows and Android runtime behavior is untested. Open and validate the package in Godot 4 before publishing.
- The four routes total 160,000 px. At 180 px/s their uninterrupted walking time is approximately 14:48, before mandatory jumps, encounters, collection, or retries. This duration has not been play-tested or measured.
- Stage 3's repeated boss shots now require the documented dodge-and-attack rhythm: Dragon Lady telegraphs a club swing, attacks nearby, and only takes hits during recovery.
- Stage 4 makes the player reach the prison passage's end before the Daddy Dragon rescue interaction and family reunion.
- Removed on-screen gameplay controls. Left/right arrows move; Z jumps, X fires milk, C interacts, and Escape pauses.
- Added direct physical-key handling for arrow movement and Z/X gameplay actions, plus an unpaused gameplay startup state, to avoid stuck input from stale settings or pause state.
- Fixed the milk projectile scene's invalid serialized vector value that stopped Godot from loading the player script.
- The DOCX gives both 20 and 10 hits for Dragon Lady; the previously confirmed requirement of 10 successful hits was followed.
- The requested skills package could not be previewed or installed: npm could not resolve registry.npmjs.org in this environment (ENOTFOUND). No skills were installed.

## Read-only audit fixes

- Removed the 5,000-world-unit projectile cutoff that prevented combat in later portions of the long levels; the lifetime bound now covers the longest route.
- Updated README statements that incorrectly said Godot was unavailable and clarified that Android touch controls/export remain incomplete.
- Godot 4.7.2 is installed. Headless scene and input-action checks were previously run on a work copy; actual hardware keyboard and Android playtests remain outstanding.


## Supplied asset integration

- Added supplied Daddy Dragon idle, walk, run, rescued, and cage art to the Level 4 rescue sequence.
- Added the combined shop-items board to Ate MJ's shop and a cropped Dragon Lady portrait from the supplied concept sheet.
- Preserved the car cutout, duplicate shop icons, full boss sheet, and preview image as unused references because no matching in-story placement is specified.
- Existing Arrow / Z / X / C / Escape controls and 10 accepted-hit boss rule are unchanged.


## Spider AI and full-length platform routes

- Reworked spider scenes as grounded physics characters with floor probes, patrol bounds, player detection, chase movement, and short hops over obstacles/nearby gaps. Preserved 3-hit/5-hit health values and collision damage.
- Applied the platform route generator across all four complete level lengths with consistent 60-unit jump gaps, stage-specific ground elevations, ledges, obstacle spacing, and platform surface caps.
- Godot 4.7.2 headless import and gameplay-scene launch both exited successfully. Full interactive difficulty tuning remains outstanding.


## Generated background continuation

- Added assets/backgrounds/forest_continuation.png, a generated horizontal continuation matched to the supplied forest background.
- Gameplay keeps the original art at each route opening and repeats the continuation tile across the remaining route, with the existing per-level tint.


- Added a second distinct matching forest continuation tile and alternated the two generated segments across routes for a longer visual variation cycle.


- Expanded the generated forest set to six distinct continuation scenes. Gameplay cycles through all six sequentially across the route before repeating.


- Lowered the full background layer to align the painted grass with the platform walking surface. Added overlapping alpha fades between the source forest image and the generated continuation tiles to soften visible seams.


- Lowered optional raised ledges from 120 to 70 units above the route so Baby Dragon can reach them with the configured jump. Added a 0.14-second jump buffer and 0.12-second coyote window to make platform jumps more forgiving.


## Platform art and movement polish

- Added generated painted grass/earth platform art and thorn hazard art under assets/backgrounds/; applied them to the route platforms and hazards.
- Rebuilt the route rhythm with mostly continuous platforms and occasional 90–108-unit gaps, staged by difficulty and kept within the jump controller's reachable range. Optional ledges remain 70 units high.
- Added ground acceleration/friction and variable jump height on top of the existing jump buffer/coyote window.
- Godot 4.7.2 headless editor import and main-project startup exited successfully; movement and the full four-stage route still need in-game playtesting.


## Plan-aligned asset and playability pass

- Added generated grass/earth platform and thorn hazard visuals, and generated chibi visual proposals for Ate MJ, Kuya Natnat, and Kuya Dion. Existing Baby Dragon, spider, Daddy Dragon, and Dragon Lady art remains in use.
- Replaced frequent short gaps with mostly continuous landings and occasional difficulty-scaled gaps; retained reachable raised ledges and route elevations across all four stages.
- Added ground acceleration/friction and variable jump height; the prior jump buffer/coyote timing remains active.
- Godot 4.7.2 headless editor import and main-project startup pass. Physical keyboard and full four-level playtesting remain to be done.

## Baby Dragon dash animation and movement

- Added a six-pose dash sprite strip based on Baby Dragon's existing hood, backpack, clothing, and milk bottle art; its visible character height is matched to idle, with poses for crouch, launch, forward dash, skid, and recovery.
- Added a Left Shift dash with a short acceleration, direction lock, eased return to normal speed, and cooldown. Gravity, jumping, collisions, shooting, and damage remain active during the dash.
- Added dash animation priority beneath hurt and above shooting, jump, walk, and idle, returning to the matching locomotion state when the dash ends.
- Verification: Godot 4.7.2 headless import and gameplay-scene launch passed. Targeted smoke checks passed for dash start/end, all six clipped frames, direction lock, jump, cooldown, idle return, pause, and hurt interruption; a follow-up verified the 252x220 atlas regions and idle scale. Physical keyboard feel still needs an interactive playtest.

## Spike grounding and jump clearance

- Anchored thorn artwork and its damage area to the platform surface; narrowed the art crop and reduced the hitbox from 136x76 to 64x50 to give a full jump clearance.
- Added a warm contrast glow and a yellow exclamation warning marker to make the spike hazard easier to recognize.
- Verification for this adjustment has not been run; it needs an interactive jump-over check in Godot.

## Spider animation and debug showcase

- Added transparent six-frame walk atlases for all five existing spider variants, including Spidion, and connected them to distance-paced animation frames in the current enemy controller.
- Added a four-pose lunge atlas for both large spider variants. Large spiders now pause and telegraph, rush toward the player, then recover; existing movement, collision, and contact damage remain in use.
- Added one labeled debug specimen of each variant near the start of Stage 1. These use the real AI and can be hit, but do not increment the documented five-spider story count. Release builds do not add the showcase.
- Verification: Godot 4.7.2 headless asset import and gameplay-scene startup passed. A temporary runtime smoke scene confirmed five debug variants, six walk frames each, large-spider telegraph/lunge/recovery and return to walking, contact damage, and no change to the story clear count. Interactive difficulty and visual feel still need a play test.

## Story intro and final-stage retry

- Added the supplied damaged vehicle cutout to the story introduction, using the design document's stated kidnapping-vehicle role.
- Dragon Lady's defeat now commits the Level 4 checkpoint at the prison entrance before the stage transition, so a retry cannot return to the mountain checkpoint.
- Verification: Godot 4.7.2 headless import and menu scene startup passed. A temporary progression smoke scene confirmed boss victory advances to Level 4 and retry loads at x=110 with hearts and milk reset. The headless dummy renderer did not provide a screenshot for visual review of the intro layout.


## Spider facing, projectile cleanup, and jump backdrop

- Spider walk sprites now face Baby Dragon while patrolling or chasing; large-spider lunge facing remains locked to the attack direction.
- Milk shots have a three-second lifetime and are removed after moving more than 64 pixels outside the viewport. Pausing freezes their timer; hit callbacks are unchanged.
- Forest continuation sprites use 1.05 vertical scale and a lower center position, extending the background above the camera at jump height while retaining the grass line alignment.
- Verification: see the current task's Godot import, gameplay smoke, facing, projectile, and background coverage checks.

## Route, shop, and sprite polish

- Shortened the four routes to 18,000, 24,000, 18,000, and 8,000 units while preserving encounter counts and moving story encounters and Dragon Lady closer to their area exits.
- Replaced Ate MJ's oversized shop board with an interaction panel that shows the coin balance and confirms the two-coin milk refill.
- Removed the small purple spider from story and debug spawns; remaining spider encounters use the green/orange small variants and existing large variants.
- Frame regions for Baby Dragon's animation sheets are now calculated from each texture's actual width, including the uneven-width jump sheet.
- Increased the background's vertical coverage while keeping its grass line aligned with the route platforms.

## Controls, damage, and character polish

- Added a Controls screen with persisted keyboard rebinding for movement, jump, firing, dash, interaction, and pause. Duplicate bindings are rejected, and defaults can be restored.
- Enemy damage removes one heart and grants temporary invulnerability without moving Baby Dragon. Spike and fall hazards relocate him to the nearest safe position, even while invulnerable.
- Added damage feedback for enemies and escape movement for Natnat and Dion after their encounters. Ate MJ's shop uses a compact purchase prompt and portrait.
- Android touch controls remain intentionally out of scope.
- Verification: Godot 4.7.2 smoke checks passed for rebinding, persistence, duplicate rejection, enemy-hit damage/invulnerability, spike relocation during and outside invulnerability, and Natnat's escape movement.

## Area art and complete player animation atlas

- Generated six themed background variants for each of the four locations from the supplied painted forest art, adding village, mountain-castle, and prison details while preserving the original art files.
- Generated matching forest, village, mountain, and prison terrain variants and integrated a compact Ate MJ stall sprite into the existing shop interaction area.
- Repacked the existing Baby Dragon idle, walk, run, jump, hurt, shoot, and dash frames into one seven-row atlas and updated player animation frame regions to use it.
- The art generator uses local Windows drawing APIs and adds no runtime dependency. The generated backdrops are stylized compositions based on supplied art, not newly hand-painted or AI-generated scenes.
- Verification: Godot 4.7.2 imported the generated assets and launched the menu and gameplay scenes successfully; per-area art selection and animation atlas contents were checked with a focused smoke test.

## Data-driven level completion

- Moved biome backgrounds, platform art/tint, authored set-piece contents, bridge-spawn tuning, hazard and coin-cache placements, boss-arena platforms, dialogue/clear messages, and next-stage IDs into the four `LevelData` resources.
- Removed level-number-specific setup branches for boss intros/defeats, spider encounter completion, rescue flow, background choice, hazard generation, and terrain palette selection.
- Added resource-defined optional coin collection objectives for Stages 1 and 2 with saved progress and rewards. Optional objectives do not gate the linear story route.
- Reconciled Dragon Lady's conflicting documentation using the detailed enemy mechanics table at that time: the boss had 20 HP. The current 10-HP/ten-hit setting is recorded in the newer boss-animation entry above.
- Verification: Godot 4.8 headless checks passed for all four level resources, data-driven set-piece/hazard counts, all four gameplay scene setups, and player landing, horizontal movement, and jump. The project still logs a parse error from the pre-existing empty `default_bus_layout.tres`; it was not changed.
