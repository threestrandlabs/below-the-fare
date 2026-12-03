class_name InkCard
extends Button
## Painted encounter card: ink-wash frame and vignette (tools/inkart/cards.py) with
## cost, name, type and rules text drawn on top so it stays crisp at any size.
## Small (in-hand) cards print the short effect; large (inspect) cards print the
## full rules text. Swiping a card upward emits `swiped_up`.

signal swiped_up

## Frame design space (pixels of the 300x420 frame texture).
const DESIGN := Vector2(300.0, 420.0)
const ART_RECT := Rect2(28.0, 66.0, 244.0, 168.0)
const COST_CENTER := Vector2(38.0, 40.0)
const NAME_RECT := Rect2(70.0, 18.0, 186.0, 42.0)
const TYPE_CENTER := Vector2(150.0, 240.0)
const PANEL_RECT := Rect2(40.0, 270.0, 220.0, 120.0)
const SWIPE_PX := 46.0
const INK := Color("#17141b")
const PAPER := Color("#efe7d6")
const ORANGE := Color("#e8792b")
const STAMP := Color("#c0392b")
const TYPE_LABELS := {
	&"fight": "ATTACK",
	&"talk": "TALK",
	&"block": "GUARD",
	&"distract": "TRICK",
	&"sneak": "ESCAPE",
	&"focus": "FOCUS",
	&"attack": "THEIR STRIKE",
	&"guard": "THEIR GUARD",
	&"haggle_back": "THEIR RETORT",
}
## Cards narrower than this print the short effect instead of the rules text.
const DETAIL_MIN_WIDTH := 170.0

static var _tex_cache: Dictionary = {}

var card_id: StringName = &""
var card_name: String = ""
var ap_cost: int = 0
var effect_type: StringName = &"fight"
var rules_text: String = ""
## Short effect for the small face, e.g. "-5 Resolve" (may hold one line break).
var effect_text: String = ""
var locked: bool = false
## Opponent card: the medallion shows the move's strength instead of an AP cost.
var is_enemy: bool = false
var lock_text: String = ""
var highlighted: bool = false:
	set(value):
		highlighted = value
		queue_redraw()
## Text for the pill on the card's lower edge (inspect view), empty for none.
var tag_text: String = ""
var drag_dy: float = 0.0:
	set(value):
		drag_dy = value
		queue_redraw()

var _press_pos: Vector2
var _pressing: bool = false


func _init() -> void:
	flat = true
	text = ""
	focus_mode = Control.FOCUS_NONE
	clip_contents = false
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(64, 90)
	gui_input.connect(_on_gui_input)


func setup(card: CardData, p_effect: String, p_locked: bool, p_lock_text: String) -> void:
	card_id = card.id
	card_name = card.card_name
	ap_cost = card.ap_cost
	is_enemy = &"enemy" in card.tags
	effect_type = card.effect_type
	rules_text = card.description
	effect_text = p_effect
	locked = p_locked
	lock_text = p_lock_text
	tooltip_text = "%s (%d AP)\n%s" % [card_name, ap_cost, rules_text]
	if is_enemy:
		tooltip_text = "%s\n%s" % [card_name, rules_text]
		ap_cost = card.effect_amount
	queue_redraw()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			_press_pos = mb.global_position
			_pressing = true
		elif _pressing:
			_pressing = false
			var swiped := _press_pos.y - mb.global_position.y > SWIPE_PX
			drag_dy = 0.0
			if swiped:
				accept_event()
				swiped_up.emit()
	elif event is InputEventMouseMotion and _pressing:
		var dy := (event as InputEventMouseMotion).global_position.y - _press_pos.y
		drag_dy = clampf(dy, -SWIPE_PX * 1.6, 0.0) * 0.8


static func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]


