extends Node
## User settings, persisted to user://settings.cfg (ARCHITECTURE §3).
##
## Keys are StringNames; per-slot keys are suffixed with the slot, e.g. &"invert_y_0".

signal setting_changed(key: StringName, value: Variant)

enum SplitOrientation { SIDE_BY_SIDE, STACKED }
enum LockOnMode { HOLD, TOGGLE }

const SAVE_PATH: String = "user://settings.cfg"
const SECTION: String = "settings"

const DEFAULTS: Dictionary[StringName, Variant] = {
	&"split_orientation": SplitOrientation.SIDE_BY_SIDE,
	&"lock_on_mode": LockOnMode.HOLD,
	&"invert_y_0": false,
	&"invert_y_1": false,
	&"invert_x_0": false,
	&"invert_x_1": false,
	## Right-stick orbit speed, degrees per second at full deflection.
	&"stick_look_speed_0": 180.0,
	&"stick_look_speed_1": 180.0,
	## Mouse orbit, degrees per pixel of motion.
	&"mouse_sensitivity": 0.18,
	&"dread_fx_intensity": 1.0,
	&"reduce_distortion": false,
	## 3D render scale per pane (FSR when < 1).
	&"render_scale": 1.0,
	## 0 = off, 1 = 2x, 2 = 4x, 3 = 8x (Viewport.MSAA enum).
	&"msaa_3d": 1,
	&"rumble": true,
}

var _values: Dictionary[StringName, Variant] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_values = DEFAULTS.duplicate()
	_load()


func get_value(key: StringName) -> Variant:
	if not _values.has(key):
		push_error("Settings: unknown key '%s'" % key)
		return null
	return _values[key]


func set_value(key: StringName, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_error("Settings: unknown key '%s'" % key)
		return
	var current: Variant = _values.get(key)
	if typeof(current) == typeof(value) and current == value:
		return
	_values[key] = value
	setting_changed.emit(key, value)
	_save()


## Per-slot convenience, e.g. [code]get_slot_value(&"invert_y", 1)[/code].
func get_slot_value(base_key: StringName, slot: int) -> Variant:
	return get_value(StringName("%s_%d" % [base_key, slot]))


func _load() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for key: StringName in DEFAULTS:
		if cfg.has_section_key(SECTION, String(key)):
			var stored: Variant = cfg.get_value(SECTION, String(key))
			if typeof(stored) == typeof(DEFAULTS[key]):
				_values[key] = stored


func _save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	for key: StringName in _values:
		cfg.set_value(SECTION, String(key), _values[key])
	var err: Error = cfg.save(SAVE_PATH)
	if err != OK:
		push_warning("Settings: could not save (%s)" % error_string(err))
