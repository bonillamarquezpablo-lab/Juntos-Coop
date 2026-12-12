extends Node
# Device-aware render targets. These are frame-production targets, not a
# promise that the OS/GPU can sustain them under every thermal or battery state.
const MAX_GAME_FPS: int = 120
const XIAOMI_12X_GAME_FPS: int = 90

var _target_fps: int = MAX_GAME_FPS
var _preferred_display_hz: float = 0.0
var _device_model: String = "unknown"
var _device_manufacturer: String = "unknown"
var _profile_name: String = "high-refresh"
var _refresh_request_applied: bool = false

func _ready() -> void:
	_configure_device_profile()

func get_target_fps() -> int:
	return _target_fps

func get_preferred_display_hz() -> float:
	return _preferred_display_hz

func get_device_profile() -> Dictionary:
	return {
		"profile": _profile_name,
		"manufacturer": _device_manufacturer,
		"model": _device_model,
		"target_fps": _target_fps,
		"preferred_display_hz": _preferred_display_hz,
		"actual_display_hz": float(DisplayServer.screen_get_refresh_rate()),
		"refresh_request_applied": _refresh_request_applied
	}

func _configure_device_profile() -> void:
	_target_fps = clampi(int(ProjectSettings.get_setting("application/run/max_fps", 120)), 60, MAX_GAME_FPS)
	if not OS.has_feature("android"):
		_target_fps = MAX_GAME_FPS
		Engine.max_fps = _target_fps
		return

	var android_runtime: Variant = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
	if android_runtime == null:
		_target_fps = mini(MAX_GAME_FPS, maxi(60, int(round(DisplayServer.screen_get_refresh_rate()))))
		Engine.max_fps = _target_fps
		_profile_name = "android-refresh-fallback"
		return

	var java_wrapper: Variant = Engine.get_singleton("JavaClassWrapper") if Engine.has_singleton("JavaClassWrapper") else null
	if java_wrapper == null:
		_target_fps = mini(MAX_GAME_FPS, maxi(60, int(round(DisplayServer.screen_get_refresh_rate()))))
		Engine.max_fps = _target_fps
		_profile_name = "android-refresh-fallback"
		return
	var build_class: Variant = java_wrapper.wrap("android.os.Build")
	_device_manufacturer = str(build_class.MANUFACTURER).to_lower()
	_device_model = str(build_class.MODEL).to_lower()
	var device_codename := str(build_class.DEVICE).to_lower()
	var xiaomi_12x := (
		_device_manufacturer.contains("xiaomi")
		and (
			_device_model.contains("12x")
			or _device_model.contains("2201123")
			or device_codename.contains("psyche")
		)
	)

	var activity: Variant = android_runtime.getActivity()
	if activity == null:
		_target_fps = XIAOMI_12X_GAME_FPS if xiaomi_12x else MAX_GAME_FPS
		Engine.max_fps = _target_fps
		_profile_name = "android-request-fallback"
		return

	var display: Variant = activity.getWindowManager().getDefaultDisplay()
	var maximum_supported_hz := _get_max_supported_refresh_rate(display, java_wrapper)
	if xiaomi_12x:
		_target_fps = XIAOMI_12X_GAME_FPS
		_profile_name = "xiaomi-12x-balanced-90"
	else:
		_target_fps = mini(MAX_GAME_FPS, int(floor(maximum_supported_hz))) if maximum_supported_hz >= 60.0 else 60
		_profile_name = "android-adaptive-%dfps" % _target_fps

	# A 12X can render at a 90 fps game cap while the panel itself uses its
	# supported 120 Hz mode. Some firmware exposes only 60/120 display modes.
	# The game cap and the display refresh preference are intentionally distinct.
	_preferred_display_hz = minf(maximum_supported_hz, float(MAX_GAME_FPS))
	if _preferred_display_hz < 60.0:
		_preferred_display_hz = 0.0

	Engine.max_fps = _target_fps
	_request_display_refresh_rate(android_runtime, activity, _preferred_display_hz)

func _get_max_supported_refresh_rate(display: Variant, java_wrapper: Variant) -> float:
	if display == null:
		return 0.0
	var best_rate := 0.0
	var modes: Variant = display.getSupportedModes()
	if modes is Array:
		for mode: Variant in modes:
			if mode == null:
				continue
			var refresh_rate := float(mode.getRefreshRate())
			if refresh_rate > best_rate and refresh_rate <= float(MAX_GAME_FPS) + 0.5:
				best_rate = refresh_rate
	elif modes != null and java_wrapper != null:
		# JNI exposes Display.Mode[] as a Java array instead of a GDScript Array.
		var java_array: Variant = java_wrapper.wrap("java.lang.reflect.Array")
		var mode_count := int(java_array.getLength(modes))
		for mode_index in range(mode_count):
			var mode: Variant = java_array.get(modes, mode_index)
			var refresh_rate := float(mode.getRefreshRate())
			if refresh_rate > best_rate and refresh_rate <= float(MAX_GAME_FPS) + 0.5:
				best_rate = refresh_rate
		var reflection_exception: Variant = java_wrapper.get_exception()
		if reflection_exception != null:
			push_warning("JUNTOS_REFRESH_MODES: no se pudo enumerar los modos de pantalla: %s" % str(reflection_exception))
			java_wrapper.get_exception()
	if best_rate <= 0.0:
		best_rate = float(display.getRefreshRate())
	return best_rate

func _request_display_refresh_rate(android_runtime: Variant, activity: Variant, refresh_rate: float) -> void:
	if refresh_rate < 60.0 or android_runtime == null or activity == null:
		return
	var apply_request := Callable(self, "_apply_preferred_refresh_rate").bind(refresh_rate)
	var runnable: Variant = android_runtime.createRunnableFromGodotCallable(apply_request)
	if runnable == null:
		return
	activity.runOnUiThread(runnable)

func _apply_preferred_refresh_rate(refresh_rate: float) -> void:
	if not OS.has_feature("android") or refresh_rate < 60.0:
		return
	var android_runtime: Variant = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
	var java_wrapper: Variant = Engine.get_singleton("JavaClassWrapper") if Engine.has_singleton("JavaClassWrapper") else null
	if android_runtime == null or java_wrapper == null:
		return
	var activity: Variant = android_runtime.getActivity()
	if activity == null:
		return
	var window: Variant = activity.getWindow()
	if window == null:
		return
	var attributes: Variant = window.getAttributes()
	if attributes == null:
		return
	attributes.preferredRefreshRate = refresh_rate
	window.setAttributes(attributes)
	var java_exception: Variant = java_wrapper.get_exception()
	if java_exception == null:
		_refresh_request_applied = true
	else:
		push_warning("JUNTOS_REFRESH_REQUEST: Android no aceptó la preferencia de %.1f Hz: %s" % [refresh_rate, str(java_exception)])
		java_wrapper.get_exception()
