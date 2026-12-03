extends Control
## Turn-based comic-noir encounter scene driven by EncounterRules.

const OPPONENT_PATHS := {
	&"debt_collector": "res://data/opponents/debt_collector.tres",
	&"rival_rider": "res://data/opponents/rival_rider.tres",
	&"suspicious_uncle": "res://data/opponents/suspicious_uncle.tres",
}

## Pacing for the turn sequence (seconds). Kept deliberately readable on touch.
const CARD_LIFT_TIME := 0.3
const CARD_SETTLE_TIME := 0.25
const ENEMY_BANNER_TIME := 0.55
const ENEMY_WINDUP_TIME := 0.5
const ENEMY_HIT_TIME := 1.0
const DEAL_STAGGER := 0.09
const FINISH_DELAY := 0.9

var rules: EncounterRules = EncounterRules.new()
var fx: EncounterFx
var _opponent: OpponentData
var _card_buttons: Array[Button] = []
var _hovered_card: CardData = null
## Portrait/touch: index of the card tapped once (tap again to play), -1 if none.
var _selected_index: int = -1
## True while a card or enemy-turn sequence is animating; input is ignored.
var _busy: bool = false
## Hand buttons start hidden and are dealt in after the opening or an enemy turn.
var _deal_hidden: bool = false
var _hand_row: CardFan
## Enlarged copy of the selected card, readable on phones; tap or swipe it up to play.
var _inspect: InkCard
var _inspect_catcher: Control
var _end_turn_pulse: Tween
var _end_turn_stuck: bool = false
var _bar_tweens: Dictionary = {}
var _finishing_started: bool = false
var _reward: CardRewardPick = null
## Desktop: the hovered card is zoomed only for the mouse, not keyboard focus.
var _zoom: bool = false
var _deck_specs: Array[Dictionary] = []
var _deck_counts: Dictionary = {}
var _is_portrait: bool = false
var _comic_style_landscape: StyleBox
var _intent_style_landscape: StyleBox
var _preview_style_landscape: StyleBox

@onready var top_bar: PanelContainer = $MainVBox/TopBar
@onready var top_margin: MarginContainer = $MainVBox/TopBar/TopMargin
@onready var top_hbox: BoxContainer = $MainVBox/TopBar/TopMargin/TopHBox
@onready var stats_flow: HFlowContainer = $MainVBox/TopBar/TopMargin/TopHBox/StatsFlow
@onready var top_buttons_row: HBoxContainer = $MainVBox/TopBar/TopMargin/TopHBox/TopButtonsRow
@onready var stage_margin: MarginContainer = $MainVBox/MiddleHBox/StageMargin
@onready var stage_vbox: VBoxContainer = $MainVBox/MiddleHBox/StageMargin/StageVBox
@onready var panels_hbox: HBoxContainer = (
	$MainVBox/MiddleHBox/StageMargin/StageVBox/PanelsHBox
)
@onready var ren_vbox: VBoxContainer = (
	$MainVBox/MiddleHBox/StageMargin/StageVBox/PanelsHBox/RenPanel/RenVBox
)
@onready var ren_status_row: HFlowContainer = (
	$MainVBox/MiddleHBox/StageMargin/StageVBox/PanelsHBox/RenPanel/RenVBox/RenStatusRow
)
@onready var opp_vbox: VBoxContainer = (
	$MainVBox/MiddleHBox/StageMargin/StageVBox/PanelsHBox/OppPanel/OppVBox
)
@onready var intent_hbox: HBoxContainer = (
	$MainVBox/MiddleHBox/StageMargin/StageVBox/PanelsHBox/OppPanel/OppVBox/IntentBanner/IntentHBox
)
@onready var preview_panel: PanelContainer = (
	$MainVBox/MiddleHBox/StageMargin/StageVBox/PreviewPanel
)
@onready var preview_scroll: ScrollContainer = (
	$MainVBox/MiddleHBox/StageMargin/StageVBox/PreviewPanel/PreviewScroll
)
@onready var hand_scroll: ScrollContainer = (
	$MainVBox/MiddleHBox/StageMargin/StageVBox/HandScroll
)
@onready var hand_scroll_vbox: VBoxContainer = (
	$MainVBox/MiddleHBox/StageMargin/StageVBox/HandScroll/HandScrollVBox
)
@onready var right_panel: PanelContainer = $MainVBox/MiddleHBox/RightPanel
@onready var right_vbox: VBoxContainer = $MainVBox/MiddleHBox/RightPanel/RightMargin/RightVBox
@onready var bottom_bar: PanelContainer = $MainVBox/BottomBar
@onready var bottom_margin: MarginContainer = $MainVBox/BottomBar/BottomMargin
@onready var bottom_hbox: HBoxContainer = $MainVBox/BottomBar/BottomMargin/BottomHBox

