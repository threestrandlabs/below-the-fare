class_name EncounterLayout
extends RefCounted
## Portrait/landscape arrangement of the encounter scene's nodes (sizes, margins, fonts).
## Pure layout: no game state. `enc` is the encounter scene root.

const DESKTOP_CARD_WIDTH := 150.0


static func apply_top_bar_layout(enc: Variant, is_portrait: bool) -> void:
	enc.top_hbox.vertical = is_portrait
	if is_portrait:
		enc.top_bar.custom_minimum_size = Vector2.ZERO
		enc.top_margin.add_theme_constant_override("margin_left", 6)
		enc.top_margin.add_theme_constant_override("margin_right", 6)
		enc.top_margin.add_theme_constant_override("margin_top", 4)
		enc.top_margin.add_theme_constant_override("margin_bottom", 4)
		enc.top_hbox.add_theme_constant_override("separation", 6)
		enc.stats_flow.add_theme_constant_override("h_separation", 12)
		enc.stats_flow.add_theme_constant_override("v_separation", 2)
		enc.stats_flow.size_flags_vertical = Control.SIZE_FILL
		for lbl in [
			enc.composure_label, enc.money_label, enc.night_label,
			enc.ap_top_label, enc.location_label,
		]:
			lbl.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		enc.location_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		enc.top_buttons_row.visible = true
		enc.top_buttons_row.add_theme_constant_override("separation", 8)
		enc.top_buttons_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reparent_in_order([enc.notebook_btn, enc.bag_btn, enc.flee_btn], enc.top_buttons_row, 0)
		for btn in [enc.notebook_btn, enc.bag_btn, enc.flee_btn]:
			btn.custom_minimum_size = Vector2(120, 56)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
	else:
		enc.top_bar.custom_minimum_size = Vector2(0, 60)
		enc.top_margin.add_theme_constant_override("margin_left", 16)
		enc.top_margin.add_theme_constant_override("margin_right", 16)
		enc.top_margin.add_theme_constant_override("margin_top", 4)
		enc.top_margin.add_theme_constant_override("margin_bottom", 4)
		enc.top_hbox.add_theme_constant_override("separation", 16)
		enc.stats_flow.add_theme_constant_override("h_separation", 36)
		enc.stats_flow.add_theme_constant_override("v_separation", 4)
		enc.stats_flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for lbl in [enc.composure_label, enc.money_label, enc.night_label, enc.ap_top_label]:
			lbl.add_theme_font_size_override("font_size", 24)
		enc.location_label.add_theme_font_size_override("font_size", 22)
		enc.location_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.top_buttons_row.visible = false
		reparent_in_order([enc.notebook_btn, enc.bag_btn, enc.flee_btn], enc.right_vbox, 0)
		for btn in [enc.notebook_btn, enc.bag_btn, enc.flee_btn]:
			btn.custom_minimum_size = Vector2(0, 50)
			btn.size_flags_horizontal = Control.SIZE_FILL
			btn.remove_theme_font_size_override("font_size")


