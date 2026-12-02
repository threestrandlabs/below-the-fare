class_name PortraitCanvas
extends Control
## Procedural ink comic-noir character portrait renderer with 3 expressions.

const INK := Color("#121016")
const PAPER := Color("#dcd7cc")
const MID_WASH := Color("#8a8690")
const DARK_WASH := Color("#36333f")
const PANEL_BG := Color("#1f1d26")
const ACCENT := Color("#e8792b")
const ACCENT_HI := Color("#f59d56")

@export var character_id: StringName = &"ren":
	set(value):
		character_id = value
		queue_redraw()

@export var expression: StringName = &"neutral":
	set(value):
		expression = value
		queue_redraw()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_portrait(p_character_id: StringName, p_expression: StringName = &"neutral") -> void:
	character_id = p_character_id
	expression = p_expression
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 16.0 or h < 16.0:
		return

	draw_rect(Rect2(Vector2.ZERO, size), PANEL_BG, true)
	var sc := minf(w, h) / 220.0
	var cx := w * 0.5
	var cy := h * 0.56

	# Subtle comic halftone / diagonal ink rain lines spanning full panel width
	var rain_step := maxf(24.0, 28.0 * sc)
	var x_cursor := -40.0 * sc
	while x_cursor < w + 60.0 * sc:
		draw_line(
			Vector2(x_cursor, 6.0),
			Vector2(x_cursor - 28.0 * sc, h - 6.0),
			Color(0.24, 0.22, 0.29, 0.45),
			maxf(1.0, 1.5 * sc)
		)
		x_cursor += rain_step

	# Comic noir vignette bands at left/right margins when panel is wide
	if w > h * 1.15:
		var side_w := (w - h) * 0.38
		draw_rect(Rect2(0.0, 0.0, side_w, h), Color(0.06, 0.055, 0.08, 0.35), true)
		draw_rect(Rect2(w - side_w, 0.0, side_w, h), Color(0.06, 0.055, 0.08, 0.35), true)

	# Spotlight wash behind head
	draw_circle(Vector2(cx, cy - 22.0 * sc), 74.0 * sc, Color(0.91, 0.475, 0.169, 0.16))

	match character_id:
		&"ren":
			_draw_ren(cx, cy, sc)
		&"debt_collector":
			_draw_collector(cx, cy, sc)
		&"rival_rider":
			_draw_rider(cx, cy, sc)
		_:
			_draw_uncle(cx, cy, sc)

	# Crisp comic panel border
	draw_rect(Rect2(Vector2.ZERO, size), INK, false, maxf(2.0, 4.0 * sc))
	draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color("#4e4a59"), false, 1.5)


func _draw_ren(cx: float, cy: float, sc: float) -> void:
	# Shoulders & jacket + orange delivery strap
	_draw_poly_ink([
		Vector2(cx - 70 * sc, cy + 98 * sc),
		Vector2(cx - 56 * sc, cy + 28 * sc),
		Vector2(cx + 56 * sc, cy + 28 * sc),
		Vector2(cx + 70 * sc, cy + 98 * sc),
	], DARK_WASH, sc)
	_draw_poly_ink([
		Vector2(cx - 46 * sc, cy + 28 * sc),
		Vector2(cx - 24 * sc, cy + 28 * sc),
		Vector2(cx + 8 * sc, cy + 98 * sc),
		Vector2(cx - 16 * sc, cy + 98 * sc),
	], ACCENT, sc)

	# Open-face riding helmet shell
	_draw_poly_ink([
		Vector2(cx - 48 * sc, cy + 16 * sc),
		Vector2(cx - 54 * sc, cy - 42 * sc),
		Vector2(cx - 32 * sc, cy - 76 * sc),
		Vector2(cx + 32 * sc, cy - 76 * sc),
		Vector2(cx + 52 * sc, cy - 42 * sc),
		Vector2(cx + 46 * sc, cy + 16 * sc),
	], PAPER, sc)
	# Orange helmet stripe
	_draw_poly_ink([
		Vector2(cx - 12 * sc, cy - 76 * sc),
		Vector2(cx + 12 * sc, cy - 76 * sc),
		Vector2(cx + 10 * sc, cy - 46 * sc),
		Vector2(cx - 10 * sc, cy - 46 * sc),
	], ACCENT, sc)

	# Face inside helmet opening
	_draw_poly_ink([
		Vector2(cx - 32 * sc, cy - 40 * sc),
		Vector2(cx + 32 * sc, cy - 40 * sc),
		Vector2(cx + 28 * sc, cy + 18 * sc),
		Vector2(cx, cy + 30 * sc),
		Vector2(cx - 28 * sc, cy + 18 * sc),
	], Color("#cfc7ba"), sc)

	# Raised tinted visor across forehead
	_draw_poly_ink([
		Vector2(cx - 38 * sc, cy - 48 * sc),
		Vector2(cx + 38 * sc, cy - 48 * sc),
		Vector2(cx + 34 * sc, cy - 32 * sc),
		Vector2(cx - 34 * sc, cy - 32 * sc),
	], Color("#23212c"), sc)

	_draw_face_features(cx, cy - 6 * sc, sc, 1.0)


