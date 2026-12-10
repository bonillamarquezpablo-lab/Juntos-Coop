extends SceneTree

const CACHE_SCRIPT = preload("res://scripts/core/world_asset_cache.gd")

func _initialize() -> void:
	var output_directory := ProjectSettings.globalize_path("res://assets/generated")
	var directory_error := DirAccess.make_dir_recursive_absolute(output_directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		push_error("JUNTOS_ASSET_BUILD: no se pudo crear el directorio de recursos.")
		quit(1)
		return

	var cache = CACHE_SCRIPT.new()
	var generated := [
		{
			"key": "ground",
			"color": Color("#e0dbc9"),
			"seed": 20261209,
			"contrast": 0.30
		},
		{
			"key": "path",
			"color": Color("#ead8bd"),
			"seed": 20261211,
			"contrast": 0.25
		}
	]
	for surface: Dictionary in generated:
		var image: Image = cache.generate_surface_image(
			surface["color"],
			int(surface["seed"]),
			float(surface["contrast"])
		)
		var output_path := "%s/%s_surface.png" % [output_directory, surface["key"]]
		var save_error := image.save_png(output_path)
		if save_error != OK:
			push_error("JUNTOS_ASSET_BUILD: no se pudo generar %s (%s)." % [surface["key"], error_string(save_error)])
			cache.free()
			quit(1)
			return
		print("JUNTOS_ASSET_BUILD: %s_surface.png (%d x %d)" % [surface["key"], image.get_width(), image.get_height()])
	cache.free()
	print("JUNTOS_ASSET_BUILD: recursos de terreno incluidos y listos para importar.")
	quit(0)
