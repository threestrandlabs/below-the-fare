extends GutTest
## Unit tests for pure-logic turn-based encounter rules.

var _haggle: CardData
var _dodge: CardData
var _distract: CardData
var _swing: CardData
var _apologise: CardData
var _slip_away: CardData
var _collector: OpponentData
var _rider: OpponentData
var _uncle: OpponentData


func before_each() -> void:
	_haggle = load("res://data/cards/haggle.tres") as CardData
	_dodge = load("res://data/cards/dodge.tres") as CardData
	_distract = load("res://data/cards/distract.tres") as CardData
	_swing = load("res://data/cards/swing_helmet.tres") as CardData
	_apologise = load("res://data/cards/apologise.tres") as CardData
	_slip_away = load("res://data/cards/slip_away.tres") as CardData
	_collector = load("res://data/opponents/debt_collector.tres") as OpponentData
	_rider = load("res://data/opponents/rival_rider.tres") as OpponentData
	_uncle = load("res://data/opponents/suspicious_uncle.tres") as OpponentData


func _make_rules(
	opp: OpponentData, hand_cards: Array[CardData], composure: int = 8, seed_val: int = 101
) -> EncounterRules:
	var rules := EncounterRules.new()
	rules.start_encounter(opp, EncounterRules.build_starter_deck(), composure, 10, seed_val, false)
	rules.state.hand = hand_cards.duplicate()
	return rules


func test_ap_spending_and_short_ap_refusal() -> void:
	var rules := _make_rules(_collector, [_swing, _haggle, _distract])
	assert_eq(rules.state.ap, 3, "starts with 3 AP")
	assert_true(rules.play_card(_swing), "Swing Helmet costs 2 AP")
	assert_eq(rules.state.ap, 1, "1 AP remaining")

	var check := rules.can_play_card(_distract)
	assert_false(check.ok, "Distract costs 2 AP and should be refused at 1 AP")
	assert_false(rules.play_card(_distract), "play_card refuses when AP is short")
	assert_eq(rules.state.ap, 1, "AP unchanged after refused play")
	assert_true(_distract in rules.state.hand, "refused card stays in hand")

	assert_true(rules.play_card(_haggle), "Haggle costs 1 AP and succeeds")
	assert_eq(rules.state.ap, 0, "0 AP remaining")


func test_multiple_undos_restore_exact_state() -> void:
	var hand: Array[CardData] = [_haggle, _dodge, _distract]
	var rules := _make_rules(_collector, hand)
	var baseline := rules.state.to_snapshot()

	assert_true(rules.play_card(_haggle))
	var after_first := rules.state.to_snapshot()
	assert_true(rules.play_card(_distract))
	assert_eq(rules.state.ap, 0)
	assert_eq(rules.state.opp_talk, 3)
	assert_true(rules.state.intent_skipped)
	assert_true(rules.state.opponent_distracted)
	assert_eq(rules.undo_count(), 2)

	assert_true(rules.undo(), "first undo pops Distract")
	assert_eq(rules.state.to_snapshot(), after_first, "matches state after Haggle")

	assert_true(rules.undo(), "second undo pops Haggle")
	assert_eq(rules.state.to_snapshot(), baseline, "matches initial state exactly")
	assert_false(rules.can_undo(), "no more plays to undo")


func test_undo_blocked_after_reveal_and_end_turn() -> void:
	var rules := _make_rules(_collector, [_haggle, _dodge])
	assert_true(rules.play_card(_haggle))
	assert_true(rules.can_undo())

	rules.reveal_draw(1)
	assert_false(rules.can_undo(), "undo blocked immediately after random draw reveal")
	assert_false(rules.undo(), "undo returns false after reveal")

	rules.end_turn()
	assert_false(rules.can_undo(), "undo still blocked across turn boundary")

	# Play in turn 2, then end turn -> cannot undo turn 2 play either.
	if not rules.state.hand.is_empty():
		var first_card := rules.state.hand[0]
		if rules.state.ap >= first_card.ap_cost:
			assert_true(rules.play_card(first_card))
			assert_true(rules.can_undo())
			rules.end_turn()
			assert_false(rules.can_undo(), "undo blocked after end_turn")


