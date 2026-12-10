extends Node

# Persistent cache for generated resources. It lives inside the app's private
# user:// directory and is independent from profile/progression save data.
const CACHE_DIRECTORY: String = "user://juntos_cache"
const CACHE_SCHEMA_VERSION: int = 1
const MIN_CACHED_TEXTURE_SIZE: int = 128
const WORLD_SNAPSHOT_PATH: String = "user://juntos_cache/world_snapshot_v1.scn"

var _stats: Dictionary = {
	"hits": 0,
	"misses": 0,
	"writes": 0,
	"write_failures": 0,
	"invalid_entries": 0,
	"world_snapshot_loads": 0,
	"world_snapshot_saves": 0,
	"world_snapshot_failures": 0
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
		return null

	var cache_path := "%s/%s_v%d.png" % [CACHE_DIRECTORY, safe_key, CACHE_SCHEMA_VERSION]
	if FileAccess.file_exists(cache_path):
		var cached_image := Image.new()
		var load_error := cached_image.load(cache_path)
		if load_error == OK and not cached_image.is_empty() and cached_image.get_width() >= MIN_CACHED_TEXTURE_SIZE and cached_image.get_height() >= MIN_CACHED_TEXTURE_SIZE:
			cached_image.generate_mipmaps()
			_stats["hits"] = int(_stats["hits"]) + 1
			return ImageTexture.create_from_image(cached_image)
		_stats["invalid_entries"] = int(_stats["invalid_entries"]) + 1

	_stats["misses"] = int(_stats["misses"]) + 1
	var generated_texture := builder.call() as Texture2D
	if not is_instance_valid(generated_texture):
		push_warning("Juntos: el generador no devolvió una textura válida para '%s'." % safe_key)
		return null

	var generated_image := generated_texture.get_image()
	if is_instance_valid(generated_image) and not generated_image.is_empty():
		var save_error := generated_image.save_png(cache_path)
		if save_error == OK:
			_stats["writes"] = int(_stats["writes"]) + 1
		else:
			_stats["write_failures"] = int(_stats["write_failures"]) + 1
			push_warning("Juntos: no se pudo guardar la textura '%s' en caché (%s)." % [safe_key, error_string(save_error)])
	else:
		_stats["write_failures"] = int(_stats["write_failures"]) + 1
		push_warning("Juntos: no se pudo extraer la imagen de la textura '%s' para guardarla." % safe_key)
	return generated_texture


func load_world_snapshot() -> PackedScene:
	if not FileAccess.file_exists(WORLD_SNAPSHOT_PATH):
		return null
	var snapshot := ResourceLoader.load(WORLD_SNAPSHOT_PATH, "PackedScene", ResourceLoader.CACHE_MODE_REUSE) as PackedScene
	if not is_instance_valid(snapshot):
		_stats["world_snapshot_failures"] = int(_stats["world_snapshot_failures"]) + 1
		push_warning("Juntos: la copia local del mundo no se pudo abrir; se reconstruirá.")
		return null
	_stats["world_snapshot_loads"] = int(_stats["world_snapshot_loads"]) + 1
	return snapshot


func save_world_snapshot(snapshot: PackedScene) -> bool:
	if not is_instance_valid(snapshot):
		_stats["world_snapshot_failures"] = int(_stats["world_snapshot_failures"]) + 1
		return false
	var temporary_path := "user://juntos_cache/world_snapshot_v1.tmp.scn"
	var save_error := ResourceSaver.save(snapshot, temporary_path, ResourceSaver.FLAG_COMPRESS)
	if save_error != OK:
		_stats["world_snapshot_failures"] = int(_stats["world_snapshot_failures"]) + 1
		push_warning("Juntos: no se pudo guardar la copia del mundo (%s)." % error_string(save_error))
		return false
	var absolute_temporary := ProjectSettings.globalize_path(temporary_path)
	var absolute_destination := ProjectSettings.globalize_path(WORLD_SNAPSHOT_PATH)
	if FileAccess.file_exists(WORLD_SNAPSHOT_PATH):
		var remove_error := DirAccess.remove_absolute(absolute_destination)
		if remove_error != OK:
			_stats["world_snapshot_failures"] = int(_stats["world_snapshot_failures"]) + 1
			push_warning("Juntos: no se pudo reemplazar la copia anterior del mundo (%s)." % error_string(remove_error))
			return false
	var rename_error := DirAccess.rename_absolute(absolute_temporary, absolute_destination)
	if rename_error != OK:
		_stats["world_snapshot_failures"] = int(_stats["world_snapshot_failures"]) + 1
		push_warning("Juntos: no se pudo activar la copia guardada del mundo (%s)." % error_string(rename_error))
		return false
	_stats["world_snapshot_saves"] = int(_stats["world_snapshot_saves"]) + 1
	return true


func has_world_snapshot() -> bool:
	return FileAccess.file_exists(WORLD_SNAPSHOT_PATH)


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
