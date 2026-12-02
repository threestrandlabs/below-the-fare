extends Control
## Turn-based comic-noir encounter scene driven by EncounterRules.

const OPPONENT_PATHS := {
	&"debt_collector": "res://data/opponents/debt_collector.tres",
	&"rival_rider": "res://data/opponents/rival_rider.tres",
	&"suspicious_uncle": "res://data/opponents/suspicious_uncle.tres",
}

var rules: EncounterRules = EncounterRules.new()
var _opponent: OpponentData
var _card_buttons: Array[Button] = []
var _hovered_card: CardData = null
var _finishing_started: bool = false
var _shake_tween: Tween
var _deck_specs: Array[Dictionary] = []
var _deck_counts: Dictionary = {}

@onready var composure_label: Label = %ComposureLabel
@onready var money_label: Label = %MoneyLabel
@onready var night_label: Label = %NightLabel
@onready var ap_top_label: Label = %ApTopLabel
@onready var location_label: Label = %LocationLabel

@onready var ren_panel: PanelContainer = %RenPanel
@onready var ren_portrait: PortraitCanvas = %RenPortrait
@onready var ren_composure_bar: ProgressBar = %RenComposureBar
@onready var ren_composure_text: Label = %RenComposureText
@onready var ren_block_label: Label = %RenBlockLabel
@onready var ren_ap_label: Label = %RenApLabel

@onready var opp_panel: PanelContainer = %OppPanel
@onready var intent_banner: PanelContainer = %IntentBanner
@onready var intent_icon: IntentIcon = %IntentIcon
@onready var intent_label: Label = %IntentLabel
@onready var opp_portrait: PortraitCanvas = %OppPortrait
@onready var opp_name_label: Label = %OppNameLabel
@onready var opp_desc_label: Label = %OppDescLabel
@onready var opp_resolve_bar: ProgressBar = %OppResolveBar
@onready var opp_resolve_text: Label = %OppResolveText
@onready var opp_talk_bar: ProgressBar = %OppTalkBar
@onready var opp_talk_text: Label = %OppTalkText
@onready var opp_status_label: Label = %OppStatusLabel

@onready var preview_title_label: Label = %PreviewTitleLabel
@onready var preview_body_label: Label = %PreviewBodyLabel
@onready var turn_log_label: Label = %TurnLogLabel
@onready var deck_summary_label: Label = %DeckSummaryLabel

@onready var notebook_btn: Button = %NotebookBtn
@onready var bag_btn: Button = %BagBtn
@onready var flee_btn: Button = %FleeBtn
@onready var hand_container: HBoxContainer = %HandContainer
@onready var undo_btn: Button = %UndoBtn
@onready var end_turn_btn: Button = %EndTurnBtn

@onready var info_popup: PanelContainer = %InfoPopup
@onready var info_title_label: Label = %InfoTitleLabel
@onready var info_body_label: Label = %InfoBodyLabel
@onready var info_close_btn: Button = %InfoCloseBtn
@onready var dialogue_box: DialogueBox = %DialogueBox


func _ready() -> void:
	theme = NoirTheme.create_theme()
	info_popup.visible = false

	_opponent = RunRules.scale_opponent_for_depth(
		_load_opponent(GameState.active_opponent_id),
		GameState.district_depth
	)
	var deck := EncounterRules.build_starter_deck()
	_index_deck(deck)
	var enc_seed := GameState.run_seed + GameState.turn_count * 31 + 17
	if GameState.debug_shot_mode and enc_seed == 17:
		enc_seed = 42
	rules.start_encounter(
		_opponent, deck, GameState.composure, GameState.max_composure, enc_seed, true
	)

	rules.state_changed.connect(_refresh_ui)
	rules.card_played.connect(_on_card_played)
	rules.turn_resolved.connect(_on_turn_resolved)
	rules.encounter_finished.connect(_on_encounter_finished)

	undo_btn.pressed.connect(_on_undo_pressed)
	end_turn_btn.pressed.connect(_on_end_turn_pressed)
	notebook_btn.pressed.connect(_on_notebook_pressed)
	bag_btn.pressed.connect(_on_bag_pressed)
	flee_btn.pressed.connect(_on_flee_pressed)
	info_close_btn.pressed.connect(_on_info_close_pressed)
	dialogue_box.dialogue_finished.connect(_on_dialogue_finished)

	_refresh_ui()
	_setup_opening()


