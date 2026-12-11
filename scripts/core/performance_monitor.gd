extends Node
class_name PerformanceMonitor

@export_range(30, 600, 1) var sample_capacity: int = 180

var _frame_times_ms: PackedFloat32Array = PackedFloat32Array()
var _write_index: int = 0
var _sample_count: int = 0

func _ready() -> void:
	_frame_times_ms.resize(maxi(sample_capacity, 30))

func reset() -> void:
	_write_index = 0
	_sample_count = 0

func record_frame(delta: float) -> void:
	if delta <= 0.0:
		return
	if _frame_times_ms.size() != maxi(sample_capacity, 30):
		_frame_times_ms.resize(maxi(sample_capacity, 30))
		_write_index = 0
		_sample_count = 0
	_frame_times_ms[_write_index] = delta * 1000.0
	_write_index = (_write_index + 1) % _frame_times_ms.size()
	_sample_count = mini(_sample_count + 1, _frame_times_ms.size())

func get_snapshot() -> Dictionary:
	var samples: Array[float] = []
	var total_ms: float = 0.0
	for index: int in range(_sample_count):
		var value := float(_frame_times_ms[index])
		samples.append(value)
		total_ms += value
	samples.sort()

	var average_ms := total_ms / float(_sample_count) if _sample_count > 0 else 0.0
	var p50_ms := _percentile(samples, 0.50)
	var p95_ms := _percentile(samples, 0.95)
	var p99_ms := _percentile(samples, 0.99)
	var max_ms: float = float(samples.back()) if not samples.is_empty() else 0.0

	var cpu_process_ms := maxf(0.0, float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0)
	var cpu_physics_ms := maxf(0.0, float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
	var video_memory_mb := maxf(0.0, float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0)
	var texture_memory_mb := maxf(0.0, float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0)
	var buffer_memory_mb := maxf(0.0, float(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)) / 1048576.0)

	return {
		"fps": Engine.get_frames_per_second(),
		"sample_count": _sample_count,
		"frame_ms_avg": average_ms,
		"frame_ms_p50": p50_ms,
		"frame_ms_p95": p95_ms,
		"frame_ms_p99": p99_ms,
		"frame_ms_max": max_ms,
		"cpu_process_ms": cpu_process_ms,
		"cpu_physics_ms": cpu_physics_ms,
		"render_objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"render_primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"video_memory_mb": video_memory_mb,
		"texture_memory_mb": texture_memory_mb,
		"buffer_memory_mb": buffer_memory_mb,
		"physics_3d_active_objects": int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
		"physics_3d_collision_pairs": int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
		"static_memory_mb": float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0
	}

func _percentile(sorted_samples: Array[float], percentile: float) -> float:
	if sorted_samples.is_empty():
		return 0.0
	var index := clampi(int(ceil(float(sorted_samples.size() - 1) * percentile)), 0, sorted_samples.size() - 1)
	return sorted_samples[index]
