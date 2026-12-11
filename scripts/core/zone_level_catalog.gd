extends RefCounted
class_name ZoneLevelCatalog

# Campaign structure for the continuous world. The opening trial, forest
# root-bridge and mountain wind-pass expeditions are playable; other slots remain planned.
const ZONES: Array[Dictionary] = [
	{
		"id": "camp",
		"name": "Campamento central",
		"description": "El refugio desde el que comienza la aventura y se organizan las expediciones.",
		"discoveries": 3,
		"levels": [
			{"id": "forest_trial_01", "title": "El primer encuentro", "description": "Aprended a cooperar, superar el recorrido y salir juntos.", "status": "available", "scene": "res://scenes/main.tscn", "players_min": 1, "players_max": 2},
			{"id": "camp_hidden_trails", "title": "Los senderos perdidos", "description": "Seguid las señales antiguas alrededor del campamento.", "status": "planned", "scene": "", "players_min": 1, "players_max": 2},
			{"id": "camp_signal_lights", "title": "Luces en la colina", "description": "Sincronizad faroles y mecanismos para revelar una ruta.", "status": "planned", "scene": "", "players_min": 2, "players_max": 2}
		]
	},
	{
		"id": "forest",
		"name": "Bosque antiguo",
		"description": "Un bosque vivo que esconde recuerdos, senderos de raíces y un santuario olvidado.",
		"discoveries": 3,
		"levels": [
			{"id": "forest_root_bridge", "title": "El puente de raíces", "description": "Atravesad el bosque, recuperad tres recuerdos sobre las raíces y llegad al manantial oculto.", "status": "available", "scene": "res://scenes/main.tscn", "players_min": 1, "players_max": 2},
			{"id": "forest_ancient_oak", "title": "El secreto del roble", "description": "Descubrid qué protege el árbol más antiguo.", "status": "planned", "scene": "", "players_min": 1, "players_max": 2},
			{"id": "forest_lost_shrine", "title": "El santuario cubierto", "description": "Resolved mecanismos ocultos bajo las raíces.", "status": "planned", "scene": "", "players_min": 2, "players_max": 2}
		]
	},
	{
		"id": "mountains",
		"name": "Montañas",
		"description": "Alturas, cascadas, senderos estrechos y estructuras expuestas al viento.",
		"discoveries": 3,
		"levels": [
			{"id": "mountain_wind_pass", "title": "El paso del viento", "description": "Ascended por la rampa de montaña, recuperad tres recuerdos y alcanzad el faro de señales en la cumbre.", "status": "available", "scene": "res://scenes/main.tscn", "players_min": 1, "players_max": 2},
			{"id": "mountain_waterfall", "title": "La cascada escondida", "description": "Usad corrientes de agua y saltos coordinados.", "status": "planned", "scene": "", "players_min": 1, "players_max": 2},
			{"id": "mountain_watchtower", "title": "El mirador de señales", "description": "Activad señales desde distintos puntos de la cumbre.", "status": "planned", "scene": "", "players_min": 2, "players_max": 2}
		]
	},
	{
		"id": "coast",
		"name": "Costa",
		"description": "Calas, mareas, rocas, restos de naufragios y el faro que guía la orilla.",
		"discoveries": 3,
		"levels": [
			{"id": "coast_tide_pools", "title": "Las pozas de marea", "description": "Abrid rutas cuando baja el agua.", "status": "planned", "scene": "", "players_min": 1, "players_max": 2},
			{"id": "coast_wreck", "title": "El barco varado", "description": "Explorad un naufragio y recuperad sus piezas.", "status": "planned", "scene": "", "players_min": 1, "players_max": 2},
			{"id": "coast_lighthouse", "title": "La luz del faro", "description": "Reactivad el faro con dos circuitos coordinados.", "status": "planned", "scene": "", "players_min": 2, "players_max": 2}
		]
	},
	{
		"id": "depths",
		"name": "Profundidades",
		"description": "Galerías subterráneas, cristales, cámaras ocultas y vestigios de otra época.",
		"discoveries": 3,
		"levels": [
			{"id": "depths_crystal_gallery", "title": "La galería de cristales", "description": "Alinead cristales para iluminar el camino.", "status": "planned", "scene": "", "players_min": 1, "players_max": 2},
			{"id": "depths_echo_chamber", "title": "La cámara del eco", "description": "Resolved un mecanismo mediante sonido y sincronización.", "status": "planned", "scene": "", "players_min": 2, "players_max": 2},
			{"id": "depths_ancient_archive", "title": "El archivo antiguo", "description": "Descubrid la historia que conecta todas las regiones.", "status": "planned", "scene": "", "players_min": 1, "players_max": 2}
		]
	}
]

static func get_zones() -> Array[Dictionary]:
	return ZONES.duplicate(true)

static func get_zone(zone_id: String) -> Dictionary:
	for zone: Dictionary in ZONES:
		if String(zone.get("id", "")) == zone_id:
			return zone.duplicate(true)
	return {}

static func get_levels(zone_id: String) -> Array[Dictionary]:
	var zone := get_zone(zone_id)
	var result: Array[Dictionary] = []
	var levels: Variant = zone.get("levels", [])
	if typeof(levels) == TYPE_ARRAY:
		for level: Variant in levels:
			if typeof(level) == TYPE_DICTIONARY:
				result.append(level.duplicate(true))
	return result

static func get_level(zone_id: String, level_id: String) -> Dictionary:
	for level: Dictionary in get_levels(zone_id):
		if String(level.get("id", "")) == level_id:
			return level
	return {}

static func get_total_level_slots() -> int:
	var total := 0
	for zone: Dictionary in ZONES:
		var levels: Array = zone.get("levels", [])
		total += levels.size()
	return total

static func get_planned_level_count() -> int:
	var total := 0
	for zone: Dictionary in ZONES:
		var levels: Array = zone.get("levels", [])
		for level_value: Variant in levels:
			if typeof(level_value) == TYPE_DICTIONARY:
				var level: Dictionary = level_value
				if String(level.get("status", "planned")) == "planned":
					total += 1
	return total

static func get_available_levels() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for zone: Dictionary in ZONES:
		var levels: Array = zone.get("levels", [])
		for level_value: Variant in levels:
			if typeof(level_value) == TYPE_DICTIONARY:
				var level: Dictionary = level_value
				if String(level.get("status", "")) == "available":
					var entry := level.duplicate(true)
					entry["zone_id"] = String(zone.get("id", ""))
					entry["zone_name"] = String(zone.get("name", ""))
					result.append(entry)
	return result
