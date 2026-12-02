extends Control
## Ren's cramped flat at night: pick a job, pack 3 bag items, pay rent (story), or head out.

enum Mode { MAIN, JOBS, BAG }

var _mode: int = Mode.MAIN
var _all_jobs: Array[JobData] = []
var _all_items: Array[ItemData] = []
var _pending_bag_ids: Array[StringName] = []
var _is_portrait: bool = false

@onready var top_bar: PanelContainer = $MainVBox/TopBar
@onready var top_margin: MarginContainer = $MainVBox/TopBar/TopMargin
@onready var top_hbox: BoxContainer = $MainVBox/TopBar/TopMargin/TopHBox
@onready var stats_flow: HFlowContainer = $MainVBox/TopBar/TopMargin/TopHBox/StatsFlow
@onready var top_buttons_row: HBoxContainer = $MainVBox/TopBar/TopMargin/TopHBox/TopButtonsRow
@onready var body_margin: MarginContainer = $MainVBox/BodyMargin
@onready var body_hbox: BoxContainer = $MainVBox/BodyMargin/BodyHBox
@onready var left_room_col: VBoxContainer = $MainVBox/BodyMargin/BodyHBox/LeftRoomCol
@onready var caption_panel: PanelContainer = $MainVBox/BodyMargin/BodyHBox/LeftRoomCol/CaptionPanel
@onready var right_panel: PanelContainer = $MainVBox/BodyMargin/BodyHBox/RightPanel
@onready var right_margin: MarginContainer = (
	$MainVBox/BodyMargin/BodyHBox/RightPanel/RightMargin
)
@onready var right_vbox: VBoxContainer = (
	$MainVBox/BodyMargin/BodyHBox/RightPanel/RightMargin/RightVBox
)
@onready var loadout_panel: PanelContainer = (
	$MainVBox/BodyMargin/BodyHBox/RightPanel/RightMargin/RightVBox/LoadoutPanel
)
@onready var scroll_vbox: VBoxContainer = (
	$MainVBox/BodyMargin/BodyHBox/RightPanel/RightMargin/RightVBox/OptionsScroll/ScrollVBox
)

@onready var composure_label: Label = %ComposureLabel
@onready var money_label: Label = %MoneyLabel
@onready var night_label: Label = %NightLabel
@onready var rent_label: Label = %RentLabel
@onready var room_canvas: HomeRoomCanvas = %RoomCanvas
@onready var flat_caption_label: Label = %FlatCaptionLabel
@onready var notebook_btn: Button = %NotebookBtn
@onready var menu_btn: Button = %MenuBtn

@onready var job_summary_label: Label = %JobSummaryLabel
@onready var bag_summary_label: Label = %BagSummaryLabel
@onready var mode_title_label: Label = %ModeTitleLabel
@onready var mode_hint_label: Label = %ModeHintLabel
@onready var options_vbox: VBoxContainer = %OptionsVBox

@onready var info_popup: PanelContainer = %InfoPopup
@onready var info_title_label: Label = %InfoTitleLabel
@onready var info_body_label: Label = %InfoBodyLabel
@onready var info_close_btn: Button = %InfoCloseBtn
@onready var dialogue_box: DialogueBox = %DialogueBox


func _ready() -> void:
	info_popup.visible = false
	GameState.current_location = "home"

	_all_jobs = RunRules.load_all_jobs()
	_all_items = RunRules.load_all_items()

	Responsive.layout_changed.connect(_on_layout_changed)
	_apply_layout(Responsive.portrait)

	GameState.composure_changed.connect(_sync_header)
	GameState.money_changed.connect(_on_money_or_night_changed)
	GameState.night_changed.connect(_on_money_or_night_changed)
	GameState.rent_changed.connect(_on_rent_changed)
	GameState.job_changed.connect(_on_job_changed)
	GameState.bag_changed.connect(_on_bag_changed)

	notebook_btn.pressed.connect(_on_notebook_pressed)
	menu_btn.pressed.connect(_on_menu_pressed)
	info_close_btn.pressed.connect(_on_info_close_pressed)
	dialogue_box.dialogue_finished.connect(_on_dialogue_finished)

	_sync_all()
	_set_mode(Mode.MAIN)
	_show_return_summary_if_any()


func open_debug_view(view_name: String) -> void:
	match view_name:
		"jobs":
			_set_mode(Mode.JOBS)
		"bag":
			_mode = Mode.BAG
			_pending_bag_ids.clear()
			_rebuild_options()
		"notebook", "info":
			_on_notebook_pressed()


func _on_layout_changed(is_portrait: bool) -> void:
	_apply_layout(is_portrait)
	_rebuild_options()


