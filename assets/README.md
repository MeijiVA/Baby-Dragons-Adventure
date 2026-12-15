# Added art integration

- `characters/Daddy_Dragon_*_SpriteStrip.png` are the supplied idle, walk, run, and rescued animations used by Level 4 after Daddy Dragon is released.
- `characters/Four-Frame Chibi Cage Expressions.png` supplies the prison cage visual used in Level 4.
- `ui/Baby_Dragons_Game_Shop_Items.png` is displayed at Ate MJ's existing two-coin refill stop.
- `characters/dragon_lady_animation_strip.svg` is an original seven-pose sprite strip for Dragon Lady: idle, two walk poses, telegraph, strike, hurt, and defeat.
- `characters/mommy_dragon_animation_strip.svg` is an original four-pose sprite strip used by the story introduction and final family reunion.
- `reference/Dragon Lady Final Boss Concept Sheet.png` is preserved as a reference and is no longer used as the boss actor's static portrait.
- `reference/Damaged White Suzuki Car Cutout.png` is shown in the story introduction as the vehicle used in Daddy Dragon's kidnapping, as noted in the design document. The shop-icon duplicate and `Daddy_Dragon_Sprite_Preview.jpg` remain preserved as references.

- `backgrounds/grass_earth_platform.png` is the generated grass-and-earth artwork used by the route's actual collision platforms. The same shared asset is tinted per stage.
- `backgrounds/forest_thorns.png` is the generated spike hazard artwork. Its damage behavior remains the existing one-heart hazard.
- characters/story_npcs.png contains generated visual proposals for Ate MJ, Kuya Natnat, and Kuya Dion, shown at the existing shop/area markers. The design document did not specify their exact appearance; no new story behavior is added for them.

## Area art generated from supplied assets

- `backgrounds/areas/natnat_forest_01.jpg` through `_06.jpg`, `dion_village_01.jpg` through `_06.jpg`, `dragon_lady_mountain_castle_01.jpg` through `_06.jpg`, and `daddys_castle_prison_01.jpg` through `_06.jpg` are the four level backdrop sets. The village and mountain-castle sets now use neutral gray forest scenery without houses, walls, castles, or other landmark silhouettes.
- `backgrounds/areas/forest_grass_earth.png`, `village_grass_earth.png`, `mountain_stone_earth.png`, and `prison_stone_floor.png` provide matching platform palettes and textures.
- `characters/ate_mj_shop_stall.png` is the compact in-world shop sprite shown beside Ate MJ's existing character sprite.
- `characters/baby_dragon_all_animations.png` combines the supplied idle, walk, run, jump, hurt, shoot, and dash strips into one atlas (one animation per row). The source animation art is preserved and repacked without inventing frames.
- These assets are generated locally by `tools/WorldArtGenerator.cs`; run `tools/generate_area_art.cmd` on Windows. The original source images are unchanged.