func _setup_opening() -> void:
	if GameState.debug_shot_mode:
		dialogue_box.close_immediate()
		# Pre-select a playable card in debug screenshot mode so preview is visible.
		var target_idx := 0
		for i in range(rules.state.hand.size()):
			var c := rules.state.hand[i]
			if c.effect_type in [&"fight", &"talk"] and rules.can_play_card(c).ok:
				target_idx = i
				break
		if target_idx < _card_buttons.size():
			_card_buttons[target_idx].grab_focus()
			_on_card_hovered(rules.state.hand[target_idx])
		return

	var intro := _opponent.intro_line if not _opponent.intro_line.is_empty() else _opponent.description
	dialogue_box.show_lines([
		{
			"speaker": _opponent.opponent_name,
			"text": intro,
			"portrait_id": _opponent.portrait_id,
			"expression": &"tense",
		},
	])


func _load_opponent(opp_id: StringName) -> OpponentData:
	var path: String = OPPONENT_PATHS.get(opp_id, OPPONENT_PATHS[&"debt_collector"])
	var opp := load(path) as OpponentData
	if opp == null:
		opp = load(OPPONENT_PATHS[&"debt_collector"]) as OpponentData
	return opp


func _refresh_ui() -> void:
	var st := rules.state
	composure_label.text = "Composure %d/%d" % [st.ren_composure, st.ren_max_composure]
	money_label.text = "$%d" % GameState.money
	night_label.text = "Night %d" % GameState.night
	ap_top_label.text = "AP %d/%d" % [st.ap, st.max_ap]
	location_label.text = "Encounter  •  %s" % _opponent.opponent_name
	bag_btn.text = "Bag (%d)" % GameState.bag.size()

	ren_composure_bar.max_value = st.ren_max_composure
	ren_composure_bar.value = st.ren_composure
	ren_composure_text.text = "Composure %d / %d" % [st.ren_composure, st.ren_max_composure]
	ren_ap_label.text = "AP  %d / %d" % [st.ap, st.max_ap]
	ren_block_label.text = "Block +%d" % st.ren_block if st.ren_block > 0 else "Block 0"
	ren_block_label.modulate = Color("#f59d56") if st.ren_block > 0 else Color("#9e9990")

	var ren_expr := &"neutral"
	var won := st.outcome in [
		EncounterState.Outcome.WON_FIGHT,
		EncounterState.Outcome.WON_TALK,
		EncounterState.Outcome.WON_SNEAK,
	]
	if won:
		ren_expr = &"resolved"
	elif st.ren_composure <= 4:
		ren_expr = &"tense"
	ren_portrait.set_portrait(&"ren", ren_expr)

	var intent := rules.get_current_intent()
	intent_icon.intent_kind = intent.kind
	intent_icon.skipped = bool(intent.get("skipped", false))
	intent_label.text = "NEXT: %s" % intent.label

	opp_name_label.text = _opponent.opponent_name
	opp_desc_label.text = _opponent.description
	var opp_expr := &"neutral"
	if st.outcome == EncounterState.Outcome.WON_TALK:
		opp_expr = &"resolved"
	elif st.opp_resolve <= st.opp_max_resolve / 2 or st.opponent_distracted:
		opp_expr = &"tense"
	opp_portrait.set_portrait(_opponent.portrait_id, opp_expr)

	opp_resolve_bar.max_value = st.opp_max_resolve
	opp_resolve_bar.value = st.opp_resolve
	var guard_suffix := "  (Guard +%d)" % st.opp_guard if st.opp_guard > 0 else ""
	opp_resolve_text.text = "Resolve %d / %d%s" % [st.opp_resolve, st.opp_max_resolve, guard_suffix]

	opp_talk_bar.max_value = st.opp_max_talk
	opp_talk_bar.value = st.opp_talk
	opp_talk_text.text = "Talk %d / %d" % [st.opp_talk, st.opp_max_talk]

	if st.opponent_distracted:
		opp_status_label.text = "STATUS: DISTRACTED — Slip Away unlocked!"
		opp_status_label.visible = true
	else:
		opp_status_label.visible = false

	turn_log_label.text = "Turn %d\n%s" % [st.turn_index + 1, st.last_log]
	_refresh_deck_summary()
	undo_btn.disabled = not rules.can_undo() or st.is_finished()
	end_turn_btn.disabled = st.is_finished()

	_rebuild_hand_buttons()
	_refresh_preview()