@onready var composure_label: Label = %ComposureLabel
@onready var money_label: Label = %MoneyLabel
@onready var night_label: Label = %NightLabel
@onready var ap_top_label: Label = %ApTopLabel
@onready var location_label: Label = %LocationLabel

@onready var ren_panel: PanelContainer = %RenPanel
@onready var ren_tag: Label = %RenTag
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
@onready var hand_container: BoxContainer = %HandContainer
@onready var undo_btn: Button = %UndoBtn
@onready var end_turn_btn: Button = %EndTurnBtn

@onready var info_popup: PanelContainer = %InfoPopup
@onready var info_title_label: Label = %InfoTitleLabel
@onready var info_body_label: Label = %InfoBodyLabel
@onready var info_close_btn: Button = %InfoCloseBtn
@onready var dialogue_box: DialogueBox = %DialogueBox


func _ready() -> void:
	info_popup.visible = false
	_comic_style_landscape = ren_panel.get_theme_stylebox("panel")
	_intent_style_landscape = intent_banner.get_theme_stylebox("panel")
	_preview_style_landscape = preview_panel.get_theme_stylebox("panel")

	_build_fx_nodes()
	Responsive.layout_changed.connect(_on_layout_changed)
	_apply_layout(Responsive.portrait)

	_opponent = RunRules.scale_opponent_for_depth(
		_load_opponent(GameState.active_opponent_id),
		GameState.district_depth
	)
	var deck := EncounterRules.build_deck(GameState.unlocked_cards)
	_index_deck(deck)
	var enc_seed := GameState.run_seed + GameState.turn_count * 31 + 17
	if GameState.debug_shot_mode and enc_seed == 17:
		enc_seed = 42
	rules.start_encounter(
		_opponent, deck, GameState.composure, GameState.max_composure, enc_seed, true
	)

	rules.state_changed.connect(_refresh_ui)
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


func open_debug_view(view_name: String) -> void:
	match view_name:
		"notebook", "info":
			_on_notebook_pressed()
		"bag":
			_on_bag_pressed()


func _on_layout_changed(is_portrait: bool) -> void:
	_apply_layout(is_portrait)
	_refresh_ui()