static func apply_stage_layout(enc: Variant, is_portrait: bool) -> void:
	if is_portrait:
		enc.right_panel.visible = false
		enc.stage_margin.add_theme_constant_override("margin_left", 8)
		enc.stage_margin.add_theme_constant_override("margin_right", 8)
		enc.stage_margin.add_theme_constant_override("margin_top", 6)
		enc.stage_margin.add_theme_constant_override("margin_bottom", 6)
		enc.stage_vbox.add_theme_constant_override("separation", 6)
		enc.panels_hbox.add_theme_constant_override("separation", 8)
		var compact_comic := make_compact_style(enc._comic_style_landscape, 8, 6)
		enc.ren_panel.add_theme_stylebox_override("panel", compact_comic)
		enc.opp_panel.add_theme_stylebox_override("panel", compact_comic)
		enc.intent_banner.add_theme_stylebox_override(
			"panel", make_compact_style(enc._intent_style_landscape, 6, 4)
		)
		enc.preview_panel.add_theme_stylebox_override(
			"panel", make_compact_style(enc._preview_style_landscape, 10, 6)
		)
		enc.ren_vbox.add_theme_constant_override("separation", 4)
		enc.opp_vbox.add_theme_constant_override("separation", 4)
		enc.ren_status_row.add_theme_constant_override("h_separation", 10)
		enc.ren_status_row.add_theme_constant_override("v_separation", 2)
		enc.intent_hbox.add_theme_constant_override("separation", 6)
		enc.intent_icon.custom_minimum_size = Vector2(26, 26)
		enc.intent_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enc.intent_label.clip_text = true
		enc.intent_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		enc.intent_label.custom_minimum_size = Vector2(118, 0)
		enc.ren_portrait.custom_minimum_size = Vector2(0, 72)
		enc.opp_portrait.custom_minimum_size = Vector2(0, 72)
		enc.ren_composure_bar.custom_minimum_size = Vector2(0, 16)
		enc.opp_resolve_bar.custom_minimum_size = Vector2(0, 14)
		enc.opp_talk_bar.custom_minimum_size = Vector2(0, 14)
		enc.opp_desc_label.visible = false
		for lbl in [
			enc.ren_tag, enc.ren_composure_text, enc.intent_label, enc.opp_name_label,
			enc.opp_resolve_text, enc.opp_talk_text, enc.opp_status_label,
			enc.preview_title_label, enc.preview_body_label, enc.deck_summary_label,
		]:
			lbl.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# One line, trimmed: enemy card names are long.
		enc.intent_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		for lbl in [enc.ren_ap_label, enc.ren_block_label]:
			lbl.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
			lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.preview_panel.custom_minimum_size = Vector2(0, 84)
		enc.preview_scroll.custom_minimum_size = Vector2(0, 72)
		enc.hand_scroll.visible = true
		enc.hand_container.vertical = true
		enc.hand_container.add_theme_constant_override("separation", 8)
		enc.hand_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enc._hand_row.visible = true
		reparent_in_order([enc.hand_container, enc.deck_summary_label], enc.hand_scroll_vbox, 0)
		# One row of cards that always fits: no scrolling, portraits take the spare height.
		enc.deck_summary_label.visible = false
		enc.hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		enc.hand_scroll.size_flags_vertical = Control.SIZE_FILL
		enc._hand_row.max_card_width = CardFan.MAX_CARD_WIDTH
		enc.preview_panel.visible = true
		var fan_h := CardFan.needed_height(434.0)
		enc._hand_row.custom_minimum_size = Vector2(0, fan_h)
		enc.hand_scroll.custom_minimum_size = Vector2(0, fan_h + 2.0)
		enc.panels_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for canvas in [enc.ren_portrait, enc.opp_portrait]:
			canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		enc.right_panel.visible = true
		enc.stage_margin.add_theme_constant_override("margin_left", 20)
		enc.stage_margin.add_theme_constant_override("margin_right", 20)
		enc.stage_margin.add_theme_constant_override("margin_top", 12)
		enc.stage_margin.add_theme_constant_override("margin_bottom", 10)
		enc.stage_vbox.add_theme_constant_override("separation", 12)
		enc.panels_hbox.add_theme_constant_override("separation", 18)
		enc.panels_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		enc.ren_panel.add_theme_stylebox_override("panel", enc._comic_style_landscape)
		enc.opp_panel.add_theme_stylebox_override("panel", enc._comic_style_landscape)
		enc.intent_banner.add_theme_stylebox_override("panel", enc._intent_style_landscape)
		enc.preview_panel.add_theme_stylebox_override("panel", enc._preview_style_landscape)
		enc.ren_vbox.add_theme_constant_override("separation", 8)
		enc.opp_vbox.add_theme_constant_override("separation", 8)
		enc.ren_status_row.add_theme_constant_override("h_separation", 24)
		enc.ren_status_row.add_theme_constant_override("v_separation", 4)
		enc.intent_hbox.add_theme_constant_override("separation", 10)
		enc.intent_icon.custom_minimum_size = Vector2(32, 32)
		enc.intent_label.size_flags_horizontal = Control.SIZE_FILL
		enc.intent_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.intent_label.clip_text = false
		enc.intent_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		enc.intent_label.custom_minimum_size = Vector2.ZERO
		enc.ren_portrait.custom_minimum_size = Vector2(260, 96)
		enc.opp_portrait.custom_minimum_size = Vector2(260, 96)
		enc.ren_composure_bar.custom_minimum_size = Vector2(0, 24)
		enc.opp_resolve_bar.custom_minimum_size = Vector2(0, 20)
		enc.opp_talk_bar.custom_minimum_size = Vector2(0, 20)
		enc.opp_desc_label.visible = true
		enc.ren_tag.add_theme_font_size_override("font_size", 20)
		enc.ren_tag.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.ren_composure_text.add_theme_font_size_override("font_size", 21)
		enc.ren_composure_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.ren_ap_label.add_theme_font_size_override("font_size", 22)
		enc.ren_ap_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.ren_block_label.add_theme_font_size_override("font_size", 22)
		enc.ren_block_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.intent_label.add_theme_font_size_override("font_size", 22)
		enc.opp_name_label.add_theme_font_size_override("font_size", 22)
		enc.opp_name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.opp_resolve_text.add_theme_font_size_override("font_size", 19)
		enc.opp_resolve_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.opp_talk_text.add_theme_font_size_override("font_size", 19)
		enc.opp_talk_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.opp_status_label.add_theme_font_size_override("font_size", 18)
		enc.opp_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.preview_title_label.add_theme_font_size_override("font_size", 20)
		enc.preview_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		enc.preview_body_label.add_theme_font_size_override("font_size", 20)
		enc.preview_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		enc.deck_summary_label.add_theme_font_size_override("font_size", 16)
		enc.deck_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		enc.preview_panel.custom_minimum_size = Vector2(0, 84)
		enc.preview_scroll.custom_minimum_size = Vector2(0, 64)
		enc.hand_scroll.visible = false
		enc.hand_container.vertical = false
		enc.hand_container.add_theme_constant_override("separation", 12)
		enc.hand_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Desktop hand: the same painted cards, larger, fanned across the bottom bar.
		enc._hand_row.visible = true
		enc._hand_row.max_card_width = DESKTOP_CARD_WIDTH
		var vh: float = enc.get_viewport_rect().size.y
		enc._hand_row.custom_minimum_size = Vector2(0, clampf(vh * 0.28, 150.0, 290.0))
		# The hover zoom, opponent forecasts and the log panel carry the preview's info.
		enc.preview_panel.visible = false
		enc.deck_summary_label.visible = true
		# The deck list grows with rewards: let it clip instead of pushing the hand off-screen.
		enc.deck_summary_label.clip_text = true
		enc.deck_summary_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		enc.hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		enc.hand_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		enc.hand_scroll.custom_minimum_size = Vector2.ZERO
		for canvas in [enc.ren_portrait, enc.opp_portrait]:
			canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
		reparent_in_order([enc.hand_container], enc.bottom_hbox, 0)
		reparent_in_order([enc.deck_summary_label], enc.right_vbox, enc.right_vbox.get_child_count())


