extends Node

# Persistent cache for generated resources. It lives inside the app's private
# user:// directory and is independent from profile/progression save data.
const CACHE_DIRECTORY: String = "user://juntos_cache"
const CACHE_SCHEMA_VERSION: int = 1
const MIN_CACHED_TEXTURE_SIZE: int = 128

var _stats: Dictionary = {
	"hits": 0,
	"misses": 0,
	"writes": 0,
	"write_failures": 0,
	"invalid_entries": 0
}

func _ready() -> void:
	var absolute_directory := ProjectSettings.globalize_path(CACHE_DIRECTORY)
	var error := DirAccess.make_dir_recursive_absolute(absolute_directory)
	if error != OK and error != ERR_ALREADY_EXISTS:
		push_warning("Juntos: no se pudo preparar la caché local (%s)." % error_string(error))


func load_or_build_texture(cache_key: String, builder: Callable) -> Texture2D:
	var safe_key := _safe_key(cache_key)
	if safe_key.is_empty() or not builder.is_valid():
		push_warning("Juntos: clave o generador de textura no válido; se omite la caché.")
		return builder.call() as Texture2D if builder.is_valid() else null

	var cache_path := "%s/%s_v%d.res" % [CACHE_DIRECTORY, safe_key, CACHE_SCHEMA_VERSION]
	if FileAccess.file_exists(cache_path):
		var cached_resource := ResourceLoader.load(cache_path, "Texture2D", ResourceLoader.CACHE_MODE_REUSE)
		var cached_texture := cached_resource as Texture2D
		if is_instance_valid(cached_texture) and cached_texture.get_width() >= MIN_CACHED_TEXTURE_SIZE and cached_texture.get_height() >= MIN_CACHED_TEXTURE_SIZE:
			_stats["hits"] = int(_stats["hits"]) + 1
			return cached_texture
		_stats["invalid_entries"] = int(_stats["invalid_entries"]) + 1

	_stats["misses"] = int(_stats["misses"]) + 1
	var generated_texture := builder.call() as Texture2D
	if not is_instance_valid(generated_texture):
		push_warning("Juntos: el generador no devolvió una textura válida para '%s'." % safe_key)
		return null

	var save_error := ResourceSaver.save(generated_texture, cache_path)
	if save_error == OK:
		_stats["writes"] = int(_stats["writes"]) + 1
	else:
		_stats["write_failures"] = int(_stats["write_failures"]) + 1
		push_warning("Juntos: no se pudo guardar la textura '%s' en caché (%s)." % [safe_key, error_string(save_error)])
	return generated_texture


func get_cache_stats() -> Dictionary:
	return _stats.duplicate(true)


func get_cache_directory_path() -> String:
	return ProjectSettings.globalize_path(CACHE_DIRECTORY)


func _safe_key(value: String) -> String:
	var candidate := value.strip_edges().to_lower()
	if candidate.is_empty():
		return ""
	for index in range(candidate.length()):
		var character_code := candidate.unicode_at(index)
		var allowed := (character_code >= 48 and character_code <= 57) or (character_code >= 97 and character_code <= 122) or character_code == 45 or character_code == 95
		if not allowed:
			return ""
	return candidate
