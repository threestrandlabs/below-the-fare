extends Control
## Ren's cramped flat at night: pick a job, pack 3 bag items, pay rent (story), or head out.

enum Mode { MAIN, JOBS, BAG }

var _mode: int = Mode.MAIN
var _all_jobs: Array[JobData] = []
var _all_items: Array[ItemData] = []
var _pending_bag_ids: Array[StringName] = []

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
	theme = NoirTheme.create_theme()
	info_popup.visible = false
	GameState.current_location = "home"
	GameState.ensure_starter_bag()
	if GameState.current_job == null:
		var jobs := RunRules.load_all_jobs()
		if not jobs.is_empty():
			GameState.set_current_job(jobs[0])

	_all_jobs = RunRules.load_all_jobs()
	_all_items = RunRules.load_all_items()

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
		job_summary_label.text = "Active Job: None chosen"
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

	var bag_ok: bool = bool(RunRules.validate_bag(GameState.bag).get("ok", false))
	var ready: bool = GameState.current_job != null and bag_ok
	var head_out_btn := _add_option_button(
		"Head out",
		"Enter Lorong Kabus and autosave at district entry." if ready
		else "Pick a job and pack 3 items first.",
		_on_head_out_pressed
	)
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
	btn.custom_minimum_size = Vector2(0, 62)
	btn.focus_mode = Control.FOCUS_ALL
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 18)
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
	if GameState.current_job == null or not RunRules.validate_bag(GameState.bag).ok:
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