static func apply_bottom_bar_layout(enc: Variant, is_portrait: bool) -> void:
	if is_portrait:
		enc.bottom_bar.custom_minimum_size = Vector2.ZERO
		enc.bottom_margin.add_theme_constant_override("margin_left", 8)
		enc.bottom_margin.add_theme_constant_override("margin_right", 8)
		enc.bottom_margin.add_theme_constant_override("margin_top", 6)
		enc.bottom_margin.add_theme_constant_override("margin_bottom", 6)
		enc.bottom_hbox.add_theme_constant_override("separation", 10)
		enc.undo_btn.custom_minimum_size = Vector2(120, 56)
		enc.undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enc.undo_btn.size_flags_stretch_ratio = 1.0
		enc.undo_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
		enc.end_turn_btn.custom_minimum_size = Vector2(180, 56)
		enc.end_turn_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enc.end_turn_btn.size_flags_stretch_ratio = 1.8
		enc.end_turn_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
	else:
		enc.bottom_bar.custom_minimum_size = Vector2(0, 84)
		enc.bottom_margin.add_theme_constant_override("margin_left", 16)
		enc.bottom_margin.add_theme_constant_override("margin_right", 12)
		enc.bottom_margin.add_theme_constant_override("margin_top", 8)
		enc.bottom_margin.add_theme_constant_override("margin_bottom", 8)
		enc.bottom_hbox.add_theme_constant_override("separation", 14)
		enc.undo_btn.custom_minimum_size = Vector2(130, 52)
		enc.undo_btn.size_flags_horizontal = Control.SIZE_FILL
		enc.undo_btn.size_flags_stretch_ratio = 1.0
		enc.undo_btn.remove_theme_font_size_override("font_size")
		enc.end_turn_btn.custom_minimum_size = Vector2(210, 52)
		enc.end_turn_btn.size_flags_horizontal = Control.SIZE_FILL
		enc.end_turn_btn.size_flags_stretch_ratio = 1.0
		enc.end_turn_btn.remove_theme_font_size_override("font_size")


