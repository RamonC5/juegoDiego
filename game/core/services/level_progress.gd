class_name LevelProgress
extends RefCounted
## Resultados locales versionados. Rejugar siempre conserva los mejores valores.

var path: String = "user://progress.json"
var levels: Dictionary = {}


func _init(storage_path: String = "user://progress.json") -> void:
	path = storage_path
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary and parsed.get("schema_version") == 1 and parsed.get("levels") is Dictionary:
		levels = parsed["levels"]


func is_completed(level_id: String) -> bool:
	var record: Variant = levels.get(level_id, {})
	return record is Dictionary and record.get("completed", false) == true


func record_completion(level_id: String, result: Dictionary) -> Error:
	var previous: Dictionary = levels.get(level_id, {})
	var record: Dictionary = {
		"unlocked": true, "completed": true,
		"completions": int(previous.get("completions", 0)) + 1,
		"best_leaves": maxi(int(previous.get("best_leaves", 0)), int(result.get("leaves", 0))),
		"best_crystals": maxi(int(previous.get("best_crystals", 0)), int(result.get("crystals", 0))),
		"best_keys": maxi(int(previous.get("best_keys", 0)), int(result.get("keys", 0))),
		"best_seconds": minf(float(previous.get("best_seconds", INF)), float(result.get("seconds", 0.0))),
	}
	var revision:=int(result.get("course_revision",0))
	var prior_revision:=int(previous.get("course_revision",0))
	if previous.has("historical_best_seconds"):
		record["historical_best_seconds"]=previous.historical_best_seconds
	if revision>0 and result.has("seconds"):
		record["course_revision"]=revision
		if revision!=prior_revision:
			if previous.has("best_seconds") and float(previous.best_seconds)>0:
				record["historical_best_seconds"]=previous.best_seconds
			record["best_seconds"]=float(result.seconds)
	elif prior_revision>0:
		record["course_revision"]=prior_revision
		record["best_seconds"]=previous.best_seconds
	# Campo aditivo en v1: no afirmar que un guardado antiguo perdió el secreto.
	if previous.get("secret_discovered", false) or result.get("secret_discovered", false):
		record["secret_discovered"] = true
	var updated: Dictionary = levels.duplicate(true)
	updated[level_id] = record
	var temporary: String = path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"schema_version": 1, "levels": updated}, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return write_error
	var error: Error = DirAccess.rename_absolute(temporary, path)
	if error == OK:
		levels = updated
	return error

