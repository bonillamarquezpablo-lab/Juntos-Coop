extends Node

const SAVE_PATH: String = "user://juntos_profile.cfg"
const SCHEMA_VERSION: int = 1
const DEFAULT_LEVEL_ID: String = "forest_trial_01"
const DEFAULT_CHECKPOINT_POSITION: Vector3 = Vector3(0.0, 0.0, 2.0)

const DEFAULT_SETTINGS: Dictionary = {
	"movement_sensitivity": 1.0,
	"camera_response": 9.0
}

var _settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)
var _levels: Dictionary = {}
var _last_played_level_id: String = DEFAULT_LEVEL_ID
var _world_discoveries: Array[String] = []

func _ready() -> void:
	load_profile()

func load_profile() -> void:
	var config := ConfigFile.new()
	var error: Error = config.load(SAVE_PATH)
	if error == OK:
		var loaded_settings: Variant = config.get_value("profile", "settings", {})
		if typeof(loaded_settings) == TYPE_DICTIONARY:
			for key: String in DEFAULT_SETTINGS:
				_settings[key] = loaded_settings.get(key, DEFAULT_SETTINGS[key])
		var loaded_levels: Variant = config.get_value("profile", "levels", {})
		if typeof(loaded_levels) == TYPE_DICTIONARY:
			_levels = loaded_levels
		_last_played_level_id = String(config.get_value("profile", "last_played_level_id", DEFAULT_LEVEL_ID))
		var loaded_discoveries: Variant = config.get_value("world", "discoveries", [])
		_world_discoveries.clear()
		if typeof(loaded_discoveries) == TYPE_ARRAY:
			for discovery_value: Variant in loaded_discoveries:
				var discovery_id := String(discovery_value).strip_edges()
				if not discovery_id.is_empty() and not _world_discoveries.has(discovery_id):
					_world_discoveries.append(discovery_id)
		_world_discoveries.sort()
	elif error != ERR_FILE_NOT_FOUND:
		push_warning("Juntos: no se pudo leer el perfil guardado (%s)." % error_string(error))
	_apply_settings()

func save_profile() -> Error:
	var config := ConfigFile.new()
	config.set_value("profile", "schema_version", SCHEMA_VERSION)
	config.set_value("profile", "settings", _settings)
	config.set_value("profile", "levels", _levels)
	config.set_value("profile", "last_played_level_id", _last_played_level_id)
	config.set_value("world", "discoveries", _world_discoveries)
	var error: Error = config.save(SAVE_PATH)
	if error != OK:
		push_warning("Juntos: no se pudo guardar el perfil (%s)." % error_string(error))
	return error

func get_world_discoveries() -> Array[String]:
	return _world_discoveries.duplicate()

func record_world_discovery(discovery_id: String) -> bool:
	var safe_id := discovery_id.strip_edges()
	if safe_id.is_empty() or _world_discoveries.has(safe_id):
		return false
	_world_discoveries.append(safe_id)
	_world_discoveries.sort()
	save_profile()
	return true

func has_world_discovery(discovery_id: String) -> bool:
	return _world_discoveries.has(discovery_id)

func get_setting(key: String, fallback: Variant = null) -> Variant:
	return _settings.get(key, fallback)

func set_setting(key: String, value: Variant) -> void:
	match key:
		"movement_sensitivity":
			_settings[key] = clampf(float(value), 0.65, 1.25)
		"camera_response":
			_settings[key] = clampf(float(value), 4.0, 14.0)
		_:
			return
	_apply_settings()
	save_profile()

func _apply_settings() -> void:
	_settings["movement_sensitivity"] = clampf(float(_settings.get("movement_sensitivity", 1.0)), 0.65, 1.25)
	_settings["camera_response"] = clampf(float(_settings.get("camera_response", 9.0)), 4.0, 14.0)

func _default_level_state() -> Dictionary:
	return {
		"started": false,
		"completed": false,
		"attempts": 0,
		"completions": 0,
		"checkpoint_id": 0,
		"checkpoint_position": DEFAULT_CHECKPOINT_POSITION,
		"collectibles": [],
		"inventory": {},
		"picked_items": [],
		"score_points": 0,
		"score_pickups": [],
		"last_time_seconds": 0.0,
		"elapsed_seconds": 0.0,
		"best_time_seconds": 0.0,
		"best_collectibles": 0
	}