func _apply_layout(is_portrait: bool) -> void:
	_is_portrait = is_portrait
	fx.portrait = is_portrait
	theme = NoirTheme.create_theme(is_portrait)
	ren_portrait.portrait_crop = is_portrait
	opp_portrait.portrait_crop = is_portrait

	EncounterLayout.apply_top_bar_layout(self, is_portrait)
	EncounterLayout.apply_stage_layout(self, is_portrait)
	EncounterLayout.apply_bottom_bar_layout(self, is_portrait)
	EncounterLayout.apply_info_popup_layout(self, is_portrait)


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
			if _is_portrait:
				_selected_index = target_idx
				_refresh_ui()
			else:
				_card_buttons[target_idx].grab_focus()
				_on_card_hovered(rules.state.hand[target_idx])
		return

	_deal_hidden = true
	_rebuild_hand_buttons()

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
	location_label.text = (
		_opponent.opponent_name if _is_portrait
		else "Encounter  •  %s" % _opponent.opponent_name
	)
	bag_btn.text = "Bag (%d)" % GameState.bag.size()

	ren_tag.text = "REN" if _is_portrait else "REN  •  DELIVERY RIDER"
	ren_composure_bar.max_value = st.ren_max_composure
	_set_bar(ren_composure_bar, st.ren_composure)
	ren_composure_text.text = (
		"Composure %d/%d" % [st.ren_composure, st.ren_max_composure] if _is_portrait
		else "Composure %d / %d" % [st.ren_composure, st.ren_max_composure]
	)
	ren_ap_label.text = (
		"AP %d/%d" % [st.ap, st.max_ap] if _is_portrait
		else "AP  %d / %d" % [st.ap, st.max_ap]
	)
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
	var move_text := "%s %d" % [intent.card_name, intent.amount] if intent.amount > 0 \
		else String(intent.card_name)
	if bool(intent.get("skipped", false)):
		move_text = "Skipped (%s)" % move_text
	intent_label.text = move_text if _is_portrait else "NEXT: %s  (tap)" % move_text

	opp_name_label.text = _opponent.opponent_name
	opp_desc_label.text = _opponent.description
	var opp_expr := &"neutral"
	if st.outcome == EncounterState.Outcome.WON_TALK:
		opp_expr = &"resolved"
	elif st.opp_resolve <= st.opp_max_resolve / 2 or st.opponent_distracted:
		opp_expr = &"tense"
	opp_portrait.set_portrait(_opponent.portrait_id, opp_expr)

	opp_resolve_bar.max_value = st.opp_max_resolve
	_set_bar(opp_resolve_bar, st.opp_resolve)
	opp_resolve_text.text = _base_resolve_text()

	opp_talk_bar.max_value = st.opp_max_talk
	_set_bar(opp_talk_bar, st.opp_talk)
	opp_talk_text.text = _base_talk_text()

	if st.opponent_distracted:
		opp_status_label.text = "STATUS: DISTRACTED — Slip Away unlocked!"
		opp_status_label.visible = true
	else:
		opp_status_label.visible = false

	turn_log_label.text = "Turn %d\n%s" % [st.turn_index + 1, st.last_log]
	_refresh_deck_summary()
	_rebuild_hand_buttons()
	_refresh_preview()
	_refresh_action_buttons()


func _refresh_action_buttons() -> void:
	var st := rules.state
	undo_btn.disabled = _busy or not rules.can_undo() or st.is_finished()
	end_turn_btn.disabled = _busy or st.is_finished()
	for btn in [notebook_btn, bag_btn, flee_btn]:
		btn.disabled = _busy
	_set_end_turn_stuck(not _busy and not st.is_finished() and not _has_playable_card())


func _has_playable_card() -> bool:
	for card in rules.state.hand:
		if rules.can_play_card(card).ok:
			return true
	return false


## When no card can be played, End turn is the only move: make that unmissable.
func _set_end_turn_stuck(stuck: bool) -> void:
	end_turn_btn.text = "End turn  >>" if stuck else "End turn"
	if stuck == _end_turn_stuck:
		return
	_end_turn_stuck = stuck
	if _end_turn_pulse and _end_turn_pulse.is_valid():
		_end_turn_pulse.kill()
	end_turn_btn.modulate = Color.WHITE
	if not stuck:
		end_turn_btn.remove_theme_stylebox_override("normal")
		end_turn_btn.remove_theme_stylebox_override("hover")
		return
	var hot := EncounterLayout.card_box(Color("#5a2e12"), NoirTheme.ACCENT_ORANGE, 3)
	end_turn_btn.add_theme_stylebox_override("normal", hot)
	end_turn_btn.add_theme_stylebox_override("hover", hot)
	if _fast():
		return
	_end_turn_pulse = create_tween().set_loops()
	_end_turn_pulse.tween_property(end_turn_btn, "modulate", Color(1.35, 1.12, 0.85), 0.55) \
		.set_trans(Tween.TRANS_SINE)
	_end_turn_pulse.tween_property(end_turn_btn, "modulate", Color.WHITE, 0.55) \
		.set_trans(Tween.TRANS_SINE)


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
		if btn.get_parent() != null:
			btn.get_parent().remove_child(btn)
		btn.queue_free()
	_card_buttons.clear()

	var st := rules.state
	if _selected_index >= st.hand.size():
		_selected_index = -1
	for i in range(st.hand.size()):
		var card := st.hand[i]
		var check := rules.can_play_card(card)
		var btn := InkCard.new()
		_style_portrait_card(btn, i, card, check)
		btn.tooltip_text = ""  # The hover zoom shows everything; no OS tooltip on top.
		if not _is_portrait:
			# Desktop: hover (or keyboard focus) lifts and zooms; click plays.
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_entered.connect(_on_card_hovered.bind(card, true))
			btn.focus_entered.connect(_on_card_hovered.bind(card))
			btn.mouse_exited.connect(_on_card_unhovered.bind(card))
		btn.pressed.connect(_on_card_pressed.bind(i))
		btn.swiped_up.connect(_on_card_swiped.bind(i))
		if _deal_hidden:
			btn.modulate.a = 0.0
		_hand_row.add_child(btn)
		_card_buttons.append(btn)
	_hand_row.animate = not _fast()
	_hand_row.select(
		_selected_index if _is_portrait else (_hand_index(_hovered_card) if _zoom else -1)
	)
	_hand_row.relayout(false)
	_update_inspect()


