extends Node

# Persistent cache for deterministic procedural textures. The cache lives in
# the app's private user:// directory and survives normal app restarts/updates.
const CACHE_ROOT: String = "user://cache/world"
const CACHE_SCHEMA: int = 4
const TEXTURE_SIZE: int = 512

var _textures: Dictionary = {}
var _disk_cache_hits: int = 0
var _generated_textures: int = 0
var _bundled_asset_hits: int = 0
var _cache_read_failures: int = 0
var _cache_write_failures: int = 0

func get_surface_texture(cache_key: String, base_color: Color, seed_value: int, contrast: float) -> Texture2D:
	var safe_key := cache_key.validate_filename()
	if safe_key.is_empty():
		push_error("JUNTOS_CACHE: clave de textura vacía.")
		return null
	var memory_key := "%s_v%d" % [safe_key, CACHE_SCHEMA]
	if _textures.has(memory_key):
		return _textures[memory_key] as Texture2D

	var image := _load_cached_image(get_cache_file_path(safe_key))
	if image != null:
		_disk_cache_hits += 1
	else:
		image = _load_bundled_image(safe_key)
		if image != null:
			_bundled_asset_hits += 1
			_save_cached_image(image, get_cache_file_path(safe_key))
		else:
			image = generate_surface_image(base_color, seed_value, contrast)
			_generated_textures += 1
			_save_cached_image(image, get_cache_file_path(safe_key))

	# PNG stores the full-resolution image; mipmaps are rebuilt for the active
	# renderer on each launch and retained by the GPU texture for this session.
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_textures[memory_key] = texture
	return texture

func get_cache_file_path(cache_key: String) -> String:
	return "%s/%s_v%d.png" % [CACHE_ROOT, cache_key.validate_filename(), CACHE_SCHEMA]

func clear_memory_cache() -> void:
	# Intended for deterministic cache regression tests and explicit cache
	# invalidation. It never deletes the persistent files on the device.
	_textures.clear()

func get_cache_report() -> Dictionary:
	return {
		"schema": CACHE_SCHEMA,
		"memory_textures": _textures.size(),
		"disk_cache_hits": _disk_cache_hits,
		"generated_textures": _generated_textures,
		"bundled_asset_hits": _bundled_asset_hits,
		"cache_read_failures": _cache_read_failures,
		"cache_write_failures": _cache_write_failures,
		"cache_directory": CACHE_ROOT
	}

func _load_cached_image(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		_cache_read_failures += 1
		return null
	if image.get_width() != TEXTURE_SIZE or image.get_height() != TEXTURE_SIZE:
		_cache_read_failures += 1
		return null
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image

func _save_cached_image(image: Image, path: String) -> void:
	var absolute_directory := ProjectSettings.globalize_path(CACHE_ROOT)
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		_cache_write_failures += 1
		push_warning("JUNTOS_CACHE: no se pudo crear el directorio de texturas (%s)." % error_string(directory_error))
		return
	var save_error := image.save_png(path)
	if save_error != OK:
		_cache_write_failures += 1
		push_warning("JUNTOS_CACHE: no se pudo guardar una textura (%s)." % error_string(save_error))

func _load_bundled_image(cache_key: String) -> Image:
	var resource_path := "res://assets/generated/%s_surface.png" % cache_key
	if not ResourceLoader.exists(resource_path):
		return null
	var texture := ResourceLoader.load(resource_path) as Texture2D
	if texture == null:
		return null
	var image := texture.get_image()
	if image == null or image.is_empty():
		return null
	if image.get_width() != TEXTURE_SIZE or image.get_height() != TEXTURE_SIZE:
		return null
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image

func generate_surface_image(base_color: Color, seed_value: int, contrast: float) -> Image:
	# Deterministic seamless layered noise. The first launch generates the PNG;
	# later launches read the same pixels from private app storage.
	var broad_noise := FastNoiseLite.new()
	broad_noise.seed = seed_value
	broad_noise.frequency = 0.0105
	broad_noise.fractal_octaves = 5
	broad_noise.fractal_gain = 0.52
	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = seed_value + 19
	detail_noise.frequency = 0.057
	detail_noise.fractal_octaves = 3
	var grain_noise := FastNoiseLite.new()
	grain_noise.seed = seed_value + 41
	grain_noise.frequency = 0.39
	var broad_image := broad_noise.get_seamless_image(TEXTURE_SIZE, TEXTURE_SIZE, false, false, 0.18, true)
	var detail_image := detail_noise.get_seamless_image(TEXTURE_SIZE, TEXTURE_SIZE, false, false, 0.18, true)
	var micro_noise := FastNoiseLite.new()
	micro_noise.seed = seed_value + 73
	micro_noise.frequency = 0.94
	var grain_image := grain_noise.get_seamless_image(TEXTURE_SIZE, TEXTURE_SIZE, false, false, 0.18, true)
	var micro_image := micro_noise.get_seamless_image(TEXTURE_SIZE, TEXTURE_SIZE, false, false, 0.18, true)
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	for y in range(TEXTURE_SIZE):
		for x in range(TEXTURE_SIZE):
			var broad := broad_image.get_pixel(x, y).r - 0.5
			var detail := detail_image.get_pixel(x, y).r - 0.5
			var grain := grain_image.get_pixel(x, y).r
			var micro := micro_image.get_pixel(x, y).r - 0.5
			# Keep broad soil colour variation, but add finer granular detail so
			# the ground does not smear into large blurry patches at mobile distance.
			var variation := broad * 0.32 + detail * 0.32 + (grain - 0.5) * 0.24 + micro * 0.12
			var shade := clampf(0.94 + variation * (1.0 + contrast), 0.56, 1.30)
			var fleck := 1.0
			if grain > 0.86 and detail > -0.025:
				fleck = 0.74
			elif grain < 0.08 and broad < 0.0:
				fleck = 1.12
			elif grain > 0.67 and micro > 0.42:
				fleck = 1.045
			var rgb := base_color * (shade * fleck)
			image.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, 1.0))
	return image
