extends Node
## Adapts window content scaling between portrait phone and landscape layouts.

signal layout_changed(is_portrait: bool)

const PORTRAIT_ASPECT_THRESHOLD := 1.05
const LANDSCAPE_DESKTOP_MIN_HEIGHT := 700

const PORTRAIT_SCALE_SIZE := Vector2i(450, 800)
const LANDSCAPE_DESKTOP_SIZE := Vector2i(1600, 900)
const LANDSCAPE_PHONE_SIZE := Vector2i(1280, 720)

var portrait: bool = false
var _initialized: bool = false


static func classify(window_size: Vector2i) -> Dictionary:
	if window_size.x <= 0 or window_size.y <= 0:
		return {
			"portrait": false,
			"scale_size": LANDSCAPE_DESKTOP_SIZE,
		}
	var is_portrait := float(window_size.y) > float(window_size.x) * PORTRAIT_ASPECT_THRESHOLD
	if is_portrait:
		return {
			"portrait": true,
			"scale_size": PORTRAIT_SCALE_SIZE,
		}
	var scale_size := (
		LANDSCAPE_DESKTOP_SIZE
		if window_size.y >= LANDSCAPE_DESKTOP_MIN_HEIGHT
		else LANDSCAPE_PHONE_SIZE
	)
	return {
		"portrait": false,
		"scale_size": scale_size,
	}


func _ready() -> void:
	get_tree().root.size_changed.connect(_on_root_size_changed)
	_apply_window_metrics()


func logical_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _on_root_size_changed() -> void:
	_apply_window_metrics()


func _apply_window_metrics() -> void:
	var win := get_window()
	if win == null:
		return
	var info := classify(win.size)
	var next_portrait: bool = bool(info["portrait"])
	var next_scale: Vector2i = info["scale_size"]

	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if win.content_scale_size != next_scale:
		win.content_scale_size = next_scale

	var changed := _initialized and next_portrait != portrait
	portrait = next_portrait
	_initialized = true
	if changed:
		layout_changed.emit(portrait)