func _index_deck(deck: Array[CardData]) -> void:
	_deck_counts.clear()
	_deck_specs.clear()
	var order: Array[StringName] = []
	var card_map: Dictionary = {}
	for c in deck:
		if c == null:
			continue
		if not _deck_counts.has(c.id):
			_deck_counts[c.id] = 0
			order.append(c.id)
			card_map[c.id] = c
		_deck_counts[c.id] = int(_deck_counts[c.id]) + 1
	for cid in order:
		var card: CardData = card_map[cid]
		_deck_specs.append({
			"id": cid,
			"name": card.card_name,
			"ap": card.ap_cost,
			"count": int(_deck_counts[cid]),
		})


func _refresh_deck_summary() -> void:
	var st := rules.state
	var total := st.hand.size() + st.draw_pile.size() + st.discard_pile.size()
	var lines: PackedStringArray = [
		"DECK (%d)  •  Draw %d / Discard %d" % [total, st.draw_pile.size(), st.discard_pile.size()],
	]
	for spec in _deck_specs:
		lines.append("%dx %s (%d AP)" % [spec["count"], spec["name"], spec["ap"]])
	deck_summary_label.text = "\n".join(lines)


func _rebuild_hand_buttons() -> void:
	for btn in _card_buttons:
		btn.queue_free()
	_card_buttons.clear()

	var st := rules.state
	for i in range(st.hand.size()):
		var card := st.hand[i]
		var check := rules.can_play_card(card)
		var copies := int(_deck_counts.get(card.id, 1))
		var copy_word := "copy" if copies == 1 else "copies"
		var btn := Button.new()
		btn.text = "[%s %d]" % [card.card_name, card.ap_cost]
		btn.tooltip_text = "%s (%d AP) — %d %s in deck (Draw %d / Discard %d)\n%s" % [
			card.card_name,
			card.ap_cost,
			copies,
			copy_word,
			st.draw_pile.size(),
			st.discard_pile.size(),
			card.description,
		]
		btn.custom_minimum_size = Vector2(144, 52)
		btn.focus_mode = Control.FOCUS_ALL
		if not check.ok:
			btn.modulate = Color(0.65, 0.63, 0.66, 0.85)
		btn.pressed.connect(_on_card_pressed.bind(card))
		btn.mouse_entered.connect(_on_card_hovered.bind(card))
		btn.focus_entered.connect(_on_card_hovered.bind(card))
		btn.mouse_exited.connect(_on_card_unhovered.bind(card))
		hand_container.add_child(btn)
		_card_buttons.append(btn)


