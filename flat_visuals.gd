extends RefCounted

## Flat-shape rendering palette.
##
## The game never displays a texture: every actor, prop, surface and menu
## portrait is drawn as a solid coloured shape. Colours are grouped by
## gameplay role so each kind of thing reads differently at a glance.
## Shapes are sized from the collision shape or the visual bounds the artwork
## used to occupy, so silhouettes still match the hitboxes.

const PLAYER := Color(0.24, 0.78, 0.92, 1.0)
const PLAYER_DETAIL := Color(0.86, 0.97, 1.0, 1.0)
const ENEMY := Color(0.90, 0.36, 0.17, 1.0)
const ENEMY_AMBUSHER := Color(0.58, 0.28, 0.80, 1.0)
const ENEMY_ARMORED := Color(0.74, 0.46, 0.18, 1.0)
const ENEMY_FLYER := Color(0.62, 0.91, 1.0, 1.0)
const BOSS := Color(0.85, 0.16, 0.42, 1.0)
const NPC := Color(0.36, 0.80, 0.45, 1.0)
const PROJECTILE := Color(1.0, 0.95, 0.72, 1.0)
const ENEMY_PROJECTILE := Color(0.78, 0.94, 1.0, 0.92)
const PICKUP := Color(1.0, 0.78, 0.12, 1.0)
const PICKUP_SECRET := Color(0.25, 0.88, 1.0, 1.0)
const HAZARD := Color(1.0, 0.16, 0.12, 0.82)
const HAZARD_INACTIVE := Color(0.45, 0.55, 0.68, 0.48)
const TERRAIN := Color(0.45, 0.38, 0.31, 1.0)
const TERRAIN_EDGE := Color(0.58, 0.50, 0.40, 1.0)
## One-way PLATFORM surfaces read cool blue so they cannot be mistaken for the
## solid WALL terrain that shares the same shape.
const PLATFORM := Color(0.26, 0.40, 0.52, 1.0)
const PLATFORM_EDGE := Color(0.48, 0.72, 0.88, 1.0)
const OBSTACLE := Color(0.34, 0.29, 0.25, 1.0)
const PROP := Color(0.55, 0.52, 0.62, 1.0)
const CAGE := Color(0.62, 0.62, 0.70, 1.0)
const BACKGROUND := Color(0.17, 0.25, 0.30, 1.0)
const BACKGROUND_FAR := Color(0.23, 0.33, 0.39, 1.0)

## Contact-damage / trigger volumes stay faint so they read as an overlay.
const CONTACT_ALPHA := 0.16
const WARNING_ALPHA := 0.32


static func rect_points(size: Vector2, origin := Vector2.ZERO) -> PackedVector2Array:
	return PackedVector2Array([
		origin,
		origin + Vector2(size.x, 0.0),
		origin + size,
		origin + Vector2(0.0, size.y)
	])


static func color_for(role: StringName) -> Color:
	match role:
		&"player":
			return PLAYER
		&"ambusher":
			return ENEMY_AMBUSHER
		&"armored":
			return ENEMY_ARMORED
		&"flyer":
			return ENEMY_FLYER
		&"boss":
			return BOSS
		&"npc":
			return NPC
		&"projectile":
			return PROJECTILE
		&"enemy_projectile":
			return ENEMY_PROJECTILE
		&"pickup":
			return PICKUP
		&"secret":
			return PICKUP_SECRET
		&"hazard":
			return HAZARD
		&"terrain":
			return TERRAIN
		&"platform":
			return PLATFORM
		&"obstacle":
			return OBSTACLE
		&"prop":
			return PROP
		&"cage":
			return CAGE
		&"background":
			return BACKGROUND
		_:
			return ENEMY
