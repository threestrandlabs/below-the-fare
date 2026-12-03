class_name EncounterFx
extends Control
## Overlay for encounter juice: floating numbers, banners, flashes and panel jolts.
## Everything is skipped when `fast` is set (screenshots and tests).

const COLOR_INK := Color("#0d0c10")

var fast: bool = false
var portrait: bool = false
var _panel_tweens: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func float_text(target: Control, text: String, color: Color, slot: int = 0) -> void:
	if fast:
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 30 if portrait else 40)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", COLOR_INK)
	lbl.add_theme_constant_override("outline_size", 10)
	add_child(lbl)
	var sz := lbl.get_combined_minimum_size()
	lbl.size = sz
	var rect := target.get_global_rect()
	var origin := get_global_rect().position
	var pos := rect.get_center() - origin - sz * 0.5 + Vector2(0.0, -24.0 - 54.0 * slot)
	pos.x = clampf(pos.x, 4.0, maxf(4.0, size.x - sz.x - 4.0))
	lbl.position = pos
	lbl.pivot_offset = sz * 0.5
	lbl.scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.tween_property(lbl, "scale", Vector2(1.2, 1.2), 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.12)
	tw.tween_property(lbl, "position:y", pos.y - 64.0, 1.0) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.6)
	tw.tween_callback(lbl.queue_free)


## Full-width strip announcing whose turn it is.
func show_banner(text: String, hold: float = 0.6) -> void:
	if fast or text.is_empty():
		return
	var strip := PanelContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.05, 0.08, 0.9)
	box.border_color = NoirTheme.ACCENT_ORANGE
	box.border_width_top = 3
	box.border_width_bottom = 3
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	strip.add_theme_stylebox_override("panel", box)
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 34 if portrait else 48)
	lbl.add_theme_color_override("font_color", NoirTheme.TEXT_LIGHT)
	lbl.add_theme_color_override("font_outline_color", COLOR_INK)
	lbl.add_theme_constant_override("outline_size", 8)
	strip.add_child(lbl)
	add_child(strip)
	var h := strip.get_combined_minimum_size().y
	strip.size = Vector2(size.x, h)
	strip.position = Vector2(0.0, size.y * 0.36 - h * 0.5)
	strip.pivot_offset = strip.size * 0.5
	strip.scale = Vector2(1.0, 0.2)
	strip.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(strip, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(strip, "scale", Vector2.ONE, 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(strip, "modulate:a", 0.0, 0.25)
	tw.tween_callback(strip.queue_free)


func screen_flash(color: Color) -> void:
	if fast:
		return
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 0.0, 0.4)
	tw.tween_callback(rect.queue_free)


func flash(target: CanvasItem, color: Color) -> void:
	if fast:
		return
	target.modulate = color
	create_tween().tween_property(target, "modulate", Color.WHITE, 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Positional jolts; the parent container re-sorts afterwards so layout is never lost.
func shake(target: Control, strength: float) -> void:
	var steps: Array[Vector2] = []
	for i in range(7):
		var falloff := 1.0 - float(i) / 7.0
		steps.append(Vector2(randf_range(-1.0, 1.0), randf_range(-0.4, 0.4)) * strength * falloff)
	_jolt(target, steps, 0.045)


func lunge(target: Control, offset: Vector2) -> void:
	_jolt(target, [offset * 0.35, offset, offset * 0.6], 0.06)


func bob(target: Control) -> void:
	_jolt(target, [Vector2(0, -10), Vector2(0, -12), Vector2(0, -4)], 0.08)


func _jolt(target: Control, offsets: Array[Vector2], step_time: float) -> void:
	if fast:
		return
	var key := target.get_instance_id()
	var base := target.position
	if _panel_tweens.has(key):
		var prev: Dictionary = _panel_tweens[key]
		if (prev.tween as Tween).is_valid():
			(prev.tween as Tween).kill()
		base = prev.base
	var tw := create_tween()
	for off in offsets:
		tw.tween_property(target, "position", base + off, step_time) \
			.set_trans(Tween.TRANS_SINE)
	tw.tween_property(target, "position", base, step_time * 2.0) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_end_jolt.bind(target, key))
	_panel_tweens[key] = {"tween": tw, "base": base}


func _end_jolt(target: Control, key: int) -> void:
	_panel_tweens.erase(key)
	var parent := target.get_parent()
	if parent is Container:
		(parent as Container).queue_sort()


func pop(target: Control, peak: float = 1.12) -> void:
	if fast:
		return
	target.pivot_offset = target.size * 0.5
	var tw := create_tween()
	tw.tween_property(target, "scale", Vector2(peak, peak), 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_SINE)
