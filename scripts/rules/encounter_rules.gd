class_name EncounterRules
extends RefCounted
## Pure-logic turn-based encounter rules: AP, card preview, intents, and free undo stack.

signal state_changed
signal card_played(card: CardData, log_text: String)
signal turn_resolved(log_text: String)
signal encounter_finished(outcome: int)

const DEFAULT_AP: int = 3
const DEFAULT_HAND_SIZE: int = 5
const INTENT_VERBS_ATTACK := ["threaten", "demand", "charge", "rush", "pressure", "scold"]
const INTENT_VERBS_TALK_BACK := ["haggle_back", "taunt"]
## Cards Ren can earn after winning an encounter (one copy each joins the deck).
const REWARD_CARD_IDS: Array[StringName] = [
	&"shoulder_check", &"kickstand_kick", &"chilli_packet", &"horn_blast",
	&"small_talk", &"show_docket", &"share_kopi", &"raincoat_hood",
	&"duck_behind_bin", &"fake_call", &"deep_breath", &"vault_railing",
]
const STARTER_CARD_IDS: Array[StringName] = [
	&"haggle", &"apologise", &"swing_helmet", &"dodge", &"distract", &"slip_away",
]
const INTENT_LABELS := {
	"threaten": "Threaten",
	"demand": "Demand",
	"charge": "Charge",
	"rush": "Rush",
	"pressure": "Pressure",
	"scold": "Scold",
	"guard": "Guard",
	"haggle_back": "Haggle-Back",
	"taunt": "Taunt",
	"wait": "Wait",
}

var opponent: OpponentData = null
var state: EncounterState = EncounterState.new()
var draw_per_turn: int = DEFAULT_HAND_SIZE

var _undo_stack: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func build_starter_deck() -> Array[CardData]:
	var specs: Array = [
		["res://data/cards/haggle.tres", 2],
		["res://data/cards/apologise.tres", 2],
		["res://data/cards/swing_helmet.tres", 2],
		["res://data/cards/dodge.tres", 2],
		["res://data/cards/distract.tres", 1],
		["res://data/cards/slip_away.tres", 1],
	]
	var deck: Array[CardData] = []
	for spec in specs:
		var card := load(spec[0]) as CardData
		if card == null:
			continue
		for _i in range(int(spec[1])):
			deck.append(card)
	return deck


## Starter deck plus one copy of every extra card the player has unlocked.
static func build_deck(unlocked: Array[StringName]) -> Array[CardData]:
	var deck := build_starter_deck()
	for cid in unlocked:
		if cid in STARTER_CARD_IDS:
			continue
		var card := load_card(cid)
		if card != null:
			deck.append(card)
	return deck


static func load_card(card_id: StringName) -> CardData:
	for path in ["res://data/cards/%s.tres" % card_id, "res://data/cards/enemy/%s.tres" % card_id]:
		if ResourceLoader.exists(path):
			return load(path) as CardData
	return null


## Up to `count` distinct reward cards the player does not own yet.
static func reward_choices(
	owned: Array[StringName], rng: RandomNumberGenerator, count: int = 3
) -> Array[CardData]:
	var pool: Array[StringName] = []
	for cid in REWARD_CARD_IDS:
		if not (cid in owned):
			pool.append(cid)
	var out: Array[CardData] = []
	while not pool.is_empty() and out.size() < count:
		var cid: StringName = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var card := load_card(cid)
		if card != null:
			out.append(card)
	return out


static func calculate_loss_penalty(current_money: int) -> int:
	if current_money <= 0:
		return 0
	return mini(current_money, maxi(5, int(floor(float(current_money) * 0.25))))


func start_encounter(
	p_opponent: OpponentData,
	p_deck: Array[CardData],
	p_ren_composure: int = 8,
	p_ren_max_composure: int = 10,
	p_seed: int = 0,
	p_draw_initial: bool = true
) -> void:
	opponent = p_opponent
	state = EncounterState.new()
	state.max_ap = DEFAULT_AP
	state.ap = DEFAULT_AP
	state.ren_max_composure = maxi(1, p_ren_max_composure)
	state.ren_composure = clampi(p_ren_composure, 1, state.ren_max_composure)
	if opponent != null:
		state.opp_max_resolve = maxi(1, opponent.max_composure)
		state.opp_resolve = state.opp_max_resolve
		state.opp_max_talk = maxi(1, opponent.patience)
	state.opp_talk = 0
	state.opp_guard = 0
	state.last_log = "Encounter started."
	_undo_stack.clear()

	if p_seed != 0:
		_rng.seed = p_seed
	else:
		_rng.randomize()

	for c in p_deck:
		if c != null:
			state.draw_pile.append(c)
	_shuffle_cards(state.draw_pile)
	if p_draw_initial and not state.draw_pile.is_empty():
		_draw_into_hand(draw_per_turn)
	state_changed.emit()


