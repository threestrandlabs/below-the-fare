extends Control
## Main menu: Continue (if save exists), New night, and Quit (hidden on web).

@onready var portrait: PortraitCanvas = %MenuPortrait
@onready var save_status_label: Label = %SaveStatusLabel
@onready var continue_btn: Button = %ContinueBtn
@onready var new_night_btn: Button = %NewNightBtn
@onready var quit_btn: Button = %QuitBtn


func _ready() -> void:
	theme = NoirTheme.create_theme()
	portrait.set_portrait(&"ren", &"neutral")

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
