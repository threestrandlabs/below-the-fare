extends GutTest
## Unit tests for Resource data classes and GameState run state.


func test_card_data_tags() -> void:
	var card := CardData.new()
	card.id = &"haggle"
	card.card_name = "Haggle"
	card.ap_cost = 1
	card.tags = [&"talk"]
	assert_true(card.is_talk_card(), "talk tag recognized")
	assert_false(card.is_fight_card(), "not a fight card")


func test_opponent_data_intent_cycles() -> void:
	var opp := OpponentData.new()
	opp.opponent_name = "Debt Collector"
	opp.intent_pattern = PackedStringArray(["demand:3", "guard:2"])
	assert_eq(opp.get_intent_for_turn(0), "demand:3")
	assert_eq(opp.get_intent_for_turn(1), "guard:2")
	assert_eq(opp.get_intent_for_turn(2), "demand:3")


func test_game_state_reset_and_composure_clamping() -> void:
	GameState.reset_run(1234)
	assert_eq(GameState.bag.size(), 3, "starter bag holds 3 items")
	assert_eq(GameState.run_seed, 1234, "run seed recorded")
	GameState.set_composure(99)
	assert_eq(GameState.composure, GameState.max_composure, "composure clamps to max")
	GameState.change_composure(-20)
	assert_eq(GameState.composure, 0, "composure clamps to 0")


func test_all_card_and_opponent_tres_load() -> void:
	var card_paths := [
		"res://data/cards/haggle.tres",
		"res://data/cards/dodge.tres",
		"res://data/cards/distract.tres",
		"res://data/cards/swing_helmet.tres",
		"res://data/cards/apologise.tres",
		"res://data/cards/slip_away.tres",
	]
	for path in card_paths:
		var card := load(path) as CardData
		assert_not_null(card, "card loads: %s" % path)
		assert_false(card.card_name.is_empty(), "card has name: %s" % path)

	var opp_paths := [
		"res://data/opponents/debt_collector.tres",
		"res://data/opponents/rival_rider.tres",
		"res://data/opponents/suspicious_uncle.tres",
	]
	for path in opp_paths:
		var opp := load(path) as OpponentData
		assert_not_null(opp, "opponent loads: %s" % path)
		assert_gt(opp.max_composure, 0, "opponent has resolve: %s" % path)
		assert_gt(opp.patience, 0, "opponent has patience: %s" % path)
		assert_false(opp.intent_pattern.is_empty(), "opponent has intents: %s" % path)

	var jobs := RunRules.load_all_jobs()
	assert_eq(jobs.size(), 3, "all 3 job .tres files load")
	for job in jobs:
		assert_false(job.title.is_empty(), "job has title")
		assert_gt(job.pay, 0, "job has positive pay")

	var items := RunRules.load_all_items()
	assert_eq(items.size(), 6, "all 6 item .tres files load")
	for item in items:
		assert_false(item.item_name.is_empty(), "item has name")
		assert_gt(item.uses, 0, "item has positive uses")