func _draw_collector(cx: float, cy: float, sc: float) -> void:
	# High-collar coat + clipboard edge
	_draw_poly_ink([
		Vector2(cx - 72 * sc, cy + 98 * sc),
		Vector2(cx - 54 * sc, cy + 26 * sc),
		Vector2(cx + 54 * sc, cy + 26 * sc),
		Vector2(cx + 72 * sc, cy + 98 * sc),
	], Color("#2b2935"), sc)
	_draw_poly_ink([
		Vector2(cx - 22 * sc, cy + 26 * sc),
		Vector2(cx + 22 * sc, cy + 26 * sc),
		Vector2(cx, cy + 72 * sc),
	], PAPER, sc)
	# Orange tie / ledger clip
	_draw_poly_ink([
		Vector2(cx - 6 * sc, cy + 34 * sc),
		Vector2(cx + 6 * sc, cy + 34 * sc),
		Vector2(cx + 4 * sc, cy + 84 * sc),
		Vector2(cx - 4 * sc, cy + 84 * sc),
	], ACCENT, sc)

	# Angular face + combed hair
	_draw_poly_ink([
		Vector2(cx - 34 * sc, cy - 52 * sc),
		Vector2(cx + 34 * sc, cy - 52 * sc),
		Vector2(cx + 30 * sc, cy + 18 * sc),
		Vector2(cx, cy + 32 * sc),
		Vector2(cx - 30 * sc, cy + 18 * sc),
	], Color("#c8c0b4"), sc)
	_draw_poly_ink([
		Vector2(cx - 38 * sc, cy - 44 * sc),
		Vector2(cx - 34 * sc, cy - 76 * sc),
		Vector2(cx + 28 * sc, cy - 78 * sc),
		Vector2(cx + 40 * sc, cy - 52 * sc),
		Vector2(cx + 12 * sc, cy - 48 * sc),
		Vector2(cx - 18 * sc, cy - 56 * sc),
	], INK, sc)

	_draw_face_features(cx, cy - 8 * sc, sc, 0.95)
	# Rectangular wire glasses
	var lw := maxf(1.5, 2.5 * sc)
	draw_rect(Rect2(cx - 28 * sc, cy - 22 * sc, 22 * sc, 13 * sc), INK, false, lw)
	draw_rect(Rect2(cx + 6 * sc, cy - 22 * sc, 22 * sc, 13 * sc), INK, false, lw)
	draw_line(Vector2(cx - 6 * sc, cy - 16 * sc), Vector2(cx + 6 * sc, cy - 16 * sc), INK, lw)


func _draw_rider(cx: float, cy: float, sc: float) -> void:
	# Windbreaker & street scarf
	_draw_poly_ink([
		Vector2(cx - 72 * sc, cy + 98 * sc),
		Vector2(cx - 56 * sc, cy + 30 * sc),
		Vector2(cx + 56 * sc, cy + 30 * sc),
		Vector2(cx + 72 * sc, cy + 98 * sc),
	], Color("#2e2d39"), sc)
	_draw_poly_ink([
		Vector2(cx - 42 * sc, cy + 20 * sc),
		Vector2(cx + 42 * sc, cy + 20 * sc),
		Vector2(cx + 36 * sc, cy + 44 * sc),
		Vector2(cx - 36 * sc, cy + 44 * sc),
	], ACCENT, sc)

	# Sleek dark street helmet + angled face
	_draw_poly_ink([
		Vector2(cx - 46 * sc, cy - 6 * sc),
		Vector2(cx - 48 * sc, cy - 52 * sc),
		Vector2(cx - 18 * sc, cy - 78 * sc),
		Vector2(cx + 28 * sc, cy - 74 * sc),
		Vector2(cx + 48 * sc, cy - 42 * sc),
		Vector2(cx + 44 * sc, cy - 6 * sc),
	], DARK_WASH, sc)
	_draw_poly_ink([
		Vector2(cx - 32 * sc, cy - 36 * sc),
		Vector2(cx + 32 * sc, cy - 36 * sc),
		Vector2(cx + 26 * sc, cy + 16 * sc),
		Vector2(cx, cy + 26 * sc),
		Vector2(cx - 26 * sc, cy + 16 * sc),
	], Color("#bfb7aa"), sc)
	# Orange goggles pushed onto helmet brow
	_draw_poly_ink([
		Vector2(cx - 34 * sc, cy - 58 * sc),
		Vector2(cx + 34 * sc, cy - 58 * sc),
		Vector2(cx + 30 * sc, cy - 40 * sc),
		Vector2(cx - 30 * sc, cy - 40 * sc),
	], ACCENT_HI, sc)

	_draw_face_features(cx, cy - 6 * sc, sc, 1.0)


