extends Control
## Main menu: Continue (if save exists), New night, and Quit (hidden on web).

@onready var card: PanelContainer = $Center/Card
@onready var card_margin: MarginContainer = $Center/Card/Margin
@onready var header_hbox: BoxContainer = $Center/Card/Margin/VBox/HeaderHBox
@onready var title_label: Label = $Center/Card/Margin/VBox/HeaderHBox/TitleVBox/TitleLabel
@onready var subtitle_label: Label = $Center/Card/Margin/VBox/HeaderHBox/TitleVBox/SubtitleLabel
@onready var portrait: PortraitCanvas = %MenuPortrait
@onready var save_status_label: Label = %SaveStatusLabel
@onready var continue_btn: Button = %ContinueBtn
@onready var new_night_btn: Button = %NewNightBtn
@onready var quit_btn: Button = %QuitBtn


func _ready() -> void:
	portrait.set_portrait(&"ren", &"neutral")
	Responsive.layout_changed.connect(_apply_layout)
	_apply_layout(Responsive.portrait)

	var save_data := SaveManager.load_save()
	var has_valid_save := not save_data.is_empty()
	continue_btn.disabled = not has_valid_save
	if has_valid_save:
		save_status_label.text = "Saved Run: Night %d  •  $%d  •  %s" % [
			int(save_data.get("night", 1)),
			int(save_data.get("money", 42)),
			String(save_data.get("location", "home")).capitalize(),
		]
	else:
		save_status_label.text = "No saved run yet — start a new night in Flat 04-12."

	quit_btn.visible = not OS.has_feature("web")

	continue_btn.pressed.connect(_on_continue_pressed)
	new_night_btn.pressed.connect(_on_new_night_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)

	if has_valid_save:
		continue_btn.grab_focus()
	else:
		new_night_btn.grab_focus()


func _apply_layout(is_portrait: bool) -> void:
	theme = NoirTheme.create_theme(is_portrait)
	header_hbox.vertical = is_portrait
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var align := HORIZONTAL_ALIGNMENT_CENTER if is_portrait else HORIZONTAL_ALIGNMENT_LEFT
	title_label.horizontal_alignment = align
	subtitle_label.horizontal_alignment = align
	save_status_label.horizontal_alignment = align

	if is_portrait:
		card.custom_minimum_size = Vector2(418, 0)
		card_margin.add_theme_constant_override("margin_left", 16)
		card_margin.add_theme_constant_override("margin_right", 16)
		card_margin.add_theme_constant_override("margin_top", 22)
		card_margin.add_theme_constant_override("margin_bottom", 22)
		header_hbox.add_theme_constant_override("separation", 12)
		portrait.custom_minimum_size = Vector2(148, 148)
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		title_label.add_theme_font_size_override("font_size", 30)
		subtitle_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		save_status_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		for btn in [continue_btn, new_night_btn, quit_btn]:
			btn.custom_minimum_size = Vector2(120, 64)
			btn.add_theme_font_size_override("font_size", 24)
	else:
		card.custom_minimum_size = Vector2(640, 440)
		card_margin.add_theme_constant_override("margin_left", 32)
		card_margin.add_theme_constant_override("margin_right", 32)
		card_margin.add_theme_constant_override("margin_top", 28)
		card_margin.add_theme_constant_override("margin_bottom", 28)
		header_hbox.add_theme_constant_override("separation", 22)
		portrait.custom_minimum_size = Vector2(128, 128)
		portrait.size_flags_horizontal = Control.SIZE_FILL
		title_label.add_theme_font_size_override("font_size", 38)
		subtitle_label.add_theme_font_size_override("font_size", 20)
		save_status_label.add_theme_font_size_override("font_size", 18)
		for btn in [continue_btn, new_night_btn, quit_btn]:
			btn.custom_minimum_size = Vector2(0, 56)
			btn.remove_theme_font_size_override("font_size")


func _on_continue_pressed() -> void:
	AudioManager.play_ui_click()
	if SaveManager.load_and_apply():
		var target := GameState.current_location
		if target != "district":
			target = "home"
		GameState.scene_requested.emit(target)


func _on_new_night_pressed() -> void:
	AudioManager.play_ui_click()
	GameState.reset_run()
	SaveManager.autosave("home")
	GameState.scene_requested.emit("home")


func _on_quit_pressed() -> void:
	AudioManager.play_ui_click()
	get_tree().quit()
