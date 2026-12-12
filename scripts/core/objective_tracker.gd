extends Node

signal objectives_changed(objectives: Array)

const OBJECTIVE_ORDER_COOP: Array[StringName] = [&"activate_gate", &"collect_memories", &"reach_finish"]
const OBJECTIVE_ORDER_SOLO: Array[StringName] = [&"collect_memories", &"reach_finish"]
const OBJECTIVE_ORDER_EXPLORATION: Array[StringName] = [&"discover_world"]

var _objectives: Dictionary = {}
var _objective_order: Array[StringName] = []

func begin_level(cooperative: bool, collectible_target: int) -> void:
	var safe_target := maxi(collectible_target, 1)
	_objective_order = OBJECTIVE_ORDER_COOP.duplicate() if cooperative else OBJECTIVE_ORDER_SOLO.duplicate()
	_objectives = {
		"activate_gate": {
			"id": &"activate_gate",
			"title": "Abre el paso",
			"description": "Los dos jugadores deben activar los pulsadores.",
			"progress": 0,
			"target": 1,
			"completed": not cooperative
		},
		"collect_memories": {
			"id": &"collect_memories",
			"title": "Recupera los recuerdos",
			"description": "Encuentra los recuerdos repartidos por el camino.",
			"progress": 0,
			"target": safe_target,
			"completed": false
		},
		"reach_finish": {
			"id": &"reach_finish",
			"title": "Alcanza la meta",
			"description": "Llega a la salida para completar el recorrido.",
			"progress": 0,
			"target": 1,
			"completed": false
		}
	}
	_emit_changed()

func begin_exploration(discoveries_found: int, discovery_target: int) -> void:
	var safe_target := maxi(discovery_target, 1)
	_objective_order = OBJECTIVE_ORDER_EXPLORATION.duplicate()
	_objectives = {
		"discover_world": {
			"id": &"discover_world",
			"title": "Explora el mundo",
			"description": "Descubre lugares en las cinco regiones y encuentra el tablón para elegir expediciones.",
			"progress": clampi(discoveries_found, 0, safe_target),
			"target": safe_target,
			"completed": discoveries_found >= safe_target
		}
	}
	_emit_changed()

func set_objective_copy(objective_id: StringName, title: String, description: String) -> void:
	var key := String(objective_id)
	if not _objectives.has(key):
		return
	var state: Dictionary = _objectives[key]
	state["title"] = title
	state["description"] = description
	_objectives[key] = state
	_emit_changed()

func reset() -> void:
	_objectives.clear()
	_objective_order.clear()
	_emit_changed()

func set_progress(objective_id: StringName, progress: int) -> void:
	var key := String(objective_id)
	if not _objectives.has(key):
		return
	var state: Dictionary = _objectives[key]
	var target := maxi(int(state.get("target", 1)), 1)
	state["progress"] = clampi(progress, 0, target)
	state["completed"] = int(state["progress"]) >= target
	_objectives[key] = state
	_emit_changed()

func set_completed(objective_id: StringName, completed: bool = true) -> void:
	var key := String(objective_id)
	if not _objectives.has(key):
		return
	var state: Dictionary = _objectives[key]
	var target := maxi(int(state.get("target", 1)), 1)
	state["completed"] = completed
	state["progress"] = target if completed else mini(int(state.get("progress", 0)), target - 1)
	_objectives[key] = state
	_emit_changed()

func restore_progress(collectibles_found: int, gate_open: bool, level_complete: bool) -> void:
	if _objectives.is_empty():
		return
	set_progress(&"collect_memories", collectibles_found)
	set_completed(&"activate_gate", gate_open)
	set_completed(&"reach_finish", level_complete)

func get_objective(objective_id: StringName) -> Dictionary:
	var value: Variant = _objectives.get(String(objective_id), {})
	return value.duplicate(true) if typeof(value) == TYPE_DICTIONARY else {}

func get_objectives() -> Array:
	var result: Array = []
	for objective_id: StringName in _objective_order:
		if _objectives.has(String(objective_id)):
			var state: Dictionary = _objectives[String(objective_id)]
			result.append(state.duplicate(true))
	return result

func get_active_objective() -> Dictionary:
	for objective_id: StringName in _objective_order:
		var state := get_objective(objective_id)
		if not state.is_empty() and not bool(state.get("completed", false)):
			return state
	return {}

func get_active_summary() -> String:
	var active := get_active_objective()
	if active.is_empty():
		if _objectives.has("discover_world"):
			return "Has descubierto todos los lugares. Sigue explorando libremente."
		return "Todos los objetivos completados. Alcanza la meta."
	return "%s (%d/%d)" % [
		String(active.get("description", "")),
		int(active.get("progress", 0)),
		int(active.get("target", 1))
	]

func _emit_changed() -> void:
	objectives_changed.emit(get_objectives())
