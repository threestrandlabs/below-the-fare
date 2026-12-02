class_name DialogueBox
extends Control
## Comic-noir dialogue overlay showing short, large, one-speaker-at-a-time lines.

signal dialogue_finished

var _lines: Array[Dictionary] = []
var _index: int = 0

@onready var frame: PanelContainer = $Frame
@onready var frame_margin: MarginContainer = $Frame/Margin
@onready var content_hbox: BoxContainer = $Frame/Margin/HBox
@onready var speaker_label: Label = %SpeakerLabel
@onready var line_label: Label = %LineLabel
@onready var portrait: PortraitCanvas = %DialoguePortrait
@onready var continue_btn: Button = %ContinueBtn


func _ready() -> void:
	Responsive.layout_changed.connect(_apply_layout)
	_apply_layout(Responsive.portrait)
	continue_btn.pressed.connect(advance)
	visible = false


func _apply_layout(is_portrait: bool) -> void:
	theme = NoirTheme.create_theme(is_portrait)
	content_hbox.vertical = is_portrait
	speaker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if is_portrait:
		frame.custom_minimum_size = Vector2(0, 280)
		frame.anchor_left = 0.0
		frame.anchor_right = 1.0
		frame.anchor_top = 1.0
		frame.anchor_bottom = 1.0
		frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
		frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
		frame.offset_left = 14.0
		frame.offset_right = -14.0
		frame.offset_bottom = -28.0
		frame.offset_top = -360.0
		frame_margin.add_theme_constant_override("margin_left", 12)
		frame_margin.add_theme_constant_override("margin_right", 12)
		frame_margin.add_theme_constant_override("margin_top", 14)
		frame_margin.add_theme_constant_override("margin_bottom", 14)
		content_hbox.add_theme_constant_override("separation", 12)
		portrait.custom_minimum_size = Vector2(112, 112)
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		speaker_label.add_theme_font_size_override("font_size", 24)
		line_label.add_theme_font_size_override("font_size", 21)
		continue_btn.custom_minimum_size = Vector2(160, 56)
		continue_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		continue_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
	else:
		frame.custom_minimum_size = Vector2(920, 210)
		frame.anchor_left = 0.5
		frame.anchor_right = 0.5
		frame.anchor_top = 1.0
		frame.anchor_bottom = 1.0
		frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
		frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
		frame.offset_left = -460.0
		frame.offset_right = 460.0
		frame.offset_top = -320.0
		frame.offset_bottom = -110.0
		frame_margin.add_theme_constant_override("margin_left", 18)
		frame_margin.add_theme_constant_override("margin_right", 18)
		frame_margin.add_theme_constant_override("margin_top", 16)
		frame_margin.add_theme_constant_override("margin_bottom", 16)
		content_hbox.add_theme_constant_override("separation", 22)
		portrait.custom_minimum_size = Vector2(150, 150)
		portrait.size_flags_horizontal = Control.SIZE_FILL
		speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		speaker_label.add_theme_font_size_override("font_size", 24)
		line_label.add_theme_font_size_override("font_size", 25)
		continue_btn.custom_minimum_size = Vector2(160, 46)
		continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		continue_btn.remove_theme_font_size_override("font_size")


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