func _refresh_preview() -> void:
	opp_resolve_text.modulate = Color.WHITE
	opp_talk_text.modulate = Color.WHITE
	if _hovered_card == null or not (_hovered_card in rules.state.hand):
		preview_title_label.text = "HOVER OR FOCUS A CARD"
		preview_body_label.text = rules.state.last_log
		opp_resolve_text.text = _base_resolve_text()
		opp_talk_text.text = _base_talk_text()
		return

	var prev := rules.preview_card(_hovered_card, _opponent)
	var copies := int(_deck_counts.get(_hovered_card.id, 1))
	var copy_note := "%dx in deck" % copies
	preview_title_label.text = "%s (%d AP  •  %s)" % [
		_hovered_card.card_name, _hovered_card.ap_cost, copy_note
	]
	if prev.playable:
		preview_body_label.text = "%s  —  %s" % [prev.summary, _hovered_card.description]
		if prev.resolve_delta != 0:
			opp_resolve_text.text = "Resolve %d -> %d" % [prev.resolve_before, prev.resolve_after]
			opp_resolve_text.modulate = Color("#f59d56")
		else:
			opp_resolve_text.text = _base_resolve_text()
		if prev.talk_delta != 0:
			opp_talk_text.text = "Talk %d -> %d" % [prev.talk_before, prev.talk_after]
			opp_talk_text.modulate = Color("#f59d56")
		else:
			opp_talk_text.text = _base_talk_text()
		if prev.block_delta != 0:
			ren_block_label.text = "Block %d -> %d" % [prev.block_before, prev.block_after]
			ren_block_label.modulate = Color("#f59d56")
	else:
		preview_body_label.text = "%s  (%s)" % [prev.reason, _hovered_card.description]
		opp_resolve_text.text = _base_resolve_text()
		opp_talk_text.text = _base_talk_text()


func _base_resolve_text() -> String:
	var st := rules.state
	var guard_suffix := "  (Guard +%d)" % st.opp_guard if st.opp_guard > 0 else ""
	return "Resolve %d / %d%s" % [st.opp_resolve, st.opp_max_resolve, guard_suffix]


func _base_talk_text() -> String:
	return "Talk %d / %d" % [rules.state.opp_talk, rules.state.opp_max_talk]


func _on_card_hovered(card: CardData) -> void:
	_hovered_card = card
	_refresh_preview()


func _on_card_unhovered(card: CardData) -> void:
	if _hovered_card == card:
		_hovered_card = null
		_refresh_preview()


func _on_card_pressed(card: CardData) -> void:
	if not rules.can_play_card(card).ok:
		_hovered_card = card
		_refresh_preview()
		return
	AudioManager.play_ui_click()
	_hovered_card = null
	rules.play_card(card, _opponent)
	if not _card_buttons.is_empty() and not rules.state.is_finished():
		_card_buttons[0].grab_focus()


func _on_card_played(card: CardData, _log_text: String) -> void:
	if card.effect_type == &"fight":
		_nudge_panel(opp_panel, Vector2(10, -4))
	elif card.effect_type == &"talk":
		_nudge_panel(opp_panel, Vector2(0, -6))
	else:
		_nudge_panel(ren_panel, Vector2(-6, -4))


func _on_turn_resolved(_log_text: String) -> void:
	_nudge_panel(ren_panel, Vector2(-12, 4))


