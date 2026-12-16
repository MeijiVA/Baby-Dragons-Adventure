extends SceneTree
## Throwaway: runs level_builder's real tree_textures() and writes the results
## so they can be looked at outside the game.

const LB := preload("res://level_builder.gd")


func _init() -> void:
	var textures := LB.tree_textures()
	print("TREE count=", textures.size())
	for index in range(textures.size()):
		var img := textures[index].get_image()
		var out := "C:/Users/MeijiVA/AppData/Local/Temp/tree_%d.png" % index
		img.save_png(out)
		print("TREE side=", index, " size=", img.get_size())
	quit()