func _draw() -> void:
	var s := size.x / DESIGN.x
	if s <= 0.0:
		return
	draw_set_transform(Vector2(0.0, drag_dy))
	var font := get_theme_default_font()
	var detail := size.x >= DETAIL_MIN_WIDTH

	if highlighted:
		draw_rect(Rect2(Vector2(-5, -5), size + Vector2(10, 10)), Color(ORANGE, 0.35), true)
		draw_rect(Rect2(Vector2(-3, -3), size + Vector2(6, 6)), ORANGE, false, 3.0)
	var art := _tex("res://assets/cards/art_%s.png" % card_id)
	if art != null:
		draw_texture_rect(art, _r(ART_RECT, s), false)
	var frame := _tex("res://assets/cards/frame_%s.png" % effect_type)
	if frame != null:
		draw_texture_rect(frame, Rect2(Vector2.ZERO, size), false)

	# Cost on the orange medallion.
	var cost_size := maxi(13, int(34.0 * s))
	var cost_col := PAPER if is_enemy else INK
	var cost_rim := INK if is_enemy else PAPER
	_draw_centered(
		font, str(ap_cost), COST_CENTER * s, cost_size, cost_col, cost_rim, maxi(2, int(5 * s))
	)

	# Name, shrunk to fit the banner.
	var name_box := _r(NAME_RECT, s)
	var name_size := maxi(9, int(25.0 * s))
	while name_size > 8 and _text_w(font, card_name, name_size) > name_box.size.x:
		name_size -= 1
	_draw_centered(font, card_name, name_box.get_center(), name_size, INK)

	if detail:
		_draw_centered(
			font, TYPE_LABELS.get(effect_type, ""), TYPE_CENTER * s, int(15.0 * s), PAPER, INK, 3
		)
	var panel := _r(PANEL_RECT, s)
	var body := rules_text if detail else effect_text
	var body_size := int(19.0 * s) if detail else maxi(11, int(40.0 * s))
	_draw_paragraph(font, body, panel, body_size, INK)

	if locked:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.07, 0.5), true)
		_draw_stamp(font, lock_text.replace("\n", " ").to_upper(), s)
	if not tag_text.is_empty():
		_draw_tag(font, tag_text, s)
	draw_set_transform(Vector2.ZERO)


func _text_w(font: Font, txt: String, fsize: int) -> float:
	return font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x


func _r(rect: Rect2, s: float) -> Rect2:
	return Rect2(rect.position * s, rect.size * s)


func _draw_centered(
	font: Font, txt: String, center: Vector2, fsize: int, col: Color,
	outline: Color = Color.TRANSPARENT, outline_size: int = 0
) -> void:
	var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var baseline := font.get_ascent(fsize) * 0.5 - font.get_descent(fsize) * 0.4
	var pos := center + Vector2(-ts.x * 0.5, baseline)
	if outline_size > 0:
		draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, outline_size, outline)
	draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)


## Word-wrapped, centred block, vertically centred in `box`, shrinking to fit.
func _draw_paragraph(font: Font, txt: String, box: Rect2, fsize: int, col: Color) -> void:
	var size_now := fsize
	var lines: PackedStringArray = []
	while true:
		lines = _wrap(font, txt, box.size.x, size_now)
		var line_h := font.get_height(size_now)
		if lines.size() * line_h <= box.size.y or size_now <= 8:
			break
		size_now -= 1
	var lh := font.get_height(size_now)
	var y := box.position.y + (box.size.y - lines.size() * lh) * 0.5 + font.get_ascent(size_now)
	for line in lines:
		var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x
		draw_string(
			font, Vector2(box.position.x + (box.size.x - w) * 0.5, y), line,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size_now, col
		)
		y += lh


func _wrap(font: Font, txt: String, width: float, fsize: int) -> PackedStringArray:
	var out: PackedStringArray = []
	for para in txt.split("\n"):
		var line := ""
		for word in para.split(" ", false):
			var trial := word if line.is_empty() else line + " " + word
			if _text_w(font, trial, fsize) > width and not line.is_empty():
				out.append(line)
				line = word
			else:
				line = trial
		out.append(line)
	return out


func _draw_stamp(font: Font, txt: String, s: float) -> void:
	var fsize := maxi(10, int(30.0 * s))
	var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var center := Vector2(size.x * 0.5, ART_RECT.get_center().y * s)
	draw_set_transform(center + Vector2(0.0, drag_dy), -0.2)
	var pad := Vector2(8, 4) * maxf(1.0, s * 2.0)
	var box := Rect2(-ts * 0.5 - pad, ts + pad * 2.0)
	box.position.y += 2
	draw_rect(box, Color(0.95, 0.9, 0.85, 0.85), true)
	draw_rect(box, STAMP, false, maxf(2.0, 4.0 * s))
	draw_string(
		font, Vector2(-ts.x * 0.5, font.get_ascent(fsize) * 0.5), txt,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, STAMP
	)
	draw_set_transform(Vector2(0.0, drag_dy))


func _draw_tag(font: Font, txt: String, s: float) -> void:
	var fsize := maxi(12, int(20.0 * s))
	var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var pill := Rect2(
		Vector2(size.x * 0.5 - ts.x * 0.5 - 12, size.y - ts.y * 0.5 - 14), Vector2(ts.x + 24, ts.y + 10)
	)
	draw_rect(pill, ORANGE, true)
	draw_rect(pill, INK, false, 2.0)
	draw_string(
		font, Vector2(pill.position.x + 12, pill.position.y + 5 + font.get_ascent(fsize)), txt,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, INK
	)
