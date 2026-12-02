extends CanvasLayer
## Event-driven HUD matching the BRIEF layout (top status, right actions, bottom bar).

signal notebook_requested
signal bag_requested
signal go_home_requested
signal go_home_confirmed
signal go_deeper_confirmed
signal district_item_used(item: ItemData)
signal end_turn_requested

@onready var root_control: Control = $RootControl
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
	root_control.theme = NoirTheme.create_theme()
	info_popup.visible = false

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
	_clear_popup_actions()
	notebook_btn.grab_focus()


func _clear_popup_actions() -> void:
	for child in popup_actions_box.get_children():
		child.queue_free()


func _add_popup_action(label: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.focus_mode = Control.FOCUS_ALL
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
	if popup_actions_box.get_child_count() > 0:
		var first := popup_actions_box.get_child(0) as Control
		if first != null:
			first.grab_focus()
			return
	info_close_btn.grab_focus()