func _level_state(level_id: String) -> Dictionary:
	if not _levels.has(level_id) or typeof(_levels[level_id]) != TYPE_DICTIONARY:
		_levels[level_id] = _default_level_state()
	var state: Dictionary = _levels[level_id]
	var defaults := _default_level_state()
	for key: String in defaults:
		if not state.has(key):
			state[key] = defaults[key]
	_levels[level_id] = state
	return state

func get_level_progress(level_id: String = DEFAULT_LEVEL_ID) -> Dictionary:
	return _level_state(level_id).duplicate(true)

func has_saved_run(level_id: String = DEFAULT_LEVEL_ID) -> bool:
	var state := _level_state(level_id)
	return bool(state.get("started", false)) and not bool(state.get("completed", false))

func get_resumable_level_id() -> String:
	if has_saved_run(_last_played_level_id):
		return _last_played_level_id
	if has_saved_run(DEFAULT_LEVEL_ID):
		return DEFAULT_LEVEL_ID
	for level_value: Variant in _levels.keys():
		var candidate_id := String(level_value)
		if has_saved_run(candidate_id):
			return candidate_id
	return ""

func has_resumable_run() -> bool:
	return not get_resumable_level_id().is_empty()

func activate_saved_run(level_id: String) -> bool:
	# Select an existing in-progress save as the current adventure without
	# resetting its collectibles, inventory, checkpoint or elapsed time.
	if not has_saved_run(level_id):
		return false
	_last_played_level_id = level_id
	save_profile()
	return true

func begin_new_run(level_id: String = DEFAULT_LEVEL_ID) -> void:
	_last_played_level_id = level_id
	var state := _level_state(level_id)
	state["started"] = true
	state["completed"] = false
	state["attempts"] = int(state.get("attempts", 0)) + 1
	state["checkpoint_id"] = 0
	state["checkpoint_position"] = DEFAULT_CHECKPOINT_POSITION
	state["collectibles"] = []
	state["inventory"] = {}
	state["picked_items"] = []
	state["score_points"] = 0
	state["score_pickups"] = []
	state["last_time_seconds"] = 0.0
	state["elapsed_seconds"] = 0.0
	_levels[level_id] = state
	save_profile()

func get_checkpoint_id(level_id: String = DEFAULT_LEVEL_ID) -> int:
	return int(_level_state(level_id).get("checkpoint_id", 0))

func get_checkpoint_position(level_id: String = DEFAULT_LEVEL_ID) -> Vector3:
	var value: Variant = _level_state(level_id).get("checkpoint_position", DEFAULT_CHECKPOINT_POSITION)
	return value if value is Vector3 else DEFAULT_CHECKPOINT_POSITION

func record_checkpoint(checkpoint_id: int, position: Vector3, level_id: String = DEFAULT_LEVEL_ID) -> bool:
	var state := _level_state(level_id)
	if checkpoint_id <= int(state.get("checkpoint_id", 0)):
		return false
	state["started"] = true
	state["checkpoint_id"] = checkpoint_id
	state["checkpoint_position"] = position
	_levels[level_id] = state
	save_profile()
	return true

func save_checkpoint_position(checkpoint_id: int, position: Vector3, level_id: String = DEFAULT_LEVEL_ID) -> void:
	# Exploration mode reuses its single safe checkpoint as an autosaved return
	# position. Unlike record_checkpoint(), this method intentionally updates
	# the position even when the checkpoint ID remains the same.
	var state := _level_state(level_id)
	state["started"] = true
	state["checkpoint_id"] = maxi(checkpoint_id, 0)
	state["checkpoint_position"] = position
	_levels[level_id] = state
	save_profile()

func get_collected_ids(level_id: String = DEFAULT_LEVEL_ID) -> Array[int]:
	var result: Array[int] = []
	var values: Variant = _level_state(level_id).get("collectibles", [])
	if typeof(values) == TYPE_ARRAY:
		for value: Variant in values:
			result.append(int(value))
	return result

func record_collectible(collectible_id: int, level_id: String = DEFAULT_LEVEL_ID) -> bool:
	var state := _level_state(level_id)
	var values: Array = state.get("collectibles", [])
	if values.has(collectible_id):
		return false
	values.append(collectible_id)
	values.sort()
	state["collectibles"] = values
	state["started"] = true
	_levels[level_id] = state
	save_profile()
	return true