func _draw_uncle(cx: float, cy: float, sc: float) -> void:
	# Singlet & hawker towel over left shoulder
	_draw_poly_ink([
		Vector2(cx - 72 * sc, cy + 98 * sc),
		Vector2(cx - 56 * sc, cy + 28 * sc),
		Vector2(cx + 56 * sc, cy + 28 * sc),
		Vector2(cx + 72 * sc, cy + 98 * sc),
	], Color("#8b8780"), sc)
	_draw_poly_ink([
		Vector2(cx - 52 * sc, cy + 28 * sc),
		Vector2(cx - 26 * sc, cy + 24 * sc),
		Vector2(cx - 14 * sc, cy + 94 * sc),
		Vector2(cx - 46 * sc, cy + 94 * sc),
	], PAPER, sc)
	_draw_poly_ink([
		Vector2(cx - 44 * sc, cy + 62 * sc),
		Vector2(cx - 18 * sc, cy + 62 * sc),
		Vector2(cx - 16 * sc, cy + 72 * sc),
		Vector2(cx - 44 * sc, cy + 72 * sc),
	], ACCENT, sc)

	# Rounder face + short silver-streaked hair
	_draw_poly_ink([
		Vector2(cx - 38 * sc, cy - 46 * sc),
		Vector2(cx + 38 * sc, cy - 46 * sc),
		Vector2(cx + 36 * sc, cy + 14 * sc),
		Vector2(cx + 12 * sc, cy + 30 * sc),
		Vector2(cx - 12 * sc, cy + 30 * sc),
		Vector2(cx - 36 * sc, cy + 14 * sc),
	], Color("#c7bdb0"), sc)
	_draw_poly_ink([
		Vector2(cx - 40 * sc, cy - 38 * sc),
		Vector2(cx - 34 * sc, cy - 68 * sc),
		Vector2(cx, cy - 74 * sc),
		Vector2(cx + 34 * sc, cy - 68 * sc),
		Vector2(cx + 40 * sc, cy - 38 * sc),
		Vector2(cx + 22 * sc, cy - 52 * sc),
		Vector2(cx - 22 * sc, cy - 52 * sc),
	], MID_WASH, sc)

	_draw_face_features(cx, cy - 6 * sc, sc, 1.05)


func _draw_face_features(cx: float, ey: float, sc: float, brow_scale: float) -> void:
	var lw := maxf(1.5, 3.0 * sc)
	var eye_dx := 14.0 * sc
	var brow_tilt := 0.0
	if expression == &"tense":
		brow_tilt = 5.0 * sc
	elif expression == &"resolved":
		brow_tilt = -3.0 * sc

	# Eyes
	var eye_r := 3.2 * sc
	if expression == &"resolved":
		draw_arc(
			Vector2(cx - eye_dx, ey - 8 * sc), 5.0 * sc, PI, TAU, 8, INK, lw
		)
		draw_arc(
			Vector2(cx + eye_dx, ey - 8 * sc), 5.0 * sc, PI, TAU, 8, INK, lw
		)
	else:
		draw_circle(Vector2(cx - eye_dx, ey - 10 * sc), eye_r, INK)
		draw_circle(Vector2(cx + eye_dx, ey - 10 * sc), eye_r, INK)

	# Eyebrows
	var bw := 11.0 * sc * brow_scale
	draw_line(
		Vector2(cx - eye_dx - bw, ey - 18 * sc - brow_tilt),
		Vector2(cx - eye_dx + bw * 0.7, ey - 18 * sc + brow_tilt),
		INK,
		lw
	)
	draw_line(
		Vector2(cx + eye_dx - bw * 0.7, ey - 18 * sc + brow_tilt),
		Vector2(cx + eye_dx + bw, ey - 18 * sc - brow_tilt),
		INK,
		lw
	)

	# Nose line
	draw_line(
		Vector2(cx, ey - 8 * sc),
		Vector2(cx - 3 * sc, ey + 5 * sc),
		INK,
		maxf(1.2, 2.0 * sc)
	)

	# Mouth by expression
	if expression == &"tense":
		draw_polyline(PackedVector2Array([
			Vector2(cx - 12 * sc, ey + 18 * sc),
			Vector2(cx, ey + 13 * sc),
			Vector2(cx + 12 * sc, ey + 18 * sc),
		]), INK, lw)
		# Comic stress tick on cheek/temple
		draw_line(
			Vector2(cx + 38 * sc, ey - 28 * sc),
			Vector2(cx + 46 * sc, ey - 36 * sc),
			ACCENT_HI,
			lw
		)
	elif expression == &"resolved":
		draw_polyline(PackedVector2Array([
			Vector2(cx - 11 * sc, ey + 14 * sc),
			Vector2(cx, ey + 19 * sc),
			Vector2(cx + 12 * sc, ey + 14 * sc),
		]), INK, lw)
	else:
		draw_line(
			Vector2(cx - 10 * sc, ey + 16 * sc),
			Vector2(cx + 10 * sc, ey + 16 * sc),
			INK,
			lw
		)


func _draw_poly_ink(pts: Array, fill: Color, sc: float) -> void:
	var poly := PackedVector2Array(pts)
	draw_colored_polygon(poly, fill)
	var closed := poly.duplicate()
	closed.append(poly[0])
	draw_polyline(closed, INK, maxf(1.5, 2.8 * sc))
