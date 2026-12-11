extends Node
class_name AdaptiveRenderQuality

# JUNTOS must preserve native 3D resolution. Frame pacing is improved through
# measured scene/render optimizations, never by silently softening the image.
const NATIVE_SCALE: float = 1.0

var _viewport: Viewport
var _active: bool = false

func _ready() -> void:
	_viewport = get_viewport()
	_viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_viewport.scaling_3d_scale = NATIVE_SCALE
	set_process(false)

func set_active(active: bool) -> void:
	_active = active
	if not is_instance_valid(_viewport):
		_viewport = get_viewport()
	# Keep the viewport at full native render resolution both during play and
	# while returning to the menu. A slow frame must not trigger downscaling.
	_viewport.scaling_3d_scale = NATIVE_SCALE
	set_process(false)

func get_render_scale() -> float:
	return NATIVE_SCALE