## Touch card: everything needed to choose is printed on its face (no hover on phones).
func _style_portrait_card(btn: Button, idx: int, card: CardData, check: Dictionary) -> void:
	(btn as InkCard).setup(
		card, CardText.effect_short(rules, card), not check.ok, CardText.lock_reason(rules, card)
	)
	(btn as InkCard).highlighted = idx == _selected_index


func _refresh_preview() -> void:
	opp_resolve_text.modulate = Color.WHITE
	opp_talk_text.modulate = Color.WHITE
	var focus_card := _focused_card()
	if focus_card == null:
		var st := rules.state
		if _is_portrait:
			preview_title_label.text = "TURN %d  •  AP %d/%d" % [
				st.turn_index + 1, st.ap, st.max_ap
			]
		else:
			preview_title_label.text = "HOVER OR FOCUS A CARD"
		preview_body_label.text = _idle_hint()
		opp_resolve_text.text = _base_resolve_text()
		opp_talk_text.text = _base_talk_text()
		return

	var prev := rules.preview_card(focus_card, _opponent)
	var copies := int(_deck_counts.get(focus_card.id, 1))
	var copy_note := "%dx in deck" % copies
	preview_title_label.text = "%s (%d AP  •  %s)" % [
		focus_card.card_name, focus_card.ap_cost, copy_note
	]
	if prev.playable:
		preview_body_label.text = "%s  —  %s" % [prev.summary, focus_card.description]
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
		preview_body_label.text = "%s  (%s)" % [prev.reason, focus_card.description]
		opp_resolve_text.text = _base_resolve_text()
		opp_talk_text.text = _base_talk_text()


func _focused_card() -> CardData:
	var hand := rules.state.hand
	if _is_portrait:
		if _selected_index >= 0 and _selected_index < hand.size():
			return hand[_selected_index]
		return null
	if _hovered_card != null and _hovered_card in hand:
		return _hovered_card
	return null


## What to do next, plus what the opponent is about to do to you.
func _idle_hint() -> String:
	var st := rules.state
	if st.is_finished():
		return st.last_log
	var forecast := _intent_forecast()
	if not _has_playable_card():
		var why := "Out of AP." if st.ap == 0 else "Nothing playable."
		return "%s Tap END TURN >>\n%s" % [why, forecast]
	var how := "Tap a card to inspect it, tap again to play." if _is_portrait else st.last_log
	return "%s\nNext: %s" % [how, forecast]


func _intent_forecast() -> String:
	var st := rules.state
	var intent := rules.get_current_intent()
	var who := _opponent.opponent_name.get_slice(",", 0)
	if bool(intent.get("skipped", false)):
		return "%s is distracted and skips a move." % who
	var amount := int(intent.amount)
	match intent.kind:
		&"attack":
			var loss := maxi(0, amount - st.ren_block)
			if loss == 0:
				return "%s attacks for %d, fully blocked." % [who, amount]
			return "%s attacks: you lose %d Composure." % [who, loss]
		&"guard":
			return "%s raises %d Guard." % [who, amount]
		&"haggle_back":
			return "%s pushes back %d Talk." % [who, amount]
	return "%s waits." % who


func _base_resolve_text() -> String:
	var st := rules.state
	var guard_suffix := " (Guard +%d)" % st.opp_guard if st.opp_guard > 0 else ""
	if _is_portrait:
		return "Resolve %d/%d%s" % [st.opp_resolve, st.opp_max_resolve, guard_suffix]
	var land_guard := "  (Guard +%d)" % st.opp_guard if st.opp_guard > 0 else ""
	return "Resolve %d / %d%s" % [st.opp_resolve, st.opp_max_resolve, land_guard]