func _apply_layout(is_portrait: bool) -> void:
	_is_portrait = is_portrait
	theme = NoirTheme.create_theme(is_portrait)
	room_canvas.portrait_crop = is_portrait

	flat_caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	job_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bag_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_apply_top_bar_layout(is_portrait)
	_apply_body_layout(is_portrait)
	_apply_info_popup_layout(is_portrait)
	_sync_loadout_visibility()


func _sync_loadout_visibility() -> void:
	loadout_panel.visible = (not _is_portrait) or (_mode == Mode.MAIN)


func _apply_top_bar_layout(is_portrait: bool) -> void:
	top_hbox.vertical = is_portrait
	if is_portrait:
		top_bar.custom_minimum_size = Vector2(0, 0)
		top_margin.add_theme_constant_override("margin_left", 6)
		top_margin.add_theme_constant_override("margin_right", 6)
		top_margin.add_theme_constant_override("margin_top", 4)
		top_margin.add_theme_constant_override("margin_bottom", 4)
		top_hbox.add_theme_constant_override("separation", 8)
		stats_flow.add_theme_constant_override("h_separation", 14)
		stats_flow.add_theme_constant_override("v_separation", 4)
		stats_flow.size_flags_vertical = Control.SIZE_FILL
		for lbl in [composure_label, money_label, night_label, rent_label]:
			lbl.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		top_buttons_row.add_theme_constant_override("separation", 10)
		top_buttons_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for btn in [notebook_btn, menu_btn]:
			btn.custom_minimum_size = Vector2(120, 56)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
	else:
		top_bar.custom_minimum_size = Vector2(0, 60)
		top_margin.add_theme_constant_override("margin_left", 18)
		top_margin.add_theme_constant_override("margin_right", 18)
		top_margin.add_theme_constant_override("margin_top", 6)
		top_margin.add_theme_constant_override("margin_bottom", 6)
		top_hbox.add_theme_constant_override("separation", 16)
		stats_flow.add_theme_constant_override("h_separation", 32)
		stats_flow.add_theme_constant_override("v_separation", 4)
		stats_flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		composure_label.add_theme_font_size_override("font_size", 24)
		money_label.add_theme_font_size_override("font_size", 24)
		night_label.add_theme_font_size_override("font_size", 24)
		rent_label.add_theme_font_size_override("font_size", 22)
		top_buttons_row.add_theme_constant_override("separation", 16)
		top_buttons_row.size_flags_horizontal = Control.SIZE_FILL
		notebook_btn.custom_minimum_size = Vector2(140, 42)
		notebook_btn.size_flags_horizontal = Control.SIZE_FILL
		notebook_btn.remove_theme_font_size_override("font_size")
		menu_btn.custom_minimum_size = Vector2(110, 42)
		menu_btn.size_flags_horizontal = Control.SIZE_FILL
		menu_btn.remove_theme_font_size_override("font_size")


func _apply_body_layout(is_portrait: bool) -> void:
	body_hbox.vertical = is_portrait
	if is_portrait:
		body_margin.add_theme_constant_override("margin_left", 8)
		body_margin.add_theme_constant_override("margin_right", 8)
		body_margin.add_theme_constant_override("margin_top", 8)
		body_margin.add_theme_constant_override("margin_bottom", 8)
		body_hbox.add_theme_constant_override("separation", 8)
		left_room_col.size_flags_vertical = Control.SIZE_FILL
		left_room_col.size_flags_stretch_ratio = 1.0
		room_canvas.custom_minimum_size = Vector2(0, 260)
		room_canvas.size_flags_vertical = Control.SIZE_FILL
		right_panel.custom_minimum_size = Vector2(0, 0)
		right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right_margin.add_theme_constant_override("margin_left", 6)
		right_margin.add_theme_constant_override("margin_right", 6)
		right_margin.add_theme_constant_override("margin_top", 6)
		right_margin.add_theme_constant_override("margin_bottom", 6)
		caption_panel.custom_minimum_size = Vector2(0, 0)
		flat_caption_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		job_summary_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		bag_summary_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		mode_title_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_TITLE_SIZE)
		mode_hint_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		_reparent_in_order(
			[loadout_panel, mode_title_label, mode_hint_label], scroll_vbox, 0
		)
		if caption_panel.get_parent() != body_hbox:
			caption_panel.reparent(body_hbox, false)
		body_hbox.move_child(caption_panel, body_hbox.get_child_count() - 1)
	else:
		body_margin.add_theme_constant_override("margin_left", 22)
		body_margin.add_theme_constant_override("margin_right", 22)
		body_margin.add_theme_constant_override("margin_top", 18)
		body_margin.add_theme_constant_override("margin_bottom", 18)
		body_hbox.add_theme_constant_override("separation", 20)
		left_room_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left_room_col.size_flags_stretch_ratio = 1.45
		room_canvas.custom_minimum_size = Vector2(0, 0)
		room_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right_panel.custom_minimum_size = Vector2(500, 0)
		right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right_margin.add_theme_constant_override("margin_left", 18)
		right_margin.add_theme_constant_override("margin_right", 18)
		right_margin.add_theme_constant_override("margin_top", 16)
		right_margin.add_theme_constant_override("margin_bottom", 16)
		caption_panel.custom_minimum_size = Vector2(0, 56)
		flat_caption_label.add_theme_font_size_override("font_size", 20)
		job_summary_label.add_theme_font_size_override("font_size", 18)
		bag_summary_label.add_theme_font_size_override("font_size", 17)
		mode_title_label.add_theme_font_size_override("font_size", 24)
		mode_hint_label.add_theme_font_size_override("font_size", 18)
		_reparent_in_order(
			[loadout_panel, mode_title_label, mode_hint_label], right_vbox, 0
		)
		if caption_panel.get_parent() != left_room_col:
			caption_panel.reparent(left_room_col, false)
		left_room_col.move_child(caption_panel, left_room_col.get_child_count() - 1)


