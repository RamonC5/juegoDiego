extends RefCounted
## Historial local independiente. No altera el perfil ni usa moneda.
const PATH := "user://replay.json"
const SCHEMA := 1
const COURSE_REVISION := 4
const RECORD_LIMIT := 8640000 # Centésimas; máximo 24 horas.

var path: String
var _records := {}


func _init(storage_path: String = PATH) -> void:
	path = storage_path
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary and parsed.get("schema_version") == SCHEMA and parsed.get("levels") is Dictionary:
		_records = parsed.levels


static func is_adventure(level_id: String) -> bool:
	return level_id.length() == 17 and level_id.begins_with("world_0") \
		and level_id.substr(7, 1) in ["1", "2", "3", "4", "5", "6", "7", "8"] \
		and level_id.substr(8, 8) == "_level_0" and level_id.right(1) in ["1", "2", "3"]


func medal(level_id: String) -> bool:
	var row: Variant = _records.get(level_id)
	return is_adventure(level_id) and row is Dictionary and row.get("mastery", false) == true


func best_cs(level_id: String) -> int:
	var row: Variant = _records.get(level_id)
	if not is_adventure(level_id) or not row is Dictionary:
		return 0
	if int(row.get("course_revision",0))!=COURSE_REVISION:
		return 0
	var value: Variant = row.get("time_cs", 0)
	return int(value) if (value is int or value is float) and value > 0 and value <= RECORD_LIMIT else 0


## La marca de la ruta anterior sigue en el archivo; no compite con una
## aventura dos minutos más larga ni se elimina la medalla conseguida.
func historical_cs(level_id: String) -> int:
	var row:Variant=_records.get(level_id)
	if not is_adventure(level_id) or not row is Dictionary:
		return 0
	var value:Variant=row.get("historical_time_cs",row.get("time_cs",0) if int(row.get("course_revision",0))!=COURSE_REVISION else 0)
	return int(value) if (value is int or value is float) and value>0 and value<=RECORD_LIMIT else 0


func record(level_id: String, mastery: bool, time_cs: int) -> Error:
	if not is_adventure(level_id) or time_cs < 0 or time_cs > RECORD_LIMIT:
		return ERR_INVALID_PARAMETER
	var old_time := best_cs(level_id)
	var time := mini(old_time, time_cs) if old_time > 0 and time_cs > 0 else maxi(old_time, time_cs)
	var has_medal := medal(level_id) or mastery
	if has_medal == medal(level_id) and time == old_time:
		return OK
	var updated := _records.duplicate(true)
	updated[level_id] = {"mastery": has_medal, "time_cs": time, "course_revision":COURSE_REVISION,
		"historical_time_cs":historical_cs(level_id)}
	var temp_path := path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"schema_version": SCHEMA, "levels": updated}, "\t"))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temp_path, path)
	if error == OK:
		_records = updated
	else:
		DirAccess.remove_absolute(temp_path)
	return error


static func format_time(centis: int) -> String:
	return "%d:%02d.%02d" % [centis / 6000, (centis / 100) % 60, centis % 100]
