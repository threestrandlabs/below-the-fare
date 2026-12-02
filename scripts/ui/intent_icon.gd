class_name IntentIcon
extends Control
## Draws crisp ink-noir icons for telegraphed opponent intents.

const INK := Color("#121016")
const ACCENT := Color("#e8792b")
const ACCENT_HI := Color("#f59d56")
const PAPER := Color("#efebe2")
const MUTED := Color("#8a8690")

var intent_kind: StringName = &"attack":
	set(value):
		intent_kind = value
		queue_redraw()

var skipped: bool = false:
	set(value):
		skipped = value
		queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(28, 28)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var h := size.y
	var cx := w * 0.5
	var cy := h * 0.5
	var r := minf(w, h) * 0.38

	if skipped:
		draw_line(Vector2(cx - r, cy - r), Vector2(cx + r, cy + r), MUTED, 3.0)
		draw_line(Vector2(cx + r, cy - r), Vector2(cx - r, cy + r), MUTED, 3.0)
		return

	match intent_kind:
		&"attack":
			# Sharp comic impact bolt / blade
			var pts := PackedVector2Array([
				Vector2(cx + 2, cy - r),
				Vector2(cx - r * 0.4, cy),
				Vector2(cx + 1, cy),
				Vector2(cx - 2, cy + r),
				Vector2(cx + r * 0.5, cy - 1),
				Vector2(cx, cy - 1),
			])
			draw_colored_polygon(pts, ACCENT_HI)
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, INK, 1.8)
		&"guard":
			var pts := PackedVector2Array([
				Vector2(cx - r * 0.8, cy - r * 0.8),
				Vector2(cx + r * 0.8, cy - r * 0.8),
				Vector2(cx + r * 0.8, cy + r * 0.1),
				Vector2(cx, cy + r),
				Vector2(cx - r * 0.8, cy + r * 0.1),
			])
			draw_colored_polygon(pts, PAPER)
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, INK, 2.0)
		&"haggle_back":
			draw_arc(Vector2(cx, cy - 1), r * 0.85, 0.0, TAU, 16, ACCENT_HI, 2.5)
			draw_line(Vector2(cx - r * 0.4, cy - 1), Vector2(cx + r * 0.4, cy - 1), PAPER, 2.2)
		_:
			draw_circle(Vector2(cx, cy), r * 0.5, MUTED)
