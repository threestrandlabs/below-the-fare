extends GutTest
## Unit tests for Responsive window classification and scaling targets.

const ResponsiveScript := preload("res://scripts/autoload/responsive.gd")


func test_portrait_phone_412x915() -> void:
	var res := ResponsiveScript.classify(Vector2i(412, 915))
	assert_true(bool(res["portrait"]), "412x915 should classify as portrait")
	assert_eq(res["scale_size"], Vector2i(450, 800), "portrait scale size should be 450x800")


func test_landscape_desktop_1600x900() -> void:
	var res := ResponsiveScript.classify(Vector2i(1600, 900))
	assert_false(bool(res["portrait"]), "1600x900 should classify as landscape")
	assert_eq(res["scale_size"], Vector2i(1600, 900), "desktop landscape stays 1600x900")


func test_landscape_phone_844x390() -> void:
	var res := ResponsiveScript.classify(Vector2i(844, 390))
	assert_false(bool(res["portrait"]), "844x390 should classify as landscape")
	assert_eq(res["scale_size"], Vector2i(1280, 720), "short landscape phone uses 1280x720")


func test_portrait_high_dpi_1080x2400() -> void:
	var res := ResponsiveScript.classify(Vector2i(1080, 2400))
	assert_true(bool(res["portrait"]), "1080x2400 should classify as portrait")
	assert_eq(res["scale_size"], Vector2i(450, 800), "high-dpi portrait uses 450x800")


func test_square_800x800_is_landscape() -> void:
	var res := ResponsiveScript.classify(Vector2i(800, 800))
	assert_false(bool(res["portrait"]), "800x800 square should classify as landscape")
	assert_eq(res["scale_size"], Vector2i(1600, 900), "800x800 tall landscape uses 1600x900")


func test_zero_window_size_defaults_to_desktop_landscape() -> void:
	var res := ResponsiveScript.classify(Vector2i.ZERO)
	assert_false(bool(res["portrait"]), "zero size defaults to landscape")
	assert_eq(res["scale_size"], Vector2i(1600, 900), "zero size defaults to 1600x900")


func test_dialogue_box_portrait_layout_fits_450_width() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(450, 800)
	add_child_autofree(vp)
	var dlg := (load("res://scenes/dialogue_box.tscn") as PackedScene).instantiate() as DialogueBox
	vp.add_child(dlg)
	dlg._apply_layout(true)
	dlg.show_lines([
		{
			"speaker": "Keng, Ledger Collector",
			"text": "Late again, rider. Put the parcel down and settle last week's tab.",
			"portrait_id": &"ren",
			"expression": &"tense",
		},
	])
	await get_tree().process_frame
	await get_tree().process_frame
	var frame := dlg.get_node("Frame") as Control
	var screen := Rect2(Vector2.ZERO, Vector2(450, 800))
	assert_true(
		screen.encloses(frame.get_global_rect()),
		"DialogueBox Frame must fit inside 450x800 portrait viewport: %s" % frame.get_global_rect()
	)
	assert_gte(dlg.continue_btn.custom_minimum_size.y, 56.0, "ContinueBtn min height >= 56")


func test_main_menu_portrait_layout_fits_450_width() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(450, 800)
	add_child_autofree(vp)
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as Control
	vp.add_child(menu)
	menu.call("_apply_layout", true)
	await get_tree().process_frame
	await get_tree().process_frame
	var card := menu.get_node("Center/Card") as Control
	var screen := Rect2(Vector2.ZERO, Vector2(450, 800))
	assert_true(
		screen.encloses(card.get_global_rect()),
		"MainMenu Card must fit inside 450x800 portrait viewport: %s" % card.get_global_rect()
	)
	assert_gte(
		(menu.get("new_night_btn") as Button).custom_minimum_size.y,
		56.0,
		"MainMenu button min height >= 56"
	)