func _base_talk_text() -> String:
	if _is_portrait:
		return "Talk %d/%d" % [rules.state.opp_talk, rules.state.opp_max_talk]
	return "Talk %d / %d" % [rules.state.opp_talk, rules.state.opp_max_talk]


func _on_card_hovered(card: CardData, zoom: bool = false) -> void:
	_hovered_card = card
	_zoom = zoom
	if not _is_portrait and not _busy:
		_hand_row.select(_hand_index(card) if zoom else -1)
		var focus_idx := _hand_index(card)
		if focus_idx >= 0 and focus_idx < _card_buttons.size():
			(_card_buttons[focus_idx] as InkCard).highlighted = true
		_update_inspect()
	_refresh_preview()


func _on_card_unhovered(card: CardData) -> void:
	if _hovered_card == card:
		_hovered_card = null
		if not _is_portrait:
			_hand_row.select(-1)
			_update_inspect()
		_refresh_preview()


func _hand_index(card: CardData) -> int:
	return rules.state.hand.find(card) if card != null else -1


func _on_card_pressed(idx: int) -> void:
	if _busy or rules.state.is_finished() or idx >= rules.state.hand.size():
		return
	var card := rules.state.hand[idx]
	var check := rules.can_play_card(card)
	if _is_portrait and _selected_index != idx:
		# First tap only inspects: no accidental plays while scrolling or reading.
		AudioManager.play_ui_click()
		_select_card(idx)
		return
	if not check.ok:
		AudioManager.play_alert()
		_hovered_card = card
		_refresh_preview()
		if idx < _card_buttons.size():
			fx.shake(_card_buttons[idx], 6.0)
		return
	_play_card_sequence(idx)


func _select_card(idx: int) -> void:
	_selected_index = idx
	if _hand_row != null and _is_portrait:
		_hand_row.select(idx)
	for i in range(_card_buttons.size()):
		if _card_buttons[i] is InkCard:
			(_card_buttons[i] as InkCard).highlighted = i == idx
	_update_inspect()
	_refresh_preview()


func _on_card_swiped(idx: int) -> void:
	if _busy or rules.state.is_finished() or idx >= rules.state.hand.size():
		return
	if rules.can_play_card(rules.state.hand[idx]).ok:
		_play_card_sequence(idx)
		return
	_select_card(idx)
	AudioManager.play_alert()
	if idx < _card_buttons.size():
		fx.shake(_card_buttons[idx], 6.0)


## Shows the enlarged selected card above the hand (portrait only).
func _update_inspect() -> void:
	if _inspect == null:
		return
	var hand := rules.state.hand
	var idx := _selected_index if _is_portrait else (_hand_index(_hovered_card) if _zoom else -1)
	var show := not _busy and idx >= 0 and idx < hand.size() and not rules.state.is_finished()
	var was_visible := _inspect.visible
	_inspect.visible = show
	_inspect_catcher.visible = show and _is_portrait
	_inspect.mouse_filter = Control.MOUSE_FILTER_STOP if _is_portrait else Control.MOUSE_FILTER_IGNORE
	if not show:
		return
	var card := hand[idx]
	var check := rules.can_play_card(card)
	_inspect.setup(
		card, CardText.effect_short(rules, card), not check.ok, CardText.lock_reason(rules, card)
	)
	_inspect.tag_text = "TAP OR SWIPE UP TO PLAY" if check.ok and _is_portrait else ""
	# Rise out of the hand: overlap the top of the fan slightly.
	var fan_top := (
		_hand_row.get_global_rect().position.y - fx.get_global_rect().position.y + 24.0
	)
	var w := minf(236.0, fx.size.x * 0.56) if _is_portrait else 250.0
	var h := w * CardFan.CARD_ASPECT
	_inspect.size = Vector2(w, h)
	_inspect.position = Vector2((fx.size.x - w) * 0.5, maxf(4.0, fan_top - h - 2.0))
	if not _is_portrait and idx < _card_buttons.size():
		# Zoom sits right above the hovered card on desktop.
		var cr := _card_buttons[idx].get_global_rect()
		var cx := cr.get_center().x - fx.get_global_rect().position.x
		var top := cr.position.y - fx.get_global_rect().position.y
		_inspect.position = Vector2(
			clampf(cx - w * 0.5, 8.0, fx.size.x - w - 8.0),
			clampf(top - h + 30.0, 4.0, fx.size.y - h - 4.0)
		)
	_inspect.pivot_offset = Vector2(w * 0.5, h)
	_inspect_catcher.position = Vector2.ZERO
	_inspect_catcher.size = Vector2(fx.size.x, maxf(0.0, fan_top - 24.0))
	if not was_visible and not _fast():
		_inspect.scale = Vector2(0.6, 0.6)
		_inspect.modulate.a = 0.0
		var tw := _inspect.create_tween().set_parallel(true)
		tw.tween_property(_inspect, "scale", Vector2.ONE, 0.2) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_inspect, "modulate:a", 1.0, 0.12)


