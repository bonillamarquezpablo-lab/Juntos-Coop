extends Node

signal inventory_changed(item_id: StringName, quantity: int, total_items: int)

const ITEM_DEFINITIONS: Dictionary = {
	"memory_fragment": {
		"display_name": "Recuerdo",
		"category": "quest",
		"max_stack": 99
	},
	"healing_herb": {
		"display_name": "Hierba medicinal",
		"category": "consumable",
		"max_stack": 10
	},
	"ancient_key": {
		"display_name": "Llave antigua",
		"category": "quest",
		"max_stack": 1
	}
}

var _counts: Dictionary = {}

func clear() -> void:
	if _counts.is_empty():
		return
	_counts.clear()
	inventory_changed.emit(&"", 0, 0)

func add_item(item_id: StringName, amount: int = 1) -> int:
	if amount <= 0 or not ITEM_DEFINITIONS.has(String(item_id)):
		return get_count(item_id)
	var definition: Dictionary = ITEM_DEFINITIONS[String(item_id)]
	var maximum := int(definition.get("max_stack", 99))
	var next_count := mini(get_count(item_id) + amount, maximum)
	set_count(item_id, next_count)
	return next_count

func remove_item(item_id: StringName, amount: int = 1) -> int:
	if amount <= 0:
		return get_count(item_id)
	var next_count := maxi(get_count(item_id) - amount, 0)
	set_count(item_id, next_count)
	return next_count

func set_count(item_id: StringName, quantity: int) -> void:
	var key := String(item_id)
	if not ITEM_DEFINITIONS.has(key):
		return
	var definition: Dictionary = ITEM_DEFINITIONS[key]
	var next_count := clampi(quantity, 0, int(definition.get("max_stack", 99)))
	var previous_count := get_count(item_id)
	if previous_count == next_count:
		return
	if next_count <= 0:
		_counts.erase(key)
	else:
		_counts[key] = next_count
	inventory_changed.emit(item_id, next_count, get_total_items())

func get_count(item_id: StringName) -> int:
	return int(_counts.get(String(item_id), 0))

func get_total_items() -> int:
	var total := 0
	for value: Variant in _counts.values():
		total += int(value)
	return total

func get_inventory() -> Dictionary:
	return _counts.duplicate(true)

func restore(snapshot: Dictionary) -> void:
	clear()
	for key: Variant in snapshot.keys():
		set_count(StringName(String(key)), int(snapshot[key]))

func get_item_definition(item_id: StringName) -> Dictionary:
	var definition: Variant = ITEM_DEFINITIONS.get(String(item_id), {})
	return definition.duplicate(true) if typeof(definition) == TYPE_DICTIONARY else {}
