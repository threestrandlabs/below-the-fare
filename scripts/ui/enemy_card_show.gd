class_name EnemyCardShow
extends RefCounted
## The opponent "plays" a card: it rises from their portrait, holds big enough to
## read, then strikes Ren (attacks) or sinks back into the opponent (guard, retort).
## Also lets the player tap the intent banner to inspect the upcoming enemy card.

const RISE_TIME := 0.28
const HOLD_TIME := 0.75
const STRIKE_TIME := 0.24
const MAX_WIDTH := 210.0


## Await this before resolving the opponent's move.
static func reveal(enc: Variant, intent: Dictionary) -> void:
	var card: CardData = intent.get("card")
	if card == null or GameState.debug_shot_mode:
		return
	var fx: Control = enc.fx
	var skipped := bool(intent.get("skipped", false))
	var view := make_card(card, skipped)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.z_index = 45
	fx.add_child(view)
	var w := minf(MAX_WIDTH, fx.size.x * 0.5)
	view.size = Vector2(w, w * CardFan.CARD_ASPECT)
	view.pivot_offset = view.size * 0.5
	var fx_origin: Vector2 = fx.get_global_rect().position
	var from: Vector2 = (enc.opp_panel as Control).get_global_rect().get_center() - fx_origin
	var hold := Vector2(fx.size.x * 0.5, fx.size.y * 0.42)
	view.position = from - view.size * 0.5
	view.scale = Vector2(0.3, 0.3)
	view.rotation = 0.3
	view.modulate.a = 0.0
	var rise := view.create_tween().set_parallel(true)
	rise.tween_property(view, "position", hold - view.size * 0.5, RISE_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(view, "scale", Vector2.ONE, RISE_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(view, "rotation", -0.04, RISE_TIME)
	rise.tween_property(view, "modulate:a", 1.0, RISE_TIME * 0.5)
	AudioManager.play_step()
	await rise.finished
	await enc.get_tree().create_timer(HOLD_TIME).timeout

	var out := view.create_tween().set_parallel(true)
	if skipped:
		out.tween_property(view, "rotation", 0.5, STRIKE_TIME * 1.5)
		out.tween_property(view, "position:y", view.position.y + 80.0, STRIKE_TIME * 1.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		out.tween_property(view, "modulate:a", 0.0, STRIKE_TIME * 1.5)
	else:
		var target: Control = enc.ren_panel if card.effect_type == &"attack" else enc.opp_panel
		var dest: Vector2 = target.get_global_rect().get_center() - fx_origin - view.size * 0.5
		out.tween_property(view, "position", dest, STRIKE_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		out.tween_property(view, "rotation", 0.0, STRIKE_TIME)
		out.tween_property(view, "scale", Vector2(0.55, 0.55), STRIKE_TIME)
		out.tween_property(view, "modulate", Color(1.8, 0.9, 0.7, 0.0), STRIKE_TIME * 0.5) \
			.set_delay(STRIKE_TIME * 0.6)
	await out.finished
	view.queue_free()


static func make_card(card: CardData, skipped: bool = false) -> InkCard:
	var view := InkCard.new()
	view.setup(card, CardText.enemy_effect(card), skipped, "Distracted")
	view.custom_minimum_size = Vector2.ZERO
	return view


## Tapping the intent banner shows the opponent's next card until the next tap.
static func attach_peek(enc: Variant) -> void:
	var banner: Control = enc.intent_banner
	banner.mouse_filter = Control.MOUSE_FILTER_STOP
	banner.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	banner.gui_input.connect(func(event: InputEvent) -> void: _on_banner_input(enc, event))


static func _on_banner_input(enc: Variant, event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if enc._busy or enc.rules.state.is_finished():
		return
	var intent: Dictionary = enc.rules.get_current_intent()
	var card: CardData = intent.get("card")
	if card == null:
		return
	var fx: Control = enc.fx
	var shade := ColorRect.new()
	shade.name = "EnemyPeek"
	shade.color = Color(0.03, 0.02, 0.05, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 44
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.add_child(shade)
	var view := make_card(card, bool(intent.get("skipped", false)))
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.tag_text = "THEIR NEXT MOVE"
	var w := minf(240.0, fx.size.x * 0.6)
	view.size = Vector2(w, w * CardFan.CARD_ASPECT)
	view.position = (fx.size - view.size) * 0.5
	view.pivot_offset = view.size * 0.5
	shade.add_child(view)
	view.scale = Vector2(0.7, 0.7)
	view.create_tween().tween_property(view, "scale", Vector2.ONE, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shade.gui_input.connect(
		func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed:
				shade.queue_free()
	)
	enc.get_viewport().set_input_as_handled()