func _on_inspect_catcher_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _selected_index >= 0:
		_select_card(-1)


func _play_card_sequence(idx: int) -> void:
	var card := rules.state.hand[idx]
	var prev := rules.preview_card(card, _opponent)
	_set_busy(true)
	AudioManager.play_ui_click()
	if idx < _card_buttons.size() and not _fast():
		var btn := _card_buttons[idx]
		var lift := create_tween().set_parallel(true)
		if btn is InkCard:
			# The card flies at its target and burns away.
			var target := ren_panel if card.effect_type in [&"block", &"sneak"] else opp_panel
			var dest := target.get_global_rect().get_center() - btn.size * 0.5
			btn.z_index = 30
			lift.tween_property(btn, "global_position", dest, CARD_LIFT_TIME) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			lift.tween_property(btn, "rotation", 0.0, CARD_LIFT_TIME * 0.5)
			lift.tween_property(btn, "scale", Vector2(1.25, 1.25), CARD_LIFT_TIME)
			lift.tween_property(btn, "modulate", Color(1.6, 1.2, 0.8, 0.0), CARD_LIFT_TIME * 0.5) \
				.set_delay(CARD_LIFT_TIME * 0.6)
		else:
			btn.pivot_offset = btn.size * 0.5
			lift.tween_property(btn, "scale", Vector2(1.1, 1.1), CARD_LIFT_TIME * 0.4) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			lift.tween_property(btn, "modulate", Color(1.5, 1.2, 0.9, 0.0), CARD_LIFT_TIME) \
				.set_delay(CARD_LIFT_TIME * 0.3)
		await lift.finished
	_selected_index = -1
	_hovered_card = null
	rules.play_card(card, _opponent)
	EncounterBeats.card_played(self, card, prev)
	await _pause(CARD_SETTLE_TIME)
	if rules.state.is_finished():
		return
	_set_busy(false)


func _on_undo_pressed() -> void:
	if _busy:
		return
	AudioManager.play_ui_click()
	_hovered_card = null
	_selected_index = -1
	rules.undo()
	_focus_first_card()


func _on_end_turn_pressed() -> void:
	if _busy or rules.state.is_finished():
		return
	_run_enemy_turn()


## The opponent's move as a readable beat: banner, wind-up, lunge, hit, new hand.
func _run_enemy_turn() -> void:
	AudioManager.play_ui_click()
	_selected_index = -1
	_hovered_card = null
	_set_busy(true)
	var st := rules.state
	var intent := rules.get_current_intent()
	var before := {
		"composure": st.ren_composure,
		"block": st.ren_block,
		"talk": st.opp_talk,
	}
	var who := _opponent.opponent_name.get_slice(",", 0).to_upper()
	fx.show_banner("%s'S MOVE" % who)
	await _pause(ENEMY_BANNER_TIME)
	fx.pop(intent_banner, 1.18)
	if intent.get("card") != null and not _fast():
		await EnemyCardShow.reveal(self, intent)
	else:
		await _pause(ENEMY_WINDUP_TIME)
	if not bool(intent.get("skipped", false)) and intent.kind == &"attack":
		fx.lunge(opp_panel, Vector2(-34.0, 8.0))
		await _pause(0.12)
	_deal_hidden = true
	rules.end_turn()
	EncounterBeats.turn_ended(self, intent, before)
	await _pause(ENEMY_HIT_TIME)
	if rules.state.is_finished():
		return
	fx.show_banner("YOUR TURN")
	_set_busy(false)
	_deal_in()


func _set_busy(busy: bool) -> void:
	_busy = busy
	_refresh_action_buttons()
	_update_inspect()
	if not busy:
		_refresh_preview()