func get_collected_pickup_ids(level_id: String = DEFAULT_LEVEL_ID) -> Array[int]:
	var result: Array[int] = []
	var values: Variant = _level_state(level_id).get("picked_items", [])
	if typeof(values) == TYPE_ARRAY:
		for value: Variant in values:
			result.append(int(value))
	return result

func record_item_pickup(pickup_id: int, level_id: String = DEFAULT_LEVEL_ID) -> bool:
	var state := _level_state(level_id)
	var values: Array = state.get("picked_items", [])
	if values.has(pickup_id):
		return false
	values.append(pickup_id)
	values.sort()
	state["picked_items"] = values
	_levels[level_id] = state
	save_profile()
	return true

func get_score_points(level_id: String = DEFAULT_LEVEL_ID) -> int:
	return maxi(int(_level_state(level_id).get("score_points", 0)), 0)

func get_collected_score_pickup_ids(level_id: String = DEFAULT_LEVEL_ID) -> Array[int]:
	var result: Array[int] = []
	var values: Variant = _level_state(level_id).get("score_pickups", [])
	if typeof(values) == TYPE_ARRAY:
		for value: Variant in values:
			result.append(int(value))
	return result

func record_score_pickup(pickup_id: int, points: int, level_id: String = DEFAULT_LEVEL_ID) -> int:
	var state := _level_state(level_id)
	var values: Array = state.get("score_pickups", [])
	if values.has(pickup_id):
		return maxi(int(state.get("score_points", 0)), 0)
	values.append(pickup_id)
	values.sort()
	state["score_pickups"] = values
	state["score_points"] = maxi(int(state.get("score_points", 0)), 0) + maxi(points, 0)
	state["started"] = true
	_levels[level_id] = state
	save_profile()
	return int(state["score_points"])

func restore_score_state(points: int, pickup_ids: Array[int], level_id: String = DEFAULT_LEVEL_ID) -> void:
	var state := _level_state(level_id)
	var safe_ids: Array[int] = pickup_ids.duplicate()
	safe_ids.sort()
	state["score_points"] = maxi(points, 0)
	state["score_pickups"] = safe_ids
	_levels[level_id] = state
	save_profile()

func get_inventory_snapshot(level_id: String = DEFAULT_LEVEL_ID) -> Dictionary:
	var snapshot: Variant = _level_state(level_id).get("inventory", {})
	return snapshot.duplicate(true) if typeof(snapshot) == TYPE_DICTIONARY else {}

func set_inventory_item_count(item_id: StringName, quantity: int, level_id: String = DEFAULT_LEVEL_ID) -> void:
	var state := _level_state(level_id)
	var inventory: Dictionary = state.get("inventory", {})
	if quantity <= 0:
		inventory.erase(String(item_id))
	else:
		inventory[String(item_id)] = quantity
	state["inventory"] = inventory
	_levels[level_id] = state
	save_profile()

func get_elapsed_seconds(level_id: String = DEFAULT_LEVEL_ID) -> float:
	return maxf(float(_level_state(level_id).get("elapsed_seconds", 0.0)), 0.0)

func save_elapsed_seconds(elapsed_seconds: float, level_id: String = DEFAULT_LEVEL_ID) -> void:
	var state := _level_state(level_id)
	if not bool(state.get("started", false)) or bool(state.get("completed", false)):
		return
	state["elapsed_seconds"] = maxf(elapsed_seconds, float(state.get("elapsed_seconds", 0.0)))
	_levels[level_id] = state
	save_profile()

func complete_level(
	elapsed_seconds: float,
	collectibles_found: int,
	level_id: String = DEFAULT_LEVEL_ID
) -> Dictionary:
	var state := _level_state(level_id)
	if bool(state.get("completed", false)):
		return state.duplicate(true)
	var safe_time := maxf(elapsed_seconds, 0.0)
	var previous_best := float(state.get("best_time_seconds", 0.0))
	state["started"] = false
	state["completed"] = true
	state["completions"] = int(state.get("completions", 0)) + 1
	state["last_time_seconds"] = safe_time
	if previous_best <= 0.0 or safe_time < previous_best:
		state["best_time_seconds"] = safe_time
	state["best_collectibles"] = maxi(int(state.get("best_collectibles", 0)), collectibles_found)
	_levels[level_id] = state
	save_profile()
	return state.duplicate(true)

func clear_level_progress(level_id: String = DEFAULT_LEVEL_ID) -> void:
	_levels.erase(level_id)
	if _last_played_level_id == level_id:
		_last_played_level_id = DEFAULT_LEVEL_ID
	save_profile()
