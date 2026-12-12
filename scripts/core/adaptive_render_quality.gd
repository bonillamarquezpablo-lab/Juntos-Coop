extends Node
class_name AdaptiveRenderQuality

# Mobile-friendly frame pacing: keep native resolution when the frame budget
# is healthy, and only make small 3D-buffer adjustments after sustained load.
# The 2D HUD and all scene assets remain at their original quality.
const WINDOW_SECONDS: float = 0.42
const MIN_SCALE: float = 0.86
const MAX_SCALE: float = 1.0
const SCALE_STEP_DOWN: float = 0.03
const SCALE_STEP_UP: float = 0.015
const DOWNSCALE_BUDGET_RATIO: float = 1.04
const RECOVER_BUDGET_RATIO: float = 0.90
const SLOW_FRAME_BUDGET_RATIO: float = 1.10

var _viewport: Viewport
var _active: bool = false
var _target_fps: int = 120
var _render_scale: float = MAX_SCALE
var _window_elapsed: float = 0.0
var _window_frame_ms_total: float = 0.0
var _window_frame_count: int = 0
var _window_slow_frames: int = 0

func _ready() -> void:
	_viewport = get_viewport()
	_viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_viewport.scaling_3d_scale = MAX_SCALE
	set_process(false)

func set_target_fps(value: int) -> void:
	_target_fps = clampi(value, 30, 120)
	_reset_window()

func get_target_fps() -> int:
	return _target_fps

func get_target_frame_budget_ms() -> float:
	return 1000.0 / float(maxi(_target_fps, 1))

func set_active(active: bool) -> void:
	_active = active
	if not is_instance_valid(_viewport):
		_viewport = get_viewport()
	if not _active:
		_render_scale = MAX_SCALE
		_viewport.scaling_3d_scale = MAX_SCALE
		set_process(false)
		_reset_window()
		return
	_render_scale = MAX_SCALE
	_viewport.scaling_3d_scale = MAX_SCALE
	_reset_window()
	set_process(true)

func get_render_scale() -> float:
	return _render_scale

func get_min_render_scale() -> float:
	return MIN_SCALE

func _process(delta: float) -> void:
	if not _active or delta <= 0.0:
		return
	_window_elapsed += delta
	_window_frame_ms_total += delta * 1000.0
	_window_frame_count += 1
	var frame_budget_ms := get_target_frame_budget_ms()
	if delta * 1000.0 >= frame_budget_ms * SLOW_FRAME_BUDGET_RATIO:
		_window_slow_frames += 1
	if _window_elapsed < WINDOW_SECONDS or _window_frame_count <= 0:
		return

	var average_frame_ms := _window_frame_ms_total / float(_window_frame_count)
	var slow_frame_ratio := float(_window_slow_frames) / float(_window_frame_count)
	if average_frame_ms >= frame_budget_ms * DOWNSCALE_BUDGET_RATIO and slow_frame_ratio >= 0.12:
		# React sooner to sustained GPU pressure, but lower resolution in
		# measured steps. Geometry, shadows, textures and HUD remain intact.
		_set_render_scale(maxf(MIN_SCALE, _render_scale - SCALE_STEP_DOWN))
	elif average_frame_ms <= frame_budget_ms * RECOVER_BUDGET_RATIO and slow_frame_ratio <= 0.03:
		# Recover more slowly than we downscale to avoid visible oscillation.
		_set_render_scale(minf(MAX_SCALE, _render_scale + SCALE_STEP_UP))
	_reset_window()

func _set_render_scale(value: float) -> void:
	_render_scale = snappedf(clampf(value, MIN_SCALE, MAX_SCALE), 0.01)
	if is_instance_valid(_viewport):
		_viewport.scaling_3d_scale = _render_scale

func _reset_window() -> void:
	_window_elapsed = 0.0
	_window_frame_ms_total = 0.0
	_window_frame_count = 0
	_window_slow_frames = 0
