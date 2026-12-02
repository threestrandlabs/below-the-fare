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