func test_intents_telegraphed_and_resolved() -> void:
	var rules := _make_rules(_collector, [_dodge, _haggle, _distract])
	var intent_t0 := rules.get_current_intent()
	assert_eq(intent_t0.label, "Threaten 3", "Turn 0 intent telegraphed")
	assert_eq(intent_t0.amount, 3)

	# Dodge blocks 3 damage from Threaten 3.
	assert_true(rules.play_card(_dodge))
	rules.end_turn()
	assert_eq(rules.state.ren_composure, 8, "Dodge blocked all 3 Threaten damage")
	assert_eq(rules.state.ren_block, 0, "Block clears on new player turn")

	# Turn 1 intent is Guard 2.
	var intent_t1 := rules.get_current_intent()
	assert_eq(intent_t1.label, "Guard 2", "Turn 1 intent telegraphed")
	rules.end_turn()
	assert_eq(rules.state.opp_guard, 2, "Guard 2 applied to opponent")

	# Turn 2 intent is Demand 4, skipped by Distract.
	rules.state.hand = [_distract, _slip_away]
	var intent_t2 := rules.get_current_intent()
	assert_eq(intent_t2.label, "Demand 4")
	assert_true(rules.play_card(_distract))
	assert_true(rules.get_current_intent().skipped, "Intent badge shows skipped")
	rules.end_turn()
	assert_eq(rules.state.ren_composure, 8, "Demand 4 was skipped by Distract")
	assert_true(rules.state.opponent_distracted, "Opponent stays distracted for Slip Away")


func test_preview_equals_actual_result_for_all_cards() -> void:
	var cards: Array[CardData] = [_swing, _haggle, _apologise, _dodge, _distract]
	for card in cards:
		var rules := _make_rules(_collector, [card])
		rules.state.opp_guard = 2
		var preview := rules.preview_card(card, _collector)
		assert_true(preview.playable, "Card should be playable: %s" % card.card_name)
		assert_true(rules.play_card(card, _collector))
		assert_eq(rules.state.ap, preview.ap_after, "AP matches preview: %s" % card.card_name)
		assert_eq(
			rules.state.opp_resolve,
			preview.resolve_after,
			"Resolve matches preview: %s" % card.card_name
		)
		assert_eq(
			rules.state.opp_guard,
			preview.opp_guard_after,
			"Opponent guard matches preview: %s" % card.card_name
		)
		assert_eq(
			rules.state.opp_talk,
			preview.talk_after,
			"Talk matches preview: %s" % card.card_name
		)
		assert_eq(
			rules.state.ren_block,
			preview.block_after,
			"Block matches preview: %s" % card.card_name
		)
		assert_eq(
			rules.state.intent_skipped,
			preview.skips_intent,
			"Skip flag matches preview: %s" % card.card_name
		)

	# Also verify Slip Away refuses before Distract and previews win after Distract.
	var sneak_rules := _make_rules(_rider, [_slip_away])
	assert_false(sneak_rules.preview_card(_slip_away, _rider).playable)
	sneak_rules.state.opponent_distracted = true
	var sneak_prev := sneak_rules.preview_card(_slip_away, _rider)
	assert_true(sneak_prev.playable)
	assert_eq(sneak_prev.outcome_after, EncounterState.Outcome.WON_SNEAK)
	assert_true(sneak_rules.play_card(_slip_away, _rider))
	assert_eq(sneak_rules.state.outcome, EncounterState.Outcome.WON_SNEAK)


func test_scripted_fight_win_in_3_to_5_turns() -> void:
	var rules := _make_rules(_collector, [_swing, _dodge])
	# Turn 1: Swing (5 dmg -> 7) + Dodge (blocks Threaten 3)
	assert_true(rules.play_card(_swing))
	assert_true(rules.play_card(_dodge))
	rules.end_turn()

	# Turn 2: Opponent telegraphs Guard 2; Swing drops Resolve 7 -> 2, then end_turn adds Guard 2.
	rules.state.hand = [_swing, _dodge]
	assert_true(rules.play_card(_swing))
	assert_eq(rules.state.opp_resolve, 2)
	rules.end_turn()
	assert_eq(rules.state.opp_guard, 2, "Guard 2 active entering Turn 3")

	# Turn 3: Swing (5 dmg) breaks Guard 2 and drops Resolve 2 -> 0.
	rules.state.hand = [_swing]
	assert_true(rules.play_card(_swing))
	assert_eq(rules.state.opp_resolve, 0)
	assert_eq(rules.state.outcome, EncounterState.Outcome.WON_FIGHT)
	assert_eq(rules.state.turn_index, 2, "Won on turn 3 (0-indexed 2)")


