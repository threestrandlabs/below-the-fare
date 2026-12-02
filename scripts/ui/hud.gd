extends CanvasLayer
## Event-driven HUD adapting between landscape (top/right/bottom) and portrait phone layouts.

signal notebook_requested
signal bag_requested
signal go_home_requested
signal go_home_confirmed
signal go_deeper_confirmed
signal district_item_used(item: ItemData)
signal end_turn_requested

var _is_portrait: bool = false

@onready var root_control: Control = $RootControl
@onready var main_vbox: VBoxContainer = $RootControl/MainVBox
@onready var top_bar: PanelContainer = $RootControl/MainVBox/TopBar
@onready var top_margin: MarginContainer = $RootControl/MainVBox/TopBar/TopMargin
@onready var top_hbox: BoxContainer = $RootControl/MainVBox/TopBar/TopMargin/TopHBox
@onready var stats_flow: HFlowContainer = $RootControl/MainVBox/TopBar/TopMargin/TopHBox/StatsFlow
@onready var top_buttons_row: HBoxContainer = (
	$RootControl/MainVBox/TopBar/TopMargin/TopHBox/TopButtonsRow
)
@onready var map_viewport_area: Control = %MapViewportArea
@onready var right_panel: PanelContainer = $RootControl/MainVBox/MiddleHBox/RightPanel
@onready var right_vbox: VBoxContainer = (
	$RootControl/MainVBox/MiddleHBox/RightPanel/RightMargin/RightVBox
)
@onready var right_sep: HSeparator = (
	$RootControl/MainVBox/MiddleHBox/RightPanel/RightMargin/RightVBox/RightSep
)
@onready var bottom_bar: PanelContainer = $RootControl/MainVBox/BottomBar
@onready var bottom_margin: MarginContainer = $RootControl/MainVBox/BottomBar/BottomMargin
@onready var bottom_hbox: BoxContainer = $RootControl/MainVBox/BottomBar/BottomMargin/BottomHBox

@onready var composure_label: Label = %ComposureLabel
@onready var money_label: Label = %MoneyLabel
@onready var night_label: Label = %NightLabel
@onready var district_label: Label = %DistrictLabel
@onready var job_title_label: Label = %JobTitleLabel
@onready var job_hint_label: Label = %JobHintLabel
@onready var explore_hint_label: Label = %ExploreHintLabel
@onready var notebook_btn: Button = %NotebookBtn
@onready var bag_btn: Button = %BagBtn
@onready var go_home_btn: Button = %GoHomeBtn
@onready var end_turn_btn: Button = %EndTurnBtn
@onready var info_popup: PanelContainer = %InfoPopup
@onready var info_title_label: Label = %InfoTitleLabel
@onready var info_body_label: Label = %InfoBodyLabel
@onready var popup_actions_box: VBoxContainer = %PopupActionsBox
@onready var info_close_btn: Button = %InfoCloseBtn


func _ready() -> void:
	info_popup.visible = false
	Responsive.layout_changed.connect(_on_layout_changed)
	_apply_layout(Responsive.portrait)

	GameState.composure_changed.connect(_on_composure_changed)
	GameState.money_changed.connect(_on_money_changed)
	GameState.night_changed.connect(_on_night_changed)
	GameState.bag_changed.connect(_on_bag_changed)
	GameState.job_changed.connect(_on_job_changed)
	GameState.job_completed_changed.connect(_on_job_completed_changed)
	GameState.depth_changed.connect(_on_depth_changed)

	notebook_btn.pressed.connect(_on_notebook_pressed)
	bag_btn.pressed.connect(_on_bag_pressed)
	go_home_btn.pressed.connect(_on_go_home_pressed)
	end_turn_btn.pressed.connect(_on_end_turn_pressed)
	info_close_btn.pressed.connect(_on_info_close_pressed)

	_sync_all()


func get_map_viewport_rect() -> Rect2:
	return map_viewport_area.get_global_rect()


func _on_layout_changed(is_portrait: bool) -> void:
	_apply_layout(is_portrait)


