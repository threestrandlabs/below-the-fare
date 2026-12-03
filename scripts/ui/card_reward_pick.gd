class_name CardRewardPick
extends Control
## After a win: pick one of three new cards to add to Ren's deck (or skip).
## Tap a card to read it, then "Take it". Emits `finished` with the id or &"".

signal finished(card_id: StringName)

const INK := Color("#17141b")
const PAPER := Color("#efe7d6")
const ORANGE := Color("#e8792b")

var choices: Array[CardData] = []
var selected: int = -1

var _cards: Array[InkCard] = []
var _title: Label
var _rules: Label
var _take_btn: Button
var _skip_btn: Button
var _done: bool = false


## Shows the pick over the encounter and waits for it; adds the chosen card.
static func offer(enc: Variant) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var picks := EncounterRules.reward_choices(GameState.unlocked_cards, rng)
	if picks.is_empty():
		return
	var pick := CardRewardPick.new()
	pick.choices = picks
	enc._reward = pick
	(enc.fx as Control).add_child(pick)
	var card_id: StringName = await pick.finished
	enc._reward = null
	if card_id != &"" and not (card_id in GameState.unlocked_cards):
		GameState.unlocked_cards.append(card_id)


func _ready() -> void:
	name = "CardRewardPick"
	z_index = 50
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.05, 0.82)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	_title = _label("PICK A CARD FOR YOUR DECK", 22, ORANGE)
	_rules = _label("Tap a card to read it.", 16, PAPER)
	_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in range(choices.size()):
		var card := InkCard.new()
		card.setup(choices[i], CardText.data_effect(choices[i]), false, "")
		card.custom_minimum_size = Vector2.ZERO
		card.pressed.connect(select.bind(i))
		card.swiped_up.connect(func() -> void: select(i); take())
		add_child(card)
		_cards.append(card)
	_take_btn = _button("TAKE IT", take)
	_take_btn.disabled = true
	_skip_btn = _button("SKIP", func() -> void: _finish(&""))
	resized.connect(_layout)
	_layout()
	if not GameState.debug_shot_mode:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func select(index: int) -> void:
	if _done or index < 0 or index >= choices.size():
		return
	selected = index
	AudioManager.play_ui_click()
	for i in range(_cards.size()):
		_cards[i].highlighted = i == index
	var card := choices[index]
	_rules.text = "%s — %d AP\n%s" % [card.card_name, card.ap_cost, card.description]
	_take_btn.disabled = false
	_layout()


func take() -> void:
	if selected >= 0:
		_finish(choices[selected].id)


func _finish(card_id: StringName) -> void:
	if _done:
		return
	_done = true
	AudioManager.play_ui_click()
	if card_id != &"" and not GameState.debug_shot_mode:
		var chosen := _cards[selected]
		var tw := create_tween().set_parallel(true)
		tw.tween_property(chosen, "scale", Vector2(1.25, 1.25), 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "modulate:a", 0.0, 0.25).set_delay(0.35)
		await tw.finished
	finished.emit(card_id)
	queue_free()


func _layout() -> void:
	if size.x <= 0.0 or _cards.is_empty():
		return
	var n := _cards.size()
	var gap := 10.0
	var w := minf(190.0, (size.x - 32.0 - gap * (n - 1)) / n)
	var h := w * CardFan.CARD_ASPECT
	var top := maxf(70.0, size.y * 0.36 - h * 0.5)
	_title.position = Vector2(16, top - 54)
	_title.size = Vector2(size.x - 32, 40)
	var x0 := (size.x - (w * n + gap * (n - 1))) * 0.5
	for i in range(n):
		var c := _cards[i]
		c.size = Vector2(w, h)
		c.pivot_offset = Vector2(w * 0.5, h * 0.5)
		var lift := -14.0 if i == selected else 0.0
		c.position = Vector2(x0 + i * (w + gap), top + lift)
	var below := top + h + 22.0
	_rules.position = Vector2(20, below)
	_rules.size = Vector2(size.x - 40, 90)
	var bw := minf(160.0, (size.x - 48.0) * 0.5)
	_take_btn.size = Vector2(bw, 52)
	_skip_btn.size = Vector2(bw, 52)
	_take_btn.position = Vector2(size.x * 0.5 - bw - 8, below + 100)
	_skip_btn.position = Vector2(size.x * 0.5 + 8, below + 100)


func _label(txt: String, fsize: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _button(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	add_child(b)
	return b
