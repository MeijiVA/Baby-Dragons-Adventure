extends SceneTree
## Throwaway: re-renders the listed textures as chunky pixel art. Originals are
## backed up under %TEMP%/art_backup by the caller.

const FILES := [
	"res://assets/backgrounds/tree_scenery_sheet.png",
	"res://assets/generated/backgrounds/world_platform_tiles-20261216-224430-119740041.png",
	"res://assets/generated/backgrounds/five_cartoon_platform_terrain_tiles.png",
]
const BLOCK := 6


func _init() -> void:
	for path in FILES:
		var abs_path := ProjectSettings.globalize_path(path)
		var image := Image.load_from_file(abs_path)
		if image == null or image.is_empty():
			print("PIXEL skip ", path)
			continue
		var width := image.get_width()
		var height := image.get_height()
		var small := image.duplicate() as Image
		small.resize(maxi(width / BLOCK, 1), maxi(height / BLOCK, 1), Image.INTERPOLATE_NEAREST)
		small.resize(width, height, Image.INTERPOLATE_NEAREST)
		small.save_png(abs_path)
		print("PIXEL done ", path, " ", width, "x", height, " block=", BLOCK)
	quit()
