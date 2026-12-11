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
			"color": Color("#796447"),
			"seed": 20261240,
			"contrast": 0.88
		},
		{
			"key": "path",
			"color": Color("#8e7756"),
			"seed": 20261241,
			"contrast": 0.92
		},
		{
			"key": "forest_floor",
			"color": Color("#5c764c"),
			"seed": 20261220,
			"contrast": 0.48
		},
		{
			"key": "mountain_rock",
			"color": Color("#8b8e88"),
			"seed": 20261221,
			"contrast": 0.48
		},
		{
			"key": "shore_sand",
			"color": Color("#d8c49b"),
			"seed": 20261222,
			"contrast": 0.34
		},
		{
			"key": "cave_rock",
			"color": Color("#414e4e"),
			"seed": 20261223,
			"contrast": 0.52
		},
		{
			"key": "wood_bark",
			"color": Color("#76563b"),
			"seed": 20261258,
			"contrast": 0.66
		},
		{
			"key": "stone",
			"color": Color("#9aa3a3"),
			"seed": 20261219,
			"contrast": 0.42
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