func get_current_intent() -> Dictionary:
	if opponent == null:
		return {"raw": "wait:0", "verb": "wait", "label": "Wait", "amount": 0, "kind": &"wait"}
	var raw := opponent.get_intent_for_turn(state.turn_index)
	var parts := raw.split(":")
	var verb := parts[0].strip_edges().to_lower()
	var amount := int(parts[1]) if parts.size() > 1 else 0
	var kind := &"wait"
	if verb in INTENT_VERBS_ATTACK:
		kind = &"attack"
	elif verb == "guard":
		kind = &"guard"
	elif verb in INTENT_VERBS_TALK_BACK:
		kind = &"haggle_back"
	var card: CardData = null
	if parts.size() > 2:
		card = load_card(StringName(parts[2].strip_edges()))
	var title: String = INTENT_LABELS.get(verb, verb.capitalize())
	var label := title if amount <= 0 else "%s %d" % [title, amount]
	if state.intent_skipped:
		label = "Skipped (%s)" % label
	return {
		"raw": raw,
		"verb": verb,
		"label": label,
		"amount": amount,
		"kind": kind,
		"skipped": state.intent_skipped,
		"card": card,
		"card_name": card.card_name if card != null else title,
	}


func can_play_card(card: CardData) -> Dictionary:
	if card == null:
		return {"ok": false, "reason": "No card selected."}
	if state.is_finished():
		return {"ok": false, "reason": "Encounter already ended."}
	if not (card in state.hand):
		return {"ok": false, "reason": "Card is not in hand."}
	if state.ap < card.ap_cost:
		return {"ok": false, "reason": "Need %d AP (have %d)." % [card.ap_cost, state.ap]}
	if card.effect_type == &"sneak" and not state.opponent_distracted:
		return {"ok": false, "reason": "Needs opponent Distracted (use Distract first)."}
	return {"ok": true, "reason": ""}


func preview_card(card: CardData, _target: Variant = null) -> Dictionary:
	var check := can_play_card(card)
	if not check.ok:
		return {
			"playable": false,
			"reason": check.reason,
			"ap_before": state.ap,
			"ap_after": state.ap,
			"ap_delta": 0,
			"resolve_before": state.opp_resolve,
			"resolve_after": state.opp_resolve,
			"resolve_delta": 0,
			"opp_guard_before": state.opp_guard,
			"opp_guard_after": state.opp_guard,
			"talk_before": state.opp_talk,
			"talk_after": state.opp_talk,
			"talk_delta": 0,
			"block_before": state.ren_block,
			"block_after": state.ren_block,
			"block_delta": 0,
			"composure_before": state.ren_composure,
			"composure_after": state.ren_composure,
			"skips_intent": false,
			"distracts_opponent": false,
			"outcome_after": state.outcome,
			"summary": check.reason,
		}
	var fx := _compute_card_effects(card)
	return {
		"playable": true,
		"reason": "",
		"ap_before": state.ap,
		"ap_after": state.ap - card.ap_cost + fx.ap_gain,
		"ap_delta": fx.ap_gain - card.ap_cost,
		"resolve_before": state.opp_resolve,
		"resolve_after": fx.resolve_after,
		"resolve_delta": fx.resolve_after - state.opp_resolve,
		"opp_guard_before": state.opp_guard,
		"opp_guard_after": fx.opp_guard_after,
		"talk_before": state.opp_talk,
		"talk_after": fx.talk_after,
		"talk_delta": fx.talk_after - state.opp_talk,
		"block_before": state.ren_block,
		"block_after": fx.block_after,
		"block_delta": fx.block_after - state.ren_block,
		"composure_before": state.ren_composure,
		"composure_after": state.ren_composure,
		"skips_intent": fx.intent_skipped,
		"distracts_opponent": fx.opponent_distracted,
		"outcome_after": fx.outcome_after,
		"summary": fx.summary,
	}


