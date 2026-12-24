class_name ControlSettings
extends Node
## Ajustes locales separados del futuro progreso de niveles.

signal changed
signal save_finished(error: Error)
var last_save_error: Error = OK

const PATH: String = "user://controls.cfg"
const TOUCH_LAYOUT_REVISION := 1
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"climb_up", &"jump", &"crouch", &"grab_throw", &"run", &"pause"]
var automatic_run: bool = true
var full_jump: bool = false
var show_touch: bool = true
var left_handed: bool = false
## Volver a los gestos en perfiles nuevos y en la primera lectura de 0.36.0.
## A partir de ahí, conservar la elección que se haga en Opciones.
var classic_touch: bool = true
## Conserva el mando anterior como opción; perfiles nuevos y existentes usan la separación.
var legacy_touch_zones: bool = false
var storage_path := PATH
var gesture_scale: float = 1.0
var show_gesture_hints: bool = true
var music_volume: float = 0.6
var menu_reduced_motion: bool = false
var _default_keys: Dictionary = {}


func _ready() -> void:
	for action in ACTIONS:
		var authored: Dictionary = ProjectSettings.get_setting("input/" + String(action), {})
		var keys: Array = []
		for event in authored.get("events", []):
			if event is InputEventKey:
				keys.append(int(event.physical_keycode))
		_default_keys[action] = keys if not keys.is_empty() else _key_codes(action)
	var config := ConfigFile.new()
	if config.load(storage_path) == OK:
		automatic_run = bool(config.get_value("controls", "automatic_run", true))
		full_jump = bool(config.get_value("controls", "full_jump", false))
		show_touch = bool(config.get_value("controls", "show_touch", true))
		left_handed = bool(config.get_value("controls", "left_handed", false))
		if int(config.get_value("controls", "touch_layout_revision", 0)) >= TOUCH_LAYOUT_REVISION:
			classic_touch = bool(config.get_value("controls", "classic_touch", true))
		legacy_touch_zones = bool(config.get_value("controls", "legacy_touch_zones", false))
		# Migrar el ajuste de tamaño anterior sin borrar las teclas ni preferencias.
		gesture_scale = clampf(float(config.get_value("controls", "gesture_scale",
			config.get_value("controls", "button_scale", 1.0))), 0.8, 1.4)
		show_gesture_hints = bool(config.get_value("controls", "show_gesture_hints", true))
		music_volume = clampf(float(config.get_value("audio", "music_volume", 0.6)), 0.0, 1.0)
		menu_reduced_motion = bool(config.get_value("accessibility", "menu_reduced_motion", false))
		for action in ACTIONS:
			var keys: Variant = config.get_value("keys", String(action), [])
			if keys is Array and not keys.is_empty():
				_replace_keys(action, keys)


func save() -> Error:
	var config := ConfigFile.new()
	# No eliminar secciones o claves de una versión posterior. Un archivo
	# ilegible no se pisa silenciosamente con preferencias predeterminadas.
	if FileAccess.file_exists(storage_path):
		var read_error := config.load(storage_path)
		if read_error != OK:
			last_save_error = read_error
			changed.emit()
			save_finished.emit(read_error)
			return read_error
	for property in ["automatic_run", "full_jump", "show_touch", "left_handed", "gesture_scale", "show_gesture_hints", "classic_touch", "legacy_touch_zones"]:
		config.set_value("controls", property, get(property))
	config.set_value("controls", "touch_layout_revision", TOUCH_LAYOUT_REVISION)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("accessibility", "menu_reduced_motion", menu_reduced_motion)
	for action in ACTIONS:
		config.set_value("keys", String(action), _key_codes(action))
	last_save_error = config.save(storage_path)
	if last_save_error != OK:
		push_warning("No se pudieron guardar los ajustes de control.")
	changed.emit()
	save_finished.emit(last_save_error)
	return last_save_error


func key_label(action: StringName) -> String:
	var labels: PackedStringArray = []
	for code in _key_codes(action):
		labels.append(OS.get_keycode_string(code))
	return " / ".join(labels)


func rebind(action: StringName, code: int) -> bool:
	for other in ACTIONS:
		if other != action and code in _key_codes(other):
			return false
	_replace_keys(action, [code])
	save()
	return true


func reset_keys() -> void:
	for action in ACTIONS:
		_replace_keys(action, _default_keys[action])
	save()


func _key_codes(action: StringName) -> Array:
	var keys: Array = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			keys.append(int(event.physical_keycode))
	return keys


func _replace_keys(action: StringName, keys: Array) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	for code in keys:
		var key := InputEventKey.new()
		key.physical_keycode = code
		InputMap.action_add_event(action, key)




