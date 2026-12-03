extends GutTest
## Layout and responsive tests for the Encounter scene in portrait and landscape.

const ENCOUNTER_SCENE := preload("res://scenes/encounter.tscn")
const OPPONENTS := [&"debt_collector", &"rival_rider", &"suspicious_uncle"]


func _instantiate_in_viewport(
	vp_size: Vector2i, portrait: bool, opponent_id: StringName = &"debt_collector"
) -> Dictionary:
	GameState.reset_run(42)
	GameState.debug_shot_mode = true
	GameState.active_opponent_id = opponent_id
	var vp := SubViewport.new()
	vp.size = vp_size
	add_child_autofree(vp)
	var enc := ENCOUNTER_SCENE.instantiate() as Control
	vp.add_child(enc)
	enc.call("_apply_layout", portrait)
	enc.call("_refresh_ui")
	await get_tree().process_frame
	await get_tree().process_frame
	return {"vp": vp, "enc": enc}


func _is_inside_scroll(node: Node, root_ctrl: Node) -> bool:
	var p := node.get_parent()
	while p != null and p != root_ctrl:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _assert_no_overflow(enc: Control, vp_size: Vector2i, label: String) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(vp_size)).grow(1.0)
	for node in enc.find_children("*", "Control", true, false):
		var c := node as Control
		if not c.is_visible_in_tree():
			continue
		if _is_inside_scroll(c, enc):
			continue
		var rect := c.get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		assert_true(
			screen.encloses(rect),
			"%s: %s overflows %s (rect=%s)" % [label, enc.get_path_to(c), vp_size, rect]
		)


func test_portrait_450x999_all_opponents_fit_and_meet_minimums() -> void:
	var vp_size := Vector2i(450, 999)
	for opp_id in OPPONENTS:
		var ctx := await _instantiate_in_viewport(vp_size, true, opp_id)
		var enc: Control = ctx["enc"]
		_assert_no_overflow(enc, vp_size, "portrait-%s" % opp_id)

		var ren_panel := enc.get("ren_panel") as Control
		var opp_panel := enc.get("opp_panel") as Control
		assert_false(
			ren_panel.get_global_rect().intersects(opp_panel.get_global_rect()),
			"%s: RenPanel and OppPanel must not overlap" % opp_id
		)
		assert_true(
			(enc.get("ren_portrait") as PortraitCanvas).portrait_crop,
			"RenPortrait uses portrait_crop in portrait"
		)
		assert_true(
			(enc.get("opp_portrait") as PortraitCanvas).portrait_crop,
			"OppPortrait uses portrait_crop in portrait"
		)

		for btn_name in ["notebook_btn", "bag_btn", "flee_btn", "undo_btn", "end_turn_btn"]:
			var btn := enc.get(btn_name) as Button
			assert_true(btn.is_visible_in_tree(), "%s visible in portrait" % btn_name)
			assert_gte(btn.size.y, 56.0, "%s height >= 56 in portrait" % btn_name)
			assert_gte(btn.size.x, 120.0, "%s width >= 120 in portrait" % btn_name)

		var card_buttons: Array = enc.get("_card_buttons")
		assert_gt(card_buttons.size(), 0, "Hand has skill card buttons")
		var hand_scroll := enc.get("hand_scroll") as ScrollContainer
		assert_true(hand_scroll.visible, "HandScroll visible in portrait")
		var hand_rect := hand_scroll.get_global_rect().grow(1.0)
		for raw_btn in card_buttons:
			var card := raw_btn as InkCard
			assert_not_null(card, "Portrait hand uses InkCard playing cards")
			assert_gte(card.size.y, 110.0, "Card is tall enough to tap and read")
			assert_gte(card.size.x, 64.0, "Card is wide enough to tap")
			assert_true(
				hand_rect.encloses(card.get_global_rect()),
				"%s: whole hand fits on screen without scrolling %s in %s" % [
					opp_id, card.get_global_rect(), hand_rect
				]
			)
			var face := card.lock_text if card.locked else card.effect_text
			assert_false(face.is_empty(), "Card face shows its effect or lock reason")

		for node in enc.find_children("*", "Label", true, false):
			var lbl := node as Label
			if lbl.is_visible_in_tree():
				assert_gte(
					lbl.get_theme_font_size("font_size"),
					20,
					"%s font_size >= 20 in portrait" % enc.get_path_to(lbl)
				)


