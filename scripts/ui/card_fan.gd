class_name CardFan
extends Control
## Lays InkCards out as an overlapping, gently arced hand. The selected card
## rises out of the fan. Positions are set directly (not a Container).

const MAX_CARD_WIDTH := 112.0
const CARD_ASPECT := 1.4
const RAISE_PX := 16.0
const ARC_DEG := 4.0
const ARC_DROP := 3.0
const MOVE_TIME := 0.18

var selected_index: int = -1
var animate: bool = true
## Desktop uses bigger cards than the phone fan.
var max_card_width: float = MAX_CARD_WIDTH


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(relayout.bind(false))


func card_size() -> Vector2:
	var n := maxi(1, get_child_count())
	var w := minf(
		max_card_width, (size.x - 8.0) / (0.78 * n + 0.22 + _tilt_margin_factor(n) * 2.0)
	)
	# Never taller than the fan itself (desktop height adapts to the window).
	w = minf(w, maxf(40.0, size.y - RAISE_PX - ARC_DROP * 4.0 - 6.0) / CARD_ASPECT)
	return Vector2(w, w * CARD_ASPECT)


## Outer cards rotate about their bottom centre, so their top corners swing out
## by height * sin(angle); keep that much room at each side.
static func _tilt_margin_factor(n: int) -> float:
	return CARD_ASPECT * sin(deg_to_rad(ARC_DEG * float(n - 1) * 0.5))


## Height the fan needs for a card of the widest possible size plus lift and arc.
static func needed_height(
	avail_width: float, n: int = 5, max_width: float = MAX_CARD_WIDTH
) -> float:
	var m := maxi(1, n)
	var w := minf(
		max_width, (avail_width - 8.0) / (0.78 * m + 0.22 + _tilt_margin_factor(m) * 2.0)
	)
	return w * CARD_ASPECT + RAISE_PX + ARC_DROP * 4.0 + 6.0


func relayout(tween: bool = true) -> void:
	var cards := get_children()
	var n := cards.size()
	if n == 0 or size.x <= 0.0:
		return
	var cs := card_size()
	var margin := cs.x * _tilt_margin_factor(n) + 4.0
	var usable := size.x - margin * 2.0
	var step := 0.0
	if n > 1:
		step = minf(cs.x * 0.96, (usable - cs.x) / float(n - 1))
	var total := cs.x + step * (n - 1)
	var x0 := (size.x - total) * 0.5
	for i in range(n):
		var card := cards[i] as Control
		var k := float(i) - float(n - 1) * 0.5
		var pos := Vector2(x0 + step * i, size.y - cs.y - 2.0 - absf(k) * absf(k) * ARC_DROP)
		var rot := deg_to_rad(k * ARC_DEG)
		if i == selected_index:
			pos.y = size.y - cs.y - 2.0 - RAISE_PX - ARC_DROP * 2.0
			rot = 0.0
		card.size = cs
		card.pivot_offset = Vector2(cs.x * 0.5, cs.y)
		card.z_index = 20 if i == selected_index else i
		if tween and animate and card.is_inside_tree():
			var tw := card.create_tween().set_parallel(true)
			tw.tween_property(card, "position", pos, MOVE_TIME) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "rotation", rot, MOVE_TIME)
		else:
			card.position = pos
			card.rotation = rot


func select(index: int) -> void:
	selected_index = index
	for i in range(get_child_count()):
		var card := get_child(i) as InkCard
		if card != null:
			card.highlighted = i == index
	relayout(true)
