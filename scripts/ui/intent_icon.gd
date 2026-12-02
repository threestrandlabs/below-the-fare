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
	custom_minimum_size = Vector2(32, 32)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var h := size.y
	var cx := w * 0.5
	var cy := h * 0.5
	var r := minf(w, h) * 0.40

	if skipped:
		var s := r * 0.65
		var p0 := Vector2(cx - s, cy - s)
		var p1 := Vector2(cx + s, cy + s)
		var p2 := Vector2(cx + s, cy - s)
		var p3 := Vector2(cx - s, cy + s)
		draw_circle(Vector2(cx, cy), r * 0.85, Color(0.22, 0.20, 0.25, 0.85))
		draw_line(p0, p1, INK, 5.0)
		draw_line(p2, p3, INK, 5.0)
		draw_line(p0, p1, MUTED, 2.8)
		draw_line(p2, p3, MUTED, 2.8)
		return

	match intent_kind:
		&"attack":
			# Chunky tilted impact blade + highlight edge
			var blade := PackedVector2Array([
				Vector2(cx + r * 0.85, cy - r * 0.85),
				Vector2(cx + r * 0.20, cy - r * 0.72),
				Vector2(cx - r * 0.55, cy + r * 0.08),
				Vector2(cx - r * 0.12, cy + r * 0.52),
				Vector2(cx + r * 0.68, cy - r * 0.22),
			])
			draw_colored_polygon(blade, ACCENT_HI)
			var closed := blade.duplicate()
			closed.append(blade[0])
			draw_polyline(closed, INK, 2.2)
			draw_line(
				Vector2(cx + r * 0.60, cy - r * 0.60),
				Vector2(cx - r * 0.22, cy + r * 0.22),
				Color("#fff0d4"),
				2.0
			)
			# Crossguard + pommel
			draw_line(
				Vector2(cx - r * 0.65, cy - r * 0.10),
				Vector2(cx + r * 0.08, cy + r * 0.63),
				INK,
				4.5
			)
			draw_line(
				Vector2(cx - r * 0.62, cy - r * 0.07),
				Vector2(cx + r * 0.05, cy + r * 0.60),
				PAPER,
				2.2
			)
			draw_line(
				Vector2(cx - r * 0.34, cy + r * 0.34),
				Vector2(cx - r * 0.72, cy + r * 0.72),
				INK,
				4.5
			)
			draw_line(
				Vector2(cx - r * 0.34, cy + r * 0.34),
				Vector2(cx - r * 0.68, cy + r * 0.68),
				ACCENT,
				2.2
			)
		&"guard":
			var pts := PackedVector2Array([
				Vector2(cx - r * 0.78, cy - r * 0.82),
				Vector2(cx + r * 0.78, cy - r * 0.82),
				Vector2(cx + r * 0.78, cy + r * 0.12),
				Vector2(cx, cy + r * 0.92),
				Vector2(cx - r * 0.78, cy + r * 0.12),
			])
			draw_colored_polygon(pts, PAPER)
			var right_half := PackedVector2Array([
				Vector2(cx, cy - r * 0.82),
				Vector2(cx + r * 0.78, cy - r * 0.82),
				Vector2(cx + r * 0.78, cy + r * 0.12),
				Vector2(cx, cy + r * 0.92),
			])
			draw_colored_polygon(right_half, Color("#b8b3aa"))
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, INK, 2.4)
		&"haggle_back":
			var bubble := PackedVector2Array([
				Vector2(cx - r * 0.85, cy - r * 0.72),
				Vector2(cx + r * 0.85, cy - r * 0.72),
				Vector2(cx + r * 0.85, cy + r * 0.35),
				Vector2(cx + r * 0.10, cy + r * 0.35),
				Vector2(cx - r * 0.40, cy + r * 0.85),
				Vector2(cx - r * 0.30, cy + r * 0.35),
				Vector2(cx - r * 0.85, cy + r * 0.35),
			])
			draw_colored_polygon(bubble, PAPER)
			var closed := bubble.duplicate()
			closed.append(bubble[0])
			draw_polyline(closed, ACCENT_HI, 2.2)
			for dx in [-r * 0.38, 0.0, r * 0.38]:
				draw_circle(Vector2(cx + dx, cy - r * 0.18), 2.2, INK)
		_:
			draw_rect(Rect2(cx - r * 0.52, cy - r * 0.62, r * 0.36, r * 1.24), MUTED)
			draw_rect(Rect2(cx + r * 0.16, cy - r * 0.62, r * 0.36, r * 1.24), MUTED)