func _apply_layout(is_portrait: bool) -> void:
	_is_portrait = is_portrait
	root_control.theme = NoirTheme.create_theme(is_portrait)

	job_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	job_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explore_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_apply_top_and_side_layout(is_portrait)
	_apply_bottom_layout(is_portrait)
	_apply_popup_layout(is_portrait)


func _apply_top_and_side_layout(is_portrait: bool) -> void:
	top_hbox.vertical = is_portrait
	right_panel.visible = not is_portrait
	top_buttons_row.visible = is_portrait

	if is_portrait:
		top_bar.custom_minimum_size = Vector2(0, 0)
		top_margin.add_theme_constant_override("margin_left", 6)
		top_margin.add_theme_constant_override("margin_right", 6)
		top_margin.add_theme_constant_override("margin_top", 4)
		top_margin.add_theme_constant_override("margin_bottom", 4)
		top_hbox.add_theme_constant_override("separation", 6)
		stats_flow.add_theme_constant_override("h_separation", 14)
		stats_flow.add_theme_constant_override("v_separation", 4)
		stats_flow.size_flags_vertical = Control.SIZE_FILL
		for lbl in [composure_label, money_label, night_label]:
			lbl.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)

		district_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		district_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		district_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		job_title_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		job_hint_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)

		_reparent_in_order(
			[stats_flow, district_label, job_title_label, job_hint_label, top_buttons_row],
			top_hbox,
			0
		)
		_reparent_in_order([notebook_btn, bag_btn, go_home_btn], top_buttons_row, 0)
		for btn in [notebook_btn, bag_btn, go_home_btn]:
			btn.custom_minimum_size = Vector2(120, 56)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
	else:
		top_bar.custom_minimum_size = Vector2(0, 60)
		top_margin.add_theme_constant_override("margin_left", 16)
		top_margin.add_theme_constant_override("margin_right", 16)
		top_margin.add_theme_constant_override("margin_top", 4)
		top_margin.add_theme_constant_override("margin_bottom", 4)
		top_hbox.add_theme_constant_override("separation", 40)
		stats_flow.add_theme_constant_override("h_separation", 40)
		stats_flow.add_theme_constant_override("v_separation", 4)
		stats_flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for lbl in [composure_label, money_label, night_label]:
			lbl.add_theme_font_size_override("font_size", 24)

		district_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		district_label.size_flags_horizontal = Control.SIZE_SHRINK_END
		district_label.add_theme_font_size_override("font_size", 22)
		_reparent_in_order([stats_flow, district_label, top_buttons_row], top_hbox, 0)

		_reparent_in_order(
			[notebook_btn, bag_btn, go_home_btn, right_sep, job_title_label, job_hint_label],
			right_vbox,
			0
		)
		for btn in [notebook_btn, bag_btn, go_home_btn]:
			btn.custom_minimum_size = Vector2(0, 50)
			btn.size_flags_horizontal = Control.SIZE_FILL
			btn.autowrap_mode = TextServer.AUTOWRAP_OFF
			btn.remove_theme_font_size_override("font_size")
		job_title_label.add_theme_font_size_override("font_size", 19)
		job_hint_label.add_theme_font_size_override("font_size", 17)


func _apply_bottom_layout(is_portrait: bool) -> void:
	bottom_hbox.vertical = is_portrait
	if is_portrait:
		bottom_bar.custom_minimum_size = Vector2(0, 0)
		bottom_margin.add_theme_constant_override("margin_left", 8)
		bottom_margin.add_theme_constant_override("margin_right", 8)
		bottom_margin.add_theme_constant_override("margin_top", 6)
		bottom_margin.add_theme_constant_override("margin_bottom", 8)
		bottom_hbox.add_theme_constant_override("separation", 8)
		explore_hint_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		end_turn_btn.custom_minimum_size = Vector2(120, 56)
		end_turn_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		end_turn_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
	else:
		bottom_bar.custom_minimum_size = Vector2(0, 84)
		bottom_margin.add_theme_constant_override("margin_left", 16)
		bottom_margin.add_theme_constant_override("margin_right", 12)
		bottom_margin.add_theme_constant_override("margin_top", 8)
		bottom_margin.add_theme_constant_override("margin_bottom", 8)
		bottom_hbox.add_theme_constant_override("separation", 16)
		explore_hint_label.add_theme_font_size_override("font_size", 22)
		end_turn_btn.custom_minimum_size = Vector2(224, 52)
		end_turn_btn.size_flags_horizontal = Control.SIZE_FILL
		end_turn_btn.remove_theme_font_size_override("font_size")


