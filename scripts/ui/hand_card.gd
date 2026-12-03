class_name HandCard
extends Button
## A playing card for the touch hand: AP coin, type icon, name and effect, drawn in
## the ink-noir style. Selected cards lift and show PLAY; locked cards say why.

const INK := Color("#0d0c10")
const PAPER := Color("#24212b")
const PAPER_LOCKED := Color("#18161c")
const EDGE := Color("#4e4a59")
const TEXT := Color("#efebe2")
const MUTED := Color("#8d8794")
const ORANGE := Color("#e8792b")
const TYPE_COLORS := {
	&"fight": Color("#ff6b4a"),
	&"talk": Color("#8fd3ff"),
	&"block": Color("#f5c56b"),
	&"distract": Color("#c49bff"),
	&"sneak": Color("#9be0b0"),
}
const LIFT_PX := 14.0
## Headroom above the resting card for the lift and the PLAY tag (stays inside the rect).
const HEADROOM := 24.0

var card_name: String = ""
var ap_cost: int = 0
var effect_type: StringName = &"fight"
## Short effect shown on the face, e.g. "-5 Resolve". May contain one line break.
var effect_text: String = ""
var locked: bool = false
var lock_text: String = ""
var selected: bool = false:
	set(value):
		if selected == value:
			return
		selected = value
		_animate_lift()

var lift: float = 0.0:
	set(value):
		lift = value
		queue_redraw()

var _lift_tween: Tween


func _init() -> void:
	flat = true
	text = ""
	focus_mode = Control.FOCUS_NONE
	clip_contents = false
	custom_minimum_size = Vector2(72, 136)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func setup(
	p_name: String, p_cost: int, p_type: StringName, p_effect: String,
	p_locked: bool, p_lock_text: String, p_selected: bool
) -> void:
	card_name = p_name
	ap_cost = p_cost
	effect_type = p_type
	effect_text = p_effect
	locked = p_locked
	lock_text = p_lock_text
	selected = p_selected
	lift = LIFT_PX if p_selected else 0.0
	tooltip_text = "%s (%d AP)\n%s" % [card_name, ap_cost, lock_text if locked else effect_text]
	queue_redraw()


