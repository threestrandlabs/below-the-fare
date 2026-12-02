class_name DialogueBox
extends Control
## Comic-noir dialogue overlay showing short, large, one-speaker-at-a-time lines.

signal dialogue_finished

var _lines: Array[Dictionary] = []
var _index: int = 0

@onready var speaker_label: Label = %SpeakerLabel
@onready var line_label: Label = %LineLabel
@onready var portrait: PortraitCanvas = %DialoguePortrait
@onready var continue_btn: Button = %ContinueBtn


func _ready() -> void:
	theme = NoirTheme.create_theme()
	continue_btn.pressed.connect(advance)
	visible = false


func show_lines(lines: Array[Dictionary]) -> void:
	if lines.is_empty():
		visible = false
		dialogue_finished.emit()
		return
	_lines = lines.duplicate(true)
	_index = 0
	visible = true
	_render_current()
	continue_btn.grab_focus()


func close_immediate() -> void:
	_lines.clear()
	visible = false


func advance() -> void:
	AudioManager.play_ui_click()
	_index += 1
	if _index >= _lines.size():
		visible = false
		dialogue_finished.emit()
		return
	_render_current()
	continue_btn.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_select"):
		advance()
		get_viewport().set_input_as_handled()


func _render_current() -> void:
	var entry: Dictionary = _lines[_index]
	speaker_label.text = String(entry.get("speaker", "Ren"))
	line_label.text = String(entry.get("text", ""))
	var pid := StringName(String(entry.get("portrait_id", "ren")))
	var expr := StringName(String(entry.get("expression", "neutral")))
	portrait.set_portrait(pid, expr)
	continue_btn.text = "Finish" if _index == _lines.size() - 1 else "Continue"