static func apply_info_popup_layout(enc: Variant, is_portrait: bool) -> void:
	enc.info_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	enc.info_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if is_portrait:
		enc.info_popup.custom_minimum_size = Vector2.ZERO
		enc.info_popup.anchor_left = 0.0
		enc.info_popup.anchor_right = 1.0
		enc.info_popup.anchor_top = 0.14
		enc.info_popup.anchor_bottom = 0.86
		enc.info_popup.offset_left = 16.0
		enc.info_popup.offset_right = -16.0
		enc.info_popup.offset_top = 0.0
		enc.info_popup.offset_bottom = 0.0
		enc.info_popup.add_theme_stylebox_override("panel", NoirTheme.create_popup_box(16, 16))
		enc.info_title_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_TITLE_SIZE)
		enc.info_body_label.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BODY_SIZE)
		enc.info_close_btn.custom_minimum_size = Vector2(160, 56)
		enc.info_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enc.info_close_btn.add_theme_font_size_override("font_size", NoirTheme.PORTRAIT_BUTTON_SIZE)
	else:
		enc.info_popup.custom_minimum_size = Vector2(460, 220)
		enc.info_popup.anchor_left = 0.5
		enc.info_popup.anchor_right = 0.5
		enc.info_popup.anchor_top = 0.5
		enc.info_popup.anchor_bottom = 0.5
		enc.info_popup.offset_left = -230.0
		enc.info_popup.offset_right = 230.0
		enc.info_popup.offset_top = -110.0
		enc.info_popup.offset_bottom = 110.0
		enc.info_popup.remove_theme_stylebox_override("panel")
		enc.info_title_label.add_theme_font_size_override("font_size", 24)
		enc.info_body_label.add_theme_font_size_override("font_size", 20)
		enc.info_close_btn.custom_minimum_size = Vector2.ZERO
		enc.info_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		enc.info_close_btn.remove_theme_font_size_override("font_size")


static func make_compact_style(base: StyleBox, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var box := (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


static func reparent_in_order(nodes: Array[Control], target: Node, start_idx: int) -> void:
	for i in range(nodes.size()):
		var node := nodes[i]
		if node.get_parent() != target:
			node.reparent(target, false)
		var idx := mini(start_idx + i, target.get_child_count() - 1)
		target.move_child(node, idx)


static func card_box(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_w)
	box.set_corner_radius_all(4)
	box.content_margin_left = 10
	box.content_margin_right = 8
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box