func _apply_popup_layout(is_portrait: bool) -> void:
	if is_portrait:
		info_popup.custom_minimum_size = Vector2(0, 0)
		info_popup.anchor_left = 0.0
		info_popup.anchor_right = 1.0
		info_popup.anchor_top = 0.25
		info_popup.anchor_bottom = 0.85
		info_popup.offset_left = 16.0
		info_popup.offset_right = -16.0
		info_popup.offset_top = 0.0
		info_popup.offset_bottom = 0.0
		info_popup.add_theme_stylebox_override("panel", NoirTheme.create_popup_box(16, 16))
		info_title_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_TITLE_SIZE)
		info_body_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		info_close_btn.custom_minimum_size = Vector2(160, 56)
		info_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_close_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_close_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
	else:
		info_popup.custom_minimum_size = Vector2(520, 340)
		info_popup.anchor_left = 0.5
		info_popup.anchor_right = 0.5
		info_popup.anchor_top = 0.5
		info_popup.anchor_bottom = 0.5
		info_popup.offset_left = -260.0
		info_popup.offset_right = 260.0
		info_popup.offset_top = -170.0
		info_popup.offset_bottom = 170.0
		info_popup.remove_theme_stylebox_override("panel")
		info_title_label.add_theme_font_size_override("font_size", 24)
		info_body_label.add_theme_font_size_override("font_size", 20)
		info_close_btn.custom_minimum_size = Vector2(0, 0)
		info_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		info_close_btn.autowrap_mode = TextServer.AUTOWRAP_OFF
		info_close_btn.remove_theme_font_size_override("font_size")

	for child in popup_actions_box.get_children():
		if child is Button:
			_style_popup_action_button(child as Button)


func _style_popup_action_button(btn: Button) -> void:
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _is_portrait:
		btn.custom_minimum_size = Vector2(120, 56)
		btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
	else:
		btn.custom_minimum_size = Vector2(0, 0)
		btn.remove_theme_font_size_override("font_size")


func _reparent_in_order(nodes: Array[Control], target: Node, start_idx: int) -> void:
	for i in range(nodes.size()):
		var node := nodes[i]
		if node.get_parent() != target:
			node.reparent(target, false)
		target.move_child(node, start_idx + i)


func set_status_hint(text: String) -> void:
	explore_hint_label.text = text


func show_exit_choices(depth: int) -> void:
	_clear_popup_actions()
	_add_popup_action(
		"Go deeper (Depth %d)" % (depth + 1),
		func() -> void:
			_close_popup()
			go_deeper_confirmed.emit()
	)
	_add_popup_action(
		"Head home (keep clues & earnings)",
		func() -> void:
			_close_popup()
			go_home_confirmed.emit()
	)
	info_close_btn.text = "Keep exploring"
	_show_info(
		"District Exit — Lift Lobby B4",
		"Slip down to a deeper block for higher pay and tougher patrols, or head home."
	)


func _sync_all() -> void:
	_on_composure_changed(GameState.composure, GameState.max_composure)
	_on_money_changed(GameState.money)
	_on_night_changed(GameState.night)
	_on_bag_changed(GameState.bag)
	_on_job_changed(GameState.current_job)


func refresh_from_state() -> void:
	_sync_all()


func _on_composure_changed(current: int, maximum: int) -> void:
	composure_label.text = "Composure %d/%d" % [current, maximum]


func _on_money_changed(amount: int) -> void:
	money_label.text = "$%d" % amount


func _on_night_changed(night: int) -> void:
	night_label.text = "Night %d" % night