func play_card(card: CardData, _target: Variant = null) -> bool:
	var check := can_play_card(card)
	if not check.ok:
		return false
	_undo_stack.push_back(state.to_snapshot())
	var idx := state.hand.find(card)
	if idx >= 0:
		state.hand.remove_at(idx)
	state.discard_pile.append(card)
	state.ap -= card.ap_cost

	var fx := _compute_card_effects(card)
	state.ap += fx.ap_gain
	state.opp_guard = fx.opp_guard_after
	state.opp_resolve = fx.resolve_after
	state.opp_talk = fx.talk_after
	state.ren_block = fx.block_after
	state.intent_skipped = fx.intent_skipped
	state.opponent_distracted = fx.opponent_distracted
	state.outcome = fx.outcome_after
	state.last_log = "%s: %s" % [card.card_name, fx.summary]

	card_played.emit(card, state.last_log)
	state_changed.emit()
	if state.is_finished():
		encounter_finished.emit(state.outcome)
	return true


func can_undo() -> bool:
	return not state.undo_locked and not _undo_stack.is_empty()


func undo_count() -> int:
	return 0 if state.undo_locked else _undo_stack.size()


func undo() -> bool:
	if not can_undo():
		return false
	var snap: Dictionary = _undo_stack.pop_back()
	state.restore_snapshot(snap)
	state_changed.emit()
	return true


func lock_undo_on_reveal(reason: String = "") -> void:
	_undo_stack.clear()
	state.undo_locked = true
	if not reason.is_empty():
		state.last_log = reason
	state_changed.emit()


func apply_bag_item(item: ItemData) -> Dictionary:
	if item == null or state.is_finished():
		return {"ok": false, "summary": "Cannot use item right now."}
	if not item.usable_in_encounter:
		return {"ok": false, "summary": "%s is only for exploring the district." % item.item_name}

	_undo_stack.clear()
	state.undo_locked = true
	var msg := ""
	match item.effect_type:
		&"composure":
			var before := state.ren_composure
			state.ren_composure = mini(state.ren_max_composure, before + item.effect_amount)
			msg = "Drank %s: Composure %d -> %d." % [item.item_name, before, state.ren_composure]
		&"block":
			state.ren_block += item.effect_amount
			msg = "Used %s: +%d Block." % [item.item_name, item.effect_amount]
		&"evade":
			state.intent_skipped = true
			state.opponent_distracted = true
			msg = "Opened %s: skipped opponent move & Distracted." % item.item_name
		&"talk":
			var before_t := state.opp_talk
			state.opp_talk = mini(state.opp_max_talk, before_t + item.effect_amount)
			msg = "Shared %s: Talk %d -> %d." % [item.item_name, before_t, state.opp_talk]
			if state.opp_talk >= state.opp_max_talk:
				state.outcome = EncounterState.Outcome.WON_TALK
		&"ap":
			state.ap += item.effect_amount
			msg = "Used %s: +%d AP." % [item.item_name, item.effect_amount]
		_:
			return {"ok": false, "summary": "No effect in encounter."}

	state.last_log = msg
	state_changed.emit()
	if state.is_finished():
		encounter_finished.emit(state.outcome)
	return {"ok": true, "summary": msg}


func reveal_draw(count: int = 1) -> Array[CardData]:
	lock_undo_on_reveal("New card revealed.")
	var drawn := _draw_into_hand(count)
	state_changed.emit()
	return drawn


func end_turn() -> void:
	if state.is_finished():
		return
	_undo_stack.clear()
	state.undo_locked = true
	state.opp_guard = 0

	var intent := get_current_intent()
	var log_msg := _resolve_opponent_intent(intent)
	state.last_log = log_msg

	if state.ren_composure <= 0:
		state.outcome = EncounterState.Outcome.LOST
		turn_resolved.emit(log_msg)
		state_changed.emit()
		encounter_finished.emit(state.outcome)
		return

	state.turn_index += 1
	state.ap = state.max_ap
	state.ren_block = 0
	state.undo_locked = false
	_cycle_hand_for_next_turn()
	turn_resolved.emit(log_msg)
	state_changed.emit()


