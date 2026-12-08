extends RefCounted
class_name CharacterAssetValidator

## Lightweight structural inspection for imported GLB scenes.
## These budgets are initial project guardrails, not hard engine limits.

const MAX_BONES := 96
const MAX_MESH_INSTANCES := 4
const MAX_MATERIALS := 4
const REQUIRED_ANIMATIONS := ["Idle", "Walk"]


static func inspect_packed_scene(packed_scene: PackedScene) -> Dictionary:
	var report := {
		"valid": false,
		"errors": [],
		"warnings": [],
		"skeletons": 0,
		"bones": 0,
		"mesh_instances": 0,
		"materials": 0,
		"animation_clips": [],
	}

	if packed_scene == null:
		report["errors"].append("No se ha proporcionado una escena GLB válida.")
		return report

	var instance := packed_scene.instantiate()
	if instance == null:
		report["errors"].append("No se pudo instanciar el GLB.")
		return report

	var material_ids: Dictionary = {}
	_scan_node(instance, report, material_ids)
	instance.free()

	var clips: Array = report["animation_clips"]
	for required_clip in REQUIRED_ANIMATIONS:
		if not clips.has(required_clip):
			report["errors"].append("Falta la animación obligatoria: " + required_clip)

	if int(report["skeletons"]) == 0:
		report["errors"].append("No se ha encontrado Skeleton3D.")
	if int(report["bones"]) > MAX_BONES:
		report["warnings"].append("El esqueleto supera el presupuesto inicial de 96 huesos.")
	if int(report["mesh_instances"]) > MAX_MESH_INSTANCES:
		report["warnings"].append("El personaje utiliza más de 4 MeshInstance3D.")
	if int(report["materials"]) > MAX_MATERIALS:
		report["warnings"].append("El personaje utiliza más de 4 materiales.")

	report["valid"] = (report["errors"] as Array).is_empty()
	return report


static func _scan_node(node: Node, report: Dictionary, material_ids: Dictionary) -> void:
	if node is Skeleton3D:
		report["skeletons"] = int(report["skeletons"]) + 1
		report["bones"] = int(report["bones"]) + (node as Skeleton3D).get_bone_count()

	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		report["mesh_instances"] = int(report["mesh_instances"]) + 1
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var material := mesh_instance.get_surface_override_material(surface_index)
				if material == null:
					material = mesh_instance.mesh.surface_get_material(surface_index)
				if material != null:
					material_ids[material.get_instance_id()] = true

	if node is AnimationPlayer:
		for clip_name in (node as AnimationPlayer).get_animation_list():
			var clips: Array = report["animation_clips"]
			if not clips.has(clip_name):
				clips.append(clip_name)

	report["materials"] = material_ids.size()
	for child in node.get_children():
		_scan_node(child, report, material_ids)