func _apply_info_popup_layout(is_portrait: bool) -> void:
	if is_portrait:
		info_popup.custom_minimum_size = Vector2(0, 0)
		info_popup.anchor_left = 0.0
		info_popup.anchor_right = 1.0
		info_popup.anchor_top = 0.18
		info_popup.anchor_bottom = 0.82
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
		info_popup.custom_minimum_size = Vector2(560, 300)
		info_popup.anchor_left = 0.5
		info_popup.anchor_right = 0.5
		info_popup.anchor_top = 0.5
		info_popup.anchor_bottom = 0.5
		info_popup.offset_left = -280.0
		info_popup.offset_right = 280.0
		info_popup.offset_top = -150.0
		info_popup.offset_bottom = 150.0
		info_popup.remove_theme_stylebox_override("panel")
		info_title_label.add_theme_font_size_override("font_size", 24)
		info_body_label.add_theme_font_size_override("font_size", 20)
		info_close_btn.custom_minimum_size = Vector2(0, 0)
		info_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		info_close_btn.remove_theme_font_size_override("font_size")


func _reparent_in_order(nodes: Array[Control], target: Node, start_idx: int) -> void:
	for i in range(nodes.size()):
		var node := nodes[i]
		if node.get_parent() != target:
			node.reparent(target, false)
		target.move_child(node, start_idx + i)


func _sync_all() -> void:
	_sync_header(GameState.composure, GameState.max_composure)
	_on_rent_changed(GameState.rent_paid)
	_on_job_changed(GameState.current_job)
	_on_bag_changed(GameState.bag)


func _sync_header(_cur: int, _max_val: int) -> void:
	composure_label.text = "Composure %d/%d" % [GameState.composure, GameState.max_composure]
	money_label.text = "$%d" % GameState.money
	night_label.text = "Night %d" % GameState.night


func _on_money_or_night_changed(_val: int) -> void:
	_sync_header(GameState.composure, GameState.max_composure)
	if _mode == Mode.MAIN:
		_rebuild_options()


func _on_rent_changed(paid: bool) -> void:
	room_canvas.rent_paid = paid
	if paid:
		rent_label.text = "Rent: Paid"
		rent_label.modulate = Color("#88b88c")
		flat_caption_label.text = (
			"Flat 04-12  •  The orange slip on the fridge has a fresh PAID stamp."
		)
	else:
		rent_label.text = "Rent: $%d Due" % GameState.rent_amount
		rent_label.modulate = Color("#f59d56")
		flat_caption_label.text = (
			"Flat 04-12  •  Rain on the glass. The orange rent notice hums on the fridge."
		)
	if _mode == Mode.MAIN:
		_rebuild_options()


func _on_job_changed(job: JobData) -> void:
	if job == null:
		job_summary_label.text = "Active Job: None chosen\nPick a job before heading out."
	else:
		job_summary_label.text = "Active Job: %s ($%d)\n%s" % [job.title, job.pay, job.brief]


func _on_bag_changed(items: Array[ItemData]) -> void:
	var names: PackedStringArray = []
	for item in items:
		if item != null:
			names.append(item.item_name)
	var list_str := ", ".join(names) if not names.is_empty() else "Empty"
	bag_summary_label.text = "Packed Bag (%d/%d): %s" % [
		items.size(), RunRules.BAG_SIZE, list_str
	]