func test_portrait_450x800_short_phone_and_popups_fit() -> void:
	var vp_size := Vector2i(450, 800)
	var ctx := await _instantiate_in_viewport(vp_size, true, &"suspicious_uncle")
	var enc: Control = ctx["enc"]
	_assert_no_overflow(enc, vp_size, "portrait-450x800")

	enc.call("open_debug_view", "notebook")
	await get_tree().process_frame
	await get_tree().process_frame
	var popup := enc.get("info_popup") as Control
	var screen := Rect2(Vector2.ZERO, Vector2(vp_size)).grow(1.0)
	assert_true(popup.visible, "Notebook popup opens")
	assert_true(
		screen.encloses(popup.get_global_rect()),
		"Notebook popup fits 450x800: %s" % popup.get_global_rect()
	)
	assert_gte(
		(enc.get("info_close_btn") as Button).size.y, 56.0, "Close button height >= 56"
	)

	enc.call("open_debug_view", "bag")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(
		screen.encloses(popup.get_global_rect()),
		"Bag popup fits 450x800: %s" % popup.get_global_rect()
	)


func test_landscape_1600x900_and_1558x720_preserve_desktop_layout() -> void:
	for vp_size in [Vector2i(1600, 900), Vector2i(1558, 720)]:
		var ctx := await _instantiate_in_viewport(vp_size, false, &"debt_collector")
		var enc: Control = ctx["enc"]
		_assert_no_overflow(enc, vp_size, "landscape-%s" % vp_size)
		assert_true((enc.get("right_panel") as Control).visible, "RightPanel visible in landscape")
		assert_false((enc.get("hand_scroll") as Control).visible, "HandScroll hidden in landscape")
		assert_false(
			(enc.get("hand_container") as BoxContainer).vertical,
			"HandContainer horizontal in landscape"
		)
		assert_false(
			(enc.get("ren_portrait") as PortraitCanvas).portrait_crop,
			"RenPortrait uses full bust in landscape"
		)


func test_portrait_out_of_moves_prompts_end_turn() -> void:
	var ctx := await _instantiate_in_viewport(Vector2i(450, 999), true, &"debt_collector")
	var enc: Control = ctx["enc"]
	var rules: EncounterRules = enc.get("rules")
	var end_btn := enc.get("end_turn_btn") as Button
	assert_false(">>" in end_btn.text, "No prompt while cards are playable")
	rules.state.ap = 0
	enc.call("_refresh_ui")
	assert_true(">>" in end_btn.text, "End turn is highlighted when nothing is playable")
	assert_false(end_btn.disabled, "End turn stays usable when stuck")
	var hint := (enc.get("preview_body_label") as Label).text
	assert_true("END TURN" in hint, "Preview tells the player to end the turn: %s" % hint)


func test_portrait_first_tap_selects_second_tap_plays() -> void:
	var ctx := await _instantiate_in_viewport(Vector2i(450, 999), true, &"debt_collector")
	var enc: Control = ctx["enc"]
	var rules: EncounterRules = enc.get("rules")
	enc.set("_selected_index", -1)
	var idx := -1
	for i in range(rules.state.hand.size()):
		if rules.can_play_card(rules.state.hand[i]).ok:
			idx = i
			break
	assert_gte(idx, 0, "Opening hand has a playable card")
	var ap_before := rules.state.ap
	enc.call("_on_card_pressed", idx)
	assert_eq(rules.state.ap, ap_before, "First tap only selects")
	assert_eq(int(enc.get("_selected_index")), idx, "Tapped card is selected")
	enc.call("_on_card_pressed", idx)
	await get_tree().process_frame
	assert_lt(rules.state.ap, ap_before, "Second tap plays the card")


func test_card_reward_pick_fills_its_layer() -> void:
	var host := Control.new()
	host.size = Vector2(450, 974)
	add_child_autofree(host)
	var pick := CardRewardPick.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var owned: Array[StringName] = []
	pick.choices = EncounterRules.reward_choices(owned, rng)
	host.add_child(pick)
	await get_tree().process_frame
	assert_eq(pick.size, host.size, "Reward overlay covers the whole screen")
	for child in pick.get_children():
		if child is InkCard:
			assert_gt((child as InkCard).size.x, 60.0, "Reward card is laid out")
			assert_true(
				Rect2(Vector2.ZERO, host.size).encloses(Rect2(child.position, child.size)),
				"Reward card is on screen"
			)
