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

	Responsive.layout_changed.connect(_on_layout_changed)
	_apply_layout(Responsive.portrait)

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
	theme = NoirTheme.create_theme(is_portrait)
	ren_portrait.portrait_crop = is_portrait
	opp_portrait.portrait_crop = is_portrait

	_apply_top_bar_layout(is_portrait)
	_apply_stage_layout(is_portrait)
	_apply_bottom_bar_layout(is_portrait)
	_apply_info_popup_layout(is_portrait)


func _apply_top_bar_layout(is_portrait: bool) -> void:
	top_hbox.vertical = is_portrait
	if is_portrait:
		top_bar.custom_minimum_size = Vector2.ZERO
		top_margin.add_theme_constant_override("margin_left", 6)
		top_margin.add_theme_constant_override("margin_right", 6)
		top_margin.add_theme_constant_override("margin_top", 4)
		top_margin.add_theme_constant_override("margin_bottom", 4)
		top_hbox.add_theme_constant_override("separation", 6)
		stats_flow.add_theme_constant_override("h_separation", 12)
		stats_flow.add_theme_constant_override("v_separation", 2)
		stats_flow.size_flags_vertical = Control.SIZE_FILL
		for lbl in [composure_label, money_label, night_label, ap_top_label, location_label]:
			lbl.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		location_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		top_buttons_row.visible = true
		top_buttons_row.add_theme_constant_override("separation", 8)
		top_buttons_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_reparent_in_order([notebook_btn, bag_btn, flee_btn], top_buttons_row, 0)
		for btn in [notebook_btn, bag_btn, flee_btn]:
			btn.custom_minimum_size = Vector2(120, 56)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
	else:
		top_bar.custom_minimum_size = Vector2(0, 60)
		top_margin.add_theme_constant_override("margin_left", 16)
		top_margin.add_theme_constant_override("margin_right", 16)
		top_margin.add_theme_constant_override("margin_top", 4)
		top_margin.add_theme_constant_override("margin_bottom", 4)
		top_hbox.add_theme_constant_override("separation", 16)
		stats_flow.add_theme_constant_override("h_separation", 36)
		stats_flow.add_theme_constant_override("v_separation", 4)
		stats_flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for lbl in [composure_label, money_label, night_label, ap_top_label]:
			lbl.add_theme_font_size_override("font_size", 24)
		location_label.add_theme_font_size_override("font_size", 22)
		location_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		top_buttons_row.visible = false
		_reparent_in_order([notebook_btn, bag_btn, flee_btn], right_vbox, 0)
		for btn in [notebook_btn, bag_btn, flee_btn]:
			btn.custom_minimum_size = Vector2(0, 50)
			btn.size_flags_horizontal = Control.SIZE_FILL
			btn.remove_theme_font_size_override("font_size")


