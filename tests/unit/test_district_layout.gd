extends GutTest
## Headless layout, camera framing, popup, and click-picking tests for District + HUD.

const DISTRICT_SCENE := preload("res://scenes/district.tscn")
const PORTRAIT_SIZES: Array[Vector2i] = [Vector2i(450, 800), Vector2i(450, 1000)]
const LANDSCAPE_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(1558, 720)]


func _spawn_district(size: Vector2i, portrait: bool) -> Dictionary:
	GameState.reset_run(7)
	var vp := SubViewport.new()
	vp.size = size
	add_child_autofree(vp)
	var district := DISTRICT_SCENE.instantiate() as Node2D
	vp.add_child(district)
	var hud: CanvasLayer = district.get("hud")
	hud.call("_apply_layout", portrait)
	district.call("_apply_layout", portrait)
	await get_tree().process_frame
	await get_tree().process_frame
	district.call("_apply_camera_framing")
	return {"vp": vp, "district": district, "hud": hud}


func _assert_visible_controls_in_bounds(root: Control, size: Vector2i, tag: String) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(size)).grow(1.0)
	for node in root.find_children("*", "Control", true, false):
		var ctrl := node as Control
		if not ctrl.is_visible_in_tree():
			continue
		if ctrl.get_parent() is ScrollContainer:
			continue
		var rect := ctrl.get_global_rect()
		if not rect.has_area():
			continue
		assert_true(
			screen.encloses(rect),
			"%s: %s out of bounds at %s: %s" % [tag, root.get_path_to(ctrl), size, rect]
		)


func test_portrait_hud_bounds_sizes_and_full_width_map() -> void:
	for size in PORTRAIT_SIZES:
		var env := await _spawn_district(size, true)
		var hud: CanvasLayer = env["hud"]
		var root_ctrl: Control = hud.get("root_control")
		_assert_visible_controls_in_bounds(root_ctrl, size, "district_portrait")

		var right_panel: Control = hud.get("right_panel")
		assert_false(right_panel.visible, "RightPanel hidden in portrait at %s" % size)

		var map_rect: Rect2 = hud.call("get_map_viewport_rect")
		assert_almost_eq(map_rect.size.x, float(size.x), 2.0, "map spans full width at %s" % size)
		assert_gt(map_rect.size.y, 350.0, "map keeps generous height at %s" % size)

		for btn_name in ["notebook_btn", "bag_btn", "go_home_btn", "end_turn_btn"]:
			var btn: Button = hud.get(btn_name)
			var rect := btn.get_global_rect()
			assert_gte(rect.size.y, 56.0, "%s height >= 56 at %s" % [btn_name, size])
			assert_gte(rect.size.x, 120.0, "%s width >= 120 at %s" % [btn_name, size])

		for lbl_name in [
			"composure_label", "money_label", "night_label",
			"district_label", "job_title_label", "job_hint_label", "explore_hint_label",
		]:
			var lbl: Label = hud.get(lbl_name)
			assert_gte(
				lbl.get_theme_font_size("font_size"),
				20,
				"%s font >= 20 in portrait at %s" % [lbl_name, size]
			)


func test_portrait_popups_fit_and_hold_focus() -> void:
	var env := await _spawn_district(Vector2i(450, 800), true)
	var vp: SubViewport = env["vp"]
	var district: Node2D = env["district"]
	var hud: CanvasLayer = env["hud"]
	var root_ctrl: Control = hud.get("root_control")

	for view_name in ["notebook", "bag", "go_home", "exit"]:
		district.call("open_debug_view", view_name)
		await get_tree().process_frame
		await get_tree().process_frame

		var popup: PanelContainer = hud.get("info_popup")
		assert_true(popup.visible, "%s popup visible" % view_name)
		_assert_visible_controls_in_bounds(root_ctrl, Vector2i(450, 800), "popup_" + view_name)
		assert_not_null(vp.gui_get_focus_owner(), "%s popup sets focus" % view_name)

		var close_btn: Button = hud.get("info_close_btn")
		assert_gte(close_btn.get_global_rect().size.y, 56.0, "%s close btn >= 56" % view_name)
		var actions_box: VBoxContainer = hud.get("popup_actions_box")
		for child in actions_box.get_children():
			if child is Button:
				var abtn := child as Button
				assert_gte(
					abtn.get_global_rect().size.y, 56.0, "%s action btn >= 56" % view_name
				)

		if view_name == "exit":
			assert_eq(actions_box.get_child_count(), 2, "exit popup has Go deeper + Head home")

		hud.call("_on_info_close_pressed")
		await get_tree().process_frame
		assert_false(popup.visible, "%s popup closes cleanly" % view_name)