func _focus_first_card() -> void:
	if _is_portrait or _card_buttons.is_empty() or rules.state.is_finished():
		return
	_card_buttons[0].grab_focus()


func _deal_in() -> void:
	_deal_hidden = false
	if _fast():
		for btn in _card_buttons:
			btn.modulate.a = 1.0
		return
	for i in range(_card_buttons.size()):
		var btn := _card_buttons[i]
		if not btn is InkCard:
			btn.pivot_offset = btn.size * 0.5
		btn.scale = Vector2(0.82, 0.82)
		btn.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(btn, "modulate:a", 1.0, 0.22).set_delay(DEAL_STAGGER * i)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.3).set_delay(DEAL_STAGGER * i) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioManager.play_step()
	_focus_first_card()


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

	# Let the final hit land and read before the closing line.
	await _pause(FINISH_DELAY)
	fx.show_banner(_outcome_banner(outcome), 1.1)
	await _pause(1.3)
	if outcome != EncounterState.Outcome.LOST and not _fast():
		await CardRewardPick.offer(self)
	dialogue_box.show_lines([
		{
			"speaker": _opponent.opponent_name,
			"text": line,
			"portrait_id": _opponent.portrait_id,
			"expression": expr,
		},
	])


func _outcome_banner(outcome: int) -> String:
	match outcome:
		EncounterState.Outcome.WON_FIGHT:
			return "THEY BACK DOWN"
		EncounterState.Outcome.WON_TALK:
			return "TALKED DOWN"
		EncounterState.Outcome.WON_SNEAK:
			return "SLIPPED AWAY"
		EncounterState.Outcome.LOST:
			return "NERVE BROKEN"
	return ""


func _on_dialogue_finished() -> void:
	if _finishing_started:
		GameState.finish_encounter(_opponent.id, rules.state.outcome)
		return
	if _deal_hidden:
		fx.show_banner("YOUR TURN")
		_deal_in()
	_focus_first_card()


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
			if _is_portrait:
				use_btn.custom_minimum_size = Vector2(120, 56)
				use_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				use_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				use_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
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
	_focus_first_card()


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
	_focus_first_card()


func _show_info(title: String, body: String) -> void:
	info_title_label.text = title
	info_body_label.text = body
	info_popup.visible = true
	info_close_btn.grab_focus()


## Screenshot/test runs skip every animation and wait.
func _fast() -> bool:
	return GameState.debug_shot_mode


func _pause(seconds: float) -> void:
	if _fast():
		return
	await get_tree().create_timer(seconds).timeout


func _set_bar(bar: ProgressBar, value: float) -> void:
	var key := bar.get_instance_id()
	if _bar_tweens.has(key) and (_bar_tweens[key] as Tween).is_valid():
		(_bar_tweens[key] as Tween).kill()
	if _fast() or not bar.is_inside_tree() or is_equal_approx(bar.value, value):
		bar.value = value
		return
	var tw := create_tween()
	tw.tween_property(bar, "value", value, 0.5).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)
	_bar_tweens[key] = tw


func _build_fx_nodes() -> void:
	_hand_row = CardFan.new()
	_hand_row.name = "HandFan"
	_hand_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_container.add_child(_hand_row)

	fx = EncounterFx.new()
	fx.name = "FxLayer"
	fx.fast = GameState.debug_shot_mode
	add_child(fx)
	move_child(fx, info_popup.get_index())

	# Tapping anywhere above the hand puts an inspected card back.
	_inspect_catcher = Control.new()
	_inspect_catcher.name = "InspectCatcher"
	_inspect_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_inspect_catcher.visible = false
	_inspect_catcher.gui_input.connect(_on_inspect_catcher_input)
	fx.add_child(_inspect_catcher)
	_inspect = InkCard.new()
	_inspect.name = "InspectCard"
	_inspect.visible = false
	_inspect.z_index = 40
	_inspect.pressed.connect(func() -> void: _on_card_pressed(_selected_index))
	_inspect.swiped_up.connect(func() -> void: _on_card_swiped(_selected_index))
	fx.add_child(_inspect)
	hand_scroll.item_rect_changed.connect(_update_inspect)
	_hand_row.item_rect_changed.connect(_update_inspect)
	EnemyCardShow.attach_peek(self)

	for bar in [ren_composure_bar, opp_resolve_bar, opp_talk_bar]:
		bar.step = 0.01