func _set_mode(next_mode: int) -> void:
	_mode = next_mode
	if _mode == Mode.BAG:
		_pending_bag_ids.clear()
		for item in GameState.bag:
			if item != null and _pending_bag_ids.size() < RunRules.BAG_SIZE:
				_pending_bag_ids.append(item.id)
	_rebuild_options()


func _rebuild_options() -> void:
	_sync_loadout_visibility()
	for child in options_vbox.get_children():
		child.queue_free()

	var first_btn: Button = null
	match _mode:
		Mode.MAIN:
			mode_title_label.text = "TONIGHT'S PLAN"
			mode_hint_label.text = "Choose a job, pack 3 items, and head into the rain."
			first_btn = _build_main_options()
		Mode.JOBS:
			mode_title_label.text = "PICK A JOB"
			mode_hint_label.text = "One job per night. Targets mark once revealed in fog."
			first_btn = _build_job_options()
		Mode.BAG:
			mode_title_label.text = "PACK DELIVERY BAG"
			mode_hint_label.text = "Selected %d / %d items." % [
				_pending_bag_ids.size(), RunRules.BAG_SIZE
			]
			first_btn = _build_bag_options()

	if first_btn != null and not dialogue_box.visible and not info_popup.visible:
		first_btn.grab_focus()


func _build_main_options() -> Button:
	var pick_job_btn := _add_option_button(
		"Pick a job",
		"Choose one of 3 tonight's deliveries.",
		_set_mode.bind(Mode.JOBS)
	)
	_add_option_button(
		"Pack bag (%d/%d)" % [GameState.bag.size(), RunRules.BAG_SIZE],
		"Select exactly 3 items for the run.",
		_set_mode.bind(Mode.BAG)
	)
	var rent_title := (
		"Inspect rent notice (Paid)" if GameState.rent_paid
		else "Pay rent ($%d)" % GameState.rent_amount
	)
	var rent_sub := (
		"Landlord's slip stamped PAID." if GameState.rent_paid
		else "Optional story bill — missing rent never ends the game."
	)
	_add_option_button(rent_title, rent_sub, _on_pay_rent_pressed)

	var head_check := RunRules.can_head_out(GameState.current_job, GameState.bag)
	var ready := bool(head_check["ok"])
	var reason := String(head_check["reason"])
	var head_title := "Head out" if ready else "Head out (%s)" % reason
	var head_sub := (
		"Enter Lorong Kabus and autosave at district entry." if ready
		else "Disabled until you %s." % reason
	)
	var head_out_btn := _add_option_button(head_title, head_sub, _on_head_out_pressed)
	head_out_btn.disabled = not ready
	if ready:
		head_out_btn.add_theme_color_override("font_color", Color("#f59d56"))
	return pick_job_btn


func _build_job_options() -> Button:
	var first_btn: Button = null
	for job in _all_jobs:
		var marker := " [ACTIVE]" if (
			GameState.current_job != null and GameState.current_job.id == job.id
		) else ""
		var btn := _add_option_button(
			"%s — $%d%s" % [job.title, job.pay, marker],
			job.brief,
			_on_job_selected.bind(job)
		)
		if first_btn == null:
			first_btn = btn
	var back_btn := _add_option_button("Back", "Return to flat options.", _set_mode.bind(Mode.MAIN))
	return first_btn if first_btn != null else back_btn


func _build_bag_options() -> Button:
	var first_btn: Button = null
	for item in _all_items:
		var selected := item.id in _pending_bag_ids
		var prefix := "[x] " if selected else "[ ] "
		var btn := _add_option_button(
			prefix + item.item_name,
			item.description,
			_on_bag_item_toggled.bind(item.id)
		)
		if selected:
			btn.add_theme_color_override("font_color", Color("#f59d56"))
		if first_btn == null:
			first_btn = btn

	var valid := RunRules.validate_bag(_pending_bag_ids)
	var valid_ok: bool = bool(valid.get("ok", false))
	var confirm_btn := _add_option_button(
		"Confirm bag (%d/%d)" % [_pending_bag_ids.size(), RunRules.BAG_SIZE],
		"Save your 3 packed items." if valid_ok else String(valid.get("reason", "")),
		_on_confirm_bag_pressed
	)
	confirm_btn.disabled = not valid_ok
	_add_option_button("Cancel", "Keep previous bag.", _set_mode.bind(Mode.MAIN))
	return first_btn if first_btn != null else confirm_btn