func test_portrait_camera_zoom_centering_and_tile_picking() -> void:
	var env := await _spawn_district(Vector2i(450, 1000), true)
	var district: Node2D = env["district"]
	var hud: CanvasLayer = env["hud"]
	var camera: Camera2D = district.get("camera")
	var floor_layer: TileMapLayer = district.get("floor_layer")

	var tile_px_width := 128.0 * camera.zoom.x
	var tiles_across := 450.0 / tile_px_width
	assert_between(tiles_across, 5.0, 6.0, "portrait spans 5-6 tiles across")
	assert_gte(tile_px_width * (412.0 / 450.0), 70.0, "tile width >= 70 CSS px on 412px phone")

	var map_rect: Rect2 = hud.call("get_map_viewport_rect")
	var ren_cell: Vector2i = district.get("ren_cell")
	var ren_screen := (
		floor_layer.get_global_transform_with_canvas() * floor_layer.map_to_local(ren_cell)
	)
	assert_almost_eq(
		ren_screen.x, map_rect.get_center().x, 2.0, "Ren centered horizontally in map area"
	)
	assert_almost_eq(
		ren_screen.y, map_rect.get_center().y, 2.0, "Ren centered vertically in map area"
	)

	var picked_ren: Vector2i = district.call("screen_to_cell", ren_screen)
	assert_eq(picked_ren, ren_cell, "screen_to_cell maps Ren screen pos back to ren_cell")

	var nav: GridNavigator = district.get("navigator")
	var target_cell := ren_cell
	for delta in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if nav.is_walkable(ren_cell + delta):
			target_cell = ren_cell + delta
			break
	assert_ne(target_cell, ren_cell, "found walkable neighbor next to Ren")

	var target_screen := (
		floor_layer.get_global_transform_with_canvas() * floor_layer.map_to_local(target_cell)
	)
	assert_true(map_rect.has_point(target_screen), "neighbor tile is inside map viewport")
	assert_eq(
		district.call("screen_to_cell", target_screen),
		target_cell,
		"screen_to_cell picks neighbor tile accurately under portrait zoom+offset"
	)

	# Clicking inside TopBar or BottomBar must NOT trigger movement.
	var top_bar: Control = hud.get("top_bar")
	var top_click := InputEventMouseButton.new()
	top_click.button_index = MOUSE_BUTTON_LEFT
	top_click.pressed = true
	top_click.position = top_bar.get_global_rect().get_center()
	district._unhandled_input(top_click)
	assert_false(bool(district.get("_is_stepping")), "click on TopBar does not move Ren")

	var bottom_bar: Control = hud.get("bottom_bar")
	var bot_click := InputEventMouseButton.new()
	bot_click.button_index = MOUSE_BUTTON_LEFT
	bot_click.pressed = true
	bot_click.position = bottom_bar.get_global_rect().get_center()
	district._unhandled_input(bot_click)
	assert_false(bool(district.get("_is_stepping")), "click on BottomBar does not move Ren")


func test_landscape_regression_preserves_framing_and_bounds() -> void:
	for size in LANDSCAPE_SIZES:
		var env := await _spawn_district(size, false)
		var district: Node2D = env["district"]
		var hud: CanvasLayer = env["hud"]
		var camera: Camera2D = district.get("camera")
		var root_ctrl: Control = hud.get("root_control")

		_assert_visible_controls_in_bounds(root_ctrl, size, "district_landscape")
		assert_true((hud.get("right_panel") as Control).visible, "RightPanel visible in landscape")
		assert_eq(camera.zoom, Vector2(0.75, 0.75), "landscape zoom stays 0.75 at %s" % size)
		assert_eq(camera.offset, Vector2(112.0, 16.0), "landscape offset stays (112, 16)")