func _apply_stage_layout(is_portrait: bool) -> void:
	if is_portrait:
		right_panel.visible = false
		stage_margin.add_theme_constant_override("margin_left", 8)
		stage_margin.add_theme_constant_override("margin_right", 8)
		stage_margin.add_theme_constant_override("margin_top", 6)
		stage_margin.add_theme_constant_override("margin_bottom", 6)
		stage_vbox.add_theme_constant_override("separation", 6)
		panels_hbox.add_theme_constant_override("separation", 8)
		panels_hbox.size_flags_vertical = Control.SIZE_FILL
		var compact_comic := _make_compact_style(_comic_style_landscape, 8, 6)
		ren_panel.add_theme_stylebox_override("panel", compact_comic)
		opp_panel.add_theme_stylebox_override("panel", compact_comic)
		intent_banner.add_theme_stylebox_override(
			"panel", _make_compact_style(_intent_style_landscape, 6, 4)
		)
		preview_panel.add_theme_stylebox_override(
			"panel", _make_compact_style(_preview_style_landscape, 10, 6)
		)
		ren_vbox.add_theme_constant_override("separation", 4)
		opp_vbox.add_theme_constant_override("separation", 4)
		ren_status_row.add_theme_constant_override("h_separation", 10)
		ren_status_row.add_theme_constant_override("v_separation", 2)
		intent_hbox.add_theme_constant_override("separation", 6)
		intent_icon.custom_minimum_size = Vector2(26, 26)
		intent_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ren_portrait.custom_minimum_size = Vector2(0, 130)
		opp_portrait.custom_minimum_size = Vector2(0, 130)
		ren_composure_bar.custom_minimum_size = Vector2(0, 16)
		opp_resolve_bar.custom_minimum_size = Vector2(0, 14)
		opp_talk_bar.custom_minimum_size = Vector2(0, 14)
		opp_desc_label.visible = false
		for lbl in [
			ren_tag, ren_composure_text, intent_label, opp_name_label,
			opp_resolve_text, opp_talk_text, opp_status_label,
			preview_title_label, preview_body_label, deck_summary_label,
		]:
			lbl.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for lbl in [ren_ap_label, ren_block_label]:
			lbl.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
			lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		preview_panel.custom_minimum_size = Vector2(0, 108)
		preview_scroll.custom_minimum_size = Vector2(0, 96)
		hand_scroll.visible = true
		hand_container.vertical = true
		hand_container.add_theme_constant_override("separation", 8)
		hand_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_reparent_in_order([hand_container, deck_summary_label], hand_scroll_vbox, 0)
	else:
		right_panel.visible = true
		stage_margin.add_theme_constant_override("margin_left", 20)
		stage_margin.add_theme_constant_override("margin_right", 20)
		stage_margin.add_theme_constant_override("margin_top", 12)
		stage_margin.add_theme_constant_override("margin_bottom", 10)
		stage_vbox.add_theme_constant_override("separation", 12)
		panels_hbox.add_theme_constant_override("separation", 18)
		panels_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ren_panel.add_theme_stylebox_override("panel", _comic_style_landscape)
		opp_panel.add_theme_stylebox_override("panel", _comic_style_landscape)
		intent_banner.add_theme_stylebox_override("panel", _intent_style_landscape)
		preview_panel.add_theme_stylebox_override("panel", _preview_style_landscape)
		ren_vbox.add_theme_constant_override("separation", 8)
		opp_vbox.add_theme_constant_override("separation", 8)
		ren_status_row.add_theme_constant_override("h_separation", 24)
		ren_status_row.add_theme_constant_override("v_separation", 4)
		intent_hbox.add_theme_constant_override("separation", 10)
		intent_icon.custom_minimum_size = Vector2(32, 32)
		intent_label.size_flags_horizontal = Control.SIZE_FILL
		intent_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		ren_portrait.custom_minimum_size = Vector2(260, 150)
		opp_portrait.custom_minimum_size = Vector2(260, 140)
		ren_composure_bar.custom_minimum_size = Vector2(0, 24)
		opp_resolve_bar.custom_minimum_size = Vector2(0, 20)
		opp_talk_bar.custom_minimum_size = Vector2(0, 20)
		opp_desc_label.visible = true
		ren_tag.add_theme_font_size_override("font_size", 20)
		ren_tag.autowrap_mode = TextServer.AUTOWRAP_OFF
		ren_composure_text.add_theme_font_size_override("font_size", 21)
		ren_composure_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		ren_ap_label.add_theme_font_size_override("font_size", 22)
		ren_ap_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		ren_block_label.add_theme_font_size_override("font_size", 22)
		ren_block_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		intent_label.add_theme_font_size_override("font_size", 22)
		opp_name_label.add_theme_font_size_override("font_size", 22)
		opp_name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		opp_resolve_text.add_theme_font_size_override("font_size", 19)
		opp_resolve_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		opp_talk_text.add_theme_font_size_override("font_size", 19)
		opp_talk_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		opp_status_label.add_theme_font_size_override("font_size", 18)
		opp_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		preview_title_label.add_theme_font_size_override("font_size", 20)
		preview_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		preview_body_label.add_theme_font_size_override("font_size", 20)
		preview_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		deck_summary_label.add_theme_font_size_override("font_size", 16)
		deck_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		preview_panel.custom_minimum_size = Vector2(0, 84)
		preview_scroll.custom_minimum_size = Vector2(0, 64)
		hand_scroll.visible = false
		hand_container.vertical = false
		hand_container.add_theme_constant_override("separation", 12)
		hand_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_reparent_in_order([hand_container], bottom_hbox, 0)
		_reparent_in_order([deck_summary_label], right_vbox, right_vbox.get_child_count())


func _apply_bottom_bar_layout(is_portrait: bool) -> void:
	if is_portrait:
		bottom_bar.custom_minimum_size = Vector2.ZERO
		bottom_margin.add_theme_constant_override("margin_left", 8)
		bottom_margin.add_theme_constant_override("margin_right", 8)
		bottom_margin.add_theme_constant_override("margin_top", 6)
		bottom_margin.add_theme_constant_override("margin_bottom", 6)
		bottom_hbox.add_theme_constant_override("separation", 10)
		undo_btn.custom_minimum_size = Vector2(120, 56)
		undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		undo_btn.size_flags_stretch_ratio = 1.0
		undo_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
		end_turn_btn.custom_minimum_size = Vector2(180, 56)
		end_turn_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		end_turn_btn.size_flags_stretch_ratio = 1.8
		end_turn_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
	else:
		bottom_bar.custom_minimum_size = Vector2(0, 84)
		bottom_margin.add_theme_constant_override("margin_left", 16)
		bottom_margin.add_theme_constant_override("margin_right", 12)
		bottom_margin.add_theme_constant_override("margin_top", 8)
		bottom_margin.add_theme_constant_override("margin_bottom", 8)
		bottom_hbox.add_theme_constant_override("separation", 14)
		undo_btn.custom_minimum_size = Vector2(130, 52)
		undo_btn.size_flags_horizontal = Control.SIZE_FILL
		undo_btn.size_flags_stretch_ratio = 1.0
		undo_btn.remove_theme_font_size_override("font_size")
		end_turn_btn.custom_minimum_size = Vector2(210, 52)
		end_turn_btn.size_flags_horizontal = Control.SIZE_FILL
		end_turn_btn.size_flags_stretch_ratio = 1.0
		end_turn_btn.remove_theme_font_size_override("font_size")