func test_scripted_talk_down_win_in_3_to_5_turns() -> void:
	var rules := _make_rules(_uncle, [_haggle, _apologise, _dodge])
	# Turn 1: Haggle (+3) + Apologise (+2, +2 block) -> Talk 5; Uncle Scold 2 blocked.
	assert_true(rules.play_card(_haggle))
	assert_true(rules.play_card(_apologise))
	rules.end_turn()
	assert_eq(rules.state.ren_composure, 8, "Apologise block absorbed Scold 2")

	# Turn 2: Apologise (+2) hits patience 7 -> immediate talk-down win.
	rules.state.hand = [_apologise]
	assert_true(rules.play_card(_apologise))
	assert_eq(rules.state.outcome, EncounterState.Outcome.WON_TALK)

	# Also verify Haggle-Back reduces Talk across a 4-turn scripted talk-down.

	var rules2 := _make_rules(_uncle, [_haggle])
	assert_true(rules2.play_card(_haggle)) # Talk = 3
	rules2.end_turn() # Uncle Scold 2 -> Ren Composure 6
	rules2.state.hand = [_apologise]
	assert_true(rules2.play_card(_apologise)) # Talk = 5
	rules2.end_turn() # Uncle Haggle-Back 2 -> Talk = 3
	assert_eq(rules2.state.opp_talk, 3, "Haggle-Back 2 reduced Talk from 5 to 3")
	rules2.state.hand = [_haggle, _dodge]
	assert_true(rules2.play_card(_haggle)) # Talk = 6
	rules2.end_turn() # Uncle Guard 3
	rules2.state.hand = [_apologise]
	assert_true(rules2.play_card(_apologise)) # Talk = 8 -> clamped 7 -> WON_TALK
	assert_eq(rules2.state.outcome, EncounterState.Outcome.WON_TALK)
	assert_eq(rules2.state.turn_index, 3, "Won talk-down on turn 4 (0-indexed 3)")


func test_composure_loss_outcome_and_cash_penalty() -> void:
	var rules := _make_rules(_rider, [_haggle], 3)
	# Rider Turn 0 intent is Charge 4. Ren has 3 Composure and no block.
	rules.end_turn()
	assert_eq(rules.state.ren_composure, 0, "Composure hits 0")
	assert_eq(rules.state.outcome, EncounterState.Outcome.LOST, "Encounter ends in loss")
	assert_eq(EncounterRules.calculate_loss_penalty(40), 10, "Loses 25% of $40 = $10")
	assert_eq(EncounterRules.calculate_loss_penalty(0), 0, "No negative cash")


func test_new_card_mechanics() -> void:
	var chilli := EncounterRules.load_card(&"chilli_packet")
	var shoulder := EncounterRules.load_card(&"shoulder_check")
	var breath := EncounterRules.load_card(&"deep_breath")
	var fake := EncounterRules.load_card(&"fake_call")
	var rules := _make_rules(_collector, [chilli, shoulder, breath, fake])
	rules.state.opp_guard = 5
	assert_true(rules.play_card(chilli))
	assert_eq(rules.state.opp_resolve, rules.state.opp_max_resolve - 3, "Chilli ignores Guard")
	assert_eq(rules.state.opp_guard, 5, "Guard untouched by pierce")
	assert_true(rules.play_card(shoulder))
	assert_eq(rules.state.ren_block, 2, "Shoulder Check also blocks")
	var ap_before := rules.state.ap
	var prev := rules.preview_card(breath)
	assert_true(rules.play_card(breath))
	assert_eq(rules.state.ap, ap_before + 1, "Deep Breath gains 1 AP")
	assert_eq(prev.ap_after, rules.state.ap, "Preview matches AP gain")
	assert_true(rules.play_card(fake))
	assert_true(rules.state.intent_skipped, "Fake Call skips the move")
	assert_eq(rules.state.opp_talk, 2, "Fake Call adds Talk")


func test_enemy_intents_carry_cards() -> void:
	for opp in [_collector, _rider, _uncle]:
		var rules := _make_rules(opp, [])
		for turn in range(opp.intent_pattern.size()):
			rules.state.turn_index = turn
			var intent := rules.get_current_intent()
			var card: CardData = intent.card
			assert_not_null(card, "%s turn %d has an enemy card" % [opp.id, turn])
			assert_true(&"enemy" in card.tags)
			assert_eq(card.effect_type, intent.kind, "card type matches intent kind")
			assert_eq(card.effect_amount, intent.amount, "card amount matches intent")


func test_deck_grows_with_unlocks_and_rewards_skip_owned() -> void:
	var base := EncounterRules.build_deck(GameState.DEFAULT_UNLOCKED_CARDS)
	assert_eq(base.size(), EncounterRules.build_starter_deck().size())
	var more: Array[StringName] = GameState.DEFAULT_UNLOCKED_CARDS.duplicate()
	more.append(&"share_kopi")
	assert_eq(EncounterRules.build_deck(more).size(), base.size() + 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var picks := EncounterRules.reward_choices(more, rng)
	assert_eq(picks.size(), 3)
	for c in picks:
		assert_ne(c.id, &"share_kopi", "owned cards are not offered")
	assert_eq(EncounterRules.REWARD_CARD_IDS.size(), 12)
	for cid in EncounterRules.REWARD_CARD_IDS:
		assert_not_null(EncounterRules.load_card(cid), "reward card loads: %s" % cid)
