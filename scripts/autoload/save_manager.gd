extends Node
## Atomic JSON save/load manager with versioning, migration hooks, and corrupt-file fallback.

const SAVE_VERSION: int = 2
const SAVE_PATH: String = "user://save.json"

var _custom_migrations: Dictionary = {}


func register_migration(from_version: int, fn: Callable) -> void:
	_custom_migrations[from_version] = fn


func clear_custom_migrations() -> void:
	_custom_migrations.clear()


func capture_state() -> Dictionary:
	var data := GameState.to_save_dict()
	data["version"] = SAVE_VERSION
	return data


func save_game(path: String = SAVE_PATH) -> Error:
	return save_atomic(path, capture_state())


func autosave(location: String = "", path: String = SAVE_PATH) -> Error:
	if not location.is_empty():
		GameState.current_location = location
	return save_game(path)


func save_atomic(path: String, data: Dictionary) -> Error:
	var payload := data.duplicate(true)
	if not payload.has("version"):
		payload["version"] = SAVE_VERSION

	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	if not file.store_string(JSON.stringify(payload, "\t")):
		return ERR_FILE_CANT_WRITE
	file.close()

	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_bak := ProjectSettings.globalize_path(path + ".bak")
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(abs_path, abs_bak)
	return DirAccess.rename_absolute(abs_tmp, abs_path)


func load_save(path: String = SAVE_PATH, target_version: int = SAVE_VERSION) -> Dictionary:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var raw := FileAccess.get_file_as_string(candidate)
		var json := JSON.new()
		if json.parse(raw) != OK:
			continue
		if not (json.data is Dictionary):
			continue
		var parsed: Dictionary = (json.data as Dictionary).duplicate(true)
		if not parsed.has("version"):
			continue
		if int(parsed["version"]) > target_version:
			return {}
		var migrated := migrate_data(parsed, target_version)
		if migrated.is_empty():
			continue
		if not _validate_save(migrated):
			continue
		return migrated
	return {}


func has_save(path: String = SAVE_PATH) -> bool:
	return not load_save(path).is_empty()


func load_and_apply(path: String = SAVE_PATH) -> bool:
	var data := load_save(path)
	if data.is_empty():
		return false
	GameState.from_save_dict(data)
	return true


func delete_save(path: String = SAVE_PATH) -> void:
	for candidate in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(candidate))


func migrate_data(data: Dictionary, target_version: int = SAVE_VERSION) -> Dictionary:
	var out := data.duplicate(true)
	var v := int(out.get("version", 0))
	if v <= 0 or v > target_version:
		return {}
	out["version"] = v

	while v < target_version:
		if _custom_migrations.has(v):
			var hook: Callable = _custom_migrations[v]
			var next_val: Variant = hook.call(out)
			if not (next_val is Dictionary):
				return {}
			out = next_val
		elif v == 1:
			out = _migrate_1_to_2(out)
		else:
			return {}
		v += 1
		out["version"] = v
	return out


func _migrate_1_to_2(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	if not out.has("run_seed") and out.has("seed"):
		out["run_seed"] = int(out["seed"])
		out.erase("seed")
	if not out.has("bag") and out.has("bag_ids"):
		var bag_arr: Array[Dictionary] = []
		var raw_ids: Variant = out.get("bag_ids", [])
		if raw_ids is Array:
			for id_str in raw_ids:
				bag_arr.append({"id": String(id_str), "uses": 1})
		out["bag"] = bag_arr
		out.erase("bag_ids")
	if not out.has("location"):
		out["location"] = "home"
	if not out.has("district_depth"):
		out["district_depth"] = 1
	if not out.has("run_earnings"):
		out["run_earnings"] = 0
	if not out.has("rent_paid"):
		out["rent_paid"] = false
	if not out.has("rent_amount"):
		out["rent_amount"] = RunRules.DEFAULT_RENT_COST
	if not out.has("unlocked_cards"):
		out["unlocked_cards"] = ["haggle", "apologise", "swing_helmet", "dodge", "distract", "slip_away"]
	if not out.has("flat_upgrades"):
		out["flat_upgrades"] = []
	if not out.has("map_shortcuts"):
		out["map_shortcuts"] = []
	if not out.has("collected_clues"):
		out["collected_clues"] = []
	if not out.has("resolved_opponents"):
		out["resolved_opponents"] = []
	if not out.has("temp_buffs"):
		out["temp_buffs"] = {}
	return out


func _validate_save(data: Dictionary) -> bool:
	return (
		data.has("version")
		and data.has("money")
		and data.has("night")
		and data.has("composure")
	)