func _apply_info_popup_layout(is_portrait: bool) -> void:
	info_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if is_portrait:
		info_popup.custom_minimum_size = Vector2.ZERO
		info_popup.anchor_left = 0.0
		info_popup.anchor_right = 1.0
		info_popup.anchor_top = 0.14
		info_popup.anchor_bottom = 0.86
		info_popup.offset_left = 16.0
		info_popup.offset_right = -16.0
		info_popup.offset_top = 0.0
		info_popup.offset_bottom = 0.0
		info_popup.add_theme_stylebox_override("panel", NoirTheme.create_popup_box(16, 16))
		info_title_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_TITLE_SIZE)
		info_body_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		info_close_btn.custom_minimum_size = Vector2(160, 56)
		info_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_close_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
	else:
		info_popup.custom_minimum_size = Vector2(460, 220)
		info_popup.anchor_left = 0.5
		info_popup.anchor_right = 0.5
		info_popup.anchor_top = 0.5
		info_popup.anchor_bottom = 0.5
		info_popup.offset_left = -230.0
		info_popup.offset_right = 230.0
		info_popup.offset_top = -110.0
		info_popup.offset_bottom = 110.0
		info_popup.remove_theme_stylebox_override("panel")
		info_title_label.add_theme_font_size_override("font_size", 24)
		info_body_label.add_theme_font_size_override("font_size", 20)
		info_close_btn.custom_minimum_size = Vector2.ZERO
		info_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		info_close_btn.remove_theme_font_size_override("font_size")


func _make_compact_style(base: StyleBox, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var box := (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


func _reparent_in_order(nodes: Array[Control], target: Node, start_idx: int) -> void:
	for i in range(nodes.size()):
		var node := nodes[i]
		if node.get_parent() != target:
			node.reparent(target, false)
		var idx := mini(start_idx + i, target.get_child_count() - 1)
		target.move_child(node, idx)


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
	location_label.text = (
		_opponent.opponent_name if _is_portrait
		else "Encounter  •  %s" % _opponent.opponent_name
	)
	bag_btn.text = "Bag (%d)" % GameState.bag.size()

	ren_tag.text = "REN" if _is_portrait else "REN  •  DELIVERY RIDER"
	ren_composure_bar.max_value = st.ren_max_composure
	ren_composure_bar.value = st.ren_composure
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
	intent_label.text = intent.label if _is_portrait else "NEXT: %s" % intent.label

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
	opp_resolve_text.text = _base_resolve_text()

	opp_talk_bar.max_value = st.opp_max_talk
	opp_talk_bar.value = st.opp_talk
	opp_talk_text.text = _base_talk_text()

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
		btn.tooltip_text = "%s (%d AP) — %d %s in deck (Draw %d / Discard %d)\n%s" % [
			card.card_name,
			card.ap_cost,
			copies,
			copy_word,
			st.draw_pile.size(),
			st.discard_pile.size(),
			card.description,
		]
		if _is_portrait:
			var prev := rules.preview_card(card, _opponent)
			var outcome_line: String = prev.summary if prev.playable else prev.reason
			btn.text = "%s (%d AP)  —  %s\n%s" % [
				card.card_name, card.ap_cost, outcome_line, card.description
			]
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(120, 68)
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		else:
			btn.text = "[%s %d]" % [card.card_name, card.ap_cost]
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
		var st := rules.state
		if _is_portrait:
			preview_title_label.text = "TURN %d  •  DRAW %d / DISCARD %d" % [
				st.turn_index + 1, st.draw_pile.size(), st.discard_pile.size()
			]
		else:
			preview_title_label.text = "HOVER OR FOCUS A CARD"
		preview_body_label.text = st.last_log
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
	var guard_suffix := " (Guard +%d)" % st.opp_guard if st.opp_guard > 0 else ""
	if _is_portrait:
		return "Resolve %d/%d%s" % [st.opp_resolve, st.opp_max_resolve, guard_suffix]
	var land_guard := "  (Guard +%d)" % st.opp_guard if st.opp_guard > 0 else ""
	return "Resolve %d / %d%s" % [st.opp_resolve, st.opp_max_resolve, land_guard]


func _base_talk_text() -> String:
	if _is_portrait:
		return "Talk %d/%d" % [rules.state.opp_talk, rules.state.opp_max_talk]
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
