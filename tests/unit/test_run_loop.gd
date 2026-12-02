extends GutTest
## Unit tests for Stage C run loop: jobs, bag size, return home, cuts, night, and items.

const COLLECTOR_PATH := "res://data/opponents/debt_collector.tres"


func before_each() -> void:
	GameState.reset_run(777)


func test_bag_must_be_exactly_three() -> void:
	var all_items := RunRules.load_all_items()
	assert_gte(all_items.size(), 5, "at least 5 item templates exist")

	assert_false(RunRules.validate_bag([]).ok, "empty bag rejected")
	assert_false(RunRules.validate_bag([all_items[0], all_items[1]]).ok, "2 items rejected")
	assert_false(
		RunRules.validate_bag([all_items[0], all_items[1], all_items[2], all_items[3]]).ok,
		"4 items rejected"
	)
	assert_false(
		RunRules.validate_bag([all_items[0], all_items[0], all_items[1]]).ok,
		"duplicate items rejected"
	)

	var valid_three: Array[ItemData] = [all_items[0], all_items[1], all_items[2]]
	assert_true(RunRules.validate_bag(valid_three).ok, "3 distinct items accepted")
	assert_false(GameState.set_bag_items([all_items[0], all_items[1]]), "GameState rejects 2 items")
	assert_true(GameState.set_bag_items(valid_three), "GameState accepts 3 distinct items")
	assert_eq(GameState.bag.size(), 3, "GameState holds 3 items")


func test_job_payout_adds_money_once_and_scales_with_depth() -> void:
	var job := RunRules.load_job(&"hawker_bargain")
	assert_not_null(job)
	GameState.set_current_job(job)
	var before_money := GameState.money
	var expected_pay := RunRules.calculate_job_payout(job, 1)
	assert_eq(expected_pay, job.pay)

	var paid := GameState.complete_current_job()
	assert_eq(paid, expected_pay, "complete_current_job returns job pay")
	assert_eq(GameState.money, before_money + expected_pay, "money increased by payout")
	assert_eq(GameState.run_earnings, expected_pay, "run_earnings tracks payout")
	assert_true(GameState.job_completed, "job marked completed")
	assert_eq(GameState.complete_current_job(), 0, "cannot pay same job twice")

	# Deeper depth adds bonus pay
	GameState.go_deeper()
	var deeper_pay := RunRules.calculate_job_payout(job, GameState.district_depth)
	assert_gt(deeper_pay, job.pay, "deeper district pays more")


func test_go_home_keeps_money_and_persistent_state_while_clearing_run_state() -> void:
	var job := RunRules.load_job(&"late_delivery")
	GameState.set_current_job(job)
	GameState.complete_current_job()
	GameState.set_composure(4)
	var money_after_job := GameState.money
	GameState.record_clue(&"clue_test", "Clue: Lift B4 key is under the counter.")
	GameState.flat_upgrades.append(&"kettle")
	GameState.temp_buffs["rain_warmth"] = 2

	var summary := GameState.return_home(false)
	assert_eq(int(summary["cut_lost"]), 0, "no cut on voluntary return home")
	assert_eq(GameState.money, money_after_job, "go home keeps all earned money")
	assert_eq(GameState.night, 2, "night increments on returning home")
	assert_eq(
		GameState.composure,
		GameState.max_composure,
		"resting at home restores composure to max"
	)
	assert_true("Clue: Lift B4 key is under the counter." in GameState.notebook, "clues kept")
	assert_true(&"kettle" in GameState.flat_upgrades, "flat upgrades kept")
	assert_true(&"haggle" in GameState.unlocked_cards, "unlocked cards kept")
	assert_true(GameState.temp_buffs.is_empty(), "temporary buffs lost at run end")
	assert_true(GameState.bag.is_empty(), "unused consumables lost at run end")
	assert_null(GameState.current_job, "active job cleared")
	assert_false(GameState.job_completed, "job_completed reset")
	assert_false(
		bool(RunRules.can_head_out(GameState.current_job, GameState.bag)["ok"]),
		"cannot head out after return until new job and 3 items chosen"
	)


