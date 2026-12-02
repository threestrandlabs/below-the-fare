extends Node
## Atomic JSON save/load manager stub for run and profile persistence.

const SAVE_VERSION: int = 1
const SAVE_PATH: String = "user://save_0.json"


func capture_state() -> Dictionary:
	var item_ids: Array[String] = []
	for item in GameState.bag:
		item_ids.append(String(item.id))
	return {
		"version": SAVE_VERSION,
		"composure": GameState.composure,
		"max_composure": GameState.max_composure,
		"money": GameState.money,
		"night": GameState.night,
		"seed": GameState.run_seed,
		"bag_ids": item_ids,
		"notebook": GameState.notebook.duplicate(),
	}


func save_game(path: String = SAVE_PATH) -> Error:
	return save_atomic(path, capture_state())


func save_atomic(path: String, data: Dictionary) -> Error:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	if not file.store_string(JSON.stringify(data)):
		return ERR_FILE_CANT_WRITE
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path)


func load_save(path: String = SAVE_PATH) -> Dictionary:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if parsed is Dictionary and parsed.has("version"):
			var data: Dictionary = parsed
			data["version"] = int(data["version"])
			return data
	return {}