func _nudge_panel(panel: Control, delta: Vector2) -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	panel.pivot_offset = panel.size * 0.5
	panel.position += delta
	_shake_tween = create_tween()
	_shake_tween.tween_property(panel, "position", panel.position - delta, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_undo_pressed() -> void:
	AudioManager.play_ui_click()
	_hovered_card = null
	rules.undo()
	if not _card_buttons.is_empty():
		_card_buttons[0].grab_focus()


func _on_end_turn_pressed() -> void:
	AudioManager.play_ui_click()
	_hovered_card = null
	rules.end_turn()
	if not _card_buttons.is_empty() and not rules.state.is_finished():
		_card_buttons[0].grab_focus()


func _on_encounter_finished(outcome: int) -> void:
	if _finishing_started:
		return
	_finishing_started = true
	GameState.set_composure(rules.state.ren_composure)

	var line := ""
	var expr := &"resolved"
	match outcome:
		EncounterState.Outcome.WON_FIGHT:
			GameState.add_money(_opponent.reward_money, true)
			line = _opponent.win_fight_line
			if line.is_empty():
				line = "Backed off. Found $%d on the meter." % _opponent.reward_money
		EncounterState.Outcome.WON_TALK:
			GameState.add_money(_opponent.reward_money, true)
			line = _opponent.win_talk_line
			if line.is_empty():
				line = "Calmed down and waved you through (+$%d)." % _opponent.reward_money
		EncounterState.Outcome.WON_SNEAK:
			line = _opponent.win_sneak_line
			if line.is_empty():
				line = "Slipped into the side stairwell unseen."
		EncounterState.Outcome.LOST:
			expr = &"tense"
			var penalty := RunRules.calculate_composure_zero_cut(
				GameState.run_earnings, GameState.money
			)
			line = _opponent.lose_line
			if line.is_empty():
				line = "Head spinning. Dropped $%d while scrambling home." % penalty

	dialogue_box.show_lines([
		{
			"speaker": _opponent.opponent_name,
			"text": line,
			"portrait_id": _opponent.portrait_id,
			"expression": expr,
		},
	])


func _on_dialogue_finished() -> void:
	if _finishing_started:
		GameState.finish_encounter(_opponent.id, rules.state.outcome)
		return
	if not _card_buttons.is_empty():
		_card_buttons[0].grab_focus()


func _on_notebook_pressed() -> void:
	AudioManager.play_ui_click()
	_clear_popup_item_buttons()
	var lines: PackedStringArray = []
	for entry in GameState.notebook:
		lines.append("- " + entry)
	_show_info("Notebook", "\n".join(lines) if not lines.is_empty() else "No clues yet.")


func _on_bag_pressed() -> void:
	AudioManager.play_ui_click()
	_clear_popup_item_buttons()
	if GameState.bag.is_empty():
		_show_info("Delivery Bag", "Bag is empty.")
		return
	var lines: PackedStringArray = []
	var box := info_popup.get_node("InfoVBox") as VBoxContainer
	var insert_idx := box.get_child_count() - 1
	for item in GameState.bag:
		if item == null:
			continue
		lines.append("- %s: %s" % [item.item_name, item.description])
		if item.usable_in_encounter:
			var use_btn := Button.new()
			use_btn.name = "BagUseBtn_%s" % String(item.id)
			use_btn.text = "Use %s" % item.item_name
			use_btn.pressed.connect(_on_use_bag_item.bind(item.id))
			box.add_child(use_btn)
			box.move_child(use_btn, insert_idx)
			insert_idx += 1
	_show_info("Delivery Bag", "\n".join(lines))


func _on_use_bag_item(item_id: StringName) -> void:
	var candidate: ItemData = null
	for it in GameState.bag:
		if it != null and it.id == item_id:
			candidate = it
			break
	if candidate == null or not candidate.usable_in_encounter:
		return
	var used := GameState.consume_bag_item(item_id)
	if used == null:
		return
	AudioManager.play_payout()
	info_popup.visible = false
	_clear_popup_item_buttons()
	rules.apply_bag_item(used)
	GameState.set_composure(rules.state.ren_composure)
	if not _card_buttons.is_empty() and not rules.state.is_finished():
		_card_buttons[0].grab_focus()


func _clear_popup_item_buttons() -> void:
	var box := info_popup.get_node("InfoVBox") as VBoxContainer
	for child in box.get_children():
		if child is Button and child != info_close_btn:
			child.queue_free()


func _on_flee_pressed() -> void:
	AudioManager.play_ui_click()
	GameState.set_composure(rules.state.ren_composure)
	GameState.finish_encounter(_opponent.id, EncounterState.Outcome.WON_SNEAK)


func _on_info_close_pressed() -> void:
	AudioManager.play_ui_click()
	_clear_popup_item_buttons()
	info_popup.visible = false
	if not _card_buttons.is_empty():
		_card_buttons[0].grab_focus()


func _show_info(title: String, body: String) -> void:
	info_title_label.text = title
	info_body_label.text = body
	info_popup.visible = true
	info_close_btn.grab_focus()