func test_composure_zero_cut_reduces_earnings_and_increments_night() -> void:
	var job := RunRules.load_job(&"wrong_floor")
	GameState.set_current_job(job)
	var base_money := GameState.money
	var earned := GameState.complete_current_job()
	var total_before_cut := base_money + earned
	var expected_cut := RunRules.calculate_composure_zero_cut(earned, total_before_cut)
	assert_gt(expected_cut, 0, "composure-zero cut is positive")
	assert_lt(expected_cut, earned, "cut takes part of night cash, not everything")

	GameState.set_composure(0)
	var summary := GameState.return_home(true)
	assert_eq(int(summary["cut_lost"]), expected_cut)
	assert_eq(GameState.money, total_before_cut - expected_cut, "cut deducted from money")
	assert_eq(GameState.night, 2, "night increments even after composure zero")
	assert_eq(
		GameState.composure,
		GameState.max_composure,
		"composure restores to max at flat for next night"
	)


func test_pay_rent_story_flag_never_ends_game() -> void:
	assert_false(GameState.rent_paid)
	var ok_res := GameState.pay_rent()
	assert_true(ok_res.ok, "can pay $35 rent from starter $42")
	assert_true(GameState.rent_paid)
	assert_eq(GameState.money, 42 - GameState.rent_amount)

	# Second pay refused gracefully
	var dup_res := GameState.pay_rent()
	assert_false(dup_res.ok)

	# Short on cash refused gracefully without ending run
	GameState.reset_run(10)
	GameState.money = 12
	var short_res := GameState.pay_rent()
	assert_false(short_res.ok)
	assert_false(GameState.rent_paid)
	assert_eq(GameState.money, 12)


func test_district_generator_depth_and_reachability() -> void:
	var district_script := load("res://scripts/world/district.gd")
	var base_map: PackedStringArray = district_script.DISTRICT_MAP
	var gen1 := DistrictGenerator.generate(base_map, 1234, 1)
	var gen2 := DistrictGenerator.generate(base_map, 1234, 2)
	assert_eq(gen1["map_rows"].size(), 24)
	assert_eq(gen2["map_rows"].size(), 24)
	assert_false(gen1["clues"].is_empty(), "clues generated")

	var opp := load(COLLECTOR_PATH) as OpponentData
	var scaled := RunRules.scale_opponent_for_depth(opp, 3)
	assert_gt(scaled.max_composure, opp.max_composure, "deeper opponent has higher resolve")
	assert_gt(scaled.reward_money, opp.reward_money, "deeper opponent pays more")


func test_bag_items_usable_in_encounter() -> void:
	var opp := load(COLLECTOR_PATH) as OpponentData
	var rules := EncounterRules.new()
	rules.start_encounter(opp, EncounterRules.build_starter_deck(), 5, 10, 42, true)

	var kopi := RunRules.load_item(&"kopi_flask")
	var res_kopi := rules.apply_bag_item(kopi)
	assert_true(res_kopi.ok)
	assert_eq(rules.state.ren_composure, 8, "kopi restores +3 composure")

	var umbrella := RunRules.load_item(&"umbrella")
	var res_umb := rules.apply_bag_item(umbrella)
	assert_true(res_umb.ok)
	assert_true(rules.state.intent_skipped, "umbrella skips opponent move")
	assert_true(rules.state.opponent_distracted, "umbrella distracts opponent")


func test_head_out_requires_job_and_full_bag() -> void:
	var job := RunRules.load_job(&"late_delivery")
	var items := RunRules.load_all_items()
	var full_bag: Array[ItemData] = [items[0], items[1], items[2]]

	var neither := RunRules.can_head_out(null, [])
	assert_false(bool(neither["ok"]), "blocked when job and bag missing")
	assert_true("job" in String(neither["reason"]), "reason mentions job")
	assert_true("3 items" in String(neither["reason"]), "reason mentions 3 items")

	var no_bag := RunRules.can_head_out(job, [items[0]])
	assert_false(bool(no_bag["ok"]), "blocked with only 1 item")
	assert_true("1/3" in String(no_bag["reason"]), "reason shows current item count")

	var no_job := RunRules.can_head_out(null, full_bag)
	assert_false(bool(no_job["ok"]), "blocked without active job")
	assert_true("job" in String(no_job["reason"]), "reason mentions job")

	var ready := RunRules.can_head_out(job, full_bag)
	assert_true(bool(ready["ok"]), "allowed once job picked and 3 items packed")


func test_new_run_and_return_home_composure_consistency() -> void:
	GameState.reset_run(321)
	assert_eq(
		GameState.composure,
		GameState.max_composure,
		"new run starts at full composure"
	)
	GameState.change_composure(-4)
	assert_eq(GameState.composure, 6)
	GameState.return_home(false)
	assert_eq(
		GameState.composure,
		GameState.max_composure,
		"resting at home restores composure to max on Night 2"
	)
