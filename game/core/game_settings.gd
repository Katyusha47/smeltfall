class_name GameSettings
extends RefCounted

# Option defaults and bounds. Gameplay tuning lives in data/*.tres.
const SAVE_PATH := "user://settings.cfg"
const MIN_FOV := 90.0
const MAX_FOV := 120.0
const DEFAULT_FOV := 100.0
const MIN_MOUSE_SENSITIVITY := 0.0005
const MAX_MOUSE_SENSITIVITY := 0.02
const DEFAULT_MOUSE_SENSITIVITY := 0.0025
const MIN_SCREEN_SHAKE := 0.0
const MAX_SCREEN_SHAKE := 1.0
const DEFAULT_SCREEN_SHAKE := 1.0

static var fov: float = DEFAULT_FOV
static var mouse_sensitivity: float = DEFAULT_MOUSE_SENSITIVITY
static var screen_shake: float = DEFAULT_SCREEN_SHAKE
static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	load_from_file()


static func reset_to_defaults() -> void:
	fov = DEFAULT_FOV
	mouse_sensitivity = DEFAULT_MOUSE_SENSITIVITY
	screen_shake = DEFAULT_SCREEN_SHAKE
	_loaded = true


static func set_fov(value: float) -> void:
	fov = clampf(value, MIN_FOV, MAX_FOV)


static func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, MIN_MOUSE_SENSITIVITY, MAX_MOUSE_SENSITIVITY)


static func set_screen_shake(value: float) -> void:
	screen_shake = clampf(value, MIN_SCREEN_SHAKE, MAX_SCREEN_SHAKE)


static func apply_to_camera(camera: Camera3D) -> void:
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = fov


static func load_from_file(path: String = SAVE_PATH) -> void:
	_loaded = true
	var config := ConfigFile.new()
	if config.load(path) != OK:
		fov = DEFAULT_FOV
		mouse_sensitivity = DEFAULT_MOUSE_SENSITIVITY
		screen_shake = DEFAULT_SCREEN_SHAKE
		return
	set_fov(float(config.get_value("camera", "fov", DEFAULT_FOV)))
	set_mouse_sensitivity(
		float(config.get_value("camera", "mouse_sensitivity", DEFAULT_MOUSE_SENSITIVITY))
	)
	set_screen_shake(float(config.get_value("camera", "screen_shake", DEFAULT_SCREEN_SHAKE)))


static func save_to_file(path: String = SAVE_PATH) -> Error:
	var config := ConfigFile.new()
	config.set_value("camera", "fov", fov)
	config.set_value("camera", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("camera", "screen_shake", screen_shake)
	return config.save(path)
