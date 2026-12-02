extends GutTest
## Unit tests for SaveManager: atomic save/load round-trip, corrupt fallback, and migrations.

const TEST_SAVE_PATH := "user://test_stage_c_save.json"


func before_each() -> void:
	SaveManager.clear_custom_migrations()
	SaveManager.delete_save(TEST_SAVE_PATH)
	GameState.reset_run(555)


func after_each() -> void:
	SaveManager.clear_custom_migrations()
	SaveManager.delete_save(TEST_SAVE_PATH)


func test_save_then_load_round_trip_equals_state() -> void:
	var items := RunRules.load_all_items()
	GameState.set_bag_items([items[0], items[2], items[4]])
	GameState.set_current_job(RunRules.load_job(&"wrong_floor"))
	GameState.set_composure(6)
	GameState.add_money(19, true)
	GameState.night = 4
	GameState.district_depth = 2
	GameState.rent_paid = true
	GameState.record_clue(&"clue_a", "Found maintenance ledger behind stall.")
	GameState.flat_upgrades.append(&"rain_coat_hook")
	GameState.current_location = "district"

	var expected := GameState.to_save_dict()
	var err := SaveManager.save_game(TEST_SAVE_PATH)
	assert_eq(err, OK, "save_game succeeds")

	# Wipe active GameState and restore from disk
	GameState.reset_run(1)
	assert_true(SaveManager.load_and_apply(TEST_SAVE_PATH), "load_and_apply succeeds")
	var actual := GameState.to_save_dict()

	assert_eq(actual["money"], expected["money"])
	assert_eq(actual["night"], expected["night"])
	assert_eq(actual["composure"], expected["composure"])
	assert_eq(actual["district_depth"], expected["district_depth"])
	assert_eq(actual["run_earnings"], expected["run_earnings"])
	assert_eq(actual["rent_paid"], expected["rent_paid"])
	assert_eq(actual["current_job_id"], expected["current_job_id"])
	assert_eq(actual["location"], expected["location"])
	assert_eq(actual["notebook"], expected["notebook"])
	assert_eq(actual["flat_upgrades"], expected["flat_upgrades"])
	assert_eq(actual["bag"], expected["bag"])


func test_corrupt_save_handled_with_backup_and_safe_empty() -> void:
	GameState.money = 88
	GameState.night = 3
	assert_eq(SaveManager.save_game(TEST_SAVE_PATH), OK, "first save written")

	GameState.money = 120
	assert_eq(SaveManager.save_game(TEST_SAVE_PATH), OK, "second save moves first to .bak")

	# Corrupt primary file with truncated JSON
	var f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	assert_not_null(f)
	f.store_string("{\"version\": 2, \"money\": ")
	f.close()

	var loaded := SaveManager.load_save(TEST_SAVE_PATH)
	assert_false(loaded.is_empty(), "falls back to .bak when primary is corrupt")
	assert_eq(int(loaded["money"]), 88, "backup holds previous good save")

	# Corrupt backup as well -> returns empty dict cleanly
	var fb := FileAccess.open(TEST_SAVE_PATH + ".bak", FileAccess.WRITE)
	assert_not_null(fb)
	fb.store_string("not json at all")
	fb.close()

	var loaded_both_bad := SaveManager.load_save(TEST_SAVE_PATH)
	assert_true(loaded_both_bad.is_empty(), "returns empty dict when all files corrupt")


func test_version_migration_hook_v1_to_v2_and_custom_hook() -> void:
	var v1_save := {
		"version": 1,
		"composure": 7,
		"max_composure": 10,
		"money": 64,
		"night": 2,
		"seed": 9001,
		"bag_ids": ["kopi_flask", "torch", "old_phone"],
		"notebook": ["Clue 1"],
	}
	assert_eq(SaveManager.save_atomic(TEST_SAVE_PATH, v1_save), OK)

	var migrated := SaveManager.load_save(TEST_SAVE_PATH)
	assert_false(migrated.is_empty(), "v1 save loads and migrates")
	assert_eq(int(migrated["version"]), SaveManager.SAVE_VERSION, "bumped to current version")
	assert_eq(int(migrated["run_seed"]), 9001, "seed migrated to run_seed")
	assert_true(migrated["bag"] is Array and migrated["bag"].size() == 3, "bag_ids migrated to bag")
	assert_eq(int(migrated["district_depth"]), 1, "default depth added")

	# Custom migration hook test (v2 -> v3)
	SaveManager.register_migration(2, func(d: Dictionary) -> Dictionary:
		var out := d.duplicate(true)
		out["migrated_flag"] = true
		return out
	)
	var v3_loaded := SaveManager.load_save(TEST_SAVE_PATH, 3)
	assert_eq(int(v3_loaded["version"]), 3, "custom migration hook bumped version to 3")
	assert_true(bool(v3_loaded.get("migrated_flag", false)), "custom migration hook executed")

	# Newer unsupported version refused
	var future_save := {"version": 99, "money": 10, "night": 1, "composure": 8}
	assert_eq(SaveManager.save_atomic(TEST_SAVE_PATH, future_save), OK)
	var refused := SaveManager.load_save(TEST_SAVE_PATH)
	assert_true(refused.is_empty(), "future save version refused cleanly")