func _on_bag_changed(items: Array[ItemData]) -> void:
	bag_btn.text = "Bag (%d)" % items.size()


func _on_job_completed_changed(_completed: bool) -> void:
	_on_job_changed(GameState.current_job)


func _on_depth_changed(_depth: int) -> void:
	_on_job_changed(GameState.current_job)


func _on_job_changed(job: JobData) -> void:
	var dist_name := job.district if job != null else "Lorong Kabus"
	district_label.text = "%s  •  Depth %d" % [dist_name, GameState.district_depth]
	if job == null:
		job_title_label.text = "No active job"
		job_hint_label.text = "Explore the district."
		return
	if GameState.job_completed:
		job_title_label.text = "[PAID] %s" % job.title
		job_title_label.modulate = Color("#88b88c")
		job_hint_label.text = "Job complete! Reach an exit to go deeper or go home."
	else:
		var payout := RunRules.calculate_job_payout(job, GameState.district_depth)
		job_title_label.text = "%s ($%d)" % [job.title, payout]
		job_title_label.modulate = Color.WHITE
		job_hint_label.text = job.target_tile_description


func _on_notebook_pressed() -> void:
	AudioManager.play_ui_click()
	_clear_popup_actions()
	info_close_btn.text = "Close"
	var lines: PackedStringArray = []
	for entry in GameState.notebook:
		lines.append("- " + entry)
	_show_info(
		"Notebook (%d)" % GameState.notebook.size(),
		"\n".join(lines) if not lines.is_empty() else "No clues yet."
	)
	notebook_requested.emit()


func _on_bag_pressed() -> void:
	AudioManager.play_ui_click()
	_clear_popup_actions()
	info_close_btn.text = "Close"
	var lines: PackedStringArray = []
	for item in GameState.bag:
		if item == null:
			continue
		lines.append("- %s: %s" % [item.item_name, item.description])
		if item.usable_in_district:
			_add_popup_action(
				"Use %s" % item.item_name,
				_on_use_district_item.bind(item.id)
			)
	_show_info("Delivery Bag", "\n".join(lines) if not lines.is_empty() else "Bag is empty.")
	bag_requested.emit()


func _on_use_district_item(item_id: StringName) -> void:
	var used := GameState.consume_bag_item(item_id)
	if used == null:
		return
	AudioManager.play_payout()
	_close_popup()
	district_item_used.emit(used)


func _on_go_home_pressed() -> void:
	AudioManager.play_ui_click()
	_clear_popup_actions()
	_add_popup_action(
		"Head home now",
		func() -> void:
			_close_popup()
			go_home_confirmed.emit()
	)
	info_close_btn.text = "Keep exploring"
	_show_info(
		"Head Home?",
		"Leaving is always allowed. Keeps notebook clues, unlocked cards, and earnings."
	)
	go_home_requested.emit()


func _on_end_turn_pressed() -> void:
	AudioManager.play_ui_click()
	GameState.advance_turn()
	set_status_hint("Turn %d  •  Standing still." % GameState.turn_count)
	end_turn_requested.emit()


func _on_info_close_pressed() -> void:
	AudioManager.play_ui_click()
	_close_popup()


func _close_popup() -> void:
	info_popup.visible = false
	main_vbox.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	main_vbox.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_clear_popup_actions()
	notebook_btn.grab_focus()


func _clear_popup_actions() -> void:
	for child in popup_actions_box.get_children():
		child.queue_free()


func _add_popup_action(label: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.focus_mode = Control.FOCUS_ALL
	_style_popup_action_button(btn)
	btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		callback.call()
	)
	popup_actions_box.add_child(btn)
	return btn


func _show_info(title: String, body: String) -> void:
	info_title_label.text = title
	info_body_label.text = body
	info_popup.visible = true
	main_vbox.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	main_vbox.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	if popup_actions_box.get_child_count() > 0:
		var first := popup_actions_box.get_child(0) as Control
		if first != null:
			first.grab_focus()
			return
	info_close_btn.grab_focus()