func _add_option_button(title: String, subtitle: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = "%s\n%s" % [title, subtitle] if not subtitle.is_empty() else title
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(120, 68) if _is_portrait else Vector2(0, 62)
	btn.focus_mode = Control.FOCUS_ALL
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 20 if _is_portrait else 18)
	btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		callback.call()
	)
	options_vbox.add_child(btn)
	return btn


func _on_job_selected(job: JobData) -> void:
	GameState.set_current_job(job)
	if job.is_teaser:
		GameState.add_notebook_entry("Job #404: Parcel addressed to Floor B4 (unlisted).")
	_set_mode(Mode.MAIN)


func _on_bag_item_toggled(item_id: StringName) -> void:
	var idx := _pending_bag_ids.find(item_id)
	if idx >= 0:
		_pending_bag_ids.remove_at(idx)
	elif _pending_bag_ids.size() < RunRules.BAG_SIZE:
		_pending_bag_ids.append(item_id)
	else:
		_pending_bag_ids.remove_at(0)
		_pending_bag_ids.append(item_id)
	_rebuild_options()


func _on_confirm_bag_pressed() -> void:
	var chosen: Array[ItemData] = []
	for item_id in _pending_bag_ids:
		var item := RunRules.load_item(item_id)
		if item != null:
			chosen.append(item)
	if GameState.set_bag_items(chosen):
		_set_mode(Mode.MAIN)


func _on_pay_rent_pressed() -> void:
	if GameState.rent_paid:
		dialogue_box.show_lines([
			{
				"speaker": "Ren",
				"text": "The red ink is covered by a PAID stamp. Landlord won't knock tonight.",
				"portrait_id": &"ren",
				"expression": &"resolved",
			},
		])
		return

	var res := GameState.pay_rent()
	if res.ok:
		AudioManager.play_payout()
		SaveManager.autosave("home")
		var paid_msg := "Counts out $%d onto the table. " % GameState.rent_amount
		paid_msg += "At least the flat stays quiet tonight."
		dialogue_box.show_lines([
			{
				"speaker": "Ren",
				"text": paid_msg,
				"portrait_id": &"ren",
				"expression": &"resolved",
			},
		])
	else:
		dialogue_box.show_lines([
			{
				"speaker": "Ren",
				"text": "Only $%d in the tin—short of $%d. Better take another late fare." % [
					GameState.money, GameState.rent_amount
				],
				"portrait_id": &"ren",
				"expression": &"tense",
			},
		])


func _on_head_out_pressed() -> void:
	if not bool(RunRules.can_head_out(GameState.current_job, GameState.bag)["ok"]):
		return
	GameState.district_depth = 1
	GameState.resolved_opponents.clear()
	GameState.run_earnings = 0
	GameState.turn_count = 0
	SaveManager.autosave("district")
	GameState.scene_requested.emit("district")


func _on_notebook_pressed() -> void:
	AudioManager.play_ui_click()
	var lines: PackedStringArray = []
	for entry in GameState.notebook:
		lines.append("- " + entry)
	var body := "\n".join(lines) if not lines.is_empty() else "No clues yet."
	_show_info("Notebook (%d)" % GameState.notebook.size(), body)


func _on_menu_pressed() -> void:
	AudioManager.play_ui_click()
	SaveManager.autosave("home")
	GameState.scene_requested.emit("menu")


func _on_info_close_pressed() -> void:
	AudioManager.play_ui_click()
	info_popup.visible = false
	_focus_first_option()


func _on_dialogue_finished() -> void:
	_focus_first_option()


func _focus_first_option() -> void:
	for child in options_vbox.get_children():
		if child is Button and not (child as Button).disabled:
			(child as Button).grab_focus()
			return


func _show_info(title: String, body: String) -> void:
	info_title_label.text = title
	info_body_label.text = body
	info_popup.visible = true
	info_close_btn.grab_focus()


func _show_return_summary_if_any() -> void:
	if GameState.debug_shot_mode or GameState.last_return_summary.is_empty():
		return
	var summary := GameState.last_return_summary
	GameState.last_return_summary = {}
	var text := ""
	if bool(summary.get("composure_zero", false)):
		text = "Back at Flat 04-12. Composure hit zero—lost $%d in the scramble. Night %d begins." % [
			int(summary.get("cut_lost", 0)), int(summary.get("night", GameState.night))
		]
	else:
		text = "Made it back before dawn with $%d. Ready for Night %d." % [
			int(summary.get("money", GameState.money)), int(summary.get("night", GameState.night))
		]
	dialogue_box.show_lines([
		{
			"speaker": "Ren",
			"text": text,
			"portrait_id": &"ren",
			"expression": &"tense" if bool(summary.get("composure_zero", false)) else &"neutral",
		},
	])