func _compute_card_effects(card: CardData) -> Dictionary:
	var resolve_after := state.opp_resolve
	var opp_guard_after := state.opp_guard
	var talk_after := state.opp_talk
	var block_after := state.ren_block
	var intent_skipped := state.intent_skipped
	var opponent_distracted := state.opponent_distracted
	var outcome_after := state.outcome
	var ap_gain := 0
	var parts: PackedStringArray = []

	match card.effect_type:
		&"fight":
			var dmg := maxi(0, card.effect_amount)
			var absorbed := 0 if &"pierce" in card.tags else mini(opp_guard_after, dmg)
			opp_guard_after -= absorbed
			var hp_dmg := dmg - absorbed
			resolve_after = maxi(0, resolve_after - hp_dmg)
			if absorbed > 0:
				parts.append("Guard %d -> %d" % [state.opp_guard, opp_guard_after])
			parts.append("Resolve %d -> %d" % [state.opp_resolve, resolve_after])
			if card.secondary_amount > 0:
				block_after += card.secondary_amount
				parts.append("blocks %d" % block_after)
			if resolve_after == 0:
				outcome_after = EncounterState.Outcome.WON_FIGHT
		&"talk":
			var gain := maxi(0, card.effect_amount)
			talk_after = mini(state.opp_max_talk, talk_after + gain)
			parts.append("Talk %d -> %d" % [state.opp_talk, talk_after])
			if card.secondary_amount > 0:
				block_after += card.secondary_amount
				parts.append("blocks %d" % block_after)
			if talk_after >= state.opp_max_talk:
				outcome_after = EncounterState.Outcome.WON_TALK
		&"block":
			block_after += maxi(0, card.effect_amount)
			parts.append("blocks %d (%d -> %d)" % [card.effect_amount, state.ren_block, block_after])
		&"distract":
			intent_skipped = true
			opponent_distracted = true
			var intent_info := get_current_intent()
			if card.secondary_amount > 0:
				talk_after = mini(state.opp_max_talk, talk_after + card.secondary_amount)
				parts.append("Talk %d -> %d" % [state.opp_talk, talk_after])
				if talk_after >= state.opp_max_talk:
					outcome_after = EncounterState.Outcome.WON_TALK
			parts.append("Skips %s, enables Slip Away" % intent_info.label)
		&"focus":
			ap_gain = maxi(0, card.effect_amount)
			parts.append("+%d AP" % ap_gain)
		&"sneak":
			outcome_after = EncounterState.Outcome.WON_SNEAK
			parts.append("Sneak past (ends encounter)")

	return {
		"resolve_after": resolve_after,
		"opp_guard_after": opp_guard_after,
		"talk_after": talk_after,
		"block_after": block_after,
		"intent_skipped": intent_skipped,
		"opponent_distracted": opponent_distracted,
		"outcome_after": outcome_after,
		"ap_gain": ap_gain,
		"summary": ", ".join(parts),
	}


func _resolve_opponent_intent(intent: Dictionary) -> String:
	var opp_name := opponent.opponent_name if opponent != null else "Opponent"
	if state.intent_skipped:
		state.intent_skipped = false
		state.opponent_distracted = true
		return "%s is distracted and skips %s." % [opp_name, intent.verb.capitalize()]

	state.opponent_distracted = false
	var amount: int = int(intent.amount)
	match intent.kind:
		&"attack":
			var blocked := mini(state.ren_block, amount)
			var loss := amount - blocked
			state.ren_composure = maxi(0, state.ren_composure - loss)
			if blocked > 0:
				return "%s uses %s (blocked %d, -%d Composure)." % [opp_name, intent.label, blocked, loss]
			return "%s uses %s (-%d Composure)." % [opp_name, intent.label, loss]
		&"guard":
			state.opp_guard += amount
			return "%s raises %d Guard." % [opp_name, amount]
		&"haggle_back":
			var prev_talk := state.opp_talk
			state.opp_talk = maxi(0, state.opp_talk - amount)
			return "%s pushes back (Talk %d -> %d)." % [opp_name, prev_talk, state.opp_talk]
	return "%s watches warily." % opp_name


func _cycle_hand_for_next_turn() -> void:
	var kept: Array[CardData] = []
	for c in state.hand:
		if &"retain" in c.tags:
			kept.append(c)
		else:
			state.discard_pile.append(c)
	state.hand = kept
	var needed := maxi(0, draw_per_turn - state.hand.size())
	if needed > 0 and not (state.draw_pile.is_empty() and state.discard_pile.is_empty()):
		_draw_into_hand(needed)


func _draw_into_hand(count: int) -> Array[CardData]:
	var drawn: Array[CardData] = []
	for _i in range(count):
		if state.draw_pile.is_empty():
			if state.discard_pile.is_empty():
				break
			state.draw_pile = state.discard_pile.duplicate()
			state.discard_pile.clear()
			_shuffle_cards(state.draw_pile)
		var card: CardData = state.draw_pile.pop_back()
		state.hand.append(card)
		drawn.append(card)
	return drawn


func _shuffle_cards(cards: Array[CardData]) -> void:
	for i in range(cards.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := cards[i]
		cards[i] = cards[j]
		cards[j] = tmp