func _animate_lift() -> void:
	if _lift_tween and _lift_tween.is_valid():
		_lift_tween.kill()
	if not is_inside_tree() or GameState.debug_shot_mode:
		lift = LIFT_PX if selected else 0.0
		return
	_lift_tween = create_tween()
	_lift_tween.tween_property(self, "lift", LIFT_PX if selected else 0.0, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func type_color() -> Color:
	return TYPE_COLORS.get(effect_type, TEXT)


func _draw() -> void:
	var font := get_theme_default_font()
	var w := size.x
	var h := size.y - HEADROOM
	var top := HEADROOM - lift
	var col := type_color()
	var dim := 0.5 if locked else 1.0
	var body := Rect2(Vector2(0, top), Vector2(w, h))

	# Shadow, paper, coloured head band, border.
	draw_rect(Rect2(body.position + Vector2(3, 4), body.size), Color(0, 0, 0, 0.45), true)
	draw_rect(body, PAPER_LOCKED if locked else PAPER, true)
	var band := Rect2(body.position, Vector2(w, 6))
	draw_rect(band, Color(col, 0.35 if locked else 0.9), true)
	var border := ORANGE if selected else EDGE
	draw_rect(body, border, false, 3.0 if selected else 1.5)
	if is_hovered() and not selected and not locked:
		draw_rect(body.grow(-3), Color(col, 0.35), false, 1.5)

	# Type icon.
	var icon_c := Vector2(w * 0.5, top + h * 0.29)
	var icon_r := minf(w * 0.24, 18.0)
	_draw_icon(icon_c, icon_r, Color(col, dim))

	# AP coin.
	var coin := Vector2(15, top + 19)
	draw_circle(coin, 12.5, INK)
	draw_circle(coin, 11.0, ORANGE if not locked else Color("#6b5a4c"))
	var cost := str(ap_cost)
	var cs := font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	draw_string(font, coin + Vector2(-cs.x * 0.5, 6), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)

	# Name (up to two lines) and effect / lock reason.
	var foot := lock_text if locked else effect_text
	var foot_lines := foot.count("\n") + 1
	var foot_y := top + h - 10.0 - 15.0 * (foot_lines - 1)
	var name_w := font.get_string_size(card_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var name_lines := 1 if name_w <= w - 8 else 2
	var name_y := foot_y - 20.0 - 16.0 * (name_lines - 1)
	draw_multiline_string(
		font, Vector2(4, name_y), card_name, HORIZONTAL_ALIGNMENT_CENTER, w - 8, 15, 2,
		Color(TEXT, 0.55 if locked else 1.0)
	)
	var foot_col := Color("#d77a6a") if locked else col
	draw_multiline_string(
		font, Vector2(4, foot_y), foot, HORIZONTAL_ALIGNMENT_CENTER, w - 8, 14, 2, foot_col
	)

	if selected:
		var tag := "PLAY"
		var ts := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
		var pill := Rect2(Vector2(w * 0.5 - ts.x * 0.5 - 9, maxf(0.0, top - 11)), Vector2(ts.x + 18, 22))
		draw_rect(pill, ORANGE, true)
		draw_rect(pill, INK, false, 1.5)
		draw_string(
			font, pill.position + Vector2(9, 16), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK
		)


func _draw_icon(c: Vector2, r: float, col: Color) -> void:
	var lw := maxf(2.0, r * 0.16)
	match effect_type:
		&"fight":
			# Ink burst.
			var pts := PackedVector2Array()
			for i in range(16):
				var a := TAU * float(i) / 16.0 - PI * 0.5
				var rr := r if i % 2 == 0 else r * 0.48
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			draw_colored_polygon(pts, Color(col, 0.25))
			pts.append(pts[0])
			draw_polyline(pts, col, lw, true)
		&"talk":
			# Speech bubble with three dots.
			var box := Rect2(c - Vector2(r, r * 0.7), Vector2(r * 2.0, r * 1.25))
			draw_rect(box, Color(col, 0.22), true)
			draw_rect(box, col, false, lw)
			var tail := PackedVector2Array([
				c + Vector2(-r * 0.45, r * 0.55), c + Vector2(-r * 0.7, r * 1.05),
				c + Vector2(-r * 0.05, r * 0.55),
			])
			draw_colored_polygon(tail, col)
			for i in range(3):
				draw_circle(c + Vector2((i - 1) * r * 0.55, -r * 0.08), r * 0.13, col)
		&"block":
			# Shield.
			var sh := PackedVector2Array([
				c + Vector2(-r * 0.85, -r * 0.8), c + Vector2(r * 0.85, -r * 0.8),
				c + Vector2(r * 0.8, r * 0.1), c + Vector2(0, r), c + Vector2(-r * 0.8, r * 0.1),
			])
			draw_colored_polygon(sh, Color(col, 0.22))
			sh.append(sh[0])
			draw_polyline(sh, col, lw, true)
			draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.7), col, lw * 0.7)
		&"distract":
			# Spiral.
			var sp := PackedVector2Array()
			for i in range(40):
				var t := float(i) / 39.0
				var a := t * TAU * 2.2
				sp.append(c + Vector2(cos(a), sin(a)) * r * (0.12 + 0.88 * t))
			draw_polyline(sp, col, lw, true)
		&"sneak":
			# Doorway with an arrow slipping out.
			var door := Rect2(c - Vector2(r * 0.9, r), Vector2(r * 1.1, r * 2.0))
			draw_rect(door, Color(col, 0.22), true)
			draw_rect(door, col, false, lw)
			draw_line(c + Vector2(-r * 0.2, 0), c + Vector2(r, 0), col, lw)
			draw_line(c + Vector2(r * 0.55, -r * 0.4), c + Vector2(r, 0), col, lw)
			draw_line(c + Vector2(r * 0.55, r * 0.4), c + Vector2(r, 0), col, lw)
		_:
			draw_circle(c, r * 0.6, col)
