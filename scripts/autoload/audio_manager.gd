extends Node
## Minimal procedural audio stub (quiet/safe in headless and browser runs).

var muted: bool = false


func play_step() -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
	# Audio synthesis hooks will expand in Phase 4.


func play_ui_click() -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
