extends CanvasLayer
## Event-driven HUD matching the BRIEF layout (top status, right actions, bottom bar).

signal notebook_requested
signal bag_requested
signal go_home_requested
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
@onready var info_close_btn: Button = %InfoCloseBtn


func _ready() -> void:
	root_control.theme = NoirTheme.create_theme()
	info_popup.visible = false

	GameState.composure_changed.connect(_on_composure_changed)
	GameState.money_changed.connect(_on_money_changed)
	GameState.night_changed.connect(_on_night_changed)
	GameState.bag_changed.connect(_on_bag_changed)
	GameState.job_changed.connect(_on_job_changed)

	notebook_btn.pressed.connect(_on_notebook_pressed)
	bag_btn.pressed.connect(_on_bag_pressed)
	go_home_btn.pressed.connect(_on_go_home_pressed)
	end_turn_btn.pressed.connect(_on_end_turn_pressed)
	info_close_btn.pressed.connect(_on_info_close_pressed)

	_sync_all()


func set_status_hint(text: String) -> void:
	explore_hint_label.text = text


func _sync_all() -> void:
	_on_composure_changed(GameState.composure, GameState.max_composure)
	_on_money_changed(GameState.money)
	_on_night_changed(GameState.night)
	_on_bag_changed(GameState.bag)
	_on_job_changed(GameState.current_job)


func _on_composure_changed(current: int, maximum: int) -> void:
	composure_label.text = "Composure %d/%d" % [current, maximum]


func _on_money_changed(amount: int) -> void:
	money_label.text = "$%d" % amount


func _on_night_changed(night: int) -> void:
	night_label.text = "Night %d" % night


func _on_bag_changed(items: Array[ItemData]) -> void:
	bag_btn.text = "Bag (%d)" % items.size()


func _on_job_changed(job: JobData) -> void:
	if job == null:
		district_label.text = "Surface"
		job_title_label.text = "No active job"
		job_hint_label.text = "Explore the district."
		return
	district_label.text = job.district
	job_title_label.text = job.title
	job_hint_label.text = job.target_tile_description


func _on_notebook_pressed() -> void:
	AudioManager.play_ui_click()
	var lines: PackedStringArray = []
	for entry in GameState.notebook:
		lines.append("- " + entry)
	_show_info("Notebook", "\n".join(lines) if not lines.is_empty() else "No clues yet.")
	notebook_requested.emit()


func _on_bag_pressed() -> void:
	AudioManager.play_ui_click()
	var lines: PackedStringArray = []
	for item in GameState.bag:
		lines.append("- %s: %s" % [item.item_name, item.description])
	_show_info("Delivery Bag", "\n".join(lines) if not lines.is_empty() else "Bag is empty.")
	bag_requested.emit()


func _on_go_home_pressed() -> void:
	AudioManager.play_ui_click()
	_show_info("Head Home?", "Returning home keeps notebook clues and most earnings.")
	go_home_requested.emit()


func _on_end_turn_pressed() -> void:
	AudioManager.play_ui_click()
	GameState.advance_turn()
	set_status_hint("Turn %d  •  Standing still." % GameState.turn_count)
	end_turn_requested.emit()


func _on_info_close_pressed() -> void:
	AudioManager.play_ui_click()
	info_popup.visible = false
	notebook_btn.grab_focus()


func _show_info(title: String, body: String) -> void:
	info_title_label.text = title
	info_body_label.text = body
	info_popup.visible = true
	info_close_btn.grab_focus()
